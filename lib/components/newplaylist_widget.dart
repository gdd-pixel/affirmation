import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/components/phil_style.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'newplaylist_model.dart';
export 'newplaylist_model.dart';

/// Create a component  Design a clean, minimal popup dialog for creating a
/// new playlist in a positive affirmations app.
///
/// The popup should have a calming look with rounded corners and soft
/// shadows.
/// Include a title at the top: “New Playlist”.
/// Add a text field with placeholder “Playlist name…” and another optional
/// multiline text field with placeholder “Description (optional)”.
/// Below, include a dropdown or toggle to choose visibility: “Private” or
/// “Public”.
/// At the bottom, show two buttons side by side: “Cancel” (outlined, soft
/// color) and “Create” (primary accent color).
/// Use relaxing colors, modern typography, and spacing that feels airy and
/// balanced.
/// Responsive and mobile-friendly.
class NewplaylistWidget extends StatefulWidget {
  const NewplaylistWidget({super.key});

  @override
  State<NewplaylistWidget> createState() => _NewplaylistWidgetState();
}

class _NewplaylistWidgetState extends State<NewplaylistWidget> {
  late NewplaylistModel _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => NewplaylistModel());

    _model.textController ??= TextEditingController();
    _model.textFieldFocusNode ??= FocusNode();
  }

  @override
  void dispose() {
    _model.maybeDispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderSide: BorderSide(color: color, width: 2.0),
          borderRadius: BorderRadius.circular(16.0),
        );

    return Container(
      decoration: BoxDecoration(
        color: Colors.transparent,
      ),
      child: Container(
        width: 320.0,
        decoration: philCardDecoration(),
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(24.0, 24.0, 24.0, 24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'New Playlist'.toUpperCase(),
                textAlign: TextAlign.center,
                style: philTitleStyle(context, fontSize: 20.0),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _model.textController,
                    focusNode: _model.textFieldFocusNode,
                    autofocus: false,
                    textInputAction: TextInputAction.next,
                    obscureText: false,
                    cursorColor: theme.action,
                    decoration: InputDecoration(
                      hintText: 'Playlist name…',
                      hintStyle: GoogleFonts.poppins(
                        color: kPhilInactive,
                        fontSize: 14.0,
                        fontWeight: FontWeight.w500,
                      ),
                      enabledBorder: border(kPhilSoftPink),
                      focusedBorder: border(theme.action),
                      errorBorder: border(theme.error),
                      focusedErrorBorder: border(theme.error),
                      filled: true,
                      fillColor: theme.primary,
                      contentPadding: EdgeInsetsDirectional.fromSTEB(
                          16.0, 16.0, 16.0, 16.0),
                    ),
                    style: philBodyStyle(context),
                    minLines: 1,
                    validator:
                        _model.textControllerValidator.asValidator(context),
                  ),
                ].divide(SizedBox(height: 16.0)),
              ),
              Row(
                mainAxisSize: MainAxisSize.max,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: _DialogButton(
                      label: 'Cancel',
                      primary: false,
                      onTap: () {
                        print('Button pressed ...');
                      },
                    ),
                  ),
                  Expanded(
                    child: _DialogButton(
                      label: 'Create',
                      onTap: () async {
                        await PlaylistsRecord.createDoc(currentUserReference!)
                            .set(createPlaylistsRecordData(
                          name: _model.textController.text,
                        ));
                        Navigator.pop(context);
                      },
                    ),
                  ),
                ].divide(SizedBox(width: 12.0)),
              ),
            ].divide(SizedBox(height: 20.0)),
          ),
        ),
      ),
    );
  }
}

/// Bouton en pilule : rose plein (action) ou rose pâle (secondaire).
class _DialogButton extends StatelessWidget {
  const _DialogButton({
    required this.label,
    required this.onTap,
    this.primary = true,
  });

  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: kPhilButtonHeight,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: primary ? theme.action : kPhilSoftPink,
          borderRadius: BorderRadius.circular(kPhilButtonRadius),
        ),
        child: Text(
          label,
          style: GoogleFonts.poppins(
            color: primary ? Colors.white : theme.action,
            fontSize: 15.0,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
