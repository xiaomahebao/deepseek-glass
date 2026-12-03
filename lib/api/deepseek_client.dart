import '../models/chat_message.dart';

/// DeepSeek 官方接口地址。
const String kDefaultBaseUrl = 'https://api.deepseek.com';

/// 可选模型。
class DeepSeekModel {
  const DeepSeekModel(this.id, this.label, {this.supportsReasoning = false});

  final String id;
  final String label;
  final bool supportsReasoning;
}

const List<DeepSeekModel> kSupportedModels = <DeepSeekModel>[
  DeepSeekModel('deepseek-chat', 'DeepSeek V3'),
  DeepSeekModel('deepseek-reasoner', 'DeepSeek R1', supportsReasoning: true),
];

/// 用量统计。
class DeepSeekUsage {
  const DeepSeekUsage({
    this.promptTokens = 0,
    this.completionTokens = 0,
    this.totalTokens = 0,
  });

  final int promptTokens;
  final int completionTokens;
  final int totalTokens;
}

/// 账户余额。
class DeepSeekBalance {
  const DeepSeekBalance({
    required this.isAvailable,
    this.grantedBalance = '—',
    this.toppedUpBalance = '—',
  });

  final bool isAvailable;
  final String grantedBalance;
  final String toppedUpBalance;
}

/// 流式事件。一次 SSE 推送可能只带其中一个字段。
class DeepSeekStreamEvent {
  const DeepSeekStreamEvent({
    this.contentDelta,
    this.reasoningDelta,
    this.usage,
    this.error,
  });

  /// 正文增量。
  final String? contentDelta;

  /// 思维链增量（reasoner）。
  final String? reasoningDelta;

  /// 最后一次推送带上的用量。
  final DeepSeekUsage? usage;

  /// 接口在流里返回的错误。
  final DeepSeekException? error;
}

/// 请求失败。
class DeepSeekException implements Exception {
  const DeepSeekException(this.message, {this.statusCode});

  factory DeepSeekException.fromStatusCode(int statusCode) =>
      DeepSeekException(_statusMessage(statusCode), statusCode: statusCode);

  final String message;
  final int? statusCode;

  static String _statusMessage(int code) => switch (code) {
        401 => 'API Key 无效或已过期，去设置里换一个',
        402 => '余额不足，充值后再试',
        422 => '请求参数有误（可能是上下文太长）',
        429 => '请求太频繁，稍等一下再试',
        >= 500 => 'DeepSeek 服务端暂时不可用，稍后再试',
        _ => '请求失败（$code）',
      };

  @override
  String toString() => message;
}

/// 会话请求参数。
class ChatRequest {
  const ChatRequest({
    required this.messages,
    required this.model,
    required this.temperature,
    this.systemPrompt = '',
    this.maxContextMessages = 20,
  });

  final List<ChatMessage> messages;
  final String model;
  final double temperature;
  final String systemPrompt;

  /// 送进接口的最近消息条数（超出部分丢弃，省钱）。
  final int maxContextMessages;
}

/// DeepSeek 客户端接口。
///
/// 实现见 `lib/api/deepseek_client_impl.dart`。UI 层只依赖这个抽象。
abstract class DeepSeekClient {
  /// 流式发送。会一直 emit 到收到 `[DONE]` 或流被取消。
  Stream<DeepSeekStreamEvent> sendChat(ChatRequest request);

  /// 拉取当前 Key 可用的模型列表（`GET /models`）。
  /// 失败时回落到内置默认列表。
  Future<List<DeepSeekModel>> listModels();

  /// 查询余额，失败时返回 `isAvailable: false`。
  Future<DeepSeekBalance> fetchBalance();

  /// 中断当前的流式请求（用户点停止）。
  void cancel();

  void dispose();
}
