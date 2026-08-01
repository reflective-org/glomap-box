# Provenance of the vendored UKCA sources

The `src/ukca/` directory contains files copied **byte-for-byte, unmodified**
from the UKCA repository. They retain their original copyright headers.

| item | value |
|---|---|
| upstream repository | `https://github.com/MetOffice/ukca` |
| upstream commit | `387c5bb0f1166e67f029930ba624bf159bc68627` |
| upstream tag/branch | `main` (release 2026.7.1 lineage) |
| licence | BSD 3-Clause, Crown Copyright Met Office (see `LICENCE`) |
| files vendored | 46 |

Individual GLOMAP science routines additionally carry
`(c) [University of Leeds] [2008]`, licensed to the Met Office under the UKCA
collaboration agreement. Those headers are preserved in every file.

## How this file set was chosen

It is the exact transitive `USE` closure of `ukca_aero_step`, computed
mechanically rather than assembled by hand:

```sh
python3 tools/gen_build_order.py --check src
# => OK: 51 files, no external module dependencies
```

`ukca_aero_step` is the GLOMAP-mode microphysics driver. It is already written
against an array of `nbox` independent grid boxes with all environmental
fields passed as arguments, which is why a box model needs no science changes
at all — only a driver that fills those arguments.

Two files are outside that closure and were added deliberately:

* `common_mode_setup_interface_mod.F90` — dispatches `i_mode_setup` to the
  right `ukca_mode_*` routine, reused rather than reimplemented.
* `ukca_aero_step.F90` — the closure root itself.

Notably the closure needs **no UM infrastructure stubs**. The UKCA repository
already ships standalone `parkind1`, `yomhook`, `umPrintMgr`, `ereport_mod`
and `errormessagelength_mod` under `src/control/legacy/`, so the box model
links with zero external dependencies.

## Refreshing against a newer UKCA

1. Point `UKCA_ROOT` at an updated checkout.
2. Re-run the closure computation there to get the current file list.
3. Copy the listed files over `src/ukca/`, update the commit hash above.
4. `make clean && make && make test`.

Test 1 (`all processes off => state is invariant`) and test 2 (mass
conservation under coagulation) are the ones most likely to catch an
incompatible upstream change.

## File-by-file origin

