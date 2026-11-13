import '/components/phil_style.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'package:flutter/material.dart';
import 'nomanif_model.dart';
export 'nomanif_model.dart';

class NomanifWidget extends StatefulWidget {
  const NomanifWidget({super.key});

  @override
  State<NomanifWidget> createState() => _NomanifWidgetState();
}

class _NomanifWidgetState extends State<NomanifWidget> {
  late NomanifModel _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => NomanifModel());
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8.0),
            child: Image.asset(
              'assets/images/pour_les.png',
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
                    'Manifeste la vie que tu souhaites',
                    textAlign: TextAlign.center,
                    style: philTitleStyle(context, fontSize: 19.0),
                  ),
                  Text(
                    'Écris des affirmations puissantes qui reflètent ce que tu veux attirer dans ta vie.',
                    textAlign: TextAlign.center,
                    style: philSubtitleStyle(),
                  ),
                ].divide(SizedBox(height: 12.0)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
