import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Obtener usuario actual
  User? get currentUser => _auth.currentUser;

  // Stream para escuchar cambios en la autenticación
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Registrar nuevo usuario
  Future<Map<String, dynamic>> registerWithEmailPassword({
    required String email,
    required String password,
    required String nombre,
  }) async {
    try {
      // Crear usuario en Firebase Auth
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      User? user = userCredential.user;

      if (user != null) {
        // Actualizar el displayName del usuario
        await user.updateDisplayName(nombre);

        // Crear documento en Firestore con datos del usuario
        await _firestore.collection('usuarios').doc(user.uid).set({
          'uid': user.uid,
          'nombre': nombre,
          'email': email.trim(),
          'fechaRegistro': FieldValue.serverTimestamp(),
          'progresoGeneral': 0,
          'simulacrosCompletados': 0,
          'puntajePromedio': 0,
          'materias': {
            'matematicas': {'progreso': 0, 'puntaje': 0},
            'lecturaCritica': {'progreso': 0, 'puntaje': 0},
            'cienciasNaturales': {'progreso': 0, 'puntaje': 0},
            'socialesCiudadanas': {'progreso': 0, 'puntaje': 0},
            'ingles': {'progreso': 0, 'puntaje': 0},
          },
          'historial': [],
        });

        // Enviar email de verificación
        await user.sendEmailVerification();

        return {
          'success': true,
          'message': 'Cuenta creada exitosamente. Por favor verifica tu correo.',
          'user': user,
        };
      }

      return {
        'success': false,
        'message': 'Error al crear el usuario',
      };
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'weak-password':
          message = 'La contraseña es muy débil. Usa al menos 6 caracteres.';
          break;
        case 'email-already-in-use':
          message = 'Este correo ya está registrado. Intenta iniciar sesión.';
          break;
        case 'invalid-email':
          message = 'El correo electrónico no es válido.';
          break;
        case 'operation-not-allowed':
          message = 'Operación no permitida. Contacta al soporte.';
          break;
        default:
          message = 'Error al registrar: ${e.message}';
      }
      return {
        'success': false,
        'message': message,
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: $e',
      };
    }
  }

  // Iniciar sesión
  Future<Map<String, dynamic>> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    try {
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      User? user = userCredential.user;

      if (user != null) {
        // Verificar si el documento del usuario existe
        DocumentSnapshot userDoc = await _firestore
            .collection('usuarios')
            .doc(user.uid)
            .get();

        if (!userDoc.exists) {
          // Si no existe, crear el documento (por si se registró antes de implementar Firestore)
          await _firestore.collection('usuarios').doc(user.uid).set({
            'uid': user.uid,
            'nombre': user.displayName ?? 'Usuario',
            'email': email.trim(),
            'fechaRegistro': FieldValue.serverTimestamp(),
            'progresoGeneral': 0,
            'simulacrosCompletados': 0,
            'puntajePromedio': 0,
            'materias': {
              'matematicas': {'progreso': 0, 'puntaje': 0},
              'lecturaCritica': {'progreso': 0, 'puntaje': 0},
              'cienciasNaturales': {'progreso': 0, 'puntaje': 0},
              'socialesCiudadanas': {'progreso': 0, 'puntaje': 0},
              'ingles': {'progreso': 0, 'puntaje': 0},
            },
            'historial': [],
          });
        }

        return {
          'success': true,
          'message': 'Inicio de sesión exitoso',
          'user': user,
        };
      }

      return {
        'success': false,
        'message': 'Error al iniciar sesión',
      };
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'user-not-found':
          message = 'No existe una cuenta con este correo. Regístrate primero.';
          break;
        case 'wrong-password':
          message = 'Contraseña incorrecta. Intenta nuevamente.';
          break;
        case 'invalid-email':
          message = 'El correo electrónico no es válido.';
          break;
        case 'user-disabled':
          message = 'Esta cuenta ha sido deshabilitada.';
          break;
        case 'too-many-requests':
          message = 'Demasiados intentos. Intenta más tarde.';
          break;
        default:
          message = 'Error al iniciar sesión: ${e.message}';
      }
      return {
        'success': false,
        'message': message,
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: $e',
      };
    }
  }

  // Cerrar sesión
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Recuperar contraseña
  Future<Map<String, dynamic>> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return {
        'success': true,
        'message': 'Se ha enviado un correo para recuperar tu contraseña',
      };
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'user-not-found':
          message = 'No existe una cuenta con este correo.';
          break;
        case 'invalid-email':
          message = 'El correo electrónico no es válido.';
          break;
        default:
          message = 'Error: ${e.message}';
      }
      return {
        'success': false,
        'message': message,
      };
    }
  }

  // Actualizar progreso del usuario
  Future<void> updateUserProgress({
    required String materia,
    required int progreso,
    required int puntaje,
  }) async {
    User? user = currentUser;
    if (user == null) return;

    try {
      await _firestore.collection('usuarios').doc(user.uid).update({
        'materias.$materia.progreso': progreso,
        'materias.$materia.puntaje': puntaje,
      });

      // Calcular progreso general
      DocumentSnapshot userDoc = await _firestore
          .collection('usuarios')
          .doc(user.uid)
          .get();
      
      Map<String, dynamic>? data = userDoc.data() as Map<String, dynamic>?;
      if (data != null && data['materias'] != null) {
        Map<String, dynamic> materias = data['materias'];
        int totalProgreso = 0;
        int totalPuntaje = 0;
        int count = materias.length;

        materias.forEach((key, value) {
          totalProgreso += (value['progreso'] ?? 0) as int;
          totalPuntaje += (value['puntaje'] ?? 0) as int;
        });

        int progresoGeneral = (totalProgreso / count).round();
        int puntajePromedio = (totalPuntaje / count).round();

        await _firestore.collection('usuarios').doc(user.uid).update({
          'progresoGeneral': progresoGeneral,
          'puntajePromedio': puntajePromedio,
        });
      }
    } catch (e) {
      print('Error al actualizar progreso: $e');
    }
  }

  // Agregar simulacro completado
  Future<void> addSimulacroCompletado({
    required String materia,
    required int puntaje,
    required int totalPreguntas,
    required int respuestasCorrectas,
  }) async {
    User? user = currentUser;
    if (user == null) return;

    try {
      await _firestore.collection('usuarios').doc(user.uid).update({
        'simulacrosCompletados': FieldValue.increment(1),
        'historial': FieldValue.arrayUnion([
          {
            'materia': materia,
            'puntaje': puntaje,
            'totalPreguntas': totalPreguntas,
            'respuestasCorrectas': respuestasCorrectas,
            'fecha': FieldValue.serverTimestamp(),
          }
        ]),
      });
    } catch (e) {
      print('Error al agregar simulacro: $e');
    }
  }

  // Obtener datos del usuario
  Future<Map<String, dynamic>?> getUserData() async {
    User? user = currentUser;
    if (user == null) return null;

    try {
      DocumentSnapshot doc = await _firestore
          .collection('usuarios')
          .doc(user.uid)
          .get();
      
      return doc.data() as Map<String, dynamic>?;
    } catch (e) {
      print('Error al obtener datos: $e');
      return null;
    }
  }

  // Stream para datos del usuario en tiempo real
  Stream<DocumentSnapshot> getUserDataStream() {
    User? user = currentUser;
    if (user == null) {
      return const Stream.empty();
    }
    return _firestore.collection('usuarios').doc(user.uid).snapshots();
  }
}