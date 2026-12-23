import '/custom_code/phil_haptics.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/backend/delete_account.dart';
import '/components/feedback_prompt.dart';
import '/custom_code/widget_status.dart';
import '/components/hold_to_trigger.dart';
import '/components/onboarding_paywall.dart'
    show buildPremiumPaywall, showPaywallScreen;
import '/components/streak_week.dart';
import '/components/phil_style.dart';
import '/components/themepop_widget.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/tester_mode.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import '/inscription/intro_story.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'avantsettings_model.dart';
export 'avantsettings_model.dart';

/// Valeur renvoyée par le Profil (debug) pour rejouer l'introduction de la
/// première visite sur la page principale.
const kReplayIntroResult = 'replayIntro';

/// Create a Profile/Settings page for a daily affirmation app called I am,
/// calm minimalist design (cream #FAF7F2, lavender #7C6CF2, rounded 24).
///
/// Top: AppBar with title “I am” and close icon.
/// Premium banner card (dark navy) → “Try I am Premium – all categories,
/// affirmations, themes ad-free!”, with crystal illustration, tappable to
/// /premium.
/// Below: “Your streak” card showing 7-day progress (circle with number, days
/// Ven–Jeu, small dots, share icon).
/// Section title “PARAMÈTRES”.
/// List of items with icons and chevrons: Preferences → /preferences,
/// Followed topics → /topics, App icon → /app_icon, Reminders → /reminders,
/// Widgets → /widgets, Streak → /streak_details.
/// Scrollable layout, soft shadows, fade-in animation.
/// Touch actions navigate to routes.
/// Widget names: PremiumBanner, StreakCard, SettingsList, SettingsItem,
/// CloseButton.
class AvantsettingsWidget extends StatefulWidget {
  const AvantsettingsWidget({super.key});

  @override
  State<AvantsettingsWidget> createState() => _AvantsettingsWidgetState();
}

