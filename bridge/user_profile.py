"""bridge/user_profile.py - Per-user profile storage in profiles.json."""
from datetime import datetime
import json
from pathlib import Path

from PySide6.QtCore import Property, QObject, Signal, Slot

BASE = Path(__file__).resolve().parent.parent
PROFILES_FILE = BASE / "profiles.json"

DEFAULT_COLORS = [
    "#7C3AED",  # Royal Violet
    "#22D3EE",  # Electric Cyan
    "#EC4899",  # Magenta
    "#2DD4BF",  # Teal
    "#3B82F6",  # Soft Blue
    "#F59E0B",  # Amber
]


def _default_display_name(username: str) -> str:
    local = username.split("@", 1)[0].strip()
    return local.capitalize() if local else "Operator"


def _default_avatar_color(username: str) -> str:
    idx = sum(ord(ch) for ch in username) % len(DEFAULT_COLORS)
    return DEFAULT_COLORS[idx]


def _make_initials(display_name: str) -> str:
    parts = [p for p in display_name.replace(".", " ").replace("_", " ").replace("-", " ").split() if p]
    if len(parts) >= 2:
        return (parts[0][0] + parts[1][0]).upper()
    if parts:
        return parts[0][:2].upper()
    return "OP"


class UserProfile(QObject):
    """Holds only the currently signed-in user's profile and persists it per user."""

    profileChanged = Signal()
    saved = Signal(bool, str)

    def __init__(self, profiles_path: Path | None = None, parent=None):
        super().__init__(parent)
        self._path = Path(profiles_path) if profiles_path is not None else PROFILES_FILE
        self._username = ""
        self._display_name = "Operator"
        self._role = "Operator"
        self._avatar_color = DEFAULT_COLORS[0]
        self._created_date = ""
        self._last_login = ""

    def _read_all(self) -> dict:
        if not self._path.exists():
            return {}
        try:
            data = json.loads(self._path.read_text(encoding="utf-8"))
            return data if isinstance(data, dict) else {}
        except Exception:
            return {}

    def _write_all(self, data: dict) -> bool:
        try:
            tmp = self._path.with_suffix(".json.tmp")
            tmp.write_text(json.dumps(data, indent=2), encoding="utf-8")
            tmp.replace(self._path)
            return True
        except Exception:
            return False

    def _apply_record(self, key: str, rec: dict):
        self._username = key
        self._display_name = str(rec.get("display_name") or _default_display_name(key)).strip()
        self._role = str(rec.get("role") or "Operator").strip()
        self._avatar_color = str(rec.get("avatar_color") or _default_avatar_color(key)).strip()
        self._created_date = str(rec.get("created_date") or datetime.now().strftime("%Y-%m-%d"))
        self._last_login = str(rec.get("last_login") or datetime.now().strftime("%Y-%m-%d %H:%M"))

    @Slot(str)
    def load(self, username: str):
        """Load ONLY the specified user's profile (creating defaults on first login)."""
        key = (username or "").strip().lower()
        if not key:
            return
        data = self._read_all()
        now_date = datetime.now().strftime("%Y-%m-%d")
        now_ts = datetime.now().strftime("%Y-%m-%d %H:%M")

        rec = data.get(key)
        if not isinstance(rec, dict):
            rec = {
                "username": key,
                "display_name": _default_display_name(key),
                "role": "Operator",
                "avatar_color": _default_avatar_color(key),
                "created_date": now_date,
                "last_login": now_ts,
            }
        else:
            rec = dict(rec)
            rec["username"] = key
            rec["display_name"] = str(rec.get("display_name") or _default_display_name(key)).strip()
            rec["role"] = str(rec.get("role") or "Operator").strip()
            rec["avatar_color"] = str(rec.get("avatar_color") or _default_avatar_color(key)).strip()
            rec["created_date"] = str(rec.get("created_date") or now_date)
            rec["last_login"] = now_ts

        data[key] = rec
        self._write_all(data)
        self._apply_record(key, rec)
        self.profileChanged.emit()

    @Slot(str, str, str, result=bool)
    def save(self, displayName: str, role: str, avatarColor: str) -> bool:
        """Save editable fields strictly for the currently loaded user."""
        if not self._username:
            self.saved.emit(False, "No active user profile loaded.")
            return False

        clean_name = (displayName or "").strip() or _default_display_name(self._username)
        clean_role = (role or "").strip() or "Operator"
        clean_color = (avatarColor or "").strip() or _default_avatar_color(self._username)

        data = self._read_all()
        rec = {
            "username": self._username,
            "display_name": clean_name,
            "role": clean_role,
            "avatar_color": clean_color,
            "created_date": self._created_date or datetime.now().strftime("%Y-%m-%d"),
            "last_login": self._last_login or datetime.now().strftime("%Y-%m-%d %H:%M"),
        }
        data[self._username] = rec
        ok = self._write_all(data)
        if ok:
            self._apply_record(self._username, rec)
            self.profileChanged.emit()
            self.saved.emit(True, "Profile saved")
        else:
            self.saved.emit(False, "Could not save profile")
        return ok

    # Qt properties exposed to QML
    @Property(str, notify=profileChanged)
    def username(self) -> str:
        return self._username

    @Property(str, notify=profileChanged)
    def displayName(self) -> str:
        return self._display_name

    @Property(str, notify=profileChanged)
    def role(self) -> str:
        return self._role

    @Property(str, notify=profileChanged)
    def avatarColor(self) -> str:
        return self._avatar_color

    @Property(str, notify=profileChanged)
    def createdDate(self) -> str:
        return self._created_date

    @Property(str, notify=profileChanged)
    def lastLogin(self) -> str:
        return self._last_login

    @Property(str, notify=profileChanged)
    def initials(self) -> str:
        return _make_initials(self._display_name)
