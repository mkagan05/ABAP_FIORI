"! <p class="shorttext synchronized">DocHub flow SAP function and class interface</p>
"! İzin listeleri (ZDH_WF_FUNC, ZDH_WF_ACTION) ve arayüz okuma. Kod üretilmez, yalnız okunur:
"! fonksiyon arayüzü TFDIR/FUPARAREF (okuyucu dikişi, kaynak yüklenmez), yapı/tablo alanları DDIF_FIELDINFO_GET.
"! Kod sınıfı yalnız izin listesinde etkinse ve ZIF_DH_WF_ACTION uyguluyorsa oluşturulur.
CLASS zcl_dh_wf_iface DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    "! kind: I girdi, E çıktı, C değişen, T tablo. fields: yapı ya da tablo satırının alan adları.
    TYPES: BEGIN OF ty_param,
             name     TYPE string,
             kind     TYPE c LENGTH 1,
             typename TYPE string,
             optional TYPE abap_bool,
             fields   TYPE string_table,
           END OF ty_param,
           tt_param TYPE STANDARD TABLE OF ty_param WITH EMPTY KEY.

    "! Fonksiyonun parametreleri; fonksiyon yoksa ZCX_DH 193. İzin listesine bakmaz (çağıran bakar).
    CLASS-METHODS func_params
      IMPORTING iv_func   TYPE csequence
      RETURNING VALUE(rt) TYPE tt_param
      RAISING   zcx_dh.
    "! Fonksiyon sistemde var mı.
    CLASS-METHODS func_exists
      IMPORTING iv_func   TYPE csequence
      RETURNING VALUE(rv) TYPE abap_bool.
    "! ZDH_WF_FUNC'ta etkin ve sistemde var.
    CLASS-METHODS is_allowed_func
      IMPORTING iv_func   TYPE csequence
      RETURNING VALUE(rv) TYPE abap_bool.
    "! Sınıf var, örneklenebilir ve ZIF_DH_WF_ACTION uyguluyor (izin listesine bakmaz).
    CLASS-METHODS implements_action
      IMPORTING iv_class  TYPE csequence
      RETURNING VALUE(rv) TYPE abap_bool.
    "! ZDH_WF_ACTION'da etkin ve ZIF_DH_WF_ACTION uyguluyor.
    CLASS-METHODS is_allowed_class
      IMPORTING iv_class  TYPE csequence
      RETURNING VALUE(rv) TYPE abap_bool.
    "! İzinli sınıfı oluşturur ve params( ) döndürür; izin yoksa ya da oluşturulamazsa ZCX_DH 185.
    CLASS-METHODS class_params
      IMPORTING iv_class  TYPE csequence
      RETURNING VALUE(rt) TYPE zif_dh_wf_action=>tt_param
      RAISING   zcx_dh.
    "! Test dikişi: okuyucu verilmezse varsayılana (SAP) döner.
    CLASS-METHODS set_test_reader
      IMPORTING io_reader TYPE REF TO zif_dh_wf_func_reader OPTIONAL.
  PRIVATE SECTION.
    CLASS-DATA go_reader TYPE REF TO zif_dh_wf_func_reader.

    CLASS-METHODS reader
      RETURNING VALUE(ro) TYPE REF TO zif_dh_wf_func_reader.
    CLASS-METHODS fname
      IMPORTING iv_func   TYPE csequence
      RETURNING VALUE(rv) TYPE rs38l_fnam.
    CLASS-METHODS cname
      IMPORTING iv_class  TYPE csequence
      RETURNING VALUE(rv) TYPE seoclsname.
    "! Yapı ya da tablo tipinin (satır yapısının) DDIC alanları; tek alan ya da bilinmeyen tipte boş.
    CLASS-METHODS struct_fields
      IMPORTING iv_type   TYPE string
      RETURNING VALUE(rt) TYPE string_table.
ENDCLASS.