| vendored file | origin in MetOffice/ukca |
|---|---|
| `src/ukca/common_mode_setup_interface_mod.F90` | `src/control/core/interface/common_mode_setup_interface_mod.F90` |
| `src/ukca/ereport_mod.F90` | `src/control/legacy/ereport_mod.F90` |
| `src/ukca/errormessagelength_mod.F90` | `src/control/legacy/errormessagelength_mod.F90` |
| `src/ukca/parkind1.F90` | `src/control/legacy/parkind1.F90` |
| `src/ukca/ukca_aero_step.F90` | `src/science/core/aerosols/glomap/ukca_aero_step.F90` |
| `src/ukca/ukca_ageing.F90` | `src/science/core/aerosols/glomap/ukca_ageing.F90` |
| `src/ukca/ukca_binapara_mod.F90` | `src/science/core/aerosols/glomap/ukca_binapara_mod.F90` |
| `src/ukca/ukca_calc_coag_kernel.F90` | `src/science/core/aerosols/glomap/ukca_calc_coag_kernel.F90` |
| `src/ukca/ukca_calc_drydiam.F90` | `src/science/core/aerosols/glomap/ukca_calc_drydiam.F90` |
| `src/ukca/ukca_calcminmaxgc.F90` | `src/science/core/aerosols/glomap/ukca_calcminmaxgc.F90` |
| `src/ukca/ukca_calcminmaxndmdt.F90` | `src/science/core/aerosols/glomap/ukca_calcminmaxndmdt.F90` |
| `src/ukca/ukca_calcnucrate.F90` | `src/science/core/aerosols/glomap/ukca_calcnucrate.F90` |
| `src/ukca/ukca_check_md_nd.F90` | `src/science/core/aerosols/glomap/ukca_check_md_nd.F90` |
| `src/ukca/ukca_cloudproc.F90` | `src/science/core/aerosols/activation/ukca_cloudproc.F90` |
| `src/ukca/ukca_coag_coff_v.F90` | `src/science/core/aerosols/glomap/ukca_coag_coff_v.F90` |
| `src/ukca/ukca_coagwithnucl.F90` | `src/science/core/aerosols/glomap/ukca_coagwithnucl.F90` |
| `src/ukca/ukca_coarse_no3_mod.F90` | `src/science/core/aerosols/glomap/ukca_coarse_no3_mod.F90` |
| `src/ukca/ukca_cond_coff_v.F90` | `src/science/core/aerosols/glomap/ukca_cond_coff_v.F90` |
| `src/ukca/ukca_conden.F90` | `src/science/core/aerosols/glomap/ukca_conden.F90` |
| `src/ukca/ukca_config_constants_mod.F90` | `src/control/core/interface/ukca_config_constants_mod.F90` |
| `src/ukca/ukca_config_specification_mod.F90` | `src/control/core/interface/ukca_config_specification_mod.F90` |
| `src/ukca/ukca_constants.F90` | `src/science/core/chemistry/ukca_constants.F90` |
| `src/ukca/ukca_dcoff_par_av_k.F90` | `src/science/core/aerosols/deposition/ukca_dcoff_par_av_k.F90` |
| `src/ukca/ukca_ddepaer_coeff_mod.F90` | `src/science/core/aerosols/deposition/ukca_ddepaer_coeff_mod.F90` |
| `src/ukca/ukca_ddepaer_incl_sedi_mod.F90` | `src/science/core/aerosols/deposition/ukca_ddepaer_incl_sedi_mod.F90` |
| `src/ukca/ukca_ddepaer_mod.F90` | `src/science/core/aerosols/deposition/ukca_ddepaer_mod.F90` |
| `src/ukca/ukca_error_mod.F90` | `src/control/shared/ukca_error_mod.F90` |
| `src/ukca/ukca_fine_no3_mod.F90` | `src/science/core/aerosols/glomap/ukca_fine_no3_mod.F90` |
| `src/ukca/ukca_impc_scav.F90` | `src/science/core/aerosols/deposition/ukca_impc_scav.F90` |
| `src/ukca/ukca_impc_scav_dust_mod.F90` | `src/science/core/aerosols/deposition/ukca_impc_scav_dust_mod.F90` |
| `src/ukca/ukca_missing_data_mod.F90` | `src/control/core/misc/ukca_missing_data_mod.F90` |
| `src/ukca/ukca_mode_check_artefacts_mod.F90` | `src/science/core/aerosols/glomap/ukca_mode_check_artefacts_mod.F90` |
| `src/ukca/ukca_mode_setup.F90` | `src/science/core/aerosols/glomap/ukca_mode_setup.F90` |
| `src/ukca/ukca_rainout.F90` | `src/science/core/aerosols/deposition/ukca_rainout.F90` |
| `src/ukca/ukca_remode.F90` | `src/science/core/aerosols/glomap/ukca_remode.F90` |
| `src/ukca/ukca_setup_indices.F90` | `src/science/core/aerosols/glomap/ukca_setup_indices.F90` |
| `src/ukca/ukca_solvecoagnucl_v.F90` | `src/science/core/aerosols/glomap/ukca_solvecoagnucl_v.F90` |
| `src/ukca/ukca_types_mod.F90` | `src/control/core/misc/ukca_types_mod.F90` |
| `src/ukca/ukca_um_legacy_mod.F90` | `src/control/legacy/ukca_um_legacy_mod.F90` |
| `src/ukca/ukca_vapour.F90` | `src/science/core/aerosols/glomap/ukca_vapour.F90` |
| `src/ukca/ukca_vgrav_av_k.F90` | `src/science/core/aerosols/deposition/ukca_vgrav_av_k.F90` |
| `src/ukca/ukca_volume_mode.F90` | `src/science/core/aerosols/glomap/ukca_volume_mode.F90` |
| `src/ukca/ukca_water_content_v.F90` | `src/science/core/aerosols/glomap/ukca_water_content_v.F90` |
| `src/ukca/ukca_wetox.F90` | `src/science/core/aerosols/glomap/ukca_wetox.F90` |
| `src/ukca/umprintmgr.F90` | `src/control/legacy/umprintmgr.F90` |
| `src/ukca/yomhook.F90` | `src/control/legacy/yomhook.F90` |