"! <p class="shorttext synchronized">DocHub cabinet folder query</p>
"! ZC_DH_CabFolder, ZC_DH_CabFolderAcl, ZC_DH_CabRolePerm, ZC_DH_FolderName (plan M7d Ruling 6, 12). Özel varlıklarda DCL
"! olmadığından görünürlük burada: ZCL_DH_CAB_AUTH=>visible_folders.
CLASS zcl_dh_q_cabfolder DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.
    TYPES tt_folder TYPE STANDARD TABLE OF zc_dh_cabfolder WITH EMPTY KEY.
    TYPES tt_acl TYPE STANDARD TABLE OF zc_dh_cabfolderacl WITH EMPTY KEY.
    TYPES tt_perm TYPE STANDARD TABLE OF zc_dh_cabroleperm WITH EMPTY KEY.
    TYPES tt_name TYPE STANDARD TABLE OF zc_dh_foldername WITH EMPTY KEY.
    CLASS-METHODS folder_rows RETURNING VALUE(rt) TYPE tt_folder.
    "! Kullanıcıya açık klasörlerin adları (FolderName).
    CLASS-METHODS name_rows RETURNING VALUE(rt) TYPE tt_name.
    CLASS-METHODS acl_rows
      IMPORTING iv_folder TYPE zdh_uuid
      RETURNING VALUE(rt) TYPE tt_acl.
    CLASS-METHODS perm_rows
      IMPORTING iv_root   TYPE zdh_uuid
      RETURNING VALUE(rt) TYPE tt_perm.
  PRIVATE SECTION.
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

