import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import clas_xml  # noqa: E402
OBJECTS = [("core", clas_xml("ZCL_DH_FILE_RULES", "DocHub file rules and hashing", tests=True))]
