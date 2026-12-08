"! <p class="shorttext synchronized">DocHub shared types</p>
INTERFACE zif_dh_types PUBLIC.
  TYPES: BEGIN OF ty_index_value,
           field TYPE zdh_techname,
           value TYPE string,
         END OF ty_index_value,
         tt_index_values TYPE STANDARD TABLE OF ty_index_value WITH KEY field.
ENDINTERFACE.
