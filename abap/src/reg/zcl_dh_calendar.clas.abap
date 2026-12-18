"! İş günü: ZDH_CONFIG REG_CALENDAR (fabrika takvimi) doluysa o takvim, boşsa Pazartesi–Cuma.
CLASS zcl_dh_calendar DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zif_dh_calendar.
    CONSTANTS gc_key TYPE zdh_config-conf_key VALUE 'REG_CALENDAR'.
    METHODS constructor.
  PRIVATE SECTION.
    DATA mv_calendar TYPE scal-fcalid.
ENDCLASS.

CLASS zcl_dh_calendar IMPLEMENTATION.
  METHOD constructor.
    mv_calendar = to_upper( condense( zcl_dh_config=>get_instance( )->get_value( gc_key ) ) ).
  ENDMETHOD.

  METHOD zif_dh_calendar~is_workday.
    IF mv_calendar IS INITIAL.
      " 2026-12-07 bir Pazartesi: fark mod 7 → 0..4 hafta içi
      DATA(lv_dow) = ( iv_date - CONV d( '20261207' ) ) MOD 7.
      rv = xsdbool( lv_dow < 5 ).
      RETURN.
    ENDIF.
    DATA lv_indicator TYPE scal-indicator.
    CALL FUNCTION 'DATE_CONVERT_TO_FACTORYDATE'
      EXPORTING
        correct_option       = '+'
        date                 = iv_date
        factory_calendar_id  = mv_calendar
      IMPORTING
        workingday_indicator = lv_indicator
      EXCEPTIONS
        OTHERS               = 1.
    " Takvim hatasında (tanımsız takvim, aralık dışı) hafta içi kuralına düşülür.
    IF sy-subrc <> 0.
      rv = xsdbool( ( iv_date - CONV d( '20261207' ) ) MOD 7 < 5 ).
      RETURN.
    ENDIF.
    rv = xsdbool( lv_indicator IS INITIAL ).
  ENDMETHOD.
ENDCLASS.
