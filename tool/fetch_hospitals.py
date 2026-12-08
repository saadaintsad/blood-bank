"""Builds the hospitals seed migration from OpenStreetMap.

Two steps, run from the project root:

  1. Download (raw OSM JSON, saved wherever you say; keep it out of the repo):
       python tool/fetch_hospitals.py fetch <raw.json>
  2. Clean it and write the migration:
       python -I tool/fetch_hospitals.py build <raw.json>

  Self-test of the SQL escaping (also runs before every build):
       python tool/fetch_hospitals.py --self-test

Why a script: the seed can be rebuilt the same way when OSM improves.
Data: (c) OpenStreetMap contributors, under the ODbL
(https://www.openstreetmap.org/copyright). The app shows this attribution
under the hospital picker.

Everything that comes from OSM is untrusted text. It reaches the SQL file
only through sql_text() (control characters removed, quotes doubled) or as
a float that has been checked to be inside Dhaka District. Stdlib only.
"""

import difflib
import json
import math
import os
import re
import sys
import time
import unicodedata
import urllib.parse
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONSTANTS = os.path.join(ROOT, "lib", "utils", "constants.dart")
OUTPUT = os.path.join(
    ROOT, "supabase", "migrations", "20261208000001_hospitals_seed.sql"
)

# Several public Overpass servers: the main one is often busy.
ENDPOINTS = [
    "https://overpass-api.de/api/interpreter",
    "https://overpass.private.coffee/api/interpreter",
    "https://maps.mail.ru/osm/tools/overpass/api/interpreter",
]

# Hospitals (both common tags) inside the Dhaka District boundary. "out
# center" gives buildings (ways) a single point.
QUERY = """
[out:json][timeout:120];
area["boundary"="administrative"]["name:en"="Dhaka District"]->.a;
(
  nwr["amenity"="hospital"](area.a);
  nwr["healthcare"="hospital"](area.a);
);
out center tags;
"""

DISTRICT = "Dhaka"
MAX_NAME = 200  # maxHospitalLength in lib/utils/request_rules.dart
MAX_AREA = 100

# Rough box around Dhaka District. Points outside are bad data.
LAT_MIN, LAT_MAX = 23.4, 24.1
LNG_MIN, LNG_MAX = 89.9, 90.6

IS_HOSPITAL = re.compile(r"hospital|medical college|হাসপাতাল", re.IGNORECASE)

# Names that are not a hospital a donor should walk to. Each rule is
# (reason shown in the report, pattern, whether "hospital" in the name
# saves it). "Paramount Hospital And Diagnostic Center" is a hospital;
# "Central Veterinary Hospital" and "X Hospital Emergency Department" are
# not places to pick.
NAME_RULES = [
    ("pharmacy", re.compile(
        r"\b(pharmacy|phermacy|pharma\w*|medicine?s? corner|medical hall|"
        r"drug\w*)\b", re.IGNORECASE), True),
    ("dental", re.compile(r"\b(dental|dentist\w*)\b", re.IGNORECASE), False),
    ("veterinary", re.compile(r"\b(vet|veterinary)\b", re.IGNORECASE), False),
    ("homeopathy or hijama", re.compile(
        r"\b(homio\w*|homeo\w*|homoeo\w*|hijama)\b", re.IGNORECASE), False),
    # "Square hospital Consultation and Diagnostic centre": a branch for
    # tests and doctor visits, not the hospital, even though it says so.
    ("consultation and diagnostic centre", re.compile(
        r"\b(consultation\s*(and|&)\s*diagnostic|"
        r"diagnostic\s*(and|&)\s*consultation)\b", re.IGNORECASE), False),
    ("lab or diagnostic centre", re.compile(
        r"\b(diagnostic|diagnostics|diagonistic|diagnosis|lab|laboratory|"
        r"digi ?lab|imaging)\b|ডায়াগনস্টিক", re.IGNORECASE), True),
    ("clinic, chamber or health centre", re.compile(
        r"\b(clinic|chamber|consultation|physiotherapy|"
        r"health cent(?:er|re))\b", re.IGNORECASE), True),
    ("part of a hospital", re.compile(
        r"\b(department|dept|unit|ward|opd|icu|outdoor|block|building|"
        r"buding|bldg|"
        r"help ?desk|information cent(?:er|re)|ambulance|field office|"
        r"head office|supply chain|vaccination)\b", re.IGNORECASE), False),
]

