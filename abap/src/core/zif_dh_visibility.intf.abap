"! <p class="shorttext synchronized">DocHub document visibility check</p>
"! Uygulama: ZCL_DH_AUTH. Mükerrer kontrolü gibi yerlerde enjekte edilir.
INTERFACE zif_dh_visibility PUBLIC.
  METHODS can_read
    IMPORTING iv_doc_id  TYPE zdh_uuid
    RETURNING VALUE(rv)  TYPE abap_bool.
ENDINTERFACE.
