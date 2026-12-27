import 'dart:io';

import 'package:flutter/foundation.dart';

class InterstitialAdConfig {
  final bool enabled;
  final Map<String, int> eventThresholds;
  final int cooldownSeconds;
  final int maxPerSession;
  final int maxPerDay;
  final int minActionsBeforeFirst;

  const InterstitialAdConfig({
    this.enabled = true,
    this.eventThresholds = const {
      'abrir_skin': 3,
      'ver_mais': 5,
      'perfil': 5,
      'busca': 2,
      'baixar': 1,
      'publicar': 2,
    },
    this.cooldownSeconds = 60,
    this.maxPerSession = 10,
    this.maxPerDay = 10,
    this.minActionsBeforeFirst = 3,
  });

  factory InterstitialAdConfig.fromJson(Map<String, dynamic> json) {
    final rawEvents = json['eventos'];
    final events = <String, int>{
      'abrir_skin': 3,
      'ver_mais': 5,
      'perfil': 5,
      'busca': 2,
      'baixar': 1,
      'publicar': 2,
    };
    if (rawEvents is Map<String, dynamic>) {
      rawEvents.forEach((key, value) {
        final n = (value as num?)?.toInt();
        if (n != null && n > 0) {
          events[key] = n;
        }
      });
    }
    return InterstitialAdConfig(
      enabled: json['ativo'] != false,
      eventThresholds: events,
      cooldownSeconds: (json['intervalo'] as num?)?.toInt() ?? 60,
      maxPerSession: (json['max'] as num?)?.toInt() ?? 10,
      maxPerDay: (json['max_dia'] as num?)?.toInt() ?? 10,
      minActionsBeforeFirst: (json['inicio'] as num?)?.toInt() ?? 3,
    );
  }
}

class BannerAdConfig {
  final bool enabled;
  final String position;
  final List<String> allowedScreens;

  const BannerAdConfig({
    this.enabled = true,
    this.position = 'rodape',
    this.allowedScreens = const [
      'inicio',
      'buscar',
      'modelo',
      'enviar',
      'salvos',
      'conta',
      'autor',
      'ranking',
      'skin',
    ],
  });

  factory BannerAdConfig.fromJson(Map<String, dynamic> json) {
    final telasRaw = json['telas'];
    final telas = telasRaw is List<dynamic>
        ? telasRaw.map((e) => e.toString()).toList()
        : const [
            'inicio',
            'buscar',
            'modelo',
            'enviar',
            'salvos',
            'conta',
            'autor',
            'ranking',
            'skin',
          ];
    return BannerAdConfig(
      enabled: json['ativo'] != false,
      position: (json['posicao'] ?? 'rodape').toString(),
      allowedScreens: telas,
    );
  }
}

class AppOpenAdConfig {
  final bool enabled;
  final int cooldownHours;

  const AppOpenAdConfig({
    this.enabled = true,
    this.cooldownHours = 2,
  });

  factory AppOpenAdConfig.fromJson(Map<String, dynamic> json) {
    return AppOpenAdConfig(
      enabled: json['ativo'] != false,
      cooldownHours: (json['intervalo'] as num?)?.toInt() ?? 2,
    );
  }
}

class NativeAdConfig {
  final bool enabled;
  final int everyNItems;

  const NativeAdConfig({
    this.enabled = true,
    this.everyNItems = 3,
  });

  factory NativeAdConfig.fromJson(Map<String, dynamic> json) {
    return NativeAdConfig(
      enabled: json['ativo'] != false,
      everyNItems: (json['cada'] as num?)?.toInt() ?? 3,
    );
  }
}

class HouseAdConfig {
  final bool enabled;
  final int everyNItems;
  final String instagramHandle;
  final String title;
  final String subtitle;
  final String logoUrl;
  final bool showInFeed;

  const HouseAdConfig({
    this.enabled = true,
    this.everyNItems = 8,
    this.instagramHandle = 'skinsprojetograu2',
    this.title = 'Skins novas todo dia no Instagram',
    this.subtitle =
        'Siga e veja as skins mais brabas do PG2 antes de todo mundo.',
    this.logoUrl =
        'https://skinsprojetograu2.top/wp-content/plugins/grau-lite/app/logo-instagram.png',
    this.showInFeed = true,
  });

