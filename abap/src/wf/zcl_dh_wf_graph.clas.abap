"! <p class="shorttext synchronized">DocHub flow graph</p>
"! Bir akış sürümünün adımları ve kenarları; tasarımcının JSON biçimine dönüşüm (plan M2 Task 2).
"! JSON: {steps:[{id,kind,name,sub,x,y,assign,role,user,rule,sla,slaAct,decisions,form,settings}],
"!        edges:[{src,tgt,label,ret,err,cond:{field,op,low,high,expr}}],
"!        vars:[{name,type,init,descr}]}; kenar sırası = SEQ.
CLASS zcl_dh_wf_graph DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    TYPES tt_step TYPE STANDARD TABLE OF zdh_wf_step WITH NON-UNIQUE KEY step_id.
    TYPES tt_edge TYPE STANDARD TABLE OF zdh_wf_edge WITH NON-UNIQUE KEY src tgt.
    TYPES: BEGIN OF ty_var,
             name  TYPE zdh_wf_vname,
             vtype TYPE zdh_wf_vtype,
             init  TYPE string,
             descr TYPE string,
           END OF ty_var.
    TYPES tt_var TYPE STANDARD TABLE OF ty_var WITH NON-UNIQUE KEY name.
    TYPES: BEGIN OF ty_graph,
             steps TYPE tt_step,
             edges TYPE tt_edge,
             vars  TYPE tt_var,
           END OF ty_graph.

    "! Akış değişken tanımları (yalnız okunur).
    DATA mt_vars TYPE tt_var READ-ONLY.

    CLASS-METHODS from_json
      IMPORTING iv_json   TYPE string
      RETURNING VALUE(rs) TYPE ty_graph.
    CLASS-METHODS to_json
      IMPORTING is_graph     TYPE ty_graph
      RETURNING VALUE(rv_json) TYPE string.
    CLASS-METHODS create
      IMPORTING is_graph  TYPE ty_graph
      RETURNING VALUE(ro) TYPE REF TO zcl_dh_wf_graph.
    "! Kayıtlı sürümü okur; yoksa boş grafik.
    CLASS-METHODS load
      IMPORTING iv_flow   TYPE zdh_wf_id
                iv_ver    TYPE i
      RETURNING VALUE(ro) TYPE REF TO zcl_dh_wf_graph.
    "! Edm.Guid metni (küçük harf, tireli); boş GUID boş metin.
    CLASS-METHODS guid_text
      IMPORTING iv_guid        TYPE zdh_uuid
      RETURNING VALUE(rv_text) TYPE string.
    METHODS graph RETURNING VALUE(rs) TYPE ty_graph.
    METHODS step
      IMPORTING iv_id     TYPE zdh_wf_step_id
      RETURNING VALUE(rs) TYPE zdh_wf_step.
    METHODS start RETURNING VALUE(rs) TYPE zdh_wf_step.
    "! Adımın çıkan kenarları, SEQ sırasıyla.
    METHODS outgoing
      IMPORTING iv_id     TYPE zdh_wf_step_id
      RETURNING VALUE(rt) TYPE tt_edge.
  PRIVATE SECTION.
    TYPES: BEGIN OF ty_jcond,
             field TYPE string,
             op    TYPE string,
             low   TYPE string,
             high  TYPE string,
             expr  TYPE string,
           END OF ty_jcond.
    TYPES: BEGIN OF ty_jstep,
             id        TYPE string,
             kind      TYPE string,
             name      TYPE string,
             sub       TYPE string,
             x         TYPE i,
             y         TYPE i,
             assign    TYPE string,
             role      TYPE string,
             user      TYPE string,
             rule      TYPE string,
             sla       TYPE i,
             sla_act   TYPE string,
             decisions TYPE string,
             form      TYPE string,
             settings  TYPE string,
           END OF ty_jstep.
    TYPES: BEGIN OF ty_jedge,
             src   TYPE string,
             tgt   TYPE string,
             label TYPE string,
             ret   TYPE abap_bool,
             cond  TYPE ty_jcond,
             err   TYPE abap_bool,
           END OF ty_jedge.
    TYPES: BEGIN OF ty_jvar,
             name  TYPE string,
             type  TYPE string,
             init  TYPE string,
             descr TYPE string,
           END OF ty_jvar.
    TYPES: BEGIN OF ty_json,
             steps TYPE STANDARD TABLE OF ty_jstep WITH EMPTY KEY,
             edges TYPE STANDARD TABLE OF ty_jedge WITH EMPTY KEY,
             vars  TYPE STANDARD TABLE OF ty_jvar WITH EMPTY KEY,
           END OF ty_json.
    DATA ms_graph TYPE ty_graph.
