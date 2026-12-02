# 音量与输出路由状态检测（纯 Bash 文本解析，最小化每秒子进程 fork 开销）
vol_line=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null || true)
if [ -z "$vol_line" ]; then
  echo "n/a"
  exit 0
fi

# 格式示例: "Volume: 0.75" 或 "Volume: 0.75 [MUTED]"
read -r _ raw_vol rest <<< "$vol_line"
is_muted=0
[[ "$rest" == *MUTED* ]] && is_muted=1

# 0.75 -> 75（纯 Bash 整数解析，避免每秒 fork awk，同时兼容无小数点整数）
if [[ "$raw_vol" == *.* ]]; then
  raw_int="${raw_vol%%.*}"
  raw_frac="${raw_vol#*.}00"
else
  raw_int="$raw_vol"
  raw_frac="00"
fi
vol_pct=$(( 10#${raw_int:-0} * 100 + 10#${raw_frac:0:2} ))

route_out=$(wpctl get-route @DEFAULT_AUDIO_SINK@ 2>/dev/null || true)
is_headphone=0
has_star=0
has_avail_hp=0
while IFS= read -r line; do
  if [[ "$line" =~ ^[[:space:]]*\*[[:space:]]+[0-9]+ ]]; then
    has_star=1
    if [[ "$line" == *Headphone* || "$line" == *Headset* ]]; then
      is_headphone=1
    fi
  elif [[ "$line" =~ ^[[:space:]]*[0-9]+[[:space:]]+\[OUTPUT\].*(Headphone|Headset).*\[available\] ]]; then
    has_avail_hp=1
  fi
done <<< "$route_out"

if [ "$has_star" -eq 0 ] && [ "$has_avail_hp" -eq 1 ]; then
  is_headphone=1
fi

if [ "$is_headphone" -eq 1 ]; then
  if [ "$is_muted" -eq 1 ]; then
    echo "󰋋 MUT"
  else
    echo "󰋋 ${vol_pct}%"
  fi
else
  if [ "$is_muted" -eq 1 ]; then
    echo "󰖁 MUT"
  else
    echo "󰕾 ${vol_pct}%"
  fi
fi
