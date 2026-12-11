import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../services/stock_service.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  late final TextEditingController searchController;

  final StockServices stockServices = StockServices();

  String selectedCategory = 'All';
  String selectedStatus = 'Active';

  final List<String> categories = ['All'];
  final List<Map<String, dynamic>> products = [];

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    searchController = TextEditingController();
    _loadData();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // GET GODOWN QUANTITY

  int _getGodownQuantity(Map<String, dynamic> product) {
    return (product['quantity'] as num?)?.toInt() ?? 0;
  }

  // GET SHOP QUANTITY

  int _getShopQuantity(Map<String, dynamic> product) {
    return (product['shopQuantity'] as num?)?.toInt() ?? 0;
  }

  // LOAD DATABASE DATA

  Future<void> _loadData() async {
    try {
      await _initializeDefaultCategories();

      // Load remaining products from database.
      final loadedProducts = await stockServices.getProducts();

      final loadedCategories = await stockServices.getCategories();

      if (!mounted) return;

      setState(() {
        products
          ..clear()
          ..addAll(
            loadedProducts.map((product) {
              return {
                ...product,
                'archived': product['isArchived'] == 1,
                'shopQuantity': product['shopQuantity'] ?? 0,
              };
            }),
          );

        categories
          ..clear()
          ..add('All')
          ..addAll(loadedCategories);

        if (!categories.contains(selectedCategory)) {
          selectedCategory = 'All';
        }

        isLoading = false;
      });
    } catch (e) {
      debugPrint('Products loading error: $e');

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      _showMessage('Unable to load products.');
    }
  }

  // INITIALIZE DEFAULT CATEGORIES

  Future<void> _initializeDefaultCategories() async {
    final existingCategories = await stockServices.getCategories();

    if (existingCategories.isEmpty) {
      const defaultCategories = [
        'Accessories',
        'Gadgets',
        'Computer',
        'Electronics',
      ];

      for (final category in defaultCategories) {
        await stockServices.addCategory(category);
      }
    }
  }

  // ADD DEFAULT PRODUCTS

  // FILTERED PRODUCTS

  List<Map<String, dynamic>> get filteredProducts {
    final query = searchController.text.toLowerCase();

    return products.where((product) {
      final name = product['name'].toString().toLowerCase();
      final category = product['category'].toString().toLowerCase();

      final matchesSearch = name.contains(query) || category.contains(query);

      final matchesCategory =
          selectedCategory == 'All' || product['category'] == selectedCategory;

      final isArchived = product['archived'] == true;

      final matchesStatus =
          selectedStatus == 'All' ||
          (selectedStatus == 'Active' && !isArchived) ||
          (selectedStatus == 'Archived' && isArchived);

      return matchesSearch && matchesCategory && matchesStatus;
    }).toList();
  }

  // SUMMARY COUNTS

  List<Map<String, dynamic>> get activeProducts =>
      products.where((p) => p['archived'] != true).toList();

  int get totalProducts => activeProducts.length;

  // In Stock count is based on remaining Godown quantity.
  int get inStockCount =>
      activeProducts.where((p) => _getGodownQuantity(p) > 0).length;

  int get outOfStockCount =>
      activeProducts.where((p) => _getGodownQuantity(p) == 0).length;

  int get archivedCount => products.where((p) => p['archived'] == true).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
        elevation: 0,
        title: const Text(
          'Products',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSummaryCards(),
              const SizedBox(height: 16),
              _buildSearchBar(),
              const SizedBox(height: 14),
              _buildStatusFilters(),
              const SizedBox(height: 12),
              _buildCategoryHeader(),
              const SizedBox(height: 12),
              _buildCategoryFilters(),
              const SizedBox(height: 14),
              _buildProductsHeader(),
              const SizedBox(height: 10),
              _buildProductsList(),
            ],
          ),
        ),
      ),
    );
  }

  // SUMMARY CARDS

  Widget _buildSummaryCards() {
    return Row(
      children: [
        Expanded(
          child: _buildSummaryCard(
            title: 'Total Products',
            value: '$totalProducts',
            icon: Icons.inventory_2_outlined,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildSummaryCard(
            title: 'In Stock',
            value: '$inStockCount',
            icon: Icons.check_circle_outline,
            color: AppColors.success,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildSummaryCard(
            title: 'Out of Stock',
            value: '$outOfStockCount',
            icon: Icons.warning_amber_rounded,
            color: AppColors.error,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(17),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            maxLines: 2,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // SEARCH

  Widget _buildSearchBar() {
    return Container(
      height: 55,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: TextField(
        controller: searchController,
        onChanged: (_) => setState(() {}),
        decoration: const InputDecoration(
          hintText: 'Search products...',
          hintStyle: TextStyle(color: AppColors.textSecondary, fontSize: 14),
          prefixIcon: Icon(Icons.search, color: AppColors.textSecondary),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 17),
        ),
      ),
    );
  }

  // STATUS FILTERS

  Widget _buildStatusFilters() {
    final filters = ['Active', 'Archived', 'All'];

    return Wrap(
      spacing: 9,
      children: filters.map((filter) {
        final selected = selectedStatus == filter;

        return ChoiceChip(
          label: Text(filter),
          selected: selected,
          selectedColor: AppColors.warmSand,
          backgroundColor: AppColors.white,
          labelStyle: TextStyle(
            color: selected ? AppColors.primary : AppColors.textSecondary,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
          ),
          onSelected: (_) {
            setState(() {
              selectedStatus = filter;
            });
          },
        );
      }).toList(),
    );
  }

  // CATEGORY MANAGEMENT

  Widget _buildCategoryHeader() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Categories',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        TextButton.icon(
          onPressed: _manageCategories,
          icon: const Icon(Icons.settings_outlined, size: 17),
          label: const Text('Manage'),
          style: TextButton.styleFrom(foregroundColor: AppColors.primary),
        ),
      ],
    );
  }

  Widget _buildCategoryFilters() {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 9),
        itemBuilder: (context, index) {
          final category = categories[index];
          final selected = selectedCategory == category;

          return GestureDetector(
            onTap: () {
              setState(() {
                selectedCategory = category;
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : AppColors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.border,
                ),
              ),
              child: Text(
                category,
                style: TextStyle(
                  color: selected ? AppColors.white : AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // PRODUCTS HEADER

  Widget _buildProductsHeader() {
    return Row(
      children: [
        Expanded(
          child: Text(
            selectedStatus == 'Archived'
                ? 'Archived Products'
                : selectedStatus == 'Active'
                ? 'Active Products'
                : 'All Products',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
        ),
        Text(
          '${filteredProducts.length} items',
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          onPressed: _addProduct,
          tooltip: 'Add Product',
          style: IconButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: const Icon(Icons.add, size: 22),
        ),
      ],
    );
  }

  // PRODUCTS LIST

  Widget _buildProductsList() {
    if (isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(35),
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    final items = filteredProducts;

    if (items.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(35),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Column(
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 45,
              color: AppColors.textSecondary,
            ),
            SizedBox(height: 12),
            Text(
              'No products found',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 15),
            ),
          ],
        ),
      );
    }

    return Column(
      children: items.map((product) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 13),
          child: _buildProductCard(product),
        );
      }).toList(),
    );
  }

  // PRODUCT CARD

  Widget _buildProductCard(Map<String, dynamic> product) {
    final bool archived = product['archived'] == true;

    // Products screen displays remaining Godown stock.
    final int godownQuantity = _getGodownQuantity(product);

    final bool inStock = godownQuantity > 0;

    final Color statusColor = archived
        ? AppColors.textSecondary
        : inStock
        ? AppColors.success
        : AppColors.error;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 60,
            width: 60,
            decoration: BoxDecoration(
              color: archived
                  ? AppColors.warmSand
                  : inStock
                  ? AppColors.warmSand
                  : AppColors.error.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.inventory_2_outlined,
              size: 29,
              color: archived
                  ? AppColors.textSecondary
                  : inStock
                  ? AppColors.primary
                  : AppColors.error,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product['name'].toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  product['category'].toString(),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Rs. ${product['price']}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 5),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Text(
                  archived
                      ? 'Archived'
                      : inStock
                      ? 'In Stock'
                      : 'Out of stock',
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 7),
              Text(
                ' $godownQuantity ${product['unit'] ?? 'pcs'}',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Product options',
                icon: const Icon(
                  Icons.more_vert,
                  color: AppColors.textSecondary,
                ),
                onSelected: (value) {
                  switch (value) {
                    case 'details':
                      _showProductDetails(product);
                      break;
                    case 'edit':
                      _editProduct(product);
                      break;
                    case 'archive':
                      _archiveProduct(product);
                      break;
                    case 'restore':
                      _restoreProduct(product);
                      break;
                    case 'delete':
                      _deleteProduct(product);
                      break;
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'details',
                    child: Row(
                      children: [
                        Icon(Icons.visibility_outlined),
                        SizedBox(width: 10),
                        Text('View Details'),
                      ],
                    ),
                  ),
                  if (!archived)
                    const PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined),
                          SizedBox(width: 10),
                          Text('Edit Product'),
                        ],
                      ),
                    ),
                  if (!archived)
                    const PopupMenuItem(
                      value: 'archive',
                      child: Row(
                        children: [
                          Icon(Icons.archive_outlined),
                          SizedBox(width: 10),
                          Text('Archive'),
                        ],
                      ),
                    ),
                  if (archived)
                    const PopupMenuItem(
                      value: 'restore',
                      child: Row(
                        children: [
                          Icon(Icons.unarchive_outlined),
                          SizedBox(width: 10),
                          Text('Restore'),
                        ],
                      ),
                    ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, color: AppColors.error),
                        SizedBox(width: 10),
                        Text(
                          'Delete Permanently',
                          style: TextStyle(color: AppColors.error),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ADD PRODUCT

  Future<void> _addProduct() async {
    final availableCategories = categories.where((c) => c != 'All').toList();

    if (availableCategories.isEmpty) {
      _showMessage('Please add a category first.');
      return;
    }

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => ProductFormDialog(categories: availableCategories),
    );

    if (result == null || !mounted) return;

    try {
      await stockServices.addProduct(result);
      await _loadData();

      if (!mounted) return;
      _showMessage('Product added successfully!');
    } catch (e) {
      debugPrint('Add product error: $e');
      _showMessage('Unable to add product.');
    }
  }

  // EDIT PRODUCT

  Future<void> _editProduct(Map<String, dynamic> product) async {
    final availableCategories = categories.where((c) => c != 'All').toList();

    if (availableCategories.isEmpty) {
      _showMessage('Please add a category first.');
      return;
    }

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) =>
          ProductFormDialog(categories: availableCategories, product: product),
    );

    if (result == null || !mounted) return;

    try {
      await stockServices.updateProduct(product['id'] as int, result);

      await _loadData();

      if (!mounted) return;
      _showMessage('Product updated successfully!');
    } catch (e) {
      debugPrint('Update product error: $e');
      _showMessage('Unable to update product.');
    }
  }

  // PRODUCT DETAILS

  void _showProductDetails(Map<String, dynamic> product) {
    final archived = product['archived'] == true;

    final int godownQuantity = _getGodownQuantity(product);
    final int shopQuantity = _getShopQuantity(product);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Product Details',
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    height: 75,
                    width: 75,
                    decoration: BoxDecoration(
                      color: AppColors.warmSand,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.inventory_2_outlined,
                      color: AppColors.primary,
                      size: 38,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _detailRow('Product Name', product['name'].toString()),
                _detailRow('Category', product['category'].toString()),
                _detailRow('Price', 'Rs. ${product['price']}'),
                _detailRow(
                  'Godown Quantity',
                  '$godownQuantity ${product['unit'] ?? 'pcs'}',
                ),
                _detailRow(
                  'Shop Quantity',
                  '$shopQuantity ${product['unit'] ?? 'pcs'}',
                ),
                _detailRow(
                  'Minimum Stock Level',
                  '${product['minimumStock'] ?? 0} ${product['unit'] ?? 'pcs'}',
                ),
                _detailRow('Unit', product['unit']?.toString() ?? 'pcs'),
                _detailRow(
                  'Godown Stock Status',
                  godownQuantity > 0 ? 'In Stock' : 'Out of Stock',
                ),
                _detailRow('Archive Status', archived ? 'Archived' : 'Active'),
                const SizedBox(height: 8),
                const Text(
                  'Description',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  product['description']?.toString().isNotEmpty == true
                      ? product['description'].toString()
                      : 'No description available.',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'Close',
                style: TextStyle(color: AppColors.primary),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ARCHIVE PRODUCT

  Future<void> _archiveProduct(Map<String, dynamic> product) async {
    try {
      await stockServices.archiveProduct(product['id'] as int);
      await _loadData();

      if (!mounted) return;
      _showMessage('Product archived successfully!');
    } catch (e) {
      debugPrint('Archive product error: $e');
      _showMessage('Unable to archive product.');
    }
  }

  // RESTORE PRODUCT

  Future<void> _restoreProduct(Map<String, dynamic> product) async {
    try {
      await stockServices.restoreProduct(product['id'] as int);
      await _loadData();

      if (!mounted) return;
      _showMessage('Product restored successfully!');
    } catch (e) {
      debugPrint('Restore product error: $e');
      _showMessage('Unable to restore product.');
    }
  }

  // DELETE PRODUCT

  Future<void> _deleteProduct(Map<String, dynamic> product) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.white,
          title: const Text(
            'Delete Product?',
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Are you sure you want to permanently delete '
            '"${product['name']}"?',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text(
                'Cancel',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: AppColors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true || !mounted) return;

    try {
      await stockServices.deleteProduct(product['id'] as int);
      await _loadData();

      if (!mounted) return;
      _showMessage('Product deleted successfully!');
    } catch (e) {
      debugPrint('Delete product error: $e');
      _showMessage('Unable to delete product.');
    }
  }

  // MANAGE CATEGORIES

  Future<void> _manageCategories() async {
    final currentCategories = await stockServices.getCategories();

    if (!mounted) return;

    final updatedCategories = await showDialog<List<String>>(
      context: context,
      builder: (_) => CategoryManagerDialog(
        categories: currentCategories,
        usedCategories: products.map((p) => p['category'].toString()).toSet(),
      ),
    );

    if (updatedCategories == null || !mounted) return;

    try {
      for (final category in updatedCategories) {
        if (!currentCategories.contains(category)) {
          await stockServices.addCategory(category);
        }
      }

      for (final category in currentCategories) {
        if (!updatedCategories.contains(category)) {
          await stockServices.deleteCategory(category);
        }
      }

      await _loadData();

      if (!mounted) return;

      if (!categories.contains(selectedCategory)) {
        setState(() {
          selectedCategory = 'All';
        });
      }

      _showMessage('Categories updated successfully!');
    } catch (e) {
      debugPrint('Category update error: $e');
      _showMessage('Unable to update categories.');
    }
  }

  // SNACKBAR

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.primary),
    );
  }
}

