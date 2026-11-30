! SPDX-License-Identifier: Apache-2.0
! Coagulation kernel of two equal dry sulfate particles from ukca_coag_coff_v, for icoag = 1-4,
! at 220 K / 50 hPa and 288 K / 1000 hPa. Air mean free path and viscosity from set_box_env,
! which uses the ukca_aero_ctl expressions. Writes kernel_curves.csv (kernel in cm3 s-1).
PROGRAM kernel_curves
USE glomap_box_env_mod,   ONLY: box_env_type, set_box_env
USE ukca_coag_coff_v_mod, ONLY: ukca_coag_coff_v
USE ukca_constants,       ONLY: pi
USE ukca_types_mod,       ONLY: log_small
USE ukca_config_constants_mod, ONLY: init_config_constants
IMPLICIT NONE
INTEGER, PARAMETER :: nd = 81
TYPE(box_env_type) :: env
REAL :: d(nd), r(nd), v(nd), rho(nd), k(nd)
LOGICAL(KIND=log_small) :: mask(nd)
REAL :: tt(2) = [220.0, 288.0], pp(2) = [5000.0, 100000.0]
INTEGER :: i, ic, ip, u
CALL init_config_constants()
DO i = 1, nd
  d(i) = 1.0e-8 * 10.0**(2.0 * REAL(i - 1) / REAL(nd - 1))
END DO
r = d / 2.0
v = pi * d**3 / 6.0
rho = 1769.0
mask = .TRUE.
OPEN(NEWUNIT=u, FILE='kernel_curves.csv', STATUS='REPLACE')
WRITE(u, '(A)') 'T_K,p_Pa,icoag,d_m,kernel_cm3s'
DO ip = 1, 2
  CALL set_box_env(env, nd, tt(ip), pp(ip), 0.05, -1.0, 20000.0, 1000.0, 1.0)
  DO ic = 1, 4
    CALL ukca_coag_coff_v(nd, mask, r, r, v, v, rho, rho, env%mfpa, env%dvisc, env%t, k, 1, ic)
    DO i = 1, nd
      WRITE(u, '(F6.1,",",ES12.5,",",I1,",",ES13.6,",",ES13.6)') tt(ip), pp(ip), ic, d(i), k(i)
    END DO
  END DO
END DO
CLOSE(u)
END PROGRAM kernel_curves
