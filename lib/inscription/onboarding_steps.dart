/// Pages de l'onboarding, dans l'ordre du PageView de `InscriptionWidget`.
///
/// Le numéro d'une étape (`_model.etape`, `users.onboardstep`, la pastille
/// de test) est son `index` dans cette liste : pour ajouter un écran, on
/// insère sa valeur ici à la bonne place et sa page au même rang dans le
/// PageView ; les étapes suivantes se décalent toutes seules.
///
/// La progression enregistrée sur le téléphone stocke ces numéros : après un
/// changement d'ordre, augmenter [kOnboardingStepsVersion] et garder l'ancien
/// ordre pour retrouver les étapes par leur nom (voir [onboardingStepFromV3]
/// et `_restoreProgress`). L'état du bouton « Continuer » à l'arrivée sur
/// chaque étape est défini dans `_onArrive`.
enum OnboardingStep {
  welcome, // Carrousel de présentation
  discoverySource, // Comment as-tu entendu parler de Phil'O ?
  gender, // Quel est ton genre ?
  firstName, // Comment veux-tu être appelé ?
  age, // Tu as quel âge ?
  relationship, // Situation relationnelle
  job, // Situation professionnelle
  religion, // Es-tu religieux ?
  zodiac, // Quel est ton signe astrologique ?
  greeting, // Bienvenue, <prénom>
  stuck, // Impression de ne pas réussir à avancer ?
  stuckFeeling, // Ce que tu ressens à l'idée de ne jamais avancer
  triedToChange, // As-tu déjà essayé d'évoluer ?
  methods, // Quelle méthode as-tu déjà utilisée ?
  methodsOutcome, // Et qu'est-ce qu'il s'est passé ?
  reassurance, // Tu n'es pas seul·e (réassurance)
  dailyFeeling, // Comment aimerais-tu te sentir chaque jour ?
  priority, // Que voudrais-tu améliorer en priorité ?
  understood, // C'est très clair, <prénom>
  comparison, // Avec ou sans Phil'O
  howToUse, // Pour te montrer comment utiliser Phil'O
  breathing, // Exercice de respiration
  afterBreathing, // Comment te sens-tu après cette expérience ?
  progressChart, // Cultive un esprit plus serein en 30 jours (graphique)
  topics, // Quels sujets t'intéressent ?
  theme, // Avec quel thème souhaites-tu commencer ?
  notificationSettings, // Combien d'affirmations par jour, de quelle heure à quelle heure
  notificationPermission, // Autorise-nous à te rappeler l'essentiel
  streakDay1, // Jour 1, ton évolution commence aujourd'hui
  goals, // Quels sont tes objectifs aujourd'hui ?
  determination, // Ta détermination
  study, // Statistique d'étude
  plan, // On prépare ton plan
  encouragement, // Allez <prénom>
  dailyAffirmations, // Tu recevras des affirmations
  commitment, // Faisons un engagement
  socialProof, // + 87 % des utilisateurs
  offer, // Nous t'offrons 7 jours gratuits
  trialReminder, // On te prévient 2 jours avant la fin de ton essai
  paywall, // Comment fonctionne l'essai gratuit ?
  afterPurchase, // Après l'achat, entrée dans l'app
  limitedAccess, // Ancien paywall en accès limité
}

/// Version de la numérotation des étapes, enregistrée avec la progression.
/// 2 : ajout de [OnboardingStep.comparison].
/// 3 : ajout de [OnboardingStep.progressChart].
/// 4 : nouvel ordre (questions, réassurance, puis Phil'O comme solution),
///     ajout de [OnboardingStep.reassurance], suppression de la question
///     « Qu'est-ce que tu aimerais changer grâce à Phil'O ? » (doublon).
/// 5 : suppression de « Décris-nous ta vision idéale » ; la progression
///     enregistre désormais aussi le nom de l'étape.
const kOnboardingStepsVersion = 5;

/// Étapes supprimées : on reprend à l'étape qui les suivait.
const _removedSteps = {
  'changeWish': OnboardingStep.determination,
  'idealVision': OnboardingStep.understood,
};

/// Étape correspondant à un nom enregistré.
OnboardingStep onboardingStepFromName(String name) =>
    _removedSteps[name] ??
    OnboardingStep.values.asNameMap()[name] ??
    OnboardingStep.welcome;

/// Ordre des étapes en version 3, pour reprendre une progression
/// enregistrée avant la version 4.
const _stepsV3 = [
  'welcome',
  'discoverySource',
  'gender',
  'age',
  'firstName',
  'relationship',
  'job',
  'religion',
  'zodiac',
  'greeting',
  'stuck',
  'stuckFeeling',
  'idealVision',
  'dailyFeeling',
  'comparison',
  'priority',
  'understood',
  'howToUse',
  'breathing',
  'afterBreathing',
  'triedToChange',
  'methods',
  'methodsOutcome',
  'progressChart',
  'topics',
  'theme',
  'notificationSettings',
  'notificationPermission',
  'streakDay1',
  'goals',
  'changeWish',
  'determination',
  'study',
  'plan',
  'encouragement',
  'dailyAffirmations',
  'commitment',
  'socialProof',
  'offer',
  'trialReminder',
  'paywall',
  'afterPurchase',
  'limitedAccess',
];

/// Étape (version actuelle) correspondant à un numéro de la version 3.
OnboardingStep onboardingStepFromV3(int index) {
  if (index < 0 || index >= _stepsV3.length) {
    return OnboardingStep.welcome;
  }
  return onboardingStepFromName(_stepsV3[index]);
}

/// Ordre des étapes en version 4.
const _stepsV4 = [
  'welcome',
  'discoverySource',
  'gender',
  'firstName',
  'age',
  'relationship',
  'job',
  'religion',
  'zodiac',
  'greeting',
  'stuck',
  'stuckFeeling',
  'triedToChange',
  'methods',
  'methodsOutcome',
  'reassurance',
  'dailyFeeling',
  'priority',
  'idealVision',
  'understood',
  'comparison',
  'howToUse',
  'breathing',
  'afterBreathing',
  'progressChart',
  'topics',
  'theme',
  'notificationSettings',
  'notificationPermission',
  'streakDay1',
  'goals',
  'determination',
  'study',
  'plan',
  'encouragement',
  'dailyAffirmations',
  'commitment',
  'socialProof',
  'offer',
  'trialReminder',
  'paywall',
  'afterPurchase',
  'limitedAccess',
];

/// Étape (version actuelle) correspondant à un numéro de la version 4.
OnboardingStep onboardingStepFromV4(int index) =>
    index < 0 || index >= _stepsV4.length
        ? OnboardingStep.welcome
        : onboardingStepFromName(_stepsV4[index]);