// PRODUCT FORM DIALOG

class ProductFormDialog extends StatefulWidget {
  final List<String> categories;
  final Map<String, dynamic>? product;

  const ProductFormDialog({super.key, required this.categories, this.product});

  @override
  State<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController nameController;
  late final TextEditingController unitController;
  late final TextEditingController priceController;
  late final TextEditingController quantityController;
  late final TextEditingController minimumStockController;
  late final TextEditingController descriptionController;

  late String selectedCategory;

  bool get isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();

    final product = widget.product;

    nameController = TextEditingController(
      text: product?['name']?.toString() ?? '',
    );

    unitController = TextEditingController(
      text: product?['unit']?.toString() ?? '',
    );

    priceController = TextEditingController(
      text: product?['price']?.toString() ?? '',
    );

    // Quantity is intentionally left blank.
    // The hint "0" is only a placeholder, not a saved value.
    quantityController = TextEditingController();

    minimumStockController = TextEditingController(text: '');

    descriptionController = TextEditingController(
      text: product?['description']?.toString() ?? '',
    );

    final oldCategory = product?['category']?.toString();

    selectedCategory = widget.categories.contains(oldCategory)
        ? oldCategory!
        : widget.categories.first;
  }

  @override
  void dispose() {
    nameController.dispose();
    unitController.dispose();
    priceController.dispose();
    quantityController.dispose();
    minimumStockController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        isEditing ? 'Edit Product' : 'Add New Product',
        style: const TextStyle(
          color: AppColors.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildField(
                  controller: nameController,
                  label: 'Product Name',
                  icon: Icons.inventory_2_outlined,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter product name';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 15),

                DropdownButtonFormField<String>(
                  initialValue: selectedCategory,
                  isExpanded: true,
                  decoration: _decoration('Category', Icons.category_outlined),
                  items: widget.categories.map((category) {
                    return DropdownMenuItem(
                      value: category,
                      child: Text(category),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        selectedCategory = value;
                      });
                    }
                  },
                ),

                const SizedBox(height: 15),

                _buildField(
                  controller: unitController,
                  label: 'Unit (e.g. pcs, kg, L)',
                  icon: Icons.straighten_outlined,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter product unit';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 15),

                _buildField(
                  controller: priceController,
                  label: 'Price',
                  icon: Icons.payments_outlined,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) {
                    final price = double.tryParse(value ?? '');

                    if (price == null || price <= 0) {
                      return 'Enter a valid price';
                    }

                    return null;
                  },
                ),

                // INITIAL GODOWN QUANTITY
                // Only visible when adding a new product.
                if (!isEditing) ...[
                  const SizedBox(height: 15),

                  _buildField(
                    controller: quantityController,
                    label: 'Initial Warehouse Quantity',
                    icon: Icons.warehouse_outlined,
                    hint: '0',
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      // User must enter a quantity manually.
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter initial quantity';
                      }

                      final quantity = int.tryParse(value.trim());

                      if (quantity == null || quantity < 0) {
                        return 'Enter a valid quantity';
                      }

                      return null;
                    },
                  ),
                ],

                const SizedBox(height: 15),

                _buildField(
                  controller: minimumStockController,
                  label: 'Minimum Stock Level',
                  icon: Icons.warning_amber_outlined,
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return null;
                    }

                    final minimumStock = int.tryParse(value.trim());

                    if (minimumStock == null || minimumStock < 0) {
                      return 'Enter a valid minimum stock level';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 15),

                _buildField(
                  controller: descriptionController,
                  label: 'Description (Optional)',
                  icon: Icons.description_outlined,
                  maxLines: 3,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'Cancel',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.white,
          ),
          onPressed: _saveProduct,
          child: Text(isEditing ? 'Update Product' : 'Add Product'),
        ),
      ],
    );
  }

  // TEXT FORM FIELD

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator,
      decoration: _decoration(label, icon).copyWith(
        hintText: hint,
        hintStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 14,
        ),
      ),
    );
  }

  // INPUT DECORATION

  InputDecoration _decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: AppColors.primary),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }

  // SAVE PRODUCT

  void _saveProduct() {
    if (!_formKey.currentState!.validate()) return;

    final result = <String, dynamic>{
      'name': nameController.text.trim(),
      'category': selectedCategory,
      'unit': unitController.text.trim(),
      'price': double.parse(priceController.text.trim()),
      'minimumStock': int.tryParse(minimumStockController.text.trim()) ?? 0,
      'description': descriptionController.text.trim(),
    };

    // Initial quantity is sent only for a new product.
    // It will be saved as Godown quantity.
    if (!isEditing) {
      result['quantity'] = int.parse(quantityController.text.trim());
    }

    Navigator.pop(context, result);
  }
}

