#!/bin/zsh
# 监听 Deskflow 日志：键鼠离开本机时，把显示器切到另一台电脑的输入源。
# 用法: watch.sh <另一台电脑的输入源值>   例: watch.sh 0x10
TARGET=${1:?需要另一台电脑的输入源值，例如 0x10}
DIR=${0:A:h}

# 日志路径从 Deskflow 配置的 [log] 段读取，读不到就用默认值
CONF="$HOME/Library/Deskflow/Deskflow.conf"
LOG=$(awk -F= '/^\[/{s=($0=="[log]")} s&&$1=="file"{print $2}' "$CONF" 2>/dev/null)
LOG=${LOG:-$HOME/Library/Deskflow/deskflow.log}

while [[ ! -f $LOG ]]; do sleep 2; done  # 开机时 Deskflow 可能还没建好日志
tail -n 0 -F "$LOG" | while IFS= read -r line; do
  [[ $line == *"leaving computer"* ]] && "$DIR/ddc" set 0x60 $TARGET
done
