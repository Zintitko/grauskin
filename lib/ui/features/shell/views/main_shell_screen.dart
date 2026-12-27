import 'package:flutter/material.dart';

import 'package:skins_pg2_flutter/data/repositories/grau_repository.dart';
import 'package:skins_pg2_flutter/data/services/ad_manager.dart';
import 'package:skins_pg2_flutter/data/services/app_review_service.dart';
import 'package:skins_pg2_flutter/domain/models/grau_config.dart';
import 'package:skins_pg2_flutter/domain/models/skin_item.dart';
import 'package:skins_pg2_flutter/ui/core/state/app_state_view_model.dart';
import 'package:skins_pg2_flutter/ui/core/theme/grau_theme.dart';
import 'package:skins_pg2_flutter/ui/core/widgets/ad_widgets.dart';
import 'package:skins_pg2_flutter/ui/features/creator/views/creator_profile_screen.dart';
import 'package:skins_pg2_flutter/ui/features/home/view_models/home_view_model.dart';
import 'package:skins_pg2_flutter/ui/features/home/views/home_screen.dart';
import 'package:skins_pg2_flutter/ui/features/model_detail/views/model_detail_screen.dart';
import 'package:skins_pg2_flutter/ui/features/ranking/view_models/ranking_view_model.dart';
import 'package:skins_pg2_flutter/ui/features/ranking/views/ranking_screen.dart';
import 'package:skins_pg2_flutter/ui/features/saved/views/saved_screen.dart';
import 'package:skins_pg2_flutter/ui/features/search/view_models/search_view_model.dart';
import 'package:skins_pg2_flutter/ui/features/search/views/search_screen.dart';
import 'package:skins_pg2_flutter/ui/features/skin_detail/views/skin_detail_screen.dart';
import 'package:skins_pg2_flutter/ui/features/stickers/view_models/stickers_view_model.dart';
import 'package:skins_pg2_flutter/ui/features/stickers/views/stickers_screen.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({
    super.key,
    required this.repository,
    required this.adManager,
    required this.reviewService,
    required this.appState,
    required this.homeViewModel,
    required this.searchViewModel,
    required this.rankingViewModel,
    required this.stickersViewModel,
  });

  final GrauRepository repository;
  final AdManager adManager;
  final AppReviewService reviewService;
  final AppStateViewModel appState;
  final HomeViewModel homeViewModel;
  final SearchViewModel searchViewModel;
  final RankingViewModel rankingViewModel;
  final StickersViewModel stickersViewModel;

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _tabIndex = 0;
  bool _initialFeedLoaded = false;

  @override
  void initState() {
    super.initState();
    widget.appState.addListener(_onAppStateChanged);
    _maybeLoadInitialFeed();
  }

  void _onAppStateChanged() {
    _maybeLoadInitialFeed();
  }

  void _maybeLoadInitialFeed() {
    if (!_initialFeedLoaded && widget.appState.isReady) {
      _initialFeedLoaded = true;
      widget.homeViewModel.load(
        area: widget.appState.activeArea,
        order: widget.appState.config?.defaultFeedOrder ?? 'recentes',
      );
    }
  }

  @override
  void dispose() {
    widget.appState.removeListener(_onAppStateChanged);
    super.dispose();
  }

  static const List<String> _tabScreenNames = [
    'inicio',
    'buscar',
    'inicio',
    'ranking',
    'salvos',
  ];

  void _openSkin(SkinItem skin) {
    widget.adManager.trackActionAndMaybeShowInterstitial('abrir_skin');
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SkinDetailScreen(
          initialSkin: skin,
          repository: widget.repository,
          adManager: widget.adManager,
          reviewService: widget.reviewService,
          appState: widget.appState,
          onOpenCreator: _openCreator,
        ),
      ),
    );
  }

  void _openModel(VehicleModel model) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ModelDetailScreen(
          model: model,
          repository: widget.repository,
          adManager: widget.adManager,
          appState: widget.appState,
          onOpenSkin: _openSkin,
        ),
      ),
    );
  }

  void _openCreator(int authorId, String authorName) {
    widget.adManager.trackActionAndMaybeShowInterstitial('perfil');
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CreatorProfileScreen(
          authorId: authorId,
          authorName: authorName,
          repository: widget.repository,
          adManager: widget.adManager,
          appState: widget.appState,
          onOpenSkin: _openSkin,
        ),
      ),
    );
  }

  void _showNotificationsSheet() {
    widget.appState.markNotificationsSeen();
    final p = GrauPalette.of(context);
    final notifs = widget.appState.notifications;
    final cfg = widget.appState.config;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) {
        return SafeArea(
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.55,
            maxChildSize: 0.85,
            minChildSize: 0.35,
            builder: (_, scrollCtrl) {
              return Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: p.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                    child: Row(
                      children: [
                        Image.asset(
                          'assets/images/ic_notificacao.png',
                          width: 22,
                          height: 22,
                          color: p.accent,
                          errorBuilder: (_, _, _) => Icon(
                            Icons.notifications_rounded,
                            color: p.accent,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Novidades e Avisos',
                          style: TextStyle(
                            color: p.text,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: p.border),
                  Expanded(
                    child: notifs.isEmpty
                        ? Center(
                            child: Text(
                              'Nenhum aviso recente.',
                              style: TextStyle(color: p.muted),
                            ),
                          )
                        : ListView.separated(
                            controller: scrollCtrl,
                            padding: const EdgeInsets.all(16),
                            itemCount: notifs.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, idx) {
                              final n = notifs[idx];
                              return Material(
                                color: p.s2,
                                borderRadius: BorderRadius.circular(14),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () {
                                    Navigator.of(sheetCtx).pop();
                                    // Deep link routing for #/n/ID/modelo/SLUG
                                    final m = RegExp(r'/modelo/([^/]+)')
                                        .firstMatch(n.link);
                                    if (m != null && cfg != null) {
                                      final model = cfg.findModel(m.group(1)!);
                                      if (model != null) {
                                        _openModel(model);
                                        return;
                                      }
                                    }
                                    setState(() => _tabIndex = 0);
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          n.title,
                                          style: TextStyle(
                                            color: p.text,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 14.5,
                                          ),
                                        ),
                                        if (n.text.isNotEmpty) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            n.text,
                                            style: TextStyle(
                                              color: p.muted,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = GrauPalette.of(context);

    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        if (!widget.appState.isReady) {
          return Scaffold(
            backgroundColor: const Color(0xFF0B0C10),
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/images/logo_tela.png',
                    width: 220,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 24),
                  const CircularProgressIndicator(color: Color(0xFF005FDB)),
                ],
              ),
            ),
          );
        }

        final cfg = widget.appState.config;
        final unread = widget.appState.unreadNotificationsCount;

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 16,
            title: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: Image.asset(
                    'assets/images/app_icon.png',
                    width: 36,
                    height: 36,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Skins Projeto Grau 2: Pro',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: p.text,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          height: 1.15,
                        ),
                      ),
                      Text(
                        cfg?.appSubtitle ?? 'Skins premium para PG2',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.muted, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Avisos',
                onPressed: _showNotificationsSheet,
                icon: Badge(
                  isLabelVisible: unread > 0,
                  label: Text('$unread'),
                  backgroundColor: p.danger,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: p.s1,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.notifications_outlined,
                      size: 20,
                      color: p.text,
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: widget.appState.isDark ? 'Tema claro' : 'Tema escuro',
                onPressed: widget.appState.toggleTheme,
                icon: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: p.s1,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    widget.appState.isDark
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_rounded,
                    size: 19,
                    color: p.text,
                  ),
                ),
              ),
              const SizedBox(width: 6),
            ],
          ),
          body: IndexedStack(
            index: _tabIndex,
            children: [
              HomeScreen(
                appState: widget.appState,
                viewModel: widget.homeViewModel,
                adManager: widget.adManager,
                onOpenSkin: _openSkin,
                onOpenModel: _openModel,
                onOpenSearch: () => setState(() => _tabIndex = 1),
                onOpenStickers: () => setState(() => _tabIndex = 2),
                onOpenRanking: () => setState(() => _tabIndex = 3),
              ),
              SearchScreen(
                appState: widget.appState,
                viewModel: widget.searchViewModel,
                adManager: widget.adManager,
                onOpenSkin: _openSkin,
                onOpenModel: _openModel,
                onAreaChanged: (slug) async {
                  await widget.appState.setActiveArea(slug);
                  await widget.homeViewModel.load(area: slug);
                },
              ),
              StickersScreen(
                appState: widget.appState,
                viewModel: widget.stickersViewModel,
                repository: widget.repository,
                adManager: widget.adManager,
              ),
              RankingScreen(
                appState: widget.appState,
                viewModel: widget.rankingViewModel,
                onOpenSkin: _openSkin,
                onOpenCreator: _openCreator,
              ),
              SavedScreen(
                appState: widget.appState,
                reviewService: widget.reviewService,
                onOpenSkin: _openSkin,
              ),
            ],
          ),
          bottomNavigationBar: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GrauBannerAdSlot(
                adManager: widget.adManager,
                screenName: _tabScreenNames[_tabIndex],
              ),
              NavigationBar(
                selectedIndex: _tabIndex,
                onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
                backgroundColor: p.s1,
                indicatorColor: p.accentSoft,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                destinations: [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined, color: p.muted),
                    selectedIcon: Icon(Icons.home_rounded, color: p.accent),
                    label: 'Início',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.search_rounded, color: p.muted),
                    selectedIcon: Icon(Icons.search_rounded, color: p.accent),
                    label: 'Buscar',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.sticky_note_2_outlined, color: p.muted),
                    selectedIcon: Icon(Icons.sticky_note_2_rounded, color: p.accent),
                    label: 'Adesivos',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.emoji_events_outlined, color: p.muted),
                    selectedIcon: Icon(Icons.emoji_events_rounded, color: p.accent),
                    label: 'Ranking',
                  ),
                  NavigationDestination(
                    icon: Badge(
                      isLabelVisible: widget.appState.savedSkins.isNotEmpty,
                      label: Text('${widget.appState.savedSkins.length}'),
                      backgroundColor: p.accent,
                      child: Icon(Icons.favorite_border_rounded, color: p.muted),
                    ),
                    selectedIcon: Icon(Icons.favorite_rounded, color: p.accent),
                    label: 'Salvos',
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
