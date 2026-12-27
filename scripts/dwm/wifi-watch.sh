# 事件驱动网络/Wi-Fi 状态监听守护（0% 空闲 CPU，仅在断网/连网/切网时原子刷新缓存）
# 彻底规避 slstatus 1.1 原生 wifi_essid 的 ifindex 缓存污染与 nl80211 解析缺陷
export LC_MESSAGES=C
OUT_FILE="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/slstatus-net"

get_net_status() {
  local line type dev name ssid lan_found=0 bt_found=0
  # 使用 -t 精确读取已激活连接（按 TYPE:DEVICE:NAME 输出，保留 UTF-8 中文 SSID）
  while IFS= read -r line; do
    [ -z "$line" ] && continue
    type="${line%%:*}"
    line="${line#*:}"
    dev="${line%%:*}"
    name="${line#*:}"
    name="${name//\\:/:}"

    case "$type" in
      802-11-wireless)
        # 优先取真实无线 SSID，回退到连接档案名（消除连接名与 SSID 不一致或空值问题）
        ssid=$(nmcli -g 802-11-wireless.ssid con show "$name" 2>/dev/null | head -n 1 || true)
        printf '%s\n' "${ssid:-$name}"
        return 0
        ;;
      802-3-ethernet)
        lan_found=1
        ;;
      bluetooth)
        bt_found=1
        ;;
      *)
        # 忽略 loopback / tun / bridge / docker / virbr 等虚拟网卡
        case "$dev" in
          usb* | wwan*)
            printf '%s\n' "${name:-USB}"
            return 0
            ;;
        esac
        ;;
    esac
  done < <(nmcli -t -f TYPE,DEVICE,NAME con show --active 2>/dev/null || true)

  if [ "$lan_found" -eq 1 ]; then
    printf 'LAN\n'
  elif [ "$bt_found" -eq 1 ]; then
    printf 'BT\n'
  else
    printf '✗\n'
  fi
}

update_net() {
  local val
  val=$(get_net_status 2>/dev/null || printf '✗\n')
  printf '%s\n' "$val" > "${OUT_FILE}.tmp" && mv -f "${OUT_FILE}.tmp" "$OUT_FILE"
}

# 启动时先写入初始状态（短暂等待 NetworkManager 就绪）
for _ in 1 2 3 4 5 6; do
  update_net
  [ "$(cat "$OUT_FILE" 2>/dev/null || true)" != "✗" ] && break
  sleep 0.5
done

# 持续订阅 NetworkManager 状态变更事件流（空闲时阻塞休眠，0% CPU / 0 fork）
while true; do
  nmcli monitor 2>/dev/null | while IFS= read -r event; do
    case "$event" in
      *"connected"* | *"unavailable"* | *"using connection"* | *"primary connection"* | *"Connectivity is now"* | *"Networkmanager is now"*)
        update_net
        ;;
    esac
  done
  sleep 2
done