# Entries no name rule can catch: a person's name, a street, a stray word.
# Checked by hand on 8 Dec 2026.
EXCLUDED_OSM_IDS = {
    "way/323785711": "a person's name (Md Khayrul Islam)",
    "node/4532130990": 'just the word "English"',
    "node/12055114749": "a street (Atish diponkor sarak)",
    "node/1936362153": 'just "Popular": hospital or diagnostic branch unclear',
}

# Words that don't tell two hospitals apart, left out when comparing.
FILLER_WORDS = {
    "hospital", "hospitals", "ltd", "limited", "pvt", "private", "plc",
    "the", "and", "of", "dhaka", "bd", "bangladesh",
}

BENGALI = re.compile(r"[\u0980-\u09ff]")
LATIN = re.compile(r"[A-Za-z]")

OSM_ID = re.compile(r"(node|way|relation)/[0-9]{1,20}")  # use fullmatch

NEAR_METRES = 300  # entries this close with similar names are duplicates
SAME_NAME_METRES = 1000  # same name further apart: a branch, kept
# A Bengali-only entry is the twin of the nearest English entry when
# that one is this close (or anywhere within NEAR_METRES when OSM gives it
# the same Bengali name).
BENGALI_TWIN_METRES = 50
SIMILAR_WORD = 0.7  # difflib ratio for "the same word with a typo"


# ---- Safe SQL ------------------------------------------------------------


def clean_text(value, max_length):
    """OSM text made safe to show: control and format characters removed
    (newlines, NUL, bidi marks), spaces collapsed, trimmed, cut to
    max_length. Returns None when nothing is left."""
    if not isinstance(value, str):
        return None
    kept = []
    for ch in value:
        category = unicodedata.category(ch)
        if category in ("Cc", "Cf", "Zl", "Zp", "Cs", "Co", "Cn"):
            kept.append(" ")  # a removed newline still separates words
        else:
            kept.append(ch)
    text = re.sub(r"\s+", " ", "".join(kept)).strip()
    text = text[:max_length].strip()
    return text or None


def sql_text(value, max_length):
    """A standard SQL string literal ('...' with ' doubled), or null.

    Postgres has standard_conforming_strings on, so a backslash inside
    '...' is an ordinary character. Doubling the single quote is the only
    escape needed, and clean_text has already removed NUL and newlines."""
    text = clean_text(value, max_length)
    if text is None:
        return "null"
    return "'" + text.replace("'", "''") + "'"


def checked_coordinate(value, low, high):
    """value as a float if it is a finite number in [low, high], else None."""
    if isinstance(value, bool) or not isinstance(value, (int, float, str)):
        return None
    try:
        number = float(value)
    except ValueError:
        return None
    if not math.isfinite(number) or not low <= number <= high:
        return None
    return number


def sql_number(number):
    """A checked float written with 7 decimals (about 1 cm)."""
    return f"{number:.7f}"


