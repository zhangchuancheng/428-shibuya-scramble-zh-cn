# 《428：被封锁的涩谷》简体中文补丁

**[下载 v1.0.1 中文补丁 ZIP](https://github.com/zhangchuancheng/428-shibuya-scramble-zh-cn/releases/download/v1.0.1/428-shibuya-scramble-zh-cn-v1.0.1.zip)**　·　[版本记录](https://github.com/zhangchuancheng/428-shibuya-scramble-zh-cn/releases)　·　[校验文件](https://github.com/zhangchuancheng/428-shibuya-scramble-zh-cn/releases/download/v1.0.1/428-shibuya-scramble-zh-cn-v1.0.1.zip.sha256)　·　[反馈问题](https://github.com/zhangchuancheng/428-shibuya-scramble-zh-cn/issues/new?template=feedback.md)

[428: Shibuya Scramble](https://store.steampowered.com/app/648580/)　·　Steam · Windows 英文版 · Build 3172023　·　游戏所在盘建议留出 1 GB

五位主角的剧情、选择、分支结局和隐藏篇均有中文。安装后从 Steam 照常启动，游戏语言保持 English。

![中文标题菜单](screenshots/title.png)

## 安装与启动

需要本机已安装的英文版游戏。请选择上方补丁 ZIP，Source code 缺少差分文件。

1. 在 Steam 游戏属性中把语言设为 **English**，等语言文件下载完成，退出游戏。
2. 完整解压补丁，双击 **Install.cmd**。找不到游戏时，粘贴 Steam「管理 → 浏览本地文件」打开的目录路径。也可以直接把整个 `428_shibuya_scramble_en` 文件夹拖到脚本上。
3. 看到 `Install verified.` 后从 Steam 启动。标题菜单出现「开始新游戏」「读取存档」即已生效。显示 `0 file(s) updated.` 表示已经是目标版本。

[详细安装指南与手动安装命令](docs/简体中文补丁安装指南.md)

## 本版更新

**v1.0.1**　安装和还原会自动查找 Steam 游戏目录，支持手动选择。选错文件夹时会先给出中文提示，避免在无关目录写入备份。沿用 v1.0.0 的译文和差分数据。

## 游戏内实测截图

| 显示与控制设置 | 书签和玩法指南 |
|:---:|:---:|
| ![显示与控制设置](screenshots/settings.png) | ![书签和玩法指南](docs/game-guide-zh-cn.png) |

| 时段预告的中文字幕 | 预告对白与原画英文 |
|:---:|:---:|
| ![时段预告的中文字幕](screenshots/trailer.png) | ![预告对白与原画英文](screenshots/trailer-dialogue.png) |

## 汉化范围

五位主角的旁白、对白、选项和结局，含 85 个坏结局、配角故事、隐藏篇、词条、时间表、书签和操作提示。片头、时段预告和部分语音配有中文字幕。预告片画面内的英文、环境文字、标志和片尾人名保留原貌。附加问答使用英文键盘，包内另附标明「含谜底」的拼写表。

## 存档、更新与卸载

- 只替换游戏目录中的两份资源包，不改存档。请保留原件备份 `428-opening-zhCN-backup`，即使玩的是全剧情版也要保留。
- 已装本项目开场版或 v1.0.0，可直接运行新版 `Install.cmd`。已安装 v1.0.0 的玩家无需重新安装，保留新版工具即可。
- 恢复原版时关闭游戏，双击 `Restore.cmd` 或把同一个游戏目录拖到脚本上。看到 `Restore verified.` 后再移除解压的补丁文件夹。

## 常见问题

**下载后找不到差分文件？** 请下载本页的补丁 ZIP。GitHub 自动生成的 Source code 不含 `core.delta` 和 `main.delta`。

**装完还是英文？** 确认 Steam 游戏语言是 English，并核对安装窗口里的目录与「浏览本地文件」打开的是同一处。

**提示版本或备份不符？** 若曾安装其他 Mod，请用其自带工具恢复原版。若缺少备份，请先找回对应的原件，再尝试还原。

**如何校验下载包？** 同时下载 ZIP 和同名的 `.sha256` 文件。在下载目录打开 PowerShell，运行 `Get-FileHash -Algorithm SHA256 .\428-shibuya-scramble-zh-cn-v1.0.1.zip`，核对输出与校验文件中的 64 位值。若不一致，请重新下载。

## 测试与反馈

核对 91 份脚本中的 41,520 个非空片段、26 处排版留白和 223 个选项跳转目标。使用原版资源片段验证了安装、重复安装、从开场版升级与还原。游戏内实测标题、设置、书签和预告字幕。隔离环境中原版和汉化版均在开局保存后返回标题，未实测所有路线及正文长句换行。

欢迎在 [Issues](https://github.com/zhangchuancheng/428-shibuya-scramble-zh-cn/issues) 提交[问题反馈](https://github.com/zhangchuancheng/428-shibuya-scramble-zh-cn/issues/new?template=feedback.md)。请附上补丁版本、游戏 Build、角色、游戏内时段、最近一次选择，有报错时请保留原文。截图请遮住个人信息，涉及剧情请在标题标记剧透。

## 制作与授权

依据英文和日文文本独立重译，使用 AI 辅助翻译、对照和校验。个别涉及危险操作的技术描述作了概括处理。安装器依据本地资源生成中文文件，脚本和校验清单见 [installer](installer/)。

本项目为非官方玩家汉化，需自行拥有游戏。补丁不含游戏本体。原作及相关素材归各自权利人所有。详见[使用与授权说明](LICENSE.md)。
