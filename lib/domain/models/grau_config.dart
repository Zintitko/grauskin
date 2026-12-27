import 'ad_config.dart';

class AreaInfo {
  final String slug;
  final String name;
  final String subtitle;
  final String iconUrl;
  final List<String> groups;

  const AreaInfo({
    required this.slug,
    required this.name,
    required this.subtitle,
    required this.iconUrl,
    required this.groups,
  });

  factory AreaInfo.fromJson(Map<String, dynamic> json) {
    return AreaInfo(
      slug: (json['slug'] ?? '').toString(),
      name: (json['nome'] ?? '').toString(),
      subtitle: (json['sub'] ?? '').toString(),
      iconUrl: (json['ico'] ?? '').toString(),
      groups: (json['grupos'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class VehicleModel {
  final int id;
  final String slug;
  final String name;
  final String parentSlug;
  final String allLabel;
  final int total;
  final String ext;
  final String img;
  final String imgSmall;
  final int order;
  final bool isRender;

  const VehicleModel({
    required this.id,
    required this.slug,
    required this.name,
    required this.parentSlug,
    required this.allLabel,
    required this.total,
    required this.ext,
    required this.img,
    required this.imgSmall,
    required this.order,
    required this.isRender,
  });

  bool get isRootGroup => parentSlug.isEmpty;
  String get groupSlug => parentSlug.isEmpty ? slug : parentSlug;

  factory VehicleModel.fromJson(Map<String, dynamic> json) {
    return VehicleModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      slug: (json['slug'] ?? '').toString(),
      name: (json['nome'] ?? '').toString(),
      parentSlug: (json['pai'] ?? '').toString(),
      allLabel: (json['tudo'] ?? 'Tudo').toString(),
      total: (json['total'] as num?)?.toInt() ?? 0,
      ext: (json['ext'] ?? 'pg2moto').toString(),
      img: (json['img'] ?? '').toString(),
      imgSmall: (json['img_p'] ?? json['img'] ?? '').toString(),
      order: (json['ordem'] as num?)?.toInt() ?? 999,
      isRender: json['render'] == true,
    );
  }
}

class NoticeBanner {
  final String text;
  final String link;
  final String type;

  const NoticeBanner({
    required this.text,
    required this.link,
    required this.type,
  });

  factory NoticeBanner.fromJson(Map<String, dynamic> json) {
    return NoticeBanner(
      text: (json['texto'] ?? '').toString(),
      link: (json['link'] ?? '').toString(),
      type: (json['tipo'] ?? '').toString(),
    );
  }
}

class GrauConfig {
  final String apiBase;
  final String appName;
  final String appSubtitle;
  final String appLogo;
  final String defaultTheme;
  final List<AreaInfo> areas;
  final List<VehicleModel> modelos;
  final List<NoticeBanner> notices;
  final Map<String, String> profileIcons;
  final Map<int, int> topMedals;
  final List<int> recommendedIds;
  final String notificationsFeedUrl;
  final String stickersJsonUrl;
  final String stickersBaseUrl;
  final String topPeriod;
  final String topMonthName;
  final bool weeklyRankingEnabled;
  final bool userSearchEnabled;
  final String defaultFeedOrder;
  final AdConfig adConfig;

  const GrauConfig({
    required this.apiBase,
    required this.appName,
    required this.appSubtitle,
    required this.appLogo,
    required this.defaultTheme,
    required this.areas,
    required this.modelos,
    required this.notices,
    required this.profileIcons,
    required this.topMedals,
    required this.recommendedIds,
    required this.notificationsFeedUrl,
    required this.stickersJsonUrl,
    required this.stickersBaseUrl,
    required this.topPeriod,
    required this.topMonthName,
    required this.weeklyRankingEnabled,
    required this.userSearchEnabled,
    required this.defaultFeedOrder,
    this.adConfig = const AdConfig(),
  });

  factory GrauConfig.fromJson(Map<String, dynamic> json) {
    final app = json['app'] as Map<String, dynamic>? ?? const {};
    final areasMap = json['areas'] as Map<String, dynamic>? ?? const {};
    final areasList = (areasMap['lista'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(AreaInfo.fromJson)
        .toList();

    final modelosList = (json['modelos'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(VehicleModel.fromJson)
        .toList()
      ..sort((a, b) {
        final cmp = a.order.compareTo(b.order);
        return cmp != 0 ? cmp : a.name.compareTo(b.name);
      });

    final avisosTopo = json['avisosTopo'] as Map<String, dynamic>? ?? const {};
    final noticesList = (avisosTopo['itens'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(NoticeBanner.fromJson)
        .where((n) => n.text.isNotEmpty)
        .toList();

    final iconsMap = <String, String>{};
    for (final item in (json['icones'] as List<dynamic>? ?? const [])) {
      if (item is Map<String, dynamic>) {
        final id = (item['id'] ?? '').toString();
        final url = (item['url'] ?? '').toString();
        if (id.isNotEmpty && url.isNotEmpty) {
          iconsMap[id] = url;
        }
      }
    }

    final medals = <int, int>{};
    final topRaw = json['top'];
    if (topRaw is Map<String, dynamic>) {
      topRaw.forEach((key, value) {
        final uid = int.tryParse(key);
        final rank = (value as num?)?.toInt();
        if (uid != null && rank != null) {
          medals[uid] = rank;
        }
      });
    }

    final recs = (json['recomendados'] as List<dynamic>? ?? const [])
        .map((e) => (e as num?)?.toInt())
        .whereType<int>()
        .toList();

    final avisos = json['avisos'] as Map<String, dynamic>? ?? const {};
    final adesivos = json['adesivos'] as Map<String, dynamic>? ?? const {};
    final topInfo = json['topInfo'] as Map<String, dynamic>? ?? const {};
    final anuncios = json['anuncios'] as Map<String, dynamic>? ?? const {};

    return GrauConfig(
      apiBase: (json['api'] ?? 'https://skinsprojetograu2.top/?rest_route=/grau/v1/')
          .toString(),
      appName: (app['nome'] ?? 'Skins Projeto Grau 2').toString(),
      appSubtitle: (app['subtitulo'] ?? 'Skins premium para PG2').toString(),
      appLogo: (app['logo'] ?? '').toString(),
      defaultTheme: (app['tema'] ?? 'escuro').toString(),
      areas: areasList,
      modelos: modelosList,
      notices: noticesList,
      profileIcons: iconsMap,
      topMedals: medals,
      recommendedIds: recs,
      notificationsFeedUrl: (avisos['feed'] ??
              'https://skinsprojetograu2.top/wp-content/uploads/grau-notificacoes.json')
          .toString(),
      stickersJsonUrl: (adesivos['json'] ??
              'https://skinsprojetograu2.top/wp-content/uploads/grau-adesivos/adesivos.json')
          .toString(),
      stickersBaseUrl: (adesivos['base'] ??
              'https://skinsprojetograu2.top/wp-content/uploads/grau-adesivos/')
          .toString(),
      topPeriod: (json['topPeriodo'] ?? 'mes').toString(),
      topMonthName: (topInfo['nomeMes'] ?? '').toString(),
      weeklyRankingEnabled: json['rankingSemana'] == true,
      userSearchEnabled: json['buscaUsuarios'] == true,
      defaultFeedOrder: (json['ordemFeed'] ?? 'recentes').toString(),
      adConfig: AdConfig.fromJson(anuncios),
    );
  }

  AreaInfo? areaBySlug(String slug) {
    for (final a in areas) {
      if (a.slug == slug) return a;
    }
    return areas.isNotEmpty ? areas.first : null;
  }

  List<VehicleModel> modelsForArea(String areaSlug) {
    final area = areaBySlug(areaSlug);
    if (area == null) return modelos;
    return modelos.where((m) => area.groups.contains(m.groupSlug)).toList();
  }

  List<VehicleModel> rootGroupsForArea(String areaSlug) {
    final list = modelsForArea(areaSlug).where((m) => m.isRootGroup).toList();
    // Put motos first when in veiculos, matching official app
    list.sort((a, b) {
      if (a.slug == 'motos') return -1;
      if (b.slug == 'motos') return 1;
      if (a.slug == 'personagens') return -1;
      if (b.slug == 'personagens') return 1;
      return a.order.compareTo(b.order);
    });
    return list;
  }

  List<VehicleModel> childrenOf(String parentSlug) {
    return modelos.where((m) => m.parentSlug == parentSlug).toList();
  }

  VehicleModel? findModel(String slug) {
    for (final m in modelos) {
      if (m.slug == slug) return m;
    }
    return null;
  }

  int? medalForUser(int userId) => topMedals[userId];

  String? avatarIconUrl(String iconId) => profileIcons[iconId];
}
