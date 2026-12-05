#!/usr/bin/env python3
"""
CF-SV8 轻量级电池功耗与进程耗电分析器 (零子进程派生、低开销)
用法:
  ./scripts/power-profile.py [--interval 5] [--stop-on-ac] [--duration 0] [--out-dir ~/power-logs]
结束方式:
  - 插回电源自动结束 (--stop-on-ac)
  - 或发送 SIGTERM / Ctrl+C 立即汇总生成最终报告
"""

import argparse
import csv
import glob
import os
import signal
import statistics
import sys
import time
from collections import defaultdict
from datetime import datetime
from pathlib import Path

CLK_TCK = os.sysconf(os.sysconf_names["SC_CLK_TCK"])
STOP_REQUESTED = False
STOP_REASON = "manual"


def handle_signal(signum, _frame):
    global STOP_REQUESTED, STOP_REASON
    STOP_REQUESTED = True
    STOP_REASON = f"signal({signum})"


def read_int(path: str, default=None):
    try:
        with open(path, "r", encoding="utf-8") as f:
            return int(f.read().strip())
    except Exception:
        return default


def read_str(path: str, default=""):
    try:
        with open(path, "r", encoding="utf-8") as f:
            return f.read().strip()
    except Exception:
        return default


def find_battery():
    for d in sorted(glob.glob("/sys/class/power_supply/BAT*")):
        if os.path.isdir(d):
            return d
    return None


def find_backlight():
    for d in sorted(glob.glob("/sys/class/backlight/*")):
        if os.path.isfile(os.path.join(d, "brightness")):
            return d
    return None


def find_gpu_freq_path():
    for p in sorted(glob.glob("/sys/class/drm/card*/gt_cur_freq_mhz")):
        if os.path.isfile(p):
            return p
    return None


def read_battery_sample(bat_dir: str):
    status = read_str(os.path.join(bat_dir, "status"), "Unknown")
    p_uw = read_int(os.path.join(bat_dir, "power_now"))
    if p_uw is None:
        c_ua = read_int(os.path.join(bat_dir, "current_now"))
        v_uv = read_int(os.path.join(bat_dir, "voltage_now"))
        if c_ua is not None and v_uv is not None:
            p_uw = abs(c_ua * v_uv) // 1_000_000
    e_uwh = read_int(os.path.join(bat_dir, "energy_now"))
    ef_uwh = read_int(os.path.join(bat_dir, "energy_full"))
    cap = read_int(os.path.join(bat_dir, "capacity"))
    return {
        "status": status,
        "watts": (p_uw / 1_000_000.0) if p_uw is not None else None,
        "energy_wh": (e_uwh / 1_000_000.0) if e_uwh is not None else None,
        "energy_full_wh": (ef_uwh / 1_000_000.0) if ef_uwh is not None else None,
        "capacity": cap,
    }


def read_hw_metrics(bl_dir, gpu_path):
    freqs = []
    for p in glob.glob("/sys/devices/system/cpu/cpu[0-9]*/cpufreq/scaling_cur_freq"):
        v = read_int(p)
        if v is not None:
            freqs.append(v / 1000.0)  # MHz
    cpu_mhz = (sum(freqs) / len(freqs)) if freqs else 0.0

    gpu_mhz = read_int(gpu_path, 0) if gpu_path else 0

    temps = []
    for p in glob.glob("/sys/class/thermal/thermal_zone*/temp"):
        v = read_int(p)
        if v is not None and 10000 <= v <= 120000:
            temps.append(v / 1000.0)
    max_temp_c = max(temps) if temps else 0.0

    bl_pct = None
    if bl_dir:
        cur = read_int(os.path.join(bl_dir, "brightness"))
        mx = read_int(os.path.join(bl_dir, "max_brightness"))
        if cur is not None and mx:
            bl_pct = round(cur * 100.0 / mx, 1)

    return cpu_mhz, gpu_mhz, max_temp_c, bl_pct


