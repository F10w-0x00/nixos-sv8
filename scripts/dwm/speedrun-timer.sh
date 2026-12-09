# Speedrun 竞速跑表、自定义倒计时与 25-5 番茄钟（零空转：仅 running 状态后台每秒刷新缓存文件）
RUNTIME_DIR="${SPEEDRUN_RUNTIME_DIR:-${XDG_RUNTIME_DIR:-/run/user/$(id -u)}}"
STATE_DIR="${RUNTIME_DIR}/speedrun-timer"
STATE_FILE="$STATE_DIR/state"
TICKER_PID_FILE="$STATE_DIR/ticker.pid"
OUT_FILE="${RUNTIME_DIR}/slstatus-timer"

DATA_DIR="${SPEEDRUN_DATA_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/speedrun-timer}"
DATA_FILE="$DATA_DIR/pomodoro.tsv"
DATA_LOCK="$DATA_DIR/.pomodoro.lock"
SEED_FILE="${SPEEDRUN_SEED_FILE:-}"
SOUND_DIR="${SPEEDRUN_SOUND_DIR:-}"
DEFAULT_REPO_DIR="${SPEEDRUN_REPO_DIR:-$HOME/nixos-config}"

POMO_WORK_SECS="${SPEEDRUN_POMO_WORK_SECS:-1500}"
POMO_BREAK_SECS="${SPEEDRUN_POMO_BREAK_SECS:-300}"

mkdir -p "$STATE_DIR" "$DATA_DIR"

ensure_data_file() {
  if [ ! -f "$DATA_FILE" ]; then
    if [ -n "$SEED_FILE" ] && [ -f "$SEED_FILE" ]; then
      cp "$SEED_FILE" "$DATA_FILE"
      chmod 644 "$DATA_FILE" 2>/dev/null || true
    else
      : > "$DATA_FILE"
    fi
  fi
}

get_today_count() {
  ensure_data_file
  local today
  today=$(date +%Y-%m-%d)
  awk -F'\t' -v d="$today" '
    $1 == d && $2 ~ /^[0-9]+$/ { c = $2 }
    END { print c + 0 }
  ' "$DATA_FILE" 2>/dev/null || echo 0
}

increment_today_count() {
  ensure_data_file
  local today target tmp new_count
  today=$(date +%Y-%m-%d)
  target=$(readlink -f "$DATA_FILE" 2>/dev/null || printf '%s' "$DATA_FILE")
  tmp="${target}.tmp.$$"

  new_count=$(
    (
      flock -x 9
      awk -F'\t' -v OFS='\t' -v d="$today" '
        /^[0-9]{4}-[0-9]{2}-[0-9]{2}\t[0-9]+$/ { counts[$1] = $2 + 0 }
        END {
          counts[d] = counts[d] + 1
          for (k in counts) {
            if (counts[k] > 0) {
              print k, counts[k]
            }
          }
        }
      ' "$target" | LC_ALL=C sort > "$tmp"
      mv -f "$tmp" "$target"
      awk -F'\t' -v d="$today" '
        $1 == d && $2 ~ /^[0-9]+$/ { c = $2 }
        END { print c + 0 }
      ' "$target"
    ) 9>"$DATA_LOCK"
  )
  printf '%s' "${new_count:-1}"
}

merge_tsv_files() {
  local src_a="$1"
  local src_b="$2"
  local dst="$3"
  local tmp="${dst}.tmp.$$"

  awk -F'\t' -v OFS='\t' '
    /^[0-9]{4}-[0-9]{2}-[0-9]{2}\t[0-9]+$/ {
      val = $2 + 0
      if (val > counts[$1]) {
        counts[$1] = val
      }
    }
    END {
      for (k in counts) {
        if (counts[k] > 0) {
          print k, counts[k]
        }
      }
    }
  ' "$src_a" "$src_b" | LC_ALL=C sort > "$tmp"
  mv -f "$tmp" "$dst"
}

