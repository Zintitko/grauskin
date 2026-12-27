import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:skins_pg2_flutter/data/services/ad_manager.dart';
import 'package:skins_pg2_flutter/domain/models/ad_config.dart';
import 'package:skins_pg2_flutter/ui/core/theme/grau_theme.dart';
import 'package:skins_pg2_flutter/ui/core/widgets/grau_widgets.dart';

/// Anchored bottom Banner Ad obeying `GRAU_CONFIG.anuncios.banner` screen rules,
/// `semAnuncio`, and `carencia`.
class GrauBannerAdSlot extends StatefulWidget {
  const GrauBannerAdSlot({
    super.key,
    required this.adManager,
    required this.screenName,
  });

  final AdManager adManager;
  final String screenName;

  @override
  State<GrauBannerAdSlot> createState() => _GrauBannerAdSlotState();
}

class _GrauBannerAdSlotState extends State<GrauBannerAdSlot> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    widget.adManager.addListener(_syncBanner);
    _syncBanner();
  }

  @override
  void didUpdateWidget(covariant GrauBannerAdSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.screenName != widget.screenName ||
        oldWidget.adManager != widget.adManager) {
      oldWidget.adManager.removeListener(_syncBanner);
      widget.adManager.addListener(_syncBanner);
      _syncBanner();
    }
  }

  void _syncBanner() {
    final allowed = AdConfig.isMobileAdsSupported &&
        widget.adManager.sdkInitialized &&
        widget.adManager.canShowBannerOnScreen(widget.screenName);

    if (!allowed) {
      if (_bannerAd != null) {
        _bannerAd?.dispose();
        _bannerAd = null;
        if (mounted) setState(() => _isLoaded = false);
      }
      return;
    }

    if (_bannerAd != null) return;

    final ad = BannerAd(
      adUnitId: AdConfig.bannerUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (loaded) {
          if (!mounted) {
            loaded.dispose();
            return;
          }
          setState(() => _isLoaded = true);
        },
        onAdFailedToLoad: (failed, _) {
          failed.dispose();
          if (_bannerAd == failed) _bannerAd = null;
          if (mounted) setState(() => _isLoaded = false);
        },
      ),
    );
    _bannerAd = ad;
    ad.load();
  }

  @override
  void dispose() {
    widget.adManager.removeListener(_syncBanner);
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoaded ||
        _bannerAd == null ||
        !widget.adManager.canShowBannerOnScreen(widget.screenName)) {
      return const SizedBox.shrink();
    }
    final p = GrauPalette.of(context);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: p.s1,
        border: Border(top: BorderSide(color: p.border)),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: SizedBox(
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      ),
    );
  }
}

/// Inline AdMob Native Ad card rendered inside the feed every `cada: 3` items.
class GrauNativeAdCard extends StatefulWidget {
  const GrauNativeAdCard({
    super.key,
    required this.adManager,
  });

  final AdManager adManager;

  @override
  State<GrauNativeAdCard> createState() => _GrauNativeAdCardState();
}

class _GrauNativeAdCardState extends State<GrauNativeAdCard> {
  NativeAd? _nativeAd;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadNative();
  }

  void _loadNative() {
    if (!AdConfig.isMobileAdsSupported ||
        !widget.adManager.sdkInitialized ||
        !widget.adManager.canShowNativeAds) {
      return;
    }

    final ad = NativeAd(
      adUnitId: AdConfig.nativeUnitId,
      request: const AdRequest(),
      nativeTemplateStyle: NativeTemplateStyle(
        templateType: TemplateType.small,
        mainBackgroundColor: const Color(0xFF15171E),
        cornerRadius: 16,
        callToActionTextStyle: NativeTemplateTextStyle(
          textColor: Colors.white,
          backgroundColor: const Color(0xFF005FDB),
          style: NativeTemplateFontStyle.bold,
          size: 13,
        ),
        primaryTextStyle: NativeTemplateTextStyle(
          textColor: const Color(0xFFF2F3F5),
          style: NativeTemplateFontStyle.bold,
          size: 14,
        ),
        secondaryTextStyle: NativeTemplateTextStyle(
          textColor: const Color(0xFF8D93A3),
          style: NativeTemplateFontStyle.normal,
          size: 12,
        ),
      ),
      listener: NativeAdListener(
        onAdLoaded: (loaded) {
          if (!mounted) {
            loaded.dispose();
            return;
          }
          setState(() => _isLoaded = true);
        },
        onAdFailedToLoad: (failed, _) {
          failed.dispose();
          if (_nativeAd == failed) _nativeAd = null;
          if (mounted) setState(() => _isLoaded = false);
        },
      ),
    );
    _nativeAd = ad;
    ad.load();
  }

  @override
  void dispose() {
    _nativeAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoaded || _nativeAd == null || !widget.adManager.canShowNativeAds) {
      return const SizedBox.shrink();
    }
    final p = GrauPalette.of(context);
    return Container(
      height: 112,
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: p.s1,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: AdWidget(ad: _nativeAd!),
    );
  }
}

