"! Etkileşimde denetlenen eylemler; ek kayıtta sırayla ZCL_DH_QDM=>apply_* ile uygulanır.
CLASS lcl_buffer DEFINITION FINAL.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_op,
             qdoc_id TYPE zdh_uuid,
             action  TYPE string,
             eff     TYPE d,
             note    TYPE string,
           END OF ty_op,
           tt_op TYPE STANDARD TABLE OF ty_op WITH EMPTY KEY.
    CLASS-DATA gt_ops TYPE tt_op.
ENDCLASS.

CLASS lcl_buffer IMPLEMENTATION.
ENDCLASS.

CLASS lhc_qdoc DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR QDoc RESULT result ##NEEDED.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR QDoc RESULT result.
    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR QDoc RESULT result ##NEEDED.
    METHODS set_defaults FOR DETERMINE ON MODIFY
      IMPORTING keys FOR QDoc~setDefaults.
    METHODS validate_qdoc FOR VALIDATE ON SAVE
      IMPORTING keys FOR QDoc~validateQdoc.
    METHODS release FOR MODIFY
      IMPORTING keys FOR ACTION QDoc~release RESULT result.
    METHODS start_revision FOR MODIFY
      IMPORTING keys FOR ACTION QDoc~startRevision RESULT result.
    METHODS reviewed FOR MODIFY
      IMPORTING keys FOR ACTION QDoc~reviewed RESULT result.
    METHODS withdraw FOR MODIFY
      IMPORTING keys FOR ACTION QDoc~withdraw RESULT result.
    METHODS remind FOR MODIFY
      IMPORTING keys FOR ACTION QDoc~remind RESULT result.
ENDCLASS.

