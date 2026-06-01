from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from typing import List, Optional, Dict
from pydantic import BaseModel
from datetime import date, datetime

from app.core.database import get_db
from app.models.models import (
    Student, Teacher, Attendance, Assessment, 
    AssessmentScore, Observation, RiskScore, Recommendation, ActivityLibrary
)

router = APIRouter()

# --- Pydantic Schemas ---
class StudentCreate(BaseModel):
    name: str
    roll_number: Optional[str] = None
    teacher_id: str
    gender: Optional[str] = None
    dob: Optional[str] = None
    primary_language: Optional[str] = "hi"
    grade: Optional[int] = 5
    section: Optional[str] = "A"
    has_disability: Optional[bool] = False
    disability_type: Optional[str] = None
    is_migrant: Optional[bool] = False
    parent_contact: Optional[str] = None
    notes: Optional[str] = None

class AttendanceItem(BaseModel):
    student_id: str
    status: str

class AttendanceBulkCreate(BaseModel):
    teacher_id: str
    date: str
    statuses: List[AttendanceItem]

class ScoreItem(BaseModel):
    student_id: str
    marks_obtained: float
    attempted: Optional[bool] = True

class AssessmentCreate(BaseModel):
    teacher_id: str
    title: str
    subject: str
    assessment_type: Optional[str] = "Quiz"
    total_marks: float
    date_conducted: str
    scores: List[ScoreItem]

class ObservationCreate(BaseModel):
    student_id: str
    teacher_id: str
    date: str
    tags: List[str]
    free_text: Optional[str] = None
    subject: Optional[str] = "General"

class RecommendationAction(BaseModel):
    action: str # tried, saved, dismissed
    outcome: Optional[str] = None
    note: Optional[str] = None

# --- Student Endpoints ---
@router.post("/students")
def create_student(student: StudentCreate, db: Session = Depends(get_db)):
    parsed_dob = None
    if student.dob:
        try:
            parsed_dob = datetime.strptime(student.dob, "%Y-%m-%d").date()
        except:
            pass
    db_student = Student(
        name=student.name,
        roll_number=student.roll_number,
        teacher_id=student.teacher_id,
        gender=student.gender,
        dob=parsed_dob,
        primary_language=student.primary_language,
        grade=student.grade,
        section=student.section,
        has_disability=student.has_disability,
        disability_type=student.disability_type,
        is_migrant=student.is_migrant,
        parent_contact=student.parent_contact,
        notes=student.notes
    )
    db.add(db_student)
    db.commit()
    db.refresh(db_student)
    return db_student

@router.get("/students/{teacher_id}")
def get_students(teacher_id: str, db: Session = Depends(get_db)):
    return db.query(Student).filter(Student.teacher_id == teacher_id, Student.is_active == True).all()

@router.get("/students/student/{student_id}")
def get_student_by_id(student_id: str, db: Session = Depends(get_db)):
    student = db.query(Student).filter(Student.student_id == student_id).first()
    if not student:
        raise HTTPException(status_code=404, detail="Student not found")
    return student

@router.put("/students/{student_id}")
def update_student(student_id: str, student_data: StudentCreate, db: Session = Depends(get_db)):
    student = db.query(Student).filter(Student.student_id == student_id).first()
    if not student:
        raise HTTPException(status_code=404, detail="Student not found")
    for key, value in student_data.dict(exclude_unset=True).items():
        if key == 'dob' and value:
            try:
                setattr(student, 'dob', datetime.strptime(value, "%Y-%m-%d").date())
            except:
                pass
        else:
            setattr(student, key, value)
    db.commit()
    db.refresh(student)
    return student

