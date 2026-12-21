"! <p class="shorttext synchronized">DocHub flow system step try query</p>
"! ZC_DH_WfTry: tasarımcıda SAP/kod adımını dener. Kaydedilmiş sürümün (Flow + Ver) adımı (Step) uzaktan
"! çağrılabilen Z_DH_WF_TRY ile DESTINATION 'NONE' üzerinden ayrı oturumda çalışır; o fonksiyon sonunda her
"! zaman ROLLBACK WORK yapar, hiç COMMIT etmez (commit ayarı yok sayılır). Kendi içinde COMMIT eden fonksiyonun
"! değişiklikleri kalır (tasarımcı uyarır).
"! Yalnız yönetici: değilse tek E satırı (194), fonksiyon çağrılmaz (Z_DH_WF_TRY de ayrıca bakar).
"! RFC hatası (SYSTEM_FAILURE: kısa döküm dahil, COMMUNICATION_FAILURE) sorguyu düşürmez: E satırı (189 + ileti).
"! Değişkenler veritabanına yazılmaz (ZCL_DH_WF_VARS örneksiz), günlük yazılmaz; değerler yalnız istek yapana döner.
"! Satırlar: S özet (Name hedef, MsgType S/E), E hata, O çıktı parametresi, R RETURN iletisi, V değişkenin sonraki
"! değeri (adım hata verirse motor gibi: adım öncesi değerler + returnVar'a RETURN metni).
CLASS zcl_dh_wf_try_q DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.
    TYPES tt_row TYPE STANDARD TABLE OF zc_dh_wftry WITH EMPTY KEY.
    " Sonuç satırı (Z_DH_WF_TRY'nin JSON'u; Flow/Ver/Step/Seq sorguda eklenir).
    TYPES: BEGIN OF ty_line,
             kind     TYPE c LENGTH 1,
             name     TYPE string,
             value    TYPE string,
             msg_type TYPE c LENGTH 1,
           END OF ty_line,
           tt_line TYPE STANDARD TABLE OF ty_line WITH EMPTY KEY.
    TYPES: BEGIN OF ty_filter,
             flow TYPE zdh_wf_id,
             ver  TYPE i,
             step TYPE zdh_wf_step_id,
             vars TYPE string,
           END OF ty_filter.
    TYPES: BEGIN OF ty_var,
             name  TYPE string,
             value TYPE string,
           END OF ty_var,
           tt_var TYPE SORTED TABLE OF ty_var WITH UNIQUE KEY name.
    CONSTANTS gc_max_vars TYPE i VALUE 1333.

    "! Flow, Ver, Step, Vars: yalnız tek I EQ değeri; diğerleri yok sayılır.
    CLASS-METHODS filter
      IMPORTING it_ranges TYPE if_rap_query_filter=>tt_name_range_pairs
      RETURNING VALUE(rs) TYPE ty_filter.
    "! Yönetici değilse tek E satırı (194), çağrı yok; Flow, Ver ya da Step eksikse boş; değilse RFC.
    CLASS-METHODS rows
      IMPORTING is_filter TYPE ty_filter
      RETURNING VALUE(rt) TYPE tt_row.
    "! Z_DH_WF_TRY gövdesi (o fonksiyonun ayrı oturumunda; COMMIT/ROLLBACK yok, fonksiyon geri alır).
    CLASS-METHODS execute
      IMPORTING iv_flow   TYPE zdh_wf_id
                iv_ver    TYPE i
                iv_step   TYPE zdh_wf_step_id
                iv_vars   TYPE string OPTIONAL
      RETURNING VALUE(rt) TYPE tt_line.
    "! Değişken başlangıç değerleri: JSON nesnesi {"AD":"değer"} (ad büyük harfe çevrilir); bozuksa 189.
    CLASS-METHODS parse_vars
      IMPORTING iv_json   TYPE string
      RETURNING VALUE(rt) TYPE tt_var
      RAISING   zcx_dh.
    "! Adım sonucunun satırları: S, (hata) E, O, R, V.
    CLASS-METHODS result_lines
      IMPORTING iv_target TYPE string
                iv_return TYPE string
                is_res    TYPE zcl_dh_wf_fcall=>ty_result
                it_before TYPE zcl_dh_wf_vars=>tt_name_value
                it_after  TYPE zcl_dh_wf_vars=>tt_name_value
      RETURNING VALUE(rt) TYPE tt_line.
    CLASS-METHODS to_json
      IMPORTING it_lines      TYPE tt_line
      RETURNING VALUE(rv_json) TYPE string.
    CLASS-METHODS from_json
      IMPORTING iv_json   TYPE string
      RETURNING VALUE(rt) TYPE tt_line.

  PRIVATE SECTION.
    "! Test dikişi (yerel dost test sınıfı): açıkken RFC yapılmaz, bu yanıt döner.
    CLASS-DATA gv_seam TYPE abap_bool.
    CLASS-DATA gv_seam_json TYPE string.
    CLASS-DATA gv_seam_error TYPE string.
    CLASS-DATA gv_rfc_calls TYPE i.

    CLASS-METHODS rfc
      IMPORTING is_filter TYPE ty_filter
      EXPORTING ev_json   TYPE string
                ev_error  TYPE string.
    CLASS-METHODS error_line
      IMPORTING iv_text   TYPE string
      RETURNING VALUE(rs) TYPE ty_line.
    METHODS respond
      IMPORTING io_request  TYPE REF TO if_rap_query_request
                io_response TYPE REF TO if_rap_query_response
      CHANGING  ct_rows     TYPE STANDARD TABLE
      RAISING   cx_rap_query_provider.
