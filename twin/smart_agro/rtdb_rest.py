"""Tiny Firebase client (Auth REST + Realtime Database REST) using only the standard library.

Works with the real project (values from .env) and with the local emulators.
Secrets are never printed: errors show the HTTP status and Firebase's error code only.
"""
from __future__ import annotations

import json
import os
import urllib.error
import urllib.parse
import urllib.request
from dataclasses import dataclass
from pathlib import Path

SERVER_TIMESTAMP = {".sv": "timestamp"}


class FirebaseError(RuntimeError):
    pass


@dataclass(frozen=True)
class Target:
    auth_base: str          # ends with /identitytoolkit.googleapis.com/v1
    token_base: str         # ends with /securetoken.googleapis.com/v1
    db_base: str            # https://<db-host> or http://127.0.0.1:9000
    api_key: str
    namespace: str | None = None   # emulator only (?ns=)
    is_emulator: bool = False

    @staticmethod
    def emulator(project_id: str = "demo-smart-agro") -> "Target":
        auth_host = os.environ.get("FIREBASE_AUTH_EMULATOR_HOST", "127.0.0.1:9099")
        db_host = os.environ.get("FIREBASE_DATABASE_EMULATOR_HOST", "127.0.0.1:9000")
        return Target(
            auth_base=f"http://{auth_host}/identitytoolkit.googleapis.com/v1",
            token_base=f"http://{auth_host}/securetoken.googleapis.com/v1",
            db_base=f"http://{db_host}",
            api_key="fake-api-key",
            namespace=f"{project_id}-default-rtdb",  # rules from firebase.json load for this name
            is_emulator=True,
        )

    @staticmethod
    def live(env: dict[str, str]) -> "Target":
        return Target(
            auth_base="https://identitytoolkit.googleapis.com/v1",
            token_base="https://securetoken.googleapis.com/v1",
            db_base=env["FIREBASE_DB_URL"].rstrip("/"),
            api_key=env["FIREBASE_WEB_API_KEY"],
        )


def load_env(path: str | Path) -> dict[str, str]:
    """Read KEY=VALUE lines (no external package). Missing file -> {}."""
    out: dict[str, str] = {}
    p = Path(path)
    if not p.exists():
        return out
    for line in p.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        k, v = line.split("=", 1)
        out[k.strip()] = v.strip().strip('"').strip("'")
    return out


def _request(method: str, url: str, body=None, headers: dict | None = None, timeout: float = 15):
    data = None if body is None else json.dumps(body).encode("utf-8")
    req = urllib.request.Request(url, data=data, method=method)
    req.add_header("Content-Type", "application/json")
    for k, v in (headers or {}).items():
        req.add_header(k, v)
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            raw = r.read().decode("utf-8")
            return r.status, (json.loads(raw) if raw else None)
    except urllib.error.HTTPError as e:
        raw = e.read().decode("utf-8", "replace")
        try:
            return e.code, json.loads(raw)
        except ValueError:
            return e.code, {"error": raw[:200]}


def _auth_error_code(payload) -> str:
    try:
        return payload["error"]["message"]
    except (TypeError, KeyError):
        return "unknown"


class Session:
    """One signed-in user (or the emulator admin) talking to the database."""

    def __init__(self, target: Target, id_token: str | None = None, uid: str | None = None,
                 admin: bool = False, refresh_token: str | None = None):
        self.target = target
        self.id_token = id_token
        self.uid = uid
        self.admin = admin
        self.refresh_token = refresh_token

    # ---------- auth ----------
    @classmethod
    def sign_in(cls, target: Target, email: str, password: str) -> "Session":
        url = f"{target.auth_base}/accounts:signInWithPassword?key={urllib.parse.quote(target.api_key)}"
        code, res = _request("POST", url, {"email": email, "password": password, "returnSecureToken": True})
        if code != 200:
            raise FirebaseError(f"sign-in failed: HTTP {code} {_auth_error_code(res)}")
        return cls(target, res["idToken"], res["localId"], refresh_token=res.get("refreshToken"))

    @classmethod
    def sign_up(cls, target: Target, email: str, password: str) -> "Session":
        url = f"{target.auth_base}/accounts:signUp?key={urllib.parse.quote(target.api_key)}"
        code, res = _request("POST", url, {"email": email, "password": password, "returnSecureToken": True})
        if code != 200:
            raise FirebaseError(f"sign-up failed: HTTP {code} {_auth_error_code(res)}")
        return cls(target, res["idToken"], res["localId"], refresh_token=res.get("refreshToken"))

    @classmethod
    def emulator_admin(cls, target: Target) -> "Session":
        """Emulator only: 'Bearer owner' skips the rules (like the Admin SDK)."""
        if not target.is_emulator:
            raise FirebaseError("admin session is for the emulator only")
        return cls(target, admin=True)

    @classmethod
    def anonymous(cls, target: Target) -> "Session":
        return cls(target)

    # ---------- database ----------
    def _url(self, path: str, query: dict | None = None) -> str:
        path = "/" + path.strip("/")
        q = dict(query or {})
        if self.target.namespace:
            q["ns"] = self.target.namespace
        if self.id_token and not self.admin:
            q["auth"] = self.id_token
        qs = urllib.parse.urlencode(q)
        return f"{self.target.db_base}{path}.json" + (f"?{qs}" if qs else "")

    def _headers(self) -> dict:
        return {"Authorization": "Bearer owner"} if self.admin else {}

    def get(self, path: str, query: dict | None = None):
        return _request("GET", self._url(path, query), headers=self._headers())

    def put(self, path: str, value):
        return _request("PUT", self._url(path), value, headers=self._headers())

    def post(self, path: str, value):
        return _request("POST", self._url(path), value, headers=self._headers())

    def patch(self, path: str, value):
        return _request("PATCH", self._url(path), value, headers=self._headers())

    def delete(self, path: str):
        return _request("DELETE", self._url(path), headers=self._headers())