// CATEGORY MANAGER DIALOG

class CategoryManagerDialog extends StatefulWidget {
  final List<String> categories;
  final Set<String> usedCategories;

  const CategoryManagerDialog({
    super.key,
    required this.categories,
    required this.usedCategories,
  });

  @override
  State<CategoryManagerDialog> createState() => _CategoryManagerDialogState();
}

class _CategoryManagerDialogState extends State<CategoryManagerDialog> {
  late List<String> categoryList;
  late final TextEditingController categoryController;

  @override
  void initState() {
    super.initState();

    categoryList = List<String>.from(widget.categories);
    categoryController = TextEditingController();
  }

  @override
  void dispose() {
    categoryController.dispose();
    super.dispose();
  }

  // ADD CATEGORY

  void _addCategory() {
    final name = categoryController.text.trim();

    if (name.isEmpty) return;

    final exists = categoryList.any(
      (category) => category.toLowerCase() == name.toLowerCase(),
    );

    if (exists) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Category already exists')));
      return;
    }

    setState(() {
      categoryList.add(name);
      categoryController.clear();
    });
  }

  // REMOVE CATEGORY

  void _removeCategory(String category) {
    if (widget.usedCategories.contains(category)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This category is assigned to products and cannot be removed.',
          ),
        ),
      );
      return;
    }

    setState(() {
      categoryList.remove(category);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text(
        'Manage Categories',
        style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
      ),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: categoryController,
                    decoration: InputDecoration(
                      hintText: 'New category name',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.primary),
                      ),
                    ),
                    onSubmitted: (_) => _addCategory(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _addCategory,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                  ),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Flexible(
              child: categoryList.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'No categories available',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: categoryList.length,
                      itemBuilder: (context, index) {
                        final category = categoryList[index];

                        final inUse = widget.usedCategories.contains(category);

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.category_outlined,
                            color: AppColors.primary,
                          ),
                          title: Text(
                            category,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 14,
                            ),
                          ),
                          trailing: IconButton(
                            tooltip: inUse
                                ? 'Category is in use'
                                : 'Delete category',
                            onPressed: () => _removeCategory(category),
                            icon: Icon(
                              inUse ? Icons.lock_outline : Icons.delete_outline,
                              color: inUse
                                  ? AppColors.textSecondary
                                  : AppColors.error,
                            ),
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Categories assigned to products cannot be deleted.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, categoryList),
          child: const Text(
            'Done',
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
