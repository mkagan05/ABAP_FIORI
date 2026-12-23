import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import clas_xml, ddls_xml  # noqa: E402
D = "doc"
OBJECTS = [
    (D, ddls_xml("ZC_DH_SearchResult", "DocHub search result", "Q")),
    (D, ddls_xml("ZC_DH_FacetCount", "DocHub facet count", "Q")),
    (D, clas_xml("ZCL_DH_SEARCH", "DocHub search condition builder", tests=True)),
    (D, clas_xml("ZCL_DH_Q_SEARCH", "DocHub search query")),
    (D, clas_xml("ZCL_DH_Q_FACET", "DocHub facet count query")),
]
