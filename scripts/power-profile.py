#!/usr/bin/env python3
"""
轻量级离电功耗与进程耗电分析器（零轮询子进程、内存缓冲、RAPL 硬件拆解、S3 睡眠分离）
支持 systemd/udev 自动启停，也兼容手动终端运行：
  ./scripts/power-profile.py [--interval 30] [--stop-on-ac] [--out-dir ~/power-logs]
结束方式：
  - 插回外部电源自动结束（--stop-on-ac 或 systemd SIGTERM）
  - Ctrl+C / SIGTERM 立即落盘生成完整报告
"""

import argparse
import csv
import glob
import os
import pwd
import select
import signal
import statistics
import subprocess
import sys
import time
from collections import defaultdict
from datetime import datetime
from pathlib import Path

CLK_TCK = os.sysconf(os.sysconf_names["SC_CLK_TCK"])
STOP_REQUESTED = False
STOP_REASON = "manual"
WAKE_R = -1
WAKE_W = -1


def handle_signal(signum, _frame):
    global STOP_REQUESTED, STOP_REASON
    STOP_REQUESTED = True
    if signum == signal.SIGTERM:
        STOP_REASON = "ac_or_service_stop"
    elif signum == signal.SIGINT:
        STOP_REASON = "sigint"
    else:
        STOP_REASON = f"signal({signum})"


def setup_signal_wakeup():
    global WAKE_R, WAKE_W
    WAKE_R, WAKE_W = os.pipe()
    os.set_blocking(WAKE_R, False)
    os.set_blocking(WAKE_W, False)
    signal.set_wakeup_fd(WAKE_W, warn_on_full_buffer=False)
    signal.signal(signal.SIGTERM, handle_signal)
    signal.signal(signal.SIGINT, handle_signal)


def interruptible_sleep(seconds: float):
    """基于 wakeup_fd + select 的可中断睡眠：期间零唤醒，收到 SIGTERM <1ms 立即返回。"""
    if STOP_REQUESTED or seconds <= 0:
        return
    if WAKE_R < 0:
        time.sleep(seconds)
        return
    try:
        r, _, _ = select.select([WAKE_R], [], [], seconds)
        if r:
            try:
                os.read(WAKE_R, 1024)
            except BlockingIOError:
                pass
    except InterruptedError:
        pass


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


def find_cpu_temp_path():
    """优先定位真实 CPU 封装传感器（x86_pkg_temp / coretemp / k10temp），避开 acpitz 等 BIOS 固定占位值。"""
    for z in sorted(glob.glob("/sys/class/thermal/thermal_zone*")):
        ztype = read_str(os.path.join(z, "type"))
        tpath = os.path.join(z, "temp")
        if ztype == "x86_pkg_temp" and os.path.isfile(tpath):
            return tpath
    for h in sorted(glob.glob("/sys/class/hwmon/hwmon*")):
        hname = read_str(os.path.join(h, "name"))
        tpath = os.path.join(h, "temp1_input")
        if hname in ("coretemp", "k10temp", "zenpower") and os.path.isfile(tpath):
            return tpath
    return None


def discover_rapl_domains():
    """发现可读的 RAPL 域（package-0 / core / uncore / dram），无权限或不支持平台自动降级为空。"""
    domains = {}
    base = "/sys/class/powercap/intel-rapl:0"
    candidates = [base] + sorted(glob.glob(f"{base}:*"))
    for d in candidates:
        e_path = os.path.join(d, "energy_uj")
        m_path = os.path.join(d, "max_energy_range_uj")
        n_path = os.path.join(d, "name")
        if not os.path.isfile(e_path):
            continue
        val = read_int(e_path)
        if val is None:
            continue
        name = read_str(n_path, os.path.basename(d))
        if name.startswith("package"):
            key = "package"
        elif name in ("core", "uncore", "dram"):
            key = name
        else:
            continue
        max_uj = read_int(m_path, 0) or 0
        domains[key] = (e_path, max_uj)
    return domains


def read_rapl_snapshot(domains: dict):
    snap = {}
    for key, (e_path, _max_uj) in domains.items():
        val = read_int(e_path)
        if val is not None:
            snap[key] = val
    return snap


