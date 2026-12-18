"""Dua cac file da sua trong web-src len web DDV qua FTP.
- Truoc khi ghi: tai ban dang chay tren FTP ve backup/ftp-<thoi gian>/ (file moi chua co tren FTP thi bo qua).
- Chi ghi dung cac file trong danh sach ALLOWED, khong xoa gi. Mat khau nhap khi chay (an, khong luu).
Dung: python ftp-push.py            -> dua nhom mac dinh (AI Claude + giao dien trang Sync)
      python ftp-push.py app/x.php  -> chi dua file chi dinh (phai nam trong ALLOWED)
"""
import ftplib, io, sys, time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from ftp_cred import login

HOST, PORT, USER = "103.75.187.18", 21, "marketing@warriors.vn"
ROOT = Path(__file__).resolve().parent.parent
# Thu tu quan trong: file duoc require (ai-claude, khoa) len truoc ai.php
ALLOWED = [
    "privacy.php",          # trang cong khai cho Meta App (18/12/2026)
    "data-deletion.php",
    "terms.php",
    "app/ai-anthropic-key.php",
    "app/ai-claude.php",
    "app/ai-general.php",
    "app/ai.php",
    "admin/ai-usage.php",
    "admin/sync.php",
    "app/sync.php",
    "app/local-store.php",   # 18/12/2026: dong bo Local theo khoang ngay (phai len TRUOC admin/sync.php)
    "assets/ai-assistant.css",
    "assets/ai-assistant.js",
]
DEFAULT = ["assets/ai-assistant.css", "assets/ai-assistant.js"]   # dot sua gan nhat: nut AI goc duoi phai
SITE = "https://didongviet-report.io.vn"
ARGS = [a.replace("\\", "/").removeprefix("web-src/").lstrip("/") for a in sys.argv[1:]]
_bad = [a for a in ARGS if a not in ALLOWED]
if _bad:   # truoc day file ngoai ALLOWED bi bo qua am tham va DEFAULT duoc dua len thay -> chan han
    sys.exit(f"Khong nam trong ALLOWED (them vao truoc): {_bad}")
FILES = [a for a in ALLOWED if a in ARGS] or DEFAULT


def http_status(path: str) -> int:
    """Ma HTTP, khong theo redirect. 302 (ve trang dang nhap) = PHP chay duoc; 500 = loi."""
    import urllib.error, urllib.request

    class _NoRedirect(urllib.request.HTTPRedirectHandler):
        def redirect_request(self, *a, **k):
            return None
    req = urllib.request.Request(SITE + path, headers={"User-Agent": "Mozilla/5.0 (DDV deploy check)"})
    try:
        return urllib.request.build_opener(_NoRedirect).open(req, timeout=20).status
    except urllib.error.HTTPError as e:
        return e.code
    except OSError:
        return 0


def main():
    ftp = ftplib.FTP_TLS()   # FTPS: ma hoa mat khau va du lieu (server ho tro)
    ftp.connect(HOST, PORT, timeout=60)
    login(ftp, USER)   # mat khau luu ma hoa tren may (tools/ftp_cred.py)
    ftp.prot_p()
    ftp.encoding = "utf-8"
    bak = ROOT / "backup" / ("ftp-" + time.strftime("%Y%m%d-%H%M%S"))
    for rel in FILES:
        buf = io.BytesIO()
        try:
            ftp.retrbinary(f"RETR /{rel}", buf.write)
        except ftplib.error_perm:
            print(f"(Chua co tren FTP, file moi): /{rel}")
            continue
        out = bak / rel
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_bytes(buf.getvalue())
        print(f"Da luu ban cu: {out}")
    for rel in FILES:
        with open(ROOT / "web-src" / rel, "rb") as f:
            ftp.storbinary(f"STOR /{rel}", f)
        print(f"Da dua len: /{rel}")
    ftp.quit()
    print("Xong. Khoi phuc: chep lai file trong", bak)
    # Kiem tra: trang chu + cac trang PHP o goc vua dua len phai tra 302
    pages = ["/"] + ["/" + f[:-4] for f in FILES if f.endswith(".php") and "/" not in f]   # link sach (bo .php); /x.php luon 301
    for p in pages:
        code = http_status(p)
        print(f"{SITE}{p} -> {code} {'OK' if code == 302 else 'KIEM TRA LAI (500 = loi PHP, 403 = co the IP bi chan tam)'}")


if __name__ == "__main__":
    main()
