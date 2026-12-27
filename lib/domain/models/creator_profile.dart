class CreatorProfile {
  final int id;
  final String name;
  final String iconId;
  final bool hasSantaHat;
  final String photoUrl;
  final int totalSkins;
  final String since;
  final bool blocked;

  const CreatorProfile({
    required this.id,
    required this.name,
    required this.iconId,
    required this.hasSantaHat,
    required this.photoUrl,
    required this.totalSkins,
    required this.since,
    required this.blocked,
  });

  factory CreatorProfile.fromJson(Map<String, dynamic> json) {
    return CreatorProfile(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['nome'] ?? '').toString(),
      iconId: (json['icone'] ?? '').toString(),
      hasSantaHat: json['gorro'] == true,
      photoUrl: (json['foto'] ?? '').toString(),
      totalSkins: (json['total'] as num?)?.toInt() ?? 0,
      since: (json['desde'] ?? '').toString(),
      blocked: json['bloqueado'] == true,
    );
  }
}
