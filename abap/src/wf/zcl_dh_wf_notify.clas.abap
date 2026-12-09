"! <p class="shorttext synchronized">DocHub flow notification mails</p>
"! Motor bildirimlerinin e-posta uygulaması (plan M2 Task 7).
CLASS zcl_dh_wf_notify DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    INTERFACES zif_dh_wf_notify.
    CLASS-METHODS create RETURNING VALUE(ro) TYPE REF TO zif_dh_wf_notify.
ENDCLASS.

CLASS zcl_dh_wf_notify IMPLEMENTATION.
  METHOD create.
    ro = NEW zcl_dh_wf_notify( ).
  ENDMETHOD.

  METHOD zif_dh_wf_notify~task_opened.
    RETURN.
  ENDMETHOD.

  METHOD zif_dh_wf_notify~task_overdue.
    RETURN.
  ENDMETHOD.

  METHOD zif_dh_wf_notify~task_reminder.
    RETURN.
  ENDMETHOD.

  METHOD zif_dh_wf_notify~step_mail.
    RETURN.
  ENDMETHOD.
ENDCLASS.