/// House Ad ("da casa") shown every `cada: 8` items in the feed, matching `GRAU_CONFIG.anuncios.casa`.
class HouseAdCard extends StatelessWidget {
  const HouseAdCard({
    super.key,
    required this.config,
  });

  final HouseAdConfig config;

  @override
  Widget build(BuildContext context) {
    final p = GrauPalette.of(context);
    return Material(
      color: p.s1,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => launchUrl(
          Uri.parse(config.instagramUrl),
          mode: LaunchMode.externalApplication,
        ),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.accent.withValues(alpha: 0.4)),
          ),
          child: Row(
            children: [
              GrauNetworkImage(
                url: config.logoUrl,
                width: 44,
                height: 44,
                borderRadius: BorderRadius.circular(12),
                placeholderIcon: Icons.camera_alt_rounded,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: p.accentSoft,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Patrocinado',
                            style: TextStyle(
                              color: p.accentText,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '@${config.instagramHandle}',
                          style: TextStyle(
                            color: p.muted,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      config.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.text,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      config.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.open_in_new_rounded, size: 18, color: p.accent),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows the mandatory **3-video rewarded ad unlock flow** before any download.
///
/// Returns `true` ONLY when the user has watched all required video ads (default: 3),
/// or immediately if `adsDisabled` / `inGracePeriod` / `!rewardedEnabled`.
Future<bool> showRewardedDownloadGate({
  required BuildContext context,
  required AdManager adManager,
  required String itemTitle,
}) async {
  final cfg = adManager.config;
  if (!adManager.areAdsAllowed ||
      !cfg.rewardedEnabled ||
      cfg.requiredRewardedAdsForDownload <= 0) {
    return true;
  }

  final unlocked = await showModalBottomSheet<bool>(
    context: context,
    isDismissible: false,
    enableDrag: false,
    isScrollControlled: true,
    builder: (sheetCtx) => _RewardedDownloadGateSheet(
      adManager: adManager,
      itemTitle: itemTitle,
      requiredVideos: cfg.requiredRewardedAdsForDownload,
    ),
  );

  return unlocked == true;
}

class _RewardedDownloadGateSheet extends StatefulWidget {
  const _RewardedDownloadGateSheet({
    required this.adManager,
    required this.itemTitle,
    required this.requiredVideos,
  });

  final AdManager adManager;
  final String itemTitle;
  final int requiredVideos;

  @override
  State<_RewardedDownloadGateSheet> createState() =>
      _RewardedDownloadGateSheetState();
}

class _RewardedDownloadGateSheetState
    extends State<_RewardedDownloadGateSheet> {
  int _watchedCount = 0;
  bool _isShowingAd = false;
  int _simulatedCountdown = 0;
  String? _statusMessage;
  bool _statusIsError = false;

  Future<void> _watchNextVideo() async {
    if (_isShowingAd) return;
    setState(() {
      _isShowingAd = true;
      _statusMessage = null;
      _statusIsError = false;
    });

    RewardedAdOutcome outcome;

    if (AdConfig.isMobileAdsSupported) {
      outcome = await widget.adManager.showOneRewardedVideoAd();
    } else {
      // macOS / Web preview simulation so the 3-video UX can be tested on desktop
      for (int sec = 3; sec >= 1; sec--) {
        if (!mounted) return;
        setState(() => _simulatedCountdown = sec);
        await Future<void>.delayed(const Duration(seconds: 1));
      }
      if (!mounted) return;
      setState(() => _simulatedCountdown = 0);
      widget.adManager.recordOtherFullScreenAdShown();
      outcome = RewardedAdOutcome.earned;
    }

    if (!mounted) return;

    switch (outcome) {
      case RewardedAdOutcome.earned:
        final next = _watchedCount + 1;
        setState(() {
          _watchedCount = next;
          _isShowingAd = false;
          _statusIsError = false;
          _statusMessage = next < widget.requiredVideos
              ? 'Vídeo $next/${widget.requiredVideos} concluído! Faltam ${widget.requiredVideos - next}.'
              : 'Todos os ${widget.requiredVideos} vídeos concluídos! Liberando download...';
        });
        if (next >= widget.requiredVideos) {
          await Future<void>.delayed(const Duration(milliseconds: 450));
          if (mounted) Navigator.of(context).pop(true);
        }
        break;
      case RewardedAdOutcome.dismissedEarly:
        setState(() {
          _isShowingAd = false;
          _statusIsError = true;
          _statusMessage =
              'Você fechou o vídeo antes do fim. Assista até o final para contar!';
        });
        break;
      case RewardedAdOutcome.failedToLoad:
        setState(() {
          _isShowingAd = false;
          _statusIsError = true;
          _statusMessage =
              'Não foi possível carregar o vídeo agora. Toque novamente para tentar.';
        });
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = GrauPalette.of(context);
    final total = widget.requiredVideos;
    final nextVideoNum = (_watchedCount + 1).clamp(1, total);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: p.accentSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.ondemand_video_rounded,
                    color: p.accent,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Liberar Download ($_watchedCount/$total)',
                        style: TextStyle(
                          color: p.text,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        widget.itemTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.muted, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Cancelar',
                  onPressed: _isShowingAd
                      ? null
                      : () => Navigator.of(context).pop(false),
                  icon: Icon(Icons.close_rounded, color: p.muted),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Assista $total vídeos curtos até o final para liberar o download grátis desta skin.',
              style: TextStyle(color: p.muted, fontSize: 13.5, height: 1.4),
            ),
            const SizedBox(height: 16),

            // 3-step video progress tracker
            Row(
              children: [
                for (int i = 1; i <= total; i++) ...[
                  if (i > 1) const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 8,
                      ),
                      decoration: BoxDecoration(
                        color: i <= _watchedCount
                            ? p.okSoft
                            : (i == nextVideoNum ? p.accentSoft : p.s2),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: i <= _watchedCount
                              ? p.ok
                              : (i == nextVideoNum ? p.accent : p.border),
                          width: i == nextVideoNum ? 1.5 : 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            i <= _watchedCount
                                ? Icons.check_circle_rounded
                                : Icons.play_circle_fill_rounded,
                            size: 22,
                            color: i <= _watchedCount
                                ? p.ok
                                : (i == nextVideoNum ? p.accent : p.muted),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Vídeo $i',
                            style: TextStyle(
                              color: i <= _watchedCount
                                  ? p.ok
                                  : (i == nextVideoNum
                                      ? p.accentText
                                      : p.muted),
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),

            if (_statusMessage != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _statusIsError ? p.dangerSoft : p.okSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _statusMessage!,
                  style: TextStyle(
                    color: _statusIsError ? p.danger : p.ok,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 18),

            FilledButton.icon(
              onPressed: (_isShowingAd || _watchedCount >= total)
                  ? null
                  : _watchNextVideo,
              style: FilledButton.styleFrom(
                backgroundColor: p.accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: _isShowingAd
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.play_arrow_rounded, size: 22),
              label: Text(
                _isShowingAd
                    ? (_simulatedCountdown > 0
                        ? 'Preview desktop · Vídeo $nextVideoNum/$total (${_simulatedCountdown}s)...'
                        : 'Carregando vídeo $nextVideoNum/$total...')
                    : (_watchedCount >= total
                        ? 'Download liberado!'
                        : 'Assistir vídeo $nextVideoNum de $total'),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ),

            if (!AdConfig.isMobileAdsSupported) ...[
              const SizedBox(height: 8),
              Text(
                'Modo desktop: simulação de 3s por vídeo. No iOS/Android serão exibidos vídeos reais do AdMob.',
                textAlign: TextAlign.center,
                style: TextStyle(color: p.muted, fontSize: 11),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
