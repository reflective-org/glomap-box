#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Reproduces MetOffice/ukca#55 (icoag, ifuchs, idcmfp never range-checked; icoag = 4 reads
# unset mfppi/mfppj). Builds glomap-box from the committed HEAD as:
#   current     as committed (release and debug builds)
#   reject      + reject_unsupported.patch (the suggested change)
#   complete4   + complete_icoag4.patch (mfppi/mfppj set as in icoag = 1)
# runs the coagulation and condensation cases, computes the kernel of two equal particles
# (kernel_curves.F90, linked against complete4), and writes results.txt and issue2_switches.png.
# Build trees go to work/, run output to results/.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
# GLOMAP_BOX_REAL=8 builds with -fdefault-real-8 (64-bit REAL, as the UM runs); the default is
# glomap-box as shipped (default REAL, 4 bytes)
extra=""; [ "${GLOMAP_BOX_REAL:-4}" = 8 ] && extra="-fdefault-real-8"
fcflags="-O2 -ffree-line-length-none -fno-range-check $extra -Jbuild -Ibuild"
wd="$here/work-real${GLOMAP_BOX_REAL:-4}"   # build trees, one per precision
dbgflags="-O0 -g -ffree-line-length-none -fno-range-check -fcheck=bounds,pointer -ffpe-trap=invalid,zero,overflow -finit-real=snan $extra -Jbuild-debug -Ibuild-debug"
mkdir -p "$wd" "$here/results"
: > "$here/results/exit_codes.txt"

build() {   # build NAME [PATCH]
  mkdir -p "$wd/$1"
  git -C "$repo" archive HEAD src Makefile tools | tar -x -C "$wd/$1"
  if [ -n "${2:-}" ]; then patch -s -d "$wd/$1" -p1 < "$here/$2"; fi
  make -s -C "$wd/$1" FCFLAGS="$fcflags" > "$wd/$1/build.log" || exit 1
}
run() {     # run BUILD BIN TEMPLATE LABEL SED...
  local b=$1 bin=$2 tpl=$3 label=$4; shift 4
  local nml="$wd/$b/$label.nml" out="$here/results/${b}_${label}.csv"
  sed -e "s|@OUT@|$out|" "$@" "$here/$tpl" > "$nml"
  (cd "$wd/$b" && "$bin" "$nml" > "$wd/$b/$label.log" 2>&1)
  local e=$?
  echo "$b $label exit $e $(grep -h -m1 'UKCA ERROR' "$wd/$b/$label.log" 2>/dev/null)" >> "$here/results/exit_codes.txt"
}

build current
make -s -C "$wd/current" debug DEBUGFLAGS="$dbgflags" > "$wd/current/debug.log" || exit 1
build reject reject_unsupported.patch
build complete4 complete_icoag4.patch

for ic in 1 2 3 4 5; do run current ./bin/glomap_box coag_aitken.nml "coag_icoag$ic" -e "s|@ICOAG@|$ic|"; done
for ic in 1 4 5; do run current ./bin-debug/glomap_box coag_aitken.nml "coag_icoag${ic}_debug" -e "s|@ICOAG@|$ic|"; done
run complete4 ./bin/glomap_box coag_aitken.nml coag_icoag4 -e "s|@ICOAG@|4|"
for ic in 1 2 3 4 5; do run reject ./bin/glomap_box coag_aitken.nml "coag_icoag$ic" -e "s|@ICOAG@|$ic|"; done
for fd in "2 2" "1 1" "3 2" "2 3"; do
  set -- $fd
  run current ./bin/glomap_box cond_aitken.nml "cond_f$1_d$2" -e "s|@IFUCHS@|$1|" -e "s|@IDCMFP@|$2|"
  run current ./bin-debug/glomap_box cond_aitken.nml "cond_f$1_d$2_debug" -e "s|@IFUCHS@|$1|" -e "s|@IDCMFP@|$2|"
  run reject ./bin/glomap_box cond_aitken.nml "cond_f$1_d$2" -e "s|@IFUCHS@|$1|" -e "s|@IDCMFP@|$2|"
done

objs=$(ls "$wd"/complete4/build/*.o | grep -v '/glomap_box.o$')
gfortran -O2 -ffree-line-length-none -fno-range-check $extra -I"$wd/complete4/build" \
  -o "$wd/kernel_curves" "$here/kernel_curves.F90" $objs || exit 1
(cd "$here/results" && "$wd/kernel_curves")

python3 "$here/plot_issue2.py"
