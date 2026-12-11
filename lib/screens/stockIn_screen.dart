import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../services/stock_service.dart';

class StockInScreen extends StatefulWidget {
  const StockInScreen({super.key});

  @override
  State<StockInScreen> createState() => _StockInScreenState();
}

class _StockInScreenState extends State<StockInScreen> {
  final _formKey = GlobalKey<FormState>();
  final StockServices stockServices = StockServices();

  final TextEditingController quantityController = TextEditingController();
  final TextEditingController supplierController = TextEditingController();
  final TextEditingController notesController = TextEditingController();

  List<Map<String, dynamic>> products = [];
  List<Map<String, dynamic>> stockInEntries = [];

  int? selectedProductId;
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

  // Products quantity represents Godown stock.
  int get godownQuantity =>
      (selectedProduct?['quantity'] as num?)?.toInt() ?? 0;

  // Shop stock is stored separately in shopQuantity.
  int get shopQuantity =>
      (selectedProduct?['shopQuantity'] as num?)?.toInt() ?? 0;

  String get selectedUnit => selectedProduct?['unit']?.toString() ?? 'pcs';

  int get transferQuantity => int.tryParse(quantityController.text.trim()) ?? 0;

  // Stock In transfers stock FROM Godown TO Shop.
  int get remainingGodownStock => godownQuantity - transferQuantity;

  int get updatedShopStock => shopQuantity + transferQuantity;

  int get totalEntries => stockInEntries.length;

  int get totalUnits {
    return stockInEntries.fold<int>(
      0,
      (sum, entry) => sum + ((entry['quantity'] as num?)?.toInt() ?? 0),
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
    supplierController.dispose();
    notesController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final productData = await stockServices.getProducts();
      final entryData = await stockServices.getStockInEntries();

      if (!mounted) return;

      setState(() {
        products = productData
            .where((product) => product['isArchived'] == 0)
            .toList();

        stockInEntries = entryData;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);
      _showMessage('Unable to load data: $e', isError: true);
    }
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );

    if (picked != null && mounted) {
      setState(() => selectedDate = picked);
    }
  }

