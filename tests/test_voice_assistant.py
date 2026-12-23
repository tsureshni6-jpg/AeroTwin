"""tests/test_voice_assistant.py - State machine tests for Aero using fake events (no audio)."""
from pathlib import Path
from PySide6.QtCore import QObject, Signal
import pytest

from bridge.voice_assistant import (
    GREETING_TEXT,
    STATE_GREETING,
    STATE_LISTENING,
    STATE_OFF,
    STATE_PROCESSING,
    STATE_SPEAKING,
    STATE_WAKE,
    SpeechEngine,
    VoiceAssistant,
)


class FakeSpeech(SpeechEngine):
    def __init__(self):
        super().__init__()
        self.spoken = []
        self.stops = 0

    def speak(self, text: str, speed: float = 1.0, gender: str = "Female"):
        self.spoken.append((text, speed, gender))

    def stop(self):
        self.stops += 1


class FakeAssistant(QObject):
    answerReady = Signal(str)

    def __init__(self):
        super().__init__()
        self.asked = []

    def ask(self, text: str):
        self.asked.append(text)
        self.answerReady.emit(f"Echo: {text}")


def make_aero(tmp_path: Path):
    speech = FakeSpeech()
    engine = FakeAssistant()
    aero = VoiceAssistant(
        assistant_engine=engine,
        speech_engine=speech,
        settings_path=tmp_path / "voice_settings.json",
    )
    states = []
    aero.stateChanged.connect(states.append)
    return aero, speech, engine, states


def test_full_conversation_loop(tmp_path):
    aero, speech, engine, states = make_aero(tmp_path)
    assert aero.state == STATE_OFF

    # Simulate entering WAKE_LISTENING -> hearing "hey aero"
    aero._set_state(STATE_WAKE)
    aero._handle_wake()
    assert aero.state == STATE_GREETING
    assert speech.spoken[-1][0] == GREETING_TEXT

    # Greeting finishes -> LISTENING
    aero._on_speech_finished()
    assert aero.state == STATE_LISTENING

    # User asks a question -> PROCESSING -> SPEAKING -> back to LISTENING
    aero._handle_utterance("Hottest blade?")
    assert engine.asked == ["Hottest blade?"]
    assert aero.state == STATE_SPEAKING
    assert speech.spoken[-1][0] == "Echo: Hottest blade?"

    aero._on_speech_finished()
    assert aero.state == STATE_LISTENING

    # Exit phrase returns to WAKE_LISTENING
    aero._handle_utterance("thanks")
    assert aero.state == STATE_WAKE


def test_silence_timeout_returns_to_wake(tmp_path):
    aero, _, _, _ = make_aero(tmp_path)
    aero._set_state(STATE_WAKE)
    aero._handle_wake()
    aero._on_speech_finished()
    assert aero.state == STATE_LISTENING

    aero._handle_silence_timeout()
    assert aero.state == STATE_WAKE


def test_interrupt_stops_speech_and_listens(tmp_path):
    aero, speech, _, _ = make_aero(tmp_path)
    aero._set_state(STATE_WAKE)
    aero._handle_wake()
    aero._on_speech_finished()
    aero._handle_utterance("System status?")
    assert aero.state == STATE_SPEAKING

    aero._handle_interrupt()
    assert speech.stops >= 1
    assert aero.state == STATE_LISTENING


def test_stop_and_mic_off_shutdown(tmp_path):
    aero, speech, _, _ = make_aero(tmp_path)
    aero._set_state(STATE_WAKE)
    aero._handle_wake()
    aero.stop()
    assert speech.stops >= 1
    assert aero.state == STATE_WAKE

    # Turning mic off must transition to OFF and persist in voice_settings.json
    aero.setMicEnabled(False)
    assert aero.state == STATE_OFF
    assert not aero.micEnabled
    assert (tmp_path / "voice_settings.json").exists()
