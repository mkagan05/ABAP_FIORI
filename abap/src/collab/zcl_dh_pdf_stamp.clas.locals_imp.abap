CLASS lcx_pdf IMPLEMENTATION.
  METHOD constructor ##ADT_SUPPRESS_GENERATION.
    super->constructor( ).
    reason = iv_reason.
  ENDMETHOD.
ENDCLASS.
