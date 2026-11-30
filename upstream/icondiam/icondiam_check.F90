! SPDX-License-Identifier: Apache-2.0
! Uptake of a whole log-normal mode, exact (ukca_cond_coff_v integrated over the mode) against
! N * cc(r) at the radius each icondiam option uses: the median (icondiam = 1),
! r_g*exp(0.5*aa**2*ln(sg)**2) (icondiam = 2 as coded in ukca_conden) and
! r_g*exp(0.5*aa*ln(sg)**2) (Lehtinen et al. 2003). H2SO4, ifuchs = 2, idcmfp = 2, se = 1
! (the UM settings), at 220 K / 50 hPa and 288 K / 1000 hPa. Writes icondiam_check.csv.
PROGRAM icondiam_check
USE glomap_box_env_mod,   ONLY: box_env_type, set_box_env
USE ukca_cond_coff_v_mod, ONLY: ukca_cond_coff_v
USE ukca_types_mod,       ONLY: log_small
USE ukca_config_constants_mod, ONLY: init_config_constants
IMPLICIT NONE
INTEGER, PARAMETER :: nq = 401, nd = 81
REAL, PARAMETER :: mmcg = 0.098, dmol = 4.5e-10, se = 1.0, difvol = 51.96
CHARACTER(LEN=4) :: mname(4) = ['nuc ', 'ait ', 'acc ', 'cor ']
REAL :: sg(4) = [1.59, 1.59, 1.40, 2.0], aa(4) = [2.0, 1.9, 1.5, 1.1]
REAL :: tt(2) = [220.0, 288.0], pp(2) = [5000.0, 100000.0]
TYPE(box_env_type) :: env
REAL :: x(nq), w(nq), rq(nq), cq(nq), sq(nq), r3(nq), c3(nq), s3(nq)
LOGICAL(KIND=log_small) :: mask(nq)
REAL :: rg, ls, exact, cmed, ccod, cleh
INTEGER :: ip, im, id, i, u
CALL init_config_constants()
mask = .TRUE.
DO i = 1, nq                      ! standard normal points on +-7 sd, trapezoid weights
  x(i) = -7.0 + 14.0 * REAL(i - 1) / REAL(nq - 1)
  w(i) = EXP(-0.5 * x(i)**2) / SQRT(2.0 * 3.14159265358979) * 14.0 / REAL(nq - 1)
END DO
w(1) = 0.5 * w(1); w(nq) = 0.5 * w(nq)
OPEN(NEWUNIT=u, FILE='icondiam_check.csv', STATUS='REPLACE')
WRITE(u, '(A)') 'T_K,p_Pa,mode,sigma_g,aa,dg_nm,median_over_exact,coded_over_exact,lehtinen_over_exact'
DO ip = 1, 2
  CALL set_box_env(env, nq, tt(ip), pp(ip), 0.05, -1.0, 20000.0, 1000.0, 1.0)
  DO im = 1, 4
    ls = LOG(sg(im))
    DO id = 1, nd
      rg = 0.5e-9 * 10.0**(4.0 * REAL(id - 1) / REAL(nd - 1))       ! median diameter 1 nm - 10 um
      rq = rg * EXP(x * ls)
      CALL ukca_cond_coff_v(nq, mask, rq, env%tsqrt, env%airdm3, env%rhoa, mmcg, se, dmol, 2, cq, sq, &
                            env%pmid, env%t, difvol, 2)
      exact = SUM(w * cq)
      r3 = [rg, rg * EXP(0.5 * aa(im)**2 * ls**2), rg * EXP(0.5 * aa(im) * ls**2), (rg, i = 4, nq)]
      CALL ukca_cond_coff_v(nq, mask, r3, env%tsqrt, env%airdm3, env%rhoa, mmcg, se, dmol, 2, c3, s3, &
                            env%pmid, env%t, difvol, 2)
      cmed = c3(1); ccod = c3(2); cleh = c3(3)
      WRITE(u, '(F6.1,",",ES11.4,",",A,",",F5.2,",",F4.1,",",ES12.5,3(",",F9.5))') tt(ip), pp(ip), &
        TRIM(mname(im)), sg(im), aa(im), 2.0e9 * rg, cmed / exact, ccod / exact, cleh / exact
    END DO
  END DO
END DO
CLOSE(u)
END PROGRAM icondiam_check
