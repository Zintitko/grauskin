import 'dart:async';
import 'dart:io';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/ad_config.dart';

enum RewardedAdOutcome {
  earned,
  dismissedEarly,
  failedToLoad,
}

/// Central AdMob manager implementing all placement, cooldown, frequency,
/// grace-period, and 3-video-ad download gate rules.
class AdManager extends ChangeNotifier {
  AdManager({
    AdConfig? initialConfig,
    DateTime Function()? clock,
  })  : _config = initialConfig ?? const AdConfig(),
        _clock = clock ?? DateTime.now;

  static const _kFirstSeenMsKey = 'grau_ad_first_seen_ms';
  static const _kLastAppOpenMsKey = 'grau_ad_last_app_open_ms';
  static const _kInterDayKey = 'grau_ad_inter_day';
  static const _kInterDayCountKey = 'grau_ad_inter_day_count';

  final DateTime Function() _clock;

  AdConfig _config;
  AdConfig get config => _config;

  bool _sdkInitialized = false;
  bool get sdkInitialized => _sdkInitialized;

  // Persisted / runtime counters
  DateTime? _firstSeenAt;
  DateTime? _lastInterstitialOrFullScreenAt;
  DateTime? _lastAppOpenAt;
  int _sessionInterstitialCount = 0;
  int _dailyInterstitialCount = 0;
  String _dailyCounterDate = '';
  int _totalTrackedActions = 0;
  final Map<String, int> _eventActionCounts = {};

  // Preloaded AdMob instances (iOS / Android only)
  InterstitialAd? _interstitialAd;
  bool _isLoadingInterstitial = false;

  RewardedAd? _rewardedAd;
  bool _isLoadingRewarded = false;

  AppOpenAd? _appOpenAd;
  bool _isLoadingAppOpen = false;
  bool _isShowingFullScreenAd = false;

  String _todayKey() {
    final now = _clock();
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '${now.year}-$m-$d';
  }

  void updateConfig(AdConfig newConfig) {
    _config = newConfig;
    notifyListeners();
    if (_sdkInitialized && AdConfig.isMobileAdsSupported && !_config.adsDisabled) {
      _preloadAll();
    }
  }

  Future<void> initialize() async {
    await _loadPersistedState();

    if (!AdConfig.isMobileAdsSupported) {
      notifyListeners();
      return;
    }

    try {
      // Request App Tracking Transparency (ATT) on iOS before initializing ads
      if (!kIsWeb && Platform.isIOS) {
        final status =
            await AppTrackingTransparency.trackingAuthorizationStatus;
        if (status == TrackingStatus.notDetermined) {
          await Future<void>.delayed(const Duration(milliseconds: 500));
          await AppTrackingTransparency.requestTrackingAuthorization();
        }
      }

      await MobileAds.instance.initialize();
      _sdkInitialized = true;
      notifyListeners();

      if (!_config.adsDisabled) {
        _preloadAll();
      }
    } catch (e) {
      debugPrint('AdManager.initialize error: $e');
    }
  }

  Future<void> _loadPersistedState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = _clock();

      final firstMs = prefs.getInt(_kFirstSeenMsKey);
      if (firstMs != null && firstMs > 0) {
        _firstSeenAt = DateTime.fromMillisecondsSinceEpoch(firstMs);
      } else {
        _firstSeenAt = now;
        await prefs.setInt(_kFirstSeenMsKey, now.millisecondsSinceEpoch);
      }

      final lastOpenMs = prefs.getInt(_kLastAppOpenMsKey);
      if (lastOpenMs != null && lastOpenMs > 0) {
        _lastAppOpenAt = DateTime.fromMillisecondsSinceEpoch(lastOpenMs);
      }

