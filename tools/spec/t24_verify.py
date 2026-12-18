"""Sistem doğrulama paketi (ZDH_VERIFY raporu, docs/bekleyen-kararlar.md bölüm B)."""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import prog_xml  # noqa: E402

C = "core"
OBJECTS = [
    (C, prog_xml("ZDH_VERIFY", "DocHub system verification (read-only)",
                 [("P_DAYS", "Certificate warning days"), ("P_CS", "Read Content Server sample")])),
]
