import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import 'attendance_screen.dart';
import 'student_profile_screen.dart';
import 'assessment_screen.dart';
import 'add_student_screen.dart';
import 'login_screen.dart';
import '../providers/data_provider.dart';
import '../api/sync_api.dart';
import '../api/auth_api.dart';
import '../utils/translations.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  _DashboardScreenState createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  Timer? _syncTimer;
  final SyncApiService _syncApi = SyncApiService();
  final AuthApiService _authApi = AuthApiService();

  int _currentIndex = 0;
  int _pendingSyncCount = 0;
  int _highRiskCount = 0;
  int _medRiskCount = 0;
  int _attendanceMarkedToday = 0;
  String _selectedLangFilter = 'All';
  String _studentSearchQuery = '';

  @override
  void initState() {
    super.initState();
    // Auto-sync every 60 seconds
    _syncTimer = Timer.periodic(const Duration(seconds: 60), (timer) {
      _syncApi.pushChanges().then((_) => _loadStats());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadStats();
    });
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadStats() async {
    final db = await ref.read(databaseProvider);

    // 1. Get pending sync counts
    final syncQueueResult = await db.rawQuery('SELECT COUNT(*) as count FROM sync_queue');
    final pendingCount = syncQueueResult.isNotEmpty ? (syncQueueResult.first['count'] as int? ?? 0) : 0;

    // 2. Get today's attendance marked count
    final String todayStr = DateTime.now().toIso8601String().split('T')[0];
    final attendanceResult = await db.rawQuery(
      'SELECT COUNT(*) as count FROM attendance WHERE date = ?',
      [todayStr],
    );
    final attCount = attendanceResult.isNotEmpty ? (attendanceResult.first['count'] as int? ?? 0) : 0;

    // 3. Count dynamic risk states from SQLite cache if available, or compute on the fly
    // Let's query cached risk_scores for each student's latest computation
    final latestRisks = await db.rawQuery('''
      SELECT r.student_id, r.risk_level
      FROM risk_scores r
      WHERE r.computed_at = (
        SELECT MAX(r2.computed_at)
        FROM risk_scores r2
        WHERE r2.student_id = r.student_id
      )
    ''');

    int high = 0;
    int med = 0;
    for (var row in latestRisks) {
      if (row['risk_level'] == 'HIGH') high++;
      if (row['risk_level'] == 'MEDIUM') med++;
    }

    if (mounted) {
      setState(() {
        _pendingSyncCount = pendingCount;
        _attendanceMarkedToday = attCount;
        _highRiskCount = high;
        _medRiskCount = med;
      });
    }
  }

  void _refreshAll() {
    ref.invalidate(studentsProvider);
    ref.invalidate(assessmentsProvider);
    _loadStats();
  }

  Future<void> _logout() async {
    await _authApi.logout();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final studentsAsync = ref.watch(studentsProvider);
    final lang = ref.watch(localeProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(AppTranslations.get('dashboard_title', lang), style: const TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF1B2A4A),
        actions: [
          TextButton(
            onPressed: () {
              ref.read(localeProvider.notifier).changeLocale(lang == 'en' ? 'hi' : 'en');
            },
            child: Text(lang == 'en' ? 'हिंदी' : 'EN', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
          IconButton(
            icon: Stack(
              children: [
                const Icon(Icons.sync, color: Colors.white),
                if (_pendingSyncCount > 0)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                      constraints: const BoxConstraints(minWidth: 12, minHeight: 12),
                      child: Text('$_pendingSyncCount', style: const TextStyle(color: Colors.white, fontSize: 8), textAlign: TextAlign.center),
                    ),
                  )
              ],
            ),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(AppTranslations.get('syncing', lang)))
              );
              _syncApi.pushChanges().then((_) => _loadStats());
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: _logout,
          )
        ],
      ),
      floatingActionButton: _currentIndex == 1
          ? FloatingActionButton(
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (c) => AddStudentScreen())).then((_) => _refreshAll());
              },
              backgroundColor: const Color(0xFFE87722),
              child: const Icon(Icons.person_add, color: Colors.white),
            )
          : (_currentIndex == 2
              ? FloatingActionButton(
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => AssessmentScreen())).then((_) => _refreshAll());
                  },
                  backgroundColor: const Color(0xFFE87722),
                  child: const Icon(Icons.add, color: Colors.white),
                )
              : null),
      body: studentsAsync.when(
        data: (students) {
          if (_currentIndex == 0) {
            return _buildHomeTab(context, students, lang);
          } else if (_currentIndex == 1) {
            return _buildStudentsTab(context, students, lang);
          } else {
            return _buildAssessmentsTab(context, lang);
          }
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Error loading class data: $e')),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: const Color(0xFF1B2A4A),
        unselectedItemColor: Colors.grey,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
          _refreshAll();
        },
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Students'),
          BottomNavigationBarItem(icon: Icon(Icons.assessment), label: 'Assessments'),
        ],
      ),
    );
  }

  Widget _buildHomeTab(BuildContext context, List<Map<String, dynamic>> students, String lang) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildDynamicSummaryCard(context, students.length),
        const SizedBox(height: 24),
        const Text(
          'Struggling / At-Risk Students Today',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        // Filter student list to only show High & Medium Risk
        students.isEmpty 
          ? const Center(child: Text('No students in class roster. Please add some first.'))
          : Consumer(
              builder: (context, ref, child) {
                int shownCount = 0;
                final cardsList = students.map((s) {
                  final riskAsync = ref.watch(studentRiskProvider(s['student_id']));
                  return riskAsync.when(
                    data: (riskResult) {
                      if (riskResult.level == 'HIGH' || riskResult.level == 'MEDIUM') {
                        shownCount++;
                        Color rColor = riskResult.level == 'HIGH' ? Colors.red : Colors.orange;
                        String reason = riskResult.factors.isNotEmpty ? riskResult.factors.first : 'Needs monitoring';
                        return _buildStudentCard(context, s['student_id'], s['name'], '${riskResult.level} Risk', rColor, reason);
                      }
                      return const SizedBox.shrink();
                    },
                    loading: () => const SizedBox.shrink(),
                    error: (e, st) => const SizedBox.shrink(),
                  );
                }).toList();

                if (shownCount == 0) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.check_circle, color: Colors.green, size: 48),
                          SizedBox(height: 8),
                          Text(
                            'All students are on track today. Great work!',
                            style: TextStyle(fontSize: 16, fontStyle: FontStyle.italic, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return Column(children: cardsList);
              },
            ),
      ],
    );
  }

  Widget _buildStudentsTab(BuildContext context, List<Map<String, dynamic>> students, String lang) {
    // Apply search and filters
    final filteredList = students.where((s) {
      final matchesSearch = s['name'].toString().toLowerCase().contains(_studentSearchQuery.toLowerCase());
      final matchesLang = _selectedLangFilter == 'All' || s['primary_language'].toString() == _selectedLangFilter;
      return matchesSearch && matchesLang;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    labelText: 'Search Students',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (val) {
                    setState(() {
                      _studentSearchQuery = val;
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              DropdownButton<String>(
                value: _selectedLangFilter,
                underline: const SizedBox(),
                icon: const Icon(Icons.filter_list),
                items: const [
                  DropdownMenuItem(value: 'All', child: Text('All Languages')),
                  DropdownMenuItem(value: 'en', child: Text('English')),
                  DropdownMenuItem(value: 'hi', child: Text('Hindi')),
                  DropdownMenuItem(value: 'mr', child: Text('Marathi')),
                  DropdownMenuItem(value: 'ta', child: Text('Tamil')),
                ],
                onChanged: (val) {
                  setState(() {
                    _selectedLangFilter = val!;
                  });
                },
              )
            ],
          ),
        ),
        Expanded(
          child: filteredList.isEmpty
              ? const Center(child: Text('No students match filters.'))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: filteredList.length,
                  itemBuilder: (context, idx) {
                    final s = filteredList[idx];
                    return Consumer(
                      builder: (context, ref, child) {
                        final riskAsync = ref.watch(studentRiskProvider(s['student_id']));
                        return riskAsync.when(
                          data: (riskResult) {
                            Color rColor = riskResult.level == 'HIGH' ? Colors.red : (riskResult.level == 'MEDIUM' ? Colors.orange : Colors.green);
                            String reason = riskResult.factors.isNotEmpty ? riskResult.factors.first : 'On track';
                            return _buildStudentCard(context, s['student_id'], s['name'], '${riskResult.level} Risk', rColor, reason);
                          },
                          loading: () => const ListTile(title: CircularProgressIndicator()),
                          error: (e, st) => ListTile(title: Text(s['name']), subtitle: const Text('Error loading risk score')),
                        );
                      },
                    );
                  },
                ),
        )
      ],
    );
  }

  Widget _buildAssessmentsTab(BuildContext context, String lang) {
    final assessmentsAsync = ref.watch(assessmentsProvider);

    return assessmentsAsync.when(
      data: (assessments) {
        if (assessments.isEmpty) {
          return const Center(child: Text('No assessments logged yet. Tap "+" to create one.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: assessments.length,
          itemBuilder: (context, idx) {
            final a = assessments[idx];
            return FutureBuilder<List<Map<String, dynamic>>>(
              future: ref.read(databaseProvider).then((db) => db.query('assessment_scores', where: 'assessment_id = ?', whereArgs: [a['assessment_id']])),
              builder: (context, snapshot) {
                double avg = 0.0;
                List<Map<String, dynamic>> scores = snapshot.data ?? [];
                if (scores.isNotEmpty) {
                  double total = 0;
                  for (var s in scores) {
                    total += (s['marks_obtained'] as num).toDouble();
                  }
                  avg = total / scores.length;
                }
                
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFF1B2A4A),
                      child: Text(a['subject'][0], style: const TextStyle(color: Colors.white)),
                    ),
                    title: Text(a['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${a['subject']} · Date: ${a['date_conducted']}'),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Avg: ${avg.toStringAsFixed(1)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF27500A))),
                        Text('Max: ${a['total_marks'].toStringAsFixed(0)}', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                      ],
                    ),
                    onTap: () async {
                      final db = await ref.read(databaseProvider);
                      final allStudents = await db.query('students');
                      if (!context.mounted) return;
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text('${a['title']} Breakdown'),
                          content: SizedBox(
                            width: double.maxFinite,
                            child: ListView.builder(
                              shrinkWrap: true,
                              itemCount: scores.length,
                              itemBuilder: (c, i) {
                                final s = scores[i];
                                final student = allStudents.firstWhere((st) => st['student_id'] == s['student_id'], orElse: () => {'name': 'Unknown'});
                                return ListTile(
                                  title: Text(student['name']?.toString() ?? 'Unknown'),
                                  trailing: Text('${s['marks_obtained']} / ${a['total_marks']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                );
                              }
                            ),
                          ),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))
                          ]
                        )
                      );
                    },
                  ),
                );
              }
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => Center(child: Text('Error loading assessments: $e')),
    );
  }

  Widget _buildDynamicSummaryCard(BuildContext context, int studentCount) {
    final syncStatusText = _pendingSyncCount > 0
        ? '📴 Offline · $_pendingSyncCount pending syncs'
        : '✅ Synced';

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Today\'s Class Summary', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text(syncStatusText, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _pendingSyncCount > 0 ? Colors.orange : Colors.green)),
              ],
            ),
            const Divider(),
            Text('🔴 $_highRiskCount High Risk | 🟠 $_medRiskCount Medium Risk', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            const SizedBox(height: 8),
            Text('📅 Attendance: $_attendanceMarkedToday/$studentCount marked today'),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => AttendanceScreen())).then((_) => _refreshAll());
                    },
                    icon: const Icon(Icons.fact_check, size: 16),
                    label: const Text('Mark Attendance'),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildStudentCard(BuildContext context, String id, String name, String risk, Color riskColor, String reason) {
    // 1. Calculate initials
    List<String> nameParts = name.trim().split(' ');
    String initials = '';
    if (nameParts.isNotEmpty) {
      initials += nameParts[0].isNotEmpty ? nameParts[0][0].toUpperCase() : '';
      if (nameParts.length > 1) {
        initials += nameParts[nameParts.length - 1].isNotEmpty ? nameParts[nameParts.length - 1][0].toUpperCase() : '';
      }
    }
    if (initials.isEmpty) initials = '?';

    // 2. Set colors based on risk
    Color bgColor;
    Color textColor;
    String badgeText;

    if (risk.contains('HIGH')) {
      bgColor = const Color(0xFFFCEBEB);
      textColor = const Color(0xFF791F1F);
      badgeText = 'High Risk';
    } else if (risk.contains('MEDIUM')) {
      bgColor = const Color(0xFFFAEEDA);
      textColor = const Color(0xFF633806);
      badgeText = 'Medium Risk';
    } else {
      bgColor = const Color(0xFFEAF3DE);
      textColor = const Color(0xFF27500A);
      badgeText = 'Low Risk';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: bgColor,
          child: Text(initials, style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
        ),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(badgeText, style: TextStyle(color: textColor, fontSize: 12, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 4),
            Text(reason, style: const TextStyle(fontSize: 12)),
          ],
        ),
        isThreeLine: true,
        trailing: ElevatedButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => StudentProfileScreen(
                  studentId: id,
                  studentName: name,
                  risk: risk,
                ),
              ),
            ).then((_) => _refreshAll());
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF1B2A4A),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
            minimumSize: const Size(0, 36),
          ),
          child: const Text('Act →', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => StudentProfileScreen(
                studentId: id,
                studentName: name,
                risk: risk,
              ),
            ),
          ).then((_) => _refreshAll());
        },
      ),
    );
  }
}
