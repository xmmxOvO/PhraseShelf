# PhraseShelf（常用话术）

> 一款基于开源项目 [Maccy](https://github.com/p0deje/Maccy) 二次开发的 **macOS 原生快捷话术板 & 剪贴板历史工具**。  
> 专为客服、社群运营、私域沟通、高频回复场景打造，采用原生 Apple macOS 视觉风格（毛玻璃侧边栏、一体化透明标题栏、浅色/深色模式自适应），纯本地存储、零云端上传。

---

## 核心特性

- **原生 Apple macOS 视觉体验**
  - 一体化透明标题栏（`fullSizeContentView` + `unifiedCompact`）与居中分段切换器
  - 原生 `NSVisualEffectView` 毛玻璃侧边栏，自动跟随系统浅色 / 深色模式与强调色
  - 卡片化话术排版，支持长文案折叠 / 展开全文与字数统计
- **极速复制体验**
  - **纯图标一键复制**：点击卡片右上角图标即可复制，复制成功后变为绿色 `✓` 并弹出毛玻璃胶囊提示
  - **点击选中 + `⌘C` 复制**：单击任意话术卡片或剪贴板记录即可选中，直接按 `⌘C` 复制整段内容
  - **全局快捷键随时呼出**：在任意应用中按下 `⌃⌘P`（Control + Command + P）或点击顶部菜单栏「话术」图标即可唤起窗口
- **分类管理 & 实时搜索**
  - 支持多分类管理（新建、右键重命名、删除空分类），侧边栏实时展示各分类话术条数
  - 支持在当前分类内按标题或正文实时搜索话术
- **无缝整合 Maccy 剪贴板历史**
  - 内置「剪贴板历史」标签页（`⌘2`），以只读方式实时读取本地 Maccy SQLite 数据库
  - 支持关键词搜索、`↑ ↓` 键盘选择、`↩` 复制并自动切回上一个应用、`⌘C` 快速复制
  - 保留原有置顶标记，完整还原文本、富文本及文件引用等剪贴板内容
- **纯本地、轻量、隐私安全**
  - 话术数据以标准 JSON 保存在本地 `~/Library/Application Support/MaccyPhraseLibrary/phrases.json`
  - 无需登录、无联网请求、不上传任何数据，自带单命令构建脚本，无需打开 Xcode

---

## 快捷键一览

| 快捷键 | 作用 |
| --- | --- |
| `⌃⌘P` | 在任意应用中呼出「常用话术」窗口 |
| `⌘1` | 切换到「常用话术」标签页 |
| `⌘2` | 切换到「剪贴板历史」标签页 |
| `⌘C` | 复制当前选中的话术卡片或剪贴板记录 |
| `⌘N` | 在当前分类下新建话术 |
| `⇧⌘N` | 新建话术分类 |
| `⌘↩` | 在编辑弹窗中保存话术 / 分类 |
| `Esc` | 关闭编辑弹窗 |
| `↑` / `↓` | 在剪贴板历史列表中上下选择 |
| `↩`（回车） | 在剪贴板历史中复制选中项并自动返回上一个应用 |

---

## 安装与构建

### 环境要求

- **macOS 15.0+**（Apple Silicon / Intel）
- 已安装 Xcode Command Line Tools（系统自带 `swiftc` 即可，无需完整 Xcode）：
  ```bash
  xcode-select --install
  ```
- 如需使用「剪贴板历史」标签页，建议同时安装并运行 [Maccy](https://github.com/p0deje/Maccy)（本工具直接读取 Maccy 的本地历史记录）。

### 一键编译并安装到「应用程序」

```bash
git clone https://github.com/xmmxOvO/PhraseShelf.git
cd PhraseShelf
./PhraseShelf/build.sh /Applications/常用话术.app
open /Applications/常用话术.app
```

> 首次打开后，顶部菜单栏会出现 `💬 话术` 图标，之后在任何界面按 `⌃⌘P` 即可随时调出。

---

## 数据存储与备份

你的所有分类和话术都保存在本地 JSON 文件中：

```text
~/Library/Application Support/MaccyPhraseLibrary/phrases.json
```

数据结构简洁直观，方便自行备份、版本管理或批量导入：

```json
[
  {
    "id": "00000000-0000-0000-0000-000000000001",
    "name": "社群",
    "phrases": [
      {
        "id": "00000000-0000-0000-0000-000000000002",
        "title": "欢迎新人",
        "text": "欢迎加入社群！有任何问题都可以随时在群里提问～"
      }
    ]
  }
]
```

---

## 项目结构

本次二次开发的核心文件如下：

```text
├── PhraseShelf/
│   ├── main.swift                     # 独立轻量 macOS 应用入口、菜单栏图标与全局快捷键 ⌃⌘P
│   └── build.sh                       # 单命令 swiftc 编译与签名打包脚本
└── Maccy/
    ├── Views/
    │   ├── PhraseLibrary.swift        # 常用话术主界面、毛玻璃侧边栏、卡片列表、编辑弹窗与窗口容器
    │   └── ClipboardHistoryTab.swift  # Maccy SQLite 只读历史读取与剪贴板历史标签页
    ├── AppDelegate.swift              # 兼容集成到完整 Maccy 工程的入口钩子
    └── Extensions/
        └── KeyboardShortcuts.Name+Shortcuts.swift
```

---

## 致谢与开源协议

- 本项目基于优秀开源项目 **[p0deje/Maccy](https://github.com/p0deje/Maccy)**（v2.8.0）进行二次开发，感谢原作者 Alex Rodionov 及所有贡献者。
- 本项目沿用原项目的 **[MIT License](LICENSE)** 开源发布。
