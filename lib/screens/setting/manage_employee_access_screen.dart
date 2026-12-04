import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';

class ManageEmployeeAccessScreen extends StatefulWidget {
  const ManageEmployeeAccessScreen({super.key});

  @override
  State<ManageEmployeeAccessScreen> createState() =>
      _ManageEmployeeAccessScreenState();
}

class _ManageEmployeeAccessScreenState
    extends State<ManageEmployeeAccessScreen> {
  // Sample employees
  final List<Map<String, dynamic>> _employees = [
    {
      'name': 'Ali Ahmed',
      'role': 'Manager',
      'permissions': {
        'Delete Products': false,
        'Edit Staff Details': false,
        'Assign Staff Roles': false,
        'Change Store Settings': false,
      },
    },
    {
      'name': 'Usman Khan',
      'role': 'Cashier',
      'permissions': {
        'Delete Products': false,
        'Edit Staff Details': false,
        'Assign Staff Roles': false,
        'Change Store Settings': false,
      },
    },
    {
      'name': 'Hassan Raza',
      'role': 'Storekeeper',
      'permissions': {
        'Delete Products': false,
        'Edit Staff Details': false,
        'Assign Staff Roles': false,
        'Change Store Settings': false,
      },
    },
    {
      'name': 'Ahmed Ali',
      'role': 'Employee',
      'permissions': {
        'Delete Products': false,
        'Edit Staff Details': false,
        'Assign Staff Roles': false,
        'Change Store Settings': false,
      },
    },
  ];

  int? _selectedEmployeeIndex;

  final List<Map<String, dynamic>> _permissionItems = [
    {
      'title': 'Delete Products',
      'subtitle': 'Allow employee to delete products',
      'icon': Icons.delete_outline,
    },
    {
      'title': 'Edit Staff Details',
      'subtitle': 'Allow employee to edit staff information',
      'icon': Icons.edit_note,
    },
    {
      'title': 'Assign Staff Roles',
      'subtitle': 'Allow employee to assign roles',
      'icon': Icons.admin_panel_settings_outlined,
    },
    {
      'title': 'Change Store Settings',
      'subtitle': 'Allow employee to change store settings',
      'icon': Icons.settings_outlined,
    },
  ];

  void _selectEmployee(int index) {
    setState(() {
      _selectedEmployeeIndex =
          _selectedEmployeeIndex == index ? null : index;
    });
  }

  void _updatePermission(String permission, bool value) {
    if (_selectedEmployeeIndex == null) return;

    setState(() {
      _employees[_selectedEmployeeIndex!]['permissions']
          [permission] = value;
    });
  }

  void _savePermissions() {
    if (_selectedEmployeeIndex == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Employee permissions saved successfully!'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Manage Employee Access',
          style: TextStyle(
            color: AppColors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppColors.primary,
        iconTheme: const IconThemeData(
          color: AppColors.white,
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),

            const SizedBox(height: 22),

            const Text(
              'Employee List',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),

            const SizedBox(height: 5),

            const Text(
              'Select an employee to manage permissions.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),

            const SizedBox(height: 15),

            ...List.generate(
              _employees.length,
              (index) => _buildEmployeeCard(index),
            ),

            if (_selectedEmployeeIndex != null) ...[
              const SizedBox(height: 22),
              _buildPermissionsSection(),
            ],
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
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        children: [
          CircleAvatar(
            radius: 27,
            backgroundColor: AppColors.white,
            child: Icon(
              Icons.security,
              size: 29,
              color: AppColors.primary,
            ),
          ),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Employee Permissions',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Control access to sensitive actions',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmployeeCard(int index) {
    final employee = _employees[index];
    final isSelected = _selectedEmployeeIndex == index;

    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSelected
              ? AppColors.primary
              : AppColors.border,
          width: isSelected ? 1.8 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _selectEmployee(index),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 23,
                  backgroundColor: AppColors.warmSand,
                  child: Text(
                    employee['name']
                        .toString()
                        .substring(0, 1)
                        .toUpperCase(),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),

                const SizedBox(width: 13),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        employee['name'],
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        employee['role'],
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),

                Icon(
                  isSelected
                      ? Icons.keyboard_arrow_up
                      : Icons.arrow_forward_ios,
                  size: isSelected ? 24 : 16,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPermissionsSection() {
    final employee = _employees[_selectedEmployeeIndex!];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Sensitive Action Permissions',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            'Manage access for ${employee['name']}',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 16),

          ..._permissionItems.map((item) {
            final String title = item['title'];
            final bool isEnabled =
                employee['permissions'][title] as bool;

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Icon(
                    item['icon'],
                    color: AppColors.primary,
                    size: 24,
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
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item['subtitle'],
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Switch(
                    value: isEnabled,
                    activeThumbColor: AppColors.primary,
                    onChanged: (value) {
                      _updatePermission(title, value);
                    },
                  ),
                ],
              ),
            );
          }),

          const SizedBox(height: 8),

          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _savePermissions,
              icon: const Icon(Icons.save_outlined),
              label: const Text(
                'Save Permissions',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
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
}