from functools import lru_cache
from pathlib import Path

from pydantic_settings import BaseSettings


class AppSettings(BaseSettings):
    SQLITE_DB_PATH: str = str(Path.home() / ".local/share/DBGuree/dbguree.db")
    CHROMA_PERSIST_DIR: str = str(Path.home() / ".local/share/DBGuree/chroma")
    MODELS_DIR: str = str(Path.home() / ".local/share/DBGuree/models")
    LOG_LEVEL: str = "warning"
    MAX_ROW_LIMIT: int = 10000

    class Config:
        env_prefix = "DBGUREE_"


@lru_cache(maxsize=1)
def get_settings() -> AppSettings:
    settings = AppSettings()
    # Ensure directories exist
    Path(settings.SQLITE_DB_PATH).parent.mkdir(parents=True, exist_ok=True)
    Path(settings.CHROMA_PERSIST_DIR).mkdir(parents=True, exist_ok=True)
    Path(settings.MODELS_DIR).mkdir(parents=True, exist_ok=True)
    return settings