      final today = _todayKey();
      final savedDay = prefs.getString(_kInterDayKey) ?? '';
      if (savedDay == today) {
        _dailyCounterDate = today;
        _dailyInterstitialCount = prefs.getInt(_kInterDayCountKey) ?? 0;
      } else {
        _dailyCounterDate = today;
        _dailyInterstitialCount = 0;
      }
    } catch (e) {
      debugPrint('AdManager._loadPersistedState error: $e');
      _firstSeenAt ??= _clock();
      _dailyCounterDate = _todayKey();
    }
  }

  Future<void> _persistDailyInterstitialCount() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kInterDayKey, _dailyCounterDate);
      await prefs.setInt(_kInterDayCountKey, _dailyInterstitialCount);
    } catch (_) {}
  }

  Future<void> _persistLastAppOpen() async {
    if (_lastAppOpenAt == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        _kLastAppOpenMsKey,
        _lastAppOpenAt!.millisecondsSinceEpoch,
      );
    } catch (_) {}
  }

  // ---- Pure rule evaluation (unit-tested directly) ----

  bool get inGracePeriod {
    if (_config.gracePeriodMinutes <= 0) return false;
    final first = _firstSeenAt;
    if (first == null) return false;
    return _clock().difference(first).inMinutes < _config.gracePeriodMinutes;
  }

  bool get areAdsAllowed => !_config.adsDisabled && !inGracePeriod;

  bool canShowBannerOnScreen(String screenName) {
    if (!areAdsAllowed || !_config.banner.enabled) return false;
    if (_config.banner.allowedScreens.isEmpty) return true;
    return _config.banner.allowedScreens.contains(screenName);
  }

  bool get canShowNativeAds => areAdsAllowed && _config.nativeAd.enabled;

  bool get canShowHouseAds =>
      _config.houseAd.enabled && _config.houseAd.showInFeed;

  bool get canShowAppOpen {
    if (!areAdsAllowed || !_config.appOpen.enabled) return false;
    if (_isShowingFullScreenAd) return false;
    final last = _lastAppOpenAt;
    if (last == null) return true;
    return _clock().difference(last) >=
        Duration(hours: _config.appOpen.cooldownHours);
  }

  /// Evaluates interstitial action counters, warm-up (`inicio`), cooldown (`intervalo`),
  /// session cap (`max`), and daily cap (`max_dia`).
  ///
  /// Returns `true` when an interstitial should be shown for [eventName].
  bool evaluateInterstitialTrigger(String eventName) {
    final inter = _config.interstitial;
    if (!areAdsAllowed || !inter.enabled || _isShowingFullScreenAd) {
      return false;
    }

    final threshold = inter.eventThresholds[eventName];
    if (threshold == null || threshold <= 0) return false;

    _syncDailyCounterIfNewDay();

    _totalTrackedActions++;
    final count = (_eventActionCounts[eventName] ?? 0) + 1;
    _eventActionCounts[eventName] = count;

    // Warm-up: wait until at least `inicio` total actions have occurred
    if (_totalTrackedActions < inter.minActionsBeforeFirst) {
      return false;
    }

    // Frequency: only fire every Nth occurrence of this event
    if (count % threshold != 0) {
      return false;
    }

    // Session & daily limits
    if (_sessionInterstitialCount >= inter.maxPerSession) return false;
    if (_dailyInterstitialCount >= inter.maxPerDay) return false;

    // Cooldown since last full-screen ad (interstitial, rewarded, or app open)
    final last = _lastInterstitialOrFullScreenAt;
    if (last != null &&
        _clock().difference(last).inSeconds < inter.cooldownSeconds) {
      return false;
    }

    return true;
  }

  void recordInterstitialShown() {
    _syncDailyCounterIfNewDay();
    _sessionInterstitialCount++;
    _dailyInterstitialCount++;
    _lastInterstitialOrFullScreenAt = _clock();
    _persistDailyInterstitialCount();
  }

  /// Matches `anuncios.js` `eventoNativo`: after a Rewarded or App Open ad,
  /// suppress interstitials for the full cooldown window (no back-to-back ads).
  void recordOtherFullScreenAdShown({bool isAppOpen = false}) {
    final now = _clock();
    _lastInterstitialOrFullScreenAt = now;
    if (isAppOpen) {
      _lastAppOpenAt = now;
      _persistLastAppOpen();
    }
  }

  void _syncDailyCounterIfNewDay() {
    final today = _todayKey();
    if (_dailyCounterDate != today) {
      _dailyCounterDate = today;
      _dailyInterstitialCount = 0;
    }
  }

  // ---- Preloading & Showing Real AdMob Ads ----

  void _preloadAll() {
    _loadInterstitial();
    _loadRewarded();
    _loadAppOpen();
  }

  void _loadInterstitial() {
    if (!AdConfig.isMobileAdsSupported ||
        _isLoadingInterstitial ||
        _interstitialAd != null ||
        !_config.interstitial.enabled) {
      return;
    }
    _isLoadingInterstitial = true;
    InterstitialAd.load(
      adUnitId: AdConfig.interstitialUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _isLoadingInterstitial = false;
          _interstitialAd = ad;
        },
        onAdFailedToLoad: (error) {
          _isLoadingInterstitial = false;
          _interstitialAd = null;
          debugPrint('Interstitial load failed: $error');
        },
      ),
    );
  }

  void _loadRewarded() {
    if (!AdConfig.isMobileAdsSupported ||
        _isLoadingRewarded ||
        _rewardedAd != null ||
        !_config.rewardedEnabled) {
      return;
    }
    _isLoadingRewarded = true;
    RewardedAd.load(
      adUnitId: AdConfig.rewardedUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _isLoadingRewarded = false;
          _rewardedAd = ad;
        },
        onAdFailedToLoad: (error) {
          _isLoadingRewarded = false;
          _rewardedAd = null;
          debugPrint('Rewarded load failed: $error');
        },
      ),
    );
  }

  void _loadAppOpen() {
    if (!AdConfig.isMobileAdsSupported ||
        _isLoadingAppOpen ||
        _appOpenAd != null ||
        !_config.appOpen.enabled) {
      return;
    }
    _isLoadingAppOpen = true;
    AppOpenAd.load(
      adUnitId: AdConfig.appOpenUnitId,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _isLoadingAppOpen = false;
          _appOpenAd = ad;
        },
        onAdFailedToLoad: (error) {
          _isLoadingAppOpen = false;
          _appOpenAd = null;
          debugPrint('AppOpen load failed: $error');
        },
      ),
    );
  }

  /// Tracks a user action (`abrir_skin`, `busca`, `ver_mais`, `perfil`, `baixar`, `publicar`)
  /// and displays an Interstitial if all rules pass and an ad is ready.
  Future<bool> trackActionAndMaybeShowInterstitial(String eventName) async {
    if (!evaluateInterstitialTrigger(eventName)) return false;
    if (!AdConfig.isMobileAdsSupported) return false;

    final ad = _interstitialAd;
    if (ad == null) {
      _loadInterstitial();
      return false;
    }

    _interstitialAd = null;
    _isShowingFullScreenAd = true;
    final completer = Completer<bool>();

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {
        recordInterstitialShown();
      },
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _isShowingFullScreenAd = false;
        _loadInterstitial();
        if (!completer.isCompleted) completer.complete(true);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _isShowingFullScreenAd = false;
        _loadInterstitial();
        if (!completer.isCompleted) completer.complete(false);
      },
    );

    await ad.show();
    return completer.future;
  }

  /// Shows App Open ad if the 2-hour cooldown has elapsed and an ad is loaded.
  Future<bool> showAppOpenIfEligible() async {
    if (!canShowAppOpen || !AdConfig.isMobileAdsSupported) return false;
    final ad = _appOpenAd;
    if (ad == null) {
      _loadAppOpen();
      return false;
    }

    _appOpenAd = null;
    _isShowingFullScreenAd = true;
    final completer = Completer<bool>();

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {
        recordOtherFullScreenAdShown(isAppOpen: true);
      },
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _isShowingFullScreenAd = false;
        _loadAppOpen();
        if (!completer.isCompleted) completer.complete(true);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _isShowingFullScreenAd = false;
        _loadAppOpen();
        if (!completer.isCompleted) completer.complete(false);
      },
    );

    await ad.show();
    return completer.future;
  }

  /// Loads (if needed) and displays ONE Rewarded Video Ad.
  /// Returns [RewardedAdOutcome.earned] ONLY if the user completed the full video.
  Future<RewardedAdOutcome> showOneRewardedVideoAd() async {
    if (!AdConfig.isMobileAdsSupported) {
      // Desktop/Web preview fallback is handled in RewardedDownloadGateSheet
      return RewardedAdOutcome.failedToLoad;
    }

    RewardedAd? ad = _rewardedAd;
    _rewardedAd = null;

    if (ad == null) {
      final loadCompleter = Completer<RewardedAd?>();
      await RewardedAd.load(
        adUnitId: AdConfig.rewardedUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (loaded) {
            if (!loadCompleter.isCompleted) loadCompleter.complete(loaded);
          },
          onAdFailedToLoad: (error) {
            debugPrint('On-demand Rewarded load failed: $error');
            if (!loadCompleter.isCompleted) loadCompleter.complete(null);
          },
        ),
      );
      ad = await loadCompleter.future.timeout(
        const Duration(seconds: 12),
        onTimeout: () => null,
      );
    }

    if (ad == null) {
      _loadRewarded();
      return RewardedAdOutcome.failedToLoad;
    }

    _isShowingFullScreenAd = true;
    bool earned = false;
    final showCompleter = Completer<RewardedAdOutcome>();

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {
        recordOtherFullScreenAdShown();
      },
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _isShowingFullScreenAd = false;
        _loadRewarded();
        if (!showCompleter.isCompleted) {
          showCompleter.complete(
            earned
                ? RewardedAdOutcome.earned
                : RewardedAdOutcome.dismissedEarly,
          );
        }
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _isShowingFullScreenAd = false;
        _loadRewarded();
        if (!showCompleter.isCompleted) {
          showCompleter.complete(RewardedAdOutcome.failedToLoad);
        }
      },
    );

    await ad.show(
      onUserEarnedReward: (_, _) {
        earned = true;
      },
    );

    return showCompleter.future;
  }

  @override
  void dispose() {
    _interstitialAd?.dispose();
    _rewardedAd?.dispose();
    _appOpenAd?.dispose();
    super.dispose();
  }
}