class _AvantsettingsWidgetState extends State<AvantsettingsWidget> {
  late AvantsettingsModel _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => AvantsettingsModel());
  }

  @override
  void dispose() {
    _model.maybeDispose();

    super.dispose();
  }

  Future<void> _openThemes() async {
    await showModalBottomSheet(
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      enableDrag: false,
      context: context,
      builder: (context) => Padding(
        padding: MediaQuery.viewInsetsOf(context),
        child: ThemepopWidget(),
      ),
    );
  }

  /// Debug : déconnecte le compte et rouvre l'onboarding depuis le début ;
  /// un nouveau compte anonyme est créé au premier écran.
  Future<void> _restartOnboarding() async {
    final router = GoRouter.of(context);
    Navigator.pop(context);
    router.prepareAuthEvent();
    await authManager.signOut();
    router.goNamed(InscriptionWidget.routeName);
  }

  /// « Supprimer mon compte » : après confirmation, efface les données et le
  /// compte, puis revient à l'accueil de l'onboarding.
  Future<void> _deleteAccount() async {
    PhilHaptics.mediumImpact();
    final confirmed = await showPhilConfirmDialog(
      context,
      title: 'Supprimer ton compte ?',
      message: 'Tes favoris, tes affirmations, ta série et tes préférences '
          'seront définitivement supprimés. Cette action est irréversible.\n\n'
          'Ton abonnement n\'est pas résilié automatiquement : gère-le dans '
          '${isiOS ? 'les réglages de ton compte Apple' : 'Google Play'}.',
      confirmLabel: 'Supprimer',
      destructive: true,
    );
    if (confirmed != true || !mounted) {
      return;
    }
    final router = GoRouter.of(context);
    router.prepareAuthEvent();
    final result = await deleteAccount();
    if (!mounted) {
      return;
    }
    if (result == DeleteAccountResult.deleted) {
      Navigator.pop(context);
      router.goNamed(InscriptionWidget.routeName);
      return;
    }
    await showPhilConfirmDialog(
      context,
      title: 'Suppression impossible',
      message: result == DeleteAccountResult.needsSignIn
          ? 'Pour ta sécurité, reconnecte-toi à ton compte puis réessaie.'
          : 'Vérifie ta connexion internet et réessaie.',
      confirmLabel: 'OK',
      cancelLabel: 'Fermer',
    );
  }

  /// Geste secret (appui de 3 s sur « Votre série ») : rejoue l'onboarding
  /// depuis le début, avec le même compte.
  Future<void> _replayOnboarding() async {
    PhilHaptics.heavyImpact();
    final router = GoRouter.of(context);
    final confirmed = await showPhilConfirmDialog(context,
        title: 'Revoir l\'introduction ?',
        message:
            'Tu vas reparcourir les écrans de bienvenue de Phil\'O depuis le début. Tes favoris, ta série et ton abonnement sont conservés.',
        confirmLabel: 'Recommencer');
    if (confirmed != true || !mounted) {
      return;
    }
    Navigator.pop(context);
    InscriptionWidget.replayRequested = true;
    router.goNamed(InscriptionWidget.routeName);
  }

  /// Test : ouvre l'introduction animée d'avant l'onboarding ; « Commencer »
  /// la referme.
  void _openIntroStory() {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (context) =>
          PhilIntroStory(onStart: () => Navigator.of(context).pop()),
    ));
  }

  void _openNotifications() {
    Navigator.pop(context);
    context.pushNamed(NotifpageWidget.routeName);
  }

  void _openPractice() {
    Navigator.pop(context);
    context.pushNamed(PratiqueWidget.routeName);
  }

  /// Ligne de la section « Paramètres » : carte blanche à ombre rose.
  Widget _settingsRow({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final theme = FlutterFlowTheme.of(context);
    return PhilCard(
      onTap: onTap,
      radius: 18.0,
      shadowOffset: 0.0,
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
      child: Row(
        children: [
          Container(
            width: 36.0,
            height: 36.0,
            decoration: const BoxDecoration(
              color: kPhilSoftPink,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: theme.action, size: 20.0),
          ),
          const SizedBox(width: 14.0),
          Expanded(
            child: Text(
              label,
              style: philBodyStyle(context, fontWeight: FontWeight.w600),
            ),
          ),
          const Icon(Icons.chevron_right_rounded,
              color: kPhilInactive, size: 24.0),
        ],
      ),
    );
  }

  /// Carte « Votre série » : nombre de jours et semaine en cours.
  Widget _streakCard() {
    final theme = FlutterFlowTheme.of(context);
    return PhilCard(
      shadowOffset: 0.0,
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            splashColor: Colors.transparent,
            focusColor: Colors.transparent,
            hoverColor: Colors.transparent,
            highlightColor: Colors.transparent,
            onTap: () async {
              context.pushNamed(NotifpageWidget.routeName);
            },
            // Un appui long n'ouvre pas la page (voir le geste ci-dessous).
            onLongPress: () {},
            // Geste secret : 3 s pour revoir l'onboarding.
            child: HoldToTrigger(
              onTrigger: _replayOnboarding,
              child: Text(
                'Votre série '.toUpperCase(),
                style: philTitleStyle(context, fontSize: 15.0),
              ),
            ),
          ),
          const SizedBox(height: 14.0),
          Row(
            children: [
              InkWell(
                splashColor: Colors.transparent,
                focusColor: Colors.transparent,
                hoverColor: Colors.transparent,
                highlightColor: Colors.transparent,
                onTap: () async {
                  context.pushNamed(InscriptionWidget.routeName);
                },
                child: Container(
                  width: 72.0,
                  height: 72.0,
                  decoration: BoxDecoration(
                    color: theme.action,
                    shape: BoxShape.circle,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AuthUserStreamWidget(
                        builder: (context) => InkWell(
                          splashColor: Colors.transparent,
                          focusColor: Colors.transparent,
                          hoverColor: Colors.transparent,
                          highlightColor: Colors.transparent,
                          onTap: () async {
                            context.pushNamed(NotifpageWidget.routeName);
                          },
                          child: Text(
                            valueOrDefault<String>(
                              valueOrDefault(
                                      currentUserDocument?.currentstreak, 0)
                                  .toString(),
                              '1',
                            ),
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 25.0,
                              fontWeight: FontWeight.w800,
                              height: 1.0,
                            ),
                          ),
                        ),
                      ),
                      AuthUserStreamWidget(
                        builder: (context) => Text(
                          valueOrDefault<String>(
                            valueOrDefault(
                                        currentUserDocument?.currentstreak, 0) >
                                    1
                                ? 'jours'
                                : 'jour',
                            'jour',
                          ),
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 11.0,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14.0),
              // Les 7 jours de la semaine en cours.
              const Expanded(child: StreakWeek()),
            ],
          ),
        ],
      ),
    );
  }

  /// Petit titre de section (« PARAMÈTRES »).
  Widget _sectionTitle(String label) => Text(
        label,
        style: philTitleStyle(context, fontSize: 14.0),
      );

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    // La feuille modale retire la marge du haut de MediaQuery : on reprend
    // celle de l'écran pour passer sous l'heure et la Dynamic Island.
    final topInset = MediaQueryData.fromView(View.of(context)).padding.top;

    return Container(
      color: theme.primary,
      child: StreamBuilder<UsersRecord>(
        stream: UsersRecord.getDocument(currentUserReference!),
        builder: (context, snapshot) {
          // Chargement du compte.
          if (!snapshot.hasData) {
            return Center(
              child: SizedBox(
                width: 50.0,
                height: 50.0,
                child: CircularProgressIndicator.adaptive(
                  valueColor: AlwaysStoppedAnimation<Color>(theme.action),
                ),
              ),
            );
          }

          return PageView(
            physics: const NeverScrollableScrollPhysics(),
            controller: _model.pageViewController ??=
                PageController(initialPage: 0),
            scrollDirection: Axis.horizontal,
            children: [
              SingleChildScrollView(
                primary: false,
                padding: EdgeInsets.fromLTRB(24.0, topInset + 12.0, 24.0, 40.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PhilPageHeader(
                      title: 'Profil',
                      onBack: () => Navigator.pop(context),
                      closeIcon: true,
                    ),
                    const SizedBox(height: 24.0),
                    _streakCard(),
                    const SizedBox(height: 30.0),
                    _sectionTitle('PARAMÈTRES'),
                    const SizedBox(height: 14.0),
                    ...[
                      _settingsRow(
                        icon: Icons.notifications_rounded,
                        label: 'Notifications',
                        onTap: _openNotifications,
                      ),
                      _settingsRow(
                        icon: Icons.format_paint_rounded,
                        label: 'Thèmes',
                        onTap: _openThemes,
                      ),
                      _settingsRow(
                        icon: Icons.spa_rounded,
                        label: 'Pratique du jour',
                        onTap: _openPractice,
                      ),
                      // Accueil v2 : les widgets n'ont plus d'onglet.
                      if (hasHomeWidget)
                        _settingsRow(
                          icon: Icons.widgets_rounded,
                          label: 'Widgets',
                          onTap: () {
                            Navigator.pop(context);
                            context.pushNamed(WidgetsPageWidget.routeName);
                          },
                        ),
                      _settingsRow(
                        icon: Icons.chat_bubble_rounded,
                        label: 'Donner mon avis',
                        onTap: () =>
                            FeedbackPrompt.show(context, source: 'profile'),
                      ),
                      if (kTesterTools)
                        _settingsRow(
                          icon: Icons.movie_rounded,
                          label: 'Voir l\'introduction animée (test)',
                          onTap: _openIntroStory,
                        ),
                      if (kTesterTools)
                        _settingsRow(
                          icon: Icons.replay_rounded,
                          label: 'Rejouer l\'introduction (test)',
                          onTap: () =>
                              Navigator.pop(context, kReplayIntroResult),
                        ),
                      if (kTesterTools)
                        _settingsRow(
                          icon: Icons.restart_alt_rounded,
                          label: 'Recommencer l\'onboarding (test)',
                          onTap: _restartOnboarding,
                        ),
                      if (kTesterTools)
                        _settingsRow(
                          icon: Icons.hourglass_bottom_rounded,
                          label: 'Voir « Essai terminé » (test)',
                          onTap: () => showPaywallScreen(
                            context,
                            buildPremiumPaywall(
                                from: 'tester', forceLapsed: true),
                          ),
                        ),
                      _settingsRow(
                        icon: Icons.edit_document,
                        label: 'Conditions générales',
                        onTap: () async {
                          if (isiOS) {
                            await launchURL(
                                'https://storage.googleapis.com/flutterflow-io-6f20.appspot.com/projects/affirmation-lguktd/assets/a4zk250wyub8/_Conditions_G%C3%A9n%C3%A9rales_d%E2%80%99Utilisation_-_PhilO_Apple_(CGU)_(1).pdf');
                          } else {
                            await launchURL(
                                'https://storage.googleapis.com/flutterflow-io-6f20.appspot.com/projects/affirmation-lguktd/assets/rw4o9r6l6ooy/Conditions_G%C3%A9n%C3%A9rales_d%E2%80%99Utilisation_-_PhilO_App_(CGU)_(1).pdf');
                          }
                        },
                      ),
                      _settingsRow(
                        icon: Icons.privacy_tip,
                        label: 'Politique de confidentialité',
                        onTap: () async {
                          if (isiOS) {
                            await launchURL(
                                'https://sites.google.com/view/philo-privacy-policy-french-en/home');
                          } else {
                            await launchURL(
                                'https://sites.google.com/view/philo-privacypolicy-french-eng/home');
                          }
                        },
                      ),
                    ].divide(const SizedBox(height: 14.0)),
                    const SizedBox(height: 28.0),
                    Center(
                      child: TextButton(
                        onPressed: _deleteAccount,
                        child: Text(
                          'Supprimer mon compte',
                          style: philBodyStyle(context,
                                  fontWeight: FontWeight.w600)
                              .copyWith(color: const Color(0xFFD93025)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
