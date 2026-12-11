import 'package:flutter/material.dart';

import '../../services/stock_service.dart';
import '../../utils/app_colors.dart';

class PhysicalStockReconciliationScreen extends StatefulWidget {
  const PhysicalStockReconciliationScreen({super.key});

  @override
  State<PhysicalStockReconciliationScreen> createState() =>
      _PhysicalStockReconciliationScreenState();
}

class _PhysicalStockReconciliationScreenState
    extends State<PhysicalStockReconciliationScreen> {
  final StockServices _stockServices = StockServices();
  final TextEditingController _searchController = TextEditingController();
  final Map<int, TextEditingController> _countControllers = {};

  List<Map<String, dynamic>> _products = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    for (final controller in _countControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadProducts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final products = await _stockServices.getProducts();
      if (!mounted) return;
      setState(() {
        _products = products.where((p) => p['isArchived'] != 1).toList();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Unable to load products.';
      });
    }
  }

  List<Map<String, dynamic>> get _filteredProducts {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return _products;
    return _products.where((product) {
      final name = product['name']?.toString().toLowerCase() ?? '';
      final category = product['category']?.toString().toLowerCase() ?? '';
      return name.contains(query) || category.contains(query);
    }).toList();
  }

  TextEditingController _controllerFor(Map<String, dynamic> product) {
    final id = (product['id'] as num).toInt();
    return _countControllers.putIfAbsent(
      id,
      () => TextEditingController(
        text: (product['shopQuantity'] as num?)?.toInt().toString() ?? '0',
      ),
    );
  }

  Future<void> _saveAll() async {
    try {
      for (final product in _products) {
        final id = (product['id'] as num).toInt();
        final input = _countControllers[id]?.text.trim() ?? '';
        final physicalQuantity = int.tryParse(input);
        if (physicalQuantity == null || physicalQuantity < 0) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Enter a valid non-negative quantity for ${product['name']}.',
              ),
              backgroundColor: AppColors.error,
            ),
          );
          return;
        }

        await _stockServices.reconcilePhysicalStock(
          productId: id,
          physicalQuantity: physicalQuantity,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Physical stock reconciliation completed'),
          backgroundColor: AppColors.success,
        ),
      );
      await _loadProducts();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Physical Stock Reconciliation'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
      ),
      body: RefreshIndicator(
        onRefresh: _loadProducts,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Search products...',
                  prefixIcon: Icon(Icons.search),
                  filled: true,
                  fillColor: AppColors.white,
                ),
              ),
            ),
            Expanded(child: _buildBody()),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _saveAll,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text(
                      'Save Reconciliation',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.warning,
                      foregroundColor: AppColors.primary,
                      disabledBackgroundColor: AppColors.warning.withValues(
                        alpha: 0.6,
                      ),
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (_errorMessage != null) {
      return Center(child: Text(_errorMessage!));
    }
    if (_filteredProducts.isEmpty) {
      return const Center(child: Text('No products found.'));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      children: _filteredProducts.map((product) {
        final recorded = (product['shopQuantity'] as num?)?.toInt() ?? 0;
        final controller = _controllerFor(product);
        final physical = int.tryParse(controller.text);
        final difference = physical == null ? null : physical - recorded;

        return StatefulBuilder(
          builder: (context, setCardState) {
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product['name']?.toString() ?? 'Unknown',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Recorded: $recorded ${product['unit'] ?? 'pcs'}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: controller,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setCardState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Physical count',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (difference != null)
                        Text(
                          difference == 0
                              ? 'Matched'
                              : '${difference > 0 ? '+' : ''}$difference',
                          style: TextStyle(
                            color: difference == 0
                                ? AppColors.success
                                : AppColors.warning,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      }).toList(),
    );
  }
}
