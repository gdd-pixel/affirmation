import 'dart:io' show Platform;
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';
import 'tester_mode.dart';
import 'package:flutter/services.dart';

export 'package:purchases_flutter/purchases_flutter.dart'
    show Package, Offering;

Offerings? _offerings;
CustomerInfo? _customerInfo;
String? _loggedInUid;
bool _isConfigured = false;

Offerings? get offerings => _offerings;

/// Offre RevenueCat des paywalls de 2026 (annuel 59,99 €, hebdomadaire,
/// offre réduite avec essai). Les versions déjà publiées gardent l'offre
/// courante et ses prix. Tant que l'offre 2026 n'a pas d'annuel sur ce store
/// (produits App Store pas encore créés), l'offre courante.
const kPaywallOffering = 'paywall_2026';

Offering? get paywallOffering {
  final offering = _offerings?.getOffering(kPaywallOffering);
  return offering?.annual != null ? offering : _offerings?.current;
}

CustomerInfo? get customerInfo => _customerInfo;
bool get isConfigured => _isConfigured;

set customerInfo(CustomerInfo? customerInfo) => _customerInfo = customerInfo;

Future initialize(
  String appStoreKey,
  String playStoreKey, {
  String webKey = '',
  bool debugLogEnabled = false,
  bool loadDataAfterLaunch = false,
}) async {
  // Avant RevenueCat : actif même si sa configuration échoue.
  await _loadTesterPremium();
  try {
    // Set log level before configuration
    await Purchases.setLogLevel(
      debugLogEnabled ? LogLevel.debug : LogLevel.info,
    );

    // Configure based on platform
    PurchasesConfiguration configuration;
    if (kIsWeb) {
      if (webKey.isEmpty) {
        print(
          'RevenueCat web support requires a web API key. '
          'RevenueCat features will be disabled in Test Mode.',
        );
        return;
      }
      configuration = PurchasesConfiguration(webKey);
    } else if (Platform.isIOS) {
      configuration = PurchasesConfiguration(appStoreKey);
    } else if (Platform.isAndroid) {
      configuration = PurchasesConfiguration(playStoreKey);
    } else {
      print("RevenueCat is not supported on this platform.");
      return;
    }

    await Purchases.configure(configuration);
    _isConfigured = true;

    if (loadDataAfterLaunch) {
      loadCustomerInfo();
      loadOfferings();
    } else {
      await loadCustomerInfo();
      await loadOfferings();
    }

    Purchases.addCustomerInfoUpdateListener((info) {
      customerInfo = info;
    });
  } on Exception catch (e) {
    print("RevenueCat initialization failed: $e");
  }
}

// Purchase a package.
Future<bool> purchasePackage(String package) async {
  if (!_isConfigured) {
    print('RevenueCat is not configured. Cannot purchase package.');
    return false;
  }
  try {
    final revenueCatPackage = paywallOffering?.getPackage(package);
    if (revenueCatPackage == null) {
      return false;
    }
    // v9.0+: purchasePackage returns PurchaseResult instead of CustomerInfo
    final result = await Purchases.purchasePackage(revenueCatPackage);
    customerInfo = result.customerInfo;
    return true;
  } catch (_) {
    return false;
  }
}

/// Debug uniquement : l'app se comporte comme si l'utilisateur était abonné,
/// pour tester les fonctionnalités premium sans acheter.
/// Pour tester en non-abonné (paywalls) : --dart-define=FREE_USER=true
const bool kDebugForcePremium =
    kDebugMode && !bool.fromEnvironment('FREE_USER');

const _debugPremiumEntitlement = 'accespremium';

/// Versions de test uniquement (voir `kTesterTools`, jamais l'App Store ni
/// TestFlight) : premium débloqué par le geste secret du paywall.
const _testerPremiumKey = 'tester_premium';
bool _testerPremium = false;

bool get _hasTesterPremium => kTesterTools && _testerPremium;

/// Active le premium « testeur » sur ce téléphone (versions de test
/// uniquement ; sans effet dans la version publiée).
Future<void> enableTesterPremium() async {
  if (!kTesterTools) {
    return;
  }
  _testerPremium = true;
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_testerPremiumKey, true);
  } catch (_) {}
}

Future<void> _loadTesterPremium() async {
  if (!kTesterTools) {
    return;
  }
  try {
    final prefs = await SharedPreferences.getInstance();
    _testerPremium = prefs.getBool(_testerPremiumKey) ?? false;
  } catch (_) {}
}

