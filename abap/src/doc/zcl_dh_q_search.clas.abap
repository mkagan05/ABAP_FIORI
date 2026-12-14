"! <p class="shorttext synchronized">DocHub search query</p>
"! ZC_DH_SearchResult sorgu sınıfı; koşullar ZCL_DH_SEARCH'te.
CLASS zcl_dh_q_search DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.
ENDCLASS.

CLASS zcl_dh_q_search IMPLEMENTATION.
  METHOD if_rap_query_provider~select.
    DATA lt_rows TYPE STANDARD TABLE OF zc_dh_searchresult WITH EMPTY KEY.

    DATA(lo_search) = NEW zcl_dh_search( zcl_dh_search=>from_query( io_request ) ).
    DATA(lo_paging) = io_request->get_paging( ).
    io_request->get_sort_elements( ).

    IF io_request->is_data_requested( ) = abap_true.
      DATA(lv_top) = lo_paging->get_page_size( ).
      IF lv_top = if_rap_query_paging=>page_size_unlimited.
        lv_top = 0.
      ENDIF.
      LOOP AT lo_search->find( iv_top = lv_top iv_skip = lo_paging->get_offset( ) ) INTO DATA(ls_hit).
        APPEND VALUE #( docid       = ls_hit-doc_id
                        doctype     = ls_hit-doctype
                        doctypetext = ls_hit-doctype_text
                        title       = ls_hit-title
                        orgid       = ls_hit-org_id
                        orgtext     = ls_hit-org_text
                        curver      = ls_hit-cur_ver
                        changedat   = ls_hit-changed_at
                        status      = ls_hit-status
                        createdat   = ls_hit-created_at
                        repoid      = ls_hit-repo_id
                        sapobj      = ls_hit-sap_obj
                        objkey      = ls_hit-obj_key
                        sectorid    = ls_hit-sector_id
                        orgpath     = ls_hit-org_path
                        fileformat  = ls_hit-file_format
                        filesize    = ls_hit-file_size
                        dispstatus  = ls_hit-disp_status
                        source      = ls_hit-source
                        foldertext  = ls_hit-folder_text
                        hold        = ls_hit-hold ) TO lt_rows.
      ENDLOOP.
      io_response->set_data( lt_rows ).
    ENDIF.
    IF io_request->is_total_numb_of_rec_requested( ) = abap_true.
      io_response->set_total_number_of_records( lo_search->count( ) ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
