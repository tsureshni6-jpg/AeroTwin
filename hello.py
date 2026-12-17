"""hello.py - Windows Hello (fingerprint, face or PIN) through winrt."""
import asyncio

try:
    from winrt.windows.security.credentials.ui import (
        UserConsentVerificationResult,
        UserConsentVerifier,
        UserConsentVerifierAvailability,
    )
    HAVE_WINRT = True
except Exception: # not Windows, or the winrt packages are not installed
    HAVE_WINRT = False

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
    try:
        result = asyncio.run(_ask(message))
    except Exception:
        return "failed"
    if result == UserConsentVerificationResult.VERIFIED:
        return "verified"
    if result == UserConsentVerificationResult.CANCELED:
        return "cancelled"
    return "failed"