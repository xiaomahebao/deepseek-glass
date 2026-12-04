import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api/deepseek_client.dart';
import '../core/app_settings.dart';
import '../core/deepseek_theme.dart';
import '../state/app_controller.dart';
import 'onboarding_screen.dart';

/// 设置页：iOS 原生 inset-grouped 列表观感。
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.controller, this.embedded = false});

  final AppController controller;

  /// 作为顶层 tab 嵌入时，不需要关闭按钮。
  final bool embedded;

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
    final String? result = await _promptText(
      title: '更换 API Key',
      placeholder: 'sk-...',
      obscure: true,
    );
    if (result != null && result.trim().isNotEmpty) {
      await _save(c.settings, apiKey: result);
    }
    edit.dispose();
  }

  Future<String?> _promptText({
    required String title,
    required String placeholder,
    bool obscure = false,
    String initial = '',
    int maxLines = 1,
  }) async {
    final TextEditingController edit = TextEditingController(text: initial);
    final String? result = await showCupertinoDialog<String>(
      context: context,
      builder: (BuildContext ctx) => CupertinoAlertDialog(
        title: Text(title),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoTextField(
            controller: edit,
            autofocus: true,
            obscureText: obscure,
            maxLines: maxLines,
            placeholder: placeholder,
            padding: const EdgeInsets.all(10),
          ),
        ),
        actions: <Widget>[
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(edit.text),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    edit.dispose();
    return result;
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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (BuildContext context, Widget? _) {
        final DSColors d = DSColors.of(context);
        final AppSettings s = c.settings;

        return CupertinoPageScaffold(
          backgroundColor: d.canvas,
          navigationBar: CupertinoNavigationBar(
            middle: Text(
              '设置',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: d.textPrimary),
            ),
            trailing: widget.embedded
                ? null
                : CupertinoButton(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(44, 44),
                    onPressed: () => Navigator.of(context).maybePop(),
                    child: Icon(Icons.close_rounded, size: 22, color: d.textSecondary),
                  ),
            backgroundColor: d.canvas.withValues(alpha: 0.94),
            border: Border(bottom: BorderSide(color: d.divider, width: 0.5)),
          ),
          child: ListView(
            padding: const EdgeInsets.only(top: 12, bottom: 40),
            children: <Widget>[
              CupertinoListSection.insetGrouped(
                backgroundColor: d.canvas,
                separatorColor: d.divider,
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                header: _header(d, '账号与密钥'),
                decoration: BoxDecoration(
                  color: d.surface1,
                  borderRadius: BorderRadius.circular(10),
                ),
                children: <Widget>[
                  _tile(
                    d,
                    icon: Icons.vpn_key_outlined,
                    title: 'API Key',
                    trailing: _value(d, c.hasApiKey ? '已配置' : '未配置',
                        color: c.hasApiKey ? DSColors.blue : d.error),
                    onTap: _editApiKey,
                  ),
                  _tile(
                    d,
                    icon: Icons.wifi_tethering,
                    title: '测试连接',
                    trailing: _checking
                        ? const CupertinoActivityIndicator(radius: 8)
                        : _value(d, _checkResult ?? '点击检测'),
                    onTap: _checking ? null : _testConnection,
                  ),
                  _tile(
                    d,
                    icon: Icons.account_balance_wallet_outlined,
                    title: '账户余额',
                    trailing: _value(
                        d, c.balance.isAvailable ? '¥ ${c.balance.toppedUpBalance}' : '未查询'),
                    onTap: c.refreshBalance,
                  ),
                ],
              ),
              CupertinoListSection.insetGrouped(
                backgroundColor: d.canvas,
                separatorColor: d.divider,
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                header: _header(d, '模型与生成'),
                decoration: BoxDecoration(
                  color: d.surface1,
                  borderRadius: BorderRadius.circular(10),
                ),
                children: <Widget>[
                  _tile(
                    d,
                    icon: Icons.memory_rounded,
                    title: '模型',
                    trailing: _value(
                      d,
                      c.models
                              .where((DeepSeekModel m) => m.id == s.model)
                              .map((DeepSeekModel m) => m.label)
                              .firstOrNull ??
                          s.model,
                    ),
                    onTap: () => _pickModel(s),
                  ),
                  CupertinoListTile(
                    leading: Icon(Icons.auto_awesome, size: 20, color: d.textSecondary),
                    title: Text('深度思考', style: TextStyle(fontSize: 15, color: d.textPrimary)),
                    trailing: CupertinoSwitch(
                      value: s.deepThink,
                      activeTrackColor: DSColors.blue,
                      onChanged: (bool v) => _save(s.copyWith(deepThink: v)),
                    ),
                  ),
                  _sliderTile(
                    d,
                    icon: Icons.thermostat_rounded,
                    label: '温度',
                    valueText: s.temperature.toStringAsFixed(1),
                    value: s.temperature,
                    min: 0,
                    max: 2,
                    onChanged: (double v) => _save(s.copyWith(temperature: v)),
                  ),
                  _sliderTile(
                    d,
                    icon: Icons.history_rounded,
                    label: '上下文条数',
                    valueText: '${s.contextMessages}',
                    value: s.contextMessages.toDouble(),
                    min: 4,
                    max: 60,
                    divisions: 14,
                    onChanged: (double v) => _save(s.copyWith(contextMessages: v.round())),
                  ),
                  _tile(
                    d,
                    icon: Icons.tune_rounded,
                    title: '系统提示词',
                    trailing: Icon(Icons.chevron_right_rounded, size: 20, color: d.textTertiary),
                    onTap: () async {
                      final String? r = await _promptText(
                        title: '系统提示词',
                        placeholder: '例如：你是一名严谨的技术顾问',
                        initial: s.systemPrompt,
                        maxLines: 4,
                      );
                      if (r != null) await _save(s.copyWith(systemPrompt: r));
                    },
                  ),
                ],
              ),
              CupertinoListSection.insetGrouped(
                backgroundColor: d.canvas,
                separatorColor: d.divider,
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                header: _header(d, '外观'),
                decoration: BoxDecoration(
                  color: d.surface1,
                  borderRadius: BorderRadius.circular(10),
                ),
                children: <Widget>[
                  for (final AppThemeMode mode in AppThemeMode.values)
                    _tile(
                      d,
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
                      trailing: s.themeMode == mode
                          ? const Icon(Icons.check_rounded, size: 20, color: DSColors.blue)
                          : const SizedBox.shrink(),
                      onTap: () => _save(s.copyWith(themeMode: mode)),
                    ),
                ],
              ),
              CupertinoListSection.insetGrouped(
                backgroundColor: d.canvas,
                separatorColor: d.divider,
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: d.surface1,
                  borderRadius: BorderRadius.circular(10),
                ),
                children: <Widget>[
                  _tile(
                    d,
                    icon: Icons.key_rounded,
                    title: '重新填写 API Key',
                    trailing: Icon(Icons.chevron_right_rounded, size: 20, color: d.textTertiary),
                    onTap: () => Navigator.of(context).push(
                      CupertinoPageRoute<void>(
                        builder: (BuildContext _) => OnboardingScreen(controller: c),
                      ),
                    ),
                  ),
                  _tile(
                    d,
                    icon: Icons.delete_forever_rounded,
                    title: '清空全部对话',
                    titleColor: d.error,
                    iconColor: d.error,
                    onTap: _confirmClear,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Center(
                child: Column(
                  children: <Widget>[
                    Text(
                      'DeepSeek Glass v3.0.0',
                      style: TextStyle(fontSize: 11.5, color: d.textTertiary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '状态栏 ${MediaQuery.paddingOf(context).top.toStringAsFixed(1)}'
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

  Widget _header(DSColors d, String text) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 6),
        child: Text(
          text,
          style: TextStyle(fontSize: 12, color: d.textTertiary, letterSpacing: 0.2),
        ),
      );

  Widget _value(DSColors d, String text, {Color? color}) => Text(
        text,
        style: TextStyle(fontSize: 14, color: color ?? d.textTertiary),
      );

  Widget _tile(
    DSColors d, {
    required IconData icon,
    required String title,
    Widget? trailing,
    VoidCallback? onTap,
    Color? titleColor,
    Color? iconColor,
  }) {
    return CupertinoListTile(
      leading: Icon(icon, size: 20, color: iconColor ?? d.textSecondary),
      title: Text(title, style: TextStyle(fontSize: 15, color: titleColor ?? d.textPrimary)),
      trailing: trailing,
      onTap: onTap,
    );
  }

  Widget _sliderTile(
    DSColors d, {
    required IconData icon,
    required String label,
    required String valueText,
    required double value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
    int? divisions,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 6),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 20, color: d.textSecondary),
              const SizedBox(width: 14),
              Text(label, style: TextStyle(fontSize: 15, color: d.textPrimary)),
              const Spacer(),
              Text(valueText, style: TextStyle(fontSize: 14, color: d.textTertiary)),
            ],
          ),
          CupertinoSlider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            activeColor: DSColors.blue,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Future<void> _pickModel(AppSettings s) async {
    await c.refreshModels();
    if (!mounted) return;
    final DSColors d = DSColors.of(context);
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (BuildContext ctx) => Container(
        height: MediaQuery.sizeOf(ctx).height * 0.6,
        decoration: BoxDecoration(
          color: d.surface1,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Row(
                  children: <Widget>[
                    Text('选择模型',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600, color: d.textPrimary)),
                    const Spacer(),
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('完成'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  children: <Widget>[
                    for (final DeepSeekModel m in c.models)
                      CupertinoListTile(
                        leading: Icon(Icons.memory_rounded, size: 20, color: d.textSecondary),
                        title: Text(m.label,
                            style: TextStyle(fontSize: 15, color: d.textPrimary)),
                        subtitle: Text(m.id,
                            style: TextStyle(fontSize: 12, color: d.textTertiary)),
                        trailing: s.model == m.id
                            ? const Icon(Icons.check_rounded, size: 20, color: DSColors.blue)
                            : null,
                        onTap: () {
                          Navigator.of(ctx).pop();
                          _save(s.copyWith(model: m.id));
                        },
                      ),
                    CupertinoListTile(
                      leading: Icon(Icons.refresh_rounded, size: 20, color: d.textSecondary),
                      title: Text('刷新模型列表',
                          style: TextStyle(fontSize: 15, color: DSColors.blue)),
                      onTap: () async {
                        await c.refreshModels();
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        if (mounted) setState(() {});
                      },
                    ),
                    CupertinoListTile(
                      leading: Icon(Icons.keyboard_alt_outlined, size: 20, color: d.textSecondary),
                      title: Text('手动输入模型名',
                          style: TextStyle(fontSize: 15, color: d.textPrimary)),
                      onTap: () async {
                        Navigator.of(ctx).pop();
                        final String? r = await _promptText(
                          title: '手动输入模型名',
                          placeholder: '例如 deepseek-chat',
                          initial: s.model,
                        );
                        if (r != null && r.trim().isNotEmpty) {
                          await _save(s.copyWith(model: r.trim()));
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmClear() async {
    HapticFeedback.mediumImpact();
    final bool? ok = await showCupertinoDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => CupertinoAlertDialog(
        title: const Text('清空全部对话？'),
        content: const Text('所有历史记录会从这台设备上删除，无法恢复。'),
        actions: <Widget>[
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('清空'),
          ),
        ],
      ),
    );
    if (ok == true) await c.clearAllConversations();
  }
}
