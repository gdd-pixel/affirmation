import '/components/accueil_v2/home_v2_style.dart';
import '/custom_code/phil_haptics.dart';
import 'package:flutter/material.dart';

import 'carnet_chrome.dart';
import 'carnet_cover.dart';
import 'carnet_theme.dart';

/// « Ma couverture » (captures 08 à 08d) : le carnet, le fond, la dorure,
/// le titre et le prénom se choisissent séparément. Chaque choix
/// s'applique tout de suite (fondu de 350 ms) et est enregistré.
class CouvertureScreen extends StatefulWidget {
  const CouvertureScreen(
      {super.key, required this.look, required this.onClose});

  final CarnetLook look;
  final VoidCallback onClose;

  @override
  State<CouvertureScreen> createState() => _CouvertureScreenState();
}

class _CouvertureScreenState extends State<CouvertureScreen> {
  final _prefs = CarnetPrefs.instance;
  late final _title = TextEditingController(text: _prefs.title);
  late final _prenom = TextEditingController(text: _prefs.prenom);

  @override
  void dispose() {
    _commitTexts();
    _title.dispose();
    _prenom.dispose();
    super.dispose();
  }

  void _commitTexts() {
    final choice = _prefs.choice;
    final t = _title.text.trim();
    final p = _prenom.text.trim();
    if (t != _prefs.title || p != _prefs.prenom) {
      _prefs.choose(choice.copyWith(titre: t, prenom: p));
    }
  }

  void _pick(CarnetChoice next) {
    PhilHaptics.selectionClick();
    _prefs.choose(next);
  }

