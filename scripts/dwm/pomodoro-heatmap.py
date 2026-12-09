#!/usr/bin/env python3
"""Pomodoro 6-month focus dashboard & heatmap popup (GTK3 + Cairo + PangoCairo)."""

import argparse
import calendar
import datetime as dt
import math
import os
import signal
import sys
from pathlib import Path

import cairo
import gi

gi.require_version("Pango", "1.0")
gi.require_version("PangoCairo", "1.0")
from gi.repository import Pango, PangoCairo  # noqa: E402

# Catppuccin Mocha palette + warm apricot-peach 5-level heatmap gradient
BG_BASE = (0x1E / 255, 0x1E / 255, 0x2E / 255)      # #1e1e2e Base
BG_MANTLE = (0x18 / 255, 0x18 / 255, 0x25 / 255)    # #181825 Mantle (heatmap panel)
BG_CRUST = (0x11 / 255, 0x11 / 255, 0x1B / 255)     # #11111b Crust (tooltip)
CARD_BG = (0x24 / 255, 0x25 / 255, 0x37 / 255)      # Elevated KPI card
CARD_BORDER = (0x36 / 255, 0x38 / 255, 0x4E / 255)  # Subtle hairline border
PILL_BG = (0x2A / 255, 0x2B / 255, 0x3E / 255)
BADGE_PEACH_BG = (0x34 / 255, 0x29 / 255, 0x33 / 255)

TEXT_MAIN = (0xCD / 255, 0xD6 / 255, 0xF4 / 255)    # #cdd6f4 Text
TEXT_SUB = (0xBA / 255, 0xC2 / 255, 0xDE / 255)     # #bac2de Subtext1
TEXT_MUTED = (0x93 / 255, 0x99 / 255, 0xB2 / 255)   # #9399b2 Overlay2
TEXT_DIM = (0x6C / 255, 0x70 / 255, 0x86 / 255)     # #6c7086 Overlay0

ACCENT_PEACH = (0xFA / 255, 0xB3 / 255, 0x87 / 255)     # #fab387 Peach
ACCENT_GREEN = (0xA6 / 255, 0xE3 / 255, 0xA1 / 255)     # #a6e3a1 Green
ACCENT_BLUE = (0x89 / 255, 0xB4 / 255, 0xFA / 255)      # #89b4fa Blue
ACCENT_MAUVE = (0xCB / 255, 0xA6 / 255, 0xF7 / 255)     # #cba6f7 Mauve
TODAY_RING = (0xF5 / 255, 0xE0 / 255, 0xDC / 255)       # #f5e0dc Rosewater
HOVER_RING = (0xFF / 255, 0xFF / 255, 0xFF / 255)

LEVEL_COLORS = [
    (0x26 / 255, 0x27 / 255, 0x38 / 255),  # 0
    (0x5B / 255, 0x43 / 255, 0x3C / 255),  # 1-2
    (0x90 / 255, 0x67 / 255, 0x4F / 255),  # 3-4
    (0xCA / 255, 0x90 / 255, 0x67 / 255),  # 5-6
    (0xFA / 255, 0xB3 / 255, 0x87 / 255),  # 7+
]

MONTH_ABBR = [
    "", "Jan", "Feb", "Mar", "Apr", "May", "Jun",
    "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
]
WEEKDAY_EN = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
ROW_LABELS = {0: "M", 2: "W", 4: "F", 6: "S"}

MONTHS_SPAN = 6
MAX_COLS = 28  # Max ISO weeks spanned by any 6 consecutive calendar months

# Logical canvas geometry (scaled smoothly by Xft.dpi / 96; ~1467x728 @ 144 DPI on 1920x1200)
PAD_X = 26
PAD_TOP = 22
PAD_BOTTOM = 22
HEADER_H = 38
GAP_HEADER_KPI = 14
KPI_H = 68
KPI_GAP = 14
GAP_KPI_PANEL = 16

PANEL_PAD_X = 20
PANEL_PAD_TOP = 16
PANEL_PAD_BOTTOM = 16
MONTH_H = 22
DAY_W = 24
CELL = 25
GAP = 6
RADIUS = 5.5
FOOTER_GAP = 14
FOOTER_H = 22

