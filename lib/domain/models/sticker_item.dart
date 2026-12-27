class StickerCategory {
  final String slug;
  final String name;

  const StickerCategory({
    required this.slug,
    required this.name,
  });

  factory StickerCategory.fromList(List<dynamic> list) {
    return StickerCategory(
      slug: list.isNotEmpty ? list[0].toString() : '',
      name: list.length > 1 ? list[1].toString() : '',
    );
  }
}

class StickerItem {
  final int id;
  final String categorySlug;
  final int partsCount;
  final String hashKey;
  final int timestamp;

  const StickerItem({
    required this.id,
    required this.categorySlug,
    required this.partsCount,
    required this.hashKey,
    required this.timestamp,
  });

  factory StickerItem.fromList(List<dynamic> list) {
    return StickerItem(
      id: list.isNotEmpty ? (list[0] as num?)?.toInt() ?? 0 : 0,
      categorySlug: list.length > 1 ? list[1].toString() : '',
      partsCount: list.length > 2 ? ((list[2] as num?)?.toInt() ?? 1) : 1,
      hashKey: list.length > 3 ? list[3].toString() : '',
      timestamp: list.length > 4 ? ((list[4] as num?)?.toInt() ?? 0) : 0,
    );
  }

  String folderUrl(String baseUrl) {
    final normalized = baseUrl.endsWith('/') ? baseUrl : '$baseUrl/';
    return '$normalized$id-$hashKey/';
  }

  String coverUrl(String baseUrl) => '${folderUrl(baseUrl)}capa.webp';

  String partPreviewUrl(String baseUrl, int partIndex) {
    if (partsCount > 1) {
      return '${folderUrl(baseUrl)}$partIndex.webp';
    }
    return coverUrl(baseUrl);
  }

  String partOriginalUrl(String baseUrl, int partIndex) =>
      '${folderUrl(baseUrl)}$partIndex.png';

  String partFileName(int partIndex) =>
      'adesivo-$id${partsCount > 1 ? '-parte-$partIndex' : ''}.png';
}

class StickersCatalog {
  final int version;
  final List<StickerCategory> categories;
  final List<StickerItem> items;

  const StickersCatalog({
    required this.version,
    required this.categories,
    required this.items,
  });

  factory StickersCatalog.fromJson(Map<String, dynamic> json) {
    final cats = (json['cats'] as List<dynamic>? ?? const [])
        .whereType<List<dynamic>>()
        .map(StickerCategory.fromList)
        .toList();
    final items = (json['itens'] as List<dynamic>? ?? const [])
        .whereType<List<dynamic>>()
        .map(StickerItem.fromList)
        .toList();
    return StickersCatalog(
      version: (json['v'] as num?)?.toInt() ?? 0,
      categories: cats,
      items: items,
    );
  }
}
