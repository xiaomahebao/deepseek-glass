import 'dart:async';

import 'package:uuid/uuid.dart';

import '../api/deepseek_client.dart';
import '../api/deepseek_client_impl.dart';
import '../core/app_settings.dart';
import '../data/conversation_store.dart';
import '../data/settings_store.dart';
import '../models/chat_message.dart';
import '../models/conversation.dart';
import 'app_controller.dart';

/// [AppController] 的默认实现。
class AppControllerImpl extends AppController {
  AppControllerImpl({
    SettingsStore? settingsStore,
    ConversationStore? conversationStore,
    DeepSeekClient Function(String apiKey, String baseUrl)? clientFactory,
  })  : _settingsStore = settingsStore ?? SettingsStore(),
        _conversationStore = conversationStore ?? ConversationStore(),
        _clientFactory = clientFactory ??
            ((String key, String base) => DeepSeekClientImpl(apiKey: key, baseUrl: base));

  final SettingsStore _settingsStore;
  final ConversationStore _conversationStore;
  final DeepSeekClient Function(String apiKey, String baseUrl) _clientFactory;
  final Uuid _uuid = const Uuid();

  AppSettings _settings = const AppSettings();
  String? _apiKey;
  List<Conversation> _conversations = <Conversation>[];
  String? _currentId;
  bool _ready = false;
  bool _generating = false;
  String? _error;
  DeepSeekBalance _balance = const DeepSeekBalance(isAvailable: false);
  List<DeepSeekModel> _models = kSupportedModels;
  DeepSeekUsage? _lastUsage;

  DeepSeekClient? _client;
  String? _clientKey;
  String? _clientBase;
  bool _stopRequested = false;
  Timer? _notifyTimer;
  Timer? _persistTimer;

