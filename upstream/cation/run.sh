#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Reproduces MetOffice/ukca#57 (Na and NH4 cation slots swapped between ukca_volume_mode and the
# coefficient table in ukca_water_content_v). check_rows.py tests the table against salt data;
# glomap-box is built as committed ("current") and with fix_cation_slots.patch ("fixed") under
# work/, seasalt.nml is run at RH 0.40-0.90 in both, and plot_cation.py writes results.txt and
# cation_slots.png.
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
python3 "$here/check_rows.py" || exit 1
for v in current fixed; do
  mkdir -p "$wd/$v"
  git -C "$repo" archive HEAD src Makefile tools | tar -x -C "$wd/$v"
  if [ "$v" = fixed ]; then patch -s -d "$wd/$v" -p1 < "$here/fix_cation_slots.patch"; fi
  make -s -C "$wd/$v" FCFLAGS="$fcflags" > "$wd/$v/build.log" || exit 1
  for rh in 0.40 0.45 0.50 0.55 0.60 0.65 0.70 0.75 0.80 0.85 0.90; do
    sed -e "s|@RH@|$rh|" -e "s|@OUT@|$here/results/${v}_rh$rh.csv|" "$here/seasalt.nml" > "$wd/$v/rh$rh.nml"
    (cd "$wd/$v" && ./bin/glomap_box "rh$rh.nml" > "rh$rh.log") || exit 1
  done
done
python3 "$here/plot_cation.py"
