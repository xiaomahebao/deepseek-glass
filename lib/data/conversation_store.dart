import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/chat_message.dart';
import '../models/conversation.dart';

/// 会话持久化。
///
/// 结构：
/// ```
/// <appDocs>/deepseek_glass/
///   conversations.json      会话元信息（列表页只读这个）
///   messages/<id>.json      单个会话的消息
/// ```
/// 列表页只读索引，点进某个会话才加载它的消息，避免历史很长时卡顿。
class ConversationStore {
  ConversationStore({Directory? root}) : _rootOverride = root;

  final Directory? _rootOverride;
  Directory? _root;

  Future<Directory> _baseDir() async {
    if (_root != null) return _root!;
    final Directory docs = await getApplicationDocumentsDirectory();
    final Directory dir = Directory('${docs.path}/deepseek_glass');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _root = _rootOverride ?? dir;
    return _root!;
  }

  Future<File> _indexFile() async =>
      File('${(await _baseDir()).path}/conversations.json');

  Future<File> _messagesFile(String id) async {
    final Directory dir = Directory('${(await _baseDir()).path}/messages');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return File('${dir.path}/$id.json');
  }

  /// 读会话索引（不含消息）。
  Future<List<Conversation>> loadIndex() async {
    try {
      final File f = await _indexFile();
      if (!await f.exists()) return <Conversation>[];
      final Object? decoded = jsonDecode(await f.readAsString());
      if (decoded is! List) return <Conversation>[];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(Conversation.fromMetaJson)
          .toList();
    } catch (_) {
      return <Conversation>[];
    }
  }

  Future<void> saveIndex(List<Conversation> conversations) async {
    final File f = await _indexFile();
    await f.writeAsString(jsonEncode(
      conversations.map((Conversation c) => c.toMetaJson()).toList(),
    ));
  }

  /// 读某个会话的全部消息。
  Future<List<ChatMessage>> loadMessages(String id) async {
    try {
      final File f = await _messagesFile(id);
      if (!await f.exists()) return <ChatMessage>[];
      return ChatMessage.decodeList(await f.readAsString());
    } catch (_) {
      return <ChatMessage>[];
    }
  }

  Future<void> saveMessages(String id, List<ChatMessage> messages) async {
    final File f = await _messagesFile(id);
    await f.writeAsString(ChatMessage.encodeList(messages));
  }

  Future<void> deleteMessages(String id) async {
    try {
      final File f = await _messagesFile(id);
      if (await f.exists()) await f.delete();
    } catch (_) {
      // 文件不存在或已删，忽略
    }
  }

  Future<void> clearAll() async {
    try {
      final Directory base = await _baseDir();
      if (await base.exists()) await base.delete(recursive: true);
      _root = null;
    } catch (_) {
      // ignore
    }
  }
}