GRID_MAX_W = MAX_COLS * CELL + (MAX_COLS - 1) * GAP
PANEL_INNER_W = DAY_W + GRID_MAX_W
PANEL_W = PANEL_INNER_W + PANEL_PAD_X * 2
PANEL_H = PANEL_PAD_TOP + MONTH_H + 7 * CELL + 6 * GAP + FOOTER_GAP + FOOTER_H + PANEL_PAD_BOTTOM

CANVAS_W = PAD_X * 2 + PANEL_W
CANVAS_H = PAD_TOP + HEADER_H + GAP_HEADER_KPI + KPI_H + GAP_KPI_PANEL + PANEL_H + PAD_BOTTOM


def default_data_path() -> Path:
    custom = os.environ.get("SPEEDRUN_DATA_DIR")
    if custom:
        return Path(custom) / "pomodoro.tsv"
    xdg = os.environ.get("XDG_DATA_HOME")
    base = Path(xdg) if xdg else Path.home() / ".local" / "share"
    return base / "speedrun-timer" / "pomodoro.tsv"


def default_pid_path() -> Path:
    rt = os.environ.get("SPEEDRUN_RUNTIME_DIR") or os.environ.get("XDG_RUNTIME_DIR")
    if not rt:
        rt = f"/run/user/{os.getuid()}"
    return Path(rt) / "speedrun-timer" / "heatmap.pid"


def load_counts(path: Path) -> dict[dt.date, int]:
    counts: dict[dt.date, int] = {}
    if not path.is_file():
        return counts
    try:
        text = path.read_text(encoding="utf-8")
    except OSError:
        return counts
    for line in text.splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split("\t")
        if len(parts) != 2:
            continue
        try:
            day = dt.date.fromisoformat(parts[0])
            cnt = int(parts[1])
        except ValueError:
            continue
        if cnt > 0:
            counts[day] = cnt
    return counts


def add_months(year: int, month: int, delta: int) -> tuple[int, int]:
    idx = (year * 12 + (month - 1)) + delta
    return divmod(idx, 12)[0], (idx % 12) + 1


def color_level(count: int) -> int:
    if count <= 0:
        return 0
    if count <= 2:
        return 1
    if count <= 4:
        return 2
    if count <= 6:
        return 3
    return 4


def format_focus_time(pomos: int) -> str:
    mins = pomos * 25
    h, m = divmod(mins, 60)
    if h == 0:
        return f"{m}m focus"
    if m == 0:
        return f"{h}h focus"
    return f"{h}h {m:02d}m focus"


def compute_streaks(counts: dict[dt.date, int], today: dt.date) -> tuple[int, int]:
    # Current active streak (tolerates 0 today before first session)
    cur = today
    if counts.get(cur, 0) <= 0:
        cur = today - dt.timedelta(days=1)
    current = 0
    while counts.get(cur, 0) > 0:
        current += 1
        cur -= dt.timedelta(days=1)

    # Best historical streak
    active_days = sorted(d for d, c in counts.items() if c > 0)
    best = 0
    run = 0
    prev: dt.date | None = None
    for d in active_days:
        if prev is not None and (d - prev).days == 1:
            run += 1
        else:
            run = 1
        if run > best:
            best = run
        prev = d
    return current, best


def rounded_rect(
    cr: cairo.Context, x: float, y: float, w: float, h: float, r: float
) -> None:
    r = min(r, w / 2.0, h / 2.0)
    cr.new_sub_path()
    cr.arc(x + w - r, y + r, r, -math.pi / 2, 0)
    cr.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
    cr.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
    cr.arc(x + r, y + r, r, math.pi, 3 * math.pi / 2)
    cr.close_path()


def measure_text(
    cr: cairo.Context,
    text: str,
    size_px: float,
    weight: Pango.Weight = Pango.Weight.NORMAL,
) -> tuple[float, float, Pango.Layout]:
    layout = PangoCairo.create_layout(cr)
    desc = Pango.FontDescription("JetBrainsMono Nerd Font")
    desc.set_absolute_size(int(round(size_px * Pango.SCALE)))
    desc.set_weight(weight)
    layout.set_font_description(desc)
    layout.set_text(text, -1)
    w, h = layout.get_pixel_size()
    return float(w), float(h), layout


