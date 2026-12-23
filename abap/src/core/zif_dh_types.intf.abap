"! <p class="shorttext synchronized">DocHub shared types</p>
INTERFACE zif_dh_types PUBLIC.
  TYPES: BEGIN OF ty_index_value,
           field TYPE zdh_techname,
           value TYPE string,
         END OF ty_index_value,
         tt_index_values TYPE STANDARD TABLE OF ty_index_value WITH KEY field.
  "! Mükerrer isabeti. kind: H = aynı içerik (SHA-256), K = aynı indeks anahtarı.
  "! visible = abap_false ise doc_id ve title boştur.
  TYPES: BEGIN OF ty_dup_hit,
           kind    TYPE c LENGTH 1,
           visible TYPE abap_bool,
           doc_id  TYPE zdh_uuid,
           title   TYPE string,
         END OF ty_dup_hit,
         tt_dup_hits TYPE STANDARD TABLE OF ty_dup_hit WITH EMPTY KEY.
  "! RAP yetki sonucu (if_abap_behv=>auth-…); ABP_BEHV_AUTH her sürümde yok.
  TYPES ty_behv_auth LIKE if_abap_behv=>auth-allowed.
  "! RAP özellik denetimi sonucu (if_abap_behv=>fc-o-…); ABP_BEHV_OP_CTRL her sürümde yok.
  TYPES ty_behv_fc LIKE if_abap_behv=>fc-o-enabled.
ENDINTERFACE.
