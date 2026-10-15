# icondiam = 2 radius uses aa² instead of aa (MetOffice/ukca#56)

Test case behind https://github.com/MetOffice/ukca/issues/56.

With `icondiam = 2` (the UM setting, `ukca_aero_ctl.F90` `icondiam = 2`), `ukca_conden` takes each
mode's uptake at r_g·exp(½·aa²·ln²σg). With `aa` the exponent in uptake ∝ dᵃ (Fig. 1 of
Lehtinen et al. 2003), the radius that gives the mode's uptake is r_g·exp(½·aa·ln²σg); the
paper's own numbers (condensation sink diameter 1.62 × median for σg 2.0 in the free-molecular
regime) match the second form.

- `icondiam_check.F90`: integrates `ukca_cond_coff_v` over each log-normal mode (401 points,
  ±7 σ) for the exact uptake, and compares `cc` at the median radius, the coded radius and the
  corrected one. H2SO4, `ifuchs = 2`, `idcmfp = 2`, `se = 1`; 220 K / 50 hPa and 288 K / 1000 hPa;
  the four soluble modes of `i_mode_setup = 1`.
- `box_uptake.nml`: Aitken mode 1e4 cm⁻³ at 25 nm, 1e8 cm⁻³ H2SO4, 220 K, 50 hPa, RH 5 %,
  condensation only, 1 s steps, `icondiam = @ICONDIAM@`; the first-step uptake rate is compared.
- `fix_icondiam.patch`: the suggested change (formula and the two swapped regime comments).
- `run.sh`: builds the committed code and the patched code under `work/`, runs the driver and
  the box cases, and calls `plot_icondiam.py` (writes `results.txt`, `icondiam_uptake.png`).

```sh
upstream/icondiam/run.sh
```

Result: the nucleation and Aitken modes take up 1.41–1.54 times the exact uptake of their size
distribution with the coded radius, 0.98–1.05 with the corrected one, and 0.65–0.73 with the
median radius (`icondiam = 1`). The box model gives the same ratios (2.171 and 1.443).

Precision: `GLOMAP_BOX_REAL=8 upstream/icondiam/run.sh` builds with `-fdefault-real-8` (as the UM
runs); the table is unchanged and the box ratios are 2.171 and 1.444 (1.443 here).