  @override
  Widget build(BuildContext context) {
    final look = widget.look;
    final catalog = look.catalog;
    final choice = _prefs.choice;
    final f = CarnetFrame.of(context, chrome: 0.0);
    final screenH = MediaQuery.sizeOf(context).height;
    final keyboard = carnetKeyboard(context);
    final panelHeight = 412.0 * f.k + f.bottom;
    final toile = look.carnet.toile;
    return LayoutBuilder(builder: (context, box) {
      // Partie du clavier qui recouvre encore l'écran (le parent a pu déjà
      // se réduire).
      final overlap =
          (keyboard - (screenH - box.maxHeight)).clamp(0.0, double.infinity);
      return Stack(
        children: [
          Positioned.fill(child: CarnetBackdrop(look: look)),
          // En-tête et aperçu de la couverture.
          Positioned(
            left: f.left,
            top: f.top,
            width: 390.0,
            height: 432.0,
            child: Transform.scale(
              scale: f.k,
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 390.0,
                height: 432.0,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 0.0,
                      right: 0.0,
                      top: CarnetFont.rubik.top(49.0, 19.0),
                      child: Text(
                        'Ma couverture',
                        textAlign: TextAlign.center,
                        style:
                            homeV2Text(19.0, FontWeight.w700, look.fond.texte),
                      ),
                    ),
                    Positioned(
                      left: 14.0,
                      top: 20.0,
                      child: CarnetRoundButton(
                        icon: CarnetIcon.back,
                        label: 'Retour',
                        paper: catalog.page,
                        onTap: widget.onClose,
                      ),
                    ),
                    Positioned(
                      right: 14.0,
                      top: 20.0,
                      child: CarnetRoundButton(
                        icon: CarnetIcon.check,
                        label: 'Valider',
                        paper: catalog.page,
                        onTap: () {
                          _commitTexts();
                          widget.onClose();
                        },
                      ),
                    ),
                    Positioned(
                      left: 94.0,
                      top: 96.0,
                      child: Transform.scale(
                        scale: 0.72,
                        alignment: Alignment.topLeft,
                        child: CarnetCover(
                          look: look,
                          dorure: _prefs.dorure,
                          title: _title.text.trim().isEmpty
                              ? kCarnetDefaultTitle
                              : _title.text.trim(),
                          prenom: _prenom.text.trim().isEmpty
                              ? _prefs.prenom
                              : _prenom.text.trim(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Panneau des choix.
          Positioned(
            left: 0.0,
            right: 0.0,
            bottom: 0.0,
            height: panelHeight + overlap,
            child: Container(
              decoration: BoxDecoration(
                color: catalog.page,
                borderRadius:
                    BorderRadius.vertical(top: Radius.circular(22.0 * f.k)),
                boxShadow: const [
                  BoxShadow(color: Color(0x1A000000), blurRadius: 10.0),
                ],
              ),
              child: SingleChildScrollView(
                padding: EdgeInsets.only(bottom: f.bottom + overlap),
                child: Padding(
                  padding: EdgeInsets.only(left: f.left),
                  child: SizedBox(
                    width: 390.0 * f.k,
                    height: 412.0 * f.k + 70.0 * f.k,
                    child: FittedBox(
                      alignment: Alignment.topLeft,
                      child: SizedBox(
                        width: 390.0,
                        height: 482.0,
                        child: Stack(
                          children: [
                            _label('Carnet', 23.0, toile),
                            _row(50.0, [
                              for (final c in catalog.carnets)
                                _Swatch(
                                  selected: c.id == look.carnet.id,
                                  ring: toile,
                                  label: 'Carnet ${c.nom}',
                                  onTap: () =>
                                      _pick(choice.copyWith(carnet: c.id)),
                                  child: _CarnetSwatch(color: c),
                                ),
                            ]),
                            _label('Fond', 115.0, toile),
                            _row(142.0, [
                              for (final b in catalog.fonds)
                                _Swatch(
                                  selected: b.id == look.fond.id,
                                  ring: toile,
                                  label: 'Fond ${b.nom}',
                                  onTap: () =>
                                      _pick(choice.copyWith(fond: b.id)),
                                  child: _FondSwatch(fond: b, catalog: catalog),
                                ),
                            ]),
                            _label('Dorure', 207.0, toile),
                            _row(234.0, [
                              for (final d in catalog.dorures)
                                _Swatch(
                                  selected: d == _prefs.dorure,
                                  ring: toile,
                                  label: 'Dorure $d',
                                  onTap: () =>
                                      _pick(choice.copyWith(dorure: d)),
                                  child: ColoredBox(
                                    color: catalog.pochette,
                                    child: Center(
                                      child: Transform.scale(
                                        scale: 0.62,
                                        child: CarnetDorure(
                                            id: d,
                                            color: catalog.dorureSurClair),
                                      ),
                                    ),
                                  ),
                                ),
                            ]),
                            _label('Titre', 299.0, toile),
                            Positioned(
                              left: 24.0,
                              right: 24.0,
                              top: 318.0,
                              child: _HandField(
                                controller: _title,
                                hint: kCarnetDefaultTitle,
                                ink: catalog.encre,
                                line: catalog.texteSecondaire,
                                label: 'Titre du carnet',
                                onChanged: () => setState(() {}),
                              ),
                            ),
                            _label('Prénom', 391.0, toile),
                            Positioned(
                              left: 24.0,
                              right: 24.0,
                              top: 410.0,
                              child: _HandField(
                                controller: _prenom,
                                hint: _prefs.prenom.isEmpty
                                    ? 'Ton prénom'
                                    : _prefs.prenom,
                                ink: catalog.encre,
                                line: catalog.texteSecondaire,
                                label: 'Prénom sur la couverture',
                                onChanged: () => setState(() {}),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    });
  }

  Widget _label(String text, double capTop, Color color) => Positioned(
        left: 24.0,
        top: CarnetFont.newsreader.top(capTop + 0.67 * 17.0, 17.0),
        child: Text(text, style: CarnetFonts.printed(17.0, color)),
      );

  Widget _row(double top, List<Widget> children) => Positioned(
        left: 24.0,
        top: top,
        child: Row(
          children: [
            for (final c in children)
              Padding(padding: const EdgeInsets.only(right: 11.0), child: c),
          ],
        ),
      );
}

/// Pastille de 48, une tous les 59, cerclée quand elle est choisie.
class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.selected,
    required this.ring,
    required this.child,
    required this.onTap,
    required this.label,
  });

  final bool selected;
  final Color ring;
  final Widget child;
  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 48.0,
          height: 48.0,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(9.0),
                  child: child,
                ),
              ),
              Positioned(
                left: -4.5,
                top: -4.5,
                right: -4.5,
                bottom: -4.5,
                child: AnimatedOpacity(
                  opacity: selected ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12.5),
                      border: Border.all(color: ring, width: 2.0),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CarnetSwatch extends StatelessWidget {
  const _CarnetSwatch({required this.color});

  final CarnetColor color;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: color.toile),
        Positioned(
          left: 0.0,
          top: 0.0,
          bottom: 0.0,
          width: 8.0,
          child: ColoredBox(color: color.trancheEtBarre),
        ),
        Positioned(
          right: 5.0,
          top: 0.0,
          bottom: 0.0,
          width: 4.0,
          child: ColoredBox(color: color.elastique),
        ),
      ],
    );
  }
}

class _FondSwatch extends StatelessWidget {
  const _FondSwatch({required this.fond, required this.catalog});

  final CarnetBackground fond;
  final CarnetCatalog catalog;

  @override
  Widget build(BuildContext context) {
    final image = catalog.image('bureau_feuillage');
    // Rameau du haut à droite du feuillage, réduit dans la pastille.
    const s = 0.34;
    return Stack(
      clipBehavior: Clip.hardEdge,
      fit: StackFit.expand,
      children: [
        ColoredBox(color: fond.fond),
        Positioned(
          right: -14.0,
          top: -10.0,
          width: image.size.width * s,
          height: image.size.height * s,
          child: TintedImage(image.path, color: fond.feuillage),
        ),
      ],
    );
  }
}

/// Champ manuscrit souligné (titre, prénom), 24 caractères au plus.
class _HandField extends StatelessWidget {
  const _HandField({
    required this.controller,
    required this.hint,
    required this.ink,
    required this.line,
    required this.label,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final Color ink;
  final Color line;
  final String label;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      textField: true,
      child: TextField(
        controller: controller,
        maxLength: kCarnetTitleMax,
        maxLines: 1,
        cursorColor: ink,
        textCapitalization: TextCapitalization.sentences,
        onChanged: (_) => onChanged(),
        style: CarnetFonts.hand(22.0, ink),
        decoration: InputDecoration(
          isDense: true,
          counterText: '',
          hintText: hint,
          hintStyle: CarnetFonts.hand(22.0, ink.withValues(alpha: 0.35)),
          contentPadding: const EdgeInsets.only(top: 6.0, bottom: 4.0),
          enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: line, width: 1.0)),
          focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: ink, width: 1.4)),
        ),
      ),
    );
  }
}
