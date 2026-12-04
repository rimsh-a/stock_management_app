import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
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

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  int currentIndex = 0;

  final List<Widget> screens = const [
    SizedBox(),
    ProductsScreen(),
    StockInScreen(),
    StockOutScreen(),
    ProfileScreen(),
  ];

  final int totalProducts = 4;
  final int totalStockUnits = 666;
  final int stockInToday = 45;
  final int stockOutToday = 20;

  final int inStock = 2;
  final int lowStock = 0;
  final int outOfStock = 2;

  void _navigateTo(int index) {
    setState(() {
      currentIndex = index;
    });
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
    return Scaffold(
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
            // DRAWER HEADER

            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 25, 20, 22),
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
                  const SizedBox(height: 14),
                  const Text(
                    'Stock Management',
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
                      color: AppColors.white.withOpacity(0.75),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

            // DRAWER MENU
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 10),
                children: [
                  // STOCK HISTORY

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

                  // STAFF MANAGEMENT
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

                  // REPORTS
                  _drawerHeading('REPORTS'),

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

                  // SETTINGS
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
                    onTap: () => _openDrawerPage(
                      'Backup and Restore',
                      Icons.backup_outlined,
                      'Backup and restore your local inventory data.',
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(15),
              child: Text(
                'Stock Management System',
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
      padding: const EdgeInsets.fromLTRB(20, 15, 15, 8),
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
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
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
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 28),
          _buildWelcomeCard(),
          const SizedBox(height: 25),
          _buildSectionTitle('Stock Overview'),
          const SizedBox(height: 15),
          _buildSummaryGrid(),
          const SizedBox(height: 28),
          _buildSectionTitle('Quick Actions'),
          const SizedBox(height: 15),
          _buildQuickActions(),
          const SizedBox(height: 28),
          _buildSectionTitle('Inventory Status'),
          const SizedBox(height: 15),
          _buildInventoryStatus(),
          const SizedBox(height: 28),
          _buildSectionTitle('Recent Activity'),
          const SizedBox(height: 15),
          _buildRecentActivity(),
          const SizedBox(height: 15),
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
                'STOCK MANAGEMENT',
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
      padding: const EdgeInsets.all(22),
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
                const SizedBox(height: 9),
                const Text(
                  'Manage Your Inventory Easily',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 21,
                    height: 1.3,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Keep track of your stock activities in one place.',
                  style: TextStyle(
                    color: AppColors.white.withOpacity(0.8),
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          const Icon(
            Icons.inventory_rounded,
            color: AppColors.secondary,
            size: 65,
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
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 13,
      mainAxisSpacing: 13,
      childAspectRatio: 1.35,
      children: [
        _buildSummaryCard(
          title: 'Total Products',
          value: '$totalProducts',
          icon: Icons.inventory_2_outlined,
          color: AppColors.primary,
        ),
        _buildSummaryCard(
          title: 'Total Stock Units',
          value: '$totalStockUnits',
          icon: Icons.widgets_outlined,
          color: AppColors.secondary,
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
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 25),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // QUICK ACTIONS

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: _buildActionButton(
            title: 'Stock In',
            subtitle: 'Add new stock',
            icon: Icons.add_circle_outline,
            color: AppColors.primary,
            onTap: () => _navigateTo(2),
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: _buildActionButton(
            title: 'Stock Out',
            subtitle: 'Remove stock',
            icon: Icons.remove_circle_outline,
            color: AppColors.accent,
            onTap: () => _navigateTo(3),
          ),
        ),
      ],
    );
  }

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
                  color: AppColors.white.withOpacity(0.8),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // INVENTORY STATUS

  Widget _buildInventoryStatus() {
    final int total = inStock + lowStock + outOfStock;

    final double inStockRatio = total == 0 ? 0 : inStock / total;
    final double lowStockRatio = total == 0 ? 0 : lowStock / total;
    final double outOfStockRatio = total == 0 ? 0 : outOfStock / total;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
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
            color: AppColors.success,
          ),
          const SizedBox(height: 10),
          _buildStatusBar(inStockRatio, AppColors.success),
          const SizedBox(height: 18),
          _buildStatusRow(
            title: 'Low Stock',
            count: lowStock,
            color: AppColors.warning,
          ),
          const SizedBox(height: 10),
          _buildStatusBar(lowStockRatio, AppColors.warning),
          const SizedBox(height: 18),
          _buildStatusRow(
            title: 'Out of Stock',
            count: outOfStock,
            color: AppColors.error,
          ),
          const SizedBox(height: 10),
          _buildStatusBar(outOfStockRatio, AppColors.error),
        ],
      ),
    );
  }

  Widget _buildStatusRow({
    required String title,
    required int count,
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
          '$count products',
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBar(double value, Color color) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: LinearProgressIndicator(
        value: value,
        minHeight: 9,
        backgroundColor: AppColors.warmSand,
        valueColor: AlwaysStoppedAnimation<Color>(color),
      ),
    );
  }

  // RECENT ACTIVITY

  Widget _buildRecentActivity() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _buildActivityItem(
            icon: Icons.arrow_downward_rounded,
            title: 'Stock In',
            subtitle: 'Incoming stock entry',
            quantity: '+45 units',
            color: AppColors.success,
            showDivider: true,
          ),
          _buildActivityItem(
            icon: Icons.arrow_upward_rounded,
            title: 'Stock Out',
            subtitle: 'Outgoing stock entry',
            quantity: '-20 units',
            color: AppColors.accent,
            showDivider: false,
          ),
        ],
      ),
    );
  }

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
              height: 43,
              width: 43,
              decoration: BoxDecoration(
                color: color.withOpacity(0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 23),
            ),
            const SizedBox(width: 12),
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
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              quantity,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        if (showDivider) ...[
          const SizedBox(height: 15),
          const Divider(color: AppColors.border),
          const SizedBox(height: 15),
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