  String get instagramUrl => 'https://instagram.com/$instagramHandle';

  factory HouseAdConfig.fromJson(Map<String, dynamic> json) {
    return HouseAdConfig(
      enabled: json['ativo'] != false,
      everyNItems: (json['cada'] as num?)?.toInt() ?? 8,
      instagramHandle: (json['ig'] ?? 'skinsprojetograu2').toString(),
      title: (json['igTitulo'] ?? 'Skins novas todo dia no Instagram')
          .toString(),
      subtitle: (json['igTexto'] ??
              'Siga e veja as skins mais brabas do PG2 antes de todo mundo.')
          .toString(),
      logoUrl: (json['igLogo'] ?? '').toString(),
      showInFeed: json['feed'] != false,
    );
  }
}

/// Ad placement rules & AdMob unit IDs.
///
/// Always uses your own AdMob Unit IDs via `--dart-define` (or Google's official
/// test IDs when not provided / in debug mode) — never reuses third-party IDs.
class AdConfig {
  final bool adsDisabled;
  final int gracePeriodMinutes;
  final bool rewardedEnabled;
  final int requiredRewardedAdsForDownload;
  final bool allowFallbackIfNoFill;
  final InterstitialAdConfig interstitial;
  final BannerAdConfig banner;
  final AppOpenAdConfig appOpen;
  final NativeAdConfig nativeAd;
  final HouseAdConfig houseAd;

  const AdConfig({
    this.adsDisabled = false,
    this.gracePeriodMinutes = 0,
    this.rewardedEnabled = true,
    this.requiredRewardedAdsForDownload = 3,
    this.allowFallbackIfNoFill = false,
    this.interstitial = const InterstitialAdConfig(),
    this.banner = const BannerAdConfig(),
    this.appOpen = const AppOpenAdConfig(),
    this.nativeAd = const NativeAdConfig(),
    this.houseAd = const HouseAdConfig(),
  });

  // Compile-time AdMob unit IDs.
  // Release builds default to your production iOS unit IDs; debug builds
  // automatically use Google's official test IDs to prevent invalid traffic.
  static const bool _useTestIds = bool.fromEnvironment(
    'ADMOB_USE_TEST_IDS',
    defaultValue: false,
  );
  static const String _prodIosBannerId = String.fromEnvironment(
    'ADMOB_IOS_BANNER_ID',
    defaultValue: 'ca-app-pub-6687779687898901/7340060541',
  );
  static const String _prodIosInterstitialId = String.fromEnvironment(
    'ADMOB_IOS_INTERSTITIAL_ID',
    defaultValue: 'ca-app-pub-6687779687898901/5392554058',
  );
  static const String _prodIosRewardedId = String.fromEnvironment(
    'ADMOB_IOS_REWARDED_ID',
    defaultValue: 'ca-app-pub-6687779687898901/8457701092',
  );
  static const String _prodIosAppOpenId = String.fromEnvironment(
    'ADMOB_IOS_APP_OPEN_ID',
    defaultValue: 'ca-app-pub-6687779687898901/2299486852',
  );
  static const String _prodIosNativeId = String.fromEnvironment(
    'ADMOB_IOS_NATIVE_ID',
    defaultValue: 'ca-app-pub-6687779687898901/8597301897',
  );

  static const String _prodAndroidBannerId =
      String.fromEnvironment('ADMOB_ANDROID_BANNER_ID');
  static const String _prodAndroidInterstitialId =
      String.fromEnvironment('ADMOB_ANDROID_INTERSTITIAL_ID');
  static const String _prodAndroidRewardedId =
      String.fromEnvironment('ADMOB_ANDROID_REWARDED_ID');
  static const String _prodAndroidAppOpenId =
      String.fromEnvironment('ADMOB_ANDROID_APP_OPEN_ID');
  static const String _prodAndroidNativeId =
      String.fromEnvironment('ADMOB_ANDROID_NATIVE_ID');

