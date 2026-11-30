# Contributing to glomap-box

Thank you for your interest in contributing! This document explains how to
build, test and propose changes to the standalone GLOMAP-mode box model.
All contributors are expected to follow our [Code of Conduct](./CODE_OF_CONDUCT.md).

## Getting Started

1. Fork and clone the repository:

```bash
git clone https://github.com/reflective-org/glomap-box.git
cd glomap-box
```

2. Install the tools. You need only `gfortran`, `make` and `python3`; there
   are no Fortran libraries to install. The test suite uses only the Python
   standard library. The figure scripts under `upstream/` also need `numpy`
   and `matplotlib`.

3. Build and run the tests:

```bash
make
make test
```

See [the README](./README.md) for what the model does and how to configure a run.

## Development Workflow

1. Create a branch for your work using one of these prefixes:

```bash
git checkout -b feat/your-feature-name       # new feature
git checkout -b fix/your-bug-fix             # bug fix
git checkout -b docs/what-you-documented     # documentation only
git checkout -b test/what-you-tested         # adding/improving tests
git checkout -b refactor/what-you-refactored # restructure without behavior change
git checkout -b perf/what-you-optimized      # performance improvement
```

2. Make your changes and make sure they pass all the checks in
   [Running Tests](#running-tests).

3. Commit your changes with a clear message:

```bash
git commit -m "Add brief description of change"
```

4. Push and open a pull request against the `main` branch.

## Where Changes Belong

The repository has two very different halves, and the rules differ.

- **`src/box/`, `tools/`, `tests/`, `namelists/`** are this project's own
  code. Change them as you would any other code.
- **`src/ukca/` is vendored from [MetOffice/ukca](https://github.com/MetOffice/ukca)**
  and must stay a byte-for-byte copy of upstream plus the patches in
  `patches/`. Do not edit these files directly, and do not reformat them or
  change their copyright headers.
  - A fix to UKCA science or a UKCA bug should be reported upstream first.
    If the box model needs the fix before upstream takes it, add it as a
    patch in `patches/` following the rules in
    [patches/README.md](./patches/README.md). In short, it must fix a genuine
    upstream defect and must be bit-identical in release builds.
  - To move to a newer UKCA, follow "Refreshing against a newer UKCA" in
    [PROVENANCE.md](./PROVENANCE.md).
- **`upstream/`** holds reproducible test cases for issues filed against
  MetOffice/ukca, one directory per issue. Each one has a `README.md`
  describing the defect, a `run.sh` that reproduces it from the committed
  HEAD, and the proposed fix as a `.patch`. Follow an existing directory such
  as [upstream/up1](./upstream/up1/) when adding a new one.

## Code Style

Fortran (`src/box/` and the test programs under `upstream/`):

- Follow the UKCA conventions used in the surrounding code: upper-case
  keywords, `IMPLICIT NONE` in every program unit, and `USE ..., ONLY:`
  lists rather than bare `USE`.
- Keep lines within about 80 columns, with `&` continuations aligned as in
  the existing files. The build allows longer lines, but the code does not
  use them.
- No new external dependencies. The box model builds with `gfortran` and
  `make` alone, and should stay that way.

Python (`tools/`, `tests/`, `upstream/`):

- PEP 8 with 4-space indentation.
- `tools/` and `tests/` use the standard library only.
- No enforced formatter yet; please match the surrounding style.

## Running Tests

```bash
make test                            # regression suite (process-isolation checks)
make debugtest                       # every case under bounds checks and FP traps
make check                           # dependency closure has no external modules
make verify-vendor UKCA_ROOT=../ukca # src/ukca/ == upstream + patches/
```

`make verify-vendor` needs a checkout of
[MetOffice/ukca](https://github.com/MetOffice/ukca) at the commit recorded in
[PROVENANCE.md](./PROVENANCE.md). Run it whenever you touch `src/ukca/` or
`patches/`.

### Writing Tests

- Tests live in `tests/`. `tests/run_tests.sh` runs each case, and
  `tests/check_csv.py` makes assertions about the CSV output.
- Test namelists go in `tests/namelists/`.
- Assert a physical property (conservation, monotonic change, a threshold)
  rather than comparing against stored output, so a failure points to the
  process that broke. See the Tests section of the README for examples.
- Every case must also pass `make debugtest`.

## Reporting Issues

When reporting a bug, please include:

- `gfortran` version (`gfortran --version`) and operating system
- The commit you built from (`git rev-parse HEAD`)
- The namelist you ran
- Steps to reproduce the issue
- The full error output, and whether it also happens under `make debug`

If the problem is in the UKCA science itself rather than the box-model driver,
it probably belongs in [MetOffice/ukca](https://github.com/MetOffice/ukca/issues).
Open an issue here anyway if you are unsure, and we will help work out where
it goes.

## License

By contributing, you agree that your contributions will be licensed under the
[Apache License 2.0](./LICENCE), with the exception of changes to UKCA source
files (`src/ukca/`, `patches/*.patch` and `upstream/*/*.patch`), which are
licensed under UKCA's [BSD 3-Clause licence](./LICENCE-UKCA) so they can be
contributed upstream. See [NOTICE](./NOTICE) for details.

New source files should start with a copyright and SPDX header, for example
in Fortran:

```fortran
! Copyright 2026 Reflective
! SPDX-License-Identifier: Apache-2.0
```
