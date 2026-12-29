#!/usr/bin/env bash
# 幂等同步 dotfiles 至 ~/.config 与持久化数据快照至 ~/.local/share（绝不覆盖用户已编辑的 VS Code 设置或本地番茄统计）
set -euo pipefail

DRY_RUN=0
for arg in "$@"; do
  case "$arg" in
    --dry-run|-n) DRY_RUN=1 ;;
    -h|--help)
      printf 'Usage: %s [--dry-run|-n]\n' "$0"
      exit 0
      ;;
    *)
      printf 'Unknown option: %s\n' "$arg" >&2
      exit 2
      ;;
  esac
done

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}"

run_cmd() {
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '[dry-run] %s\n' "$*"
  else
    "$@"
  fi
}

link_item() {
  local src="$1"
  local dst="$2"

  if [ ! -e "$src" ]; then
    printf '[warn] missing source: %s\n' "$src" >&2
    return 1
  fi

  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    printf '[ok] already linked: %s -> %s\n' "$dst" "$src"
    return 0
  fi

  run_cmd mkdir -p "$(dirname "$dst")"

  if [ -e "$dst" ] || [ -L "$dst" ]; then
    local backup
    backup="${dst}.bak.$(date +%Y%m%d_%H%M%S)"
    printf '[backup] %s -> %s\n' "$dst" "$backup"
    run_cmd mv "$dst" "$backup"
  fi

  printf '[link] %s -> %s\n' "$dst" "$src"
  run_cmd ln -s "$src" "$dst"
}

copy_if_missing() {
  local src="$1"
  local dst="$2"

  if [ -e "$dst" ] || [ -L "$dst" ]; then
    printf '[skip] exists (preserving user config): %s\n' "$dst"
    return 0
  fi

  run_cmd mkdir -p "$(dirname "$dst")"
  printf '[copy] %s -> %s\n' "$src" "$dst"
  run_cmd cp "$src" "$dst"
}

# 与 sv8 既有布局 100% 一致：alacritty.toml、fastfetch/config.jsonc、mpv/、zathura/
link_item "$REPO_DIR/dotfiles/alacritty/alacritty.toml" "$CONFIG_DIR/alacritty.toml"
link_item "$REPO_DIR/dotfiles/fastfetch/config.jsonc" "$CONFIG_DIR/fastfetch/config.jsonc"
link_item "$REPO_DIR/dotfiles/mpv" "$CONFIG_DIR/mpv"
link_item "$REPO_DIR/dotfiles/zathura" "$CONFIG_DIR/zathura"

# ADR-13: VS Code 须可写以兼容图形界面设置修改，仅目标不存在时初始化复制
copy_if_missing "$REPO_DIR/dotfiles/Code/settings.json" "$CONFIG_DIR/Code/User/settings.json"

# 番茄钟历史快照：新机首次初始化接轨，日常写入本地避免污染仓库（同步回仓库用 `timer backup`）
copy_if_missing "$REPO_DIR/data/pomodoro.tsv" "$DATA_DIR/speedrun-timer/pomodoro.tsv"
