"! Damgalama durdu: neden ZCL_DH_PDF_STAMP=>GC_REASON değerlerinden biridir.
TYPES lty_reason TYPE c LENGTH 12.

CLASS lcx_pdf DEFINITION INHERITING FROM cx_static_check FINAL.
  PUBLIC SECTION.
    DATA reason TYPE lty_reason READ-ONLY.
    METHODS constructor
      IMPORTING iv_reason TYPE lty_reason.
ENDCLASS.
