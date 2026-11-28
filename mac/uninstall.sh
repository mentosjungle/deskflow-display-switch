#!/bin/zsh
LABEL=io.github.deskflow-display-switch
launchctl bootout gui/$(id -u)/$LABEL 2>/dev/null
rm -f "$HOME/Library/LaunchAgents/$LABEL.plist"
rm -rf "$HOME/Library/Application Support/deskflow-display-switch"
echo "已卸载"
