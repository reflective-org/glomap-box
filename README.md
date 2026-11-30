# GLOMAP-mode standalone aerosol box model

A single-box driver around the **unmodified** GLOMAP-mode aerosol microphysics
from [MetOffice/ukca](https://github.com/MetOffice/ukca). It integrates one
well-mixed air parcel forward in time with nucleation, condensation,
coagulation, ageing and mode merging, and writes a CSV time series.

No UM, no MPI, no NetCDF, no external libraries — just `gfortran` and `make`.

```sh
make            # build bin/glomap_box
make test       # 9 regression tests
make debugtest  # rerun every case under bounds + FP-trap + snan-init
make run        # run the boundary-layer case
./bin/glomap_box namelists/free_troposphere.nml
```

## Why this works without touching the science

`ukca_aero_step` — the GLOMAP-mode microphysics driver — is already written
against an array of `nbox` independent grid boxes, with every environmental
field passed in as an argument. It is a box model already; the UM's
`ukca_aero_ctl` is just the layer that unpacks tracers into it.

So this repository contains **no modified science**. `src/ukca/` is the 46-file
transitive `USE` closure of `ukca_aero_step`, copied verbatim except for two
documented upstream bug fixes in `patches/`, neither of which changes any
numerical result. `src/box/` is a new ~900-line driver that fills the argument list.

```sh
make verify-vendor UKCA_ROOT=../ukca   # proves src/ukca/ == upstream + patches/
```

See [PROVENANCE.md](PROVENANCE.md) and [patches/README.md](patches/README.md).

## What is active

| process | status | routine |
|---|---|---|
| binary homogeneous nucleation (H₂SO₄–H₂O) | **on** | `ukca_calcnucrate`, `ukca_binapara_mod` |
| boundary-layer nucleation | optional (`bln_on`) | `ukca_calcnucrate` |
| condensation of H₂SO₄ / secondary organics | **on** | `ukca_conden`, `ukca_cond_coff_v` |
| coagulation (intra- and inter-modal) | **on** | `ukca_coagwithnucl`, `ukca_calc_coag_kernel` |
| ageing (insoluble → soluble) | **on** | `ukca_ageing` |
| mode merging / remoding | **on** | `ukca_remode` |
| water uptake, wet size, density | **on** | `ukca_volume_mode`, `ukca_water_content_v` |
| wet oxidation of SO₂ | off | needs cloud water + oxidants |
| dry deposition, sedimentation | off | needs surface/column data |
| nucleation + impaction scavenging | off | needs precipitation profile |
| cloud processing / activation | off (`iactmethod=0`) | `ukca_cloudproc` |
| nitrate / ammonium production | off | needs HNO₃/NH₃ chemistry |

The disabled processes are compiled in and reachable — they are switched off
because a single box carries no column, surface or cloud information for them.
Turning one on means supplying the corresponding fields in
`src/box/glomap_box.F90` (they are currently passed as `zeros`).

## Mode configurations

Set `i_mode_setup` in the `&box_aerosol` namelist group:

| value | configuration | modes | components |
|---|---|---|---|
| 1 | `suss_4mode` | 4 soluble | SU, SS |
| 2 | `sussbcoc_5mode` | 4 sol + 1 insol | SU, SS, BC, OC |
| 3 | `sussbcoc_4mode` | 4 soluble | SU, SS, BC, OC |
| 4 | `sussbcocso_5mode` | 4 sol + 1 insol | + secondary organics |
| 5 | `sussbcocso_4mode` | 4 soluble | + secondary organics |
| 6 | `duonly_2mode` | 2 insoluble | dust |
| 8 | `sussbcocdu_7mode` | 4 sol + 3 insol | + dust |

Mode indices are always 1–8 in this order, regardless of configuration:
`nucsol, aitsol, accsol, corsol, aitins, accins, corins, supins`. Inactive
modes are masked, not removed.

## Namelist

Five optional groups; anything omitted keeps the default in
`src/box/glomap_box_config_mod.F90`.

```fortran
&box_run      run_name, nsteps, dt_chem, nmts, nzts, output_every,
              output_file, verbose /
&box_env      temperature, pressure, rel_humid, spec_humid,
              height, pbl_height, box_volume /
&box_aerosol  i_mode_setup, nd_init(8), dp_init(8), mfrac_init(8,10), ... /
&box_gas      h2so4_init, h2so4_prod, sec_org_init, sec_org_prod /
&box_process  cond_on, nucl_on, coag_on, bln_on, i_nuc_method, ibln,
              icoag, imerge, ifuchs, idcmfp, icondiam, intraoff,
              interoff, iactmethod, checkmd_nd, act_dryr /
```

Initial state is given per mode as a number concentration (`nd_init`, cm⁻³)
and a geometric-mean **dry** diameter (`dp_init`, m); `dp_init <= 0` falls back
to the mode mid-point. `mfrac_init` optionally overrides the dry mass split
across components. Gas concentrations are in molecules cm⁻³ and production
rates in molecules cm⁻³ s⁻¹.

### Example: nucleation burst

`namelists/free_troposphere.nml` — cold (235 K), clean, low condensation sink:

```
    t(h)   N_nucsol   N_aitsol   N_accsol   N_corsol    H2SO4
    0.00  1.000E-08  2.000E+01  2.000E+00  1.000E-02  1.000E+06
    2.00  7.549E+05  2.000E+01  2.000E+00  1.000E-02  4.331E+06
   12.00  4.338E+04  1.997E+01  2.000E+00  1.000E-02  4.799E+06
   24.00  1.549E+04  1.994E+01  2.000E+00  1.000E-02  3.843E+06
```

A burst to 7.5×10⁵ cm⁻³ followed by self-coagulation decay.

## Output

`out/<run_name>.csv`, one row per output step. Columns cover only the active
modes and components:

```
time_s, time_h,
N_<mode>_cm3, Ddry_<mode>_nm, Dwet_<mode>_nm, rhop_<mode>_kgm3,   (per mode)
M_<mode>_<cpt>_ugm3,                                    (per mode+component)
H2SO4_cm3, SEC_ORG_cm3
```

## Tests

`make test` runs process-isolation checks that assert physical invariants, so
a failure localises to a pathway rather than reporting "results changed".
`make debugtest` additionally reruns every case under `-fcheck=bounds,pointer
-ffpe-trap=invalid,zero,overflow -finit-real=snan`. The debug build uses its
own `build-debug/` and `bin-debug/` directories, because sharing them with the
release build let `make && make debug` find every object already up to date
and quietly hand back the unchecked `-O2` binary.

| test | assertion |
|---|---|
| −1 | harness self-check: a failing run is actually detected |
| 0 | dependency closure has no external modules |
| 1 | all processes off ⇒ state exactly invariant |
| 2 | coagulation only ⇒ number falls, dry mass conserved (< 10⁻⁶) |
| 3 | condensation only ⇒ number exactly conserved, mass and size grow |
| 4 | cold clean case ⇒ nucleation exceeds 10⁴ cm⁻³ |
| 5 | polluted BL ⇒ condensational growth, no runaway nucleation |
| 6 | 5-mode ⇒ ageing drains insoluble Aitken into soluble Aitken |
| 7 | all 7 mode configurations run and stay finite |

Test −1 exists because the suite was briefly able to pass against a binary
that never ran: `ereport` terminated with a bare `STOP`, which exits 0. Each
case now also deletes its CSV first and requires the run to recreate it, so a
stale file cannot be asserted against.

All output is additionally checked for finiteness and non-negativity.

## Layout

```
src/ukca/     46 UKCA files (the ukca_aero_step USE closure), verbatim
src/box/      new driver: config, environment, state, output, main
patches/      the complete reviewable delta against upstream (two patches)
namelists/    three example cases
tests/        regression suite + CSV assertions
tools/        dependency-closure/build-order generator, vendor verifier
```

## Gotchas worth knowing

Four things must happen, in order, before any GLOMAP routine is called. All
four are handled by `init_ukca_for_box()`; they are listed because each one
fails in a confusing way if skipped.

1. **`init_config_constants()`** — `avogadro` and `rho_so4` are declared
   `SAVE :: = rmdi`. Skip this and particle masses come out negative and dry
   diameters `NaN`, with the failure surfacing much later in
   `ukca_calc_drydiam`.
2. **config fields** — only ten `glomap_config`/`ukca_config` fields are read
   at runtime; every other switch arrives as an explicit `ukca_aero_step`
   argument.
3. **`common_mode_setup_interface()`** — populates `glomap_variables`
   (diameters, molar masses, densities, `mmid`, `x`).
4. **`ukca_indices_*()`** — without these, all gas tracer indices are 0 and
   the microphysics silently does nothing to the gas phase.

Also: every **active** mode must be seeded with positive mass, even when its
number concentration is zero. `ukca_calc_drydiam` aborts on `dvol <= 0`, so a
literal zero-filled state fails immediately. `init_state` seeds each active
mode at its mid-point mass (`mmid`) and sets `nd = num_eps` before applying
the requested population.

Air properties (`dvisc`, `mfpa`) use UKCA's own expressions from
`ukca_aero_ctl`, not equivalent-looking textbook fits. This matters: `mfpa`
sets the Knudsen number in condensation and in the coagulation kernel, and a
generic λ ∝ T/p form diverges from UKCA's λ ∝ T²/((T+120)·p) by ~9% at
200 hPa.

## Licence

The box model, tools, tests and everything else written for this repository
are released under the Apache License 2.0 (`LICENCE`).

The vendored UKCA sources in `src/ukca/`, and the patches to them in
`patches/` and `upstream/*/`, stay under UKCA's BSD 3-Clause licence
(`LICENCE-UKCA`): Crown Copyright Met Office, with University of Leeds
contributions. `NOTICE` says which licence covers which path, and
`PROVENANCE.md` records where each vendored file came from.
