"! <p class="shorttext synchronized">DocHub storage factory</p>
"! Depo kaydındaki saklama türüne göre uygulamayı verir. Testler set_test_double
"! ile kendi saklamasını koyar.
CLASS zcl_dh_storage_factory DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CLASS-METHODS get
      IMPORTING iv_repo_id TYPE zdh_repo_id
      RETURNING VALUE(ro)  TYPE REF TO zif_dh_storage
      RAISING   zcx_dh.
    "! Yalnız birim testleri için.
    CLASS-METHODS set_test_double
      IMPORTING iv_repo_id TYPE zdh_repo_id
                io_storage TYPE REF TO zif_dh_storage.
    "! Yalnız birim testleri için.
    CLASS-METHODS clear_test_doubles.
  PRIVATE SECTION.
    TYPES: BEGIN OF ty_double,
             repo_id TYPE zdh_repo_id,
             storage TYPE REF TO zif_dh_storage,
           END OF ty_double.
    CLASS-DATA gt_doubles TYPE HASHED TABLE OF ty_double WITH UNIQUE KEY repo_id.
ENDCLASS.


CLASS zcl_dh_storage_factory IMPLEMENTATION.

  METHOD get.
    READ TABLE gt_doubles WITH TABLE KEY repo_id = iv_repo_id INTO DATA(ls_double).
    IF sy-subrc = 0.
      ro = ls_double-storage.
      RETURN.
    ENDIF.

    DATA(lo_config) = zcl_dh_config=>get_instance( ).
    DATA(ls_repo) = lo_config->get_repo( iv_repo_id = iv_repo_id iv_inactive_ok = abap_true ).
    CASE ls_repo-storage_kind.
      WHEN 'DB'.
        IF lo_config->is_production( ) = abap_true.
          RAISE EXCEPTION zcx_dh=>create( iv_msgno = '022' ).
        ENDIF.
        ro = NEW zcl_dh_storage_db( ).
      WHEN OTHERS.
        ro = NEW zcl_dh_storage_cs( iv_repo_id ).
    ENDCASE.
  ENDMETHOD.

  METHOD set_test_double.
    DELETE gt_doubles WHERE repo_id = iv_repo_id.
    INSERT VALUE #( repo_id = iv_repo_id storage = io_storage ) INTO TABLE gt_doubles.
  ENDMETHOD.

  METHOD clear_test_doubles.
    CLEAR gt_doubles.
  ENDMETHOD.

ENDCLASS.
