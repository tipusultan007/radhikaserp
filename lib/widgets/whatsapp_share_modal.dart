import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import 'dart:convert';

class WhatsappShareModal extends StatefulWidget {
  final Map<String, dynamic> customer;
  final String? startDate;
  final String? endDate;
  final String? initialStatementUrl;
  final double? openingBalance;
  final double? periodDebit;
  final double? periodCredit;
  final double? closingBalance;

  const WhatsappShareModal({
    super.key,
    required this.customer,
    this.startDate,
    this.endDate,
    this.initialStatementUrl,
    this.openingBalance,
    this.periodDebit,
    this.periodCredit,
    this.closingBalance,
  });

  static Future<void> show(
    BuildContext context, {
    required Map<String, dynamic> customer,
    String? startDate,
    String? endDate,
    String? statementUrl,
    double? openingBalance,
    double? periodDebit,
    double? periodCredit,
    double? closingBalance,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: WhatsappShareModal(
          customer: customer,
          startDate: startDate,
          endDate: endDate,
          initialStatementUrl: statementUrl,
          openingBalance: openingBalance,
          periodDebit: periodDebit,
          periodCredit: periodCredit,
          closingBalance: closingBalance,
        ),
      ),
    );
  }

  @override
  State<WhatsappShareModal> createState() => _WhatsappShareModalState();
}

class _WhatsappShareModalState extends State<WhatsappShareModal> {
  String selectedTemplate = 'statement';
  final TextEditingController _messageController = TextEditingController();
  bool isLoadingToken = false;
  String? statementUrl;
  double? openBal;
  double? pDebit;
  double? pCredit;
  double? closeBal;

  final NumberFormat _currencyFormat = NumberFormat('#,##0.00', 'en_US');

  @override
  void initState() {
    super.initState();
    statementUrl = widget.initialStatementUrl ?? widget.customer['statement_url'];
    openBal = widget.openingBalance ?? double.tryParse(widget.customer['opening_balance']?.toString() ?? '0');
    pDebit = widget.periodDebit;
    pCredit = widget.periodCredit;
    closeBal = widget.closingBalance ?? double.tryParse(widget.customer['total_due']?.toString() ?? '0');

    _updateMessageText();

    if (statementUrl == null || statementUrl!.isEmpty) {
      _fetchStatementData();
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _fetchStatementData() async {
    setState(() => isLoadingToken = true);
    try {
      final customerId = widget.customer['id'];
      String url = '/admin/customers/$customerId/statement';
      List<String> params = [];
      if (widget.startDate != null && widget.startDate!.isNotEmpty) {
        params.add('start_date=${widget.startDate}');
      }
      if (widget.endDate != null && widget.endDate!.isNotEmpty) {
        params.add('end_date=${widget.endDate}');
      }
      if (params.isNotEmpty) {
        url += '?${params.join('&')}';
      }

      final res = await ApiService.get(url);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (mounted) {
          setState(() {
            statementUrl = data['statement_url'] ?? data['short_url'];
            openBal = double.tryParse(data['opening_balance']?.toString() ?? '0');
            pDebit = double.tryParse(data['period_debit']?.toString() ?? '0');
            pCredit = double.tryParse(data['period_credit']?.toString() ?? '0');
            closeBal = double.tryParse(data['closing_balance']?.toString() ?? '0');
          });
          _updateMessageText();
        }
      }
    } catch (_) {
      // Fallback gracefully to default customer data
    } finally {
      if (mounted) {
        setState(() => isLoadingToken = false);
      }
    }
  }

  String _cleanPhone(String? rawPhone) {
    if (rawPhone == null) return '';
    String digits = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('880')) return digits;
    if (digits.startsWith('0')) return '88$digits';
    if (digits.length == 10) return '880$digits';
    return digits;
  }

  String _formatCustomerType(String? type) {
    if (type == null || type.isEmpty) return 'Customer';
    if (type == 'dealer') return 'Authorized Dealer';
    if (type == 'special_dealer') return 'Special Dealer';
    return type.replaceAll('_', ' ').capitalizeFirst ?? type;
  }