def draw_text(
    cr: cairo.Context,
    text: str,
    x: float,
    y: float,
    size_px: float,
    color: tuple[float, float, float],
    weight: Pango.Weight = Pango.Weight.NORMAL,
    align_right: bool = False,
    align_center_w: float | None = None,
    valign_center_h: float | None = None,
) -> tuple[float, float]:
    w, h, layout = measure_text(cr, text, size_px, weight)
    if align_center_w is not None:
        draw_x = x + (align_center_w - w) / 2.0
    elif align_right:
        draw_x = x - w
    else:
        draw_x = x
    draw_y = y + (valign_center_h - h) / 2.0 if valign_center_h is not None else y
    cr.set_source_rgb(*color)
    cr.move_to(draw_x, draw_y)
    PangoCairo.show_layout(cr, layout)
    return w, h


def draw_pill(
    cr: cairo.Context,
    text: str,
    x: float,
    y: float,
    size_px: float,
    fg: tuple[float, float, float],
    bg: tuple[float, float, float],
    pad_x: float = 9.0,
    pad_y: float = 4.0,
    weight: Pango.Weight = Pango.Weight.MEDIUM,
    border: tuple[float, float, float] | None = None,
) -> tuple[float, float]:
    tw, th, layout = measure_text(cr, text, size_px, weight)
    pw = tw + pad_x * 2
    ph = th + pad_y * 2
    rounded_rect(cr, x, y, pw, ph, ph / 2.0)
    cr.set_source_rgb(*bg)
    cr.fill()
    if border is not None:
        rounded_rect(cr, x + 0.5, y + 0.5, pw - 1.0, ph - 1.0, ph / 2.0)
        cr.set_source_rgb(*border)
        cr.set_line_width(1.0)
        cr.stroke()
    cr.set_source_rgb(*fg)
    cr.move_to(x + pad_x, y + pad_y)
    PangoCairo.show_layout(cr, layout)
    return pw, ph


