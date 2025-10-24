// lib/providers/auth_provider.dart
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:icfes_app/models/user.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:icfes_app/models/quiz_result.dart';
import 'package:icfes_app/models/unified_stats.dart';
import 'package:icfes_app/utils/stats_calculator.dart';
import 'package:icfes_app/services/firestore_service.dart';
import 'package:icfes_app/utils/xp_system.dart';

class AuthProvider with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // ⭐ SET PARA RASTREAR RESULTADOS PROCESADOS
  final Set<String> _processedResultIds = <String>{};

  AppUser? _user;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isLoadingStats = false;
  bool _isLoadUserStats = false;
  bool _isLoadingUserStats = false;
  bool _loadUserStats = false;
  Map<String, dynamic>? _userData;
  QuizResult? _currentQuizResult;
  bool _isSavingStats = false; // ⭐ Bandera anti-duplicación
  Map<String, UnifiedSubjectStats> _unifiedStats = {};
  
  String _normalizeSubject(String subject) {
    return subject.trim().toLowerCase();
  }

  // ============================================
  // GETTERS
  // ============================================
  
  AppUser? get currentUser => _user;
  AppUser? get user => _user;
  bool get isLoading => _isLoading;
  bool get isLoadingStats => _isLoadingStats;
  bool get isLoadUserStats => _isLoadUserStats;
  bool get isLoadingUserStats => _isLoadingUserStats;
  bool get isLoggedIn => _user != null;
  String? get errorMessage => _errorMessage;
  Map<String, dynamic>? get userData => _userData;
  bool get isAuthenticated => _user != null;
  QuizResult? get currentQuizResult => _currentQuizResult;
  Map<String, UnifiedSubjectStats> get unifiedStats => _unifiedStats;

  // Getters para quiz stats
  int get subjectCorrect => _currentQuizResult?.correctAnswers ?? 0;
  int get subjectTotal => _currentQuizResult?.totalQuestions ?? 0;
  double get subjectAverage => subjectTotal > 0 
    ? (subjectCorrect / subjectTotal) * 100 
    : 0.0;

  // ============================================
  // CONSTRUCTOR
  // ============================================

  AuthProvider() {
    print('🚀 AuthProvider inicializado');
    _initializeAuth();
    
    // Mantener listener de Firebase para login/logout
    _auth.authStateChanges().listen((User? firebaseUser) {
      if (firebaseUser != null) {
        print('🔐 Usuario de Firebase detectado: ${firebaseUser.uid}');
      } else {
        print('🚪 Usuario deslogueado de Firebase');
      }
    });
  }

  // ============================================
  // MÉTODOS DE AUTENTICACIÓN
  // ============================================

  Future<void> _initializeAuth() async {
    print('');
    print('═══════════════════════════════════════');
    print('🔐 INICIALIZANDO AUTENTICACIÓN');
    print('═══════════════════════════════════════');
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final userJson = prefs.getString('current_user');
      
      if (userJson != null && userJson.isNotEmpty) {
        print('📥 Usuario encontrado en storage');
        
        final userData = jsonDecode(userJson);
        _user = AppUser.fromJson(userData);
        
        print('✅ Usuario cargado:');
        print('   - Nombre: ${_user!.displayName}');
        print('   - Email: ${_user!.email}');
        print('   - Total preguntas: ${_user!.stats.totalQuestions}');
        print('   - Correctas: ${_user!.stats.correctAnswers}');
        print('   - Precisión: ${_user!.stats.accuracy.toStringAsFixed(1)}%');
        print('   - Materias: ${_user!.stats.subjectStats.length}');
        
        _user!.stats.subjectStats.forEach((key, value) {
          if (value.totalQuestions > 0) {
            print('   📚 $key: ${value.totalQuestions} preguntas, ${value.accuracy.toStringAsFixed(1)}%');
          }
        });
      } else {
        print('⚠️ No hay usuario guardado, creando nuevo usuario...');
        await _createDefaultUser();
      }
      
    } catch (e, stackTrace) {
      print('❌ Error al cargar usuario: $e');
      print('Stack trace: $stackTrace');
      await _createDefaultUser();
    } finally {
      _isLoading = false;
      print('═══════════════════════════════════════');
      print('');
      notifyListeners();
    }
  }

  Future<void> _createDefaultUser() async {
    print('🆕 Creando usuario por defecto...');
    
    _user = AppUser(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      displayName: 'emmanuel machado',
      email: 'tolvenrm@gmail.com',
      stats: UserStats(
        totalQuestions: 0,
        correctAnswers: 0,
        accuracy: 0.0,
        streak: 0,
        totalPoints: 0,
        unlockedAchievements: [],
        totalXP: 0,
        lastStudyDate: null,
        subjectStats: {
          'matemáticas': UnifiedSubjectStats.empty(subjectName: 'matemáticas'),
          'lenguaje': UnifiedSubjectStats.empty(subjectName: 'lenguaje'),
          'ciencias': UnifiedSubjectStats.empty(subjectName: 'ciencias'),
          'sociales': UnifiedSubjectStats.empty(subjectName: 'sociales'),
          'inglés': UnifiedSubjectStats.empty(subjectName: 'inglés'),
          'filosofía': UnifiedSubjectStats.empty(subjectName: 'filosofía'),
        },
      ),
    );
    
    await _saveUserStats();
    print('✅ Usuario por defecto creado y guardado');
  }

  Future<bool> register({
    required String email,
    required String password,
    required String nombre,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      print('📝 Registrando nuevo usuario...');

      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (userCredential.user != null) {
        print('✅ Usuario creado: ${userCredential.user!.uid}');

        await userCredential.user!.updateDisplayName(nombre);

        _user = AppUser(
          id: userCredential.user!.uid,
          email: email,
          displayName: nombre,
          stats: UserStats(
            totalQuestions: 0,
            correctAnswers: 0,
            accuracy: 0.0,
            streak: 0,
            totalPoints: 0,
            subjectStats: {
              'matemáticas': UnifiedSubjectStats.fromLegacy(
                subjectName: 'matemáticas', correct: 0, total: 0, averageScore: 0.0),
              'lenguaje': UnifiedSubjectStats.fromLegacy(
                subjectName: 'lenguaje', correct: 0, total: 0, averageScore: 0.0),
              'ciencias': UnifiedSubjectStats.fromLegacy(
                subjectName: 'ciencias', correct: 0, total: 0, averageScore: 0.0),
              'sociales': UnifiedSubjectStats.fromLegacy(
                subjectName: 'sociales', correct: 0, total: 0, averageScore: 0.0),
              'inglés': UnifiedSubjectStats.fromLegacy(
                subjectName: 'inglés', correct: 0, total: 0, averageScore: 0.0),
              'filosofía': UnifiedSubjectStats.fromLegacy(
                subjectName: 'filosofía', correct: 0, total: 0, averageScore: 0.0),
            },
          ),
        );

        await _firestore.collection('usuarios').doc(userCredential.user!.uid).set({
          'uid': userCredential.user!.uid,
          'nombre': nombre,
          'email': email,
          'fechaRegistro': FieldValue.serverTimestamp(),
          'progresoGeneral': 0,
          'simulacrosCompletados': 0,
          'puntajePromedio': 0,
          'materias': {
            'matemáticas': {'progreso': 0, 'puntaje': 0},
            'lenguaje': {'progreso': 0, 'puntaje': 0},
            'ciencias': {'progreso': 0, 'puntaje': 0},
            'sociales': {'progreso': 0, 'puntaje': 0},
            'inglés': {'progreso': 0, 'puntaje': 0},
            'filosofía': {'progreso': 0, 'puntaje': 0},
          },
          'historial': [],
        });

        print('✅ Datos guardados en Firestore');

        await userCredential.user!.sendEmailVerification();
        print('📧 Email de verificación enviado');

        await _loadUserData();
        await _saveUserStats();

        _isLoading = false;
        notifyListeners();
        return true;
      }

      _isLoading = false;
      _errorMessage = 'Error al crear el usuario';
      notifyListeners();
      return false;

    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      
      switch (e.code) {
        case 'weak-password':
          _errorMessage = 'La contraseña es muy débil. Usa al menos 6 caracteres.';
          break;
        case 'email-already-in-use':
          _errorMessage = 'Este correo ya está registrado. Intenta iniciar sesión.';
          break;
        case 'invalid-email':
          _errorMessage = 'El correo electrónico no es válido.';
          break;
        case 'operation-not-allowed':
          _errorMessage = 'Operación no permitida. Contacta al soporte.';
          break;
        default:
          _errorMessage = 'Error al registrar: ${e.message}';
      }
      
      print('❌ Error en registro: ${e.code}');
      notifyListeners();
      return false;

    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Error inesperado: $e';
      print('❌ Error inesperado en registro: $e');
      notifyListeners();
      return false;
    }
  }

  Future<bool> login(String email, String password) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      print('🔐 Intentando login con Firebase...');
      print('📧 Email: $email');
      
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (userCredential.user != null) {
        print('✅ Usuario autenticado: ${userCredential.user!.uid}');
        
        _user = AppUser(
          id: userCredential.user!.uid,
          email: userCredential.user!.email ?? '',
          displayName: userCredential.user!.displayName ?? 'Usuario',
          stats: UserStats(
            totalQuestions: 0,
            correctAnswers: 0,
            accuracy: 0.0,
            streak: 0,
            totalPoints: 0,
            subjectStats: {},
          ),
        );
        
        await _loadUserData();
        await _loadUserStatsFromFirestore();
        
        _isLoading = false;
        notifyListeners();
        
        print('✅ Login exitoso con estadísticas cargadas');
        return true;
      }

      _isLoading = false;
      _errorMessage = 'Error al iniciar sesión';
      notifyListeners();
      return false;

    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      
      switch (e.code) {
        case 'user-not-found':
          _errorMessage = 'No existe una cuenta con este correo. Regístrate primero.';
          break;
        case 'wrong-password':
          _errorMessage = 'Contraseña incorrecta. Intenta nuevamente.';
          break;
        case 'invalid-email':
          _errorMessage = 'El correo electrónico no es válido.';
          break;
        case 'user-disabled':
          _errorMessage = 'Esta cuenta ha sido deshabilitada.';
          break;
        case 'too-many-requests':
          _errorMessage = 'Demasiados intentos fallidos. Intenta más tarde.';
          break;
        case 'network-request-failed':
          _errorMessage = 'Error de conexión. Verifica tu internet.';
          break;
        default:
          _errorMessage = 'Error al iniciar sesión: ${e.message}';
      }
      
      print('❌ Error Firebase: ${e.code}');
      notifyListeners();
      return false;

    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Error inesperado: $e';
      print('❌ Error inesperado: $e');
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    try {
      print('');
      print('═══════════════════════════════════════');
      print('🚪 CERRANDO SESIÓN');
      print('═══════════════════════════════════════');
      
      if (_user != null) {
        print('💾 Guardando estadísticas antes de logout...');
        await _saveUserStats();
        print('✅ Estadísticas guardadas');
      }
      
      await _auth.signOut();
      
      _user = null;
      _userData = null;
      _errorMessage = null;
      
      print('👋 Sesión cerrada correctamente');
      print('ℹ️ Los datos locales se mantienen para próximo login');
      print('═══════════════════════════════════════');
      print('');
      
      notifyListeners();
    } catch (e) {
      print('❌ Error al cerrar sesión: $e');
    }
  }

  Future<void> _loadUserStatsFromFirestore() async {
    if (_auth.currentUser == null) {
      print('⚠️ No hay usuario de Firebase autenticado');
      return;
    }

    try {
      print('☁️ Cargando estadísticas desde Firestore...');

      final doc = await _firestore
          .collection('usuarios')
          .doc(_auth.currentUser!.uid)
          .get();

      if (!doc.exists) {
        print('⚠️ No hay documento en Firestore, usuario nuevo');
        return;
      }

      final data = doc.data();
      if (data == null || data['stats'] == null) {
        print('⚠️ No hay campo stats en Firestore');
        return;
      }

      print('📊 Parseando estadísticas de Firestore...');

      Map<String, UnifiedSubjectStats> subjectStatsMap = {};
      
      if (data['stats']['subjectStats'] != null) {
        final subjectStatsData = data['stats']['subjectStats'] as Map<String, dynamic>;
        
        subjectStatsData.forEach((key, value) {
          try {
            subjectStatsMap[key] = UnifiedSubjectStats(
              subjectName: key,
              totalQuestions: value['totalQuestions'] ?? 0,
              correctAnswers: value['correctAnswers'] ?? 0,
              incorrectAnswers: value['incorrectAnswers'] ?? 0,
              accuracy: (value['accuracy'] ?? 0.0).toDouble(),
              progress: (value['progress'] ?? 0.0).toDouble(),
              currentStreak: value['currentStreak'] ?? 0,
              bestStreak: value['bestStreak'] ?? 0,
              quizzesTaken: value['quizzesTaken'] ?? 0,
              recentScores: value['recentScores'] != null 
                  ? List<double>.from(value['recentScores'])
                  : [],
              averageScore: (value['averageScore'] ?? 0.0).toDouble(),
              lastStudyDate: value['lastStudyDate'] != null
                  ? DateTime.parse(value['lastStudyDate'])
                  : null,
              lastUpdated: value['lastUpdated'] != null
                  ? DateTime.parse(value['lastUpdated'])
                  : DateTime.now(),
              targetQuestions: value['targetQuestions'] ?? 50,
              averageTimePerQuestion: (value['averageTimePerQuestion'] ?? 0.0).toDouble(),
            );
          } catch (e) {
            print('⚠️ Error parseando materia $key: $e');
          }
        });
      }

      final stats = UserStats(
        totalQuestions: data['stats']['totalQuestions'] ?? 0,
        correctAnswers: data['stats']['correctAnswers'] ?? 0,
        accuracy: (data['stats']['accuracy'] ?? 0.0).toDouble(),
        streak: data['stats']['streak'] ?? 0,
        totalPoints: data['stats']['totalPoints'] ?? 0,
        subjectStats: subjectStatsMap,
      );

      _user = _user!.copyWith(stats: stats);

      print('✅ Estadísticas cargadas desde Firestore:');
      print('   - Total preguntas: ${stats.totalQuestions}');
      print('   - Correctas: ${stats.correctAnswers}');
      print('   - Precisión: ${stats.accuracy.toStringAsFixed(1)}%');
      print('   - Materias: ${stats.subjectStats.length}');
      
      stats.subjectStats.forEach((key, value) {
        if (value.totalQuestions > 0) {
          print('   📚 $key: ${value.totalQuestions} preguntas, ${value.accuracy.toStringAsFixed(1)}%');
        }
      });

      await _saveUserStats();
      notifyListeners();

    } catch (e, stackTrace) {
      print('❌ Error al cargar desde Firestore: $e');
      print('Stack trace: $stackTrace');
    }
  }

  Future<bool> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      print('📧 Email de recuperación enviado');
      return true;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
          _errorMessage = 'No existe una cuenta con este correo.';
          break;
        case 'invalid-email':
          _errorMessage = 'El correo electrónico no es válido.';
          break;
        default:
          _errorMessage = 'Error: ${e.message}';
      }
      print('❌ Error al enviar email de recuperación: ${e.code}');
      notifyListeners();
      return false;
    }
  }

  Future<bool> sendVerificationEmail() async {
    User? firebaseUser = _auth.currentUser;
    if (firebaseUser == null) return false;

    try {
      await firebaseUser.sendEmailVerification();
      print('📧 Email de verificación reenviado');
      return true;
    } catch (e) {
      print('❌ Error al enviar email de verificación: $e');
      return false;
    }
  }

  Future<void> reloadUser() async {
    User? firebaseUser = _auth.currentUser;
    if (firebaseUser == null) return;
    
    try {
      await firebaseUser.reload();
      firebaseUser = _auth.currentUser;
      notifyListeners();
    } catch (e) {
      print('❌ Error al recargar usuario: $e');
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // ============================================
  // MÉTODOS DE FIRESTORE
  // ============================================

  Future<void> _loadUserData() async {
    if (_user == null) return;

    try {
      DocumentSnapshot doc = await _firestore
          .collection('usuarios')
          .doc(_user!.id)
          .get();

      if (doc.exists) {
        _userData = doc.data() as Map<String, dynamic>?;
        print('✅ Datos del usuario cargados desde Firestore');
      } else {
        print('⚠️ Documento de usuario no existe, creándolo...');
        await _firestore.collection('usuarios').doc(_user!.id).set({
          'uid': _user!.id,
          'nombre': _user!.displayName,
          'email': _user!.email,
          'fechaRegistro': FieldValue.serverTimestamp(),
          'progresoGeneral': 0,
          'simulacrosCompletados': 0,
          'puntajePromedio': 0,
          'materias': {
            'matemáticas': {'progreso': 0, 'puntaje': 0},
            'lenguaje': {'progreso': 0, 'puntaje': 0},
            'ciencias': {'progreso': 0, 'puntaje': 0},
            'sociales': {'progreso': 0, 'puntaje': 0},
            'inglés': {'progreso': 0, 'puntaje': 0},
            'filosofía': {'progreso': 0, 'puntaje': 0},
          },
          'historial': [],
        });
        await _loadUserData();
      }
      notifyListeners();
    } catch (e) {
      print('❌ Error al cargar datos del usuario: $e');
    }
  }

  Future<void> updateUserProgress({
    required String materia,
    required int progreso,
    required int puntaje,
  }) async {
    if (_user == null) return;

    try {
      await _firestore.collection('usuarios').doc(_user!.id).update({
        'materias.$materia.progreso': progreso,
        'materias.$materia.puntaje': puntaje,
      });

      DocumentSnapshot userDoc = await _firestore
          .collection('usuarios')
          .doc(_user!.id)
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

        await _firestore.collection('usuarios').doc(_user!.id).update({
          'progresoGeneral': progresoGeneral,
          'puntajePromedio': puntajePromedio,
        });

        await _loadUserData();
      }

      print('✅ Progreso actualizado');
    } catch (e) {
      print('❌ Error al actualizar progreso: $e');
    }
  }

  Future<void> addSimulacroCompletado({
    required String materia,
    required int puntaje,
    required int totalPreguntas,
    required int respuestasCorrectas,
  }) async {
    if (_user == null) return;

    try {
      await _firestore.collection('usuarios').doc(_user!.id).update({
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

      await _loadUserData();
      print('✅ Simulacro guardado');
    } catch (e) {
      print('❌ Error al guardar simulacro: $e');
    }
  }

  // ============================================
  // MÉTODOS DE ESTADÍSTICAS
  // ============================================
  
  bool hasStudiedToday() {
    if (_user == null || _user!.stats.lastStudyDate == null) {
      return false;
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lastStudy = _user!.stats.lastStudyDate!;
    final lastStudyDay = DateTime(lastStudy.year, lastStudy.month, lastStudy.day);

    return today.isAtSameMomentAs(lastStudyDay);
  }

  int getCurrentStreak() {
    return _user?.stats.streak ?? 0;
  }

  int getBestStreak() {
    return _user?.stats.bestStreak ?? 0;
  }

  Future<void> _saveUserToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (_user != null) {
      await prefs.setString('user', jsonEncode(_user!.toJson()));
      print('💾 Usuario guardado en SharedPreferences');
    }
  }

  Future<void> loadUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString('user');
    if (userJson != null) {
      _user = AppUser.fromJson(jsonDecode(userJson));
      print('📥 Usuario cargado desde SharedPreferences');
      notifyListeners();
    }
  }
  
  // ============================================
  // ⭐ MÉTODO PRINCIPAL: ACTUALIZAR ESTADÍSTICAS
  // ============================================

  Future<Map<String, dynamic>> updateStatsAfterQuiz({
    required QuizResult quizResult,
  }) async {
    // ═══════════════════════════════════════
    // 🛡️ VALIDACIONES ANTI-DUPLICACIÓN
    // ═══════════════════════════════════════
    
    // Validación 1: Verificar si ya se está guardando
    if (_isSavingStats) {
      print('⚠️ DUPLICACIÓN DETECTADA: Ya se están guardando estadísticas');
      print('   QuizResult ID: ${quizResult.id}');
      return _emptyProgressResponse();
    }

    // Validación 2: Verificar si este resultado ya fue procesado
    if (_processedResultIds.contains(quizResult.id)) {
      print('⚠️ DUPLICACIÓN DETECTADA: Resultado ${quizResult.id} ya procesado');
      print('   Total procesados: ${_processedResultIds.length}');
      return _emptyProgressResponse();
    }

    // Validación 3: Usuario autenticado
    if (_user == null) {
      print('❌ ERROR: Usuario no autenticado');
      return _emptyProgressResponse();
    }

    // Validación 4: QuizResult válido
    if (quizResult.totalQuestions <= 0) {
      print('❌ ERROR: QuizResult inválido (totalQuestions = ${quizResult.totalQuestions})');
      return _emptyProgressResponse();
    }

    // ═══════════════════════════════════════
    // 🚀 INICIO DE ACTUALIZACIÓN
    // ═══════════════════════════════════════
    _isSavingStats = true;
    _processedResultIds.add(quizResult.id);

    print('');
    print('╔════════════════════════════════════╗');
    print('║  📊 ACTUALIZANDO ESTADÍSTICAS      ║');
    print('╚════════════════════════════════════╝');
    print('🆔 Result ID: ${quizResult.id}');
    print('📚 Materia: ${quizResult.subject}');
    print('📊 Score: ${quizResult.score}/${quizResult.totalQuestions}');
    print('🎯 Precisión: ${quizResult.accuracy.toStringAsFixed(1)}%');
    print('🔢 Total procesados: ${_processedResultIds.length}');
    print('');

    try {
      final currentStats = _user!.stats;
      final previousTotalXP = _user!.totalXP ?? currentStats.totalXP;
      final previousLevel = XPSystem.calculateLevel(previousTotalXP);

      // ═══════════════════════════════════════
      // 1️⃣ CALCULAR XP GANADO
      // ═══════════════════════════════════════
      final baseXP = quizResult.score * 10;
      var bonusXP = 0;

      if (quizResult.accuracy >= 90) {
        bonusXP = 50;
        print('🌟 Bonus excelencia (≥90%): +50 XP');
      } else if (quizResult.accuracy >= 80) {
        bonusXP = 30;
        print('⭐ Bonus buen desempeño (≥80%): +30 XP');
      } else if (quizResult.accuracy >= 70) {
        bonusXP = 15;
        print('✨ Bonus aprobado (≥70%): +15 XP');
      }

      final totalXPEarned = baseXP + bonusXP;
      
      print('💎 XP Base: $baseXP');
      if (bonusXP > 0) print('🎁 XP Bonus: $bonusXP');
      print('💰 XP Total ganado: $totalXPEarned');
      print('');

      // ═══════════════════════════════════════
      // 2️⃣ ACTUALIZAR RACHA
      // ═══════════════════════════════════════
      const streakThreshold = 60;
      final previousStreak = currentStats.streak;
      final previousBestStreak = currentStats.bestStreak ?? previousStreak;

      int newStreak;
      bool streakIncreased = false;

      if (quizResult.accuracy >= streakThreshold) {
        newStreak = previousStreak + 1;
        streakIncreased = true;
        print('🔥 ¡RACHA INCREMENTADA! $previousStreak → $newStreak');
      } else {
        newStreak = 0;
        if (previousStreak > 0) {
          print('💔 Racha perdida (precisión: ${quizResult.accuracy.toStringAsFixed(1)}% < $streakThreshold%)');
        }
      }

      final newBestStreak = newStreak > previousBestStreak ? newStreak : previousBestStreak;
      
      if (newStreak > previousBestStreak) {
        print('🏆 ¡NUEVO RÉCORD DE RACHA! $newBestStreak');
      }
      print('');

      // ═══════════════════════════════════════
      // 3️⃣ ACTUALIZAR ESTADÍSTICAS GLOBALES
      // ═══════════════════════════════════════
      final newTotalQuestions = currentStats.totalQuestions + quizResult.totalQuestions;
      final newCorrectAnswers = currentStats.correctAnswers + quizResult.score;
      final newAccuracy = StatsCalculator.calculateAccuracy(
        newCorrectAnswers,
        newTotalQuestions,
      );
      final newTotalPoints = currentStats.totalPoints + totalXPEarned;
      final newTotalXP = previousTotalXP + totalXPEarned;

      print('📈 Estadísticas globales:');
      print('   Antes: ${currentStats.correctAnswers}/${currentStats.totalQuestions} (${currentStats.accuracy.toStringAsFixed(1)}%)');
      print('   Ahora: $newCorrectAnswers/$newTotalQuestions (${newAccuracy.toStringAsFixed(1)}%)');
      print('   XP: $previousTotalXP → $newTotalXP (+$totalXPEarned)');
      print('');

      // ═══════════════════════════════════════
      // 4️⃣ ACTUALIZAR ESTADÍSTICAS POR MATERIA
      // ═══════════════════════════════════════
      final updatedSubjectStats = Map<String, UnifiedSubjectStats>.from(
        currentStats.subjectStats,
      );
      final subjectKey = quizResult.subject.toLowerCase();

      print('📚 Actualizando materia: $subjectKey');

      if (updatedSubjectStats.containsKey(subjectKey)) {
        final prevStats = updatedSubjectStats[subjectKey]!;
        
        print('   Estado previo:');
        print('   - Preguntas: ${prevStats.totalQuestions}');
        print('   - Correctas: ${prevStats.correctAnswers}');
        print('   - Precisión: ${prevStats.accuracy.toStringAsFixed(1)}%');
        print('   - Quizzes: ${prevStats.quizzesTaken}');
        
        updatedSubjectStats[subjectKey] = StatsCalculator.updateStatsAfterQuiz(
          prevStats,
          quizResult,
        );
        
        print('   Estado nuevo:');
        print('   - Preguntas: ${updatedSubjectStats[subjectKey]!.totalQuestions}');
        print('   - Correctas: ${updatedSubjectStats[subjectKey]!.correctAnswers}');
        print('   - Precisión: ${updatedSubjectStats[subjectKey]!.accuracy.toStringAsFixed(1)}%');
        print('   - Quizzes: ${updatedSubjectStats[subjectKey]!.quizzesTaken}');
      } else {
        print('   ⭐ Primera vez en esta materia');
        
        updatedSubjectStats[subjectKey] = UnifiedSubjectStats(
          subjectName: subjectKey,
          questionsAttempted: quizResult.totalQuestions,
          correctAnswers: quizResult.score,
          quizzesTaken: 1,
          averageScore: quizResult.accuracy,
          totalXP: totalXPEarned,
          totalQuestions: quizResult.totalQuestions,
          accuracy: quizResult.accuracy,
        );
        
        print('   - Preguntas: ${quizResult.totalQuestions}');
        print('   - Correctas: ${quizResult.score}');
        print('   - Precisión: ${quizResult.accuracy.toStringAsFixed(1)}%');
      }
      print('');

      // ═══════════════════════════════════════
      // 5️⃣ VERIFICAR NIVEL Y LOGROS
      // ═══════════════════════════════════════
      final newLevel = XPSystem.calculateLevel(newTotalXP);
      final leveledUp = newLevel > previousLevel;

      if (leveledUp) {
        print('🎉 ¡NIVEL SUBIDO! $previousLevel → $newLevel');
      } else {
        print('📊 Nivel actual: $newLevel');
      }

      final totalQuizzesTaken = updatedSubjectStats.values
          .fold<int>(0, (sum, stats) => sum + stats.quizzesTaken);

      final unlockedAchievements = XPSystem.checkAchievements(
        totalQuestions: newTotalQuestions,
        correctAnswers: newCorrectAnswers,
        accuracy: newAccuracy,
        streak: newStreak,
        quizzesTaken: totalQuizzesTaken,
        level: newLevel,
      );

      final achievementIds = unlockedAchievements.map((a) => a.id).toList();
      final previousAchievements = currentStats.unlockedAchievements ?? [];
      final newlyUnlocked = achievementIds
          .where((id) => !previousAchievements.contains(id))
          .toList();

      print('🏆 Logros:');
      print('   Total desbloqueados: ${achievementIds.length}');
      print('   Nuevos en este quiz: ${newlyUnlocked.length}');
      
      if (newlyUnlocked.isNotEmpty) {
        print('   🎊 Nuevos logros:');
        for (final id in newlyUnlocked) {
          final achievement = unlockedAchievements.firstWhere((a) => a.id == id);
          print('      - ${achievement.id}');
        }
      }
      print('');

      // ═══════════════════════════════════════
      // 6️⃣ CREAR NUEVAS ESTADÍSTICAS
      // ═══════════════════════════════════════
      final newStats = currentStats.copyWith(
        totalQuestions: newTotalQuestions,
        correctAnswers: newCorrectAnswers,
        accuracy: newAccuracy,
        totalPoints: newTotalPoints,
        totalXP: newTotalXP,
        streak: newStreak,
        bestStreak: newBestStreak,
        subjectStats: updatedSubjectStats,
        unlockedAchievements: achievementIds,
        lastStudyDate: DateTime.now(),
      );

      // ⭐ VALIDAR ESTADÍSTICAS
      if (!_validateStats(newStats)) {
        print('❌ ERROR: Estadísticas inválidas detectadas');
        print('   Abortando actualización...');
        _processedResultIds.remove(quizResult.id);
        return _emptyProgressResponse();
      }

      // ═══════════════════════════════════════
      // 7️⃣ ACTUALIZAR USUARIO Y GUARDAR
      // ═══════════════════════════════════════
      _user = _user!.copyWith(
        stats: newStats,
        totalXP: newTotalXP,
        lastStudyDate: DateTime.now(),
        unlockedAchievements: achievementIds,
      );

      print('💾 Guardando estadísticas...');
      
      // ⭐ GUARDAR LOCALMENTE (SharedPreferences)
      await _saveUserStats();
      print('✅ Guardado en SharedPreferences');
      
      // ⭐ GUARDAR EN FIRESTORE (si está disponible)
      if (_auth.currentUser != null) {
        try {
          await _saveToFirestore();
          print('☁️ ✅ Sincronizado con Firestore');
        } catch (e) {
          print('⚠️ Error al sincronizar con Firestore: $e');
          print('   (Los datos están guardados localmente)');
        }
      } else {
        print('ℹ️ Usuario local, sin sincronización con Firestore');
      }
      
      print('');
      print('╔════════════════════════════════════╗');
      print('║  ✅ ACTUALIZACIÓN EXITOSA          ║');
      print('╚════════════════════════════════════╝');
      print('');
      
      notifyListeners();

      // Limpiar IDs antiguos
      _cleanProcessedIds();

      // ═══════════════════════════════════════
      // 8️⃣ RETORNAR INFORMACIÓN DE PROGRESO
      // ═══════════════════════════════════════
      return {
        'leveledUp': leveledUp,
        'previousLevel': previousLevel,
        'newLevel': newLevel,
        'xpEarned': totalXPEarned,
        'newTotalXP': newTotalXP,
        'streakIncreased': streakIncreased,
        'newStreak': newStreak,
        'isNewRecord': newStreak > previousBestStreak,
        'newlyUnlocked': newlyUnlocked,
        'totalAchievements': achievementIds.length,
      };
      
    } catch (e, stackTrace) {
      print('');
      print('╔════════════════════════════════════╗');
      print('║  ❌ ERROR AL ACTUALIZAR            ║');
      print('╚════════════════════════════════════╝');
      print('Error: $e');
      print('Stack trace:');
      print(stackTrace);
      print('');
      
      // Remover de procesados para permitir reintento
      _processedResultIds.remove(quizResult.id);
      
      return _emptyProgressResponse();
    } finally {
      _isSavingStats = false;
    }
  }

  // ============================================
  // MÉTODOS AUXILIARES PARA ESTADÍSTICAS
  // ============================================

  /// Retorna respuesta vacía en caso de error
  Map<String, dynamic> _emptyProgressResponse() {
    return {
      'leveledUp': false,
      'previousLevel': 0,
      'newLevel': 0,
      'xpEarned': 0,
      'newTotalXP': 0,
      'streakIncreased': false,
      'newStreak': 0,
      'isNewRecord': false,
      'newlyUnlocked': <String>[],
      'totalAchievements': 0,
    };
  }

  /// Valida que las estadísticas sean consistentes
  bool _validateStats(UserStats stats) {
    // Validar que los totales no sean negativos
    if (stats.totalQuestions < 0 || 
        stats.correctAnswers < 0 || 
        stats.totalPoints < 0 ||
        stats.totalXP < 0) {
      print('❌ Validación fallida: Valores negativos');
      return false;
    }

    // Validar que las correctas no excedan el total
    if (stats.correctAnswers > stats.totalQuestions) {
      print('❌ Validación fallida: Correctas (${stats.correctAnswers}) > Total (${stats.totalQuestions})');
      return false;
    }

    // Validar precisión
    if (stats.accuracy < 0 || stats.accuracy > 100) {
      print('❌ Validación fallida: Precisión inválida (${stats.accuracy}%)');
      return false;
    }

    // Validar racha
    if (stats.streak < 0) {
      print('❌ Validación fallida: Racha negativa (${stats.streak})');
      return false;
    }

    return true;
  }

  /// Limpia IDs procesados antiguos (evitar memory leaks)
  void _cleanProcessedIds() {
    if (_processedResultIds.length > 100) {
      print('🧹 Limpiando IDs procesados (${_processedResultIds.length} → 50)');
      final idsToKeep = _processedResultIds.skip(_processedResultIds.length - 50).toList();
      _processedResultIds.clear();
      _processedResultIds.addAll(idsToKeep);
    }
  }

  /// ⭐ Limpia manualmente los IDs procesados (útil para testing)
  void clearProcessedResults() {
    final count = _processedResultIds.length;
    _processedResultIds.clear();
    print('🧹 IDs procesados limpiados: $count → 0');
  }

  /// ⭐ Verifica si un resultado ya fue procesado
  bool isResultProcessed(String resultId) {
    return _processedResultIds.contains(resultId);
  }

  /// ⭐ Obtiene el número de resultados procesados
  int get processedResultsCount => _processedResultIds.length;

  @Deprecated('Use updateStatsAfterQuiz() instead')
  Future<Map<String, dynamic>> updateStatsFromQuizResult(QuizResult quizResult) async {
    print('⚠️ DEPRECADO: updateStatsFromQuizResult() - Use updateStatsAfterQuiz()');
    return updateStatsAfterQuiz(quizResult: quizResult);
  }

  void updateUserStatsFromQuizProvider({
    required int totalQuestions,
    required int correctAnswers,
    required double accuracy,
    required Map<String, UnifiedSubjectStats> subjectStats,
  }) {
    if (_user != null) {
      _user = _user!.copyWith(
        stats: _user!.stats.copyWith(
          totalQuestions: totalQuestions,
          correctAnswers: correctAnswers,
          accuracy: accuracy,
          subjectStats: subjectStats,
        ),
      );
      notifyListeners();
    }
  }

  // ============================================
  // PERSISTENCIA LOCAL Y FIRESTORE
  // ============================================

  /// Guardar estadísticas en SharedPreferences y Firestore
  Future<void> _saveUserStats() async {
    if (_user == null) {
      print('⚠️ No hay usuario para guardar');
      return;
    }

    try {
      // 1️⃣ Guardar en SharedPreferences (local)
      final prefs = await SharedPreferences.getInstance();
      final userJson = jsonEncode(_user!.toJson());
      await prefs.setString('current_user', userJson);
      
      print('💾 Usuario guardado localmente');
      print('   - Total preguntas: ${_user!.stats.totalQuestions}');
      print('   - Correctas: ${_user!.stats.correctAnswers}');
      print('   - Precisión: ${_user!.stats.accuracy.toStringAsFixed(1)}%');
      print('   - Materias: ${_user!.stats.subjectStats.length}');

      // 2️⃣ NO sincronizar con Firestore aquí (se hace en updateStatsAfterQuiz)
      
    } catch (e) {
      print('❌ Error al guardar usuario: $e');
    }
  }

  /// ⭐ Guardar en Firestore (llamado explícitamente después de actualizar stats)
  Future<void> _saveToFirestore() async {
    if (_user == null) {
      print('⚠️ No hay usuario para guardar en Firestore');
      return;
    }

    if (_auth.currentUser == null) {
      print('ℹ️ Usuario local, no se puede sincronizar con Firestore');
      return;
    }

    try {
      print('☁️ Guardando en Firestore...');

      // Convertir subjectStats a formato Firestore
      Map<String, dynamic> subjectStatsMap = {};
      _user!.stats.subjectStats.forEach((key, value) {
        subjectStatsMap[key] = {
          'totalQuestions': value.totalQuestions,
          'correctAnswers': value.correctAnswers,
          'incorrectAnswers': value.incorrectAnswers,
          'accuracy': value.accuracy,
          'progress': value.progress,
          'currentStreak': value.currentStreak,
          'bestStreak': value.bestStreak,
          'quizzesTaken': value.quizzesTaken,
          'recentScores': value.recentScores,
          'averageScore': value.averageScore,
          'lastStudyDate': value.lastStudyDate?.toIso8601String(),
          'lastUpdated': value.lastUpdated.toIso8601String(),
          'targetQuestions': value.targetQuestions ?? 50,
          'averageTimePerQuestion': value.averageTimePerQuestion ?? 0.0,
        };
      });

      // Guardar en Firestore con merge
      await _firestore.collection('usuarios').doc(_auth.currentUser!.uid).set({
        'uid': _user!.id,
        'nombre': _user!.displayName,
        'email': _user!.email,
        'stats': {
          'totalQuestions': _user!.stats.totalQuestions,
          'correctAnswers': _user!.stats.correctAnswers,
          'accuracy': _user!.stats.accuracy,
          'streak': _user!.stats.streak,
          'bestStreak': _user!.stats.bestStreak ?? 0,
          'totalPoints': _user!.stats.totalPoints,
          'totalXP': _user!.stats.totalXP,
          'level': _user!.stats.level,
          'unlockedAchievements': _user!.stats.unlockedAchievements ?? [],
          'lastStudyDate': _user!.stats.lastStudyDate?.toIso8601String(),
          'subjectStats': subjectStatsMap,
        },
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      print('✅ Datos guardados en Firestore exitosamente');
      
    } catch (e) {
      print('❌ Error al guardar en Firestore: $e');
      throw e; // Re-lanzar para manejar en updateStatsAfterQuiz
    }
  }

  /// Carga las estadísticas desde SharedPreferences
  Future<void> loadStats() async {
    if (_isLoadingStats) return;
    
    _isLoadingStats = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      final statsJson = prefs.getString('unified_stats');

      if (statsJson != null) {
        final Map<String, dynamic> decoded = json.decode(statsJson);
        
        _unifiedStats = decoded.map(
          (key, value) => MapEntry(
            key,
            UnifiedSubjectStats.fromJson(value),
          ),
        );
        
        print('✅ Estadísticas cargadas: ${_unifiedStats.length} materias');
        
        _unifiedStats.forEach((subject, stats) {
          print('   📚 $subject: ${stats.totalQuestions} preguntas, '
                '${stats.accuracy.toStringAsFixed(1)}% precisión');
        });
      } else {
        print('ℹ️ No hay estadísticas guardadas');
        _unifiedStats = {};
      }
    } catch (e) {
      print('❌ Error al cargar estadísticas: $e');
      _unifiedStats = {};
    } finally {
      _isLoadingStats = false;
      notifyListeners();
    }
  }

  // ============================================
  // COMPATIBILIDAD CON WEB / DEEP LINKS
  // ============================================

  Future<void> loginWithWebData({
    required String username,
    required String email,
    required String token,
    String? rol,
  }) async {
    try {
      print('🌐 Login desde web con datos: $username, $email');
      
      _isLoading = true;
      notifyListeners();
      
      _user = AppUser(
        id: token.hashCode.toString(),
        email: email,
        displayName: username,
        stats: UserStats(
          totalQuestions: 0,
          correctAnswers: 0,
          accuracy: 0.0,
          streak: 0,
          totalPoints: 0,
          subjectStats: {
            'matemáticas': UnifiedSubjectStats.fromLegacy(
              subjectName: 'matemáticas', correct: 0, total: 0, averageScore: 0.0),
            'lenguaje': UnifiedSubjectStats.fromLegacy(
              subjectName: 'lenguaje', correct: 0, total: 0, averageScore: 0.0),
            'ciencias': UnifiedSubjectStats.fromLegacy(
              subjectName: 'ciencias', correct: 0, total: 0, averageScore: 0.0),
            'sociales': UnifiedSubjectStats.fromLegacy(
              subjectName: 'sociales', correct: 0, total: 0, averageScore: 0.0),
            'inglés': UnifiedSubjectStats.fromLegacy(
              subjectName: 'inglés', correct: 0, total: 0, averageScore: 0.0),
            'filosofía': UnifiedSubjectStats.fromLegacy(
              subjectName: 'filosofía', correct: 0, total: 0, averageScore: 0.0),
          },
        ),
      );
      
      await loadStats();
      
      _isLoading = false;
      notifyListeners();
      
      print('✅ Login desde web completado exitosamente');
      
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Error en login desde web: $e';
      print('❌ Error en login desde web: $e');
      notifyListeners();
      throw e;
    }
  }

  // ============================================
  // MÉTODOS AUXILIARES
  // ============================================

  Future<void> refreshUserData() async {
    print('🔄 Refrescando datos del usuario...');
    await _initializeAuth();
  }

  UnifiedSubjectStats getSubjectStats(String subject) {
    final normalizedSubject = _normalizeSubject(subject);
    
    return _unifiedStats[normalizedSubject] ?? UnifiedSubjectStats(
      subjectName: normalizedSubject,
      accuracy: 0.0,
      progress: 0.0,
      totalQuestions: 0,
      correctAnswers: 0,
      incorrectAnswers: 0,
      recentScores: const [],
      lastUpdated: DateTime.now(),
      quizType: null,
      averageScore: 0.0,
      currentStreak: 0,
      bestStreak: 0,
      quizzesTaken: 0,
      targetQuestions: 50,
      lastStudyDate: null,
      averageTimePerQuestion: 0.0,
    );
  }

  double getSubjectAccuracy(String key) {
    final stats = getSubjectStats(key);
    return stats.accuracy;
  }

  Map<String, dynamic> getDashboardStats() {
    if (_user?.stats == null) {
      return {
        'totalQuestions': 0,
        'correctAnswers': 0,
        'accuracy': 0.0,
        'hasData': false,
      };
    }

    UserStats stats = _user!.stats;
    
    return {
      'totalQuestions': stats.totalQuestions,
      'correctAnswers': stats.correctAnswers,
      'accuracy': stats.accuracy,
      'level': stats.level,
      'streak': stats.streak,
      'totalPoints': stats.totalPoints,
      'subjectStats': stats.subjectStats,
      'hasData': stats.totalQuestions > 0,
    };
  }

  Future<void> resetStats() async {
    if (_user == null) return;

    _user = _user!.copyWith(
      stats: UserStats(
        totalQuestions: 0,
        correctAnswers: 0,
        accuracy: 0.0,
        streak: 0,
        totalPoints: 0,
        subjectStats: {
          'matemáticas': UnifiedSubjectStats.fromLegacy(
            subjectName: 'matemáticas', correct: 0, total: 0, averageScore: 0.0),
          'lenguaje': UnifiedSubjectStats.fromLegacy(
            subjectName: 'lenguaje', correct: 0, total: 0, averageScore: 0.0),
          'ciencias': UnifiedSubjectStats.fromLegacy(
            subjectName: 'ciencias', correct: 0, total: 0, averageScore: 0.0),
          'sociales': UnifiedSubjectStats.fromLegacy(
            subjectName: 'sociales', correct: 0, total: 0, averageScore: 0.0),
          'inglés': UnifiedSubjectStats.fromLegacy(
            subjectName: 'inglés', correct: 0, total: 0, averageScore: 0.0),
          'filosofía': UnifiedSubjectStats.fromLegacy(
            subjectName: 'filosofía', correct: 0, total: 0, averageScore: 0.0),
        },
      ),
    );

    // Limpiar IDs procesados al resetear
    clearProcessedResults();

    await _saveUserStats();
    notifyListeners();
    
    print('🔄 Estadísticas reseteadas');
  }

  Map<String, dynamic> getGlobalStats() {
    return StatsCalculator.calculateGlobalStats(_unifiedStats);
  }

  void updateUserStats(UserStats newStats) {
    if (_user != null) {
      _user = _user!.copyWith(stats: newStats);
      notifyListeners();
    }
  }

  Future<void> addXP(int xpToAdd) async {
    if (_user == null) return;

    final newTotalPoints = _user!.stats.totalPoints + xpToAdd;
    
    _user = _user!.copyWith(
      stats: _user!.stats.copyWith(
        totalPoints: newTotalPoints,
      ),
    );

    await _saveUserStats();
    notifyListeners();
    
    print('✨ XP agregado: +$xpToAdd (Total: $newTotalPoints)');
  }

  void migrateOldStatsIfNeeded(Map<String, dynamic> oldJson) {
    if (oldJson.containsKey('subjectStats')) {
      Map<String, UnifiedSubjectStats> migrated = {};
      oldJson['subjectStats'].forEach((key, value) {
        migrated[key] = UnifiedSubjectStats.fromSubjectStats(value);
      });
      
      if (_user != null) {
        _user = _user!.copyWith(
          stats: UserStats(
            totalQuestions: oldJson['totalQuestions'] ?? 0,
            correctAnswers: oldJson['correctAnswers'] ?? 0,
            accuracy: (oldJson['accuracy'] ?? 0.0).toDouble(),
            streak: oldJson['streak'] ?? 0,
            totalPoints: oldJson['totalPoints'] ?? 0,
            subjectStats: migrated,
          ),
        );
        notifyListeners();
      }
    }
  }

  void debugAuthState() {
    print('🔍 DEBUG - Estado de AuthProvider:');
    print('   Usuario logueado: ${_user != null}');
    if (_user != null) {
      print('   ID: ${_user!.id}');
      print('   Email: ${_user!.email}');
      print('   Nombre: ${_user!.displayName}');
      print('   Total preguntas: ${_user!.stats.totalQuestions}');
      print('   Respuestas correctas: ${_user!.stats.correctAnswers}');
      print('   Precisión: ${_user!.stats.accuracy.toStringAsFixed(1)}%');
      print('   Resultados procesados: ${_processedResultIds.length}');
      print('   Materias con datos:');
      _user!.stats.subjectStats.forEach((subject, stats) {
        if (stats.totalQuestions > 0) {
          print('     $subject: ${stats.correctAnswers}/${stats.totalQuestions} (${stats.accuracy.toStringAsFixed(1)}%)');
        }
      });
    }
  }

  String _getSubjectKey(String quizSubject) {
    const Map<String, String> subjectMapping = {
      'matemáticas': 'matemáticas',
      'lenguaje': 'lenguaje',
      'ciencias': 'ciencias',
      'sociales': 'sociales',
      'inglés': 'inglés',
      'filosofía': 'filosofía',
      'diagnostico_inicial': 'diagnóstico',
      'simulacro_completo': 'simulacro',
      'practica_mixta': 'práctica',
    };

    return subjectMapping[quizSubject.toLowerCase()] ?? quizSubject;
  }

  int _calculateLevel(int totalQuestions) {
    if (totalQuestions < 10) return 1;
    if (totalQuestions < 50) return 2;
    if (totalQuestions < 100) return 3;
    if (totalQuestions < 200) return 4;
    if (totalQuestions < 500) return 5;
    return 6;
  }
}