import 'package:flutter/material.dart';

import 'package:skins_pg2_flutter/data/services/ad_manager.dart';
import 'package:skins_pg2_flutter/domain/models/grau_config.dart';
import 'package:skins_pg2_flutter/domain/models/skin_item.dart';
import 'package:skins_pg2_flutter/ui/core/state/app_state_view_model.dart';
import 'package:skins_pg2_flutter/ui/core/theme/grau_theme.dart';
import 'package:skins_pg2_flutter/ui/core/widgets/ad_widgets.dart';
import 'package:skins_pg2_flutter/ui/core/widgets/grau_widgets.dart';
import '../view_models/home_view_model.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.appState,
    required this.viewModel,
    required this.adManager,
    required this.onOpenSkin,
    required this.onOpenModel,
    required this.onOpenSearch,
    required this.onOpenStickers,
    required this.onOpenRanking,
  });

  final AppStateViewModel appState;
  final HomeViewModel viewModel;
  final AdManager adManager;
  final ValueChanged<SkinItem> onOpenSkin;
  final ValueChanged<VehicleModel> onOpenModel;
  final VoidCallback onOpenSearch;
  final VoidCallback onOpenStickers;
  final VoidCallback onOpenRanking;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 350) {
      if (!widget.viewModel.isLoadingMore &&
          !widget.viewModel.isLoading &&
          widget.viewModel.hasMore) {
        widget.adManager.trackActionAndMaybeShowInterstitial('ver_mais');
      }
      widget.viewModel.loadMore();
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = GrauPalette.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge([widget.appState, widget.viewModel]),
      builder: (context, _) {
        final cfg = widget.appState.config;
        final activeArea = widget.appState.activeArea;
        final vm = widget.viewModel;

        final rootGroups = cfg?.rootGroupsForArea(activeArea) ?? const [];
        final primaryGroup = rootGroups.isNotEmpty ? rootGroups.first : null;
        final primaryModels = primaryGroup != null
            ? (cfg?.childrenOf(primaryGroup.slug) ?? const [])
                .where((m) => m.total > 0)
                .toList()
            : <VehicleModel>[];

        return RefreshIndicator(
          color: p.accent,
          onRefresh: () async {
            await Future.wait([
              widget.appState.refreshLiveMetadata(),
              vm.load(area: activeArea),
            ]);
          },
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (cfg != null && cfg.areas.length >= 2) ...[
                        AreaSelectorBar(
                          areas: cfg.areas,
                          activeAreaSlug: activeArea,
                          onSelectArea: (slug) async {
                            await widget.appState.setActiveArea(slug);
                            await vm.load(area: slug);
                          },
                          onOpenStickers: widget.onOpenStickers,
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (cfg != null && cfg.notices.isNotEmpty) ...[
                        _NoticeCard(
                          notice: cfg.notices.first,
                          onTap: () {
                            final link = cfg.notices.first.link;
                            if (link.contains('ranking')) {
                              widget.onOpenRanking();
                            } else {
                              widget.onOpenSearch();
                            }
                          },
                        ),
                        const SizedBox(height: 18),
                      ],
                    ],
                  ),
                ),
              ),

              // Featured carousel ("Destaques")
              if (vm.featured.isNotEmpty)
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Destaques',
                                  style: TextStyle(
                                    color: p.text,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  'Escolhidos pela equipe',
                                  style: TextStyle(color: p.muted, fontSize: 12.5),
                                ),
                              ],
                            ),
                            TextButton(
                              onPressed: widget.onOpenRanking,
                              child: Text(
                                'Ranking →',
                                style: TextStyle(
                                  color: p.accent,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 205,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          scrollDirection: Axis.horizontal,
                          itemCount: vm.featured.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 12),
                          itemBuilder: (context, index) {
                            final skin = vm.featured[index];
                            return _FeaturedCard(
                              skin: skin,
                              config: cfg,
                              onTap: () => widget.onOpenSkin(skin),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 22),
                    ],
                  ),
                ),

              // Models horizontal strip
              if (primaryModels.isNotEmpty)
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              primaryGroup?.name ?? 'Modelos',
                              style: TextStyle(
                                color: p.text,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            TextButton(
                              onPressed: widget.onOpenSearch,
                              child: Text(
                                'Ver todos',
                                style: TextStyle(
                                  color: p.accent,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 118,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          scrollDirection: Axis.horizontal,
                          itemCount: primaryModels.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                          itemBuilder: (context, index) {
                            final model = primaryModels[index];
                            return ModelTile(
                              model: model,
                              compact: true,
                              onTap: () => widget.onOpenModel(model),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 22),
                    ],
                  ),
                ),

              // Feed Header + Sort chips
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Skins',
                            style: TextStyle(
                              color: p.text,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (vm.totalCount > 0)
                            Text(
                              '${vm.totalCount} disponíveis',
                              style: TextStyle(color: p.muted, fontSize: 12.5),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SortChipsBar(
                        selected: vm.order,
                        options: const [
                          ('recentes', 'Novas'),
                          ('populares', 'Populares'),
                          ('baixadas', 'Mais baixadas'),
                        ],
                        onSelected: vm.setOrder,
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),

              // Loading / Error / Grid
              if (vm.isLoading && vm.feed.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverGrid(
                    delegate: SliverChildBuilderDelegate(
                      (_, _) => Container(
                        decoration: BoxDecoration(
                          color: p.s1,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: p.border),
                        ),
                      ),
                      childCount: 6,
                    ),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.82,
                    ),
                  ),
                )
              else if (vm.error != null && vm.feed.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.wifi_off_rounded, size: 42, color: p.muted),
                          const SizedBox(height: 12),
                          Text(
                            vm.error!,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: p.text, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 14),
                          FilledButton(
                            onPressed: () => vm.load(area: activeArea),
                            child: const Text('Tentar novamente'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList.builder(
                    itemCount: (vm.feed.length / 2).ceil(),
                    itemBuilder: (context, rowIndex) {
                      final leftIndex = rowIndex * 2;
                      final rightIndex = leftIndex + 1;
                      final leftSkin = vm.feed[leftIndex];
                      final rightSkin = rightIndex < vm.feed.length
                          ? vm.feed[rightIndex]
                          : null;

                      final adCfg = widget.adManager.config;
                      final itemsShownSoFar = (rowIndex + 1) * 2;
                      final showNativeAfter =
                          widget.adManager.canShowNativeAds &&
                              adCfg.nativeAd.everyNItems > 0 &&
                              (rowIndex + 1) % adCfg.nativeAd.everyNItems == 0;
                      final showHouseAfter =
                          widget.adManager.canShowHouseAds &&
                              adCfg.houseAd.everyNItems > 0 &&
                              itemsShownSoFar % adCfg.houseAd.everyNItems == 0;

                      Widget buildCard(SkinItem skin) => SkinCard(
                            skin: skin,
                            config: cfg,
                            isSaved: widget.appState.isSkinSaved(skin.id),
                            onTap: () => widget.onOpenSkin(skin),
                            onToggleSave: () async {
                              final saved =
                                  await widget.appState.toggleSaveSkin(skin);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      saved
                                          ? 'Salva nos favoritos!'
                                          : 'Removida dos salvos.',
                                    ),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                            },
                          );

                      return Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: AspectRatio(
                                    aspectRatio: 0.82,
                                    child: buildCard(leftSkin),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: rightSkin != null
                                      ? AspectRatio(
                                          aspectRatio: 0.82,
                                          child: buildCard(rightSkin),
                                        )
                                      : const SizedBox.shrink(),
                                ),
                              ],
                            ),
                          ),
                          if (showNativeAfter)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: GrauNativeAdCard(
                                adManager: widget.adManager,
                              ),
                            ),
                          if (showHouseAfter)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: HouseAdCard(config: adCfg.houseAd),
                            ),
                        ],
                      );
                    },
                  ),
                ),

              // Bottom loader
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: vm.isLoadingMore
                        ? CircularProgressIndicator(color: p.accent, strokeWidth: 2.5)
                        : (!vm.hasMore && vm.feed.isNotEmpty)
                            ? Text(
                                'Você chegou ao fim das skins.',
                                style: TextStyle(color: p.muted, fontSize: 12.5),
                              )
                            : const SizedBox.shrink(),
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

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({required this.notice, required this.onTap});

  final NoticeBanner notice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = GrauPalette.of(context);
    final isDanger = notice.type == 'perigo';

    return Material(
      color: isDanger ? p.dangerSoft : p.accentSoft,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Icon(
                Icons.campaign_rounded,
                size: 20,
                color: isDanger ? p.danger : p.accentText,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  notice.text,
                  style: TextStyle(
                    color: isDanger ? p.danger : p.accentText,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: isDanger ? p.danger : p.accentText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard({
    required this.skin,
    required this.config,
    required this.onTap,
  });

  final SkinItem skin;
  final GrauConfig? config;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = GrauPalette.of(context);
    return Material(
      color: p.s1,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: 268,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.border),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              GrauNetworkImage(url: skin.fullImage, fit: BoxFit.cover),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.15),
                      Colors.black.withValues(alpha: 0.86),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 10,
                left: 10,
                child: Wrap(
                  spacing: 6,
                  children: [
                    if (skin.model != null && skin.model!.name.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: p.accent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          skin.model!.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    if (skin.isTop1Pick)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade700,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          '🥇 Escolha do Top 1',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      skin.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        CreatorAvatar(
                          name: skin.author.name,
                          photoUrl: skin.author.photoUrl,
                          iconId: skin.author.iconId,
                          config: config,
                          size: 20,
                          medalRank: config?.medalForUser(skin.author.id),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '@${skin.author.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.download_rounded,
                          size: 13,
                          color: Colors.white70,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          formatCompactNumber(skin.downloads),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
