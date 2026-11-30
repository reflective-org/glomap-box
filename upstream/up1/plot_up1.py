# SPDX-License-Identifier: Apache-2.0
"""Figure and summary for MetOffice/ukca#54 (UP-1) from the runs written by run.sh.

Sulfate Aitken mode, 1e4 cm-3 at 25 nm dry, sigma_g 1.59 (i_mode_setup = 1), coagulation only,
72 h, 220 K, 50 hPa, RH 5 %. "native" is the code as committed, "fixed" has remove_factor3.patch.
The size distributions are the mode's log-normal from its N and dry geometric mean diameter.
Writes up1_factor3.png (the 900 s runs) and results.txt (both time steps).
"""
import csv
from pathlib import Path

import matplotlib.pyplot as plt
import numpy as np
from matplotlib import font_manager

HERE = Path(__file__).resolve().parent
OPEN_SANS = Path.home() / "Documents/GitHub/presentations/theme/fonts/OpenSans"   # optional
SIGMA = 1.59                          # sigmag of mode_ait_sol in ukca_mode_suss_4mode
RUNS = {"native": ("Code as on main:  N = 1/(1/N₀ − 3·A·Δt)", "#D55E00"),
        "fixed": ("Without the 3:  N = 1/(1/N₀ − A·Δt)", "#0072B2")}


def read(v, dt):
    rows = list(csv.DictReader(open(HERE / "results" / f"{v}_dt{dt}.csv")))
    return {k.strip(): np.array([float(r[k]) for r in rows]) for k in rows[0]}


def lognormal(d, n, dg, sg=SIGMA):
    ls = np.log10(sg)
    return n / (np.sqrt(2 * np.pi) * ls) * np.exp(-np.log10(d / dg) ** 2 / (2 * ls ** 2))


def summary():
    lines = ["run      dt (s)  N 72 h (cm-3)  N/N0     Ddry 72 h (nm)  Dwet 72 h (nm)  sulfate (ug m-3)"]
    for v in RUNS:
        for dt in (900, 60):
            r = read(v, dt)
            n = r["N_aitsol_cm3"]
            lines.append(f"{v:8s} {dt:6d}  {n[-1]:13.1f}  {n[-1] / n[0]:.4f}   {r['Ddry_aitsol_nm'][-1]:14.2f}  "
                         f"{r['Dwet_aitsol_nm'][-1]:14.2f}  {r['M_aitsol_h2so4_ugm3'][-1]:.5f}")
    (HERE / "results.txt").write_text("\n".join(lines) + "\n")
    print("\n".join(lines))


def figure():
    if OPEN_SANS.is_dir():
        for f in OPEN_SANS.glob("OpenSans-*.ttf"):
            font_manager.fontManager.addfont(str(f))
        plt.rcParams["font.family"] = "Open Sans"
    plt.rcParams.update({"font.size": 11, "axes.spines.top": False, "axes.spines.right": False,
                         "axes.edgecolor": "#8B8D8E", "axes.labelcolor": "#282C2E", "xtick.color": "#53585F",
                         "ytick.color": "#53585F", "text.color": "#282C2E"})
    data = {v: read(v, 900) for v in RUNS}
    fig, (a, b) = plt.subplots(1, 2, figsize=(10, 3.9), gridspec_kw={"width_ratios": [1.25, 1]})
    d = np.logspace(np.log10(8), np.log10(250), 400)
    s = data["native"]
    n0, dg0 = s["N_aitsol_cm3"][0], s["Ddry_aitsol_nm"][0]
    a.fill_between(d, lognormal(d, n0, dg0), color="#E1E2E3", lw=0)
    a.plot(d, lognormal(d, n0, dg0), color="#8B8D8E", lw=2, label=f"Start:  {n0:,.0f} per cm³, {dg0:.1f} nm")
    for v, (label, c) in RUNS.items():
        n, dg = data[v]["N_aitsol_cm3"][-1], data[v]["Ddry_aitsol_nm"][-1]
        a.plot(d, lognormal(d, n, dg), color=c, lw=2.4,
               label=f"72 h, {label.split(':')[0].lower()}:  {n:,.0f} per cm³, {dg:.1f} nm")
    a.set_xscale("log"); a.set_xlim(8, 250)
    a.set_xticks([10, 20, 50, 100, 200], ["10", "20", "50", "100", "200"])
    a.set_xlabel("Dry diameter (nm)"); a.set_ylabel("dN/dlog₁₀D (per cm³)")
    a.set_ylim(0, 1.42 * lognormal(dg0, n0, dg0))
    a.yaxis.set_major_formatter(plt.FuncFormatter(lambda y, _: f"{y:,.0f}"))
    a.set_title("(a) Aitken mode at the start and after 72 h", loc="left", fontsize=12, fontweight="semibold")
    a.legend(frameon=False, fontsize=9.5, loc="upper right")
    for v, (label, c) in RUNS.items():
        t, n = data[v]["time_h"], data[v]["N_aitsol_cm3"]
        b.plot(t, n / n[0], color=c, lw=2.4, label=label)
        b.annotate(f"{n[-1] / n[0]:.3f}", (t[-1], n[-1] / n[0]), xytext=(4, 0), textcoords="offset points",
                   va="center", fontsize=10, color=c)
    b.set_xlim(0, 72); b.set_xticks([0, 12, 24, 36, 48, 60, 72]); b.set_ylim(0, 1.02)
    b.set_xlabel("Time (h)"); b.set_ylabel("N / N₀")
    b.set_title("(b) Particle number", loc="left", fontsize=12, fontweight="semibold")
    b.legend(frameon=False, fontsize=9.5, loc="upper right")
    fig.tight_layout()
    fig.savefig(HERE / "up1_factor3.png", dpi=180, facecolor="white")
    print(HERE / "up1_factor3.png")


if __name__ == "__main__":
    summary()
    figure()
