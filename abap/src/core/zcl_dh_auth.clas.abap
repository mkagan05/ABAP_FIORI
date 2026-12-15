"! DocHub yetkisi: DocHub rol tabloları (ZI_DH_UserScope) ve belge görünürlüğü
"! (ZI_DH_DocVisible). PFCG yalnız uygulamaya giriş (16) ve yönetim (02) için: ZDH_APP.
CLASS zcl_dh_auth DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    INTERFACES zif_dh_visibility.
    ALIASES can_read FOR zif_dh_visibility~can_read.
    "! Uygulama yetki alanı: SHARE, REG, APP, CAB.
    TYPES ty_area TYPE c LENGTH 5.

    CLASS-METHODS get
      IMPORTING iv_uname  TYPE syuname DEFAULT sy-uname
      RETURNING VALUE(ro) TYPE REF TO zcl_dh_auth.
    "! Kullanıcının bu birim ve belge türü için işlem izni var mı ('*' tür joker).
    "! iv_conf_level: belgenin gizlilik düzeyi; verilirse kapsamın düzeyi en az o kadar olmalı
    "! (ZI_DH_DocVisible ve ZI_DH_DocEditor ile aynı kural).
    METHODS can
      IMPORTING iv_action     TYPE zdh_action
                iv_doctype    TYPE zdh_doctype
                iv_org_id     TYPE zdh_uuid
                iv_conf_level TYPE zdh_conf_level OPTIONAL
      RETURNING VALUE(rv)     TYPE abap_bool.
    "! Belge düzeyinde işlem: belgenin birimi ve türü için kapsam ya da süresi dolmamış belgeye özel izin
    "! (V, D → RD; E → RD, UP, CH; silme ve paylaşma izinle verilmez — plan M3 Ruling 5).
    METHODS can_doc
      IMPORTING iv_doc_id TYPE zdh_uuid
                iv_action TYPE zdh_action
      RETURNING VALUE(rv) TYPE abap_bool.
    "! @raising zcx_dh | 040 yetki yok
    METHODS check
      IMPORTING iv_action  TYPE zdh_action
                iv_doctype TYPE zdh_doctype
                iv_org_id  TYPE zdh_uuid
      RAISING   zcx_dh.
    TYPES: BEGIN OF ty_step,
             no     TYPE i,
             result TYPE char1,
             detail TYPE string,
           END OF ty_step,
           tt_step TYPE STANDARD TABLE OF ty_step WITH EMPTY KEY.
    TYPES: BEGIN OF ty_source,
             role_id TYPE zdh_uuid,
             scope   TYPE char1,
             org_id  TYPE zdh_uuid,
           END OF ty_source,
           tt_source TYPE STANDARD TABLE OF ty_source WITH EMPTY KEY.
    TYPES: BEGIN OF ty_cell,
             doctype TYPE zdh_doctype,
             action  TYPE zdh_action,
             allowed TYPE abap_bool,
             locked  TYPE abap_bool,
             sources TYPE tt_source,
           END OF ty_cell,
           tt_cell TYPE STANDARD TABLE OF ty_cell WITH EMPTY KEY.
    "! Matristeki dokuz eylem (prototip V, D, U, E, X, P, S, F, G).
    CLASS-METHODS actions RETURNING VALUE(rt) TYPE string_table.
    "! Yedi adımlı açıklama (plan M7a Ruling 4): P geçti, F engelledi, N uygulanmaz.
    "! Ayrıntı kodları istemcide çevrilir: LOCKED, HOLD, NOPERM, SCOPE, NOHOME, CONF, GRANT:<izin>, FIELDS:<alan=kural,…>.
    METHODS explain
      IMPORTING iv_doctype TYPE zdh_doctype
                iv_action  TYPE zdh_action
                iv_doc_id  TYPE zdh_uuid OPTIONAL
      RETURNING VALUE(rt)  TYPE tt_step.
    "! Karar: 1–2. adımda F yoksa ve (3–5. adımda F yoksa ya da 6. adım belgeye özel izinle P ise) izinli.
    CLASS-METHODS decide
      IMPORTING it_steps  TYPE tt_step
      RETURNING VALUE(rv) TYPE abap_bool.
    "! Tüm belge türleri × dokuz eylem; kaynaklar geçerli atamalardır (kilitli olsa da doldurulur).
    METHODS matrix RETURNING VALUE(rt) TYPE tt_cell.
    METHODS is_locked RETURNING VALUE(rv) TYPE abap_bool.
    "! Belgeye özel izin (V/D/E) bir eylemi kapsar mı: V → RD; D → RD, DW; E → RD, DW, UP, CH.
    CLASS-METHODS grant_allows
      IMPORTING iv_perm   TYPE zdh_share_perm
                iv_action TYPE zdh_action
      RETURNING VALUE(rv) TYPE abap_bool.
    "! Kişinin geçerli rollerinden birinde bu alan (SHARE, REG, APP, CAB) için satır var mı.
    METHODS has_area
      IMPORTING iv_area   TYPE ty_area
      RETURNING VALUE(rv) TYPE abap_bool.
    "! Rollerin birleşimi; alanda hiç satır yoksa abap_undefined (eski davranış, Ruling 5).
    METHODS app_allowed
      IMPORTING iv_area   TYPE ty_area
                iv_code   TYPE csequence
      RETURNING VALUE(rv) TYPE abap_bool.
    "! Rollerdeki en büyük değer (MAXDAYS, MAXCONF); satır yoksa 0.
    METHODS app_value
      IMPORTING iv_area   TYPE ty_area
                iv_code   TYPE csequence
      RETURNING VALUE(rv) TYPE i.
    "! En serbest alan kuralı (Ruling 6): kuralsız bir rol varsa boş; yoksa R, M, H sırasıyla ilk bulunan.
    METHODS field_rule
      IMPORTING iv_doctype TYPE zdh_doctype
                iv_field   TYPE csequence
      RETURNING VALUE(rv)  TYPE char1.
    "! ZDH_APP ACTVT 02. Birim testleri set_admin_double ile sabitleyebilir.
    METHODS is_admin RETURNING VALUE(rv) TYPE abap_bool.
    METHODS constructor IMPORTING iv_uname TYPE syuname.
    "! Yalnız birim testleri için: is_admin sonucunu sabitler.
    CLASS-METHODS set_admin_double IMPORTING iv_admin TYPE abap_bool.
    "! Yalnız birim testleri için.
    CLASS-METHODS clear_admin_double.
  PRIVATE SECTION.
    TYPES tt_role TYPE STANDARD TABLE OF zdh_uuid WITH EMPTY KEY.
    CLASS-DATA gv_admin_double TYPE abap_bool.
    "! Geçerlilik içindeki atamaların rolleri (kilide bakmaz).
    METHODS valid_roles RETURNING VALUE(rt) TYPE tt_role.
    METHODS field_rules
      IMPORTING iv_doctype TYPE zdh_doctype
      RETURNING VALUE(rv)  TYPE string.
    CLASS-DATA gv_admin_double_set TYPE abap_bool.
    DATA mv_uname TYPE syuname.
