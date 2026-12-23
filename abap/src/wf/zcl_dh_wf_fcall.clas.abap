"! <p class="shorttext synchronized">DocHub flow dynamic SAP function call</p>
"! SAP adımının fonksiyonunu parametre eşlemeyle çağırır (CALL FUNCTION ... PARAMETER-TABLE).
"! Yalnız izin listesindeki (ZDH_WF_FUNC) fonksiyon çağrılır; değilse 184 ve çağrı yok. Kod üretilmez.
"! Parametre verisi CREATE DATA TYPE (typename) ile oluşur; tipsiz parametre STRING olur.
"! Girdi (in): basit parametre, yapı alanı (field) ya da tablonun row. satırının (1 tabanlı) alanı;
"! eksik satırlar boş eklenir. Tabloda row verilmezse 1. satırdır. Mantıksal değer 'X' / boş yazılır.
"! Çıktı (out): aynı adresleme ya da count = true ile tablonun satır sayısı (N).
"! RETURN (BAPIRET2/BAPIRET1/BAPIRETURN yapısı ya da tablosu) TYPE ve MESSAGE adıyla okunur:
"! ilk E/A satırı başarısızlıktır (ileti onun MESSAGE'ı); returnVar'a ilk E/A/W iletisinin metni yazılır
"! (RETURN_TEXT; yoksa boş).
"! Başarısızlıkta çıktı eşlemesi yapılmaz. İstisnada ileti yalnız istisna adıdır.
"! İletiler parametre değeri içermez: yalnız 184/193, 189 (parametre/değişken adıyla), RETURN MESSAGE, istisna adı.
"! COMMIT yok; karar ZCL_DH_WF_RUNNER'dadır.
"! iv_collect (yalnız deneme, ZCL_DH_WF_TRY_Q): sonuç çıktı parametre değerlerini ve RETURN iletilerini taşır;
"! koşucu bunları istemez, hiçbir yere yazılmaz.
CLASS zcl_dh_wf_fcall DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_msg,
             type    TYPE c LENGTH 1,
             message TYPE string,
           END OF ty_msg,
           tt_msg TYPE STANDARD TABLE OF ty_msg WITH EMPTY KEY.
    " Çıktı parametresi değeri: ad PARAM, PARAM-ALAN, PARAM[satır]-ALAN; tablonun satır sayısı PARAM[#].
    TYPES: BEGIN OF ty_output,
             name  TYPE string,
             value TYPE string,
           END OF ty_output,
           tt_output TYPE STANDARD TABLE OF ty_output WITH EMPTY KEY.
    " return_text: RETURN'ün ilk E/A/W iletisi (returnVar'a yazılan metin; koşucu hata yolunda
    " geri almadan sonra yeniden yazar). Parametre değeri değil, yalnız RETURN MESSAGE.
    " outputs/messages yalnız iv_collect ile dolar (deneme).
    TYPES: BEGIN OF ty_result,
             ok          TYPE abap_bool,
             message     TYPE string,
             return_text TYPE string,
             outputs     TYPE tt_output,
             messages    TYPE tt_msg,
           END OF ty_result.
    "! Toplanan çıktı satırı ve değer uzunluğu sınırı; tablo parametresinden en çok gc_max_rows satır.
    CONSTANTS gc_max_outputs TYPE i VALUE 200.
    CONSTANTS gc_max_value TYPE i VALUE 255.
    CONSTANTS gc_max_rows TYPE i VALUE 5.

    "! PARAMETER-TABLE KIND değerleri (ABAP tip grubu abap_func_*), ÇAĞIRAN tarafından bakılır:
    "! fonksiyonun IMPORTING'i çağıran için EXPORTING (10), EXPORTING'i IMPORTING (20),
    "! TABLES 30, CHANGING 40.
    CONSTANTS gc_exporting TYPE i VALUE 10.
    CONSTANTS gc_importing TYPE i VALUE 20.
    CONSTANTS gc_tables TYPE i VALUE 30.
    CONSTANTS gc_changing TYPE i VALUE 40.

    CLASS-METHODS call
      IMPORTING is_set     TYPE zcl_dh_wf_engine=>ty_sys_settings
                io_vars    TYPE REF TO zcl_dh_wf_vars
                io_env     TYPE REF TO zif_dh_wf_expr_env
                iv_collect TYPE abap_bool DEFAULT abap_false
      RETURNING VALUE(rs)  TYPE ty_result.
    "! Fonksiyonun döndürdüğü parametreler (IMPORTING tarafı: EXPORTING, CHANGING, TABLES; RETURN hariç):
    "! temel değer, yapının temel alanları, tablonun satır sayısı ve ilk gc_max_rows satırının temel alanları.
    "! Başvuru, iç içe yapı ve tablo alanları gösterilmez.
    CLASS-METHODS outputs
      IMPORTING it_ptab   TYPE abap_func_parmbind_tab
      RETURNING VALUE(rt) TYPE tt_output.
    "! Test dikişi: çağırıcı verilmezse varsayılana (CALL FUNCTION) döner.
    CLASS-METHODS set_test_caller
      IMPORTING io_caller TYPE REF TO zif_dh_wf_fcaller OPTIONAL.

  PRIVATE SECTION.
    TYPES ty_val TYPE zif_dh_wf_expr_env=>ty_val.

    CLASS-DATA go_caller TYPE REF TO zif_dh_wf_fcaller.

    CLASS-METHODS caller
      RETURNING VALUE(ro) TYPE REF TO zif_dh_wf_fcaller.
    "! Parametre verisi; tip oluşturulamazsa 189.
    CLASS-METHODS new_data
      IMPORTING is_param  TYPE zcl_dh_wf_iface=>ty_param
      RETURNING VALUE(rr) TYPE REF TO data
      RAISING   zcx_dh.
    "! Eşlemenin gösterdiği alan (ir_data içinde). iv_grow: tabloya eksik satırları ekle.
    "! Bulunamazsa (alan yok ya da satır yok) boş başvuru.
    CLASS-METHODS locate
      IMPORTING ir_data   TYPE REF TO data
                is_map    TYPE zcl_dh_wf_engine=>ty_sys_map
                iv_grow   TYPE abap_bool
      RETURNING VALUE(rr) TYPE REF TO data.
    "! Değeri temel alana yazar; dönüşmezse ya da alan temel değilse 189 (&1 iv_path).
    CLASS-METHODS put
      IMPORTING is_val    TYPE ty_val
                ir_target TYPE REF TO data
                iv_path   TYPE string
      RAISING   zcx_dh.
    "! Temel alanın değeri: sayısal tipler N, tarih D, diğerleri S.
    CLASS-METHODS get
      IMPORTING ir_source TYPE REF TO data
                iv_path   TYPE string
      RETURNING VALUE(rs) TYPE ty_val
      RAISING   zcx_dh.
    "! RETURN satırları (TYPE, MESSAGE); boş yapı satır vermez.
    CLASS-METHODS return_msgs
      IMPORTING ir_return TYPE REF TO data
      RETURNING VALUE(rt) TYPE tt_msg.
    CLASS-METHODS msg_line
      IMPORTING is_line   TYPE any
      RETURNING VALUE(rs) TYPE ty_msg.
    "! Değişkene yazar; 192 değeri içerdiğinden yalnız adla 189'a çevrilir.
    CLASS-METHODS set_var
      IMPORTING io_vars TYPE REF TO zcl_dh_wf_vars
                iv_var  TYPE string
                is_val  TYPE ty_val
                iv_path TYPE string
      RAISING   zcx_dh.
    CLASS-METHODS path
      IMPORTING is_map    TYPE zcl_dh_wf_engine=>ty_sys_map
      RETURNING VALUE(rv) TYPE string.
    CLASS-METHODS failed
      IMPORTING iv_what   TYPE csequence
      RETURNING VALUE(rx) TYPE REF TO zcx_dh.
    "! Yapı ya da temel veri: temel alanlar ct_out'a (iv_name öneki); sınır dolunca durur.
    CLASS-METHODS add_output
      IMPORTING iv_name TYPE string
                is_data TYPE any
      CHANGING  ct_out  TYPE tt_output.
