"! <p class="shorttext synchronized">DocHub cabinet permissions</p>
"! Kabinet izinleri (M7d Ruling 7): rol ekranında kök klasör başına verilen V/C/U/A/X bitleri
"! (ZDH_ROLE_APP AREA 'CAB', CODE = kök klasör kimliği onaltılık, VALUE = bitler; V=1 C=2 U=4 A=8 X=16).
"! Kişinin geçerli ve kilitsiz rolleri (ZI_DH_RoleCover) bitleri VEYA'lanır; yönetici tüm bitlere sahiptir.
CLASS zcl_dh_cab_auth DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CONSTANTS c_all TYPE i VALUE 31.
    TYPES: BEGIN OF ty_visible,
             folder_id TYPE zdh_uuid,
             parent_id TYPE zdh_uuid,
             root_id   TYPE zdh_uuid,
             perms     TYPE i,
           END OF ty_visible,
           tt_visible TYPE SORTED TABLE OF ty_visible WITH UNIQUE KEY folder_id.

    "! ZDH_ROLE_APP CODE değeri: kök kimliği tiresiz, büyük harf onaltılık.
    CLASS-METHODS code
      IMPORTING iv_root   TYPE zdh_uuid
      RETURNING VALUE(rv) TYPE string.
    CLASS-METHODS root_of
      IMPORTING iv_folder     TYPE zdh_uuid
      RETURNING VALUE(rv_root) TYPE zdh_uuid.
    CLASS-METHODS bits
      IMPORTING iv_root       TYPE zdh_uuid
                iv_uname      TYPE syuname DEFAULT sy-uname
      RETURNING VALUE(rv_bits) TYPE i.
    "! iv_code: V, C, U, A ya da X.
    CLASS-METHODS allowed
      IMPORTING iv_folder TYPE zdh_uuid
                iv_code   TYPE char1
                iv_uname  TYPE syuname DEFAULT sy-uname
      RETURNING VALUE(rv) TYPE abap_bool.
    CLASS-METHODS has_bit
      IMPORTING iv_bits   TYPE i
                iv_code   TYPE char1
      RETURNING VALUE(rv) TYPE abap_bool.
    "! Kişinin gördüğü klasörler: kökte V biti (yönetici hepsi), klasör kurallarıyla engelli değil,
    "! üst klasörü de görünür (gizli klasörün altı ağaçta asılı kalmaz).
    CLASS-METHODS visible_folders
      IMPORTING iv_uname  TYPE syuname DEFAULT sy-uname
      RETURNING VALUE(rt) TYPE tt_visible.
ENDCLASS.

