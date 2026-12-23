*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)

CLASS lhc_tag DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Tag RESULT result.
    METHODS set_created FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Tag~setCreated.
    METHODS validate_tag FOR VALIDATE ON SAVE
      IMPORTING keys FOR Tag~validateTag.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR Tag RESULT result.
ENDCLASS.

CLASS lhc_tag IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Herkes; satır sahipliği kaydetmede doğrulanır.
    DATA lv_auth TYPE zif_dh_types=>ty_behv_auth.
    IF requested_authorizations IS INITIAL.
      RETURN.
    ENDIF.
    lv_auth = if_abap_behv=>auth-allowed.
    result-%create = lv_auth.
    result-%delete = lv_auth.
  ENDMETHOD.

  METHOD set_created.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    MODIFY ENTITIES OF zr_dh_tag IN LOCAL MODE
      ENTITY Tag UPDATE FIELDS ( CreatedBy CreatedAt )
      WITH VALUE #( FOR k IN keys ( %tky = k-%tky CreatedBy = sy-uname CreatedAt = lv_now ) ).
  ENDMETHOD.

  METHOD validate_tag.
    CONSTANTS lc_max TYPE i VALUE 20.
    DATA(lo_auth) = zcl_dh_auth=>get( ).
    LOOP AT keys INTO DATA(ls_row).
      " Kayıtlı etiketler + bu işlemde eklenenler (aynı belge).
      SELECT COUNT(*) FROM zdh_tag WHERE doc_id = @ls_row-DocId AND tag <> @ls_row-Tag INTO @DATA(lv_saved).
      DATA(lv_new) = REDUCE i( INIT n = 0 FOR k IN keys WHERE ( DocId = ls_row-DocId ) NEXT n = n + 1 ).
      " Sabit uzunluklu alanda CA sondaki boşlukları da sayar: karşılaştırma sıkıştırılmış metinle yapılır.
      DATA(lv_tag) = condense( CONV string( ls_row-Tag ) ).
      IF lv_tag = `` OR ls_row-Tag <> to_lower( ls_row-Tag ) OR lv_tag CA '# '.
        APPEND VALUE #( %tky = ls_row-%tky ) TO failed-tag.
        APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '011' iv_v1 = 'Tag' iv_v2 = ls_row-Tag ) ) TO reported-tag.
      ELSEIF lo_auth->can_read( ls_row-DocId ) = abap_false.
        APPEND VALUE #( %tky = ls_row-%tky ) TO failed-tag.
        APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-tag.
      ELSEIF lv_saved + lv_new > lc_max.
        APPEND VALUE #( %tky = ls_row-%tky ) TO failed-tag.
        APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '110' iv_v1 = lc_max ) ) TO reported-tag.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_instance_authorizations.
    READ ENTITIES OF zr_dh_tag IN LOCAL MODE
      ENTITY Tag FIELDS ( CreatedBy ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows) FAILED failed.
    DATA(lo_auth) = zcl_dh_auth=>get( ).
    LOOP AT lt_rows INTO DATA(ls_row).
      DATA(lv_auth) = COND zif_dh_types=>ty_behv_auth( WHEN ls_row-CreatedBy = sy-uname OR lo_auth->is_admin( ) = abap_true THEN if_abap_behv=>auth-allowed
                                          ELSE if_abap_behv=>auth-unauthorized ).
      APPEND VALUE #( %tky    = ls_row-%tky
                      %delete = COND #( WHEN requested_authorizations-%delete = if_abap_behv=>mk-on THEN lv_auth ) )
             TO result.
      IF lv_auth = if_abap_behv=>auth-unauthorized.
        APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-tag.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
