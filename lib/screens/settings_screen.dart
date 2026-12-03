import 'package:flutter/cupertino.dart';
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
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(edit.text), child: const Text('保存')),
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
    await c.refreshModels();
    if (!mounted) return;
    setState(() {
      _checking = false;
      _checkResult = c.balance.isAvailable ? '正常' : '失败';
    });
  }

  Future<void> _editSystemPrompt() async {
    final TextEditingController edit = TextEditingController(text: c.settings.systemPrompt);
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
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(edit.text), child: const Text('保存')),
        ],
      ),
    );
    if (result != null) await _save(c.settings.copyWith(systemPrompt: result));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (BuildContext context, Widget? _) {
        final DSColors d = DSColors.of(context);
        final AppSettings s = c.settings;
        // GlassScaffold 不会给 body 让位，这里自己留出「状态栏 + 工具栏」
        final double systemTop = MediaQuery.paddingOf(context).top;
        final double topSpace = (systemTop > 8 ? systemTop : 28) + 44;

        return GlassScaffold(
          background: ColoredBox(color: d.canvas),
          contentAwareBrightness: false,
          edgeFade: false,
          appBar: GlassAppBar(
            title: Text(
              '设置',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: d.textPrimary),
            ),
            actions: <Widget>[
              GlassIconButton(
                icon: Icon(Icons.close_rounded, size: 20, color: d.textSecondary),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
          body: ListView(
            padding: EdgeInsets.fromLTRB(16, topSpace + 8, 16, 40),
            children: <Widget>[
              _Section(
                colors: d,
                header: '账号与密钥',
                children: <Widget>[
                  _Row(
                    colors: d,
                    icon: Icons.vpn_key_outlined,
                    title: 'API Key',
                    value: c.hasApiKey ? '已配置' : '未配置',
                    valueColor: c.hasApiKey ? DSColors.blue : d.error,
                    onTap: _editApiKey,
                  ),
                  _Row(
                    colors: d,
                    icon: Icons.wifi_tethering,
                    title: '测试连接',
                    value: _checking ? '检测中…' : (_checkResult ?? '点击检测'),
                    trailingWidget: _checking
                        ? SizedBox(
                            width: 15,
                            height: 15,
                            child: CupertinoActivityIndicator(color: d.textTertiary),
                          )
                        : null,
                    onTap: _checking ? null : _testConnection,
                  ),
                  _Row(
                    colors: d,
                    icon: Icons.account_balance_wallet_outlined,
                    title: '账户余额',
                    value: c.balance.isAvailable ? '¥ ${c.balance.toppedUpBalance}' : '未查询',
                    onTap: c.refreshBalance,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _Section(
                colors: d,
                header: '模型与生成',
                children: <Widget>[
                  _Row(
                    colors: d,
                    icon: Icons.memory_rounded,
                    title: '模型',
                    value: c.models
                            .where((DeepSeekModel m) => m.id == s.model)
                            .map((DeepSeekModel m) => m.label)
                            .firstOrNull ??
                        s.model,
                    onTap: () => _pickModel(s),
                  ),
                  _Row(
                    colors: d,
                    icon: Icons.auto_awesome,
                    title: '深度思考',
                    trailingWidget: CupertinoSwitch(
                      value: s.deepThink,
                      activeTrackColor: DSColors.blue,
                      onChanged: (bool v) => _save(s.copyWith(deepThink: v)),
                    ),
                    onTap: () => _save(s.copyWith(deepThink: !s.deepThink)),
                  ),
                  _SliderRow(
                    colors: d,
                    icon: Icons.thermostat_rounded,
                    label: '温度',
                    valueText: s.temperature.toStringAsFixed(1),
                    value: s.temperature,
                    min: 0,
                    max: 2,
                    onChanged: (double v) => _save(s.copyWith(temperature: v)),
                  ),
                  _SliderRow(
                    colors: d,
                    icon: Icons.history_rounded,
                    label: '上下文条数',
                    valueText: '${s.contextMessages}',
                    value: s.contextMessages.toDouble(),
                    min: 4,
                    max: 60,
                    divisions: 14,
                    onChanged: (double v) => _save(s.copyWith(contextMessages: v.round())),
                  ),
                  _Row(
                    colors: d,
                    icon: Icons.tune_rounded,
                    title: '系统提示词',
                    trailingIcon: Icons.chevron_right_rounded,
                    onTap: _editSystemPrompt,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _Section(
                colors: d,
                header: '外观',
                children: <Widget>[
                  for (final AppThemeMode mode in AppThemeMode.values)
                    _Row(
                      colors: d,
                      icon: switch (mode) {
                        AppThemeMode.system => Icons.brightness_auto_rounded,
                        AppThemeMode.light => Icons.light_mode_rounded,
                        AppThemeMode.dark => Icons.dark_mode_rounded,
                      },
                      title: switch (mode) {
                        AppThemeMode.system => '跟随系统',
                        AppThemeMode.light => '浅色',
                        AppThemeMode.dark => '深色',
                      },
                      trailingIcon: s.themeMode == mode ? Icons.check_rounded : null,
                      trailingColor: DSColors.blue,
                      onTap: () => _save(s.copyWith(themeMode: mode)),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              _WallpaperPicker(
                colors: d,
                selected: s.wallpaperIndex,
                onSelect: (int i) => _save(s.copyWith(wallpaperIndex: i)),
              ),
              const SizedBox(height: 20),
              _Section(
                colors: d,
                children: <Widget>[
                  _Row(
                    colors: d,
                    icon: Icons.key_rounded,
                    title: '重新填写 API Key',
                    onTap: () => Navigator.of(context).push(
                      CupertinoPageRoute<void>(
                        builder: (BuildContext _) => OnboardingScreen(controller: c),
                      ),
                    ),
                  ),
                  _Row(
                    colors: d,
                    icon: Icons.delete_forever_rounded,
                    title: '清空全部对话',
                    danger: true,
                    onTap: _confirmClear,
                  ),
                ],
              ),
              const SizedBox(height: 26),
              Center(
                child: Column(
                  children: <Widget>[
                    Text(
                      'DeepSeek Glass v1.3.0',
                      style: TextStyle(fontSize: 11.5, color: d.textTertiary),
                    ),
                    const SizedBox(height: 4),
                    // 诊断信息：装错包或布局异常时，这行数值能直接定位原因
                    Text(
                      '状态栏 ${MediaQuery.paddingOf(context).top.toStringAsFixed(1)}'
                      ' · 底栏 ${MediaQuery.paddingOf(context).bottom.toStringAsFixed(1)}'
                      ' · 屏 ${MediaQuery.sizeOf(context).width.toStringAsFixed(0)}x'
                      '${MediaQuery.sizeOf(context).height.toStringAsFixed(0)}'
                      ' · DPR ${MediaQuery.devicePixelRatioOf(context).toStringAsFixed(2)}',
                      style: TextStyle(fontSize: 10, color: d.textTertiary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickModel(AppSettings s) async {
    await c.refreshModels();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) {
        final DSColors d = DSColors.of(ctx);
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setLocal) {
            final List<DeepSeekModel> list = c.models;
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Container(
                  decoration: BoxDecoration(
                    color: d.surface1,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: d.divider),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                        child: Row(
                          children: <Widget>[
                            Text('选择模型',
                                style: TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.w600, color: d.textPrimary)),
                            const Spacer(),
                            Text('${list.length} 个', style: TextStyle(fontSize: 12, color: d.textTertiary)),
                          ],
                        ),
                      ),
                      Flexible(
                        child: ListView(
                          shrinkWrap: true,
                          children: <Widget>[
                            for (final DeepSeekModel m in list)
                              _Row(
                                colors: d,
                                icon: Icons.memory_rounded,
                                title: m.label,
                                value: m.id,
                                trailingIcon: s.model == m.id ? Icons.check_rounded : null,
                                trailingColor: DSColors.blue,
                                onTap: () {
                                  Navigator.of(ctx).pop();
                                  _save(s.copyWith(model: m.id));
                                },
                              ),
                          ],
                        ),
                      ),
                      Divider(height: 1, color: d.divider),
                      _Row(
                        colors: d,
                        icon: Icons.refresh_rounded,
                        title: '刷新模型列表',
                        onTap: () async {
                          await c.refreshModels();
                          if (ctx.mounted) setLocal(() {});
                        },
                      ),
                      _Row(
                        colors: d,
                        icon: Icons.keyboard_alt_outlined,
                        title: '手动输入模型名',
                        onTap: () {
                          Navigator.of(ctx).pop();
                          _manualModel(s);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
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
          TextButton(onPressed: () => Navigator.of(ctx).pop(edit.text), child: const Text('保存')),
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
        GlassDialogAction(label: '取消', onPressed: () => Navigator.of(context).pop()),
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
}

/// 分组容器：圆角卡片 + 分隔线。
class _Section extends StatelessWidget {
  const _Section({required this.colors, required this.children, this.header});

  final DSColors colors;
  final List<Widget> children;
  final String? header;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (header != null)
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              header!,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
                color: colors.textTertiary,
              ),
            ),
          ),
        Container(
          decoration: BoxDecoration(
            color: colors.surface1,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colors.divider),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: <Widget>[
              for (int i = 0; i < children.length; i++) ...<Widget>[
                if (i > 0)
                  Padding(
                    padding: const EdgeInsets.only(left: 50),
                    child: Divider(height: 1, thickness: 1, color: colors.divider),
                  ),
                children[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// 一行：图标 + 标题 + 右侧值/控件，整行可点，带按压缩放。
class _Row extends StatelessWidget {
  const _Row({
    required this.colors,
    required this.icon,
    required this.title,
    this.value,
    this.valueColor,
    this.trailingWidget,
    this.trailingIcon,
    this.trailingColor,
    this.onTap,
    this.danger = false,
  });

  final DSColors colors;
  final IconData icon;
  final String title;
  final String? value;
  final Color? valueColor;
  final Widget? trailingWidget;
  final IconData? trailingIcon;
  final Color? trailingColor;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final Color fg = danger ? colors.error : colors.textPrimary;
    return Pressable(
      onTap: onTap,
      scale: 0.985,
      opacity: 0.6,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 19, color: danger ? colors.error : colors.textSecondary),
            const SizedBox(width: 14),
            Expanded(
              child: Text(title, style: TextStyle(fontSize: 15, color: fg)),
            ),
            if (value != null)
              Flexible(
                child: Text(
                  value!,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: valueColor ?? colors.textTertiary,
                  ),
                ),
              ),
            if (trailingWidget != null) trailingWidget!,
            if (trailingIcon != null) ...<Widget>[
              const SizedBox(width: 4),
              Icon(trailingIcon, size: 18, color: trailingColor ?? colors.textTertiary),
            ],
          ],
        ),
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.colors,
    required this.icon,
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.divisions,
  });

  final DSColors colors;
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
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 4),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 19, color: colors.textSecondary),
              const SizedBox(width: 14),
              Text(label, style: TextStyle(fontSize: 15, color: colors.textPrimary)),
              const Spacer(),
              Text(valueText, style: TextStyle(fontSize: 13.5, color: colors.textTertiary)),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: DSColors.blue,
              inactiveTrackColor: colors.surface3,
              thumbColor: DSColors.blue,
              overlayColor: DSColors.blue.withValues(alpha: 0.15),
              trackHeight: 3,
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              divisions: divisions,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

class _WallpaperPicker extends StatelessWidget {
  const _WallpaperPicker({
    required this.colors,
    required this.selected,
    required this.onSelect,
  });

  final DSColors colors;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 86,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 2),
        itemCount: kWallpapers.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (BuildContext context, int i) {
          final AppWallpaper wp = kWallpapers[i];
          final bool active = selected % kWallpapers.length == i;
          return Pressable(
            onTap: () => onSelect(i),
            scale: 0.92,
            child: Column(
              children: <Widget>[
                Container(
                  width: 48,
                  height: 58,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: LinearGradient(
                      colors: wp.colors,
                      begin: wp.begin ?? Alignment.topLeft,
                      end: wp.end ?? Alignment.bottomRight,
                    ),
                    border: Border.all(
                      color: active ? DSColors.blue : colors.divider,
                      width: active ? 2 : 1,
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  wp.name,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: active ? colors.textPrimary : colors.textTertiary,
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
