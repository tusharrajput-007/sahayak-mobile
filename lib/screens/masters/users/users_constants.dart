import 'package:sahayak_mobile/models/option.dart';

const kUsersResource = 'users';
const kUserDisableText =
    'They will be logged out at once and cannot log in until enabled again.';

/// Languages for messages to a user.
const kLanguages = [
  Option('en', 'English'),
  Option('hi', 'Hindi'),
  Option('as', 'Assamese'),
  Option('bn', 'Bengali'),
  Option('gu', 'Gujarati'),
  Option('or', 'Odia'),
  Option('ta', 'Tamil'),
  Option('ur', 'Urdu'),
];

/// Roles that work in blocks and villages; only their form shows the villages.
const kVillageRoles = {'Field User', 'Duty Officer'};

/// Letters needed before villages are searched.
const kVillageSearchMin = 2;

/// States shown on a user before "+N".
const kMaxUserStates = 2;

const kUserNameLength = 150;
const kPasswordMinLength = 10;
const kPasswordMaxLength = 72;
