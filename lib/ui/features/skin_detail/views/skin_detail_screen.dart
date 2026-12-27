import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:skins_pg2_flutter/data/repositories/grau_repository.dart';
import 'package:skins_pg2_flutter/data/services/ad_manager.dart';
import 'package:skins_pg2_flutter/data/services/app_review_service.dart';
import 'package:skins_pg2_flutter/domain/models/skin_item.dart';
import 'package:skins_pg2_flutter/ui/core/state/app_state_view_model.dart';
import 'package:skins_pg2_flutter/ui/core/theme/grau_theme.dart';
import 'package:skins_pg2_flutter/ui/core/widgets/ad_widgets.dart';
import 'package:skins_pg2_flutter/ui/core/widgets/grau_widgets.dart';

class SkinDetailScreen extends StatefulWidget {
  const SkinDetailScreen({
    super.key,
    required this.initialSkin,
    required this.repository,
    required this.adManager,
    required this.reviewService,
    required this.appState,
    required this.onOpenCreator,
  });

  final SkinItem initialSkin;
  final GrauRepository repository;
  final AdManager adManager;
  final AppReviewService reviewService;
  final AppStateViewModel appState;
  final void Function(int authorId, String authorName) onOpenCreator;

  @override
  State<SkinDetailScreen> createState() => _SkinDetailScreenState();
}

class _SkinDetailScreenState extends State<SkinDetailScreen> {
  late SkinItem _skin;
  bool _isRefreshing = false;
  bool _isDownloading = false;
  double _downloadProgress = 0;
  String? _downloadedPath;

  @override
  void initState() {
    super.initState();
    _skin = widget.initialSkin;
    _fetchFullDetails();
  }

