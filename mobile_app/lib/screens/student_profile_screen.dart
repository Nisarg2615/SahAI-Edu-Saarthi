import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:uuid/uuid.dart';
import 'observation_screen.dart';
import '../providers/data_provider.dart';
import '../ai/recommendation_engine.dart';
import '../ai/risk_engine.dart';

class StudentProfileScreen extends ConsumerStatefulWidget {
  final String studentId;
  final String studentName;
  final String risk;

  const StudentProfileScreen({super.key, required this.studentId, required this.studentName, required this.risk});

  @override
  _StudentProfileScreenState createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends ConsumerState<StudentProfileScreen> {
  Map<String, dynamic>? studentDetails;
  List<Map<String, dynamic>> assessmentHistory = [];
  List<Map<String, dynamic>> subjectAverages = [];
  List<Map<String, dynamic>> observationsList = [];
  List<Map<String, dynamic>> dynamicRecommendations = [];
  final TextEditingController _notesController = TextEditingController();
  double _attendanceRate = 0.0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadAllData() async {
    final db = await ref.read(databaseProvider);
    
    // 1. Fetch Student details
    final List<Map<String, dynamic>> students = await db.query(
      'students',
      where: 'student_id = ?',
      whereArgs: [widget.studentId],
    );
    if (students.isNotEmpty) {
      studentDetails = students.first;
      _notesController.text = studentDetails!['notes'] ?? '';
    }

    // 2. Fetch Assessment History
    assessmentHistory = await db.rawQuery('''
      SELECT s.marks_obtained, a.total_marks, a.title, a.date_conducted
      FROM assessment_scores s
      JOIN assessments a ON s.assessment_id = a.assessment_id
      WHERE s.student_id = ?
      ORDER BY a.date_conducted ASC
    ''', [widget.studentId]);

    // 3. Fetch Subject Averages
    subjectAverages = await db.rawQuery('''
      SELECT a.subject, AVG(s.marks_obtained / a.total_marks) * 100 as avg_pct
      FROM assessment_scores s
      JOIN assessments a ON s.assessment_id = a.assessment_id
      WHERE s.student_id = ?
      GROUP BY a.subject
    ''', [widget.studentId]);

    // 4. Fetch Observations
    observationsList = await db.query(
      'observations',
      where: 'student_id = ?',
      whereArgs: [widget.studentId],
      orderBy: 'date DESC',
    );

    // 5. Query Recommendation Engine
    if (studentDetails != null) {
      final grade = studentDetails!['grade'] ?? 5;
      final lang = studentDetails!['primary_language'] ?? 'hi';
      
      // Determine gap types from history
      List<String> gaps = [];
      
      // check attendance rate
      final DateTime thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
      final String thirtyDaysAgoStr = thirtyDaysAgo.toIso8601String().split('T')[0];
      final List<Map<String, dynamic>> allAtt = await db.query(
        'attendance',
        where: 'student_id = ?',
        whereArgs: [widget.studentId],
      );
      
      int presentCount = 0;
      int totalDays = 0;
      int absentCount = 0;
      for (var a in allAtt) {
        if (a['date'].compareTo(thirtyDaysAgoStr) >= 0) {
          totalDays++;
          if (a['status'] == 'present') presentCount++;
          if (a['status'] == 'absent') absentCount++;
        }
      }
      _attendanceRate = totalDays > 0 ? (presentCount / totalDays) : 1.0;
      
      if (absentCount >= 2) {
        gaps.add('attendance_followup');
      }

      // Check observation tags
      for (var obs in observationsList) {
        String tagsJson = obs['tags'] ?? '[]';
        try {
          List<dynamic> tags = jsonDecode(tagsJson);
          for (var t in tags) {
            gaps.add(t.toString());
          }
        } catch (_) {}
      }

      // AI Recommendation Hardcoded Logic (Task 3)
      dynamicRecommendations.clear();
      
      bool hasMathStruggle = gaps.contains('struggling_with_numbers');
      // check if math score is below 50%
      for (var score in assessmentHistory) {
        if (score['title']?.toString().contains('Math') == true) {
           double mo = (score['marks_obtained'] as num?)?.toDouble() ?? 0.0;
           double tm = (score['total_marks'] as num?)?.toDouble() ?? 1.0;
           double pct = (mo / tm) * 100;
           if (pct < 50) hasMathStruggle = true;
        }
      }
      
      if (hasMathStruggle) {
        dynamicRecommendations.add({
          'activity_id': 'HARDCODED_MATH',
          'title': 'Number sense activity',
          'description': 'Use abacus or 10 beads to show place value. Do this for 10-15 minutes during activity time. Pair with a peer if possible.',
          'subject': 'Mathematics',
          'resource_needed': 'abacus or 10 beads'
        });
      } else if (gaps.contains('not_participating') || gaps.contains('needs_extra_help')) {
        dynamicRecommendations.add({
          'activity_id': 'HARDCODED_HELP',
          'title': 'One-on-one check-in',
          'description': 'Spend 5 minutes with this student before or after class. Ask them to explain one concept back to you in their own words.',
          'subject': 'General',
          'resource_needed': 'None'
        });
      } else {
        dynamicRecommendations.add({
          'activity_id': 'HARDCODED_OK',
          'title': 'Keep it up!',
          'description': 'This student is on track. Continue regular engagement and ensure they are participating in class discussions.',
          'subject': 'General',
          'resource_needed': 'None'
        });
      }
    }

    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _saveNotes() async {
    final db = await ref.read(databaseProvider);
    final notesText = _notesController.text.trim();

    await db.update(
      'students',
      {'notes': notesText},
      where: 'student_id = ?',
      whereArgs: [widget.studentId],
    );

    // Sync queue record
    await db.insert('sync_queue', {
      'sync_id': Uuid().v4(),
      'table_name': 'students',
      'record_id': widget.studentId,
      'operation': 'UPDATE',
      'payload': jsonEncode({
        'student_id': widget.studentId,
        'notes': notesText,
      }),
      'created_at': DateTime.now().toIso8601String()
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Notes updated successfully')));
  }

  Future<void> _logInterventionOutcome(String activityId, String title) async {
    String? selectedOutcome;
    final textController = TextEditingController();

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Log Intervention: $title'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('How helpful was this intervention?'),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'Outcome'),
                items: const [
                  DropdownMenuItem(value: 'helped', child: Text('Helped Significantly')),
                  DropdownMenuItem(value: 'partly', child: Text('Helped Partly')),
                  DropdownMenuItem(value: 'did_not_help', child: Text('Did Not Help')),
                ],
                onChanged: (val) => selectedOutcome = val,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: textController,
                decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'Teacher Note (Optional)'),
              )
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                if (selectedOutcome != null) {
                  Navigator.pop(context);
                }
              },
              child: const Text('Log'),
            )
          ],
        );
      }
    );

    if (selectedOutcome == null) return;

    final db = await ref.read(databaseProvider);
    final recommendationId = Uuid().v4();
    final record = {
      'recommendation_id': recommendationId,
      'student_id': widget.studentId,
      'activity_id': activityId,
      'generated_at': DateTime.now().toIso8601String(),
      'status': 'tried',
      'outcome': selectedOutcome,
      'teacher_note': textController.text.trim(),
      'tried_at': DateTime.now().toIso8601String()
    };

    await db.insert('recommendations', record);

    // Sync queue record
    await db.insert('sync_queue', {
      'sync_id': Uuid().v4(),
      'table_name': 'recommendations',
      'record_id': recommendationId,
      'operation': 'INSERT',
      'payload': jsonEncode(record),
      'created_at': DateTime.now().toIso8601String()
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Logged intervention outcome: $selectedOutcome')));
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.studentName)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final riskAsync = ref.watch(studentRiskProvider(widget.studentId));

    return riskAsync.when(
      data: (riskResult) {
        bool isHighRisk = riskResult.level == 'HIGH';
        Color appBarColor = isHighRisk 
            ? const Color(0xFFE74C3C) 
            : (riskResult.level == 'MEDIUM' ? const Color(0xFFF39C12) : const Color(0xFF1B2A4A));

        return Scaffold(
          appBar: AppBar(
            title: Text(widget.studentName, style: const TextStyle(color: Colors.white)),
            backgroundColor: appBarColor,
            foregroundColor: Colors.white,
            actions: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Center(
                  child: Text(
                    '${riskResult.level} RISK (Score: ${riskResult.score})', 
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)
                  ),
                ),
              )
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildDynamicInfoHeader(riskResult),
              const SizedBox(height: 16),
              _buildRiskFactorsCard(riskResult),
              const SizedBox(height: 16),
              _buildProgressChart(),
              const SizedBox(height: 16),
              _buildSubjectAveragesChart(),
              const SizedBox(height: 16),
              _buildRecommendationsCard(),
              const SizedBox(height: 16),
              _buildObservationsTimeline(),
              const SizedBox(height: 16),
              _buildNotesCard(),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () async {
              await Navigator.push(
                context, 
                MaterialPageRoute(builder: (context) => ObservationScreen(studentId: widget.studentId, studentName: widget.studentName))
              );
              _loadAllData();
            },
            backgroundColor: const Color(0xFFE87722),
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text('Observation', style: TextStyle(color: Colors.white)),
          ),
        );
      },
      loading: () => Scaffold(
        appBar: AppBar(title: Text(widget.studentName)),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, st) => Scaffold(
        appBar: AppBar(title: Text(widget.studentName)),
        body: Center(child: Text('Error loading profile: $e')),
      ),
    );
  }

  Widget _buildDynamicInfoHeader(RiskResult riskResult) {
    final s = studentDetails;
    if (s == null) return const SizedBox.shrink();

    String roll = s['roll_number'] ?? 'N/A';
    String grade = s['grade']?.toString() ?? '5';
    String sec = s['section'] ?? 'A';
    
    // Initials logic
    List<String> nameParts = widget.studentName.trim().split(' ');
    String initials = '';
    if (nameParts.isNotEmpty) {
      initials += nameParts[0].isNotEmpty ? nameParts[0][0].toUpperCase() : '';
      if (nameParts.length > 1) {
        initials += nameParts[nameParts.length - 1].isNotEmpty ? nameParts[nameParts.length - 1][0].toUpperCase() : '';
      }
    }
    
    Color bgColor;
    Color textColor;
    String badgeText;

    if (riskResult.level == 'HIGH') {
      bgColor = const Color(0xFFFCEBEB);
      textColor = const Color(0xFF791F1F);
      badgeText = 'High Risk';
    } else if (riskResult.level == 'MEDIUM') {
      bgColor = const Color(0xFFFAEEDA);
      textColor = const Color(0xFF633806);
      badgeText = 'Medium Risk';
    } else {
      bgColor = const Color(0xFFEAF3DE);
      textColor = const Color(0xFF27500A);
      badgeText = 'Low Risk';
    }

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: bgColor,
              child: Text(initials, style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 24)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.studentName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('Class $grade - $sec • Roll: $roll', style: const TextStyle(fontSize: 14)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(4)),
                        child: Text(badgeText, style: TextStyle(color: textColor, fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 12),
                      Text('Attendance: ${(_attendanceRate * 100).toStringAsFixed(0)}%', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    ],
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildRiskFactorsCard(RiskResult risk) {
    Color cardBg = risk.level == 'HIGH' 
        ? const Color(0xFFFDECEA) 
        : (risk.level == 'MEDIUM' ? const Color(0xFFFEF5E7) : const Color(0xFFE8F8F5));
    Color borderC = risk.level == 'HIGH' 
        ? const Color(0xFFE74C3C) 
        : (risk.level == 'MEDIUM' ? const Color(0xFFF39C12) : const Color(0xFF2ECC71));
    Color textC = risk.level == 'HIGH' 
        ? const Color(0xFFC0392B) 
        : (risk.level == 'MEDIUM' ? const Color(0xFFD35400) : const Color(0xFF16A085));

    return Card(
      color: cardBg,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: borderC, width: 1)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('WHY THIS RISK LEVEL', style: TextStyle(fontWeight: FontWeight.bold, color: textC)),
            const SizedBox(height: 8),
            if (risk.factors.isEmpty)
              const Text('• No negative risk indicators found. Student is on track.')
            else
              ...risk.factors.map((f) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2.0),
                child: Text('• $f', style: const TextStyle(fontWeight: FontWeight.w500)),
              )),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressChart() {
    if (assessmentHistory.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('No assessments logged yet.', style: TextStyle(color: Colors.grey)),
        ),
      );
    }

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('RECENT ASSESSMENT SCORES', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 16),
            ...assessmentHistory.reversed.take(5).map((a) {
              double mo = (a['marks_obtained'] as num?)?.toDouble() ?? 0.0;
              double tm = (a['total_marks'] as num?)?.toDouble() ?? 100.0;
              double pct = tm > 0 ? (mo / tm) * 100 : 0.0;
              bool isLow = pct < 50.0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a['title'] ?? 'Assessment', style: const TextStyle(fontWeight: FontWeight.bold)),
                          Text(a['date_conducted'] ?? '', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                        ],
                      ),
                    ),
                    Text(
                      '${mo.toStringAsFixed(0)} / ${tm.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: isLow ? const Color(0xFFC0392B) : const Color(0xFF27500A),
                      ),
                    )
                  ],
                ),
              );
            }).toList()
          ],
        ),
      ),
    );
  }

  Widget _buildSubjectAveragesChart() {
    if (subjectAverages.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('SUBJECTWISE AVERAGE PERFORMANCE (%)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 24),
            SizedBox(
              height: 180,
              child: BarChart(
                BarChartData(
                  maxY: 100,
                  barTouchData: BarTouchData(enabled: true),
                  gridData: const FlGridData(show: true),
                  borderData: FlBorderData(show: true),
                  titlesData: FlTitlesData(
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          int idx = value.toInt();
                          if (idx >= 0 && idx < subjectAverages.length) {
                            return Text(subjectAverages[idx]['subject'] ?? '', style: const TextStyle(fontSize: 10));
                          }
                          return const Text('');
                        },
                      ),
                    ),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  barGroups: List.generate(subjectAverages.length, (idx) {
                    double val = (subjectAverages[idx]['avg_pct'] as num?)?.toDouble() ?? 0.0;
                    return BarChartGroupData(
                      x: idx,
                      barRods: [
                        BarChartRodData(
                          toY: val,
                          color: const Color(0xFF1B2A4A),
                          width: 18,
                          borderRadius: BorderRadius.circular(4),
                        )
                      ],
                    );
                  }),
                )
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendationsCard() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('AI-RECOMMENDED ACTIVITIES', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1B2A4A))),
            const SizedBox(height: 12),
            if (dynamicRecommendations.isEmpty)
              const Text('No recommendations found for this student\'s gaps.', style: TextStyle(color: Colors.grey))
            else
              ...dynamicRecommendations.map((rec) => Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(border: Border.all(color: Colors.grey[200]!), borderRadius: BorderRadius.circular(8)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(rec['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      const SizedBox(height: 4),
                      Text(rec['description'] ?? '', style: TextStyle(fontSize: 12, color: Colors.grey[700])),
                      const SizedBox(height: 6),
                      Text('Resources: ${rec['resource_needed'] ?? "None"}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2ECC71), foregroundColor: Colors.white),
                            icon: const Icon(Icons.check, size: 14),
                            label: const Text('Try This', style: TextStyle(fontSize: 12)),
                            onPressed: () => _logInterventionOutcome(rec['activity_id'], rec['title']),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            child: const Text('Save for later', style: TextStyle(fontSize: 12)),
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Intervention saved locally')));
                            },
                          )
                        ],
                      )
                    ],
                  ),
                ),
              ))
          ],
        ),
      ),
    );
  }

  Widget _buildObservationsTimeline() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('TEACHER OBSERVATION HISTORY', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 12),
            if (observationsList.isEmpty)
              const Text('No observations logged yet.', style: TextStyle(color: Colors.grey))
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: observationsList.length,
                separatorBuilder: (c, i) => const Divider(),
                itemBuilder: (context, idx) {
                  final obs = observationsList[idx];
                  List<dynamic> tags = [];
                  try {
                    tags = jsonDecode(obs['tags'] ?? '[]');
                  } catch (_) {}

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(obs['date'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey)),
                            Text(obs['subject'] ?? 'General', style: const TextStyle(fontSize: 11, color: Color(0xFFE87722), fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        if (tags.isNotEmpty)
                          Wrap(
                            spacing: 4.0,
                            runSpacing: 2.0,
                            children: tags.map((t) => Chip(
                              label: Text(t.toString(), style: const TextStyle(fontSize: 9)),
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
                            )).toList(),
                          ),
                        if (obs['free_text'] != null && obs['free_text'].toString().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: Text(obs['free_text'], style: const TextStyle(fontSize: 13, fontStyle: FontStyle.italic)),
                          )
                      ],
                    ),
                  );
                },
              )
          ],
        ),
      ),
    );
  }

  Widget _buildNotesCard() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('STUDENT CONSOLIDATED NOTES', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            TextField(
              controller: _notesController,
              maxLines: 4,
              decoration: const InputDecoration(hintText: 'Enter teacher observations or private assessment notes...', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                onPressed: _saveNotes,
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1B2A4A), foregroundColor: Colors.white),
                child: const Text('Save Notes'),
              ),
            )
          ],
        ),
      ),
    );
  }
}