def self_test():
    """Fails loudly if the escaping or the checks are wrong."""
    cases = [
        ("St. Mary's Hospital", "'St. Mary''s Hospital'"),
        ("'); drop table x; --", "'''); drop table x; --'"),
        ("Line\nbreak\x00Hospital", "'Line break Hospital'"),
        ("Back\\slash Hospital", "'Back\\slash Hospital'"),
        ("  \t ", "null"),
        (None, "null"),
        (42, "null"),
        ("Bidi\u202eHospital", "'Bidi Hospital'"),
        ("x" * 300, "'" + "x" * MAX_NAME + "'"),
    ]
    for raw, expected in cases:
        got = sql_text(raw, MAX_NAME)
        assert got == expected, f"sql_text({raw!r}) = {got!r}, want {expected!r}"

    assert checked_coordinate(23.75, LAT_MIN, LAT_MAX) == 23.75
    assert checked_coordinate("23.75", LAT_MIN, LAT_MAX) == 23.75
    assert checked_coordinate(22.0, LAT_MIN, LAT_MAX) is None  # outside
    assert checked_coordinate(float("nan"), LAT_MIN, LAT_MAX) is None
    assert checked_coordinate("nan", LAT_MIN, LAT_MAX) is None
    assert checked_coordinate("1; drop", LAT_MIN, LAT_MAX) is None
    assert checked_coordinate(True, LAT_MIN, LAT_MAX) is None
    assert checked_coordinate(None, LAT_MIN, LAT_MAX) is None

    assert tidy_name("Lalmatia Shishu Hospital, Hospital") == (
        "Lalmatia Shishu Hospital", "")
    assert tidy_name("Padma General Hospital, Sonargaon Road, Dhaka") == (
        "Padma General Hospital", "Sonargaon Road, Dhaka")
    assert tidy_name("Comfort Hospital;Comfort Diagnostic Center") == (
        "Comfort Hospital", "")
    assert tidy_name("Asia Hospital(এসিয়া হাসপাতাল)") == ("Asia Hospital", "")
    assert tidy_name("Mukul Dental Clinic, Hospital, Green Road, Dhaka") == (
        "Mukul Dental Clinic", "Green Road, Dhaka")
    assert tidy_name("Gono Hospital গণ হাসপাতাল") == ("Gono Hospital", "")
    assert tidy_name("গণ হাসপাতাল") == ("গণ হাসপাতাল", "")
    assert tidy_name("Ahmed, Rahman & Sons Hospital") == (
        "Ahmed, Rahman & Sons Hospital", "")

    # Name rules: what goes, and real hospitals that must stay.
    assert name_rule("Rahman Phermacy") == "pharmacy"
    assert name_rule("Bismillah Medicin Corner") == "pharmacy"
    assert name_rule("City Dentist") == "dental"
    assert name_rule("Central Veterinary Hospital") == "veterinary"
    assert name_rule("Homio Care Hospital") == "homeopathy or hijama"
    assert name_rule("DigiLab") == "lab or diagnostic centre"
    assert name_rule("Asgar Ali Hospital Emergency Department") == (
        "part of a hospital")
    assert name_rule("Islami Bank Hospital Buding 5") == "part of a hospital"
    assert name_rule("Square hospital extension bldg") == "part of a hospital"
    assert name_rule("Square hospital Consultation and Diagnostic centre") == (
        "consultation and diagnostic centre")
    for name in ["Dhaka Medical College Hospital", "Square Hospital",
                 "Evercare Hospital Dhaka", "United Hospital",
                 "Labaid Specialized Hospital", "Ibn Sina Medical College Hospital",
                 "BIRDEM General Hospital", "Popular Medical College Hospital",
                 "Paramount Hospital And Diagnostic Center",
                 "Bangabandhu Sheikh Mujib Medical University"]:
        assert name_rule(name) is None, name

    # Near-duplicates.
    assert similar_names("Asgar Ali Hospital", "Ali Asgar Hospital")
    assert similar_names("Uttara Cresent", "Uttara Cresent Hospital")
    assert similar_names("Combind Care", "Combined Care Hospital LTD")
    assert not similar_names("Labaid Specialized Hospital",
                             "Labaid Cardiac Hospital")
    assert not similar_names("Hospital", "Hospital Ltd")  # nothing left
    assert not similar_names("Khidmah Eye Hospital", "Hikmah Eye Hospital")
    assert not similar_names("Labaid Hospital", "Labaid Cardiac Hospital")
    assert similar_names("Shahid Sohrawardy Medical College and Hospital",
                         "Shaheed Suhrawardi Medical College Hospital")

    assert OSM_ID.fullmatch("node/123")
    assert OSM_ID.fullmatch("way/456")
    assert not OSM_ID.fullmatch("way/45'6")
    assert not OSM_ID.fullmatch("area/1")
    assert not OSM_ID.fullmatch("node/1\n")
    print("self-test passed")


# ---- Fetch ---------------------------------------------------------------


def fetch(path):
    """Downloads the raw OSM JSON to path, retrying with backoff."""
    body = urllib.parse.urlencode({"data": QUERY}).encode()
    wait = 5
    for attempt in range(1, 7):
        for url in ENDPOINTS:
            try:
                request = urllib.request.Request(
                    url, data=body, headers={"User-Agent": "reddify-seed-script"}
                )
                with urllib.request.urlopen(request, timeout=180) as response:
                    data = response.read()
                json.loads(data)  # make sure it is JSON, not an error page
                with open(path, "wb") as file:
                    file.write(data)
                print(f"saved {len(data)} bytes from {url}")
                return
            except Exception as error:  # noqa: BLE001 - try the next server
                print(f"attempt {attempt} {url}: {error}")
        time.sleep(wait)
        wait *= 2
    sys.exit("every Overpass server failed; try again later")