  String _generateMessage(String template) {
    final customer = widget.customer;
    const company = 'Radhikas Trade International';
    final name = customer['name'] ?? 'Valued Customer';
    final companyName = (customer['company'] ?? '').toString().trim();
    final companyLine = companyName.isNotEmpty ? '🏬 *Company:* $companyName\n' : '';
    final typeLabel = _formatCustomerType(customer['customer_type']);
    final phone = customer['phone'] ?? '—';
    final district = (customer['district'] ?? '').toString().trim();
    final districtLine = district.isNotEmpty ? '📍 *District:* $district\n' : '';
    final address = (customer['address'] ?? '').toString().trim();
    final addressLine = address.isNotEmpty ? '🏠 *Address:* $address\n' : '';

    final totalDue = closeBal ?? double.tryParse(customer['total_due']?.toString() ?? '0') ?? 0.0;
    final creditLimit = double.tryParse(customer['credit_limit']?.toString() ?? '0') ?? 0.0;
    final walletBal = double.tryParse(customer['wallet_balance']?.toString() ?? '0') ?? 0.0;

    if (template == 'statement') {
      String periodStr = 'All Time History';
      if (widget.startDate != null && widget.endDate != null && widget.startDate!.isNotEmpty && widget.endDate!.isNotEmpty) {
        periodStr = '${widget.startDate} to ${widget.endDate}';
      } else if (widget.startDate != null && widget.startDate!.isNotEmpty) {
        periodStr = 'From ${widget.startDate}';
      } else if (widget.endDate != null && widget.endDate!.isNotEmpty) {
        periodStr = 'Up to ${widget.endDate}';
      }

      final oBal = openBal ?? 0.0;
      final debit = pDebit ?? 0.0;
      final credit = pCredit ?? 0.0;

      String msg = '🏢 *$company*\n'
          '📄 *Customer Account Statement*\n'
          '━━━━━━━━━━━━━━━━━━━━\n'
          '👤 *Customer:* $name\n'
          '$companyLine'
          '🏷️ *Type:* $typeLabel\n'
          '📞 *Phone:* $phone\n'
          '📅 *Period:* $periodStr\n'
          '━━━━━━━━━━━━━━━━━━━━\n'
          '💵 *Opening Balance:* BDT ${_currencyFormat.format(oBal)}\n'
          '📈 *Period Purchases (+):* BDT ${_currencyFormat.format(debit)}\n'
          '📉 *Period Payments (-):* BDT ${_currencyFormat.format(credit)}\n'
          '💰 *Closing Due Balance:* BDT ${_currencyFormat.format(totalDue)}\n'
          '━━━━━━━━━━━━━━━━━━━━\n';

      if (statementUrl != null && statementUrl!.isNotEmpty) {
        msg += '📥 *Download Statement PDF:*\n$statementUrl\n\n';
      }

      msg += 'Kindly review your statement. Please contact our accounts team for any query.\nThank you for your valued business!';
      return msg;
    }

    if (template == 'profile') {
      String msg = '🏢 *$company*\n'
          '👤 *Customer Account Information*\n'
          '━━━━━━━━━━━━━━━━━━━━\n'
          '📛 *Name:* $name\n'
          '$companyLine'
          '🏷️ *Type:* $typeLabel\n'
          '📞 *Phone:* $phone\n'
          '$districtLine'
          '$addressLine'
          '━━━━━━━━━━━━━━━━━━━━\n'
          '💰 *Total Outstanding Due:* BDT ${_currencyFormat.format(totalDue)}\n';

      if (creditLimit > 0) {
        msg += '💳 *Credit Limit:* BDT ${_currencyFormat.format(creditLimit)}\n';
      }
      if (walletBal > 0) {
        msg += '👛 *Wallet Balance:* BDT ${_currencyFormat.format(walletBal)}\n';
      }
      msg += '━━━━━━━━━━━━━━━━━━━━\n';

      if (statementUrl != null && statementUrl!.isNotEmpty) {
        msg += '📄 *View Account Statement PDF:*\n$statementUrl\n\n';
      }
      return msg;
    }

    if (template == 'due') {
      String msg = '🏢 *$company*\n\n'
          'Dear *$name*,\n'
          'Greetings from $company.\n'
          'Here is your current account balance update:\n\n'
          '💰 *Total Outstanding Due:* BDT ${_currencyFormat.format(totalDue)}\n';

      if (creditLimit > 0) {
        msg += '💳 *Credit Limit:* BDT ${_currencyFormat.format(creditLimit)}\n';
      }
      if (walletBal > 0) {
        msg += '👛 *Wallet Balance:* BDT ${_currencyFormat.format(walletBal)}\n';
      }

      msg += '\n📌 *Payment Instructions:*\n'
          'Please remit due payments via Crossed Cheque or Bank Transfer payable to *Radhikas Trade International*.\n\n';

      if (statementUrl != null && statementUrl!.isNotEmpty) {
        msg += '📄 *Statement PDF:* $statementUrl\n\n';
      }

      msg += 'For accounts assistance, call: 018 9770 1188.\nThank you!';
      return msg;
    }

    if (template == 'delivery') {
      return '🏢 *$company*\n'
          '📦 *Customer Contact & Delivery Info*\n'
          '━━━━━━━━━━━━━━━━━━━━\n'
          '📛 *Customer:* $name\n'
          '$companyLine'
          '🏷️ *Type:* $typeLabel\n'
          '📞 *Phone:* $phone\n'
          '$districtLine'
          '$addressLine'
          '━━━━━━━━━━━━━━━━━━━━';
    }

    return '';
  }

  void _updateMessageText() {
    _messageController.text = _generateMessage(selectedTemplate);
  }

