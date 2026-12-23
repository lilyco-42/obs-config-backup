#!/usr/bin/env bash
set -euo pipefail

# 一键恢复/安装脱敏后的 OBS Studio 配置与手机投屏脚本
# 用法:
#   bash install.sh
#   curl -fsSL https://raw.githubusercontent.com/lilyco-42/obs-config-backup/main/install.sh | bash

REPO_URL="${OBS_BACKUP_REPO:-https://github.com/lilyco-42/obs-config-backup.git}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-}")" 2>/dev/null && pwd || true)"
TMP_DIR=""
TS="$(date +%Y%m%d-%H%M%S)"

cleanup() {
  if [ -n "$TMP_DIR" ] && [ -d "$TMP_DIR" ]; then
    rm -rf "$TMP_DIR"
  fi
}
trap cleanup EXIT

# 若通过 curl | bash 运行，则先克隆仓库到临时目录
if [ ! -f "$SCRIPT_DIR/global.ini" ] || [ ! -d "$SCRIPT_DIR/basic" ]; then
  if ! command -v git >/dev/null 2>&1; then
    echo "[错误] 未找到 git，请先安装 git。" >&2
    exit 1
  fi
  TMP_DIR="$(mktemp -d)"
  echo "[1/4] 正在拉取仓库: $REPO_URL"
  git clone --depth 1 "$REPO_URL" "$TMP_DIR/repo"
  SRC="$TMP_DIR/repo"
else
  SRC="$SCRIPT_DIR"
  echo "[1/4] 使用本地目录: $SRC"
fi

OBS_DIR="$HOME/.config/obs-studio"
BIN_DIR="$HOME/.local/bin"
BACKUP_DIR="$OBS_DIR/backups/install-$TS"

mkdir -p "$OBS_DIR/basic/profiles/未命名" \
         "$OBS_DIR/basic/scenes" \
         "$OBS_DIR/plugin_config/obs-websocket" \
         "$BIN_DIR" \
         "$BACKUP_DIR"

backup_and_copy() {
  local src_file="$1"
  local dst_file="$2"
  local keep_existing="${3:-false}"

  if [ ! -f "$src_file" ]; then
    return 0
  fi
  if [ "$keep_existing" = "true" ] && [ -f "$dst_file" ]; then
    echo "  [跳过] 已存在敏感配置，保留原文件: $dst_file"
    return 0
  fi
  if [ -f "$dst_file" ]; then
    local rel="${dst_file#$OBS_DIR/}"
    mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
    cp -a "$dst_file" "$BACKUP_DIR/$rel"
  fi
  cp -f "$src_file" "$dst_file"
  echo "  [写入] $dst_file"
}

echo "[2/4] 备份并安装 OBS 配置文件（备份目录: $BACKUP_DIR）"
backup_and_copy "$SRC/global.ini" "$OBS_DIR/global.ini" "true"
backup_and_copy "$SRC/basic/profiles/未命名/basic.ini" "$OBS_DIR/basic/profiles/未命名/basic.ini" "false"
backup_and_copy "$SRC/basic/profiles/未命名/streamEncoder.json" "$OBS_DIR/basic/profiles/未命名/streamEncoder.json" "false"
backup_and_copy "$SRC/basic/profiles/未命名/recordEncoder.json" "$OBS_DIR/basic/profiles/未命名/recordEncoder.json" "false"
backup_and_copy "$SRC/basic/scenes/未命名.json" "$OBS_DIR/basic/scenes/未命名.json" "false"

# 敏感凭证文件仅在目标不存在时写入模板，避免覆盖本机密钥
backup_and_copy "$SRC/basic/profiles/未命名/service.json" "$OBS_DIR/basic/profiles/未命名/service.json" "true"
backup_and_copy "$SRC/plugin_config/obs-websocket/config.json" "$OBS_DIR/plugin_config/obs-websocket/config.json" "true"

echo "[3/4] 安装手机投屏脚本到 $BIN_DIR"
for sc in phone-mirror-daemon.sh phone-audio-router.sh phone-mirror-ctl.sh; do
  if [ -f "$SRC/scripts/$sc" ]; then
    cp -f "$SRC/scripts/$sc" "$BIN_DIR/$sc"
    chmod +x "$BIN_DIR/$sc"
    echo "  [安装] $BIN_DIR/$sc"
  fi
done

echo "[4/4] 检查依赖"
for cmd in obs scrcpy adb pactl v4l2-ctl; do
  if command -v "$cmd" >/dev/null 2>&1; then
    echo "  [OK] $cmd"
  else
    echo "  [缺少] $cmd（请通过包管理器安装）"
  fi
done

echo ""
echo "安装完成！请注意："
echo "1. 如为全新安装，请在 OBS 中填写推流密钥（或编辑 $OBS_DIR/basic/profiles/未命名/service.json）。"
echo "2. 如需启用 WebSocket 鉴权，请编辑 $OBS_DIR/plugin_config/obs-websocket/config.json。"
echo "3. 投屏控制：$BIN_DIR/phone-mirror-ctl.sh {start|stop|status}"
echo "4. 原有配置文件已备份至：$BACKUP_DIR"
