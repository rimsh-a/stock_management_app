
import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../services/stock_service.dart';

class StockOutScreen extends StatefulWidget {
  const StockOutScreen({super.key});

  @override
  State<StockOutScreen> createState() => _StockOutScreenState();
}

class _StockOutScreenState extends State<StockOutScreen> {
  final _formKey = GlobalKey<FormState>();
  final StockServices stockServices = StockServices();

  final TextEditingController quantityController = TextEditingController();
  final TextEditingController issuedToController = TextEditingController();
  final TextEditingController notesController = TextEditingController();

  List<Map<String, dynamic>> products = [];
  List<Map<String, dynamic>> stockOutEntries = [];

  final List<String> reasons = [
    'Issued to Staff',
    'Damaged',
    'Lost',
    'Expired',
    'Other',
  ];

  int? selectedProductId;
  String? selectedReason;
  DateTime selectedDate = DateTime.now();

  bool isLoading = true;
  bool isSaving = false;

  Map<String, dynamic>? get selectedProduct {
    if (selectedProductId == null) return null;

    for (final product in products) {
      if (product['id'] == selectedProductId) {
        return product;
      }
    }

    return null;
  }

  int get availableStock {
    return selectedProduct?['quantity'] as int? ?? 0;
  }

  int get outgoingQuantity {
    return int.tryParse(quantityController.text.trim()) ?? 0;
  }

  int get remainingStock {
    return availableStock - outgoingQuantity;
  }

  int get totalEntries => stockOutEntries.length;

