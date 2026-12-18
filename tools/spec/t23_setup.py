"""Görev 23: ilk kurulum (ZCL_DH_SETUP + ZDH_SETUP raporu)."""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import clas_xml, prog_xml  # noqa: E402

C = "core"
OBJECTS = [
    (C, clas_xml("ZCL_DH_SETUP", "DocHub initial setup", tests=True)),
    (C, prog_xml("ZDH_SETUP", "DocHub initial setup", [("P_TEST", "Test run (no save)")])),
]