def normalize_comm(comm: str) -> str:
    if comm.startswith("chrome") or comm.startswith("Chrome_") or comm in ("ThreadPoolForeg", "ThreadPoolSingl", "Compositor", "VizCompositorTh"):
        return "chrome"
    if comm.startswith(".pcmanfm"):
        return "pcmanfm"
    if comm.startswith(".xdg-desktop-po"):
        return "xdg-desktop-portal"
    if comm.startswith("WebKit"):
        return "webkit"
    if comm.startswith("kworker/"):
        return "kworker"
    if comm.startswith("irq/"):
        return "irq"
    return comm


def snapshot_processes(my_pid: int):
    """返回 {pid: (group, self_ticks, child_ticks, ctxt_switches)}"""
    snap = {}
    try:
        entries = os.listdir("/proc")
    except Exception:
        return snap

    for name in entries:
        if not name.isdigit():
            continue
        pid = int(name)
        if pid == my_pid:
            continue
        try:
            with open(f"/proc/{pid}/stat", "r", encoding="utf-8") as f:
                s = f.read()
            lp = s.find("(")
            rp = s.rfind(")")
            if lp == -1 or rp == -1:
                continue
            comm = s[lp + 1 : rp]
            fields = s[rp + 2 :].split()
            utime = int(fields[11])
            stime = int(fields[12])
            cutime = int(fields[13])
            cstime = int(fields[14])

            group = normalize_comm(comm)

            ctxt = 0
            with open(f"/proc/{pid}/status", "r", encoding="utf-8") as f:
                for line in f:
                    if line.startswith("voluntary_ctxt_switches:") or line.startswith("nonvoluntary_ctxt_switches:"):
                        ctxt += int(line.split(":", 1)[1].strip())
            snap[pid] = (group, utime + stime, cutime + cstime, ctxt)
        except Exception:
            continue
    return snap


