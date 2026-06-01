import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../providers/data_provider.dart';


class AddStudentScreen extends ConsumerStatefulWidget {
  const AddStudentScreen({super.key});

  @override
  _AddStudentScreenState createState() => _AddStudentScreenState();
}

class _AddStudentScreenState extends ConsumerState<AddStudentScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _rollController = TextEditingController();
  final TextEditingController _parentContactController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  String _selectedGender = 'Male';
  String _selectedLanguage = 'hi';
  int _selectedGrade = 5;
  String _selectedSection = 'A';
  DateTime? _selectedDob;
  bool _hasDisability = false;
  String? _disabilityType;
  bool _isMigrant = false;

  Future<void> _selectDob(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2015),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _selectedDob) {
      setState(() {
        _selectedDob = picked;
      });
    }
  }

  Future<void> _saveStudent() async {
    if (_formKey.currentState!.validate()) {
      final db = await ref.read(databaseProvider);
      final newId = const Uuid().v4();

      final studentMap = {
        'student_id': newId,
        'teacher_id': 'T001', // Default Demo ID
        'name': _nameController.text.trim(),
        'roll_number': _rollController.text.trim(),
        'gender': _selectedGender,
        'dob': _selectedDob?.toIso8601String().split('T')[0],
        'primary_language': _selectedLanguage,
        'grade': _selectedGrade,
        'section': _selectedSection,
        'has_disability': _hasDisability ? 1 : 0,
        'disability_type': _hasDisability ? _disabilityType : null,
        'is_migrant': _isMigrant ? 1 : 0,
        'parent_contact': _parentContactController.text.trim(),
        'notes': _notesController.text.trim(),
        'is_active': 1,
        'created_at': DateTime.now().toIso8601String(),
      };

      await db.insert('students', studentMap);

      // Queue for sync with full payload
      await db.insert('sync_queue', {
        'sync_id': Uuid().v4(),
        'table_name': 'students',
        'record_id': newId,
        'operation': 'INSERT',
        'payload': jsonEncode(studentMap),
        'created_at': DateTime.now().toIso8601String()
      });

      // Refresh provider
      ref.invalidate(studentsProvider);
      if (!mounted) return;
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Add New Student'),
        backgroundColor: Color(0xFF1B2A4A),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(labelText: 'Full Name *', border: OutlineInputBorder()),
                validator: (val) => val == null || val.isEmpty ? 'Required' : null,
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: _rollController,
                decoration: InputDecoration(labelText: 'Roll Number', border: OutlineInputBorder()),
              ),
              SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _selectedGender,
                decoration: const InputDecoration(labelText: 'Gender', border: OutlineInputBorder()),
                items: ['Male', 'Female', 'Other'].map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                onChanged: (val) => setState(() => _selectedGender = val!),
              ),
              SizedBox(height: 16),
              // DOB Date Picker Button
              OutlinedButton.icon(
                icon: Icon(Icons.calendar_today),
                label: Text(_selectedDob == null
                    ? 'Select Date of Birth'
                    : 'DOB: ${_selectedDob!.toIso8601String().split('T')[0]}'),
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  alignment: Alignment.centerLeft,
                ),
                onPressed: () => _selectDob(context),
              ),
              SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _selectedLanguage,
                decoration: const InputDecoration(labelText: 'Primary Language spoken at home', border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(value: 'en', child: Text('English')),
                  DropdownMenuItem(value: 'hi', child: Text('Hindi')),
                  DropdownMenuItem(value: 'mr', child: Text('Marathi')),
                  DropdownMenuItem(value: 'ta', child: Text('Tamil')),
                  DropdownMenuItem(value: 'te', child: Text('Telugu')),
                ],
                onChanged: (val) => setState(() => _selectedLanguage = val!),
              ),
              SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: _selectedGrade,
                      decoration: const InputDecoration(labelText: 'Grade / Class', border: OutlineInputBorder()),
                      items: List.generate(12, (index) => index + 1)
                          .map((g) => DropdownMenuItem(value: g, child: Text('Grade $g')))
                          .toList(),
                      onChanged: (val) => setState(() => _selectedGrade = val!),
                    ),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedSection,
                      decoration: const InputDecoration(labelText: 'Section', border: OutlineInputBorder()),
                      items: ['A', 'B', 'C', 'D'].map((s) => DropdownMenuItem(value: s, child: Text('Section $s'))).toList(),
                      onChanged: (val) => setState(() => _selectedSection = val!),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: _parentContactController,
                decoration: InputDecoration(labelText: 'Parent Contact Number', border: OutlineInputBorder()),
                keyboardType: TextInputType.phone,
              ),
              SizedBox(height: 16),
              SwitchListTile(
                title: Text('Is Migrant Background?'),
                value: _isMigrant,
                onChanged: (val) => setState(() => _isMigrant = val),
              ),
              SizedBox(height: 16),
              SwitchListTile(
                title: Text('Has Disability?'),
                value: _hasDisability,
                onChanged: (val) => setState(() => _hasDisability = val),
              ),
              if (_hasDisability) ...[
                SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: InputDecoration(labelText: 'Disability Type', border: OutlineInputBorder()),
                  items: ['visual', 'hearing', 'learning', 'physical', 'other']
                      .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                      .toList(),
                  onChanged: (val) => setState(() => _disabilityType = val!),
                ),
              ],
              SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                maxLines: 3,
                decoration: InputDecoration(labelText: 'General Notes', border: OutlineInputBorder()),
              ),
              SizedBox(height: 32),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFFE87722),
                  padding: EdgeInsets.symmetric(vertical: 16)
                ),
                onPressed: _saveStudent,
                child: Text('Save Student', style: TextStyle(color: Colors.white, fontSize: 16)),
              )
            ],
          ),
        ),
      ),
    );
  }
}
