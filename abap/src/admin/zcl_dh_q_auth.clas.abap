"! <p class="shorttext synchronized">DocHub authorization analysis queries</p>
"! ZC_DH_EffAuth ve ZC_DH_AuthStep (plan M7a Task 3). Hesap ZCL_DH_AUTH'ta (explain, matrix, decide).
"! Özel varlıklarda DCL olmadığından erişim burada: kişi kendisini, yönetici (ZDH_APP 02) herkesi görür.
"! Uname süzgeci yoksa boş sonuç.
CLASS zcl_dh_q_auth DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.
    TYPES tt_eff TYPE STANDARD TABLE OF zc_dh_effauth WITH EMPTY KEY.
    TYPES tt_step TYPE STANDARD TABLE OF zc_dh_authstep WITH EMPTY KEY.
    CLASS-METHODS may_view
      IMPORTING iv_uname  TYPE syuname
      RETURNING VALUE(rv) TYPE abap_bool.
    CLASS-METHODS eff_rows
      IMPORTING iv_uname  TYPE syuname
      RETURNING VALUE(rt) TYPE tt_eff.
    "! iv_docno: belge kimliği (32 onaltılık ya da tireli) ya da başlığı (büyük/küçük harf duyarsız); bulunamazsa 0 satır.
    "! Belge verilip tür verilmezse belgenin türü kullanılır ("Belge ile test et").
    CLASS-METHODS step_rows
      IMPORTING iv_uname   TYPE syuname
                iv_doctype TYPE zdh_doctype
                iv_action  TYPE zdh_action
                iv_docno   TYPE csequence OPTIONAL
      RETURNING VALUE(rt)  TYPE tt_step.
  PRIVATE SECTION.
    CLASS-METHODS find_doc
      IMPORTING iv_docno  TYPE csequence
      RETURNING VALUE(rv) TYPE zdh_uuid.
    METHODS filter_value
      IMPORTING it_ranges TYPE if_rap_query_filter=>tt_name_range_pairs
                iv_name   TYPE string
      RETURNING VALUE(rv) TYPE string.
    METHODS respond
      IMPORTING io_request  TYPE REF TO if_rap_query_request
                io_response TYPE REF TO if_rap_query_response
      CHANGING  ct_rows     TYPE STANDARD TABLE
      RAISING   cx_rap_query_provider.
ENDCLASS.

