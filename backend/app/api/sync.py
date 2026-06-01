import json
from datetime import date, datetime
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from typing import List, Any, Dict
from pydantic import BaseModel

from app.core.database import get_db
from app.models.models import (
    Teacher, Student, Attendance, Assessment, 
    AssessmentScore, Observation, RiskScore, Recommendation
)

router = APIRouter()

class SyncPayload(BaseModel):
    sync_id: str
    table_name: str
    record_id: str
    operation: str
    payload: str
    created_at: str

class PushRequest(BaseModel):
    changes: List[SyncPayload]

MODEL_MAP = {
    "teachers": (Teacher, "teacher_id"),
    "students": (Student, "student_id"),
    "attendance": (Attendance, "attendance_id"),
    "assessments": (Assessment, "assessment_id"),
    "assessment_scores": (AssessmentScore, "score_id"),
    "observations": (Observation, "observation_id"),
    "recommendations": (Recommendation, "recommendation_id"),
    "risk_scores": (RiskScore, "risk_id")
}

def parse_val(col_type, val):
    if val is None:
        return None
    type_str = str(col_type).upper()
    if "DATE" in type_str and "DATETIME" not in type_str:
        if isinstance(val, str):
            try:
                return datetime.strptime(val.split("T")[0], "%Y-%m-%d").date()
            except Exception:
                pass
    elif "DATETIME" in type_str or "TIMESTAMP" in type_str:
        if isinstance(val, str):
            try:
                val_clean = val.replace("Z", "")
                if "." in val_clean:
                    val_clean = val_clean.split(".")[0]
                return datetime.fromisoformat(val_clean)
            except Exception:
                pass
    return val

@router.post("/push")
def push_changes(request: PushRequest, db: Session = Depends(get_db)):
    for change in request.changes:
        if change.table_name not in MODEL_MAP:
            continue
        
        model_class, pk_name = MODEL_MAP[change.table_name]
        try:
            payload_dict = json.loads(change.payload)
        except Exception:
            continue

        # Fetch existing record
        existing = db.query(model_class).filter(getattr(model_class, pk_name) == change.record_id).first()

        if existing:
            # Update attributes dynamically (last-write-wins)
            for col in model_class.__table__.columns:
                col_name = col.name
                if col_name in payload_dict:
                    val = parse_val(col.type, payload_dict[col_name])
                    setattr(existing, col_name, val)
            if hasattr(existing, "synced_at"):
                existing.synced_at = datetime.utcnow()
        else:
            # Insert new record
            init_args = {}
            for col in model_class.__table__.columns:
                col_name = col.name
                if col_name in payload_dict:
                    init_args[col_name] = parse_val(col.type, payload_dict[col_name])
            
            new_record = model_class(**init_args)
            if hasattr(new_record, "synced_at"):
                new_record.synced_at = datetime.utcnow()
            db.add(new_record)
    
    db.commit()
    return {"message": "Sync complete. All changes pushed."}

@router.get("/pull")
def pull_changes(last_synced: str, db: Session = Depends(get_db)):
    # Parse last_synced ISO string
    try:
        val_clean = last_synced.replace("Z", "")
        if "." in val_clean:
            val_clean = val_clean.split(".")[0]
        sync_time = datetime.fromisoformat(val_clean)
    except Exception:
        sync_time = datetime.min

    results = {}
    for table_name, (model_class, pk_name) in MODEL_MAP.items():
        # Query items created or modified since last_synced
        query = db.query(model_class)
        if hasattr(model_class, "created_at"):
            query = query.filter(model_class.created_at >= sync_time)
        elif hasattr(model_class, "synced_at"):
            query = query.filter(model_class.synced_at >= sync_time)
        
        records = query.all()
        
        # Serialize fields dynamically
        table_records = []
        for r in records:
            r_dict = {}
            for col in model_class.__table__.columns:
                val = getattr(r, col.name)
                if isinstance(val, (date, datetime)):
                    r_dict[col.name] = val.isoformat()
                else:
                    r_dict[col.name] = val
            table_records.append(r_dict)
            
        results[table_name] = table_records

    return results