CLASS lhc_qdoc IMPLEMENTATION.
  METHOD get_global_authorizations.
    " Yetki dokümanın bağlı belgesine bağlı (Ruling 4): oluşturmada validateQdoc, eylemlerde check_doc_action.
    result-%create = if_abap_behv=>auth-allowed.
    result-%update = if_abap_behv=>auth-allowed.
    result-%delete = if_abap_behv=>auth-allowed.
    result-%action-release = if_abap_behv=>auth-allowed.
    result-%action-startRevision = if_abap_behv=>auth-allowed.
    result-%action-reviewed = if_abap_behv=>auth-allowed.
    result-%action-withdraw = if_abap_behv=>auth-allowed.
    result-%action-remind = if_abap_behv=>auth-allowed.
  ENDMETHOD.

  METHOD get_instance_authorizations.
    " Bakım (güncelleme, silme, dağıtım): bağlı belgede CH.
    SELECT qdoc_id, doc_id FROM zdh_qdoc FOR ALL ENTRIES IN @keys WHERE qdoc_id = @keys-QdocId
      INTO TABLE @DATA(lt_rows).
    DATA(lo_auth) = zcl_dh_auth=>get( ).
    LOOP AT keys INTO DATA(ls_key).
      DATA(ls_row) = VALUE #( lt_rows[ qdoc_id = ls_key-QdocId ] OPTIONAL ).
      DATA(lv_auth) = COND zif_dh_types=>ty_behv_auth(
        WHEN ls_row IS NOT INITIAL AND lo_auth->can_doc( iv_doc_id = ls_row-doc_id iv_action = 'CH' ) = abap_true
        THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
      APPEND VALUE #( %tky        = ls_key-%tky
                      %update     = COND #( WHEN requested_authorizations-%update = if_abap_behv=>mk-on THEN lv_auth )
                      %delete     = COND #( WHEN requested_authorizations-%delete = if_abap_behv=>mk-on THEN lv_auth ) )
             TO result.
      IF lv_auth <> if_abap_behv=>auth-allowed.
        APPEND VALUE #( %tky = ls_key-%tky %msg = zcx_dh=>create( iv_msgno = '040' iv_v1 = 'CH' ) ) TO reported-qdoc.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_instance_features.
    READ ENTITIES OF zr_dh_qdoc IN LOCAL MODE ENTITY QDoc FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    result = VALUE #( FOR r IN lt_rows
      LET open = COND zif_dh_types=>ty_behv_fc( WHEN r-Status = 'T' OR r-Status = 'R' THEN if_abap_behv=>fc-o-enabled
                                        ELSE if_abap_behv=>fc-o-disabled )
          eff  = COND zif_dh_types=>ty_behv_fc( WHEN r-Status = 'E' THEN if_abap_behv=>fc-o-enabled
                                        ELSE if_abap_behv=>fc-o-disabled ) IN
      ( %tky                  = r-%tky
        %update               = open
        %delete               = COND #( WHEN r-Status = 'T' THEN if_abap_behv=>fc-o-enabled
                                        ELSE if_abap_behv=>fc-o-disabled )
        %assoc-_Dist          = COND #( WHEN r-Status <> 'W' THEN if_abap_behv=>fc-o-enabled
                                        ELSE if_abap_behv=>fc-o-disabled )
        %action-release       = open
        %action-startRevision = eff
        %action-reviewed      = eff
        %action-withdraw      = COND #( WHEN r-Status = 'E' OR r-Status = 'R' THEN if_abap_behv=>fc-o-enabled
                                        ELSE if_abap_behv=>fc-o-disabled )
        %action-remind        = eff ) ).
  ENDMETHOD.

  METHOD set_defaults.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    READ ENTITIES OF zr_dh_qdoc IN LOCAL MODE ENTITY QDoc FIELDS ( Status DocId ReviewMonths Owner )
      WITH CORRESPONDING #( keys ) RESULT DATA(lt_rows).
    DELETE lt_rows WHERE Status IS NOT INITIAL.
    CHECK lt_rows IS NOT INITIAL.
    SELECT doc_id, org_id FROM zdh_doc FOR ALL ENTRIES IN @lt_rows WHERE doc_id = @lt_rows-DocId
      INTO TABLE @DATA(lt_docs).
    MODIFY ENTITIES OF zr_dh_qdoc IN LOCAL MODE
      ENTITY QDoc UPDATE FIELDS ( Status Rev OrgId ReviewMonths Owner CreatedBy CreatedAt ChangedBy ChangedAt )
      WITH VALUE #( FOR r IN lt_rows ( %tky         = r-%tky
                                       Status       = 'T'
                                       Rev          = 1
                                       OrgId        = VALUE #( lt_docs[ doc_id = r-DocId ]-org_id OPTIONAL )
                                       ReviewMonths = COND #( WHEN r-ReviewMonths > 0 THEN r-ReviewMonths
                                                              ELSE zcl_dh_qdm=>gc_default_months )
                                       Owner        = COND #( WHEN r-Owner IS INITIAL THEN sy-uname ELSE r-Owner )
                                       CreatedBy    = sy-uname
                                       CreatedAt    = lv_now
                                       ChangedBy    = sy-uname
                                       ChangedAt    = lv_now ) ).
  ENDMETHOD.

  METHOD validate_qdoc.
    READ ENTITIES OF zr_dh_qdoc IN LOCAL MODE ENTITY QDoc ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    LOOP AT lt_rows INTO DATA(ls_row).
      TRY.
          zcl_dh_qdm=>check_create( VALUE zdh_qdoc( qdoc_id = ls_row-QdocId code = ls_row-Code doc_id = ls_row-DocId cat = ls_row-Cat proc_code =
            ls_row-ProcCode org_id = ls_row-OrgId rev = ls_row-Rev status = ls_row-Status eff_date = ls_row-EffDate review_months =
            ls_row-ReviewMonths next_review = ls_row-NextReview ack_req = ls_row-AckReq cr_id = ls_row-CrId wd_reason = ls_row-WdReason owner =
            ls_row-Owner created_by = ls_row-CreatedBy created_at = ls_row-CreatedAt changed_by = ls_row-ChangedBy changed_at = ls_row-ChangedAt ) ).
        CATCH zcx_dh INTO DATA(lx_rule).
          APPEND VALUE #( %tky = ls_row-%tky ) TO failed-qdoc.
          APPEND VALUE #( %tky = ls_row-%tky %msg = lx_rule ) TO reported-qdoc.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

  METHOD release.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          zcl_dh_qdm=>check_doc_action( iv_qdoc = ls_key-QdocId iv_action = `release` ).
          IF ls_key-%param-EffDate IS INITIAL.
            RAISE EXCEPTION zcx_dh=>create( iv_msgno = '137' iv_v1 = 'EFF_DATE' ).
          ENDIF.
          " Elle yayında değişiklik özeti zorunlu; boş özet yalnız “Nihai sürüm” adımından gelir.
          zcl_dh_qdm=>check_note( CONV #( ls_key-%param-Summary ) ).
          APPEND VALUE #( qdoc_id = ls_key-QdocId action = `release` eff = ls_key-%param-EffDate
                          note = ls_key-%param-Summary ) TO lcl_buffer=>gt_ops.
          " Kişi sayısı etkileşimde hesaplanır; satırlar kayıtta aynı dağıtım listesinden yazılır.
          APPEND VALUE #( %tky = ls_key-%tky %param = VALUE #( ItemCount = zcl_dh_qdm=>release_count( ls_key-QdocId ) ) )
                 TO result.
        CATCH zcx_dh INTO DATA(lx_rule).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-qdoc.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx_rule ) TO reported-qdoc.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

  METHOD start_revision.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          zcl_dh_qdm=>check_doc_action( iv_qdoc = ls_key-QdocId iv_action = `startRevision` ).
          APPEND VALUE #( qdoc_id = ls_key-QdocId action = `startRevision` ) TO lcl_buffer=>gt_ops.
        CATCH zcx_dh INTO DATA(lx_rule).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-qdoc.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx_rule ) TO reported-qdoc.
      ENDTRY.
    ENDLOOP.
    READ ENTITIES OF zr_dh_qdoc IN LOCAL MODE ENTITY QDoc ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    " Reddedilen doküman sonuçta dönmez (yerel okuma DCL'i atlar; gizli dokümanın alanları sızmasın).
    LOOP AT failed-qdoc INTO DATA(ls_failed).
      DELETE lt_rows WHERE QdocId = ls_failed-QdocId.
    ENDLOOP.
    result = VALUE #( FOR r IN lt_rows ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD reviewed.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          zcl_dh_qdm=>check_doc_action( iv_qdoc = ls_key-QdocId iv_action = `reviewed` ).
          APPEND VALUE #( qdoc_id = ls_key-QdocId action = `reviewed` ) TO lcl_buffer=>gt_ops.
        CATCH zcx_dh INTO DATA(lx_rule).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-qdoc.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx_rule ) TO reported-qdoc.
      ENDTRY.
    ENDLOOP.
    READ ENTITIES OF zr_dh_qdoc IN LOCAL MODE ENTITY QDoc ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    " Reddedilen doküman sonuçta dönmez (yerel okuma DCL'i atlar; gizli dokümanın alanları sızmasın).
    LOOP AT failed-qdoc INTO DATA(ls_failed).
      DELETE lt_rows WHERE QdocId = ls_failed-QdocId.
    ENDLOOP.
    result = VALUE #( FOR r IN lt_rows ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD withdraw.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          zcl_dh_qdm=>check_doc_action( iv_qdoc = ls_key-QdocId iv_action = `withdraw` ).
          zcl_dh_qdm=>check_note( CONV #( ls_key-%param-Note ) ).
          APPEND VALUE #( qdoc_id = ls_key-QdocId action = `withdraw` note = ls_key-%param-Note )
                 TO lcl_buffer=>gt_ops.
        CATCH zcx_dh INTO DATA(lx_rule).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-qdoc.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx_rule ) TO reported-qdoc.
      ENDTRY.
    ENDLOOP.
    READ ENTITIES OF zr_dh_qdoc IN LOCAL MODE ENTITY QDoc ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    " Reddedilen doküman sonuçta dönmez (yerel okuma DCL'i atlar; gizli dokümanın alanları sızmasın).
    LOOP AT failed-qdoc INTO DATA(ls_failed).
      DELETE lt_rows WHERE QdocId = ls_failed-QdocId.
    ENDLOOP.
    result = VALUE #( FOR r IN lt_rows ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD remind.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          zcl_dh_qdm=>check_doc_action( iv_qdoc = ls_key-QdocId iv_action = `remind` ).
          APPEND VALUE #( qdoc_id = ls_key-QdocId action = `remind` ) TO lcl_buffer=>gt_ops.
          APPEND VALUE #( %tky = ls_key-%tky %param = VALUE #( ItemCount = zcl_dh_qdm=>pending_count( ls_key-QdocId ) ) )
                 TO result.
        CATCH zcx_dh INTO DATA(lx_rule).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-qdoc.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx_rule ) TO reported-qdoc.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

