"! <p class="shorttext synchronized">DocHub in-app notifications</p>
"! Uygulama içi bildirim (zil, plan M3 Ruling 8). Metin dil bağımsız saklanır: tür + parametreler (JSON
"! dizi); istemci kullanıcının dilinde kurar. Kişinin kendi eylemi kendisine bildirilmez.
"! Kayıt aşamasından ya da kendi LUW'u olan işleyicilerden çağrılır; COMMIT çağıranındır.
CLASS zcl_dh_notif DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CONSTANTS gc_max_mentions TYPE i VALUE 20.
    CLASS-METHODS add
      IMPORTING iv_user   TYPE syuname
                iv_kind   TYPE zdh_notif_kind
                it_params TYPE string_table
                iv_link   TYPE csequence
                iv_actor  TYPE syuname DEFAULT sy-uname.
    "! @bahsetme (plan M3 Ruling 15): virgüllü kullanıcı adları; yalnız belgeyi görenlere, her kişiye bir kez.
    CLASS-METHODS mention
      IMPORTING iv_doc      TYPE zdh_uuid
                iv_author   TYPE syuname DEFAULT sy-uname
                iv_mentions TYPE csequence.
    "! Belgeyi takip edenler (eylemi yapan ve artık göremeyen hariç).
    CLASS-METHODS followers
      IMPORTING iv_doc    TYPE zdh_uuid
                iv_kind   TYPE zdh_notif_kind
                it_params TYPE string_table
                iv_except TYPE syuname DEFAULT sy-uname.
    "! Klasöre belge eklendi (M7d Ruling 11): klasörü ya da üst klasörlerinden birini takip edenler,
    "! belgeyi görüyorlarsa FOLLOW/FOLDER bildirimi alır; her kişiye bir kez.
    CLASS-METHODS folder_doc
      IMPORTING iv_folder TYPE zdh_uuid
                iv_doc    TYPE zdh_uuid
                iv_except TYPE syuname DEFAULT sy-uname.
    CLASS-METHODS doc_link
      IMPORTING iv_doc    TYPE zdh_uuid
      RETURNING VALUE(rv) TYPE string.
ENDCLASS.

CLASS zcl_dh_notif IMPLEMENTATION.
  METHOD add.
    DATA lv_now TYPE timestampl.
    IF iv_user IS INITIAL OR iv_user = iv_actor.
      RETURN.
    ENDIF.
    GET TIME STAMP FIELD lv_now.
    TRY.
        DATA(lv_id) = cl_system_uuid=>create_uuid_x16_static( ).
      CATCH cx_uuid_error.
        RETURN.
    ENDTRY.
    INSERT zdh_notif FROM @( VALUE #( notif_id   = lv_id
                                      uname      = iv_user
                                      kind       = iv_kind
                                      params     = /ui2/cl_json=>serialize( data = it_params )
                                      link       = iv_link
                                      created_at = lv_now
                                      is_read    = abap_false ) ).
  ENDMETHOD.

  METHOD mention.
    DATA lt_users TYPE SORTED TABLE OF syuname WITH UNIQUE KEY table_line.
    DATA lv_user TYPE syuname.
    SPLIT iv_mentions AT `,` INTO TABLE DATA(lt_parts).
    LOOP AT lt_parts INTO DATA(lv_part).
      lv_user = to_upper( condense( lv_part ) ).
      " Bahsedilen başına bir yetki nesnesi ve görünürlük sorgusu çalışır: en çok gc_max_mentions ad işlenir.
      IF lv_user IS NOT INITIAL AND lines( lt_users ) < gc_max_mentions.
        INSERT lv_user INTO TABLE lt_users.
      ENDIF.
    ENDLOOP.
    IF lt_users IS INITIAL.
      RETURN.
    ENDIF.
    SELECT SINGLE title FROM zdh_doc WHERE doc_id = @iv_doc INTO @DATA(lv_title).
    LOOP AT lt_users INTO lv_user.
      IF zcl_dh_auth=>get( lv_user )->can_read( iv_doc ) = abap_false.
        CONTINUE.
      ENDIF.
      add( iv_user   = lv_user
           iv_kind   = 'MENTION'
           it_params = VALUE #( ( condense( CONV string( lv_title ) ) ) ( CONV #( iv_author ) ) )
           iv_link   = doc_link( iv_doc )
           iv_actor  = iv_author ).
    ENDLOOP.
  ENDMETHOD.

  METHOD followers.
    SELECT uname FROM zdh_follow WHERE obj_kind = 'D' AND obj_id = @iv_doc INTO TABLE @DATA(lt_users).
    LOOP AT lt_users INTO DATA(ls_user).
      IF zcl_dh_auth=>get( ls_user-uname )->can_read( iv_doc ) = abap_false.
        CONTINUE.
      ENDIF.
      add( iv_user = ls_user-uname iv_kind = iv_kind it_params = it_params iv_link = doc_link( iv_doc ) iv_actor = iv_except ).
    ENDLOOP.
  ENDMETHOD.

  METHOD folder_doc.
    DATA lt_chain TYPE STANDARD TABLE OF zdh_uuid WITH EMPTY KEY.
    DATA lv_cursor TYPE zdh_uuid.
    lv_cursor = iv_folder.
    " Döngüye karşı en çok 100 adım.
    DO 100 TIMES.
      IF lv_cursor IS INITIAL OR line_exists( lt_chain[ table_line = lv_cursor ] ).
        EXIT.
      ENDIF.
      APPEND lv_cursor TO lt_chain.
      SELECT SINGLE parent_id FROM zdh_folder WHERE folder_id = @lv_cursor INTO @lv_cursor.
      IF sy-subrc <> 0.
        EXIT.
      ENDIF.
    ENDDO.
    IF lt_chain IS INITIAL.
      RETURN.
    ENDIF.
    SELECT DISTINCT uname FROM zdh_follow
      FOR ALL ENTRIES IN @lt_chain
      WHERE obj_kind = 'F' AND obj_id = @lt_chain-table_line
      INTO TABLE @DATA(lt_users).
    IF lt_users IS INITIAL.
      RETURN.
    ENDIF.
    SORT lt_users BY uname.
    SELECT SINGLE title FROM zdh_doc WHERE doc_id = @iv_doc INTO @DATA(lv_title).
    SELECT lang, text FROM zdh_foldert WHERE folder_id = @iv_folder ORDER BY lang INTO TABLE @DATA(lt_texts).
    LOOP AT lt_users INTO DATA(ls_user).
      IF zcl_dh_auth=>get( ls_user-uname )->can_read( iv_doc ) = abap_false.
        CONTINUE.
      ENDIF.
      " Klasör adı bildirimi alanın dilinde saklanır (yoksa ilk bulunan dil).
      DATA(lv_lang) = zcl_dh_language=>get_user_language( iv_uname = ls_user-uname ).
      DATA(lv_folder) = VALUE zdh_foldert-text( lt_texts[ lang = lv_lang ]-text
                                                DEFAULT VALUE #( lt_texts[ 1 ]-text OPTIONAL ) ).
      add( iv_user   = ls_user-uname
           iv_kind   = 'FOLLOW'
           it_params = VALUE #( ( `FOLDER` ) ( condense( CONV string( lv_title ) ) )
                                ( condense( CONV string( lv_folder ) ) ) )
           iv_link   = doc_link( iv_doc )
           iv_actor  = iv_except ).
    ENDLOOP.
  ENDMETHOD.

  METHOD doc_link.
    rv = |doc/{ iv_doc }|.
  ENDMETHOD.
ENDCLASS.
