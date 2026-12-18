# Bashlin Tap

个人 Homebrew Tap,用于分发一些 macOS cask 应用。

对应 GitHub 仓库 [bashlin/homebrew-tap](https://github.com/bashlin/homebrew-tap);按 Homebrew 命名约定,tap 名为 `bashlin/tap`(自动去掉 `homebrew-` 前缀)。

## 如何添加该 Tap

> **关于 Tap-Trust**:自 [Homebrew 6.0](https://brew.sh/2026/06/11/homebrew-6.0.0/) 起,非官方 tap 需显式信任才能安装,否则 `brew install` 会失败。用**全限定名**安装会自动信任该包,故方式一最简单。用 `brew trust` 列出已信任项,`brew untrust bashlin/tap` 撤销信任。详见 [Tap-Trust 文档](https://docs.brew.sh/Tap-Trust)。

### 方式一:全限定名直接安装(推荐)

未 tap 时会自动添加 tap,且全限定名安装会自动信任该 cask,一条命令即可:

```bash
brew install --cask bashlin/tap/alt-tab-full
```

### 方式二:先添加 Tap 再用短名安装

添加 tap 后需信任该 cask(或整个 tap),再用短名安装:

```bash
brew tap bashlin/tap
brew trust --cask bashlin/tap/alt-tab-full   # 信任该 cask;或信任整个 tap:brew trust bashlin/tap
brew install --cask alt-tab-full
```

### 在 Brewfile 中使用

```ruby
cask "bashlin/tap/alt-tab-full", trusted: true
```

或显式添加 tap 并仅信任其中的 cask:

```ruby
tap "bashlin/tap", trusted: { casks: ["alt-tab-full"] }
cask "alt-tab-full"
```

### 移除 Tap

```bash
brew untap bashlin/tap
```

## Cask 列表

> 以下表格由 [update_readme.rb](.github/scripts/update_readme.rb) 在每日巡检时自动生成,请勿手动编辑。

<!-- BEGIN CASK TABLE -->
| 名称 | 主页 | 对应脚本 | 版本号 | 更新日期 |
| --- | --- | --- | --- | --- |
| Antigravity Dashboard | [github.com/wycocoyu/agy-context-dashboard](https://github.com/wycocoyu/agy-context-dashboard) | [Casks/agy-context-dashboard.rb](Casks/agy-context-dashboard.rb) | 1.0.34 | 2026-12-17 |
| Agy Powertools | [github.com/WhiteBr1ck/agy-powertools](https://github.com/WhiteBr1ck/agy-powertools) | [Casks/agy-powertools.rb](Casks/agy-powertools.rb) | 2.20.10 | 2026-12-19 |
| AltTab | [github.com/Korel/alt-tab-macos](https://github.com/Korel/alt-tab-macos) | [Casks/alt-tab-full.rb](Casks/alt-tab-full.rb) | 11.11.0 | 2026-12-07 |
| X1a0He WeChat Plugin | [github.com/X1a0He/X1a0HeWeChatPlugin](https://github.com/X1a0He/X1a0HeWeChatPlugin) | [Casks/x1a0he-wechat-plugin.rb](Casks/x1a0he-wechat-plugin.rb) | 2.16.0,4.2.1.3,270595 | 2026-11-21 |
<!-- END CASK TABLE -->

## Antigravity Dashboard 桌面插件

请先将 Antigravity 桌面应用安装到 `/Applications` 或 `~/Applications`。Homebrew 会安装所需的 Python，并调用[上游管理脚本](https://github.com/wycocoyu/agy-context-dashboard)为当前用户部署并启用插件。此 Cask 不安装 CLI 状态栏或独立 IDE 扩展。

| 操作 | 命令 |
| --- | --- |
| 安装 | `brew install --cask bashlin/tap/agy-context-dashboard` |
| 升级 | `brew upgrade --cask bashlin/tap/agy-context-dashboard` |
| 卸载 | `brew uninstall --cask bashlin/tap/agy-context-dashboard` |

- 安装和升级会写入 `~/.gemini/config/plugins/antigravity-pulse`，并在 `~/.gemini/config/config.json` 中启用插件。已有的同名插件也会更新，升级和重装保留配置与历史统计。
- 安装、升级或卸载后，请完全退出并重新打开 Antigravity。2.33 及以上版本的内嵌状态条需要本地调试端口。若状态条没有出现，可在插件侧栏选择以调试模式重开。此 Cask 不额外创建调试启动器。
- 升级和重装时，Homebrew 会临时备份插件目录和已有的调试启动器，并在安装前恢复。直接卸载会禁用插件、删除运行目录和插件创建的调试启动器，保留上游备份和诊断日志。
- 仓库每日检查上游稳定版并更新 Cask 版本和 SHA256。本机通过上面的 `brew upgrade` 命令升级。

## Agy Powertools 桌面插件

[Agy Powertools](https://github.com/WhiteBr1ck/agy-powertools) 为 Antigravity 桌面版提供界面本地化、会话分支、上下文监控和用量统计。请先安装并启动一次 Antigravity 2.33 或更高版本。上游安装器优先使用 Node.js 22.13 或更高版本，也可以使用客户端自带的 `agy-node`，无需运行 `npm install`。

| 操作 | 命令 |
| --- | --- |
| 安装 | `brew install --cask bashlin/tap/agy-powertools` |
| 升级 | `brew upgrade --cask bashlin/tap/agy-powertools` |
| 卸载 | `brew uninstall --cask bashlin/tap/agy-powertools` |

- 安装器会将插件部署到 `~/.gemini/config/plugins/agy-powertools`，并在当前用户的 `~/.gemini/config/config.json` 中启用它。重新打开 Antigravity 后可在左侧栏找到 **Powertools**。若本地调试端口未启用，客户端默认会自动重启一次。
- 本 tap 只跟踪上游稳定版。升级和重装时会保留个人设置、用量数据和已创建的 Powertools 调试启动器。
- 卸载会调用上游的 `uninstall.sh --keep-settings`，移除插件及其启动器，保留设置和用量数据。若依赖内置的 `agy-node`，请先卸载插件，再移除 Antigravity。

## 文档

`brew help`、`man brew` 或查看 [Homebrew 文档](https://docs.brew.sh)。
