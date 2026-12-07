import 'package:flutter/material.dart';

import '../../models/enums.dart';
import '../../models/guide_step.dart';
import '../../utils/eligibility.dart';

// Fixed text for the Donation guide tab of the Articles screen. Kept here
// (not in the screen file) so the wording can be edited without touching
// layout code.
//
// It is fixed app copy, not data from a database, so it lives next to the
// screen instead of behind a repository (like screens/home/home_content.dart).
//
// The advice is general guidance for healthy adults. It never replaces
// what the staff at the blood centre say.

/// The note shown above the guide.
const String guideDisclaimer =
    'General advice for healthy adults. Always follow the instructions of '
    'the staff at the blood centre or hospital, and ask them if you are '
    'not sure.';

/// Every tip, grouped by [GuidePhase] when shown (before first, then after).
const List<GuideStep> donationGuide = [
  // ---- Before you donate ----
  GuideStep(
    phase: GuidePhase.before,
    advice: GuideAdvice.doThis,
    icon: Icons.restaurant,
    title: 'Eat a healthy meal',
    description:
        'Have a meal in the hours before you give blood. Foods with iron, '
        'such as lean meat, eggs, beans and leafy greens, are a good '
        'choice. Do not donate on an empty stomach.',
  ),
  GuideStep(
    phase: GuidePhase.before,
    advice: GuideAdvice.doThis,
    icon: Icons.water_drop_outlined,
    title: 'Drink plenty of water',
    description:
        'Drink extra water or other drinks without alcohol on the day you '
        'donate. Being well hydrated helps you feel better afterwards.',
  ),
  GuideStep(
    phase: GuidePhase.before,
    advice: GuideAdvice.doThis,
    icon: Icons.bedtime_outlined,
    title: 'Sleep well',
    description:
        'Get a good night of sleep before you donate, so you are less '
        'likely to feel dizzy or tired.',
  ),
  GuideStep(
    phase: GuidePhase.before,
    advice: GuideAdvice.doThis,
    icon: Icons.badge_outlined,
    title: 'Bring ID and tell the staff about your health',
    description:
        'Bring an ID. Tell the staff about any medicines you take and any '
        'recent illness, travel or surgery.',
  ),
  GuideStep(
    phase: GuidePhase.before,
    advice: GuideAdvice.avoid,
    icon: Icons.thermostat_outlined,
    title: 'Do not donate when you are unwell',
    description:
        'If you have a fever, cough, cold or infection, or have recently '
        'had dengue, wait until you have fully recovered. Ask the blood '
        'centre when it is safe to donate.',
  ),
  GuideStep(
    phase: GuidePhase.before,
    advice: GuideAdvice.avoid,
    icon: Icons.no_drinks_outlined,
    title: 'Avoid alcohol',
    description:
        'Do not drink alcohol on the day you donate. It can dry you out '
        'and make you feel faint.',
  ),
  GuideStep(
    phase: GuidePhase.before,
    advice: GuideAdvice.doThis,
    icon: Icons.event_repeat,
    title: 'Check your waiting time',
    description:
        'Wait long enough since your last donation: $maleWaitingDays days '
        'for men, $otherWaitingDays days for women and others. Your '
        'Dashboard shows when you can give again.',
  ),

  // ---- After you donate ----
  GuideStep(
    phase: GuidePhase.after,
    advice: GuideAdvice.doThis,
    icon: Icons.event_seat_outlined,
    title: 'Rest for a few minutes',
    description:
        'Stay seated for 10 to 15 minutes after you donate, and have a '
        'drink and a light snack before you leave.',
  ),
  GuideStep(
    phase: GuidePhase.after,
    advice: GuideAdvice.doThis,
    icon: Icons.local_drink_outlined,
    title: 'Drink extra fluids',
    description:
        'Drink more water or juice than usual for the next day or two, to '
        'replace the fluid you gave.',
  ),
  GuideStep(
    phase: GuidePhase.after,
    advice: GuideAdvice.doThis,
    icon: Icons.healing_outlined,
    title: 'Look after the bandage',
    description:
        'Keep the bandage on for a few hours. If the needle spot bleeds, '
        'press on it firmly and raise your arm until it stops.',
  ),
  GuideStep(
    phase: GuidePhase.after,
    advice: GuideAdvice.avoid,
    icon: Icons.fitness_center,
    title: 'Skip heavy lifting and hard exercise',
    description:
        'For the rest of the day, avoid heavy lifting and hard exercise, '
        'especially with the arm you donated from.',
  ),
  GuideStep(
    phase: GuidePhase.after,
    advice: GuideAdvice.avoid,
    icon: Icons.no_drinks_outlined,
    title: 'Avoid alcohol for now',
    description:
        'Do not drink alcohol for the rest of the day, and wait until you '
        'feel completely well.',
  ),
  GuideStep(
    phase: GuidePhase.after,
    advice: GuideAdvice.doThis,
    icon: Icons.airline_seat_flat_outlined,
    title: 'If you feel dizzy, lie down',
    description:
        'Sit or lie down with your legs raised until the feeling passes. '
        'Do not stand up quickly, and do not drive until you feel well.',
  ),
  GuideStep(
    phase: GuidePhase.after,
    advice: GuideAdvice.doThis,
    icon: Icons.medical_services_outlined,
    title: 'Get help if something feels wrong',
    description:
        'Contact the blood centre or a doctor if you feel unwell later, '
        'get a fever, or your arm swells, bruises badly or stays painful.',
  ),
  GuideStep(
    phase: GuidePhase.after,
    advice: GuideAdvice.doThis,
    icon: Icons.playlist_add_check,
    title: 'Record your donation in Reddify',
    description:
        'Use Add donation on your Dashboard, so Reddify shows your '
        'waiting time and your total donations.',
  ),
];
