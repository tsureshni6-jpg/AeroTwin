"""bridge/voice_assistant.py - Alexa-like 'Aero' hands-free voice assistant.

State machine:
    OFF -> WAKE_LISTENING -> GREETING -> LISTENING -> PROCESSING -> SPEAKING
         -> LISTENING (continuous conversation)
         -> WAKE_LISTENING (after ~8 s silence or 'goodbye' / 'thanks' / 'stop')

Audio capture and Vosk recognition run strictly in a background thread and only
emit Qt signals. Speech output runs on the main thread behind a small SpeechEngine
interface so a more natural TTS engine (e.g. Piper) can be plugged in later.
"""
import json
from pathlib import Path
import queue
import threading
import time

from PySide6.QtCore import Property, QObject, QTimer, Signal, Slot

try:
    from PySide6.QtTextToSpeech import QTextToSpeech, QVoice
    _HAS_TTS = True
except Exception:
    QTextToSpeech = None
    QVoice = None
    _HAS_TTS = False

try:
    import vosk
    _HAS_VOSK = True
except Exception:
    vosk = None
    _HAS_VOSK = False

try:
    import sounddevice as sd
    _HAS_SD = True
except Exception:
    sd = None
    _HAS_SD = False

BASE = Path(__file__).resolve().parent.parent
SETTINGS_FILE = BASE / "data" / "voice_settings.json"
MODEL_DIRS = (BASE / "assets" / "models", BASE / "data" / "models")
SAMPLE_RATE = 16000
GREETING_TEXT = "Hello! I'm Aero. How can I help you?"

# States
STATE_OFF = "OFF"
STATE_WAKE = "WAKE_LISTENING"
STATE_GREETING = "GREETING"
STATE_LISTENING = "LISTENING"
STATE_PROCESSING = "PROCESSING"
STATE_SPEAKING = "SPEAKING"

DEFAULT_SETTINGS = {
    "wake_word_enabled": True,
    "mute_replies": False,
    "mic_enabled": True,
    "wake_phrases": ["hey aero", "hey arrow", "hey aeroe", "hey aero twin"],
    "interrupt_phrases": ["stop", "cancel", "hey aero"],
    "exit_phrases": ["goodbye", "bye", "thanks", "thank you", "stop"],
    "silence_timeout_sec": 8.0,
    "end_of_speech_sec": 1.6,
    "speak_ignore_ms": 300,
}


def find_vosk_model() -> Path | None:
    for root in MODEL_DIRS:
        if not root.exists():
            continue
        preferred = root / "vosk-model-small-en-us-0.15"
        if preferred.is_dir():
            return preferred
        for child in sorted(root.iterdir()):
            if child.is_dir() and child.name.lower().startswith("vosk-model"):
                return child
    return None


# ---------- Pluggable Speech Engine Interface ----------
class SpeechEngine(QObject):
    """Minimal TTS interface so QtTextToSpeech can be swapped for Piper later."""

    finished = Signal()

    def speak(self, text: str, speed: float = 1.0, gender: str = "Female"):
        raise NotImplementedError

    def stop(self):
        raise NotImplementedError


