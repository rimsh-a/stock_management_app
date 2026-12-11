import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/app_colors.dart';
import '../services/stock_service.dart';
import '../widgets/bottom_nav_bar.dart';
import 'product_screen.dart';
import 'profile_screen.dart';
import 'stockIn_screen.dart';
import 'stockOut_screen.dart';
import 'history_screen.dart';
import 'staff/add_staff_screen.dart';
import 'staff/edit_staff_screen.dart';
import 'staff/assign_staff_role_screen.dart';
import 'staff/view_staff_screen.dart';
import 'reports/current_stock_screen.dart';
import 'reports/low_stock_screen.dart';
import 'reports/stock_movement_screen.dart';
import 'setting/store_information_screen.dart';
import 'setting/manage_employee_access_screen.dart';
import 'setting/backup_restore_screen.dart';
import 'setting/data_reset_screen.dart';
import 'reports/physical_stock_reconciliation_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final StockServices stockServices = StockServices();

  int currentIndex = 0;
  bool _isShowingExitConfirmation = false;

  bool isLoading = true;
  String? errorMessage;

  int totalProducts = 0;
  int totalStockUnits = 0;
  int stockInToday = 0;
  int stockOutToday = 0;

  int inStock = 0;
  int lowStock = 0;
  int outOfStock = 0;

  double inStockRatio = 0;
  double lowStockRatio = 0;
  double outOfStockRatio = 0;

  List<Map<String, dynamic>> recentActivities = [];

  final List<Widget> screens = const [
    SizedBox(),
    ProductsScreen(),
    StockInScreen(),
    StockOutScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  // LOAD DASHBOARD DATA

  Future<void> _loadDashboardData() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    }

    try {
      final products = await stockServices.getProducts();
      final stockInEntries = await stockServices.getStockInEntries();
      final stockOutEntries = await stockServices.getStockOutEntries();

      final activeProducts = products.where((product) {
        return (product['isArchived'] ?? 0) == 0;
      }).toList();

      int calculatedTotalStock = 0;

      int calculatedInStock = 0;
      int calculatedLowStock = 0;
      int calculatedOutOfStock = 0;

      // GODOWN + SHOP STOCK CALCULATION
      // INVENTORY STATUS IS BASED ONLY ON SHOP STOCK.

      for (final product in activeProducts) {
        final godownQuantity =
            int.tryParse(product['quantity']?.toString() ?? '0') ?? 0;

        final shopQuantity =
            int.tryParse(product['shopQuantity']?.toString() ?? '0') ?? 0;

        final minimumStock =
            int.tryParse(product['minimumStock']?.toString() ?? '0') ?? 0;

        // Total stock includes both Godown and Shop.
        calculatedTotalStock += godownQuantity + shopQuantity;

        // OVERALL INVENTORY STATUS
        // Each product belongs to only one category.

        if (shopQuantity == 0) {
          // Out of Stock
          calculatedOutOfStock++;
        } else if (shopQuantity <= minimumStock) {
          // Low Stock
          calculatedLowStock++;
        } else {
          // In Stock
          calculatedInStock++;
        }
      }

      // INVENTORY STATUS PROGRESS RATIOS
      // All three percentages use total active products as the denominator.

      final totalActiveProducts = activeProducts.length;

      final calculatedInStockRatio = totalActiveProducts == 0
          ? 0.0
          : calculatedInStock / totalActiveProducts;

      final calculatedLowStockRatio = totalActiveProducts == 0
          ? 0.0
          : calculatedLowStock / totalActiveProducts;

      final calculatedOutOfStockRatio = totalActiveProducts == 0
          ? 0.0
          : calculatedOutOfStock / totalActiveProducts;

      // TODAY'S STOCK IN / STOCK OUT

      final now = DateTime.now();

      int calculatedStockInToday = 0;
      int calculatedStockOutToday = 0;

      for (final entry in stockInEntries) {
        final date = DateTime.tryParse(entry['date']?.toString() ?? '');

        if (date != null &&
            date.year == now.year &&
            date.month == now.month &&
            date.day == now.day) {
          calculatedStockInToday +=
              int.tryParse(entry['quantity']?.toString() ?? '0') ?? 0;
        }
      }

      for (final entry in stockOutEntries) {
        final date = DateTime.tryParse(entry['date']?.toString() ?? '');

        if (date != null &&
            date.year == now.year &&
            date.month == now.month &&
            date.day == now.day) {
          calculatedStockOutToday +=
              int.tryParse(entry['quantity']?.toString() ?? '0') ?? 0;
        }
      }

      // RECENT ACTIVITIES

      final List<Map<String, dynamic>> activities = [];

      for (final entry in stockInEntries) {
        activities.add({
          'id': entry['id'],
          'type': 'Stock In',
          'product': entry['productName'] ?? 'Unknown Product',
          'quantity': entry['quantity'] ?? 0,
          'unit': entry['unit'] ?? 'pcs',
          'date': entry['date'] ?? '',
        });
      }

      for (final entry in stockOutEntries) {
        activities.add({
          'id': entry['id'],
          'type': 'Stock Out',
          'product': entry['productName'] ?? 'Unknown Product',
          'quantity': entry['quantity'] ?? 0,
          'unit': entry['unit'] ?? 'pcs',
          'date': entry['date'] ?? '',
        });
      }

      activities.sort((a, b) {
        final idA = (a['id'] as num).toInt();
        final idB = (b['id'] as num).toInt();
        return idB.compareTo(idA);
      });

      if (!mounted) return;

      setState(() {
        totalProducts = activeProducts.length;
        totalStockUnits = calculatedTotalStock;

        stockInToday = calculatedStockInToday;
        stockOutToday = calculatedStockOutToday;

        inStock = calculatedInStock;
        lowStock = calculatedLowStock;
        outOfStock = calculatedOutOfStock;

        inStockRatio = calculatedInStockRatio;
        lowStockRatio = calculatedLowStockRatio;
        outOfStockRatio = calculatedOutOfStockRatio;

        recentActivities = activities.take(2).toList();

        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = 'Unable to load dashboard data.';
      });

      debugPrint('Dashboard Error: $e');
    }
  }

  // BOTTOM NAVIGATION

  void _navigateTo(int index) {
    setState(() {
      currentIndex = index;
    });

    if (index == 0) {
      _loadDashboardData();
    }
  }

  // BACK NAVIGATION

  void _handleBackNavigation() {
    if (currentIndex != 0) {
      _navigateTo(0);
      return;
    }

    unawaited(_confirmExit());
  }

  // EXIT CONFIRMATION

  Future<void> _confirmExit() async {
    if (_isShowingExitConfirmation) return;

    _isShowingExitConfirmation = true;

    try {
      final shouldExit = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Exit StockEase?'),
          content: const Text('Are you sure you want to close the app?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Exit'),
            ),
          ],
        ),
      );

      if (shouldExit == true) {
        await SystemNavigator.pop();
      }
    } finally {
      _isShowingExitConfirmation = false;
    }
  }

  void _openDrawerPage(String title, IconData icon, String description) {
    Navigator.pop(context);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            PlaceholderPage(title: title, icon: icon, description: description),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBackNavigation();
      },
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: AppColors.background,
        drawer: _buildDrawer(),
        body: SafeArea(
          child: currentIndex == 0 ? _buildHomeScreen() : screens[currentIndex],
        ),
        bottomNavigationBar: BottomNavBar(
          currentIndex: currentIndex,
          onTap: _navigateTo,
        ),
      ),
    );
  }

  // NAVIGATION DRAWER

  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: AppColors.background,
      width: MediaQuery.of(context).size.width * 0.82,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
              color: AppColors.primary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 55,
                    width: 55,
                    decoration: BoxDecoration(
                      color: AppColors.secondary,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(
                      Icons.inventory_2_rounded,
                      color: AppColors.primary,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'StockEase',
                    style: TextStyle(
                      color: AppColors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Inventory Management System',
                    style: TextStyle(
                      color: AppColors.white.withValues(alpha: 0.75),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 6),
                children: [
                  _drawerHeading('INVENTORY'),

                  _drawerItem(
                    icon: Icons.history,
                    title: 'Stock History',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const StockHistoryScreen(),
                        ),
                      );
                    },
                  ),

                  _drawerDivider(),

                  _drawerHeading('STAFF MANAGEMENT'),

                  _drawerItem(
                    icon: Icons.person_add_alt_1_outlined,
                    title: 'Add New Staff Members',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AddStaffScreen(),
                        ),
                      );
                    },
                  ),

                  _drawerItem(
                    icon: Icons.edit_outlined,
                    title: 'Edit Staff Details',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const EditStaffScreen(),
                        ),
                      );
                    },
                  ),

                  _drawerItem(
                    icon: Icons.admin_panel_settings_outlined,
                    title: 'Assign Staff Roles',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AssignStaffRoleScreen(),
                        ),
                      );
                    },
                  ),

                  _drawerItem(
                    icon: Icons.groups_outlined,
                    title: 'View Staff Information',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ViewStaffScreen(),
                        ),
                      );
                    },
                  ),

                  _drawerDivider(),

                  _drawerHeading('REPORTS'),

                  _drawerItem(
                    icon: Icons.fact_check_outlined,
                    title: 'Physical Stock Reconciliation',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const PhysicalStockReconciliationScreen(),
                        ),
                      );
                    },
                  ),

                  _drawerItem(
                    icon: Icons.inventory_outlined,
                    title: 'Current Stock Report',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const CurrentStockScreen(),
                        ),
                      );
                    },
                  ),

                  _drawerItem(
                    icon: Icons.warning_amber_rounded,
                    title: 'Low-Stock Report',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const LowStockScreen(),
                        ),
                      );
                    },
                  ),

                  _drawerItem(
                    icon: Icons.swap_horiz,
                    title: 'Stock Movement Report',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const StockMovementScreen(),
                        ),
                      );
                    },
                  ),

                  _drawerDivider(),

                  _drawerHeading('SETTINGS'),

                  _drawerItem(
                    icon: Icons.store_outlined,
                    title: 'Store Information',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const StoreInformationScreen(),
                        ),
                      );
                    },
                  ),

                  _drawerItem(
                    icon: Icons.manage_accounts_outlined,
                    title: 'Manage Employee Access',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const ManageEmployeeAccessScreen(),
                        ),
                      );
                    },
                  ),

                  _drawerItem(
                    icon: Icons.backup_outlined,
                    title: 'Backup and Restore Local Data',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const BackupRestoreScreen(),
                        ),
                      );
                    },
                  ),

                  _drawerItem(
                    icon: Icons.delete_forever_outlined,
                    title: 'Data Reset',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const DataResetScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(15),
              child: Text(
                'StockEase',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _drawerHeading(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 4),
      child: Text(
        title,
        style: const TextStyle(
          color: AppColors.secondary,
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 1,
        ),
      ),
    );
  }

  Widget _drawerItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      dense: true,
      leading: Icon(icon, color: AppColors.primary, size: 21),
      title: Text(
        title,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right,
        color: AppColors.textSecondary,
        size: 18,
      ),
      onTap: onTap,
    );
  }

  Widget _drawerDivider() {
    return const Divider(
      color: AppColors.border,
      height: 18,
      indent: 18,
      endIndent: 18,
    );
  }

  // HOME DASHBOARD

  Widget _buildHomeScreen() {
    return RefreshIndicator(
      onRefresh: _loadDashboardData,
      color: AppColors.primary,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 8),
            _buildWelcomeCard(),
            const SizedBox(height: 8),

            if (errorMessage != null) ...[
              _buildErrorMessage(),
              const SizedBox(height: 6),
            ],

            _buildSectionTitle('Stock Overview'),
            const SizedBox(height: 8),
            _buildSummaryGrid(),

            const SizedBox(height: 10),
            _buildSectionTitle('Overall Inventory Status'),
            const SizedBox(height: 6),
            _buildInventoryStatus(),

            const SizedBox(height: 10),
            _buildSectionTitle('Recent Activity'),
            const SizedBox(height: 6),
            _buildRecentActivity(),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorMessage() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              errorMessage!,
              style: const TextStyle(color: AppColors.error, fontSize: 12),
            ),
          ),
          IconButton(
            onPressed: _loadDashboardData,
            icon: const Icon(Icons.refresh, color: AppColors.error),
          ),
        ],
      ),
    );
  }

  // HEADER

  Widget _buildHeader() {
    return Row(
      children: [
        Material(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(14),
          child: IconButton(
            onPressed: () => _scaffoldKey.currentState?.openDrawer(),
            icon: const Icon(Icons.menu, color: AppColors.white, size: 27),
          ),
        ),
        const SizedBox(width: 12),

        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'STOCKEASE',
                style: TextStyle(
                  fontSize: 12,
                  letterSpacing: 1,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Dashboard',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),

        Material(
          color: AppColors.warmSand,
          shape: const CircleBorder(),
          child: IconButton(
            onPressed: () => _navigateTo(4),
            icon: const Icon(
              Icons.person_outline,
              color: AppColors.primary,
              size: 25,
            ),
          ),
        ),
      ],
    );
  }

  // WELCOME CARD

  Widget _buildWelcomeCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Welcome Back!',
                  style: TextStyle(
                    color: AppColors.secondary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),

                const Text(
                  'Manage Your Inventory Easily',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 18,
                    height: 1.2,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  'Keep track of your stock activities in one place.',
                  style: TextStyle(
                    color: AppColors.white.withValues(alpha: 0.8),
                    fontSize: 11,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 10),

          const Icon(
            Icons.inventory_rounded,
            color: AppColors.secondary,
            size: 48,
          ),
        ],
      ),
    );
  }

  // SECTION TITLE

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      ),
    );
  }

  // SUMMARY GRID

  Widget _buildSummaryGrid() {
    return Stack(
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 1.4,
          children: [
            _buildSummaryCard(
              title: 'Total Products',
              value: '$totalProducts',
              icon: Icons.inventory_2_outlined,
              color: AppColors.primary,
            ),

            _buildSummaryCard(
              title: 'Stock In Today',
              value: '$stockInToday',
              icon: Icons.arrow_downward_rounded,
              color: AppColors.success,
            ),

            _buildSummaryCard(
              title: 'Stock Out Today',
              value: '$stockOutToday',
              icon: Icons.arrow_upward_rounded,
              color: AppColors.accent,
            ),
          ],
        ),

        if (isLoading)
          const Positioned(
            top: 0,
            right: 0,
            child: SizedBox(
              height: 18,
              width: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
          ),
      ],
    );
  }

  // SUMMARY CARD

  Widget _buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 21),
            const SizedBox(height: 4),

            Text(
              value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 2),

            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // QUICK ACTION BUTTON

  Widget _buildActionButton({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(17),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 19),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: AppColors.white, size: 30),
              const SizedBox(height: 13),

              Text(
                title,
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                subtitle,
                style: TextStyle(
                  color: AppColors.white.withValues(alpha: 0.8),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // OVERALL INVENTORY STATUS

  Widget _buildInventoryStatus() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _buildStatusRow(
            title: 'In Stock',
            count: inStock,
            total: totalProducts,
            percentage: (inStockRatio * 100).round(),
            color: AppColors.success,
          ),

          const SizedBox(height: 6),

          _buildStatusBar(inStockRatio, AppColors.success),

          const SizedBox(height: 12),

          _buildStatusRow(
            title: 'Low Stock',
            count: lowStock,
            total: totalProducts,
            percentage: (lowStockRatio * 100).round(),
            color: AppColors.warning,
          ),

          const SizedBox(height: 6),

          _buildStatusBar(lowStockRatio, AppColors.warning),

          const SizedBox(height: 12),

          _buildStatusRow(
            title: 'Out of Stock',
            count: outOfStock,
            total: totalProducts,
            percentage: (outOfStockRatio * 100).round(),
            color: AppColors.error,
          ),

          const SizedBox(height: 6),

          _buildStatusBar(outOfStockRatio, AppColors.error),
        ],
      ),
    );
  }

  // STATUS ROW

  Widget _buildStatusRow({
    required String title,
    required int count,
    required int total,
    required int percentage,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          height: 10,
          width: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),

        Text(
          '$count / $total products • $percentage%',
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // STATUS PROGRESS BAR

  Widget _buildStatusBar(double value, Color color) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: LinearProgressIndicator(
        value: value,
        minHeight: 7,
        backgroundColor: AppColors.warmSand,
        valueColor: AlwaysStoppedAnimation<Color>(color),
      ),
    );
  }

  // RECENT ACTIVITY

  Widget _buildRecentActivity() {
    if (isLoading && recentActivities.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    if (recentActivities.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: const Column(
          children: [
            Icon(Icons.history, color: AppColors.textSecondary, size: 28),
            SizedBox(height: 6),

            Text(
              'No recent activity found.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: List.generate(recentActivities.length, (index) {
          final activity = recentActivities[index];

          final isStockIn = activity['type'] == 'Stock In';

          final color = isStockIn ? AppColors.success : AppColors.accent;

          final icon = isStockIn
              ? Icons.arrow_downward_rounded
              : Icons.arrow_upward_rounded;

          final quantity = int.tryParse(activity['quantity'].toString()) ?? 0;

          final date = DateTime.tryParse(activity['date'].toString());

          return Column(
            children: [
              _buildActivityItem(
                icon: icon,
                title: activity['type'].toString(),
                subtitle:
                    '${activity['product']} • ${_formatActivityDate(date)}',
                quantity: '$quantity ${activity['unit'] ?? 'pcs'}',
                color: color,
                showDivider: index != recentActivities.length - 1,
              ),
            ],
          );
        }),
      ),
    );
  }

  // FORMAT ACTIVITY DATE

  String _formatActivityDate(DateTime? date) {
    if (date == null) return 'Date unavailable';

    final hour = date.hour > 12
        ? date.hour - 12
        : date.hour == 0
        ? 12
        : date.hour;

    final minute = date.minute.toString().padLeft(2, '0');

    final period = date.hour >= 12 ? 'PM' : 'AM';

    return '${date.day}/${date.month}/${date.year} • $hour:$minute $period';
  }

  // ACTIVITY ITEM

  Widget _buildActivityItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required String quantity,
    required Color color,
    required bool showDivider,
  }) {
    return Column(
      children: [
        Row(
          children: [
            Container(
              height: 38,
              width: 38,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 23),
            ),

            const SizedBox(width: 8),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 5),

            Text(
              quantity,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),

        if (showDivider) ...[
          const SizedBox(height: 8),
          const Divider(color: AppColors.border),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

// TEMPORARY PAGE FOR FEATURES THAT WILL BE DEVELOPED LATER

class PlaceholderPage extends StatelessWidget {
  final String title;
  final IconData icon;
  final String description;

  const PlaceholderPage({
    super.key,
    required this.title,
    required this.icon,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
        title: Text(
          title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                height: 100,
                width: 100,
                decoration: BoxDecoration(
                  color: AppColors.warmSand,
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Icon(icon, color: AppColors.primary, size: 50),
              ),

              const SizedBox(height: 22),

              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 10),

              Text(
                description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 20),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.warmSand,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Coming Soon',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
