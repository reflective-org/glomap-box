# SPDX-License-Identifier: Apache-2.0
"""Figure for the icondiam issue: uptake of a whole log-normal mode at the radius each option uses,
divided by the exact uptake of the mode, from icondiam_check.csv (ukca_cond_coff_v, H2SO4,
ifuchs = 2, idcmfp = 2, se = 1). Solid: 220 K, 50 hPa; dashed: 288 K, 1000 hPa."""
import csv
from pathlib import Path

import matplotlib.pyplot as plt
import numpy as np
from matplotlib import font_manager

HERE = Path(__file__).resolve().parent
OPEN_SANS = Path.home() / "Documents/GitHub/presentations/theme/fonts/OpenSans"
if OPEN_SANS.is_dir():
    for f in OPEN_SANS.glob("OpenSans-*.ttf"):
        font_manager.fontManager.addfont(str(f))
    plt.rcParams["font.family"] = "Open Sans"
plt.rcParams.update({"font.size": 10.5, "axes.spines.top": False, "axes.spines.right": False,
                     "axes.edgecolor": "#8B8D8E", "xtick.color": "#53585F", "ytick.color": "#53585F",
                     "text.color": "#282C2E", "axes.labelcolor": "#282C2E"})
rows = list(csv.DictReader(open(HERE / "results" / "icondiam_check.csv")))
MODES = [("nuc", "Nucleation mode"), ("ait", "Aitken mode"), ("acc", "Accumulation mode"), ("cor", "Coarse mode")]
RANGE = {"nuc": (1, 10), "ait": (10, 100), "acc": (100, 500), "cor": (500, 10000)}   # ddplim0/1, i_mode_setup 1
OPTS = [("median_over_exact", "icondiam = 1 (median radius)", "#8B8D8E"),
        ("coded_over_exact", "icondiam = 2 as coded: exp(½·aa²·ln²σg)", "#D55E00"),
        ("lehtinen_over_exact", "icondiam = 2 with exp(½·aa·ln²σg)", "#0072B2")]
fig, axes = plt.subplots(1, 4, figsize=(15, 4.2), sharey=True)
for ax, (m, title) in zip(axes, MODES):
    for T, ls in (("220.0", "-"), ("288.0", (0, (4, 2)))):
        sel = [r for r in rows if r["mode"] == m and r["T_K"].strip() == T]
        d = np.array([float(r["dg_nm"]) for r in sel])
        for key, label, col in OPTS:
            ax.plot(d, [float(r[key]) for r in sel], color=col, lw=2.2, ls=ls)
    s0 = [r for r in rows if r["mode"] == m][0]
    ax.axvspan(*RANGE[m], color="#F1ECE6", lw=0, zorder=0)
    ax.axhline(1, color="#282C2E", lw=1, zorder=0)
    ax.set_xscale("log"); ax.set_xlim(1, 1e4); ax.set_ylim(0.3, 1.7)
    ax.set_xticks([1, 10, 100, 1000, 10000], ["1", "10", "100", "1000", "10⁴"])
    ax.set_xlabel("Median diameter of the mode (nm)")
    ax.set_title(f"{title}\nσg {float(s0['sigma_g']):.2f}, aa {float(s0['aa']):.1f}", loc="left", fontsize=11,
                 fontweight="semibold")
axes[0].set_ylabel("Mode uptake ÷ exact")
from matplotlib.lines import Line2D
handles = [Line2D([], [], color=c, lw=2.2, label=l) for _, l, c in OPTS] + \
          [Line2D([], [], color="#53585F", lw=2.2, ls="-", label="220 K, 50 hPa"),
           Line2D([], [], color="#53585F", lw=2.2, ls=(0, (4, 2)), label="288 K, 1000 hPa"),
           plt.Rectangle((0, 0), 1, 1, color="#F1ECE6", label="the mode's size range")]
fig.legend(handles=handles, loc="lower center", ncol=6, frameon=False, fontsize=9.5, bbox_to_anchor=(0.5, -0.01))
fig.tight_layout(rect=(0, 0.08, 1, 1), w_pad=1.5)
fig.savefig(HERE / "icondiam_uptake.png", dpi=170, facecolor="white")
print(HERE / "icondiam_uptake.png")

# results.txt: the issue's table (median diameters inside each mode's size range) and the box check
import math
lines = ["mode uptake / exact, median diameters inside the mode's size range (220 K/50 hPa and 288 K/1000 hPa)",
         "mode   icondiam=1     icondiam=2 as coded   with exp(0.5*aa*ln2 sg)"]
for m, _ in MODES:
    lo, hi = RANGE[m]
    sel = [r for r in rows if r["mode"] == m and lo * 0.999 <= float(r["dg_nm"]) <= hi * 1.001]
    span = lambda k: f"{min(float(r[k]) for r in sel):.2f}-{max(float(r[k]) for r in sel):.2f}"
    lines.append(f"{m:5s}  {span('median_over_exact'):13s}  {span('coded_over_exact'):20s}  {span('lehtinen_over_exact')}")


def first_step_rate(name):
    r = list(csv.DictReader(open(HERE / "results" / f"{name}.csv")))
    a, b = ({k.strip(): float(v) for k, v in x.items()} for x in r[:2])
    return math.log(a["H2SO4_cm3"] / b["H2SO4_cm3"]) / (b["time_s"] - a["time_s"])


k1, k2, k3 = (first_step_rate(n) for n in ("box_current_icondiam1", "box_current_icondiam2", "box_fixed_icondiam2"))
lines += ["box model, Aitken mode, first-step H2SO4 uptake rate (1/s)",
          f"  icondiam=1 {k1:.5g}, icondiam=2 as coded {k2:.5g}, icondiam=2 fixed {k3:.5g}",
          f"  coded/median {k2 / k1:.3f}, coded/fixed {k2 / k3:.3f}"]
(HERE / "results.txt").write_text("\n".join(lines) + "\n")
print("\n".join(lines))
