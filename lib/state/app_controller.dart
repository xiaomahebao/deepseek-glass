import 'package:flutter/foundation.dart';

import '../api/deepseek_client.dart';
import '../core/app_settings.dart';
import '../models/conversation.dart';

/// 全局状态控制器接口。
///
/// UI 层只依赖这个抽象；实现见 `lib/state/app_controller_impl.dart`。
/// 任何状态变化都会 `notifyListeners()`。
abstract class AppController extends ChangeNotifier {
  /// 是否已从磁盘加载完成。
  bool get ready;

  /// 当前设置。
  AppSettings get settings;

  /// 是否配置了 API Key。
  bool get hasApiKey;

  /// 会话列表，置顶的在前、其余按更新时间倒序。
  List<Conversation> get conversations;

  /// 当前打开的会话 id。
  String? get currentId;

  /// 当前会话对象。
  Conversation? get currentConversation;

  /// 是否正在生成回复。
  bool get isGenerating;

  /// 最近一次错误信息（UI 显示后可调用 [clearError]）。
  String? get lastError;

  /// 余额（可能为未查询状态）。
  DeepSeekBalance get balance;

  /// 当前 Key 可用的模型列表（未拉取时是内置默认值）。
  List<DeepSeekModel> get models;

  Future<void> init();

  // ---- 设置 ----

  /// 保存设置；传 [apiKey] 时同时写入安全存储。
  Future<void> saveSettings(AppSettings next, {String? apiKey});

  Future<void> clearApiKey();

  Future<void> refreshBalance();

  /// 重新拉取模型列表。
  Future<void> refreshModels();

  // ---- 会话 ----

  Future<void> newConversation();

  Future<void> openConversation(String id);

  Future<void> deleteConversation(String id);

  Future<void> renameConversation(String id, String title);

  Future<void> pinConversation(String id, bool pinned);

  Future<void> clearAllConversations();

  // ---- 对话 ----

  /// 发送一条用户消息并等待流式回复。
  Future<void> send(String text);

  /// 停止当前生成（已收到的内容保留）。
  Future<void> stop();

  /// 重新生成最后一条助手回复。
  Future<void> regenerate();

  /// 删除一条消息。
  Future<void> deleteMessage(String messageId);

  void clearError();
}
