import '/components/phil_style.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widget_status.dart';
import 'package:flutter/material.dart';
import 'nolikeyet_model.dart';
export 'nolikeyet_model.dart';

class NolikeyetWidget extends StatefulWidget {
  const NolikeyetWidget({super.key});

  @override
  State<NolikeyetWidget> createState() => _NolikeyetWidgetState();
}

class _NolikeyetWidgetState extends State<NolikeyetWidget> {
  late NolikeyetModel _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => NolikeyetModel());
  }

  @override
  void dispose() {
    _model.maybeDispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(0.0, 0.0, 0.0, 30.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8.0),
              child: Image.asset(
                'assets/images/pour_les_(1).png',
                width: 200.0,
                height: 200.0,
                fit: BoxFit.cover,
              ),
            ),
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(0.0, 24.0, 0.0, 0.0),
              child: Container(
                decoration: BoxDecoration(),
                child: Column(
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    Text(
                      'Like les affirmations qui t\'inspirent',
                      textAlign: TextAlign.center,
                      style: philTitleStyle(context, fontSize: 19.0),
                    ),
                    Text(
                      hasHomeWidget
                          ? 'Like pour enregistrer les affirmations que tu souhaites relire et afficher sur ton widget.'
                          : 'Like pour enregistrer les affirmations que tu souhaites relire.',
                      textAlign: TextAlign.center,
                      style: philSubtitleStyle(),
                    ),
                  ].divide(SizedBox(height: 12.0)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
