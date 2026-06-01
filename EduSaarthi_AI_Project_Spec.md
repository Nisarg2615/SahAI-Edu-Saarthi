# EduSaarthi AI — Complete Project Specification
> **Version:** 1.0 (Prototype / MVP)  
> **Tagline:** Every Learner. Every Step.  
> **Target:** Offline-First, AI-Powered Intervention Copilot for Teachers

---

## Table of Contents

1. [Project Overview](#1-project-overview)
2. [Problem Statement](#2-problem-statement)
3. [Solution Philosophy](#3-solution-philosophy)
4. [Target Users & Their Goals](#4-target-users--their-goals)
5. [Prototype Scope (MVP)](#5-prototype-scope-mvp)
6. [Feature Specifications](#6-feature-specifications)
7. [UI/UX Design Guidelines](#7-uiux-design-guidelines)
8. [Screen-by-Screen Wireframe Description](#8-screen-by-screen-wireframe-description)
9. [AI/ML System Design](#9-aiml-system-design)
10. [Data Models & Schema](#10-data-models--schema)
11. [API Specification](#11-api-specification)
12. [Tech Stack](#12-tech-stack)
13. [System Architecture](#13-system-architecture)
14. [Offline-First Implementation](#14-offline-first-implementation)
15. [Multilingual Support](#15-multilingual-support)
16. [Security & Privacy](#16-security--privacy)
17. [Testing & Evaluation Plan](#17-testing--evaluation-plan)
18. [Implementation Roadmap](#18-implementation-roadmap)
19. [Responsible AI Guidelines](#19-responsible-ai-guidelines)
20. [Appendix — Algorithms & Formulas](#20-appendix--algorithms--formulas)

---

## 1. Project Overview

**EduSaarthi AI** is an offline-first, AI-powered intervention copilot built for teachers in Indian classrooms — especially in low-resource, low-connectivity, and multilingual environments. It enables early detection of student learning gaps, provides actionable AI-driven intervention recommendations, and tracks student progress over time — all with minimal teacher effort.

### Core Value Proposition
| Without EduSaarthi | With EduSaarthi |
|---|---|
| Learning gaps found after major loss | Gaps detected 2–4 weeks earlier |
| Generic support for all students | Personalized, curriculum-aligned interventions |
| Hours spent analyzing data manually | Insights ready in seconds |
| Reactive, after-the-fact decisions | Proactive, predictive risk alerts |
| Underserved students with disabilities | Inclusive, multilingual, accessible design |

---

## 2. Problem Statement

Teachers in large (40–60 student), mixed-ability classrooms face three compounding problems:

1. **Delayed Detection** — Learning gaps are only discovered during term exams, by which point 6–8 weeks of learning loss has already accumulated.
2. **Manual Overload** — Teachers spend 3–4 hours/week manually reviewing attendance, quiz scores, and observation notes across disconnected spreadsheets and registers.
3. **One-Size-Fits-All Interventions** — Without student-level insight, interventions are generic and ineffective, particularly for students with disability, language barriers, or migrant backgrounds.

### The Challenge Cycle
```
Low Attendance → Poor Participation → Weak Foundations
       ↑                                        ↓
Poor Academic Outcomes ← Learning Gaps ← Delayed Feedback
```

**Break the cycle by detecting gaps early and acting fast.**

---

## 3. Solution Philosophy

### Design Principles
- **Offline-First** — All core features must work without internet. Sync when available.
- **Teacher-Centric** — Reduce workload; don't add to it. Every feature must save time.
- **Explainable AI** — Every risk score must show *why*. Teachers trust what they understand.
- **Inclusive by Default** — Support multilingual UI, regional content, voice input, and students with disabilities from day one.
- **Lightweight** — Must run on Android devices with 2GB RAM, low storage, 2G/3G connectivity.
- **Data-Efficient** — Minimal data entry. Derive maximum insight from minimal input.

### The "Morning Briefing" Concept
The app should function like a 60-second morning briefing for the teacher: open the app, see who needs help today, and know exactly what to do — before the first bell rings.

---

## 4. Target Users & Their Goals

### Primary User: Teacher
- **Pain Point:** Too many students, too little time, no easy way to track who is falling behind.
- **Goal:** Identify struggling students early, get actionable suggestions, spend less time on admin.
- **Key Flows:** Mark attendance → Enter assessment scores → View at-risk students → Apply intervention → Track progress.

### Secondary User: School Leader / Principal
- **Pain Point:** No consolidated view of learning health across classes.
- **Goal:** Monitor trends, identify systemic gaps, measure intervention effectiveness.
- **Key Flows:** View school/class dashboard → Analyze at-risk trends → Export reports.

### Beneficiary: Student
- **Pain Point:** Falls behind without anyone noticing in time.
- **Goal:** Receive personalized, timely support before gaps widen.

### Future Scope: Parent
- Receive automated alerts about child's attendance and risk level.
- View simple progress updates in their regional language.

---

## 5. Prototype Scope (MVP)

### IN SCOPE for Prototype
- [ ] Teacher login and class setup
- [ ] Student roster management (add/edit/view)
- [ ] Attendance marking (daily, fast)
- [ ] Assessment entry (quiz/test scores per subject)
- [ ] Classroom observation notes (text + quick-flag tags)
- [ ] AI Risk Scoring — per student (High / Medium / Low)
- [ ] AI-powered intervention recommendations (per student, per subject)
- [ ] Teacher dashboard — class overview with risk heatmap
- [ ] Individual student profile page with risk trend
- [ ] Intervention logging (teacher marks what they tried)
- [ ] Progress tracking charts (per student over time)
- [ ] Offline support with local SQLite storage
- [ ] English + Hindi UI language toggle
- [ ] Basic school leader dashboard (read-only, class-level)

### OUT OF SCOPE for Prototype
- Parent notification module
- Voice-based teacher assistant
- Full district-level dashboard
- Government MIS integration
- Advanced LLM-based NLP on teacher notes
- Real-time streaming / push notifications
- Hardware provisioning

---

## 6. Feature Specifications

### Feature 1: Onboarding & Authentication

**Description:** Simple teacher registration and login. School admin can pre-create teacher accounts.

**Flows:**
- Teacher opens app → Sees login screen
- First-time: Enter name, phone number, school code, class assigned → OTP or PIN setup
- Returning: PIN/biometric login
- Offline login: Allow login with cached PIN if no internet

**Fields:**
- Teacher Name, Phone Number, School Code, Class (e.g., "Class 5 - A"), Subjects taught, Preferred Language

---

### Feature 2: Student Roster

**Description:** Teacher manages the list of students in their class with profile information.

**Fields per Student:**
```
- student_id (auto)
- name (required)
- roll_number
- gender
- date_of_birth
- primary_language (Indic language spoken at home)
- grade / class
- section
- has_disability (boolean)
- disability_type (if applicable): visual, hearing, learning, physical, other
- is_migrant (boolean)
- parent_contact (optional)
- notes (free text)
```

**Actions:**
- Add student (manual form or bulk CSV import)
- Edit / archive student
- View student profile
- Search & filter by name, risk level, language

---

### Feature 3: Attendance Marking

**Description:** Fast, one-tap daily attendance for the whole class.

**Design:** Show class roster as a scrollable list. Each student has a toggle: Present / Absent / Late. One confirmation button submits.

**Smart Features:**
- Pre-fill all as "Present" (most common case — teacher only changes exceptions)
- Flag students with 3+ consecutive absences automatically
- Attendance streak visible on student card (e.g., "Absent 4 of last 7 days")

**Data Captured:**
```
attendance_id, student_id, date, status (present/absent/late), marked_by, timestamp
```

---

### Feature 4: Assessment Entry

**Description:** Teacher enters quiz, test, or worksheet scores for students.

**Assessment Types:** Quiz, Unit Test, Term Exam, Worksheet, Oral Assessment

**Fields:**
```
- assessment_id (auto)
- title (e.g., "Chapter 3 Quiz")
- subject
- assessment_type
- total_marks
- date_conducted
- scores: [ { student_id, marks_obtained, attempted (bool) } ]
- notes (optional)
```

**UI Flow:**
- Tap "+ New Assessment" → Fill title, subject, total marks → Enter scores for each student in a fast list → Submit

**Smart Features:**
- Show class average and highlight students below 40%, 60% thresholds in real time as scores are entered
- Compare with previous assessment of same subject automatically

---

### Feature 5: Classroom Observation Notes

**Description:** Teacher can quickly log observations about student behavior, participation, and engagement.

**Quick-Flag Tags (Predefined):**
- 😶 Not Participating
- 😕 Confused During Lesson
- 📚 Struggling with Reading
- 🔢 Struggling with Numbers
- 😔 Seems Disengaged
- 🌟 Showed Improvement
- ❓ Needs Extra Help
- 🗣️ Language Barrier

**Fields:**
```
observation_id, student_id, teacher_id, date, tags[], free_text_note, subject (optional)
```

**UX:** Quick-log from student profile page or from class list with a "flag" icon. Should take < 15 seconds.

---

### Feature 6: AI Risk Scoring Engine

**Description:** The core AI feature. Computes a risk score for each student every time new data is entered, combining attendance, assessment scores, and observations.

**Risk Levels:**
| Level | Color | Meaning |
|---|---|---|
| 🔴 High Risk | Red | Immediate intervention needed |
| 🟠 Medium Risk | Orange | Monitor closely, light support |
| 🟢 Low Risk | Green | On track |

**Input Signals Used:**
1. Attendance rate (last 30 days)
2. Score trend across last 3 assessments (improving / declining / flat)
3. Latest assessment score vs. class average
4. Number of negative observation tags in last 14 days
5. Days since last positive signal (score above average or positive tag)
6. Subject-specific weakness pattern (e.g., consistent low scores in Math)

**Algorithm (Rule-Based for Prototype, ML in Phase 2):**

See Section 20 for the complete Risk Scoring Formula.

**Output per Student:**
```json
{
  "student_id": "S001",
  "risk_level": "HIGH",
  "risk_score": 78,
  "contributing_factors": [
    "Attendance below 60% in last 30 days",
    "Math scores declined 3 assessments in a row",
    "Flagged 'Struggling with Numbers' twice this week"
  ],
  "last_updated": "2025-11-10T08:30:00Z"
}
```

**Explainability:** Every risk card shows the top 2–3 contributing factors in plain language. Teacher must understand *why* before they act.

---

### Feature 7: Intervention Recommendation Engine

**Description:** For each at-risk student, the AI recommends specific, curriculum-aligned activities the teacher can implement in class or as homework.

**Recommendation Types:**
- Peer tutoring pairing suggestion
- Specific remedial activity (e.g., "Use number line for addition practice")
- Reading support activity
- Attendance follow-up action (e.g., "Home visit or parent call suggested")
- Visual/hands-on learning activity for language barrier students

**Recommendation Structure:**
```json
{
  "recommendation_id": "R001",
  "student_id": "S001",
  "subject": "Mathematics",
  "gap_identified": "Place value and number sense",
  "recommended_activity": "Use abacus or beads activity for 15 mins daily",
  "rationale": "Student scored below 40% in last 2 Math assessments. Hands-on approach effective for this gap.",
  "difficulty": "remedial",
  "time_required": "15 mins",
  "resource_type": "classroom_activity",
  "curriculum_reference": "NCERT Class 3 Math, Chapter 2",
  "language": "en"
}
```

**Logic for Prototype:**
- Rule-based matching: Map (subject + gap pattern) → recommended activity from a curated content library
- Content library: Pre-built set of 200+ activities mapped to subjects, grades, and common gap types
- Phase 2: Upgrade to Content-Based Filtering + Knowledge Graph

**Teacher Actions on Recommendations:**
- ✅ Mark as "Tried" → prompts quick outcome log ("Did it help? Yes / Partly / No")
- 🔖 Save for later
- ✗ Dismiss with reason (too difficult, resource unavailable)

---

### Feature 8: Teacher Dashboard (Home Screen)

**Description:** The main screen teachers see every day. Designed to answer: "Who needs my attention today?"

**Sections:**
1. **Today's Summary Card** — e.g., "3 students are High Risk in Class 5A. 2 absences today."
2. **At-Risk Students List** — Sorted by risk level. Each card shows: name, risk badge, top reason, quick action button.
3. **Pending Actions** — Interventions that were suggested but not yet tried.
4. **Quick Links** — Mark Attendance | Add Assessment | Add Observation
5. **Class Health Meter** — Visual gauge: % of class at each risk level

**Behavior:**
- Loads from local SQLite (works offline)
- Updates risk scores when new data is entered
- Shows sync status: "🔄 Synced 10 mins ago" or "📴 Offline — data saved locally"

---

### Feature 9: Individual Student Profile

**Description:** Deep-dive view for a single student.

**Sections:**
1. **Header** — Name, class, photo (optional), risk badge, attendance streak
2. **Risk Timeline** — Line chart: risk score over last 60 days
3. **Subject Performance** — Bar chart per subject: last 5 assessment scores
4. **Attendance History** — Calendar heatmap (green = present, red = absent)
5. **Observation Log** — Timeline of teacher tags and notes
6. **Active Interventions** — What's been tried, outcomes
7. **AI Recommendations** — Current suggestions with action buttons
8. **Student Notes** — Free text area for teacher

---

### Feature 10: Progress Tracking

**Description:** Track whether interventions are working over time.

**Views:**
- **Student-level:** Score trend per subject, risk level over time, attendance trend
- **Class-level:** Distribution chart of risk levels over time, subject-wise average scores, attendance rate trend
- **Intervention Effectiveness:** For interventions marked "Tried," show before/after score comparison

---

### Feature 11: School Leader Dashboard (Read-Only)

**Description:** Principal/HM sees a consolidated view across classes.

**Metrics Shown:**
- Total students at High / Medium / Low risk per class
- Class-wise attendance rate this week
- Top subjects with most struggling students
- Intervention adoption rate (% of recommended interventions tried)
- Teachers with most pending actions (to offer support, not for surveillance)

---

### Feature 12: Settings & Configuration

- Language preference (English / Hindi / other regional languages)
- Class and subject configuration
- Backup & Sync settings
- Data export (CSV of class performance report)
- About / Help / Feedback

---

## 7. UI/UX Design Guidelines

### Visual Design
- **Primary Color:** Deep Navy Blue `#1B2A4A`
- **Accent/Action:** Orange `#E87722`
- **Success/Safe:** Green `#2ECC71`
- **Warning:** Amber `#F39C12`
- **Danger/High Risk:** Red `#E74C3C`
- **Background:** Off-white `#F5F7FA`
- **Card Background:** White `#FFFFFF`
- **Typography:** Noto Sans (supports all Indian scripts), 16sp body, 20sp headers
- **Icon Style:** Filled, rounded — accessible on small screens

### Layout Principles
- **Mobile-first** — Design for 5–6 inch Android screens (360dp width)
- **Large touch targets** — Minimum 48dp for all interactive elements
- **High contrast** — WCAG AA compliant for accessibility
- **Bottom navigation** — Home | Students | Assessments | Reports | Settings
- **Minimal scrolling** — Most critical info visible above fold
- **Skeleton loading** — Show content structure while data loads from local DB

### Interaction Patterns
- Swipe left on student card → Quick action menu (Log observation, View profile)
- Long press on student → Multi-select for bulk actions
- Pull to refresh → Trigger sync if online
- Floating Action Button (FAB) on every screen for the most common action in context

### Accessibility
- Font size scaling support (system font size respected)
- Screen reader (TalkBack) labels on all interactive elements
- Color is never the only indicator of status (always paired with text/icon)
- Voice input support on text fields where possible

---

## 8. Screen-by-Screen Wireframe Description

### Screen 1: Splash / Login
```
[Logo] EduSaarthi AI
"Every Learner. Every Step."

[ Phone Number Field ]
[ School Code Field ]
[ Login with PIN ] → Goes to Dashboard
[ First Time? Register ]
[ 🌐 Language: English ▾ ]
```

### Screen 2: Teacher Dashboard (Home)
```
┌────────────────────────────────┐
│ 👋 Namaste, Priya!     📴 Offline│
│ Class 5A · 42 Students          │
├────────────────────────────────┤
│ TODAY'S SUMMARY                │
│ 🔴 3 High Risk  🟠 7 Medium     │
│ 📅 Attendance: 38/42 marked     │
│ [ Mark Attendance → ]          │
├────────────────────────────────┤
│ AT-RISK STUDENTS               │
│ ┌──────────────────────────┐   │
│ │ Ravi Kumar       🔴 HIGH │   │
│ │ Absent 5 of last 7 days  │   │
│ │ [ See Interventions → ]  │   │
│ └──────────────────────────┘   │
│ ┌──────────────────────────┐   │
│ │ Pooja Singh      🟠 MED  │   │
│ │ Math score dropped 3x    │   │
│ └──────────────────────────┘   │
├────────────────────────────────┤
│ QUICK ACTIONS                  │
│ [+ Assessment] [+ Observation] │
└────────────────────────────────┘
```

### Screen 3: Attendance Marking
```
┌────────────────────────────────┐
│ ← Attendance · Class 5A        │
│ Today: Mon, 10 Nov 2025        │
│ [✓ Mark All Present]           │
├────────────────────────────────┤
│ Aasha Patel         ● Present  │
│ Asif Shah           ● Present  │
│ Divya Nair          ○ Absent   │
│ Gaurav Mehta        ● Present  │
│ ...                            │
├────────────────────────────────┤
│         [ Submit Attendance ]  │
└────────────────────────────────┘
```

### Screen 4: Assessment Entry
```
┌────────────────────────────────┐
│ ← New Assessment               │
│ Title: [ Chapter 4 Quiz ____] │
│ Subject: [ Mathematics ▾    ] │
│ Total Marks: [ 20 ]           │
│ Date: [ 10/11/2025 ]          │
├────────────────────────────────┤
│ ENTER SCORES                   │
│ Aasha Patel    [ 18 ] /20      │
│ Asif Shah      [  9 ] /20 ⚠️   │
│ Divya Nair     [ -- ] (absent) │
│ Gaurav Mehta   [ 14 ] /20      │
│ Class Avg: 15.2 / 20           │
├────────────────────────────────┤
│        [ Save Assessment ]     │
└────────────────────────────────┘
```

### Screen 5: Student Profile
```
┌────────────────────────────────┐
│ ← Ravi Kumar            🔴 HIGH│
│ Roll: 12 · Class 5A            │
│ Language: Hindi · No Disability│
│ Attendance: 58% (last 30 days) │
├────────────────────────────────┤
│ WHY HIGH RISK                  │
│ • Absent 5 of last 7 days      │
│ • Math below 40% (3 tests)     │
│ • Flagged "Not Participating"  │
├────────────────────────────────┤
│ PERFORMANCE (Math)             │
│ [▁▂▁▁▁] 5 tests — declining   │
├────────────────────────────────┤
│ AI RECOMMENDATIONS             │
│ 📌 Use number line for addition│
│    15 mins daily               │
│ [✅ Try This] [🔖 Save] [✕]    │
├────────────────────────────────┤
│ [+ Add Observation]            │
└────────────────────────────────┘
```

### Screen 6: Class Overview / Reports
```
┌────────────────────────────────┐
│ ← Class Health · 5A            │
│ Risk Distribution              │
│ 🔴 HIGH   ████░░░░░  7 (17%)  │
│ 🟠 MEDIUM ██████░░░  12 (29%) │
│ 🟢 LOW    ████████░  23 (55%) │
├────────────────────────────────┤
│ SUBJECT GAPS                   │
│ Mathematics    ████░░  Most    │
│ Hindi          ███░░░          │
│ EVS            ██░░░░  Least   │
├────────────────────────────────┤
│ ATTENDANCE TREND (last 4 wks)  │
│ [Line chart: 91% → 85% → 82%] │
└────────────────────────────────┘
```

---

## 9. AI/ML System Design

### Module 1: Risk Scoring (Prototype — Rule-Based)

**Inputs:** Attendance rate, assessment score trend, observation tags, subject-specific performance

**Output:** Risk score (0–100) → mapped to High/Medium/Low

See full formula in Section 20.

**Phase 2 Upgrade:** Replace rule engine with XGBoost trained on labeled historical student data. Add calibrated probabilities for interpretability.

---

### Module 2: Intervention Recommendation (Prototype — Content Library + Rules)

**Approach:**
1. Identify student's primary gap: attendance / literacy / numeracy / participation / language barrier
2. Look up gap in content library indexed by: `subject × grade × gap_type → activity[]`
3. Filter by: student's language, disability flag, available resources (no device needed for classroom activities)
4. Rank by: teacher feedback history (interventions marked "helped" are ranked higher)

**Content Library Structure:**
```json
{
  "activity_id": "ACT_MATH_G3_NUMPLACE",
  "title": "Number Place Value — Abacus Activity",
  "subject": "Mathematics",
  "grade": [3, 4],
  "gap_type": "numeracy_place_value",
  "description": "Use abacus/beads to demonstrate units, tens, hundreds",
  "time_required_mins": 15,
  "resource_needed": "abacus or 30 beads",
  "language": ["en", "hi", "mr", "ta"],
  "inclusive": true,
  "ncert_chapter": "Class 3, Chapter 2",
  "effectiveness_votes": 142
}
```

**Initial Library Size for Prototype:** 150–200 activities covering Grades 1–5, subjects: Math, Hindi, English, EVS

**Phase 2 Upgrade:** Content-Based Filtering model + Knowledge Graph linking concepts, prerequisites, and activities.

---

### Module 3: Progress Forecasting (Phase 2)

- Model: Prophet (time-series) or Temporal Fusion Transformer
- Input: Weekly score averages, attendance rates over 12+ weeks
- Output: Predicted score at next assessment, predicted risk level in 4 weeks

---

### Module 4: NLP for Teacher Notes (Phase 2)

- Model: DistilBERT Multilingual + Classification Head
- Input: Free-text teacher observation notes
- Output: Structured gap tags (same as quick-flag tags)
- Purpose: Auto-suggest tags as teacher types

---

## 10. Data Models & Schema

### SQLite Schema (Local — Offline Storage)

```sql
-- Users / Teachers
CREATE TABLE teachers (
    teacher_id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    phone TEXT UNIQUE NOT NULL,
    school_code TEXT NOT NULL,
    pin_hash TEXT NOT NULL,
    preferred_language TEXT DEFAULT 'en',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    synced_at DATETIME
);

-- Schools
CREATE TABLE schools (
    school_code TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    district TEXT,
    state TEXT,
    type TEXT -- government, aided, private
);

-- Students
CREATE TABLE students (
    student_id TEXT PRIMARY KEY,
    teacher_id TEXT NOT NULL,
    name TEXT NOT NULL,
    roll_number TEXT,
    gender TEXT,
    dob DATE,
    primary_language TEXT DEFAULT 'hi',
    grade INTEGER,
    section TEXT,
    has_disability BOOLEAN DEFAULT 0,
    disability_type TEXT,
    is_migrant BOOLEAN DEFAULT 0,
    parent_contact TEXT,
    notes TEXT,
    is_active BOOLEAN DEFAULT 1,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    synced_at DATETIME,
    FOREIGN KEY (teacher_id) REFERENCES teachers(teacher_id)
);

-- Attendance
CREATE TABLE attendance (
    attendance_id TEXT PRIMARY KEY,
    student_id TEXT NOT NULL,
    teacher_id TEXT NOT NULL,
    date DATE NOT NULL,
    status TEXT NOT NULL CHECK(status IN ('present', 'absent', 'late')),
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    synced_at DATETIME,
    UNIQUE(student_id, date),
    FOREIGN KEY (student_id) REFERENCES students(student_id)
);

-- Assessments
CREATE TABLE assessments (
    assessment_id TEXT PRIMARY KEY,
    teacher_id TEXT NOT NULL,
    title TEXT NOT NULL,
    subject TEXT NOT NULL,
    assessment_type TEXT,
    total_marks REAL NOT NULL,
    date_conducted DATE NOT NULL,
    notes TEXT,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    synced_at DATETIME
);

-- Assessment Scores
CREATE TABLE assessment_scores (
    score_id TEXT PRIMARY KEY,
    assessment_id TEXT NOT NULL,
    student_id TEXT NOT NULL,
    marks_obtained REAL,
    attempted BOOLEAN DEFAULT 1,
    synced_at DATETIME,
    UNIQUE(assessment_id, student_id),
    FOREIGN KEY (assessment_id) REFERENCES assessments(assessment_id),
    FOREIGN KEY (student_id) REFERENCES students(student_id)
);

-- Observations
CREATE TABLE observations (
    observation_id TEXT PRIMARY KEY,
    student_id TEXT NOT NULL,
    teacher_id TEXT NOT NULL,
    date DATE NOT NULL,
    tags TEXT, -- JSON array: ["not_participating", "language_barrier"]
    free_text TEXT,
    subject TEXT,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    synced_at DATETIME,
    FOREIGN KEY (student_id) REFERENCES students(student_id)
);

-- Risk Scores (Computed)
CREATE TABLE risk_scores (
    risk_id TEXT PRIMARY KEY,
    student_id TEXT NOT NULL,
    computed_at DATETIME NOT NULL,
    risk_score REAL NOT NULL,
    risk_level TEXT NOT NULL CHECK(risk_level IN ('HIGH', 'MEDIUM', 'LOW')),
    contributing_factors TEXT, -- JSON array of strings
    FOREIGN KEY (student_id) REFERENCES students(student_id)
);

-- Intervention Recommendations
CREATE TABLE recommendations (
    recommendation_id TEXT PRIMARY KEY,
    student_id TEXT NOT NULL,
    activity_id TEXT NOT NULL,
    generated_at DATETIME NOT NULL,
    status TEXT DEFAULT 'pending' CHECK(status IN ('pending', 'tried', 'saved', 'dismissed')),
    outcome TEXT, -- 'helped', 'partly', 'did_not_help'
    teacher_note TEXT,
    tried_at DATETIME,
    FOREIGN KEY (student_id) REFERENCES students(student_id)
);

-- Activity Content Library (bundled with app)
CREATE TABLE activity_library (
    activity_id TEXT PRIMARY KEY,
    title TEXT NOT NULL,
    title_hi TEXT,
    description TEXT NOT NULL,
    description_hi TEXT,
    subject TEXT NOT NULL,
    grade_min INTEGER,
    grade_max INTEGER,
    gap_type TEXT NOT NULL,
    time_required_mins INTEGER,
    resource_needed TEXT,
    inclusive BOOLEAN DEFAULT 1,
    ncert_reference TEXT,
    languages TEXT -- JSON array
);

-- Sync Queue (for offline-first sync)
CREATE TABLE sync_queue (
    sync_id TEXT PRIMARY KEY,
    table_name TEXT NOT NULL,
    record_id TEXT NOT NULL,
    operation TEXT NOT NULL CHECK(operation IN ('INSERT', 'UPDATE', 'DELETE')),
    payload TEXT NOT NULL, -- JSON
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    attempts INTEGER DEFAULT 0,
    last_attempt DATETIME
);
```

---

## 11. API Specification

Base URL: `https://api.edusaarthi.ai/v1`

All endpoints require `Authorization: Bearer <jwt_token>` header (except auth endpoints).

### Auth
```
POST   /auth/login              → { token, teacher_profile }
POST   /auth/register           → { teacher_id, token }
POST   /auth/refresh-token      → { token }
POST   /auth/verify-school-code → { valid, school_name }
```

### Students
```
GET    /students                → List all students for teacher
POST   /students                → Create student
GET    /students/:id            → Get student profile
PUT    /students/:id            → Update student
DELETE /students/:id            → Archive student
GET    /students/:id/risk       → Get latest risk score + factors
GET    /students/:id/timeline   → Risk score history
```

### Attendance
```
POST   /attendance/bulk         → Submit attendance for whole class (date + array of statuses)
GET    /attendance?student_id=&from=&to=  → Attendance history
GET    /attendance/summary?date= → Class attendance summary for a date
```

### Assessments
```
POST   /assessments             → Create assessment + scores
GET    /assessments             → List assessments for teacher
GET    /assessments/:id         → Get assessment + all scores
PUT    /assessments/:id         → Update assessment
GET    /assessments/student/:id → All assessments for a student
```

### Observations
```
POST   /observations            → Log observation
GET    /observations/student/:id → All observations for a student
```

### AI / Recommendations
```
GET    /recommendations/student/:id  → Get current recommendations for student
POST   /recommendations/:id/action   → { action: "tried" | "saved" | "dismissed", outcome?, note? }
POST   /risk/recalculate             → Trigger risk recalculation for class
GET    /risk/class-summary           → Risk distribution for teacher's class
```

### Reports
```
GET    /reports/class-health         → Class-level risk + attendance trends
GET    /reports/subject-gaps         → Subject-wise struggling student counts
GET    /reports/intervention-impact  → Before/after comparison for tried interventions
GET    /reports/export?format=csv    → Export class performance CSV
```

### Sync
```
POST   /sync/push                    → Push local changes (sync_queue payload)
GET    /sync/pull?last_synced=       → Pull server changes since timestamp
```

---

## 12. Tech Stack

### Frontend (Mobile App)
| Layer | Technology |
|---|---|
| Framework | Flutter 3.x |
| Language | Dart |
| UI Components | Material 3 (Flutter) |
| Local Database | SQLite via `sqflite` package |
| State Management | Riverpod or BLoC |
| Charts | `fl_chart` |
| HTTP | `dio` with offline queue |
| Localization | Flutter's `intl` + ARB files |
| Storage | `flutter_secure_storage` for JWT |
| Offline Sync | Custom sync manager with `sqflite` + `dio` |

### Backend
| Layer | Technology |
|---|---|
| Framework | FastAPI (Python 3.11+) |
| Language | Python |
| Auth | JWT via `python-jose`, PIN hash via bcrypt |
| ORM | SQLAlchemy |
| Database | PostgreSQL 15 (production), SQLite (local dev) |
| Task Queue | Celery + Redis (for async risk recalculation) |
| Caching | Redis |
| File Storage | Local / S3-compatible |
| Deployment | Docker + Docker Compose |

### AI / ML
| Task | Model / Library |
|---|---|
| Risk Scoring (Prototype) | Rule-based engine (Python) |
| Risk Scoring (Phase 2) | XGBoost via `scikit-learn` |
| Intervention Recommendation | Rule engine + content library lookup |
| Recommendation (Phase 2) | Content-Based Filtering |
| NLP on Teacher Notes (Phase 2) | `multilingual-distilbert` via Hugging Face |
| Progress Forecasting (Phase 2) | Prophet |

### Infrastructure
| Service | Technology |
|---|---|
| Containerization | Docker |
| CI/CD | GitHub Actions |
| Cloud (optional) | AWS EC2 / GCP / Azure (smallest tier) |
| CDN | CloudFront or Cloudflare (for APK distribution) |
| Monitoring | Sentry (error tracking), basic Prometheus metrics |

---

## 13. System Architecture

```
┌─────────────────────────────────────────────────┐
│                  FLUTTER APP                     │
│  ┌──────────┐ ┌───────────┐ ┌─────────────────┐ │
│  │   UI     │ │  State    │ │  Local SQLite   │ │
│  │ Screens  │ │ (Riverpod)│ │  (sqflite)      │ │
│  └────┬─────┘ └─────┬─────┘ └────────┬────────┘ │
│       └─────────────┴───────────────┘           │
│                    │                             │
│           ┌────────▼────────┐                   │
│           │  Sync Manager   │                   │
│           │ (offline queue) │                   │
│           └────────┬────────┘                   │
└────────────────────│────────────────────────────┘
                     │ (HTTPS when online)
┌────────────────────▼────────────────────────────┐
│                 FASTAPI BACKEND                  │
│  ┌────────────┐ ┌──────────────┐ ┌────────────┐ │
│  │  Auth API  │ │  Core APIs   │ │  Sync API  │ │
│  └────────────┘ └──────┬───────┘ └────────────┘ │
│                        │                        │
│           ┌────────────▼────────────┐           │
│           │     AI/ML Engine        │           │
│           │  Risk Scoring Module    │           │
│           │  Recommendation Engine  │           │
│           └────────────┬────────────┘           │
│                        │                        │
│           ┌────────────▼────────────┐           │
│           │     PostgreSQL DB        │           │
│           │   (Cloud — optional)    │           │
│           └─────────────────────────┘           │
└─────────────────────────────────────────────────┘
```

### Key Architectural Decisions
1. **Local-first:** All writes go to SQLite first. Sync to cloud is background, non-blocking.
2. **Idempotent sync:** Every record has a UUID. Re-syncing the same record is safe (upsert).
3. **Risk calculation trigger:** Recalculated locally whenever attendance/assessment/observation is saved. Cloud recalculates on sync for ML-enhanced scores (Phase 2).
4. **Content library:** Bundled as a static JSON/SQLite file with the app. Updated via app update or background sync — no API call needed at runtime.
5. **No PII in sync queue:** Student names encrypted in transit. Server stores hashed IDs where possible.

---

## 14. Offline-First Implementation

### Strategy: Write-Local, Sync-Later

```
User Action
    │
    ▼
Write to SQLite (immediate) ──────────────────► UI Update (instant)
    │
    ▼
Add to sync_queue table
    │
    ▼ (when internet available)
Background Sync Manager
    │
    ├── Push: POST /sync/push (send queue items)
    └── Pull: GET /sync/pull?last_synced= (get server updates)
         │
         ▼
     Conflict Resolution: Last-write-wins by timestamp
         │
         ▼
     Mark synced_at on records, clear sync_queue
```

### Sync Queue Item Structure
```json
{
  "sync_id": "uuid-v4",
  "table_name": "attendance",
  "record_id": "ATT_001",
  "operation": "INSERT",
  "payload": { ...full record... },
  "created_at": "2025-11-10T08:30:00Z"
}
```

### Offline Indicators in UI
- Status bar chip: `📴 Offline · X changes pending` or `✅ Synced 5 mins ago`
- Sync icon in top right — tap to force sync when online
- No feature is blocked when offline (no "requires internet" gates in core flows)

### Data That Never Needs Internet
- Full student roster (synced once, cached)
- All attendance, assessment, observation entry
- Risk score calculation (runs locally)
- All recommendations (content library bundled)
- All charts and dashboards

### Data That Uses Internet (when available)
- Initial login / registration
- Background sync of changes
- Phase 2 ML model updates (once per week)
- School leader dashboard pull (for cloud-aggregated data)

---

## 15. Multilingual Support

### Supported Languages (Prototype)
- English (`en`) — default
- Hindi (`hi`) — full support

### Supported Languages (Phase 2)
- Marathi (`mr`), Tamil (`ta`), Telugu (`te`), Bengali (`bn`), Gujarati (`gu`), Kannada (`kn`), Malayalam (`ml`), Odia (`or`)

### Implementation
- Flutter `intl` package with ARB files per language
- All UI strings externalized to `app_en.arb`, `app_hi.arb`
- Number formatting respects locale (e.g., Indian numbering: 1,00,000)
- Date formatting respects locale
- Teacher can switch language from Settings — applies immediately, persists

### Content Library Localization
- Activity titles and descriptions translated per language
- Assessment subjects support regional language names
- Observation quick-flag tags localized

### Example ARB Structure
```json
// app_hi.arb
{
  "dashboard_title": "कक्षा अवलोकन",
  "at_risk_students": "जोखिम वाले छात्र",
  "high_risk": "उच्च जोखिम",
  "mark_attendance": "उपस्थिति लें",
  "add_assessment": "मूल्यांकन जोड़ें"
}
```

---

## 16. Security & Privacy

### Data Minimization
- Collect only what is needed for the learning gap detection purpose
- No social media, location tracking, or behavioral profiling beyond classroom context
- Parent contact stored optionally, not shared without consent

### Encryption
- SQLite database encrypted at rest using SQLCipher
- All API communication over HTTPS (TLS 1.3)
- JWT tokens with 24-hour expiry, refresh token with 30-day expiry
- Student PII (names, contact) encrypted in transit

### Access Control
- Teachers can only access their own class's students
- School leaders can see class-level aggregates, not individual student PII from other teachers' classes
- Role-based permissions: Teacher | School Leader | Super Admin

### Data Retention
- Locally stored data: until teacher clears or reinstalls
- Cloud data: retained for academic year, archived thereafter
- No data sold to third parties — ever

### Consent
- School admin must accept data processing agreement during setup
- Teachers informed about what data is collected and why during onboarding
- Data export available at any time (CSV)

### FERPA / DPDPA Alignment
- Designed to comply with India's Digital Personal Data Protection Act (DPDPA) 2023
- Student data treated as sensitive personal data
- Purpose limitation enforced: data used only for learning gap detection

---

## 17. Testing & Evaluation Plan

### Unit Testing
- Risk scoring formula: edge cases (0 attendance, all 100% scores, new student with no data)
- Recommendation engine: all gap types return at least 1 recommendation
- Sync manager: conflict resolution, retry logic, failed sync handling
- Attendance: duplicate date prevention, bulk submission

### Integration Testing
- Full flow: add student → mark absent 3 days → enter low score → verify HIGH risk appears
- Offline flow: enter data offline → simulate internet return → verify sync
- Recommendation flow: HIGH risk student → recommendations appear → mark as tried → outcome logged

### Pilot Evaluation Metrics (Real-World)
| Metric | Measurement Method | Target |
|---|---|---|
| Risk Detection Precision | Manual teacher review: are HIGH risk students actually struggling? | ≥ 80% |
| Early Detection Lead Time | Days before official result reveals the gap | ≥ 14 days |
| Teacher Time Saved | Survey + time diary comparison | ≥ 2 hrs/week |
| Recommendation Relevance | Teacher rating: "Was this suggestion useful?" | ≥ 70% positive |
| App Session Time | Analytics log (session duration ≤ 3 min for daily use) | < 3 min/day |
| Offline Reliability | Zero crashes due to sync failure | 100% |
| Attendance Improvement | Compare tracked students with a control group | Measurable lift |

### Evaluation Approach
1. **Internal validation:** Rule-based risk scoring validated against teacher judgment on 50 historical student cases
2. **Pilot:** 5–10 classrooms across 2–3 schools, 4–6 weeks
3. **A/B Concept:** Compare teacher intervention speed: EduSaarthi class vs control class
4. **Qualitative:** Teacher interviews, usability observation sessions

---

## 18. Implementation Roadmap

### Phase 1 — Prototype (Weeks 1–6)

**Week 1–2: Foundation**
- Project setup: Flutter app, FastAPI backend, Docker
- Auth module (login, register, PIN)
- Student roster CRUD
- SQLite schema + migrations
- Basic offline storage

**Week 3–4: Core Features**
- Attendance marking (bulk, fast UI)
- Assessment entry + score storage
- Observation notes with quick-flag tags
- Sync manager (basic push/pull)

**Week 5–6: AI + Dashboard**
- Risk scoring engine (rule-based) + risk display
- Content library (100+ activities) + recommendation matching
- Teacher dashboard (home screen)
- Individual student profile with charts
- Hindi language support

**Deliverable:** Working Android APK, demo-ready on real device

---

### Phase 2 — Pilot & Enhancement (Months 2–6)

- ML-based risk scoring (XGBoost) trained on pilot data
- Intervention recommendation upgrade (content-based filtering)
- School leader dashboard
- Progress forecasting (Prophet)
- Full multilingual support (6+ languages)
- Voice input for teacher observations
- Parent alert module (SMS / WhatsApp)
- District monitoring dashboard

---

### Phase 3 — Scale (Months 6–12)

- Government education system integration (attendance/exam APIs)
- State rollout with capacity building
- Advanced NLP on teacher notes (DistilBERT multilingual)
- AI-powered personalized learning plans per student
- Continuous model retraining pipeline

---

## 19. Responsible AI Guidelines

### Human-in-the-Loop
- No automated action is taken without teacher confirmation
- Risk scores are suggestions, not verdicts — teacher always has final say
- Interventions are recommendations — teacher decides what to try

### Explainability
- Every risk score shows top 3 contributing factors in plain language
- No black-box outputs — teachers must understand *why* before they act
- Risk factors shown as: "Ravi scored below 40% in Math for 3 consecutive tests"

### Fairness & Bias Mitigation
- Risk scoring algorithm tested for performance parity across: gender, language group, disability status, migrant status
- Error rate gap analysis: if any group has higher false-positive rate, re-calibrate
- Content library includes inclusive activities for students with disabilities

### Data Ethics
- Never use student data for advertising, profiling, or any purpose outside learning support
- Teachers and school leaders informed clearly about data use
- Regular bias audits as model evolves in Phase 2

### Model Governance
- Model version logged with each risk score
- When model is updated, previous risk scores remain accessible with their model version
- Regression testing required before any model update reaches production

---

## 20. Appendix — Algorithms & Formulas

### Risk Scoring Formula (Prototype — Rule-Based)

```python
def compute_risk_score(student_id, teacher_id, db) -> dict:
    """
    Returns risk_score (0-100) and risk_level (HIGH/MEDIUM/LOW).
    Higher score = higher risk.
    """
    score = 0
    factors = []
    
    # --- SIGNAL 1: Attendance (max 35 points) ---
    attendance_rate_30d = get_attendance_rate(student_id, days=30, db=db)
    
    if attendance_rate_30d < 0.50:
        score += 35
        factors.append(f"Attendance critically low: {int(attendance_rate_30d*100)}% in last 30 days")
    elif attendance_rate_30d < 0.65:
        score += 25
        factors.append(f"Attendance below 65%: {int(attendance_rate_30d*100)}% in last 30 days")
    elif attendance_rate_30d < 0.80:
        score += 15
        factors.append(f"Attendance below 80%: {int(attendance_rate_30d*100)}% in last 30 days")
    
    # Bonus: 3+ consecutive absences
    if get_consecutive_absences(student_id, db=db) >= 3:
        score += 10
        factors.append(f"Absent {get_consecutive_absences(student_id, db)} days in a row")
    
    # --- SIGNAL 2: Assessment Score Trend (max 35 points) ---
    recent_scores = get_normalized_scores(student_id, last_n=3, db=db)  # 0.0 to 1.0
    
    if len(recent_scores) >= 2:
        latest = recent_scores[-1]
        
        # Latest score below threshold
        if latest < 0.40:
            score += 20
            factors.append(f"Latest assessment score below 40%")
        elif latest < 0.60:
            score += 10
            factors.append(f"Latest assessment score below 60%")
        
        # Declining trend
        if len(recent_scores) >= 3 and all(
            recent_scores[i] > recent_scores[i+1] for i in range(len(recent_scores)-1)
        ):
            score += 15
            factors.append("Scores declining across last 3 assessments")
        
        # Below class average
        class_avg = get_class_average(teacher_id, db=db)
        if latest < class_avg - 0.20:
            score += 5
            factors.append("Consistently below class average")
    
    # --- SIGNAL 3: Observations (max 20 points) ---
    NEGATIVE_TAGS = [
        "not_participating", "confused_during_lesson",
        "struggling_with_reading", "struggling_with_numbers",
        "disengaged", "language_barrier", "needs_extra_help"
    ]
    
    neg_obs_count = get_observation_tag_count(
        student_id, tags=NEGATIVE_TAGS, days=14, db=db
    )
    
    if neg_obs_count >= 4:
        score += 20
        factors.append(f"Flagged {neg_obs_count} times in last 2 weeks")
    elif neg_obs_count >= 2:
        score += 10
        factors.append(f"Flagged {neg_obs_count} times in last 2 weeks")
    elif neg_obs_count == 1:
        score += 5
    
    # --- SIGNAL 4: Recency Adjustment (max 10 points) ---
    days_since_positive = get_days_since_positive_signal(student_id, db=db)
    if days_since_positive > 21:
        score += 10
        factors.append("No positive signal in over 3 weeks")
    elif days_since_positive > 14:
        score += 5
    
    # --- Cap and Map ---
    risk_score = min(score, 100)
    
    if risk_score >= 60:
        risk_level = "HIGH"
    elif risk_score >= 30:
        risk_level = "MEDIUM"
    else:
        risk_level = "LOW"
    
    return {
        "risk_score": risk_score,
        "risk_level": risk_level,
        "contributing_factors": factors[:3]  # Top 3 only for UI
    }
```

### Attendance Rate Calculation
```python
def get_attendance_rate(student_id, days=30, db):
    records = db.query(Attendance).filter(
        Attendance.student_id == student_id,
        Attendance.date >= date.today() - timedelta(days=days)
    ).all()
    
    if len(records) == 0:
        return 1.0  # No data = assume present (avoid false HIGH risk for new students)
    
    present = sum(1 for r in records if r.status in ('present', 'late'))
    return present / len(records)
```

### Recommendation Matching Logic
```python
def get_recommendations(student: Student, risk_data: dict, db) -> list:
    """
    Returns top 3 recommended activities for the student.
    """
    recommendations = []
    
    # Identify primary gap types from risk factors
    gap_types = []
    
    if attendance_rate_30d < 0.65:
        gap_types.append("attendance_followup")
    
    for score in recent_scores_by_subject:
        if score.normalized < 0.50:
            gap_types.append(f"low_{score.subject.lower()}")
    
    for obs_tag in recent_negative_tags:
        if obs_tag in ("struggling_with_numbers",):
            gap_types.append("numeracy")
        if obs_tag in ("struggling_with_reading",):
            gap_types.append("literacy")
        if obs_tag in ("language_barrier",):
            gap_types.append("language_support")
    
    # Query activity library
    for gap_type in gap_types[:3]:
        activities = db.query(ActivityLibrary).filter(
            ActivityLibrary.gap_type.contains(gap_type),
            ActivityLibrary.grade_min <= student.grade,
            ActivityLibrary.grade_max >= student.grade,
            ActivityLibrary.languages.contains(student.primary_language)
        ).order_by(ActivityLibrary.effectiveness_votes.desc()).limit(2).all()
        
        recommendations.extend(activities)
    
    # Deduplicate + return top 3
    seen = set()
    unique = []
    for r in recommendations:
        if r.activity_id not in seen:
            seen.add(r.activity_id)
            unique.append(r)
    
    return unique[:3]
```

---

*EduSaarthi AI — Empowering Teachers. Supporting Every Learner. Building a Stronger Tomorrow.*

*"AI is not a replacement for teachers; it is an intelligence partner that empowers them to reach every learner, every day."*
