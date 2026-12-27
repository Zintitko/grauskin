class AppNotification {
  final int id;
  final String title;
  final String text;
  final String link;
  final int timestamp;

  const AppNotification({
    required this.id,
    required this.title,
    required this.text,
    required this.link,
    required this.timestamp,
  });

  DateTime? get dateTime => timestamp > 0
      ? DateTime.fromMillisecondsSinceEpoch(timestamp * 1000)
      : null;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: (json['titulo'] ?? '').toString(),
      text: (json['texto'] ?? '').toString(),
      link: (json['link'] ?? '').toString(),
      timestamp: (json['t'] as num?)?.toInt() ?? 0,
    );
  }
}
