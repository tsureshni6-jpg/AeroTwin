"""auth.py - checks usernames and passwords. Passwords are stored hashed."""
import hashlib
import hmac
import json
import os
from pathlib import Path

USERS_FILE = Path(__file__).with_name("users.json")

def _hash(password, salt):
    return hashlib.pbkdf2_hmac("sha256", password.encode("utf-8"), salt, 200_000).hex()

def _add(users, username, password):
    salt = os.urandom(16)
    users[username] = {"salt": salt.hex(), "hash": _hash(password, salt)}

def _save(users):
    USERS_FILE.write_text(json.dumps(users, indent=2), encoding="utf-8")

def _load():
    if USERS_FILE.exists():
        return json.loads(USERS_FILE.read_text(encoding="utf-8"))
    users = {}
    _add(users, "demo@sky.com", "Fly@1234") # demo account, created on first run
    _save(users)
    return users

def check_login(username, password):
    """Returns 'ok', 'no_user' or 'bad_pass'."""
    user = _load().get(username.strip().lower())
    if user is None:
        return "no_user"
    expected = _hash(password, bytes.fromhex(user["salt"]))
    return "ok" if hmac.compare_digest(expected, user["hash"]) else "bad_pass"

def register(username, password):
    """Returns 'ok' or 'exists'."""
    username = username.strip().lower()
    users = _load()
    if username in users:
        return "exists"
    _add(users, username, password)
    _save(users)
    return "ok"