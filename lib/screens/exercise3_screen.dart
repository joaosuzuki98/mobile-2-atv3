import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AttendeeEntry {
  final int? id;
  final String name;
  final DateTime registeredAt;

  AttendeeEntry({
    this.id,
    required this.name,
    required this.registeredAt,
  });

  factory AttendeeEntry.fromMap(Map<String, dynamic> map) => AttendeeEntry(
        id: map['id'] as int?,
        name: map['name'] as String,
        registeredAt: DateTime.parse(map['registered_at'] as String),
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'registered_at': registeredAt.toIso8601String(),
      };
}

class AttendanceDatabase {
  static const _dbName = 'attendance.db';
  static const _tableName = 'attendees';
  static Database? _db;

  static Future<Database> get database async {
    _db ??= await _initDb();
    return _db!;
  }

  static Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            id           INTEGER PRIMARY KEY AUTOINCREMENT,
            name         TEXT NOT NULL,
            registered_at TEXT NOT NULL
          )
        ''');
      },
    );
  }

  static Future<int> insertAttendee(AttendeeEntry entry) async {
    final db = await database;
    return db.insert(_tableName, entry.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<List<AttendeeEntry>> fetchAll() async {
    final db = await database;
    final rows = await db.query(_tableName, orderBy: 'registered_at DESC');
    return rows.map(AttendeeEntry.fromMap).toList();
  }

  static Future<void> deleteAttendee(int id) async {
    final db = await database;
    await db.delete(_tableName, where: 'id = ?', whereArgs: [id]);
  }

  static Future<void> clearAll() async {
    final db = await database;
    await db.delete(_tableName);
  }
}

class Exercise3Screen extends StatefulWidget {
  const Exercise3Screen({super.key});

  @override
  State<Exercise3Screen> createState() => _Exercise3ScreenState();
}

class _Exercise3ScreenState extends State<Exercise3Screen> {
  final _nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  List<AttendeeEntry> _attendees = [];
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadAttendees();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadAttendees() async {
    try {
      final list = await AttendanceDatabase.fetchAll();
      setState(() => _attendees = list);
    } catch (e) {
      _showSnackBar('Erro ao carregar dados: $e', isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _addAttendee() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      final entry = AttendeeEntry(
        name: _nameController.text.trim(),
        registeredAt: DateTime.now(),
      );
      final id = await AttendanceDatabase.insertAttendee(entry);
      final saved = AttendeeEntry(
          id: id, name: entry.name, registeredAt: entry.registeredAt);

      setState(() {
        _attendees.insert(0, saved);
        _nameController.clear();
      });
      _showSnackBar('Presença registrada!');
    } catch (e) {
      _showSnackBar('Erro ao salvar: $e', isError: true);
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteAttendee(AttendeeEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remover registro'),
        content: Text('Remover "${entry.name}" da lista de presença?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancelar')),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (confirmed != true || entry.id == null) return;

    await AttendanceDatabase.deleteAttendee(entry.id!);
    setState(() => _attendees.removeWhere((e) => e.id == entry.id));
    _showSnackBar('Registro removido.');
  }

  Future<void> _clearAll() async {
    if (_attendees.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Limpar lista'),
        content: const Text(
            'Deseja apagar todos os registros de presença? Esta ação não pode ser desfeita.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancelar')),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Limpar tudo'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await AttendanceDatabase.clearAll();
    setState(() => _attendees.clear());
    _showSnackBar('Lista limpa.');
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

  String _formatDateTime(DateTime dt) =>
      '${dt.day.toString().padLeft(2, '0')}/'
      '${dt.month.toString().padLeft(2, '0')}/'
      '${dt.year}  '
      '${dt.hour.toString().padLeft(2, '0')}:'
      '${dt.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Exercício 3'),
        centerTitle: true,
        backgroundColor: scheme.inversePrimary,
        actions: [
          if (_attendees.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: 'Limpar lista',
              onPressed: _clearAll,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: scheme.primaryContainer,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.people_alt_rounded,
                                    size: 18,
                                    color: scheme.onPrimaryContainer),
                                const SizedBox(width: 6),
                                Text(
                                  '${_attendees.length} presente${_attendees.length != 1 ? 's' : ''}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: scheme.onPrimaryContainer,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'Lista de Presença',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      Form(
                        key: _formKey,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _nameController,
                                textCapitalization:
                                    TextCapitalization.words,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _addAttendee(),
                                decoration: InputDecoration(
                                  labelText: 'Nome do participante',
                                  hintText: 'Digite o nome...',
                                  prefixIcon:
                                      const Icon(Icons.person_add_outlined),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  filled: true,
                                  fillColor: scheme.surface,
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 14),
                                ),
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return 'Informe o nome.';
                                  }
                                  if (v.trim().length < 2) {
                                    return 'Nome muito curto.';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              height: 50,
                              child: FilledButton(
                                onPressed: _isSaving ? null : _addAttendee,
                                style: FilledButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16),
                                ),
                                child: _isSaving
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white),
                                      )
                                    : const Icon(Icons.check_rounded,
                                        size: 26),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: _attendees.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.how_to_reg_rounded,
                                  size: 72,
                                  color: scheme.primary.withOpacity(0.25)),
                              const SizedBox(height: 16),
                              Text(
                                'Nenhuma presença registrada.',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyLarge
                                    ?.copyWith(color: Colors.grey[500]),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Insira um nome acima para começar.',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: Colors.grey[400]),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                          itemCount: _attendees.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final entry = _attendees[index];
                            final position =
                                _attendees.length - index;

                            return Dismissible(
                              key: Key(entry.id.toString()),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                decoration: BoxDecoration(
                                  color: scheme.errorContainer,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(Icons.person_remove_outlined,
                                    color: scheme.onErrorContainer),
                              ),
                              confirmDismiss: (_) async {
                                await _deleteAttendee(entry);
                                return false;
                              },
                              child: Card(
                                elevation: 1,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16)),
                                child: ListTile(
                                  contentPadding:
                                      const EdgeInsets.symmetric(
                                          horizontal: 20, vertical: 6),
                                  leading: CircleAvatar(
                                    backgroundColor: scheme.primaryContainer,
                                    child: Text(
                                      '$position',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: scheme.onPrimaryContainer,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                  title: Text(
                                    entry.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600),
                                  ),
                                  subtitle: Text(
                                    _formatDateTime(entry.registeredAt),
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[500]),
                                  ),
                                  trailing: Icon(Icons.how_to_reg_rounded,
                                      color: Colors.green[400], size: 22),
                                  onLongPress: () => _deleteAttendee(entry),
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