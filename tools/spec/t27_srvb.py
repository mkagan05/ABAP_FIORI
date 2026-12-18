"""Servis bağlamaları (OData V4 - UI): her biri kendi servis tanımının paketinde.
Arka uçta yayınlanmamış gelir; kullanıcı yayını ön uçta /IWFND/V4_ADMIN ile yapılır (kurulum §4)."""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import srvb_xml  # noqa: E402

OBJECTS = [
    ("doc", srvb_xml("ZUI_DH_MAIN_O4", "ZUI_DH_MAIN", "DocHub main service - OData V4 UI")),
    ("rpt", srvb_xml("ZUI_DH_RPT_O4", "ZUI_DH_RPT", "DocHub reports service - OData V4 UI")),
    ("wf", srvb_xml("ZUI_DH_WF_O4", "ZUI_DH_WF", "DocHub workflow service - OData V4 UI")),
    ("collab", srvb_xml("ZUI_DH_COLLAB_O4", "ZUI_DH_COLLAB", "DocHub collaboration service - OData V4 UI")),
    ("reg", srvb_xml("ZUI_DH_REG_O4", "ZUI_DH_REG", "DocHub correspondence service - OData V4 UI")),
    ("qm", srvb_xml("ZUI_DH_QM_O4", "ZUI_DH_QM", "DocHub quality service - OData V4 UI")),
]
