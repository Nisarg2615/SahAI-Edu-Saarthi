from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from pydantic import BaseModel
from app.core.database import get_db
from app.models.models import Teacher
from app.core.security import verify_password, create_access_token, get_password_hash
from datetime import timedelta
import os

router = APIRouter()

class LoginRequest(BaseModel):
    phone: str
    pin: str

class Token(BaseModel):
    access_token: str
    token_type: str
    teacher_id: str

class RegisterRequest(BaseModel):
    name: str
    phone: str
    school_code: str
    pin: str
    preferred_language: str = "en"

ACCESS_TOKEN_EXPIRE_MINUTES = 60 * 24  # 24 hours

@router.post("/login", response_model=Token)
def login(request: LoginRequest, db: Session = Depends(get_db)):
    teacher = db.query(Teacher).filter(Teacher.phone == request.phone).first()
    if not teacher or not verify_password(request.pin, teacher.pin_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Incorrect phone or PIN",
            headers={"WWW-Authenticate": "Bearer"},
        )
    access_token_expires = timedelta(minutes=ACCESS_TOKEN_EXPIRE_MINUTES)
    access_token = create_access_token(
        data={"sub": teacher.teacher_id}, expires_delta=access_token_expires
    )
    return {"access_token": access_token, "token_type": "bearer", "teacher_id": teacher.teacher_id}

@router.post("/register")
def register(request: RegisterRequest, db: Session = Depends(get_db)):
    existing = db.query(Teacher).filter(Teacher.phone == request.phone).first()
    if existing:
        raise HTTPException(status_code=400, detail="Phone number already registered")
    
    hashed_pin = get_password_hash(request.pin)
    new_teacher = Teacher(
        name=request.name,
        phone=request.phone,
        school_code=request.school_code,
        pin_hash=hashed_pin,
        preferred_language=request.preferred_language
    )
    db.add(new_teacher)
    db.commit()
    db.refresh(new_teacher)
    return {"teacher_id": new_teacher.teacher_id, "message": "Registered successfully"}