  @override
  bool get ready => _ready;
  @override
  AppSettings get settings => _settings;
  @override
  bool get hasApiKey => (_apiKey ?? '').isNotEmpty;
  @override
  List<Conversation> get conversations {
    final List<Conversation> list = List<Conversation>.from(_conversations);
    list.sort((Conversation a, Conversation b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return list;
  }

  @override
  String? get currentId => _currentId;
  @override
  Conversation? get currentConversation {
    if (_currentId == null) return null;
    for (final Conversation c in _conversations) {
      if (c.id == _currentId) return c;
    }
    return null;
  }

  @override
  bool get isGenerating => _generating;
  @override
  String? get lastError => _error;
  @override
  DeepSeekBalance get balance => _balance;
  @override
  List<DeepSeekModel> get models => _models;

  /// 当前回复的用量（UI 可选展示）。
  DeepSeekUsage? get lastUsage => _lastUsage;

  @override
  Future<void> init() async {
    _settings = await _settingsStore.load();
    _apiKey = await _settingsStore.readApiKey();
    _conversations = await _conversationStore.loadIndex();
    if (_conversations.isNotEmpty) {
      _conversations.sort(
        (Conversation a, Conversation b) => b.updatedAt.compareTo(a.updatedAt),
      );
      _currentId = _conversations.first.id;
      await _ensureMessagesLoaded(_conversations.first);
    }
    _ready = true;
    notifyListeners();
  }

  Future<void> _ensureMessagesLoaded(Conversation conv) async {
    if (conv.messages.isNotEmpty) return;
    final List<ChatMessage> loaded =
        await _conversationStore.loadMessages(conv.id);
    if (loaded.isNotEmpty) conv.messages.addAll(loaded);
  }

  @override
  Future<void> saveSettings(AppSettings next, {String? apiKey}) async {
    _settings = next;
    await _settingsStore.save(next);
    if (apiKey != null) {
      final String trimmed = apiKey.trim();
      _apiKey = trimmed;
      await _settingsStore.writeApiKey(trimmed);
      _client?.dispose();
      _client = null;
      // 换 Key 后立刻按新账号拉一次模型列表
      unawaited(refreshModels());
    }
    notifyListeners();
  }

  @override
  Future<void> clearApiKey() async {
    _apiKey = null;
    await _settingsStore.deleteApiKey();
    _client?.dispose();
    _client = null;
    notifyListeners();
  }

  DeepSeekClient _clientForCurrentSettings() {
    final String key = _apiKey ?? '';
    if (_client == null || _clientKey != key || _clientBase != _settings.baseUrl) {
      _client?.dispose();
      _client = _clientFactory(key, _settings.baseUrl);
      _clientKey = key;
      _clientBase = _settings.baseUrl;
    }
    return _client!;
  }

  @override
  Future<void> refreshModels() async {
    if (!hasApiKey) return;
    final List<DeepSeekModel> list =
        await _clientForCurrentSettings().listModels();
    if (list.isNotEmpty) {
      _models = list;
      notifyListeners();
    }
  }

  @override
  Future<void> refreshBalance() async {
    if (!hasApiKey) {
      _error = '先填 API Key 才能查余额';
      notifyListeners();
      return;
    }
    final DeepSeekBalance next = await _clientForCurrentSettings().fetchBalance();
    _balance = next;
    notifyListeners();
  }

  @override
  Future<void> newConversation() async {
    final Conversation conv = Conversation(
      id: _uuid.v4(),
      title: '',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    _conversations.add(conv);
    _currentId = conv.id;
    await _conversationStore.saveIndex(_conversations);
    notifyListeners();
  }

  @override
  Future<void> openConversation(String id) async {
    final Conversation? conv = _find(id);
    if (conv == null) return;
    _currentId = id;
    await _ensureMessagesLoaded(conv);
    notifyListeners();
  }

  @override
  Future<void> deleteConversation(String id) async {
    _conversations.removeWhere((Conversation c) => c.id == id);
    await _conversationStore.deleteMessages(id);
    if (_currentId == id) {
      _currentId = _conversations.isEmpty ? null : _conversations.first.id;
      final Conversation? next = _currentId == null ? null : _find(_currentId!);
      if (next != null) await _ensureMessagesLoaded(next);
    }
    await _conversationStore.saveIndex(_conversations);
    notifyListeners();
  }

  @override
  Future<void> renameConversation(String id, String title) async {
    final Conversation? conv = _find(id);
    if (conv == null) return;
    conv.title = title.trim();
    conv.updatedAt = DateTime.now();
    await _conversationStore.saveIndex(_conversations);
    notifyListeners();
  }

  @override
  Future<void> pinConversation(String id, bool pinned) async {
    final Conversation? conv = _find(id);
    if (conv == null) return;
    conv.pinned = pinned;
    await _conversationStore.saveIndex(_conversations);
    notifyListeners();
  }

  @override
  Future<void> clearAllConversations() async {
    _conversations = <Conversation>[];
    _currentId = null;
    await _conversationStore.clearAll();
    notifyListeners();
  }

  @override
  Future<void> deleteMessage(String messageId) async {
    final Conversation? conv = currentConversation;
    if (conv == null) return;
    conv.messages.removeWhere((ChatMessage m) => m.id == messageId);
    conv.updatedAt = DateTime.now();
    _schedulePersist(conv);
    notifyListeners();
  }

  Conversation? _find(String id) {
    for (final Conversation c in _conversations) {
      if (c.id == id) return c;
    }
    return null;
  }

  String _autoTitle(String text) {
    final String oneLine = text.trim().replaceAll(RegExp(r'\s+'), ' ');
    return oneLine.length <= 24 ? oneLine : '${oneLine.substring(0, 24)}…';
  }

  Future<Conversation> _ensureConversation() async {
    Conversation? conv = currentConversation;
    if (conv != null) return conv;
    conv = Conversation(
      id: _uuid.v4(),
      title: '',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    _conversations.add(conv);
    _currentId = conv.id;
    return conv;
  }

  void _scheduleNotify() {
    if (_notifyTimer?.isActive ?? false) return;
    _notifyTimer = Timer(const Duration(milliseconds: 90), notifyListeners);
  }

  void _schedulePersist(Conversation conv) {
    _persistTimer?.cancel();
    _persistTimer = Timer(const Duration(milliseconds: 400), () {
      _persist(conv);
    });
  }

  Future<void> _persist(Conversation conv) async {
    await _conversationStore.saveMessages(conv.id, conv.messages);
    await _conversationStore.saveIndex(_conversations);
  }

  @override
  Future<void> send(String text) async {
    final String trimmed = text.trim();
    if (trimmed.isEmpty || _generating) return;
    if (!hasApiKey) {
      _error = '先去设置里填 API Key';
      notifyListeners();
      return;
    }

    final Conversation conv = await _ensureConversation();
    await _ensureMessagesLoaded(conv);

    final ChatMessage userMsg = ChatMessage(
      id: _uuid.v4(),
      role: MessageRole.user,
      createdAt: DateTime.now(),
      content: trimmed,
    );
    conv.messages.add(userMsg);
    if (conv.title.trim().isEmpty) conv.title = _autoTitle(trimmed);

    final ChatMessage assistant = ChatMessage(
      id: _uuid.v4(),
      role: MessageRole.assistant,
      createdAt: DateTime.now(),
      status: MessageStatus.streaming,
      model: _settings.effectiveModel,
    );
    conv.messages.add(assistant);
    conv.updatedAt = DateTime.now();

    final List<ChatMessage> history = conv.messages
        .where((ChatMessage m) => m.id != assistant.id)
        .where((ChatMessage m) => m.status != MessageStatus.error)
        .toList();

    _generating = true;
    _stopRequested = false;
    _error = null;
    notifyListeners();
    await _conversationStore.saveIndex(_conversations);

    try {
      final Stream<DeepSeekStreamEvent> stream =
          _clientForCurrentSettings().sendChat(
        ChatRequest(
          messages: history,
          model: _settings.effectiveModel,
          temperature: _settings.temperature,
          systemPrompt: _settings.systemPrompt,
          maxContextMessages: _settings.contextMessages,
        ),
      );

      await for (final DeepSeekStreamEvent event in stream) {
        if (event.error != null) {
          throw event.error!;
        }
        if (event.reasoningDelta != null) {
          assistant.reasoning += event.reasoningDelta!;
        }
        if (event.contentDelta != null) {
          assistant.content += event.contentDelta!;
        }
        if (event.usage != null) {
          _lastUsage = event.usage;
        }
        _scheduleNotify();
      }

      if (assistant.content.trim().isEmpty && assistant.reasoning.trim().isEmpty) {
        assistant.status = MessageStatus.error;
        assistant.errorText = '模型没有返回内容';
      } else if (_stopRequested) {
        assistant.status = MessageStatus.stopped;
      } else {
        assistant.status = MessageStatus.complete;
      }
    } catch (e) {
      if (_stopRequested) {
        assistant.status = MessageStatus.stopped;
      } else {
        assistant.status = MessageStatus.error;
        assistant.errorText = e.toString();
      }
    } finally {
      _generating = false;
      conv.updatedAt = DateTime.now();
      _notifyTimer?.cancel();
      notifyListeners();
      await _persist(conv);
    }
  }

  @override
  Future<void> stop() async {
    if (!_generating) return;
    _stopRequested = true;
    _client?.cancel();
    notifyListeners();
  }

  @override
  Future<void> regenerate() async {
    final Conversation? conv = currentConversation;
    if (conv == null || _generating) return;

    // 去掉最后一条助手回复，用最后一条用户消息重发
    if (conv.messages.isNotEmpty &&
        conv.messages.last.role == MessageRole.assistant) {
      conv.messages.removeLast();
    }
    String? lastUser;
    for (int i = conv.messages.length - 1; i >= 0; i--) {
      if (conv.messages[i].role == MessageRole.user) {
        lastUser = conv.messages[i].content;
        conv.messages.removeAt(i);
        break;
      }
    }
    if (lastUser == null || lastUser.trim().isEmpty) {
      _error = '没有可以重新生成的消息';
      notifyListeners();
      return;
    }
    await send(lastUser);
  }

  @override
  void clearError() {
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _notifyTimer?.cancel();
    _persistTimer?.cancel();
    _client?.dispose();
    super.dispose();
  }
}