backup_data() {
  ensure_data_file
  local repo_dir="${1:-$DEFAULT_REPO_DIR}"
  local repo_file="${repo_dir}/data/pomodoro.tsv"
  local local_target
  local_target=$(readlink -f "$DATA_FILE" 2>/dev/null || printf '%s' "$DATA_FILE")

  if [ ! -d "$repo_dir" ]; then
    echo "Error: repo directory not found: $repo_dir" >&2
    echo "Usage: timer backup [path/to/nixos-config]" >&2
    return 1
  fi

  mkdir -p "$(dirname "$repo_file")"
  if [ ! -f "$repo_file" ]; then
    : > "$repo_file"
  fi

  (
    flock -x 9
    local merged="${local_target}.merge.$$"
    merge_tsv_files "$local_target" "$repo_file" "$merged"
    cp "$merged" "$repo_file"
    mv -f "$merged" "$local_target"
  ) 9>"$DATA_LOCK"

  local stats
  stats=$(awk -F'\t' '
    /^[0-9]{4}-[0-9]{2}-[0-9]{2}\t[0-9]+$/ { days++; total += $2 }
    END { printf "%d 天 / 共 %d 个番茄", days + 0, total + 0 }
  ' "$repo_file")
  echo "Synced pomodoro stats ($stats) -> $repo_file"
  echo "Next: cd $repo_dir && git add data/pomodoro.tsv && git commit -m 'chore(pomo): sync pomodoro history' && git push"
}

write_out() {
  printf '%s\n' "$1" > "${OUT_FILE}.tmp.$$" && mv -f "${OUT_FILE}.tmp.$$" "$OUT_FILE"
}

write_state() {
  local m="$1" st="$2" ph="$3" cyc="$4" sts="$5" pacc="$6" tsec="$7" noti="$8"
  local tmp="${STATE_FILE}.tmp.$$"
  cat <<EOF > "$tmp"
mode=${m}
status=${st}
phase=${ph}
cycle=${cyc}
start_ts=${sts}
paused_accum=${pacc}
target_secs=${tsec}
notified=${noti}
EOF
  mv -f "$tmp" "$STATE_FILE"
}

format_hms() {
  local total="$1"
  local h=$((total / 3600))
  local m=$(((total % 3600) / 60))
  local s=$((total % 60))
  printf "%02d:%02d:%02d" "$h" "$m" "$s"
}

format_ms() {
  local total="$1"
  if [ "$total" -ge 3600 ]; then
    format_hms "$total"
  else
    local m=$((total / 60))
    local s=$((total % 60))
    printf "%02d:%02d" "$m" "$s"
  fi
}

format_clock() {
  local ts="$1"
  date -d "@${ts}" +%H:%M 2>/dev/null || date +%H:%M
}

play_sound() {
  local name="$1"
  if [ -n "${SPEEDRUN_NO_SOUND:-}" ] || [ -z "$SOUND_DIR" ]; then
    return 0
  fi
  local path="${SOUND_DIR}/${name}"
  if [ -f "$path" ] && command -v pw-play >/dev/null 2>&1; then
    pw-play --volume 0.55 "$path" </dev/null >/dev/null 2>&1 &
  fi
}

notify_timer() {
  local urgency="$1"
  local frcolor="$2"
  local title="$3"
  local body="$4"
  if [ -n "${SPEEDRUN_NO_NOTIFY:-}" ]; then
    return 0
  fi
  if command -v notify-send >/dev/null 2>&1; then
    if [ "$urgency" = "critical" ]; then
      notify-send -u critical -a "Timer" \
        -h string:x-dunst-stack-tag:speedrun-timer \
        -h "string:frcolor:${frcolor}" \
        "$title" "$body" </dev/null >/dev/null 2>&1 || true
    else
      notify-send -u "$urgency" -t 4500 -a "Timer" \
        -h string:x-dunst-stack-tag:speedrun-timer \
        -h "string:frcolor:${frcolor}" \
        "$title" "$body" </dev/null >/dev/null 2>&1 || true
    fi
  fi
}

parse_duration() {
  local input="$1"
  local total=0
  if [[ "$input" =~ ^[0-9]+$ ]]; then
    total=$((10#$input * 60))
  elif [[ "$input" =~ ^([0-9]+[hHmMsS])+[0-9]*$ ]]; then
    local num=""
    local i char
    for (( i=0; i<${#input}; i++ )); do
      char="${input:$i:1}"
      case "$char" in
        [0-9]) num="${num}${char}" ;;
        h|H) total=$((total + 10#$num * 3600)); num="" ;;
        m|M) total=$((total + 10#$num * 60)); num="" ;;
        s|S) total=$((total + 10#$num)); num="" ;;
      esac
    done
    if [ -n "$num" ]; then
      total=$((total + 10#$num * 60))
    fi
  else
    echo "0"
    return 0
  fi
  echo "$total"
}

load_state() {
  mode="" status="" phase="" cycle=1 start_ts=0 paused_accum=0 target_secs=0 notified=0
  # shellcheck disable=SC1090
  . "$STATE_FILE" 2>/dev/null
}

is_active_pomo_work() {
  if [ -f "$STATE_FILE" ] && load_state; then
    if [ "$mode" = "pomodoro" ] && [ "$phase" = "work" ] && { [ "$status" = "running" ] || [ "$status" = "paused" ]; }; then
      return 0
    fi
  fi
  return 1
}

stop_ticker() {
  if [ -f "$TICKER_PID_FILE" ]; then
    local pid
    pid=$(cat "$TICKER_PID_FILE" 2>/dev/null || true)
    if [ -n "$pid" ] && [ "$pid" != "$$" ]; then
      kill "$pid" 2>/dev/null || true
    fi
    rm -f "$TICKER_PID_FILE"
  fi
}

idle_text() {
  printf "[ %s]" "$(get_today_count)"
}

render_status() {
  if [ ! -f "$STATE_FILE" ]; then
    idle_text
    return 0
  fi

  load_state || { idle_text; return 0; }
  local now="${EPOCHSECONDS}"

  if [ "$status" = "running" ]; then
    if [ "$mode" = "stopwatch" ]; then
      local elapsed=$((now - start_ts + paused_accum))
      printf "[󰐕 %s]" "$(format_hms "$elapsed")"
    elif [ "$mode" = "countdown" ]; then
      local elapsed=$((now - start_ts))
      local remaining=$((target_secs - elapsed))
      if [ "$remaining" -gt 0 ]; then
        printf "[󰍴 %s]" "$(format_hms "$remaining")"
      else
        if [ "$notified" -eq 0 ]; then
          write_state "countdown" "done" "" 1 "$start_ts" 0 0 1
          play_sound "work-done.wav"
          notify_timer "critical" "#f38ba8" \
            "󰄬 倒计时结束" \
            "设定的倒计时已完成（$(format_clock "$now")）"
        fi
        printf "[󰄬 00:00:00]"
        return 2
      fi
    elif [ "$mode" = "pomodoro" ]; then
      local elapsed=$((now - start_ts))
      local remaining=$((target_secs - elapsed))
      if [ "$remaining" -gt 0 ]; then
        if [ "$phase" = "break" ]; then
          printf "[󰅶 %s]" "$(format_ms "$remaining")"
        else
          printf "[ %s]" "$(format_ms "$remaining")"
        fi
      else
        if [ "$phase" = "work" ]; then
          local new_count end_hm
          new_count=$(increment_today_count)
          write_state "pomodoro" "running" "break" "$cycle" "$now" 0 "$POMO_BREAK_SECS" 0
          end_hm=$(format_clock $((now + POMO_BREAK_SECS)))
          play_sound "work-done.wav"
          notify_timer "critical" "#a6e3a1" \
            " 番茄完成 · 今日第 ${new_count} 个" \
            "第 ${cycle} 轮专注达成，已自动进入 5 分钟休息（→ ${end_hm} 恢复专注）"
          printf "[󰅶 %s]" "$(format_ms "$POMO_BREAK_SECS")"
        else
          local next_cycle=$((cycle + 1))
          local end_hm
          write_state "pomodoro" "running" "work" "$next_cycle" "$now" 0 "$POMO_WORK_SECS" 0
          end_hm=$(format_clock $((now + POMO_WORK_SECS)))
          play_sound "break-done.wav"
          notify_timer "critical" "#fab387" \
            " 休息结束 · 第 ${next_cycle} 轮专注开始" \
            "25 分钟番茄已自动启动（→ ${end_hm} 进入休息）"
          printf "[ %s]" "$(format_ms "$POMO_WORK_SECS")"
        fi
      fi
    else
      idle_text
    fi
  elif [ "$status" = "done" ]; then
    printf "[󰄬 00:00:00]"
  elif [ "$status" = "paused" ]; then
    if [ "$mode" = "stopwatch" ]; then
      printf "[󰏤 %s]" "$(format_hms "$paused_accum")"
    elif [ "$mode" = "countdown" ]; then
      printf "[󰏤 %s]" "$(format_hms "$target_secs")"
    elif [ "$mode" = "pomodoro" ]; then
      printf "[󰏤 %s]" "$(format_ms "$target_secs")"
    else
      idle_text
    fi
  else
    idle_text
  fi
  return 0
}

start_ticker() {
  stop_ticker
  (
    echo "$BASHPID" > "$TICKER_PID_FILE"
    while [ -f "$STATE_FILE" ]; do
      load_state || break
      [ "$status" = "running" ] || break
      out=""
      rc=0
      out=$(render_status) || rc=$?
      write_out "$out"
      [ "$rc" -eq 2 ] && break
      sleep 1
    done
    rm -f "$TICKER_PID_FILE"
  ) </dev/null >/dev/null 2>&1 &
}

cmd="${1:-}"

case "$cmd" in
  init)
    ensure_data_file
    out=$(render_status) || true
    write_out "$out"
    if [ -f "$STATE_FILE" ] && load_state && [ "$status" = "running" ]; then
      start_ticker
    fi
    ;;

  refresh)
    ensure_data_file
    if [ ! -f "$STATE_FILE" ]; then
      write_out "$(idle_text)"
    else
      load_state || { write_out "$(idle_text)"; exit 0; }
      if [ "$status" != "running" ] && [ "$status" != "paused" ] && [ "$status" != "done" ]; then
        write_out "$(idle_text)"
      fi
    fi
    ;;

  status)
    out=$(render_status) || true
    printf "%s " "$out"
    ;;

  pomodoro|pomo)
    ensure_data_file
    aborted=0
    if is_active_pomo_work; then
      aborted=1
    fi
    stop_ticker
    now="${EPOCHSECONDS}"
    write_state "pomodoro" "running" "work" 1 "$now" 0 "$POMO_WORK_SECS" 0
    write_out "[ $(format_ms "$POMO_WORK_SECS")]"
    start_ticker
    end_hm=$(format_clock $((now + POMO_WORK_SECS)))
    play_sound "start.wav"
    if [ "$aborted" -eq 1 ]; then
      notify_timer "normal" "#fab387" \
        " 番茄钟已重置 · 新专注 $(format_ms "$POMO_WORK_SECS")" \
        " 上一轮未完成番茄已作废 · 预计 ${end_hm} 进入休息"
      echo "Previous incomplete Pomodoro discarded. New 25-5 Pomodoro started (-> $end_hm)."
    else
      notify_timer "normal" "#fab387" \
        " 番茄钟开始 · 专注 $(format_ms "$POMO_WORK_SECS")" \
        "25-5 自动循环已启动 · 预计 ${end_hm} 进入休息"
      echo "25-5 Pomodoro started (-> $end_hm)."
    fi
    ;;

  heatmap|stats)
    ensure_data_file
    if command -v pomodoro-heatmap >/dev/null 2>&1; then
      pomodoro-heatmap </dev/null >/dev/null 2>&1 &
    else
      echo "Error: pomodoro-heatmap binary not found." >&2
      exit 1
    fi
    ;;

  backup)
    backup_data "${2:-$DEFAULT_REPO_DIR}"
    ;;

  run|start)
    aborted=0
    if is_active_pomo_work; then
      aborted=1
    fi
    stop_ticker
    now="${EPOCHSECONDS}"
    write_state "stopwatch" "running" "" 1 "$now" 0 0 0
    write_out "[󰐕 00:00:00]"
    start_ticker
    play_sound "start.wav"
    if [ "$aborted" -eq 1 ]; then
      notify_timer "normal" "#89b4fa" \
        "󰐊 Speedrun 开始" \
        "正向跑表已启动（$(format_clock "$now")）·  未完成番茄已作废"
    else
      notify_timer "normal" "#89b4fa" \
        "󰐊 Speedrun 开始" \
        "正向跑表已启动（$(format_clock "$now")）"
    fi
    echo "Speedrun stopwatch started."
    ;;

  pause)
    if [ -f "$STATE_FILE" ]; then
      load_state || exit 0
      if [ "$status" = "running" ]; then
        stop_ticker
        now="${EPOCHSECONDS}"
        if [ "$mode" = "stopwatch" ]; then
          paused_accum=$((now - start_ts + paused_accum))
        elif [ "$mode" = "countdown" ] || [ "$mode" = "pomodoro" ]; then
          target_secs=$((target_secs - (now - start_ts)))
          if [ "$target_secs" -lt 0 ]; then target_secs=0; fi
        fi
        write_state "$mode" "paused" "$phase" "$cycle" "$now" "$paused_accum" "$target_secs" "$notified"
        out=$(render_status) || true
        write_out "$out"
        notify_timer "low" "#9399b2" "󰏤 计时已暂停" "当前进度：${out}"
        echo "Timer paused."
      fi
    fi
    ;;

  resume)
    if [ -f "$STATE_FILE" ]; then
      load_state || exit 0
      if [ "$status" = "paused" ]; then
        now="${EPOCHSECONDS}"
        write_state "$mode" "running" "$phase" "$cycle" "$now" "$paused_accum" "$target_secs" "$notified"
        out=$(render_status) || true
        write_out "$out"
        start_ticker
        if [ "$mode" = "pomodoro" ] || [ "$mode" = "countdown" ]; then
          end_hm=$(format_clock $((now + target_secs)))
          notify_timer "low" "#89b4fa" "󰐊 计时已继续" "剩余 ${out} · 预计 ${end_hm} 结束"
        else
          notify_timer "low" "#89b4fa" "󰐊 计时已继续" "正向跑表继续计时"
        fi
        echo "Timer resumed."
      fi
    fi
    ;;

  toggle)
    if [ ! -f "$STATE_FILE" ]; then
      exec "$0" run
    fi
    load_state || { exec "$0" run; }
    if [ "$status" = "running" ]; then
      exec "$0" pause
    elif [ "$status" = "paused" ]; then
      exec "$0" resume
    else
      exec "$0" run
    fi
    ;;

  stop|reset)
    aborted=0
    if is_active_pomo_work; then
      aborted=1
    fi
    stop_ticker
    rm -f "$STATE_FILE"
    idle=$(idle_text)
    write_out "$idle"
    if [ "$aborted" -eq 1 ]; then
      notify_timer "low" "#f9e2af" \
        "󰦛 计时器已复位" \
        " 当前未完成番茄已作废 · 今日完成 $(get_today_count) 个"
    fi
    echo "Timer reset to ${idle}."
    ;;

  *)
    if [ -n "$cmd" ]; then
      secs=$(parse_duration "$cmd")
      if [ "$secs" -gt 0 ]; then
        aborted=0
        if is_active_pomo_work; then
          aborted=1
        fi
        stop_ticker
        now="${EPOCHSECONDS}"
        write_state "countdown" "running" "" 1 "$now" 0 "$secs" 0
        write_out "[󰍴 $(format_hms "$secs")]"
        start_ticker
        end_hm=$(format_clock $((now + secs)))
        play_sound "start.wav"
        if [ "$aborted" -eq 1 ]; then
          notify_timer "normal" "#74c7ec" \
            "󰔛 倒计时开始 · $(format_hms "$secs")" \
            "预计 ${end_hm} 结束 ·  未完成番茄已作废"
        else
          notify_timer "normal" "#74c7ec" \
            "󰔛 倒计时开始 · $(format_hms "$secs")" \
            "预计 ${end_hm} 结束"
        fi
        echo "Countdown timer started for $(format_hms "$secs") (-> $end_hm)."
      else
        echo "Usage: timer [run|pomodoro|pomo|pause|resume|toggle|stop|reset|heatmap|stats|backup|<duration>]"
        echo "Examples: timer pomo, timer run, timer 25m, timer stats, timer backup, timer stop"
      fi
    else
      if [ -f "$STATE_FILE" ]; then
        load_state || true
        echo "Timer mode: $mode, phase: ${phase:-none}, status: $status, today: $(get_today_count)"
      else
        echo "Timer idle ($(idle_text))."
      fi
    fi
    ;;
esac
