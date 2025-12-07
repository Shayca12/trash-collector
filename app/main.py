import logging
import signal
import time
from contextlib import asynccontextmanager
from typing import Dict

from fastapi import FastAPI, Response, status

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
)
logger = logging.getLogger("trash-collector")

# Graceful shutdown handling
@asynccontextmanager
async def lifespan(app: FastAPI):
    logger.info("Starting up Trash Collection Service...")
    yield
    logger.info("Shutting down Trash Collection Service...")

app = FastAPI(title="Trash Collection Service", lifespan=lifespan)

@app.get("/health")
async def health_check() -> Dict[str, str]:
    """
    Health check endpoint for Kubernetes liveness and readiness probes.
    """
    return {"status": "ok"}

@app.post("/collect")
async def collect_trash() -> Dict[str, str]:
    """
    Mock business logic endpoint to simulate trash collection.
    """
    logger.info("Received trash collection request.")
    # Simulate some work
    time.sleep(0.5)
    logger.info("Trash collection completed successfully.")
    return {"message": "Trash collected successfully", "items_processed": 42}

# Signal handling is managed by Uvicorn, but we can add custom handlers if needed.
# The lifespan context manager handles the shutdown event within the ASGI app.
