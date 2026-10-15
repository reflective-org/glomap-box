# Na and NH4 cation slots swapped (MetOffice/ukca#57)

Test case behind https://github.com/MetOffice/ukca/issues/57 (GLOMAP-JAX issue #24).

`ukca_volume_mode` puts NH4 in cation slot 2 and Na in slot 3 (and `ukca_water_content_v`
documents that order), but the binary-molality table in `ukca_water_content_v` has the Na salts
in row 2 and the NH4 salts in row 3. Sea salt is therefore computed with the NH4Cl row.

- `check_rows.py`: reads the table from `src/ukca/ukca_water_content_v.F90` and evaluates each
  row at the salts' saturation points (25 °C) and the chloride rows against NaCl from its osmotic
  coefficients: every row matches its own label, not the slot the caller puts it in.
- `seasalt.nml`: `i_mode_setup = 1`, pure NaCl accumulation (200 nm) and coarse (1.5 µm) soluble
  modes, 283 K, 1000 hPa, all processes off; one step gives the wet size at `RH = @RH@`.
- `fix_cation_slots.patch`: the suggested change (Na to slot 2, NH4 to slot 3, ion-order comment).
- `run.sh`: runs `check_rows.py`, builds the committed and patched code under `work/`, runs
  RH 0.40–0.90 in both, and calls `plot_cation.py` (writes `results.txt`, `cation_slots.png`).

```sh
upstream/cation/run.sh
```

Result: as committed, sea-salt wet diameters are 4.8–11.7 % smaller at RH 50–90 % (14–31 % less
wet volume), the same for both modes. GLOMAP caps the RH used here at 90 %.

Precision: `GLOMAP_BOX_REAL=8 upstream/cation/run.sh` builds with `-fdefault-real-8` (as the UM
runs); wet/dry ratios move by at most 0.002 (1.476 at RH 60 %, 1.999 at 85 %, 2.247 at 90 %, as
committed) and every percentage stays within 0.1 point.
