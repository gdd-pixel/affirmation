import '/components/phil_style.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'popupexo_model.dart';
export 'popupexo_model.dart';

class PopupexoWidget extends StatefulWidget {
  const PopupexoWidget({super.key});

  @override
  State<PopupexoWidget> createState() => _PopupexoWidgetState();
}

class _PopupexoWidgetState extends State<PopupexoWidget> {
  late PopupexoModel _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => PopupexoModel());
  }

  @override
  void dispose() {
    _model.maybeDispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional(0.0, 0.0),
      child: GestureDetector(
        onPanDown: (details) async {
          Navigator.pop(context);
        },
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: MediaQuery.sizeOf(context).width * 0.8,
            decoration: philCardDecoration(radius: 32.0),
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(0.0, 20.0, 0.0, 28.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding:
                        EdgeInsetsDirectional.fromSTEB(20.0, 0.0, 20.0, 0.0),
                    child: Row(
                      mainAxisSize: MainAxisSize.max,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        // Le toucher n'importe où ferme déjà la pop-up.
                        const _CloseBadge(),
                      ],
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8.0),
                        child: Image.asset(
                          'assets/images/Untitled_design_(58).png',
                          width: 100.0,
                          height: 100.0,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Padding(
                        padding: EdgeInsetsDirectional.fromSTEB(
                            20.0, 0.0, 20.0, 0.0),
                        child: Text(
                          'Ta séance est prête'.toUpperCase(),
                          textAlign: TextAlign.center,
                          style: philTitleStyle(context, fontSize: 22.0),
                        ),
                      ),
                      Container(
                        constraints: BoxConstraints(
                          maxWidth: 250.0,
                        ),
                        child: AutoSizeText(
                          '2 minutes d\'affirmations positives pour reprendre le contrôle tes pensées',
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          minFontSize: 10.0,
                          style: philSubtitleStyle(fontSize: 13.0),
                        ),
                      ),
                    ].divide(SizedBox(height: 10.0)),
                  ),
                  Padding(
                    padding:
                        EdgeInsetsDirectional.fromSTEB(0.0, 32.0, 0.0, 0.0),
                    child: SizedBox(
                      width: MediaQuery.sizeOf(context).width * 0.5,
                      child: PhilButton(
                        label: 'C\'est parti !',
                        height: 50.0,
                        onTap: () async {
                          logFirebaseEvent('Pratiquepopup');
                          Navigator.pop(context);

                          context.pushNamed(PratiqueWidget.routeName);
                        },
                      ),
                    ),
                  ),
                ].divide(SizedBox(height: 1.0)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Croix ronde rose pâle, au style de [PhilBackButton] (décorative).
class _CloseBadge extends StatelessWidget {
  const _CloseBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34.0,
      height: 34.0,
      decoration: const BoxDecoration(
        color: kPhilSoftPink,
        shape: BoxShape.circle,
      ),
      child: Icon(
        Icons.close_rounded,
        color: FlutterFlowTheme.of(context).action,
        size: 20.0,
      ),
    );
  }
}
