
import 'package:flutter/material.dart';

import '../utils/app_colors.dart';

class StockOutScreen extends StatefulWidget {
  const StockOutScreen({super.key});

  @override
  State<StockOutScreen> createState() => _StockOutScreenState();
}

class _StockOutScreenState extends State<StockOutScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController quantityController = TextEditingController();
  final TextEditingController issuedToController = TextEditingController();
  final TextEditingController notesController = TextEditingController();

  String? selectedProduct;
  String? selectedReason;

  DateTime selectedDate = DateTime.now();

  final Map<String, int> products = {
    'Apple Charger': 500,
    'Amazon Washing Machine': 166,
    'HP Battery': 0,
    'HP 250 G6 Laptop': 0,
  };

  final List<String> reasons = [
    'Issued to Staff',
    'Damaged',
    'Lost',
    'Expired',
    'Other',
  ];

  final List<Map<String, dynamic>> stockOutEntries = [];

  int get availableStock {
    if (selectedProduct == null) return 0;
    return products[selectedProduct!] ?? 0;
  }

  int get outgoingQuantity {
    return int.tryParse(quantityController.text.trim()) ?? 0;
  }

  int get remainingStock {
    return availableStock - outgoingQuantity;
  }

  @override
  void dispose() {
    quantityController.dispose();
    issuedToController.dispose();
    notesController.dispose();
    super.dispose();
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

  void _saveStockOut() {
    if (!_formKey.currentState!.validate()) return;

    final int quantity = int.parse(quantityController.text.trim());
    final int currentStock = availableStock;

    if (quantity > currentStock) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Stock Out quantity exceeds available stock!'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() {
      products[selectedProduct!] = currentStock - quantity;

      stockOutEntries.insert(0, {
        'product': selectedProduct!,
        'quantity': quantity,
        'reason': selectedReason!,
        'date': selectedDate,
        'issuedTo': issuedToController.text.trim().isEmpty
            ? 'Not specified'
            : issuedToController.text.trim(),
        'notes': notesController.text.trim(),
        'remaining': currentStock - quantity,
      });

      quantityController.clear();
      issuedToController.clear();
      notesController.clear();

      selectedProduct = null;
      selectedReason = null;
      selectedDate = DateTime.now();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Stock Out entry saved successfully!'),
        backgroundColor: AppColors.success,
      ),
    );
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
      body: SingleChildScrollView(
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
    final totalEntries = stockOutEntries.length;

    final totalUnits = stockOutEntries.fold<int>(
      0,
      (sum, entry) => sum + (entry['quantity'] as int),
    );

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
          DropdownButtonFormField<String>(
            value: selectedProduct,
            isExpanded: true,
            decoration: _inputDecoration(
              hint: 'Choose a product',
              icon: Icons.inventory_2_outlined,
            ),
            items: products.keys.map((product) {
              return DropdownMenuItem<String>(
                value: product,
                child: Text(product),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                selectedProduct = value;
              });
            },
            validator: (value) {
              if (value == null) return 'Please select a product';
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

              if (selectedProduct != null && quantity > availableStock) {
                return 'Quantity cannot exceed available stock ($availableStock)';
              }

              return null;
            },
          ),

          if (selectedProduct != null && outgoingQuantity > 0) ...[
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
              if (value == null) return 'Please select a reason';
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
              onPressed: _saveStockOut,
              icon: const Icon(
                Icons.save_outlined,
                color: AppColors.white,
              ),
              label: const Text(
                'Save Stock Out',
                style: TextStyle(
                  color: AppColors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary,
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
            final date = entry['date'] as DateTime;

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
                          entry['product'] as String,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Reason: ${entry['reason']}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          'Issued to: ${entry['issuedTo']}',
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