ENDCLASS.

CLASS zcl_dh_auth IMPLEMENTATION.
  METHOD get.
    ro = NEW #( iv_uname ).
  ENDMETHOD.

  METHOD constructor.
    mv_uname = iv_uname.
  ENDMETHOD.

  METHOD zif_dh_visibility~can_read.
    SELECT SINGLE @abap_true FROM zi_dh_docvisible
      WHERE docid = @iv_doc_id AND uname = @mv_uname
      INTO @rv.
  ENDMETHOD.

  METHOD can.
    SELECT SINGLE @abap_true FROM zi_dh_userscope
      WHERE uname = @mv_uname
        AND action = @iv_action
        AND orgid = @iv_org_id
        AND ( doctype = @iv_doctype OR doctype = '*' )
        AND conflevel >= @iv_conf_level
      INTO @rv.
  ENDMETHOD.

  METHOD can_doc.
    SELECT SINGLE doctype, org_id, conf_level FROM zdh_doc WHERE doc_id = @iv_doc_id INTO @DATA(ls_doc).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    " Kullanıcının düzeyinin üstündeki belgede kapsam yazma hakkı vermez (belge kimliğini bilmek yetmez).
    IF can( iv_action = iv_action iv_doctype = ls_doc-doctype iv_org_id = ls_doc-org_id
            iv_conf_level = ls_doc-conf_level ) = abap_true.
      rv = abap_true.
      RETURN.
    ENDIF.
    " Kilitli kişi izinle de işlem yapamaz (kapsam zaten ZI_DH_RoleCover'da kapalı).
    IF is_locked( ) = abap_true.
      RETURN.
    ENDIF.
    SELECT SINGLE perm FROM zdh_doc_grant
      WHERE doc_id = @iv_doc_id AND uname = @mv_uname AND valid_to >= @sy-datum
      INTO @DATA(lv_perm).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    rv = grant_allows( iv_perm = lv_perm iv_action = iv_action ).
  ENDMETHOD.

  METHOD grant_allows.
    rv = SWITCH #( iv_action WHEN 'RD' THEN abap_true
                             WHEN 'DW' THEN xsdbool( iv_perm = 'D' OR iv_perm = 'E' )
                             WHEN 'UP' OR 'CH' THEN xsdbool( iv_perm = 'E' )
                             ELSE abap_false ).
  ENDMETHOD.

  METHOD check.
    IF can( iv_action = iv_action iv_doctype = iv_doctype iv_org_id = iv_org_id ) = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '040' iv_v1 = iv_action iv_v2 = iv_doctype ).
    ENDIF.
  ENDMETHOD.

  METHOD set_admin_double.
    gv_admin_double = iv_admin.
    gv_admin_double_set = abap_true.
  ENDMETHOD.

  METHOD clear_admin_double.
    CLEAR: gv_admin_double, gv_admin_double_set.
  ENDMETHOD.

  METHOD is_admin.
    IF gv_admin_double_set = abap_true.
      rv = gv_admin_double.
      RETURN.
    ENDIF.
    AUTHORITY-CHECK OBJECT 'ZDH_APP' FOR USER mv_uname ID 'ACTVT' FIELD '02'.
    rv = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.
  METHOD actions.
    rt = VALUE #( ( `RD` ) ( `DW` ) ( `UP` ) ( `CH` ) ( `DL` ) ( `PR` ) ( `SH` ) ( `WF` ) ( `SG` ) ).
  ENDMETHOD.

  METHOD is_locked.
    SELECT SINGLE @abap_true FROM zdh_user_lock WHERE uname = @mv_uname INTO @rv.
  ENDMETHOD.

  METHOD valid_roles.
    DATA(lv_today) = sy-datum.
    SELECT DISTINCT role_id FROM zdh_user_role
      WHERE uname = @mv_uname
        AND ( valid_from <= @lv_today OR valid_from = '00000000' )
        AND ( valid_to >= @lv_today OR valid_to = '00000000' )
      INTO TABLE @rt.
  ENDMETHOD.

  METHOD explain.
    DATA lv_detail TYPE string.
    DATA(lt_roles) = valid_roles( ).
    DATA(lv_today) = sy-datum.

    " 1. Kilit
    DATA(lv_locked) = is_locked( ).
    APPEND VALUE #( no = 1 result = COND #( WHEN lv_locked = abap_true THEN 'F' ELSE 'P' )
                    detail = COND #( WHEN lv_locked = abap_true THEN `LOCKED` ) ) TO rt.

    " Belge
    DATA ls_doc TYPE zdh_doc.
    IF iv_doc_id IS NOT INITIAL.
      SELECT SINGLE * FROM zdh_doc WHERE doc_id = @iv_doc_id INTO @ls_doc.
    ENDIF.
    DATA(lv_has_doc) = xsdbool( ls_doc-doc_id IS NOT INITIAL ).

    " 2. Hukuki kilit (M8): kilitli belge silinemez; diğer işlemleri etkilemez.
    IF lv_has_doc = abap_false.
      APPEND VALUE #( no = 2 result = 'N' ) TO rt.
    ELSEIF ls_doc-hold = abap_true AND iv_action = 'DL'.
      APPEND VALUE #( no = 2 result = 'F' detail = `HOLD` ) TO rt.
    ELSE.
      APPEND VALUE #( no = 2 result = 'P' ) TO rt.
    ENDIF.

    " 3. Rol izni (geçerli atamalar, tür ya da joker)
    DATA lt_perm_roles TYPE tt_role.
    IF lt_roles IS NOT INITIAL.
      SELECT DISTINCT role_id FROM zdh_role_perm
        FOR ALL ENTRIES IN @lt_roles
        WHERE role_id = @lt_roles-table_line
          AND action = @iv_action
          AND ( doctype = @iv_doctype OR doctype = '*' )
        INTO TABLE @lt_perm_roles.
    ENDIF.
    APPEND VALUE #( no = 3 result = COND #( WHEN lt_perm_roles IS INITIAL THEN 'F' ELSE 'P' )
                    detail = COND #( WHEN lt_perm_roles IS INITIAL THEN `NOPERM` ) ) TO rt.

    " 4. Kapsam ve 5. gizlilik
    IF lv_has_doc = abap_false.
      APPEND VALUE #( no = 4 result = 'N' ) TO rt.
      APPEND VALUE #( no = 5 result = 'N' ) TO rt.
    ELSEIF lt_perm_roles IS INITIAL.
      APPEND VALUE #( no = 4 result = 'F' detail = `NOPERM` ) TO rt.
      APPEND VALUE #( no = 5 result = 'N' ) TO rt.
    ELSE.
      DATA lv_max_conf TYPE zdh_conf_level.
      DATA lv_covered TYPE abap_bool.
      SELECT conflevel FROM zi_dh_rolecover
        FOR ALL ENTRIES IN @lt_perm_roles
        WHERE uname = @mv_uname AND roleid = @lt_perm_roles-table_line AND orgid = @ls_doc-org_id
        INTO TABLE @DATA(lt_cov).
      LOOP AT lt_cov INTO DATA(ls_cov).
        lv_covered = abap_true.
        IF ls_cov-conflevel > lv_max_conf.
          lv_max_conf = ls_cov-conflevel.
        ENDIF.
      ENDLOOP.
      " Görme (RD) klasör engeline de bağlı (ZI_DH_DocVisible): belge yalnız engelli klasörlerdeyse görünmez.
      DATA(lv_blocked) = abap_false.
      IF lv_covered = abap_true AND iv_action = 'RD'.
        SELECT folder_id FROM zdh_folder_doc WHERE doc_id = @iv_doc_id INTO TABLE @DATA(lt_folders).
        IF lt_folders IS NOT INITIAL.
          lv_blocked = abap_true.
          LOOP AT lt_folders INTO DATA(ls_folder).
            SELECT SINGLE @abap_true FROM zi_dh_folderblocked
              WHERE folderid = @ls_folder-folder_id AND uname = @mv_uname
              INTO @DATA(lv_is_blocked).
            IF sy-subrc <> 0 OR lv_is_blocked = abap_false.
              lv_blocked = abap_false.
              EXIT.
            ENDIF.
            CLEAR lv_is_blocked.
          ENDLOOP.
        ENDIF.
      ENDIF.
      IF lv_blocked = abap_true.
        APPEND VALUE #( no = 4 result = 'F' detail = `FOLDER` ) TO rt.
        APPEND VALUE #( no = 5 result = 'N' ) TO rt.
      ELSEIF lv_covered = abap_true.
        APPEND VALUE #( no = 4 result = 'P' ) TO rt.
        APPEND VALUE #( no = 5 result = COND #( WHEN ls_doc-conf_level > lv_max_conf THEN 'F' ELSE 'P' )
                        detail = COND #( WHEN ls_doc-conf_level > lv_max_conf THEN `CONF` ) ) TO rt.
      ELSE.
        " O/S kapsamlı izinli rol var ama ana birim yoksa nedeni o.
        SELECT SINGLE org_id FROM zdh_user WHERE uname = @mv_uname INTO @DATA(lv_home).
        DATA(lv_nohome) = abap_false.
        IF lv_home IS INITIAL.
          SELECT role_id FROM zdh_user_role
            FOR ALL ENTRIES IN @lt_perm_roles
            WHERE uname = @mv_uname AND role_id = @lt_perm_roles-table_line AND ( scope = 'O' OR scope = 'S' )
            INTO TABLE @DATA(lt_os).
          lv_nohome = xsdbool( lt_os IS NOT INITIAL ).
        ENDIF.
        APPEND VALUE #( no = 4 result = 'F' detail = COND #( WHEN lv_nohome = abap_true THEN `NOHOME` ELSE `SCOPE` ) )
               TO rt.
        APPEND VALUE #( no = 5 result = 'N' ) TO rt.
      ENDIF.
    ENDIF.

    " 6. Belgeye özel izin (grant_allows: can_doc ile aynı eşleme)
    DATA ls_six TYPE ty_step.
    ls_six = VALUE #( no = 6 result = 'N' ).
    IF lv_has_doc = abap_true.
      SELECT SINGLE perm FROM zdh_doc_grant
        WHERE doc_id = @iv_doc_id AND uname = @mv_uname AND valid_to >= @lv_today
        INTO @DATA(lv_perm).
      IF sy-subrc = 0.
        DATA(lv_grant_ok) = grant_allows( iv_perm = lv_perm iv_action = iv_action ).
        IF lv_grant_ok = abap_true.
          ls_six = VALUE #( no = 6 result = 'P' detail = |GRANT:{ lv_perm }| ).
        ENDIF.
      ENDIF.
    ENDIF.
    APPEND ls_six TO rt.

    " 7. Alan kuralları (hiç engellemez)
    lv_detail = field_rules( iv_doctype ).
    APPEND VALUE #( no = 7 result = COND #( WHEN lv_detail IS INITIAL THEN 'N' ELSE 'P' )
                    detail = COND #( WHEN lv_detail IS NOT INITIAL THEN |FIELDS:{ lv_detail }| ) ) TO rt.
  ENDMETHOD.

  METHOD decide.
    LOOP AT it_steps INTO DATA(ls) WHERE ( no = 1 OR no = 2 ) AND result = 'F'.
      RETURN.
    ENDLOOP.
    IF line_exists( it_steps[ no = 6 result = 'P' ] ).
      rv = abap_true.
      RETURN.
    ENDIF.
    LOOP AT it_steps INTO ls WHERE no BETWEEN 3 AND 5 AND result = 'F'.
      RETURN.
    ENDLOOP.
    rv = abap_true.
  ENDMETHOD.

  METHOD field_rules.
    DATA(lt_roles) = valid_roles( ).
    IF lt_roles IS INITIAL.
      RETURN.
    ENDIF.
    SELECT DISTINCT fieldname FROM zdh_fld_rule
      FOR ALL ENTRIES IN @lt_roles
      WHERE role_id = @lt_roles-table_line AND ( doctype = @iv_doctype OR doctype = '*' )
      INTO TABLE @DATA(lt_fields).
    SORT lt_fields BY fieldname.
    DATA lt_parts TYPE string_table.
    LOOP AT lt_fields INTO DATA(ls_f).
      DATA(lv_rule) = field_rule( iv_doctype = iv_doctype iv_field = ls_f-fieldname ).
      IF lv_rule IS NOT INITIAL.
        APPEND |{ condense( CONV string( ls_f-fieldname ) ) }={ lv_rule }| TO lt_parts.
      ENDIF.
    ENDLOOP.
    rv = concat_lines_of( table = lt_parts sep = `,` ).
  ENDMETHOD.

  METHOD field_rule.
    DATA(lt_roles) = valid_roles( ).
    IF lt_roles IS INITIAL.
      RETURN.
    ENDIF.
    DATA lv_field TYPE c LENGTH 30.
    lv_field = iv_field.
    SELECT role_id, fld_rule FROM zdh_fld_rule
      FOR ALL ENTRIES IN @lt_roles
      WHERE role_id = @lt_roles-table_line AND fieldname = @lv_field
        AND ( doctype = @iv_doctype OR doctype = '*' )
      INTO TABLE @DATA(lt_rules).
    " Kuralı olmayan bir rol alanı serbest bırakır.
    LOOP AT lt_roles INTO DATA(lv_role).
      IF NOT line_exists( lt_rules[ role_id = lv_role ] ).
        RETURN.
      ENDIF.
    ENDLOOP.
    rv = COND #( WHEN line_exists( lt_rules[ fld_rule = 'R' ] ) THEN 'R'
                 WHEN line_exists( lt_rules[ fld_rule = 'M' ] ) THEN 'M'
                 WHEN line_exists( lt_rules[ fld_rule = 'H' ] ) THEN 'H' ).
  ENDMETHOD.

  METHOD has_area.
    DATA(lt_roles) = valid_roles( ).
    IF lt_roles IS INITIAL.
      RETURN.
    ENDIF.
    SELECT role_id FROM zdh_role_app
      FOR ALL ENTRIES IN @lt_roles
      WHERE role_id = @lt_roles-table_line AND area = @iv_area
      INTO TABLE @DATA(lt_hit).
    rv = xsdbool( lt_hit IS NOT INITIAL ).
  ENDMETHOD.

  METHOD app_allowed.
    IF has_area( iv_area ) = abap_false.
      rv = abap_undefined.
      RETURN.
    ENDIF.
    rv = xsdbool( app_value( iv_area = iv_area iv_code = iv_code ) > 0 ).
  ENDMETHOD.

  METHOD app_value.
    DATA(lt_roles) = valid_roles( ).
    IF lt_roles IS INITIAL.
      RETURN.
    ENDIF.
    DATA lv_code TYPE c LENGTH 40.
    lv_code = iv_code.
    SELECT value FROM zdh_role_app
      FOR ALL ENTRIES IN @lt_roles
      WHERE role_id = @lt_roles-table_line AND area = @iv_area AND code = @lv_code
      INTO TABLE @DATA(lt_val).
    LOOP AT lt_val INTO DATA(ls_val).
      IF ls_val-value > rv.
        rv = ls_val-value.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD matrix.
    DATA(lv_locked) = is_locked( ).
    DATA(lv_today) = sy-datum.
    SELECT doctype FROM zdh_dtype ORDER BY doctype INTO TABLE @DATA(lt_dt).
    SELECT ur~role_id, ur~scope, ur~org_id, p~doctype, p~action
      FROM zdh_user_role AS ur
      INNER JOIN zdh_role_perm AS p ON p~role_id = ur~role_id
      WHERE ur~uname = @mv_uname
        AND ( ur~valid_from <= @lv_today OR ur~valid_from = '00000000' )
        AND ( ur~valid_to >= @lv_today OR ur~valid_to = '00000000' )
      INTO TABLE @DATA(lt_src).
    DATA(lt_actions) = actions( ).
    LOOP AT lt_dt INTO DATA(ls_dt).
      LOOP AT lt_actions INTO DATA(lv_action).
        DATA(ls_cell) = VALUE ty_cell( doctype = ls_dt-doctype action = CONV #( lv_action ) locked = lv_locked ).
        LOOP AT lt_src INTO DATA(ls_src)
             WHERE action = ls_cell-action AND ( doctype = ls_cell-doctype OR doctype = '*' ).
          APPEND VALUE #( role_id = ls_src-role_id
                          scope   = COND #( WHEN ls_src-scope IS INITIAL THEN 'B' ELSE ls_src-scope )
                          org_id  = ls_src-org_id ) TO ls_cell-sources.
        ENDLOOP.
        ls_cell-allowed = xsdbool( ls_cell-sources IS NOT INITIAL AND lv_locked = abap_false ).
        APPEND ls_cell TO rt.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