  // Official Google AdMob Test Ad Unit IDs
  static const String _testIosBanner = 'ca-app-pub-3940256099942544/2435281174';
  static const String _testIosInterstitial =
      'ca-app-pub-3940256099942544/4411468910';
  static const String _testIosRewarded =
      'ca-app-pub-3940256099942544/1712485313';
  static const String _testIosAppOpen =
      'ca-app-pub-3940256099942544/5575463023';
  static const String _testIosNative = 'ca-app-pub-3940256099942544/3986624511';

  static const String _testAndroidBanner =
      'ca-app-pub-3940256099942544/9214589741';
  static const String _testAndroidInterstitial =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testAndroidRewarded =
      'ca-app-pub-3940256099942544/5224354917';
  static const String _testAndroidAppOpen =
      'ca-app-pub-3940256099942544/9257395921';
  static const String _testAndroidNative =
      'ca-app-pub-3940256099942544/2247696110';

  static bool get isMobileAdsSupported =>
      !kIsWeb && (Platform.isIOS || Platform.isAndroid);

  static bool get _shouldUseTestIds => kDebugMode || _useTestIds;

  static String get bannerUnitId {
    if (!kIsWeb && Platform.isIOS) {
      return (!_shouldUseTestIds && _prodIosBannerId.isNotEmpty)
          ? _prodIosBannerId
          : _testIosBanner;
    }
    return (!_shouldUseTestIds && _prodAndroidBannerId.isNotEmpty)
        ? _prodAndroidBannerId
        : _testAndroidBanner;
  }

  static String get interstitialUnitId {
    if (!kIsWeb && Platform.isIOS) {
      return (!_shouldUseTestIds && _prodIosInterstitialId.isNotEmpty)
          ? _prodIosInterstitialId
          : _testIosInterstitial;
    }
    return (!_shouldUseTestIds && _prodAndroidInterstitialId.isNotEmpty)
        ? _prodAndroidInterstitialId
        : _testAndroidInterstitial;
  }

  static String get rewardedUnitId {
    if (!kIsWeb && Platform.isIOS) {
      return (!_shouldUseTestIds && _prodIosRewardedId.isNotEmpty)
          ? _prodIosRewardedId
          : _testIosRewarded;
    }
    return (!_shouldUseTestIds && _prodAndroidRewardedId.isNotEmpty)
        ? _prodAndroidRewardedId
        : _testAndroidRewarded;
  }

  static String get appOpenUnitId {
    if (!kIsWeb && Platform.isIOS) {
      return (!_shouldUseTestIds && _prodIosAppOpenId.isNotEmpty)
          ? _prodIosAppOpenId
          : _testIosAppOpen;
    }
    return (!_shouldUseTestIds && _prodAndroidAppOpenId.isNotEmpty)
        ? _prodAndroidAppOpenId
        : _testAndroidAppOpen;
  }

  static String get nativeUnitId {
    if (!kIsWeb && Platform.isIOS) {
      return (!_shouldUseTestIds && _prodIosNativeId.isNotEmpty)
          ? _prodIosNativeId
          : _testIosNative;
    }
    return (!_shouldUseTestIds && _prodAndroidNativeId.isNotEmpty)
        ? _prodAndroidNativeId
        : _testAndroidNative;
  }

  factory AdConfig.fromJson(Map<String, dynamic> json) {
    final interMap = json['inter'] as Map<String, dynamic>? ?? const {};
    final bannerMap = json['banner'] as Map<String, dynamic>? ?? const {};
    final openMap = json['abertura'] as Map<String, dynamic>? ?? const {};
    final nativeMap = json['nativo'] as Map<String, dynamic>? ?? const {};
    final casaMap = json['casa'] as Map<String, dynamic>? ?? const {};

    return AdConfig(
      adsDisabled: json['semAnuncio'] == true,
      gracePeriodMinutes: (json['carencia'] as num?)?.toInt() ?? 0,
      rewardedEnabled: json['ativos'] != false,
      // Explicitly enforce 3 video ads required before unlocking a download.
      requiredRewardedAdsForDownload: 3,
      allowFallbackIfNoFill: false,
      interstitial: InterstitialAdConfig.fromJson(interMap),
      banner: BannerAdConfig.fromJson(bannerMap),
      appOpen: AppOpenAdConfig.fromJson(openMap),
      nativeAd: NativeAdConfig.fromJson(nativeMap),
      houseAd: HouseAdConfig.fromJson(casaMap),
    );
  }
}
