import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '/lecture/paysages.dart';
import 'affirmations.dart';
import 'capy_ui.dart';

/// Les thèmes (`ECRANS.themes` dans
/// `docs/phil/app/prototype/affirmations.js`) : Auto, Jour ou Nuit, et les
/// huit paysages. Un paysage premium s'ouvre en aperçu.

const _vert = Color(0xFF3F8F70);

class CapyThemes extends StatefulWidget {
  const CapyThemes({
    super.key,
    required this.premium,
    required this.onPremium,
    this.onChoix,
  });

  final bool Function() premium;

  /// Ouvre l'écran d'achat.
  final Future<void> Function() onPremium;

  /// Un autre paysage vient d'être choisi.
  final VoidCallback? onChoix;

  @override
  State<CapyThemes> createState() => _CapyThemesState();
}

class _CapyThemesState extends State<CapyThemes> {
  final _theme = LectureTheme.instance;

  @override
  void initState() {
    super.initState();
    PhilSons.prepare(const ['onglet', 'couleur']);
    unawaited(_theme.load());
    _theme.addListener(_change);
  }

  void _change() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _theme.removeListener(_change);
    super.dispose();
  }

  Future<void> _choisit(Landscape l) async {
    if (!l.free && !widget.premium()) {
      PhilSons.tap();
      final achat = await Navigator.of(context).push<bool>(
          capyRoute((_) => CapyThemeApercu(lieu: l), venue: CapyVenue.bas));
      if (achat == true && mounted) {
        await widget.onPremium();
        if (mounted) setState(() {});
      }
      return;
    }
    if (l.id == _theme.id) return PhilSons.tap();
    PhilSons.joue('couleur', 0.4);
    PhilSons.vib(const [10]);
    unawaited(_theme.choose(id: l.id));
    widget.onChoix?.call();
  }

  @override
  Widget build(BuildContext context) {
    final catalogue = LandscapeCatalog.loaded;
    final premium = widget.premium();
    final mode = _theme.mode;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: _vert,
        child: CapyCadre(
          builder: (context, m) => Stack(
            children: [
              Positioned.fill(
                child: SingleChildScrollView(
                  padding: EdgeInsets.only(top: m.haut, bottom: 40.0 + m.bas),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 84.0,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 32.0),
                          child: Text('Thèmes',
                              textAlign: TextAlign.center,
                              style: capyH2.copyWith(
                                  color: Colors.white, height: 1.185)),
                        ),
                      ),
                      CapyOnglets(
                        largeur: 342.0,
                        libelles: [
                          for (final v in LandscapeMode.values) v.label,
                        ],
                        choisi: mode.index,
                        onChoix: (i) => unawaited(
                            _theme.choose(mode: LandscapeMode.values[i])),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 12.0, bottom: 14.0),
                        child: Text(mode.hint,
                            textAlign: TextAlign.center,
                            style: capyP.copyWith(
                                fontSize: 14.5, color: Colors.white)),
                      ),
                      if (catalogue != null)
                        SizedBox(
                          width: 358.0,
                          child: Wrap(
                            spacing: 14.0,
                            runSpacing: 14.0,
                            children: [
                              for (final l in catalogue.all)
                                _Vignette(
                                  lieu: l,
                                  mode: mode,
                                  choisi: l.id == _theme.id,
                                  marque: premium
                                      ? null
                                      : l.free
                                          ? _Marque.gratuit
                                          : _Marque.couronne,
                                  onTap: () => _choisit(l),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 16.0,
                top: 22.0 + m.haut,
                child: CapyRond(CapyTrait.ferme,
                    label: 'Fermer', onTap: () => Navigator.of(context).pop()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _Marque { gratuit, couronne }

/// Une vignette : 164 × 126 dans une case de 172, le nom dessous.
class _Vignette extends StatelessWidget {
  const _Vignette({
    required this.lieu,
    required this.mode,
    required this.choisi,
    required this.marque,
    required this.onTap,
  });

  final Landscape lieu;
  final LandscapeMode mode;
  final bool choisi;
  final _Marque? marque;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final nuit = mode == LandscapeMode.nuit;
    return Semantics(
      button: true,
      selected: choisi,
      label: marque == _Marque.couronne ? '${lieu.nom}, premium' : lieu.nom,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 172.0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.all(4.0),
                height: 126.0,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24.0),
                  boxShadow: [
                    BoxShadow(
                      color: choisi ? kCapyJauneOmbre : const Color(0x38143223),
                      offset: const Offset(0.0, 8.0),
                    ),
                    BoxShadow(
                        color: choisi ? kCapyJaune : Colors.white,
                        spreadRadius: 4.0),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24.0),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(lieu.scene(nuit).vignette, fit: BoxFit.cover),
                      // Auto : la nuit en biais sur la moitié droite.
                      if (mode == LandscapeMode.auto)
                        ClipPath(
                          clipper: const _Biais(),
                          child: Image.asset(lieu.night.vignette,
                              fit: BoxFit.cover),
                        ),
                      if (choisi)
                        Positioned(
                          left: 8.0,
                          top: 8.0,
                          child: Container(
                            width: 28.0,
                            height: 28.0,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: kCapyVert,
                              borderRadius: BorderRadius.circular(10.0),
                            ),
                            child: const CapyPicto(CapyTrait.coche,
                                taille: 18.0,
                                couleur: Colors.white,
                                epais: 4.0),
                          ),
                        ),
                      if (marque == _Marque.couronne)
                        Positioned(
                          right: 8.0,
                          top: 8.0,
                          child: Container(
                            width: 28.0,
                            height: 28.0,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10.0),
                            ),
                            child: const CapyCouronne(),
                          ),
                        ),
                      if (marque == _Marque.gratuit)
                        Positioned(
                          right: 8.0,
                          top: 8.0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8.0, vertical: 5.0),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10.0),
                            ),
                            child: Text('Gratuit',
                                textScaler: TextScaler.noScaling,
                                style: capyTexte(12.0, FontWeight.w600)),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 7.0),
                child: Text(lieu.nom,
                    style: capyTexte(14.0, FontWeight.w600, Colors.white)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// (62 %, 0) (100 %, 0) (100 %, 100 %) (38 %, 100 %).
class _Biais extends CustomClipper<Path> {
  const _Biais();

  @override
  Path getClip(Size s) => Path()
    ..moveTo(s.width * 0.62, 0.0)
    ..lineTo(s.width, 0.0)
    ..lineTo(s.width, s.height)
    ..lineTo(s.width * 0.38, s.height)
    ..close();

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// Aperçu d'un paysage premium, en plein écran, de jour et de nuit.
/// Renvoie vrai pour « Débloquer ce thème ».
class CapyThemeApercu extends StatefulWidget {
  const CapyThemeApercu({super.key, required this.lieu});

  final Landscape lieu;

  @override
  State<CapyThemeApercu> createState() => _CapyThemeApercuState();
}

class _CapyThemeApercuState extends State<CapyThemeApercu> {
  bool _jour = true;

  @override
  Widget build(BuildContext context) {
    final scene = widget.lieu.scene(!_jour);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _jour ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: Material(
        color: scene.bar,
        child: CapyCadre(
          builder: (context, m) => Stack(
            children: [
              Positioned.fill(
                child: LandscapeBackground(scene: scene, capy: true),
              ),
              Positioned(
                left: 70.0,
                right: 70.0,
                top: 32.0 + m.haut,
                child: Text(widget.lieu.nom,
                    textAlign: TextAlign.center,
                    style: capyH2.copyWith(color: scene.text, height: 1.185)),
              ),
              Positioned(
                left: 28.0,
                right: 28.0,
                top: 170.0 + m.haut,
                child: Text('Je respire,\net tout ralentit.',
                    textAlign: TextAlign.center,
                    style: capyTexte(
                            31.0, FontWeight.w600, scene.text, 39.0 / 31.0)
                        .copyWith(letterSpacing: -0.3)),
              ),
              Positioned(
                left: 105.0,
                bottom: 150.0 + m.bas,
                child: CapyOnglets(
                  largeur: 180.0,
                  libelles: const ['Jour', 'Nuit'],
                  choisi: _jour ? 0 : 1,
                  fond: Colors.white.withValues(alpha: 0.35),
                  repos: scene.text,
                  onChoix: (i) => setState(() => _jour = i == 0),
                ),
              ),
              Positioned(
                left: 24.0,
                right: 24.0,
                bottom: 60.0 + m.bas,
                child: CapyBouton('Débloquer ce thème',
                    onTap: () => Navigator.of(context).pop(true)),
              ),
              Positioned(
                left: 16.0,
                top: 22.0 + m.haut,
                child: CapyRond(CapyTrait.ferme,
                    label: 'Fermer',
                    onTap: () => Navigator.of(context).pop(false)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
