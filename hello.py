"""hello.py - Windows Hello (fingerprint, face or PIN) through winrt."""
import asyncio
import threading
import time

try:
    from winrt.windows.security.credentials.ui import (
        UserConsentVerificationResult,
        UserConsentVerifier,
        UserConsentVerifierAvailability,
    )
    HAVE_WINRT = True
except Exception:  # not Windows, or the winrt packages are not installed
    HAVE_WINRT = False


def _bring_to_front():
    """Pushes the Windows Security window to the front (Windows only)."""
    try:
        import ctypes
        user32 = ctypes.windll.user32
        for _ in range(40):  # tries for about 4 seconds
            hwnd = user32.FindWindowW("Credential Dialog Xaml Host", None)
            if hwnd:
                user32.ShowWindow(hwnd, 9)  # 9 = restore
                user32.SetForegroundWindow(hwnd)
                return
            time.sleep(0.1)
    except Exception:
        pass


async def _check():
    return await UserConsentVerifier.check_availability_async()


async def _ask(message):
    return await UserConsentVerifier.request_verification_async(message)


def availability():
    """'available', 'no_winrt', 'not_set_up' or 'error'."""
    if not HAVE_WINRT:
        return "no_winrt"
    try:
        status = asyncio.run(_check())
    except Exception:
        return "error"
    return "available" if status == UserConsentVerifierAvailability.AVAILABLE else "not_set_up"


def verify(message="Sign in to AeroTwin"):
    """Shows the Windows Hello window. Returns 'verified', 'cancelled' or 'failed'."""
    if not HAVE_WINRT:
        return "failed"
    threading.Thread(target=_bring_to_front, daemon=True).start()
    try:
        result = asyncio.run(_ask(message))
    except Exception:
        return "failed"
    if result == UserConsentVerificationResult.VERIFIED:
        return "verified"
    if result == UserConsentVerificationResult.CANCELED:
        return "cancelled"
    return "failed"
