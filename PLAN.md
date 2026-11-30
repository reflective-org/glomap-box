# Plan: extracting a standalone GLOMAP box model from UKCA

Status legend: `[x]` done and verified · `[ ]` not started · `[~]` partial

---

## Findings that shaped the plan

Established by inspecting `MetOffice/ukca` at `387c5bb`, before writing code:

1. **The scientist's pointer was right.** GLOMAP-mode lives in
   `src/science/core/aerosols/glomap/` — 29 files, ~27k lines.

2. **`ukca_aero_step` is already a box model.** It takes `nbox` independent
   grid boxes with every environmental field as an argument, and holds no
   grid, halo or column state. `ukca_aero_ctl` (5226 lines) is the UM coupling
   layer — tracer packing, diagnostics, segmentation — and is *not* needed.
   This is the single most important finding: **no science code changes are
   required**, only a driver.

3. **The dependency closure is small and self-contained.** The transitive
   `USE` closure of `ukca_aero_step` is 45 files, and it needs **zero external
   modules**. UKCA already ships standalone `parkind1`, `yomhook`,
   `umPrintMgr`, `ereport_mod`, `errormessagelength_mod` under
   `src/control/legacy/`. No UM, no MPI, no GCOM, no stubs to write.

4. **Licensing permits redistribution.** UKCA is BSD 3-Clause (Crown Copyright
   Met Office; GLOMAP routines additionally University of Leeds 2008). Copying
   files unmodified with headers and the licence (now `LICENCE-UKCA`) retained is
   compliant.

5. **Feasibility was proven before committing to a design.** All 45 files
   compiled clean with `gfortran -O0`, then linked and ran a throwaway driver
   producing physically correct nucleation, condensation and coagulation.

6. **Four initialisation steps are mandatory and each fails obscurely.**
   `init_config_constants()` → config fields → mode setup → index setup.
   Omitting the first leaves `avogadro`/`rho_so4` at `rmdi`, which surfaces as
   negative particle mass and `NaN` diameters inside `ukca_calc_drydiam`.

---

## Phase 1 — working standalone box model `[x]`

- [x] **1.1** Compute the `USE` closure of `ukca_aero_step` mechanically
      rather than by hand. Implemented as `tools/gen_build_order.py`, which
      also topologically sorts for compilation and reports any external
      module (`--check`).
- [x] **1.2** Create the repository at
      `/Users/ali/Documents/GitHub/aerosol-microphysics/glomap-box`, sibling
      to `ukca/`, matching the layout of the other box models in that tree.
- [x] **1.3** Vendor 46 files verbatim into `src/ukca/`, preserving all
      copyright headers. Record upstream commit in `PROVENANCE.md`.
      Deliberately re-use `common_mode_setup_interface_mod` rather than
      reimplementing the `i_mode_setup` dispatch. (45 remain byte-for-byte
      identical; one later took the upstream bug fix found in Phase 2.1.)
- [x] **1.4** `glomap_box_config_mod` — five namelist groups plus
      `init_ukca_for_box()` performing the four-stage initialisation, and an
      index dispatcher mirroring the UM's `ukca_init` pairings.
- [x] **1.5** `glomap_box_env_mod` — derive `aird`, `airdm3`, `rhoa`, `mfpa`,
      `dvisc`, `sm`, specific humidity from `T`, `p`, `RH`.
- [x] **1.6** `glomap_box_state_mod` — allocate state; seed every active mode
      at `mmid` with `nd = num_eps` (required: `dvol <= 0` is fatal); invert
      the `dvol` relation so a user-specified dry diameter maps to a
      consistent per-component mass; convert gas concentrations to `s0g`.
- [x] **1.7** `glomap_box_output_mod` — CSV over active modes/components only,
      plus a terminal progress table.
- [x] **1.8** `glomap_box.F90` — main program: namelist, init, time loop over
      `ukca_aero_step`, output.
