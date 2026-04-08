// lib/services/user_service.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserService {
  // Verificar si existen usuarios registrados en el sistema
  static Future<bool> hasAnyUserRegistered() async {
    final prefs = await SharedPreferences.getInstance();
    // Intentar obtener el flag de si ya se registró algún usuario
    final hasUser = prefs.getBool('has_registered_user') ?? false;
    
    // También verificar si hay algún usuario autenticado actualmente
    final currentUser = FirebaseAuth.instance.currentUser;
    
    return hasUser || currentUser != null;
  }

  // Marcar que ya hay un usuario registrado (llamar después de registro exitoso)
  static Future<void> setUserRegistered() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_registered_user', true);
  }

  // Limpiar flag (opcional, para cuando se elimina el último usuario)
  static Future<void> clearUserRegistered() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('has_registered_user');
  }
}