def rapl_delta_joules(prev_uj: int, cur_uj: int, max_uj: int, dt: float):
    if dt <= 0:
        return None
    if cur_uj >= prev_uj:
        diff = cur_uj - prev_uj
    elif max_uj > 0 and prev_uj <= max_uj:
        diff = (max_uj - prev_uj) + cur_uj
    else:
        return None
    joules = diff / 1_000_000.0
    # 防止 S3 唤醒或计数器重置导致的物理不可能异常尖峰（单笔记本封装功耗不可能超 120W）
    if joules / dt > 120.0:
        return None
    return joules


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
    if e_uwh is None:
        ch_uah = read_int(os.path.join(bat_dir, "charge_now"))
        v_uv = read_int(os.path.join(bat_dir, "voltage_now"))
        if ch_uah is not None and v_uv is not None:
            e_uwh = (ch_uah * v_uv) // 1_000_000
    if ef_uwh is None:
        chf_uah = read_int(os.path.join(bat_dir, "charge_full"))
        v_uv = read_int(os.path.join(bat_dir, "voltage_now"))
        if chf_uah is not None and v_uv is not None:
            ef_uwh = (chf_uah * v_uv) // 1_000_000
    cap = read_int(os.path.join(bat_dir, "capacity"))
    return {
        "status": status,
        "watts": (p_uw / 1_000_000.0) if p_uw is not None else None,
        "energy_wh": (e_uwh / 1_000_000.0) if e_uwh is not None else None,
        "energy_full_wh": (ef_uwh / 1_000_000.0) if ef_uwh is not None else None,
        "capacity": cap,
    }


def read_hw_metrics(bl_dir, gpu_path, cpu_temp_path):
    freqs = []
    for p in glob.glob("/sys/devices/system/cpu/cpu[0-9]*/cpufreq/scaling_cur_freq"):
        v = read_int(p)
        if v is not None:
            freqs.append(v / 1000.0)
    cpu_mhz = (sum(freqs) / len(freqs)) if freqs else 0.0

    gpu_mhz = read_int(gpu_path, 0) if gpu_path else 0

    cpu_temp_c = 0.0
    if cpu_temp_path:
        v = read_int(cpu_temp_path)
        if v is not None and 5000 <= v <= 125000:
            cpu_temp_c = v / 1000.0
    if cpu_temp_c == 0.0:
        temps = []
        for z in glob.glob("/sys/class/thermal/thermal_zone*"):
            if read_str(os.path.join(z, "type")) in ("acpitz", "INT3400 Thermal"):
                continue
            v = read_int(os.path.join(z, "temp"))
            if v is not None and 5000 <= v <= 125000:
                temps.append(v / 1000.0)
        cpu_temp_c = max(temps) if temps else 0.0

    bl_pct = None
    if bl_dir:
        cur = read_int(os.path.join(bl_dir, "brightness"))
        mx = read_int(os.path.join(bl_dir, "max_brightness"))
        if cur is not None and mx:
            bl_pct = round(cur * 100.0 / mx, 1)

    return cpu_mhz, gpu_mhz, cpu_temp_c, bl_pct


def strip_nix_wrapper(name: str) -> str:
    if name.startswith(".") and name.endswith("-wrapped"):
        name = name[1 : -len("-wrapped")]
    elif name.startswith(".") and "-wrapped" in name:
        name = name[1:].split("-wrapped", 1)[0]
    return name


def classify_process(pid: int, comm: str) -> str:
    """将多进程桌面应用归并至可读应用名；仅在新 PID 首次出现时调用并缓存。"""
    clean_comm = strip_nix_wrapper(comm)
    low = clean_comm.lower()

    if low.startswith("kworker/"):
        return "kworker"
    if low.startswith("irq/"):
        return "irq"
    if (
        low.startswith("firefox")
        or clean_comm in ("Isolated Web Co", "Web Content", "WebExtensions", "RDD Process", "Privileged Cont", "Socket Process")
    ):
        return "firefox"
    if (
        low in ("chrome", "chromium", "nacl_helper")
        or low.startswith("chrome_")
        or clean_comm in ("ThreadPoolForeg", "ThreadPoolSingl", "Compositor", "VizCompositorTh")
    ):
        return "google-chrome"
    if low.startswith("ayugram"):
        return "ayugram"
    if low.startswith("steam") or low in ("reaper", "pressure-vessel"):
        return "steam"
    if low.startswith("qbittorrent"):
        return "qbittorrent"
    if low.startswith("thunar"):
        return "thunar"
    if low.startswith("pcmanfm"):
        return "pcmanfm"
    if low.startswith("xdg-desktop-po"):
        return "xdg-desktop-portal"
    if low.startswith("webkit"):
        return "webkit"
    if low.startswith("qemu-system"):
        return "qemu-kvm"
    if low == "sshd" or low.startswith("sshd-"):
        return "sshd"
    if low in ("code", "code-insiders"):
        return "vscode"

    # 仅对未直接命中的用户态进程读取一次 cmdline（捕获 Electron / Python / Nix wrapper）
    try:
        with open(f"/proc/{pid}/cmdline", "rb") as f:
            raw = f.read(512)
        if raw:
            parts = [p.decode("utf-8", "ignore") for p in raw.split(b"\x00") if p]
            joined = " ".join(parts).lower()
            if parts[0].startswith("sshd:") or "sshd-session" in joined:
                return "sshd"
            if "/firefox" in joined or "firefox-bin" in joined:
                return "firefox"
            if "google-chrome" in joined or "/chrome/chrome" in joined:
                return "google-chrome"
            if "/vscode/" in joined or "/resources/app/out/" in joined or "visual-studio-code" in joined:
                return "vscode"
            if "ayugram" in joined:
                return "ayugram"
            if "/anki" in joined or "aqt" in joined:
                return "anki"
            if "steam" in joined and ("ubuntu12_" in joined or "steamwebhelper" in joined):
                return "steam"
            if "localsend" in joined:
                return "localsend"
            if "virt-manager" in joined:
                return "virt-manager"
            if "power-profile" in joined:
                return "power-profile"
            first_token = parts[0].split()[0].rstrip(":")
            exe = strip_nix_wrapper(os.path.basename(first_token))
            if exe and exe not in ("sh", "bash", "env", "python", "python3", "node", "java", "electron"):
                return exe
    except Exception:
        pass

    return clean_comm


