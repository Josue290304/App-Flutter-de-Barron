// lib/ui/account_list_page.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/firestore_service.dart';
import 'account_form.dart';

class AccountListPage extends StatefulWidget {
  final bool readOnly;
  const AccountListPage({super.key, required this.readOnly});

  @override
  State<AccountListPage> createState() => _AccountListPageState();
}

class _AccountListPageState extends State<AccountListPage> {
  final FirestoreService _service = FirestoreService();
  final _auth = FirebaseAuth.instance;

  String _selectedCategory = 'Todas';
  final List<String> _categories = [
    'Todas',
    'Red social',
    'Banca electrónica',
    'Entretenimiento',
    'Correo electrónico',
    'Herramienta educativa',
    'Aplicación'
  ];

  String _getCategoryIcon(String category) {
    switch (category) {
      case 'Red social': return '📱';
      case 'Banca electrónica': return '🏦';
      case 'Entretenimiento': return '🎬';
      case 'Correo electrónico': return '📧';
      case 'Herramienta educativa': return '📚';
      case 'Aplicación': return '💻';
      default: return '🔐';
    }
  }

  Future<void> _confirmDelete(String docId, String sitename) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar cuenta'),
        content: Text('¿Eliminar "$sitename"? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _service.deleteAccount(docId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cuenta eliminada')),
        );
      }
    }
  }

  void _openForm({DocumentSnapshot? doc}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AccountForm(service: _service, doc: doc),
      ),
    );
  }

  String get _userEmail => _auth.currentUser?.email ?? '';
  String get _userName => _userEmail.split('@').first;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF820AD1),
        foregroundColor: Colors.white,
        title: Text(
          widget.readOnly ? 'Mis cuentas' : 'Gestionar cuentas',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: const Color(0xFFF3E5FF),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                const Icon(Icons.person, size: 16, color: Color(0xFF820AD1)),
                const SizedBox(width: 8),
                Text(
                  _userName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF820AD1),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    widget.readOnly ? '🔒 Solo lectura' : '✏️ Edición completa',
                    style: TextStyle(
                      fontSize: 11,
                      color: widget.readOnly ? const Color(0xFF820AD1) : const Color(0xFF5E35B1),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Chips categorías (solo en modo lectura)
          if (widget.readOnly) ...[
            SizedBox(
              height: 50,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                itemCount: _categories.length,
                itemBuilder: (_, i) {
                  final cat = _categories[i];
                  final selected = cat == _selectedCategory;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(
                        cat,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                          color: selected ? Colors.white : const Color(0xFF820AD1),
                        ),
                      ),
                      selected: selected,
                      selectedColor: const Color(0xFF820AD1),
                      backgroundColor: const Color(0xFFF3E5FF),
                      onSelected: (_) => setState(() => _selectedCategory = cat),
                    ),
                  );
                },
              ),
            ),
          ],

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _service.getAccounts(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 48, color: Colors.grey),
                        const SizedBox(height: 12),
                        Text('Error al cargar datos: ${snapshot.error}'),
                      ],
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: Color(0xFF820AD1)),
                  );
                }

                var docs = snapshot.data!.docs;

                if (widget.readOnly && _selectedCategory != 'Todas') {
                  docs = docs.where((d) {
                    final data = d.data() as Map<String, dynamic>;
                    return data['category'] == _selectedCategory;
                  }).toList();
                }

                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('🔐', style: TextStyle(fontSize: 48)),
                        const SizedBox(height: 16),
                        const Text(
                          'No hay cuentas registradas',
                          style: TextStyle(color: Colors.grey, fontSize: 16),
                        ),
                        if (!widget.readOnly) ...[
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: () => _openForm(),
                            icon: const Icon(Icons.add, color: Color(0xFF820AD1)),
                            label: const Text(
                              'Agregar una cuenta',
                              style: TextStyle(color: Color(0xFF820AD1)),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: docs.length,
                  itemBuilder: (_, i) {
                    final doc = docs[i];
                    final data = doc.data() as Map<String, dynamic>;
                    return _AccountCard(
                      data: data,
                      readOnly: widget.readOnly,
                      onEdit: () => _openForm(doc: doc),
                      onDelete: () => _confirmDelete(doc.id, data['sitename'] ?? ''),
                      categoryIcon: _getCategoryIcon(data['category'] ?? ''),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: widget.readOnly
          ? null
          : FloatingActionButton(
              backgroundColor: const Color(0xFF820AD1),
              foregroundColor: Colors.white,
              onPressed: () => _openForm(),
              child: const Icon(Icons.add),
            ),
    );
  }
}

class _AccountCard extends StatefulWidget {
  final Map<String, dynamic> data;
  final bool readOnly;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final String categoryIcon;

  const _AccountCard({
    required this.data,
    required this.readOnly,
    required this.onEdit,
    required this.onDelete,
    required this.categoryIcon,
  });

  @override
  State<_AccountCard> createState() => _AccountCardState();
}

class _AccountCardState extends State<_AccountCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.data;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: Column(
        children: [
          ListTile(
            leading: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFFF3E5FF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(widget.categoryIcon, style: const TextStyle(fontSize: 24)),
              ),
            ),
            title: Text(
              d['sitename'] ?? 'Sin nombre',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              d['email'] ?? d['usuario'] ?? '',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Flecha expandir - SOLO en modo lectura
                if (widget.readOnly)
                  IconButton(
                    icon: Icon(
                      _expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                      color: const Color(0xFF820AD1),
                    ),
                    onPressed: () => setState(() => _expanded = !_expanded),
                  ),
                // Botones editar/eliminar - SOLO en modo gestión
                if (!widget.readOnly) ...[
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, color: Color(0xFF820AD1)),
                    onPressed: widget.onEdit,
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: widget.onDelete,
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 16, bottom: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3E5FF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  d['category'] ?? 'Sin categoría',
                  style: const TextStyle(fontSize: 11, color: Color(0xFF820AD1)),
                ),
              ),
            ),
          ),
          // Detalles expandidos - SOLO en modo lectura cuando está expandido
          if (widget.readOnly && _expanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _detailRow('Uso', d['uso']),
                  _detailRow('URL', d['url']),
                  _detailRow('Usuario', d['usuario']),
                  _detailRow('Contraseña', d['password']),
                  _detailRow('Teléfono', d['telefono']),
                  _detailRow('Correo alternativo', d['correoAlt']),
                  _detailRow('Pregunta secreta', d['preguntaSecreta']),
                  _detailRow('Respuesta secreta', d['respuestaSecreta']),
                  _detailRow('Notas', d['notes']),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _detailRow(String label, String? value) {
    if (value == null || value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF820AD1),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}