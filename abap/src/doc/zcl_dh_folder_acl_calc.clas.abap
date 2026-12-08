"! ZDH_FOLDER_ACL kurallarından ZDH_FOLDER_EFF'i (klasör × kişi/rol → engelli mi) hesaplar.
"! Kurallar (spec §15.2): klasör yetkisi yalnız daraltır; devralma ağacın altına iner;
"! aynı klasörde D > A; kullanıcı kuralı rol kuralından önce gelir.
CLASS zcl_dh_folder_acl_calc DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CLASS-METHODS rebuild.
    "! Kullanıcının klasöre erişimi klasör kurallarıyla engelli mi.
    "! Rol prensibi = ZDH_ROLE-CODE, kullanıcı prensibi = SY-UNAME.
    CLASS-METHODS is_blocked
      IMPORTING iv_folder_id TYPE zdh_uuid
                iv_uname     TYPE syuname DEFAULT sy-uname
      RETURNING VALUE(rv)    TYPE abap_bool.
  PRIVATE SECTION.
    TYPES: BEGIN OF ty_state,
             principal_kind TYPE zdh_principal_kind,
             principal      TYPE zdh_principal,
             blocked        TYPE abap_bool,
           END OF ty_state,
           tt_state TYPE HASHED TABLE OF ty_state WITH UNIQUE KEY principal_kind principal,
           BEGIN OF ty_link,
             parent_id TYPE zdh_uuid,
             folder_id TYPE zdh_uuid,
           END OF ty_link,
           tt_link TYPE SORTED TABLE OF ty_link WITH NON-UNIQUE KEY parent_id,
           tt_acl  TYPE SORTED TABLE OF zdh_folder_acl WITH NON-UNIQUE KEY folder_id,
           tt_eff  TYPE STANDARD TABLE OF zdh_folder_eff WITH EMPTY KEY,
           tt_ids  TYPE HASHED TABLE OF zdh_uuid WITH UNIQUE KEY table_line.
    CLASS-METHODS walk
      IMPORTING iv_folder_id TYPE zdh_uuid
                it_inherited TYPE tt_state
                it_links     TYPE tt_link
                it_acl       TYPE tt_acl
      CHANGING  ct_eff       TYPE tt_eff
                ct_seen      TYPE tt_ids.
ENDCLASS.

CLASS zcl_dh_folder_acl_calc IMPLEMENTATION.
  METHOD rebuild.
    DATA lt_links TYPE tt_link.
    DATA lt_acl TYPE tt_acl.
    DATA lt_eff TYPE tt_eff.
    DATA lt_seen TYPE tt_ids.
    DATA lt_none TYPE tt_state.
    DATA lt_ids TYPE tt_ids.

    SELECT parent_id, folder_id FROM zdh_folder INTO TABLE @lt_links.
    SELECT * FROM zdh_folder_acl INTO TABLE @lt_acl.
    LOOP AT lt_links INTO DATA(ls_any).
      INSERT ls_any-folder_id INTO TABLE lt_ids.
    ENDLOOP.

    " Kökler: üstü olmayan ya da üstü bulunamayan klasörler.
    LOOP AT lt_links INTO DATA(ls_link).
      IF ls_link-parent_id IS NOT INITIAL.
        IF line_exists( lt_ids[ table_line = ls_link-parent_id ] ).
          CONTINUE.
        ENDIF.
      ENDIF.
      walk( EXPORTING iv_folder_id = ls_link-folder_id it_inherited = lt_none
                      it_links = lt_links it_acl = lt_acl
            CHANGING  ct_eff = lt_eff ct_seen = lt_seen ).
    ENDLOOP.

    DELETE FROM zdh_folder_eff.
    IF lt_eff IS NOT INITIAL.
      INSERT zdh_folder_eff FROM TABLE @lt_eff.
    ENDIF.
  ENDMETHOD.

  METHOD walk.
    DATA lt_here TYPE tt_state.       " bu klasörde geçerli durum
    DATA lt_down TYPE tt_state.       " alt klasörlere geçen durum
    DATA ls_state TYPE ty_state.

    " Döngüye karşı koruma: her klasör bir kez işlenir.
    INSERT iv_folder_id INTO TABLE ct_seen.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    lt_here = it_inherited.
    lt_down = it_inherited.

    " Bu klasördeki kurallar: aynı prensip için D, A'yı ezer.
    LOOP AT it_acl INTO DATA(ls_rule) WHERE folder_id = iv_folder_id.
      ls_state = VALUE #( principal_kind = ls_rule-principal_kind principal = ls_rule-principal
                          blocked = xsdbool( ls_rule-effect = 'D' ) ).
      READ TABLE it_acl TRANSPORTING NO FIELDS
        WITH KEY folder_id = iv_folder_id principal_kind = ls_rule-principal_kind
                 principal = ls_rule-principal effect = 'D'.
      IF sy-subrc = 0 AND ls_rule-effect = 'A'.
        CONTINUE.   " aynı klasörde engel kazanır
      ENDIF.
      DELETE TABLE lt_here WITH TABLE KEY principal_kind = ls_state-principal_kind principal = ls_state-principal.
      INSERT ls_state INTO TABLE lt_here.
      IF ls_rule-inherit = abap_true.
        DELETE TABLE lt_down WITH TABLE KEY principal_kind = ls_state-principal_kind principal = ls_state-principal.
        INSERT ls_state INTO TABLE lt_down.
      ENDIF.
    ENDLOOP.

    LOOP AT lt_here INTO ls_state.
      APPEND VALUE #( folder_id = iv_folder_id principal_kind = ls_state-principal_kind
                      principal = ls_state-principal blocked = ls_state-blocked ) TO ct_eff.
    ENDLOOP.

    LOOP AT it_links INTO DATA(ls_child) WHERE parent_id = iv_folder_id.
      walk( EXPORTING iv_folder_id = ls_child-folder_id it_inherited = lt_down
                      it_links = it_links it_acl = it_acl
            CHANGING  ct_eff = ct_eff ct_seen = ct_seen ).
    ENDLOOP.
  ENDMETHOD.

  METHOD is_blocked.
    DATA lv_user TYPE zdh_principal.
    lv_user = iv_uname.

    SELECT SINGLE blocked FROM zdh_folder_eff
      WHERE folder_id = @iv_folder_id AND principal_kind = 'U' AND principal = @lv_user
      INTO @DATA(lv_user_blocked).
    IF sy-subrc = 0.
      rv = lv_user_blocked.
      RETURN.
    ENDIF.

    SELECT e~blocked FROM zdh_folder_eff AS e
      INNER JOIN zdh_role AS r ON r~code = e~principal
      INNER JOIN zdh_user_role AS u ON u~role_id = r~role_id
      WHERE e~folder_id = @iv_folder_id AND e~principal_kind = 'R' AND u~uname = @iv_uname
      INTO TABLE @DATA(lt_role_states).

    " Spec §15.2: engel izinden önce gelir. Kullanıcının rollerinden biri bu klasörde engelliyse
    " (aynı rolün kendi izinleri ZDH_FOLDER_EFF'te zaten çözülmüştür) başka rolün izni engeli kaldırmaz.
    rv = xsdbool( line_exists( lt_role_states[ blocked = abap_true ] ) ).
  ENDMETHOD.
ENDCLASS.
