"! <p class="shorttext synchronized">DocHub flow assignment and substitution</p>
"! Adımın kime düşeceğini belgenin biriminden çözer (plan M2 Task 3, Ruling 4).
"! unitmgr: birimin yöneticisi; role: rolü taşıyan ve kapsamı birimi içeren herkes;
"! sector: birimin S türündeki üstünün yöneticisi; user: adımdaki kişi; prev: önceki karar vericinin biriminin yöneticisi.
"! Kimse çıkmazsa birimin yöneticisi, o da yoksa akış sahibi (note doludur). Görev asıl kişiye yazılır; vekâlet okuma ve karar anında çözülür.
CLASS zcl_dh_wf_assign DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_assignee,
             assignee      TYPE syuname,
             orig_assignee TYPE syuname,
             note          TYPE string,
           END OF ty_assignee,
           tt_assignee TYPE STANDARD TABLE OF ty_assignee WITH EMPTY KEY.

    CLASS-METHODS resolve
      IMPORTING is_step       TYPE zdh_wf_step
                iv_org        TYPE zdh_uuid
                iv_prev_actor TYPE syuname OPTIONAL
                iv_owner      TYPE syuname
      RETURNING VALUE(rt)     TYPE tt_assignee.
    "! O gün geçerli vekil; yoksa kişinin kendisi.
    CLASS-METHODS substitute
      IMPORTING iv_uname        TYPE syuname
                iv_date         TYPE d DEFAULT sy-datum
      RETURNING VALUE(rv_uname) TYPE syuname.
    "! iv_subst o gün iv_uname'in vekillerinden biri mi (çakışan vekâletlerde hepsi geçerli).
    CLASS-METHODS is_substitute
      IMPORTING iv_uname     TYPE syuname
                iv_subst     TYPE syuname
                iv_date      TYPE d DEFAULT sy-datum
      RETURNING VALUE(rv_ok) TYPE abap_bool.
    CLASS-METHODS manager_of
      IMPORTING iv_org          TYPE zdh_uuid
      RETURNING VALUE(rv_uname) TYPE syuname.
    "! Kişinin birimi: rol atamalarındaki ilk U türü örgüt.
    CLASS-METHODS unit_of
      IMPORTING iv_uname      TYPE syuname
      RETURNING VALUE(rv_org) TYPE zdh_uuid.
    "! Birimin S türündeki en yakın üstü (kendisi sektörse kendisi).
    CLASS-METHODS sector_of
      IMPORTING iv_org        TYPE zdh_uuid
      RETURNING VALUE(rv_org) TYPE zdh_uuid.
ENDCLASS.

CLASS zcl_dh_wf_assign IMPLEMENTATION.
  METHOD resolve.
    DATA lt_users TYPE STANDARD TABLE OF syuname WITH EMPTY KEY.
    DATA lv_note TYPE string.
    CASE is_step-assign_kind.
      WHEN 'unitmgr'.
        APPEND manager_of( iv_org ) TO lt_users.
      WHEN 'role'.
        " Kapsam görünümü: kapsam türü, geçerlilik ve kilit burada uygulanır.
        SELECT DISTINCT uname FROM zi_dh_rolecover
          WHERE roleid = @is_step-role_id
            AND orgid = @iv_org
          ORDER BY uname
          INTO TABLE @lt_users.
      WHEN 'sector'.
        APPEND manager_of( sector_of( iv_org ) ) TO lt_users.
      WHEN 'user'.
        APPEND is_step-uname TO lt_users.
      WHEN 'prev'.
        IF iv_prev_actor IS NOT INITIAL.
          APPEND manager_of( unit_of( iv_prev_actor ) ) TO lt_users.
        ENDIF.
    ENDCASE.
    DELETE lt_users WHERE table_line IS INITIAL.

    IF lt_users IS INITIAL.
      DATA(lv_mgr) = manager_of( iv_org ).
      IF lv_mgr IS NOT INITIAL.
        APPEND lv_mgr TO lt_users.
        lv_note = |UNASSIGNED>UNITMGR|.
      ELSEIF iv_owner IS NOT INITIAL.
        APPEND iv_owner TO lt_users.
        lv_note = |UNASSIGNED>OWNER|.
      ENDIF.
    ENDIF.

    " Görev asıl kişiye yazılır; vekil okuma (ZI_DH_TaskVisible) ve karar (can_decide) anında, o günün
    " vekâletine göre çözülür: asıl kişi görmeye devam eder, süresi biten vekil görmez (Review Focus 1).
    LOOP AT lt_users INTO DATA(lv_user).
      IF NOT line_exists( rt[ assignee = lv_user ] ).
        APPEND VALUE #( assignee = lv_user orig_assignee = lv_user note = lv_note ) TO rt.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD substitute.
    rv_uname = iv_uname.
    SELECT subst FROM zdh_subst
      WHERE uname = @iv_uname AND date_from <= @iv_date AND date_to >= @iv_date
      ORDER BY date_from DESCENDING
      INTO @DATA(lv_subst) UP TO 1 ROWS.
    ENDSELECT.
    IF sy-subrc = 0 AND lv_subst IS NOT INITIAL AND lv_subst <> iv_uname.
      rv_uname = lv_subst.
    ENDIF.
  ENDMETHOD.

  METHOD is_substitute.
    SELECT SINGLE @abap_true FROM zdh_subst
      WHERE uname = @iv_uname AND subst = @iv_subst AND date_from <= @iv_date AND date_to >= @iv_date
      INTO @rv_ok.
  ENDMETHOD.

  METHOD manager_of.
    IF iv_org IS INITIAL.
      RETURN.
    ENDIF.
    SELECT SINGLE manager FROM zdh_org WHERE org_id = @iv_org INTO @rv_uname.
  ENDMETHOD.

  METHOD unit_of.
    " Önce kişi kaydındaki ana birim; yoksa eski kural (rol atamasındaki ilk birim).
    SELECT SINGLE org_id FROM zdh_user WHERE uname = @iv_uname INTO @rv_org.
    IF rv_org IS NOT INITIAL.
      RETURN.
    ENDIF.
    SELECT ur~org_id FROM zdh_user_role AS ur
      INNER JOIN zdh_org AS o ON o~org_id = ur~org_id
      WHERE ur~uname = @iv_uname AND o~kind = 'U'
      ORDER BY ur~org_id
      INTO @rv_org UP TO 1 ROWS.
    ENDSELECT.
  ENDMETHOD.

  METHOD sector_of.
    SELECT f~ancestor_id FROM zdh_org_flat AS f
      INNER JOIN zdh_org AS o ON o~org_id = f~ancestor_id
      WHERE f~org_id = @iv_org AND o~kind = 'S'
      ORDER BY f~depth
      INTO @rv_org UP TO 1 ROWS.
    ENDSELECT.
  ENDMETHOD.
ENDCLASS.
