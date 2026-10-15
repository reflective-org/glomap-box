# Debug-build and error-path crashes (MetOffice/ukca#58)

Test case behind https://github.com/MetOffice/ukca/issues/58 (GLOMAP-JAX UP-7 and UP-11).

- **UP-7**: `ukca_aero_step.F90` L1022-L1023 index `condensable_choice` and `mm_gas` with
  `msec_org` before `IF (msec_org > 0)`. glomap-box carries the fix as `patches/0001`; `run.sh`
  reverses it to get UKCA's code and runs `nucl_case.nml` (`i_mode_setup = 1`, nucleation on).
  The debug build stops at L1022; release output is byte-identical with and without the change.
- **UP-11**: `ukca_volume_mode.F90` writes about 410 characters into a 256-character `cmessage`
  (L856-L876). `trip_volume_mode.F90` sets one mode's dry diameter to 0 and calls
  `ukca_volume_mode` directly (through the normal order `ukca_calc_drydiam` stops first on a
  zero or negative dry size). As committed the run dies with "End of record" at L876; with
  `fix_up11.patch` it reaches `ereport`.

```sh
upstream/debug_paths/run.sh   # writes results.txt
```

Precision: `GLOMAP_BOX_REAL=8 upstream/debug_paths/run.sh` builds with `-fdefault-real-8`; the
same two crashes and the same byte-identical comparison.
