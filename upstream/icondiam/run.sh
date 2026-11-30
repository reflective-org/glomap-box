#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Reproduces MetOffice/ukca#56 (icondiam = 2 uses exp(0.5*aa**2*ln2 sigma) where Lehtinen et al.
# (2003) give exp(0.5*aa*ln2 sigma)). Builds glomap-box from the committed HEAD as is ("current")
# and with fix_icondiam.patch ("fixed") under work/; icondiam_check.F90 (linked against current)
# integrates ukca_cond_coff_v over each log-normal mode; box_uptake.nml measures the first-step
# H2SO4 uptake rate of an Aitken mode with icondiam = 1 and 2 (current) and 2 (fixed).
# plot_icondiam.py then writes results.txt and icondiam_uptake.png.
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
for v in current fixed; do
  mkdir -p "$wd/$v"
  git -C "$repo" archive HEAD src Makefile tools | tar -x -C "$wd/$v"
  if [ "$v" = fixed ]; then patch -s -d "$wd/$v" -p1 < "$here/fix_icondiam.patch"; fi
  make -s -C "$wd/$v" FCFLAGS="$fcflags" > "$wd/$v/build.log" || exit 1
done
objs=$(ls "$wd"/current/build/*.o | grep -v '/glomap_box.o$')
gfortran -O2 -ffree-line-length-none -fno-range-check $extra -I"$wd/current/build" \
  -o "$wd/icondiam_check" "$here/icondiam_check.F90" $objs || exit 1
(cd "$here/results" && "$wd/icondiam_check")
for run in "current 1" "current 2" "fixed 2"; do
  set -- $run
  sed -e "s|@OUT@|$here/results/box_$1_icondiam$2.csv|" -e "s|@ICONDIAM@|$2|" \
      "$here/box_uptake.nml" > "$wd/$1/box_icondiam$2.nml"
  (cd "$wd/$1" && ./bin/glomap_box "box_icondiam$2.nml" > "box_icondiam$2.log") || exit 1
done
python3 "$here/plot_icondiam.py"