  Future<void> _sendDirectToCustomer() async {
    final phone = _cleanPhone(widget.customer['phone']);
    if (phone.isEmpty) {
      Get.snackbar('Error', 'Customer phone number is missing or invalid.');
      return;
    }

    final message = _messageController.text.trim();
    final encodedMsg = Uri.encodeComponent(message);

    // Try native whatsapp scheme first, then wa.me web URL
    final nativeUri = Uri.parse('whatsapp://send?phone=$phone&text=$encodedMsg');
    final webUri = Uri.parse('https://wa.me/$phone?text=$encodedMsg');

    try {
      if (await canLaunchUrl(nativeUri)) {
        await launchUrl(nativeUri, mode: LaunchMode.externalApplication);
      } else if (await canLaunchUrl(webUri)) {
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
      } else {
        // ignore: deprecated_member_use
        await Share.share(message);
      }
    } catch (_) {
      // ignore: deprecated_member_use
      await Share.share(message);
    }
  }

  Future<void> _shareGeneral() async {
    final message = _messageController.text.trim();
    if (message.isNotEmpty) {
      // ignore: deprecated_member_use
      await Share.share(message, subject: 'Account Statement - ${widget.customer['name']}');
    }
  }

  Future<void> _copyText() async {
    final message = _messageController.text.trim();
    if (message.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: message));
      Get.snackbar(
        'Copied',
        'Message copied to clipboard',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.grey.shade900,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
    }
  }

  Future<void> _openPdf() async {
    if (statementUrl != null && statementUrl!.isNotEmpty) {
      final uri = Uri.parse(statementUrl!);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } else {
      Get.snackbar('Notice', 'Generating statement PDF link...');
      await _fetchStatementData();
      if (statementUrl != null && statementUrl!.isNotEmpty) {
        final uri = Uri.parse(statementUrl!);
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final customer = widget.customer;
    final name = customer['name'] ?? 'Customer';
    final phone = customer['phone'] ?? 'No Phone';
    final customerType = _formatCustomerType(customer['customer_type']);

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: const BoxDecoration(
                  color: Color(0xFF25D366),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.chat_bubble_rounded, color: Colors.white, size: 22),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Share via WhatsApp',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Customer preview card
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: Color(0xFF0F172A),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$phone • $customerType',
                                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          if (statementUrl != null && statementUrl!.isNotEmpty)
                            OutlinedButton.icon(
                              onPressed: _openPdf,
                              icon: const Icon(Icons.picture_as_pdf_rounded, size: 14, color: Colors.red),
                              label: const Text('View PDF', style: TextStyle(fontSize: 11, color: Colors.red)),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Colors.red),
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                visualDensity: VisualDensity.compact,
                              ),
                            )
                          else if (isLoadingToken)
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Template Chips
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'MESSAGE TEMPLATES',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade600,
                            letterSpacing: 0.5,
                          ),
                        ),
                        Text(
                          'Tap to switch',
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildTemplateChip('statement', 'Statement (PDF)', Icons.description_outlined),
                          const SizedBox(width: 8),
                          _buildTemplateChip('profile', 'Full Profile', Icons.person_outline),
                          const SizedBox(width: 8),
                          _buildTemplateChip('due', 'Due Reminder', Icons.attach_money_rounded),
                          const SizedBox(width: 8),
                          _buildTemplateChip('delivery', 'Address Only', Icons.local_shipping_outlined),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Editable message textarea
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'MESSAGE PREVIEW (EDITABLE)',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade600,
                            letterSpacing: 0.5,
                          ),
                        ),
                        TextButton(
                          onPressed: _updateMessageText,
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(50, 24),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text('Reset', style: TextStyle(fontSize: 11)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    Container(
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: TextField(
                        controller: _messageController,
                        maxLines: 7,
                        style: const TextStyle(fontSize: 12, height: 1.4),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.all(12),
                          hintText: 'Type your message...',
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Action buttons
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: _copyText,
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          label: const Text('Copy'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _sendDirectToCustomer,
                            icon: const Icon(Icons.send_rounded, size: 16, color: Color(0xFF16A34A)),
                            label: const Text('Direct to Customer', style: TextStyle(fontSize: 12, color: Color(0xFF16A34A))),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Color(0xFF16A34A)),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _shareGeneral,
                            icon: const Icon(Icons.share_rounded, size: 16, color: Colors.white),
                            label: const Text('Share App', style: TextStyle(fontSize: 12, color: Colors.white)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF25D366),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              elevation: 0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTemplateChip(String id, String label, IconData icon) {
    final isSelected = selectedTemplate == id;
    return ChoiceChip(
      avatar: Icon(
        icon,
        size: 14,
        color: isSelected ? Colors.white : Colors.grey.shade700,
      ),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? Colors.white : Colors.black87,
        ),
      ),
      selected: isSelected,
      selectedColor: const Color(0xFF0F766E),
      backgroundColor: Colors.grey.shade100,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: isSelected ? const Color(0xFF0F766E) : Colors.grey.shade300,
        ),
      ),
      onSelected: (val) {
        if (val) {
          setState(() {
            selectedTemplate = id;
          });
          _updateMessageText();
        }
      },
    );
  }
}
