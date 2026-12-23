"! <p class="shorttext synchronized">DocHub storage: SAP Content Server</p>
"! KPro HTTP Content Server arayüzü (SCMS_HTTP_*). Belge kimliği DocHub tarafından
"! üretilir (UUID); bileşen adı 'data'. Depo kimliği ZDH_REPO'dan (OAC0) gelir.
"! Bu sınıf yalnız gerçek Content Server ile test edilebilir (kurulum kabul testi).
CLASS zcl_dh_storage_cs DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zif_dh_storage.
    METHODS constructor IMPORTING iv_repo_id TYPE zdh_repo_id.
  PRIVATE SECTION.
    CONSTANTS gc_comp_id TYPE c LENGTH 4 VALUE 'data'.
    DATA mv_repo_id TYPE zdh_repo_id.
    DATA mv_server TYPE zdh_repo-server_id.
    "! Plan M7b Ruling 2: her Content Server çağrısı çağrı günlüğüne (işlem, süre, sonuç).
    METHODS log
      IMPORTING iv_op    TYPE string
                iv_start TYPE i
                iv_ok    TYPE abap_bool.
    METHODS raise_storage_error
      IMPORTING iv_step TYPE string
      RAISING   zcx_dh.
ENDCLASS.


CLASS zcl_dh_storage_cs IMPLEMENTATION.

  METHOD constructor.
    mv_repo_id = iv_repo_id.
    SELECT SINGLE server_id FROM zdh_repo WHERE repo_id = @iv_repo_id INTO @mv_server.
  ENDMETHOD.

  METHOD log.
    zcl_dh_int_log=>add( iv_code   = 'CS'
                         iv_op     = |{ iv_op } · { mv_repo_id }|
                         iv_ms     = zcl_dh_int_log=>elapsed( iv_start )
                         iv_result = COND #( WHEN iv_ok = abap_true THEN 'S' ELSE 'E' )
                         iv_msg    = COND string( WHEN iv_ok = abap_false THEN |{ sy-msgid } { sy-msgno } { sy-msgv1 }| )
                         iv_server = mv_server ).
  ENDMETHOD.

  METHOD raise_storage_error.
    DATA(lv_detail) = |{ iv_step } { mv_repo_id }: { sy-msgid } { sy-msgno } { sy-msgv1 }|.
    RAISE EXCEPTION zcx_dh=>create( iv_msgno = '021' iv_v1 = lv_detail ).
  ENDMETHOD.

  METHOD zif_dh_storage~create.
    DATA lt_bin TYPE STANDARD TABLE OF sdokcntbin WITH EMPTY KEY.
    DATA lv_length TYPE i.
    DATA lv_doc_id TYPE c LENGTH 32.
    DATA lv_mime TYPE c LENGTH 128.

    TRY.
        lv_doc_id = cl_system_uuid=>create_uuid_c32_static( ).
      CATCH cx_uuid_error.
        raise_storage_error( `UUID` ).
    ENDTRY.

    CALL FUNCTION 'SCMS_XSTRING_TO_BINARY'
      EXPORTING buffer        = iv_content
      IMPORTING output_length = lv_length
      TABLES    binary_tab    = lt_bin.

    lv_mime = iv_mime.
    DATA(lv_start) = zcl_dh_int_log=>start( ).
    " Tek bileşen: SCMS_HTTP_CREATE (CREATE_TABLE çok bileşenli, COMPS ister; 7.57 ATC tur 3).
    CALL FUNCTION 'SCMS_HTTP_CREATE'
      EXPORTING  mandt    = sy-mandt
                 crep_id  = mv_repo_id
                 doc_id   = lv_doc_id
                 comp_id  = gc_comp_id
                 mimetype = lv_mime
                 length   = lv_length
      TABLES     data     = lt_bin
      EXCEPTIONS OTHERS   = 1.
    DATA(lv_rc) = sy-subrc.
    log( iv_op = `create` iv_start = lv_start iv_ok = xsdbool( lv_rc = 0 ) ).
    IF lv_rc <> 0.
      raise_storage_error( `CREATE` ).
    ENDIF.
    rv_storage_id = lv_doc_id.
  ENDMETHOD.

  METHOD zif_dh_storage~read.
    DATA lt_bin TYPE STANDARD TABLE OF sdokcntbin WITH EMPTY KEY.
    DATA lv_length TYPE i.
    DATA lv_doc_id TYPE c LENGTH 32.

    lv_doc_id = iv_storage_id.
    DATA(lv_start) = zcl_dh_int_log=>start( ).
    CALL FUNCTION 'SCMS_HTTP_GET'
      EXPORTING  mandt   = sy-mandt
                 crep_id = mv_repo_id
                 doc_id  = lv_doc_id
                 comp_id = gc_comp_id
      IMPORTING  length  = lv_length
      TABLES     data    = lt_bin
      EXCEPTIONS OTHERS  = 1.
    DATA(lv_rc) = sy-subrc.
    log( iv_op = `get` iv_start = lv_start iv_ok = xsdbool( lv_rc = 0 ) ).
    IF lv_rc <> 0.
      raise_storage_error( `READ` ).
    ENDIF.

    CALL FUNCTION 'SCMS_BINARY_TO_XSTRING'
      EXPORTING  input_length = lv_length
      IMPORTING  buffer       = rv_content
      TABLES     binary_tab   = lt_bin
      EXCEPTIONS OTHERS       = 1.
    IF sy-subrc <> 0.
      raise_storage_error( `CONVERT` ).
    ENDIF.
  ENDMETHOD.

  METHOD zif_dh_storage~delete.
    DATA lv_doc_id TYPE c LENGTH 32.
    lv_doc_id = iv_storage_id.
    DATA(lv_start) = zcl_dh_int_log=>start( ).
    CALL FUNCTION 'SCMS_HTTP_DELETE'
      EXPORTING  mandt   = sy-mandt
                 crep_id = mv_repo_id
                 doc_id  = lv_doc_id
      EXCEPTIONS OTHERS  = 1.
    DATA(lv_rc) = sy-subrc.
    log( iv_op = `delete` iv_start = lv_start iv_ok = xsdbool( lv_rc = 0 ) ).
    IF lv_rc <> 0.
      raise_storage_error( `DELETE` ).
    ENDIF.
  ENDMETHOD.

ENDCLASS.
