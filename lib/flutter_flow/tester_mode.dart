import 'package:flutter/foundation.dart' show kReleaseMode;

/// Version de test installée sur un téléphone en release :
/// `flutter run --release --dart-define=TESTER_MODE=true`.
/// Jamais définie pour l'App Store ni TestFlight.
const bool kTesterBuild = bool.fromEnvironment('TESTER_MODE');

/// Outils de test (raccourcis de l'onboarding, premium du paywall, boutons
/// du Profil) : en debug et profile, et dans une version de test.
const bool kTesterTools = !kReleaseMode || kTesterBuild;
