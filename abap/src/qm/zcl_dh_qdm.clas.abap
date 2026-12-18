"! <p class="shorttext synchronized">DocHub quality document rules</p>
"! Kontrollü doküman, değişiklik talebi ve okuma onayı kuralları (plan M6 Ruling 2–6).
"! check_* etkileşim aşamasında, apply_* kayıt aşamasında çağrılır; COMMIT çağıranındır.
CLASS zcl_dh_qdm DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CONSTANTS: BEGIN OF gc_status,
                 draft     TYPE zdh_qdoc_status VALUE 'T',
                 effective TYPE zdh_qdoc_status VALUE 'E',
                 revision  TYPE zdh_qdoc_status VALUE 'R',
                 withdrawn TYPE zdh_qdoc_status VALUE 'W',
               END OF gc_status.
    CONSTANTS gc_default_months TYPE i VALUE 12.
    CONSTANTS gc_default_ack_days TYPE i VALUE 7.

    "! Testlerde e-posta gönderimini kapatır.
    CLASS-METHODS set_no_mail IMPORTING iv_off TYPE abap_bool.
    "! Tarihe ay ekler; gün hedef ayın son gününe kırpılır (31.01 + 1 → 28.02).
    CLASS-METHODS next_review
      IMPORTING iv_from   TYPE d
                iv_months TYPE i
      RETURNING VALUE(rv) TYPE d.
    "! @raising zcx_dh | 145 yok, 040 belgede CH yok, 140 durum uygun değil
    CLASS-METHODS check_doc_action
      IMPORTING iv_qdoc   TYPE zdh_uuid
                iv_action TYPE string
      RETURNING VALUE(rs) TYPE zdh_qdoc
      RAISING   zcx_dh.
    "! Oluşturma ve güncelleme (aynı kimlikli satır kendisiyle çakışmaz).
    "! @raising zcx_dh | 137 zorunlu alan, 146 kod kullanımda, 150 belge görünmüyor ya da bağlı, 040 CH yok
    CLASS-METHODS check_create
      IMPORTING is_qdoc TYPE zdh_qdoc
      RAISING   zcx_dh.
    "! Bakım yetkisi: bağlı belgede CH.
    "! @raising zcx_dh | 040
    CLASS-METHODS check_maintain
      IMPORTING iv_doc TYPE zdh_uuid
      RAISING   zcx_dh.
    "! @raising zcx_dh | 147 açıklama boş
    CLASS-METHODS check_note
      IMPORTING iv_note TYPE string
      RAISING   zcx_dh.
    "! Dağıtım listesinin onay gerektiren satırlarından kişiler: benzersiz, sıralı.
    CLASS-METHODS resolve_dist
      IMPORTING iv_qdoc   TYPE zdh_uuid
      RETURNING VALUE(rt) TYPE string_table.
    "! Yürürlüğe almada onay istenecek kişi sayısı (eylem sonucu etkileşimde döner).
    CLASS-METHODS release_count
      IMPORTING iv_qdoc   TYPE zdh_uuid
      RETURNING VALUE(rv) TYPE i.
    "! Güncel revizyonda bekleyen onay sayısı.
    CLASS-METHODS pending_count
      IMPORTING iv_qdoc   TYPE zdh_uuid
      RETURNING VALUE(rv) TYPE i.
    "! Yürürlüğe alma; onay istenen kişi sayısını döndürür.
    CLASS-METHODS apply_release
      IMPORTING iv_qdoc       TYPE zdh_uuid
                iv_eff        TYPE d
                iv_summary    TYPE string
                iv_now        TYPE timestampl
      RETURNING VALUE(rv_acks) TYPE i.
    CLASS-METHODS apply_start_revision
      IMPORTING iv_qdoc TYPE zdh_uuid
                iv_now  TYPE timestampl.
    CLASS-METHODS apply_reviewed
      IMPORTING iv_qdoc  TYPE zdh_uuid
                iv_today TYPE d
                iv_now   TYPE timestampl.
    CLASS-METHODS apply_withdraw
      IMPORTING iv_qdoc   TYPE zdh_uuid
                iv_reason TYPE string
                iv_now    TYPE timestampl.
    "! Güncel revizyonun bekleyen onaylarına hatırlatma; kişi sayısını döndürür.
    CLASS-METHODS apply_remind
      IMPORTING iv_qdoc   TYPE zdh_uuid
      RETURNING VALUE(rv) TYPE i.
    "! @raising zcx_dh | 137 zorunlu alan, 145 doküman yok, 140 yürürlükten kalkmış, 040 doküman görünmüyor
    CLASS-METHODS check_cr_create
      IMPORTING is_cr TYPE zdh_qcr
      RAISING   zcx_dh.
    "! Talep numarası ve sahip birim yöneticisine bildirim.
    "! @raising zcx_dh | 138 numara verilemedi
    CLASS-METHODS apply_cr_create
      IMPORTING iv_cr    TYPE zdh_uuid
                iv_today TYPE d
                iv_now   TYPE timestampl
      RAISING   zcx_dh.
    "! @raising zcx_dh | 149 yok, 140 karar verilmiş, 147 ret notu boş, 040 yönetici ya da CH değil
    CLASS-METHODS check_cr_decide
      IMPORTING iv_cr     TYPE zdh_uuid
                iv_action TYPE string
                iv_note   TYPE string
      RAISING   zcx_dh.
    CLASS-METHODS apply_cr_accept
      IMPORTING iv_cr   TYPE zdh_uuid
                iv_note TYPE string
                iv_now  TYPE timestampl.
    CLASS-METHODS apply_cr_reject
      IMPORTING iv_cr   TYPE zdh_uuid
                iv_note TYPE string
                iv_now  TYPE timestampl.
    "! @raising zcx_dh | 148 başkası adına, 140 satır yok ya da zaten onaylı
    CLASS-METHODS check_ack
      IMPORTING iv_qdoc  TYPE zdh_uuid
                iv_rev   TYPE i
                iv_uname TYPE syuname
      RAISING   zcx_dh.
    CLASS-METHODS apply_ack
      IMPORTING iv_qdoc  TYPE zdh_uuid
                iv_rev   TYPE i
                iv_uname TYPE syuname
                iv_now   TYPE timestampl.
    "! Nihai sürüm (Ruling 6): belgeye bağlı T/R doküman bugünün tarihiyle yürürlüğe girer.
    CLASS-METHODS on_final
      IMPORTING iv_doc   TYPE zdh_uuid
                iv_today TYPE d
                iv_now   TYPE timestampl.
  PRIVATE SECTION.
    CLASS-DATA gv_no_mail TYPE abap_bool.
    CLASS-METHODS months_of
      IMPORTING is_qdoc   TYPE zdh_qdoc
      RETURNING VALUE(rv) TYPE i.
    CLASS-METHODS ack_days RETURNING VALUE(rv) TYPE i.
    CLASS-METHODS ack_notify
      IMPORTING is_qdoc TYPE zdh_qdoc
                iv_user TYPE syuname.
    CLASS-METHODS cr_notify
      IMPORTING is_cr    TYPE zdh_qcr
                iv_to    TYPE syuname
                iv_msgno TYPE symsgno.
    CLASS-METHODS mail
      IMPORTING iv_to    TYPE syuname
                iv_msgno TYPE symsgno
                iv_v1    TYPE string
                iv_v2    TYPE string
                iv_route TYPE string
                iv_obj   TYPE zdh_uuid.
    CLASS-METHODS code_of
      IMPORTING is_qdoc   TYPE zdh_qdoc
      RETURNING VALUE(rv) TYPE string.
