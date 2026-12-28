#!/usr/bin/env python3
"""Uji performa Campus Notify (web) dengan Playwright + CDP Chrome.

Mengukur dua hal dari data nyata, masing-masing **per fase** agar efek
tiap optimasi bisa diisolasi:

  1. Frame timing via requestAnimationFrame -> avg/p95/max + jumlah jank.
  2. Biaya mesin Chrome via CDP Performance.getMetrics (ScriptDuration,
     LayoutDuration, RecalcStyleDuration, JSHeapUsedSize) -> diambil di
     awal dan akhir tiap fase sehingga menjadi biaya fase itu saja.

Pemakaian:
  python measure.py --url "http://127.0.0.1:8099/?demo=home&perf=300" \
      --label after --out hasil.json --shots folder_screenshot
"""
import argparse
import asyncio
import json
import os

CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"

# Dipasang sebelum halaman dimuat supaya frame pertama ikut tercatat.
INIT_JS = r"""
(() => {
  const t0 = performance.now();
  const frames = [];
  let phase = 'boot';
  let last = null;
  function loop(t) {
    if (last !== null) frames.push({ t: t - t0, dt: t - last, phase: phase });
    last = t;
    requestAnimationFrame(loop);
  }
  requestAnimationFrame(loop);
  window.__perf = { setPhase(p) { phase = p; }, frames: () => frames };
})();
"""

ENGINE_KEYS = [
    "TaskDuration",
    "ScriptDuration",
    "LayoutDuration",
    "RecalcStyleDuration",
    "JSHeapUsedSize",
]

JANK_MS = 16.67  # budget 60 FPS


def stats(frames, phase=None):
    dts = [f["dt"] for f in frames if phase is None or f["phase"] == phase]
    if not dts:
        return None
    dts.sort()
    n = len(dts)
    jank = [d for d in dts if d > JANK_MS]
    return {
        "frames": n,
        "avg_ms": round(sum(dts) / n, 2),
        "p50_ms": round(dts[n // 2], 2),
        "p95_ms": round(dts[int(n * 0.95) if n > 1 else n - 1], 2),
        "max_ms": round(dts[-1], 2),
        "jank_frames": len(jank),
        "jank_pct": round(100 * len(jank) / n, 1),
    }


async def snap(cdp):
    m = (await cdp.send("Performance.getMetrics"))["metrics"]
    return {x["name"]: x["value"] for x in m}


async def scenario(page, cdp, perf_size):
    """Skenario pemakaian nyata. Mengembalikan biaya mesin per fase."""
    per_phase_engine = {}

    async def run(name, fn):
        await page.evaluate(f"window.__perf.setPhase('{name}')")
        before = await snap(cdp)
        await fn()
        after = await snap(cdp)
        per_phase_engine[name] = {
            k: round(after.get(k, 0) - before.get(k, 0), 6) for k in ENGINE_KEYS
        }

    # Tunggu aplikasi selesai boot dan berada di beranda.
    await page.wait_for_timeout(3000)

    async def nav_list():
        await page.evaluate("window.location.hash = '#/pengumuman'")
        await page.wait_for_timeout(1500)

    async def scroll():
        await page.mouse.move(550, 800)
        for i in range(14):
            await page.mouse.wheel(0, 300 if i % 2 == 0 else -150)
            await page.wait_for_timeout(110)
        await page.wait_for_timeout(400)

    async def search():
        await page.mouse.click(550, 96)  # posisi TextField di bawah AppBar
        await page.wait_for_timeout(250)
        await page.keyboard.type("Pengumuman 12", delay=70)
        await page.wait_for_timeout(700)

    async def nav_home():
        await page.evaluate("window.location.hash = '#/'")
        await page.wait_for_timeout(1500)

    await run("nav-list", nav_list)
    await run("scroll", scroll)
    await run("search", search)
    await run("nav-home", nav_home)
    return per_phase_engine


async def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--url", required=True)
    ap.add_argument("--label", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--shots", default=None)
    ap.add_argument("--perf", type=int, default=300)
    args = ap.parse_args()

    from playwright.async_api import async_playwright

    async with async_playwright() as p:
        browser = await p.chromium.launch(
            executable_path=CHROME,
            headless=True,
            args=[
                "--enable-precise-memory-info",
                "--no-sandbox",
                "--hide-scrollbars",
                "--window-size=1100,1500",
            ],
        )
        ctx = await browser.new_context(viewport={"width": 1100, "height": 1500})
        page = await ctx.new_page()
        await page.add_init_script(INIT_JS)

        cdp = await ctx.new_cdp_session(page)
        await cdp.send("Performance.enable")

        await page.goto(args.url, wait_until="load")
        await page.wait_for_timeout(1500)

        before = await snap(cdp)

        if args.shots:
            os.makedirs(args.shots, exist_ok=True)
            await page.screenshot(path=os.path.join(args.shots, f"{args.label}-01-home.png"))

        engine_per_phase = await scenario(page, cdp, args.perf)

        if args.shots:
            # Potret daftar setelah pencarian (membuktikan ketikan masuk).
            await page.evaluate("window.location.hash = '#/pengumuman'")
            await page.wait_for_timeout(1200)
            await page.screenshot(path=os.path.join(args.shots, f"{args.label}-02-list.png"))

        frames = await page.evaluate("window.__perf.frames()")
        after = await snap(cdp)

        result = {
            "label": args.label,
            "url": args.url,
            "frames": frames,
            "overall": stats(frames),
            "per_phase": {
                ph: stats(frames, ph) for ph in sorted({f["phase"] for f in frames})
            },
            "engine_per_phase": engine_per_phase,
            "engine_delta": {
                k: round(after.get(k, 0) - before.get(k, 0), 6) for k in ENGINE_KEYS
            },
            "engine_after": {k: after.get(k) for k in ("JSHeapUsedSize", "Nodes", "Documents")},
        }

        with open(args.out, "w", encoding="utf-8") as f:
            json.dump(result, f, indent=2)

        print(json.dumps({k: result[k] for k in ("label", "overall", "per_phase", "engine_per_phase", "engine_delta")}, indent=2))
        await browser.close()


if __name__ == "__main__":
    asyncio.run(main())
