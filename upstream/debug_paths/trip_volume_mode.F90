! SPDX-License-Identifier: Apache-2.0
! MetOffice/ukca#58 (UP-11): builds a normal soluble Aitken mode with the box model's init_state,
! sets its dry diameter to 0 and calls ukca_volume_mode directly, which trips the size check at
! L704-L708; the summary written into cmessage at L856-L876 then overflows its 256 characters.
PROGRAM trip_volume_mode
USE glomap_box_config_mod, ONLY: read_box_namelist, init_ukca_for_box, temperature, pressure,       &
    rel_humid, spec_humid, height, pbl_height, box_volume, nd_init, dp_init, mfrac_init,           &
    h2so4_init, sec_org_init, h2so4_prod, sec_org_prod
USE glomap_box_env_mod,    ONLY: box_env_type, set_box_env
USE glomap_box_state_mod,  ONLY: box_state_type, allocate_state, init_state, update_size
USE ukca_volume_mode_mod,  ONLY: ukca_volume_mode
USE ukca_config_specification_mod, ONLY: glomap_variables
IMPLICIT NONE
TYPE(box_env_type)   :: env
TYPE(box_state_type) :: st
CHARACTER(LEN=512) :: nml
CALL GET_COMMAND_ARGUMENT(1, nml)
CALL read_box_namelist(TRIM(nml))
CALL init_ukca_for_box()
CALL set_box_env(env, 1, temperature, pressure, rel_humid, spec_humid, height, pbl_height, box_volume)
CALL allocate_state(st, 1)
CALL init_state(st, env, nd_init, dp_init, mfrac_init, h2so4_init, sec_org_init, h2so4_prod, sec_org_prod)
CALL update_size(st, env)
WRITE(*,'(A,ES12.4,A,ES12.4)') 'before: Aitken N = ', st%nd(1,2), '  dry diameter (m) = ', st%drydp(1,2)
st%drydp(1,2) = 0.0
WRITE(*,'(A)') 'Aitken dry diameter set to 0; calling ukca_volume_mode directly'
CALL ukca_volume_mode(glomap_variables, st%nbox, st%nd, st%md, st%mdt, env%rh, st%dvol, st%drydp,  &
                      env%t, env%pmid, env%s, st%mdwat, st%wvol, st%wetdp, st%rhopar, st%pvol, st%pvol_wat)
WRITE(*,'(A)') 'returned from ukca_volume_mode'
END PROGRAM trip_volume_mode
