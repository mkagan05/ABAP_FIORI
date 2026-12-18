"! <p class="shorttext synchronized">DocHub exception</p>
"! Tüm DocHub hataları ZDH mesaj sınıfından gelir. RAP'te doğrudan reported'a
"! konabilir (IF_ABAP_BEHV_MESSAGE).
CLASS zcx_dh DEFINITION
  PUBLIC
  INHERITING FROM cx_static_check
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_t100_dyn_msg.
    INTERFACES if_abap_behv_message.

    CONSTANTS gc_msgid TYPE symsgid VALUE 'ZDH'.

    "! Mesaj numarası ve değişkenlerle yeni bir istisna oluşturur.
    CLASS-METHODS create
      IMPORTING iv_msgno     TYPE symsgno
                iv_v1        TYPE simple OPTIONAL
                iv_v2        TYPE simple OPTIONAL
                iv_v3        TYPE simple OPTIONAL
                iv_v4        TYPE simple OPTIONAL
                iv_severity  TYPE if_abap_behv_message=>t_severity DEFAULT if_abap_behv_message=>severity-error
      RETURNING VALUE(ro_ex) TYPE REF TO zcx_dh.

    METHODS constructor
      IMPORTING textid    LIKE if_t100_message=>t100key OPTIONAL
                !previous LIKE previous OPTIONAL
                msgv1     TYPE symsgv OPTIONAL
                msgv2     TYPE symsgv OPTIONAL
                msgv3     TYPE symsgv OPTIONAL
                msgv4     TYPE symsgv OPTIONAL
                severity  TYPE if_abap_behv_message=>t_severity DEFAULT if_abap_behv_message=>severity-error.

ENDCLASS.


CLASS zcx_dh IMPLEMENTATION.

  METHOD constructor ##ADT_SUPPRESS_GENERATION.
    super->constructor( previous = previous ).
    if_t100_dyn_msg~msgv1 = msgv1.
    if_t100_dyn_msg~msgv2 = msgv2.
    if_t100_dyn_msg~msgv3 = msgv3.
    if_t100_dyn_msg~msgv4 = msgv4.
    if_abap_behv_message~m_severity = severity.
    CLEAR me->textid.
    IF textid IS INITIAL.
      if_t100_message~t100key = if_t100_message=>default_textid.
    ELSE.
      if_t100_message~t100key = textid.
    ENDIF.
  ENDMETHOD.

  METHOD create.
    " Sayı değişkenleri 50 karakterlik alana sağa yaslı çevrilir; baştaki boşluklar iletiye girmesin.
    ro_ex = NEW zcx_dh(
      textid   = VALUE #( msgid = gc_msgid
                          msgno = iv_msgno
                          attr1 = 'IF_T100_DYN_MSG~MSGV1'
                          attr2 = 'IF_T100_DYN_MSG~MSGV2'
                          attr3 = 'IF_T100_DYN_MSG~MSGV3'
                          attr4 = 'IF_T100_DYN_MSG~MSGV4' )
      msgv1    = condense( CONV symsgv( iv_v1 ) )
      msgv2    = condense( CONV symsgv( iv_v2 ) )
      msgv3    = condense( CONV symsgv( iv_v3 ) )
      msgv4    = condense( CONV symsgv( iv_v4 ) )
      severity = iv_severity ).
  ENDMETHOD.

ENDCLASS.
