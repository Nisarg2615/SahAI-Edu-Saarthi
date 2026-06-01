import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dashboard_screen.dart';
import '../api/auth_api.dart';
import '../utils/translations.dart';
import '../providers/data_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _pinController = TextEditingController();
  final AuthApiService _authApi = AuthApiService();
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _login() async {
    final lang = ref.read(localeProvider);
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final success = await _authApi.login(
      _phoneController.text.trim(),
      _pinController.text.trim(),
    );

    setState(() {
      _isLoading = false;
    });

    if (success) {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const DashboardScreen()),
      );
    } else {
      setState(() {
        _errorMessage = AppTranslations.get('invalid_login', lang);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(localeProvider);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          TextButton(
            onPressed: () {
              ref.read(localeProvider.notifier).changeLocale(lang == 'en' ? 'hi' : 'en');
            },
            child: Text(lang == 'en' ? 'हिंदी' : 'English', style: TextStyle(color: Color(0xFF1B2A4A), fontWeight: FontWeight.bold)),
          )
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                AppTranslations.get('app_title', lang),
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1B2A4A),
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 8),
              Text(
                AppTranslations.get('tagline', lang),
                style: TextStyle(fontSize: 16, color: Colors.grey[700]),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 48),
              TextField(
                controller: _phoneController,
                decoration: InputDecoration(
                  labelText: AppTranslations.get('phone_label', lang),
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.phone,
              ),
              SizedBox(height: 16),
              TextField(
                controller: _pinController,
                decoration: InputDecoration(
                  labelText: AppTranslations.get('pin_label', lang),
                  border: OutlineInputBorder(),
                ),
                obscureText: true,
                keyboardType: TextInputType.number,
              ),
              if (_errorMessage != null) ...[
                SizedBox(height: 16),
                Text(
                  _errorMessage!,
                  style: TextStyle(color: Colors.red),
                  textAlign: TextAlign.center,
                ),
              ],
              SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isLoading ? null : _login,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFFE87722),
                  padding: EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading 
                    ? CircularProgressIndicator(color: Colors.white) 
                    : Text(AppTranslations.get('login_btn', lang), style: TextStyle(fontSize: 18, color: Colors.white)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
