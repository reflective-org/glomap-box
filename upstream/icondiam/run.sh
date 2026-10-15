#!/usr/bin/env bash
# Reproduces MetOffice/ukca#56 (icondiam = 2 uses exp(0.5*aa**2*ln2 sigma) where Lehtinen et al.
# (2003) give exp(0.5*aa*ln2 sigma)). Builds glomap-box from the committed HEAD as is ("current")
# and with fix_icondiam.patch ("fixed") under work/; icondiam_check.F90 (linked against current)
# integrates ukca_cond_coff_v over each log-normal mode; box_uptake.nml measures the first-step
# H2SO4 uptake rate of an Aitken mode with icondiam = 1 and 2 (current) and 2 (fixed).
# plot_icondiam.py then writes results.txt and icondiam_uptake.png.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
mkdir -p "$here/work" "$here/results"
for v in current fixed; do
  mkdir -p "$here/work/$v"
  git -C "$repo" archive HEAD src Makefile tools | tar -x -C "$here/work/$v"
  if [ "$v" = fixed ]; then patch -s -d "$here/work/$v" -p1 < "$here/fix_icondiam.patch"; fi
  make -s -C "$here/work/$v" > "$here/work/$v/build.log" || exit 1
done
objs=$(ls "$here"/work/current/build/*.o | grep -v '/glomap_box.o$')
gfortran -O2 -ffree-line-length-none -fno-range-check -I"$here/work/current/build" \
  -o "$here/work/icondiam_check" "$here/icondiam_check.F90" $objs || exit 1
(cd "$here/results" && "$here/work/icondiam_check")
for run in "current 1" "current 2" "fixed 2"; do
  set -- $run
  sed -e "s|@OUT@|$here/results/box_$1_icondiam$2.csv|" -e "s|@ICONDIAM@|$2|" \
      "$here/box_uptake.nml" > "$here/work/$1/box_icondiam$2.nml"
  (cd "$here/work/$1" && ./bin/glomap_box "box_icondiam$2.nml" > "box_icondiam$2.log") || exit 1
done
python3 "$here/plot_icondiam.py"
