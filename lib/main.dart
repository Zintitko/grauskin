import 'package:flutter/material.dart';

import 'data/repositories/grau_repository.dart';
import 'data/services/ad_manager.dart';
import 'data/services/app_review_service.dart';
import 'data/services/grau_api_service.dart';
import 'ui/core/state/app_state_view_model.dart';
import 'ui/core/theme/grau_theme.dart';
import 'ui/features/home/view_models/home_view_model.dart';
import 'ui/features/ranking/view_models/ranking_view_model.dart';
import 'ui/features/search/view_models/search_view_model.dart';
import 'ui/features/shell/views/main_shell_screen.dart';
import 'ui/features/stickers/view_models/stickers_view_model.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SkinsPg2App());
}

class SkinsPg2App extends StatefulWidget {
  const SkinsPg2App({
    super.key,
    this.repository,
    this.adManager,
  });

  final GrauRepository? repository;
  final AdManager? adManager;

  @override
  State<SkinsPg2App> createState() => _SkinsPg2AppState();
}

class _SkinsPg2AppState extends State<SkinsPg2App> with WidgetsBindingObserver {
  late final GrauApiService? _ownedApiService;
  late final GrauRepository _repository;
  late final AdManager? _ownedAdManager;
  late final AdManager _adManager;
  late final AppReviewService _reviewService;
  late final AppStateViewModel _appState;
  late final HomeViewModel _homeViewModel;
  late final SearchViewModel _searchViewModel;
  late final RankingViewModel _rankingViewModel;
  late final StickersViewModel _stickersViewModel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    if (widget.repository != null) {
      _ownedApiService = null;
      _repository = widget.repository!;
    } else {
      _ownedApiService = GrauApiService();
      _repository = GrauRepository(apiService: _ownedApiService!);
    }

    if (widget.adManager != null) {
      _ownedAdManager = null;
      _adManager = widget.adManager!;
    } else {
      _ownedAdManager = AdManager();
      _adManager = _ownedAdManager!;
    }

    _reviewService = AppReviewService();
    _appState = AppStateViewModel(repository: _repository);
    _homeViewModel = HomeViewModel(repository: _repository);
    _searchViewModel = SearchViewModel(repository: _repository);
    _rankingViewModel = RankingViewModel(repository: _repository);
    _stickersViewModel = StickersViewModel(repository: _repository);

    _appState.addListener(_syncAdConfig);
    _appState.initialize();
    _adManager.initialize();

    // Schedule native App Store review check gently after initial UI settles
    Future<void>.delayed(const Duration(seconds: 4), () {
      if (mounted) {
        _reviewService.recordLaunchAndMaybeRequestReview();
      }
    });
  }

  void _syncAdConfig() {
    final cfg = _appState.config;
    if (cfg != null) {
      _adManager.updateConfig(cfg.adConfig);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _adManager.showAppOpenIfEligible();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _appState.removeListener(_syncAdConfig);
    _appState.dispose();
    _homeViewModel.dispose();
    _searchViewModel.dispose();
    _rankingViewModel.dispose();
    _stickersViewModel.dispose();
    _ownedAdManager?.dispose();
    _ownedApiService?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _appState,
      builder: (context, _) {
        final area = _appState.activeArea;
        return MaterialApp(
          title: 'Skins Projeto Grau 2: Pro',
          debugShowCheckedModeBanner: false,
          theme: GrauTheme.build(isDark: false, areaSlug: area),
          darkTheme: GrauTheme.build(isDark: true, areaSlug: area),
          themeMode: _appState.isDark ? ThemeMode.dark : ThemeMode.light,
          home: MainShellScreen(
            repository: _repository,
            adManager: _adManager,
            reviewService: _reviewService,
            appState: _appState,
            homeViewModel: _homeViewModel,
            searchViewModel: _searchViewModel,
            rankingViewModel: _rankingViewModel,
            stickersViewModel: _stickersViewModel,
          ),
        );
      },
    );
  }
}
