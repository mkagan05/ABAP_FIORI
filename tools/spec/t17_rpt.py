"""M1: gösterge paneli ve raporlar (paket ZDOCHUB_RPT)."""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import tabl, clas_xml, prog_xml, dtel, raw, _wrap, _el  # noqa: E402

R = "rpt"
OBJECTS = [
    (R, ("package.devc.xml", _wrap("LCL_OBJECT_DEVC", "   <DEVC>\n" + _el("CTEXT", "DocHub - dashboard and reports", 4) + "   </DEVC>\n"))),
    (R, dtel("ZDH_KPI", "DocHub KPI code", dtype="CHAR", length=10)),
    (R, tabl("ZDH_KPI_SNAP", "DocHub nightly KPI snapshot", [
        ("CLIENT", "MANDT", True), ("SNAP_DATE", "DATS", True), ("KPI", "ZDH_KPI", True),
        ("VALUE", "DEC(31,4)", False)])),
    (R, clas_xml("ZCL_DH_KPI", "DocHub nightly KPI snapshot", tests=True)),
    (R, prog_xml("ZDH_KPI_JOB", "DocHub nightly KPI snapshot", [("P_DATE", "Snapshot date")])),
]
