# 事件驱动音量状态监听守护（0% 空闲 CPU，仅在音量/静音/耳机插拔或蓝牙切换时刷新缓存文件）
OUT_FILE="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/slstatus-vol"

update_vol() {
  local val
  val=$(get-volume-status 2>/dev/null || echo "n/a")
  printf '%s\n' "$val" > "${OUT_FILE}.tmp" && mv -f "${OUT_FILE}.tmp" "$OUT_FILE"
}

# 启动时先写入初始状态（等待 PipeWire 就绪）
for _ in 1 2 3 4 5; do
  update_vol
  [ "$(cat "$OUT_FILE" 2>/dev/null || true)" != "n/a" ] && break
  sleep 0.5
done

# 持续订阅 PipeWire-Pulse 事件流（严格排除 client 事件，杜绝 wpctl 自触发循环）
while true; do
  pactl subscribe 2>/dev/null | while IFS= read -r line; do
    if [[ "$line" =~ ^Event\ \'(new|remove|change)\'\ on\ (sink|card|server)\  ]]; then
      update_vol
    fi
  done
  sleep 2
done
