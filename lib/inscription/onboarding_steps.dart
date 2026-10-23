/// Pages de l'onboarding, dans l'ordre du PageView de `InscriptionWidget`.
///
/// Le numéro d'une étape (`_model.etape`, `users.onboardstep`, la pastille
/// de test) est son `index` dans cette liste : pour ajouter un écran, on
/// insère sa valeur ici à la bonne place et sa page au même rang dans le
/// PageView ; les étapes suivantes se décalent toutes seules.
///
/// La progression enregistrée sur le téléphone stocke ces numéros : après une
/// insertion, augmenter [kOnboardingStepsVersion] et décaler les anciens
/// numéros dans `_restoreProgress`.
enum OnboardingStep {
  welcome, // Carrousel de présentation
  discoverySource, // Comment as-tu entendu parler de Phil'O ?
  gender, // Quel est ton genre ?
  age, // Tu as quel âge ?
  firstName, // Comment veux-tu être appelé ?
  relationship, // Situation relationnelle
  job, // Situation professionnelle
  religion, // Es-tu religieux ?
  zodiac, // Quel est ton signe astrologique ?
  greeting, // Bienvenue, <prénom>
  stuck, // Impression de ne pas réussir à avancer ?
  stuckFeeling, // Ce que tu ressens à l'idée de ne jamais avancer
  idealVision, // Ta vision idéale pour toi-même
  dailyFeeling, // Comment aimerais-tu te sentir chaque jour ?
  comparison, // Avec ou sans Phil'O
  priority, // Que voudrais-tu améliorer en priorité ?
  understood, // C'est très clair, <prénom>
  howToUse, // Pour te montrer comment utiliser Phil'O
  breathing, // Exercice de respiration
  afterBreathing, // Comment te sens-tu après cette expérience ?
  triedToChange, // As-tu déjà essayé d'évoluer ?
  methods, // Quelle méthode as-tu déjà utilisée ?
  methodsOutcome, // Et qu'est-ce qu'il s'est passé ?
  progressChart, // Cultive un esprit plus serein en 30 jours (graphique)
  topics, // Quels sujets t'intéressent ?
  theme, // Avec quel thème souhaites-tu commencer ?
  notificationSettings, // Combien d'affirmations par jour, de quelle heure à quelle heure
  notificationPermission, // Autorise-nous à te rappeler l'essentiel
  streakDay1, // Jour 1, ton évolution commence aujourd'hui
  goals, // Quels sont tes objectifs aujourd'hui ?
  changeWish, // Ce que tu aimerais changer grâce à Phil'O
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
const kOnboardingStepsVersion = 3;
