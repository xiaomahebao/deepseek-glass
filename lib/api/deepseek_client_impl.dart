import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../models/chat_message.dart';
import 'deepseek_client.dart';

/// 基于 dio 的 DeepSeek 客户端。
///
/// - `POST /chat/completions`，`stream: true`，逐行解析 SSE；
/// - 同时处理 `content` 与 `reasoning_content`（R1 思维链）；
/// - 支持取消（用户点「停止」）；
/// - 所有失败都转成 [DeepSeekException]，带可操作的中文提示。
class DeepSeekClientImpl implements DeepSeekClient {
  DeepSeekClientImpl({
    required String apiKey,
    String baseUrl = kDefaultBaseUrl,
  }) : _dio = Dio(
          BaseOptions(
            baseUrl: _normalizeBase(baseUrl),
            connectTimeout: const Duration(seconds: 20),
            receiveTimeout: const Duration(minutes: 10),
            headers: <String, String>{
              'Authorization': 'Bearer ${apiKey.trim()}',
              'Content-Type': 'application/json',
            },
          ),
        );

  final Dio _dio;
  CancelToken? _active;

  static String _normalizeBase(String url) {
    String u = url.trim();
    if (u.isEmpty) u = kDefaultBaseUrl;
    while (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    return u;
  }

  @override
  Stream<DeepSeekStreamEvent> sendChat(ChatRequest request) async* {
    // 上一次没结束的请求直接作废，避免两个流同时往一个气泡里写字
    _active?.cancel('superseded');
    final CancelToken token = _active = CancelToken();

    final List<Map<String, String>> payloadMessages = <Map<String, String>>[];
    if (request.systemPrompt.trim().isNotEmpty) {
      payloadMessages.add(<String, String>{
        'role': 'system',
        'content': request.systemPrompt.trim(),
      });
    }

    final List<ChatMessage> usable = request.messages
        .where((ChatMessage m) =>
            m.role != MessageRole.system && m.content.trim().isNotEmpty)
        .toList();
    final int max = request.maxContextMessages <= 0 ? 20 : request.maxContextMessages;
    final List<ChatMessage> window = usable.length <= max
        ? usable
        : usable.sublist(usable.length - max);
    payloadMessages.addAll(window.map((ChatMessage m) => m.toApiJson()));

    try {
      final Response<ResponseBody> resp = await _dio.post<ResponseBody>(
        '/chat/completions',
        data: <String, dynamic>{
          'model': request.model,
          'messages': payloadMessages,
          'stream': true,
          'temperature': request.temperature,
        },
        options: Options(
          responseType: ResponseType.stream,
          headers: <String, String>{'Accept': 'text/event-stream'},
          validateStatus: (int? _) => true,
        ),
        cancelToken: token,
      );

      final int status = resp.statusCode ?? 500;
      if (status != 200) {
        throw DeepSeekException.fromStatusCode(status);
      }

      final ResponseBody? body = resp.data;
      if (body == null) {
        throw const DeepSeekException('服务器没有返回内容');
      }

      final StringBuffer buffer = StringBuffer();
      final Stream<String> lines =
          utf8.decoder.bind(body.stream).transform(const LineSplitter());
      await for (final String chunk in lines) {
        buffer.clear();
        final String line = chunk.trim();
        if (line.isEmpty) continue;
        if (!line.startsWith('data:')) continue;

        final String payload = line.substring(5).trim();
        if (payload.isEmpty) continue;
        if (payload == '[DONE]') break;

        Map<String, dynamic> json;
        try {
          final Object? decoded = jsonDecode(payload);
          if (decoded is! Map<String, dynamic>) continue;
          json = decoded;
        } catch (_) {
          continue;
        }

        final Object? streamError = json['error'];
        if (streamError is Map) {
          yield DeepSeekStreamEvent(
            error: DeepSeekException(
              streamError['message']?.toString() ?? '生成过程中出错',
            ),
          );
          break;
        }

        String? contentDelta;
        String? reasoningDelta;
        final Object? choices = json['choices'];
        if (choices is List && choices.isNotEmpty) {
          final Object? first = choices.first;
          if (first is Map) {
            final Object? delta = first['delta'];
            if (delta is Map) {
              final Object? c = delta['content'];
              final Object? r = delta['reasoning_content'] ?? delta['reasoning'];
              if (c is String && c.isNotEmpty) contentDelta = c;
              if (r is String && r.isNotEmpty) reasoningDelta = r;
            }
          }
        }

        DeepSeekUsage? usage;
        final Object? rawUsage = json['usage'];
        if (rawUsage is Map) {
          usage = DeepSeekUsage(
            promptTokens: (rawUsage['prompt_tokens'] as num?)?.toInt() ?? 0,
            completionTokens:
                (rawUsage['completion_tokens'] as num?)?.toInt() ?? 0,
            totalTokens: (rawUsage['total_tokens'] as num?)?.toInt() ?? 0,
          );
        }

        if (contentDelta != null || reasoningDelta != null || usage != null) {
          yield DeepSeekStreamEvent(
            contentDelta: contentDelta,
            reasoningDelta: reasoningDelta,
            usage: usage,
          );
        }
      }
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) return;
      final int? status = e.response?.statusCode;
      if (status != null) {
        throw DeepSeekException.fromStatusCode(status);
      }
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout) {
        throw const DeepSeekException('连接超时，检查网络后再试');
      }
      throw DeepSeekException('网络错误：${e.message ?? '未知原因'}');
    } finally {
      if (identical(_active, token)) _active = null;
    }
  }

  @override
  Future<List<DeepSeekModel>> listModels() async {
    try {
      final Response<Map<String, dynamic>> resp =
          await _dio.get<Map<String, dynamic>>(
        '/models',
        options: Options(validateStatus: (int? code) => code != null && code < 500),
      );
      final Object? data = resp.data?['data'];
      if (data is List && data.isNotEmpty) {
        final List<DeepSeekModel> models = <DeepSeekModel>[];
        for (final Object? item in data) {
          if (item is! Map) continue;
          final String id = item['id']?.toString() ?? '';
          if (id.isEmpty) continue;
          models.add(DeepSeekModel(id, _prettyLabel(id),
              supportsReasoning: id.contains('reason')));
        }
        if (models.isNotEmpty) return models;
      }
    } catch (_) {
      // 忽略，回落到默认
    }
    return kSupportedModels;
  }

  /// `deepseek-chat` → `DeepSeek V3`，其余模型原样美化。
  static String _prettyLabel(String id) {
    switch (id) {
      case 'deepseek-chat':
        return 'DeepSeek V3';
      case 'deepseek-reasoner':
        return 'DeepSeek R1';
    }
    final List<String> parts = id.split('-');
    final String head = parts.first.isEmpty
        ? id
        : parts.first[0].toUpperCase() + parts.first.substring(1);
    if (parts.length == 1) return head;
    final String tail = parts
        .sublist(1)
        .map((String p) => p.isEmpty ? p : p[0].toUpperCase() + p.substring(1))
        .join(' ');
    return '$head $tail';
  }

  @override
  Future<DeepSeekBalance> fetchBalance() async {
    try {
      final Response<Map<String, dynamic>> resp =
          await _dio.get<Map<String, dynamic>>(
        '/user/balance',
        options: Options(validateStatus: (int? code) => code != null && code < 500),
      );
      final Map<String, dynamic> data = resp.data ?? <String, dynamic>{};
      String granted = '—';
      String topped = '—';
      final Object? infos = data['balance_infos'];
      if (infos is List && infos.isNotEmpty && infos.first is Map) {
        final Map<dynamic, dynamic> first = infos.first as Map<dynamic, dynamic>;
        granted = first['granted_balance']?.toString() ?? '—';
        topped = first['topped_up_balance']?.toString() ?? '—';
      }
      return DeepSeekBalance(
        isAvailable: data['is_available'] == true,
        grantedBalance: granted,
        toppedUpBalance: topped,
      );
    } catch (_) {
      return const DeepSeekBalance(isAvailable: false);
    }
  }

  @override
  void cancel() {
    _active?.cancel('user_stopped');
    _active = null;
  }

  @override
  void dispose() {
    cancel();
    _dio.close(force: true);
  }
}
