# deskflow-display-switch

**一套键鼠 + 一台显示器，两台电脑一键切换。**

[Deskflow](https://github.com/deskflow/deskflow) 能让两台电脑共用一套键盘鼠标，但它默认每台电脑有自己的屏幕。如果两台电脑**接在同一台显示器的不同接口上**，按热键切过去后，你还得伸手按显示器的输入切换键。

这个小工具补上这一步：Deskflow 切换键鼠时，自动通过 DDC/CI 让显示器切换到对应的输入源。一个热键，键鼠和画面一起切。

- 不用额外下载任何软件：Mac 端用系统自带的 `swiftc` 编译，Windows 端只用 PowerShell 和系统自带的 `dxva2.dll`
- 支持 macOS（Apple Silicon）和 Windows，谁当 Deskflow 服务端都可以

## 原理

```
按热键 ──► Deskflow 把键鼠切到另一台电脑
            │
            └─► 本机日志写入 "leaving computer"
                  │
                  └─► 本机的监听脚本发送 DDC 指令：显示器切到另一台电脑的输入源
```

**每台电脑只负责“把画面切走”。** 很多显示器只接受当前正在显示的那路输入发来的 DDC 指令，所以由正在被显示的那台电脑来发切换指令最可靠。

## 前提

- 两台电脑都装好了 Deskflow，并且已经能用热键切换键鼠（例如 Deskflow 服务端配置 → 热键 → `switchToNextScreen`）
- 显示器支持 DDC/CI（多数显示器支持；部分型号要在显示器菜单里打开 DDC/CI）
- 只支持**两台**电脑
- Mac 端需要 Apple Silicon，以及 Xcode 命令行工具（自带 `swiftc`；如果没有，运行 `xcode-select --install` 安装）

## 安装

### 1. 两台电脑都打开 Deskflow 的「日志写入文件」

在 Deskflow 菜单 **编辑 → 首选项** 里勾选「日志写入文件」(Log to file)，保存后重启 Deskflow。

- Mac：路径随意，脚本会自动从 Deskflow 的配置里读出来
- Windows：路径建议填 `C:\Users\Public\deskflow.log`（脚本的默认值）。如果填了别的路径，安装时加上 `-Log "你的路径"`

### 2. 分别查出两台电脑各自对应的输入源值

**屏幕显示哪台电脑，就在哪台电脑上运行：**

```bash
# Mac
./mac/install.sh
```

```powershell
# Windows
powershell -ExecutionPolicy Bypass -File windows\install.ps1
```

会输出一个值，例如 Mac 走 HDMI1 是 `0x11`，Windows 走 Type-C 是 `0x10`。两个值都记下来。

### 3. 安装，各自填**另一台**电脑的值

```bash
# Mac 上，填 Windows 的值
./mac/install.sh 0x10
```

```powershell
# Windows 上，填 Mac 的值
powershell -ExecutionPolicy Bypass -File windows\install.ps1 -Target 0x11
```

安装后脚本会开机自动在后台运行。按 Deskflow 热键试一下：键鼠和画面应该一起切换。

## 卸载

```bash
./mac/uninstall.sh
```

```powershell
powershell -ExecutionPolicy Bypass -File windows\uninstall.ps1
```

## 排查问题

| 现象 | 检查方法 |
|---|---|
| 查不出输入源值 | 显示器可能没开 DDC/CI，到显示器菜单里打开 |
| 单独测试能否切换显示器 | Mac：`~/Library/Application\ Support/deskflow-display-switch/ddc set 0x60 <值>`；Windows：`powershell -ExecutionPolicy Bypass -File windows\watch.ps1 -Target <值> -Test` |
| 能手动切换，但按热键时画面不动 | 确认日志文件在更新，并且切换时日志里出现了 `leaving computer` |
| Windows 上前台运行看实时输出 | `powershell -ExecutionPolicy Bypass -File windows\watch.ps1 -Target <值>` |

## 已知限制

- 靠监听 Deskflow 的日志文字触发。如果 Deskflow 以后改了日志措辞，需要同步修改脚本
- Mac 端用到了 macOS 未公开的 `IOAVService` 接口（社区工具 m1ddc、BetterDisplay 用的也是它），以后的系统更新可能让它失效
- 显示器待机时可能不响应 DDC 指令

## 许可证

MIT
