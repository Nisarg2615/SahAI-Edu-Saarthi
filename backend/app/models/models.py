from sqlalchemy import Column, String, Integer, Float, Boolean, Date, DateTime, ForeignKey, Text
from sqlalchemy.orm import relationship
from datetime import datetime
import uuid

from app.core.database import Base

def generate_uuid():
    return str(uuid.uuid4())

class Teacher(Base):
    __tablename__ = "teachers"

    teacher_id = Column(String, primary_key=True, default=generate_uuid)
    name = Column(String, nullable=False)
    phone = Column(String, unique=True, nullable=False)
    school_code = Column(String, nullable=False)
    pin_hash = Column(String, nullable=False)
    preferred_language = Column(String, default="en")
    created_at = Column(DateTime, default=datetime.utcnow)
    synced_at = Column(DateTime, nullable=True)

    students = relationship("Student", back_populates="teacher")

class Student(Base):
    __tablename__ = "students"

    student_id = Column(String, primary_key=True, default=generate_uuid)
    teacher_id = Column(String, ForeignKey("teachers.teacher_id"), nullable=False)
    name = Column(String, nullable=False)
    roll_number = Column(String, nullable=True)
    gender = Column(String, nullable=True)
    dob = Column(Date, nullable=True)
    primary_language = Column(String, default="hi")
    grade = Column(Integer, nullable=True)
    section = Column(String, nullable=True)
    has_disability = Column(Boolean, default=False)
    disability_type = Column(String, nullable=True)
    is_migrant = Column(Boolean, default=False)
    parent_contact = Column(String, nullable=True)
    notes = Column(Text, nullable=True)
    is_active = Column(Boolean, default=True)
    created_at = Column(DateTime, default=datetime.utcnow)
    synced_at = Column(DateTime, nullable=True)

    teacher = relationship("Teacher", back_populates="students")
    attendance_records = relationship("Attendance", back_populates="student")
    assessment_scores = relationship("AssessmentScore", back_populates="student")

class Attendance(Base):
    __tablename__ = "attendance"

    attendance_id = Column(String, primary_key=True, default=generate_uuid)
    student_id = Column(String, ForeignKey("students.student_id"), nullable=False)
    teacher_id = Column(String, nullable=False)  # For easier querying
    date = Column(Date, nullable=False)
    status = Column(String, nullable=False) # present, absent, late
    created_at = Column(DateTime, default=datetime.utcnow)
    synced_at = Column(DateTime, nullable=True)

    student = relationship("Student", back_populates="attendance_records")

class Assessment(Base):
    __tablename__ = "assessments"

    assessment_id = Column(String, primary_key=True, default=generate_uuid)
    teacher_id = Column(String, ForeignKey("teachers.teacher_id"), nullable=False)
    title = Column(String, nullable=False)
    subject = Column(String, nullable=False)
    assessment_type = Column(String, nullable=True)
    total_marks = Column(Float, nullable=False)
    date_conducted = Column(Date, nullable=False)
    notes = Column(Text, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)
    synced_at = Column(DateTime, nullable=True)

    scores = relationship("AssessmentScore", back_populates="assessment")

class AssessmentScore(Base):
    __tablename__ = "assessment_scores"

    score_id = Column(String, primary_key=True, default=generate_uuid)
    assessment_id = Column(String, ForeignKey("assessments.assessment_id"), nullable=False)
    student_id = Column(String, ForeignKey("students.student_id"), nullable=False)
    marks_obtained = Column(Float, nullable=True)
    attempted = Column(Boolean, default=True)
    synced_at = Column(DateTime, nullable=True)

    assessment = relationship("Assessment", back_populates="scores")
    student = relationship("Student", back_populates="assessment_scores")

class Observation(Base):
    __tablename__ = "observations"

    observation_id = Column(String, primary_key=True, default=generate_uuid)
    student_id = Column(String, ForeignKey("students.student_id"), nullable=False)
    teacher_id = Column(String, ForeignKey("teachers.teacher_id"), nullable=False)
    date = Column(Date, nullable=False)
    tags = Column(String, nullable=True) # Stored as JSON string
    free_text = Column(Text, nullable=True)
    subject = Column(String, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)
    synced_at = Column(DateTime, nullable=True)

class RiskScore(Base):
    __tablename__ = "risk_scores"

    risk_id = Column(String, primary_key=True, default=generate_uuid)
    student_id = Column(String, ForeignKey("students.student_id"), nullable=False)
    computed_at = Column(DateTime, default=datetime.utcnow)
    risk_score = Column(Float, nullable=False)
    risk_level = Column(String, nullable=False) # HIGH, MEDIUM, LOW
    contributing_factors = Column(String, nullable=True) # JSON array of strings

class ActivityLibrary(Base):
    __tablename__ = "activity_library"

    activity_id = Column(String, primary_key=True)
    title = Column(String, nullable=False)
    title_hi = Column(String, nullable=True)
    description = Column(Text, nullable=False)
    description_hi = Column(Text, nullable=True)
    subject = Column(String, nullable=False)
    grade_min = Column(Integer, nullable=True)
    grade_max = Column(Integer, nullable=True)
    gap_type = Column(String, nullable=False)
    time_required_mins = Column(Integer, nullable=True)
    resource_needed = Column(String, nullable=True)
    inclusive = Column(Boolean, default=True)
    ncert_reference = Column(String, nullable=True)
    languages = Column(String, nullable=True) # JSON array of strings

class Recommendation(Base):
    __tablename__ = "recommendations"

    recommendation_id = Column(String, primary_key=True, default=generate_uuid)
    student_id = Column(String, ForeignKey("students.student_id"), nullable=False)
    activity_id = Column(String, ForeignKey("activity_library.activity_id"), nullable=False)
    generated_at = Column(DateTime, default=datetime.utcnow)
    status = Column(String, default="pending") # pending, tried, saved, dismissed
    outcome = Column(String, nullable=True) # helped, partly, did_not_help
    teacher_note = Column(Text, nullable=True)
    tried_at = Column(DateTime, nullable=True)
