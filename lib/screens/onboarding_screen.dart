import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/deepseek_theme.dart';
import '../state/app_controller.dart';

/// 首次启动：填写自己的 API Key。iOS 观感。
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final TextEditingController _key = TextEditingController();
  bool _obscure = true;
  String? _hint;
  bool _saving = false;

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final String key = _key.text.trim();
    if (key.length < 20 || !key.startsWith('sk-')) {
      setState(() => _hint = 'Key 一般以 sk- 开头，长度至少 20 位');
      return;
    }
    setState(() {
      _saving = true;
      _hint = null;
    });
    await widget.controller.saveSettings(widget.controller.settings, apiKey: key);
    if (!mounted) return;
    setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final DSColors c = DSColors.of(context);
    return CupertinoPageScaffold(
      backgroundColor: c.canvas,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(color: DSColors.blue, shape: BoxShape.circle),
                child: const Icon(Icons.auto_awesome, color: Color(0xFFFFFFFF), size: 27),
              ),
              const SizedBox(height: 22),
              Text(
                'DeepSeek',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                  letterSpacing: -0.4,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '用你自己的 API Key 对话',
                style: TextStyle(fontSize: 15, color: c.textSecondary),
              ),
              const SizedBox(height: 30),
              Text(
                'API KEY',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                  color: c.textTertiary,
                ),
              ),
              const SizedBox(height: 8),
              CupertinoTextField(
                controller: _key,
                obscureText: _obscure,
                autocorrect: false,
                enableSuggestions: false,
                placeholder: 'sk-...',
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                style: TextStyle(fontSize: 15, letterSpacing: 0.3, color: c.textPrimary),
                decoration: BoxDecoration(
                  color: c.surface1,
                  border: Border.all(color: c.divider),
                  borderRadius: BorderRadius.circular(10),
                ),
                suffix: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: CupertinoButton(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(36, 36),
                    onPressed: () => setState(() => _obscure = !_obscure),
                    child: Icon(
                      _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      size: 19,
                      color: c.textTertiary,
                    ),
                  ),
                ),
              ),
              if (_hint != null) ...<Widget>[
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Icon(Icons.info_outline, size: 14, color: c.error),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(_hint!, style: TextStyle(color: c.error, fontSize: 12.5)),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: CupertinoButton.filled(
                  padding: EdgeInsets.zero,
                  color: DSColors.blue,
                  disabledColor: c.surface2,
                  onPressed: _saving ? null : _start,
                  child: Text(
                    _saving ? '保存中…' : '开始使用',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      color: _saving ? c.textTertiary : const Color(0xFFFFFFFF),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: () => widget.controller.saveSettings(
                    widget.controller.settings.copyWith(skipOnboarding: true),
                  ),
                  child: Text(
                    '先不填，进去看看界面',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: c.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              _line(c, Icons.lock_outline, 'Key 只保存在本机系统密钥库'),
              const SizedBox(height: 9),
              _line(c, Icons.cloud_off_outlined, '请求直连 api.deepseek.com，不经第三方'),
              const SizedBox(height: 9),
              _line(c, Icons.open_in_new_rounded, '获取地址：platform.deepseek.com'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _line(DSColors c, IconData icon, String text) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 14, color: c.textTertiary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 12, height: 1.4, color: c.textTertiary),
          ),
        ),
      ],
    );
  }
}
