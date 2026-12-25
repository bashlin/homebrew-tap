# Bashlin Tap 开发指南

适用于整个 [bashlin/homebrew-tap](https://github.com/bashlin/homebrew-tap) 仓库。Tap 名为 `bashlin/tap`，包定义仅面向 Homebrew 7。在仓库根目录执行下列命令。

## 先确定修改范围

- `Casks/<token>.rb` 分发 macOS 应用、安装包或插件。文件名须与 `cask "<token>"` 一致。
- `Formula/<name>.rb` 用于命令行工具和库。当前巡检和 README 表格只覆盖 Cask，Formula 的版本和摘要需单独维护。
- [README.md](README.md) 只展示更新表格。保留 `<!-- BEGIN CASK TABLE -->` 和 `<!-- END CASK TABLE -->`，不要手改表格或添加说明文字。

新增或修改包前，核对上游正式发布、支持平台、架构、依赖、安装与卸载方式。下载目标版本对应的实际文件，用 `shasum -a 256` 计算摘要。上游提供校验值时，核对一致后再写入。安装测试使用隔离环境，避免改动用户日常使用的应用和配置。

## Cask

### 平台与格式

参考 [Hatoba](Casks/hatoba.rb)。遵循 `Cask/StanzaOrder`、`Cask/StanzaGrouping` 和 `Cask/ArrayAlphabetization`。使用两空格缩进，`uninstall` 和 `zap` 中的多元素数组每项独占一行，按字母序排列。

- 最低系统版本不高于 Homebrew 运行下限时用 `depends_on :macos`。需要更高版本时用符号，如 `depends_on macos: :ventura`。上限用 `maximum_macos:`。
- 按类型和值排序依赖，如 `depends_on arch: :arm64` 放在 macOS 版本要求之前。
- 省略 `url` 的 `verified:` 和 `pkg` 的 `allow_untrusted:` 参数。

### 安装、升级与卸载

参考 [Agy Powertools](Casks/agy-powertools.rb)。使用声明式 `preflight_steps`、`postflight_steps`、`uninstall_preflight_steps` 和 `uninstall_postflight_steps`。路径优先使用 `base:`、`source_base:` 和 `target_base:`。

升级和重装可能执行卸载步骤。普通卸载、升级和重装都应保留用户数据与可选配置。将额外清理限定在该包拥有的路径内，放入 `zap`。无需清理时写 `zap :not_required`。

### 版本检测

保留供 Homebrew 用户使用的 `livecheck` 块。[巡检脚本](.github/scripts/cask_bump.rb) 按文本匹配以下格式，新增 Cask 时先验证解析结果。

- `name`、`homepage`、`version`、`sha256`、`url` 各占一行，使用双引号。版本为点分数字，摘要为 64 位小写十六进制字符串。
- 使用 GitHub Release 附件地址。将 `#{version}` 替换为版本号后，完整 URL 必须匹配附件的 `browser_download_url`。
- `livecheck do` 和对应的 `end` 缩进两空格，内部缩进四空格。使用 `url :url`，单行 `regex(/.../i)` 的第一个捕获组只提取版本号。
- 只查最新正式版用 `strategy :github_latest`。需从多个正式版标签中筛选最高版本时用 `strategy :github_releases`，参考 [AltTab](Casks/alt-tab-full.rb)。

## Formula

例如 `Formula/foo-bar.rb` 对应 `class FooBar < Formula`。

1. 填写 `desc`、`homepage`、稳定版 `url` 和 `sha256`，按上游许可证填写 `license`。无法从 URL 推断版本时显式声明 `version`。
2. 使用 `depends_on` 区分运行依赖和仅构建时需要的依赖，后者标记为 `=> :build`。在 `def install` 中构建并安装到 `bin`、`lib` 等目录。
3. 在 `test do` 中调用已安装的程序或库，验证可重复的实际功能，避免依赖用户已有配置。

## 自动化与 README

[巡检工作流](.github/workflows/bump-casks.yml) 每隔 6 小时在 Ubuntu 上运行，支持手动触发。保持 Ruby 和 Bash 脚本独立于 Homebrew 与 macOS 工具。

- Ruby 通过 GitHub Releases API 检测正式版，升级前核对附件地址、大小及可用的 SHA256 摘要，检查 Ruby 语法后写入。
- [批处理脚本](.github/scripts/bump-outdated-casks.sh) 会配置 Git 身份、提交并推送。端到端测试使用临时仓库和本地远端。保留探测失败告警、发现新版后升级失败则任务失败的行为。
- [表格生成脚本](.github/scripts/update_readme.rb) 从 Git 历史读取最近修改版本行的提交日期。先提交版本变更再生成表格，首次提交前新文件日期显示为 `-`。CI 保留完整 Git 历史。

## 验证命令

按改动选择检查项。先做静态检查，将示例包名替换为目标包。使用全限定名时，确认本地 Tap 指向当前工作副本。

### Cask 静态检查与离线审计

```bash
file=Casks/hatoba.rb
ruby -c "$file"
ruby -r./.github/scripts/cask_bump -e 'puts CaskBump.new(File.read(ARGV.fetch(0))).current' "$file"
HOMEBREW_NO_AUTO_UPDATE=1 brew style "$file"
HOMEBREW_NO_AUTO_UPDATE=1 CASK_FILE="$file" brew ruby -e '
  require "cask/audit"
  path = Pathname(ENV.fetch("CASK_FILE")).expand_path
  cask = Cask::CaskLoader::FromPathLoader.new(path).load(config: nil)
  audit = Cask::Audit.new(cask, online: false, strict: true, signing: false)
  audit.run!
  abort audit.errors.inspect unless audit.errors.empty?
'
```

涉及安装或卸载行为时，在隔离的 macOS 环境中验证安装、升级、重装和卸载，检查用户配置是否保留。

### Formula 静态检查与安装测试

```bash
name=foo-bar
ruby -c "Formula/$name.rb"
brew style "Formula/$name.rb"
brew audit --strict --formula "bashlin/tap/$name"
```

在隔离环境中构建并运行功能测试。

```bash
name=foo-bar
brew install --build-from-source --formula "bashlin/tap/$name"
brew test "bashlin/tap/$name"
```

### 自动化检查

```bash
bash -n .github/scripts/bump-outdated-casks.sh
ruby -c .github/scripts/cask_bump.rb
ruby -c .github/scripts/update_readme.rb
ruby .github/scripts/update_readme.rb
```

## 提交前检查

- [ ] 核对版本、附件与摘要。包定义通过适用的风格和审计检查，无弃用警告。
- [ ] 修改巡检逻辑时，覆盖新版、无需升级、探测失败和校验失败，确认失败时原文件不变。
- [ ] 涉及 Cask 列表时重新生成 README，确认重复运行无额外差异。
- [ ] 检查 `git diff --check` 和 `git diff --cached --check`，只提交本次任务相关文件。
- [ ] 交付时区分静态检查、实际安装测试和自动更新测试，说明未验证的部分。

## 参考文档

[Homebrew 文档](https://docs.brew.sh) · [Cask Cookbook](https://docs.brew.sh/Cask-Cookbook) · [Formula Cookbook](https://docs.brew.sh/Formula-Cookbook)
