*&---------------------------------------------------------------------*
*& ZDH_PERM_SEED — M7a kurulum tohumu (docs/kurulum.md §18)
*& M7a ile indirme (DW) ve akış başlatma (WF) rolde ayrı izin oldu. Önceden belgeyi
*& görebilen herkes indirip akış başlatabiliyordu; eski davranışı korumak için RD
*& izni olan her (rol, tür) satırına eksikse DW ve WF eklenir. Tekrar çalıştırılabilir.
*& Varsayılan deneme kipidir (P_TEST): yalnız eklenecekleri sayar, ROLLBACK eder.
*& Yetki: ZDH_APP ACTVT 02 (yönetim).
*&---------------------------------------------------------------------*
REPORT zdh_perm_seed.

PARAMETERS p_test AS CHECKBOX DEFAULT abap_true.

START-OF-SELECTION.
  AUTHORITY-CHECK OBJECT 'ZDH_APP' ID 'ACTVT' FIELD '02'.
  IF sy-subrc <> 0.
    MESSAGE e040(zdh).
  ENDIF.

  DATA lt_new TYPE STANDARD TABLE OF zdh_role_perm WITH EMPTY KEY.
  SELECT role_id, doctype FROM zdh_role_perm WHERE action = 'RD' INTO TABLE @DATA(lt_rd).
  SELECT role_id, doctype, action FROM zdh_role_perm WHERE action = 'DW' OR action = 'WF'
    INTO TABLE @DATA(lt_have).
  LOOP AT lt_rd INTO DATA(ls_rd).
    LOOP AT VALUE string_table( ( `DW` ) ( `WF` ) ) INTO DATA(lv_action).
      IF NOT line_exists( lt_have[ role_id = ls_rd-role_id doctype = ls_rd-doctype action = lv_action ] ).
        APPEND VALUE #( role_id = ls_rd-role_id doctype = ls_rd-doctype action = lv_action ) TO lt_new.
      ENDIF.
    ENDLOOP.
  ENDLOOP.

  IF lt_new IS NOT INITIAL.
    INSERT zdh_role_perm FROM TABLE @lt_new ACCEPTING DUPLICATE KEYS.
  ENDIF.
  IF p_test = abap_true.
    ROLLBACK WORK.                                     "#EC CI_ROLLBACK
    WRITE: / |Deneme: { lines( lt_new ) } satır eklenecekti (DW/WF). P_TEST boş bırakılıp yeniden çalıştırın.|.
  ELSE.
    COMMIT WORK.
    WRITE: / |{ lines( lt_new ) } satır eklendi (DW/WF).|.
  ENDIF.
  LOOP AT lt_new INTO DATA(ls_new).
    WRITE: / ls_new-role_id, ls_new-doctype, ls_new-action.
  ENDLOOP.
