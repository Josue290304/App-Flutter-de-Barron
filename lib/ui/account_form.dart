import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firestore_service.dart';

class AccountForm extends StatefulWidget {
  final FirestoreService service;
  final DocumentSnapshot? doc;

  const AccountForm({super.key, required this.service, this.doc});

  @override
  State<AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<AccountForm> {
  final _formKey = GlobalKey<FormState>();

  // Controladores
  final _sitenameCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _usuarioCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();
  final _correoAltCtrl = TextEditingController();
  final _preguntaCtrl = TextEditingController();
  final _respuestaCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String? _selectedCategory;
  String? _selectedUso;
  bool _obscurePass = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;

  final List<String> _categories = [
    'Red social',
    'Banca electrónica',
    'Entretenimiento',
    'Correo electrónico',
    'Herramienta educativa',
    'Aplicación'
  ];

  final List<String> _usos = ['Personal', 'Trabajo', 'Escuela', 'Otro'];

  bool get _isEditing => widget.doc != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      final d = widget.doc!.data() as Map<String, dynamic>;
      _sitenameCtrl.text = d['sitename'] ?? '';
      _urlCtrl.text = d['url'] ?? '';
      _emailCtrl.text = d['email'] ?? '';
      _usuarioCtrl.text = d['usuario'] ?? '';
      _passwordCtrl.text = d['password'] ?? '';
      _confirmPassCtrl.text = d['password'] ?? '';
      _telefonoCtrl.text = d['telefono'] ?? '';
      _correoAltCtrl.text = d['correoAlt'] ?? '';
      _preguntaCtrl.text = d['preguntaSecreta'] ?? '';
      _respuestaCtrl.text = d['respuestaSecreta'] ?? '';
      _notesCtrl.text = d['notes'] ?? '';
      _selectedCategory = d['category'];
      _selectedUso = d['uso'];
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_passwordCtrl.text != _confirmPassCtrl.text) {
      _showMessage('Las contraseñas no coinciden');
      return;
    }

    setState(() => _isLoading = true);

    final data = {
      'category': _selectedCategory,
      'uso': _selectedUso,
      'sitename': _sitenameCtrl.text.trim(),
      'url': _urlCtrl.text.trim(),
      'email': _emailCtrl.text.trim(),
      'usuario': _usuarioCtrl.text.trim(),
      'password': _passwordCtrl.text.trim(),
      'telefono': _telefonoCtrl.text.trim(),
      'correoAlt': _correoAltCtrl.text.trim(),
      'preguntaSecreta': _preguntaCtrl.text.trim(),
      'respuestaSecreta': _respuestaCtrl.text.trim(),
      'notes': _notesCtrl.text.trim(),
    };