CLASS zcl_dh_q_auth IMPLEMENTATION.
  METHOD if_rap_query_provider~select.
    DATA lt_ranges TYPE if_rap_query_filter=>tt_name_range_pairs.
    DATA lt_eff TYPE tt_eff.
    DATA lt_step TYPE tt_step.
    TRY.
        lt_ranges = io_request->get_filter( )->get_as_ranges( ).
      CATCH cx_rap_query_filter_no_range.
        CLEAR lt_ranges.
    ENDTRY.
    DATA(lv_uname) = CONV syuname( to_upper( filter_value( it_ranges = lt_ranges iv_name = `UNAME` ) ) ).
    CASE io_request->get_entity_id( ).
      WHEN 'ZC_DH_EFFAUTH'.
        IF lv_uname IS NOT INITIAL.
          lt_eff = eff_rows( lv_uname ).
        ENDIF.
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_eff ).
      WHEN 'ZC_DH_AUTHSTEP'.
        DATA(lv_doctype) = CONV zdh_doctype( filter_value( it_ranges = lt_ranges iv_name = `DOCTYPE` ) ).
        DATA(lv_action) = CONV zdh_action( filter_value( it_ranges = lt_ranges iv_name = `ACTION` ) ).
        DATA(lv_docno) = filter_value( it_ranges = lt_ranges iv_name = `DOCNO` ).
        IF lv_uname IS NOT INITIAL AND ( lv_doctype IS NOT INITIAL OR lv_docno IS NOT INITIAL )
           AND lv_action IS NOT INITIAL.
          lt_step = step_rows( iv_uname   = lv_uname
                               iv_doctype = lv_doctype
                               iv_action  = lv_action
                               iv_docno   = lv_docno ).
        ENDIF.
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_step ).
    ENDCASE.
  ENDMETHOD.

  METHOD may_view.
    rv = xsdbool( iv_uname = sy-uname OR zcl_dh_auth=>get( )->is_admin( ) = abap_true ).
  ENDMETHOD.

  METHOD eff_rows.
    IF may_view( iv_uname ) = abap_false.
      RETURN.
    ENDIF.
    LOOP AT zcl_dh_auth=>get( iv_uname )->matrix( ) INTO DATA(ls_cell).
      DATA(lt_src) = VALUE string_table( FOR s IN ls_cell-sources ( |{ s-role_id }:{ s-scope }:{ s-org_id }| ) ).
      APPEND VALUE #( uname   = iv_uname
                      doctype = ls_cell-doctype
                      action  = ls_cell-action
                      allowed = ls_cell-allowed
                      locked  = ls_cell-locked
                      sources = concat_lines_of( table = lt_src sep = `;` ) ) TO rt.
    ENDLOOP.
  ENDMETHOD.

  METHOD step_rows.
    DATA lv_doc TYPE zdh_uuid.
    IF may_view( iv_uname ) = abap_false.
      RETURN.
    ENDIF.
    DATA(lv_doctype) = iv_doctype.
    IF iv_docno IS NOT INITIAL.
      lv_doc = find_doc( iv_docno ).
      IF lv_doc IS INITIAL.
        RETURN.
      ENDIF.
      " Yönetici olmayan kişi yalnız görebildiği belgeyi sorabilir (yoklama ile başlık/birim sızmasın).
      DATA(lo_me) = zcl_dh_auth=>get( ).
      IF lo_me->is_admin( ) = abap_false AND lo_me->can_read( lv_doc ) = abap_false.
        RETURN.
      ENDIF.
      SELECT SINGLE title, org_id, doctype FROM zdh_doc WHERE doc_id = @lv_doc INTO @DATA(ls_doc).
      IF lv_doctype IS INITIAL.
        lv_doctype = ls_doc-doctype.
      ENDIF.
    ENDIF.
    IF lv_doctype IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lt_steps) = zcl_dh_auth=>get( iv_uname )->explain( iv_doctype = lv_doctype iv_action = iv_action
                                                            iv_doc_id = lv_doc ).
    DATA(lv_verdict) = COND char1( WHEN zcl_dh_auth=>decide( lt_steps ) = abap_true THEN 'P' ELSE 'F' ).
    LOOP AT lt_steps INTO DATA(ls_step).
      APPEND VALUE #( uname    = iv_uname
                      doctype  = lv_doctype
                      action   = iv_action
                      no       = ls_step-no
                      result   = ls_step-result
                      detail   = ls_step-detail
                      verdict  = lv_verdict
                      docno    = iv_docno
                      docid    = lv_doc
                      doctitle = ls_doc-title
                      orgid    = ls_doc-org_id ) TO rt.
    ENDLOOP.
  ENDMETHOD.

  METHOD find_doc.
    DATA(lv_text) = condense( CONV string( iv_docno ) ).
    " Kimlik 32 onaltılık ya da OData biçiminde tireli (8-4-4-4-12) gelebilir.
    DATA(lv_hex) = lv_text.
    IF matches( val = lv_hex regex = `[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}` ).
      lv_hex = replace( val = lv_hex sub = `-` with = `` occ = 0 ).
    ENDIF.
    IF strlen( lv_hex ) = 32 AND matches( val = lv_hex regex = `[0-9A-Fa-f]{32}` ).
      DATA(lv_id) = CONV zdh_uuid( to_upper( lv_hex ) ).
      SELECT SINGLE doc_id FROM zdh_doc WHERE doc_id = @lv_id INTO @rv.
      IF rv IS NOT INITIAL.
        RETURN.
      ENDIF.
    ENDIF.
    DATA(lv_upper) = to_upper( lv_text ).
    SELECT doc_id FROM zdh_doc WHERE upper( title ) = @lv_upper ORDER BY doc_id INTO @rv UP TO 1 ROWS.
    ENDSELECT.
  ENDMETHOD.

  METHOD filter_value.
    READ TABLE it_ranges INTO DATA(ls_pair) WITH KEY name = iv_name.
    IF sy-subrc = 0 AND ls_pair-range IS NOT INITIAL.
      rv = ls_pair-range[ 1 ]-low.
    ENDIF.
  ENDMETHOD.

  METHOD respond.
    DATA lt_order TYPE abap_sortorder_tab.
    LOOP AT io_request->get_sort_elements( ) INTO DATA(ls_sort).
      APPEND VALUE #( name = ls_sort-element_name descending = ls_sort-descending ) TO lt_order.
    ENDLOOP.
    IF lt_order IS NOT INITIAL.
      SORT ct_rows BY (lt_order).
    ENDIF.
    IF io_request->is_total_numb_of_rec_requested( ) = abap_true.
      io_response->set_total_number_of_records( lines( ct_rows ) ).
    ENDIF.
    IF io_request->is_data_requested( ) = abap_true.
      DATA(lo_paging) = io_request->get_paging( ).
      DATA(lv_offset) = lo_paging->get_offset( ).
      DATA(lv_size) = lo_paging->get_page_size( ).
      IF lv_offset > 0.
        DELETE ct_rows TO lv_offset.
      ENDIF.
      IF lv_size <> if_rap_query_paging=>page_size_unlimited AND lines( ct_rows ) > lv_size.
        DELETE ct_rows FROM lv_size + 1.
      ENDIF.
      io_response->set_data( ct_rows ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
