from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from app.core.database import engine, Base
from app.models import models
from app.api.endpoints import router as api_router
from app.api.auth import router as auth_router
from app.api.sync import router as sync_router

# Create database tables
Base.metadata.create_all(bind=engine)

app = FastAPI(title="EduSaarthi AI API", version="1.0.0")

# Configure CORS Middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # For production, specify the actual domains
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(auth_router, prefix="/v1/auth", tags=["auth"])
app.include_router(sync_router, prefix="/v1/sync", tags=["sync"])
app.include_router(api_router, prefix="/v1", tags=["api"])

@app.get("/")
def read_root():
    return {"message": "Welcome to EduSaarthi AI API"}

