"! <p class="shorttext synchronized">DocHub flow notifications</p>
"! Motorun bildirim çıkışı (e-posta). Motor yalnız bu arayüzü çağırır; uygulaması ZCL_DH_WF_NOTIFY.
INTERFACE zif_dh_wf_notify PUBLIC.
  "! Yeni görev açıldı (atanan kişiye).
  METHODS task_opened IMPORTING is_task TYPE zdh_wf_task.
  "! Görev SLA'yı aştı; iv_to bildirimi alacak kişi (yönetici ya da atanan).
  METHODS task_overdue
    IMPORTING is_task TYPE zdh_wf_task
              iv_to   TYPE syuname.
  "! Hatırlatma (akış izleme ekranından).
  METHODS task_reminder IMPORTING is_task TYPE zdh_wf_task.
  "! "Bildirim" adımı.
  METHODS step_mail
    IMPORTING is_inst TYPE zdh_wf_inst
              is_step TYPE zdh_wf_step.
ENDINTERFACE.