ENDCLASS.

CLASS zcl_dh_wf_graph IMPLEMENTATION.
  METHOD from_json.
    DATA ls_json TYPE ty_json.
    /ui2/cl_json=>deserialize( EXPORTING json        = iv_json
                                         pretty_name = /ui2/cl_json=>pretty_mode-camel_case
                               CHANGING  data        = ls_json ).
    LOOP AT ls_json-steps INTO DATA(ls_s).
      " Kimliksiz ya da yinelenen adım atlanır: tablo anahtarı (akış, sürüm, adım) yineleneni kabul etmez.
      IF ls_s-id IS INITIAL OR line_exists( rs-steps[ step_id = ls_s-id ] ).
        CONTINUE.
      ENDIF.
      APPEND VALUE #( step_id   = ls_s-id
                      kind      = to_lower( ls_s-kind )
                      name      = ls_s-name
                      sub       = ls_s-sub
                      x         = ls_s-x
                      y         = ls_s-y
                      assign_kind = to_lower( ls_s-assign )
                      role_id   = zcl_dh_wf_cond=>norm_guid( ls_s-role )
                      uname     = to_upper( ls_s-user )
                      assign_rule = ls_s-rule
                      sla_h     = ls_s-sla
                      sla_act   = ls_s-sla_act
                      decisions = ls_s-decisions
                      form      = ls_s-form
                      settings  = ls_s-settings ) TO rs-steps.
    ENDLOOP.
    LOOP AT ls_json-edges INTO DATA(ls_e).
      APPEND VALUE #( edge_no   = sy-tabix
                      seq       = sy-tabix
                      src       = ls_e-src
                      tgt       = ls_e-tgt
                      edge_label = ls_e-label
                      is_return = ls_e-ret
                      c_field   = to_upper( ls_e-cond-field )
                      c_op      = to_upper( ls_e-cond-op )
                      c_low     = ls_e-cond-low
                      c_high    = ls_e-cond-high
                      c_expr    = ls_e-cond-expr
                      is_error  = ls_e-err ) TO rs-edges.
    ENDLOOP.
    LOOP AT ls_json-vars INTO DATA(ls_v).
      " Adsız ya da yinelenen değişken atlanır (tablo anahtarı yinelenene izin vermez).
      DATA(lv_name) = CONV zdh_wf_vname( to_upper( condense( ls_v-name ) ) ).
      IF lv_name IS INITIAL OR line_exists( rs-vars[ name = lv_name ] ).
        CONTINUE.
      ENDIF.
      APPEND VALUE #( name  = lv_name
                      vtype = to_upper( ls_v-type )
                      init  = ls_v-init
                      descr = ls_v-descr ) TO rs-vars.
    ENDLOOP.
  ENDMETHOD.

  METHOD to_json.
    DATA ls_json TYPE ty_json.
    LOOP AT is_graph-steps INTO DATA(ls_s).
      APPEND VALUE #( id        = condense( CONV string( ls_s-step_id ) )
                      kind      = condense( CONV string( ls_s-kind ) )
                      name      = condense( CONV string( ls_s-name ) )
                      sub       = condense( CONV string( ls_s-sub ) )
                      x         = ls_s-x
                      y         = ls_s-y
                      assign    = condense( CONV string( ls_s-assign_kind ) )
                      role      = guid_text( ls_s-role_id )
                      user      = condense( CONV string( ls_s-uname ) )
                      rule      = condense( CONV string( ls_s-assign_rule ) )
                      sla       = ls_s-sla_h
                      sla_act   = condense( CONV string( ls_s-sla_act ) )
                      decisions = condense( CONV string( ls_s-decisions ) )
                      form      = condense( CONV string( ls_s-form ) )
                      settings  = ls_s-settings ) TO ls_json-steps.
    ENDLOOP.
    DATA(lt_edges) = is_graph-edges.
    SORT lt_edges BY seq edge_no.
    LOOP AT lt_edges INTO DATA(ls_e).
      APPEND VALUE #( src   = condense( CONV string( ls_e-src ) )
                      tgt   = condense( CONV string( ls_e-tgt ) )
                      label = condense( CONV string( ls_e-edge_label ) )
                      ret   = ls_e-is_return
                      cond  = VALUE #( field = condense( CONV string( ls_e-c_field ) )
                                       op    = condense( CONV string( ls_e-c_op ) )
                                       low   = condense( CONV string( ls_e-c_low ) )
                                       high  = condense( CONV string( ls_e-c_high ) )
                                       expr  = ls_e-c_expr )
                      err   = ls_e-is_error ) TO ls_json-edges.
    ENDLOOP.
    LOOP AT is_graph-vars INTO DATA(ls_v).
      APPEND VALUE #( name  = condense( CONV string( ls_v-name ) )
                      type  = condense( CONV string( ls_v-vtype ) )
                      init  = ls_v-init
                      descr = ls_v-descr ) TO ls_json-vars.
    ENDLOOP.
    rv_json = /ui2/cl_json=>serialize( data        = ls_json
                                       pretty_name = /ui2/cl_json=>pretty_mode-camel_case ).
  ENDMETHOD.

  METHOD guid_text.
    " Edm.Guid biçimi (OData ile aynı): küçük harf, 8-4-4-4-12.
    IF iv_guid IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lv_hex) = to_lower( CONV string( iv_guid ) ).
    rv_text = |{ lv_hex(8) }-{ lv_hex+8(4) }-{ lv_hex+12(4) }-{ lv_hex+16(4) }-{ lv_hex+20(12) }|.
  ENDMETHOD.

  METHOD create.
    ro = NEW #( ).
    ro->ms_graph = is_graph.
    ro->mt_vars = is_graph-vars.
  ENDMETHOD.

  METHOD load.
    ro = NEW #( ).
    SELECT * FROM zdh_wf_step WHERE flow_id = @iv_flow AND ver = @iv_ver
      INTO TABLE @ro->ms_graph-steps.
    SELECT * FROM zdh_wf_edge WHERE flow_id = @iv_flow AND ver = @iv_ver
      ORDER BY seq, edge_no
      INTO TABLE @ro->ms_graph-edges.
    SELECT name, vtype, init, descr FROM zdh_wf_vardef WHERE flow_id = @iv_flow AND ver = @iv_ver
      ORDER BY name
      INTO TABLE @ro->ms_graph-vars.
    ro->mt_vars = ro->ms_graph-vars.
  ENDMETHOD.

  METHOD graph.
    rs = ms_graph.
  ENDMETHOD.

  METHOD step.
    READ TABLE ms_graph-steps WITH KEY step_id = iv_id INTO rs.
  ENDMETHOD.

  METHOD start.
    READ TABLE ms_graph-steps WITH KEY kind = 'start' INTO rs.
  ENDMETHOD.

  METHOD outgoing.
    rt = VALUE #( FOR e IN ms_graph-edges WHERE ( src = iv_id ) ( e ) ).
    SORT rt BY seq edge_no.
  ENDMETHOD.
ENDCLASS.
