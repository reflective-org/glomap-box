#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Reproduces MetOffice/ukca#54 (UP-1, the factor of 3 in ukca_solvecoagnucl_v).
# Builds glomap-box from the committed HEAD twice, as is and with
# remove_factor3.patch applied, runs aitken_72h.nml in both with 900 s and 60 s
# steps, then writes results.txt and up1_factor3.png. Build trees go to work/.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
# GLOMAP_BOX_REAL=8 builds with -fdefault-real-8 (64-bit REAL, as the UM runs); the default is
# glomap-box as shipped (default REAL, 4 bytes)
extra=""; [ "${GLOMAP_BOX_REAL:-4}" = 8 ] && extra="-fdefault-real-8"
fcflags="-O2 -ffree-line-length-none -fno-range-check $extra -Jbuild -Ibuild"
wd="$here/work-real${GLOMAP_BOX_REAL:-4}"   # build trees, one per precision
dbgflags="-O0 -g -ffree-line-length-none -fno-range-check -fcheck=bounds,pointer -ffpe-trap=invalid,zero,overflow -finit-real=snan $extra -Jbuild-debug -Ibuild-debug"
mkdir -p "$wd" "$here/results"
for v in native fixed; do
  mkdir -p "$wd/$v"
  git -C "$repo" archive HEAD src Makefile tools | tar -x -C "$wd/$v"
  if [ "$v" = fixed ]; then
    patch -s -d "$wd/$v" -p1 < "$here/remove_factor3.patch"
  fi
  make -s -C "$wd/$v" FCFLAGS="$fcflags" > "$wd/$v/build.log"
  for dt in 900 60; do
    sed -e "s|@OUT@|$here/results/${v}_dt$dt.csv|" \
        -e "s|nsteps       = 288|nsteps       = $((72 * 3600 / dt))|" \
        -e "s|dt_chem      = 900.0|dt_chem      = $dt.0|" \
        -e "s|output_every = 4|output_every = $((3600 / dt))|" \
        "$here/aitken_72h.nml" > "$wd/$v/aitken_dt$dt.nml"
    (cd "$wd/$v" && ./bin/glomap_box "aitken_dt$dt.nml" > "run_dt$dt.log")
  done
done
python3 "$here/plot_up1.py"
