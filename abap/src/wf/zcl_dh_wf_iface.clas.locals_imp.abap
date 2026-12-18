"! Varsayılan okuyucu: fonksiyon kütüphanesi tablolarını (TFDIR, FUPARAREF) yalnız okur.
"! Kaynak kodu yüklenmez (RPY_FUNCTIONMODULE_READ_NEW değil): toplu iş kullanıcısı S_DEVELOP istemez.
CLASS lcl_sap_reader DEFINITION FINAL.
  PUBLIC SECTION.
    INTERFACES zif_dh_wf_func_reader.
ENDCLASS.

CLASS lcl_sap_reader IMPLEMENTATION.
  METHOD zif_dh_wf_func_reader~exists.
    SELECT SINGLE @abap_true FROM tfdir WHERE funcname = @iv_func INTO @rv.
  ENDMETHOD.

  METHOD zif_dh_wf_func_reader~read.
    " Etkin sürümün parametreleri, arayüzdeki sırayla. STRUCTURE: TYPE/LIKE başvurusu
    " (ör. BAPIRET2 ya da BAPIACHE09-COMP_CODE); boşsa tipsiz parametre.
    SELECT parameter, paramtype, structure, optional, defaultval, pposition FROM fupararef
      WHERE funcname = @iv_func AND r3state = 'A'
        AND ( paramtype = 'I' OR paramtype = 'E' OR paramtype = 'C' OR paramtype = 'T' )
      ORDER BY pposition, parameter
      INTO TABLE @DATA(lt_par).
    IF lt_par IS INITIAL AND zif_dh_wf_func_reader~exists( iv_func ) = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '193' iv_v1 = iv_func ).
    ENDIF.
    " Çıktı biçimi eskisiyle aynı: önce I, sonra E, C, T. Varsayılan değeri olan girdi de isteğe bağlıdır;
    " çıktı hiç zorunlu değildir.
    DO 4 TIMES.
      DATA(lv_kind) = substring( val = `IECT` off = sy-index - 1 len = 1 ).
      LOOP AT lt_par INTO DATA(ls_par) WHERE paramtype = lv_kind.
        APPEND VALUE #( name     = condense( CONV string( ls_par-parameter ) )
                        kind     = lv_kind
                        typename = condense( CONV string( ls_par-structure ) )
                        optional = xsdbool( lv_kind = 'E'
                                            OR ls_par-optional IS NOT INITIAL
                                            OR ( lv_kind <> 'T' AND ls_par-defaultval IS NOT INITIAL ) ) ) TO rt.
      ENDLOOP.
    ENDDO.
  ENDMETHOD.
ENDCLASS.
