import psutil
from fastapi import APIRouter, Depends

from backend.api.deps import get_inference_backend, get_settings
from backend.config import AppSettings
from backend.core.interfaces import InferenceBackend
from backend.db.credentials import retrieve_api_key, store_api_key

router = APIRouter(prefix="/llm", tags=["llm"])


@router.get("/status")
def get_llm_status(
    inference: InferenceBackend = Depends(get_inference_backend),
    settings: AppSettings = Depends(get_settings),
):
    ram_gb = psutil.virtual_memory().total / (1024**3)
    return {
        "backend": "local" if inference.is_local else "cloud",
        "model": inference.model_name,
        "tier": "local" if inference.is_local else "cloud",
        "ram_gb": round(ram_gb, 1),
    }


@router.post("/cloud/configure")
def configure_cloud(provider: str, api_key: str):
    """Store cloud LLM API key in OS keychain."""
    store_api_key(provider, api_key)
    return {"status": "configured", "provider": provider}


@router.post("/switch")
def switch_backend(backend: str):
    """Stub for MVP — cloud backend switching not yet implemented."""
    return {"status": "not_implemented", "requested": backend}