  Future<void> _saveStockIn() async {
    if (!_formKey.currentState!.validate()) return;
    if (selectedProductId == null) return;

    final quantity = int.parse(quantityController.text.trim());

    if (quantity > godownQuantity) {
      _showMessage(
        'Stock In quantity cannot exceed Warehouse stock '
        '($godownQuantity $selectedUnit)!',
        isError: true,
      );
      return;
    }

    setState(() => isSaving = true);

    try {
      await stockServices.addStockIn(
        productId: selectedProductId!,
        quantity: quantity,
        date: selectedDate,
        supplier: supplierController.text.trim(),
        notes: notesController.text.trim(),
      );

      if (!mounted) return;

      quantityController.clear();
      supplierController.clear();
      notesController.clear();

      setState(() {
        selectedProductId = null;
        selectedDate = DateTime.now();
        isSaving = false;
      });

      await _loadData();

      if (!mounted) return;
      _showMessage('Stock transferred to Shop successfully!');
    } catch (e) {
      if (!mounted) return;

      setState(() => isSaving = false);
      _showMessage('Unable to save Stock In: $e', isError: true);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
        elevation: 0,
        title: const Text(
          'Stock In',
          style: TextStyle(
            color: AppColors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 16),
                    _buildSummary(),
                    const SizedBox(height: 16),
                    _buildStockForm(),
                    const SizedBox(height: 20),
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
              Icons.inventory_2_outlined,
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
                  'Transfer Stock to Shop',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Move available products from Godown to Shop',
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
            'Units Transferred',
            totalUnits.toString(),
            Icons.add_box_outlined,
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

  Widget _buildStockForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Stock Transfer Information',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 18),

          _buildLabel('Select Product'),
          DropdownButtonFormField<int>(
            initialValue: selectedProductId,
            isExpanded: true,
            decoration: _inputDecoration(
              hint: 'Choose a product',
              icon: Icons.inventory_2_outlined,
            ),
            items: products.map((product) {
              return DropdownMenuItem<int>(
                value: product['id'] as int,
                child: Text('${product['name']} (${product['unit'] ?? 'pcs'})'),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                selectedProductId = value;
                quantityController.clear();
              });
            },
            validator: (value) {
              if (value == null) return 'Please select a product';
              return null;
            },
          ),

          if (selectedProductId != null) ...[
            const SizedBox(height: 15),
            _buildQuantityPreview(
              'Available in Warehouse',
              godownQuantity,
              AppColors.primary,
            ),
            const SizedBox(height: 10),
            _buildQuantityPreview(
              'Current Shop Stock',
              shopQuantity,
              AppColors.secondary,
            ),
          ],

          const SizedBox(height: 20),
          _buildLabel('Stock In Quantity'),
          TextFormField(
            controller: quantityController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: _inputDecoration(
              hint: 'Enter quantity to transfer',
              icon: Icons.add_box_outlined,
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter quantity';
              }

              final quantity = int.tryParse(value.trim());

              if (quantity == null || quantity <= 0) {
                return 'Enter a valid quantity greater than 0';
              }

              if (selectedProductId != null && quantity > godownQuantity) {
                return 'Only $godownQuantity $selectedUnit available in Warehouse';
              }

              return null;
            },
          ),

          if (selectedProductId != null && transferQuantity > 0) ...[
            const SizedBox(height: 12),
            _buildQuantityPreview(
              'Remaining Warehouse Stock',
              remainingGodownStock,
              AppColors.error,
            ),
            const SizedBox(height: 10),
            _buildQuantityPreview(
              'Updated Shop Stock',
              updatedShopStock,
              AppColors.primary,
            ),
          ],

          const SizedBox(height: 20),
          _buildLabel('Stock In Date'),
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
          _buildLabel('Supplier Name (Optional)'),
          TextFormField(
            controller: supplierController,
            decoration: _inputDecoration(
              hint: 'Enter supplier name',
              icon: Icons.business_outlined,
            ),
          ),

          const SizedBox(height: 20),
          _buildLabel('Notes (Optional)'),
          TextFormField(
            controller: notesController,
            maxLines: 3,
            decoration: _inputDecoration(
              hint: 'Write additional information...',
              icon: Icons.notes_outlined,
            ),
          ),

          const SizedBox(height: 30),
          SizedBox(
            width: double.infinity,
            height: 53,
            child: ElevatedButton.icon(
              onPressed: isSaving ? null : _saveStockIn,
              icon: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined, color: AppColors.white),
              label: Text(
                isSaving ? 'Saving...' : 'Save Stock In',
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

  Widget _buildQuantityPreview(String title, int quantity, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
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
            '$quantity $selectedUnit',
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
          'Recent Stock In Entries',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 15),
        if (stockInEntries.isEmpty)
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
                  Icons.inventory_2_outlined,
                  size: 35,
                  color: AppColors.textSecondary,
                ),
                SizedBox(height: 10),
                Text(
                  'No stock entries yet',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          )
        else
          ...stockInEntries.map((entry) {
            final date = DateTime.parse(entry['date'] as String);
            final reason = entry['reason'] as String? ?? '';

            String supplier = 'Not specified';

            if (reason.contains('Supplier: ')) {
              supplier = reason
                  .split(' | ')
                  .firstWhere(
                    (part) => part.startsWith('Supplier: '),
                    orElse: () => 'Supplier: Not specified',
                  )
                  .replaceFirst('Supplier: ', '');
            }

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
                    child: Icon(Icons.arrow_downward, color: AppColors.primary),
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
                          'Supplier: $supplier',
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
                    '${entry['quantity']} ${entry['unit'] ?? 'pcs'}',
                    style: const TextStyle(
                      color: AppColors.success,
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
      hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
      filled: true,
      fillColor: AppColors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 16),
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
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }
}
