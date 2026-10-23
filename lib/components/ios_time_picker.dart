import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Choix d'une heure avec la roue d'iOS, dans une feuille en bas de l'écran.
/// [minimum] et [maximum] bornent l'heure (même jour que [initial]).
/// Renvoie l'heure choisie, ou `null` si la feuille est fermée sans valider.
Future<DateTime?> showIosTimePicker(
  BuildContext context, {
  required String title,
  required DateTime initial,
  DateTime? minimum,
  DateTime? maximum,
}) {
  var selected = initial;
  final theme = FlutterFlowTheme.of(context);

  return showCupertinoModalPopup<DateTime>(
    context: context,
    builder: (context) => Container(
      height: 320.0,
      padding: const EdgeInsets.only(top: 6.0),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.0)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Row(
              children: [
                CupertinoButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'Annuler',
                    style: GoogleFonts.poppins(
                      color: theme.secondaryText,
                      fontSize: 15.0,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      color: theme.secondary,
                      fontSize: 15.0,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                CupertinoButton(
                  onPressed: () => Navigator.pop(context, selected),
                  child: Text(
                    'OK',
                    style: GoogleFonts.poppins(
                      color: theme.secondary,
                      fontSize: 15.0,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            Expanded(
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.time,
                use24hFormat: true,
                initialDateTime: initial,
                minimumDate: minimum,
                maximumDate: maximum,
                onDateTimeChanged: (value) => selected = value,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
