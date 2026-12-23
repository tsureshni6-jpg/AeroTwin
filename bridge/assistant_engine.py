"""bridge/assistant_engine.py - Local rule + fuzzy + live-telemetry assistant engine."""
import difflib
import json
from pathlib import Path

from PySide6.QtCore import QObject, Signal, Slot

BASE = Path(__file__).resolve().parent.parent
KNOWLEDGE_FILE = BASE / "data" / "assistant_knowledge.json"

SUGGESTIONS = (
    "Here are a few things I can help with:\n"
    "• Live data (DEMO): \"Hottest blade?\", \"Coolest blade?\", \"Average temperature?\", "
    "\"Blades above warning?\", \"Any alerts?\", \"System status?\"\n"
    "• AeroTwin guide: \"What is a PINN?\", \"What is Prediction?\", \"What do warning and critical mean?\", "
    "\"How do alerts and Acknowledge work?\", \"How to use the dashboard?\""
)


class AssistantEngine(QObject):
    answerReady = Signal(str)

    def __init__(self, temp_feed=None, alert_manager=None, knowledge_path: Path | None = None, parent=None):
        super().__init__(parent)
        self._feed = temp_feed
        self._alerts = alert_manager
        self._knowledge_path = Path(knowledge_path) if knowledge_path is not None else KNOWLEDGE_FILE
        self._kb = self._load_knowledge()

    def _load_knowledge(self) -> list:
        if not self._knowledge_path.exists():
            return []
        try:
            data = json.loads(self._knowledge_path.read_text(encoding="utf-8"))
            return data if isinstance(data, list) else []
        except Exception:
            return []

    def _get_live_snapshot(self):
        """Returns (names, temps, warn_limit, crit_limit) or (None, None, 75.0, 90.0)."""
        if self._feed is None or not hasattr(self._feed, "snapshot"):
            return None, None, 75.0, 90.0
        try:
            temps = [float(v) for v in self._feed.snapshot()]
            names = list(getattr(self._feed, "names", []))
            if len(names) < len(temps):
                names = [f"Blade_{i + 1:02d}" for i in range(len(temps))]
            warn = float(getattr(self._feed, "warnLimit", 75.0))
            crit = float(getattr(self._feed, "dangerLimit", 90.0))
            return names[:len(temps)], temps, warn, crit
        except Exception:
            return None, None, 75.0, 90.0

    def _get_alert_counts(self):
        """Returns (active_warn, active_crit, total_unacked)."""
        if self._alerts is None:
            return 0, 0, 0
        try:
            hist = list(getattr(self._alerts, "history", []) or [])
            w = sum(1 for a in hist if a.get("level") == "warning" and not a.get("acknowledged"))
            c = sum(1 for a in hist if a.get("level") == "critical" and not a.get("acknowledged"))
            return w, c, w + c
        except Exception:
            return 0, 0, 0

    def _try_live_answer(self, q: str) -> str | None:
        names, temps, warn, crit = self._get_live_snapshot()
        w_cnt, c_cnt, tot_unacked = self._get_alert_counts()
        demo_note = " (Note: live blade temperatures are currently DEMO data.)"

        if any(p in q for p in ("hottest", "warmest", "highest temp", "max temp", "maximum temp")):
            if not temps:
                return "Live temperature feed is unavailable right now. Launch AeroTwin with main_login.py to connect it."
            idx = max(range(len(temps)), key=lambda i: temps[i])
            lvl = "CRITICAL" if temps[idx] >= crit else ("WARNING" if temps[idx] >= warn else "NORMAL")
            return f"The hottest blade right now is {names[idx]} at {temps[idx]:.1f} °C ({lvl}).{demo_note}"

        if any(p in q for p in ("coolest", "coldest", "lowest temp", "min temp", "minimum temp")):
            if not temps:
                return "Live temperature feed is unavailable right now. Launch AeroTwin with main_login.py to connect it."
            idx = min(range(len(temps)), key=lambda i: temps[i])
            return f"The coolest blade right now is {names[idx]} at {temps[idx]:.1f} °C.{demo_note}"

        if any(p in q for p in ("average temp", "avg temp", "mean temp", "average temperature")):
            if not temps:
                return "Live temperature feed is unavailable right now. Launch AeroTwin with main_login.py to connect it."
            avg = sum(temps) / len(temps)
            return f"The average temperature across {len(temps)} blades is {avg:.1f} °C (min {min(temps):.1f} °C, max {max(temps):.1f} °C).{demo_note}"

        if any(p in q for p in ("above warning", "over warning", "exceeding warning", "above 75", "high blades", "hot blades")):
            if not temps:
                return "Live temperature feed is unavailable right now. Launch AeroTwin with main_login.py to connect it."
            hot = [(names[i], temps[i]) for i in range(len(temps)) if temps[i] >= warn]
            if not hot:
                return f"No blades are currently above the warning limit ({warn:.0f} °C).{demo_note}"
            top = ", ".join(f"{n} ({v:.1f} °C)" for n, v in sorted(hot, key=lambda x: -x[1])[:6])
            more = f" and {len(hot) - 6} more" if len(hot) > 6 else ""
            return f"{len(hot)} blade(s) are at or above the warning limit ({warn:.0f} °C): {top}{more}.{demo_note}"

        if any(p in q for p in ("any alert", "active alert", "how many alert", "current alert", "warning count", "critical count", "alerts?")):
            if self._alerts is None:
                return "Alert manager is unavailable right now. Launch AeroTwin with main_login.py to connect it."
            if tot_unacked == 0:
                return f"All clear — there are 0 active unacknowledged alerts.{demo_note}"
            return (
                f"There are {tot_unacked} active unacknowledged alert(s): "
                f"{c_cnt} critical and {w_cnt} warning. Open the Alerts page (or click the bell icon) to review and acknowledge them.{demo_note}"
            )

        if any(p in q for p in ("system status", "status of the system", "health", "overall status", "is everything ok")):
            if not temps:
                return f"Alerts: {c_cnt} critical, {w_cnt} warning (temperature feed not connected)."
            avg = sum(temps) / len(temps)
            h_idx = max(range(len(temps)), key=lambda i: temps[i])
            if c_cnt > 0 or temps[h_idx] >= crit:
                state = "CRITICAL"
            elif w_cnt > 0 or temps[h_idx] >= warn:
                state = "WARNING"
            else:
                state = "NORMAL"
            return (
                f"System status: {state}. Average blade temperature is {avg:.1f} °C; "
                f"hottest is {names[h_idx]} at {temps[h_idx]:.1f} °C; "
                f"active unacknowledged alerts: {c_cnt} critical, {w_cnt} warning.{demo_note}"
            )

        return None

    def _match_knowledge(self, q: str) -> str | None:
        if not self._kb:
            return None
        words = set(w.strip("?!.,;:") for w in q.split() if len(w.strip("?!.,;:")) >= 2)
        best_score = 0.0
        best_answer = None

        for entry in self._kb:
            score = 0.0
            patterns = [p.lower() for p in entry.get("patterns", [])]
            keywords = [k.lower() for k in entry.get("keywords", [])]

            # Exact or fuzzy pattern similarity
            for pat in patterns:
                if pat in q:
                    score = max(score, 1.0)
                else:
                    sim = difflib.SequenceMatcher(None, q, pat).ratio()
                    score = max(score, sim * 0.95)

            # Keyword hits (including close fuzzy matches for typos)
            if keywords and words:
                hits = 0.0
                for kw in keywords:
                    if kw in words or (len(kw) >= 4 and kw in q):
                        hits += 1.0
                    elif difflib.get_close_matches(kw, words, n=1, cutoff=0.82):
                        hits += 0.75
                kw_score = min(0.92, (hits / max(1, min(len(keywords), 3))) * 0.55)
                score = max(score, kw_score)
                if hits >= 2:
                    score += 0.12

            if score > best_score:
                best_score = score
                best_answer = entry.get("answer")

        if best_score >= 0.42 and best_answer:
            return best_answer
        return None

    def build_reply(self, text: str) -> str:
        raw = (text or "").strip()
        if not raw:
            return SUGGESTIONS
        q = raw.lower()
        live = self._try_live_answer(q)
        if live is not None:
            return live
        kb_ans = self._match_knowledge(q)
        if kb_ans is not None:
            return kb_ans
        return f"I didn't quite catch that. {SUGGESTIONS}"

    @Slot(str)
    def ask(self, text: str):
        reply = self.build_reply(text)
        self.answerReady.emit(reply)
