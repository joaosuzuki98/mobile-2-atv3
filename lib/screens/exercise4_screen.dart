import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class Product {
  final int? id;
  final String name;
  final int quantity;

  const Product({this.id, required this.name, required this.quantity});

  factory Product.fromMap(Map<String, dynamic> map) => Product(
        id: map['id'] as int?,
        name: map['name'] as String,
        quantity: map['quantity'] as int,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'quantity': quantity,
      };

  Product copyWith({int? id, String? name, int? quantity}) => Product(
        id: id ?? this.id,
        name: name ?? this.name,
        quantity: quantity ?? this.quantity,
      );
}

class InventoryDatabase {
  static const _dbName = 'inventory.db';
  static const _table = 'products';
  static Database? _db;

  static Future<Database> get database async {
    _db ??= await _initDb();
    return _db!;
  }

  static Future<Database> _initDb() async {
    final path = p.join(await getDatabasesPath(), _dbName);
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, _) => db.execute('''
        CREATE TABLE $_table (
          id       INTEGER PRIMARY KEY AUTOINCREMENT,
          name     TEXT NOT NULL,
          quantity INTEGER NOT NULL DEFAULT 0
        )
      '''),
    );
  }

  static Future<int> insert(Product product) async {
    final db = await database;
    return db.insert(_table, product.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<List<Product>> fetchAll({String? search}) async {
    final db = await database;
    final rows = search != null && search.isNotEmpty
        ? await db.query(_table,
            where: 'name LIKE ?',
            whereArgs: ['%$search%'],
            orderBy: 'name COLLATE NOCASE ASC')
        : await db.query(_table, orderBy: 'name COLLATE NOCASE ASC');
    return rows.map(Product.fromMap).toList();
  }

  static Future<void> update(Product product) async {
    final db = await database;
    await db.update(_table, product.toMap(),
        where: 'id = ?', whereArgs: [product.id]);
  }

  static Future<void> delete(int id) async {
    final db = await database;
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }
}

class Exercise4Screen extends StatefulWidget {
  const Exercise4Screen({super.key});

  @override
  State<Exercise4Screen> createState() => _Exercise4ScreenState();
}

class _Exercise4ScreenState extends State<Exercise4Screen> {
  List<Product> _products = [];
  bool _isLoading = true;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
    _searchController.addListener(() => _load(search: _searchController.text));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({String? search}) async {
    final list = await InventoryDatabase.fetchAll(search: search);
    setState(() {
      _products = list;
      _isLoading = false;
    });
  }

  Future<void> _deleteProduct(Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir produto'),
        content: Text('Deseja excluir "${product.name}" do estoque?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancelar')),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed != true || product.id == null) return;
    await InventoryDatabase.delete(product.id!);
    _load(search: _searchController.text);
    _showSnackBar('Produto excluído.');
  }

  void _openForm({Product? editing}) {
    final nameController =
        TextEditingController(text: editing?.name ?? '');
    final qtyController =
        TextEditingController(text: editing != null ? '${editing.quantity}' : '');
    final formKey = GlobalKey<FormState>();
    bool saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                Text(
                  editing == null ? 'Novo Produto' : 'Editar Produto',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),

                TextFormField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'Nome do produto',
                    hintText: 'Ex: Arroz, Parafuso 6mm...',
                    prefixIcon: const Icon(Icons.inventory_2_outlined),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14)),
                    filled: true,
                    fillColor:
                        Theme.of(context).colorScheme.surfaceContainerLow,
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Informe o nome.';
                    if (v.trim().length < 2) return 'Nome muito curto.';
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: qtyController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: 'Quantidade',
                    hintText: 'Ex: 100',
                    prefixIcon: const Icon(Icons.numbers_rounded),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14)),
                    filled: true,
                    fillColor:
                        Theme.of(context).colorScheme.surfaceContainerLow,
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Informe a quantidade.';
                    }
                    final n = int.tryParse(v);
                    if (n == null || n < 0) return 'Quantidade inválida.';
                    return null;
                  },
                ),
                const SizedBox(height: 24),

                FilledButton.icon(
                  onPressed: saving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;
                          setSheet(() => saving = true);

                          final product = Product(
                            id: editing?.id,
                            name: nameController.text.trim(),
                            quantity: int.parse(qtyController.text.trim()),
                          );

                          if (editing == null) {
                            await InventoryDatabase.insert(product);
                            _showSnackBar('Produto cadastrado!');
                          } else {
                            await InventoryDatabase.update(product);
                            _showSnackBar('Produto atualizado!');
                          }

                          await _load(search: _searchController.text);
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        },
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    textStyle: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  icon: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.save_rounded),
                  label: Text(saving
                      ? 'Salvando...'
                      : editing == null
                          ? 'Cadastrar'
                          : 'Salvar alterações'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? Theme.of(context).colorScheme.error
            : Theme.of(context).colorScheme.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Color _stockColor(int qty) {
    if (qty == 0) return Colors.red;
    if (qty <= 5) return Colors.orange;
    return Colors.green;
  }

  String _stockLabel(int qty) {
    if (qty == 0) return 'Sem estoque';
    if (qty <= 5) return 'Estoque baixo';
    return 'Em estoque';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final totalItems = _products.fold<int>(0, (s, p) => s + p.quantity);
    final outOfStock = _products.where((p) => p.quantity == 0).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Exercício 4'),
        centerTitle: true,
        backgroundColor: scheme.inversePrimary,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Novo produto'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  color: scheme.surfaceContainerLow,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          _SummaryChip(
                            icon: Icons.category_outlined,
                            label: '${_products.length} produto${_products.length != 1 ? 's' : ''}',
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 8),
                          _SummaryChip(
                            icon: Icons.warehouse_outlined,
                            label: '$totalItems un. total',
                            color: Colors.teal,
                          ),
                          if (outOfStock > 0) ...[
                            const SizedBox(width: 8),
                            _SummaryChip(
                              icon: Icons.warning_amber_rounded,
                              label: '$outOfStock sem estoque',
                              color: Colors.red,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 12),

                      TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Buscar produto...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded),
                                  onPressed: () {
                                    _searchController.clear();
                                    _load();
                                  },
                                )
                              : null,
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none),
                          filled: true,
                          fillColor: scheme.surface,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),

                Expanded(
                  child: _products.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.inventory_2_outlined,
                                  size: 72,
                                  color: scheme.primary.withOpacity(0.25)),
                              const SizedBox(height: 16),
                              Text(
                                _searchController.text.isNotEmpty
                                    ? 'Nenhum produto encontrado.'
                                    : 'Nenhum produto cadastrado.',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyLarge
                                    ?.copyWith(color: Colors.grey[500]),
                              ),
                              const SizedBox(height: 6),
                              if (_searchController.text.isEmpty)
                                Text(
                                  'Toque em "Novo produto" para adicionar.',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: Colors.grey[400]),
                                ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                          itemCount: _products.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final product = _products[index];
                            final color = _stockColor(product.quantity);

                            return Dismissible(
                              key: Key('${product.id}'),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                decoration: BoxDecoration(
                                  color: scheme.errorContainer,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(Icons.delete_outline,
                                    color: scheme.onErrorContainer),
                              ),
                              confirmDismiss: (_) async {
                                await _deleteProduct(product);
                                return false;
                              },
                              child: Card(
                                elevation: 1,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16)),
                                child: ListTile(
                                  contentPadding:
                                      const EdgeInsets.fromLTRB(16, 8, 12, 8),
                                  leading: CircleAvatar(
                                    backgroundColor:
                                        color.withOpacity(0.12),
                                    child: Icon(Icons.inventory_2_rounded,
                                        color: color, size: 22),
                                  ),
                                  title: Text(
                                    product.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600),
                                  ),
                                  subtitle: Row(
                                    children: [
                                      Container(
                                        margin: const EdgeInsets.only(top: 4),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: color.withOpacity(0.12),
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          _stockLabel(product.quantity),
                                          style: TextStyle(
                                              color: color,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                    ],
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: scheme.primaryContainer,
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          '${product.quantity} un.',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: scheme.onPrimaryContainer,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      // Edit button
                                      IconButton(
                                        icon: const Icon(Icons.edit_outlined),
                                        onPressed: () =>
                                            _openForm(editing: product),
                                        tooltip: 'Editar',
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _SummaryChip(
      {required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Text(label,
              style: TextStyle(
                  color: color, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}