#!/usr/bin/env bash
# Ruby 负责检测与更新。探测失败只警告，已发现新版本但更新失败则最终退出 1。
set -euo pipefail

TAP_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
CASKS_DIR="$TAP_DIR/Casks"
cd "$TAP_DIR"

# 用 GitHub Actions bot 身份提交,便于区分人工与自动提交
git config user.name  "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"

bumped=0       # 成功升级并提交
uptodate=0     # 已是最新
check_failed=0 # 探测失败(不影响退出码)
bump_failed=0  # 探测到新版本但升级失败(影响退出码)

# 探测失败:打 warning 注解,计数但不影响退出码
warn_check() {
  echo "::warning title=cask 版本探测失败::$1"
  check_failed=$((check_failed + 1))
}

shopt -s nullglob
for cask_file in "$CASKS_DIR"/*.rb; do
  cask="$(basename "$cask_file" .rb)"
  echo "::group::cask: $cask"
  if result="$(ruby .github/scripts/cask_bump.rb "$cask_file")"; then
    read -r current latest sha <<< "$result"
    if [[ -z "$sha" ]]; then
      echo "无需升级 (current=$current latest=$latest)"
      uptodate=$((uptodate + 1))
    else
      git add "$cask_file"
      git commit -m "bump: $cask $current -> $latest" >/dev/null
      bumped=$((bumped + 1))
      echo "已提交 $cask ($current -> $latest, sha256=$sha)"
    fi
  elif [[ $? -eq 2 ]]; then
    warn_check "$cask: 未能获取版本，详见日志"
  else
    echo "::error::$cask 更新失败"
    bump_failed=$((bump_failed + 1))
  fi
  echo "::endgroup::"
done

# 同步 README 的 cask 列表表格:
# 此时各 cask 的 commit 已在上方循环内完成,git log 能读到最新日期,
# 故本次被升级的 cask 在表格中会显示今天的日期。
ruby "$TAP_DIR/.github/scripts/update_readme.rb"
readme_updated=0
if ! git diff --quiet -- README.md; then
  git add README.md
  git commit -m "docs: 同步 README cask 列表" >/dev/null
  readme_updated=1
fi

if [[ "$bumped" -gt 0 || "$readme_updated" -eq 1 ]]; then
  git push
  if [[ "$bumped" -gt 0 ]]; then
    echo "✅ 已推送 $bumped 个 cask 更新到 main"
  fi
  if [[ "$readme_updated" -eq 1 ]]; then
    echo "📝 已更新 README 表格"
  fi
else
  echo "ℹ️ 本次没有需要推送的变更"
fi

echo "巡检汇总:最新 $uptodate,升级 $bumped,升级失败 $bump_failed,探测失败 $check_failed"

# 写入 Actions run 摘要页(本地运行时该变量为空,自动跳过)
if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
  {
    echo "### Bump Casks 巡检结果"
    echo
    echo "| 已是最新 | 成功升级 | 升级失败 | 探测失败 |"
    echo "| --- | --- | --- | --- |"
    echo "| $uptodate | $bumped | $bump_failed | $check_failed |"
  } >>"$GITHUB_STEP_SUMMARY"
fi

if [[ "$check_failed" -gt 0 ]]; then
  echo "⚠️ $check_failed 个 cask 本次未能探测到版本(不计为失败,详见上方日志)"
fi

# 只有"探测到新版本却升级失败"才让 workflow 失败,需要人工介入
if [[ "$bump_failed" -gt 0 ]]; then
  echo "::error title=cask 升级失败::$bump_failed 个 cask 探测到新版本但升级失败,详见日志"
  exit 1
fi

exit 0
