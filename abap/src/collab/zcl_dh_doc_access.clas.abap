"! <p class="shorttext synchronized">DocHub who can access and related documents</p>
"! "Kimler erişebilir" (plan M3 Ruling 10): belgeyi görebilen her kişinin rol satırları (izinli eylemler,
"! rol, kapsam), belgeye özel izinler ve sistem yöneticileri (PFCG ZDH_APP ACTVT 02).
"! "İlişkili belgeler" (Ruling 12): elle (iki yönlü), aynı SAP nesnesi, aynı kabinet klasörü (en çok 20);
"! kişinin göremediği ve çöpteki belgeler çıkar. Yetki: çağıran belgeyi görebildiğini denetler.
CLASS zcl_dh_doc_access DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_who,
             uname       TYPE syuname,
             "! Virgüllü, sabit sırada: RD,UP,CH,DL,SH
             actions     TYPE string,
             "! R rol, G belgeye özel izin, A sistem yöneticisi
             source_kind TYPE char1,
             role_id     TYPE zdh_uuid,
             "! U kendi birimi, S alt birimlerle, A tümü (kökte alt birimlerle)
             scope       TYPE char1,
             valid_to    TYPE d,
           END OF ty_who.
    TYPES tt_who TYPE STANDARD TABLE OF ty_who WITH EMPTY KEY.
    TYPES: BEGIN OF ty_related,
             rel_doc_id TYPE zdh_uuid,
             "! M elle, S aynı SAP nesnesi, C aynı kabinet klasörü
             source     TYPE char1,
             rel_kind   TYPE string,
           END OF ty_related.
    TYPES tt_related TYPE STANDARD TABLE OF ty_related WITH EMPTY KEY.
    CONSTANTS gc_all_actions TYPE string VALUE `RD,UP,CH,DL,SH`.
    CONSTANTS gc_folder_max TYPE i VALUE 20.

    CLASS-METHODS who
      IMPORTING iv_doc    TYPE zdh_uuid
      RETURNING VALUE(rt) TYPE tt_who.
    CLASS-METHODS related
      IMPORTING iv_doc    TYPE zdh_uuid
                iv_user   TYPE syuname DEFAULT sy-uname
      RETURNING VALUE(rt) TYPE tt_related.
  PRIVATE SECTION.
    CLASS-METHODS ordered
      IMPORTING it_actions TYPE string_table
      RETURNING VALUE(rv)  TYPE string.
ENDCLASS.

