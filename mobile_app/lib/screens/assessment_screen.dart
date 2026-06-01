import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../providers/data_provider.dart';


class AssessmentScreen extends ConsumerStatefulWidget {
  const AssessmentScreen({super.key});

  @override
  _AssessmentScreenState createState() => _AssessmentScreenState();
}

class _AssessmentScreenState extends ConsumerState<AssessmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _totalMarksController = TextEditingController();
  String _selectedSubject = 'Mathematics';
  bool _isLoading = true;

  final List<String> subjects = ['Mathematics', 'Hindi', 'English', 'EVS'];
  List<Map<String, dynamic>> studentsList = [];

  @override
  void initState() {
    super.initState();
    _loadStudents();
    _totalMarksController.addListener(_onTotalMarksChanged);
  }

  @override
  void dispose() {
    _totalMarksController.removeListener(_onTotalMarksChanged);
    _totalMarksController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  void _onTotalMarksChanged() {
    setState(() {}); // Rebuild to update score denominator displays
  }

  Future<void> _loadStudents() async {
    final db = await ref.read(databaseProvider);
    final List<Map<String, dynamic>> results = await db.query('students', where: 'is_active = 1');
    setState(() {
      studentsList = results.map((student) {
        return {
          'student_id': student['student_id'],
          'name': student['name'],
          'score': 0.0,
          'attempted': true,
          'controller': TextEditingController(text: '')
        };
      }).toList();
      _isLoading = false;
    });
  }

  double get classAverage {
    double total = 0;
    int count = 0;
    for (var s in studentsList) {
      if (s['attempted'] == true) {
        double val = s['score'] ?? 0.0;
        total += val;
        count++;
      }
    }
    if (count == 0) return 0.0;
    return total / count;
  }

  Future<void> _saveAssessment() async {
    if (!_formKey.currentState!.validate() || studentsList.isEmpty) return;

    setState(() {
      _isLoading = true;
    });

    final db = await ref.read(databaseProvider);
    final String assessmentId = Uuid().v4();
    final double totalMarks = double.tryParse(_totalMarksController.text.trim()) ?? 10.0;
    final String todayStr = DateTime.now().toIso8601String().split('T')[0];
    final riskEngine = ref.read(riskEngineProvider);

    // 1. Create Assessment Record
    final assessmentMap = {
      'assessment_id': assessmentId,
      'teacher_id': 'T001',
      'title': _titleController.text.trim(),
      'subject': _selectedSubject,
      'assessment_type': 'Quiz',
      'total_marks': totalMarks,
      'date_conducted': todayStr,
      'notes': '',
      'created_at': DateTime.now().toIso8601String()
    };

    await db.insert('assessments', assessmentMap);

    await db.insert('sync_queue', {
      'sync_id': Uuid().v4(),
      'table_name': 'assessments',
      'record_id': assessmentId,
      'operation': 'INSERT',
      'payload': jsonEncode(assessmentMap),
      'created_at': DateTime.now().toIso8601String()
    });

    // 2. Save Scores & Update Risk
    for (var s in studentsList) {
      final scoreId = Uuid().v4();
      final double obtained = s['score'] ?? 0.0;
      final scoreMap = {
        'score_id': scoreId,
        'assessment_id': assessmentId,
        'student_id': s['student_id'],
        'marks_obtained': obtained,
        'attempted': s['attempted'] == true ? 1 : 0
      };

      await db.insert('assessment_scores', scoreMap);

      await db.insert('sync_queue', {
        'sync_id': Uuid().v4(),
        'table_name': 'assessment_scores',
        'record_id': scoreId,
        'operation': 'INSERT',
        'payload': jsonEncode(scoreMap),
        'created_at': DateTime.now().toIso8601String()
      });

      // Trigger Risk scoring calculation
      await riskEngine.computeRiskScore(s['student_id'], 'T001');
      ref.invalidate(studentRiskProvider(s['student_id']));
    }

    ref.invalidate(studentsProvider);
    ref.invalidate(assessmentsProvider);

    if (!mounted) return;
    Navigator.pop(context);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Assessment saved successfully')));
  }

  @override
  Widget build(BuildContext context) {
    double totalM = double.tryParse(_totalMarksController.text.trim()) ?? 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('New Assessment'),
        backgroundColor: const Color(0xFF1B2A4A),
        foregroundColor: Colors.white,
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: _titleController,
                    decoration: const InputDecoration(labelText: 'Title (e.g. Chapter 4 Quiz) *', border: OutlineInputBorder()),
                    validator: (val) => val == null || val.isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedSubject,
                    decoration: const InputDecoration(labelText: 'Subject', border: OutlineInputBorder()),
                    items: subjects.map((sub) => DropdownMenuItem(value: sub, child: Text(sub))).toList(),
                    onChanged: (val) => setState(() => _selectedSubject = val!),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _totalMarksController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Total Marks *', border: OutlineInputBorder()),
                    validator: (val) => val == null || double.tryParse(val) == null ? 'Enter valid number' : null,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('ENTER SCORES', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[700])),
                      Text('Class Average: ${classAverage.toStringAsFixed(1)} / ${totalM > 0 ? totalM.toStringAsFixed(0) : '?'}', 
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFE87722))),
                    ],
                  ),
                  const Divider(),
                  ...studentsList.map((s) {
                    double currentVal = s['score'] ?? 0.0;
                    bool isAttempted = s['attempted'] == true;
                    bool showWarning = isAttempted && totalM > 0 && (currentVal / totalM) < 0.40;
                    bool showMedium = isAttempted && totalM > 0 && (currentVal / totalM) >= 0.40 && (currentVal / totalM) < 0.60;

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 3, 
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s['name'], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                Row(
                                  children: [
                                    Checkbox(
                                      value: isAttempted,
                                      onChanged: (val) {
                                        setState(() {
                                          s['attempted'] = val;
                                          if (val == false) {
                                            s['score'] = 0.0;
                                            (s['controller'] as TextEditingController).text = '0';
                                          }
                                        });
                                      },
                                    ),
                                    const Text('Attempted', style: TextStyle(fontSize: 12))
                                  ],
                                )
                              ],
                            )
                          ),
                          Expanded(
                            flex: 2, 
                            child: TextFormField(
                              controller: s['controller'] as TextEditingController,
                              keyboardType: TextInputType.number,
                              enabled: isAttempted,
                              onChanged: (val) {
                                double parsed = double.tryParse(val) ?? 0.0;
                                if (totalM > 0 && parsed > totalM) {
                                  parsed = totalM;
                                  (s['controller'] as TextEditingController).text = totalM.toStringAsFixed(0);
                                }
                                setState(() {
                                  s['score'] = parsed;
                                });
                              },
                              decoration: InputDecoration(
                                hintText: '--',
                                border: const OutlineInputBorder(),
                                contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                                suffixIcon: showWarning 
                                  ? const Icon(Icons.warning_amber_rounded, color: Colors.red)
                                  : (showMedium ? const Icon(Icons.info_outline, color: Colors.orange) : null),
                              ),
                            )
                          ),
                          const SizedBox(width: 12),
                          Text('/ ${totalM > 0 ? totalM.toStringAsFixed(0) : '?'}', style: TextStyle(color: Colors.grey[600]))
                        ],
                      ),
                    );
                   }),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _saveAssessment,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE87722), 
                        padding: const EdgeInsets.symmetric(vertical: 16)
                      ),
                      child: const Text('Save Assessment', style: TextStyle(fontSize: 18, color: Colors.white)),
                    ),
                  )
                ],
              ),
            ),
          )
    );
  }
}