CLASS zcl_dh_cab_auth IMPLEMENTATION.
  METHOD code.
    DATA lv_hex TYPE c LENGTH 32.
    lv_hex = iv_root.
    rv = to_upper( lv_hex ).
  ENDMETHOD.

  METHOD root_of.
    DATA lv_parent TYPE zdh_uuid.
    rv_root = iv_folder.
    " Döngüye karşı en çok 100 adım.
    DO 100 TIMES.
      CLEAR lv_parent.
      SELECT SINGLE parent_id FROM zdh_folder WHERE folder_id = @rv_root INTO @lv_parent.
      IF sy-subrc <> 0 OR lv_parent IS INITIAL.
        RETURN.
      ENDIF.
      rv_root = lv_parent.
    ENDDO.
  ENDMETHOD.

  METHOD bits.
    DATA lv_code TYPE c LENGTH 40.
    IF zcl_dh_auth=>get( iv_uname )->is_admin( ) = abap_true.
      rv_bits = c_all.
      RETURN.
    ENDIF.
    SELECT DISTINCT RoleId FROM zi_dh_rolecover WHERE Uname = @iv_uname INTO TABLE @DATA(lt_roles).
    IF lt_roles IS INITIAL.
      RETURN.
    ENDIF.
    lv_code = code( iv_root ).
    SELECT value FROM zdh_role_app
      FOR ALL ENTRIES IN @lt_roles
      WHERE role_id = @lt_roles-RoleId AND area = 'CAB' AND code = @lv_code
      INTO TABLE @DATA(lt_val).
    LOOP AT lt_val INTO DATA(ls_val).
      DATA(lv_bit) = 1.
      DO 5 TIMES.
        IF ( ls_val-value DIV lv_bit ) MOD 2 = 1 AND ( rv_bits DIV lv_bit ) MOD 2 = 0.
          rv_bits = rv_bits + lv_bit.
        ENDIF.
        lv_bit = lv_bit * 2.
      ENDDO.
    ENDLOOP.
  ENDMETHOD.

  METHOD has_bit.
    DATA(lv_pos) = find( val = `VCUAX` sub = to_upper( iv_code ) ).
    IF lv_pos < 0 OR iv_code IS INITIAL.
      RETURN.
    ENDIF.
    rv = xsdbool( ( iv_bits DIV ipow( base = 2 exp = lv_pos ) ) MOD 2 = 1 ).
  ENDMETHOD.

  METHOD allowed.
    rv = has_bit( iv_bits = bits( iv_root = root_of( iv_folder ) iv_uname = iv_uname ) iv_code = iv_code ).
    " Kişiye engelli klasörde (ya da engelli üstün altında) hiçbir harf geçmez; yönetici hariç (M7d son inceleme).
    IF rv = abap_true AND zcl_dh_auth=>get( iv_uname )->is_admin( ) = abap_false.
      DATA(lt_vis) = visible_folders( iv_uname ).
      rv = xsdbool( line_exists( lt_vis[ folder_id = iv_folder ] ) ).
    ENDIF.
  ENDMETHOD.

  METHOD visible_folders.
    TYPES: BEGIN OF ty_root_bits,
             root_id TYPE zdh_uuid,
             bits    TYPE i,
           END OF ty_root_bits.
    DATA lt_bits TYPE HASHED TABLE OF ty_root_bits WITH UNIQUE KEY root_id.
    DATA lt_todo TYPE STANDARD TABLE OF ty_visible WITH EMPTY KEY.
    DATA lt_next TYPE STANDARD TABLE OF ty_visible WITH EMPTY KEY.

    TYPES: BEGIN OF ty_link,
             folder_id TYPE zdh_uuid,
             parent_id TYPE zdh_uuid,
           END OF ty_link.
    " Alt klasör araması üst klasöre göre sıralı tablodan: düz tabloda her klasör için tüm tablo taranırdı.
    DATA lt_all TYPE SORTED TABLE OF ty_link WITH NON-UNIQUE KEY parent_id folder_id.

    SELECT folder_id, parent_id FROM zdh_folder INTO TABLE @lt_all.
    DATA(lt_blocked) = zcl_dh_folder_acl_calc=>blocked_folders( iv_uname ).
    DATA(lv_admin) = zcl_dh_auth=>get( iv_uname )->is_admin( ).

    " Kökler: üstü olmayan klasörler; ağaç kökten aşağı yürünür, görünmeyen klasörün altı atlanır.
    LOOP AT lt_all INTO DATA(ls_root) WHERE parent_id IS INITIAL.
      DATA(lv_bits) = COND i( WHEN lv_admin = abap_true THEN c_all
                              ELSE bits( iv_root = ls_root-folder_id iv_uname = iv_uname ) ).
      INSERT VALUE #( root_id = ls_root-folder_id bits = lv_bits ) INTO TABLE lt_bits.
      IF has_bit( iv_bits = lv_bits iv_code = 'V' ) = abap_false.
        CONTINUE.
      ENDIF.
      APPEND VALUE #( folder_id = ls_root-folder_id root_id = ls_root-folder_id perms = lv_bits ) TO lt_todo.
    ENDLOOP.

    " Döngüye karşı en çok 100 düzey.
    DO 100 TIMES.
      IF lt_todo IS INITIAL.
        EXIT.
      ENDIF.
      CLEAR lt_next.
      LOOP AT lt_todo INTO DATA(ls_node).
        IF lv_admin = abap_false AND line_exists( lt_blocked[ table_line = ls_node-folder_id ] ).
          CONTINUE.
        ENDIF.
        INSERT ls_node INTO TABLE rt.
        IF sy-subrc <> 0.
          CONTINUE.
        ENDIF.
        LOOP AT lt_all INTO DATA(ls_child) WHERE parent_id = ls_node-folder_id.
          APPEND VALUE #( folder_id = ls_child-folder_id parent_id = ls_node-folder_id
                          root_id = ls_node-root_id perms = ls_node-perms ) TO lt_next.
        ENDLOOP.
      ENDLOOP.
      lt_todo = lt_next.
    ENDDO.
  ENDMETHOD.
ENDCLASS.
