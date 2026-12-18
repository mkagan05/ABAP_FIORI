"! <p class="shorttext synchronized">DocHub flow design operations</p>
"! Akış tanımının sürüm kuralları (plan M2 Ruling 1, spec §6.2): son sürüm Taslak ise güncellenir,
"! Yayında ya da Eski ise yeni sürüm (ver+1) Taslak açılır; yayınlanan sürüm hiç değişmez.
"! Yayın: doğrulama hatası yoksa önceki yayındaki sürüm Eski (O), taslak Yayında (P) olur.
"! SAP (func dolu) ya da kod adımı içeren taslağı yalnız yönetici (ZDH_APP 02) yayınlar (188); atama ve
"! ifadeli koşul serbest. RAP eylemi ve kayıt aşaması aynı denetimi (check_publish) kullanır.
"! Yalnız veritabanına yazar, COMMIT yapmaz (RAP kayıt aşamasından çağrılır).
CLASS zcl_dh_wf_design DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    "! Yeni akış: v1 taslak, başlangıç → bitiş iskeleti. Hata: 094 kimlik var.
    CLASS-METHODS create
      IMPORTING iv_flow     TYPE zdh_wf_id
                iv_name     TYPE csequence
                iv_doctypes TYPE csequence OPTIONAL
                iv_user     TYPE syuname DEFAULT sy-uname
      RAISING   zcx_dh.
    "! Grafiği (JSON, ZCL_DH_WF_GRAPH biçimi) taslağa yazar; yazılan sürüm.
    CLASS-METHODS save_graph
      IMPORTING iv_flow       TYPE zdh_wf_id
                iv_json       TYPE string
                iv_user       TYPE syuname DEFAULT sy-uname
      RETURNING VALUE(rv_ver) TYPE i
      RAISING   zcx_dh.
    "! Son taslağı yayınlar; yayınlanan sürüm. Hatalar: check_publish.
    CLASS-METHODS publish
      IMPORTING iv_flow       TYPE zdh_wf_id
                iv_user       TYPE syuname DEFAULT sy-uname
      RETURNING VALUE(rv_ver) TYPE i
      RAISING   zcx_dh.
    "! Yayın denetimleri, yazmadan; yayınlanacak taslak. Hatalar: 095 taslak yok, 188 yönetici değil
    "! (needs_admin), ilk doğrulama hatasının iletisi.
    CLASS-METHODS check_publish
      IMPORTING iv_flow   TYPE zdh_wf_id
      RETURNING VALUE(rs) TYPE zdh_wf
      RAISING   zcx_dh.
    "! Sürümde (iv_ver boşsa son sürüm) func dolu sap ya da kod adımı var mı? Varsa yayın yöneticinin işi.
    "! func'sız (eski) sap adımı atlandığından sayılmaz. Akış yoksa abap_false.
    CLASS-METHODS needs_admin
      IMPORTING iv_flow   TYPE zdh_wf_id
                iv_ver    TYPE i OPTIONAL
      RETURNING VALUE(rv) TYPE abap_bool.
    "! Son sürümün kopyası yeni kimlikle v1 taslak. Hata: 096 kaynak yok, 094 hedef var.
    CLASS-METHODS copy
      IMPORTING iv_flow TYPE zdh_wf_id
                iv_new  TYPE zdh_wf_id
                iv_name TYPE csequence
                iv_user TYPE syuname DEFAULT sy-uname
      RAISING   zcx_dh.
    "! Ad (kullanıcının dilinde) ve son sürümün belge türleri.
    CLASS-METHODS set_header
      IMPORTING iv_flow     TYPE zdh_wf_id
                iv_name     TYPE csequence
                iv_doctypes TYPE csequence
                iv_user     TYPE syuname DEFAULT sy-uname
      RAISING   zcx_dh.
    "! Akışın en yüksek sürümü (yoksa boş).
    CLASS-METHODS latest
      IMPORTING iv_flow   TYPE zdh_wf_id
      RETURNING VALUE(rs) TYPE zdh_wf.
    "! Son sürümün doğrulama bulguları.
    CLASS-METHODS issues
      IMPORTING iv_flow   TYPE zdh_wf_id
      RETURNING VALUE(rt) TYPE zcl_dh_wf_validate=>tt_issue.
  PRIVATE SECTION.
    CLASS-METHODS write_graph
      IMPORTING iv_flow  TYPE zdh_wf_id
                iv_ver   TYPE i
                is_graph TYPE zcl_dh_wf_graph=>ty_graph.
    CLASS-METHODS set_name
      IMPORTING iv_flow TYPE zdh_wf_id
                iv_name TYPE csequence
                iv_user TYPE syuname.
    CLASS-METHODS must_exist
      IMPORTING iv_flow   TYPE zdh_wf_id
      RETURNING VALUE(rs) TYPE zdh_wf
      RAISING   zcx_dh.
    CLASS-METHODS now RETURNING VALUE(rv) TYPE timestampl.
