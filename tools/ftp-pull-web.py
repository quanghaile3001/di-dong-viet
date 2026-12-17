"""Tai code web DDV tu FTP ve web-src (CHI DOC, khong ghi/xoa gi tren FTP).
Mat khau nhap khi chay (an, khong luu)."""
import ftplib, os, sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from ftp_cred import login

HOST, PORT, USER = "103.75.187.18", 21, "marketing@warriors.vn"
OUT = Path(__file__).resolve().parent.parent / "web-src"
EXTS = {".php", ".js", ".css", ".html", ".htm", ".json", ".htaccess", ".txt", ".md"}
SKIP_DIRS = {"vendor", "node_modules", "uploads", "upload", "storage", "cache", "logs",
             "log", ".git", "backup", "backups", "images", "img", "fonts", "tmp"}
MAX_SIZE = 3 * 1024 * 1024
count = 0


NEVER_PULL = {"config.php", "ai-anthropic-key.php"}   # chua khoa bi mat: khong tai ve, khong doc


def skip_file(name):
    low = name.lower()
    if low.startswith(".env") or "secret" in low or "password" in low or low in NEVER_PULL:
        return True
    ext = os.path.splitext(low)[1] or low
    return ext not in EXTS


def walk(ftp, remote, depth=0):
    global count
    if depth > 8:
        return
    try:
        entries = list(ftp.mlsd(remote, facts=["type", "size"]))
    except ftplib.error_perm:
        return
    for name, facts in entries:
        if name in (".", ".."):
            continue
        path = f"{remote.rstrip('/')}/{name}"
        if facts.get("type") == "dir":
            if name.lower() not in SKIP_DIRS:
                walk(ftp, path, depth + 1)
        elif facts.get("type") == "file" and not skip_file(name):
            if int(facts.get("size", 0)) > MAX_SIZE:
                continue
            local = OUT / path.lstrip("/")
            local.parent.mkdir(parents=True, exist_ok=True)
            with open(local, "wb") as f:
                ftp.retrbinary(f"RETR {path}", f.write)
            count += 1
            print(f"  {path}")


def main():
    ftp = ftplib.FTP_TLS()   # FTPS: ma hoa mat khau va du lieu (server ho tro)
    ftp.connect(HOST, PORT, timeout=60)
    login(ftp, USER)   # mat khau luu ma hoa tren may (tools/ftp_cred.py)
    ftp.prot_p()
    ftp.encoding = "utf-8"
    print("Dang tai code ve", OUT)
    walk(ftp, "/")
    ftp.quit()
    print(f"Xong: {count} file.")


if __name__ == "__main__":
    sys.exit(main())
