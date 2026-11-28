# Speedrun 计时器 dmenu 快速交互菜单
CHOICE=$(printf "󰐊 Speedrun\n󰔛 Timer 1h\n󰔛 Timer 2h\n󰔛 Timer 4h\n󰏤 Pause\n󰦛 Reset" | dmenu -i -p "Timer: " || true)

case "$CHOICE" in
  *"Speedrun"*)         speedrun-timer run ;;
  *"1h"*)               speedrun-timer 1h ;;
  *"2h"*)               speedrun-timer 2h ;;
  *"4h"*)               speedrun-timer 4h ;;
  *"Pause"*|*"Toggle"*) speedrun-timer toggle ;;
  *"Reset"*|*"Stop"*)   speedrun-timer stop ;;
  *)
    if [ -n "$CHOICE" ]; then
      speedrun-timer "$CHOICE"
    fi
    ;;
esac
