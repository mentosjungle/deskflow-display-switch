#!/bin/zsh
# 用法:
#   ./install.sh          编译 DDC 工具，并显示本机当前的输入源值（屏幕显示本机时运行）
#   ./install.sh 0x10     安装开机自启的监听服务，0x10 换成另一台电脑的输入源值
set -e
SRC=${0:A:h}
DEST="$HOME/Library/Application Support/deskflow-display-switch"
LABEL=io.github.deskflow-display-switch
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
CONF="$HOME/Library/Deskflow/Deskflow.conf"

mkdir -p "$DEST"
swiftc -O "$SRC/ddc.swift" -o "$DEST/ddc"

if [[ -z $1 ]]; then
  echo "本机当前输入源（填到另一台电脑的安装命令里）:"
  "$DEST/ddc" get 0x60
  echo "\n拿到另一台电脑的输入源值后，运行: ./install.sh <那个值>"
  exit 0
fi

if ! grep -q '^toFile=true' "$CONF" 2>/dev/null; then
  echo "⚠️  Deskflow 还没开启「日志写入文件」：请在 Deskflow → 首选项里勾选，然后重启 Deskflow。"
fi

cp "$SRC/watch.sh" "$DEST/watch.sh"
chmod +x "$DEST/watch.sh"
cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key><array><string>$DEST/watch.sh</string><string>$1</string></array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
</dict></plist>
EOF
launchctl bootout gui/$(id -u)/$LABEL 2>/dev/null || true
launchctl bootstrap gui/$(id -u) "$PLIST"
echo "✅ 已安装：键鼠离开本机时，显示器会切到 $1"
