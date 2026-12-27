import 'skin_item.dart';

class CreatorRankItem {
  final int id;
  final String name;
  final String iconId;
  final bool hasSantaHat;
  final String photoUrl;
  final int totalDownloads;
  final int skinsCount;

  const CreatorRankItem({
    required this.id,
    required this.name,
    required this.iconId,
    required this.hasSantaHat,
    required this.photoUrl,
    required this.totalDownloads,
    required this.skinsCount,
  });

  factory CreatorRankItem.fromJson(Map<String, dynamic> json) {
    return CreatorRankItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['nome'] ?? '').toString(),
      iconId: (json['icone'] ?? '').toString(),
      hasSantaHat: json['gorro'] == true,
      photoUrl: (json['foto'] ?? '').toString(),
      totalDownloads: (json['total'] as num?)?.toInt() ?? 0,
      skinsCount: (json['skins'] as num?)?.toInt() ?? 0,
    );
  }
}

class RankingResponse {
  final String type;
  final String period;
  final List<CreatorRankItem> creators;
  final List<SkinItem> skins;

  const RankingResponse({
    required this.type,
    required this.period,
    required this.creators,
    required this.skins,
  });

  factory RankingResponse.fromJson(Map<String, dynamic> json) {
    final type = (json['tipo'] ?? 'skins').toString();
    final period = (json['periodo'] ?? 'mes').toString();
    final rawItems = (json['itens'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();

    if (type == 'criadores') {
      return RankingResponse(
        type: type,
        period: period,
        creators: rawItems.map(CreatorRankItem.fromJson).toList(),
        skins: const [],
      );
    }

    return RankingResponse(
      type: type,
      period: period,
      creators: const [],
      skins: rawItems.map(SkinItem.fromJson).toList(),
    );
  }
}
