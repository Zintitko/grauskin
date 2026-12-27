import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skins_pg2_flutter/data/services/ad_manager.dart';
import 'package:skins_pg2_flutter/domain/models/ad_config.dart';
import 'package:skins_pg2_flutter/domain/models/grau_config.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AdConfig & AdManager rules', () {
    test('parses real GRAU_CONFIG.anuncios and enforces 3 rewarded videos for download', () {
      final raw = File('assets/data/grau_config_fallback.json').readAsStringSync();
      final cfg = GrauConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      final ad = cfg.adConfig;

      expect(ad.adsDisabled, isFalse);
      expect(ad.requiredRewardedAdsForDownload, 3);
      expect(ad.interstitial.cooldownSeconds, 60);
      expect(ad.interstitial.maxPerSession, 10);
      expect(ad.interstitial.maxPerDay, 10);
      expect(ad.interstitial.minActionsBeforeFirst, 3);
      expect(ad.interstitial.eventThresholds['abrir_skin'], 3);
      expect(ad.interstitial.eventThresholds['busca'], 2);
      expect(ad.interstitial.eventThresholds['ver_mais'], 5);
      expect(ad.interstitial.eventThresholds['perfil'], 5);
      expect(ad.appOpen.cooldownHours, 2);
      expect(ad.nativeAd.everyNItems, 3);
      expect(ad.houseAd.everyNItems, 8);
      expect(ad.banner.allowedScreens, containsAll(['inicio', 'skin', 'ranking']));
    });

    test('interstitial obeys warm-up (inicio=3), per-event frequency, 60s cooldown, and daily cap', () async {
      var now = DateTime(2026, 12, 27, 10, 0, 0);
      final manager = AdManager(
        initialConfig: const AdConfig(
          interstitial: InterstitialAdConfig(
            enabled: true,
            eventThresholds: {'abrir_skin': 3, 'busca': 2},
            cooldownSeconds: 60,
            maxPerSession: 2,
            maxPerDay: 2,
            minActionsBeforeFirst: 3,
          ),
        ),
        clock: () => now,
      );
      await manager.initialize();

      // Action 1 & 2: warm-up not met yet, even for busca (threshold 2)
      expect(manager.evaluateInterstitialTrigger('busca'), isFalse);
      expect(manager.evaluateInterstitialTrigger('busca'), isFalse);

      // Action 3: abrir_skin count is 1 (not multiple of 3)
      expect(manager.evaluateInterstitialTrigger('abrir_skin'), isFalse);
      // Action 4: busca count is 3 (not multiple of 2)
      expect(manager.evaluateInterstitialTrigger('busca'), isFalse);
      // Action 5: busca count is 4 (multiple of 2) and total >= 3 -> FIRES!
      expect(manager.evaluateInterstitialTrigger('busca'), isTrue);
      manager.recordInterstitialShown();

      // Within 60s cooldown -> blocked even when abrir_skin hits count 3
      now = now.add(const Duration(seconds: 30));
      expect(manager.evaluateInterstitialTrigger('abrir_skin'), isFalse); // count 2
      expect(manager.evaluateInterstitialTrigger('abrir_skin'), isFalse); // count 3, blocked by 60s cooldown

      // Advance past 60s cooldown -> next busca multiple fires (2nd interstitial)
      now = now.add(const Duration(seconds: 35));
      expect(manager.evaluateInterstitialTrigger('busca'), isFalse); // count 5
      expect(manager.evaluateInterstitialTrigger('busca'), isTrue); // count 6 -> FIRES!
      manager.recordInterstitialShown();

      // Session cap (max=2) reached -> never fires again even after cooldown
      now = now.add(const Duration(minutes: 5));
      expect(manager.evaluateInterstitialTrigger('busca'), isFalse);
      expect(manager.evaluateInterstitialTrigger('busca'), isFalse);
    });

    test('rewarded or app-open ad suppresses interstitial for cooldown window', () async {
      var now = DateTime(2026, 12, 27, 12, 0, 0);
      final manager = AdManager(
        initialConfig: const AdConfig(
          interstitial: InterstitialAdConfig(
            enabled: true,
            eventThresholds: {'baixar': 1},
            cooldownSeconds: 60,
            minActionsBeforeFirst: 1,
          ),
        ),
        clock: () => now,
      );
      await manager.initialize();

      // Simulating a rewarded video completion resets the 60s interstitial timer
      manager.recordOtherFullScreenAdShown();

      now = now.add(const Duration(seconds: 40));
      expect(manager.evaluateInterstitialTrigger('baixar'), isFalse);

      now = now.add(const Duration(seconds: 25));
      expect(manager.evaluateInterstitialTrigger('baixar'), isTrue);
    });

    test('app open enforces 2-hour cooldown and respects semAnuncio & grace period', () async {
      var now = DateTime(2026, 12, 27, 12, 0, 0);
      final manager = AdManager(
        initialConfig: const AdConfig(
          gracePeriodMinutes: 10,
          appOpen: AppOpenAdConfig(enabled: true, cooldownHours: 2),
        ),
        clock: () => now,
      );
      await manager.initialize();

      // In 10-minute grace period -> blocked
      expect(manager.inGracePeriod, isTrue);
      expect(manager.canShowAppOpen, isFalse);
      expect(manager.canShowBannerOnScreen('inicio'), isFalse);

      // Past grace period -> allowed
      now = now.add(const Duration(minutes: 11));
      expect(manager.inGracePeriod, isFalse);
      expect(manager.canShowAppOpen, isTrue);
      expect(manager.canShowBannerOnScreen('inicio'), isTrue);
      expect(manager.canShowBannerOnScreen('unknown_screen'), isFalse);

      // Mark App Open shown -> blocked for 2 hours
      manager.recordOtherFullScreenAdShown(isAppOpen: true);
      now = now.add(const Duration(hours: 1, minutes: 59));
      expect(manager.canShowAppOpen, isFalse);

      now = now.add(const Duration(minutes: 2));
      expect(manager.canShowAppOpen, isTrue);

      // semAnuncio disables all ads
      manager.updateConfig(const AdConfig(adsDisabled: true));
      expect(manager.canShowAppOpen, isFalse);
      expect(manager.canShowBannerOnScreen('inicio'), isFalse);
      expect(manager.canShowNativeAds, isFalse);
    });
  });
}
