import 'package:flutter/material.dart';

import 'package:skins_pg2_flutter/domain/models/ranking_item.dart';
import 'package:skins_pg2_flutter/domain/models/skin_item.dart';
import 'package:skins_pg2_flutter/ui/core/state/app_state_view_model.dart';
import 'package:skins_pg2_flutter/ui/core/theme/grau_theme.dart';
import 'package:skins_pg2_flutter/ui/core/widgets/grau_widgets.dart';
import '../view_models/ranking_view_model.dart';

class RankingScreen extends StatefulWidget {
  const RankingScreen({
    super.key,
    required this.appState,
    required this.viewModel,
    required this.onOpenSkin,
    required this.onOpenCreator,
  });

  final AppStateViewModel appState;
  final RankingViewModel viewModel;
  final ValueChanged<SkinItem> onOpenSkin;
  final void Function(int authorId, String authorName) onOpenCreator;

  @override
  State<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends State<RankingScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.viewModel.response == null) {
        widget.viewModel.load();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = GrauPalette.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge([widget.appState, widget.viewModel]),
      builder: (context, _) {
        final cfg = widget.appState.config;
        final vm = widget.viewModel;
        final res = vm.response;

        final periods = [
          if (cfg?.weeklyRankingEnabled == true) ('semana', 'Semana'),
          ('mes', 'Mês'),
          ('geral', 'Geral'),
        ];

        return RefreshIndicator(
          color: p.accent,
          onRefresh: () => vm.load(),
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
                        'Ranking',
                        style: TextStyle(
                          color: p.text,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        cfg != null && cfg.topMonthName.isNotEmpty
                            ? 'Top criadores e skins mais baixadas de ${cfg.topMonthName}'
                            : 'Os maiores criadores e skins da comunidade',
                        style: TextStyle(color: p.muted, fontSize: 13),
                      ),
                      const SizedBox(height: 14),
                      // Type segmented toggle
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: p.s1,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: p.border),
                        ),
                        child: Row(
                          children: [
                            _SegBtn(
                              label: 'Criadores',
                              active: vm.type == 'criadores',
                              onTap: () => vm.load(type: 'criadores'),
                            ),
                            const SizedBox(width: 4),
                            _SegBtn(
                              label: 'Skins',
                              active: vm.type == 'skins',
                              onTap: () => vm.load(type: 'skins'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      SortChipsBar(
                        selected: vm.period,
                        options: periods,
                        onSelected: (per) => vm.load(period: per),
                      ),
                    ],
                  ),
                ),
              ),
              if (vm.isLoading)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: CircularProgressIndicator(color: p.accent),
                  ),
                )
              else if (vm.error != null)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(vm.error!, style: TextStyle(color: p.text)),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () => vm.load(),
                          child: const Text('Tentar novamente'),
                        ),
                      ],
                    ),
                  ),
                )
              else if (res != null && res.type == 'criadores')
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  sliver: SliverList.separated(
                    itemCount: res.creators.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final creator = res.creators[index];
                      return _CreatorRankTile(
                        rank: index + 1,
                        creator: creator,
                        config: cfg,
                        onTap: () =>
                            widget.onOpenCreator(creator.id, creator.name),
                      );
                    },
                  ),
                )
              else if (res != null)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  sliver: SliverList.separated(
                    itemCount: res.skins.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final skin = res.skins[index];
                      return _SkinRankTile(
                        rank: index + 1,
                        skin: skin,
                        onTap: () => widget.onOpenSkin(skin),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SegBtn extends StatelessWidget {
  const _SegBtn({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = GrauPalette.of(context);
    return Expanded(
      child: Material(
        color: active ? p.accent : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: active ? Colors.white : p.text,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CreatorRankTile extends StatelessWidget {
  const _CreatorRankTile({
    required this.rank,
    required this.creator,
    required this.config,
    required this.onTap,
  });

  final int rank;
  final CreatorRankItem creator;
  final dynamic config;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = GrauPalette.of(context);
    final isTop3 = rank <= 3;

    return Material(
      color: p.s1,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isTop3 ? p.accent.withValues(alpha: 0.5) : p.border,
              width: isTop3 ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 34,
                child: Text(
                  isTop3 ? medalEmoji(rank) : '#$rank',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: isTop3 ? 22 : 14,
                    fontWeight: FontWeight.w800,
                    color: p.muted,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              CreatorAvatar(
                name: creator.name,
                photoUrl: creator.photoUrl,
                iconId: creator.iconId,
                config: config,
                size: 42,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '@${creator.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.text,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      '${creator.skinsCount} ${creator.skinsCount == 1 ? 'skin' : 'skins'}',
                      style: TextStyle(color: p.muted, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: p.accentSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.download_rounded, size: 14, color: p.accentText),
                    const SizedBox(width: 4),
                    Text(
                      formatCompactNumber(creator.totalDownloads),
                      style: TextStyle(
                        color: p.accentText,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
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

class _SkinRankTile extends StatelessWidget {
  const _SkinRankTile({
    required this.rank,
    required this.skin,
    required this.onTap,
  });

  final int rank;
  final SkinItem skin;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = GrauPalette.of(context);
    final isTop3 = rank <= 3;

    return Material(
      color: p.s1,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isTop3 ? p.accent.withValues(alpha: 0.5) : p.border,
              width: isTop3 ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 32,
                child: Text(
                  isTop3 ? medalEmoji(rank) : '#$rank',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: isTop3 ? 20 : 13.5,
                    fontWeight: FontWeight.w800,
                    color: p.muted,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GrauNetworkImage(
                url: skin.previewImage,
                width: 66,
                height: 54,
                borderRadius: BorderRadius.circular(12),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      skin.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.text,
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${skin.model?.name ?? ''} · @${skin.author.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatCompactNumber(skin.downloads),
                    style: TextStyle(
                      color: p.accent,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    'downloads',
                    style: TextStyle(color: p.muted, fontSize: 10.5),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
