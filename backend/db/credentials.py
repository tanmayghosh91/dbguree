import keyring
from typing import Optional

SERVICE_NAME = "dbguree"


def store_credential(profile_id: str, secret: str) -> str:
    """Store connection password in OS keychain. Returns the key reference."""
    key = f"connection_{profile_id}"
    keyring.set_password(SERVICE_NAME, key, secret)
    return key


def retrieve_credential(credential_key: str) -> Optional[str]:
    return keyring.get_password(SERVICE_NAME, credential_key)


def delete_credential(credential_key: str) -> None:
    try:
        keyring.delete_password(SERVICE_NAME, credential_key)
    except keyring.errors.PasswordDeleteError:
        pass  # Already deleted — not an error


def store_api_key(provider: str, api_key: str) -> None:
    keyring.set_password(SERVICE_NAME, f"api_{provider}", api_key)


def retrieve_api_key(provider: str) -> Optional[str]:
    return keyring.get_password(SERVICE_NAME, f"api_{provider}")
