import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Shopping List App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const ShoppingListPage(),
    );
  }
}

// Enum untuk kategori
enum ItemCategory {
  makanan('Makanan', Icons.fastfood, Colors.orange),
  minuman('Minuman', Icons.local_drink, Colors.blue),
  elektronik('Elektronik', Icons.devices, Colors.purple),
  pakaian('Pakaian', Icons.checkroom, Colors.pink),
  kesehatan('Kesehatan', Icons.medical_services, Colors.red),
  lainnya('Lainnya', Icons.category, Colors.grey);

  final String label;
  final IconData icon;
  final Color color;

  const ItemCategory(this.label, this.icon, this.color);
}

// Model Shopping Item
class ShoppingItem {
  String id;
  String name;
  int quantity;
  ItemCategory category;
  bool isPurchased;
  DateTime createdAt;

  ShoppingItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.category,
    this.isPurchased = false,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'quantity': quantity,
      'category': category.name,
      'isPurchased': isPurchased,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory ShoppingItem.fromJson(Map<String, dynamic> json) {
    return ShoppingItem(
      id: json['id'],
      name: json['name'],
      quantity: json['quantity'],
      category: ItemCategory.values.firstWhere(
            (cat) => cat.name == json['category'],
        orElse: () => ItemCategory.lainnya,
      ),
      isPurchased: json['isPurchased'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}

class ShoppingListPage extends StatefulWidget {
  const ShoppingListPage({super.key});

  @override
  State<ShoppingListPage> createState() => _ShoppingListPageState();
}

class _ShoppingListPageState extends State<ShoppingListPage> {
  List<ShoppingItem> _items = [];
  ItemCategory? _filterCategory;

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  // Load items from SharedPreferences
  Future<void> _loadItems() async {
    final prefs = await SharedPreferences.getInstance();
    final String? itemsJson = prefs.getString('shopping_items');

    if (itemsJson != null) {
      final List<dynamic> decoded = json.decode(itemsJson);
      setState(() {
        _items = decoded.map((item) => ShoppingItem.fromJson(item)).toList();
      });
    }
  }

  // Save items to SharedPreferences
  Future<void> _saveItems() async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = json.encode(_items.map((item) => item.toJson()).toList());
    await prefs.setString('shopping_items', encoded);
  }

  // Add new item
  void _addItem(String name, int quantity, ItemCategory category) {
    final newItem = ShoppingItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      quantity: quantity,
      category: category,
      createdAt: DateTime.now(),
    );

    setState(() {
      _items.insert(0, newItem);
    });
    _saveItems();
  }

  // Toggle purchased status
  void _togglePurchased(String id) {
    setState(() {
      final index = _items.indexWhere((item) => item.id == id);
      if (index != -1) {
        _items[index].isPurchased = !_items[index].isPurchased;
      }
    });
    _saveItems();
  }

  // Delete item
  void _deleteItem(String id) {
    setState(() {
      _items.removeWhere((item) => item.id == id);
    });
    _saveItems();
  }

  // Edit item
  void _editItem(String id, String newName, int newQuantity, ItemCategory newCategory) {
    setState(() {
      final index = _items.indexWhere((item) => item.id == id);
      if (index != -1) {
        _items[index].name = newName;
        _items[index].quantity = newQuantity;
        _items[index].category = newCategory;
      }
    });
    _saveItems();
  }

  // Get filtered items
  List<ShoppingItem> get _filteredItems {
    if (_filterCategory != null) {
      return _items.where((item) => item.category == _filterCategory).toList();
    }
    return _items;
  }

  // Show add/edit dialog
  void _showItemDialog({ShoppingItem? item}) {
    final isEditing = item != null;
    final nameController = TextEditingController(text: item?.name ?? '');
    final quantityController = TextEditingController(
      text: item?.quantity.toString() ?? '1',
    );
    ItemCategory selectedCategory = item?.category ?? ItemCategory.makanan;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(isEditing ? 'Edit Item' : 'Tambah Item Baru'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nama Item',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.shopping_basket),
                  ),
                  autofocus: true,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: quantityController,
                  decoration: const InputDecoration(
                    labelText: 'Jumlah',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.numbers),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<ItemCategory>(
                  value: selectedCategory,
                  decoration: const InputDecoration(
                    labelText: 'Kategori',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.category),
                  ),
                  items: ItemCategory.values.map((category) {
                    return DropdownMenuItem(
                      value: category,
                      child: Row(
                        children: [
                          Icon(category.icon, color: category.color, size: 20),
                          const SizedBox(width: 8),
                          Text(category.label),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() {
                        selectedCategory = value;
                      });
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                if (nameController.text.isNotEmpty) {
                  final quantity = int.tryParse(quantityController.text) ?? 1;
                  if (isEditing) {
                    _editItem(item.id, nameController.text, quantity, selectedCategory);
                  } else {
                    _addItem(nameController.text, quantity, selectedCategory);
                  }
                  Navigator.pop(context);
                }
              },
              child: Text(isEditing ? 'Simpan' : 'Tambah'),
            ),
          ],
        ),
      ),
    );
  }

  // Show delete confirmation
  void _showDeleteDialog(ShoppingItem item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Item'),
        content: Text('Apakah Anda yakin ingin menghapus "${item.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              _deleteItem(item.id);
              Navigator.pop(context);
            },
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  // Clear all purchased items
  void _clearPurchasedItems() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Item yang Sudah Dibeli'),
        content: const Text('Hapus semua item yang sudah dibeli?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              setState(() {
                _items.removeWhere((item) => item.isPurchased);
              });
              _saveItems();
              Navigator.pop(context);
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredItems = _filteredItems;
    final purchasedCount = _items.where((item) => item.isPurchased).length;
    final unpurchasedCount = _items.length - purchasedCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Belanja'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            onPressed: purchasedCount > 0 ? _clearPurchasedItems : null,
            tooltip: 'Hapus item yang sudah dibeli',
          ),
        ],
      ),
      body: Column(
        children: [
          // Statistics Card
          Card(
            margin: const EdgeInsets.all(16),
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem(
                    context,
                    Icons.shopping_cart,
                    'Total',
                    _items.length.toString(),
                    Colors.teal,
                  ),
                  _buildStatItem(
                    context,
                    Icons.check_circle,
                    'Dibeli',
                    purchasedCount.toString(),
                    Colors.green,
                  ),
                  _buildStatItem(
                    context,
                    Icons.pending,
                    'Belum',
                    unpurchasedCount.toString(),
                    Colors.orange,
                  ),
                ],
              ),
            ),
          ),

          // Category Filter Chips
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: const Text('Semua'),
                    selected: _filterCategory == null,
                    onSelected: (selected) {
                      setState(() {
                        _filterCategory = null;
                      });
                    },
                  ),
                ),
                ...ItemCategory.values.map((category) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      avatar: Icon(
                        category.icon,
                        size: 18,
                        color: _filterCategory == category
                            ? Colors.white
                            : category.color,
                      ),
                      label: Text(category.label),
                      selected: _filterCategory == category,
                      selectedColor: category.color,
                      onSelected: (selected) {
                        setState(() {
                          _filterCategory = selected ? category : null;
                        });
                      },
                    ),
                  );
                }),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Shopping List
          Expanded(
            child: filteredItems.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _filterCategory != null
                        ? Icons.search_off
                        : Icons.shopping_bag_outlined,
                    size: 80,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _filterCategory != null
                        ? 'Tidak ada item di kategori ini'
                        : 'Daftar belanja kosong\nTambah item dengan tombol +',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: filteredItems.length,
              itemBuilder: (context, index) {
                final item = filteredItems[index];
                return _buildShoppingItem(item);
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showItemDialog(),
        icon: const Icon(Icons.add_shopping_cart),
        label: const Text('Tambah Item'),
      ),
    );
  }

  Widget _buildStatItem(
      BuildContext context,
      IconData icon,
      String label,
      String value,
      Color color,
      ) {
    return Column(
      children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(height: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _buildShoppingItem(ShoppingItem item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: item.isPurchased ? 0 : 1,
      color: item.isPurchased ? Colors.grey[100] : null,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: Checkbox(
          value: item.isPurchased,
          onChanged: (_) => _togglePurchased(item.id),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                item.name,
                style: TextStyle(
                  decoration: item.isPurchased ? TextDecoration.lineThrough : null,
                  fontWeight: FontWeight.w500,
                  color: item.isPurchased ? Colors.grey : null,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: item.isPurchased
                    ? Colors.grey[300]
                    : item.category.color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'x${item.quantity}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: item.isPurchased ? Colors.grey : item.category.color,
                ),
              ),
            ),
          ],
        ),
        subtitle: Row(
          children: [
            Icon(
              item.category.icon,
              size: 14,
              color: item.isPurchased ? Colors.grey : item.category.color,
            ),
            const SizedBox(width: 4),
            Text(
              item.category.label,
              style: TextStyle(
                fontSize: 12,
                color: item.isPurchased ? Colors.grey : item.category.color,
              ),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit, size: 20),
              onPressed: () => _showItemDialog(item: item),
              color: Colors.blue,
            ),
            IconButton(
              icon: const Icon(Icons.delete, size: 20),
              onPressed: () => _showDeleteDialog(item),
              color: Colors.red,
            ),
          ],
        ),
      ),
    );
  }
}