ENDCLASS.

CLASS zcl_dh_wf_design IMPLEMENTATION.
  METHOD create.
    IF latest( iv_flow ) IS NOT INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '094' iv_v1 = iv_flow ).
    ENDIF.
    DATA(ls_wf) = VALUE zdh_wf( flow_id    = iv_flow
                                ver        = 1
                                status     = 'D'
                                doctypes   = to_upper( condense( iv_doctypes ) )
                                owner      = iv_user
                                changed_by = iv_user
                                changed_at = now( ) ).
    INSERT zdh_wf FROM @ls_wf.
    set_name( iv_flow = iv_flow iv_name = iv_name iv_user = iv_user ).
    write_graph( iv_flow  = iv_flow
                 iv_ver   = 1
                 is_graph = zcl_dh_wf_graph=>from_json(
                   `{"steps":[{"id":"n1","kind":"start","x":80,"y":200},{"id":"n2","kind":"end","x":480,"y":200}],` &&
                   `"edges":[{"src":"n1","tgt":"n2"}]}` ) ).
  ENDMETHOD.

  METHOD save_graph.
    DATA(ls_wf) = must_exist( iv_flow ).
    DATA(ls_graph) = zcl_dh_wf_graph=>from_json( iv_json ).
    IF ls_wf-status <> 'D'.
      ls_wf-ver = ls_wf-ver + 1.
      ls_wf-status = 'D'.
      ls_wf-changed_by = iv_user.
      ls_wf-changed_at = now( ).
      INSERT zdh_wf FROM @ls_wf.
    ELSE.
      DELETE FROM zdh_wf_step WHERE flow_id = @iv_flow AND ver = @ls_wf-ver.
      DELETE FROM zdh_wf_edge WHERE flow_id = @iv_flow AND ver = @ls_wf-ver.
      DELETE FROM zdh_wf_vardef WHERE flow_id = @iv_flow AND ver = @ls_wf-ver.
      UPDATE zdh_wf SET changed_by = @iv_user, changed_at = @( now( ) )
        WHERE flow_id = @iv_flow AND ver = @ls_wf-ver.
    ENDIF.
    write_graph( iv_flow = iv_flow iv_ver = ls_wf-ver is_graph = ls_graph ).
    rv_ver = ls_wf-ver.
  ENDMETHOD.

  METHOD publish.
    DATA(ls_wf) = check_publish( iv_flow ).
    UPDATE zdh_wf SET status = 'O' WHERE flow_id = @iv_flow AND status = 'P'.
    UPDATE zdh_wf SET status = 'P', changed_by = @iv_user, changed_at = @( now( ) )
      WHERE flow_id = @iv_flow AND ver = @ls_wf-ver.
    rv_ver = ls_wf-ver.
  ENDMETHOD.

  METHOD check_publish.
    rs = must_exist( iv_flow ).
    IF rs-status <> 'D'.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '095' iv_v1 = iv_flow ).
    ENDIF.
    " Buton gizlense de doğrudan OData çağrısı buraya düşer (Review Focus 5).
    IF needs_admin( iv_flow = iv_flow iv_ver = rs-ver ) = abap_true AND zcl_dh_auth=>get( )->is_admin( ) = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '188' ).
    ENDIF.
    LOOP AT issues( iv_flow ) INTO DATA(ls_issue) WHERE severity = 'E'.
      RAISE EXCEPTION zcl_dh_wf_validate=>to_exception( ls_issue ).
    ENDLOOP.
  ENDMETHOD.

  METHOD needs_admin.
    DATA(lv_ver) = iv_ver.
    IF lv_ver = 0.
      lv_ver = latest( iv_flow )-ver.
    ENDIF.
    SELECT kind, settings FROM zdh_wf_step
      WHERE flow_id = @iv_flow AND ver = @lv_ver AND ( kind = 'sap' OR kind = 'code' )
      INTO TABLE @DATA(lt_steps).
    LOOP AT lt_steps INTO DATA(ls_step).
      IF ls_step-kind = 'code' OR zcl_dh_wf_engine=>settings_sys( ls_step-settings )-func IS NOT INITIAL.
        rv = abap_true.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD copy.
    DATA(ls_src) = must_exist( iv_flow ).
    IF latest( iv_new ) IS NOT INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '094' iv_v1 = iv_new ).
    ENDIF.
    DATA(ls_wf) = VALUE zdh_wf( flow_id    = iv_new
                                ver        = 1
                                status     = 'D'
                                doctypes   = ls_src-doctypes
                                owner      = iv_user
                                changed_by = iv_user
                                changed_at = now( ) ).
    INSERT zdh_wf FROM @ls_wf.
    set_name( iv_flow = iv_new iv_name = iv_name iv_user = iv_user ).
    write_graph( iv_flow  = iv_new
                 iv_ver   = 1
                 is_graph = zcl_dh_wf_graph=>load( iv_flow = iv_flow iv_ver = ls_src-ver )->graph( ) ).
  ENDMETHOD.

  METHOD set_header.
    DATA(ls_wf) = must_exist( iv_flow ).
    UPDATE zdh_wf SET doctypes = @( to_upper( condense( iv_doctypes ) ) ), changed_by = @iv_user,
                      changed_at = @( now( ) )
      WHERE flow_id = @iv_flow AND ver = @ls_wf-ver.
    set_name( iv_flow = iv_flow iv_name = iv_name iv_user = iv_user ).
  ENDMETHOD.

  METHOD latest.
    SELECT * FROM zdh_wf WHERE flow_id = @iv_flow ORDER BY ver DESCENDING INTO @rs UP TO 1 ROWS.
    ENDSELECT.
  ENDMETHOD.

  METHOD issues.
    DATA(ls_wf) = latest( iv_flow ).
    IF ls_wf IS NOT INITIAL.
      rt = zcl_dh_wf_validate=>check( zcl_dh_wf_graph=>load( iv_flow = iv_flow iv_ver = ls_wf-ver )->graph( ) ).
    ENDIF.
  ENDMETHOD.

  METHOD write_graph.
    DATA(lt_steps) = is_graph-steps.
    DATA(lt_edges) = is_graph-edges.
    LOOP AT lt_steps ASSIGNING FIELD-SYMBOL(<ls_step>).
      <ls_step>-flow_id = iv_flow.
      <ls_step>-ver = iv_ver.
    ENDLOOP.
    LOOP AT lt_edges ASSIGNING FIELD-SYMBOL(<ls_edge>).
      <ls_edge>-flow_id = iv_flow.
      <ls_edge>-ver = iv_ver.
    ENDLOOP.
    IF lt_steps IS NOT INITIAL.
      INSERT zdh_wf_step FROM TABLE @lt_steps.
    ENDIF.
    IF lt_edges IS NOT INITIAL.
      INSERT zdh_wf_edge FROM TABLE @lt_edges.
    ENDIF.
    " Değişken tanımları sürümle birlikte yazılır (copy da bu yoldan kopyalar).
    DATA lt_vars TYPE STANDARD TABLE OF zdh_wf_vardef WITH EMPTY KEY.
    LOOP AT is_graph-vars INTO DATA(ls_var).
      APPEND VALUE #( flow_id = iv_flow
                      ver     = iv_ver
                      name    = ls_var-name
                      vtype   = ls_var-vtype
                      init    = ls_var-init
                      descr   = ls_var-descr ) TO lt_vars.
    ENDLOOP.
    IF lt_vars IS NOT INITIAL.
      INSERT zdh_wf_vardef FROM TABLE @lt_vars.
    ENDIF.
  ENDMETHOD.

  METHOD set_name.
    DATA(ls_text) = VALUE zdh_wft( flow_id = iv_flow
                                   lang    = zcl_dh_language=>get_user_language( iv_uname = iv_user )
                                   name    = iv_name ).
    MODIFY zdh_wft FROM @ls_text.
    " Başka dildeki kullanıcıya kimlik yerine ad görünsün: İngilizce ad yoksa aynısı yazılır.
    IF ls_text-lang <> 'en'.
      SELECT SINGLE @abap_true FROM zdh_wft WHERE flow_id = @iv_flow AND lang = 'en' INTO @DATA(lv_en).
      IF lv_en = abap_false.
        ls_text-lang = 'en'.
        INSERT zdh_wft FROM @ls_text.
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD must_exist.
    rs = latest( iv_flow ).
    IF rs IS INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '096' iv_v1 = iv_flow ).
    ENDIF.
  ENDMETHOD.

  METHOD now.
    GET TIME STAMP FIELD rv.
  ENDMETHOD.
ENDCLASS.
