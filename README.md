# PhraseShelf（常用话术）

一款专为 Mac 打造的 **原生快捷话术回复板 + 剪贴板历史工具**，基于开源项目 [Maccy](https://github.com/p0deje/Maccy) 二次开发。

如果你每天都要在微信、社群、私信、客服窗口里反复复制粘贴同一批介绍文案、入群引导、商务报价或常用回复——打开它，按一下快捷键，点一下图标或按 `⌘C`，1 秒搞定。

![PhraseShelf 常用话术界面预览](docs/preview.png)

---

## 产品功能

### 1. 原生 Apple 风格，好看且不打扰
- 采用 macOS 原生毛玻璃侧边栏与一体化透明标题栏，自动适配浅色 / 深色模式。
- 每条话术以独立卡片呈现，长文案自动折叠，支持点击「展开全文」查看完整内容和字数。
- 整个应用仅 **278 KB**，纯本地运行、无广告、不联网、不上传任何数据。

### 2. 极速复制，怎么顺手怎么来
- **随时呼出**：在任意应用里按下 `⌃⌘P`（Control + Command + P），或点顶部菜单栏的「话术」图标即可调出。
- **两种复制方式**：
  - 点击卡片右上角的 **复制图标**，一键复制并变成绿色 `✓` 反馈；
  - 单击选中任意一张话术卡片，直接按 **`⌘C`** 复制整段内容。
- **分类 + 搜索**：左侧按场景建立分类（如社群、商务、售后、常用链接），右侧支持按标题和正文实时搜索。

### 3. 内置剪贴板历史，无缝衔接 Maccy
- 顶部一键切换「常用话术 `⌘1`」与「剪贴板历史 `⌘2`」。
- 直接读取本地 Maccy 剪贴板记录，支持关键词搜索、`↑ ↓` 方向键选择、`↩` 回车复制并自动切回刚才正在聊天的窗口。

---

## 直接下载使用（推荐）

> 适用系统：**macOS 15.0+**（Apple Silicon 芯片）；安装包仅含程序本体，打开后即可录入你自己的话术。

1. 前往 **[Releases 页面下载最新安装包](https://github.com/xmmxOvO/PhraseShelf/releases/latest)**（`PhraseShelf-v1.0.0-macOS.zip`）。
2. 解压后，将 **常用话术.app** 拖进「应用程序（Applications）」文件夹。
3. 首次打开如果系统提示「无法验证开发者 / 已损坏」（因未购买苹果付费公证），打开「终端」粘贴运行一次下面这行命令即可正常打开：
   ```bash
   xattr -cr /Applications/常用话术.app
   ```
4. 打开后，在任何聊天窗口按 **`⌃⌘P`** 就能随时唤起！

<details>
<summary>开发者：从源码一键编译（无需打开 Xcode）</summary>

```bash
git clone https://github.com/xmmxOvO/PhraseShelf.git
cd PhraseShelf
./PhraseShelf/build.sh /Applications/常用话术.app
open /Applications/常用话术.app
```

</details>

---

## 常用快捷键

| 快捷键 | 功能 |
| --- | --- |
| `⌃⌘P` | 在任意应用中呼出「常用话术」窗口 |
| `⌘1` / `⌘2` | 切换「常用话术」与「剪贴板历史」 |
| `⌘C` | 复制当前选中的话术卡片或剪贴板记录 |
| `⌘N` | 新建话术 |
| `⇧⌘N` | 新建分类 |
| `⌘↩` | 在编辑弹窗中快速保存 |
| `↑ ↓` + `↩` | 在剪贴板历史中选择并复制返回上一个应用 |

> 你的所有话术都保存在本地：`~/Library/Application Support/MaccyPhraseLibrary/phrases.json`，随时可以备份或迁移。

---

## 关于作者 & 联系交流

Hi，我是 **西门聪明蛋XD**，平时在各个平台分享 **AI 工具、AI 编程（Vibe Coding）、AI 自媒体实践** 以及普通人用 AI 打造一人公司的真实经验。

如果你用起来有任何建议、想一起交流 AI 工具或自媒体玩法，欢迎来找我玩：

- **微信**：`Hydrargyrum0508`
- **抖音（西门聪明蛋XD）**：[点击进入主页](https://www.douyin.com/user/MS4wLjABAAAACqJi0ISN_iKeH5JhOhbmqnf6WLx0Zt8MAa_h_DKUIVo)
- **小红书**：搜索 `西门聪明蛋XD`（AI 账号） / [西门美月匈XD](https://www.xiaohongshu.com/user/profile/67bb4f4500000000070026b6)（日常口播账号）
- **B站（西门美月匈XD）**：[点击进入主页](https://space.bilibili.com/3546655198546687)
- **GitHub**：[@xmmxOvO](https://github.com/xmmxOvO)

如果这个小工具帮到你省了时间，欢迎点个 **Star ⭐** 支持一下！

---

## 致谢与开源协议

- 本项目基于优秀开源项目 **[p0deje/Maccy](https://github.com/p0deje/Maccy)** 二次开发，感谢原作者与社区贡献者。
- 沿用 **[MIT License](LICENSE)** 开源。