ENDCLASS.

CLASS zcl_dh_wf_fcall IMPLEMENTATION.
  METHOD set_test_caller.
    go_caller = io_caller.
  ENDMETHOD.

  METHOD caller.
    IF go_caller IS NOT BOUND.
      go_caller = NEW lcl_sap_caller( ).
    ENDIF.
    ro = go_caller.
  ENDMETHOD.

  METHOD call.
    DATA lt_ptab TYPE abap_func_parmbind_tab.
    DATA lt_params TYPE zcl_dh_wf_iface=>tt_param.
    DATA lv_exc TYPE string.
    DATA ls_val TYPE ty_val.
    DATA lr_target TYPE REF TO data.
    DATA lv_kind TYPE c LENGTH 1.
    FIELD-SYMBOLS <lt_count> TYPE ANY TABLE.
    FIELD-SYMBOLS <lv_param> TYPE any.

    DATA(lv_func) = CONV rs38l_fnam( to_upper( condense( is_set-func ) ) ).
    IF zcl_dh_wf_iface=>is_allowed_func( lv_func ) = abap_false.
      rs-message = zcx_dh=>create( iv_msgno = '184' iv_v1 = lv_func )->get_text( ).
      RETURN.
    ENDIF.

    TRY.
        lt_params = zcl_dh_wf_iface=>func_params( lv_func ).

        " Eşlenen, zorunlu ve RETURN parametreleri geçirilir; diğerleri verilmez (IS SUPPLIED korunur).
        DATA(lt_in) = is_set-in.
        DATA(lt_out) = is_set-out.
        LOOP AT lt_in ASSIGNING FIELD-SYMBOL(<ls_in>).
          <ls_in>-param = to_upper( condense( <ls_in>-param ) ).
          <ls_in>-field = to_upper( condense( <ls_in>-field ) ).
          lv_kind = VALUE #( lt_params[ name = <ls_in>-param ]-kind OPTIONAL ).
          " Girdi yalnız fonksiyonun IMPORTING, CHANGING ya da TABLES parametresine yazılır.
          IF lv_kind IS INITIAL OR lv_kind = 'E'.
            RAISE EXCEPTION failed( |{ path( <ls_in> ) } (girdi parametresi yok)| ).
          ENDIF.
        ENDLOOP.
        LOOP AT lt_out ASSIGNING FIELD-SYMBOL(<ls_out>).
          <ls_out>-param = to_upper( condense( <ls_out>-param ) ).
          <ls_out>-field = to_upper( condense( <ls_out>-field ) ).
          lv_kind = VALUE #( lt_params[ name = <ls_out>-param ]-kind OPTIONAL ).
          IF lv_kind IS INITIAL OR lv_kind = 'I'.
            RAISE EXCEPTION failed( path( <ls_out> ) ).
          ENDIF.
        ENDLOOP.

        LOOP AT lt_params INTO DATA(ls_param).
          IF ls_param-optional = abap_true AND ls_param-name <> `RETURN`
             AND NOT line_exists( lt_in[ param = ls_param-name ] )
             AND NOT line_exists( lt_out[ param = ls_param-name ] ).
            CONTINUE.
          ENDIF.
          INSERT VALUE #( name  = ls_param-name
                          kind  = SWITCH #( ls_param-kind
                                            WHEN 'I' THEN gc_exporting
                                            WHEN 'E' THEN gc_importing
                                            WHEN 'C' THEN gc_changing
                                            ELSE gc_tables )
                          value = new_data( ls_param ) ) INTO TABLE lt_ptab.
        ENDLOOP.

        " Girdi eşlemesi.
        LOOP AT lt_in INTO DATA(ls_in).
          TRY.
              ls_val = zcl_dh_wf_expr=>eval( iv_expr = ls_in-expr io_env = io_env ).
            CATCH zcx_dh.
              " İfade hatası değer içerebilir; yalnız parametre adı.
              RAISE EXCEPTION failed( |{ path( ls_in ) } (ifade)| ).
          ENDTRY.
          lr_target = locate( ir_data = lt_ptab[ name = ls_in-param ]-value is_map = ls_in iv_grow = abap_true ).
          put( is_val = ls_val ir_target = lr_target iv_path = path( ls_in ) ).
        ENDLOOP.
      CATCH zcx_dh INTO DATA(lx_prep).
        rs-message = lx_prep->get_text( ).
        RETURN.
    ENDTRY.

    TRY.
        caller( )->call( EXPORTING iv_func = lv_func
                         IMPORTING ev_exc  = lv_exc
                         CHANGING  ct_ptab = lt_ptab ).
      CATCH cx_root INTO DATA(lx_call).
        " cx_sy_dyn_call_error ve fonksiyonun sınıf istisnaları: metin değer içerebilir, yalnız sınıf adı.
        rs-message = cl_abap_typedescr=>describe_by_object_ref( lx_call )->get_relative_name( ).
        RETURN.
    ENDTRY.
    IF lv_exc IS NOT INITIAL.
      rs-message = lv_exc.
      RETURN.
    ENDIF.
    IF iv_collect = abap_true.
      rs-outputs = outputs( lt_ptab ).
    ENDIF.

    TRY.
        " RETURN.
        READ TABLE lt_ptab INTO DATA(ls_ret) WITH KEY name = 'RETURN'.
        IF sy-subrc = 0.
          DATA(lt_msg) = return_msgs( ls_ret-value ).
          IF iv_collect = abap_true.
            rs-messages = lt_msg.
          ENDIF.
          " Önce E/A aranır: BAPI hatası returnVar yazım hatasıyla örtülmez.
          DATA(lv_bapi_err) = abap_false.
          LOOP AT lt_msg INTO DATA(ls_msg) WHERE type = 'E' OR type = 'A'.
            lv_bapi_err = abap_true.
            rs-message = COND #( WHEN ls_msg-message IS NOT INITIAL THEN ls_msg-message
                                 ELSE failed( lv_func )->get_text( ) ).
            EXIT.
          ENDLOOP.
          " returnVar: ilk hata/uyarı (E/A/W) metni; yoksa boş.
          LOOP AT lt_msg INTO ls_msg WHERE type = 'E' OR type = 'A' OR type = 'W'.
            rs-return_text = ls_msg-message.
            EXIT.
          ENDLOOP.
          IF is_set-return_var IS NOT INITIAL.
            TRY.
                set_var( io_vars = io_vars
                         iv_var  = is_set-return_var
                         is_val  = VALUE #( kind = 'S' s = rs-return_text )
                         iv_path = `RETURN` ).
              CATCH zcx_dh INTO DATA(lx_ret).
                IF lv_bapi_err = abap_false.
                  RAISE EXCEPTION lx_ret.
                ENDIF.
            ENDTRY.
          ENDIF.
          IF lv_bapi_err = abap_true.
            RETURN.
          ENDIF.
        ENDIF.

        " Çıktı eşlemesi.
        LOOP AT lt_out INTO DATA(ls_out).
          DATA(lr_param) = lt_ptab[ name = ls_out-param ]-value.
          IF ls_out-count = abap_true.
            ASSIGN lr_param->* TO <lv_param>.
            IF cl_abap_typedescr=>describe_by_data( <lv_param> )->kind <> cl_abap_typedescr=>kind_table.
              RAISE EXCEPTION failed( path( ls_out ) ).
            ENDIF.
            ASSIGN <lv_param> TO <lt_count>.
            ls_val = VALUE #( kind = 'N' n = lines( <lt_count> ) ).
          ELSE.
            lr_target = locate( ir_data = lr_param is_map = ls_out iv_grow = abap_false ).
            ASSIGN lr_param->* TO <lv_param>.
            IF lr_target IS BOUND.
              ls_val = get( ir_source = lr_target iv_path = path( ls_out ) ).
            ELSEIF cl_abap_typedescr=>describe_by_data( <lv_param> )->kind = cl_abap_typedescr=>kind_table.
              " Tabloda olmayan satır NULL'dur; var olan satırda bulunmayan alan hatadır.
              ASSIGN <lv_param> TO <lt_count>.
              IF lines( <lt_count> ) >= nmax( val1 = ls_out-row val2 = 1 ).
                RAISE EXCEPTION failed( path( ls_out ) ).
              ENDIF.
              ls_val = VALUE #( kind = 'S' ).
            ELSE.
              RAISE EXCEPTION failed( path( ls_out ) ).
            ENDIF.
          ENDIF.
          set_var( io_vars = io_vars iv_var = ls_out-var is_val = ls_val iv_path = path( ls_out ) ).
        ENDLOOP.
      CATCH zcx_dh INTO DATA(lx_post).
        rs-message = lx_post->get_text( ).
        RETURN.
    ENDTRY.
    rs-ok = abap_true.
  ENDMETHOD.

  METHOD new_data.
    DATA lo_type TYPE REF TO cl_abap_typedescr.
    DATA(lv_type) = to_upper( condense( is_param-typename ) ).
    " LIKE SY-DATUM gibi başvurular: SY çalışma anında tip adı değildir, DDIC yapısı SYST'tir.
    IF lv_type CP 'SY-*'.
      lv_type = |SYST-{ substring( val = lv_type off = 3 ) }|.
    ENDIF.
    TRY.
        IF is_param-kind = 'T'.
          IF lv_type IS INITIAL.
            RAISE EXCEPTION failed( |{ is_param-name } (tip: { lv_type })| ).
          ENDIF.
          cl_abap_typedescr=>describe_by_name( EXPORTING  p_name         = lv_type
                                               RECEIVING  p_descr_ref    = lo_type
                                               EXCEPTIONS type_not_found = 1
                                                          OTHERS         = 2 ).
          IF sy-subrc <> 0.
            RAISE EXCEPTION failed( |{ is_param-name } (tip: { lv_type })| ).
          ENDIF.
          " TABLES parametresi satır tipiyle (DBSTRUCT) ya da tablo tipiyle tanımlanır.
          IF lo_type->kind = cl_abap_typedescr=>kind_table.
            CREATE DATA rr TYPE (lv_type).
          ELSE.
            CREATE DATA rr TYPE STANDARD TABLE OF (lv_type) WITH DEFAULT KEY.
          ENDIF.
        ELSEIF lv_type IS INITIAL.
          " Tipsiz (genel) parametre.
          CREATE DATA rr TYPE string.
        ELSE.
          CREATE DATA rr TYPE (lv_type).
        ENDIF.
      CATCH cx_sy_create_data_error.
        RAISE EXCEPTION failed( |{ is_param-name } (tip: { lv_type })| ).
    ENDTRY.
  ENDMETHOD.

  METHOD locate.
    FIELD-SYMBOLS <lv_data> TYPE any.
    FIELD-SYMBOLS <lt_tab> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <lv_node> TYPE any.
    FIELD-SYMBOLS <lv_comp> TYPE any.
    ASSIGN ir_data->* TO <lv_data>.
    IF <lv_data> IS NOT ASSIGNED.
      RETURN.
    ENDIF.
    ASSIGN <lv_data> TO <lv_node>.
    DATA(lo_type) = cl_abap_typedescr=>describe_by_data( <lv_data> ).
    IF lo_type->kind = cl_abap_typedescr=>kind_table.
      IF CAST cl_abap_tabledescr( lo_type )->table_kind <> cl_abap_tabledescr=>tablekind_std.
        RETURN.
      ENDIF.
      ASSIGN <lv_data> TO <lt_tab>.
      DATA(lv_row) = COND i( WHEN is_map-row > 0 THEN is_map-row ELSE 1 ).
      IF iv_grow = abap_true.
        WHILE lines( <lt_tab> ) < lv_row.
          APPEND INITIAL LINE TO <lt_tab>.
        ENDWHILE.
      ENDIF.
      READ TABLE <lt_tab> INDEX lv_row ASSIGNING <lv_node>.
      IF sy-subrc <> 0.
        RETURN.
      ENDIF.
    ELSEIF is_map-row > 0.
      " Satır yalnız tabloda anlamlı.
      RETURN.
    ENDIF.
    IF is_map-field IS NOT INITIAL.
      ASSIGN COMPONENT is_map-field OF STRUCTURE <lv_node> TO <lv_comp>.
      IF sy-subrc <> 0.
        RETURN.
      ENDIF.
      GET REFERENCE OF <lv_comp> INTO rr.
    ELSE.
      GET REFERENCE OF <lv_node> INTO rr.
    ENDIF.
  ENDMETHOD.

  METHOD put.
    IF ir_target IS NOT BOUND.
      RAISE EXCEPTION failed( iv_path ).
    ENDIF.
    ASSIGN ir_target->* TO FIELD-SYMBOL(<lv_target>).
    IF cl_abap_typedescr=>describe_by_data( <lv_target> )->kind <> cl_abap_typedescr=>kind_elem.
      RAISE EXCEPTION failed( iv_path ).
    ENDIF.
    DATA(lv_text) = COND string( WHEN is_val-kind = 'B' THEN COND #( WHEN is_val-b = abap_true THEN `X` )
                                 ELSE zcl_dh_wf_expr=>to_text( is_val ) ).
    TRY.
        <lv_target> = lv_text.
      CATCH cx_sy_conversion_error cx_sy_arithmetic_error.
        " Değer iletide yer almaz.
        RAISE EXCEPTION failed( iv_path ).
    ENDTRY.
  ENDMETHOD.

  METHOD get.
    ASSIGN ir_source->* TO FIELD-SYMBOL(<lv_source>).
    DATA(lo_type) = cl_abap_typedescr=>describe_by_data( <lv_source> ).
    IF lo_type->kind <> cl_abap_typedescr=>kind_elem.
      RAISE EXCEPTION failed( iv_path ).
    ENDIF.
    CASE lo_type->type_kind.
      WHEN cl_abap_typedescr=>typekind_int OR cl_abap_typedescr=>typekind_int1
        OR cl_abap_typedescr=>typekind_int2 OR cl_abap_typedescr=>typekind_int8
        OR cl_abap_typedescr=>typekind_packed OR cl_abap_typedescr=>typekind_float
        OR cl_abap_typedescr=>typekind_decfloat16 OR cl_abap_typedescr=>typekind_decfloat34.
        rs = VALUE #( kind = 'N' n = <lv_source> ).
      WHEN cl_abap_typedescr=>typekind_date.
        rs = COND #( WHEN <lv_source> IS INITIAL THEN VALUE #( kind = 'S' )
                     ELSE VALUE #( kind = 'D' s = <lv_source> ) ).
      WHEN OTHERS.
        " NUMC baştaki sıfırlarıyla metindir; CHAR sondaki boşluksuz.
        rs = VALUE #( kind = 'S' s = <lv_source> ).
    ENDCASE.
  ENDMETHOD.

  METHOD return_msgs.
    FIELD-SYMBOLS <lv_return> TYPE any.
    FIELD-SYMBOLS <lt_return> TYPE ANY TABLE.
    DATA ls_msg TYPE ty_msg.
    ASSIGN ir_return->* TO <lv_return>.
    IF <lv_return> IS NOT ASSIGNED.
      RETURN.
    ENDIF.
    DATA(lo_type) = cl_abap_typedescr=>describe_by_data( <lv_return> ).
    IF lo_type->kind = cl_abap_typedescr=>kind_table.
      ASSIGN <lv_return> TO <lt_return>.
      LOOP AT <lt_return> ASSIGNING FIELD-SYMBOL(<ls_line>).
        ls_msg = msg_line( <ls_line> ).
        IF ls_msg IS NOT INITIAL.
          APPEND ls_msg TO rt.
        ENDIF.
      ENDLOOP.
    ELSEIF lo_type->kind = cl_abap_typedescr=>kind_struct.
      ls_msg = msg_line( <lv_return> ).
      IF ls_msg IS NOT INITIAL.
        APPEND ls_msg TO rt.
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD msg_line.
    " BAPIRET2, BAPIRET1 ve BAPIRETURN'de TYPE ve MESSAGE ortaktır.
    ASSIGN COMPONENT 'TYPE' OF STRUCTURE is_line TO FIELD-SYMBOL(<lv_type>).
    IF sy-subrc = 0.
      rs-type = to_upper( CONV string( <lv_type> ) ).
    ENDIF.
    ASSIGN COMPONENT 'MESSAGE' OF STRUCTURE is_line TO FIELD-SYMBOL(<lv_message>).
    IF sy-subrc = 0.
      rs-message = condense( CONV string( <lv_message> ) ).
    ENDIF.
  ENDMETHOD.

  METHOD set_var.
    TRY.
        io_vars->set( iv_name = iv_var is_val = is_val ).
      CATCH zcx_dh.
        RAISE EXCEPTION failed( |{ iv_path } > { to_upper( iv_var ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD path.
    rv = is_map-param.
    IF is_map-row > 0.
      rv = |{ rv }[{ is_map-row }]|.
    ENDIF.
    IF is_map-field IS NOT INITIAL.
      rv = |{ rv }-{ is_map-field }|.
    ENDIF.
  ENDMETHOD.

  METHOD failed.
    rx = zcx_dh=>create( iv_msgno = '189' iv_v1 = CONV string( iv_what ) ).
  ENDMETHOD.

  METHOD outputs.
    FIELD-SYMBOLS <lv_param> TYPE any.
    FIELD-SYMBOLS <lt_tab> TYPE ANY TABLE.
    DATA lv_row TYPE i.
    LOOP AT it_ptab INTO DATA(ls_bind) WHERE kind <> gc_exporting AND name <> 'RETURN'.
      IF ls_bind-value IS NOT BOUND.
        CONTINUE.
      ENDIF.
      ASSIGN ls_bind-value->* TO <lv_param>.
      IF cl_abap_typedescr=>describe_by_data( <lv_param> )->kind = cl_abap_typedescr=>kind_table.
        ASSIGN <lv_param> TO <lt_tab>.
        IF lines( rt ) < gc_max_outputs.
          APPEND VALUE #( name = |{ ls_bind-name }[#]| value = |{ lines( <lt_tab> ) }| ) TO rt.
        ENDIF.
        lv_row = 0.
        LOOP AT <lt_tab> ASSIGNING FIELD-SYMBOL(<ls_line>).
          lv_row = lv_row + 1.
          IF lv_row > gc_max_rows.
            EXIT.
          ENDIF.
          add_output( EXPORTING iv_name = |{ ls_bind-name }[{ lv_row }]| is_data = <ls_line> CHANGING ct_out = rt ).
        ENDLOOP.
      ELSE.
        add_output( EXPORTING iv_name = CONV #( ls_bind-name ) is_data = <lv_param> CHANGING ct_out = rt ).
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD add_output.
    DATA lv_text TYPE string.
    IF lines( ct_out ) >= gc_max_outputs.
      RETURN.
    ENDIF.
    DATA(lo_type) = cl_abap_typedescr=>describe_by_data( is_data ).
    CASE lo_type->kind.
      WHEN cl_abap_typedescr=>kind_elem.
        lv_text = condense( |{ is_data }| ).
        APPEND VALUE #( name  = iv_name
                        value = substring( val = lv_text len = nmin( val1 = strlen( lv_text ) val2 = gc_max_value ) ) )
               TO ct_out.
      WHEN cl_abap_typedescr=>kind_struct.
        DATA(lt_comp) = CAST cl_abap_structdescr( lo_type )->components.
        LOOP AT lt_comp INTO DATA(ls_comp).
          ASSIGN COMPONENT ls_comp-name OF STRUCTURE is_data TO FIELD-SYMBOL(<lv_comp>).
          IF sy-subrc <> 0
             OR cl_abap_typedescr=>describe_by_data( <lv_comp> )->kind <> cl_abap_typedescr=>kind_elem.
            " İç içe yapı/tablo/başvuru gösterilmez.
            CONTINUE.
          ENDIF.
          add_output( EXPORTING iv_name = |{ iv_name }-{ ls_comp-name }| is_data = <lv_comp> CHANGING ct_out = ct_out ).
        ENDLOOP.
    ENDCASE.
  ENDMETHOD.
ENDCLASS.