def snapshot_processes(my_pid: int, group_cache: dict):
    """返回 {pid: (starttime, group, self_ticks, child_ticks, ctxt_switches)}"""
    snap = {}
    alive_keys = set()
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
            starttime = fields[19]

            key = (pid, starttime)
            alive_keys.add(key)
            group = group_cache.get(key)
            if group is None:
                group = classify_process(pid, comm)
                group_cache[key] = group

            ctxt = 0
            with open(f"/proc/{pid}/status", "r", encoding="utf-8") as f:
                for line in f:
                    if line.startswith("voluntary_ctxt_switches:") or line.startswith("nonvoluntary_ctxt_switches:"):
                        ctxt += int(line.split(":", 1)[1].strip())
            snap[pid] = (starttime, group, utime + stime, cutime + cstime, ctxt)
        except Exception:
            continue

    # 清理已退出进程的缓存项，保持常驻内存稳定
    if len(group_cache) > len(alive_keys) + 64:
        for k in list(group_cache.keys()):
            if k not in alive_keys:
                del group_cache[k]

    return snap


def resolve_owner(owner_name: str):
    if not owner_name or os.geteuid() != 0:
        return None
    try:
        pw = pwd.getpwnam(owner_name)
        return (pw.pw_uid, pw.pw_gid)
    except KeyError:
        return None


def safe_chown(path: Path, owner_ids):
    if owner_ids is None:
        return
    try:
        if path.is_symlink():
            os.lchown(path, owner_ids[0], owner_ids[1])
        else:
            os.chown(path, owner_ids[0], owner_ids[1])
    except Exception:
        pass


def format_duration(seconds: float) -> str:
    sec = max(0, int(round(seconds)))
    h, rem = divmod(sec, 3600)
    m, s = divmod(rem, 60)
    if h > 0:
        return f"{h}h{m:02d}m"
    if m > 0:
        return f"{m}m{s:02d}s"
    return f"{s}s"


def flush_csv(csv_path: Path, csv_header_written: bool, pending_rows: list, owner_ids):
    if not pending_rows:
        return csv_header_written
    mode = "a" if csv_header_written and csv_path.exists() else "w"
    with open(csv_path, mode, newline="", encoding="utf-8") as cf:
        writer = csv.writer(cf)
        if mode == "w":
            writer.writerow([
                "timestamp", "status", "watts", "rapl_pkg_w", "capacity_pct",
                "energy_wh", "cpu_mhz", "gpu_mhz", "temp_c", "backlight_pct", "top_proc",
            ])
        writer.writerows(pending_rows)
    pending_rows.clear()
    safe_chown(csv_path, owner_ids)
    return True


def build_top_rows(proc_self_ticks, proc_child_ticks, proc_ctxt, active_sec: float, ref_cpu_w):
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
        avg_cpu_pct = (tot_s / active_sec * 100.0) if active_sec > 0 else 0.0
        wake_per_s = (ctxt / active_sec) if active_sec > 0 else 0.0
        est_w = (score / 100.0 * ref_cpu_w) if (ref_cpu_w is not None and ref_cpu_w > 0) else None
        if tot_s >= 0.05 or wake_per_s >= 1.0:
            rows.append((score, k, tot_s, self_s, child_s, avg_cpu_pct, wake_per_s, est_w))
    rows.sort(key=lambda x: x[0], reverse=True)
    return rows


