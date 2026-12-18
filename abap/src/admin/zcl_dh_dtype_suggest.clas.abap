"! <p class="shorttext synchronized">DocHub index field suggestion</p>
"! "SAP'den alan öner" (plan M7c Ruling 4): SAP nesne türüyle aynı adlı tablonun (DD03L, etkin) alanlarından,
"! istemci alanı ve zaten tanımlı alanlar dışında, anahtar alanlar önce, en çok üç öneri.
CLASS zcl_dh_dtype_suggest DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CONSTANTS gc_max TYPE i VALUE 3.
    TYPES: BEGIN OF ty_field,
             fieldname TYPE zdh_techname,
             ftype     TYPE zdh_ftype,
             flen      TYPE i,
             sap_src   TYPE c LENGTH 40,
           END OF ty_field,
           tt_field TYPE STANDARD TABLE OF ty_field WITH EMPTY KEY.
    "! @parameter it_existing | belge türünde tanımlı teknik adlar (büyük harf)
    CLASS-METHODS for_object
      IMPORTING iv_obj      TYPE csequence
                it_existing TYPE string_table
      RETURNING VALUE(rt)   TYPE tt_field.
ENDCLASS.

CLASS zcl_dh_dtype_suggest IMPLEMENTATION.
  METHOD for_object.
    DATA(lv_tab) = to_upper( condense( CONV string( iv_obj ) ) ).
    IF lv_tab IS INITIAL.
      RETURN.
    ENDIF.
    SELECT fieldname, keyflag, inttype, leng, position FROM dd03l
      WHERE tabname = @lv_tab AND as4local = 'A' AND fieldname NOT LIKE '.%'
      INTO TABLE @DATA(lt_dd).
    " Anahtar alanlar önce, sonra tablo sırası.
    SORT lt_dd BY keyflag DESCENDING position ASCENDING.
    LOOP AT lt_dd INTO DATA(ls_dd).
      IF ls_dd-fieldname = 'MANDT' OR ls_dd-fieldname = 'CLIENT'
         OR line_exists( it_existing[ table_line = CONV string( ls_dd-fieldname ) ] ).
        CONTINUE.
      ENDIF.
      APPEND VALUE #( fieldname = ls_dd-fieldname
                      ftype     = SWITCH #( ls_dd-inttype WHEN 'D' THEN 'D' WHEN 'P' OR 'I' OR 'N' OR 'b' OR 's' OR '8'
                                            THEN 'N' ELSE 'C' )
                      flen      = CONV i( ls_dd-leng )
                      sap_src   = |{ lv_tab }-{ ls_dd-fieldname }| ) TO rt.
      IF lines( rt ) = gc_max.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
