"""Mat khau FTP DDV (dung chung Windows + Mac).
- Uu tien bien DDV_FTP_PASS (moi truong hoac file .env o goc du an, .env khong len git) -> cach dung tren MacBook.
- Windows: neu khong co DDV_FTP_PASS thi luu ma hoa bang DPAPI.
- File: C:\\Users\\<ban>\\.secrets\\ddv_ftp.dpapi. Chi tai khoan Windows nay tren may nay giai ma duoc.
- Lan dau (hoac khi mat khau sai) moi hoi nhap; sau do cac script FTP tu dung.
- Xoa mat khau da luu: python ftp_cred.py --forget
"""
import ctypes, getpass, os, sys
from ctypes import wintypes
from pathlib import Path

CRED_FILE = Path.home() / ".secrets" / "ddv_ftp.dpapi"
ENV_FILE = Path(__file__).resolve().parent.parent / ".env"
IS_WIN = sys.platform == "win32"


def _env_password() -> str:
    """DDV_FTP_PASS tu bien moi truong hoac file .env (khong in ra)."""
    v = os.environ.get("DDV_FTP_PASS", "")
    if v or not ENV_FILE.exists():
        return v
    for line in ENV_FILE.read_text(encoding="utf-8", errors="ignore").splitlines():
        k, _, val = line.partition("=")
        if k.strip() == "DDV_FTP_PASS":
            return val.strip().strip("\"'")
    return ""
_ENTROPY = b"ddv-ftp-103.75.187.18"


class _Blob(ctypes.Structure):
    _fields_ = [("cbData", wintypes.DWORD), ("pbData", ctypes.POINTER(ctypes.c_char))]


def _blob(data: bytes) -> _Blob:
    buf = ctypes.create_string_buffer(data, len(data))
    return _Blob(len(data), ctypes.cast(buf, ctypes.POINTER(ctypes.c_char)))


def _crypt(data: bytes, protect: bool) -> bytes:
    fn = ctypes.windll.crypt32.CryptProtectData if protect else ctypes.windll.crypt32.CryptUnprotectData
    out = _Blob()
    src, ent = _blob(data), _blob(_ENTROPY)
    if not fn(ctypes.byref(src), None, ctypes.byref(ent), None, None, 0x01, ctypes.byref(out)):  # UI_FORBIDDEN
        raise OSError("DPAPI that bai")
    try:
        return ctypes.string_at(out.pbData, out.cbData)
    finally:
        ctypes.windll.kernel32.LocalFree(out.pbData)


def save_password(pw: str) -> None:
    CRED_FILE.parent.mkdir(parents=True, exist_ok=True)
    CRED_FILE.write_bytes(_crypt(pw.encode("utf-8"), True))


def get_password(user: str, ask_again: bool = False) -> str:
    """Tra mat khau da luu; chua co (hoac ask_again) thi hoi nhap roi luu lai."""
    if not ask_again:
        v = _env_password()
        if v:
            return v
    if not IS_WIN:
        return getpass.getpass(f"Mat khau FTP cho {user} (them DDV_FTP_PASS vao .env de khoi hoi): ")
    if CRED_FILE.exists() and not ask_again:
        try:
            return _crypt(CRED_FILE.read_bytes(), False).decode("utf-8")
        except OSError:
            pass
    pw = getpass.getpass(f"Mat khau FTP cho {user} (chi hoi 1 lan, se luu ma hoa tren may nay): ")
    save_password(pw)
    return pw


def login(ftp, user: str) -> None:
    """Dang nhap; mat khau da luu bi sai thi hoi lai 1 lan."""
    import ftplib
    try:
        ftp.login(user, get_password(user))
    except ftplib.error_perm as e:
        if not str(e).startswith("530"):
            raise
        print("Mat khau da luu khong dung (co the da doi).")
        ftp.login(user, get_password(user, ask_again=True))


if __name__ == "__main__":
    if "--forget" in sys.argv:
        CRED_FILE.unlink(missing_ok=True)
        print("Da xoa mat khau FTP da luu.")
