import 'dart:convert';

/// 一条消息的角色。
enum MessageRole { user, assistant, system }

/// 消息在流式中止时的状态。
enum MessageStatus {
  /// 正常完成
  complete,

  /// 正在逐字输出
  streaming,

  /// 用户主动停止
  stopped,

  /// 请求失败（content 里保留错误信息）
  error,
}

/// 对话中的一条消息。
///
/// 只保存结构化数据，UI 层负责渲染；[reasoning] 单独存放深度思考（R1）的
/// 思维链，不会混入正文。
class ChatMessage {
  ChatMessage({
    required this.id,
    required this.role,
    required this.createdAt,
    this.content = '',
    this.reasoning = '',
    this.status = MessageStatus.complete,
    this.model,
    this.errorText,
  });

  final String id;
  final MessageRole role;
  final DateTime createdAt;

  /// 正文（Markdown）。
  String content;

  /// 深度思考模型的思维链内容。
  String reasoning;

  MessageStatus status;

  /// 生成这条回复所用的模型 id。
  String? model;

  /// 失败原因。
  String? errorText;

  bool get isUser => role == MessageRole.user;
  bool get isStreaming => status == MessageStatus.streaming;
  bool get hasReasoning => reasoning.trim().isNotEmpty;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'role': role.name,
        'createdAt': createdAt.toIso8601String(),
        'content': content,
        'reasoning': reasoning,
        'status': status.name,
        if (model != null) 'model': model,
        if (errorText != null) 'errorText': errorText,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        id: json['id'] as String,
        role: MessageRole.values.firstWhere(
          (MessageRole r) => r.name == json['role'],
          orElse: () => MessageRole.user,
        ),
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
        content: json['content'] as String? ?? '',
        reasoning: json['reasoning'] as String? ?? '',
        status: MessageStatus.values.firstWhere(
          (MessageStatus s) => s.name == json['status'],
          orElse: () => MessageStatus.complete,
        ),
        model: json['model'] as String?,
        errorText: json['errorText'] as String?,
      );

  /// 转成发给接口的结构，只带上接口认得的字段。
  Map<String, String> toApiJson() => <String, String>{
        'role': role == MessageRole.system ? 'system' : role.name,
        'content': content,
      };

  static String encodeList(List<ChatMessage> messages) =>
      jsonEncode(messages.map((ChatMessage m) => m.toJson()).toList());

  static List<ChatMessage> decodeList(String source) {
    final Object? decoded = jsonDecode(source);
    if (decoded is! List) return <ChatMessage>[];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(ChatMessage.fromJson)
        .toList();
  }
}