    try {
      if (_isEditing) {
        await widget.service.updateAccount(widget.doc!.id, data);
      } else {
        await widget.service.addAccount(data);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      _showMessage('Error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF820AD1),
        foregroundColor: Colors.white,
        title: Text(
          _isEditing ? 'Editar cuenta' : 'Nueva cuenta',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Nueva credencial header
              const Text(
                'Nueva credencial',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF820AD1),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Los campos marcados con * son obligatorios.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 24),

              // Sección CLASIFICACIÓN
              _buildSectionTitle('CLASIFICACIÓN'),
              const SizedBox(height: 12),
              _buildDropdown('Categoría *', _categories, _selectedCategory,
                  (v) => setState(() => _selectedCategory = v)),
              const SizedBox(height: 16),
              _buildDropdown('Uso *', _usos, _selectedUso,
                  (v) => setState(() => _selectedUso = v)),
              const SizedBox(height: 24),

              // Sección SITIO O SERVICIO
              _buildSectionTitle('SITIO O SERVICIO'),
              const SizedBox(height: 12),
              _buildField(_sitenameCtrl, 'Nombre del sitio o app *',
                  Icons.web, required: true),
              const SizedBox(height: 16),
              _buildField(_urlCtrl, 'URL del sitio', Icons.link),
              const SizedBox(height: 24),

              // Sección IDENTIDAD
              _buildSectionTitle('IDENTIDAD'),
              const SizedBox(height: 12),
              _buildField(_emailCtrl, 'Correo electrónico *',
                  Icons.email_outlined,
                  required: true,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Campo requerido';
                    if (!v.contains('@')) return 'Correo inválido';
                    return null;
                  }),
              const SizedBox(height: 16),
              _buildField(_usuarioCtrl, 'Nombre de usuario *', Icons.person_outline,
                  required: true),
              const SizedBox(height: 24),

              // Sección SEGURIDAD
              _buildSectionTitle('SEGURIDAD'),
              const SizedBox(height: 12),
              _buildPasswordField(_passwordCtrl, 'Contraseña *', _obscurePass,
                  () => setState(() => _obscurePass = !_obscurePass)),
              const SizedBox(height: 16),
              _buildPasswordField(
                  _confirmPassCtrl, 'Confirmar contraseña *', _obscureConfirm,
                  () => setState(() => _obscureConfirm = !_obscureConfirm)),
              const SizedBox(height: 16),
              _buildField(_preguntaCtrl, 'Pregunta secreta', Icons.help_outline),
              const SizedBox(height: 16),
              _buildField(_respuestaCtrl, 'Respuesta secreta', Icons.lock_open_outlined),
              const SizedBox(height: 24),

              // Sección RECUPERACIÓN
              _buildSectionTitle('RECUPERACIÓN'),
              const SizedBox(height: 12),
              _buildField(_telefonoCtrl, 'Teléfono asociado', Icons.phone_outlined,
                  keyboardType: TextInputType.phone),
              const SizedBox(height: 16),
              _buildField(_correoAltCtrl, 'Correo alternativo', Icons.alternate_email,
                  keyboardType: TextInputType.emailAddress),
              const SizedBox(height: 24),

              // Sección NOTAS
              _buildSectionTitle('NOTAS'),
              const SizedBox(height: 12),
              _buildField(_notesCtrl, 'Notas adicionales', Icons.notes, maxLines: 3),
              const SizedBox(height: 32),

              // Botones
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF820AD1),
                        side: const BorderSide(color: Color(0xFF820AD1)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF820AD1),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(_isEditing ? 'Actualizar' : 'Guardar'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF3E5FF),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Color(0xFF820AD1),
        ),
      ),
    );
  }

  Widget _buildDropdown(String label, List<String> items, String? value,
      ValueChanged<String?> onChanged) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF820AD1), width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
      items: items.map((e) => DropdownMenuItem(
          value: e, child: Text(e, style: const TextStyle(fontSize: 14)))).toList(),
      onChanged: onChanged,
      validator: (v) => v == null ? 'Selecciona una opción' : null,
    );
  }

  Widget _buildField(TextEditingController ctrl, String label, IconData icon,
      {bool required = false,
      TextInputType? keyboardType,
      int maxLines = 1,
      String? Function(String?)? validator}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: const Color(0xFF820AD1), size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF820AD1), width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
      validator: validator ??
          (required
              ? (v) => (v == null || v.isEmpty) ? 'Campo requerido' : null
              : null),
    );
  }

  Widget _buildPasswordField(TextEditingController ctrl, String label,
      bool obscure, VoidCallback toggle) {
    return TextFormField(
      controller: ctrl,
      obscureText: obscure,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFF820AD1), size: 20),
        suffixIcon: IconButton(
          icon: Icon(obscure ? Icons.visibility_off : Icons.visibility,
              color: const Color(0xFF820AD1), size: 20),
          onPressed: toggle,
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF820AD1), width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
      validator: (v) {
        if (v == null || v.isEmpty) return 'Campo requerido';
        if (v.length < 6) return 'Mínimo 6 caracteres';
        return null;
      },
    );
  }
}