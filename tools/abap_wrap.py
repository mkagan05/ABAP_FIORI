"""ABAP satır sınırı: SAP 255 karakterden uzun kaynak satırını keser (7.57 ATC tur 3).

Uzun satır, dize/yorum içermiyorsa boşluklardan bölünür; ABAP serbest biçimlidir.
Dize içeren uzun satır kendiliğinden bölünmez, hata verir: elle düzeltilmeli.
"""
import re
import sys
from pathlib import Path

LIMIT = 255
CHUNK = 150


def wrap_line(line):
    if len(line) <= LIMIT:
        return [line]
    if re.search(r"['`|\"]", line) or line.lstrip().startswith("*"):
        raise ValueError(f"uzun satır dize/yorum içeriyor, elle bölün: {line[:80]}...")
    indent = len(line) - len(line.lstrip())
    pad = " " * (indent + 2)
    words = line.strip().split(" ")
    out, cur = [], ""
    for w in words:
        if cur and len(cur) + 1 + len(w) > CHUNK:
            out.append(cur)
            cur = ""
        cur = f"{cur} {w}" if cur else (pad if out else " " * indent) + w
    out.append(cur)
    return out


def wrap_text(text):
    res = []
    for line in text.split("\n"):
        res.extend(wrap_line(line))
    return "\n".join(res)


if __name__ == "__main__":
    for p in sys.argv[1:]:
        path = Path(p)
        s = path.read_text(encoding="utf-8")
        t = wrap_text(s)
        if t != s:
            path.write_text(t, encoding="utf-8")
            print("bölündü:", p)