def write_report(
    report_path: Path,
    latest_link: Path,
    csv_path: Path,
    start_dt: datetime,
    active_sec: float,
    sleep_sec: float,
    sleep_count: int,
    active_wh: float,
    sleep_wh: float,
    start_bat: dict,
    last_bat: dict,
    watt_samples: list,
    rapl_joules: dict,
    rapl_active_sec: float,
    cpu_mhz_samples: list,
    gpu_mhz_samples: list,
    temp_samples: list,
    bl_samples: list,
    peaks: list,
    proc_self_ticks: dict,
    proc_child_ticks: dict,
    proc_ctxt: dict,
    status_label: str,
    owner_ids,
):
    n = len(watt_samples)
    avg_w = statistics.mean(watt_samples) if n else 0.0
    med_w = statistics.median(watt_samples) if n else 0.0
    min_w = min(watt_samples) if n else 0.0
    max_w = max(watt_samples) if n else 0.0
    sorted_w = sorted(watt_samples)
    p90_w = sorted_w[int(0.9 * (n - 1))] if n else 0.0

    total_delta_wh = None
    if start_bat.get("energy_wh") is not None and last_bat.get("energy_wh") is not None:
        d = start_bat["energy_wh"] - last_bat["energy_wh"]
        if d >= 0:
            total_delta_wh = d

    energy_avg_w = None
    if active_wh > 0 and active_sec >= 30:
        energy_avg_w = active_wh / (active_sec / 3600.0)
    elif total_delta_wh is not None and total_delta_wh > 0 and sleep_sec < 15 and active_sec >= 30:
        energy_avg_w = total_delta_wh / (active_sec / 3600.0)

    eff_w = energy_avg_w if energy_avg_w is not None else avg_w
    est_hours = None
    if eff_w and eff_w > 0.5 and last_bat.get("energy_full_wh"):
        est_hours = last_bat["energy_full_wh"] / eff_w

    rapl_pkg_w = (rapl_joules["package"] / rapl_active_sec) if ("package" in rapl_joules and rapl_active_sec >= 10) else None
    rapl_core_w = (rapl_joules["core"] / rapl_active_sec) if ("core" in rapl_joules and rapl_active_sec >= 10) else None
    rapl_gpu_w = (rapl_joules["uncore"] / rapl_active_sec) if ("uncore" in rapl_joules and rapl_active_sec >= 10) else None
    rapl_dram_w = (rapl_joules["dram"] / rapl_active_sec) if ("dram" in rapl_joules and rapl_active_sec >= 10) else None
    other_hw_w = None
    if eff_w and rapl_pkg_w is not None:
        other_hw_w = max(0.0, eff_w - rapl_pkg_w - (rapl_dram_w or 0.0))

    ref_cpu_w = rapl_pkg_w if rapl_pkg_w is not None else (eff_w * 0.45 if eff_w else None)
    rows = build_top_rows(proc_self_ticks, proc_child_ticks, proc_ctxt, active_sec, ref_cpu_w)

    now_str = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    sleep_note = (
        f"，另含合盖 S3 睡眠 **{format_duration(sleep_sec)}** ({sleep_count} 次，耗电 {sleep_wh:.2f} Wh)"
        if sleep_sec >= 15
        else ""
    )

    lines = [
        "# 离电功耗与进程耗电分析报告",
        "",
        f"- **记录状态**：`{status_label}`",
        f"- **起止时间**：`{start_dt.strftime('%Y-%m-%d %H:%M:%S')}` → `{now_str}`（活跃使用 **{format_duration(active_sec)}** / {int(active_sec)}s，有效样本 `{n}` 个{sleep_note}）",
        f"- **电量变化**：`{start_bat.get('capacity')}%` ({(start_bat.get('energy_wh') or 0.0):.2f} Wh) → `{last_bat.get('capacity')}%` ({(last_bat.get('energy_wh') or 0.0):.2f} Wh)"
        + (f"，总消耗 **{total_delta_wh:.2f} Wh**" if total_delta_wh is not None else ""),
        f"- **原始时间序列 CSV**：`{csv_path}`",
        "",
        "---",
        "",
        "## 一、整机功耗与硬件拆解",
        "",
        "| 指标 | 实测数值 | 说明 |",
        "| :--- | :--- | :--- |",
        f"| **采样平均功率** | **{avg_w:.2f} W** | 活跃放电期电池 `power_now` 均值 |",
        f"| **采样中位数功率** | **{med_w:.2f} W** | 剔除瞬时尖峰后的典型日常功耗 |",
        f"| **P90 / 最低 / 最高功率** | `{p90_w:.2f} W` / `{min_w:.2f} W` / `{max_w:.2f} W` | 90 分位 / 最低待机 / 峰值瞬时功耗 |",
    ]
    if energy_avg_w is not None:
        lines.append(f"| **电量差真实平均功率** | **{energy_avg_w:.2f} W** | 按活跃期 `Δenergy_now / Δt` 计算，精度最高 |")
    if est_hours is not None:
        lines.append(f"| **折算满电续航** | **~{est_hours:.1f} 小时** | 按当前满电容量 {(last_bat.get('energy_full_wh') or 0.0):.2f} Wh 推算 |")
    if sleep_sec >= 60 and sleep_wh >= 0:
        sleep_w = sleep_wh / (sleep_sec / 3600.0)
        lines.append(f"| **合盖 S3 睡眠待机功耗** | **{sleep_w:.2f} W** | 睡眠 {format_duration(sleep_sec)} 共耗 {sleep_wh:.2f} Wh（已与亮屏使用分离） |")
    if rapl_pkg_w is not None:
        sub_parts = []
        if rapl_core_w is not None:
            sub_parts.append(f"核心 {rapl_core_w:.2f} W")
        if rapl_gpu_w is not None:
            sub_parts.append(f"核显 {rapl_gpu_w:.2f} W")
        if rapl_dram_w is not None:
            sub_parts.append(f"内存 {rapl_dram_w:.2f} W")
        sub_str = f"（{' · '.join(sub_parts)}）" if sub_parts else ""
        lines.append(f"| **芯片封装功耗 (RAPL)** | **{rapl_pkg_w:.2f} W** | CPU+核显硬件实测{sub_str} |")
    if other_hw_w is not None:
        lines.append(f"| **屏幕 + 外设 + 主板底噪** | **{other_hw_w:.2f} W** | 整机均耗减去芯片封装与内存后的其余硬件耗电 |")
    if bl_samples:
        lines.append(f"| **屏幕平均背光亮度** | `{statistics.mean(bl_samples):.0f}%` (范围 {min(bl_samples):.0f}%~{max(bl_samples):.0f}%) | 100% 亮度比 50% 通常多耗 1.5~2.5 W |")
    if cpu_mhz_samples:
        lines.append(f"| **CPU 平均 / 峰值频率** | `{statistics.mean(cpu_mhz_samples):.0f} MHz` / `{max(cpu_mhz_samples):.0f} MHz` | 全核平均频率统计 |")
    if gpu_mhz_samples:
        lines.append(f"| **核显平均 / 峰值频率** | `{statistics.mean(gpu_mhz_samples):.0f} MHz` / `{max(gpu_mhz_samples):.0f} MHz` | Intel 核显 (`gt_cur_freq_mhz`) |")
    if temp_samples:
        lines.append(f"| **CPU 封装温度平均 / 峰值** | `{statistics.mean(temp_samples):.1f} °C` / `{max(temp_samples):.1f} °C` | 真实 CPU 封装传感器 (`x86_pkg_temp` / `coretemp`) |")

    ref_note = (
        f"估算瓦数按 RAPL 封装均耗 `{rapl_pkg_w:.2f} W` 归因分摊"
        if rapl_pkg_w is not None
        else "估算瓦数按整机活跃均耗的 CPU 占比粗估"
    )
    lines += [
        "",
        "---",
        "",
        "## 二、最耗电应用 Top 15（按 CPU 算力 + 唤醒频次归因）",
        "",
        f"> 说明：`综合权重 = 70% CPU时间占比 + 30% 唤醒(上下文切换)占比`；已自动合并多进程应用；{ref_note}（不含屏幕/Wi-Fi 固定底噪）。",
        "",
        "| 排名 | 应用 / 进程 | 耗电权重 | 估算分摊 | 累计 CPU 时间 (自身+子进程) | 平均 CPU% | 唤醒频次 |",
        "| :---: | :--- | :---: | :---: | :--- | :---: | :---: |",
    ]
    for idx, (score, name, tot_s, self_s, child_s, avg_cpu_pct, wake_s, est_w) in enumerate(rows[:15], 1):
        detail = f"{tot_s:.1f}s ({self_s:.1f}s + {child_s:.1f}s)" if child_s >= 0.1 else f"{tot_s:.1f}s"
        est_str = f"~{est_w:.2f} W" if est_w is not None else "-"
        lines.append(f"| {idx} | **`{name}`** | **{score:.1f}%** | `{est_str}` | {detail} | {avg_cpu_pct:.2f}% | {wake_s:.1f}/s |")

    if not rows:
        lines.append("| - | *(采样时间尚短，等待更多样本)* | - | - | - | - | - |")

    if peaks:
        top_peaks = sorted(peaks, key=lambda x: x[1], reverse=True)[:5]
        lines += [
            "",
            "---",
            "",
            "## 三、功耗峰值 Top 5 时间点",
            "",
            "| 时间 | 瞬时功耗 | CPU / GPU 频率 | 温度 | 亮度 | 当时最活跃应用 |",
            "| :--- | :---: | :---: | :---: | :---: | :--- |",
        ]
        for ts_str, w, cmhz, gmhz, tc, bl, top_p in top_peaks:
            bl_s = f"{bl:.0f}%" if bl is not None else "-"
            lines.append(f"| `{ts_str}` | **{w:.2f} W** | {cmhz:.0f} / {gmhz:.0f} MHz | {tc:.1f}°C | {bl_s} | `{top_p}` |")

    tmp = report_path.with_suffix(".md.tmp")
    tmp.write_text("\n".join(lines) + "\n", encoding="utf-8")
    safe_chown(tmp, owner_ids)
    os.replace(tmp, report_path)
    safe_chown(report_path, owner_ids)
    try:
        if latest_link.is_symlink() or latest_link.exists():
            latest_link.unlink()
        latest_link.symlink_to(report_path)
        safe_chown(latest_link, owner_ids)
    except Exception:
        pass

    return eff_w, rapl_pkg_w, rows


