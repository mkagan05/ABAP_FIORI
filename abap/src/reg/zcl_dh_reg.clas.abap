"! Evrak kuralları (plan M5 Ruling 2, 4): cevap süresi, durum geçişleri, zorunlu alanlar.
CLASS zcl_dh_reg DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    "! Boş kural → initial; W3/W10 iş günü (kayıt gününden sonraki ilk iş günü 1. gün), D30 takvim günü.
    CLASS-METHODS due_date
      IMPORTING iv_from   TYPE d
                iv_rule   TYPE zdh_reg_due_rule
      RETURNING VALUE(rv) TYPE d.
    "! Eylemler: register route reply answered send close.
    "! @raising zcx_dh | 140 bu durumda yapılamaz (&1 kaynak durum, &2 eylem)
    CLASS-METHODS check_transition
      IMPORTING iv_dir      TYPE zdh_reg_dir
                iv_from     TYPE zdh_reg_status
                iv_action   TYPE string
      RETURNING VALUE(rv_to) TYPE zdh_reg_status
      RAISING   zcx_dh.
    "! @raising zcx_dh | 137 zorunlu alan boş (&1 alan adı)
    CLASS-METHODS check_required
      IMPORTING is_reg TYPE zdh_reg
      RAISING   zcx_dh.
    "! Yalnız birim testleri için; boş referans gerçek takvime döner.
    CLASS-METHODS set_calendar_double IMPORTING io TYPE REF TO zif_dh_calendar.
  PRIVATE SECTION.
    CLASS-DATA go_calendar TYPE REF TO zif_dh_calendar.
    CLASS-METHODS calendar RETURNING VALUE(ro) TYPE REF TO zif_dh_calendar.
ENDCLASS.

CLASS zcl_dh_reg IMPLEMENTATION.
  METHOD set_calendar_double.
    go_calendar = io.
  ENDMETHOD.

  METHOD calendar.
    IF go_calendar IS NOT BOUND.
      go_calendar = NEW zcl_dh_calendar( ).
    ENDIF.
    ro = go_calendar.
  ENDMETHOD.

  METHOD due_date.
    CASE iv_rule.
      WHEN 'D30'.
        rv = iv_from + 30.
      WHEN 'W3' OR 'W10'.
        DATA(lv_need) = COND i( WHEN iv_rule = 'W3' THEN 3 ELSE 10 ).
        DATA(lo_cal) = calendar( ).
        rv = iv_from.
        DATA(lv_count) = 0.
        " 60 günlük üst sınır: tanımsız ya da bozuk takvimde döngü bitmeden kalmaz.
        DO 60 TIMES.
          rv = rv + 1.
          IF lo_cal->is_workday( rv ) = abap_true.
            lv_count = lv_count + 1.
            IF lv_count = lv_need.
              RETURN.
            ENDIF.
          ENDIF.
        ENDDO.
      WHEN OTHERS.
        CLEAR rv.
    ENDCASE.
  ENDMETHOD.

  METHOD check_transition.
    rv_to = COND #(
      WHEN iv_dir = 'I' AND iv_action = `register` AND iv_from = 'D' THEN 'H'
      WHEN iv_dir = 'I' AND iv_action = `route` AND ( iv_from = 'H' OR iv_from = 'W' ) THEN 'H'
      WHEN iv_dir = 'I' AND iv_action = `reply` AND ( iv_from = 'H' OR iv_from = 'W' ) THEN 'W'
      WHEN iv_dir = 'I' AND iv_action = `answered` AND ( iv_from = 'H' OR iv_from = 'W' ) THEN 'A'
      WHEN iv_dir = 'I' AND iv_action = `close` AND ( iv_from = 'H' OR iv_from = 'W' OR iv_from = 'A' ) THEN 'C'
      WHEN iv_dir = 'O' AND iv_action = `register` AND iv_from = 'D' THEN 'P'
      WHEN iv_dir = 'O' AND iv_action = `send` AND iv_from = 'P' THEN 'S' ).
    IF rv_to IS INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '140' iv_v1 = iv_from iv_v2 = iv_action ).
    ENDIF.
  ENDMETHOD.

  METHOD check_required.
    DATA(lv_field) = COND string(
      WHEN is_reg-party IS INITIAL THEN `PARTY`
      WHEN is_reg-subject IS INITIAL THEN `SUBJECT`
      WHEN is_reg-org_id IS INITIAL THEN `ORG_ID`
      WHEN is_reg-dir = 'I' AND is_reg-rtype IS INITIAL THEN `RTYPE`
      WHEN is_reg-dir = 'I' AND is_reg-channel IS INITIAL THEN `CHANNEL` ).
    IF lv_field IS NOT INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '137' iv_v1 = lv_field ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
