"""bridge/voice_bridge.py - QtTextToSpeech output + offline Vosk microphone input.

Gracefully degrades without crashing when vosk/sounddevice, a microphone,
or the Vosk English model are not installed.
"""
import json
from pathlib import Path
import queue
import threading
import time

from PySide6.QtCore import Property, QObject, Signal, Slot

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
MODEL_SEARCH_DIRS = (
    BASE / "assets" / "models",
    BASE / "data" / "models",
)
SAMPLE_RATE = 16000
MAX_LISTEN_SECONDS = 10.0
SILENCE_STOP_SECONDS = 1.6


def _find_vosk_model() -> Path | None:
    for root in MODEL_SEARCH_DIRS:
        if not root.exists():
            continue
        preferred = root / "vosk-model-small-en-us-0.15"
        if preferred.is_dir():
            return preferred
        for child in sorted(root.iterdir()):
            if child.is_dir() and child.name.lower().startswith("vosk-model"):
                return child
    return None


def _speed_to_rate(speed: float) -> float:
    """Map UI speed (0.75..1.5) to QtTextToSpeech rate (-1.0..1.0)."""
    try:
        s = float(speed)
    except Exception:
        s = 1.0
    return max(-1.0, min(1.0, s - 1.0))


class VoiceBridge(QObject):
    speakingChanged = Signal(bool)
    listeningChanged = Signal(bool)
    modelLoadingChanged = Signal(bool)
    statusChanged = Signal(str)
    transcriptReady = Signal(str)
    voiceError = Signal(str)

    def __init__(self, parent=None):
        super().__init__(parent)
        self._speaking = False
        self._listening = False
        self._model_loading = False
        self._status = ""
        self._stop_event = threading.Event()
        self._vosk_model = None
        self._model_lock = threading.Lock()
        self._tts = None

        if _HAS_TTS:
            try:
                self._tts = QTextToSpeech(self)
                self._tts.stateChanged.connect(self._on_tts_state)
            except Exception as err:
                self._tts = None
                print("VoiceBridge TTS init skipped:", err)

    def _set_status(self, msg: str):
        if msg != self._status:
            self._status = msg
            self.statusChanged.emit(msg)

    def _set_speaking(self, val: bool):
        if val != self._speaking:
            self._speaking = val
            self.speakingChanged.emit(val)

    def _set_listening(self, val: bool):
        if val != self._listening:
            self._listening = val
            self.listeningChanged.emit(val)

    def _set_model_loading(self, val: bool):
        if val != self._model_loading:
            self._model_loading = val
            self.modelLoadingChanged.emit(val)

    def _on_tts_state(self, state):
        if not _HAS_TTS or QTextToSpeech is None:
            return
        self._set_speaking(state == QTextToSpeech.State.Speaking)

    def _pick_voice(self, gender: str):
        if self._tts is None or QVoice is None:
            return
        want = (gender or "").strip().lower()
        target_gender = QVoice.Gender.Female if want.startswith("f") else QVoice.Gender.Male
        try:
            voices = self._tts.availableVoices()
            for v in voices:
                if v.gender() == target_gender:
                    self._tts.setVoice(v)
                    return
            # Fallback heuristic by voice name if platform leaves gender Unknown
            hints = ("zira", "hazel", "susan", "female", "aria", "jenny") if want.startswith("f") else ("david", "mark", "george", "male", "guy")
            for v in voices:
                if any(h in v.name().lower() for h in hints):
                    self._tts.setVoice(v)
                    return
        except Exception:
            pass

    @Slot(str, float, str)
    def speak(self, text: str, speed: float = 1.0, gender: str = "Female"):
        clean = (text or "").strip()
        if not clean or self._tts is None:
            self._set_speaking(False)
            return
        try:
            self._tts.stop()
            self._tts.setRate(_speed_to_rate(speed))
            self._pick_voice(gender)
            self._set_speaking(True)
            self._tts.say(clean)
        except Exception as err:
            self._set_speaking(False)
            self.voiceError.emit(f"Could not read answer aloud: {err}")

    @Slot()
    def stop(self):
        if self._tts is not None:
            try:
                self._tts.stop()
            except Exception:
                pass
        self._set_speaking(False)

    # ---------- Offline Vosk Speech-to-Text ----------
    def _ensure_model_loaded(self, model_path: Path) -> bool:
        with self._model_lock:
            if self._vosk_model is not None:
                return True
            self._set_model_loading(True)
            self._set_status("Loading offline voice model...")
            try:
                vosk.SetLogLevel(-1)
                self._vosk_model = vosk.Model(str(model_path))
                return True
            except Exception as err:
                self.voiceError.emit(f"Could not load the Vosk model: {err}")
                return False
            finally:
                self._set_model_loading(False)

    def _listen_worker(self, model_path: Path):
        if not self._ensure_model_loaded(model_path):
            self._set_status("")
            self._set_listening(False)
            return

        if self._stop_event.is_set():
            self._set_status("")
            self._set_listening(False)
            return

        audio_q: queue.Queue = queue.Queue()
        try:
            rec = vosk.KaldiRecognizer(self._vosk_model, SAMPLE_RATE)
        except Exception as err:
            self.voiceError.emit(f"Voice recognizer error: {err}")
            self._set_status("")
            self._set_listening(False)
            return

        def callback(indata, frames, time_info, status):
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
            self.voiceError.emit("No working microphone was found. Check your mic connection and Windows privacy settings.")
            self._set_status("")
            self._set_listening(False)
            return

        self._set_status("Listening... speak now")
        start = time.monotonic()
        last_speech = None
        final_parts = []
        heard_partial = ""

        try:
            with stream:
                while not self._stop_event.is_set():
                    elapsed = time.monotonic() - start
                    if elapsed >= MAX_LISTEN_SECONDS:
                        break
                    try:
                        chunk = audio_q.get(timeout=0.15)
                    except queue.Empty:
                        continue

                    if rec.AcceptWaveform(chunk):
                        res = json.loads(rec.Result() or "{}")
                        txt = (res.get("text") or "").strip()
                        if txt:
                            final_parts.append(txt)
                            last_speech = time.monotonic()
                    else:
                        part = json.loads(rec.PartialResult() or "{}")
                        ptxt = (part.get("partial") or "").strip()
                        if ptxt:
                            heard_partial = ptxt
                            last_speech = time.monotonic()

                    if last_speech is not None and (time.monotonic() - last_speech) >= SILENCE_STOP_SECONDS:
                        break

                tail = json.loads(rec.FinalResult() or "{}")
                ttxt = (tail.get("text") or "").strip()
                if ttxt:
                    final_parts.append(ttxt)
        except Exception as err:
            self.voiceError.emit(f"Microphone recording stopped unexpectedly: {err}")
            self._set_status("")
            self._set_listening(False)
            return

        transcript = " ".join(final_parts).strip() or heard_partial.strip()
        self._set_status("")
        self._set_listening(False)

        if transcript:
            self.transcriptReady.emit(transcript)
        else:
            self.voiceError.emit("Nothing was heard. Please try speaking a bit closer to the microphone.")

    @Slot()
    def startListening(self):
        if self._listening or self._model_loading:
            return
        if not (_HAS_VOSK and _HAS_SD):
            missing = []
            if not _HAS_VOSK:
                missing.append("vosk")
            if not _HAS_SD:
                missing.append("sounddevice")
            self.voiceError.emit(
                f"Voice input needs {' and '.join(missing)}. Run: pip install {' '.join(missing)}"
            )
            return

        model_path = _find_vosk_model()
        if model_path is None:
            self.voiceError.emit(
                "Offline voice model is missing. Extract vosk-model-small-en-us-0.15 into assets/models/ (or data/models/)."
            )
            return

        # Stop TTS so the mic doesn't transcribe the assistant itself
        self.stop()
        self._stop_event.clear()
        self._set_listening(True)
        threading.Thread(target=self._listen_worker, args=(model_path,), daemon=True).start()

    @Slot()
    def stopListening(self):
        self._stop_event.set()
        if not self._model_loading:
            self._set_status("")

    @Slot()
    def toggleListening(self):
        if self._listening:
            self.stopListening()
        else:
            self.startListening()

    # Properties exposed to QML
    @Property(bool, notify=speakingChanged)
    def speaking(self) -> bool:
        return self._speaking

    @Property(bool, notify=listeningChanged)
    def listening(self) -> bool:
        return self._listening

    @Property(bool, notify=modelLoadingChanged)
    def modelLoading(self) -> bool:
        return self._model_loading

    @Property(str, notify=statusChanged)
    def statusText(self) -> str:
        return self._status

    @Property(bool, constant=True)
    def ttsAvailable(self) -> bool:
        return _HAS_TTS and self._tts is not None

    @Property(bool, constant=True)
    def sttAvailable(self) -> bool:
        return _HAS_VOSK and _HAS_SD

    @Property(bool, constant=True)
    def modelFound(self) -> bool:
        return _find_vosk_model() is not None
