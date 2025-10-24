import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:icfes_app/providers/quiz_provider.dart';
import 'package:icfes_app/providers/auth_provider.dart' as AuthProv;
import 'package:icfes_app/screens/auth/login_screen.dart' as LoginScreen;
import 'package:icfes_app/screens/home/dashboard_screen.dart';
import 'package:icfes_app/utils/theme.dart';
import 'package:app_links/app_links.dart';
import 'package:icfes_app/screens/quiz/quiz_screen.dart';
import 'package:icfes_app/models/unified_stats.dart';
import 'package:icfes_app/utils/stats_calculator.dart';
import 'package:icfes_app/services/firestore_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/auth/register_screen.dart';
import 'firebase_options.dart';
import 'package:intl/date_symbol_data_local.dart'; // ← Agregar
import 'package:intl/intl.dart'; // ← Agregar

void main() async {
  // Asegura que los widgets estén inicializados antes de Firebase
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es', null);
  Intl.defaultLocale = 'es';
  // Inicializar Firebase
  try {
    await Firebase.initializeApp(
      // Si usas FlutterFire CLI, descomenta esto:
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print('✅ Firebase inicializado correctamente');
  } catch (e) {
    print('❌ Error al inicializar Firebase: $e');
  }
  
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  late final AppLinks _appLinks;

@override
  void initState() {
    super.initState();
    initDeepLinks(); // 👈 se ejecuta cuando arranca la app
  }

  Future<void> initDeepLinks() async {
    _appLinks = AppLinks();

  // 🔹 Obtener enlace inicial (si la app se abrió desde un enlace)
  final Uri? initialLink = await _appLinks.getInitialLink();
  if (initialLink != null) {
    print('Enlace inicial recibido: $initialLink');
    // Maneja el enlace aquí (por ejemplo, navegar a una pantalla)
  }

  // 🔹 Escuchar nuevos enlaces mientras la app está abierta
  _appLinks.uriLinkStream.listen((Uri uri) {
    print('Nuevo enlace recibido: $uri');
    // Maneja el enlace aquí también
  });
}
  void _handleDeepLink(Uri uri) {
    print('Deep link recibido: $uri');
    
    if (uri.scheme == 'icfes') {
      switch (uri.host) {
        case 'login-success':
          // Extraer parámetros del usuario
          final params = uri.queryParameters;
          final userToken = params['token'];
          final userName = params['user'];
          final userEmail = params['email'];
          final userRol = params['rol'];
          
          // Mostrar mensaje de registro exitoso con datos
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _showRegistrationSuccess(userName, userEmail, userToken);
          });
          break;
      }
    }
  }

  void _showRegistrationSuccess([String? userName, String? userEmail, String? token]) {
    final context = navigatorKey.currentContext;
    if (context != null) {
      // Si tenemos datos completos, hacer login automático
      if (userName != null && userEmail != null && token != null) {
        final authProvider = Provider.of<AuthProv.AuthProvider>(context, listen: false);
        
        // Hacer login con los datos de la web
        authProvider.loginWithWebData(
          username: userName,
          email: userEmail,
          token: token,
          rol: 'estudiante', // valor por defecto
        ).then((_) {
          // Navegar al dashboard después del login automático
          Navigator.of(context).pushReplacementNamed('/dashboard');
          
          // Mostrar mensaje de bienvenida
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('¡Bienvenido $userName! Has iniciado sesión automáticamente'),
              backgroundColor: AppTheme.success,
              duration: const Duration(seconds: 3),
            ),
          );
        }).catchError((error) {
          // Si falla el login automático, mostrar mensaje normal
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Hola $userName! Registro exitoso. Ahora puedes iniciar sesión manualmente'),
              backgroundColor: AppTheme.warning,
              duration: const Duration(seconds: 5),
            ),
          );
        });
      } else {
        // Mensaje genérico si no tenemos todos los datos
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('¡Registro exitoso! Ahora puedes iniciar sesión'),
            backgroundColor: AppTheme.success,
            duration: Duration(seconds: 4),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Provider de Quiz
        ChangeNotifierProvider(
          create: (context) {
            final quizProvider = QuizProvider();
            // Inicializar las preguntas cuando se crea el provider
            quizProvider.initialize();
            return quizProvider;
          },
        ),
        
        // Provider de Autenticación (con Firebase integrado)
        ChangeNotifierProvider(
          create: (context) => AuthProv.AuthProvider(),
        ),
        
        // Aquí puedes agregar más providers si los necesitas
        // ChangeNotifierProvider(create: (context) => OtroProvider()),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey, // ← IMPORTANTE: Para que funcionen los deep links
        title: 'ICFES App',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,       // Tema claro
        darkTheme: AppTheme.darkTheme,    // Tema oscuro
        themeMode: ThemeMode.system,      // Cambia automáticamente según sistema
        
        // Ruta inicial
        initialRoute: '/',
        
        // Definición de rutas
        routes: {
          '/': (context) => const AuthWrapper(),
          '/login': (context) => LoginScreen.LoginScreen(),
          '/dashboard': (context) => DashboardScreen(),
          '/register': (context) => const RegisterScreen(), // ← Nueva ruta de registro
        },
      ),
    );
  }
}

// Widget que maneja la autenticación automática
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProv.AuthProvider>(
      builder: (context, authProvider, child) {
        // Mostrar loading mientras se verifica el estado de autenticación
        if (authProvider.isLoading) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        // Si está autenticado, mostrar dashboard
        if (authProvider.isAuthenticated) {
          print('✅ Usuario autenticado, mostrando dashboard');
          return DashboardScreen();
        } 
        
        // Si no está autenticado, mostrar login
        print('🔓 Usuario no autenticado, mostrando login');
        return LoginScreen.LoginScreen();
      },
    );
  }
}