- [x] **1.9** `Makefile` with generated dependencies (so adding a file needs
      no Makefile edit), `make debug` with `-fcheck=bounds -ffpe-trap`,
      `make check`, `make test`.
- [x] **1.10** Three example namelists: polluted BL, cold clean free
      troposphere, 5-mode marine.
- [x] **1.11** Regression suite asserting physical invariants per process
      (see below). 9/9 passing.
- [x] **1.12** `README.md` and `PROVENANCE.md`.

### Verification achieved in Phase 1

| check | result |
|---|---|
| external module dependencies | 0 |
| build | clean, `gfortran -O2` |
| all processes off | state exactly invariant (rel dev 0) |
| coagulation only | number falls; dry mass conserved to 3.2×10⁻⁸ |
| condensation only | number exactly conserved; mass and diameter grow |
| nucleation (cold/clean) | burst to 7.5×10⁵ cm⁻³, then coagulation decay |
| ageing (5-mode) | insoluble Aitken 200 → 2×10⁻³ cm⁻³ into soluble Aitken |
| finiteness / non-negativity | all columns, all cases |
| bounds + FPE + snan-init | all 6 cases clean (after the upstream patch) |
| vendor integrity | 45/46 byte-identical, 1 patched, 0 unexplained |
| clean-room clone build | independently verified, tests pass |
| all 7 mode configurations | run clean under debug flags, output finite |
| gas-phase unit conversion | H₂SO₄ mass budget closes to 3×10⁻⁶ relative |
| 96-argument call | position-for-position identical to `ukca_aero_ctl`'s |
| `dp_init` → `md` inversion | 40/200/2000 nm round-trip exactly |
| air properties | `dvisc`/`mfpa` identical to `ukca_aero_ctl`'s expressions |
| test suite integrity | fails correctly against a stubbed-out binary |

---

## Phase 2 — numerical hardening `[~]`

- [x] **2.1** Run every case under `make debug`
      (`-fcheck=bounds,pointer -ffpe-trap=invalid,zero,overflow
      -finit-real=snan`). **All six cases now pass**, which is the strongest
      available evidence that the driver leaves no `ukca_aero_step` argument
      uninitialised: `-finit-real=snan` plus `-ffpe-trap=invalid` turns any
      genuinely-unset real into an immediate abort.

      This surfaced one real **upstream UKCA defect**, now carried as
      `patches/0001-guard-msec_org-zero-index.patch`: `ukca_aero_step.F90`
      indexes `condensable_choice(msec_org)` and `mm_gas(msec_org)` before the
      `IF (msec_org > 0)` guard three lines below, so every mode setup without
      secondary organics — including the default `i_mode_setup = 1` — reads
      out of bounds. Harmless when optimised (the value is discarded), fatal
      under bounds checking. Release output is byte-identical with and without
      the patch. See `patches/README.md`; should go upstream.

      It also surfaced a build defect of ours: the generated object rules had
      no order-only dependency on the build directory, so a compile could run
      before `build/` existed and fail inside gfortran's `.mod0` → `.mod`
      rename. Fixed in `tools/gen_build_order.py`; parallel builds (`-j8`)
      now also verified.
- [ ] **2.2** Timestep convergence study: halve `dt_chem` and raise `nzts`,
      confirm solutions converge. The condensation/nucleation competition
      substepping (`nzts`) is the sensitive one.
- [ ] **2.3** Assert conservation inside the time loop rather than only
      post-hoc in the CSV, so violations are caught at the step that causes
      them.
- [x] **2.6** Independent correctness review of the driver (subagent). The four
      highest-risk areas all came back clean, and two were confirmed
      quantitatively rather than by inspection:
      the `s0g`/`s0g_dot` unit conversion closes the H₂SO₄ mass budget to
      3×10⁻⁶ relative on the condensation-only case; all 96 arguments to
      `ukca_aero_step` are position-for-position identical to the dummy list
      and to `ukca_aero_ctl`'s call; all 18 dummies fed the shared `zeros`
      array are `INTENT(IN)`, so there is no aliasing hazard; and the
      `dp_init → md` inversion round-trips 40/200/2000 nm exactly.

      It found four real defects, all now fixed (see Phase 2.7).
