import 'package:flutter_test/flutter_test.dart';

import 'package:deepseek_glass/core/app_settings.dart';
import 'package:deepseek_glass/models/chat_message.dart';

void main() {
  test('设置可以完整地 JSON 往返', () {
    const AppSettings original = AppSettings(
      model: 'deepseek-reasoner',
      deepThink: true,
      temperature: 0.7,
      contextMessages: 30,
      wallpaperIndex: 3,
      themeMode: AppThemeMode.dark,
    );
    final AppSettings restored = AppSettings.fromJson(original.toJson());
    expect(restored.model, original.model);
    expect(restored.deepThink, isTrue);
    expect(restored.temperature, 0.7);
    expect(restored.contextMessages, 30);
    expect(restored.wallpaperIndex, 3);
    expect(restored.themeMode, AppThemeMode.dark);
  });

  test('深度思考会切到 reasoner', () {
    const AppSettings s = AppSettings(deepThink: true);
    expect(s.effectiveModel, 'deepseek-reasoner');
    expect(s.copyWith(deepThink: false).effectiveModel, 'deepseek-chat');
  });

  test('消息列表 JSON 往返保留思维链', () {
    final List<ChatMessage> list = <ChatMessage>[
      ChatMessage(
        id: '1',
        role: MessageRole.user,
        createdAt: DateTime(2026, 1, 1),
        content: '你好',
      ),
      ChatMessage(
        id: '2',
        role: MessageRole.assistant,
        createdAt: DateTime(2026, 1, 1),
        content: '你好呀',
        reasoning: '先打招呼',
      ),
    ];
    final List<ChatMessage> restored =
        ChatMessage.decodeList(ChatMessage.encodeList(list));
    expect(restored.length, 2);
    expect(restored[1].reasoning, '先打招呼');
    expect(restored[1].role, MessageRole.assistant);
  });
}
