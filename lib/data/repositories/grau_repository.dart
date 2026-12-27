import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/creator_profile.dart';
import '../../domain/models/grau_config.dart';
import '../../domain/models/notification_item.dart';
import '../../domain/models/ranking_item.dart';
import '../../domain/models/skin_item.dart';
import '../../domain/models/sticker_item.dart';
import '../services/grau_api_service.dart';

class GrauRepository {
  GrauRepository({required this._apiService});

  static const _kThemeKey = 'grau_tema';
  static const _kAreaKey = 'grau_area';
  static const _kSavedSkinsKey = 'grau_saved_skins_v1';
  static const _kLastNotifKey = 'grau_last_notif_id';
  static const _fallbackConfigAsset = 'assets/data/grau_config_fallback.json';

  final GrauApiService _apiService;
  GrauConfig? _cachedConfig;
  StickersCatalog? _cachedStickers;
  final Map<int, SkinItem> _skinCache = {};

  Future<GrauConfig> loadBundledFallbackConfig() async {
    final raw = await rootBundle.loadString(_fallbackConfigAsset);
    final map = jsonDecode(raw) as Map<String, dynamic>;
    final cfg = GrauConfig.fromJson(map);
    _cachedConfig ??= cfg;
    return cfg;
  }

  Future<GrauConfig> fetchConfig({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedConfig != null) {
      return _cachedConfig!;
    }
    try {
      final live = await _apiService.fetchLiveConfig();
      _cachedConfig = live;
      return live;
    } catch (_) {
      return loadBundledFallbackConfig();
    }
  }

  Future<List<SkinItem>> getFeatured({String? area}) async {
    final items = await _apiService.fetchFeatured(area: area);
    for (final s in items) {
      _skinCache[s.id] = s;
    }
    return items;
  }

  Future<PaginatedSkins> getSkins({
    int page = 1,
    int perPage = 12,
    String order = 'recentes',
    String? area,
    String? modelSlug,
    String? query,
    int? authorId,
  }) async {
    final res = await _apiService.fetchSkins(
      page: page,
      perPage: perPage,
      order: order,
      area: area,
      modelSlug: modelSlug,
      query: query,
      authorId: authorId,
    );
    for (final s in res.items) {
      _skinCache[s.id] = s;
    }
    return res;
  }

  Future<SkinItem> getSkinDetail(int id, {bool forceRefresh = false}) async {
    if (!forceRefresh && _skinCache.containsKey(id)) {
      final cached = _skinCache[id]!;
      if (cached.downloadUrl.isNotEmpty) {
        return cached;
      }
    }
    final detail = await _apiService.fetchSkinDetail(id);
    _skinCache[detail.id] = detail;
    return detail;
  }

  Future<RankingResponse> getRanking({
    String period = 'mes',
    String type = 'criadores',
  }) {
    return _apiService.fetchRanking(period: period, type: type);
  }

  Future<CreatorProfile> getCreatorProfile(int userId) {
    return _apiService.fetchCreatorProfile(userId);
  }

  Future<List<AppNotification>> getNotifications(GrauConfig config) {
    return _apiService.fetchNotifications(config.notificationsFeedUrl);
  }

  Future<StickersCatalog> getStickers(
    GrauConfig config, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _cachedStickers != null) {
      return _cachedStickers!;
    }
    final catalog = await _apiService.fetchStickers(config.stickersJsonUrl);
    _cachedStickers = catalog;
    return catalog;
  }

  Future<String> downloadFile({
    required String url,
    required String fileName,
    void Function(double progress)? onProgress,
  }) {
    return _apiService.downloadFile(
      url: url,
      fileName: fileName,
      onProgress: onProgress,
    );
  }

  // ---- Local Persistence ----

  Future<String?> loadSavedTheme() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kThemeKey);
  }

  Future<void> saveTheme(String theme) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kThemeKey, theme);
  }

  Future<String?> loadSavedArea() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kAreaKey);
  }

  Future<void> saveArea(String areaSlug) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kAreaKey, areaSlug);
  }

  Future<List<SkinItem>> loadSavedSkins() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kSavedSkinsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(SkinItem.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSkinsList(List<SkinItem> skins) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kSavedSkinsKey,
      jsonEncode(skins.map((s) => s.toJson()).toList()),
    );
  }

  Future<int> loadLastSeenNotificationId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kLastNotifKey) ?? 0;
  }

  Future<void> saveLastSeenNotificationId(int id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kLastNotifKey, id);
  }

  void clearMemoryCache() {
    _skinCache.clear();
    _cachedStickers = null;
  }
}
