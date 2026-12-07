import 'package:bloodbank/utils/link_launcher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('isWebLink', () {
    test('accepts an https address', () {
      expect(isWebLink('https://badhan.org/'), isTrue);
      expect(isWebLink('https://www.who.int/campaigns/x?y=1'), isTrue);
    });

    test('rejects plain http', () {
      expect(isWebLink('http://example.com'), isFalse);
    });

    test('rejects other kinds of link', () {
      expect(isWebLink('tel:01700000001'), isFalse);
      expect(isWebLink('file:///etc/passwd'), isFalse);
      expect(isWebLink('javascript:alert(1)'), isFalse);
    });

    test('rejects text that is not an address', () {
      expect(isWebLink(''), isFalse);
      expect(isWebLink('badhan.org'), isFalse);
      expect(isWebLink('https://'), isFalse);
    });
  });

  test('openWebLink refuses a link that is not https', () async {
    expect(await openWebLink('http://example.com'), isFalse);
    expect(await openWebLink('not a link'), isFalse);
  });
}
