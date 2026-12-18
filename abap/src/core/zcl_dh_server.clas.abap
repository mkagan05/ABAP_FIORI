"! <p class="shorttext synchronized">DocHub content server test</p>
"! Plan M7b Ruling 4: Content Server'a serverInfo isteği. running ve ≤ 500 ms → Çevrimiçi (O);
"! running ama yavaş ya da disk ≥ 90 → Uyarı (W); hata, yanıt yok ya da running değil → Çevrimdışı (F).
"! Sonuç ZDH_SERVER'a ve çağrı günlüğüne yazılır.
CLASS zcl_dh_server DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_result,
             status  TYPE char1,
             ms      TYPE i,
             version TYPE string,
             disk    TYPE i,
           END OF ty_result,
           BEGIN OF ty_sum,
             ok   TYPE i,
             warn TYPE i,
             fail TYPE i,
           END OF ty_sum.
    CONSTANTS gc_slow_ms TYPE i VALUE 500.
    CONSTANTS gc_disk_warn TYPE i VALUE 90.
    CONSTANTS gc_query TYPE string VALUE `?serverInfo&pVersion=0047`.
    "! Yoklar ve günlüğe yazar; ZDH_SERVER'a yazmaz (RAP eylemleri sonucu BO üzerinden yazar).
    CLASS-METHODS check
      IMPORTING iv_server_id TYPE csequence
      RETURNING VALUE(rs)    TYPE ty_result.
    "! check + sonucu ZDH_SERVER'a yazar (RAP dışı çağıranlar için).
    CLASS-METHODS test
      IMPORTING iv_server_id TYPE csequence
      RETURNING VALUE(rs)    TYPE ty_result.
    "! @parameter iv_store | sonuçları ZDH_SERVER'a yaz; RAP eylemi içinden çağrılırken boş
    CLASS-METHODS test_all
      IMPORTING iv_store  TYPE abap_bool DEFAULT abap_true
      RETURNING VALUE(rs) TYPE ty_sum.
    CLASS-METHODS count
      IMPORTING iv_status TYPE char1
      CHANGING  cs_sum    TYPE ty_sum.
    CLASS-METHODS set_probe_for_test IMPORTING io_probe TYPE REF TO zif_dh_http_probe.
  PRIVATE SECTION.
    CLASS-DATA go_probe TYPE REF TO zif_dh_http_probe.
    CLASS-METHODS probe RETURNING VALUE(ro) TYPE REF TO zif_dh_http_probe.
    "! serverInfo yanıtındaki anahtar="değer" çiftinden değer.
    CLASS-METHODS value_of
      IMPORTING iv_body   TYPE string
                iv_key    TYPE string
      RETURNING VALUE(rv) TYPE string.
ENDCLASS.

CLASS zcl_dh_server IMPLEMENTATION.
  METHOD check.
    SELECT SINGLE * FROM zdh_server WHERE server_id = @iv_server_id INTO @DATA(ls_srv).
    IF sy-subrc <> 0.
      rs-status = 'F'.
      RETURN.
    ENDIF.
    DATA(ls_resp) = probe( )->get( iv_dest = ls_srv-dest
                                   iv_url  = COND string( WHEN ls_srv-dest IS NOT INITIAL THEN gc_query
                                                          ELSE |{ ls_srv-host }{ gc_query }| ) ).
    rs-ms = ls_resp-ms.
    DATA(lv_running) = xsdbool( ls_resp-error IS INITIAL AND ls_resp-code = 200
                                AND value_of( iv_body = ls_resp-body iv_key = `serverStatus` ) = `running` ).
    rs-version = value_of( iv_body = ls_resp-body iv_key = `serverVersion` ).
    DATA(lv_disk) = value_of( iv_body = ls_resp-body iv_key = `diskUsagePercent` ).
    IF lv_disk CO '0123456789' AND lv_disk IS NOT INITIAL.
      rs-disk = lv_disk.
    ENDIF.
    rs-status = COND #( WHEN lv_running = abap_false THEN 'F'
                        WHEN rs-ms > gc_slow_ms OR rs-disk >= gc_disk_warn THEN 'W'
                        ELSE 'O' ).
    zcl_dh_int_log=>add( iv_code   = 'CS'
                         iv_op     = |serverInfo · { iv_server_id }|
                         iv_ms     = rs-ms
                         iv_result = COND #( WHEN lv_running = abap_true THEN 'S' ELSE 'E' )
                         iv_msg    = COND string( WHEN ls_resp-error IS NOT INITIAL THEN ls_resp-error
                                                  WHEN lv_running = abap_false THEN |HTTP { ls_resp-code }| )
                         iv_server = iv_server_id ).
  ENDMETHOD.

  METHOD test.
    rs = check( iv_server_id ).
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    IF rs-version IS NOT INITIAL.
      UPDATE zdh_server SET version = @rs-version WHERE server_id = @iv_server_id.
    ENDIF.
    UPDATE zdh_server SET status       = @rs-status,
                          last_ms      = @rs-ms,
                          last_test_at = @lv_now,
                          disk_pct     = @rs-disk
      WHERE server_id = @iv_server_id.
  ENDMETHOD.

  METHOD count.
    CASE iv_status.
      WHEN 'O'.
        cs_sum-ok = cs_sum-ok + 1.
      WHEN 'W'.
        cs_sum-warn = cs_sum-warn + 1.
      WHEN OTHERS.
        cs_sum-fail = cs_sum-fail + 1.
    ENDCASE.
  ENDMETHOD.

  METHOD test_all.
    SELECT server_id FROM zdh_server ORDER BY server_id INTO TABLE @DATA(lt_ids).
    LOOP AT lt_ids INTO DATA(ls_id).
      count( EXPORTING iv_status = COND #( WHEN iv_store = abap_true THEN test( ls_id-server_id )-status
                                           ELSE check( ls_id-server_id )-status )
             CHANGING  cs_sum    = rs ).
    ENDLOOP.
  ENDMETHOD.

  METHOD set_probe_for_test.
    go_probe = io_probe.
  ENDMETHOD.

  METHOD probe.
    IF go_probe IS INITIAL.
      go_probe = NEW zcl_dh_http_probe( ).
    ENDIF.
    ro = go_probe.
  ENDMETHOD.

  METHOD value_of.
    FIND FIRST OCCURRENCE OF REGEX |{ iv_key }="([^"]*)"| IN iv_body SUBMATCHES rv.
  ENDMETHOD.
ENDCLASS.
