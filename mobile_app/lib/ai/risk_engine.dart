import 'dart:convert';
import 'package:uuid/uuid.dart';
import '../database/sqlite_helper.dart';
import 'package:sqflite/sqflite.dart';

class RiskResult {
  final int score;
  final String level;
  final List<String> factors;

  RiskResult({required this.score, required this.level, required this.factors});
}

class RiskEngine {
  final DatabaseHelper dbHelper = DatabaseHelper.instance;

  Future<RiskResult> computeRiskScore(String studentId, String teacherId) async {
    final db = await dbHelper.database;
    int score = 0;
    List<String> factors = [];

    // --- SIGNAL 1: Attendance (max 35 points) ---
    final DateTime thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
    final String thirtyDaysAgoStr = thirtyDaysAgo.toIso8601String().split('T')[0];
    
    final List<Map<String, dynamic>> attendanceRecords = await db.query(
      'attendance',
      where: 'student_id = ? AND date >= ?',
      whereArgs: [studentId, thirtyDaysAgoStr],
      orderBy: 'date DESC',
    );

    double attendanceRate = 1.0;
    if (attendanceRecords.isNotEmpty) {
      int present = attendanceRecords.where((r) => r['status'] == 'present' || r['status'] == 'late').length;
      attendanceRate = present / attendanceRecords.length;
      
      if (attendanceRate < 0.50) {
        score += 35;
        factors.add("Attendance critically low: ${(attendanceRate * 100).toInt()}% in last 30 days");
      } else if (attendanceRate < 0.65) {
        score += 25;
        factors.add("Attendance below 65%: ${(attendanceRate * 100).toInt()}% in last 30 days");
      } else if (attendanceRate < 0.80) {
        score += 15;
        factors.add("Attendance below 80%: ${(attendanceRate * 100).toInt()}% in last 30 days");
      }

      // Bonus: 3+ consecutive absences
      int consecutiveAbsences = 0;
      for (var record in attendanceRecords) {
        if (record['status'] == 'absent') {
          consecutiveAbsences++;
        } else {
          break;
        }
      }
      if (consecutiveAbsences >= 3) {
        score += 10;
        factors.add("Absent $consecutiveAbsences days in a row");
      }
    }

    // --- SIGNAL 2: Assessment Score Trend (max 35 points) ---
    final List<Map<String, dynamic>> assessmentScores = await db.rawQuery('''
      SELECT s.marks_obtained, a.total_marks, a.subject, a.date_conducted 
      FROM assessment_scores s 
      JOIN assessments a ON s.assessment_id = a.assessment_id 
      WHERE s.student_id = ? 
      ORDER BY a.date_conducted DESC 
      LIMIT 3
    ''', [studentId]);

    // Reverse to chronological order (oldest to newest)
    final recentScores = assessmentScores.reversed.toList();

    if (recentScores.isNotEmpty) {
      final latestRecord = recentScores.last;
      double latestMarks = (latestRecord['marks_obtained'] as num).toDouble();
      double totalMarks = (latestRecord['total_marks'] as num).toDouble();
      double latestNormalized = totalMarks > 0 ? latestMarks / totalMarks : 0.0;

      if (latestNormalized < 0.40) {
        score += 20;
        factors.add("Latest assessment score below 40%");
      } else if (latestNormalized < 0.60) {
        score += 10;
        factors.add("Latest assessment score below 60%");
      }

      // Declining trend across 3 assessments
      if (recentScores.length >= 3) {
        double score1 = (recentScores[0]['marks_obtained'] as num).toDouble() / (recentScores[0]['total_marks'] as num).toDouble();
        double score2 = (recentScores[1]['marks_obtained'] as num).toDouble() / (recentScores[1]['total_marks'] as num).toDouble();
        double score3 = (recentScores[2]['marks_obtained'] as num).toDouble() / (recentScores[2]['total_marks'] as num).toDouble();

        if (score1 > score2 && score2 > score3) {
          score += 15;
          factors.add("Scores declining across last 3 assessments");
        }
      }

      // Below class average
      final List<Map<String, dynamic>> avgResult = await db.rawQuery('''
        SELECT AVG(s.marks_obtained / a.total_marks) as avg_score
        FROM assessment_scores s
        JOIN assessments a ON s.assessment_id = a.assessment_id
        WHERE a.teacher_id = ?
      ''', [teacherId]);

      if (avgResult.isNotEmpty && avgResult.first['avg_score'] != null) {
        double classAvg = (avgResult.first['avg_score'] as num).toDouble();
        if (latestNormalized < classAvg - 0.20) {
          score += 5;
          factors.add("Consistently below class average");
        }
      }
    }

    // --- SIGNAL 3: Observations (max 20 points) ---
    final DateTime fourteenDaysAgo = DateTime.now().subtract(const Duration(days: 14));
    final String fourteenDaysAgoStr = fourteenDaysAgo.toIso8601String().split('T')[0];

    final List<Map<String, dynamic>> observations = await db.query(
      'observations',
      where: 'student_id = ? AND date >= ?',
      whereArgs: [studentId, fourteenDaysAgoStr],
    );

    int negObsCount = 0;
    const negativeTags = [
      "not_participating", "confused_during_lesson",
      "struggling_with_reading", "struggling_with_numbers",
      "disengaged", "language_barrier", "needs_extra_help"
    ];

    for (var obs in observations) {
      String tagsJson = obs['tags'] ?? '[]';
      try {
        List<dynamic> tagsList = jsonDecode(tagsJson);
        for (var t in tagsList) {
          if (negativeTags.contains(t.toString())) {
            negObsCount++;
          }
        }
      } catch (e) {
        // Fallback for flat strings
        for (var tag in negativeTags) {
          if (tagsJson.contains(tag)) {
            negObsCount++;
          }
        }
      }
    }

    if (negObsCount >= 4) {
      score += 20;
      factors.add("Flagged $negObsCount times in last 2 weeks");
    } else if (negObsCount >= 2) {
      score += 10;
      factors.add("Flagged $negObsCount times in last 2 weeks");
    } else if (negObsCount == 1) {
      score += 5;
    }

    // --- SIGNAL 4: Recency Adjustment (max 10 points) ---
    // Let's find days since last positive signal (score >= 70% or tag = 'showed_improvement')
    int daysSincePositive = 99; // Default if none
    
    // Check positive tags
    final List<Map<String, dynamic>> positiveObs = await db.query(
      'observations',
      where: 'student_id = ? AND tags LIKE ?',
      whereArgs: [studentId, '%showed_improvement%'],
      orderBy: 'date DESC',
      limit: 1,
    );

    DateTime? latestPositiveDate;
    if (positiveObs.isNotEmpty) {
      latestPositiveDate = DateTime.tryParse(positiveObs.first['date']);
    }

    // Check positive assessment scores
    final List<Map<String, dynamic>> positiveAssessments = await db.rawQuery('''
      SELECT a.date_conducted, s.marks_obtained, a.total_marks
      FROM assessment_scores s
      JOIN assessments a ON s.assessment_id = a.assessment_id
      WHERE s.student_id = ?
      ORDER BY a.date_conducted DESC
    ''', [studentId]);

    for (var pa in positiveAssessments) {
      double mo = (pa['marks_obtained'] as num).toDouble();
      double tm = (pa['total_marks'] as num).toDouble();
      if (tm > 0 && (mo / tm) >= 0.70) {
        DateTime? ad = DateTime.tryParse(pa['date_conducted']);
        if (ad != null && (latestPositiveDate == null || ad.isAfter(latestPositiveDate))) {
          latestPositiveDate = ad;
        }
        break;
      }
    }

    if (latestPositiveDate != null) {
      daysSincePositive = DateTime.now().difference(latestPositiveDate).inDays;
    }

    if (daysSincePositive > 21) {
      score += 10;
      factors.add("No positive signal in over 3 weeks");
    } else if (daysSincePositive > 14) {
      score += 5;
    }

    // --- Cap and Map ---
    int riskScore = score > 100 ? 100 : score;
    String riskLevel = "LOW";
    if (riskScore >= 60) {
      riskLevel = "HIGH";
    } else if (riskScore >= 30) {
      riskLevel = "MEDIUM";
    }

    // Cache the risk score in the database
    final factorsJson = jsonEncode(factors.take(3).toList());
    await db.insert(
      'risk_scores',
      {
        'risk_id': Uuid().v4(),
        'student_id': studentId,
        'computed_at': DateTime.now().toIso8601String(),
        'risk_score': riskScore.toDouble(),
        'risk_level': riskLevel,
        'contributing_factors': factorsJson,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    return RiskResult(
      score: riskScore,
      level: riskLevel,
      factors: factors.take(3).toList(),
    );
  }
}