# ---- Clean ---------------------------------------------------------------


def dhaka_areas():
    """The dhakaAreas list from constants.dart, so the app and the seed
    use the same area names."""
    with open(CONSTANTS, encoding="utf-8") as file:
        source = file.read()
    block = re.search(r"dhakaAreas = \[(.*?)\];", source, re.DOTALL).group(1)
    return sorted(set(re.findall(r"'([^']+)'", block)))


def tidy_name(name):
    """Fixes common OSM naming slips. Returns (name, rest): rest is any
    address that was glued on after a comma (used to find the area).

    "Lalmatia Shishu Hospital, Hospital" -> "Lalmatia Shishu Hospital"
    "Padma General Hospital, Sonargaon Road, Dhaka"
        -> ("Padma General Hospital", "Sonargaon Road, Dhaka")
    """
    # "A;B" is OSM's way of listing two values: keep the first.
    name = name.split(";")[0].strip()
    # "Name(বাংলা নাম)": the Bengali repeat makes the picker row too long.
    name = re.sub(r"\s*\([^)]*[\u0980-\u09ff][^)]*\)\s*$", "", name)
    # "English name বাংলা নাম": keep the English part.
    if re.search(r"[A-Za-z]", name):
        name = re.sub(r"\s+[\u0980-\u09ff][\u0980-\u09ff\s.,&]*$", "", name)
    # "Name, Hospital[, address]": an import that put the tag in the name.
    # The ", Hospital" isn't part of the name; anything after it is the
    # address.
    parts = re.split(r",\s*hospital\s*(?:,|$)", name, maxsplit=1,
                     flags=re.IGNORECASE)
    if len(parts) == 2:
        return parts[0].strip(), parts[1].strip()
    first, comma, rest = name.partition(",")
    # Only cut when the first part already names a hospital; otherwise the
    # comma may belong to the real name.
    if comma and IS_HOSPITAL.search(first):
        return first.strip(), rest.strip()
    return name.strip(), ""


def core_key(name):
    """The words that identify a hospital, sorted, so word order and
    filler don't matter:
    "Asgar Ali Hospital" and "Ali Asgar Hospital" -> "ali asgar";
    "Uttara Cresent" and "Uttara Cresent Hospital" -> "cresent uttara"."""
    name = name.lower().replace("&", " and ")
    words = re.sub(r"[^\w\s]", " ", name).split()
    return " ".join(sorted(w for w in words if w not in FILLER_WORDS))


def similar_words(a, b):
    """Two words that are the same word with a typo: same first letter
    and mostly the same letters. "combind"/"combined" and
    "shahid"/"shaheed" pass; "khidmah"/"hikmah" (two hospitals) don't."""
    if a == b:
        return True
    return (a[0] == b[0]
            and difflib.SequenceMatcher(None, a, b).ratio() >= SIMILAR_WORD)


def similar_names(a, b):
    """True for the same hospital written two ways:
    * the same words in any order, ignoring filler ("Ali Asgar Hospital" /
      "Asgar Ali Hospital", "Uttara Cresent" / "Uttara Cresent Hospital");
    * one name's words all inside the other's, at least two of them
      ("Green Life Medical College" / "... College Hospital");
    * the same number of words, each pair a typo of the other
      ("Combind Care" / "Combined Care Hospital LTD")."""
    words_a, words_b = core_key(a).split(), core_key(b).split()
    if not words_a or not words_b:
        return False
    if words_a == words_b:
        return True
    smaller, larger = sorted((set(words_a), set(words_b)), key=len)
    if len(smaller) >= 2 and smaller <= larger:
        return True
    if len(words_a) != len(words_b):
        return False
    return all(similar_words(x, y) for x, y in zip(words_a, words_b))


def name_variants(tags):
    """Every name OSM records for a place (any language), cleaned, for
    matching a Bengali-only entry to its English twin."""
    keys = ("name", "name:bn", "name:en", "alt_name", "official_name")
    return {v for v in (clean_text(tags.get(k), MAX_NAME) for k in keys) if v}


