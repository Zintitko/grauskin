import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:skins_pg2_flutter/data/repositories/grau_repository.dart';
import 'package:skins_pg2_flutter/data/services/ad_manager.dart';
import 'package:skins_pg2_flutter/domain/models/sticker_item.dart';
import 'package:skins_pg2_flutter/ui/core/state/app_state_view_model.dart';
import 'package:skins_pg2_flutter/ui/core/theme/grau_theme.dart';
import 'package:skins_pg2_flutter/ui/core/widgets/ad_widgets.dart';
import 'package:skins_pg2_flutter/ui/core/widgets/grau_widgets.dart';
import '../view_models/stickers_view_model.dart';

class StickersScreen extends StatefulWidget {
  const StickersScreen({
    super.key,
    required this.appState,
    required this.viewModel,
    required this.repository,
    required this.adManager,
  });

  final AppStateViewModel appState;
  final StickersViewModel viewModel;
  final GrauRepository repository;
  final AdManager adManager;

  @override
  State<StickersScreen> createState() => _StickersScreenState();
}

class _StickersScreenState extends State<StickersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final cfg = widget.appState.config;
      if (cfg != null && widget.viewModel.catalog == null) {
        widget.viewModel.load(cfg);
      }
    });
  }

  void _openStickerSheet(StickerItem item, String baseUrl) {
    final p = GrauPalette.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) {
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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Adesivo #${item.id}',
                      style: TextStyle(
                        color: p.text,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: p.s2,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        item.partsCount > 1
                            ? '${item.partsCount} partes · PNG'
                            : 'PNG transparente',
                        style: TextStyle(
                          color: p.muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 200,
                  child: item.partsCount > 1
                      ? ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: item.partsCount,
                          separatorBuilder: (_, _) => const SizedBox(width: 12),
                          itemBuilder: (_, idx) {
                            final part = idx + 1;
                            return Container(
                              width: 170,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: p.s2,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Column(
                                children: [
                                  Expanded(
                                    child: GrauNetworkImage(
                                      url: item.partPreviewUrl(baseUrl, part),
                                      fit: BoxFit.contain,
                                      placeholderIcon:
                                          Icons.sticky_note_2_rounded,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Parte $part',
                                    style: TextStyle(
                                      color: p.text,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        )
                      : Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: p.s2,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: GrauNetworkImage(
                            url: item.coverUrl(baseUrl),
                            fit: BoxFit.contain,
                            placeholderIcon: Icons.sticky_note_2_rounded,
                          ),
                        ),
                ),
                const SizedBox(height: 18),
                for (int part = 1; part <= item.partsCount; part++) ...[
                  if (part > 1) const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: () async {
                      final url = item.partOriginalUrl(baseUrl, part);
                      final fileName = item.partFileName(part);
                      Navigator.of(sheetCtx).pop();

                      final unlocked = await showRewardedDownloadGate(
                        context: context,
                        adManager: widget.adManager,
                        itemTitle: 'Adesivo #${item.id}',
                      );
                      if (!unlocked || !mounted) return;

                      if (kIsWeb) {
                        await launchUrl(
                          Uri.parse(url),
                          mode: LaunchMode.externalApplication,
                        );
                        return;
                      }
                      try {
                        final path = await widget.repository.downloadFile(
                          url: url,
                          fileName: fileName,
                        );
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Adesivo salvo: $path')),
                        );
                      } catch (_) {
                        await launchUrl(
                          Uri.parse(url),
                          mode: LaunchMode.externalApplication,
                        );
                      }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: p.accent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.download_rounded),
                    label: Text(
                      item.partsCount > 1
                          ? 'Baixar Parte $part (PNG)'
                          : 'Baixar adesivo (PNG)',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = GrauPalette.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge([widget.appState, widget.viewModel]),
      builder: (context, _) {
        final cfg = widget.appState.config;
        final vm = widget.viewModel;
        final baseUrl = cfg?.stickersBaseUrl ??
            'https://skinsprojetograu2.top/wp-content/uploads/grau-adesivos/';
        final categories = vm.catalog?.categories ?? const [];
        final items = vm.filteredItems;

        return RefreshIndicator(
          color: p.accent,
          onRefresh: () async {
            if (cfg != null) {
              await vm.load(cfg, forceRefresh: true);
            }
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Adesivos',
                        style: TextStyle(
                          color: p.text,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Adesivos PNG prontos para personalizar suas skins (${vm.catalog?.items.length ?? 0})',
                        style: TextStyle(color: p.muted, fontSize: 13),
                      ),
                      const SizedBox(height: 12),
                      if (categories.isNotEmpty)
                        SortChipsBar(
                          selected: vm.selectedCategory,
                          options: [
                            ('', 'Todos'),
                            for (final c in categories) (c.slug, c.name),
                          ],
                          onSelected: vm.selectCategory,
                        ),
                    ],
                  ),
                ),
              ),
              if (vm.isLoading && items.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: CircularProgressIndicator(color: p.accent),
                  ),
                )
              else if (vm.error != null && items.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(vm.error!, style: TextStyle(color: p.text)),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () {
                            if (cfg != null) vm.load(cfg, forceRefresh: true);
                          },
                          child: const Text('Tentar novamente'),
                        ),
                      ],
                    ),
                  ),
                )
              else if (items.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Text(
                      'Nenhum adesivo encontrado nesta categoria.',
                      style: TextStyle(color: p.muted),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  sliver: SliverGrid(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final item = items[index];
                        return Material(
                          color: p.s1,
                          borderRadius: BorderRadius.circular(16),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => _openStickerSheet(item, baseUrl),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: p.border),
                              ),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  GrauNetworkImage(
                                    url: item.coverUrl(baseUrl),
                                    fit: BoxFit.contain,
                                    placeholderIcon: Icons.sticky_note_2_rounded,
                                  ),
                                  if (item.partsCount > 1)
                                    Positioned(
                                      top: 0,
                                      right: 0,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: p.accent,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '${item.partsCount}x',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                      childCount: items.length,
                    ),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.0,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
