"! Damgalama durdu: neden ZCL_DH_PDF_STAMP=>GC_REASON değerlerinden biridir.
CLASS lcx_pdf DEFINITION INHERITING FROM cx_static_check FINAL.
  PUBLIC SECTION.
    DATA reason TYPE char12 READ-ONLY.
    METHODS constructor
      IMPORTING iv_reason TYPE char12.
ENDCLASS.
