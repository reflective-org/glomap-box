# icoag, ifuchs and idcmfp are never range-checked (MetOffice/ukca#55)

Test case behind https://github.com/MetOffice/ukca/issues/55 (GLOMAP-JAX UP-5 and issue #26).

`ukca_coag_coff_v` and `ukca_cond_coff_v` select formulas with bare `IF (x == n)` blocks:
`icoag = 4` reads `mfppi`/`mfppj`, which only `icoag = 1` sets; `idcmfp` outside 1–2 leaves
`dcoff_cp`/`mfp_cp` unset; `icoag` outside 1–4 and `ifuchs` outside 1–2 silently switch the
process off. In the UM all three are PARAMETERs (`icoag = 1`, `ifuchs = 2`, `idcmfp = 2`).

- `coag_aitken.nml`: the #54 case (soluble Aitken mode only, 1e4 cm⁻³ at 25 nm, 220 K, 50 hPa,
  RH 5 %, coagulation only, 72 h, 900 s steps) with `icoag = @ICOAG@`.
- `cond_aitken.nml`: the same mode with 1e8 cm⁻³ H₂SO₄ at the start, condensation only, 6 h,
  60 s steps, `icondiam = 2`, with `ifuchs = @IFUCHS@`, `idcmfp = @IDCMFP@`.
- `reject_unsupported.patch`: the suggested change, an `ereport` for `icoag` outside 1–3 and
  for `ifuchs` or `idcmfp` outside 1–2 (same pattern as the `icondiam` check in `ukca_conden`).
- `complete_icoag4.patch`: sets `mfppi`/`mfppj` in the `icoag == 4` block as in `icoag == 1`.
- `kernel_curves.F90`: kernel of two equal dry sulfate particles from `ukca_coag_coff_v`, for
  `icoag` 1–4, at 220 K / 50 hPa and 288 K / 1000 hPa.
- `run.sh`: builds the committed code (release and debug), `+reject_unsupported.patch` and
  `+complete_icoag4.patch` under `work/`, runs every case, and calls `plot_issue2.py`, which
  writes `results.txt` and `issue2_switches.png`.

```sh
upstream/issue2/run.sh
```

What `results.txt` shows: `icoag = 5` and `ifuchs = 3` run to the end with no coagulation or
no condensation and exit 0; `icoag = 4` and `idcmfp = 3` stop with a floating-point trap in the
debug build; with `reject_unsupported.patch` the valid settings give byte-identical output and
the others stop with `UKCA ERROR ... Unexpected ... value`. With `complete_icoag4.patch`,
`icoag = 4` removes 99.5 % of the particles in 72 h (N/N₀ = 0.005, against 0.08–0.12 for
`icoag` 1–3) because its kernel for 25 nm particles at 50 hPa is about 1000 times the
`icoag = 1` kernel.

Precision: `GLOMAP_BOX_REAL=8 upstream/issue2/run.sh` builds with `-fdefault-real-8` (as the UM
runs); `results.txt` is unchanged.
