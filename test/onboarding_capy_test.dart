import 'package:flutter_test/flutter_test.dart';
import 'package:phil_o/components/capy/onboarding.dart';
import 'package:phil_o/inscription/onboarding_steps.dart';

void main() {
  test('onboarding : les étapes gardent leur ordre et leur version', () {
    // Le dessin capybara ne change ni l'ordre ni le nombre des étapes : la
    // progression enregistrée des utilisateurs actuels reste lisible.
    expect(kOnboardingStepsVersion, 8);
    expect(OnboardingStep.values.length, 42);
    expect(OnboardingStep.welcome.index, 0);
    expect(OnboardingStep.paywall.index, 39);
    expect(OnboardingStep.limitedAccess.index, 41);
  });

  test('permission : sur la maquette, Phil’ est à la place du prototype', () {
    final p = OnbPermis.pose(844.0);
    expect(p.s, 0.96);
    expect(p.y, 844.0 * 0.5 - 60.0);
  });

  test('permission : Phil’ tient entre la notification et les boutons', () {
    for (var h = 620.0; h <= 940.0; h += 10.0) {
      final p = OnbPermis.pose(h);
      // Jamais déformé : une seule échelle, et il reste assez grand.
      expect(p.s, inInclusiveRange(0.6, 0.96), reason: 'hauteur $h');
      // Ses pieds au-dessus du bouton « Oui, avec plaisir ».
      expect(p.y + 308.0 * p.s, lessThanOrEqualTo(h - 24.0 - 122.0),
          reason: 'hauteur $h');
    }
  });

  test('courbe : Phil’ reste posé sur la carte', () {
    expect(OnbCourbe.pose(844.0).y, 844.0 * 0.5 - 222.0);
    // Écran court : la carte remonte, et lui avec.
    expect(OnbCourbe.pose(673.0).y, lessThan(673.0 * 0.5 - 222.0));
  });
}
