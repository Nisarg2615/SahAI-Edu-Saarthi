import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'content_library_seed.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();
  static Database? _database;

  DatabaseHelper._privateConstructor();

  Future<Database> get database async {
    if (kIsWeb) {
      _database ??= MockWebDatabase();
      return _database!;
    }
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'edusaarthi.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
      onOpen: (db) async {
        await ContentLibrarySeed.seed(db);
      }
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE teachers (
          teacher_id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          phone TEXT UNIQUE NOT NULL,
          school_code TEXT NOT NULL,
          pin_hash TEXT NOT NULL,
          preferred_language TEXT DEFAULT 'en',
          created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
          synced_at DATETIME
      )
    ''');

    await db.execute('''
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
      )
    ''');
    
    // Add other tables (attendance, assessments...) as needed for Phase 1 MVP
    await db.execute('''
      CREATE TABLE sync_queue (
          sync_id TEXT PRIMARY KEY,
          table_name TEXT NOT NULL,
          record_id TEXT NOT NULL,
          operation TEXT NOT NULL,
          payload TEXT NOT NULL,
          created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
          attempts INTEGER DEFAULT 0,
          last_attempt DATETIME
      )
    ''');

    await db.execute('''
      CREATE TABLE observations (
          observation_id TEXT PRIMARY KEY,
          student_id TEXT NOT NULL,
          teacher_id TEXT NOT NULL,
          date DATE NOT NULL,
          tags TEXT, 
          free_text TEXT,
          subject TEXT,
          created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
          synced_at DATETIME,
          FOREIGN KEY (student_id) REFERENCES students(student_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE attendance (
          attendance_id TEXT PRIMARY KEY,
          student_id TEXT NOT NULL,
          teacher_id TEXT NOT NULL,
          date DATE NOT NULL,
          status TEXT NOT NULL,
          created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
          synced_at DATETIME,
          UNIQUE(student_id, date),
          FOREIGN KEY (student_id) REFERENCES students(student_id)
      )
    ''');

    await db.execute('''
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
          languages TEXT
      )
    ''');

    await db.execute('''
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
      )
    ''');

    await db.execute('''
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
      )
    ''');
    
    await db.execute('''
      CREATE TABLE recommendations (
          recommendation_id TEXT PRIMARY KEY,
          student_id TEXT NOT NULL,
          activity_id TEXT NOT NULL,
          generated_at DATETIME NOT NULL,
          status TEXT DEFAULT 'pending',
          outcome TEXT,
          teacher_note TEXT,
          tried_at DATETIME,
          FOREIGN KEY (student_id) REFERENCES students(student_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE risk_scores (
          risk_id TEXT PRIMARY KEY,
          student_id TEXT NOT NULL,
          computed_at DATETIME NOT NULL,
          risk_score REAL NOT NULL,
          risk_level TEXT NOT NULL CHECK(risk_level IN ('HIGH', 'MEDIUM', 'LOW')),
          contributing_factors TEXT,
          FOREIGN KEY (student_id) REFERENCES students(student_id)
      )
    ''');
  }
}

class MockWebDatabase implements Database {
  final Map<String, List<Map<String, dynamic>>> _data = {};

  MockWebDatabase() {
    final now = DateTime.now();
    final String Function(int) daysAgo = (int days) => now.subtract(Duration(days: days)).toIso8601String().split('T')[0];

    _data['students'] = [
      {'student_id': 'S001', 'teacher_id': 'T001', 'name': 'Ravi Kumar', 'roll_number': '1', 'gender': 'Male', 'dob': '2015-05-12', 'primary_language': 'hi', 'grade': 5, 'section': 'A', 'is_active': 1, 'has_disability': 0, 'is_migrant': 0},
      {'student_id': 'S002', 'teacher_id': 'T001', 'name': 'Pooja Singh', 'roll_number': '2', 'gender': 'Female', 'dob': '2015-08-22', 'primary_language': 'hi', 'grade': 5, 'section': 'A', 'is_active': 1, 'has_disability': 0, 'is_migrant': 0},
      {'student_id': 'S003', 'teacher_id': 'T001', 'name': 'Aasha Patel', 'roll_number': '3', 'gender': 'Female', 'dob': '2016-01-05', 'primary_language': 'mr', 'grade': 5, 'section': 'A', 'is_active': 1, 'has_disability': 0, 'is_migrant': 0},
      {'student_id': 'S004', 'teacher_id': 'T001', 'name': 'Gaurav Mehta', 'roll_number': '4', 'gender': 'Male', 'dob': '2015-11-15', 'primary_language': 'hi', 'grade': 5, 'section': 'A', 'is_active': 1, 'has_disability': 0, 'is_migrant': 0},
    ];

    _data['activity_library'] = [
      {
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
      },
      {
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
      },
      {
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
      }
    ];

    _data['teachers'] = [
      {'teacher_id': 'T001', 'name': 'Priya Teacher', 'phone': '9999999999', 'school_code': 'DEMO01', 'pin_hash': '1234'}
    ];

    _data['attendance'] = [
      {'attendance_id': 'A_R_1', 'student_id': 'S001', 'teacher_id': 'T001', 'date': daysAgo(0), 'status': 'absent'},
      {'attendance_id': 'A_R_2', 'student_id': 'S001', 'teacher_id': 'T001', 'date': daysAgo(1), 'status': 'absent'},
      {'attendance_id': 'A_R_3', 'student_id': 'S001', 'teacher_id': 'T001', 'date': daysAgo(2), 'status': 'present'},
      {'attendance_id': 'A_R_4', 'student_id': 'S001', 'teacher_id': 'T001', 'date': daysAgo(3), 'status': 'absent'},
      {'attendance_id': 'A_R_5', 'student_id': 'S001', 'teacher_id': 'T001', 'date': daysAgo(4), 'status': 'absent'},
      {'attendance_id': 'A_R_6', 'student_id': 'S001', 'teacher_id': 'T001', 'date': daysAgo(5), 'status': 'present'},
      {'attendance_id': 'A_R_7', 'student_id': 'S001', 'teacher_id': 'T001', 'date': daysAgo(6), 'status': 'absent'},

      {'attendance_id': 'A_P_1', 'student_id': 'S002', 'teacher_id': 'T001', 'date': daysAgo(0), 'status': 'present'},
      {'attendance_id': 'A_P_2', 'student_id': 'S002', 'teacher_id': 'T001', 'date': daysAgo(1), 'status': 'absent'},
      {'attendance_id': 'A_P_3', 'student_id': 'S002', 'teacher_id': 'T001', 'date': daysAgo(2), 'status': 'present'},
      {'attendance_id': 'A_P_4', 'student_id': 'S002', 'teacher_id': 'T001', 'date': daysAgo(3), 'status': 'present'},
      {'attendance_id': 'A_P_5', 'student_id': 'S002', 'teacher_id': 'T001', 'date': daysAgo(4), 'status': 'absent'},
      {'attendance_id': 'A_P_6', 'student_id': 'S002', 'teacher_id': 'T001', 'date': daysAgo(5), 'status': 'present'},
      {'attendance_id': 'A_P_7', 'student_id': 'S002', 'teacher_id': 'T001', 'date': daysAgo(6), 'status': 'present'},

      {'attendance_id': 'A_A_1', 'student_id': 'S003', 'teacher_id': 'T001', 'date': daysAgo(0), 'status': 'present'},
      {'attendance_id': 'A_A_2', 'student_id': 'S003', 'teacher_id': 'T001', 'date': daysAgo(1), 'status': 'present'},
      {'attendance_id': 'A_A_3', 'student_id': 'S003', 'teacher_id': 'T001', 'date': daysAgo(2), 'status': 'present'},
      {'attendance_id': 'A_A_4', 'student_id': 'S003', 'teacher_id': 'T001', 'date': daysAgo(3), 'status': 'present'},
      {'attendance_id': 'A_A_5', 'student_id': 'S003', 'teacher_id': 'T001', 'date': daysAgo(4), 'status': 'absent'},
      {'attendance_id': 'A_A_6', 'student_id': 'S003', 'teacher_id': 'T001', 'date': daysAgo(5), 'status': 'present'},
      {'attendance_id': 'A_A_7', 'student_id': 'S003', 'teacher_id': 'T001', 'date': daysAgo(6), 'status': 'present'},

      {'attendance_id': 'A_G_1', 'student_id': 'S004', 'teacher_id': 'T001', 'date': daysAgo(0), 'status': 'present'},
      {'attendance_id': 'A_G_2', 'student_id': 'S004', 'teacher_id': 'T001', 'date': daysAgo(1), 'status': 'present'},
      {'attendance_id': 'A_G_3', 'student_id': 'S004', 'teacher_id': 'T001', 'date': daysAgo(2), 'status': 'absent'},
      {'attendance_id': 'A_G_4', 'student_id': 'S004', 'teacher_id': 'T001', 'date': daysAgo(3), 'status': 'present'},
      {'attendance_id': 'A_G_5', 'student_id': 'S004', 'teacher_id': 'T001', 'date': daysAgo(4), 'status': 'present'},
      {'attendance_id': 'A_G_6', 'student_id': 'S004', 'teacher_id': 'T001', 'date': daysAgo(5), 'status': 'present'},
      {'attendance_id': 'A_G_7', 'student_id': 'S004', 'teacher_id': 'T001', 'date': daysAgo(6), 'status': 'present'},
    ];

    _data['assessments'] = [
      {'assessment_id': 'AS_1', 'teacher_id': 'T001', 'title': 'Chapter 2 Quiz', 'subject': 'Mathematics', 'total_marks': 20.0, 'date_conducted': daysAgo(21)},
      {'assessment_id': 'AS_2', 'teacher_id': 'T001', 'title': 'Chapter 3 Quiz', 'subject': 'Mathematics', 'total_marks': 20.0, 'date_conducted': daysAgo(14)},
      {'assessment_id': 'AS_3', 'teacher_id': 'T001', 'title': 'Chapter 4 Quiz', 'subject': 'Mathematics', 'total_marks': 20.0, 'date_conducted': daysAgo(7)},
    ];

    _data['assessment_scores'] = [
      {'score_id': 'SC_1_1', 'assessment_id': 'AS_1', 'student_id': 'S001', 'marks_obtained': 12.0},
      {'score_id': 'SC_1_2', 'assessment_id': 'AS_1', 'student_id': 'S002', 'marks_obtained': 11.0},
      {'score_id': 'SC_1_3', 'assessment_id': 'AS_1', 'student_id': 'S003', 'marks_obtained': 17.0},
      {'score_id': 'SC_1_4', 'assessment_id': 'AS_1', 'student_id': 'S004', 'marks_obtained': 14.0},

      {'score_id': 'SC_2_1', 'assessment_id': 'AS_2', 'student_id': 'S001', 'marks_obtained': 9.0},
      {'score_id': 'SC_2_2', 'assessment_id': 'AS_2', 'student_id': 'S002', 'marks_obtained': 10.0},
      {'score_id': 'SC_2_3', 'assessment_id': 'AS_2', 'student_id': 'S003', 'marks_obtained': 18.0},
      {'score_id': 'SC_2_4', 'assessment_id': 'AS_2', 'student_id': 'S004', 'marks_obtained': 15.0},

      {'score_id': 'SC_3_1', 'assessment_id': 'AS_3', 'student_id': 'S001', 'marks_obtained': 7.0},
      {'score_id': 'SC_3_2', 'assessment_id': 'AS_3', 'student_id': 'S002', 'marks_obtained': 9.0},
      {'score_id': 'SC_3_3', 'assessment_id': 'AS_3', 'student_id': 'S003', 'marks_obtained': 17.0},
      {'score_id': 'SC_3_4', 'assessment_id': 'AS_3', 'student_id': 'S004', 'marks_obtained': 14.0},
    ];

    _data['observations'] = [
      {'observation_id': 'OB_1', 'student_id': 'S001', 'teacher_id': 'T001', 'date': daysAgo(5), 'tags': '["struggling_with_numbers", "not_participating"]', 'free_text': '', 'subject': 'General', 'created_at': daysAgo(5)},
      {'observation_id': 'OB_2', 'student_id': 'S002', 'teacher_id': 'T001', 'date': daysAgo(5), 'tags': '["not_participating", "needs_extra_help"]', 'free_text': '', 'subject': 'General', 'created_at': daysAgo(5)},
      {'observation_id': 'OB_3', 'student_id': 'S003', 'teacher_id': 'T001', 'date': daysAgo(5), 'tags': '["showed_improvement"]', 'free_text': '', 'subject': 'General', 'created_at': daysAgo(5)},
    ];

    _data['recommendations'] = [
      {
        'recommendation_id': 'rec_ravi_1',
        'student_id': 'S001',
        'activity_id': 'ACT_MATH_G3_NUMPLACE',
        'generated_at': daysAgo(4),
        'status': 'tried',
        'outcome': null,
        'teacher_note': null,
        'tried_at': daysAgo(3),
      },
      {
        'recommendation_id': 'rec_pooja_1',
        'student_id': 'S002',
        'activity_id': 'ACT_LIT_G1_PHONICS',
        'generated_at': daysAgo(5),
        'status': 'tried',
        'outcome': null,
        'teacher_note': null,
        'tried_at': daysAgo(4),
      }
    ];
    _data['risk_scores'] = [];
    _data['sync_queue'] = [];
  }

  @override
  Future<List<Map<String, dynamic>>> query(String table, {bool? distinct, List<String>? columns, String? where, List<Object?>? whereArgs, String? groupBy, String? having, String? orderBy, int? limit, int? offset}) async {
    List<Map<String, dynamic>> list = List<Map<String, dynamic>>.from(_data[table] ?? []);
    
    // Filter by where clause
    if (where != null) {
      // Handle is_active = 1 (no whereArgs needed)
      if (where.contains('is_active = 1') || where.contains('is_active = ?')) {
        list = list.where((row) => row['is_active'] == 1 || row['is_active'] == true).toList();
      }
      // Handle student_id = ? with whereArgs
      if (where.contains('student_id = ?') && whereArgs != null && whereArgs.isNotEmpty) {
        final arg = whereArgs.first.toString();
        list = list.where((row) => row['student_id'] == arg).toList();
      }
      // Handle status = ? with whereArgs
      if (where.contains('status = ?') && whereArgs != null && whereArgs.isNotEmpty) {
        final arg = whereArgs.last.toString();
        list = list.where((row) => row['status'] == arg).toList();
      }
      // Handle activity_id = ? with whereArgs
      if (where.contains('activity_id = ?') && whereArgs != null && whereArgs.isNotEmpty) {
        final arg = whereArgs.first.toString();
        list = list.where((row) => row['activity_id'] == arg).toList();
      }
      // Handle assessment_id = ? with whereArgs
      if (where.contains('assessment_id = ?') && whereArgs != null && whereArgs.isNotEmpty) {
        final arg = whereArgs.first.toString();
        list = list.where((row) => row['assessment_id'] == arg).toList();
      }
      // Handle date >= ? with whereArgs
      if (where.contains('date >= ?') && whereArgs != null && whereArgs.isNotEmpty) {
        // Return matching records from table
      }
      // Handle tags LIKE ?
      if (where.contains('tags LIKE ?') && whereArgs != null && whereArgs.isNotEmpty) {
        final pattern = whereArgs.last.toString().replaceAll('%', '');
        list = list.where((row) {
          final tags = row['tags']?.toString() ?? '';
          return tags.contains(pattern);
        }).toList();
      }
    }

    if (orderBy != null && orderBy.contains('DESC')) {
      // Just reverse the list as a simple sort proxy
      list = list.reversed.toList();
    }

    if (limit != null) {
      list = list.take(limit).toList();
    }

    return list.map((item) => Map<String, dynamic>.from(item)).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> rawQuery(String sql, [List<Object?>? arguments]) async {
    // COUNT queries
    if (sql.contains('SELECT COUNT(*)')) {
      if (sql.contains('sync_queue')) {
        return [{'count': _data['sync_queue']!.length}];
      }
      if (sql.contains('students')) {
        int count = _data['students']!.where((s) => s['is_active'] == 1).length;
        return [{'count': count}];
      }
      if (sql.contains('attendance')) {
        // Count attendance for today
        final todayStr = DateTime.now().toIso8601String().split('T')[0];
        int count = _data['attendance']!.where((a) => a['date'] == todayStr).length;
        return [{'count': count}];
      }
      if (sql.contains("status = 'tried'") || sql.contains('tried')) {
        int count = _data['recommendations']!.where((r) => r['status'] == 'tried').length;
        return [{'count': count}];
      }
      return [{'count': 0}];
    }

    // Risk scores query (for dashboard)
    if (sql.contains('risk_scores') || sql.contains('risk_level')) {
      return _data['risk_scores']!.map((r) => Map<String, dynamic>.from(r)).toList();
    }

    // Subject averages query
    if (sql.contains('avg_pct') || sql.contains('GROUP BY a.subject')) {
      if (arguments != null && arguments.isNotEmpty) {
        final studentId = arguments.first.toString();
        final scores = _data['assessment_scores']!.where((s) => s['student_id'] == studentId);
        final Map<String, List<double>> subjectScores = {};
        for (var s in scores) {
          final assessment = _data['assessments']!.firstWhere(
            (a) => a['assessment_id'] == s['assessment_id'],
            orElse: () => {'total_marks': 20.0, 'subject': 'General'},
          );
          final String subject = assessment['subject'] ?? 'General';
          final double mo = (s['marks_obtained'] as num).toDouble();
          final double tm = (assessment['total_marks'] as num).toDouble();
          final double pct = tm > 0 ? (mo / tm) * 100 : 0.0;
          subjectScores.putIfAbsent(subject, () => []).add(pct);
        }

        final List<Map<String, dynamic>> result = [];
        subjectScores.forEach((subject, pcts) {
          final double avg = pcts.reduce((a, b) => a + b) / pcts.length;
          result.add({
            'subject': subject,
            'avg_pct': avg,
          });
        });
        return result;
      }
      return [];
    }

    // Assessment scores joined queries (for risk engine and history)
    if (sql.contains('assessment_scores') && sql.contains('marks_obtained')) {
      // Return matching scores for a student
      if (arguments != null && arguments.isNotEmpty) {
        final studentId = arguments.first.toString();
        return _data['assessment_scores']!.where((s) => s['student_id'] == studentId).map((s) {
          // Find matching assessment
          final assessment = _data['assessments']!.firstWhere(
            (a) => a['assessment_id'] == s['assessment_id'],
            orElse: () => {'total_marks': 20.0, 'subject': 'General', 'date_conducted': '2026-01-01', 'title': 'Assessment'},
          );
          return {
            'marks_obtained': s['marks_obtained'],
            'total_marks': assessment['total_marks'],
            'subject': assessment['subject'],
            'date_conducted': assessment['date_conducted'],
            'title': assessment['title'] ?? 'Assessment',
          };
        }).toList();
      }
      return [];
    }

    // AVG score queries
    if (sql.contains('AVG') && sql.contains('avg_score')) {
      return [{'avg_score': 0.65}];
    }

    // Subject averages
    if (sql.contains('AVG') && sql.contains('subject')) {
      return [];
    }

    // Attendance aggregates
    if (sql.contains('attendance') && sql.contains('AVG')) {
      return [{'avg_attendance': 0.85}];
    }
    
    // Grade distribution queries
    if (sql.contains('grade')) {
      return [];
    }

    return [];
  }

  @override
  Future<int> insert(String table, Map<String, Object?> values, {String? nullColumnHack, ConflictAlgorithm? conflictAlgorithm}) async {
    _data.putIfAbsent(table, () => []);
    final mutable = Map<String, dynamic>.from(values);
    _data[table]!.add(mutable);
    return 1;
  }

  @override
  Future<int> update(String table, Map<String, Object?> values, {String? where, List<Object?>? whereArgs, ConflictAlgorithm? conflictAlgorithm}) async {
    if (_data[table] != null) {
      if (where != null && whereArgs != null && whereArgs.isNotEmpty) {
        final argVal = whereArgs.first.toString();
        String matchKey = '';
        if (where.contains('recommendation_id = ?')) {
          matchKey = 'recommendation_id';
        } else if (where.contains('student_id = ?')) {
          matchKey = 'student_id';
        }
        
        if (matchKey.isNotEmpty) {
          for (var row in _data[table]!) {
            if (row[matchKey]?.toString() == argVal) {
              values.forEach((k, v) {
                row[k] = v;
              });
            }
          }
        }
      }
    }
    return 1;
  }

  @override
  Future<int> delete(String table, {String? where, List<Object?>? whereArgs}) async {
    if (table == 'sync_queue') {
      _data['sync_queue']!.clear();
    }
    return 1;
  }

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) async {}

  @override
  Future<T> transaction<T>(Future<T> Function(Transaction txn) action, {bool? exclusive}) async {
    throw UnimplementedError("Transaction not mocked");
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == Symbol('isOpen')) {
      return true;
    }
    if (invocation.memberName == Symbol('close')) {
      return null;
    }
    return null;
  }
}
