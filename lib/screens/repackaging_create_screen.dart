import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';

class RepackagingCreateScreen extends StatefulWidget {
  const RepackagingCreateScreen({super.key});

  @override
  State<RepackagingCreateScreen> createState() => _RepackagingCreateScreenState();
}

class _RepackagingCreateScreenState extends State<RepackagingCreateScreen> {
  bool isLoading = true;
  List<dynamic> warehouses = [];
  List<dynamic> inputProducts = [];
  List<dynamic> variants = [];

  int? selectedWarehouseId;
  DateTime selectedDate = DateTime.now();
  String? inputItem;
  List<Map<String, dynamic>> outputs = [
    {'variant_id': null, 'qtyCtrl': TextEditingController()}
  ];
  
  TextEditingController inputQtyCtrl = TextEditingController();
  TextEditingController expensesCtrl = TextEditingController();
  TextEditingController notesCtrl = TextEditingController();

  double availableWarehouseStock = 0.0;
  bool isCheckingStock = false;

  String _inputUnitDisplay = '';
  String _outputWeightDisplay = '';
  String _yieldSummary = '';
  Color _yieldColor = Colors.grey;
  IconData _yieldIcon = Icons.info_outline;

  @override
  void initState() {
    super.initState();
    fetchFormData();
  }