class QtSpeechEngine(SpeechEngine):
    """Main-thread QtTextToSpeech implementation."""

    def __init__(self, parent=None):
        super().__init__(parent)
        self._tts = None
        if _HAS_TTS:
            try:
                self._tts = QTextToSpeech(self)
                self._tts.stateChanged.connect(self._on_state)
            except Exception as err:
                self._tts = None
                print("QtSpeechEngine init skipped:", err)

    def _on_state(self, state):
        if _HAS_TTS and QTextToSpeech is not None and state == QTextToSpeech.State.Ready:
            self.finished.emit()

    def _pick_voice(self, gender: str):
        if self._tts is None or QVoice is None:
            return
        want = (gender or "").strip().lower()
        target = QVoice.Gender.Female if want.startswith("f") else QVoice.Gender.Male
        try:
            voices = self._tts.availableVoices()
            for v in voices:
                if v.gender() == target:
                    self._tts.setVoice(v)
                    return
            hints = ("zira", "hazel", "susan", "female", "aria") if want.startswith("f") else ("david", "mark", "george", "male")
            for v in voices:
                if any(h in v.name().lower() for h in hints):
                    self._tts.setVoice(v)
                    return
        except Exception:
            pass

    def speak(self, text: str, speed: float = 1.0, gender: str = "Female"):
        if self._tts is None or not text.strip():
            QTimer.singleShot(0, self.finished.emit)
            return
        self._tts.stop()
        rate = max(-1.0, min(1.0, float(speed) - 1.0))
        self._tts.setRate(rate)
        self._pick_voice(gender)
        self._tts.say(text.strip())

    def stop(self):
        if self._tts is not None:
            try:
                self._tts.stop()
            except Exception:
                pass