  int get totalUnits {
    return stockOutEntries.fold<int>(
      0,
      (sum, entry) => sum + (entry['quantity'] as int),
    );
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    quantityController.dispose();
    issuedToController.dispose();
    notesController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final productData = await stockServices.getProducts();
      final entryData = await stockServices.getStockOutEntries();

      if (!mounted) return;

      setState(() {
        products = productData
            .where((product) => product['isArchived'] == 0)
            .toList();

        stockOutEntries = entryData;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      _showMessage('Unable to load data: $e', isError: true);
    }
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  Future<void> _saveStockOut() async {
    if (!_formKey.currentState!.validate()) return;

    if (selectedProductId == null || selectedReason == null) return;

    final quantity = int.parse(quantityController.text.trim());

    if (quantity > availableStock) {
      _showMessage(
        'Stock Out quantity exceeds available stock!',
        isError: true,
      );
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      await stockServices.addStockOut(
        productId: selectedProductId!,
        quantity: quantity,
        date: selectedDate,
        reason: selectedReason!,
        issuedTo: issuedToController.text.trim(),
        notes: notesController.text.trim(),
      );

      if (!mounted) return;

      quantityController.clear();
      issuedToController.clear();
      notesController.clear();

      setState(() {
        selectedProductId = null;
        selectedReason = null;
        selectedDate = DateTime.now();
        isSaving = false;
      });

      await _loadData();

      if (!mounted) return;

      _showMessage('Stock Out entry saved successfully!');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isSaving = false;
      });

      _showMessage('Unable to save Stock Out: $e', isError: true);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : AppColors.success,
      ),
    );
  }

  String _getDetail(String reason, String label) {
    final parts = reason.split(' | ');

    for (final part in parts) {
      if (part.startsWith('$label: ')) {
        return part.replaceFirst('$label: ', '');
      }
    }

    return 'Not specified';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'Stock Out',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 25),
                    _buildSummary(),
                    const SizedBox(height: 25),
                    _buildStockOutForm(),
                    const SizedBox(height: 30),
                    _buildRecentEntries(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.warmSand,
        borderRadius: BorderRadius.circular(15),
      ),
      child: const Row(
        children: [
          CircleAvatar(
            radius: 27,
            backgroundColor: AppColors.white,
            child: Icon(
              Icons.outbox_outlined,
              color: AppColors.primary,
              size: 28,
            ),
          ),
          SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Remove Stock',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Record outgoing product quantity',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary() {
    return Row(
      children: [
        Expanded(
          child: _summaryCard(
            'Total Entries',
            totalEntries.toString(),
            Icons.receipt_long_outlined,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _summaryCard(
            'Units Removed',
            totalUnits.toString(),
            Icons.remove_circle_outline,
          ),
        ),
      ],
    );
  }

  Widget _summaryCard(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 23),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStockOutForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Stock Out Information',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 18),

          _buildLabel('Select Product'),
          DropdownButtonFormField<int>(
            value: selectedProductId,
            isExpanded: true,
            decoration: _inputDecoration(
              hint: 'Choose a product',
              icon: Icons.inventory_2_outlined,
            ),
            items: products.map((product) {
              return DropdownMenuItem<int>(
                value: product['id'] as int,
                child: Text(product['name'] as String),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                selectedProductId = value;
              });
            },
            validator: (value) {
              if (value == null) {
                return 'Please select a product';
              }
              return null;
            },
          ),

          const SizedBox(height: 20),

          _buildQuantityPreview(
            'Available Stock',
            availableStock,
            availableStock > 0 ? AppColors.primary : AppColors.error,
          ),

          const SizedBox(height: 20),

          _buildLabel('Stock Out Quantity'),
          TextFormField(
            controller: quantityController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: _inputDecoration(
              hint: 'Enter quantity to remove',
              icon: Icons.remove_circle_outline,
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter quantity';
              }

              final quantity = int.tryParse(value.trim());

              if (quantity == null || quantity <= 0) {
                return 'Enter a valid quantity greater than 0';
              }

              if (selectedProductId != null &&
                  quantity > availableStock) {
                return 'Quantity cannot exceed available stock ($availableStock)';
              }

              return null;
            },
          ),

          if (selectedProductId != null && outgoingQuantity > 0) ...[
            const SizedBox(height: 12),
            _buildQuantityPreview(
              'Remaining Stock',
              remainingStock,
              remainingStock > 0 ? AppColors.success : AppColors.error,
            ),
          ],

          const SizedBox(height: 20),

          _buildLabel('Reason for Stock Out'),
          DropdownButtonFormField<String>(
            value: selectedReason,
            isExpanded: true,
            decoration: _inputDecoration(
              hint: 'Select reason',
              icon: Icons.info_outline,
            ),
            items: reasons.map((reason) {
              return DropdownMenuItem<String>(
                value: reason,
                child: Text(reason),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                selectedReason = value;
              });
            },
            validator: (value) {
              if (value == null) {
                return 'Please select a reason';
              }
              return null;
            },
          ),

          const SizedBox(height: 20),

          _buildLabel('Stock Out Date'),
          InkWell(
            onTap: _selectDate,
            child: InputDecorator(
              decoration: _inputDecoration(
                hint: 'Select date',
                icon: Icons.calendar_month_outlined,
              ),
              child: Text(
                '${selectedDate.day.toString().padLeft(2, '0')}/'
                '${selectedDate.month.toString().padLeft(2, '0')}/'
                '${selectedDate.year}',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),

          _buildLabel('Issued To (Optional)'),
          TextFormField(
            controller: issuedToController,
            decoration: _inputDecoration(
              hint: 'Enter person or department name',
              icon: Icons.person_outline,
            ),
          ),

          const SizedBox(height: 20),

          _buildLabel('Additional Notes (Optional)'),
          TextFormField(
            controller: notesController,
            maxLines: 3,
            decoration: _inputDecoration(
              hint: 'Enter additional information...',
              icon: Icons.notes_outlined,
            ),
          ),

          const SizedBox(height: 30),

          SizedBox(
            width: double.infinity,
            height: 53,
            child: ElevatedButton.icon(
              onPressed: isSaving ? null : _saveStockOut,
              icon: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.white,
                      ),
                    )
                  : const Icon(
                      Icons.save_outlined,
                      color: AppColors.white,
                    ),
              label: Text(
                isSaving ? 'Saving...' : 'Save Stock Out',
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary,
                disabledBackgroundColor: AppColors.secondary,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuantityPreview(
    String title,
    int quantity,
    Color color,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 13,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: color.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
          Text(
            quantity.toString(),
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentEntries() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recent Stock Out Entries',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 15),

        if (stockOutEntries.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: AppColors.border),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.outbox_outlined,
                  size: 35,
                  color: AppColors.textSecondary,
                ),
                SizedBox(height: 10),
                Text(
                  'No stock out entries yet',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          )
        else
          ...stockOutEntries.map((entry) {
            final date = DateTime.parse(entry['date'] as String);
            final reason = entry['reason'] as String? ?? '';

            final reasonText = _getDetail(reason, 'Reason');
            final issuedTo = _getDetail(reason, 'Issued to');

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: AppColors.warmSand,
                    child: Icon(
                      Icons.arrow_upward,
                      color: AppColors.accent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry['productName'] as String,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Reason: $reasonText',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          'Issued to: $issuedTo',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          '${date.day}/${date.month}/${date.year}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '-${entry['quantity']}',
                    style: const TextStyle(
                      color: AppColors.error,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: AppColors.primary),
      hintStyle: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 14,
      ),
      filled: true,
      fillColor: AppColors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 16,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: AppColors.primary,
          width: 1.5,
        ),
      ),
    );
  }
}
