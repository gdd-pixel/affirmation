import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import '/backend/user_stats.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:home_widget/home_widget.dart';

/// Doit correspondre au `kind` du widget déclaré côté Swift
/// (ios/AffirmationWidget/AffirmationWidget.swift).
const kAffirmationWidgetKind = 'AffirmationWidget';

const _appGroupId = 'group.com.mycompany.affirmation';
const _storageKey = 'widget_content_json';

/// Nom de la classe du widget Android (android/.../AffirmationWidgetProvider.kt).
const kAffirmationWidgetAndroidName = 'AffirmationWidgetProvider';

/// Le widget existe sur iPhone (extension WidgetKit, écran verrouillé ou
/// d'accueil) et sur Android (écran d'accueil seulement : Android n'accepte
/// pas les widgets d'autres apps sur l'écran verrouillé).
bool get hasHomeWidget => !kIsWeb && (Platform.isIOS || Platform.isAndroid);

/// Où se trouve le widget : « écran verrouillé » sur iPhone, « écran
/// d'accueil » sur Android.
String get widgetScreenName =>
    Platform.isAndroid ? 'écran d\'accueil' : 'écran verrouillé';

/// Demande à Android d'ajouter le widget sur l'écran d'accueil (fenêtre du
/// système). `false` si le lanceur ne le permet pas : il faut alors
/// l'ajouter à la main.
Future<bool> requestAndroidWidgetPin() async {
  if (kIsWeb || !Platform.isAndroid) {
    return false;
  }
  try {
    if (await HomeWidget.isRequestPinWidgetSupported() != true) {
      return false;
    }
    await HomeWidget.requestPinWidget(
        androidName: kAffirmationWidgetAndroidName);
    return true;
  } catch (_) {
    return false;
  }
}

/// Indique si le widget Phil'O est installé (écran d'accueil ou écran
/// verrouillé).
///
/// Retourne `null` quand on ne peut pas le savoir : sans widget sur ce
/// téléphone ([hasHomeWidget]) ou si le système ne répond pas.
Future<bool?> isAffirmationWidgetInstalled() async {
  if (!hasHomeWidget) {
    return null;
  }
  try {
    final widgets = await HomeWidget.getInstalledWidgets();
    final installed = widgets.any((w) =>
        w.iOSKind == kAffirmationWidgetKind ||
        (w.androidClassName?.endsWith(kAffirmationWidgetAndroidName) ?? false));
    _trackInstalled(installed);
    return installed;
  } catch (_) {
    return null;
  }
}

bool? _lastInstalled;

/// Suivi dans Firestore (`stats.widget`) : installé ou non, et date de la
/// première installation. Écrit seulement quand l'état change.
void _trackInstalled(bool installed) {
  if (installed == _lastInstalled) {
    return;
  }
  _lastInstalled = installed;
  unawaited(UserStats.set({'widget.installed': installed}));
  if (installed) {
    unawaited(UserStats.once('widget.installedAt'));
  }
}

/// Affirmation actuellement affichée par le widget, sans la changer.
Future<String?> currentWidgetAffirmation() async {
  try {
    await HomeWidget.setAppGroupId(_appGroupId);
    final json = await HomeWidget.getWidgetData<String>(_storageKey);
    if (json == null) {
      return null;
    }
    final payload = jsonDecode(json) as Map<String, dynamic>;
    final affirmations =
        (payload['affirmations'] as List?)?.whereType<String>().toList() ??
            const <String>[];
    if (affirmations.isEmpty) {
      return null;
    }
    final index = (payload['currentIndex'] as num?)?.toInt() ?? 0;
    return affirmations[index % affirmations.length];
  } catch (_) {
    return null;
  }
}