# ---------- Voice Assistant State Machine ----------
class VoiceAssistant(QObject):
    stateChanged = Signal(str)
    heardText = Signal(str)
    answerText = Signal(str)
    errorMessage = Signal(str)
    settingsChanged = Signal()

    # Internal signals marshalled from background audio thread to main thread
    _wakeHeard = Signal()
    _interruptHeard = Signal()
    _utteranceHeard = Signal(str)
    _silenceTimedOut = Signal()
    _audioError = Signal(str)

    def __init__(
        self,
        assistant_engine=None,
        speech_engine: SpeechEngine | None = None,
        settings_path: Path | None = None,
        parent=None,
    ):
        super().__init__(parent)
        self._assistant = assistant_engine
        self._settings_path = Path(settings_path) if settings_path is not None else SETTINGS_FILE
        self._settings = self._load_settings()

        self._speech = speech_engine if speech_engine is not None else QtSpeechEngine(self)
        self._speech.finished.connect(self._on_speech_finished)

        self._state = STATE_OFF
        self._speaking_started_at = 0.0
        self._voice_speed = 1.0
        self._voice_gender = "Female"
        self._voice_on = True
        self._conversation_active = False

        # Background audio/model state
        self._audio_stop = threading.Event()
        self._audio_thread: threading.Thread | None = None
        self._vosk_model = None
        self._model_lock = threading.Lock()
        self._after_speak_state = STATE_LISTENING

        # Connect internal thread-safe signals
        self._wakeHeard.connect(self._handle_wake)
        self._interruptHeard.connect(self._handle_interrupt)
        self._utteranceHeard.connect(self._handle_utterance)
        self._silenceTimedOut.connect(self._handle_silence_timeout)
        self._audioError.connect(self.errorMessage.emit)

        if self._assistant is not None and hasattr(self._assistant, "answerReady"):
            self._assistant.answerReady.connect(self._handle_answer)

    # ---------- Settings persistence ----------
    def _load_settings(self) -> dict:
        cfg = dict(DEFAULT_SETTINGS)
        if self._settings_path.exists():
            try:
                loaded = json.loads(self._settings_path.read_text(encoding="utf-8"))
                if isinstance(loaded, dict):
                    cfg.update(loaded)
            except Exception:
                pass
        return cfg

    def _save_settings(self):
        try:
            self._settings_path.parent.mkdir(parents=True, exist_ok=True)
            tmp = self._settings_path.with_suffix(".json.tmp")
            tmp.write_text(json.dumps(self._settings, indent=2), encoding="utf-8")
            tmp.replace(self._settings_path)
        except Exception as err:
            self.errorMessage.emit(f"Could not save voice settings: {err}")

    def _set_state(self, new_state: str):
        if new_state != self._state:
            self._state = new_state
            self.stateChanged.emit(new_state)

    # ---------- Public control slots ----------
    @Slot()
    def start(self):
        """Start the assistant (goes to WAKE_LISTENING if mic & wake word enabled)."""
        if not self._settings.get("mic_enabled", True):
            self._set_state(STATE_OFF)
            return
        if not (_HAS_VOSK and _HAS_SD):
            missing = []
            if not _HAS_VOSK:
                missing.append("vosk")
            if not _HAS_SD:
                missing.append("sounddevice")
            self.errorMessage.emit(
                f"Aero voice needs {' and '.join(missing)}. Run: pip install {' '.join(missing)}"
            )
            self._set_state(STATE_OFF)
            return
        model_path = find_vosk_model()
        if model_path is None:
            self.errorMessage.emit(
                "Vosk English model not found. Extract vosk-model-small-en-us-0.15 into assets/models/."
            )
            self._set_state(STATE_OFF)
            return

        next_state = STATE_WAKE if self._settings.get("wake_word_enabled", True) else STATE_OFF
        self._set_state(next_state)
        self._start_audio_thread(model_path)

    @Slot()
    def stop(self):
        """STOP button / Esc key: cancel speech immediately and return to WAKE or OFF."""
        self._speech.stop()
        self._conversation_active = False
        if self._state in (STATE_GREETING, STATE_LISTENING, STATE_PROCESSING, STATE_SPEAKING):
            if self._settings.get("mic_enabled", True) and self._settings.get("wake_word_enabled", True):
                self._set_state(STATE_WAKE)
            else:
                self._set_state(STATE_OFF)

    @Slot()
    def shutdown(self):
        """Cleanly stop all audio capture and speech output on app close."""
        self._speech.stop()
        self._audio_stop.set()
        self._conversation_active = False
        self._set_state(STATE_OFF)

    @Slot(bool, float, str)
    def syncVoicePrefs(self, voiceOn: bool, speed: float, gender: str):
        self._voice_on = bool(voiceOn)
        self._voice_speed = float(speed)
        self._voice_gender = str(gender or "Female")
        if not self._voice_on and self._state in (STATE_GREETING, STATE_SPEAKING):
            self._speech.stop()

    @Slot(bool)
    def setWakeWordEnabled(self, enabled: bool):
        self._settings["wake_word_enabled"] = bool(enabled)
        self._save_settings()
        self.settingsChanged.emit()
        if not enabled and self._state == STATE_WAKE:
            self._audio_stop.set()
            self._set_state(STATE_OFF)
        elif enabled and self._settings.get("mic_enabled", True) and self._state == STATE_OFF:
            self.start()

    @Slot(bool)
    def setMuteReplies(self, muted: bool):
        self._settings["mute_replies"] = bool(muted)
        self._save_settings()
        self.settingsChanged.emit()
        if muted and self._state in (STATE_GREETING, STATE_SPEAKING):
            self._speech.stop()

    @Slot(bool)
    def setMicEnabled(self, enabled: bool):
        self._settings["mic_enabled"] = bool(enabled)
        self._save_settings()
        self.settingsChanged.emit()
        if not enabled:
            self._speech.stop()
            self._audio_stop.set()
            self._conversation_active = False
            self._set_state(STATE_OFF)
        elif self._settings.get("wake_word_enabled", True):
            self.start()

    # ---------- State-machine event handlers (main thread, also used by unit tests) ----------
    def _is_exit_phrase(self, text: str) -> bool:
        low = text.strip().lower().strip("?!.,")
        exits = [p.lower() for p in self._settings.get("exit_phrases", DEFAULT_SETTINGS["exit_phrases"])]
        return any(low == e or low.startswith(e + " ") or low.endswith(" " + e) for e in exits)

    def _handle_wake(self):
        if self._state not in (STATE_WAKE, STATE_OFF):
            return
        self._conversation_active = True
        self._set_state(STATE_GREETING)
        self._after_speak_state = STATE_LISTENING
        self.answerText.emit(GREETING_TEXT)
        self._speak_text(GREETING_TEXT)

    def _handle_interrupt(self):
        if self._state not in (STATE_SPEAKING, STATE_GREETING):
            return
        self._speech.stop()
        self._conversation_active = True
        self._set_state(STATE_LISTENING)

    def _handle_utterance(self, text: str):
        clean = (text or "").strip()
        if self._state != STATE_LISTENING:
            return
        if not clean:
            return
        self.heardText.emit(clean)
        if self._is_exit_phrase(clean):
            self._conversation_active = False
            self._set_state(STATE_WAKE if self._settings.get("wake_word_enabled", True) else STATE_OFF)
            return
        self._set_state(STATE_PROCESSING)
        if self._assistant is not None and hasattr(self._assistant, "ask"):
            self._assistant.ask(clean)
        else:
            self._handle_answer("Assistant engine is not connected yet.")

    def _handle_answer(self, text: str):
        if self._state != STATE_PROCESSING:
            return
        reply = (text or "").strip()
        self.answerText.emit(reply)
        self._set_state(STATE_SPEAKING)
        self._after_speak_state = STATE_LISTENING if self._conversation_active else STATE_WAKE
        self._speak_text(reply)

    def _handle_silence_timeout(self):
        if self._state != STATE_LISTENING:
            return
        self._conversation_active = False
        if self._settings.get("wake_word_enabled", True) and self._settings.get("mic_enabled", True):
            self._set_state(STATE_WAKE)
        else:
            self._set_state(STATE_OFF)

    def _speak_text(self, text: str):
        self._speaking_started_at = time.monotonic()
        if not self._voice_on or self._settings.get("mute_replies", False):
            # Advance state cleanly without playing audio
            QTimer.singleShot(50, self._on_speech_finished)
            return
        self._speech.speak(text, self._voice_speed, self._voice_gender)

    def _on_speech_finished(self):
        if self._state not in (STATE_GREETING, STATE_SPEAKING):
            return
        self._set_state(self._after_speak_state)

    # ---------- Background audio capture (never touches Qt widgets/TTS directly) ----------
    def _start_audio_thread(self, model_path: Path):
        if self._audio_thread is not None and self._audio_thread.is_alive():
            return
        self._audio_stop.clear()
        self._audio_thread = threading.Thread(
            target=self._audio_loop, args=(model_path,), daemon=True
        )
        self._audio_thread.start()

    def _ensure_model(self, model_path: Path) -> bool:
        with self._model_lock:
            if self._vosk_model is not None:
                return True
            try:
                vosk.SetLogLevel(-1)
                self._vosk_model = vosk.Model(str(model_path))
                return True
            except Exception as err:
                self._audioError.emit(f"Could not load Vosk model: {err}")
                return False

    def _audio_loop(self, model_path: Path):
        if not self._ensure_model(model_path):
            return

        wake_grammar = json.dumps(self._settings.get("wake_phrases", DEFAULT_SETTINGS["wake_phrases"]) + ["[unk]"])
        interrupt_grammar = json.dumps(self._settings.get("interrupt_phrases", DEFAULT_SETTINGS["interrupt_phrases"]) + ["[unk]"])

        wake_rec = vosk.KaldiRecognizer(self._vosk_model, SAMPLE_RATE, wake_grammar)
        interrupt_rec = vosk.KaldiRecognizer(self._vosk_model, SAMPLE_RATE, interrupt_grammar)
        open_rec = vosk.KaldiRecognizer(self._vosk_model, SAMPLE_RATE)

        audio_q: queue.Queue = queue.Queue()

        def callback(indata, frames, time_info, status):
            if not self._audio_stop.is_set():
                audio_q.put(bytes(indata))

        try:
            stream = sd.RawInputStream(
                samplerate=SAMPLE_RATE,
                blocksize=4000,
                dtype="int16",
                channels=1,
                callback=callback,
            )
        except Exception:
            self._audioError.emit("No working microphone found. Check Windows mic settings.")
            return

        silence_limit = float(self._settings.get("silence_timeout_sec", 8.0))
        eos_limit = float(self._settings.get("end_of_speech_sec", 1.6))
        ignore_sec = float(self._settings.get("speak_ignore_ms", 300)) / 1000.0

        listen_entered = time.monotonic()
        last_speech = None
        last_state = None
        heard_parts = []
        partial_buf = ""

        try:
            with stream:
                while not self._audio_stop.is_set():
                    cur_state = self._state
                    if cur_state != last_state:
                        last_state = cur_state
                        if cur_state == STATE_LISTENING:
                            open_rec.Reset()
                            listen_entered = time.monotonic()
                            last_speech = None
                            heard_parts = []
                            partial_buf = ""
                        elif cur_state == STATE_WAKE:
                            wake_rec.Reset()
                        elif cur_state in (STATE_SPEAKING, STATE_GREETING):
                            interrupt_rec.Reset()

                    try:
                        chunk = audio_q.get(timeout=0.15)
                    except queue.Empty:
                        if cur_state == STATE_LISTENING and last_speech is None:
                            if (time.monotonic() - listen_entered) >= silence_limit:
                                self._silenceTimedOut.emit()
                                listen_entered = time.monotonic()
                        continue

                    if cur_state == STATE_WAKE:
                        if wake_rec.AcceptWaveform(chunk):
                            txt = (json.loads(wake_rec.Result() or "{}").get("text") or "").strip().lower()
                            if txt and txt != "[unk]":
                                self._wakeHeard.emit()
                                wake_rec.Reset()

                    elif cur_state in (STATE_SPEAKING, STATE_GREETING):
                        # Ignore first 300 ms of speech to reduce speaker self-triggering
                        if (time.monotonic() - self._speaking_started_at) < ignore_sec:
                            continue
                        if interrupt_rec.AcceptWaveform(chunk):
                            txt = (json.loads(interrupt_rec.Result() or "{}").get("text") or "").strip().lower()
                            if txt and txt != "[unk]":
                                self._interruptHeard.emit()
                                interrupt_rec.Reset()

                    elif cur_state == STATE_LISTENING:
                        if open_rec.AcceptWaveform(chunk):
                            txt = (json.loads(open_rec.Result() or "{}").get("text") or "").strip()
                            if txt:
                                heard_parts.append(txt)
                                last_speech = time.monotonic()
                        else:
                            ptxt = (json.loads(open_rec.PartialResult() or "{}").get("partial") or "").strip()
                            if ptxt:
                                partial_buf = ptxt
                                last_speech = time.monotonic()

                        now = time.monotonic()
                        if last_speech is not None and (now - last_speech) >= eos_limit:
                            tail = (json.loads(open_rec.FinalResult() or "{}").get("text") or "").strip()
                            if tail:
                                heard_parts.append(tail)
                            utterance = " ".join(heard_parts).strip() or partial_buf.strip()
                            if utterance:
                                self._utteranceHeard.emit(utterance)
                            heard_parts = []
                            partial_buf = ""
                            last_speech = None
                            open_rec.Reset()
                        elif last_speech is None and (now - listen_entered) >= silence_limit:
                            self._silenceTimedOut.emit()
                            listen_entered = now
        except Exception as err:
            self._audioError.emit(f"Audio stream stopped: {err}")

    # ---------- Read-only Qt Properties ----------
    @Property(str, notify=stateChanged)
    def state(self) -> str:
        return self._state

    @Property(bool, notify=settingsChanged)
    def wakeWordEnabled(self) -> bool:
        return bool(self._settings.get("wake_word_enabled", True))

    @Property(bool, notify=settingsChanged)
    def muteReplies(self) -> bool:
        return bool(self._settings.get("mute_replies", False))

    @Property(bool, notify=settingsChanged)
    def micEnabled(self) -> bool:
        return bool(self._settings.get("mic_enabled", True))

    @Property(bool, constant=True)
    def packagesAvailable(self) -> bool:
        return _HAS_VOSK and _HAS_SD

    @Property(bool, constant=True)
    def modelAvailable(self) -> bool:
        return find_vosk_model() is not None