def send_dunst_summary(
    notify_user: str,
    notify_uid: int,
    notify_bin: str,
    runuser_bin: str,
    active_sec: float,
    eff_w: float,
    rapl_pkg_w,
    rows: list,
):
    if not notify_user or notify_uid is None or not notify_bin:
        return
    bus_path = f"/run/user/{notify_uid}/bus"
    if not os.path.exists(bus_path):
        return

    top_parts = [f"{r[1]} {r[0]:.0f}%" for r in rows[:3]]
    top_line = " · ".join(top_parts) if top_parts else "无显著高耗电应用"
    rapl_part = f" (芯片 {rapl_pkg_w:.1f}W)" if rapl_pkg_w is not None else ""
    title = f"离电 {format_duration(active_sec)} · 均耗 {eff_w:.1f}W{rapl_part}"
    body = f"Top 耗电：{top_line}\n终端输入 power-report 查看完整报告"

    cmd = [
        notify_bin,
        "-a", "power-profile",
        "-u", "normal",
        "-t", "8000",
        "-h", "string:x-dunst-stack-tag:power-profile",
        "-h", "string:frcolor:#a6e3a1",
        title,
        body,
    ]
    env_args = [
        f"DBUS_SESSION_BUS_ADDRESS=unix:path={bus_path}",
        "DISPLAY=:0",
        f"XDG_RUNTIME_DIR=/run/user/{notify_uid}",
    ]
    try:
        if os.geteuid() == 0 and runuser_bin:
            subprocess.run(
                [runuser_bin, "-u", notify_user, "--", "env", *env_args, *cmd],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                timeout=3,
                check=False,
            )
        else:
            env = os.environ.copy()
            env.setdefault("DBUS_SESSION_BUS_ADDRESS", f"unix:path={bus_path}")
            env.setdefault("DISPLAY", ":0")
            subprocess.run(
                cmd,
                env=env,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                timeout=3,
                check=False,
            )
    except Exception:
        pass


