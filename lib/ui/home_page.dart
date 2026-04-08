// lib/ui/home_page.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:local_auth/local_auth.dart';
import 'account_list_page.dart';
import 'welcome_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _auth = FirebaseAuth.instance;
  final _localAuth = LocalAuthentication();
  
  String get _userEmail => _auth.currentUser?.email ?? 'Usuario';
  String get _userName => _userEmail.split('@').first;

  // Ver cuentas - SOLO LECTURA con autenticación biométrica
  Future<void> _verCuentas() async {
    try {
      // Verificar si el dispositivo soporta autenticación
      final isAvailable = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();
      
      print("🔵 Biometría disponible: $isAvailable");
      print("🔵 Dispositivo soporta: $isDeviceSupported");
      
      if (isAvailable || isDeviceSupported) {
        // Obtener biometrías disponibles
        final availableBiometrics = await _localAuth.getAvailableBiometrics();
        print("🔵 Biometrías disponibles: $availableBiometrics");
        
        // Autenticar - versión simplificada SIN options
        final authenticated = await _localAuth.authenticate(
          localizedReason: 'Verifica tu identidad para ver tus cuentas',
        );
        
        if (authenticated && mounted) {
          _goToAccountList(readOnly: true);
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Autenticación cancelada'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      } else {
        // Si no hay biometría configurada, intentar con PIN/patrón
        final authenticated = await _localAuth.authenticate(
          localizedReason: 'Configura un método de desbloqueo para ver tus cuentas',
        );
        
        if (authenticated && mounted) {
          _goToAccountList(readOnly: true);
        }
      }
    } catch (e) {
      print("🔵 Error en autenticación: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Gestionar cuentas - SOLO AGREGAR
  Future<void> _gestionarCuentas() async {
    final email = _auth.currentUser?.email;
    if (email == null) return;

    final passwordController = TextEditingController();
    bool isLoading = false;
    String? errorMessage;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Verificación de seguridad',
            style: TextStyle(color: Color(0xFF820AD1)),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Para gestionar tus cuentas, necesitas verificar tu identidad.'),
              const SizedBox(height: 16),
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Contraseña',
                  errorText: errorMessage,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF820AD1), width: 2),
                  ),
                ),
              ),
              if (isLoading) ...[
                const SizedBox(height: 16),
                const Center(
                  child: CircularProgressIndicator(
                    color: Color(0xFF820AD1),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: isLoading ? null : () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: isLoading
                  ? null
                  : () async {
                      setStateDialog(() {
                        isLoading = true;
                        errorMessage = null;
                      });
                      try {
                        final credential = EmailAuthProvider.credential(
                          email: email,
                          password: passwordController.text.trim(),
                        );
                        await _auth.currentUser!.reauthenticateWithCredential(credential);
                        if (ctx.mounted) {
                          Navigator.pop(ctx, true);
                        }
                      } catch (e) {
                        setStateDialog(() {
                          isLoading = false;
                          errorMessage = 'Contraseña incorrecta';
                        });
                      }
                    },
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF820AD1),
              ),
              child: const Text('Verificar'),
            ),
          ],
        ),
      ),
    );

    if (result == true && mounted) {
      _goToAccountList(readOnly: false);
    }
  }

  void _goToAccountList({required bool readOnly}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AccountListPage(readOnly: readOnly),
      ),
    );
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Deseas cerrar sesión?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('Salir'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _auth.signOut();
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const WelcomePage()),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF820AD1),
        foregroundColor: Colors.white,
        title: const Text(
          'SecureAccounts',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar sesión',
            onPressed: _logout,
          ),
        ],
      ),
      body: Container(
        color: const Color(0xFFFAFAFA),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const SizedBox(height: 16),
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3E5FF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Center(
                    child: Text('🔐', style: TextStyle(fontSize: 40)),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'SecureAccounts',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF212121),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _userName,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 32),

                _OptionCard(
                  icon: '👁',
                  title: 'Ver cuentas',
                  subtitle: 'Visualiza tus contraseñas guardadas',
                  description: 'Accede con huella, patrón o PIN',
                  color: const Color(0xFFF3E5FF),
                  iconColor: const Color(0xFF820AD1),
                  onTap: _verCuentas,
                ),
                const SizedBox(height: 16),

                _OptionCard(
                  icon: '➕',
                  title: 'Gestionar cuentas',
                  subtitle: 'Editar, eliminar o agregar',
                  description: 'Verifica tu identidad para agregar',
                  color: const Color(0xFFEDE7F6),
                  iconColor: const Color(0xFF5E35B1),
                  onTap: _gestionarCuentas,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  final String icon;
  final String title;
  final String subtitle;
  final String description;
  final Color color;
  final Color iconColor;
  final VoidCallback onTap;

  const _OptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.color,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(icon, style: const TextStyle(fontSize: 28)),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF212121),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: iconColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: iconColor,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}