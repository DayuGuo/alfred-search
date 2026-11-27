# Alfred Search

[English](README.md) · **简体中文** · [下载 Workflow](https://github.com/DayuGuo/alfred-search/releases/latest/download/Alfred-Search.alfredworkflow)

在 Alfred 中输入 `asearch` 并按回车，即可在 **Alfred 主窗口**里搜索。本地模式使用整行显示 DEVONthink 和 Finder，启用联网后在右侧展开 Google 或 Kagi。两栏共用 Alfred 原生结果行，首行显示标题和来源，次行显示文件位置或网址。搜索框使用 Alfred 主题宽度和系统字体。也可以直接输入 `asearch 关键词`。

![在 Alfred 搜索 Spotlight，左侧显示 Finder 文件，右侧显示 Kagi 网页结果](docs/screenshots/search-results.png)

## 安装

1. 安装 Alfred 6 并启用 Powerpack。获取本项目的 [Alfred Search 安装包](https://github.com/DayuGuo/alfred-search/releases/latest/download/Alfred-Search.alfredworkflow)，双击后在 Alfred 中选择导入。
2. 如需搜索 DEVONthink，请先运行 DEVONthink 4 并打开要搜索的数据库。第一次出现 macOS 自动化请求时，允许 Alfred 访问 DEVONthink。只用 Finder 时可在左栏选择「Finder」。
3. 唤出 Alfred，输入 `asearch`，按回车。第一次可用一个已知文件名或文件正文里独有的词试搜。

![在 Alfred 输入 asearch Spotlight，选中 Alfred Search 工作流](docs/screenshots/launcher.png)

## 搜索设置

点搜索框右侧的齿轮，或在 Alfred Preferences → Workflows → Alfred Search 中点 **Configure Workflow…**。在同一页选择「启用联网搜索」及「搜索引擎」（Google 或 Kagi），保存后重新打开搜索即可生效。

![Alfred Search 设置中已勾选联网搜索，并选择 Kagi 作为搜索引擎](docs/screenshots/web-settings.png)

首次安装默认仅搜索本机。启用联网后，从关键词、Fallback 或搜索链接进入都会将查询发送给所选引擎。需要搜索敏感内容时，先关闭联网并重新打开搜索。

## Fallback 与搜索链接

在 Alfred 主搜索框里直接输入关键词，出现 Fallback 时选择 **Alfred Search**。在另一台 Mac 上安装后，到 Alfred Preferences → Features → Default Results → Setup fallback results，点 **+ → Workflow Triggers → Alfred Search** 添加。Fallback 的出现时机由 Alfred 的全局设置决定。可在该列表拖动排序。[Alfred Fallback 设置](https://www.alfredapp.com/help/features/default-results/fallback-searches/)

搜索链接模板可供 Alfred Custom Search 等使用，查询须作为单个 URL 参数进行百分号编码。链接与 Fallback 均在 Alfred 主窗口内打开，遵循同一套联网设置。

```text
alfred://runtrigger/local.alfredsearch.workflow/search/?argument={query}
```

例如 `alfred://runtrigger/local.alfredsearch.workflow/search/?argument=macOS%20Spotlight` 会带入 `macOS Spotlight`。其他启动器请使用其对应的查询占位符。[Alfred External Trigger](https://www.alfredapp.com/help/workflows/triggers/external/)

## 日常使用

| 操作 | 方法 |
| --- | --- |
| 选择本地结果 | ↑ / ↓ 或 ⌃P / ⌃N |
| 打开本地结果 | 单击选中，双击用默认应用打开文件。数据库内的记录在 DEVONthink 打开。也可在搜索框中按 ↩ 或点「打开」 |
| 快速预览 | ⌘Y；关闭 Quick Look 后回到搜索 |
| 定位 | ⌘⇧R；普通文件在 Finder 中定位，数据库内的记录在 DEVONthink 中定位 |
| 复制链接 | ⌘⇧C；文件使用 `file://`，记录使用 `x-devonthink-item://` |
| 回到搜索框 / 刷新本地结果 | ⌘L / ⌘R |
| 搜索设置 / 在默认浏览器搜索 | 点右上角齿轮 / ⌘↩ |
| 选择网页结果 | ⌥↑ / ⌥↓ |
| 打开网页 / 复制网址 | ⌘O 或双击在默认浏览器打开，⌘⌥C 复制所选网址 |
| 查看原网页 / 返回列表 | 点击右栏「原网页」或「结果列表」，也可按 ⌘⇧K |
| 调整界面 | 左上角可选来源，也可在窄栏、标准栏、宽栏之间切换 |
| 返回 Alfred 日常使用 | Esc 关闭搜索界面 |

需要处理 Google 同意页或查看搜索引擎提供的图片等内容时，点「原网页」即可在右栏交互，完成后点「结果列表」。遇到需要完整浏览器的验证、通行密钥或第三方登录流程，可点「在浏览器搜索」使用已有浏览器会话。

## Kagi 订阅

在搜索设置中选择 Kagi 并启用联网，保存后重新打开搜索，点击「登录 Kagi」，在右栏的 Kagi 官方页面登录已有订阅。登录后在顶部输入关键词即可搜索。Workflow 使用 Kagi 网站，费用与使用次数按现有订阅计算，无需 API 密钥。

会话由 Alfred 内嵌的 WebKit 管理。Workflow 不读取密码或 Cookie，也不要求填写 Session Link。浏览器和 Alfred 可以各自登录一次；会话过期时在右栏重新登录。在 Kagi 账户的安全设置中可管理和撤销会话。[Kagi 会话说明](https://help.kagi.com/kagi/privacy/private-browser-sessions.html)

## Google 和 Kagi 原生结果

启用联网并输入关键词后，右栏自动显示结果。标题、来源标签、第二行网址及选中高亮与本地结果共用一份 Alfred 单元格模板，结果数量和打开、复制按钮位于列表下方。

Workflow 通过 macOS 辅助功能读取 Alfred 内嵌 WebKit 中与当前引擎及关键词匹配的结果页，提取带有标题的普通结果链接。首次使用可能需要在「系统设置 → 隐私与安全性 → 辅助功能」允许 Alfred。切换到「原网页」和返回列表均复用已加载的页面。搜索引擎更新页面结构、展示登录页或人机验证时，列表会提示查看原网页。

v1.4.0 随包提供的网页读取器尚未使用 Developer ID 签名并完成 Apple 公证。如果 macOS 拦截读取器，可用「原网页」或 ⌘↩ 继续搜索。

## 本地结果与隐私

- 选择「全部来源」或「Finder」时，先用 Spotlight 显示最多 12 条文件名匹配，可立即打开或预览。完整检索同时进行，随后按统一排序替换首批结果。所选文件仍在完整列表中时会保留选中状态。
- Finder 调用 Spotlight 的现有索引，按文件名和已索引正文搜索。正文覆盖范围取决于 macOS 的索引设置及文件格式的导入器。
- DEVONthink 通过其原生脚本接口查询当前打开的数据库。只取记录名称、标识及位置等元数据。预览导入的记录时才请 DEVONthink 将所选文档导出到私有临时目录，正常关闭预览后清理。
- 两个本地来源并发检索。文件名完全匹配、前缀匹配、包含关键词的结果优先，同一匹配档内，DEVONthink 候选按其返回的相关性分数降序排列，Finder 候选保留 Spotlight 的返回顺序，两组交错展示。结果行右侧用 F、D、K、G 分别标记 Finder、DEVONthink、Kagi 和 Google。双来源文件合并为一行并显示 D，鼠标悬停在字母上可查看完整来源。底部来源数分别包含两边共同命中的条目。通过真实文件路径合并 Finder 与 DEVONthink 的索引记录，数据库内部记录按 UUID 去重。一次最多取 Spotlight 的 70 个候选及 DEVONthink 的前 32 个候选，合并后最多显示 100 条。来源超时会在左栏提示。Spotlight 超时前已返回的文件仍会显示。
- 联网只发送顶部的查询文字。文件名列表、路径、文档正文和预览都留在本机。Workflow 不建索引、不写查询历史，无遥测或 AI 服务。Alfred、WebKit 和搜索网站各自的历史与隐私设置仍然适用。

## 排查

- **Finder 搜不到正文**　用同一个词在 Finder 中检查 Spotlight。若文件位于 Spotlight 隐私排除目录，或扫描版 PDF 没有可索引文字，仍可尝试搜文件名。
- **DEVONthink 一栏没有结果**　检查应用是否运行、数据库是否打开。在「系统设置 → 隐私与安全性 → 自动化」检查 Alfred 的授权，然后按 ⌘R 重试。
- **网页空白或出现验证页**　先确认已启用「联网搜索」。可用 ⌘↩ 在默认浏览器继续这一查询。本地检索仍可单独使用。

## 源码、构建与验证

运行时使用 Alfred 6 UI Toolkit、macOS 自带的 Ruby、Spotlight、JavaScript for Automation 和 Quick Look。导入安装包即可使用。打包需要 Python 3。安装包内附带 Apple Silicon 和 Intel 通用的辅助功能读取器；从源码重编它需要 Xcode Command Line Tools。

```sh
/usr/bin/ruby tests/search_test.rb
tools/build-helper.sh
python3 tools/package.py
unzip -t 'dist/Alfred Search.alfredworkflow'
```

| 路径 | 用途 |
| --- | --- |
| `workflow/info.plist` | `asearch` 关键词、原生 Fallback 与搜索链接连接到同一个 Alfred UI 对象，启动模式为 Open within Alfred |
| `workflow/Search.alfredui/ui.json`、`components/` | 双栏布局、输入事件、选择器、快捷键和结果单元格 |
| `workflow/Search.alfredui/scripts/search` | 将事件和检索结果转换为 Alfred UI 动作，处理网页和选中项目 |
| `workflow/Search.alfredui/scripts/providers.rb`、`devonthink.js` | 数据源、超时、排序及去重 |
| `tests/search_test.rb`、`tools/package.py` | 离线回归测试与安装包构建 |
| `tools/kagi-visible.m`、`workflow/Search.alfredui/scripts/kagi.rb` | Google 和 Kagi 搜索页的辅助功能读取器与 Alfred 原生结果列表 |
| `tools/icon.swift` | 可选的图标生成脚本，可在项目根目录运行 `swift tools/icon.swift` |

本机验证环境为 Alfred 6.0.1、DEVONthink 4.4.2、macOS 27.2.1。已在 Alfred 主窗口验证双栏、异步结果选中、Google 同意页和 Kagi 登录页。独立测试文件分别通过文件名和正文命中。连续打开同一 Workflow 两次后，WebKit 读到了第一次设置的持久测试 Cookie。使用本地模拟的 Google 和 Kagi 结果页在 Alfred 中验证了两种标题链接结构的提取、来源和网址展示、导航过滤、Google 跳转链接还原，以及切换原网页再返回列表时每个查询只加载一次。真实搜索页的识别率随引擎页面结构而变。

开发依据见 [Alfred UI Toolkit 文档](https://www.alfredapp.com/help/alfredui/)、[WebKitView](https://www.alfredapp.com/help/alfredui/components/webkitview/) 与 [DEVONthink 4 Portal 参考项目](https://github.com/zeitlings/alfred-devonthink)。

本项目在 OpenAI Codex 的协助下开发。
