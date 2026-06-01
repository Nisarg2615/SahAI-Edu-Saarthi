import 'package:sqflite/sqflite.dart';

class ContentLibrarySeed {
  static Future<void> seed(Database db) async {
    // Check if empty
    final count = await db.rawQuery('SELECT COUNT(*) FROM activity_library');
    int rowCount = Sqflite.firstIntValue(count) ?? 0;

    if (rowCount == 0) {
      await db.insert('activity_library', {
        'activity_id': 'ACT_MATH_G3_NUMPLACE',
        'title': 'Number Place Value — Abacus/Beads Activity',
        'title_hi': 'स्थान मान - मोती गतिविधि',
        'description': 'Use abacus or beads to demonstrate units, tens, hundreds',
        'description_hi': 'इकाई, दहाई, सैकड़ा दर्शाने के लिए मोतियों का उपयोग करें',
        'subject': 'Mathematics',
        'grade_min': 3,
        'grade_max': 5,
        'gap_type': 'numeracy_place_value, struggling_with_numbers',
        'time_required_mins': 15,
        'resource_needed': 'abacus or 30 beads',
        'inclusive': 1,
        'ncert_reference': 'Class 3, Chapter 2',
        'languages': '["en", "hi"]',
      });

      await db.insert('activity_library', {
        'activity_id': 'ACT_LIT_G1_PHONICS',
        'title': 'Letter Sound Match — Flashcards',
        'title_hi': 'अक्षर ध्वनि मिलान',
        'description': 'Match printed letter flashcards to the corresponding sound spoken by the teacher.',
        'description_hi': 'फ्लैशकार्ड को ध्वनि से मिलाएं।',
        'subject': 'Language',
        'grade_min': 1,
        'grade_max': 3,
        'gap_type': 'literacy_phonics, struggling_with_reading',
        'time_required_mins': 10,
        'resource_needed': 'Printed Flashcards',
        'inclusive': 1,
        'ncert_reference': 'Foundational Literacy',
        'languages': '["en", "hi"]',
      });

      await db.insert('activity_library', {
        'activity_id': 'ACT_ATTEND_HOME_VISIT',
        'title': 'Parent Discussion regarding Attendance',
        'title_hi': 'उपस्थिति के संबंध में माता-पिता से चर्चा',
        'description': 'Schedule a brief call or meeting with the parent to understand reasons for prolonged absence.',
        'description_hi': 'अनुपस्थिति के कारण को समझने के लिए माता-पिता को कॉल करें।',
        'subject': 'General',
        'grade_min': 1,
        'grade_max': 8,
        'gap_type': 'attendance_followup, critically_low_attendance',
        'time_required_mins': 20,
        'resource_needed': 'Phone',
        'inclusive': 1,
        'ncert_reference': 'N/A',
        'languages': '["en", "hi", "mr", "ta"]',
      });
      
      // Default Test Teacher
      await db.insert('teachers', {
        'teacher_id': 'T001',
        'name': 'Priya Teacher',
        'phone': '9999999999',
        'school_code': 'DEMO01',
        'pin_hash': '1234', // In a real app this is securely hashed
      });

      // Default Test Students
      final mockStudents = [
        {'id': 'S001', 'name': 'Ravi Kumar',  'roll':'12'},
        {'id': 'S002', 'name': 'Pooja Singh', 'roll':'14'},
        {'id': 'S003', 'name': 'Aasha Patel', 'roll':'01'},
        {'id': 'S004', 'name': 'Gaurav Mehta','roll':'08'}
      ];

      for (var s in mockStudents) {
         await db.insert('students', {
            'student_id': s['id'],
            'teacher_id': 'T001',
            'name': s['name'],
            'roll_number': s['roll'],
            'grade': 5,
            'section': 'A'
         });
      }
    }
  }
}