CLASS zcl_dh_doc_access IMPLEMENTATION.
  METHOD who.
    DATA lt_actions TYPE string_table.
    SELECT SINGLE doctype, org_id, conf_level FROM zdh_doc WHERE doc_id = @iv_doc INTO @DATA(ls_doc).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    " Rol atamaları: belgenin birimini kapsayan (ZI_DH_RoleCover: kapsam türü, geçerlilik, kilit — M7a), gizliliği
    " yeten, belge türüne izin veren; kişi belgeyi görmeli (klasör engeli ZI_DH_DocVisible'da).
    SELECT DISTINCT c~uname, c~roleid, c~scope, ur~incl_sub, o~parent_id, p~action
      FROM zi_dh_rolecover AS c
      INNER JOIN zdh_user_role AS ur ON ur~uname = c~uname AND ur~role_id = c~roleid AND ur~scope = c~scope
      LEFT OUTER JOIN zdh_org AS o ON o~org_id = ur~org_id
      INNER JOIN zdh_role_perm AS p ON p~role_id = c~roleid
      INNER JOIN zi_dh_docvisible AS v ON v~uname = c~uname
      WHERE c~orgid = @ls_doc-org_id
        AND c~conflevel >= @ls_doc-conf_level
        AND ( p~doctype = @ls_doc-doctype OR p~doctype = '*' )
        AND v~docid = @iv_doc
      ORDER BY c~uname, c~roleid
      INTO TABLE @DATA(lt_role).
    LOOP AT lt_role INTO DATA(ls_role) GROUP BY ( uname = ls_role-uname role_id = ls_role-roleid
                                                  kind = ls_role-scope incl_sub = ls_role-incl_sub
                                                  parent = ls_role-parent_id )
                                       INTO DATA(ls_group).
      CLEAR lt_actions.
      LOOP AT GROUP ls_group INTO DATA(ls_member).
        APPEND CONV string( ls_member-action ) TO lt_actions.
      ENDLOOP.
      APPEND VALUE #( uname       = ls_group-uname
                      actions     = ordered( lt_actions )
                      source_kind = 'R'
                      role_id     = ls_group-role_id
                      scope       = COND #( WHEN ls_group-kind = 'O' THEN 'U'
                                            WHEN ls_group-kind = 'S' OR ls_group-kind = 'A' THEN ls_group-kind
                                            WHEN ls_group-incl_sub <> 'X' THEN 'U'
                                            WHEN ls_group-parent IS INITIAL THEN 'A'
                                            ELSE 'S' ) ) TO rt.
    ENDLOOP.
    " Bir kişi bir rolün yalnız görme izni olmayan satırlarıyla listelenmez.
    DELETE rt WHERE source_kind = 'R' AND actions IS INITIAL.

    SELECT uname, perm, valid_to FROM zdh_doc_grant
      WHERE doc_id = @iv_doc AND valid_to >= @sy-datum
      ORDER BY uname
      INTO TABLE @DATA(lt_grant).
    LOOP AT lt_grant INTO DATA(ls_grant).
      APPEND VALUE #( uname       = ls_grant-uname
                      actions     = COND #( WHEN ls_grant-perm = 'E' THEN `RD,UP,CH` ELSE `RD` )
                      source_kind = 'G'
                      valid_to    = ls_grant-valid_to ) TO rt.
    ENDLOOP.

    " Sistem yöneticileri: ZDH_APP ACTVT 02 (ya da *) içeren, bugün geçerli PFCG rolü atanmış kişiler.
    SELECT DISTINCT u~uname
      FROM agr_users AS u
      INNER JOIN agr_1251 AS a ON a~agr_name = u~agr_name
      WHERE a~object = 'ZDH_APP' AND a~field = 'ACTVT' AND ( a~low = '02' OR a~low = '*' )
        AND a~deleted = @space
        AND u~from_dat <= @sy-datum AND u~to_dat >= @sy-datum
      ORDER BY u~uname
      INTO TABLE @DATA(lt_admin).
    LOOP AT lt_admin INTO DATA(ls_admin).
      APPEND VALUE #( uname = ls_admin-uname actions = gc_all_actions source_kind = 'A' ) TO rt.
    ENDLOOP.
  ENDMETHOD.

  METHOD ordered.
    DATA lt_out TYPE string_table.
    SPLIT gc_all_actions AT `,` INTO TABLE DATA(lt_all).
    LOOP AT lt_all INTO DATA(lv_action).
      IF line_exists( it_actions[ table_line = lv_action ] ).
        APPEND lv_action TO lt_out.
      ENDIF.
    ENDLOOP.
    " Rol RD vermiyorsa (başka rolden görüyor) satır yine eylemleriyle listelenir.
    rv = concat_lines_of( table = lt_out sep = `,` ).
  ENDMETHOD.

  METHOD related.
    DATA lt_candidates TYPE tt_related.

    SELECT rel_doc_id, rel_kind FROM zdh_doc_rel WHERE doc_id = @iv_doc INTO TABLE @DATA(lt_out).
    LOOP AT lt_out INTO DATA(ls_out).
      APPEND VALUE #( rel_doc_id = ls_out-rel_doc_id source = 'M' rel_kind = ls_out-rel_kind ) TO lt_candidates.
    ENDLOOP.
    SELECT doc_id, rel_kind FROM zdh_doc_rel WHERE rel_doc_id = @iv_doc INTO TABLE @DATA(lt_in).
    LOOP AT lt_in INTO DATA(ls_in).
      APPEND VALUE #( rel_doc_id = ls_in-doc_id source = 'M' rel_kind = ls_in-rel_kind ) TO lt_candidates.
    ENDLOOP.

    SELECT DISTINCT other~doc_id
      FROM zdh_doc_obj AS mine
      INNER JOIN zdh_doc_obj AS other ON other~bo_type = mine~bo_type AND other~bo_key = mine~bo_key
      WHERE mine~doc_id = @iv_doc AND other~doc_id <> @iv_doc
      ORDER BY other~doc_id
      INTO TABLE @DATA(lt_same).
    LOOP AT lt_same INTO DATA(ls_same).
      APPEND VALUE #( rel_doc_id = ls_same-doc_id source = 'S' ) TO lt_candidates.
    ENDLOOP.

    SELECT DISTINCT other~doc_id
      FROM zdh_folder_doc AS mine
      INNER JOIN zdh_folder_doc AS other ON other~folder_id = mine~folder_id
      WHERE mine~doc_id = @iv_doc AND other~doc_id <> @iv_doc
      ORDER BY other~doc_id
      INTO TABLE @DATA(lt_folder).
    DATA(lv_folder_rows) = 0.
    LOOP AT lt_candidates INTO DATA(ls_candidate).
      " İlk kaynak kazanır (M > S > C); görünürlük ve çöp denetimi satır başına.
      IF line_exists( rt[ rel_doc_id = ls_candidate-rel_doc_id ] ) OR ls_candidate-rel_doc_id = iv_doc.
        CONTINUE.
      ENDIF.
      SELECT SINGLE @abap_true FROM zdh_doc AS d
        INNER JOIN zi_dh_docvisible AS v ON v~docid = d~doc_id
        WHERE d~doc_id = @ls_candidate-rel_doc_id AND d~status <> 'T' AND v~uname = @iv_user
        INTO @DATA(lv_ok).
      IF sy-subrc = 0 AND lv_ok = abap_true.
        APPEND ls_candidate TO rt.
      ENDIF.
    ENDLOOP.
    LOOP AT lt_folder INTO DATA(ls_folder_doc).
      IF lv_folder_rows >= gc_folder_max.
        EXIT.
      ENDIF.
      IF line_exists( rt[ rel_doc_id = ls_folder_doc-doc_id ] ).
        CONTINUE.
      ENDIF.
      SELECT SINGLE @abap_true FROM zdh_doc AS d
        INNER JOIN zi_dh_docvisible AS v ON v~docid = d~doc_id
        WHERE d~doc_id = @ls_folder_doc-doc_id AND d~status <> 'T' AND v~uname = @iv_user
        INTO @lv_ok.
      IF sy-subrc = 0.
        APPEND VALUE #( rel_doc_id = ls_folder_doc-doc_id source = 'C' ) TO rt.
        lv_folder_rows += 1.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
