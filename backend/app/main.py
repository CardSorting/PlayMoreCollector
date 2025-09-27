from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
import os
from .config import settings
from .database import engine
from .models import Base
from .routers import collections, cards, game_types

# Create database tables
Base.metadata.create_all(bind=engine)

# Create FastAPI app
app = FastAPI(
    title="PlayMore Collector API",
    description="API for managing trading card collections with AI-powered card recognition",
    version="1.0.0"
)

# CORS middleware - Configure for mobile access
cors_origins = ["*"] if settings.cors_allow_any_origin else settings.cors_origins

app.add_middleware(
    CORSMiddleware,
    allow_origins=cors_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Static files for uploaded images
if not os.path.exists("uploads"):
    os.makedirs("uploads")
app.mount("/uploads", StaticFiles(directory="uploads"), name="uploads")

# Include routers
app.include_router(collections.router)
app.include_router(cards.router)
app.include_router(game_types.router)


@app.get("/")
async def root():
    return {"message": "PlayMore Collector API", "version": "1.0.0"}


@app.get("/health")
async def health_check():
    return {"status": "healthy"}