- [x] **2.7** Fix the defects that review surfaced:
      * **Test suite could pass without running the model.** `ereport` used a
        bare `STOP`, which exits 0, and the CSV assertions read whatever file
        was already on disk. Substituting a `exit 0` stub for the binary
        produced `passed: 8 failed: 0`. Fixed by
        `patches/0002-ereport-nonzero-exit-status.patch` (`STOP 1`), by
        deleting each expected CSV before its run and requiring it to
        reappear, and by adding test −1, a harness self-check that refuses to
        continue if a deliberately-failing run reports success. Both
        substitution attacks now fail the suite.
      * **Namelist typos were silently ignored.** `IOSTAT` was captured and
        never examined, so one misspelled name applied the values before it,
        silently defaulted everything after it, and ran a different
        atmosphere than requested. Groups are still optional, but a group that
        *is* present must now parse completely or it is fatal; added
        `validate_config()` for range checks on top.
      * **`make debug` handed back the release binary.** It reused `build/`,
        whose objects were already up to date, so `make && make debug` did
        nothing. Debug now builds into `build-debug/`/`bin-debug/`. Verified by
        reverting patch 0001: the release binary runs clean while the debug
        binary traps, which proves the checking is genuinely active *and* that
        the patched bug really is inert when optimised.
      * **`mfpa` diverged from UKCA's own expression.** The driver used a
        generic λ ∝ T/p fit; UKCA computes λ = 2·dvisc/(ρ·v̄) giving
        λ ∝ T²/((T+120)·p). Deviation reached +8.9% at 200 hPa, shifting
        free-troposphere `N_nucsol` by 0.4%. Both `dvisc` and `mfpa` now use
        `ukca_aero_ctl`'s expressions verbatim. This mattered less for absolute
        accuracy than for Phase 3.4: benchmarking against other box models is
        meaningless if the air properties differ from the reference model's.

      Also from the review's notes: `iactmethod` was hard-coded to 1, so
      `ukca_cloudproc` was called every step and was a no-op only because the
      cloud fields arrived as zeros. It is now a namelist switch defaulting to
      0, making the documented intent real. `n_merge` is now zeroed per step to
      match `ukca_aero_ctl`.
- [x] **2.4** Exercise every `i_mode_setup` value (1, 2, 3, 4, 5, 6, 8). All
      seven run clean under `make debug` and produce finite, non-negative
      output; now covered by test 7 via `tests/namelists/mode_setup.nml.in`.
      Setup 6 (dust-only) was the case to watch, having no soluble modes and
      no gas-phase chemistry, and it behaves correctly: only the insoluble
      modes appear, density is dust (2650 kg m⁻³), `Ddry == Dwet` because
      insoluble dust takes up no water, and the state is static since
      `l_dust_mp_ageing` is off by default.
- [ ] **2.5** Cross-check switch combinations: `icoag` 1–4, `ifuchs` 1–2,
      `idcmfp` 1–2, `icondiam` 1–2, `imerge` 1–3, `ibln` 1–3,
      `i_nuc_method` 1–3.

## Phase 3 — scientific validation `[ ]`

- [ ] **3.1** Compare coagulation against the analytic self-preserving
      solution for a single mode with a constant kernel.
- [ ] **3.2** Compare the Vehkamäki (2002) nucleation rate against published
      tabulated values over a `T`/`RH`/`[H₂SO₄]` grid, calling
      `ukca_binapara_mod` directly.
- [ ] **3.3** Compare condensational growth against the analytic
      Fuchs–Sutugin solution in the free-molecular and continuum limits.
- [ ] **3.4** Benchmark against the box models already in this tree
      (`tomas-app`, `mam-cesm-box`, `partmc`) on a shared initial condition.
      This is the reason a standalone GLOMAP box model is worth having.
