from pydantic_settings import BaseSettings
from typing import List


class Settings(BaseSettings):
    # Database
    database_url: str = "sqlite:///./play_more_collector.db"
    
    # Moondream AI
    moondream_api_key: str = ""
    moondream_base_url: str = "https://api.moondream.ai"
    
    # FastAPI
    secret_key: str = "your-secret-key-change-this-in-production"
    algorithm: str = "HS256"
    access_token_expire_minutes: int = 30
    
    # CORS - Allow mobile access from local network
    cors_origins: List[str] = [
        "http://localhost:3000", 
        "http://127.0.0.1:3000",
        "http://0.0.0.0:3000",
        "https://localhost:3000",
        "https://127.0.0.1:3000",
        "https://192.168.1.170:3000"
    ]
    
    # Allow any origin for mobile testing (can be restricted in production)
    cors_allow_any_origin: bool = True
    
    class Config:
        env_file = ".env"


settings = Settings()
