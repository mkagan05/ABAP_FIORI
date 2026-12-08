import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import clas_xml, ddls_xml  # noqa: E402
D = "doc"
OBJECTS = [
    (D, ddls_xml("ZC_DH_VersionContent", "DocHub version content", "Q")),
    (D, ddls_xml("ZC_DH_DocView", "DocHub document view registration", "Q")),
    (D, clas_xml("ZCL_DH_Q_CONTENT", "DocHub content read and access log", tests=True)),
]
