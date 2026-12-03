import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../core/theme.dart';
import '../state/app_controller.dart';

/// 首次启动：填写自己的 API Key。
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
    await widget.controller.saveSettings(
      widget.controller.settings,
      apiKey: key,
    );
    if (!mounted) return;
    setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final AppWallpaper wp = kWallpapers[0];
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: wp.colors,
          begin: wp.begin ?? Alignment.topLeft,
          end: wp.end ?? Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Container(
                  width: 68,
                  height: 68,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: <Color>[
                        kAccentColor.withValues(alpha: 0.95),
                        kAccentColor.withValues(alpha: 0.55),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: kAccentColor.withValues(alpha: 0.4),
                        blurRadius: 30,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.auto_awesome, color: Colors.white, size: 32),
                ),
                const SizedBox(height: 22),
                const Text(
                  'DeepSeek',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '用你自己的 API Key 对话',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withValues(alpha: 0.65),
                  ),
                ),
                const SizedBox(height: 30),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'API Key',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.white70,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _key,
                        obscureText: _obscure,
                        autocorrect: false,
                        enableSuggestions: false,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          letterSpacing: 0.4,
                        ),
                        decoration: InputDecoration(
                          hintText: 'sk-...',
                          hintStyle: TextStyle(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 19,
                              color: Colors.white.withValues(alpha: 0.55),
                            ),
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_hint != null) ...<Widget>[
                  const SizedBox(height: 10),
                  Text(
                    _hint!,
                    style: const TextStyle(color: Color(0xFFFFB4AB), fontSize: 12.5),
                  ),
                ],
                const SizedBox(height: 18),
                GlassButton.custom(
                  width: MediaQuery.sizeOf(context).width - 52,
                  height: 50,
                  style: GlassButtonStyle.prominent,
                  tintColor: kAccentColor,
                  onTap: () { _start(); },
                  enabled: !_saving,
                  child: Center(
                    child: Text(
                      _saving ? '保存中…' : '开始使用',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                _PrivacyLine(
                  icon: Icons.phonelink_lock_rounded,
                  text: 'Key 只保存在本机系统密钥库（Keystore / Keychain）',
                ),
                const SizedBox(height: 8),
                _PrivacyLine(
                  icon: Icons.cloud_off_rounded,
                  text: '请求直连 api.deepseek.com，不经过任何第三方',
                ),
                const SizedBox(height: 8),
                _PrivacyLine(
                  icon: Icons.open_in_new_rounded,
                  text: 'Key 获取地址：platform.deepseek.com',
                ),
                const SizedBox(height: 26),
                Text(
                  'DeepSeek Glass 1.0.0',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurface.withValues(alpha: 0.0),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PrivacyLine extends StatelessWidget {
  const _PrivacyLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 14, color: Colors.white.withValues(alpha: 0.45)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 11.5,
              height: 1.4,
              color: Colors.white.withValues(alpha: 0.45),
            ),
          ),
        ),
      ],
    );
  }
}