def write_report(
    report_path: Path,
    latest_link: Path,
    csv_path: Path,
    start_dt: datetime,
    elapsed_sec: float,
    start_bat: dict,
    last_bat: dict,
    watt_samples: list,
    cpu_mhz_samples: list,
    gpu_mhz_samples: list,
    temp_samples: list,
    bl_samples: list,
    peaks: list,
    proc_self_ticks: dict,
    proc_child_ticks: dict,
    proc_ctxt: dict,
    status_label: str,
):
    n = len(watt_samples)
    avg_w = statistics.mean(watt_samples) if n else 0.0
    med_w = statistics.median(watt_samples) if n else 0.0
    min_w = min(watt_samples) if n else 0.0
    max_w = max(watt_samples) if n else 0.0
    sorted_w = sorted(watt_samples)
    p90_w = sorted_w[int(0.9 * (n - 1))] if n else 0.0

    energy_avg_w = None
    delta_wh = None
    if (
        start_bat.get("energy_wh") is not None
        and last_bat.get("energy_wh") is not None
        and elapsed_sec >= 30
    ):
        delta_wh = start_bat["energy_wh"] - last_bat["energy_wh"]
        if delta_wh > 0:
            energy_avg_w = delta_wh / (elapsed_sec / 3600.0)

    eff_w = energy_avg_w if energy_avg_w is not None else avg_w
    est_hours = None
    if eff_w and eff_w > 0.5 and last_bat.get("energy_full_wh"):
        est_hours = last_bat["energy_full_wh"] / eff_w

    all_names = set(proc_self_ticks) | set(proc_child_ticks) | set(proc_ctxt)
    total_cpu_sec = sum((proc_self_ticks[k] + proc_child_ticks[k]) / CLK_TCK for k in all_names)
    total_ctxt = sum(proc_ctxt[k] for k in all_names)

    rows = []
    for k in all_names:
        self_s = proc_self_ticks[k] / CLK_TCK
        child_s = proc_child_ticks[k] / CLK_TCK
        tot_s = self_s + child_s
        ctxt = proc_ctxt[k]
        cpu_share = (tot_s / total_cpu_sec * 100.0) if total_cpu_sec > 0 else 0.0
        ctxt_share = (ctxt / total_ctxt * 100.0) if total_ctxt > 0 else 0.0
        score = 0.7 * cpu_share + 0.3 * ctxt_share
        avg_cpu_pct = (tot_s / elapsed_sec * 100.0) if elapsed_sec > 0 else 0.0
        wake_per_s = (ctxt / elapsed_sec) if elapsed_sec > 0 else 0.0
        if tot_s >= 0.05 or wake_per_s >= 2.0:
            rows.append((score, k, tot_s, self_s, child_s, avg_cpu_pct, wake_per_s, cpu_share, ctxt_share))

    rows.sort(key=lambda x: x[0], reverse=True)

    mins = elapsed_sec / 60.0
    now_str = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    lines = [
        "# CF-SV8 离电功耗与进程耗电分析报告",
        "",
        f"- **记录状态**：`{status_label}`",
        f"- **起止时间**：`{start_dt.strftime('%Y-%m-%d %H:%M:%S')}` → `{now_str}`（持续 **{mins:.1f} 分钟** / {int(elapsed_sec)} 秒，有效放电样本 `{n}` 个）",
        f"- **电量变化**：`{start_bat.get('capacity')}%` ({start_bat.get('energy_wh', 0):.2f} Wh) → `{last_bat.get('capacity')}%` ({last_bat.get('energy_wh', 0):.2f} Wh)"
        + (f"，共消耗 **{delta_wh:.2f} Wh**" if delta_wh is not None else ""),
        f"- **原始时间序列 CSV**：`{csv_path}`",
        "",
        "---",
        "",
        "## 一、整机功耗与硬件统计",
        "",
        "| 指标 | 实测数值 | 说明 |",
        "| :--- | :--- | :--- |",
        f"| **采样平均功率** | **{avg_w:.2f} W** | 所有放电周期 `BAT1/power_now` 均值 |",
        f"| **采样中位数功率** | **{med_w:.2f} W** | 消除瞬时尖峰后的典型日常功耗 |",
        f"| **P90 / 最低 / 最高功率** | `{p90_w:.2f} W` / `{min_w:.2f} W` / `{max_w:.2f} W` | 90 分位 / 最低待机 / 峰值瞬时功耗 |",
    ]
    if energy_avg_w is not None:
        lines.append(f"| **电量差真实平均功率** | **{energy_avg_w:.2f} W** | 按 `Δenergy_now / Δt` 计算，精度最高 |")
    if est_hours is not None:
        lines.append(f"| **折算满电续航** | **~{est_hours:.1f} 小时** | 按当前满电容量 {last_bat.get('energy_full_wh', 0):.2f} Wh 推算 |")
    if bl_samples:
        lines.append(f"| **屏幕平均背光亮度** | `{statistics.mean(bl_samples):.0f}%` (范围 {min(bl_samples):.0f}%~{max(bl_samples):.0f}%) | 100% 亮度比 50% 亮度通常多耗 1.5~2.5W |")
    if cpu_mhz_samples:
        lines.append(f"| **CPU 平均 / 峰值频率** | `{statistics.mean(cpu_mhz_samples):.0f} MHz` / `{max(cpu_mhz_samples):.0f} MHz` | 全核平均频率统计 |")
    if gpu_mhz_samples:
        lines.append(f"| **核显平均 / 峰值频率** | `{statistics.mean(gpu_mhz_samples):.0f} MHz` / `{max(gpu_mhz_samples):.0f} MHz` | Intel UHD 620 (`gt_cur_freq_mhz`) |")
    if temp_samples:
        lines.append(f"| **最高核心温度平均 / 峰值** | `{statistics.mean(temp_samples):.1f} °C` / `{max(temp_samples):.1f} °C` | 传感器热区最高值 |")

    lines += [
        "",
        "---",
        "",
        "## 二、最耗电进程 Top 15（按 CPU 算力 + 唤醒频次综合归因）",
        "",
        "> 说明：`综合权重 = 70% CPU时间占比 + 30% 唤醒(上下文切换)占比`。`子进程CPU` 捕获了像 `slstatus` 频繁派生短命脚本的隐藏开销。",
        "",
        "| 排名 | 进程名 | 综合耗电权重 | 累计 CPU 时间 (自身+子进程) | 平均 CPU% | 唤醒频次 (次/秒) |",
        "| :---: | :--- | :---: | :--- | :---: | :---: |",
    ]
    for idx, (score, name, tot_s, self_s, child_s, avg_cpu_pct, wake_s, cpu_sh, ctxt_sh) in enumerate(rows[:15], 1):
        detail = f"{tot_s:.1f}s ({self_s:.1f}s + {child_s:.1f}s)" if child_s >= 0.1 else f"{tot_s:.1f}s"
        lines.append(f"| {idx} | **`{name}`** | **{score:.1f}%** | {detail} | {avg_cpu_pct:.2f}% | {wake_s:.1f}/s |")

    if not rows:
        lines.append("| - | *(采样时间尚短，等待更多样本)* | - | - | - | - |")

    if peaks:
        top_peaks = sorted(peaks, key=lambda x: x[1], reverse=True)[:5]
        lines += [
            "",
            "---",
            "",
            "## 三、功耗峰值 Top 5 时间点",
            "",
            "| 时间 | 瞬时功耗 | CPU / GPU 频率 | 温度 | 亮度 | 当时最活跃进程 |",
            "| :--- | :---: | :---: | :---: | :---: | :--- |",
        ]
        for ts_str, w, cmhz, gmhz, tc, bl, top_p in top_peaks:
            bl_s = f"{bl:.0f}%" if bl is not None else "-"
            lines.append(f"| `{ts_str}` | **{w:.2f} W** | {cmhz:.0f} / {gmhz:.0f} MHz | {tc:.1f}°C | {bl_s} | `{top_p}` |")

    tmp = report_path.with_suffix(".md.tmp")
    tmp.write_text("\n".join(lines) + "\n", encoding="utf-8")
    os.replace(tmp, report_path)
    try:
        if latest_link.is_symlink() or latest_link.exists():
            latest_link.unlink()
        latest_link.symlink_to(report_path)
    except Exception:
        pass