ENDCLASS.

CLASS zcl_dh_qdm IMPLEMENTATION.
  METHOD set_no_mail.
    gv_no_mail = iv_off.
  ENDMETHOD.

  METHOD next_review.
    DATA lv_first TYPE d.
    DATA(lv_total) = CONV i( iv_from(4) ) * 12 + CONV i( iv_from+4(2) ) - 1 + iv_months.
    DATA(lv_year) = lv_total DIV 12.
    DATA(lv_month) = lv_total MOD 12 + 1.
    lv_first = |{ lv_year WIDTH = 4 ALIGN = RIGHT PAD = '0' }{ lv_month WIDTH = 2 ALIGN = RIGHT PAD = '0' }01|.
    " Hedef ayın son günü: sonraki ayın ilk gününden bir gün önce.
    DATA(lv_next) = lv_total + 1.
    DATA lv_last TYPE d.
    lv_last = |{ lv_next DIV 12 WIDTH = 4 ALIGN = RIGHT PAD = '0' }{ lv_next MOD 12 + 1 WIDTH = 2 ALIGN = RIGHT PAD = '0' }01|.
    lv_last = lv_last - 1.
    DATA(lv_day) = CONV i( iv_from+6(2) ).
    rv = lv_first + lv_day - 1.
    IF rv > lv_last.
      rv = lv_last.
    ENDIF.
  ENDMETHOD.

  METHOD check_doc_action.
    SELECT SINGLE * FROM zdh_qdoc WHERE qdoc_id = @iv_qdoc INTO @rs.
    IF sy-subrc <> 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '145' ).
    ENDIF.
    check_maintain( rs-doc_id ).
    DATA(lv_ok) = SWITCH abap_bool( iv_action
      WHEN `release` THEN xsdbool( rs-status = gc_status-draft OR rs-status = gc_status-revision )
      WHEN `startRevision` OR `reviewed` OR `remind` THEN xsdbool( rs-status = gc_status-effective )
      WHEN `withdraw` THEN xsdbool( rs-status = gc_status-effective OR rs-status = gc_status-revision )
      WHEN `update` OR `distribute` THEN xsdbool( rs-status <> gc_status-withdrawn )
      ELSE abap_false ).
    IF lv_ok = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '140' iv_v1 = CONV #( rs-status ) iv_v2 = iv_action ).
    ENDIF.
  ENDMETHOD.

  METHOD check_maintain.
    IF zcl_dh_auth=>get( )->can_doc( iv_doc_id = iv_doc iv_action = 'CH' ) = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '040' iv_v1 = 'CH' ).
    ENDIF.
  ENDMETHOD.

  METHOD check_create.
    DATA(lv_missing) = COND string( WHEN is_qdoc-code IS INITIAL THEN `CODE`
                                    WHEN is_qdoc-doc_id IS INITIAL THEN `DOC_ID`
                                    WHEN is_qdoc-cat IS INITIAL THEN `CAT` ).
    IF lv_missing IS NOT INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '137' iv_v1 = lv_missing ).
    ENDIF.
    SELECT SINGLE @abap_true FROM zdh_qdoc
      WHERE code = @is_qdoc-code AND qdoc_id <> @is_qdoc-qdoc_id INTO @DATA(lv_dup).
    IF lv_dup = abap_true.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '146' iv_v1 = CONV #( is_qdoc-code ) ).
    ENDIF.
    SELECT SINGLE @abap_true FROM zdh_qdoc
      WHERE doc_id = @is_qdoc-doc_id AND qdoc_id <> @is_qdoc-qdoc_id INTO @DATA(lv_linked).
    IF lv_linked = abap_true OR zcl_dh_auth=>get( )->can_read( is_qdoc-doc_id ) = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '150' iv_v1 = CONV #( is_qdoc-code ) ).
    ENDIF.
    check_maintain( is_qdoc-doc_id ).
  ENDMETHOD.

  METHOD check_note.
    IF condense( iv_note ) = ``.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '147' ).
    ENDIF.
  ENDMETHOD.

  METHOD resolve_dist.
    DATA lt_users TYPE STANDARD TABLE OF syuname WITH EMPTY KEY.
    SELECT kind, who FROM zdh_qdist WHERE qdoc_id = @iv_qdoc AND ack_req = @abap_true INTO TABLE @DATA(lt_dist).
    LOOP AT lt_dist INTO DATA(ls_dist).
      DATA(lv_who) = condense( CONV string( ls_dist-who ) ).
      CASE ls_dist-kind.
        WHEN 'R'.
          DATA(lv_role) = CONV zdh_uuid( lv_who ).
          " Kapsam görünümü: süresi geçen, başlamamış ya da kilitli atama gelmez.
          SELECT DISTINCT uname FROM zi_dh_rolecover WHERE roleid = @lv_role APPENDING TABLE @lt_users.
        WHEN 'U'.
          DATA(lv_org) = CONV zdh_uuid( lv_who ).
          " Ana birimi alt ağaçta olan kişiler ve (eski kural) o birimlerde rol ataması olanlar; kilitliler hariç.
          SELECT DISTINCT u~uname FROM zdh_user AS u
            INNER JOIN zdh_org_flat AS f ON f~org_id = u~org_id
            LEFT OUTER JOIN zdh_user_lock AS l ON l~uname = u~uname
            WHERE f~ancestor_id = @lv_org AND l~uname IS NULL
            APPENDING TABLE @lt_users.
          SELECT DISTINCT ur~uname FROM zdh_user_role AS ur
            INNER JOIN zdh_org_flat AS f ON f~org_id = ur~org_id
            LEFT OUTER JOIN zdh_user_lock AS l ON l~uname = ur~uname
            WHERE f~ancestor_id = @lv_org AND l~uname IS NULL
              AND ( ur~valid_from <= @sy-datum OR ur~valid_from = '00000000' )
              AND ( ur~valid_to >= @sy-datum OR ur~valid_to = '00000000' )
            APPENDING TABLE @lt_users.
        WHEN 'K'.
          APPEND CONV syuname( to_upper( lv_who ) ) TO lt_users.
      ENDCASE.
    ENDLOOP.
    DELETE lt_users WHERE table_line IS INITIAL.
    SORT lt_users BY table_line.
    DELETE ADJACENT DUPLICATES FROM lt_users COMPARING table_line.
    rt = VALUE #( FOR u IN lt_users ( condense( CONV string( u ) ) ) ).
  ENDMETHOD.

  METHOD release_count.
    SELECT SINGLE ack_req FROM zdh_qdoc WHERE qdoc_id = @iv_qdoc INTO @DATA(lv_req).
    IF lv_req = abap_true.
      rv = lines( resolve_dist( iv_qdoc ) ).
    ENDIF.
  ENDMETHOD.

  METHOD pending_count.
    SELECT COUNT(*) FROM zdh_qack AS a INNER JOIN zdh_qdoc AS q ON q~qdoc_id = a~qdoc_id AND q~rev = a~rev
      WHERE a~qdoc_id = @iv_qdoc AND a~status = 'P' INTO @rv.
  ENDMETHOD.

  METHOD apply_release.
    SELECT SINGLE * FROM zdh_qdoc WHERE qdoc_id = @iv_qdoc INTO @DATA(ls_q).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    DATA(lv_rev) = COND i( WHEN ls_q-rev IS INITIAL THEN 1
                           WHEN ls_q-eff_date IS INITIAL THEN ls_q-rev
                           ELSE ls_q-rev + 1 ).
    UPDATE zdh_qrev SET eff_to = @iv_eff
      WHERE qdoc_id = @iv_qdoc AND rev < @lv_rev AND eff_to = '00000000'.
    MODIFY zdh_qrev FROM @( VALUE #( qdoc_id = iv_qdoc rev = lv_rev eff_from = iv_eff summary = iv_summary
                                     rel_by = sy-uname rel_at = iv_now ) ).
    " Kabul edilmiş tüm talepler (bağlı olsun olmasın) bu revizyonla tamamlanır.
    UPDATE zdh_qcr SET status = 'C', changed_at = @iv_now WHERE qdoc_id = @iv_qdoc AND status = 'A'.
    " Eski revizyonların bekleyen onayları geçersizdir; onaylananlar kayıt olarak kalır.
    DELETE FROM zdh_qack WHERE qdoc_id = @iv_qdoc AND rev < @lv_rev AND status = 'P'.
    ls_q-rev = lv_rev.
    ls_q-status = gc_status-effective.
    ls_q-eff_date = iv_eff.
    ls_q-next_review = next_review( iv_from = iv_eff iv_months = months_of( ls_q ) ).
    CLEAR ls_q-cr_id.
    ls_q-changed_by = sy-uname.
    ls_q-changed_at = iv_now.
    UPDATE zdh_qdoc FROM @ls_q.
    IF ls_q-ack_req = abap_false.
      RETURN.
    ENDIF.
    DATA(lv_due) = CONV d( iv_eff + ack_days( ) ).
    LOOP AT resolve_dist( iv_qdoc ) INTO DATA(lv_user).
      MODIFY zdh_qack FROM @( VALUE #( qdoc_id = iv_qdoc rev = lv_rev uname = lv_user due_date = lv_due
                                       status = 'P' ) ).
      ack_notify( is_qdoc = ls_q iv_user = CONV #( lv_user ) ).
      rv_acks = rv_acks + 1.
    ENDLOOP.
  ENDMETHOD.

  METHOD apply_start_revision.
    UPDATE zdh_qdoc SET status = @gc_status-revision, changed_by = @sy-uname, changed_at = @iv_now
      WHERE qdoc_id = @iv_qdoc.
  ENDMETHOD.

  METHOD apply_reviewed.
    SELECT SINGLE * FROM zdh_qdoc WHERE qdoc_id = @iv_qdoc INTO @DATA(ls_q).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    DATA(lv_next) = next_review( iv_from = iv_today iv_months = months_of( ls_q ) ).
    UPDATE zdh_qdoc SET next_review = @lv_next, changed_by = @sy-uname, changed_at = @iv_now
      WHERE qdoc_id = @iv_qdoc.
    zcl_dh_audit=>log( iv_obj_type = 'QM' iv_obj_id = iv_qdoc iv_action = 'QREVIEW'
                       iv_detail = |{ code_of( ls_q ) } → { lv_next DATE = ISO }| ).
  ENDMETHOD.

  METHOD apply_withdraw.
    DATA(lv_reason) = CONV zdh_qdoc-wd_reason( iv_reason ).
    UPDATE zdh_qdoc SET status = @gc_status-withdrawn, wd_reason = @lv_reason,
                        changed_by = @sy-uname, changed_at = @iv_now
      WHERE qdoc_id = @iv_qdoc.
    " Geri çekilen doküman okunmaz; açık talepler gerekçeyle reddedilir.
    DELETE FROM zdh_qack WHERE qdoc_id = @iv_qdoc AND status = 'P'.
    DATA(lv_note) = CONV zdh_qcr-dec_note( iv_reason ).
    SELECT * FROM zdh_qcr WHERE qdoc_id = @iv_qdoc AND ( status = 'N' OR status = 'A' ) INTO TABLE @DATA(lt_open).
    UPDATE zdh_qcr SET status = 'R', dec_by = @sy-uname, dec_at = @iv_now, dec_note = @lv_note,
                       changed_at = @iv_now
      WHERE qdoc_id = @iv_qdoc AND ( status = 'N' OR status = 'A' ).
    " C5: talep sahibi reddi cr_reject'teki gibi bildirim (ve e-posta) ile öğrenir.
    LOOP AT lt_open INTO DATA(ls_cr).
      ls_cr-status = 'R'.
      cr_notify( is_cr = ls_cr iv_to = ls_cr-created_by iv_msgno = '153' ).
    ENDLOOP.
  ENDMETHOD.

  METHOD apply_remind.
    SELECT SINGLE * FROM zdh_qdoc WHERE qdoc_id = @iv_qdoc INTO @DATA(ls_q).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    SELECT uname FROM zdh_qack WHERE qdoc_id = @iv_qdoc AND rev = @ls_q-rev AND status = 'P'
      INTO TABLE @DATA(lt_users).
    LOOP AT lt_users INTO DATA(ls_user).
      ack_notify( is_qdoc = ls_q iv_user = ls_user-uname ).
    ENDLOOP.
    rv = lines( lt_users ).
  ENDMETHOD.

  METHOD check_cr_create.
    " Biçim hatası kaydetme aşamasına (döküm) kalmasın.
    zcl_dh_number=>check_format( zcl_dh_number=>gc_object-qcr ).
    DATA(lv_missing) = COND string( WHEN is_cr-qdoc_id IS INITIAL THEN `QDOC_ID`
                                    WHEN is_cr-reason IS INITIAL THEN `REASON`
                                    WHEN condense( CONV string( is_cr-text ) ) = `` THEN `TEXT` ).
    IF lv_missing IS NOT INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '137' iv_v1 = lv_missing ).
    ENDIF.
    SELECT SINGLE * FROM zdh_qdoc WHERE qdoc_id = @is_cr-qdoc_id INTO @DATA(ls_q).
    IF sy-subrc <> 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '145' ).
    ENDIF.
    IF ls_q-status = gc_status-withdrawn.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '140' iv_v1 = CONV #( ls_q-status ) iv_v2 = `changeRequest` ).
    ENDIF.
    IF zcl_dh_auth=>get( )->can_read( ls_q-doc_id ) = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '040' iv_v1 = 'RD' ).
    ENDIF.
  ENDMETHOD.

  METHOD apply_cr_create.
    SELECT SINGLE * FROM zdh_qcr WHERE cr_id = @iv_cr INTO @DATA(ls_cr).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    IF ls_cr-cr_no IS INITIAL.
      ls_cr-cr_no = zcl_dh_number=>next( iv_object = zcl_dh_number=>gc_object-qcr iv_date = iv_today ).
    ENDIF.
    ls_cr-status = 'N'.
    ls_cr-changed_at = iv_now.
    UPDATE zdh_qcr FROM @ls_cr.
    SELECT SINGLE o~manager FROM zdh_qdoc AS q INNER JOIN zdh_org AS o ON o~org_id = q~org_id
      WHERE q~qdoc_id = @ls_cr-qdoc_id INTO @DATA(lv_manager).
    cr_notify( is_cr = ls_cr iv_to = lv_manager iv_msgno = '152' ).
  ENDMETHOD.

  METHOD check_cr_decide.
    SELECT SINGLE * FROM zdh_qcr WHERE cr_id = @iv_cr INTO @DATA(ls_cr).
    IF sy-subrc <> 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '149' ).
    ENDIF.
    IF ls_cr-status <> 'N'.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '140' iv_v1 = CONV #( ls_cr-status ) iv_v2 = iv_action ).
    ENDIF.
    IF iv_action = `reject`.
      check_note( iv_note ).
    ENDIF.
    SELECT SINGLE q~doc_id, o~manager FROM zdh_qdoc AS q LEFT OUTER JOIN zdh_org AS o ON o~org_id = q~org_id
      WHERE q~qdoc_id = @ls_cr-qdoc_id INTO @DATA(ls_owner).
    IF sy-subrc <> 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '145' ).
    ENDIF.
    IF ls_owner-manager <> sy-uname
       AND zcl_dh_auth=>get( )->can_doc( iv_doc_id = ls_owner-doc_id iv_action = 'CH' ) = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '040' iv_v1 = 'CH' ).
    ENDIF.
  ENDMETHOD.

  METHOD apply_cr_accept.
    SELECT SINGLE * FROM zdh_qcr WHERE cr_id = @iv_cr INTO @DATA(ls_cr).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    ls_cr-status = 'A'.
    ls_cr-dec_by = sy-uname.
    ls_cr-dec_at = iv_now.
    ls_cr-dec_note = iv_note.
    ls_cr-changed_at = iv_now.
    UPDATE zdh_qcr FROM @ls_cr.
    " Yürürlükteki doküman revizyona girer; revizyondaki dokümanın boş talep bağı doldurulur.
    UPDATE zdh_qdoc SET status = @gc_status-revision, cr_id = @iv_cr, changed_by = @sy-uname, changed_at = @iv_now
      WHERE qdoc_id = @ls_cr-qdoc_id AND status = @gc_status-effective.
    UPDATE zdh_qdoc SET cr_id = @iv_cr, changed_by = @sy-uname, changed_at = @iv_now
      WHERE qdoc_id = @ls_cr-qdoc_id AND status = @gc_status-revision AND cr_id = @( VALUE zdh_uuid( ) ).
    cr_notify( is_cr = ls_cr iv_to = ls_cr-created_by iv_msgno = '153' ).
  ENDMETHOD.

  METHOD apply_cr_reject.
    SELECT SINGLE * FROM zdh_qcr WHERE cr_id = @iv_cr INTO @DATA(ls_cr).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    ls_cr-status = 'R'.
    ls_cr-dec_by = sy-uname.
    ls_cr-dec_at = iv_now.
    ls_cr-dec_note = iv_note.
    ls_cr-changed_at = iv_now.
    UPDATE zdh_qcr FROM @ls_cr.
    cr_notify( is_cr = ls_cr iv_to = ls_cr-created_by iv_msgno = '153' ).
  ENDMETHOD.

  METHOD check_ack.
    IF iv_uname <> sy-uname.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '148' ).
    ENDIF.
    SELECT SINGLE status FROM zdh_qack WHERE qdoc_id = @iv_qdoc AND rev = @iv_rev AND uname = @iv_uname
      INTO @DATA(lv_status).
    IF sy-subrc <> 0 OR lv_status <> 'P'.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '140' iv_v1 = CONV #( lv_status ) iv_v2 = `acknowledge` ).
    ENDIF.
  ENDMETHOD.

  METHOD apply_ack.
    UPDATE zdh_qack SET status = 'D', ack_at = @iv_now
      WHERE qdoc_id = @iv_qdoc AND rev = @iv_rev AND uname = @iv_uname AND status = 'P'.
  ENDMETHOD.

  METHOD on_final.
    SELECT qdoc_id, cr_id FROM zdh_qdoc
      WHERE doc_id = @iv_doc AND ( status = @gc_status-draft OR status = @gc_status-revision )
      INTO TABLE @DATA(lt_q).
    LOOP AT lt_q INTO DATA(ls_q).
      DATA lv_summary TYPE string.
      CLEAR lv_summary.
      IF ls_q-cr_id IS NOT INITIAL.
        SELECT SINGLE text FROM zdh_qcr WHERE cr_id = @ls_q-cr_id INTO @DATA(lv_text).
        lv_summary = condense( CONV string( lv_text ) ).
      ENDIF.
      " Talep yoksa özet boş kalır: istemci kendi dilinde “Nihai sürüm” gösterir.
      apply_release( iv_qdoc = ls_q-qdoc_id iv_eff = iv_today iv_summary = lv_summary iv_now = iv_now ).
    ENDLOOP.
  ENDMETHOD.

  METHOD months_of.
    rv = COND #( WHEN is_qdoc-review_months > 0 THEN is_qdoc-review_months ELSE gc_default_months ).
  ENDMETHOD.

  METHOD ack_days.
    DATA(lv_value) = zcl_dh_config=>get_instance( )->get_value( 'QACK_DAYS' ).
    rv = COND #( WHEN lv_value IS INITIAL OR lv_value CN '0123456789' THEN gc_default_ack_days ELSE lv_value ).
  ENDMETHOD.

  METHOD code_of.
    rv = condense( CONV string( is_qdoc-code ) ).
  ENDMETHOD.

  METHOD ack_notify.
    zcl_dh_notif=>add( iv_user   = iv_user
                       iv_kind   = 'ACK'
                       it_params = VALUE #( ( code_of( is_qdoc ) ) ( |{ is_qdoc-rev }| ) )
                       iv_link   = `qpanel` ).
    mail( iv_to = iv_user iv_msgno = '151' iv_v1 = code_of( is_qdoc ) iv_v2 = |{ is_qdoc-rev }|
          iv_route = `qpanel` iv_obj = is_qdoc-qdoc_id ).
  ENDMETHOD.

  METHOD cr_notify.
    IF iv_to IS INITIAL.
      RETURN.
    ENDIF.
    SELECT SINGLE code FROM zdh_qdoc WHERE qdoc_id = @is_cr-qdoc_id INTO @DATA(lv_code).
    DATA(lv_no) = condense( CONV string( is_cr-cr_no ) ).
    DATA(lv_route) = |qcr?id={ zcl_dh_wf_graph=>guid_text( is_cr-cr_id ) }|.
    zcl_dh_notif=>add( iv_user   = iv_to
                       iv_kind   = 'CR'
                       it_params = VALUE #( ( lv_no ) ( condense( CONV string( lv_code ) ) ) ( CONV #( is_cr-status ) ) )
                       iv_link   = lv_route ).
    mail( iv_to = iv_to iv_msgno = iv_msgno iv_v1 = lv_no iv_v2 = condense( CONV string( lv_code ) )
          iv_route = lv_route iv_obj = is_cr-qdoc_id ).
  ENDMETHOD.

  METHOD mail.
    IF gv_no_mail = abap_true OR iv_to = sy-uname.
      RETURN.
    ENDIF.
    SELECT SINGLE langu FROM usr01 WHERE bname = @iv_to INTO @DATA(lv_langu).
    IF lv_langu IS INITIAL.
      lv_langu = 'E'.
    ENDIF.
    DATA(lv_subject) = zcl_dh_mail=>text( iv_msgno = iv_msgno iv_langu = lv_langu iv_v1 = iv_v1 iv_v2 = iv_v2 ).
    DATA(lv_link) = zcl_dh_config=>get_instance( )->get_value( 'APP_URL' ) && iv_route.
    DATA(ls_mail) = VALUE zcl_dh_mail=>ty_mail(
      subject = lv_subject
      body    = |<html><body style="font-family:Arial,sans-serif;font-size:13px">|
             && |<p>{ zcl_dh_mail=>html( lv_subject ) }</p>|
             && |<p><a href="{ escape( val = lv_link format = cl_abap_format=>e_html_attr ) }">|
             && |{ zcl_dh_mail=>html( zcl_dh_mail=>text( iv_msgno = '070' iv_langu = lv_langu ) ) }</a></p>|
             && |</body></html>| ).
    TRY.
        zcl_dh_mail=>send( is_mail = ls_mail iv_to_uname = iv_to ).
      CATCH zcx_dh INTO DATA(lx_error).
        " Gönderim hatası işlemi durdurmaz; kayıt aşamasında MESSAGE yasak: denetim kaydına yazılır.
        zcl_dh_audit=>log( iv_obj_type = 'QM' iv_obj_id = iv_obj iv_action = 'MAIL_ERR'
                           iv_detail = |{ iv_to }: { lx_error->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
