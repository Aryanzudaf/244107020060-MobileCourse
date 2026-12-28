#!/usr/bin/env python3
"""Render grafik performa dari hasil w11_measure.py (before/after).

Menghasilkan dua gambar:
  1. frame-timeline.png  -> panel per frame (hijau <16.67ms, kuning
     16.67-32ms, merah >32ms) untuk build before dan after.
  2. metrics-summary.png -> perbandingan rata-rata/p95/jank + metrik mesin
     Chrome (ScriptDuration, LayoutDuration, heap).

Pemakaian:
  python w11_charts.py --before before.json --after after.json --out dir_screenshot
"""
import argparse
import json
import os

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Patch

JANK = 16.67
WARN = 32.0


def frame_color(dt):
    if dt <= JANK:
        return "#2e7d32"
    if dt <= WARN:
        return "#f9a825"
    return "#c62828"


def load(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def draw_timeline(ax, data, title):
    frames = data["frames"]
    ts = [f["t"] / 1000.0 for f in frames]
    dts = [f["dt"] for f in frames]
    colors = [frame_color(d) for d in dts]
    ax.bar(ts, dts, width=0.016, color=colors, linewidth=0)
    ax.axhline(JANK, color="#555", linestyle="--", linewidth=0.9)
    ax.set_title(title, fontsize=11, loc="left")
    ax.set_ylabel("durasi frame (ms)")
    ax.set_xlabel("waktu (s)")
    ax.set_ylim(bottom=0)
    o = data.get("overall") or {}
    if o:
        ax.text(
            0.99,
            0.96,
            "avg {avg_ms} ms · p95 {p95_ms} ms · jank {jank_frames} ({jank_pct}%)".format(**o),
            transform=ax.transAxes,
            ha="right",
            va="top",
            fontsize=9,
            bbox=dict(facecolor="white", alpha=0.85, edgecolor="#ccc", boxstyle="round,pad=0.3"),
        )


def timeline_chart(before, after, out):
    fig, axes = plt.subplots(2, 1, figsize=(12, 7), sharex=False)
    draw_timeline(axes[0], before, "SEBELUM optimasi (baseline)")
    draw_timeline(axes[1], after, "SESUDAH optimasi")
    fig.suptitle("Timeline frame — skenario scroll + pencarian (Chrome, 300 item)", fontsize=13)
    handles = [
        Patch(facecolor="#2e7d32", label="sehat (≤16.67 ms)"),
        Patch(facecolor="#f9a825", label="jank (16.67–32 ms)"),
        Patch(facecolor="#c62828", label="berat (>32 ms)"),
    ]
    fig.legend(handles=handles, loc="lower center", ncol=3, frameon=False)
    fig.tight_layout(rect=(0, 0.05, 1, 1))
    fig.savefig(out, dpi=130)
    plt.close(fig)


def summary_chart(before, after, out):
    fig, axes = plt.subplots(1, 3, figsize=(13, 4.2))

    # (a) statistik frame
    keys = ["avg_ms", "p95_ms", "max_ms"]
    labels = ["rata-rata", "p95", "maks"]
    b = [before["overall"][k] for k in keys]
    a = [after["overall"][k] for k in keys]
    x = range(len(keys))
    axes[0].bar([i - 0.2 for i in x], b, width=0.4, label="sebelum", color="#90a4ae")
    axes[0].bar([i + 0.2 for i in x], a, width=0.4, label="sesudah", color="#2e7d32")
    axes[0].set_xticks(list(x))
    axes[0].set_xticklabels(labels)
    axes[0].set_ylabel("ms")
    axes[0].set_title("Statistik durasi frame")
    axes[0].legend(fontsize=9)

    # (b) jumlah frame jank
    jb = before["overall"]["jank_frames"]
    ja = after["overall"]["jank_frames"]
    axes[1].bar(["sebelum", "sesudah"], [jb, ja], color=["#90a4ae", "#2e7d32"], width=0.5)
    axes[1].set_title("Jumlah frame jank (>16.67 ms)")
    axes[1].text(0, jb, str(jb), ha="center", va="bottom")
    axes[1].text(1, ja, str(ja), ha="center", va="bottom")

    # (c) metrik mesin Chrome (delta selama skenario)
    eng_keys = ["ScriptDuration", "LayoutDuration", "RecalcStyleDuration"]
    eng_labels = ["Script", "Layout", "RecalcStyle"]
    eb = [before["engine_delta"].get(k, 0) for k in eng_keys]
    ea = [after["engine_delta"].get(k, 0) for k in eng_keys]
    x = range(len(eng_keys))
    axes[2].bar([i - 0.2 for i in x], eb, width=0.4, label="sebelum", color="#90a4ae")
    axes[2].bar([i + 0.2 for i in x], ea, width=0.4, label="sesudah", color="#2e7d32")
    axes[2].set_xticks(list(x))
    axes[2].set_xticklabels(eng_labels)
    axes[2].set_ylabel("detik")
    axes[2].set_title("Biaya mesin Chrome saat skenario")
    axes[2].legend(fontsize=9)

    fig.suptitle("Ringkasan performa sebelum vs sesudah optimasi", fontsize=13)
    fig.tight_layout(rect=(0, 0, 1, 0.94))
    fig.savefig(out, dpi=130)
    plt.close(fig)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--before", required=True)
    ap.add_argument("--after", required=True)
    ap.add_argument("--out", required=True)
    args = ap.parse_args()

    os.makedirs(args.out, exist_ok=True)
    before = load(args.before)
    after = load(args.after)

    # Nama before-profile/after-profile mengikuti istilah codelab
    # (Frame Chart: bar per frame, hijau/kuning/merah).
    for data, name in ((before, "before-profile.png"), (after, "after-profile.png")):
        fig, ax = plt.subplots(figsize=(12, 3.6))
        draw_timeline(ax, data, name.replace(".png", "").upper())
        fig.tight_layout()
        path = os.path.join(args.out, name)
        fig.savefig(path, dpi=130)
        plt.close(fig)
        print("tersimpan:", path)

    timeline_chart(before, after, os.path.join(args.out, "frame-timeline.png"))
    summary_chart(before, after, os.path.join(args.out, "metrics-summary.png"))
    print("tersimpan:", os.path.join(args.out, "frame-timeline.png"))
    print("tersimpan:", os.path.join(args.out, "metrics-summary.png"))


if __name__ == "__main__":
    main()
