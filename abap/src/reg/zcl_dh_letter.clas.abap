"! <p class="shorttext synchronized">DocHub outgoing letter template rules</p>
"! Plan M8 Task 3 (tasarım §2): şablon dosyası .docx, en çok 2 MB, ad zorunlu.
CLASS zcl_dh_letter DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CONSTANTS gc_max_bytes TYPE i VALUE 2097152.
    "! @raising zcx_dh | 168 ad ya da içerik boş; 002 uzantı .docx değil; 003 2 MB'yi aşıyor
    CLASS-METHODS check_file
      IMPORTING iv_title TYPE csequence
                iv_name  TYPE csequence
                iv_size  TYPE i
      RAISING   zcx_dh.
ENDCLASS.

CLASS zcl_dh_letter IMPLEMENTATION.
  METHOD check_file.
    DATA(lv_title) = condense( CONV string( iv_title ) ).
    IF lv_title IS INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '168' iv_v1 = 'Name' ).
    ENDIF.
    DATA(lv_name) = to_lower( condense( CONV string( iv_name ) ) ).
    IF lv_name IS INITIAL OR iv_size <= 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '168' iv_v1 = 'Content' ).
    ENDIF.
    FIND REGEX `\.docx$` IN lv_name.
    IF sy-subrc <> 0.
      DATA(lv_ext) = COND string( WHEN lv_name CA '.' THEN substring_after( val = lv_name sub = `.` occ = -1 ) ).
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '002' iv_v1 = lv_ext ).
    ENDIF.
    IF iv_size > gc_max_bytes.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '003' iv_v1 = '2' ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
