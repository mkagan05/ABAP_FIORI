"! ZDH_FOLDER_ACL kurallarından ZDH_FOLDER_EFF'i (klasör × kişi/rol → engelli mi) hesaplar.
"! Kurallar (spec §15.2): klasör yetkisi yalnız daraltır; devralma ağacın altına iner;
"! aynı klasörde D > A; kullanıcı kuralı rol kuralından önce gelir.
"! M7d: NO_INHERIT klasörü üstten gelen kısıtı almaz; birimi olan klasörde rol kuralı yalnız o birimi
"! kapsayan rol atamasına (ZI_DH_RoleCover) uygulanır.
CLASS zcl_dh_folder_acl_calc DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CLASS-METHODS rebuild.
    "! Kullanıcının klasöre erişimi klasör kurallarıyla engelli mi.
    "! Rol prensibi = ZDH_ROLE-CODE, kullanıcı prensibi = SY-UNAME.
    CLASS-METHODS is_blocked
      IMPORTING iv_folder_id TYPE zdh_uuid
                iv_uname     TYPE syuname DEFAULT sy-uname
      RETURNING VALUE(rv)    TYPE abap_bool.
    TYPES tt_folder_ids TYPE HASHED TABLE OF zdh_uuid WITH UNIQUE KEY table_line.
    "! Kullanıcıya engelli tüm klasörler (is_blocked'ın toplu hâli; kabinet ağacı için).
    CLASS-METHODS blocked_folders
      IMPORTING iv_uname     TYPE syuname DEFAULT sy-uname
      RETURNING VALUE(rt)    TYPE tt_folder_ids.
  PRIVATE SECTION.
    TYPES: BEGIN OF ty_state,
             principal_kind TYPE zdh_principal_kind,
             principal      TYPE zdh_principal,
             blocked        TYPE abap_bool,
           END OF ty_state,
           tt_state TYPE HASHED TABLE OF ty_state WITH UNIQUE KEY principal_kind principal,
           BEGIN OF ty_link,
             parent_id  TYPE zdh_uuid,
             folder_id  TYPE zdh_uuid,
             no_inherit TYPE abap_boolean,
           END OF ty_link,
           tt_link TYPE SORTED TABLE OF ty_link WITH NON-UNIQUE KEY parent_id,
           tt_acl  TYPE SORTED TABLE OF zdh_folder_acl WITH NON-UNIQUE KEY folder_id,
           tt_eff  TYPE STANDARD TABLE OF zdh_folder_eff WITH EMPTY KEY,
           tt_ids  TYPE HASHED TABLE OF zdh_uuid WITH UNIQUE KEY table_line.
    CLASS-METHODS walk
      IMPORTING iv_folder_id  TYPE zdh_uuid
                iv_no_inherit TYPE abap_boolean
                it_inherited  TYPE tt_state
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

    " Aynı anda iki klasör kaydı (kilit klasör başına) tabloyu birlikte yeniden kurmasın: ikincisi birincinin
    " kaydını bekler, sonra okur. Kilit alınamazsa (bekleme süresi doldu) yine de kurulur; yazma MODIFY iledir.
    CALL FUNCTION 'ENQUEUE_E_TABLE'
      EXPORTING
        mode_rstable   = 'E'
        tabname        = 'ZDH_FOLDER_EFF'
        _scope         = '1'
        _wait          = abap_true
      EXCEPTIONS
        foreign_lock   = 1
        system_failure = 2
        OTHERS         = 3 ##FM_SUBRC_OK.

    SELECT parent_id, folder_id, no_inherit FROM zdh_folder INTO TABLE @lt_links.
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
      walk( EXPORTING iv_folder_id = ls_link-folder_id iv_no_inherit = ls_link-no_inherit it_inherited = lt_none
                      it_links = lt_links it_acl = lt_acl
            CHANGING  ct_eff = lt_eff ct_seen = lt_seen ).
    ENDLOOP.

    DELETE FROM zdh_folder_eff.
    IF lt_eff IS NOT INITIAL.
      MODIFY zdh_folder_eff FROM TABLE @lt_eff.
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

    " "Üst klasörden devral" kapalıysa üstten gelen durum bu klasörde başlamaz.
    IF iv_no_inherit = abap_false.
      lt_here = it_inherited.
      lt_down = it_inherited.
    ENDIF.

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
      walk( EXPORTING iv_folder_id = ls_child-folder_id iv_no_inherit = ls_child-no_inherit it_inherited = lt_down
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

    " Rol kuralı: geçerli ve kilitsiz atama (ZI_DH_RoleCover); klasörün birimi varsa o birimi kapsayan atama.
    DATA lv_none TYPE zdh_uuid.
    SELECT e~blocked FROM zdh_folder_eff AS e
      INNER JOIN zdh_folder AS f ON f~folder_id = e~folder_id
      INNER JOIN zdh_role AS r ON r~code = e~principal
      INNER JOIN zi_dh_rolecover AS c ON c~RoleId = r~role_id
      WHERE e~folder_id = @iv_folder_id AND e~principal_kind = 'R' AND c~Uname = @iv_uname
        AND ( f~org_id = @lv_none OR f~org_id = c~OrgId )
      INTO TABLE @DATA(lt_role_states).

    " Spec §15.2: engel izinden önce gelir. Kullanıcının rollerinden biri bu klasörde engelliyse
    " (aynı rolün kendi izinleri ZDH_FOLDER_EFF'te zaten çözülmüştür) başka rolün izni engeli kaldırmaz.
    rv = xsdbool( line_exists( lt_role_states[ blocked = abap_true ] ) ).
  ENDMETHOD.

  METHOD blocked_folders.
    " is_blocked ile aynı kural: kullanıcı satırı varsa o belirler; yoksa rollerinden biri engelliyse engelli.
    DATA lt_user_rule TYPE HASHED TABLE OF zdh_uuid WITH UNIQUE KEY table_line.
    DATA lv_user TYPE zdh_principal.
    DATA lv_none TYPE zdh_uuid.
    lv_user = iv_uname.
    SELECT folder_id, blocked FROM zdh_folder_eff
      WHERE principal_kind = 'U' AND principal = @lv_user
      INTO TABLE @DATA(lt_user).
    LOOP AT lt_user INTO DATA(ls_user).
      INSERT ls_user-folder_id INTO TABLE lt_user_rule.
      IF ls_user-blocked = abap_true.
        INSERT ls_user-folder_id INTO TABLE rt.
      ENDIF.
    ENDLOOP.
    SELECT DISTINCT e~folder_id FROM zdh_folder_eff AS e
      INNER JOIN zdh_folder AS f ON f~folder_id = e~folder_id
      INNER JOIN zdh_role AS r ON r~code = e~principal
      INNER JOIN zi_dh_rolecover AS c ON c~RoleId = r~role_id
      WHERE e~principal_kind = 'R' AND e~blocked = @abap_true AND c~Uname = @iv_uname
        AND ( f~org_id = @lv_none OR f~org_id = c~OrgId )
      INTO TABLE @DATA(lt_role).
    LOOP AT lt_role INTO DATA(ls_role).
      IF NOT line_exists( lt_user_rule[ table_line = ls_role-folder_id ] ).
        INSERT ls_role-folder_id INTO TABLE rt.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
