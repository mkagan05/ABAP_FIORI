*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py)

CLASS lhc_doctype DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR DocType RESULT result.
    METHODS validate_repo FOR VALIDATE ON SAVE
      IMPORTING keys FOR DocType~validateRepo.
ENDCLASS.

CLASS lhc_doctype IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Yönetim nesneleri: ZDH_APP ACTVT 02 (ZCL_DH_AUTH=>is_admin).
    DATA lv_auth TYPE abp_behv_auth.
    IF requested_authorizations IS INITIAL.
      RETURN.
    ENDIF.
    IF zcl_dh_auth=>get( )->is_admin( ) = abap_true.
      lv_auth = if_abap_behv=>auth-allowed.
    ELSE.
      lv_auth = if_abap_behv=>auth-unauthorized.
      APPEND VALUE #( %msg    = zcx_dh=>create( iv_msgno = '040' )
                      %global = if_abap_behv=>mk-on ) TO reported-doctype.
    ENDIF.
    result-%create = lv_auth.
    result-%update = lv_auth.
    result-%delete = lv_auth.
    result-%action-Edit = lv_auth.
  ENDMETHOD.

  METHOD validate_repo.
    READ ENTITIES OF zr_dh_doctype IN LOCAL MODE
      ENTITY DocType FIELDS ( RepoId ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_types).
    LOOP AT lt_types INTO DATA(ls_type).
      SELECT SINGLE @abap_true FROM zdh_repo WHERE repo_id = @ls_type-RepoId INTO @DATA(lv_exists).
      IF lv_exists = abap_false.
        APPEND VALUE #( %tky = ls_type-%tky ) TO failed-doctype.
        APPEND VALUE #( %tky            = ls_type-%tky
                        %msg            = zcx_dh=>create( iv_msgno = '020' iv_v1 = ls_type-Doctype )
                        %element-RepoId = if_abap_behv=>mk-on ) TO reported-doctype.
      ENDIF.
      CLEAR lv_exists.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

CLASS lhc_doctypefield DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS validate_vlist FOR VALIDATE ON SAVE
      IMPORTING keys FOR DocTypeField~validateVlist.
ENDCLASS.

CLASS lhc_doctypefield IMPLEMENTATION.
  METHOD validate_vlist.
    READ ENTITIES OF zr_dh_doctype IN LOCAL MODE
      ENTITY DocTypeField FIELDS ( Vlist ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_fields).
    LOOP AT lt_fields INTO DATA(ls_field) WHERE Vlist IS NOT INITIAL.
      SELECT SINGLE @abap_true FROM zdh_vlist WHERE vlist = @ls_field-Vlist INTO @DATA(lv_exists).
      IF lv_exists = abap_false.
        APPEND VALUE #( %tky = ls_field-%tky ) TO failed-doctypefield.
        APPEND VALUE #( %tky           = ls_field-%tky
                        %msg           = zcx_dh=>create( iv_msgno = '044' iv_v1 = ls_field-Vlist )
                        %element-Vlist = if_abap_behv=>mk-on ) TO reported-doctypefield.
      ENDIF.
      CLEAR lv_exists.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
