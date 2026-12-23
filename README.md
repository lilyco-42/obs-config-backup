# OBS Studio 配置备份（已脱敏）

本仓库保存本机 **OBS Studio 33.0.3 (CachyOS Linux / KDE)** 的核心配置与手机投屏配套脚本，所有敏感凭证均已脱敏处理。

> [!IMPORTANT]
> 本仓库不含任何推流密钥、WebSocket 密码或浏览器登录态。使用前请在本地自行补全：
> - `basic/profiles/未命名/service.json` → 替换 `<REDACTED_STREAM_KEY>`
> - `plugin_config/obs-websocket/config.json` → 替换 `<REDACTED_WS_PASSWORD>`（如启用鉴权）
> - `global.ini` / `basic/profiles/未命名/basic.ini` → `InstallGUID`、`CookieId`

## 一键安装

```bash
curl -fsSL https://raw.githubusercontent.com/lilyco-42/obs-config-backup/main/install.sh | bash
```

或克隆后运行：

```bash
git clone https://github.com/lilyco-42/obs-config-backup.git
cd obs-config-backup && bash install.sh
```

> 安装脚本会自动备份你原有的 `~/.config/obs-studio` 配置到 `backups/install-<时间戳>/`，并且**不会覆盖**已存在的 `global.ini`、`service.json` 和 `obs-websocket/config.json`（避免冲掉本机密钥）。

## 目录结构

- `global.ini`：OBS 全局设置
- `basic/profiles/未命名/`：画质、音频、FFmpeg VAAPI 推流/录制编码配置（`streamEncoder.json`、`recordEncoder.json`、`basic.ini`、`service.json`）
- `basic/scenes/未命名.json`：场景集合（含 RNNoise + 噪声门限滤镜参数、手机投屏场景）
- `plugin_config/obs-websocket/config.json`：WebSocket 配置（脱敏）
- `scripts/`：Linux 下 `scrcpy` + `v4l2loopback` (`/dev/video9`) + `PhoneAudio` 投屏与音频路由脚本

## 关键参数摘要

- **环境**：AMD Ryzen 7 8845HS / Radeon 780M，FFmpeg VAAPI H.264 硬件编码
- **视频**：`1920×1080`，`29.97 fps`，`NV12 / Rec.709 Partial`
- **推流/录制**：推流 CBR `8000 kbps`；本地录制 `hybrid_mp4` CQP `18`
- **麦克风降噪滤镜**：
  - `风扇降噪 (RNNoise)`：`noise_suppress_filter`（`method: "rnnoise"`）
  - `噪声门限 (风扇静音)`：`open_threshold: -30.0 dB`、`close_threshold: -36.0 dB`、`attack: 25ms`、`hold: 200ms`、`release: 150ms`
- **手机投屏**：推荐 USB 有线 ADB + `scrcpy --v4l2-sink=/dev/video9 --no-window --max-size=960 --max-fps=30 --video-bit-rate=6M --audio-source=playback`（横屏 `960×436` `YU12`，无摩尔纹、低延迟）
