import '/backend/grammatical_gender.dart';
import 'dart:async';

import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/components/nolikeyet_widget.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/actions/index.dart' as actions;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'swipe_page_fav_model.dart';
export 'swipe_page_fav_model.dart';

/// Liste des affirmations likées, ouverte depuis la carte « Mes favoris » de
/// la page Catégories : recherche, retrait des favoris et partage.
class SwipePageFavWidget extends StatefulWidget {
  const SwipePageFavWidget({super.key});

  static String routeName = 'swipePageFav';
  static String routePath = '/swipePageFav';

  @override
  State<SwipePageFavWidget> createState() => _SwipePageFavWidgetState();
}

class _SwipePageFavWidgetState extends State<SwipePageFavWidget> {
  late SwipePageFavModel _model;

  late final Stream<List<FavoritesRecord>> _favorites;
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => SwipePageFavModel());
    logFirebaseEvent('screen_view',
        parameters: {'screen_name': 'swipePageFav'});
    _favorites = queryFavoritesRecord(
      parent: currentUserReference,
      queryBuilder: (favorites) =>
          favorites.orderBy('createdAt', descending: true),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _model.dispose();
    super.dispose();
  }

  /// Recherche sans tenir compte des majuscules ni des accents.
  static String _normalize(String text) {
    const accents = {
      'à': 'a',
      'â': 'a',
      'ä': 'a',
      'ç': 'c',
      'é': 'e',
      'è': 'e',
      'ê': 'e',
      'ë': 'e',
      'î': 'i',
      'ï': 'i',
      'ô': 'o',
      'ö': 'o',
      'ù': 'u',
      'û': 'u',
      'ü': 'u',
      'œ': 'oe',
      '’': "'",
    };
    final lower = text.toLowerCase();
    final buffer = StringBuffer();
    for (final char in lower.split('')) {
      buffer.write(accents[char] ?? char);
    }
    return buffer.toString();
  }

  Future<void> _removeFavorite(FavoritesRecord favorite) async {
    HapticFeedback.lightImpact();
    final data = createFavoritesRecordData(
      affirmationRef: favorite.affirmationRef,
      createdAt: favorite.createdAt,
      text: favorite.text,
    );
    await favorite.reference.delete();
    unawaited(actions.syncWidgetContent());
    if (!mounted) {
      return;
    }
    final theme = FlutterFlowTheme.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: theme.secondary,
          behavior: SnackBarBehavior.floating,
          content: Text(
            'Retirée de tes favoris',
            style: GoogleFonts.poppins(color: Colors.white, fontSize: 13.0),
          ),
          action: SnackBarAction(
            label: 'Annuler',
            textColor: const Color(0xFFF8C9AE),
            onPressed: () async {
              await FavoritesRecord.createDoc(currentUserReference!).set(data);
              unawaited(actions.syncWidgetContent());
            },
          ),
        ),
      );
  }

  Future<void> _share(String text, BuildContext buttonContext) async {
    HapticFeedback.selectionClick();
    final box = buttonContext.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(
      ShareParams(
        text: '« $text »\n\n— via Phil\'O',
        // Position de la feuille de partage (nécessaire sur iPad).
        sharePositionOrigin:
            box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: theme.primary,
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12.0, 8.0, 20.0, 0.0),
                child: TextButton.icon(
                  onPressed: () => context.safePop(),
                  style: TextButton.styleFrom(
                    foregroundColor: theme.secondary,
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  ),
                  icon:
                      const Icon(Icons.arrow_back_ios_new_rounded, size: 18.0),
                  label: Text(
                    'Catégories',
                    style: GoogleFonts.poppins(
                      color: theme.secondary,
                      fontSize: 16.0,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20.0, 6.0, 20.0, 16.0),
                child: Text(
                  'Mes favoris',
                  style: TextStyle(
                    fontFamily: 'Motter Corpus',
                    color: theme.secondary,
                    fontSize: 24.0,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                  textInputAction: TextInputAction.search,
                  style: GoogleFonts.poppins(
                    color: theme.secondary,
                    fontSize: 15.0,
                  ),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.white,
                    hintText: 'Rechercher une affirmation…',
                    hintStyle: GoogleFonts.poppins(
                      color: theme.secondaryText,
                      fontSize: 15.0,
                    ),
                    prefixIcon:
                        Icon(Icons.search_rounded, color: theme.secondaryText),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                            icon: Icon(Icons.close_rounded,
                                color: theme.secondaryText, size: 20.0),
                          ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 14.0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16.0),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14.0),
              Expanded(
                child: StreamBuilder<List<FavoritesRecord>>(
                  stream: _favorites,
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return Center(
                        child: CircularProgressIndicator(
                          valueColor:
                              AlwaysStoppedAnimation<Color>(theme.secondary),
                        ),
                      );
                    }
                    final all = snapshot.data!;
                    if (all.isEmpty) {
                      return const Center(child: NolikeyetWidget());
                    }
                    final query = _normalize(_query.trim());
                    final favorites = query.isEmpty
                        ? all
                        : all
                            .where((f) => _normalize(f.text).contains(query))
                            .toList();
                    if (favorites.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 40.0),
                        child: Text(
                          'Aucune affirmation ne correspond à ta recherche.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            color: theme.secondaryText,
                            fontSize: 14.0,
                          ),
                        ),
                      );
                    }
                    return ListView.separated(
                      padding: EdgeInsets.fromLTRB(20.0, 0.0, 20.0,
                          MediaQuery.paddingOf(context).bottom + 24.0),
                      itemCount: favorites.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10.0),
                      itemBuilder: (context, index) => _FavoriteCard(
                        key: ValueKey(favorites[index].reference.id),
                        favorite: favorites[index],
                        onRemove: () => _removeFavorite(favorites[index]),
                        onShare: (buttonContext) => _share(
                            accord(favorites[index].text), buttonContext),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FavoriteCard extends StatelessWidget {
  const _FavoriteCard({
    super.key,
    required this.favorite,
    required this.onRemove,
    required this.onShare,
  });

  final FavoritesRecord favorite;
  final VoidCallback onRemove;
  final void Function(BuildContext buttonContext) onShare;

  static const _heartRed = Color(0xFFE32A40);
  static const _months = [
    'janv.',
    'févr.',
    'mars',
    'avr.',
    'mai',
    'juin',
    'juil.',
    'août',
    'sept.',
    'oct.',
    'nov.',
    'déc.',
  ];

  /// « Aujourd'hui à 18:14 », « Hier à 09:02 » ou « 18 oct. à 12:23 ».
  static String _formatDate(DateTime? date) {
    if (date == null) {
      return '';
    }
    final local = date.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(local.year, local.month, local.day);
    final time = '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
    final difference = today.difference(day).inDays;
    if (difference == 0) {
      return 'Aujourd\'hui à $time';
    }
    if (difference == 1) {
      return 'Hier à $time';
    }
    final year = local.year == now.year ? '' : ' ${local.year}';
    return '${local.day} ${_months[local.month - 1]}$year à $time';
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(20.0, 18.0, 10.0, 8.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 10.0),
            child: Text(
              accord(favorite.text),
              style: GoogleFonts.poppins(
                color: theme.secondary,
                fontSize: 16.0,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 6.0),
          Row(
            children: [
              Expanded(
                child: Text(
                  _formatDate(favorite.createdAt),
                  style: GoogleFonts.poppins(
                    color: theme.secondaryText,
                    fontSize: 11.0,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Retirer des favoris',
                onPressed: onRemove,
                icon: const Icon(Icons.favorite_rounded,
                    color: _heartRed, size: 26.0),
              ),
              Builder(
                builder: (buttonContext) => IconButton(
                  tooltip: 'Partager',
                  onPressed: () => onShare(buttonContext),
                  icon: Icon(Icons.ios_share_rounded,
                      color: theme.secondary, size: 24.0),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