  Future<void> fetchFormData() async {
    try {
      final res = await ApiService.get('/admin/repackaging-form-data');
      if (res.statusCode == 200) {
        final d = jsonDecode(res.body);
        setState(() {
          warehouses = d['warehouses'] ?? [];
          inputProducts = d['input_products'] ?? [];
          variants = d['variants'] ?? [];

          if (warehouses.isNotEmpty && selectedWarehouseId == null) {
            selectedWarehouseId = warehouses[0]['id'];
          }
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to load form data');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> _checkWarehouseStock() async {
    if (selectedWarehouseId == null || inputItem == null) {
      setState(() {
        availableWarehouseStock = 0.0;
        isCheckingStock = false;
      });
      return;
    }

    setState(() => isCheckingStock = true);
    try {
      final res = await ApiService.get('/admin/repackaging/stock-check?warehouse_id=$selectedWarehouseId&item=$inputItem');
      if (res.statusCode == 200) {
        final d = jsonDecode(res.body);
        setState(() {
          availableWarehouseStock = (d['stock'] is num) ? (d['stock'] as num).toDouble() : (double.tryParse(d['stock'].toString()) ?? 0.0);
        });
      }
    } catch (_) {
    } finally {
      setState(() => isCheckingStock = false);
    }
  }

  void _calculateYield() {
    if (inputItem == null || inputQtyCtrl.text.isEmpty) {
      setState(() {
        _inputUnitDisplay = '';
        _outputWeightDisplay = '';
        _yieldSummary = '';
      });
      return;
    }

    final parts = inputItem!.split('_');
    final inputType = parts[0];
    final inputId = int.tryParse(parts[1]);

    Map<String, dynamic> inputProduct = {};
    double inputUnitQty = 1.0;

    if (inputType == 'product') {
      inputProduct = inputProducts.firstWhere((p) => p['id'] == inputId, orElse: () => <String, dynamic>{});
    } else {
      final variant = variants.firstWhere((v) => v['id'] == inputId, orElse: () => <String, dynamic>{});
      inputProduct = (variant['product'] as Map<String, dynamic>?) ?? <String, dynamic>{};
      inputUnitQty = double.tryParse(variant['unit_qty']?.toString() ?? '1') ?? 1.0;
    }

    final inputBaseUnit = inputProduct['unit']?['short_name']?.toString() ?? '';
    final inputQty = double.tryParse(inputQtyCtrl.text) ?? 0.0;
    final inputRawWeight = inputQty * inputUnitQty;
    
    double totalOutputWeight = 0;
    for (var output in outputs) {
      if (output['variant_id'] != null && output['qtyCtrl'].text.isNotEmpty) {
        final variant = variants.firstWhere((v) => v['id'] == output['variant_id'], orElse: () => {});
        final unitQty = double.tryParse(variant['unit_qty']?.toString() ?? '1') ?? 1.0;
        final qty = double.tryParse(output['qtyCtrl'].text) ?? 0.0;
        totalOutputWeight += (qty * unitQty);
      }
    }

    setState(() {
      _inputUnitDisplay = inputType == 'variant' ? 'Pkg' : inputBaseUnit;
      _outputWeightDisplay = '${totalOutputWeight.toStringAsFixed(2)} $inputBaseUnit';

      if (inputQty > 0 && totalOutputWeight > 0) {
        if (inputBaseUnit == 'kg' || inputBaseUnit == 'ltr') {
          final diff = totalOutputWeight - inputRawWeight;
          if (diff > 0) {
            _yieldSummary = 'Yield Gain of ${diff.toStringAsFixed(2)} $inputBaseUnit detected. Output weight is greater than input.';
            _yieldColor = Colors.amber.shade900;
            _yieldIcon = Icons.warning_amber_rounded;
          } else if (diff < 0) {
            _yieldSummary = 'Yield Loss of ${diff.abs().toStringAsFixed(2)} $inputBaseUnit detected. Output weight is less than input.';
            _yieldColor = Colors.red.shade700;
            _yieldIcon = Icons.trending_down_rounded;
          } else {
            _yieldSummary = 'Perfect Yield. Output weight matches input weight exactly.';
            _yieldColor = Colors.green.shade700;
            _yieldIcon = Icons.check_circle_rounded;
          }
        } else {
           _yieldSummary = 'Yield comparison not applicable for base unit "$inputBaseUnit".';
           _yieldColor = Colors.grey.shade700;
           _yieldIcon = Icons.info_outline;
        }
      } else {
        _yieldSummary = '';
      }
    });
  }

  Future<void> saveRepackaging() async {
    final validOutputs = outputs.where((o) => o['variant_id'] != null && o['qtyCtrl'].text.isNotEmpty).toList();

    if (selectedWarehouseId == null || inputItem == null || inputQtyCtrl.text.isEmpty || validOutputs.isEmpty) {
      Get.snackbar('Error', 'Please fill all required fields and at least one output', backgroundColor: Colors.red.shade50, colorText: Colors.red.shade900);
      return;
    }

    final inputQty = double.tryParse(inputQtyCtrl.text) ?? 0.0;
    if (inputQty > availableWarehouseStock) {
      Get.snackbar(
        'Insufficient Stock',
        'Input quantity exceeds available stock (${availableWarehouseStock % 1 == 0 ? availableWarehouseStock.toInt() : availableWarehouseStock.toStringAsFixed(2)} $_inputUnitDisplay) in the selected warehouse.',
        backgroundColor: Colors.red.shade50,
        colorText: Colors.red.shade900,
      );
      return;
    }

    final outputsPayload = validOutputs.map((o) => {
      'variant_id': o['variant_id'],
      'qty': o['qtyCtrl'].text,
    }).toList();

    final data = {
      'warehouse_id': selectedWarehouseId,
      'date': DateFormat('yyyy-MM-dd').format(selectedDate),
      'input_item': inputItem,
      'input_qty': inputQtyCtrl.text,
      'outputs': outputsPayload,
      'expenses': expensesCtrl.text.isEmpty ? '0' : expensesCtrl.text,
      'notes': notesCtrl.text,
    };

    Get.dialog(const Center(child: CircularProgressIndicator()), barrierDismissible: false);

    try {
      final res = await ApiService.post('/admin/repackaging', data);
      Get.back(); // close loading

      if (res.statusCode == 201) {
        Get.back(result: true);
        Get.snackbar('Success', 'Repackaging completed successfully', backgroundColor: Colors.green.shade50, colorText: Colors.green.shade900);
      } else {
        final err = jsonDecode(res.body);
        Get.snackbar('Error', err['error'] ?? 'Failed to repackage', backgroundColor: Colors.red.shade50, colorText: Colors.red.shade900);
      }
    } catch (e) {
      Get.back();
      Get.snackbar('Error', 'Connection failed', backgroundColor: Colors.red.shade50, colorText: Colors.red.shade900);
    }
  }

  InputDecoration _buildCompactInputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: AppColors.onSurfaceVariant, fontSize: 12, fontWeight: FontWeight.w500),
      prefixIcon: Icon(icon, color: AppColors.primary, size: 18),
      filled: true,
      fillColor: Colors.grey.shade50,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade200)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade200)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      isDense: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
      drawer: AppDrawer(),
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('New Repackaging Order', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
          flexibleSpace: Container(decoration: const BoxDecoration(gradient: AppColors.heroGradient)),
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          leading: Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.menu_rounded, color: Colors.white),
              onPressed: () => Get.back(),
            ),
          ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('New Repackaging Order', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
        flexibleSpace: Container(decoration: const BoxDecoration(gradient: AppColors.heroGradient)),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: Colors.white),
            onPressed: () => Get.back(),
          ),
        ),
      ),
      body: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Card (Warehouse & Date)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: selectedWarehouseId,
                      decoration: _buildCompactInputDecoration('Warehouse *', Icons.warehouse_rounded),
                      items: warehouses.map((w) => DropdownMenuItem<int>(
                        value: w['id'],
                        child: Text(w['name'], style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis),
                      )).toList(),
                      onChanged: (val) {
                        setState(() => selectedWarehouseId = val);
                        _checkWarehouseStock();
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) setState(() => selectedDate = picked);
                      },
                      child: InputDecorator(
                        decoration: _buildCompactInputDecoration('Date *', Icons.calendar_today_rounded),
                        child: Text(DateFormat('dd MMM yyyy').format(selectedDate), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 10),

            // STEP 1: Consume Stock Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.red.shade100),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(8)),
                        child: Icon(Icons.arrow_downward_rounded, color: Colors.red.shade700, size: 16),
                      ),
                      const SizedBox(width: 10),
                      Text('Step 1: Consume Raw Material', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.red.shade900)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: inputItem,
                    decoration: _buildCompactInputDecoration('Material to Consume *', Icons.inventory_2_outlined),
                    items: [
                      ...inputProducts.map((p) => DropdownMenuItem<String>(
                        value: 'product_${p['id']}',
                        child: Text('${p['name']} (${p['unit']?['short_name'] ?? ''})', style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis),
                      )),
                      ...variants.map((v) {
                        String pName = v['product']?['name'] ?? '';
                        String vName = v['name'] ?? '';
                        final name = (vName == pName || vName == 'Default') ? pName : '$pName - $vName';
                        return DropdownMenuItem<String>(
                          value: 'variant_${v['id']}',
                          child: Text('$name (Packaged)', style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis),
                        );
                      }),
                    ],
                    onChanged: (val) {
                      setState(() {
                        inputItem = val;
                        _calculateYield();
                      });
                      _checkWarehouseStock();
                    },
                    isExpanded: true,
                  ),
                  if (inputItem != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: isCheckingStock ? Colors.grey.shade100 : (availableWarehouseStock > 0 ? Colors.green.shade50 : Colors.red.shade50),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isCheckingStock ? Colors.grey.shade300 : (availableWarehouseStock > 0 ? Colors.green.shade200 : Colors.red.shade200),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isCheckingStock ? Icons.hourglass_top_rounded : (availableWarehouseStock > 0 ? Icons.check_circle_outline : Icons.warning_amber_rounded),
                            size: 14,
                            color: isCheckingStock ? Colors.grey.shade700 : (availableWarehouseStock > 0 ? Colors.green.shade700 : Colors.red.shade700),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isCheckingStock
                                ? 'Checking warehouse stock...'
                                : 'Available in warehouse: ${availableWarehouseStock % 1 == 0 ? availableWarehouseStock.toInt() : availableWarehouseStock.toStringAsFixed(2)} $_inputUnitDisplay',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: isCheckingStock ? Colors.grey.shade700 : (availableWarehouseStock > 0 ? Colors.green.shade800 : Colors.red.shade800),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: inputQtyCtrl,
                          decoration: _buildCompactInputDecoration('Qty to Consume *', Icons.scale_outlined),
                          style: const TextStyle(fontSize: 13),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          onChanged: (_) => _calculateYield(),
                        ),
                      ),
                      if (_inputUnitDisplay.isNotEmpty && inputQtyCtrl.text.isNotEmpty) ...[
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(8)),
                          child: Text('${inputQtyCtrl.text} $_inputUnitDisplay', style: TextStyle(color: Colors.red.shade700, fontWeight: FontWeight.bold, fontSize: 12)),
                        ),
                      ],
                    ],
                  ),
                  Builder(
                    builder: (context) {
                      final inputVal = double.tryParse(inputQtyCtrl.text) ?? 0.0;
                      if (inputVal > availableWarehouseStock && !isCheckingStock && inputItem != null) {
                        return Container(
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.red.shade200),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.error_outline, size: 16, color: Colors.red.shade800),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Exceeds available stock in this warehouse (${availableWarehouseStock % 1 == 0 ? availableWarehouseStock.toInt() : availableWarehouseStock.toStringAsFixed(2)} $_inputUnitDisplay)',
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.red.shade800),
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            // STEP 2: Produce Goods Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.green.shade100),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(8)),
                        child: Icon(Icons.arrow_upward_rounded, color: Colors.green.shade700, size: 16),
                      ),
                      const SizedBox(width: 10),
                      Text('Step 2: Produce Finished Goods', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.green.shade900)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...outputs.asMap().entries.map((entry) {
                    int idx = entry.key;
                    var output = entry.value;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: DropdownButtonFormField<int>(
                                    value: output['variant_id'],
                                    decoration: _buildCompactInputDecoration('Finished Product Variant *', Icons.check_circle_outline_rounded),
                                    items: variants.map((v) {
                                      String pName = v['product']?['name'] ?? '';
                                      String vName = v['name'] ?? '';
                                      final name = (vName == pName || vName == 'Default') ? pName : '$pName - $vName';
                                      return DropdownMenuItem<int>(
                                        value: v['id'],
                                        child: Text(name, style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis),
                                      );
                                    }).toList(),
                                    onChanged: (val) {
                                      setState(() {
                                        output['variant_id'] = val;
                                        _calculateYield();
                                      });
                                    },
                                    isExpanded: true,
                                  ),
                                ),
                                if (outputs.length > 1)
                                  IconButton(
                                    icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                                    onPressed: () {
                                      setState(() {
                                        outputs.removeAt(idx);
                                        _calculateYield();
                                      });
                                    },
                                  )
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: output['qtyCtrl'],
                                    decoration: _buildCompactInputDecoration('Qty Produced (Packs) *', Icons.inventory_rounded),
                                    style: const TextStyle(fontSize: 13),
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    onChanged: (_) => _calculateYield(),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  Center(
                    child: TextButton.icon(
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add Another Output'),
                      onPressed: () {
                        setState(() {
                          outputs.add({'variant_id': null, 'qtyCtrl': TextEditingController()});
                        });
                      },
                      style: TextButton.styleFrom(foregroundColor: Colors.green.shade700),
                    ),
                  ),
                  if (_outputWeightDisplay.isNotEmpty) ...[
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text('Total Output Weight: ', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(8)),
                          child: Text(_outputWeightDisplay, style: TextStyle(color: Colors.green.shade700, fontWeight: FontWeight.bold, fontSize: 13)),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            
            if (_yieldSummary.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _yieldColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _yieldColor.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Icon(_yieldIcon, color: _yieldColor, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _yieldSummary,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _yieldColor),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 10),

            // STEP 3: Extra Details Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.blue.shade100),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(8)),
                        child: Icon(Icons.receipt_long_rounded, color: Colors.blue.shade700, size: 16),
                      ),
                      const SizedBox(width: 10),
                      Text('Step 3: Extra Expenses & Remarks', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.blue.shade900)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: expensesCtrl,
                          decoration: _buildCompactInputDecoration('Extra Expenses (BDT )', Icons.payments_outlined),
                          style: const TextStyle(fontSize: 13),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: notesCtrl,
                          decoration: _buildCompactInputDecoration('Notes / Remarks', Icons.note_alt_outlined),
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Submit Button
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: saveRepackaging,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle_rounded, size: 20),
                    SizedBox(width: 8),
                    Text('Process Repackaging', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
