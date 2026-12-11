import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../database/database_helper.dart';
import '../../database/database_tables.dart';
import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';

import 'package:file_saver/file_saver.dart';

class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  String? _lastBackupDate;
  String? _lastBackupTime;

  bool _isBackupCreated = false;
  bool _isProcessing = false;

  final List<Map<String, String>> _backupHistory = [];

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String _formatTime(DateTime date) {
    return '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  void _showMessage(String message, Color color) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  // CREATE BACKUP
  Future<void> _createBackup() async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      final db = await DatabaseHelper.instance.database;

      // Read all application data from SQLite.
      final products = await db.query(DatabaseTables.productsTable);
      final categories = await db.query(DatabaseTables.categoriesTable);
      final staff = await db.query(DatabaseTables.staffTable);
      final permissions = await db.query(DatabaseTables.permissionsTable);
      final movements = await db.query(DatabaseTables.stockMovementsTable);
      final storeInformation = await db.query(DatabaseTables.storeTable);

      final now = DateTime.now();

      // Prepare backup JSON.
      final backupData = {
        'app': 'stock_management',
        'backupVersion': 1,
        'createdAt': now.toIso8601String(),
        'data': {
          DatabaseTables.productsTable: products,
          DatabaseTables.categoriesTable: categories,
          DatabaseTables.staffTable: staff,
          DatabaseTables.permissionsTable: permissions,
          DatabaseTables.stockMovementsTable: movements,
          DatabaseTables.storeTable: storeInformation,
          DatabaseTables.usersTable: <Map<String, Object?>>[],
        },
      };

      final jsonString = const JsonEncoder.withIndent('  ').convert(backupData);

      final bytes = Uint8List.fromList(utf8.encode(jsonString));

      final fileName =
          'stockease_backup_'
          '${now.year}${now.month.toString().padLeft(2, '0')}'
          '${now.day.toString().padLeft(2, '0')}_'
          '${now.hour.toString().padLeft(2, '0')}'
          '${now.minute.toString().padLeft(2, '0')}.json';

      await FileSaver.instance.saveToDownloads(
        name: fileName.replaceAll('.json', ''),
        bytes: bytes,
        fileExtension: 'json',
        mimeType: MimeType.custom,
        customMimeType: 'application/json',
      );

      final date = _formatDate(now);
      final time = _formatTime(now);

      if (!mounted) return;

      setState(() {
        _lastBackupDate = date;
        _lastBackupTime = time;
        _isBackupCreated = true;

        _backupHistory.insert(0, {
          'date': date,
          'time': time,
          'name': 'Backup ${_backupHistory.length + 1}',
        });
      });

      _showMessage('Backup file created successfully!', AppColors.success);
    } catch (e) {
      _showMessage('Backup failed: $e', AppColors.error);
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  // RESTORE BACKUP
  Future<void> _restoreBackup() async {
    if (_isProcessing) return;

    try {
      // Select an existing JSON backup file.
      final selectedFile = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (selectedFile == null) {
        return;
      }

      final fileBytes = await selectedFile.readAsBytes();

      final decodedData = jsonDecode(utf8.decode(fileBytes));

      // Validate backup format.
      if (decodedData is! Map<String, dynamic> ||
          decodedData['app'] != 'stock_management' ||
          decodedData['backupVersion'] != 1 ||
          decodedData['data'] is! Map<String, dynamic>) {
        _showMessage('Invalid backup file.', AppColors.error);
        return;
      }

      final data = decodedData['data'] as Map<String, dynamic>;

      final requiredTables = [
        DatabaseTables.productsTable,
        DatabaseTables.categoriesTable,
        DatabaseTables.staffTable,
        DatabaseTables.permissionsTable,
        DatabaseTables.stockMovementsTable,
        DatabaseTables.storeTable,
      ];

      // Check that all required tables are present.
      for (final table in requiredTables) {
        if (data[table] is! List) {
          _showMessage(
            'Backup file is incomplete or damaged.',
            AppColors.error,
          );
          return;
        }

        for (final record in data[table] as List) {
          if (record is! Map) {
            _showMessage(
              'Backup file contains invalid records.',
              AppColors.error,
            );
            return;
          }
        }
      }

      if (!mounted) return;

      // Ask for confirmation before replacing existing data.
      final shouldRestore = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Restore Backup'),
            content: const Text(
              'Are you sure you want to restore this backup?\n\n'
              'Your current products, staff, stock records, '
              'store information and account data will be '
              'replaced by the selected backup data.',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext, false);
                },
                child: const Text(
                  'Cancel',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(dialogContext, true);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                ),
                child: const Text('Restore'),
              ),
            ],
          );
        },
      );

      if (shouldRestore != true) return;

      setState(() {
        _isProcessing = true;
      });

      final db = await DatabaseHelper.instance.database;

      // Restore all tables in one transaction.
      await db.transaction((transaction) async {
        // Delete child records before parent records.
        await transaction.delete(DatabaseTables.stockMovementsTable);
        await transaction.delete(DatabaseTables.permissionsTable);
        await transaction.delete(DatabaseTables.productsTable);
        await transaction.delete(DatabaseTables.categoriesTable);
        await transaction.delete(DatabaseTables.staffTable);
        await transaction.delete(DatabaseTables.storeTable);

        // Insert parent records before child records.
        final insertionOrder = [
          DatabaseTables.categoriesTable,
          DatabaseTables.productsTable,
          DatabaseTables.staffTable,
          DatabaseTables.permissionsTable,
          DatabaseTables.stockMovementsTable,
          DatabaseTables.storeTable,
        ];

        for (final table in insertionOrder) {
          final records = data[table] as List;

          for (final record in records) {
            final values = Map<String, Object?>.from(record as Map);
            if (table == DatabaseTables.productsTable) {
              values['unit'] =
                  values['unit']?.toString().trim().isNotEmpty == true
                  ? values['unit']
                  : 'pcs';

              if (values['categoryId'] == null) {
                final categoryName = values['category']?.toString().trim();
                if (categoryName == null || categoryName.isEmpty) {
                  throw const FormatException(
                    'Backup product is missing its category.',
                  );
                }
                var matchingCategories = await transaction.query(
                  DatabaseTables.categoriesTable,
                  columns: ['id'],
                  where: 'name = ?',
                  whereArgs: [categoryName],
                  limit: 1,
                );
                if (matchingCategories.isEmpty) {
                  final categoryId = await transaction.insert(
                    DatabaseTables.categoriesTable,
                    {'name': categoryName},
                    conflictAlgorithm: ConflictAlgorithm.ignore,
                  );
                  matchingCategories = await transaction.query(
                    DatabaseTables.categoriesTable,
                    columns: ['id'],
                    where: 'name = ?',
                    whereArgs: [categoryName],
                    limit: 1,
                  );
                  if (matchingCategories.isEmpty) {
                    throw StateError(
                      'Unable to restore category "$categoryName" ($categoryId).',
                    );
                  }
                }
                values['categoryId'] = matchingCategories.first['id'];
              }
            }

            await transaction.insert(
              table,
              values,
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        }
      });

      // Clear the remembered login session because account
      // information may have changed during restoration.
      await AuthService().logout();

      if (!mounted) return;

      setState(() {
        _lastBackupDate = null;
        _lastBackupTime = null;
        _isBackupCreated = false;
        _backupHistory.clear();
      });

      _showMessage(
        'Backup restored successfully! Please log in again.',
        AppColors.success,
      );

      // Clear the remembered email as an additional safeguard.
      final preferences = await SharedPreferences.getInstance();
      await preferences.remove('authRememberedEmail');
    } catch (e) {
      _showMessage('Restore failed: $e', AppColors.error);
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Backup & Restore',
          style: TextStyle(color: AppColors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.primary,
        iconTheme: const IconThemeData(color: AppColors.white),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),

                const SizedBox(height: 14),

                _buildLastBackupCard(),

                const SizedBox(height: 14),

                const Text(
                  'Backup & Restore',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),

                const SizedBox(height: 14),

                _buildBackupCard(),

                const SizedBox(height: 14),

                _buildRestoreCard(),

                const SizedBox(height: 14),

                const Text(
                  'Backup History',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),

                const SizedBox(height: 12),

                _buildBackupHistory(),
              ],
            ),
          ),

          if (_isProcessing)
            Container(
              color: Colors.black.withValues(alpha: 0.25),
              child: const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: AppColors.white,
            child: Icon(
              Icons.cloud_sync_outlined,
              size: 30,
              color: AppColors.primary,
            ),
          ),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Protect Your Store Data',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Create backups and restore your data',
                  style: TextStyle(color: AppColors.white, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLastBackupCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warmSand,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.history, color: AppColors.primary, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Last Backup',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _isBackupCreated
                      ? '$_lastBackupDate at $_lastBackupTime'
                      : 'No backup created yet',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            _isBackupCreated ? Icons.check_circle : Icons.info_outline,
            color: _isBackupCreated
                ? AppColors.success
                : AppColors.textSecondary,
            size: 25,
          ),
        ],
      ),
    );
  }

  Widget _buildBackupCard() {
    return _actionCard(
      icon: Icons.backup_outlined,
      title: 'Create Backup',
      description:
          'Create a backup copy of your store information and inventory data.',
      buttonText: 'Create Backup',
      onPressed: _createBackup,
    );
  }

  Widget _buildRestoreCard() {
    return _actionCard(
      icon: Icons.restore,
      title: 'Restore Backup',
      description:
          'Restore your store data from a previously created backup file.',
      buttonText: 'Restore Backup',
      onPressed: _restoreBackup,
    );
  }

  Widget _actionCard({
    required IconData icon,
    required String title,
    required String description,
    required String buttonText,
    required VoidCallback onPressed,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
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
              CircleAvatar(
                radius: 23,
                backgroundColor: AppColors.warmSand,
                child: Icon(icon, color: AppColors.primary, size: 25),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Text(
            description,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 12),

          SizedBox(
            width: double.infinity,
            height: 45,
            child: ElevatedButton.icon(
              onPressed: _isProcessing ? null : onPressed,
              icon: Icon(icon, size: 19),
              label: Text(
                buttonText,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackupHistory() {
    if (_backupHistory.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: const Column(
          children: [
            Icon(
              Icons.folder_open_outlined,
              size: 45,
              color: AppColors.textSecondary,
            ),
            SizedBox(height: 10),
            Text(
              'No backup history available',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: _backupHistory.map((backup) {
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.insert_drive_file_outlined,
                color: AppColors.primary,
                size: 27,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      backup['name']!,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${backup['date']} • ${backup['time']}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.check_circle_outline, color: AppColors.success),
            ],
          ),
        );
      }).toList(),
    );
  }
}