def main():
    global STOP_REQUESTED, STOP_REASON
    parser = argparse.ArgumentParser(description="CF-SV8 轻量级电池功耗与进程耗电分析器")
    parser.add_argument("--interval", type=float, default=5.0, help="采样间隔秒数 (默认 5s)")
    parser.add_argument("--stop-on-ac", action="store_true", help="检测到插回电源时自动停止并生成最终报告")
    parser.add_argument("--duration", type=float, default=0.0, help="最长记录秒数 (0 表示不限时)")
    parser.add_argument("--out-dir", default=os.path.expanduser("~/power-logs"), help="日志与报告输出目录")
    parser.add_argument("--pid-file", default=str(Path(os.environ.get("XDG_RUNTIME_DIR") or "/tmp") / "power-profile.pid"), help="PID 文件路径")
    args = parser.parse_args()

    signal.signal(signal.SIGTERM, handle_signal)
    signal.signal(signal.SIGINT, handle_signal)

    bat_dir = find_battery()
    if not bat_dir:
        print("错误: 未找到电池设备 /sys/class/power_supply/BAT*", file=sys.stderr)
        sys.exit(1)

    bl_dir = find_backlight()
    gpu_path = find_gpu_freq_path()
    out_dir = Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    start_dt = datetime.now()
    ts_tag = start_dt.strftime("%Y%m%d_%H%M%S")
    csv_path = out_dir / f"power-{ts_tag}.csv"
    report_path = out_dir / f"power-report-{ts_tag}.md"
    latest_link = out_dir / "latest-report.md"

    my_pid = os.getpid()
    Path(args.pid_file).write_text(f"{my_pid}\n", encoding="utf-8")

    start_bat = read_battery_sample(bat_dir)
    last_bat = start_bat
    prev_snap = snapshot_processes(my_pid)

    watt_samples = []
    cpu_mhz_samples = []
    gpu_mhz_samples = []
    temp_samples = []
    bl_samples = []
    peaks = []

    proc_self_ticks = defaultdict(int)
    proc_child_ticks = defaultdict(int)
    proc_ctxt = defaultdict(int)

    t0 = time.monotonic()
    last_report_t = t0

    try:
        with open(csv_path, "w", newline="", encoding="utf-8") as cf:
            writer = csv.writer(cf)
            writer.writerow(["timestamp", "status", "watts", "capacity_pct", "energy_wh", "cpu_mhz", "gpu_mhz", "temp_c", "backlight_pct", "top_proc"])
            cf.flush()

            while not STOP_REQUESTED:
                time.sleep(args.interval)
                now_t = time.monotonic()
                elapsed = now_t - t0

                bat = read_battery_sample(bat_dir)
                if args.stop_on_ac and bat["status"] != "Discharging":
                    STOP_REASON = f"ac_plugged({bat['status']})"
                    break

                last_bat = bat
                cpu_mhz, gpu_mhz, max_temp_c, bl_pct = read_hw_metrics(bl_dir, gpu_path)
                cur_snap = snapshot_processes(my_pid)

                step_cpu = defaultdict(int)
                for pid, (group, s_t, c_t, ctxt) in cur_snap.items():
                    if pid in prev_snap and prev_snap[pid][0] == group:
                        ds = max(0, s_t - prev_snap[pid][1])
                        dc = max(0, c_t - prev_snap[pid][2])
                        dx = max(0, ctxt - prev_snap[pid][3])
                        proc_self_ticks[group] += ds
                        proc_child_ticks[group] += dc
                        proc_ctxt[group] += dx
                        step_cpu[group] += ds + dc
                prev_snap = cur_snap

                top_proc = max(step_cpu.items(), key=lambda x: x[1])[0] if step_cpu else "-"
                ts_str = datetime.now().strftime("%H:%M:%S")

                if bat["watts"] is not None and bat["watts"] > 0:
                    watt_samples.append(bat["watts"])
                    peaks.append((ts_str, bat["watts"], cpu_mhz, gpu_mhz, max_temp_c, bl_pct, top_proc))
                cpu_mhz_samples.append(cpu_mhz)
                gpu_mhz_samples.append(gpu_mhz)
                temp_samples.append(max_temp_c)
                if bl_pct is not None:
                    bl_samples.append(bl_pct)

                writer.writerow([
                    datetime.now().isoformat(timespec="seconds"),
                    bat["status"],
                    f"{bat['watts']:.3f}" if bat["watts"] is not None else "",
                    bat["capacity"] if bat["capacity"] is not None else "",
                    f"{bat['energy_wh']:.3f}" if bat["energy_wh"] is not None else "",
                    f"{cpu_mhz:.0f}",
                    f"{gpu_mhz:.0f}",
                    f"{max_temp_c:.1f}",
                    f"{bl_pct:.1f}" if bl_pct is not None else "",
                    top_proc,
                ])
                cf.flush()

                if now_t - last_report_t >= 30.0 or len(watt_samples) == 1:
                    write_report(
                        report_path, latest_link, csv_path, start_dt, elapsed,
                        start_bat, last_bat, watt_samples, cpu_mhz_samples,
                        gpu_mhz_samples, temp_samples, bl_samples, peaks,
                        proc_self_ticks, proc_child_ticks, proc_ctxt,
                        "RUNNING (实时更新中)",
                    )
                    last_report_t = now_t

                if args.duration > 0 and elapsed >= args.duration:
                    STOP_REASON = "duration_reached"
                    break
    finally:
        elapsed = time.monotonic() - t0
        write_report(
            report_path, latest_link, csv_path, start_dt, elapsed,
            start_bat, last_bat, watt_samples, cpu_mhz_samples,
            gpu_mhz_samples, temp_samples, bl_samples, peaks,
            proc_self_ticks, proc_child_ticks, proc_ctxt,
            f"FINISHED ({STOP_REASON})",
        )
        try:
            Path(args.pid_file).unlink(missing_ok=True)
        except Exception:
            pass


if __name__ == "__main__":
    main()