# --- Attendance Endpoints ---
@router.post("/attendance/bulk")
def mark_attendance_bulk(data: AttendanceBulkCreate, db: Session = Depends(get_db)):
    try:
        parsed_date = datetime.strptime(data.date, "%Y-%m-%d").date()
    except:
        parsed_date = date.today()

    records = []
    for item in data.statuses:
        # Check if already exists
        existing = db.query(Attendance).filter(
            Attendance.student_id == item.student_id,
            Attendance.date == parsed_date
        ).first()

        if existing:
            existing.status = item.status
            records.append(existing)
        else:
            new_record = Attendance(
                student_id=item.student_id,
                teacher_id=data.teacher_id,
                date=parsed_date,
                status=item.status
            )
            db.add(new_record)
            records.append(new_record)
    db.commit()
    return {"message": f"Successfully marked attendance for {len(records)} students."}

# --- Assessment Endpoints ---
@router.post("/assessments")
def create_assessment(data: AssessmentCreate, db: Session = Depends(get_db)):
    try:
        parsed_date = datetime.strptime(data.date_conducted, "%Y-%m-%d").date()
    except:
        parsed_date = date.today()

    new_assessment = Assessment(
        teacher_id=data.teacher_id,
        title=data.title,
        subject=data.subject,
        assessment_type=data.assessment_type,
        total_marks=data.total_marks,
        date_conducted=parsed_date
    )
    db.add(new_assessment)
    db.commit()
    db.refresh(new_assessment)

    for item in data.scores:
        new_score = AssessmentScore(
            assessment_id=new_assessment.assessment_id,
            student_id=item.student_id,
            marks_obtained=item.marks_obtained,
            attempted=item.attempted
        )
        db.add(new_score)
    db.commit()
    return new_assessment

@router.get("/assessments/{teacher_id}")
def get_assessments(teacher_id: str, db: Session = Depends(get_db)):
    return db.query(Assessment).filter(Assessment.teacher_id == teacher_id).all()

# --- Observation Endpoints ---
@router.post("/observations")
def create_observation(data: ObservationCreate, db: Session = Depends(get_db)):
    try:
        parsed_date = datetime.strptime(data.date, "%Y-%m-%d").date()
    except:
        parsed_date = date.today()

    new_obs = Observation(
        student_id=data.student_id,
        teacher_id=data.teacher_id,
        date=parsed_date,
        tags=str(data.tags),
        free_text=data.free_text,
        subject=data.subject
    )
    db.add(new_obs)
    db.commit()
    db.refresh(new_obs)
    return new_obs

# --- Recommendations Endpoints ---
@router.get("/recommendations/student/{student_id}")
def get_recommendations_for_student(student_id: str, db: Session = Depends(get_db)):
    student = db.query(Student).filter(Student.student_id == student_id).first()
    if not student:
        raise HTTPException(status_code=404, detail="Student not found")
    
    # Query default activities from activity library that match student grade
    activities = db.query(ActivityLibrary).filter(
        ActivityLibrary.grade_min <= student.grade,
        ActivityLibrary.grade_max >= student.grade
    ).limit(3).all()
    return activities

@router.post("/recommendations/{recommendation_id}/action")
def log_recommendation_action(recommendation_id: str, action_data: RecommendationAction, db: Session = Depends(get_db)):
    existing = db.query(Recommendation).filter(Recommendation.recommendation_id == recommendation_id).first()
    if not existing:
        raise HTTPException(status_code=404, detail="Recommendation not found")
    
    existing.status = action_data.action
    existing.outcome = action_data.outcome
    existing.teacher_note = action_data.note
    if action_data.action == 'tried':
        existing.tried_at = datetime.utcnow()
    db.commit()
    return {"message": "Action updated successfully"}

# --- School Leader aggregates ---
@router.get("/reports/school-leader")
def get_school_leader_reports(db: Session = Depends(get_db)):
    total_students = db.query(Student).filter(Student.is_active == True).count()
    
    # query latest risk count
    high_risk = db.query(RiskScore).filter(RiskScore.risk_level == "HIGH").count()
    
    # query avg attendance
    present_records = db.query(Attendance).filter(Attendance.status.in_(["present", "late"])).count()
    total_records = db.query(Attendance).count()
    avg_att = (present_records / total_records) if total_records > 0 else 0.85
    
    return {
        "total_students": total_students,
        "high_risk_students": high_risk,
        "avg_attendance": avg_att
    }
