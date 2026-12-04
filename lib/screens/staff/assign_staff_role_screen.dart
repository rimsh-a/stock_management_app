
import 'package:flutter/material.dart';

import '../../database/database_helper.dart';
import '../../database/database_tables.dart';
import '../../utils/app_colors.dart';

class AssignStaffRoleScreen extends StatefulWidget {
  const AssignStaffRoleScreen({super.key});

  @override
  State<AssignStaffRoleScreen> createState() =>
      _AssignStaffRoleScreenState();
}

class _AssignStaffRoleScreenState extends State<AssignStaffRoleScreen> {
  final TextEditingController _searchController = TextEditingController();

  final List<String> _roles = [
    'Manager',
    'Cashier',
    'Storekeeper',
    'Employee',
  ];

  List<Map<String, dynamic>> _staffMembers = [];

  String _searchQuery = '';

  bool _isLoading = true;
  int? _savingStaffId;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadStaff();
  }

  Future<void> _loadStaff() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final db = await DatabaseHelper.instance.database;

      final result = await db.query(
        DatabaseTables.staffTable,
        orderBy: 'id DESC',
      );

      if (!mounted) return;

      setState(() {
        _staffMembers = result.map((staff) {
          final role = (staff['role'] ?? 'Employee').toString();

          return {
            ...staff,
            'newRole': _roles.contains(role) ? role : 'Employee',
          };
        }).toList();

        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = 'Unable to load staff members.';
      });

      debugPrint('Error loading staff: $e');
    }
  }

  List<Map<String, dynamic>> get _filteredStaff {
    final query = _searchQuery.toLowerCase().trim();

    return _staffMembers.where((staff) {
      final name = (staff['name'] ?? '').toString().toLowerCase();
      final role = (staff['role'] ?? '').toString().toLowerCase();

      return name.contains(query) || role.contains(query);
    }).toList();
  }

  Future<void> _saveRole(Map<String, dynamic> staff) async {
    final staffId = staff['id'] as int;
    final oldRole = (staff['role'] ?? '').toString();
    final newRole = (staff['newRole'] ?? '').toString();

    if (oldRole == newRole) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No changes made to staff role.'),
        ),
      );
      return;
    }

    setState(() {
      _savingStaffId = staffId;
    });

    try {
      final db = await DatabaseHelper.instance.database;

      final updatedRows = await db.update(
        DatabaseTables.staffTable,
        {
          'role': newRole,
        },
        where: 'id = ?',
        whereArgs: [staffId],
      );

      if (!mounted) return;

      if (updatedRows > 0) {
        setState(() {
          staff['role'] = newRole;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${staff['name']} role updated to $newRole.',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Staff member not found.'),
            backgroundColor: AppColors.error,
          ),
        );

        await _loadStaff();
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating staff role: $e'),
          backgroundColor: AppColors.error,
        ),
      );

      debugPrint('Error updating staff role: $e');
    } finally {
      if (mounted) {
        setState(() {
          _savingStaffId = null;
        });
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Assign Staff Roles',
          style: TextStyle(
            color: AppColors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppColors.primary,
        iconTheme: const IconThemeData(color: AppColors.white),
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _loadStaff,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildSearchField(),
            Expanded(
              child: _buildStaffList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Manage Staff Permissions',
            style: TextStyle(
              color: AppColors.white,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Select a staff member and assign the appropriate role.',
            style: TextStyle(
              color: AppColors.white.withValues(alpha: 0.8),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Icon(
                Icons.people_alt_outlined,
                color: AppColors.secondary,
                size: 25,
              ),
              const SizedBox(width: 10),
              Text(
                _isLoading
                    ? 'Loading staff members...'
                    : '${_staffMembers.length} Staff Members',
                style: const TextStyle(
                  color: AppColors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: TextField(
        controller: _searchController,
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
          });
        },
        decoration: InputDecoration(
          hintText: 'Search staff by name or role...',
          prefixIcon: const Icon(
            Icons.search,
            color: AppColors.primary,
          ),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _searchQuery = '';
                    });
                  },
                )
              : null,
          filled: true,
          fillColor: AppColors.warmSand.withValues(alpha: 0.35),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(
              color: AppColors.primary,
              width: 1.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStaffList() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppColors.primary,
        ),
      );
    }

    if (_errorMessage != null) {
      return _buildMessage(
        Icons.error_outline,
        _errorMessage!,
        buttonText: 'Try Again',
        onPressed: _loadStaff,
      );
    }

    final staff = _filteredStaff;

    if (staff.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      itemCount: staff.length,
      itemBuilder: (context, index) {
        return _buildStaffCard(staff[index]);
      },
    );
  }

  Widget _buildStaffCard(Map<String, dynamic> staff) {
    final staffId = staff['id'] as int;
    final name = (staff['name'] ?? 'N/A').toString();
    final email = (staff['email'] ?? 'N/A').toString();
    final phone = (staff['phone'] ?? 'N/A').toString();
    final currentRole = (staff['role'] ?? 'Employee').toString();

    final isSaving = _savingStaffId == staffId;

    final newRole = (staff['newRole'] ?? currentRole).toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor:
                      AppColors.primary.withValues(alpha: 0.1),
                  child: const Icon(
                    Icons.person,
                    color: AppColors.primary,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        email,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        phone,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(color: AppColors.border),
            const SizedBox(height: 10),
            const Text(
              'Current Role',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: AppColors.warmSand.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.badge_outlined,
                    size: 17,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    currentRole,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Assign New Role',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: newRole,
              isExpanded: true,
              decoration: InputDecoration(
                prefixIcon: const Icon(
                  Icons.manage_accounts_outlined,
                  color: AppColors.primary,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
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
              ),
              items: _roles.map((role) {
                return DropdownMenuItem<String>(
                  value: role,
                  child: Text(role),
                );
              }).toList(),
              onChanged: isSaving
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() {
                          staff['newRole'] = value;
                        });
                      }
                    },
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isSaving ? null : () => _saveRole(staff),
                icon: isSaving
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          color: AppColors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  isSaving ? 'Saving...' : 'Save Changes',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return _buildMessage(
      Icons.people_outline,
      _staffMembers.isEmpty
          ? 'No staff members registered yet.'
          : 'No staff members found.',
    );
  }

  Widget _buildMessage(
    IconData icon,
    String message, {
    String? buttonText,
    VoidCallback? onPressed,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 55,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (buttonText != null && onPressed != null) ...[
              const SizedBox(height: 12),
              TextButton(
                onPressed: onPressed,
                child: Text(buttonText),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
