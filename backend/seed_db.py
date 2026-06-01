from app.core.database import SessionLocal, Base, engine
from app.models.models import Teacher, Student, ActivityLibrary
from app.core.security import get_password_hash
import json

def seed():
    # Create tables
    Base.metadata.create_all(bind=engine)
    db = SessionLocal()
    try:
        # Check if teacher exists
        teacher = db.query(Teacher).filter(Teacher.phone == "9999999999").first()
        if not teacher:
            print("Seeding Priya Teacher...")
            hashed_pin = get_password_hash("1234")
            teacher = Teacher(
                teacher_id="T001",
                name="Priya Teacher",
                phone="9999999999",
                school_code="DEMO01",
                pin_hash=hashed_pin,
                preferred_language="en"
            )
            db.add(teacher)
            db.commit()
            db.refresh(teacher)
            print("Teacher seeded successfully!")
        else:
            print("Teacher already exists.")

        # Seed students if they don't exist
        student_count = db.query(Student).filter(Student.teacher_id == "T001").count()
        if student_count == 0:
            print("Seeding students...")
            mock_students = [
                {'id': 'S001', 'name': 'Ravi Kumar',  'roll':'12'},
                {'id': 'S002', 'name': 'Pooja Singh', 'roll':'14'},
                {'id': 'S003', 'name': 'Aasha Patel', 'roll':'01'},
                {'id': 'S004', 'name': 'Gaurav Mehta','roll':'08'}
            ]
            for s in mock_students:
                student = Student(
                    student_id=s['id'],
                    teacher_id="T001",
                    name=s['name'],
                    roll_number=s['roll'],
                    grade=5,
                    section='A'
                )
                db.add(student)
            db.commit()
            print("Students seeded successfully!")
        else:
            print("Students already exist.")

        # Seed activity library if empty
        activity_count = db.query(ActivityLibrary).count()
        if activity_count == 0:
            print("Seeding activities...")
            activities = [
                ActivityLibrary(
                    activity_id='ACT_MATH_G3_NUMPLACE',
                    title='Number Place Value — Abacus/Beads Activity',
                    title_hi='स्थान मान - मोती गतिविधि',
                    description='Use abacus or beads to demonstrate units, tens, hundreds',
                    description_hi='इकाई, दहाई, सैकड़ा दर्शाने के लिए मोतियों का उपयोग करें',
                    subject='Mathematics',
                    grade_min=3,
                    grade_max=5,
                    gap_type='numeracy_place_value, struggling_with_numbers',
                    time_required_mins=15,
                    resource_needed='abacus or 30 beads',
                    inclusive=True,
                    ncert_reference='Class 3, Chapter 2',
                    languages=json.dumps(["en", "hi"])
                ),
                ActivityLibrary(
                    activity_id='ACT_LIT_G1_PHONICS',
                    title='Letter Sound Match — Flashcards',
                    title_hi='अक्षर ध्वनि मिलान',
                    description='Match printed letter flashcards to the corresponding sound spoken by the teacher.',
                    description_hi='फ्लैशकार्ड को ध्वनि से मिलाएं।',
                    subject='Language',
                    grade_min=1,
                    grade_max=3,
                    gap_type='literacy_phonics, struggling_with_reading',
                    time_required_mins=10,
                    resource_needed='Printed Flashcards',
                    inclusive=True,
                    ncert_reference='Foundational Literacy',
                    languages=json.dumps(["en", "hi"])
                ),
                ActivityLibrary(
                    activity_id='ACT_ATTEND_HOME_VISIT',
                    title='Parent Discussion regarding Attendance',
                    title_hi='उपस्थिति के संबंध में माता-पिता से चर्चा',
                    description='Schedule a brief call or meeting with the parent to understand reasons for prolonged absence.',
                    description_hi='अनुपस्थिति के कारण को समझने के लिए माता-पिता को कॉल करें।',
                    subject='General',
                    grade_min=1,
                    grade_max=8,
                    gap_type='attendance_followup, critically_low_attendance',
                    time_required_mins=20,
                    resource_needed='Phone',
                    inclusive=True,
                    ncert_reference='N/A',
                    languages=json.dumps(["en", "hi", "mr", "ta"])
                )
            ]
            db.add_all(activities)
            db.commit()
            print("Activities seeded successfully!")
        else:
            print("Activities already exist.")

    finally:
        db.close()

if __name__ == "__main__":
    seed()
