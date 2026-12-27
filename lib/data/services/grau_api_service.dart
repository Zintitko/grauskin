import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../../domain/models/creator_profile.dart';
import '../../domain/models/grau_config.dart';
import '../../domain/models/notification_item.dart';
import '../../domain/models/ranking_item.dart';
import '../../domain/models/skin_item.dart';
import '../../domain/models/sticker_item.dart';

class GrauApiService {
  GrauApiService({http.Client? client}) : _client = client ?? http.Client();

  static const String baseHost = 'skinsprojetograu2.top';
  static const String appUrl = 'https://skinsprojetograu2.top/app/';
  static const Map<String, String> _headers = {
    'User-Agent': 'SkinsHubApp/1.0.2',
    'Accept': 'application/json',
  };

  final http.Client _client;

  Uri _restUri(String endpoint, [Map<String, String>? params]) {
    final query = <String, String>{
      'rest_route': '/grau/v1/$endpoint',
      ...?params,
    };
    return Uri.https(baseHost, '/', query);
  }

  /// Fetches live `window.GRAU_CONFIG` directly from the official app page.
  Future<GrauConfig> fetchLiveConfig() async {
    final response = await _client
        .get(
          Uri.parse(appUrl),
          headers: const {'User-Agent': 'SkinsHubApp/1.0.2'},
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw HttpException(
        'Falha ao carregar configuração (${response.statusCode})',
      );
    }

    final body = utf8.decode(response.bodyBytes, allowMalformed: true);
    final match = RegExp(
      r'window\.GRAU_CONFIG\s*=\s*(\{.*?\});</script>',
      dotAll: true,
    ).firstMatch(body);

    if (match == null || match.group(1) == null) {
      throw const FormatException('GRAU_CONFIG não encontrado na página');
    }

    final jsonMap = jsonDecode(match.group(1)!) as Map<String, dynamic>;
    return GrauConfig.fromJson(jsonMap);
  }

  /// Fetches featured skins (`destaques`) for the active area.
  Future<List<SkinItem>> fetchFeatured({String? area}) async {
    final uri = _restUri(
      'inicio',
      area != null && area.isNotEmpty ? {'area': area} : null,
    );
    final response = await _client
        .get(uri, headers: _headers)
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw HttpException('Falha ao carregar destaques (${response.statusCode})');
    }

    final jsonMap = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return (jsonMap['destaques'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(SkinItem.fromJson)
        .toList();
  }

  /// Fetches paginated skins filtered by area, model, author, search query, and sort order.
  Future<PaginatedSkins> fetchSkins({
    int page = 1,
    int perPage = 12,
    String order = 'recentes',
    String? area,
    String? modelSlug,
    String? query,
    int? authorId,
  }) async {
    final params = <String, String>{
      'pagina': '$page',
      'por_pagina': '$perPage',
      if (order.isNotEmpty) 'ordem': order,
      if (modelSlug != null && modelSlug.isNotEmpty)
        'modelo': modelSlug
      else if (authorId != null && authorId > 0)
        'autor': '$authorId'
      else if (area != null && area.isNotEmpty)
        'area': area,
      if (query != null && query.trim().isNotEmpty) 'busca': query.trim(),
    };

    final uri = _restUri('skins', params);
    final response = await _client
        .get(uri, headers: _headers)
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw HttpException('Falha ao carregar skins (${response.statusCode})');
    }

    final jsonMap = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return PaginatedSkins.fromJson(jsonMap);
  }

  /// Fetches full skin details by ID.
  Future<SkinItem> fetchSkinDetail(int id) async {
    final uri = _restUri('skins/$id');
    final response = await _client
        .get(uri, headers: _headers)
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw HttpException('Falha ao carregar skin #$id (${response.statusCode})');
    }

    final jsonMap = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return SkinItem.fromJson(jsonMap);
  }

  /// Fetches creator or skin rankings for the selected period (`mes`, `geral`, `semana`).
  Future<RankingResponse> fetchRanking({
    String period = 'mes',
    String type = 'criadores',
  }) async {
    final uri = _restUri('ranking', {
      'periodo': period,
      'tipo': type,
    });
    final response = await _client
        .get(uri, headers: _headers)
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw HttpException('Falha ao carregar ranking (${response.statusCode})');
    }

    final jsonMap = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return RankingResponse.fromJson(jsonMap);
  }

  /// Fetches a creator's public profile.
  Future<CreatorProfile> fetchCreatorProfile(int userId) async {
    final uri = _restUri('usuarios/$userId');
    final response = await _client
        .get(uri, headers: _headers)
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw HttpException('Falha ao carregar criador (${response.statusCode})');
    }

    final jsonMap = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return CreatorProfile.fromJson(jsonMap);
  }

  /// Fetches live notifications from the JSON feed.
  Future<List<AppNotification>> fetchNotifications(String feedUrl) async {
    final response = await _client
        .get(Uri.parse(feedUrl), headers: _headers)
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw HttpException(
        'Falha ao carregar avisos (${response.statusCode})',
      );
    }

    final jsonMap = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return (jsonMap['itens'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(AppNotification.fromJson)
        .toList();
  }

  /// Fetches live stickers catalog (`adesivos.json`).
  Future<StickersCatalog> fetchStickers(String jsonUrl) async {
    final response = await _client
        .get(Uri.parse(jsonUrl), headers: _headers)
        .timeout(const Duration(seconds: 15));

    if (response.statusCode == 404) {
      return const StickersCatalog(version: 0, categories: [], items: []);
    }
    if (response.statusCode != 200) {
      throw HttpException(
        'Falha ao carregar adesivos (${response.statusCode})',
      );
    }

    final jsonMap = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return StickersCatalog.fromJson(jsonMap);
  }

  /// Downloads a public file (e.g., skin or sticker PNG) into the app downloads/documents folder.
  Future<String> downloadFile({
    required String url,
    required String fileName,
    void Function(double progress)? onProgress,
  }) async {
    if (kIsWeb) {
      throw UnsupportedError('Use external browser download on web.');
    }

    final request = http.Request('GET', Uri.parse(url));
    request.headers['User-Agent'] = 'SkinsHubApp/1.0.2';

    final streamed = await _client
        .send(request)
        .timeout(const Duration(seconds: 30));

    if (streamed.statusCode != 200) {
      throw HttpException('Erro no download (${streamed.statusCode})');
    }

    final total = streamed.contentLength ?? 0;
    final bytes = <int>[];
    await for (final chunk in streamed.stream) {
      bytes.addAll(chunk);
      if (total > 0 && onProgress != null) {
        onProgress((bytes.length / total).clamp(0.0, 1.0));
      }
    }

    final Directory dir = Platform.isIOS
        ? await getApplicationDocumentsDirectory()
        : ((await getDownloadsDirectory()) ??
            await getApplicationDocumentsDirectory());
    final safeName = fileName.replaceAll(RegExp(r'[^\w.\-]'), '_');
    final target = File('${dir.path}${Platform.pathSeparator}$safeName');
    await target.writeAsBytes(bytes, flush: true);
    return target.path;
  }

  void dispose() {
    _client.close();
  }
}
