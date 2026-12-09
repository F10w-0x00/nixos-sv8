# Speedrun / Pomodoro 计时器 dmenu 快速交互菜单
CHOICE=$(printf "󰐊 Speedrun\n Pomodoro\n󰏤 Pause\n󰦛 Reset\n󰃭 Heatmap" | dmenu -i -p "Timer: " || true)

case "$CHOICE" in
  *"Speedrun"*)          speedrun-timer run ;;
  *"Pomodoro"*)          speedrun-timer pomodoro ;;
  *"Pause"*|*"Toggle"*)  speedrun-timer toggle ;;
  *"Reset"*|*"Stop"*)    speedrun-timer stop ;;
  *"Heatmap"*|*"Stats"*) speedrun-timer heatmap ;;
  *)
    if [ -n "$CHOICE" ]; then
      speedrun-timer "$CHOICE"
    fi
    ;;
esac
