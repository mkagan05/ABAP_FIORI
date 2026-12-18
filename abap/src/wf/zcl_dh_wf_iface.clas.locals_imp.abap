"! Varsayılan okuyucu: SAP fonksiyon kütüphanesinden yalnız okur.
CLASS lcl_sap_reader DEFINITION FINAL.
  PUBLIC SECTION.
    INTERFACES zif_dh_wf_func_reader.
ENDCLASS.

CLASS lcl_sap_reader IMPLEMENTATION.
  METHOD zif_dh_wf_func_reader~exists.
    CALL FUNCTION 'FUNCTION_EXISTS'
      EXPORTING
        funcname           = iv_func
      EXCEPTIONS
        function_not_exist = 1
        OTHERS             = 2.
    rv = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  METHOD zif_dh_wf_func_reader~read.
    DATA lt_imp TYPE STANDARD TABLE OF rsimp WITH EMPTY KEY.
    DATA lt_cha TYPE STANDARD TABLE OF rscha WITH EMPTY KEY.
    DATA lt_exp TYPE STANDARD TABLE OF rsexp WITH EMPTY KEY.
    DATA lt_tbl TYPE STANDARD TABLE OF rstbl WITH EMPTY KEY.
    DATA lt_exc TYPE STANDARD TABLE OF rsexc WITH EMPTY KEY.
    DATA lt_doc TYPE STANDARD TABLE OF rsfdo WITH EMPTY KEY.
    DATA lt_src TYPE STANDARD TABLE OF rssource WITH EMPTY KEY.
    CALL FUNCTION 'RPY_FUNCTIONMODULE_READ_NEW'
      EXPORTING
        functionname       = iv_func
      TABLES
        import_parameter   = lt_imp
        changing_parameter = lt_cha
        export_parameter   = lt_exp
        tables_parameter   = lt_tbl
        exception_list     = lt_exc
        documentation      = lt_doc
        source             = lt_src
      EXCEPTIONS
        error_message      = 1
        function_not_found = 2
        invalid_name       = 3
        OTHERS             = 4.
    IF sy-subrc <> 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '193' iv_v1 = iv_func ).
    ENDIF.
    " Varsayılan değeri olan girdi de isteğe bağlıdır; çıktı hiç zorunlu değildir.
    LOOP AT lt_imp INTO DATA(ls_imp).
      APPEND VALUE #( name     = ls_imp-parameter
                      kind     = 'I'
                      typename = COND #( WHEN ls_imp-typ IS NOT INITIAL THEN ls_imp-typ ELSE ls_imp-dbfield )
                      optional = xsdbool( ls_imp-optional IS NOT INITIAL OR ls_imp-default IS NOT INITIAL ) ) TO rt.
    ENDLOOP.
    LOOP AT lt_exp INTO DATA(ls_exp).
      APPEND VALUE #( name     = ls_exp-parameter
                      kind     = 'E'
                      typename = COND #( WHEN ls_exp-typ IS NOT INITIAL THEN ls_exp-typ ELSE ls_exp-dbfield )
                      optional = abap_true ) TO rt.
    ENDLOOP.
    LOOP AT lt_cha INTO DATA(ls_cha).
      APPEND VALUE #( name     = ls_cha-parameter
                      kind     = 'C'
                      typename = COND #( WHEN ls_cha-typ IS NOT INITIAL THEN ls_cha-typ ELSE ls_cha-dbfield )
                      optional = xsdbool( ls_cha-optional IS NOT INITIAL OR ls_cha-default IS NOT INITIAL ) ) TO rt.
    ENDLOOP.
    LOOP AT lt_tbl INTO DATA(ls_tbl).
      APPEND VALUE #( name     = ls_tbl-parameter
                      kind     = 'T'
                      typename = COND #( WHEN ls_tbl-typ IS NOT INITIAL THEN ls_tbl-typ ELSE ls_tbl-dbstruct )
                      optional = xsdbool( ls_tbl-optional IS NOT INITIAL ) ) TO rt.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
