import 'package:flutter/material.dart';

import '../../../data/repositories/grau_repository.dart';
import '../../../domain/models/grau_config.dart';
import '../../../domain/models/notification_item.dart';
import '../../../domain/models/skin_item.dart';

class AppStateViewModel extends ChangeNotifier {
  AppStateViewModel({required this._repository});

  final GrauRepository _repository;

  GrauConfig? _config;
  GrauConfig? get config => _config;

  bool _isDark = true;
  bool get isDark => _isDark;

  String _activeArea = 'veiculos';
  String get activeArea => _activeArea;

  List<SkinItem> _savedSkins = [];
  List<SkinItem> get savedSkins => List.unmodifiable(_savedSkins);

  List<AppNotification> _notifications = [];
  List<AppNotification> get notifications => List.unmodifiable(_notifications);

  int _lastSeenNotifId = 0;
  int get unreadNotificationsCount {
    if (_notifications.isEmpty) return 0;
    return _notifications.where((n) => n.id > _lastSeenNotifId).length;
  }

  bool _isReady = false;
  bool get isReady => _isReady;

  bool _isUsingLiveConfig = false;
  bool get isUsingLiveConfig => _isUsingLiveConfig;

  Future<void> initialize() async {
    // 1. Load bundled fallback config + persisted local preferences immediately
    final results = await Future.wait([
      _repository.loadBundledFallbackConfig(),
      _repository.loadSavedTheme(),
      _repository.loadSavedArea(),
      _repository.loadSavedSkins(),
      _repository.loadLastSeenNotificationId(),
    ]);

    _config = results[0] as GrauConfig;
    final savedTheme = results[1] as String?;
    final savedArea = results[2] as String?;
    _savedSkins = results[3] as List<SkinItem>;
    _lastSeenNotifId = results[4] as int;

    _isDark = (savedTheme ?? _config!.defaultTheme) != 'claro';
    if (savedArea != null &&
        _config!.areas.any((a) => a.slug == savedArea)) {
      _activeArea = savedArea;
    } else if (_config!.areas.isNotEmpty) {
      _activeArea = _config!.areas.first.slug;
    }

    _isReady = true;
    notifyListeners();

    // 2. Refresh live config & notifications in background
    await refreshLiveMetadata();
  }

  Future<void> refreshLiveMetadata() async {
    try {
      final live = await _repository.fetchConfig(forceRefresh: true);
      _config = live;
      _isUsingLiveConfig = true;
      notifyListeners();

      final notifs = await _repository.getNotifications(live);
      _notifications = notifs;
      notifyListeners();
    } catch (_) {
      // Keep fallback config silently if offline
    }
  }

  Future<void> toggleTheme() async {
    _isDark = !_isDark;
    notifyListeners();
    await _repository.saveTheme(_isDark ? 'escuro' : 'claro');
  }

  Future<void> setActiveArea(String areaSlug) async {
    if (_activeArea == areaSlug) return;
    _activeArea = areaSlug;
    notifyListeners();
    await _repository.saveArea(areaSlug);
  }

  bool isSkinSaved(int skinId) {
    return _savedSkins.any((s) => s.id == skinId);
  }

  Future<bool> toggleSaveSkin(SkinItem skin) async {
    final idx = _savedSkins.indexWhere((s) => s.id == skin.id);
    final bool nowSaved;
    if (idx >= 0) {
      _savedSkins = List.of(_savedSkins)..removeAt(idx);
      nowSaved = false;
    } else {
      _savedSkins = [skin, ..._savedSkins];
      nowSaved = true;
    }
    notifyListeners();
    await _repository.saveSkinsList(_savedSkins);
    return nowSaved;
  }

  Future<void> markNotificationsSeen() async {
    if (_notifications.isEmpty) return;
    final maxId = _notifications
        .map((n) => n.id)
        .reduce((a, b) => a > b ? a : b);
    if (maxId > _lastSeenNotifId) {
      _lastSeenNotifId = maxId;
      notifyListeners();
      await _repository.saveLastSeenNotificationId(maxId);
    }
  }

  void clearCache() {
    _repository.clearMemoryCache();
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    notifyListeners();
  }
}
