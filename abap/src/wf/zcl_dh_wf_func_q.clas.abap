"! <p class="shorttext synchronized">DocHub flow function parameter query</p>
"! ZC_DH_WfFuncParam: tasarımcının parametre eşleme listesi. Hesap ZCL_DH_WF_IFACE.
"! Fonksiyon: izin listesinde etkin olanı herkes, sistemdeki herhangi birini yönetici okur (listeye eklemeden önce).
"! Sınıf: yalnız izin listesindeyse (class_params sınıfı oluşturur).
CLASS zcl_dh_wf_func_q DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.
    TYPES tt_row TYPE STANDARD TABLE OF zc_dh_wffuncparam WITH EMPTY KEY.

    "! İkisi de boşsa ya da okunamazsa boş.
    CLASS-METHODS rows
      IMPORTING iv_func   TYPE csequence
                iv_class  TYPE csequence
      RETURNING VALUE(rt) TYPE tt_row.
    "! Alan adlarını JSON dizisine yazar: ["A","B"].
    CLASS-METHODS to_json
      IMPORTING it_fields     TYPE string_table
      RETURNING VALUE(rv_json) TYPE string.
  PRIVATE SECTION.
    METHODS respond
      IMPORTING io_request  TYPE REF TO if_rap_query_request
                io_response TYPE REF TO if_rap_query_response
      CHANGING  ct_rows     TYPE STANDARD TABLE
      RAISING   cx_rap_query_provider.
ENDCLASS.

CLASS zcl_dh_wf_func_q IMPLEMENTATION.
  METHOD if_rap_query_provider~select.
    DATA lt_ranges TYPE if_rap_query_filter=>tt_name_range_pairs.
    DATA lv_func TYPE string.
    DATA lv_class TYPE string.
    TRY.
        lt_ranges = io_request->get_filter( )->get_as_ranges( ).
      CATCH cx_rap_query_filter_no_range.
        CLEAR lt_ranges.
    ENDTRY.
    " Yalnız tek EQ değeri kabul edilir.
    LOOP AT lt_ranges INTO DATA(ls_pair) WHERE name = `FUNCNAME` OR name = `CLASSNAME`.
      IF lines( ls_pair-range ) = 1 AND ls_pair-range[ 1 ]-sign = 'I' AND ls_pair-range[ 1 ]-option = 'EQ'.
        IF ls_pair-name = `FUNCNAME`.
          lv_func = ls_pair-range[ 1 ]-low.
        ELSE.
          lv_class = ls_pair-range[ 1 ]-low.
        ENDIF.
      ENDIF.
    ENDLOOP.
    DATA(lt_rows) = rows( iv_func = lv_func iv_class = lv_class ).
    respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_rows ).
  ENDMETHOD.

  METHOD rows.
    DATA lv_func TYPE c LENGTH 30.
    DATA lv_class TYPE c LENGTH 30.
    lv_func = to_upper( condense( iv_func ) ).
    lv_class = to_upper( condense( iv_class ) ).
    TRY.
        IF lv_func IS NOT INITIAL.
          IF zcl_dh_wf_iface=>is_allowed_func( lv_func ) = abap_false
             AND zcl_dh_auth=>get( )->is_admin( ) = abap_false.
            RETURN.
          ENDIF.
          rt = VALUE #( FOR p IN zcl_dh_wf_iface=>func_params( lv_func )
                        ( funcname = lv_func
                          param    = p-name
                          kind     = p-kind
                          type     = p-typename
                          optional = p-optional
                          fields   = to_json( p-fields ) ) ).
        ELSEIF lv_class IS NOT INITIAL.
          rt = VALUE #( FOR c IN zcl_dh_wf_iface=>class_params( lv_class )
                        ( classname = lv_class
                          param     = c-name
                          kind      = c-direction
                          type      = c-vtype
                          optional  = xsdbool( c-mandatory = abap_false )
                          fields    = `[]` ) ).
        ENDIF.
      CATCH zcx_dh.
        CLEAR rt.
    ENDTRY.
  ENDMETHOD.

  METHOD to_json.
    rv_json = `[`.
    LOOP AT it_fields INTO DATA(lv_field).
      rv_json = rv_json && COND string( WHEN sy-tabix > 1 THEN `,` )
                && `"` && escape( val = lv_field format = cl_abap_format=>e_json_string ) && `"`.
    ENDLOOP.
    rv_json = rv_json && `]`.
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
      " Sayfalama okunmazsa RAP isteği keser; $skip/$top burada uygulanır (zcl_dh_q_wf ile aynı).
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
