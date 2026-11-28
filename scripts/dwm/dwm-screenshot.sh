# 截图与标注交互流脚本（maim 区域截取 + Satty 极速标注 + xclip 剪贴板 + 自动归档）
TARGET_DIR="$HOME/Pictures/Screenshots"
mkdir -p "$TARGET_DIR"

TMP_SHOT=$(mktemp /tmp/satty-XXXXXX.png)
trap 'rm -f "$TMP_SHOT"' EXIT

if [ "${1:-}" = "--full" ]; then
  MAIM_ARGS=(-u)
else
  MAIM_ARGS=(-u -s)
fi

if maim "${MAIM_ARGS[@]}" "$TMP_SHOT" 2>/dev/null && [ -s "$TMP_SHOT" ]; then
  satty \
    --filename "$TMP_SHOT" \
    --output-filename "$TARGET_DIR/Screenshot_%Y-%m-%d_%H-%M-%S.png" \
    --copy-command "xclip -selection clipboard -t image/png" \
    --early-exit all \
    --save-after-copy
fi
