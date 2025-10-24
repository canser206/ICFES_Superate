import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart' as AuthProv;

class DeepLinkHandler {
  static final AppLinks _appLinks = AppLinks();
  static BuildContext? _context;
  
  // Inicializar el manejo de deep links
  static void initialize(BuildContext context) {
    _context = context;
    
    print('🔗 Inicializando Deep Links...');
    
    // Escuchar deep links cuando la app ya está abierta
    _appLinks.uriLinkStream.listen((Uri uri) {
      print('📱 Deep link recibido mientras app estaba abierta: $uri');
      handleDeepLink(uri);
    }, onError: (err) {
      print('❌ Error en deep link stream: $err');
    });
    
    // Verificar si la app se abrió desde un deep link
    _checkInitialLink();
  }

  // Verificar si hay un deep link inicial (cuando la app se abre desde cerrada)
  static void _checkInitialLink() async {
    try {
      final uri = await _appLinks.getInitialLink(); // ✅ método actualizado
      if (uri != null) {
        print('📱 App abierta desde deep link: $uri');
        // Esperar un poco para que la app se inicialice completamente
        await Future.delayed(const Duration(milliseconds: 500));
        handleDeepLink(uri);
      }
    } catch (err) {
      print('❌ Error obteniendo initial link: $err');
    }
  }

  // Manejar el deep link recibido
  static void handleDeepLink(Uri uri) {
    if (_context == null) return;

    final authProvider = Provider.of<AuthProv.AuthProvider>(_context!, listen: false);
    
    // Aquí decides qué hacer según el deep link
    if (uri.path == '/login') {
      print('➡️ Redirigiendo a login');
      authProvider.logout();
    } else if (uri.path == '/register') {
      print('➡️ Redirigiendo a registro');
      // Aquí podrías navegar a la pantalla de registro
    } else {
      print('ℹ️ Deep link no reconocido: $uri');
    }
  }
}
