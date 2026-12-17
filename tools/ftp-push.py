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
    "app/ai-anthropic-key.php",
    "app/ai-claude.php",
    "app/ai-general.php",
    "app/ai.php",
    "admin/ai-usage.php",
    "admin/sync.php",
    "app/sync.php",
    "assets/ai-assistant.css",
    "assets/ai-assistant.js",
]
DEFAULT = ["assets/ai-assistant.css", "assets/ai-assistant.js"]   # dot sua gan nhat: nut AI goc duoi phai
FILES = [a for a in ALLOWED if a in sys.argv[1:]] or DEFAULT


def main():
    ftp = ftplib.FTP()
    ftp.connect(HOST, PORT, timeout=60)
    login(ftp, USER)   # mat khau luu ma hoa tren may (tools/ftp_cred.py)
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


if __name__ == "__main__":
    main()
