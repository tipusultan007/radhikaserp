import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:convert';
import '../services/api_service.dart';
import '../controllers/auth_controller.dart';
import 'monthly_target_screen.dart';

class ProfileScreen extends StatefulWidget {
  final bool hideAppBar;
  const ProfileScreen({super.key, this.hideAppBar = false});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthController authController = Get.find<AuthController>();
  bool isLoading = true;
  Map<String, dynamic> userProfile = {};

  @override
  void initState() {
    super.initState();
    fetchProfile();
  }

  Future<void> fetchProfile() async {
    try {
      final response = await ApiService.get('/user');
      if (response.statusCode == 200) {
        if (mounted) {
          setState(() {
            userProfile = jsonDecode(response.body);
          });
        }
      } else {
        Get.snackbar('Error', 'Failed to load profile');
      }
    } catch (e) {
      Get.snackbar('Error', 'Connection failed');
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.hideAppBar
          ? null
          : AppBar(
              title: Text('My Profile'.tr),
              elevation: 0,
              backgroundColor: const Color(0xFF4D17E2),
              foregroundColor: Colors.white,
            ),
      body: isLoading
        ? const Center(child: CircularProgressIndicator())
        : userProfile.isEmpty
          ? Center(child: Text('Profile not found.'.tr))
          : SingleChildScrollView(
              child: Column(
                children: [
                  _buildHeader(),
                  const SizedBox(height: 16),
                  _buildInfoList(),
                  const SizedBox(height: 32),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: ElevatedButton.icon(
                      onPressed: () => _showChangePasswordDialog(context),
                      icon: const Icon(Icons.lock_reset),
                      label: Text('Change Password'.tr),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueGrey,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: ElevatedButton.icon(
                      onPressed: () => authController.logout(),
                      icon: const Icon(Icons.logout),
                      label: Text('Logout'.tr),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade600,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(bottom: 32, top: 16),
      decoration: const BoxDecoration(
        color: Color(0xFF0D47A1),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 50,
            backgroundColor: Colors.white,
            child: Text(
              (userProfile['name'] ?? 'U')[0].toUpperCase(),
              style: const TextStyle(fontSize: 40, color: Color(0xFF0D47A1), fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            userProfile['name'] ?? 'Unknown'.tr,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 8),
          Text(
            userProfile['email'] ?? 'No email'.tr,
            style: TextStyle(fontSize: 16, color: Colors.blue.shade100),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoList() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Column(
          children: [
            _buildListTile(Icons.phone, 'Phone'.tr, userProfile['phone'] ?? 'N/A'.tr),
            const Divider(height: 1),
            _buildListTile(Icons.location_on, 'Address'.tr, userProfile['address'] ?? 'N/A'.tr),
            const Divider(height: 1),
            _buildListTile(Icons.account_balance_wallet, 'Wallet Balance'.tr, '৳${userProfile['wallet_balance'] ?? '0.00'}', iconColor: Colors.green),
            const Divider(height: 1),
            _buildListTile(Icons.credit_card, 'Credit Limit'.tr, '৳${userProfile['credit_limit'] ?? '0.00'}', iconColor: Colors.orange),
            const Divider(height: 1),
            _buildListTile(Icons.money_off, 'Total Due'.tr, '৳${userProfile['total_due'] ?? '0.00'}', iconColor: Colors.red),
            const Divider(height: 1),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF7B1FA2).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.track_changes_rounded, color: Color(0xFF7B1FA2)),
              ),
              title: Text('Monthly Target'.tr, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.black87)),
              subtitle: Text('View your active targets & bonus progress'.tr, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
              trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
              onTap: () => Get.to(() => const MonthlyTargetScreen()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListTile(IconData icon, String title, String subtitle, {Color? iconColor}) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: (iconColor ?? const Color(0xFF0D47A1)).withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: iconColor ?? const Color(0xFF0D47A1)),
      ),
      title: Text(title, style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87)),
    );
  }

  void _showChangePasswordDialog(BuildContext context) {
    final oldPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    bool isSubmitting = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(builder: (context, setState) {
          return AlertDialog(
            title: Text('Change Password'.tr),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: oldPasswordController,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: 'Old Password'.tr,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: newPasswordController,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: 'New Password'.tr,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSubmitting ? null : () => Navigator.pop(context),
                child: Text('Cancel'.tr),
              ),
              ElevatedButton(
                onPressed: isSubmitting
                    ? null
                    : () async {
                        final oldPassword = oldPasswordController.text.trim();
                        final newPassword = newPasswordController.text.trim();

                        if (oldPassword.isEmpty || newPassword.isEmpty) {
                          Get.snackbar('Error', 'Please fill all fields'.tr);
                          return;
                        }
                        if (newPassword.length < 6) {
                          Get.snackbar('Error', 'New password must be at least 6 characters'.tr);
                          return;
                        }

                        setState(() => isSubmitting = true);

                        try {
                          final response = await ApiService.post('/customer/change-password', {
                            'old_password': oldPassword,
                            'new_password': newPassword,
                          });

                          setState(() => isSubmitting = false);

                          if (response.statusCode == 200) {
                            Navigator.pop(context);
                            Get.snackbar('Success', 'Password changed successfully'.tr,
                                backgroundColor: Colors.green, colorText: Colors.white);
                          } else {
                            final data = jsonDecode(response.body);
                            Get.snackbar('Error', data['error'] ?? 'Failed to change password'.tr);
                          }
                        } catch (e) {
                          setState(() => isSubmitting = false);
                          Get.snackbar('Error', 'Connection failed'.tr);
                        }
                      },
                child: isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Text('Update'.tr),
              ),
            ],
          );
        });
      },
    );
  }
}