def name_rule(name):
    """The reason [name] isn't a hospital to pick, or None."""
    says_hospital = bool(IS_HOSPITAL.search(name))
    for reason, pattern, hospital_saves in NAME_RULES:
        if pattern.search(name) and not (hospital_saves and says_hospital):
            return reason
    return None


def bengali_twin(row, kept):
    """The English entry a Bengali-only entry duplicates, or None.

    Names in two scripts can't be compared letter by letter, so: an
    English entry nearby whose own OSM names include this Bengali name;
    otherwise the nearest English entry, if it is almost on the same spot.
    """
    english = [o for o in kept if LATIN.search(o["name"])]
    for other in english:
        if (row["variants"] & other["variants"]
                and metres_between(row, other) <= NEAR_METRES):
            return other
    if not english:
        return None
    nearest = min(english, key=lambda o: metres_between(row, o))
    if metres_between(row, nearest) <= BENGALI_TWIN_METRES:
        return nearest
    return None


def preference(row):
    """Which of two duplicates to keep: an English name, one that says
    hospital, a mapped building over a single point, more details."""
    name = row["name"]
    return (
        bool(LATIN.search(name)),
        bool(IS_HOSPITAL.search(name)),
        not name.isupper(),  # "Ibn Sina Hospital" over "IBN SINA HOSPITAL"
        row["is_way"],
        row["tag_count"],
    )


def metres_between(a, b):
    """Straight-line distance, good enough across a city."""
    lat = math.radians((a["lat"] + b["lat"]) / 2)
    dy = (a["lat"] - b["lat"]) * 111_320
    dx = (a["lng"] - b["lng"]) * 111_320 * math.cos(lat)
    return math.hypot(dx, dy)


def area_of(tags, areas, extra=""):
    """A dhakaAreas name found in the address tags (or in extra, an
    address cut off the name), else the cleaned suburb tag, else None."""
    keys = ("addr:suburb", "addr:district", "addr:city", "addr:street")
    for raw in [tags.get(key) for key in keys] + [extra]:
        value = clean_text(raw, MAX_AREA)
        if not value:
            continue
        for area in areas:
            if re.search(rf"\b{re.escape(area)}\b", value, re.IGNORECASE):
                return area
    suburb = clean_text(tags.get("addr:suburb"), MAX_AREA)
    junk = ("dhaka", "dhaka city", "n/a", "na", "none", "-")
    # A real place name has letters; "N/A", "-" or "1207" isn't one.
    if suburb and suburb.lower() not in junk and re.search(r"[^\W\d_]{3}", suburb):
        return suburb
    return None


def clean(elements):
    """Turns raw OSM elements into seed rows. Returns (rows, dropped):
    dropped maps each reason to the names dropped for it."""
    areas = dhaka_areas()
    dropped = {}

    def drop(reason, name="(no name)"):
        dropped.setdefault(reason, []).append(name)

    candidates = []
    for element in elements:
        if not isinstance(element, dict):
            drop("not an object")
            continue
        tags = element.get("tags") or {}
        if not isinstance(tags, dict):
            drop("bad tags")
            continue
        osm_id = f"{element.get('type')}/{element.get('id')}"
        if not OSM_ID.fullmatch(osm_id):
            drop("bad osm id")
            continue
        point = element if "lat" in element else element.get("center") or {}
        lat = checked_coordinate(point.get("lat"), LAT_MIN, LAT_MAX)
        lng = checked_coordinate(point.get("lon"), LNG_MIN, LNG_MAX)
        if lat is None or lng is None:
            drop("coordinates missing or outside Dhaka")
            continue
        name = clean_text(tags.get("name:en"), MAX_NAME) or clean_text(
            tags.get("name"), MAX_NAME
        )
        if name:
            name, address = tidy_name(name)
        if not name:
            drop("no name")
            continue
        if osm_id in EXCLUDED_OSM_IDS:
            drop("excluded by hand", f"{name} ({EXCLUDED_OSM_IDS[osm_id]})")
            continue
        reason = name_rule(name)
        if reason:
            drop(reason, name)
            continue
        candidates.append(
            {
                "osm_id": osm_id,
                "name": name,
                # The name last: "Mohammadpur ..." names its area too.
                "area": area_of(tags, areas, address + " | " + name),
                "lat": lat,
                "lng": lng,
                "is_way": element.get("type") != "node",
                "tag_count": len(tags),
                "variants": name_variants(tags),
            }
        )

    # Same OSM object twice (it matched both tags).
    unique = {}
    for row in candidates:
        unique.setdefault(row["osm_id"], row)
    # The preferred entry of each duplicate group comes first and is kept.
    candidates = sorted(unique.values(), key=preference, reverse=True)

    kept = []
    for row in candidates:
        twin = None
        for other in kept:
            distance = metres_between(row, other)
            same_name = core_key(row["name"]) == core_key(other["name"])
            if (same_name and distance <= SAME_NAME_METRES) or (
                distance <= NEAR_METRES and similar_names(row["name"], other["name"])
            ):
                twin = other
                break
        if twin:
            drop("duplicate", f"{row['name']}  (kept: {twin['name']})")
            continue

        # English names sort first, so all of them are in `kept` by now.
        if not LATIN.search(row["name"]):
            twin = bengali_twin(row, kept)
            if twin:
                drop("Bengali duplicate of a nearby English entry",
                     f"{row['name']}  (kept: {twin['name']})")
                continue
        kept.append(row)

    kept.sort(key=lambda r: r["name"].lower())
    return kept, dropped


