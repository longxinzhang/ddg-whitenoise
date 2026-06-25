# WhiteNoise

个人 iOS 白噪音播放器，按 `WhiteNoise_PRD.md` 实现：

- iOS 17+ SwiftUI App
- App 显示名称：枪仔陪睡
- `AVAudioPlayer` 播放 `whitenoise.mp3`
- `numberOfLoops = -1` 无限循环
- `.playback` Audio Session，支持静音拨片下继续播放和后台音频
- `MPNowPlayingInfoCenter` + `MPRemoteCommandCenter` 支持锁屏、控制中心、耳机播放/暂停
- WidgetKit small/medium 桌面组件
- 支持 4x4 large Widget，Widget 内图标做了更小的视觉尺寸
- Widget 背景使用 `forest.mp4` 抽帧生成的 `widget-background.jpg`
- App 底部循环播放 `forest.mp4`，带模糊和暗色遮罩
- 支持 30 分钟、1 小时、2 小时、5 小时定时关闭，默认 1 小时
- 锁屏播放框 artwork 使用 `forest.mp4` 抽帧生成的 `forest-artwork.jpg`
- Widget 按钮使用 `AudioPlaybackIntent` 切换播放状态
- 无网络请求、无账号、无设置页、无埋点

## 打开方式

用 Xcode 打开：

```sh
open WhiteNoise.xcodeproj
```

## 需要在 Xcode 里检查

当前工程使用这些默认标识：

- App Bundle ID: `com.zhanglongxin.whitenoise`
- Widget Bundle ID: `com.zhanglongxin.whitenoise.widget`
- App Group: `group.com.zhanglongxin.whitenoise`

请在 Xcode 里逐项确认：

1. 主 App Target 和 Widget Target 都选择你的 Team。
2. 主 App Target 的 `Signing & Capabilities` 开启 `Background Modes`，并勾选 `Audio, AirPlay, and Picture in Picture`。
3. 主 App Target 和 Widget Target 都开启同一个 App Group：`group.com.zhanglongxin.whitenoise`。
4. 如果你要换 Bundle ID 或 App Group，同步修改：
   - `Shared/SharedPlaybackState.swift`
   - `WhiteNoise/WhiteNoise.entitlements`
   - `WhiteNoiseWidget/WhiteNoiseWidget.entitlements`
   - 两个 Target 的 `PRODUCT_BUNDLE_IDENTIFIER`

> 如果 Xcode 用免费 Personal Team 签名时不允许添加 App Groups，需要改用支持该 capability 的开发者账号；Widget 状态同步依赖 App Group。

## 音频资源

工程会把 `WhiteNoise/Resources/whitenoise.mp3` 打包进 App Bundle。根目录下原始 `whitenoise.mp3` 保留未动。