ENDCLASS.

CLASS zcl_dh_wf_try_q IMPLEMENTATION.
  METHOD if_rap_query_provider~select.
    DATA lt_ranges TYPE if_rap_query_filter=>tt_name_range_pairs.
    TRY.
        lt_ranges = io_request->get_filter( )->get_as_ranges( ).
      CATCH cx_rap_query_filter_no_range.
        CLEAR lt_ranges.
    ENDTRY.
    DATA(lt_rows) = rows( filter( lt_ranges ) ).
    respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_rows ).
  ENDMETHOD.

  METHOD filter.
    LOOP AT it_ranges INTO DATA(ls_pair).
      IF lines( ls_pair-range ) <> 1 OR ls_pair-range[ 1 ]-sign <> 'I' OR ls_pair-range[ 1 ]-option <> 'EQ'.
        CONTINUE.
      ENDIF.
      DATA(lv_low) = CONV string( ls_pair-range[ 1 ]-low ).
      CASE ls_pair-name.
        WHEN `FLOW`.
          rs-flow = to_upper( condense( lv_low ) ).
        WHEN `VER`.
          TRY.
              rs-ver = condense( lv_low ).
            CATCH cx_sy_conversion_error.
              rs-ver = 0.
          ENDTRY.
        WHEN `STEP`.
          rs-step = condense( lv_low ).
        WHEN `VARS`.
          IF strlen( lv_low ) <= gc_max_vars.
            rs-vars = lv_low.
          ENDIF.
      ENDCASE.
    ENDLOOP.
  ENDMETHOD.

  METHOD rows.
    DATA lt_lines TYPE tt_line.
    DATA lv_json TYPE string.
    DATA lv_error TYPE string.
    IF zcl_dh_auth=>get( )->is_admin( ) = abap_false.
      lt_lines = VALUE #( ( error_line( zcx_dh=>create( iv_msgno = '194' )->get_text( ) ) ) ).
    ELSEIF is_filter-flow IS INITIAL OR is_filter-ver <= 0 OR is_filter-step IS INITIAL.
      RETURN.
    ELSE.
      rfc( EXPORTING is_filter = is_filter IMPORTING ev_json = lv_json ev_error = lv_error ).
      IF lv_error IS NOT INITIAL.
        lt_lines = VALUE #( ( error_line( zcx_dh=>create( iv_msgno = '189' iv_v1 = lv_error )->get_text( ) ) ) ).
      ELSE.
        lt_lines = from_json( lv_json ).
        IF lt_lines IS INITIAL.
          lt_lines = VALUE #( ( error_line( zcx_dh=>create( iv_msgno = '189' iv_v1 = `Z_DH_WF_TRY` )->get_text( ) ) ) ).
        ENDIF.
      ENDIF.
    ENDIF.
    LOOP AT lt_lines INTO DATA(ls_line).
      APPEND VALUE #( flow    = is_filter-flow
                      ver     = is_filter-ver
                      step    = is_filter-step
                      seq     = sy-tabix
                      kind    = ls_line-kind
                      name    = ls_line-name
                      value   = ls_line-value
                      msgtype = ls_line-msg_type
                      vars    = is_filter-vars ) TO rt.
    ENDLOOP.
  ENDMETHOD.

  METHOD rfc.
    DATA lv_msg TYPE c LENGTH 255.
    CLEAR: ev_json, ev_error.
    gv_rfc_calls = gv_rfc_calls + 1.
    IF gv_seam = abap_true.
      ev_json = gv_seam_json.
      ev_error = gv_seam_error.
      RETURN.
    ENDIF.
    " Ayrı oturum: adımın yazımları ve olası kısa dökümü bu isteği etkilemez; geri alma o oturumda.
    CALL FUNCTION 'Z_DH_WF_TRY'
      DESTINATION 'NONE'
      EXPORTING
        iv_flow               = is_filter-flow
        iv_ver                = is_filter-ver
        iv_step               = is_filter-step
        iv_vars               = is_filter-vars
      IMPORTING
        ev_result             = ev_json
      EXCEPTIONS
        system_failure        = 1 MESSAGE lv_msg
        communication_failure = 2 MESSAGE lv_msg
        OTHERS                = 3.
    IF sy-subrc <> 0.
      ev_error = COND #( WHEN lv_msg IS NOT INITIAL THEN condense( lv_msg )
                         WHEN sy-subrc = 1 THEN `SYSTEM_FAILURE`
                         WHEN sy-subrc = 2 THEN `COMMUNICATION_FAILURE`
                         ELSE `OTHERS` ).
    ENDIF.
  ENDMETHOD.

  METHOD execute.
    DATA lt_vars TYPE tt_var.
    IF zcl_dh_auth=>get( )->is_admin( ) = abap_false.
      rt = VALUE #( ( error_line( zcx_dh=>create( iv_msgno = '194' )->get_text( ) ) ) ).
      RETURN.
    ENDIF.
    DATA(lo_graph) = zcl_dh_wf_graph=>load( iv_flow = iv_flow iv_ver = iv_ver ).
    DATA(ls_step) = lo_graph->step( iv_step ).
    IF ls_step-kind <> 'sap' AND ls_step-kind <> 'code'.
      rt = VALUE #( ( error_line( zcx_dh=>create( iv_msgno = '195' iv_v1 = iv_step )->get_text( ) ) ) ).
      RETURN.
    ENDIF.
    DATA(ls_set) = zcl_dh_wf_engine=>settings_sys( ls_step-settings ).
    " Örneksiz değişkenler: veritabanına yazılmaz; belge ve indeks alanları boştur.
    DATA(lo_vars) = NEW zcl_dh_wf_vars( iv_inst = VALUE #( ) it_defs = lo_graph->mt_vars is_ctx = VALUE #( ) ).
    lo_vars->init( ).
    TRY.
        lt_vars = parse_vars( iv_vars ).
        LOOP AT lt_vars INTO DATA(ls_var).
          lo_vars->set( iv_name = ls_var-name is_val = VALUE #( kind = 'S' s = ls_var-value ) ).
        ENDLOOP.
      CATCH zcx_dh INTO DATA(lx_var).
        " Değer yöneticinin kendi girdisidir; yalnız ona döner.
        rt = VALUE #( ( error_line( lx_var->get_text( ) ) ) ).
        RETURN.
    ENDTRY.
    DATA(lt_before) = lo_vars->get_all( ).
    DATA(ls_res) = zcl_dh_wf_runner=>execute( iv_kind    = ls_step-kind
                                              is_env     = VALUE #( step = ls_step set = ls_set vars = lo_vars )
                                              iv_collect = abap_true ).
    rt = result_lines( iv_target = COND #( WHEN ls_step-kind = 'sap' THEN ls_set-func ELSE ls_set-class )
                       iv_return = ls_set-return_var
                       is_res    = ls_res
                       it_before = lt_before
                       it_after  = lo_vars->get_all( ) ).
  ENDMETHOD.

  METHOD parse_vars.
    DATA lt_raw TYPE tt_var.
    DATA(lv_json) = condense( iv_json ).
    IF lv_json IS INITIAL.
      RETURN.
    ENDIF.
    IF strlen( lv_json ) > gc_max_vars OR NOT matches( val = lv_json regex = `^\{.*\}$` ).
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '189' iv_v1 = `Vars` ).
    ENDIF.
    TRY.
        " Nesne → anahtarlı tablo (ilk alan ad, ikinci değer).
        /ui2/cl_json=>deserialize( EXPORTING json         = lv_json
                                             assoc_arrays = abap_true
                                   CHANGING  data         = lt_raw ).
      CATCH cx_root.
        RAISE EXCEPTION zcx_dh=>create( iv_msgno = '189' iv_v1 = `Vars` ).
    ENDTRY.
    LOOP AT lt_raw INTO DATA(ls_raw).
      INSERT VALUE #( name = to_upper( condense( ls_raw-name ) ) value = ls_raw-value ) INTO TABLE rt.
    ENDLOOP.
  ENDMETHOD.

  METHOD result_lines.
    APPEND VALUE #( kind     = 'S'
                    name     = iv_target
                    value    = COND #( WHEN is_res-ok = abap_false THEN is_res-message )
                    msg_type = COND #( WHEN is_res-ok = abap_true THEN 'S' ELSE 'E' ) ) TO rt.
    IF is_res-ok = abap_false.
      APPEND error_line( is_res-message ) TO rt.
    ENDIF.
    LOOP AT is_res-outputs INTO DATA(ls_out).
      APPEND VALUE #( kind = 'O' name = ls_out-name value = ls_out-value ) TO rt.
    ENDLOOP.
    LOOP AT is_res-messages INTO DATA(ls_msg).
      APPEND VALUE #( kind = 'R' name = ls_msg-type value = ls_msg-message msg_type = ls_msg-type ) TO rt.
    ENDLOOP.
    " Hata: motor adımın yazımlarını geri alır, yalnız returnVar RETURN metniyle yeniden yazılır.
    DATA(lt_vars) = COND #( WHEN is_res-ok = abap_true THEN it_after ELSE it_before ).
    LOOP AT lt_vars INTO DATA(ls_var).
      DATA(lv_value) = ls_var-value.
      IF is_res-ok = abap_false AND iv_return IS NOT INITIAL AND ls_var-name = iv_return
         AND is_res-return_text IS NOT INITIAL.
        lv_value = is_res-return_text.
      ENDIF.
      APPEND VALUE #( kind = 'V' name = CONV #( ls_var-name ) value = lv_value ) TO rt.
    ENDLOOP.
  ENDMETHOD.

  METHOD error_line.
    rs = VALUE #( kind = 'E' value = iv_text msg_type = 'E' ).
  ENDMETHOD.

  METHOD to_json.
    rv_json = /ui2/cl_json=>serialize( data        = it_lines
                                       compress    = abap_false
                                       pretty_name = /ui2/cl_json=>pretty_mode-camel_case ).
  ENDMETHOD.

  METHOD from_json.
    IF iv_json IS INITIAL.
      RETURN.
    ENDIF.
    TRY.
        /ui2/cl_json=>deserialize( EXPORTING json        = iv_json
                                             pretty_name = /ui2/cl_json=>pretty_mode-camel_case
                                   CHANGING  data        = rt ).
      CATCH cx_root.
        CLEAR rt.
    ENDTRY.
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
      " Sayfalama okunmazsa RAP isteği keser; $skip/$top burada uygulanır (zcl_dh_wf_func_q ile aynı).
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
