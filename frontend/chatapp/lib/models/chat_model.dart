/// Server times are UTC, sometimes sent without a timezone suffix.
/// Reads them as UTC and converts to the device's local time.
DateTime parseServerTime(Object? value) {
  final raw = value?.toString() ?? '';
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return DateTime.now();
  final hasZone = RegExp(r'(Z|[+-]\d{2}:?\d{2})$').hasMatch(raw);
  final utc = hasZone
      ? parsed.toUtc()
      : DateTime.utc(
          parsed.year,
          parsed.month,
          parsed.day,
          parsed.hour,
          parsed.minute,
          parsed.second,
          parsed.millisecond,
          parsed.microsecond,
        );
  return utc.toLocal();
}

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({required this.text, required this.isUser, DateTime? timestamp})
    : timestamp = timestamp ?? DateTime.now();

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      text: json['content']?.toString() ?? '',
      isUser: json['role'] == 'user',
      timestamp: parseServerTime(json['created_at']),
    );
  }
}

class ChatSession {
  final String id;
  String title;
  final List<ChatMessage> messages;
  final DateTime createdAt;
  DateTime lastMessageAt;

  ChatSession({
    required this.id,
    required this.title,
    List<ChatMessage>? messages,
    DateTime? createdAt,
    DateTime? lastMessageAt,
  }) : messages = messages ?? [],
       createdAt = createdAt ?? DateTime.now(),
       lastMessageAt = lastMessageAt ?? DateTime.now();

  factory ChatSession.fromJson(Map<String, dynamic> json) {
    final createdAt = parseServerTime(json['created_at']);

    return ChatSession(
      id: json['id'].toString(),
      title: json['title']?.toString() ?? 'New Chat',
      createdAt: createdAt,
      lastMessageAt: createdAt,
    );
  }
}