CLASS lhc_qdist DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS validate_dist FOR VALIDATE ON SAVE
      IMPORTING keys FOR QDist~validateDist.
ENDCLASS.

CLASS lhc_qdist IMPLEMENTATION.
  METHOD validate_dist.
    READ ENTITIES OF zr_dh_qdoc IN LOCAL MODE ENTITY QDist FIELDS ( Kind Who ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    LOOP AT lt_rows INTO DATA(ls_row).
      DATA(lv_missing) = COND string( WHEN ls_row-Kind <> 'R' AND ls_row-Kind <> 'U' AND ls_row-Kind <> 'K' THEN `KIND`
                                      WHEN ls_row-Who IS INITIAL THEN `WHO` ).
      IF lv_missing IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_row-%tky ) TO failed-qdist.
        APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '137' iv_v1 = lv_missing ) )
               TO reported-qdist.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.

CLASS lsc_qdoc DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
    METHODS cleanup_finalize REDEFINITION.
ENDCLASS.

CLASS lsc_qdoc IMPLEMENTATION.
  METHOD save_modified.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    LOOP AT update-qdoc INTO DATA(ls_upd).
      UPDATE zdh_qdoc SET changed_by = @sy-uname, changed_at = @lv_now WHERE qdoc_id = @ls_upd-QdocId.
    ENDLOOP.
    LOOP AT lcl_buffer=>gt_ops INTO DATA(ls_op).
      CASE ls_op-action.
        WHEN `release`.
          zcl_dh_qdm=>apply_release( iv_qdoc = ls_op-qdoc_id iv_eff = ls_op-eff iv_summary = ls_op-note
                                     iv_now = lv_now ).
        WHEN `startRevision`.
          zcl_dh_qdm=>apply_start_revision( iv_qdoc = ls_op-qdoc_id iv_now = lv_now ).
        WHEN `reviewed`.
          zcl_dh_qdm=>apply_reviewed( iv_qdoc = ls_op-qdoc_id iv_today = sy-datlo iv_now = lv_now ).
        WHEN `withdraw`.
          zcl_dh_qdm=>apply_withdraw( iv_qdoc = ls_op-qdoc_id iv_reason = ls_op-note iv_now = lv_now ).
        WHEN `remind`.
          zcl_dh_qdm=>apply_remind( ls_op-qdoc_id ).
      ENDCASE.
    ENDLOOP.
    " Ek/yönetilmeyen kayıtta CLEANUP yeniden tanımlanamaz (7.57): tampon burada boşaltılır.
    CLEAR lcl_buffer=>gt_ops.
  ENDMETHOD.

  METHOD cleanup_finalize.
    CLEAR lcl_buffer=>gt_ops.
  ENDMETHOD.
ENDCLASS.
