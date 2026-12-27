class SkinModelRef {
  final String slug;
  final String name;

  const SkinModelRef({
    required this.slug,
    required this.name,
  });

  factory SkinModelRef.fromJson(Map<String, dynamic> json) {
    return SkinModelRef(
      slug: (json['slug'] ?? '').toString(),
      name: (json['nome'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'slug': slug,
        'nome': name,
      };
}

class SkinAuthor {
  final int id;
  final String name;
  final String iconId;
  final bool hasSantaHat;
  final String photoUrl;

  const SkinAuthor({
    required this.id,
    required this.name,
    required this.iconId,
    required this.hasSantaHat,
    required this.photoUrl,
  });

  factory SkinAuthor.fromJson(Map<String, dynamic> json) {
    return SkinAuthor(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['nome'] ?? 'Anônimo').toString(),
      iconId: (json['icone'] ?? '').toString(),
      hasSantaHat: json['gorro'] == true,
      photoUrl: (json['foto'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nome': name,
        'icone': iconId,
        'gorro': hasSantaHat,
        'foto': photoUrl,
      };
}

class SkinItem {
  final int id;
  final String title;
  final String description;
  final SkinModelRef? model;
  final SkinAuthor author;
  final String img;
  final String imgSmall;
  final String imgType;
  final int likes;
  final int downloads;
  final int views;
  final bool liked;
  final String status;
  final String date;
  final int sizeBytes;
  final String downloadUrl;
  final String fileName;
  final String ext;
  final String shareLink;
  final bool isTop1Pick;

  const SkinItem({
    required this.id,
    required this.title,
    required this.description,
    required this.model,
    required this.author,
    required this.img,
    required this.imgSmall,
    required this.imgType,
    required this.likes,
    required this.downloads,
    required this.views,
    required this.liked,
    required this.status,
    required this.date,
    required this.sizeBytes,
    required this.downloadUrl,
    required this.fileName,
    required this.ext,
    required this.shareLink,
    required this.isTop1Pick,
  });

  String get previewImage => imgSmall.isNotEmpty ? imgSmall : img;
  String get fullImage => img.isNotEmpty ? img : imgSmall;

  String get formattedSize {
    if (sizeBytes <= 0) return '';
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  factory SkinItem.fromJson(Map<String, dynamic> json) {
    final modelJson = json['modelo'];
    final authorJson = json['autor'];
    return SkinItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: (json['titulo'] ?? 'Sem título').toString(),
      description: (json['descricao'] ?? '').toString(),
      model: modelJson is Map<String, dynamic>
          ? SkinModelRef.fromJson(modelJson)
          : null,
      author: authorJson is Map<String, dynamic>
          ? SkinAuthor.fromJson(authorJson)
          : const SkinAuthor(
              id: 0,
              name: 'SkinsPG2',
              iconId: '',
              hasSantaHat: false,
              photoUrl: '',
            ),
      img: (json['img'] ?? '').toString(),
      imgSmall: (json['img_p'] ?? json['img'] ?? '').toString(),
      imgType: (json['img_tipo'] ?? 'foto').toString(),
      likes: (json['curtidas'] as num?)?.toInt() ?? 0,
      downloads: (json['downloads'] as num?)?.toInt() ?? 0,
      views: (json['views'] as num?)?.toInt() ?? 0,
      liked: json['curtiu'] == true,
      status: (json['status'] ?? 'publish').toString(),
      date: (json['data'] ?? '').toString(),
      sizeBytes: (json['tamanho'] as num?)?.toInt() ?? 0,
      downloadUrl: (json['url_download'] ?? '').toString(),
      fileName: (json['arquivo_nome'] ?? '').toString(),
      ext: (json['ext'] ?? 'pg2moto').toString(),
      shareLink: (json['link'] ?? '').toString(),
      isTop1Pick: json['top1'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'titulo': title,
        'descricao': description,
        'modelo': model?.toJson(),
        'autor': author.toJson(),
        'img': img,
        'img_p': imgSmall,
        'img_tipo': imgType,
        'curtidas': likes,
        'downloads': downloads,
        'views': views,
        'curtiu': liked,
        'status': status,
        'data': date,
        'tamanho': sizeBytes,
        'url_download': downloadUrl,
        'arquivo_nome': fileName,
        'ext': ext,
        'link': shareLink,
        'top1': isTop1Pick,
      };
}

class PaginatedSkins {
  final List<SkinItem> items;
  final int totalPages;
  final int total;

  const PaginatedSkins({
    required this.items,
    required this.totalPages,
    required this.total,
  });

  factory PaginatedSkins.fromJson(Map<String, dynamic> json) {
    final list = (json['itens'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(SkinItem.fromJson)
        .toList();
    return PaginatedSkins(
      items: list,
      totalPages: (json['total_paginas'] as num?)?.toInt() ?? 1,
      total: (json['total'] as num?)?.toInt() ?? list.length,
    );
  }
}
