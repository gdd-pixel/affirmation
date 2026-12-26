import 'dart:async';

import '/components/accueil_v2/home_v2_style.dart';
import '/custom_code/phil_haptics.dart';
import 'package:flutter/material.dart';

import 'carnet_book.dart';
import 'carnet_chrome.dart';
import 'carnet_couverture.dart';
import 'carnet_cover.dart';
import 'carnet_model.dart';
import 'carnet_store.dart';
import 'carnet_theme.dart';

/// Le carnet cache la barre de navigation de l'app (page ouverte, « Ma
/// couverture ») : la page principale l'écoute.
final carnetHidesNav = ValueNotifier(false);

/// Onglet « Je manifeste » : le carnet de rêves. Il remplace les parties
/// Apprendre, Pratiquer et Mon journal (gardées dans `swipe_page_own/`).
/// Voir docs/phil/manifester/FICHE.md.
class CarnetView extends StatefulWidget {
  const CarnetView({
    super.key,
    this.initialKind,
    this.openBook = false,
    this.openLessons = false,
  });

  /// Mission touchée sur l'accueil : ouvre directement la page à écrire.
  final CarnetKind? initialKind;

  /// Mission « Écrire 3 manifestations » : ouvre le carnet sur le sommaire.
  final bool openBook;

  /// Mission « Lire une leçon » : ouvre « Le mot de Phil' ».
  final bool openLessons;

  /// Développement (lib/dev) : écran d'arrivée, `couverture`, `sommaire`,
  /// `edit:<kind>` ou `read:<n>` (n-ième page, la plus récente = 0).
  static String debugStart = '';

  @override
  State<CarnetView> createState() => _CarnetViewState();
}

enum _Screen { cover, book, couverture }

class _CarnetViewState extends State<CarnetView> {
  _Screen _screen = _Screen.cover;
  final _book = GlobalKey<CarnetBookState>();

  @override
  void initState() {
    super.initState();
    unawaited(CarnetPrefs.instance.load());
    final debug = CarnetView.debugStart;
    if (debug == 'couverture') {
      _screen = _Screen.couverture;
      _setNavHidden(true);
    } else if (debug.isNotEmpty && debug != 'cover') {
      _screen = _Screen.book;
    } else if (widget.initialKind != null ||
        widget.openBook ||
        widget.openLessons) {
      _screen = _Screen.book;
    } else {
      // Brouillon en cours (app fermée en pleine écriture) : on le rouvre.
      unawaited(CarnetStore.instance.loadDraft().then((draft) {
        if (draft != null && mounted && _screen == _Screen.cover) {
          setState(() => _screen = _Screen.book);
        }
      }));
    }
  }

  @override
  void dispose() {
    carnetHidesNav.value = false;
    super.dispose();
  }

  void _setNavHidden(bool hidden) {
    if (carnetHidesNav.value != hidden) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        carnetHidesNav.value = hidden;
      });
    }
  }

  void _open() {
    PhilHaptics.mediumImpact();
    setState(() => _screen = _Screen.book);
  }

  void _close() {
    setState(() => _screen = _Screen.cover);
    _setNavHidden(false);
  }

  Future<void> _openCouverture() async {
    setState(() => _screen = _Screen.couverture);
    _setNavHidden(true);
  }

  void _closeCouverture() {
    setState(() => _screen = _Screen.cover);
    _setNavHidden(false);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CarnetPrefs.instance,
      builder: (context, _) {
        final prefs = CarnetPrefs.instance;
        final look = prefs.look;
        if (look == null) return const SizedBox.expand();
        return AnimatedCarnetLook(
          look: look,
          builder: (context, look) => switch (_screen) {
            _Screen.cover => _CoverScreen(
                look: look,
                onOpen: _open,
                onCustomize: _openCouverture,
              ),
            _Screen.couverture => CouvertureScreen(
                look: look,
                onClose: _closeCouverture,
              ),
            _Screen.book => CarnetBook(
                key: _book,
                look: look,
                initialKind: widget.initialKind,
                openLessons: widget.openLessons,
                onClose: _close,
                onNavHidden: _setNavHidden,
                onCustomize: _openCouverture,
              ),
          },
        );
      },
    );
  }
}

