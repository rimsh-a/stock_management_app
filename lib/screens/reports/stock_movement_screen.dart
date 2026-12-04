import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';

class StockMovementScreen extends StatefulWidget {
  const StockMovementScreen({super.key});

  @override
  State<StockMovementScreen> createState() =>
      _StockMovementScreenState();
}

class _StockMovementScreenState extends State<StockMovementScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  String _selectedFilter = 'All';
  String _searchQuery = '';

  // Sample data. Later this will be connected to shared stock data.
  final List<Map<String, dynamic>> _movements = [
    {
      'product': 'Apple Charger',
      'type': 'Stock In',
      'quantity': 25,
      'reason': 'New stock received',
      'date': '03 Dec 2026',
      'time': '10:30 AM',
    },
    {
      'product': 'HP Battery',
      'type': 'Stock Out',
      'quantity': 5,
      'reason': 'Damaged',
      'date': '03 Dec 2026',
      'time': '11:15 AM',
    },
    {
      'product': 'Amazon Washing Machine',
      'type': 'Stock In',
      'quantity': 20,
      'reason': 'Stock replenishment',
      'date': '02 Dec 2026',
      'time': '02:00 PM',
    },
    {
      'product': 'HP 250 G6 Laptop',
      'type': 'Stock Out',
      'quantity': 2,
      'reason': 'Issued to Staff',
      'date': '02 Dec 2026',
      'time': '03:30 PM',
    },
    {
      'product': 'Apple Charger',
      'type': 'Stock Out',
      'quantity': 10,
      'reason': 'Other',
      'date': '01 Dec 2026',
      'time': '09:45 AM',
    },
    {
      'product': 'Wireless Mouse',
      'type': 'Stock In',
      'quantity': 15,
      'reason': 'New stock received',
      'date': '01 Dec 2026',
      'time': '12:20 PM',
    },
  ];

  int get _totalStockIn {
    return _movements
        .where((item) => item['type'] == 'Stock In')
        .fold<int>(
          0,
          (total, item) => total + (item['quantity'] as int),
        );
  }

  int get _totalStockOut {
    return _movements
        .where((item) => item['type'] == 'Stock Out')
        .fold<int>(
          0,
          (total, item) => total + (item['quantity'] as int),
        );
  }

  int get _stockInEntries =>
      _movements.where((item) => item['type'] == 'Stock In').length;

  int get _stockOutEntries =>
      _movements.where((item) => item['type'] == 'Stock Out').length;

  List<Map<String, dynamic>> get _filteredMovements {
    return _movements.where((item) {
      final product = item['product'].toString().toLowerCase();
      final reason = item['reason'].toString().toLowerCase();

      final matchesSearch = product.contains(_searchQuery) ||
          reason.contains(_searchQuery);

      final matchesFilter = _selectedFilter == 'All' ||
          item['type'] == _selectedFilter;

      return matchesSearch && matchesFilter;
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final movements = _filteredMovements;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Stock Movement Report',
          style: TextStyle(
            color: AppColors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppColors.primary,
        iconTheme: const IconThemeData(color: AppColors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSummary(),

            const SizedBox(height: 24),

            const Text(
              'Movement History',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),

            const SizedBox(height: 12),

            _buildSearchField(),

            const SizedBox(height: 16),

            _buildFilters(),

            const SizedBox(height: 18),

            if (movements.isEmpty)
              _buildEmptyState()
            else
              ...movements.map(_buildMovementCard),
          ],
        ),
      ),
    );
  }

  Widget _buildSummary() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _summaryCard(
                title: 'Stock In',
                entries: _stockInEntries,
                units: _totalStockIn,
                icon: Icons.add_box_outlined,
                color: AppColors.success,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _summaryCard(
                title: 'Stock Out',
                entries: _stockOutEntries,
                units: _totalStockOut,
                icon: Icons.remove_circle_outline,
                color: AppColors.accent,
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.warmSand,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.inventory_2_outlined,
                color: AppColors.primary,
                size: 28,
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Net Stock Movement',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '${_totalStockIn - _totalStockOut} units',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _summaryCard({
    required String title,
    required int entries,
    required int units,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$units units',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$entries entries',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (value) {
        setState(() {
          _searchQuery = value.toLowerCase().trim();
        });
      },
      decoration: InputDecoration(
        hintText: 'Search product or reason...',
        prefixIcon: const Icon(Icons.search),
        filled: true,
        fillColor: AppColors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
      ),
    );
  }

  Widget _buildFilters() {
    final filters = ['All', 'Stock In', 'Stock Out'];

    return Wrap(
      spacing: 8,
      children: filters.map((filter) {
        final isSelected = _selectedFilter == filter;

        return ChoiceChip(
          label: Text(filter),
          selected: isSelected,
          selectedColor: AppColors.primary,
          backgroundColor: AppColors.warmSand,
          labelStyle: TextStyle(
            color: isSelected
                ? AppColors.white
                : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
          onSelected: (_) {
            setState(() {
              _selectedFilter = filter;
            });
          },
        );
      }).toList(),
    );
  }

  Widget _buildMovementCard(Map<String, dynamic> movement) {
    final isStockIn = movement['type'] == 'Stock In';
    final Color movementColor =
        isStockIn ? AppColors.success : AppColors.accent;

    final IconData movementIcon = isStockIn
        ? Icons.arrow_downward
        : Icons.arrow_upward;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  movement['product'],
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: movementColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      movementIcon,
                      size: 14,
                      color: movementColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      movement['type'],
                      style: TextStyle(
                        color: movementColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              const Icon(
                Icons.inventory_2_outlined,
                size: 17,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 7),
              const Text(
                'Quantity:',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const Spacer(),
              Text(
                '${isStockIn ? '+' : '-'}${movement['quantity']} units',
                style: TextStyle(
                  color: movementColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),

          const SizedBox(height: 9),

          Row(
            children: [
              const Icon(
                Icons.info_outline,
                size: 17,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Reason: ${movement['reason']}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 9),

          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 16,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 7),
              Text(
                movement['date'],
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const Spacer(),
              Text(
                movement['time'],
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 45),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.history,
              size: 55,
              color: AppColors.textSecondary,
            ),
            SizedBox(height: 12),
            Text(
              'No stock movements found',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}