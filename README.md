# DeepSeek Glass

绑定**你自己的 DeepSeek API Key** 的安卓客户端，界面按 iOS 26/27 的 Liquid Glass（液态玻璃）设计语言实现，基于 [`liquid_glass_widgets`](https://github.com/sdegenaar/liquid_glass_widgets) 的 GPU 着色器。

## 功能

- 流式对话：逐字输出、可随时停止、可重新生成
- 模型切换：`deepseek-chat`（V3）/ `deepseek-reasoner`（R1）
- 深度思考：R1 的思维链单独展示，生成中展开、结束后折叠
- 多会话：新建 / 重命名 / 置顶 / 删除，本地持久化
- Markdown 渲染、代码块高亮、一键复制
- 设置：温度、上下文条数、系统提示词、6 套渐变壁纸、明暗主题、余额查询
- 密钥安全：API Key 只写入 Android Keystore（`flutter_secure_storage`），不落普通配置文件、不进日志

## 界面实现原则

按苹果的设计规范，**玻璃只铺在导航与控制层**（顶栏、按钮、输入条、弹层），消息卡片保持不透明——既符合 iOS 26 的分层逻辑，也避免滚动时 GPU 掉帧。

## 构建 APK

本机（aarch64）无法编译 Flutter 的 release 产物，因为官方 `gen_snapshot` 只提供 x86_64 版本。用云端 x64 机器构建：

1. 把整个目录推到 GitHub 仓库；
2. Actions 会自动跑 `.github/workflows/build-apk.yml`；
3. 在 Actions 运行记录里下载 `deepseek-glass-apk` 产物，安装到手机。

也可以在本机/电脑执行同样的命令：

```bash
flutter create --platforms=android --org com.yg --project-name deepseek_glass .
flutter pub get
flutter build apk --release --target-platform android-arm64
```

产物在 `build/app/outputs/flutter-apk/app-release.apk`。

## 首次使用

1. 打开 App，粘贴自己的 API Key（`sk-` 开头，在 platform.deepseek.com 获取）；
2. 直接开始对话；设置页可以换模型、调温度、换壁纸。

## 目录结构

```
lib/
  main.dart                  入口：预热玻璃着色器、包 LiquidGlassWidgets
  app.dart                   MaterialApp、主题、引导页/聊天页切换
  api/
    deepseek_client.dart     接口契约、错误码映射
    deepseek_client_impl.dart SSE 流式实现（dio）
  core/
    app_settings.dart        设置模型
    theme.dart               壁纸渐变与配色
  data/
    settings_store.dart      设置 + 加密 Key
    conversation_store.dart  会话与消息持久化
  models/                    消息、会话
  state/                     全局状态（ChangeNotifier）
  screens/                   聊天页、设置页、引导页
  widgets/                   气泡、输入条、思维链面板、会话抽屉
```

## 说明

- 只在需要时联网，不发任何遥测；
- 对话内容只存在本机 `应用文档目录/deepseek_glass/`；
- 卸载 App 会一并删除本地会话。
