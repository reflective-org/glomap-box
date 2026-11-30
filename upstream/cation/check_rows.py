# SPDX-License-Identifier: Apache-2.0
"""Rows of the binary-molality table in src/ukca/ukca_water_content_v.F90 (read from the source),
evaluated at each salt's saturation point (25 C) and, for the chloride rows, against NaCl from its
osmotic coefficients (Robinson and Stokes 1959). Writes results/rows.txt."""
import math
import re
from pathlib import Path

HERE = Path(__file__).resolve().parent
SRC = HERE.parents[1] / "src/ukca/ukca_water_content_v.F90"
text = SRC.read_text()
Y = {}
for ic, ia, body in re.findall(r"DATA \(y\((\d),(-\d),j\),j=0,7\)/(.*?)/", text, re.S):
    Y[(int(ic), int(ia))] = [float(x) for x in re.findall(r"-?\d+\.\d*e-?\d+", body.replace("&", ""))]
mol = lambda k, aw: sum(c * aw ** i for i, c in enumerate(Y[k]))
# salt: (saturated molality, deliquescence RH, its row, the other cation's row)
SAT = {"NaCl": (6.14, 0.753, (2, -4), (3, -4)), "NH4Cl": (7.4, 0.771, (3, -4), (2, -4)),
       "(NH4)2SO4": (5.8, 0.799, (3, -2), (2, -2)), "NaNO3": (10.7, 0.743, (2, -3), (3, -3)),
       "NH4NO3": (26.6, 0.618, (3, -3), (2, -3))}
lines = ["salt        saturated m  DRH    its row          other row"]
for salt, (m, drh, own, other) in SAT.items():
    lines.append(f"{salt:11s} {m:6.2f}      {drh:.3f}  {mol(own, drh):6.2f} y{own}  {mol(other, drh):6.2f} y{other}")
MW, PHI = 0.0180153, {1: 0.936, 2: 0.983, 3: 1.045, 4: 1.116, 5: 1.192, 6: 1.271}   # NaCl, 25 C
lines.append("NaCl from osmotic coefficients vs y(2,-4) and y(3,-4)")
for m, phi in PHI.items():
    aw = math.exp(-2 * m * phi * MW)
    lines.append(f"  aw {aw:.4f}: NaCl {m:4.1f}  y(2,-4) {mol((2, -4), aw):5.2f}  y(3,-4) {mol((3, -4), aw):5.2f}")
(HERE / "results").mkdir(exist_ok=True)
(HERE / "results" / "rows.txt").write_text("\n".join(lines) + "\n")
print("\n".join(lines))
