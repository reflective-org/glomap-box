# SPDX-License-Identifier: Apache-2.0
"""Figure and summary for MetOffice/ukca#55 from the runs written by run.sh.

(a) particle number, Aitken-only coagulation (the #54 case, factor 3 in place), by icoag; icoag = 4
    with mfppi/mfppj set (complete4 build); icoag = 5 as the current code runs it.
(b) kernel of two equal dry sulfate particles from ukca_coag_coff_v, 220 K, 50 hPa.
(c) H2SO4, the same Aitken mode with 1e8 cm-3 at the start, condensation only, by (ifuchs, idcmfp).
Writes issue2_switches.png and results.txt (final values, exit codes, byte-identity of the
suggested change for the valid settings).
"""
import csv
import filecmp
from pathlib import Path

import matplotlib.pyplot as plt
import numpy as np
from matplotlib import font_manager

HERE = Path(__file__).resolve().parent
RES = HERE / "results"
OPEN_SANS = Path.home() / "Documents/GitHub/presentations/theme/fonts/OpenSans"   # optional
C = {1: "#0072B2", 2: "#009E73", 3: "#E69F00", 4: "#D55E00", 5: "#8B8D8E"}
MODES = ("nucsol", "aitsol", "accsol", "corsol")


def rows(name):
    r = list(csv.DictReader(open(RES / f"{name}.csv")))
    return {k.strip(): np.array([float(x[k]) for x in r]) for k in r[0]}


def total_n(r):
    return sum(r[f"N_{m}_cm3"] for m in MODES)


def summary():
    lines = ["coagulation, N/N0 after 72 h (all modes)"]
    for name in [f"current_coag_icoag{i}" for i in (1, 2, 3, 4, 5)] + ["complete4_coag_icoag4"]:
        n = total_n(rows(name))
        lines.append(f"  {name:24s} {n[-1] / n[0]:.4f}")
    lines.append("condensation, after 6 h")
    for f, d in ((2, 2), (1, 1), (3, 2), (2, 3)):
        r = rows(f"current_cond_f{f}_d{d}")
        lines.append(f"  current ifuchs {f} idcmfp {d}: H2SO4 {r['H2SO4_cm3'][-1]:.3g} cm-3, "
                     f"Ddry {r['Ddry_aitsol_nm'][-1]:.3f} nm")
    lines.append("suggested change (reject build) vs current, valid settings")
    for name in [f"coag_icoag{i}" for i in (1, 2, 3)] + ["cond_f2_d2", "cond_f1_d1"]:
        same = filecmp.cmp(RES / f"current_{name}.csv", RES / f"reject_{name}.csv", shallow=False)
        lines.append(f"  {name:12s} {'byte-identical' if same else 'DIFFERENT'}")
    lines.append("exit codes")
    lines += ["  " + x for x in (RES / "exit_codes.txt").read_text().splitlines()]
    (HERE / "results.txt").write_text("\n".join(lines) + "\n")
    print("\n".join(lines))


def figure():
    if OPEN_SANS.is_dir():
        for f in OPEN_SANS.glob("OpenSans-*.ttf"):
            font_manager.fontManager.addfont(str(f))
        plt.rcParams["font.family"] = "Open Sans"
    plt.rcParams.update({"font.size": 10.5, "axes.spines.top": False, "axes.spines.right": False,
                         "axes.edgecolor": "#8B8D8E", "xtick.color": "#53585F", "ytick.color": "#53585F",
                         "text.color": "#282C2E", "axes.labelcolor": "#282C2E"})
    fig, (a, b, c) = plt.subplots(1, 3, figsize=(14, 4.3))
    runs = [(1, "current_coag_icoag1", "icoag = 1", "-"), (2, "current_coag_icoag2", "icoag = 2", "-"),
            (3, "current_coag_icoag3", "icoag = 3", "-"),
            (4, "complete4_coag_icoag4", "icoag = 4 with mfppi, mfppj set", (0, (4, 2))),
            (5, "current_coag_icoag5", "icoag = 5: no coagulation, no error", (0, (1.5, 2)))]
    for ic, name, label, ls in runs:
        r = rows(name)
        n = total_n(r)
        a.plot(r["time_h"], n / n[0], color=C[ic], lw=2.3, ls=ls, label=f"{label}  ({n[-1] / n[0]:.3f})")
    a.set_xlim(0, 72); a.set_xticks([0, 12, 24, 36, 48, 60, 72]); a.set_ylim(0, 1.05)
    a.set_xlabel("Time (h)"); a.set_ylabel("N / N₀")
    a.set_title("(a) Coagulation, Aitken mode, 50 hPa", loc="left", fontsize=11.5, fontweight="semibold")
    a.legend(frameon=False, fontsize=8.8, loc="center right")

    k = list(csv.DictReader(open(RES / "kernel_curves.csv")))
    for ic in (1, 2, 3, 4):
        sel = [x for x in k if int(x["icoag"]) == ic and x["p_Pa"].strip() == "5.00000E+03"]
        d = np.array([float(x["d_m"]) for x in sel]) * 1e9
        kk = np.array([float(x["kernel_cm3s"]) for x in sel])
        label = "icoag = 4 with mfppi, mfppj set" if ic == 4 else f"icoag = {ic}"
        b.plot(d, kk, color=C[ic], lw=2.3, ls=(0, (4, 2)) if ic == 4 else "-", label=label)
    b.set_xscale("log"); b.set_yscale("log"); b.set_xlim(10, 1000)
    b.set_xticks([10, 30, 100, 300, 1000], ["10", "30", "100", "300", "1000"])
    b.set_xlabel("Diameter of both particles (nm)"); b.set_ylabel("Kernel (cm³ per s)")
    b.set_title("(b) Kernel of two equal particles, 220 K, 50 hPa", loc="left", fontsize=11.5,
                fontweight="semibold")
    b.legend(frameon=False, fontsize=8.8, loc="upper right")

    for (f, d), ls, col, label in [((2, 2), "-", "#0072B2", "ifuchs = 2, idcmfp = 2 (UM values)"),
                                    ((1, 1), (0, (4, 2)), "#009E73", "ifuchs = 1, idcmfp = 1"),
                                    ((3, 2), (0, (1.5, 2)), "#8B8D8E", "ifuchs = 3: no condensation, no error")]:
        r = rows(f"current_cond_f{f}_d{d}")
        c.plot(r["time_h"] * 60, r["H2SO4_cm3"], color=col, lw=2.3, ls=ls, label=label)
    c.set_yscale("log"); c.set_xlim(0, 120); c.set_ylim(1e-2, 1e9); c.set_xticks([0, 30, 60, 90, 120])
    c.set_xlabel("Time (min)"); c.set_ylabel("H₂SO₄ (per cm³)")
    c.set_title("(c) Condensation, 220 K, 50 hPa", loc="left", fontsize=11.5, fontweight="semibold")
    c.legend(frameon=False, fontsize=8.8, loc="lower left")
    fig.tight_layout(w_pad=2.5)
    fig.savefig(HERE / "issue2_switches.png", dpi=170, facecolor="white")
    print(HERE / "issue2_switches.png")


if __name__ == "__main__":
    summary()
    figure()
