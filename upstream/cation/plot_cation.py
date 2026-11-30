# SPDX-License-Identifier: Apache-2.0
"""Figure for the Na/NH4 slot issue. (a) Binary molality from the two chloride rows of
ukca_water_content_v (y(2,-4) labelled Na+ Cl-, y(3,-4) labelled NH4+ Cl-) against water activity,
with NaCl and NH4Cl from osmotic coefficients at 25 C (Robinson and Stokes 1959) and the saturation
points. Writes results.txt and cation_slots.png.
(b) Wet/dry diameter of a pure sea-salt (NaCl) accumulation mode in glomap-box, 283 K,
1000 hPa, as committed (Na in cation slot 3) and with Na in slot 2."""
import csv, math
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
Y24 = [5.875248e1, -1.8781997e2, 2.7211377e2, -1.8458287e2, 4.153689e1]
Y34 = [-7.110541604e3, 7.217772665e4, -3.071054075e5, 7.144764216e5, -9.840230371e5, 8.03407288e5,
       -3.603924022e5, 6.856992393e4]
poly = lambda y, a: sum(c * a ** i for i, c in enumerate(y))
MW = 0.0180153
PHI = {"NaCl": {1: 0.936, 2: 0.983, 3: 1.045, 4: 1.116, 5: 1.192, 6: 1.271},
       "NH4Cl": {1: 0.922, 2: 0.918, 3: 0.919, 4: 0.920, 5: 0.922, 6: 0.925}}
SAT = {"NaCl": (6.14, 0.753), "NH4Cl": (7.4, 0.771)}
NA, NH4 = "#0072B2", "#D55E00"
fig, (a, b) = plt.subplots(1, 2, figsize=(11.5, 4.3))
aw = np.linspace(0.47, 0.97, 200)
a.plot(aw, [poly(Y24, x) for x in aw], color=NA, lw=2.3, label="row y(2,−4), labelled as NaCl")
a.plot(aw, [poly(Y34, x) for x in aw], color=NH4, lw=2.3, label="row y(3,−4), labelled as NH₄Cl")
for salt, col, mk in (("NaCl", NA, "o"), ("NH4Cl", NH4, "s")):
    pts = [(math.exp(-2 * m * p * MW), m) for m, p in PHI[salt].items()] + [SAT[salt][::-1]]
    a.plot(*zip(*pts), mk, color=col, mfc="white", mew=2, ms=7,
           label=f"{salt.replace('NH4', 'NH₄')}, Robinson & Stokes; saturation")
a.set_xlim(0.45, 1.0); a.set_ylim(0, 12)
a.set_xlabel("Water activity"); a.set_ylabel("Molality (mol per kg water)")
a.set_title("(a) The table's chloride rows", loc="left", fontsize=11.5, fontweight="semibold")
a.legend(frameon=False, fontsize=9, loc="upper right")
rhs = ["0.40", "0.45", "0.50", "0.55", "0.60", "0.65", "0.70", "0.75", "0.80", "0.85", "0.90"]
for v, col, label, ls in (("current", NH4, "as committed: Na in slot 3, NH₄Cl row used", "-"),
                          ("fixed", NA, "Na in slot 2, NaCl row used", (0, (4, 2)))):
    g = []
    for rh in rhs:
        r = {k.strip(): float(x) for k, x in next(csv.DictReader(open(HERE / "results" / f"{v}_rh{rh}.csv"))).items()}
        g.append(r["Dwet_accsol_nm"] / r["Ddry_accsol_nm"])
    b.plot([100 * float(x) for x in rhs], g, color=col, lw=2.4, ls=ls, marker="o", ms=4, label=label)
b.set_xlim(40, 90); b.set_xlabel("Relative humidity (%)"); b.set_ylabel("Wet ÷ dry diameter")
b.set_title("(b) Sea-salt mode in GLOMAP, 283 K, 1000 hPa", loc="left", fontsize=11.5, fontweight="semibold")
b.legend(frameon=False, fontsize=9, loc="upper left")
fig.tight_layout(w_pad=3)
fig.savefig(HERE / "cation_slots.png", dpi=170, facecolor="white")
print(HERE / "cation_slots.png")


# results.txt: the wet/dry diameter table (accumulation and coarse modes), and the row check
lines = ["RH    acc current  acc fixed  change   cor current  cor fixed  change"]
for rh in rhs:
    g = {}
    for v in ("current", "fixed"):
        r = {k.strip(): float(x) for k, x in next(csv.DictReader(open(HERE / "results" / f"{v}_rh{rh}.csv"))).items()}
        g[v] = (r["Dwet_accsol_nm"] / r["Ddry_accsol_nm"], r["Dwet_corsol_nm"] / r["Ddry_corsol_nm"])
    (a1, c1), (a2, c2) = g["current"], g["fixed"]
    lines.append(f"{rh}  {a1:10.3f}  {a2:9.3f}  {100 * (a1 / a2 - 1):+5.1f} %  {c1:10.3f}  {c2:9.3f}  {100 * (c1 / c2 - 1):+5.1f} %")
lines += ["", (HERE / "results" / "rows.txt").read_text()]
(HERE / "results.txt").write_text("\n".join(lines))
print("\n".join(lines))
