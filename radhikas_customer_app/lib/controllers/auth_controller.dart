import 'dart:convert';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../screens/dashboard_screen.dart';
import '../screens/login_screen.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class AuthController extends GetxController {
  var isLoading = false.obs;
  var token = ''.obs;
  var customerData = {}.obs;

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
        final response = await ApiService.get('/customer/dues');
        if (response.statusCode == 401) {
          token.value = '';
          await prefs.remove('token');
          await prefs.remove('customerData');
        }
      } catch (e) {
        // Ignore network errors to allow offline usage
      }
    }
  }

  Future<void> login(String phone, String password) async {
    isLoading.value = true;
    try {
      final response = await ApiService.post('/customer/login', {
        'phone': phone,
        'password': password,
      });

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        token.value = data['token'];
        customerData.value = data['customer'];

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', token.value);
        await prefs.setString('customerData', jsonEncode(customerData.value));
        
        // Run FCM subscriptions in background without awaiting to prevent login hang
        FirebaseMessaging.instance.subscribeToTopic('customer_${customerData.value['id']}').catchError((e) {
          print('Failed to subscribe to customer FCM topic: $e');
        });
        FirebaseMessaging.instance.subscribeToTopic('promotions').catchError((e) {
          print('Failed to subscribe to promotions FCM topic: $e');
        });

        Get.offAll(() => DashboardScreen());
        Get.snackbar('Success', 'Logged in successfully');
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
    if (isLoading.value) return; // Prevent multiple clicks
    isLoading.value = true;
    try {
      await ApiService.post('/customer/logout', {});
    } catch (e) {
      print('Logout API failed, proceeding with local logout: $e');
    } finally {
      final prefs = await SharedPreferences.getInstance();
      final customerDataStr = prefs.getString('customerData');
      if (customerDataStr != null) {
        try {
          final customer = jsonDecode(customerDataStr);
          FirebaseMessaging.instance.unsubscribeFromTopic('customer_${customer['id']}').catchError((e) {
            print('Failed to unsubscribe from FCM topic: $e');
          });
        } catch (e) {
          print('Error processing FCM unsubscribe: $e');
        }
      }
      
      await prefs.remove('token');
      await prefs.remove('customerData');
      token.value = '';
      isLoading.value = false;
      Get.offAll(() => LoginScreen());
    }
  }
}
