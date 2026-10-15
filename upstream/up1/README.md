# UP-1: factor of 3 in `ukca_solvecoagnucl_v` (MetOffice/ukca#54)

Test case behind https://github.com/MetOffice/ukca/issues/54.

`ukca_solvecoagnucl_v.F90:259` solves dN/dt = A·N² as `1/(1/N0 − 3·A·Δt)`; the exact solution
has no 3. This case makes the affected branch (`LOGIC1CB`: A ≠ 0, B = C = 0) run on every step
and compares the code as committed with `remove_factor3.patch` applied.

- `aitken_72h.nml`: `i_mode_setup = 1`, soluble Aitken mode only (10,000 cm⁻³, 25 nm dry,
  sulfate, σg 1.59), 220 K, 50 hPa, RH 5 %, coagulation only, 72 h, 900 s steps. All other
  modes are empty and nucleation is off, so B = C = 0.
- `remove_factor3.patch`: the suggested fix, line 259 and the header comment at line 77.
- `run.sh`: builds both versions under `work/` from the committed HEAD, runs 900 s and 60 s
  steps, and calls `plot_up1.py`, which writes `results.txt` and `up1_factor3.png`.

```sh
upstream/up1/run.sh
```

| after 72 h | as committed | without the 3 |
|---|---|---|
| N (cm⁻³) | 1,216 | 3,176 |
| N / N0 | 0.122 | 0.318 |
| dry geometric mean diameter | 50.5 nm | 36.6 nm |

Sulfate mass is the same in all runs (0.381 µg m⁻³); 60 s steps change N by less than 0.05 %.
Vendored UKCA commit 387c5bb (see `PROVENANCE.md`); on UKCA `main` (b86cab3) the line is
unchanged.

Precision: glomap-box builds with default REAL (4 bytes). `GLOMAP_BOX_REAL=8 upstream/up1/run.sh`
builds with `-fdefault-real-8` (as the UM runs); every number above is the same at the precision
shown (N after 72 h 1215.8 instead of 1215.7 cm⁻³ at 900 s).