# ---- Write ---------------------------------------------------------------

HEADER = """\
-- Reddify: hospitals in Dhaka district (seed for 20261208000000_hospitals.sql)
--
-- GENERATED by tool/fetch_hospitals.py from OpenStreetMap. Don't edit by
-- hand: rerun the script. Run in the Supabase SQL Editor after the
-- hospitals migration. Safe to run again: rows are matched on osm_id.
--
-- Hospital data (c) OpenStreetMap contributors, available under the Open
-- Database License (ODbL): https://www.openstreetmap.org/copyright
-- The app shows this attribution under the hospital picker.
--
-- {count} hospitals.

insert into public.hospitals
  (osm_id, name, area, district, latitude, longitude)
values
"""

FOOTER = """\
on conflict (osm_id) do update set
  name = excluded.name,
  area = excluded.area,
  district = excluded.district,
  latitude = excluded.latitude,
  longitude = excluded.longitude;
"""


def build(path):
    self_test()
    # Bengali names would crash printing on a Windows console otherwise.
    sys.stdout.reconfigure(encoding="utf-8")
    with open(path, encoding="utf-8") as file:
        raw = json.load(file)
    elements = raw.get("elements") if isinstance(raw, dict) else None
    if not isinstance(elements, list):
        sys.exit("no 'elements' list in the file")

    rows, dropped = clean(elements)
    if not rows:
        sys.exit("no hospitals left after cleaning")

    values = []
    for row in rows:
        values.append(
            "  ("
            + ", ".join(
                [
                    sql_text(row["osm_id"], 40),
                    sql_text(row["name"], MAX_NAME),
                    sql_text(row["area"], MAX_AREA),
                    sql_text(DISTRICT, 50),
                    sql_number(row["lat"]),
                    sql_number(row["lng"]),
                ]
            )
            + ")"
        )
    sql = HEADER.format(count=len(rows)) + ",\n".join(values) + "\n" + FOOTER
    with open(OUTPUT, "w", encoding="utf-8", newline="\n") as file:
        file.write(sql)

    print(f"raw elements: {len(elements)}")
    for reason, names in sorted(dropped.items()):
        print(f"dropped ({reason}): {len(names)}")
    print(f"kept: {len(rows)} -> {os.path.relpath(OUTPUT, ROOT)}")
    # Every dropped name, so a person can check nothing important went.
    for reason, names in sorted(dropped.items()):
        print(f"\n== {reason} ({len(names)})")
        for name in sorted(names, key=str.lower):
            print(f"  {name}")
    print()
    with_area = sum(1 for r in rows if r["area"])
    print(f"with an area: {with_area}")
    print("sample:")
    step = max(1, len(rows) // 15)
    for row in rows[::step][:15]:
        print(f"  {row['name']} | {row['area'] or '-'} | "
              f"{row['lat']:.5f}, {row['lng']:.5f} | {row['osm_id']}")


def main(args):
    if args == ["--self-test"]:
        self_test()
    elif len(args) == 2 and args[0] == "fetch":
        fetch(args[1])
    elif len(args) == 2 and args[0] == "build":
        build(args[1])
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
