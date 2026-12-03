import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../api/deepseek_client.dart';
import '../core/app_settings.dart';
import '../core/deepseek_theme.dart';
import '../core/theme.dart';
import '../state/app_controller.dart';
import '../widgets/pressable.dart';
import 'onboarding_screen.dart';

/// 设置页。
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _checking = false;
  String? _checkResult;

  AppController get c => widget.controller;

  Future<void> _save(AppSettings next, {String? apiKey}) async {
    await c.saveSettings(next, apiKey: apiKey);
    if (mounted) setState(() {});
  }

  Future<void> _editApiKey() async {
    final TextEditingController edit = TextEditingController();
    final String? result = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('更换 API Key'),
        content: TextField(
          controller: edit,
          autofocus: true,
          obscureText: true,
          decoration: const InputDecoration(
            hintText: 'sk-...',
            helperText: '只保存在本机系统密钥库',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(edit.text),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    if (result != null && result.trim().isNotEmpty) {
      await _save(c.settings, apiKey: result);
    }
  }

  Future<void> _testConnection() async {
    setState(() {
      _checking = true;
      _checkResult = null;
    });
    await c.refreshBalance();
    if (!mounted) return;
    setState(() {
      _checking = false;
      _checkResult = c.balance.isAvailable
          ? '连接正常 · 余额 ${c.balance.toppedUpBalance}'
          : '连接失败，检查 Key 或网络';
    });
  }

  Future<void> _editSystemPrompt() async {
    final TextEditingController edit =
        TextEditingController(text: c.settings.systemPrompt);
    final String? result = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('系统提示词'),
        content: TextField(
          controller: edit,
          autofocus: true,
          maxLines: 5,
          minLines: 3,
          decoration: const InputDecoration(hintText: '例如：你是一名严谨的技术顾问'),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(edit.text),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    if (result != null) {
      await _save(c.settings.copyWith(systemPrompt: result));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (BuildContext context, Widget? _) {
        final AppSettings s = c.settings;
        // appBar 的真实高度 = 工具栏 44 + 状态栏高度；系统不上报时兜底 28
        final double realTop = MediaQuery.paddingOf(context).top;
        final double fallbackTop = realTop > 8 ? 0 : 28;
        final double barTotalHeight = 44 + (realTop > 8 ? realTop : 28);
        return GlassScaffold(
          appBarHeight: barTotalHeight,
          background: _wallpaper(s),
          contentAwareBrightness: true,
          appBar: Padding(
            padding: EdgeInsets.only(top: fallbackTop),
            child: GlassAppBar(
            title: const Text(
              '设置',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
            actions: <Widget>[
              GlassIconButton(
                icon: const Icon(Icons.close_rounded, size: 20),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
          ),
          body: Material(
            type: MaterialType.transparency,
            child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
            children: <Widget>[
              GlassGroupedSection(
                surfaceStyle: GlassSurfaceStyle.solid,
                header: const Text('账号与密钥'),
                children: <Widget>[
                  GlassListTile(
                    leading: const Icon(Icons.vpn_key_outlined, size: 19),
                    title: const Text('API Key'),
                    trailing: Text(
                      c.hasApiKey ? '已配置' : '未配置',
                      style: TextStyle(
                        fontSize: 13,
                        color: c.hasApiKey
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.error,
                      ),
                    ),
                    onTap: _editApiKey,
                  ),
                  GlassListTile(
                    leading: const Icon(Icons.wifi_tethering, size: 19),
                    title: const Text('测试连接'),
                    trailing: _checking
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            _checkResult ?? '点击检测',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                    onTap: _checking ? null : _testConnection,
                  ),
                  GlassListTile(
                    leading: const Icon(Icons.account_balance_wallet_outlined, size: 19),
                    title: const Text('账户余额'),
                    trailing: Text(
                      c.balance.isAvailable
                          ? '¥ ${c.balance.toppedUpBalance}'
                          : '未查询',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              GlassGroupedSection(
                surfaceStyle: GlassSurfaceStyle.solid,
                header: const Text('模型与生成'),
                children: <Widget>[
                  GlassListTile(
                    leading: const Icon(Icons.memory_rounded, size: 19),
                    title: const Text('模型'),
                    trailing: Text(
                      c.models
                              .where((DeepSeekModel m) => m.id == s.model)
                              .map((DeepSeekModel m) => m.label)
                              .firstOrNull ??
                          s.model,
                      style: const TextStyle(fontSize: 13),
                    ),
                    onTap: () => _pickModel(s),
                  ),
                  GlassListTile(
                    leading: const Icon(Icons.auto_awesome, size: 19),
                    title: const Text('深度思考'),
                    trailing: GlassSwitch(
                      value: s.deepThink,
                      onChanged: (bool v) =>
                          _save(s.copyWith(deepThink: v)),
                    ),
                  ),
                  _SliderTile(
                    icon: Icons.thermostat_rounded,
                    label: '温度',
                    valueText: s.temperature.toStringAsFixed(1),
                    value: s.temperature,
                    min: 0,
                    max: 2,
                    onChanged: (double v) => _save(s.copyWith(temperature: v)),
                  ),
                  _SliderTile(
                    icon: Icons.history_rounded,
                    label: '上下文条数',
                    valueText: '${s.contextMessages}',
                    value: s.contextMessages.toDouble(),
                    min: 4,
                    max: 60,
                    divisions: 14,
                    onChanged: (double v) =>
                        _save(s.copyWith(contextMessages: v.round())),
                  ),
                  GlassListTile(
                    leading: const Icon(Icons.tune_rounded, size: 19),
                    title: const Text('系统提示词'),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.35),
                    ),
                    onTap: _editSystemPrompt,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              GlassGroupedSection(
                surfaceStyle: GlassSurfaceStyle.solid,
                header: const Text('外观'),
                children: <Widget>[
                  for (final AppThemeMode mode in AppThemeMode.values)
                    GlassListTile(
                      leading: Icon(
                        switch (mode) {
                          AppThemeMode.system => Icons.brightness_auto_rounded,
                          AppThemeMode.light => Icons.light_mode_rounded,
                          AppThemeMode.dark => Icons.dark_mode_rounded,
                        },
                        size: 19,
                      ),
                      title: Text(switch (mode) {
                        AppThemeMode.system => '跟随系统',
                        AppThemeMode.light => '浅色',
                        AppThemeMode.dark => '深色',
                      }),
                      trailing: s.themeMode == mode
                          ? Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: Theme.of(context).colorScheme.primary,
                            )
                          : null,
                      onTap: () => _save(s.copyWith(themeMode: mode)),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              _WallpaperPicker(
                selected: s.wallpaperIndex,
                onSelect: (int i) => _save(s.copyWith(wallpaperIndex: i)),
              ),
              const SizedBox(height: 18),
              GlassGroupedSection(
                surfaceStyle: GlassSurfaceStyle.solid,
                children: <Widget>[
                  GlassListTile(
                    leading: const Icon(Icons.key_rounded, size: 19),
                    title: const Text('重新填写 API Key'),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (BuildContext _) =>
                            OnboardingScreen(controller: c),
                      ),
                    ),
                  ),
                  GlassListTile(
                    leading: Icon(
                      Icons.delete_forever_rounded,
                      size: 19,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    title: Text(
                      '清空全部对话',
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                    onTap: _confirmClear,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Center(
                child: Text(
                  'DeepSeek Glass v1.1.2 · build 5',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.3),
                  ),
                ),
              ),
            ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickModel(AppSettings s) async {
    // 打开前先按当前 Key 刷新一次，拉不到的模型不会出现在列表里
    await c.refreshModels();
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => StatefulBuilder(
        builder: (BuildContext ctx, StateSetter setLocal) {
          final List<DeepSeekModel> list = c.models;
          return SimpleDialog(
            title: const Text('选择模型'),
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  '按当前 API Key 拉取，共 ${list.length} 个',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
              const SizedBox(height: 6),
              for (final DeepSeekModel m in list)
                SimpleDialogOption(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _save(s.copyWith(model: m.id));
                  },
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(m.label, style: const TextStyle(fontSize: 15)),
                            Text(
                              m.id,
                              style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                      if (s.model == m.id)
                        Icon(
                          Icons.check_rounded,
                          size: 18,
                          color: Theme.of(ctx).colorScheme.primary,
                        ),
                    ],
                  ),
                ),
              const Divider(height: 12),
              SimpleDialogOption(
                onPressed: () async {
                  await c.refreshModels();
                  if (ctx.mounted) setLocal(() {});
                },
                child: const Row(
                  children: <Widget>[
                    Icon(Icons.refresh_rounded, size: 18),
                    SizedBox(width: 8),
                    Text('刷新模型列表', style: TextStyle(fontSize: 14)),
                  ],
                ),
              ),
              SimpleDialogOption(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  _manualModel(s);
                },
                child: const Row(
                  children: <Widget>[
                    Icon(Icons.keyboard_alt_outlined, size: 18),
                    SizedBox(width: 8),
                    Text('手动输入模型名', style: TextStyle(fontSize: 14)),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _manualModel(AppSettings s) async {
    final TextEditingController edit = TextEditingController(text: s.model);
    final String? result = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('手动输入模型名'),
        content: TextField(
          controller: edit,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: '例如 deepseek-chat',
            helperText: '用于第三方兼容接口的自定义模型名',
          ),
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('取消')),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(edit.text),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    if (result != null && result.trim().isNotEmpty) {
      await _save(s.copyWith(model: result.trim()));
    }
  }

  Future<void> _confirmClear() async {
    await GlassDialog.show<void>(
      context: context,
      title: '清空全部对话？',
      message: '所有历史记录会从这台设备上删除，无法恢复。',
      actions: <GlassDialogAction>[
        GlassDialogAction(
          label: '取消',
          onPressed: () => Navigator.of(context).pop(),
        ),
        GlassDialogAction(
          label: '清空',
          isDestructive: true,
          onPressed: () {
            Navigator.of(context).pop();
            c.clearAllConversations();
          },
        ),
      ],
    );
  }

  Widget _wallpaper(AppSettings s) {
    if (s.wallpaperIndex <= 0) {
      return ColoredBox(color: DSColors.of(context).canvas);
    }
    final AppWallpaper wp = kWallpapers[s.wallpaperIndex % kWallpapers.length];
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: wp.colors,
          begin: wp.begin ?? Alignment.topLeft,
          end: wp.end ?? Alignment.bottomRight,
        ),
      ),
    );
  }
}

class _SliderTile extends StatelessWidget {
  const _SliderTile({
    required this.icon,
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.divisions,
  });

  final IconData icon;
  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 10, 2),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 19),
              const SizedBox(width: 14),
              Text(label, style: const TextStyle(fontSize: 15)),
              const Spacer(),
              Text(
                valueText,
                style: TextStyle(
                  fontSize: 13,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.55),
                ),
              ),
            ],
          ),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _WallpaperPicker extends StatelessWidget {
  const _WallpaperPicker({required this.selected, required this.onSelect});

  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 84,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        itemCount: kWallpapers.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (BuildContext context, int i) {
          final AppWallpaper wp = kWallpapers[i];
          final bool active = selected % kWallpapers.length == i;
          return Pressable(
            onTap: () => onSelect(i),
            child: Column(
              children: <Widget>[
                Container(
                  width: 46,
                  height: 58,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: LinearGradient(
                      colors: wp.colors,
                      begin: wp.begin ?? Alignment.topLeft,
                      end: wp.end ?? Alignment.bottomRight,
                    ),
                    border: Border.all(
                      color: active
                          ? Theme.of(context).colorScheme.primary
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  wp.name,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: active ? 0.85 : 0.4),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
