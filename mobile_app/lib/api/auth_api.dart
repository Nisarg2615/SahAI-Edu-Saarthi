import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthApiService {
  final Dio _dio = Dio();
  final FlutterSecureStorage _secureStorage = FlutterSecureStorage();
  
  // Use 10.0.2.2 for Android Emulator, localhost for Windows/Web
  // You might want to update this based on environment
  final String _baseUrl = 'http://127.0.0.1:8000/v1/auth';

  Future<bool> login(String phone, String pin) async {
    try {
      final response = await _dio.post(
        '$_baseUrl/login',
        data: {
          'phone': phone,
          'pin': pin,
        },
      );

      if (response.statusCode == 200) {
        final data = response.data;
        final String accessToken = data['access_token'];
        final String teacherId = data['teacher_id'];

        // Save token securely
        await _secureStorage.write(key: 'jwt_token', value: accessToken);
        
        // Save user info locally
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('teacher_id', teacherId);
        await prefs.setString('phone', phone);
        
        return true;
      }
      return false;
    } catch (e) {
      print('Login error: $e');
      return false;
    }
  }

  Future<void> logout() async {
    await _secureStorage.delete(key: 'jwt_token');
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('teacher_id');
  }

  Future<bool> isLoggedIn() async {
    final token = await _secureStorage.read(key: 'jwt_token');
    return token != null;
  }
}