List<String> get activeEntitlementIds {
  final ids = _customerInfo != null
      ? _customerInfo!.entitlements.active.values
          .map((e) => e.identifier)
          .toList()
      : <String>[];
  if ((kDebugForcePremium || _hasTesterPremium) &&
      !ids.contains(_debugPremiumEntitlement)) {
    ids.add(_debugPremiumEntitlement);
  }
  return ids;
}

Future loadOfferings() async {
  if (!_isConfigured) {
    return;
  }
  try {
    _offerings = await Purchases.getOfferings();
  } on PlatformException catch (e) {
    print("Error loading offerings info: $e");
  }
  await _loadTrialEligibility();
}

/// L'utilisateur a eu Premium (essai ou abonnement) et ne l'a plus.
bool get premiumLapsed {
  final info = _customerInfo?.entitlements.all['accespremium'];
  return info != null &&
      !info.isActive &&
      !activeEntitlementIds.contains('accespremium');
}

/// Le dernier Premium de l'utilisateur était un essai gratuit.
bool get lapsedFromTrial =>
    _customerInfo?.entitlements.all['accespremium']?.periodType ==
    PeriodType.trial;

/// Produits dont l'utilisateur a déjà utilisé l'essai gratuit (iPhone).
/// Sur iPhone, l'essai fait partie du produit même si l'utilisateur n'y a
/// plus droit ; sur Android, Google Play ne renvoie que les offres
/// auxquelles il a droit.
Set<String> _trialIneligible = {};

/// L'essai gratuit de [product] est proposé à cet utilisateur.
bool trialAvailable(StoreProduct product) =>
    !_trialIneligible.contains(product.identifier);

Future<void> _loadTrialEligibility() async {
  if (kIsWeb || !Platform.isIOS) {
    return;
  }
  final ids = [
    for (final package in paywallOffering?.availablePackages ?? <Package>[])
      package.storeProduct.identifier,
  ];
  if (ids.isEmpty) {
    return;
  }
  try {
    final eligibility =
        await Purchases.checkTrialOrIntroductoryPriceEligibility(ids);
    _trialIneligible = {
      for (final entry in eligibility.entries)
        if (entry.value.status ==
            IntroEligibilityStatus.introEligibilityStatusIneligible)
          entry.key,
    };
  } on PlatformException catch (e) {
    print("Error loading trial eligibility: $e");
  }
}

Future loadCustomerInfo() async {
  if (!_isConfigured) {
    return;
  }
  try {
    _customerInfo = await Purchases.getCustomerInfo();
  } on PlatformException catch (e) {
    print("Error loading purchaser info: $e");
  }
}

// Return if the user has the entitlement.
// Return null on errors.
// Returns false if RevenueCat is not configured (e.g., no web billing key in Test Mode).
Future<bool?> isEntitled(String entitlementId) async {
  if ((kDebugForcePremium || _hasTesterPremium) &&
      entitlementId == _debugPremiumEntitlement) {
    return true;
  }
  if (!_isConfigured) {
    // Return false instead of null to indicate no entitlement when unconfigured.
    // This allows Test Mode to work without a web billing key.
    return false;
  }
  try {
    customerInfo = await Purchases.getCustomerInfo();
    return customerInfo!.entitlements.all[entitlementId]?.isActive ?? false;
  } on Exception catch (e) {
    print("Unable to check RevenueCat entitlements: $e");
    return null;
  }
}

// https://docs.revenuecat.com/docs/user-ids
Future login(String? uid) async {
  if (!_isConfigured) {
    return;
  }
  if (uid == _loggedInUid) {
    return;
  }
  try {
    if (uid != null) {
      customerInfo = (await Purchases.logIn(uid)).customerInfo;
    } else {
      customerInfo = await Purchases.logOut();
    }
    _loggedInUid = uid;
  } on Exception catch (e) {
    print("Unable to logIn or logOut user in RevenueCat: $e");
  }
}

// https://docs.revenuecat.com/docs/restoring-purchases
Future restorePurchases() async {
  if (!_isConfigured) {
    return;
  }
  // Note: On web, purchases are automatically restored by Web Billing.
  // This method is only needed for iOS/Android.
  if (kIsWeb) {
    print(
      'Restore purchases is not needed on web - Web Billing handles this automatically.',
    );
    return;
  }
  try {
    customerInfo = await Purchases.restorePurchases();
  } on PlatformException catch (e) {
    print("Unable to restore purchases in RevenueCat: $e");
  }
}
