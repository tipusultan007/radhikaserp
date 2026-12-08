import 'dart:convert';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../screens/dashboard_screen.dart';
import '../screens/login_screen.dart';

class AuthController extends GetxController {
  var isLoading = false.obs;
  var token = ''.obs;
  var adminData = {}.obs;

  @override
  void onInit() {
    super.onInit();
    // Splash screen handles initial auth check and routing now
  }

  Future<void> checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final savedToken = prefs.getString('token');
    if (savedToken != null && savedToken.isNotEmpty) {
      token.value = savedToken;
      try {
        final response = await ApiService.get('/admin/notifications');
        if (response.statusCode == 401) {
          token.value = '';
          await prefs.remove('token');
          await prefs.remove('userData');
        }
      } catch (e) {
        // Ignore network errors to allow offline usage
      }
    }
  }

  Future<void> login(String email, String password) async {
    isLoading.value = true;
    try {
      final response = await ApiService.post('/admin/login', {
        'email': email,
        'password': password,
      });

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        token.value = data['token'];
        adminData.value = data['user'];

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', token.value);

        Get.offAll(() => DashboardScreen());
        Get.snackbar('Success', 'Logged in as Admin');
      } else {
        Get.snackbar('Error', 'Invalid credentials');
      }
    } catch (e) {
      Get.snackbar('Error', 'Could not connect to server');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> logout() async {
    try {
      await ApiService.post('/admin/logout', {});
    } catch (e) {
      // Ignore network errors on logout, just clear local token
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    token.value = '';
    Get.offAll(() => LoginScreen());
  }
}
