# NAMI FM 1.1.0 · iOS 验证报告

[构建与测试](https://github.com/reikaa0721/PROJECT-UNKNOWN/actions/runs/51931686137) · [发布任务](https://github.com/reikaa0721/PROJECT-UNKNOWN/actions/runs/51936564856) · [下载](https://github.com/reikaa0721/PROJECT-UNKNOWN/releases/tag/v1.1.0) · [签名说明](../ios/README.md)

## 闪退排查

旧 1.0 包的 Payload/NamiFM.app 结构、可执行权限、arm64 Mach-O、iOS 16.0 最低版本和离线资源存在。其启动入口由 Linux LLVM 和手工声明的动态链接接口生成，未使用 Apple SDK 编译原生层。旧包未含签名、签名授权项及描述文件，原有 Linux WebKit 测试没有覆盖 UIKit 和 dyld。缺少安装后设备上的崩溃记录，无法判定故障发生在重签、装载还是启动阶段。

1.1.0 使用 Swift 场景生命周期、资源检查、WebKit 进程恢复、原生重试提示和 Xcode 编译图标。移除了手写链接接口。Apple Silicon 队列未取得执行器，成功运行使用 GitHub 标准 macOS 26 Intel 执行器。构建提交 e9f9917，设备与模拟器分别编译。真机包来自 Release-iphoneos，iPhoneOS 26.5 SDK、ARM64、iOS 16+，包 ID 为 io.github.reikaa0721.namifm。使用系统框架与系统 Swift 运行库。交付包不带签名、签名授权项或描述文件。

SHA-256 为 `d9f23db8ffb11d6479bc310d466425cbed7664e443953ffc43c61581a41c88e2`，已比对发布资产和 Actions 归档。

## 实测结果

| Apple 模拟器 | 视口 pt | 应用进程 RSS 单次采样 | 检查 |
|---|---|---|---|
| iPhone 17 Pro | 402 × 874 | 88196 KiB | 启动和页面测试通过 |
| iPhone 17 Pro Max | 440 × 956 | 88420 KiB | 启动、页面、XCTest 和 XCUITest 通过 |

- 两台均以 simctl 安装和启动。应用内测试确认播放时钟推进、换台、进度输入、列表和混音面板、音量输入、恢复默认与本地音频解码。录屏和截图来自这两个阶段。
- XCTest 检查包内文件。XCUITest 实际执行播放点击、拖动、Home 键、前台恢复、终止及再次启动，两个测试均零失败。此前辅助功能树查询超时，UI 测试专用启动参数改用 UIKit 标签反馈真实页面播放状态。此路径不验证 VoiceOver，触摸拖动不验证实际音色。真机包不含该测试桥。
- 录屏抽帧中两种尺寸的插画、中文标题、波形和底部控件可见。Pro 冷启动早期有蓝色背景及资源逐步加载现象。两段视频是页面冒烟测试原始录屏，未包含之后独立执行的 XCUITest。该轮报告未附 NamiFM 崩溃文件。
- 云端 Intel 模拟器运行较慢，两次页面测试墙钟时间分别为 131 和 252 秒，包括 simctl 操作、录屏和结果等待。RSS 未计入独立 WebContent 进程。这些数值不代表实体 iPhone 冷启动、帧率或峰值内存。

仍需实体 iPhone 重签安装、进程冷启动、音频输出、锁屏与旧版系统兼容性验证。无法保证原设备上的特定闪退已消失。
