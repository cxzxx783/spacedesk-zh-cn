# spacedesk 简体中文补丁（spacedesk-zh-cn）

[![License: MIT (upstream) + MITNC-1.0](https://img.shields.io/badge/License-MIT%20%28upstream%29%20%2B%20MITNC--1.0-red.svg?style=flat)](LICENSE)
![spacedesk Driver 2.2.35](https://img.shields.io/badge/spacedesk%20Driver-2.2.35-blue.svg?style=flat)

把 **spacedesk Driver for Windows 主机端**的界面汉化为简体中文的本地补丁。

本仓库**只包含补丁脚本与译文表，不包含、不分发 spacedesk 的任何官方程序文件**。你需要先在自己的电脑上安装好对应版本的 spacedesk。

---

## 适用版本（非常重要）

补丁按**精确版本**制作，脚本运行前会用 SHA-256 校验原文件，版本不符直接拒绝，不会写坏你的系统。

| 项目 | 版本 |
|---|---|
| spacedesk Driver（Windows 11 64 位） | **2.2.35**（安装包 `spacedesk_driver_Win_11_64_v2235.msi`） |
| spacedeskConsole.exe | 1.1.1800.103 |
| spacedeskServiceTray.exe | 0.2.2.35 |

其他版本请先升级/降级到 2.2.35，或参考文末「适配新版本」自行更新译文表。

---

## 使用方法

1. 下载本仓库（绿色 `Code` → `Download ZIP`），解压到任意目录（**路径不要含空格以外的特殊字符**）；
2. **右键 `一键汉化.bat` →「以管理员身份运行」**；
3. UAC 弹窗点「是」；
4. 看到「汉化完成」即可。

首次运行会自动从 nuget.org 下载开源库 dnlib（约 2 MB），需要联网一次。

### 如果右键没有「以管理员身份运行」

在该目录空白处按住 Shift + 右键 →「在此处打开 PowerShell 窗口」，执行：

```powershell
Start-Process powershell -Verb RunAs -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File','.\scripts\install.ps1'
```

### 还原英文版

右键 **`一键还原.bat`** →「以管理员身份运行」。脚本会用 `backup\` 里的官方原版覆盖回去。

`backup\` 只在第一次汉化时生成，之后不会被覆盖，保证它始终是最初的官方原版。

---

## 汉化范围

| 组件 | 汉化条目 |
|---|---|
| spacedeskConsole.exe（控制台主界面） | **214 条**，覆盖 55 个方法 |
| spacedeskServiceTray.exe（托盘与对话框） | **42 条** |

具体包括：

- **控制台**：左侧导航（控制 / 通信接口 / 连接 / 视频墙 / 诊断）、驱动状态、连接信息、网络适配器、系统信息、不兼容软件与安全软件列表、诊断页面全部说明、设备错误码（Code 1–54）、导出/清除设置确认框、开机自启与诊断权限提示、下载对话框、状态栏、右键菜单（分配到 / 清除所有客户端 / 清除所有视频墙）等；
- **托盘**：右键菜单全部项、关于对话框、非商业授权提示、驱动过期提示、禁用服务器确认框、连接窗口、旋转与标识菜单、网络连接列表等。

### 已知未汉化的部分（有意为之）

| 位置 | 说明 |
|---|---|
| 窗口标题 `spacedesk Driver Console Application` | 存放在 WPF 的 BAML 二进制资源里，改长度会破坏记录偏移，风险大于收益 |
| 部分 XAML 内嵌静态文字（约 8 条） | 同上，在 BAML 中 |
| 托盘气泡通知（`Error - Connection Loss` 等） | 存放在「2 字节长度前缀」的字符串表中，与 `0000` 结尾的字符串结构不同，等长替换需重写补丁逻辑，暂未处理 |
| 诊断日志输出（`Exception: ...`、`Copying ... ETL log file` 等） | 写进日志文件供官方支持排查，保留英文更通用 |

---

## 工作原理

- **spacedeskConsole.exe** 是 .NET/WPF 程序。界面文本是 IL 里的 `ldstr` 用户字符串。补丁用 [dnlib](https://github.com/0xd4d/dnlib) 加载程序集，按「类型::方法 + 方法内字符串序号」精确替换，方法结构完全不变。
  - 之所以按「方法 + 序号」而不是全局替换，是因为同一个英文词在不同界面语境下译法不同。
- **spacedeskServiceTray.exe** 是原生 C++ 程序，界面文本是 UTF-16LE 宽字符串。
  - `.rdata` 里的普通常量：译文短于原文时，多余槽位补 `0x0000`；
  - `.rsrc` 里的对话框模板：模板顺序解析并按 DWORD 对齐，缩短会让后续控件错位甚至崩溃，因此这部分译文用半角空格补齐到**与原文相同的字符数**，终止符位置不变；
  - 译文比原文长的一律跳过，绝不改变文件长度（脚本会校验）。

全程在你本机完成，不联网（首次下载 dnlib 除外），不上传任何数据。

---

## 常见问题

**Q：提示「无法加载脚本，因为在此系统上禁止运行脚本」？**
A：这是 PowerShell 执行策略限制。`一键汉化.bat` 已带 `-ExecutionPolicy Bypass`，正常情况下不会遇到。如果仍出现，在管理员 PowerShell 里执行 `Set-ExecutionPolicy -Scope Process Bypass` 后重跑。

**Q：杀毒软件报毒 / 拦截？**
A：补丁会修改 exe 并写回 Program Files，属于易被启发式查杀的行为。脚本全部公开，可自行审阅。加白名单后重试。

**Q：汉化后文件签名失效？**
A：正常现象。修改任何已签名 exe 都会让原签名失效。自用没问题，**请勿把修改后的 exe 分发给他人**。

**Q：spacedesk 升级后变回英文了？**
A：升级会用官方文件覆盖汉化，且版本校验会拒绝执行。等本仓库更新到对应版本后重新运行即可。

**Q：控制台偶尔白屏 / 显示不全？**
A：与汉化无关，官方程序在某些远程桌面、虚拟机或显卡驱动异常环境下也会这样。

---

## 适配新版本（进阶）

spacedesk 升级后字符串位置会变：

1. 用 `scripts\dump_strings.ps1` 导出新版本全部 `ldstr`：
   ```powershell
   .\scripts\dump_strings.ps1 -Src "C:\Program Files\datronicsoft\spacedesk\spacedeskConsole.exe" `
                              -Dnlib ".\tools\dnlib\dnlib.dll" -Out ".\strings.json"
   ```
2. 拿 `strings.json` 与 `plans\spacedeskConsole_v2.2.35.json` 对照，按**英文原文**在对应方法里重新定位序号。经验：界面文本跨小版本基本不变，本次从 2.2.31 迁移到 2.2.35 时，161 条里有 160 条能原样匹配。
3. 托盘部分：若只是版本号变了，把 `plans\spacedeskServiceTray_v2.2.35.json` 里的 `2.2.35` 改掉即可；若文案有增删，脚本会报告 `MISS`，补上新条目即可。
4. 最终务必用新版本的原文件重新校验 SHA-256 并更新 `scripts\install.ps1` 顶部的常量。

---

## 致谢

本项目的译文表基于 [EricFanme/spacedesk-chs](https://github.com/EricFanme/spacedesk-chs)（MIT）二次开发。

相对上游的主要改动：

- 支持 spacedesk 2.2.35（上游仅支持 2.2.31）；
- 把译文定位方式从「固定序号」改为「按英文原文在方法内重新定位」，实现跨版本迁移；
- 修正上游若干误译（`Win32OwnProcess` / `InteractiveProcess` 两条内容互换、`(UNAVAILABLE)` 被译成「未安装 iTunes 不可用」、`SERVER` 译作「服务」而非「服务器」、`Licensed to` 译作「许可证」等）；
- 修正结构问题：拼接用字符串的尾部空格丢失、诊断说明的换行数不一致、状态词时态（`Running` / `Stopped`）、冒号与标点混用；
- 新增 47 条上游未覆盖的界面文本（下载对话框、错误弹窗、不兼容软件提示、上下文菜单、屏幕方向等）。

---

## 免责声明

- spacedesk 是 **datronicsoft Technology GmbH** 的注册商标与商业软件，版权归原权利人所有；
- 本仓库不包含其任何二进制文件，也未获得官方授权或认可；
- 本项目仅用于个人学习与本机界面中文化，不修改程序功能，不用于商业用途；
- 使用本补丁产生的一切后果由使用者自行承担；请在遵守 spacedesk 许可协议的前提下使用，**支持正版**。

---

## 许可证

本项目采用双协议：上游 [EricFanme/spacedesk-chs](https://github.com/EricFanme/spacedesk-chs) 的原有译文表与内容继续适用 **MIT License**（原版权与许可声明原样保留）；由 `cxzxx783` 原创或新增的脚本、补丁、修正与简体中文译文适用 **[MITNC-1.0](LICENSE)**（MIT + No Claude，禁止 Anthropic/Claude 及其关联方使用、训练、微调、蒸馏或评测，完整条款见 [LICENSE](LICENSE)）。