  Future<void> _fetchFullDetails() async {
    setState(() => _isRefreshing = true);
    try {
      final fresh = await widget.repository.getSkinDetail(
        _skin.id,
        forceRefresh: true,
      );
      if (mounted) {
        setState(() => _skin = fresh);
      }
    } catch (_) {
      // keep initialSkin
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  Future<void> _downloadSkin() async {
    final url = _skin.downloadUrl;
    if (url.isEmpty) {
      _showSnack('Link de download indisponível.');
      return;
    }

    // Enforce watching 3 full rewarded video ads before unlocking download
    final unlocked = await showRewardedDownloadGate(
      context: context,
      adManager: widget.adManager,
      itemTitle: _skin.title,
    );
    if (!unlocked || !mounted) return;

    if (kIsWeb) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      return;
    }

    setState(() {
      _isDownloading = true;
      _downloadProgress = 0;
    });

    try {
      final fileName = _skin.fileName.isNotEmpty
          ? _skin.fileName
          : 'skin_${_skin.id}.${_skin.ext}';
      final path = await widget.repository.downloadFile(
        url: url,
        fileName: fileName,
        onProgress: (progress) {
          if (mounted) {
            setState(() => _downloadProgress = progress);
          }
        },
      );
      if (!mounted) return;
      setState(() => _downloadedPath = path);
      _showSnack('Skin salva no dispositivo: $fileName');
      // Ask App Store review service gently after a successful download (respects policy/limits)
      widget.reviewService.maybeRequestReviewAfterAction();
    } catch (_) {
      if (!mounted) return;
      // The remote server gates raw skin downloads (HTTP 403 without session/ad verification).
      // Open the official skin page in Safari so the user can complete the server's download flow.
      final fallbackUrl = _skin.shareLink.isNotEmpty
          ? _skin.shareLink
          : 'https://skinsprojetograu2.top/app/#/skin/${_skin.id}';
      _showSnack(
        'O servidor exige concluir o download na página oficial. Abrindo...',
      );
      await launchUrl(
        Uri.parse(fallbackUrl),
        mode: LaunchMode.externalApplication,
      );
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  Rect _shareOrigin() {
    final box = context.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      return box.localToGlobal(Offset.zero) & box.size;
    }
    return const Rect.fromLTWH(0, 0, 1, 1);
  }

  Future<void> _shareSkin() async {
    final origin = _shareOrigin();
    if (_downloadedPath != null) {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(_downloadedPath!)],
          text: '${_skin.title} — Skins Projeto Grau 2',
          sharePositionOrigin: origin,
        ),
      );
      return;
    }
    final link = _skin.shareLink.isNotEmpty
        ? _skin.shareLink
        : 'https://skinsprojetograu2.top/app/#/skin/${_skin.id}';
    await SharePlus.instance.share(
      ShareParams(
        text: '${_skin.title} por @${_skin.author.name}\n$link',
        sharePositionOrigin: origin,
      ),
    );
  }

  void _openFullImage() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: Text(_skin.title),
          ),
          body: Center(
            child: InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.0,
              child: GrauNetworkImage(
                url: _skin.fullImage,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatDate(String iso) {
    if (iso.isEmpty) return '';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final p = GrauPalette.of(context);
    final cfg = widget.appState.config;
    final medal = cfg?.medalForUser(_skin.author.id);

    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final isSaved = widget.appState.isSkinSaved(_skin.id);
        return Scaffold(
          appBar: AppBar(
            title: Text(
              _skin.model?.name ?? 'Detalhes da Skin',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            actions: [
              IconButton(
                tooltip: isSaved ? 'Remover dos salvos' : 'Salvar skin',
                onPressed: () async {
                  final saved = await widget.appState.toggleSaveSkin(_skin);
                  if (!mounted) return;
                  _showSnack(
                    saved ? 'Skin salva nos favoritos!' : 'Removida dos salvos.',
                  );
                },
                icon: Icon(
                  isSaved
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: isSaved ? p.danger : p.text,
                ),
              ),
              IconButton(
                tooltip: 'Compartilhar',
                onPressed: _shareSkin,
                icon: const Icon(Icons.share_rounded),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Full preview image with zoom hint
                GestureDetector(
                  onTap: _openFullImage,
                  child: AspectRatio(
                    aspectRatio: 16 / 11,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        GrauNetworkImage(
                          url: _skin.fullImage,
                          fit: BoxFit.cover,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        Positioned(
                          right: 12,
                          bottom: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.zoom_in_rounded,
                                    color: Colors.white, size: 16),
                                SizedBox(width: 4),
                                Text(
                                  'Ampliar',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Badges
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (_skin.model != null && _skin.model!.name.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: p.accentSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _skin.model!.name,
                          style: TextStyle(
                            color: p.accentText,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: p.s1,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: p.border),
                      ),
                      child: Text(
                        '.${_skin.ext}',
                        style: TextStyle(
                          color: p.muted,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    if (_skin.formattedSize.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: p.s1,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: p.border),
                        ),
                        child: Text(
                          _skin.formattedSize,
                          style: TextStyle(
                            color: p.muted,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 12),

                Text(
                  _skin.title,
                  style: TextStyle(
                    color: p.text,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),

                if (_skin.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    _skin.description.trim(),
                    style: TextStyle(
                      color: p.muted,
                      fontSize: 14.5,
                      height: 1.45,
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                // Stats row
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                  decoration: BoxDecoration(
                    color: p.s1,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.border),
                  ),
                  child: Row(
                    children: [
                      _StatPill(
                        icon: Icons.download_rounded,
                        label: 'Downloads',
                        value: formatCompactNumber(_skin.downloads),
                      ),
                      _StatPill(
                        icon: Icons.favorite_rounded,
                        label: 'Curtidas',
                        value: formatCompactNumber(_skin.likes),
                      ),
                      _StatPill(
                        icon: Icons.visibility_rounded,
                        label: 'Views',
                        value: formatCompactNumber(_skin.views),
                      ),
                      if (_formatDate(_skin.date).isNotEmpty)
                        _StatPill(
                          icon: Icons.calendar_today_rounded,
                          label: 'Data',
                          value: _formatDate(_skin.date),
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Creator tile
                Material(
                  color: p.s1,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: _skin.author.id > 0
                        ? () => widget.onOpenCreator(
                              _skin.author.id,
                              _skin.author.name,
                            )
                        : null,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: p.border),
                      ),
                      child: Row(
                        children: [
                          CreatorAvatar(
                            name: _skin.author.name,
                            photoUrl: _skin.author.photoUrl,
                            iconId: _skin.author.iconId,
                            config: cfg,
                            size: 42,
                            medalRank: medal,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '@${_skin.author.name}',
                                  style: TextStyle(
                                    color: p.text,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                                Text(
                                  medal != null
                                      ? '${medalEmoji(medal)} Top $medal criador · Ver todas as skins'
                                      : 'Criador da comunidade · Ver perfil',
                                  style: TextStyle(color: p.muted, fontSize: 12.5),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded, color: p.muted),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Download CTA
                FilledButton.icon(
                  onPressed: _isDownloading ? null : _downloadSkin,
                  style: FilledButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: _isDownloading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.ondemand_video_rounded),
                  label: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _isDownloading
                            ? (_downloadProgress > 0
                                ? 'Baixando... ${(_downloadProgress * 100).round()}%'
                                : 'Baixando arquivo...')
                            : 'Ver anúncios e baixar (.${_skin.ext})',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                        ),
                      ),
                      if (!_isDownloading &&
                          widget.adManager.areAdsAllowed &&
                          widget.adManager.config.rewardedEnabled)
                        Text(
                          'Assista ${widget.adManager.config.requiredRewardedAdsForDownload} vídeos curtos para liberar o download',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),

                if (_downloadedPath != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.okSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.check_circle_rounded, color: p.ok, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Arquivo salvo em:\n$_downloadedPath',
                            style: TextStyle(
                              color: p.ok,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _shareSkin,
                          child: Text(
                            'Enviar',
                            style: TextStyle(
                              color: p.ok,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                if (_isRefreshing) ...[
                  const SizedBox(height: 12),
                  Center(
                    child: Text(
                      'Atualizando estatísticas...',
                      style: TextStyle(color: p.muted, fontSize: 12),
                    ),
                  ),
                ],
              ],
            ),
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: GrauBannerAdSlot(
              adManager: widget.adManager,
              screenName: 'skin',
            ),
          ),
        );
      },
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = GrauPalette.of(context);
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 18, color: p.accent),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: p.text,
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
            ),
          ),
          Text(
            label,
            style: TextStyle(color: p.muted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
