import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/api_service.dart';

class MonthlyTargetScreen extends StatefulWidget {
  final bool hideAppBar;
  const MonthlyTargetScreen({super.key, this.hideAppBar = false});

  @override
  State<MonthlyTargetScreen> createState() => _MonthlyTargetScreenState();
}

class _MonthlyTargetScreenState extends State<MonthlyTargetScreen>
    with SingleTickerProviderStateMixin {
  bool isLoading = true;
  String? errorMessage;
  double walletBalance = 0.0;
  List<dynamic> activeTargets = [];
  List<dynamic> pastTargets = [];

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    fetchTargets();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> fetchTargets() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await ApiService.get('/customer/monthly-target');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted) {
          setState(() {
            walletBalance = double.tryParse(data['wallet_balance']?.toString() ?? '0') ?? 0.0;
            activeTargets = data['active_targets'] ?? [];
            pastTargets = data['past_targets'] ?? [];
          });
        }
      } else {
        if (mounted) {
          setState(() {
            errorMessage = 'Failed to load target details'.tr;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          errorMessage = 'Connection error. Please try again.'.tr;
        });
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      appBar: widget.hideAppBar
          ? null
          : AppBar(
              title: Text(
                'Monthly Target'.tr,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              backgroundColor: const Color(0xFF0A5C36),
              foregroundColor: Colors.white,
              elevation: 0,
              centerTitle: true,
              bottom: TabBar(
                controller: _tabController,
                indicatorColor: Colors.white,
                indicatorWeight: 3,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white70,
                labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                tabs: [
                  Tab(text: 'Active Targets'.tr),
                  Tab(text: 'Past Targets'.tr),
                ],
              ),
            ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? _buildErrorView()
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildTargetsList(activeTargets, isActive: true),
                    _buildTargetsList(pastTargets, isActive: false),
                  ],
                ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline_rounded, size: 56, color: Colors.red.shade400),
            const SizedBox(height: 12),
            Text(
              errorMessage ?? 'Something went wrong',
              style: const TextStyle(fontSize: 16, color: Colors.black87),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: fetchTargets,
              icon: const Icon(Icons.refresh),
              label: Text('Retry'.tr),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0A5C36),
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTargetsList(List<dynamic> targets, {required bool isActive}) {
    if (targets.isEmpty) {
      return RefreshIndicator(
        onRefresh: fetchTargets,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(height: MediaQuery.of(context).size.height * 0.2),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0A5C36).withOpacity(0.08),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.track_changes_outlined,
                      size: 64,
                      color: const Color(0xFF0A5C36).withOpacity(0.7),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isActive ? 'No Active Targets'.tr : 'No past target history found.'.tr,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40.0),
                    child: Text(
                      isActive
                          ? 'No monthly purchase targets assigned to you at the moment.'.tr
                          : 'Previous targets and completed campaigns will appear here.'.tr,
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: fetchTargets,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        itemCount: targets.length,
        itemBuilder: (context, index) {
          final scheme = targets[index];
          return _buildSchemeCard(scheme, isActive: isActive);
        },
      ),
    );
  }

  Widget _buildSchemeCard(dynamic scheme, {required bool isActive}) {
    final name = scheme['name'] ?? 'Target Scheme'.tr;
    final targetMonth = scheme['target_month'] ?? '';
    final startDate = scheme['start_date'];
    final endDate = scheme['end_date'];
    final isOngoing = scheme['is_ongoing'] ?? false;
    final totalTarget = (scheme['total_target_qty'] as num?)?.toDouble() ?? 0.0;
    final totalAchieved = (scheme['total_achieved_qty'] as num?)?.toDouble() ?? 0.0;
    final progressPercent = (scheme['progress_percent'] as num?)?.toDouble() ?? 0.0;
    final isTargetMet = scheme['is_target_met'] == true;
    final totalBonus = (scheme['total_bonus_amount'] as num?)?.toDouble() ?? 0.0;
    final bonusStatus = scheme['bonus_status'] ?? 'in_progress';
    final items = (scheme['items'] as List<dynamic>?) ?? [];

    String periodString = '';
    if (startDate != null && endDate != null) {
      periodString = '$startDate - $endDate';
    } else if (startDate != null && isOngoing) {
      periodString = '$startDate - ${'Ongoing'.tr}';
    } else if (targetMonth.isNotEmpty) {
      periodString = targetMonth;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Scheme Header Gradient Banner ──────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isTargetMet
                    ? [const Color(0xFF047857), const Color(0xFF10B981)]
                    : [const Color(0xFF1E3A8A), const Color(0xFF3B82F6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (targetMonth.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                targetMonth,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (periodString.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.date_range_outlined,
                                size: 13, color: Colors.white.withOpacity(0.85)),
                            const SizedBox(width: 4),
                            Text(
                              periodString,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.85),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isTargetMet
                        ? const Color(0xFFFFD700)
                        : Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isTargetMet ? Icons.emoji_events_rounded : Icons.sync_rounded,
                        size: 14,
                        color: isTargetMet ? const Color(0xFF78350F) : Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isTargetMet ? 'Target Met'.tr : 'In Progress'.tr,
                        style: TextStyle(
                          color: isTargetMet ? const Color(0xFF78350F) : Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Congratulations Banner if Target Met ───────────────────────────
          if (isTargetMet)
            Container(
              margin: const EdgeInsets.fromLTRB(14, 12, 14, 0),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFF59E0B)),
              ),
              child: Row(
                children: [
                  const Text('🎉', style: TextStyle(fontSize: 26)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Congratulations! You have met your monthly target.'.tr,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF92400E),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${'Bonus:'.tr} ৳${totalBonus.toStringAsFixed(2)} • ${_getBonusStatusText(bonusStatus)}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFB45309),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // ── Scheme Summary Stats ───────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(14.0),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Target Progress'.tr,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      Text(
                        '${progressPercent.toStringAsFixed(1)}%',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: isTargetMet ? const Color(0xFF047857) : const Color(0xFF1E3A8A),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: (progressPercent / 100).clamp(0.0, 1.0),
                      minHeight: 10,
                      backgroundColor: Colors.grey.shade200,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isTargetMet ? const Color(0xFF10B981) : const Color(0xFF3B82F6),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildSummaryMiniBox(
                          title: 'Achieved / Target'.tr,
                          value: '${totalAchieved.toStringAsFixed(0)} / ${totalTarget.toStringAsFixed(0)}',
                          icon: Icons.shopping_bag_outlined,
                          color: const Color(0xFF1E3A8A),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildSummaryMiniBox(
                          title: isTargetMet ? 'Earned Bonus'.tr : 'Potential Bonus'.tr,
                          value: '৳${totalBonus.toStringAsFixed(2)}',
                          icon: Icons.card_giftcard_rounded,
                          color: const Color(0xFF7B1FA2),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ── Per-Product Items Breakdown ────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14.0),
            child: Row(
              children: [
                const Icon(Icons.inventory_2_outlined, size: 16, color: Colors.black87),
                const SizedBox(width: 6),
                Text(
                  'Products Breakdown'.tr,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          ListView.separated(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            itemCount: items.length,
            separatorBuilder: (context, i) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final item = items[i];
              return _buildItemRow(item);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryMiniBox({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemRow(dynamic item) {
    final productName = item['product_name'] ?? 'Product'.tr;
    final variantName = item['variant_name'] ?? 'All Variants';
    final targetQty = (item['target_qty'] as num?)?.toDouble() ?? 0.0;
    final achievedQty = (item['achieved_qty'] as num?)?.toDouble() ?? 0.0;
    final itemProgress = (item['progress_percent'] as num?)?.toDouble() ?? 0.0;
    final isItemMet = item['is_target_met'] == true;
    final bonusPerUnit = (item['bonus_per_unit'] as num?)?.toDouble() ?? 0.0;
    final bonusAmount = (item['bonus_amount'] as num?)?.toDouble() ?? 0.0;
    final unit = item['unit'] ?? 'pcs';
    final productImage = item['product_image'];

    final remainingQty = (targetQty - achievedQty).clamp(0.0, double.infinity);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isItemMet ? const Color(0xFF10B981).withOpacity(0.5) : Colors.grey.shade200,
          width: isItemMet ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product Thumbnail
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: productImage != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(
                          imageUrl: productImage,
                          fit: BoxFit.cover,
                          errorWidget: (context, url, error) =>
                              Icon(Icons.inventory_2_outlined, color: Colors.grey.shade500),
                        ),
                      )
                    : Icon(Icons.inventory_2_outlined, color: Colors.grey.shade500),
              ),
              const SizedBox(width: 10),
              // Name and variant
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      productName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (variantName != 'All Variants')
                      Text(
                        variantName,
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                      ),
                    const SizedBox(height: 2),
                    Text(
                      '${'Bonus / Unit:'.tr} ৳${bonusPerUnit.toStringAsFixed(2)} / $unit',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF7B1FA2),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              // Status Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isItemMet
                      ? const Color(0xFF10B981).withOpacity(0.12)
                      : Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isItemMet ? const Color(0xFF10B981) : Colors.orange.shade300,
                  ),
                ),
                child: Text(
                  isItemMet ? 'Achieved ✓'.tr : '${remainingQty.toStringAsFixed(0)} ${'left'.tr}',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isItemMet ? const Color(0xFF047857) : Colors.orange.shade800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (itemProgress / 100).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(
                isItemMet ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
              ),
            ),
          ),
          const SizedBox(height: 6),
          // Bottom row stats
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${'Achieved:'.tr} ${achievedQty.toStringAsFixed(0)} / ${targetQty.toStringAsFixed(0)} $unit (${itemProgress.toStringAsFixed(0)}%)',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
              ),
              Text(
                '${'Bonus:'.tr} ৳${bonusAmount.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isItemMet ? const Color(0xFF047857) : Colors.grey.shade700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _getBonusStatusText(String status) {
    switch (status) {
      case 'disbursed':
        return 'Disbursed to Wallet'.tr;
      case 'qualified':
        return 'Pending Disbursement'.tr;
      case 'in_progress':
      default:
        return 'In Progress'.tr;
    }
  }
}