- [ ] **3.5** Reproduce a published GLOMAP box-model result if one can be
      found in the Mann et al. (2010, GMD) supplementary material.

## Phase 4 — enabling the switched-off processes `[ ]`

Each requires supplying fields currently passed as `zeros` in
`glomap_box.F90`, and none needs science changes.

- [ ] **4.1** Wet oxidation + cloud processing — needs `lwc`, `clwc`,
      `lowcloud`, `vfac`, `clf`, `zo3`, `zho2`, `zh2o2`; set
      `wetox_on`/`wetox_in_aer`.
- [ ] **4.2** Dry deposition and sedimentation — needs `ustr`, `znot`,
      `surtp`, `ilscat`, and a meaningful layer depth from
      `pupper`/`plower`. Note the box model's ±5% interface pressures are
      currently nominal and would need to become real.
- [ ] **4.3** Nucleation and impaction scavenging — needs precipitation
      rates (`crain`, `drain`, `crain_up`, `csnow`, `dsnow`, `fconv_conv`).
- [ ] **4.4** Nitrate/ammonium — `ukca_fine_no3_mod` /
      `ukca_coarse_no3_mod`, needs HNO₃ and NH₃ and a mode setup that
      carries `cp_no3`/`cp_nh4` (7, 9, 10, 11).
- [ ] **4.5** Primary emissions — GLOMAP's emission routines are outside the
      closure; a box model would inject directly into `md`/`nd` instead.

## Phase 5 — usability `[ ]`

- [ ] **5.1** Multi-box mode (`nbox > 1`) for parameter sweeps; the science
      already supports it, only the driver hard-codes `nbox = 1`.
- [ ] **5.2** Time-varying environment and gas production, read from a table,
      to drive diurnal cycles.
- [ ] **5.3** Python post-processing: reconstruct the lognormal size
      distribution from `N`/`Dp`/`sigma_g` per mode and plot dN/dlogDp.
- [ ] **5.4** Optional NetCDF output.
- [ ] **5.5** CI (GitHub Actions): `make && make test` on gfortran, plus a
      second compiler if available. `make check` guards against a vendored
      file being dropped.
- [ ] **5.6** Script the upstream refresh described in `PROVENANCE.md`.

---

## Deliberate design decisions

**Vendor rather than reference the UKCA checkout.** BSD 3-Clause permits it,
it makes the repository self-contained and reproducible, and it pins the
science to a recorded commit. The cost is drift from upstream, mitigated by
`PROVENANCE.md` and the refresh procedure.

**No modifications to vendored files, ever.** Any change belongs in
`src/box/`. This keeps `git diff` against upstream empty and means results are
attributable to real GLOMAP. It is also what makes an upstream refresh a copy
rather than a merge.

**Generate build order instead of maintaining it.** A hand-written 46-entry
ordered list would rot on the first upstream refresh.

**Process-isolation tests over golden-file regression.** Asserting "mass is
conserved under coagulation" localises a failure to a pathway and stays valid
across compilers and optimisation levels; a stored reference CSV would not.

**Keep the disabled processes compiled in.** They cost nothing at runtime, and
enabling one becomes a matter of supplying fields rather than re-extracting
code.

---

## Known limitations

- Single box only (`nbox = 1` is hard-coded in `glomap_box.F90`).
- Environment is constant through a run.
- `pupper`/`plower` are nominal ±5% of `pmid` — fine while sedimentation and
  scavenging are off, not fine once Phase 4.2/4.3 land.
- Aerosol water uses the GLOMAP equilibrium scheme (`ukca_volume_mode`), not a
  dynamic treatment.
- Validation so far is internal consistency and qualitative physics. Phase 3
  is what would make results quotable.
- Two upstream UKCA defects are carried as local patches rather than fixed
  upstream; both should be reported to MetOffice/ukca.