class HeatmapModel:
    def __init__(self, counts: dict[dt.date, int], today: dt.date | None = None):
        self.counts = counts
        self.today = today or dt.date.today()
        self.month_offset = 0  # 0 = latest 6-month window; negative = earlier months
        self.hovered_day: dt.date | None = None
        self.cell_rects: list[tuple[float, float, float, float, dt.date]] = []

    def window_bounds(self) -> tuple[dt.date, dt.date]:
        end_y, end_m = add_months(self.today.year, self.today.month, self.month_offset)
        start_y, start_m = add_months(end_y, end_m, -(MONTHS_SPAN - 1))
        start_date = dt.date(start_y, start_m, 1)
        last_day = calendar.monthrange(end_y, end_m)[1]
        raw_end = dt.date(end_y, end_m, last_day)
        end_date = min(raw_end, self.today) if self.month_offset >= 0 else raw_end
        return start_date, end_date

    def _draw_kpi_card(
        self,
        cr: cairo.Context,
        x: float,
        y: float,
        w: float,
        h: float,
        icon: str,
        label: str,
        value: str,
        subtext: str,
        accent: tuple[float, float, float],
    ) -> None:
        rounded_rect(cr, x, y, w, h, 10.0)
        cr.set_source_rgb(*CARD_BG)
        cr.fill()

        rounded_rect(cr, x + 0.5, y + 0.5, w - 1.0, h - 1.0, 10.0)
        cr.set_source_rgb(*CARD_BORDER)
        cr.set_line_width(1.0)
        cr.stroke()

        # Subtle left vertical accent bar
        rounded_rect(cr, x + 1.5, y + 14.0, 3.0, h - 28.0, 1.5)
        cr.set_source_rgb(*accent)
        cr.fill()

        ix = x + 16.0
        # Top row: icon + uppercase label
        icon_w, _ = draw_text(cr, icon, ix, y + 11.0, 11.5, accent)
        draw_text(
            cr,
            label,
            ix + icon_w + 7.0,
            y + 11.5,
            10.5,
            TEXT_MUTED,
            weight=Pango.Weight.SEMIBOLD,
        )

        # Bottom row: large metric value + muted secondary detail
        val_w, _ = draw_text(
            cr, value, ix, y + 32.0, 22.0, TEXT_MAIN, weight=Pango.Weight.BOLD
        )
        draw_text(
            cr,
            subtext,
            ix + val_w + 10.0,
            y + 41.0,
            11.0,
            TEXT_MUTED,
        )

    def _draw_tooltip(
        self,
        cr: cairo.Context,
        cell_x: float,
        cell_y: float,
        day: dt.date,
        cnt: int,
    ) -> None:
        wd = WEEKDAY_EN[day.weekday()]
        line1 = f"{wd}, {MONTH_ABBR[day.month]} {day.day:02d}, {day.year}"
        unit = "pomodoro" if cnt == 1 else "pomodoros"
        line2 = (
            f"\ue001 {cnt} {unit}  ·  {format_focus_time(cnt)}"
            if cnt > 0
            else "\ue001 No completed pomodoros"
        )

        w1, h1, l1 = measure_text(cr, line1, 11.0, Pango.Weight.SEMIBOLD)
        w2, h2, l2 = measure_text(cr, line2, 11.5, Pango.Weight.MEDIUM)
        pad_x, pad_y, line_gap = 12.0, 8.0, 4.0
        tip_w = max(w1, w2) + pad_x * 2
        tip_h = h1 + h2 + line_gap + pad_y * 2

        tx = cell_x + CELL / 2.0 - tip_w / 2.0
        tx = max(PAD_X + 4.0, min(tx, CANVAS_W - PAD_X - tip_w - 4.0))
        ty = cell_y - tip_h - 9.0
        if ty < PAD_TOP + HEADER_H + 6.0:
            ty = cell_y + CELL + 9.0

        # Soft drop shadow
        rounded_rect(cr, tx + 2.0, ty + 4.0, tip_w, tip_h, 8.0)
        cr.set_source_rgba(0.0, 0.0, 0.0, 0.42)
        cr.fill()

        # Pill body + border
        rounded_rect(cr, tx, ty, tip_w, tip_h, 8.0)
        cr.set_source_rgb(*BG_CRUST)
        cr.fill()

        rounded_rect(cr, tx + 0.5, ty + 0.5, tip_w - 1.0, tip_h - 1.0, 8.0)
        cr.set_source_rgb(*(ACCENT_PEACH if cnt > 0 else CARD_BORDER))
        cr.set_line_width(1.2)
        cr.stroke()

        cr.set_source_rgb(*TEXT_SUB)
        cr.move_to(tx + pad_x, ty + pad_y)
        PangoCairo.show_layout(cr, l1)

        cr.set_source_rgb(*(ACCENT_PEACH if cnt > 0 else TEXT_MUTED))
        cr.move_to(tx + pad_x, ty + pad_y + h1 + line_gap)
        PangoCairo.show_layout(cr, l2)

    def render(self, cr: cairo.Context) -> None:
        start_date, end_date = self.window_bounds()
        grid_start = start_date - dt.timedelta(days=start_date.weekday())
        grid_end = end_date + dt.timedelta(days=(6 - end_date.weekday()))
        num_cols = ((grid_end - grid_start).days // 7) + 1

        # Precompute metrics
        window_total = 0
        window_active_days = 0
        for d, c in self.counts.items():
            if start_date <= d <= end_date and c > 0:
                window_total += c
                window_active_days += 1
        today_cnt = self.counts.get(self.today, 0)
        all_total = sum(self.counts.values())
        all_active_days = sum(1 for c in self.counts.values() if c > 0)
        cur_streak, best_streak = compute_streaks(self.counts, self.today)

        # Canvas background
        cr.set_source_rgb(*BG_BASE)
        cr.rectangle(0, 0, CANVAS_W, CANVAS_H)
        cr.fill()

        # Subtle top accent bar across window
        pat = cairo.LinearGradient(PAD_X, 0, CANVAS_W - PAD_X, 0)
        pat.add_color_stop_rgba(0.0, *ACCENT_PEACH, 0.85)
        pat.add_color_stop_rgba(0.5, *ACCENT_MAUVE, 0.55)
        pat.add_color_stop_rgba(1.0, *ACCENT_BLUE, 0.45)
        cr.set_source(pat)
        cr.rectangle(0, 0, CANVAS_W, 3.0)
        cr.fill()

        # --- Header ---
        hy = PAD_TOP
        badge_size = 30.0
        rounded_rect(cr, PAD_X, hy + (HEADER_H - badge_size) / 2.0, badge_size, badge_size, 8.0)
        cr.set_source_rgb(*BADGE_PEACH_BG)
        cr.fill()
        draw_text(
            cr,
            "\ue001",
            PAD_X,
            hy + (HEADER_H - badge_size) / 2.0,
            15.0,
            ACCENT_PEACH,
            align_center_w=badge_size,
            valign_center_h=badge_size,
        )

        title_x = PAD_X + badge_size + 12.0
        title_w, _ = draw_text(
            cr,
            "Pomodoro Focus",
            title_x,
            hy,
            18.0,
            TEXT_MAIN,
            weight=Pango.Weight.BOLD,
            valign_center_h=HEADER_H,
        )

        if start_date.year == end_date.year:
            range_str = f"{MONTH_ABBR[start_date.month]} – {MONTH_ABBR[end_date.month]} {end_date.year}"
        else:
            range_str = f"{MONTH_ABBR[start_date.month]} {start_date.year} – {MONTH_ABBR[end_date.month]} {end_date.year}"
        pill_h_est = 23.0
        draw_pill(
            cr,
            range_str,
            title_x + title_w + 14.0,
            hy + (HEADER_H - pill_h_est) / 2.0,
            11.0,
            ACCENT_PEACH,
            PILL_BG,
            pad_x=10.0,
            pad_y=4.0,
            border=CARD_BORDER,
        )

        hint_text = (
            "←/→ Month   0 Latest   q Close"
            if self.month_offset != 0
            else "←/→ Month   q Close"
        )
        draw_text(
            cr,
            hint_text,
            CANVAS_W - PAD_X,
            hy,
            11.0,
            TEXT_DIM,
            align_right=True,
            valign_center_h=HEADER_H,
        )

        # --- KPI Metric Cards (4 columns) ---
        kpi_y = PAD_TOP + HEADER_H + GAP_HEADER_KPI
        card_w = (PANEL_W - KPI_GAP * 3) / 4.0
        avg_str = f"{all_total / all_active_days:.1f} / active day" if all_active_days > 0 else "no sessions yet"
        cards = [
            ("\ue001", "TODAY", str(today_cnt), format_focus_time(today_cnt), ACCENT_PEACH),
            (
                "\U000f00ed",
                "6 MONTHS",
                str(window_total),
                f"{window_total * 25 // 60}h {(window_total * 25) % 60:02d}m · {window_active_days}d",
                ACCENT_MAUVE,
            ),
            (
                "\U000f0238",
                "STREAK",
                f"{cur_streak}d",
                f"best {best_streak}d",
                ACCENT_GREEN,
            ),
            ("\U000f0128", "ALL TIME", str(all_total), avg_str, ACCENT_BLUE),
        ]
        for idx, (icon, label, val, sub, accent) in enumerate(cards):
            cx = PAD_X + idx * (card_w + KPI_GAP)
            self._draw_kpi_card(cr, cx, kpi_y, card_w, KPI_H, icon, label, val, sub, accent)

        # --- Heatmap Panel ---
        panel_x = PAD_X
        panel_y = kpi_y + KPI_H + GAP_KPI_PANEL
        rounded_rect(cr, panel_x, panel_y, PANEL_W, PANEL_H, 12.0)
        cr.set_source_rgb(*BG_MANTLE)
        cr.fill()
        rounded_rect(cr, panel_x + 0.5, panel_y + 0.5, PANEL_W - 1.0, PANEL_H - 1.0, 12.0)
        cr.set_source_rgb(*CARD_BORDER)
        cr.set_line_width(1.0)
        cr.stroke()

        actual_grid_w = num_cols * CELL + max(0, num_cols - 1) * GAP
        actual_block_w = DAY_W + actual_grid_w
        block_x0 = panel_x + PANEL_PAD_X + max(0.0, (PANEL_INNER_W - actual_block_w) / 2.0)
        grid_x0 = block_x0 + DAY_W
        month_y0 = panel_y + PANEL_PAD_TOP
        grid_y0 = month_y0 + MONTH_H

        # Month headers (Jul, Aug, Sep, Oct, Nov, Dec)
        cur_y, cur_m = start_date.year, start_date.month
        for _ in range(MONTHS_SPAN):
            first_day = dt.date(cur_y, cur_m, 1)
            col = (first_day - grid_start).days // 7
            if 0 <= col < num_cols:
                mx = grid_x0 + col * (CELL + GAP)
                draw_text(
                    cr,
                    MONTH_ABBR[cur_m],
                    mx,
                    month_y0,
                    11.5,
                    TEXT_MUTED,
                    weight=Pango.Weight.MEDIUM,
                    valign_center_h=MONTH_H - 2.0,
                )
            cur_y, cur_m = add_months(cur_y, cur_m, 1)

        # Weekday labels (M, W, F, S)
        for row, label in ROW_LABELS.items():
            cy = grid_y0 + row * (CELL + GAP)
            draw_text(
                cr,
                label,
                block_x0,
                cy,
                11.5,
                TEXT_MUTED,
                weight=Pango.Weight.MEDIUM,
                valign_center_h=CELL,
            )

        # Heatmap cells
        self.cell_rects.clear()
        hovered_geom: tuple[float, float, dt.date, int] | None = None
        for col in range(num_cols):
            for row in range(7):
                day = grid_start + dt.timedelta(days=col * 7 + row)
                if day < start_date or day > end_date:
                    continue
                cnt = self.counts.get(day, 0)
                lvl = color_level(cnt)
                x = grid_x0 + col * (CELL + GAP)
                y = grid_y0 + row * (CELL + GAP)
                self.cell_rects.append((x, y, CELL, CELL, day))

                rounded_rect(cr, x, y, CELL, CELL, RADIUS)
                cr.set_source_rgb(*LEVEL_COLORS[lvl])
                cr.fill()

                # Subtle top inner highlight on active cells for crisp depth
                if lvl >= 3:
                    rounded_rect(cr, x + 0.5, y + 0.5, CELL - 1.0, CELL - 1.0, RADIUS - 0.5)
                    cr.set_source_rgba(1.0, 1.0, 1.0, 0.12 if lvl == 4 else 0.06)
                    cr.set_line_width(1.0)
                    cr.stroke()

                if day == self.today:
                    rounded_rect(cr, x + 0.85, y + 0.85, CELL - 1.7, CELL - 1.7, RADIUS - 0.6)
                    cr.set_source_rgb(*TODAY_RING)
                    cr.set_line_width(1.7)
                    cr.stroke()

                if day == self.hovered_day:
                    rounded_rect(cr, x + 0.85, y + 0.85, CELL - 1.7, CELL - 1.7, RADIUS - 0.6)
                    cr.set_source_rgb(*HOVER_RING)
                    cr.set_line_width(1.9)
                    cr.stroke()
                    hovered_geom = (x, y, day, cnt)

        # Panel footer: hover hint / details on left, color legend on right
        footer_y = grid_y0 + 7 * CELL + 6 * GAP + FOOTER_GAP
        if self.hovered_day is not None:
            hday = self.hovered_day
            hcnt = self.counts.get(hday, 0)
            wd = WEEKDAY_EN[hday.weekday()]
            unit = "pomodoro" if hcnt == 1 else "pomodoros"
            detail = (
                f"{wd}, {MONTH_ABBR[hday.month]} {hday.day:02d}, {hday.year}  ·  \ue001 {hcnt} {unit} ({format_focus_time(hcnt)})"
                if hcnt > 0
                else f"{wd}, {MONTH_ABBR[hday.month]} {hday.day:02d}, {hday.year}  ·  No pomodoros"
            )
            draw_text(
                cr,
                detail,
                panel_x + PANEL_PAD_X,
                footer_y,
                11.5,
                ACCENT_PEACH if hcnt > 0 else TEXT_SUB,
                weight=Pango.Weight.MEDIUM,
                valign_center_h=FOOTER_H,
            )
        else:
            draw_text(
                cr,
                "Hover any day for details  ·  White outline marks today",
                panel_x + PANEL_PAD_X,
                footer_y,
                11.0,
                TEXT_DIM,
                valign_center_h=FOOTER_H,
            )

        # Right-aligned legend: Less [][][][][] More
        leg_cell = 13.0
        leg_gap = 4.0
        right_x = panel_x + PANEL_W - PANEL_PAD_X
        w_more, _ = draw_text(
            cr, "More", right_x, footer_y, 11.0, TEXT_DIM, align_right=True, valign_center_h=FOOTER_H
        )
        box_end_x = right_x - w_more - 8.0
        box_y = footer_y + (FOOTER_H - leg_cell) / 2.0
        for idx in range(len(LEVEL_COLORS) - 1, -1, -1):
            bx = box_end_x - leg_cell
            rounded_rect(cr, bx, box_y, leg_cell, leg_cell, 3.0)
            cr.set_source_rgb(*LEVEL_COLORS[idx])
            cr.fill()
            box_end_x = bx - leg_gap
        draw_text(
            cr,
            "Less",
            box_end_x - 4.0,
            footer_y,
            11.0,
            TEXT_DIM,
            align_right=True,
            valign_center_h=FOOTER_H,
        )

        # Floating hover tooltip (drawn on top)
        if hovered_geom is not None:
            self._draw_tooltip(cr, *hovered_geom)

    def hit_test(self, px: float, py: float) -> dt.date | None:
        for x, y, w, h, day in self.cell_rects:
            if x <= px <= x + w and y <= py <= y + h:
                return day
        return None


def run_gui(model: HeatmapModel) -> None:
    gi.require_version("Gdk", "3.0")
    gi.require_version("Gtk", "3.0")
    from gi.repository import Gdk, Gtk

    display = Gdk.Display.get_default()
    screen = Gdk.Screen.get_default()
    dpi = screen.get_resolution() if screen is not None else 96.0
    if dpi <= 0:
        dpi = 96.0

    ui_scale = max(1.0, dpi / 96.0)
    if display is not None:
        monitor = display.get_primary_monitor() or display.get_monitor(0)
        if monitor is not None:
            geo = monitor.get_geometry()
            max_scale_w = (geo.width * 0.88) / CANVAS_W
            max_scale_h = (geo.height * 0.86) / CANVAS_H
            ui_scale = min(ui_scale, max_scale_w, max_scale_h)
            ui_scale = max(0.8, ui_scale)

    win_w = int(round(CANVAS_W * ui_scale))
    win_h = int(round(CANVAS_H * ui_scale))

    class HeatmapWindow(Gtk.Window):
        def __init__(self) -> None:
            super().__init__(title="Pomodoro Focus")
            self.set_wmclass("pomo-heatmap", "PomoHeatmap")
            self.set_type_hint(Gdk.WindowTypeHint.DIALOG)
            self.set_resizable(False)
            self.set_default_size(win_w, win_h)

            self.area = Gtk.DrawingArea()
            self.area.set_size_request(win_w, win_h)
            self.area.add_events(
                Gdk.EventMask.POINTER_MOTION_MASK | Gdk.EventMask.LEAVE_NOTIFY_MASK
            )
            self.area.connect("draw", self.on_draw)
            self.area.connect("motion-notify-event", self.on_motion)
            self.area.connect("leave-notify-event", self.on_leave)
            self.add(self.area)

            self.connect("key-press-event", self.on_key_press)
            self.connect("destroy", Gtk.main_quit)
            self.connect("realize", self.on_realize)

        def on_realize(self, _widget: Gtk.Widget) -> None:
            disp = Gdk.Display.get_default()
            if disp is None:
                return
            mon = disp.get_primary_monitor() or disp.get_monitor(0)
            if mon is None:
                return
            geo = mon.get_geometry()
            cx = geo.x + max(0, (geo.width - win_w) // 2)
            cy = geo.y + max(0, (geo.height - win_h) // 2)
            self.move(cx, cy)

        def on_draw(self, _widget: Gtk.Widget, cr: cairo.Context) -> bool:
            cr.scale(ui_scale, ui_scale)
            model.render(cr)
            return False

        def on_motion(self, _widget: Gtk.Widget, event: Gdk.EventMotion) -> bool:
            hit = model.hit_test(event.x / ui_scale, event.y / ui_scale)
            if hit != model.hovered_day:
                model.hovered_day = hit
                self.area.queue_draw()
            return False

        def on_leave(self, _widget: Gtk.Widget, _event: Gdk.EventCrossing) -> bool:
            if model.hovered_day is not None:
                model.hovered_day = None
                self.area.queue_draw()
            return False

        def on_key_press(self, _widget: Gtk.Widget, event: Gdk.EventKey) -> bool:
            key = event.keyval
            if key in (Gdk.KEY_Escape, Gdk.KEY_q, Gdk.KEY_Q):
                self.destroy()
                return True
            if key in (Gdk.KEY_Left, Gdk.KEY_h, Gdk.KEY_H):
                model.month_offset -= 1
                model.hovered_day = None
                self.area.queue_draw()
                return True
            if key in (Gdk.KEY_Right, Gdk.KEY_l, Gdk.KEY_L):
                if model.month_offset < 0:
                    model.month_offset += 1
                    model.hovered_day = None
                    self.area.queue_draw()
                return True
            if key == Gdk.KEY_0:
                if model.month_offset != 0:
                    model.month_offset = 0
                    model.hovered_day = None
                    self.area.queue_draw()
                return True
            return False

    pid_file = default_pid_path()
    replace_existing_instance(pid_file)
    signal.signal(signal.SIGINT, lambda *_: Gtk.main_quit())
    signal.signal(signal.SIGTERM, lambda *_: Gtk.main_quit())

    try:
        win = HeatmapWindow()
        win.show_all()
        Gtk.main()
    finally:
        try:
            if pid_file.is_file() and pid_file.read_text(encoding="utf-8").strip() == str(os.getpid()):
                pid_file.unlink()
        except OSError:
            pass


def replace_existing_instance(pid_file: Path) -> None:
    pid_file.parent.mkdir(parents=True, exist_ok=True)
    if pid_file.is_file():
        try:
            old_pid = int(pid_file.read_text(encoding="utf-8").strip())
            if old_pid != os.getpid():
                os.kill(old_pid, signal.SIGTERM)
        except (ValueError, ProcessLookupError, PermissionError, OSError):
            pass
    try:
        pid_file.write_text(f"{os.getpid()}\n", encoding="utf-8")
    except OSError:
        pass


def export_png(model: HeatmapModel, out_path: Path, scale: float = 1.5) -> None:
    w = int(round(CANVAS_W * scale))
    h = int(round(CANVAS_H * scale))
    surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
    cr = cairo.Context(surface)
    cr.scale(scale, scale)
    model.render(cr)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    surface.write_to_png(str(out_path))


def make_demo_counts(today: dt.date) -> dict[dt.date, int]:
    """Deterministic realistic sample counts for offline visual verification only."""
    start_y, start_m = add_months(today.year, today.month, -(MONTHS_SPAN - 1))
    d = dt.date(start_y, start_m, 1)
    counts: dict[dt.date, int] = {}
    state = 20261208
    while d <= today:
        state = (state * 1103515245 + 12345) & 0x7FFFFFFF
        r = (state >> 16) % 100
        # Realistic cadence: lighter weekends, occasional rest days, recent sprint streak
        days_ago = (today - d).days
        if days_ago <= 8:
            val = [4, 6, 8, 5, 7, 3, 6, 8, 5][days_ago]
        elif d.weekday() >= 5 and r < 52:
            val = 0
        elif r < 24:
            val = 0
        elif r < 48:
            val = 1 + (r % 2)
        elif r < 74:
            val = 3 + (r % 2)
        elif r < 90:
            val = 5 + (r % 2)
        else:
            val = 7 + (r % 4)
        if val > 0:
            counts[d] = val
        d += dt.timedelta(days=1)
    return counts


def main() -> int:
    parser = argparse.ArgumentParser(description="Pomodoro 6-month focus heatmap viewer")
    parser.add_argument("--data", type=Path, default=default_data_path())
    parser.add_argument("--export-png", type=Path, default=None)
    parser.add_argument("--scale", type=float, default=1.5)
    parser.add_argument("--demo", action="store_true", help="Use sample counts for export preview")
    parser.add_argument("--hover-day", type=str, default=None, help="Simulate hovering YYYY-MM-DD in export")
    args = parser.parse_args()

    today = dt.date.today()
    counts = make_demo_counts(today) if args.demo else load_counts(args.data)
    model = HeatmapModel(counts, today=today)
    if args.hover_day:
        model.hovered_day = dt.date.fromisoformat(args.hover_day)

    if args.export_png is not None:
        export_png(model, args.export_png, scale=args.scale)
        return 0

    run_gui(model)
    return 0


if __name__ == "__main__":
    sys.exit(main())
