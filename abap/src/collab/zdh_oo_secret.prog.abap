*&---------------------------------------------------------------------*
*& DocHub — OnlyOffice JWT gizli anahtarının girişi (plan M4 Ruling 3)
*& Anahtar OnlyOffice Document Server'ın local.json'daki "secret" değeriyle aynı
*& olmalıdır. Değer ekranda gizli girilir, SSF zarfıyla (uygulama ZDHOO, sistem PSE'si)
*& şifrelenip ZDH_SECRET'e yazılır; düz metin hiçbir yerde saklanmaz ve günlüğe yazılmaz.
*& Yetki: ZDH_APP ACTVT 02 (yönetim).
*&---------------------------------------------------------------------*
REPORT zdh_oo_secret.

PARAMETERS p_key TYPE zdh_secret-secret_key DEFAULT 'OO_JWT' OBLIGATORY.
PARAMETERS p_value TYPE c LENGTH 128 LOWER CASE OBLIGATORY.

AT SELECTION-SCREEN OUTPUT.
  " Değer yazılırken görünmez (parola alanı gibi).
  LOOP AT SCREEN.
    IF screen-name = 'P_VALUE'.
      screen-invisible = '1'.
      MODIFY SCREEN.
    ENDIF.
  ENDLOOP.

START-OF-SELECTION.
  AUTHORITY-CHECK OBJECT 'ZDH_APP' ID 'ACTVT' FIELD '02'.
  IF sy-subrc <> 0.
    MESSAGE e040(zdh).
  ENDIF.
  IF strlen( condense( p_value ) ) < 32.
    " OnlyOffice HS256 anahtarı en az 32 karakter olmalı.
    MESSAGE e127(zdh).
  ENDIF.
  TRY.
      NEW zcl_dh_secret( )->put( iv_key   = p_key
                                 iv_value = cl_abap_codepage=>convert_to( condense( CONV string( p_value ) ) ) ).
      COMMIT WORK.
      zcl_dh_audit=>log_committed( iv_obj_type = 'CFG' iv_obj_id = VALUE #( ) iv_action = 'SECRET'
                                   iv_detail = |{ p_key }| ).
      CLEAR p_value.
      WRITE / |{ p_key }: saved (SSF enveloped).|.
    CATCH zcx_dh INTO DATA(lx).
      CLEAR p_value.
      MESSAGE lx TYPE 'E'.
  ENDTRY.
