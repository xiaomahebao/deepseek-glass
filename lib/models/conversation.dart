import 'chat_message.dart';

/// 一次会话。
class Conversation {
  Conversation({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    List<ChatMessage>? messages,
    this.systemPrompt = '',
    this.pinned = false,
  }) : messages = messages ?? <ChatMessage>[];

  final String id;
  String title;
  final DateTime createdAt;
  DateTime updatedAt;
  final List<ChatMessage> messages;
  String systemPrompt;
  bool pinned;

  /// 列表里显示的标题，空的用首条消息兜底。
  String get displayTitle {
    if (title.trim().isNotEmpty) return title;
    for (final ChatMessage m in messages) {
      if (m.isUser && m.content.trim().isNotEmpty) {
        final String t = m.content.trim().replaceAll('\n', ' ');
        return t.length > 24 ? '${t.substring(0, 24)}…' : t;
      }
    }
    return '新对话';
  }

  ChatMessage? get lastMessage => messages.isEmpty ? null : messages.last;

  Conversation copyWith({
    String? title,
    String? systemPrompt,
    bool? pinned,
  }) =>
      Conversation(
        id: id,
        title: title ?? this.title,
        createdAt: createdAt,
        updatedAt: updatedAt,
        messages: messages,
        systemPrompt: systemPrompt ?? this.systemPrompt,
        pinned: pinned ?? this.pinned,
      );

  Map<String, dynamic> toMetaJson() => <String, dynamic>{
        'id': id,
        'title': title,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'systemPrompt': systemPrompt,
        'pinned': pinned,
      };

  factory Conversation.fromMetaJson(Map<String, dynamic> json) => Conversation(
        id: json['id'] as String,
        title: json['title'] as String? ?? '',
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
        updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
            DateTime.now(),
        systemPrompt: json['systemPrompt'] as String? ?? '',
        pinned: json['pinned'] as bool? ?? false,
      );
}
