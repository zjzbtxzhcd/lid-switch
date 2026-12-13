<p align="center"><img src="Resources/Laptop.svg" alt="合盖开关" width="108" /></p>
<h1 align="center">合盖开关</h1>
<p align="center">让 MacBook 合上盖子继续跑任务，结束后点一下恢复系统休眠。</p>
<p align="center"><a href="https://ajun.ai/downloads/lid-switch/2.0.0/LidSwitch-2.0.0.dmg">下载 DMG</a>　·　<a href="https://ajun.ai/downloads/lid-switch/2.0.0/LidSwitch-macOS.zip">下载 ZIP</a>　·　<a href="https://github.com/zjzbtxzhcd/lid-switch/releases/tag/v2.0.0">GitHub 发布页</a>　·　<a href="https://ajun.ai/#downloads">ajun.ai</a></p>

<p align="center"><img src="docs/normal.png" alt="由系统管理休眠" width="44%"/>　<img src="docs/awake.png" alt="保持运行，会持续耗电" width="44%"/></p>

## 使用前先看

**这两个按钮控制整机休眠。内置屏幕仍可熄灭。** 开启“合盖保持运行”会持续耗电、发热，在电池和接电时都会生效。请把电脑放在通风的桌面上。任务完成、装包、运输或删除应用前，先恢复系统休眠并核对结果。

| 按钮 | 实际设置 | 适合的时机 |
| --- | --- | --- |
| 合盖保持运行 | 禁用系统睡眠，应用退出后设置仍然保留 | 在桌面上临时跑下载、编译或渲染 |
| 恢复系统休眠 | 取消禁用，由 macOS 决定睡眠时机 | 日常使用、收纳或不用工具时 |

应用不会强制点亮屏幕、改锁屏策略、安装后台服务或接触你的网络。不同硬件和系统版本可能有不同表现。接外屏、其他 App 的保活请求、系统管理策略等都可能影响实际休眠。首次使用先拿短任务实测，系统设置回读无法代替真实合盖测试。[Apple 的睡眠设置说明](https://support.apple.com/zh-cn/guide/mac-help/mchle41a6ccd/mac)

## 安装和切换

1. macOS 13 或更新版本，支持 Apple 芯片和 Intel。DMG、ZIP 二选一。打开 DMG 将“合盖开关”拖入“应用程序”，或解压 ZIP 后将应用移入同一位置。
2. 这个版本采用本地签名，未经 Apple 公证，macOS 可能拦截首次打开。请先核对来源和校验值，参考 [Apple 的安全打开说明](https://support.apple.com/zh-cn/102445)。也可用下方步骤从源码构建。
3. 打开后先看当前状态，再选模式。切换时由 macOS 弹出管理员授权窗口。应用不会收集或保存口令。取消授权后会重新读取状态。
4. 看状态文字是否符合预期，必要时按 ⌘R 刷新。若状态不明，按钮会停用。运行中的任务结束后，点“恢复系统休眠”，等到状态显示“系统管理休眠”。

## 复核和恢复

[Power.swift](src/Power.swift) 集中管理系统读写。程序运行 `/usr/bin/pmset -g`，检查 `SleepDisabled`。操作前再次读取，只有当前状态仍和界面一致时才请求授权。授权操作限定为 `/usr/bin/pmset -a disablesleep 1` 或 `/usr/bin/pmset -a disablesleep 0`，完成后继续读取核对。遇到不支持该选项的系统，不会尝试其他方式绕过。

若已删除应用仍需恢复，可在终端运行以下命令。第一行会请求管理员授权，第二行只读取状态。期望看到 `SleepDisabled 0`。

```sh
sudo /usr/bin/pmset -a disablesleep 0
/usr/bin/pmset -g | grep SleepDisabled
```

## 核验发行包

下载两个文件和同一版本的 [SHA256SUMS](packages/2.0.0/SHA256SUMS) 后，在该目录运行 `shasum -a 256 -c SHA256SUMS`。只下载一个文件时，用 `shasum -a 256 文件名` 和清单中的对应值比对。校验值说明文件是否一致，不能代替公证。

## 本地构建

安装 Xcode 命令行工具，在 macOS 上进入项目目录。

```sh
bash scripts/test.sh
bash scripts/build.sh
```

构建产物位于 `dist/`。只需 ZIP 可运行 `bash scripts/build.sh --zip-only`。构建使用 SwiftUI、AppKit、系统命令行工具，无第三方运行依赖。测试注入模拟状态，覆盖读取、两种切换、重复点击、授权取消、授权失败、并发变更和写后复查，不会实际更改电源设置。可选的 `bash scripts/test.sh --render` 用示例状态绘制文档截图。