def main():
    global STOP_REQUESTED, STOP_REASON
    parser = argparse.ArgumentParser(description="轻量级电池功耗与进程耗电分析器")
    parser.add_argument("--interval", type=float, default=30.0, help="采样间隔秒数 (默认 30s)")
    parser.add_argument("--flush-interval", type=float, default=300.0, help="内存缓冲落盘间隔秒数 (默认 300s)")
    parser.add_argument("--min-duration", type=float, default=0.0, help="最短有效离电秒数，低于此值不生成报告 (默认 0)")
    parser.add_argument("--stop-on-ac", action="store_true", help="检测到插回电源时自动停止并生成最终报告")
    parser.add_argument("--duration", type=float, default=0.0, help="最长记录秒数 (0 表示不限时)")
    parser.add_argument("--out-dir", default=os.path.expanduser("~/power-logs"), help="日志与报告输出目录")
    parser.add_argument("--owner", default="", help="以 root 运行时将输出文件归属改给指定用户")
    parser.add_argument("--notify-user", default="", help="结束时向指定用户桌面发送 Dunst 摘要通知")
    parser.add_argument("--notify-uid", type=int, default=None, help="通知目标用户 UID")
    parser.add_argument("--notify-bin", default="", help="notify-send 可执行路径")
    parser.add_argument("--runuser-bin", default="", help="runuser 可执行路径")
    parser.add_argument(
        "--pid-file",
        default=str(Path(os.environ.get("XDG_RUNTIME_DIR") or "/tmp") / "power-profile.pid"),
        help="PID 文件路径",
    )
    args = parser.parse_args()

    setup_signal_wakeup()

    bat_dir = find_battery()
    if not bat_dir:
        print("错误: 未找到电池设备 (/sys/class/power_supply/BAT*)", file=sys.stderr)
        sys.exit(0 if args.stop_on_ac else 1)

    start_bat = read_battery_sample(bat_dir)
    if args.stop_on_ac and start_bat["status"] != "Discharging":
        sys.exit(0)

    owner_ids = resolve_owner(args.owner)
    out_dir = Path(os.path.expanduser(args.out_dir))
    out_dir.mkdir(parents=True, exist_ok=True)
    safe_chown(out_dir, owner_ids)

    start_dt = datetime.now()
    tag = start_dt.strftime("%Y%m%d_%H%M%S")
    csv_path = out_dir / f"power-{tag}.csv"
    report_path = out_dir / f"power-report-{tag}.md"
    latest_link = out_dir / "latest-report.md"

    my_pid = os.getpid()
    if args.pid_file:
        try:
            Path(args.pid_file).write_text(str(my_pid), encoding="utf-8")
        except Exception:
            pass

    bl_dir = find_backlight()
    gpu_path = find_gpu_freq_path()
    cpu_temp_path = find_cpu_temp_path()
    rapl_domains = discover_rapl_domains()

    group_cache = {}
    prev_snap = snapshot_processes(my_pid, group_cache)
    prev_rapl = read_rapl_snapshot(rapl_domains)
    last_bat = start_bat
    prev_energy_wh = start_bat.get("energy_wh")

    watt_samples = []
    cpu_mhz_samples = []
    gpu_mhz_samples = []
    temp_samples = []
    bl_samples = []
    peaks = []

    proc_self_ticks = defaultdict(int)
    proc_child_ticks = defaultdict(int)
    proc_ctxt = defaultdict(int)
    rapl_joules = defaultdict(float)
    rapl_active_sec = 0.0

    total_active_sec = 0.0
    total_sleep_sec = 0.0
    sleep_count = 0
    total_active_wh = 0.0
    total_sleep_wh = 0.0

    pending_csv = []
    csv_header_written = False
    first_flushed = False

    prev_mono = time.monotonic()
    prev_boot = time.clock_gettime(time.CLOCK_BOOTTIME)
    last_flush_mono = prev_mono
    eff_w = 0.0
    rapl_pkg_w = None
    top_rows = []

    try:
        while not STOP_REQUESTED:
            interruptible_sleep(args.interval)
            now_mono = time.monotonic()
            now_boot = time.clock_gettime(time.CLOCK_BOOTTIME)
            d_mono = max(0.0, now_mono - prev_mono)
            d_boot = max(0.0, now_boot - prev_boot)
            sleep_gap = max(0.0, d_boot - d_mono)

            bat = read_battery_sample(bat_dir)
            cur_energy_wh = bat.get("energy_wh")
            d_energy_wh = (
                max(0.0, prev_energy_wh - cur_energy_wh)
                if (prev_energy_wh is not None and cur_energy_wh is not None)
                else 0.0
            )

            # 即使此时已插电或收到终止信号，仍先结算本段活跃/睡眠能耗与进程差值
            if sleep_gap >= 15.0:
                sleep_count += 1
                total_sleep_sec += sleep_gap
                ref_w = statistics.mean(watt_samples) if watt_samples else (bat["watts"] or 5.0)
                est_active_wh = min(d_energy_wh, ref_w * (d_mono / 3600.0))
                total_active_wh += est_active_wh
                total_sleep_wh += max(0.0, d_energy_wh - est_active_wh)
                # S3 唤醒后 RAPL 硬件计数器可能清零，重置基线避免误算
                prev_rapl = read_rapl_snapshot(rapl_domains)
                step_rapl_pkg_w = None
            else:
                total_active_wh += d_energy_wh
                cur_rapl = read_rapl_snapshot(rapl_domains)
                step_rapl_pkg_w = None
                if d_mono >= 1.0 and rapl_domains:
                    valid_pkg = False
                    for key, (_e_path, max_uj) in rapl_domains.items():
                        if key in prev_rapl and key in cur_rapl:
                            dj = rapl_delta_joules(prev_rapl[key], cur_rapl[key], max_uj, d_mono)
                            if dj is not None:
                                rapl_joules[key] += dj
                                if key == "package":
                                    step_rapl_pkg_w = dj / d_mono
                                    valid_pkg = True
                    if valid_pkg:
                        rapl_active_sec += d_mono
                prev_rapl = cur_rapl

            total_active_sec += d_mono
            prev_mono = now_mono
            prev_boot = now_boot
            prev_energy_wh = cur_energy_wh

            cur_snap = snapshot_processes(my_pid, group_cache)
            step_cpu = defaultdict(int)
            for pid, (st, group, s_t, c_t, ctxt) in cur_snap.items():
                if pid in prev_snap and prev_snap[pid][0] == st:
                    ds = max(0, s_t - prev_snap[pid][2])
                    dc = max(0, c_t - prev_snap[pid][3])
                    dx = max(0, ctxt - prev_snap[pid][4])
                    proc_self_ticks[group] += ds
                    proc_child_ticks[group] += dc
                    proc_ctxt[group] += dx
                    step_cpu[group] += ds + dc
            prev_snap = cur_snap

            if args.stop_on_ac and bat["status"] != "Discharging":
                last_bat = bat
                STOP_REASON = f"ac_plugged({bat['status']})"
                break

            last_bat = bat
            cpu_mhz, gpu_mhz, max_temp_c, bl_pct = read_hw_metrics(bl_dir, gpu_path, cpu_temp_path)
            top_proc = max(step_cpu.items(), key=lambda x: x[1])[0] if step_cpu else "-"
            ts_str = datetime.now().strftime("%H:%M:%S")

            if bat["watts"] is not None and bat["watts"] > 0 and sleep_gap < 15.0:
                watt_samples.append(bat["watts"])
                peaks.append((ts_str, bat["watts"], cpu_mhz, gpu_mhz, max_temp_c, bl_pct, top_proc))
            cpu_mhz_samples.append(cpu_mhz)
            gpu_mhz_samples.append(gpu_mhz)
            temp_samples.append(max_temp_c)
            if bl_pct is not None:
                bl_samples.append(bl_pct)

            pending_csv.append([
                datetime.now().isoformat(timespec="seconds"),
                bat["status"],
                f"{bat['watts']:.3f}" if bat["watts"] is not None else "",
                f"{step_rapl_pkg_w:.3f}" if step_rapl_pkg_w is not None else "",
                bat["capacity"] if bat["capacity"] is not None else "",
                f"{bat['energy_wh']:.3f}" if bat["energy_wh"] is not None else "",
                f"{cpu_mhz:.0f}",
                f"{gpu_mhz:.0f}",
                f"{max_temp_c:.1f}",
                f"{bl_pct:.1f}" if bl_pct is not None else "",
                top_proc,
            ])

            if (
                total_active_sec >= args.min_duration
                and (not first_flushed or (now_mono - last_flush_mono >= args.flush_interval))
            ):
                csv_header_written = flush_csv(csv_path, csv_header_written, pending_csv, owner_ids)
                eff_w, rapl_pkg_w, top_rows = write_report(
                    report_path, latest_link, csv_path, start_dt,
                    total_active_sec, total_sleep_sec, sleep_count,
                    total_active_wh, total_sleep_wh, start_bat, last_bat,
                    watt_samples, rapl_joules, rapl_active_sec,
                    cpu_mhz_samples, gpu_mhz_samples, temp_samples, bl_samples,
                    peaks, proc_self_ticks, proc_child_ticks, proc_ctxt,
                    "RUNNING (自动记录中)", owner_ids,
                )
                last_flush_mono = now_mono
                first_flushed = True

            if args.duration > 0 and total_active_sec >= args.duration:
                STOP_REASON = "duration_reached"
                break
    finally:
        if total_active_sec >= args.min_duration and (watt_samples or total_active_sec >= 1.0):
            csv_header_written = flush_csv(csv_path, csv_header_written, pending_csv, owner_ids)
            eff_w, rapl_pkg_w, top_rows = write_report(
                report_path, latest_link, csv_path, start_dt,
                total_active_sec, total_sleep_sec, sleep_count,
                total_active_wh, total_sleep_wh, start_bat, last_bat,
                watt_samples, rapl_joules, rapl_active_sec,
                cpu_mhz_samples, gpu_mhz_samples, temp_samples, bl_samples,
                peaks, proc_self_ticks, proc_child_ticks, proc_ctxt,
                f"FINISHED ({STOP_REASON})", owner_ids,
            )
            if args.notify_user and args.notify_uid is not None:
                send_dunst_summary(
                    args.notify_user, args.notify_uid, args.notify_bin, args.runuser_bin,
                    total_active_sec, eff_w, rapl_pkg_w, top_rows,
                )
        if args.pid_file:
            try:
                Path(args.pid_file).unlink(missing_ok=True)
            except Exception:
                pass


if __name__ == "__main__":
    main()