CLASS zcl_dh_q_cabfolder IMPLEMENTATION.
  METHOD if_rap_query_provider~select.
    DATA lt_ranges TYPE if_rap_query_filter=>tt_name_range_pairs.
    DATA lt_folder TYPE tt_folder.
    DATA lt_acl TYPE tt_acl.
    DATA lt_perm TYPE tt_perm.
    DATA lv_id TYPE zdh_uuid.
    TRY.
        lt_ranges = io_request->get_filter( )->get_as_ranges( ).
      CATCH cx_rap_query_filter_no_range.
        CLEAR lt_ranges.
    ENDTRY.
    CASE io_request->get_entity_id( ).
      WHEN 'ZC_DH_CABFOLDER'.
        lt_folder = folder_rows( ).
        DATA(lv_parent) = filter_value( it_ranges = lt_ranges iv_name = `PARENTID` ).
        IF lv_parent IS NOT INITIAL.
          lv_id = lv_parent.
          DELETE lt_folder WHERE parentid <> lv_id.
        ENDIF.
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_folder ).
      WHEN 'ZC_DH_FOLDERNAME'.
        DATA(lt_name) = name_rows( ).
        DATA(lv_folder) = filter_value( it_ranges = lt_ranges iv_name = `FOLDERID` ).
        IF lv_folder IS NOT INITIAL.
          lv_id = lv_folder.
          DELETE lt_name WHERE folderid <> lv_id.
        ENDIF.
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_name ).
      WHEN 'ZC_DH_CABFOLDERACL'.
        lv_id = filter_value( it_ranges = lt_ranges iv_name = `FOLDERID` ).
        IF lv_id IS NOT INITIAL.
          lt_acl = acl_rows( lv_id ).
        ENDIF.
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_acl ).
      WHEN 'ZC_DH_CABROLEPERM'.
        lv_id = filter_value( it_ranges = lt_ranges iv_name = `ROOTID` ).
        IF lv_id IS NOT INITIAL.
          lt_perm = perm_rows( lv_id ).
        ENDIF.
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_perm ).
    ENDCASE.
  ENDMETHOD.

  METHOD folder_rows.
    DATA(lt_vis) = zcl_dh_cab_auth=>visible_folders( ).
    IF lt_vis IS INITIAL.
      RETURN.
    ENDIF.
    SELECT f~folder_id, f~parent_id, f~tpl_id, f~lvl_seq, f~meta, f~no_inherit, f~org_id, t~Text
      FROM zdh_folder AS f
      INNER JOIN zi_dh_foldertext AS t ON t~FolderId = f~folder_id
      FOR ALL ENTRIES IN @lt_vis
      WHERE f~folder_id = @lt_vis-folder_id
      INTO TABLE @DATA(lt_f).
    SELECT l~tpl_id, l~seq, l~lvl_name, l~sap_match, l~dyn_auth FROM zdh_cab_lvl AS l INTO TABLE @DATA(lt_lvl).
    SELECT t~tpl_id, t~text FROM zdh_cab_tplt AS t
      INNER JOIN zi_dh_userlang AS u ON u~Lang = t~lang
      INTO TABLE @DATA(lt_tpl).
    " Belge sayısı: kişinin görebildiği, doğrudan bağlı belgeler (otomatik bağlantılar sayılmaz).
    SELECT fd~folder_id, COUNT(*) AS cnt FROM zdh_folder_doc AS fd
      INNER JOIN zi_dh_docvisible AS v ON v~DocId = fd~doc_id AND v~Uname = @sy-uname
      GROUP BY fd~folder_id
      INTO TABLE @DATA(lt_cnt).
    LOOP AT lt_f INTO DATA(ls_f).
      DATA(ls_vis) = lt_vis[ folder_id = ls_f-folder_id ].
      READ TABLE lt_lvl INTO DATA(ls_lvl) WITH KEY tpl_id = ls_f-tpl_id seq = ls_f-lvl_seq.
      IF sy-subrc <> 0.
        CLEAR ls_lvl.
      ENDIF.
      READ TABLE lt_tpl INTO DATA(ls_tpl) WITH KEY tpl_id = ls_f-tpl_id.
      IF sy-subrc <> 0.
        CLEAR ls_tpl.
      ENDIF.
      READ TABLE lt_cnt INTO DATA(ls_cnt) WITH KEY folder_id = ls_f-folder_id.
      IF sy-subrc <> 0.
        CLEAR ls_cnt.
      ENDIF.
      APPEND VALUE #( folderid = ls_f-folder_id parentid = ls_f-parent_id rootid = ls_vis-root_id
                      tplid = ls_f-tpl_id tplname = ls_tpl-text lvlseq = ls_f-lvl_seq lvlname = ls_lvl-lvl_name
                      name = ls_f-text meta = ls_f-meta noinherit = ls_f-no_inherit orgid = ls_f-org_id
                      sapmatch = ls_lvl-sap_match dynauth = ls_lvl-dyn_auth doccount = ls_cnt-cnt
                      perms = ls_vis-perms ) TO rt.
    ENDLOOP.
    SORT rt BY parentid name.
  ENDMETHOD.

  METHOD name_rows.
    DATA(lt_vis) = zcl_dh_cab_auth=>visible_folders( ).
    IF lt_vis IS INITIAL.
      RETURN.
    ENDIF.
    SELECT t~FolderId, t~Text
      FROM zi_dh_foldertext AS t
      FOR ALL ENTRIES IN @lt_vis
      WHERE t~FolderId = @lt_vis-folder_id
      INTO TABLE @DATA(lt_rows).
    rt = VALUE #( FOR r IN lt_rows ( folderid = r-FolderId text = r-Text ) ).
    SORT rt BY text folderid.
  ENDMETHOD.

  METHOD acl_rows.
    DATA(lt_vis) = zcl_dh_cab_auth=>visible_folders( ).
    IF NOT line_exists( lt_vis[ folder_id = iv_folder ] ).
      RETURN.
    ENDIF.
    SELECT a~folder_id, a~principal_kind, a~principal, a~effect, a~inherit, t~Text
      FROM zdh_folder_acl AS a
      LEFT OUTER JOIN zdh_role AS r ON r~code = a~principal AND a~principal_kind = 'R'
      LEFT OUTER JOIN zi_dh_roletext AS t ON t~RoleId = r~role_id
      WHERE a~folder_id = @iv_folder
      INTO TABLE @DATA(lt_rows).
    rt = VALUE #( FOR r IN lt_rows ( folderid = r-folder_id principalkind = r-principal_kind principal = r-principal
                                     effect = r-effect inherit = r-inherit
                                     principaltext = COND #( WHEN r-text IS NOT INITIAL THEN r-text
                                                             ELSE CONV zdh_text( r-principal ) ) ) ).
  ENDMETHOD.

  METHOD perm_rows.
    DATA lv_code TYPE c LENGTH 40.
    DATA(lt_vis) = zcl_dh_cab_auth=>visible_folders( ).
    IF NOT line_exists( lt_vis[ folder_id = iv_root ] ).
      RETURN.
    ENDIF.
    lv_code = zcl_dh_cab_auth=>code( iv_root ).
    SELECT a~role_id, a~value, t~Text FROM zdh_role_app AS a
      LEFT OUTER JOIN zi_dh_roletext AS t ON t~RoleId = a~role_id
      WHERE a~area = 'CAB' AND a~code = @lv_code AND a~value > 0
      INTO TABLE @DATA(lt_rows).
    rt = VALUE #( FOR r IN lt_rows ( rootid = iv_root roleid = r-role_id roletext = r-text bits = r-value ) ).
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