/// Carnet fermé (capture 01).
class _CoverScreen extends StatelessWidget {
  const _CoverScreen({
    required this.look,
    required this.onOpen,
    required this.onCustomize,
  });

  final CarnetLook look;
  final VoidCallback onOpen;
  final VoidCallback onCustomize;

  @override
  Widget build(BuildContext context) {
    final f = CarnetFrame.of(context);
    final prefs = CarnetPrefs.instance;
    final ink = look.fond.texte;
    return Stack(
      children: [
        Positioned.fill(child: CarnetBackdrop(look: look)),
        Positioned(
          left: f.left,
          top: f.top,
          width: 390.0,
          height: 766.0,
          child: Transform.scale(
            scale: f.k,
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 390.0,
              height: 766.0,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0.0,
                    right: 0.0,
                    top: CarnetFont.rubik.top(47.2, 21.0),
                    child: Text(
                      'Je manifeste',
                      textAlign: TextAlign.center,
                      style: homeV2Text(21.0, FontWeight.w700, ink),
                    ),
                  ),
                  Positioned(
                    left: 48.0,
                    top: 120.0,
                    child: Semantics(
                      button: true,
                      label: 'Ouvrir le carnet',
                      child: GestureDetector(
                        onTap: onOpen,
                        child: Transform.rotate(
                          angle: -1.5 * 3.14159265 / 180,
                          child: CarnetCover(
                            look: look,
                            dorure: prefs.dorure,
                            title: prefs.title,
                            prenom: prefs.prenom,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Positioned(
                    left: 232.0,
                    top: 452.0,
                    child: IgnorePointer(child: CarnetPen()),
                  ),
                  Positioned(
                    left: 0.0,
                    right: 0.0,
                    top: CarnetFont.rubik.top(605.0, 15.0),
                    child: Text(
                      'Touche le carnet pour l’ouvrir',
                      textAlign: TextAlign.center,
                      style: homeV2Text(15.0, FontWeight.w600, ink),
                    ),
                  ),
                  Positioned(
                    left: 0.0,
                    right: 0.0,
                    top: CarnetFont.rubik.top(628.2, 13.0),
                    child: _Counts(color: look.fond.texte2),
                  ),
                  Positioned(
                    left: 0.0,
                    right: 0.0,
                    top: 664.0,
                    child: Center(
                      child: CarnetPillButton(
                        label: 'Changer la couverture',
                        ink: ink,
                        paper: look.catalog.page,
                        onTap: onCustomize,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// « 12 pages, 1 rêve arrivé ».
class _Counts extends StatelessWidget {
  const _Counts({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<CarnetPage>>(
      stream: CarnetPages.stream,
      builder: (context, snap) {
        final pages = snap.data;
        if (pages == null) return const SizedBox(height: 16.0);
        final n = pages.length;
        final arrived = pages.where((p) => p.arrived).length;
        var text =
            n == 0 ? 'Ton carnet t’attend' : '$n page${n > 1 ? 's' : ''}';
        if (arrived > 0) {
          text += ', $arrived rêve${arrived > 1 ? 's' : ''} '
              'arrivé${arrived > 1 ? 's' : ''}';
        }
        return Text(
          text,
          textAlign: TextAlign.center,
          style: homeV2Text(13.0, FontWeight.w400, color),
        );
      },
    );
  }
}

/// Flux des pages partagé par tous les écrans du carnet.
abstract final class CarnetPages {
  static Stream<List<CarnetPage>>? _stream;
  static CarnetStore? _store;
  static List<CarnetPage>? latest;

  static Stream<List<CarnetPage>> get stream {
    if (_stream == null || _store != CarnetStore.instance) {
      _store = CarnetStore.instance;
      _stream = CarnetStore.instance
          .pages()
          .map((p) => latest = p)
          .asBroadcastStream();
    }
    return _stream!;
  }

  static void reset() {
    _stream = null;
    latest = null;
  }
}
