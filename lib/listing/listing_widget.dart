import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/components/newplaylist_widget.dart';
import '/components/phil_style.dart';
import '/flutter_flow/flutter_flow_icon_button.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'listing_model.dart';
export 'listing_model.dart';

/// Create a pageCreate a modern, calming UI for a positive affirmations app.
///
/// At the top, display a header with the title “My Playlists” and a “+ New
/// Playlist” button.
/// Below, show a grid or list of playlist cards (image, title, number of
/// affirmations).
/// Each card opens a playlist detail page.
/// Add a tab or button to switch to the “Favorites” page.
/// On the Favorites page, show a vertical list of favorite affirmations with
/// a heart icon to remove from favorites and a button to read or play the
/// affirmation.
/// Use a soft, uplifting design: light background, rounded corners, subtle
/// shadows, and relaxing typography.
/// Include an empty state with an illustration and text “No playlists yet.”
/// Ensure the layout is responsive for both mobile and web.
class ListingWidget extends StatefulWidget {
  const ListingWidget({super.key});

  static String routeName = 'listing';
  static String routePath = '/listing';

  @override
  State<ListingWidget> createState() => _ListingWidgetState();
}

class _ListingWidgetState extends State<ListingWidget>
    with TickerProviderStateMixin {
  late ListingModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => ListingModel());

    logFirebaseEvent('screen_view', parameters: {'screen_name': 'listing'});
    _model.tabBarController = TabController(
      vsync: this,
      length: 2,
      initialIndex: 0,
    )..addListener(() => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: theme.primary,
        body: SafeArea(
          top: true,
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: theme.primary,
            ),
            child: Column(
              children: [
                Align(
                  alignment: Alignment(0.0, 0),
                  child: TabBar(
                    labelColor: theme.action,
                    unselectedLabelColor: kPhilInactive,
                    labelStyle: GoogleFonts.poppins(
                      fontSize: 15.0,
                      fontWeight: FontWeight.w700,
                    ),
                    unselectedLabelStyle: GoogleFonts.poppins(
                      fontSize: 15.0,
                      fontWeight: FontWeight.w600,
                    ),
                    indicatorColor: theme.action,
                    dividerColor: kPhilSoftPink,
                    indicatorWeight: 3.0,
                    tabs: [
                      Tab(
                        text: 'My Playlists',
                      ),
                      Tab(
                        text: 'Favorites',
                      ),
                    ],
                    controller: _model.tabBarController,
                    onTap: (i) async {
                      [() async {}, () async {}][i]();
                    },
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _model.tabBarController,
                    children: [
                      KeepAliveWidgetWrapper(
                        builder: (context) => SingleChildScrollView(
                          padding: EdgeInsetsDirectional.fromSTEB(
                              24.0, 24.0, 24.0, 24.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.max,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.max,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Flexible(
                                    child: InkWell(
                                      splashColor: Colors.transparent,
                                      focusColor: Colors.transparent,
                                      hoverColor: Colors.transparent,
                                      highlightColor: Colors.transparent,
                                      onTap: () async {
                                        context.pushNamed(
                                            SwipePageWidget.routeName);
                                      },
                                      child: Text(
                                        'My Playlists'.toUpperCase(),
                                        style: philTitleStyle(context,
                                            fontSize: 22.0),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12.0),
                                  _PillButton(
                                    onTap: () async {
                                      await showModalBottomSheet(
                                        isScrollControlled: true,
                                        backgroundColor: Colors.transparent,
                                        enableDrag: false,
                                        context: context,
                                        builder: (context) {
                                          return GestureDetector(
                                            onTap: () {
                                              FocusScope.of(context).unfocus();
                                              FocusManager.instance.primaryFocus
                                                  ?.unfocus();
                                            },
                                            child: Padding(
                                              padding: MediaQuery.viewInsetsOf(
                                                  context),
                                              child: NewplaylistWidget(),
                                            ),
                                          );
                                        },
                                      ).then((value) => safeSetState(() {}));
                                    },
                                    label: '+ New Playlist',
                                  ),
                                ],
                              ),
                              Container(
                                decoration: BoxDecoration(),
                                child: StreamBuilder<List<PlaylistsRecord>>(
                                  stream: queryPlaylistsRecord(
                                    parent: currentUserReference,
                                  ),
                                  builder: (context, snapshot) {
                                    // Customize what your widget looks like when it's loading.
                                    if (!snapshot.hasData) {
                                      return Center(
                                        child: SizedBox(
                                          width: 50.0,
                                          height: 50.0,
                                          child: CircularProgressIndicator(
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                              theme.action,
                                            ),
                                          ),
                                        ),
                                      );
                                    }
                                    List<PlaylistsRecord>
                                        gridViewPlaylistsRecordList =
                                        snapshot.data!;

                                    return GridView.builder(
                                      padding: const EdgeInsets.only(
                                          right: 7.0, bottom: 7.0),
                                      gridDelegate:
                                          SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 2,
                                        crossAxisSpacing: 20.0,
                                        mainAxisSpacing: 20.0,
                                        childAspectRatio: 0.7,
                                      ),
                                      primary: false,
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      shrinkWrap: true,
                                      scrollDirection: Axis.vertical,
                                      itemCount:
                                          gridViewPlaylistsRecordList.length,
                                      itemBuilder: (context, gridViewIndex) {
                                        final gridViewPlaylistsRecord =
                                            gridViewPlaylistsRecordList[
                                                gridViewIndex];
                                        return Container(
                                          width: double.infinity,
                                          decoration: philCardDecoration(),
                                          child: Padding(
                                            padding: EdgeInsets.all(16.0),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.max,
                                              children: [
                                                Padding(
                                                  padding: EdgeInsetsDirectional
                                                      .fromSTEB(
                                                          0.0, 12.0, 0.0, 0.0),
                                                  child: Column(
                                                    mainAxisSize:
                                                        MainAxisSize.max,
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        gridViewPlaylistsRecord
                                                            .name
                                                            .toUpperCase(),
                                                        style:
                                                            philCardLabelStyle(
                                                                context,
                                                                fontSize: 14.0),
                                                      ),
                                                    ].divide(
                                                        SizedBox(height: 8.0)),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    );
                                  },
                                ),
                              ),
                            ].divide(SizedBox(height: 24.0)),
                          ),
                        ),
                      ),
                      KeepAliveWidgetWrapper(
                        builder: (context) => Padding(
                          padding: EdgeInsetsDirectional.fromSTEB(
                              24.0, 24.0, 24.0, 24.0),
                          child: SingleChildScrollView(
                            primary: false,
                            child: Column(
                              mainAxisSize: MainAxisSize.max,
                              children: [
                                Text(
                                  'Favorite Affirmations'.toUpperCase(),
                                  style:
                                      philTitleStyle(context, fontSize: 22.0),
                                ),
                                Container(
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: theme.primary,
                                  ),
                                  child: StreamBuilder<List<FavoritesRecord>>(
                                    stream: queryFavoritesRecord(
                                      parent: currentUserReference,
                                    ),
                                    builder: (context, snapshot) {
                                      // Customize what your widget looks like when it's loading.
                                      if (!snapshot.hasData) {
                                        return Center(
                                          child: SizedBox(
                                            width: 50.0,
                                            height: 50.0,
                                            child: CircularProgressIndicator(
                                              valueColor:
                                                  AlwaysStoppedAnimation<Color>(
                                                theme.action,
                                              ),
                                            ),
                                          ),
                                        );
                                      }
                                      List<FavoritesRecord>
                                          listViewFavoritesRecordList =
                                          snapshot.data!;

                                      return ListView.separated(
                                        padding: const EdgeInsets.only(
                                            right: 7.0, bottom: 7.0),
                                        shrinkWrap: true,
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                        separatorBuilder: (_, __) =>
                                            const SizedBox(height: 18.0),
                                        scrollDirection: Axis.vertical,
                                        itemCount:
                                            listViewFavoritesRecordList.length,
                                        itemBuilder: (context, listViewIndex) {
                                          final listViewFavoritesRecord =
                                              listViewFavoritesRecordList[
                                                  listViewIndex];
                                          return StreamBuilder<
                                              AffirmationRecord>(
                                            stream:
                                                AffirmationRecord.getDocument(
                                                    listViewFavoritesRecord
                                                        .affirmationRef!),
                                            builder: (context, snapshot) {
                                              // Customize what your widget looks like when it's loading.
                                              if (!snapshot.hasData) {
                                                return Center(
                                                  child: SizedBox(
                                                    width: 50.0,
                                                    height: 50.0,
                                                    child:
                                                        CircularProgressIndicator(
                                                      valueColor:
                                                          AlwaysStoppedAnimation<
                                                              Color>(
                                                        theme.action,
                                                      ),
                                                    ),
                                                  ),
                                                );
                                              }

                                              final containerfavoriteAffirmationRecord =
                                                  snapshot.data!;

                                              return Container(
                                                width: double.infinity,
                                                decoration:
                                                    philCardDecoration(),
                                                child: Padding(
                                                  padding: EdgeInsets.all(20.0),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.max,
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Expanded(
                                                        child: Column(
                                                          mainAxisSize:
                                                              MainAxisSize.max,
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            Text(
                                                              containerfavoriteAffirmationRecord
                                                                  .text,
                                                              style: FlutterFlowTheme
                                                                      .of(context)
                                                                  .bodyLarge
                                                                  .override(
                                                                    font: GoogleFonts
                                                                        .poppins(
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w500,
                                                                      fontStyle: FlutterFlowTheme.of(
                                                                              context)
                                                                          .bodyLarge
                                                                          .fontStyle,
                                                                    ),
                                                                    color: theme
                                                                        .secondary,
                                                                    fontSize:
                                                                        16.0,
                                                                    letterSpacing:
                                                                        0.0,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w500,
                                                                    fontStyle: FlutterFlowTheme.of(
                                                                            context)
                                                                        .bodyLarge
                                                                        .fontStyle,
                                                                    lineHeight:
                                                                        1.4,
                                                                  ),
                                                            ),
                                                          ].divide(SizedBox(
                                                              height: 12.0)),
                                                        ),
                                                      ),
                                                      FlutterFlowIconButton(
                                                        borderColor:
                                                            Colors.transparent,
                                                        borderRadius: 20.0,
                                                        borderWidth: 1.0,
                                                        buttonSize: 40.0,
                                                        fillColor:
                                                            kPhilSoftPink,
                                                        icon: Icon(
                                                          Icons.favorite,
                                                          color: theme.action,
                                                          size: 20.0,
                                                        ),
                                                        onPressed: () {
                                                          print(
                                                              'IconButton pressed ...');
                                                        },
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              );
                                            },
                                          );
                                        },
                                      );
                                    },
                                  ),
                                ),
                              ].divide(SizedBox(height: 24.0)),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Petit bouton d'action rose en pilule (« + New Playlist »).
class _PillButton extends StatelessWidget {
  const _PillButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40.0,
        padding: const EdgeInsets.symmetric(horizontal: 18.0),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: FlutterFlowTheme.of(context).action,
          borderRadius: BorderRadius.circular(kPhilButtonRadius),
        ),
        child: Text(
          label,
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 14.0,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
