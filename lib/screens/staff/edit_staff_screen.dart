
import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';

class EditStaffScreen extends StatefulWidget {
  const EditStaffScreen({super.key});

  @override
  State<EditStaffScreen> createState() => _EditStaffScreenState();
}

class _EditStaffScreenState extends State<EditStaffScreen> {
  final TextEditingController _searchController = TextEditingController();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  final List<String> roles = [
    'Manager',
    'Cashier',
    'Storekeeper',
    'Employee',
  ];

  String selectedRole = 'Employee';

  int? selectedStaffIndex;

  final List<Map<String, String>> staffMembers = [
    {
      'name': 'Ali Ahmed',
      'phone': '03001234567',
      'email': 'ali@gmail.com',
      'address': 'Gujranwala, Pakistan',
      'role': 'Manager',
    },
    {
      'name': 'Usman Khan',
      'phone': '03111234567',
      'email': 'usman@gmail.com',
      'address': 'Lahore, Pakistan',
      'role': 'Cashier',
    },
    {
      'name': 'Hassan Raza',
      'phone': '03221234567',
      'email': 'hassan@gmail.com',
      'address': 'Gujrat, Pakistan',
      'role': 'Storekeeper',
    },
  ];

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  List<int> get filteredStaffIndexes {
    final query = _searchController.text.toLowerCase().trim();

    return List.generate(staffMembers.length, (index) => index)
        .where((index) {
      final staff = staffMembers[index];

      return staff['name']!.toLowerCase().contains(query) ||
          staff['role']!.toLowerCase().contains(query) ||
          staff['phone']!.toLowerCase().contains(query);
    }).toList();
  }

  void _selectStaff(int index) {
    final staff = staffMembers[index];

    setState(() {
      selectedStaffIndex = index;
      _nameController.text = staff['name']!;
      _phoneController.text = staff['phone']!;
      _emailController.text = staff['email']!;
      _addressController.text = staff['address']!;
      selectedRole = staff['role']!;
    });
  }

  void _saveChanges() {
    if (selectedStaffIndex == null) return;

    if (_nameController.text.trim().isEmpty ||
        _phoneController.text.trim().isEmpty ||
        _emailController.text.trim().isEmpty ||
        _addressController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in all fields.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
        .hasMatch(_emailController.text.trim())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid email address.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() {
      staffMembers[selectedStaffIndex!] = {
        'name': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'email': _emailController.text.trim(),
        'address': _addressController.text.trim(),
        'role': selectedRole,
      };
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Staff details updated successfully!'),
        backgroundColor: AppColors.success,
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
        title: const Text(
          'Edit Staff Details',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 22),
            const Text(
              'Select Staff Member',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _buildSearchField(),
            const SizedBox(height: 12),
            _buildStaffList(),
            if (selectedStaffIndex != null) ...[
              const SizedBox(height: 25),
              _buildEditForm(),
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
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.edit_note_rounded,
            color: AppColors.secondary,
            size: 48,
          ),
          SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Update Staff Information',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Select a staff member to edit their details.',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: 'Search by name, phone or role...',
        hintStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 12,
        ),
        prefixIcon: const Icon(
          Icons.search,
          color: AppColors.primary,
        ),
        filled: true,
        fillColor: AppColors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
      ),
    );
  }

  
Widget _buildStaffList() {
  final indexes = filteredStaffIndexes;

  if (indexes.isEmpty) {
    return const Padding(
      padding: EdgeInsets.all(25),
      child: Center(
        child: Text(
          'No staff members found.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      ),
    );
  }

  return Column(
    children: indexes.map((index) {
      final staff = staffMembers[index];
      final isSelected = selectedStaffIndex == index;

      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : AppColors.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            onTap: () => _selectStaff(index),
            leading: CircleAvatar(
              backgroundColor: AppColors.warmSand,
              child: Text(
                staff['name']![0].toUpperCase(),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            title: Text(
              staff['name']!,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Text(
              staff['role']!,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
            trailing: Icon(
              isSelected
                  ? Icons.check_circle
                  : Icons.edit_outlined,
              color: AppColors.primary,
            ),
          ),
        ),
      );
    }).toList(),
  );
}

  Widget _buildEditForm() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Edit Information',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          _buildLabel('Full Name'),
          _buildField(_nameController, 'Enter full name', Icons.person_outline),
          const SizedBox(height: 16),
          _buildLabel('Phone Number'),
          _buildField(
            _phoneController,
            'Enter phone number',
            Icons.phone_outlined,
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 16),
          _buildLabel('Email Address'),
          _buildField(
            _emailController,
            'Enter email address',
            Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 16),
          _buildLabel('Staff Role'),
          DropdownButtonFormField<String>(
            value: selectedRole,
            decoration: _inputDecoration(Icons.badge_outlined),
            items: roles.map((role) {
              return DropdownMenuItem(
                value: role,
                child: Text(role),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => selectedRole = value);
              }
            },
          ),
          const SizedBox(height: 16),
          _buildLabel('Address'),
          TextFormField(
            controller: _addressController,
            maxLines: 3,
            decoration: _inputDecoration(Icons.location_on_outlined).copyWith(
              hintText: 'Enter address',
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _saveChanges,
              icon: const Icon(Icons.save_outlined),
              label: const Text(
                'Save Changes',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildField(
    TextEditingController controller,
    String hint,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: _inputDecoration(icon).copyWith(hintText: hint),
    );
  }

  InputDecoration _inputDecoration(IconData icon) {
    return InputDecoration(
      prefixIcon: Icon(icon, color: AppColors.primary, size: 21),
      filled: true,
      fillColor: AppColors.background,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 15,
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
        borderSide: const BorderSide(color: AppColors.primary),
      ),
    );
  }
}