CLASS zcl_dh_wf_iface IMPLEMENTATION.
  METHOD set_test_reader.
    go_reader = io_reader.
  ENDMETHOD.

  METHOD reader.
    IF go_reader IS NOT BOUND.
      go_reader = NEW lcl_sap_reader( ).
    ENDIF.
    ro = go_reader.
  ENDMETHOD.

  METHOD fname.
    rv = to_upper( condense( iv_func ) ).
  ENDMETHOD.

  METHOD cname.
    rv = to_upper( condense( iv_class ) ).
  ENDMETHOD.

  METHOD func_exists.
    DATA(lv_func) = fname( iv_func ).
    IF lv_func IS INITIAL.
      RETURN.
    ENDIF.
    rv = reader( )->exists( lv_func ).
  ENDMETHOD.

  METHOD func_params.
    DATA(lv_func) = fname( iv_func ).
    IF lv_func IS INITIAL OR reader( )->exists( lv_func ) = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '193' iv_v1 = lv_func ).
    ENDIF.
    LOOP AT reader( )->read( lv_func ) INTO DATA(ls_raw).
      APPEND VALUE #( name     = ls_raw-name
                      kind     = ls_raw-kind
                      typename = ls_raw-typename
                      optional = ls_raw-optional
                      fields   = struct_fields( ls_raw-typename ) ) TO rt.
    ENDLOOP.
  ENDMETHOD.

  METHOD is_allowed_func.
    DATA(lv_func) = fname( iv_func ).
    IF lv_func IS INITIAL.
      RETURN.
    ENDIF.
    SELECT SINGLE active FROM zdh_wf_func WHERE funcname = @lv_func INTO @DATA(lv_active).
    IF sy-subrc = 0 AND lv_active = abap_true.
      rv = reader( )->exists( lv_func ).
    ENDIF.
  ENDMETHOD.

  METHOD implements_action.
    DATA lo_type TYPE REF TO cl_abap_typedescr.
    DATA(lv_class) = cname( iv_class ).
    IF lv_class IS INITIAL.
      RETURN.
    ENDIF.
    cl_abap_typedescr=>describe_by_name( EXPORTING  p_name         = lv_class
                                         RECEIVING  p_descr_ref    = lo_type
                                         EXCEPTIONS type_not_found = 1
                                                    OTHERS         = 2 ).
    IF sy-subrc <> 0 OR lo_type->kind <> cl_abap_typedescr=>kind_class.
      RETURN.
    ENDIF.
    IF CAST cl_abap_classdescr( lo_type )->is_instantiatable( ) = abap_false.
      RETURN.
    ENDIF.
    DATA(lo_intf) = CAST cl_abap_intfdescr( cl_abap_typedescr=>describe_by_name( 'ZIF_DH_WF_ACTION' ) ).
    rv = lo_intf->applies_to_class( lv_class ).
  ENDMETHOD.

  METHOD is_allowed_class.
    DATA(lv_class) = cname( iv_class ).
    IF lv_class IS INITIAL.
      RETURN.
    ENDIF.
    SELECT SINGLE active FROM zdh_wf_action WHERE classname = @lv_class INTO @DATA(lv_active).
    IF sy-subrc = 0 AND lv_active = abap_true.
      rv = implements_action( lv_class ).
    ENDIF.
  ENDMETHOD.

  METHOD class_params.
    DATA lo_obj TYPE REF TO object.
    DATA(lv_class) = cname( iv_class ).
    IF is_allowed_class( lv_class ) = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '185' iv_v1 = lv_class ).
    ENDIF.
    TRY.
        CREATE OBJECT lo_obj TYPE (lv_class).
        rt = CAST zif_dh_wf_action( lo_obj )->params( ).
      CATCH cx_sy_create_object_error cx_sy_dyn_call_error cx_root.
        " Zorunlu parametreli ya da istisna atan kurucu da 185'tir.
        RAISE EXCEPTION zcx_dh=>create( iv_msgno = '185' iv_v1 = lv_class ).
    ENDTRY.
  ENDMETHOD.

  METHOD struct_fields.
    DATA lo_type TYPE REF TO cl_abap_typedescr.
    DATA lt_dfies TYPE STANDARD TABLE OF dfies WITH EMPTY KEY.
    " BAPIACHE09-COMP_CODE gibi tek alan başvurusu yapı değildir.
    IF iv_type IS INITIAL OR iv_type CA '-'.
      RETURN.
    ENDIF.
    cl_abap_typedescr=>describe_by_name( EXPORTING  p_name         = iv_type
                                         RECEIVING  p_descr_ref    = lo_type
                                         EXCEPTIONS type_not_found = 1
                                                    OTHERS         = 2 ).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    IF lo_type->kind = cl_abap_typedescr=>kind_table.
      lo_type = CAST cl_abap_tabledescr( lo_type )->get_table_line_type( ).
    ENDIF.
    IF lo_type->kind <> cl_abap_typedescr=>kind_struct OR lo_type->is_ddic_type( ) = abap_false.
      RETURN.
    ENDIF.
    DATA(lv_tab) = CONV ddobjname( lo_type->get_relative_name( ) ).
    CALL FUNCTION 'DDIF_FIELDINFO_GET'
      EXPORTING
        tabname        = lv_tab
      TABLES
        dfies_tab      = lt_dfies
      EXCEPTIONS
        not_found      = 1
        internal_error = 2
        OTHERS         = 3.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    rt = VALUE #( FOR d IN lt_dfies ( CONV string( d-fieldname ) ) ).
  ENDMETHOD.
ENDCLASS.
