"! <p class="shorttext synchronized">DocHub facet count query</p>
"! ZC_DH_FacetCount sorgu sınıfı; koşullar ZCL_DH_SEARCH'te.
CLASS zcl_dh_q_facet DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.
ENDCLASS.

CLASS zcl_dh_q_facet IMPLEMENTATION.
  METHOD if_rap_query_provider~select.
    DATA lt_rows TYPE STANDARD TABLE OF zc_dh_facetcount WITH EMPTY KEY.

    DATA(lo_search) = NEW zcl_dh_search( zcl_dh_search=>from_query( io_request ) ).
    io_request->get_paging( ).
    io_request->get_sort_elements( ).

    LOOP AT lo_search->facets( ) INTO DATA(ls_facet).
      APPEND VALUE #( field     = ls_facet-field
                      value     = ls_facet-value
                      valuetext = ls_facet-value_text
                      cnt       = ls_facet-cnt ) TO lt_rows.
    ENDLOOP.
    IF io_request->is_data_requested( ) = abap_true.
      io_response->set_data( lt_rows ).
    ENDIF.
    IF io_request->is_total_numb_of_rec_requested( ) = abap_true.
      io_response->set_total_number_of_records( lines( lt_rows ) ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
