#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Reproduces MetOffice/ukca#58. Builds glomap-box from the committed HEAD as:
#   upstream  HEAD with patches/0001 reversed, i.e. UKCA's ukca_aero_step (release and debug)
#   head      HEAD as committed (patch 0001 = the UP-7 change)
#   fix11     HEAD + fix_up11.patch (larger cmessage in ukca_volume_mode)
# UP-7: nucl_case.nml in upstream release/debug and head release (outputs compared).
# UP-11: trip_volume_mode.F90 linked against head and fix11. Writes results.txt.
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
out="$here/results.txt"; : > "$out"
build() {   # build NAME [PATCH [-R]]  (the patch path may point inside the new tree)
  mkdir -p "$wd/$1"
  git -C "$repo" archive HEAD src Makefile tools patches | tar -x -C "$wd/$1"
  if [ -n "${2:-}" ]; then patch -s -d "$wd/$1" -p1 ${3:-} < "$2" || exit 1; fi
  make -s -C "$wd/$1" FCFLAGS="$fcflags" > "$wd/$1/build.log" || exit 1
}
build upstream "$wd/upstream/patches/0001-guard-msec_org-zero-index.patch" -R
make -s -C "$wd/upstream" debug DEBUGFLAGS="$dbgflags" > "$wd/upstream/debug.log" || exit 1
build head
build fix11 "$here/fix_up11.patch"

echo "UP-7 (nucl_case.nml, i_mode_setup = 1, nucleation on)" >> "$out"
for run in "upstream ./bin/glomap_box release" "upstream ./bin-debug/glomap_box debug" "head ./bin/glomap_box release"; do
  set -- $run
  sed "s|@OUT@|$here/results/up7_$1_$3.csv|" "$here/nucl_case.nml" > "$wd/$1/nucl_$3.nml"
  (cd "$wd/$1" && $2 "nucl_$3.nml" > "nucl_$3.log" 2>&1); e=$?
  echo "  $1 $3: exit $e  $(grep -h -m2 -E '^At line|Fortran runtime error' "$wd/$1/nucl_$3.log" | tr '\n' ' ')" >> "$out"
done
if cmp -s "$here/results/up7_upstream_release.csv" "$here/results/up7_head_release.csv"; then
  echo "  release output with and without the change: byte-identical" >> "$out"
else
  echo "  release output with and without the change: DIFFERENT" >> "$out"
fi

echo "UP-11 (trip_volume_mode.F90)" >> "$out"
for b in head fix11; do
  objs=$(ls "$wd"/$b/build/*.o | grep -v '/glomap_box.o$')
  gfortran -O2 -ffree-line-length-none -fno-range-check $extra -I"$wd/$b/build" \
    -o "$wd/trip_$b" "$here/trip_volume_mode.F90" $objs || exit 1
  "$wd/trip_$b" "$wd/head/nucl_release.nml" > "$wd/trip_$b.log" 2>&1; e=$?
  echo "  $b: exit $e  $(grep -h -m2 -E '^At line|Fortran runtime error|UKCA ERROR' "$wd/trip_$b.log" | tr '\n' ' ')" >> "$out"
done
cat "$out"
