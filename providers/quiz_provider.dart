// providers/quiz_provider.dart
// providers/quiz_provider.dart
import 'package:flutter/foundation.dart';
import 'dart:math';
import '../models/question.dart';
import '../models/quiz_result.dart';
import '../models/question_result.dart';
import 'package:icfes_app/models/user.dart';
import '../providers/auth_provider.dart' as AuthProv;
import 'package:icfes_app/models/unified_stats.dart';
import 'package:icfes_app/utils/stats_calculator.dart';
import 'package:provider/provider.dart';
import 'package:flutter/scheduler.dart'; 
import 'package:collection/collection.dart';

// MÉTODO AUXILIAR MEJORADO: Normalizar nombres de materias
String normalizeSubjectName(String subject) {
  String normalized = subject.toLowerCase().trim();
  
  const Map<String, String> subjectMapping = {
    'matemática': 'matemáticas',
    'matematica': 'matemáticas',
    'mathematics': 'matemáticas',
    'matematicas': 'matemáticas',
    'math': 'matemáticas',
    'lectura': 'lenguaje',
    'lenguaje_y_literatura': 'lenguaje',
    'español': 'lenguaje',
    'literatura': 'lenguaje',
    'reading': 'lenguaje',
    'ciencias_naturales': 'ciencias',
    'naturales': 'ciencias',
    'biologia': 'ciencias',
    'fisica': 'ciencias',
    'quimica': 'ciencias',
    'sciences': 'ciencias',
    'ciencias_sociales': 'sociales',
    'historia': 'sociales',
    'geografia': 'sociales',
    'social_studies': 'sociales',
    'english': 'inglés',
    'ingles': 'inglés',
    'ingles_como_lengua_extranjera': 'inglés',
    'filosofia': 'filosofía',
    'philosophy': 'filosofía',
    'etica': 'filosofía',
  };
  
  return subjectMapping[normalized] ?? normalized;
}

class QuizProvider with ChangeNotifier {
  // ============================================
  // VARIABLES DE ESTADO
  // ============================================
  List<Question> _questions = [];
  List<Question> _currentQuiz = [];
  int _currentQuestionIndex = 0;
  List<QuestionResult> _answers = [];
  int _timeSpent = 0;
  String _currentSubject = '';
  bool _questionsLoaded = false;
  int correctCount = 0;
  String? userId;
  int incorrectCount = 0;
  int totalTime = 0;
  String resultSubject = '';
  int score = 0;
  int _score = 0;
  bool _quizCompleted = false;
  
  // ⭐ ÚNICA BANDERA DE GUARDADO (consolidada)
  bool _isSavingResult = false;
  
  DateTime? _quizStartTime;
  QuizResult? _lastResult;
  
  // ⭐ ID del último resultado guardado (para evitar duplicados)
  String? _lastSavedResultId;
  
  // Estadísticas
  Map<String, List<QuizResult>> _quizHistory = {};
  Map<String, UnifiedSubjectStats> _unifiedStats = {};
  Map<int, int> _userAnswers = {};

  // ============================================
  // GETTERS
  // ============================================
  List<Question> get questions => _questions;
  List<Question> get currentQuiz => _currentQuiz;
  int get currentQuestionIndex => _currentQuestionIndex;
  Question? get currentQuestion => _currentQuiz.isNotEmpty && 
      _currentQuestionIndex < _currentQuiz.length
      ? _currentQuiz[_currentQuestionIndex]
      : null;
  List<QuestionResult> get answers => _answers;
  Map<int, int> get userAnswers => _userAnswers;
  int get timeSpent => _timeSpent;
  String get currentSubject => _currentSubject;
  bool get questionsLoaded => _questionsLoaded;
  bool get isSavingResult => _isSavingResult;
  QuizResult? get lastResult => _lastResult;
  Map<String, UnifiedSubjectStats> get unifiedStats => _unifiedStats;
  Map<String, List<QuizResult>> get quizHistory => _quizHistory;
  String get subject => _currentSubject.isNotEmpty ? _currentSubject : '';
  String get normalizedSubject => normalizeSubjectName(subject);

  int get elapsedTime {
    if (_quizStartTime == null) return _timeSpent;
    return DateTime.now().difference(_quizStartTime!).inSeconds;
  }

  double get quizProgress {
    if (_currentQuiz.isEmpty) return 0.0;
    return (_currentQuestionIndex / _currentQuiz.length).clamp(0.0, 1.0);
  }

  bool get isQuizComplete {
    return _currentQuestionIndex >= _currentQuiz.length || _quizCompleted;
  }

  // ============================================
  // MÉTODO PRINCIPAL: INICIAR QUIZ
  // ============================================
  void startQuiz(String subject, {int questionCount = 30}) {
    print('═══════════════════════════════════════');
    print('🎯 INICIANDO QUIZ');
    print('═══════════════════════════════════════');
    print('📚 Materia: $subject');
    print('🔢 Preguntas solicitadas: $questionCount');
    
    String normalizedSubject = normalizeSubjectName(subject);
    print('📝 Materia normalizada: $normalizedSubject');
    
    List<Question> subjectQuestions = _questions.where((q) {
      String questionSubject = normalizeSubjectName(q.subject);
      return questionSubject == normalizedSubject;
    }).toList();
    
    print('🔍 Preguntas encontradas: ${subjectQuestions.length}');
    
    if (subjectQuestions.isEmpty) {
      print('⚠️ No hay preguntas para $normalizedSubject');
      print('🔄 Usando preguntas aleatorias de cualquier materia');
      subjectQuestions = List.from(_questions)..shuffle();
      subjectQuestions = subjectQuestions.take(min(questionCount, _questions.length)).toList();
    } else {
      subjectQuestions.shuffle();
      subjectQuestions = subjectQuestions.take(min(questionCount, subjectQuestions.length)).toList();
    }
    
    // ⭐ REINICIAR TODO EL ESTADO DEL QUIZ
    _quizStartTime = DateTime.now();
    _userAnswers.clear();
    _currentQuiz = subjectQuestions;
    _currentQuestionIndex = 0;
    _answers.clear();
    _timeSpent = 0;
    _score = 0;
    _currentSubject = normalizedSubject;
    _quizCompleted = false;
    _isSavingResult = false;
    _lastResult = null;
    _lastSavedResultId = null; // ⭐ Reset ID guardado
    
    print('✅ Quiz configurado:');
    print('   - Preguntas cargadas: ${_currentQuiz.length}');
    print('   - Hora inicio: ${_quizStartTime!.toLocal()}');
    print('   - Estado limpio ✓');
    print('═══════════════════════════════════════');
    
    notifyListeners();
  }

  // ============================================
  // MÉTODO PRINCIPAL: RESPONDER PREGUNTA
  // ============================================
  void answerQuestion(int selectedAnswer) {
    if (currentQuestion == null) {
      print('❌ Error: No hay pregunta actual');
      return;
    }
    
    print('─────────────────────────────────────');
    print('📝 Registrando respuesta');
    print('─────────────────────────────────────');
    
    bool isCorrect = selectedAnswer == currentQuestion!.correctAnswer;
    const letters = ['A', 'B', 'C', 'D', 'E', 'F'];
    
    String userAnswerLetter = selectedAnswer < letters.length 
        ? letters[selectedAnswer] 
        : 'Opción ${selectedAnswer + 1}';
    
    String correctAnswerLetter = currentQuestion!.correctAnswer < letters.length
        ? letters[currentQuestion!.correctAnswer]
        : 'Opción ${currentQuestion!.correctAnswer + 1}';
    
    String questionText = currentQuestion!.text ?? currentQuestion!.question;
    String userAnswerText = userAnswerLetter;
    String correctAnswerText = correctAnswerLetter;
    
    if (currentQuestion!.options.isNotEmpty) {
      try {
        if (selectedAnswer < currentQuestion!.options.length) {
          userAnswerText = '$userAnswerLetter. ${currentQuestion!.options[selectedAnswer]}';
        }
        if (currentQuestion!.correctAnswer < currentQuestion!.options.length) {
          correctAnswerText = '$correctAnswerLetter. ${currentQuestion!.options[currentQuestion!.correctAnswer]}';
        }
      } catch (e) {
        print('⚠️ Error obteniendo texto de opciones: $e');
      }
    }
    
    // ⭐ Calcular tiempo transcurrido desde el inicio del quiz
    final timeSpent = _quizStartTime != null 
        ? DateTime.now().difference(_quizStartTime!).inSeconds 
        : 0;
    
    // ⭐ CREAR QuestionResult CON TODOS LOS CAMPOS REQUERIDOS
    final questionResult = QuestionResult(
      questionId: currentQuestion!.id,
      question: currentQuestion!,
      questionText: questionText,
      userAnswer: userAnswerText,
      correctAnswer: correctAnswerText,
      isCorrect: isCorrect,
      timeSpent: timeSpent,
      options: currentQuestion!.options,
      topic: currentQuestion!.topic,
      explanation: currentQuestion!.explanation,
    );
    
    // ⭐ GUARDAR en _answers
    _answers.add(questionResult);
    
    // ⭐ GUARDAR en _userAnswers para compatibilidad
    _userAnswers[_currentQuestionIndex] = selectedAnswer;
    
    if (isCorrect) {
      _score++;
      print('✅ Respuesta CORRECTA');
    } else {
      print('❌ Respuesta INCORRECTA');
    }
    
    print('📊 Progreso: $_score/${_currentQuestionIndex + 1}');
    print('🎯 Selección: $userAnswerLetter');
    print('✓ Correcta: $correctAnswerLetter');
    print('─────────────────────────────────────');
    
    _currentQuestionIndex++;
    notifyListeners();
  }

  // ============================================
  // MÉTODO PRINCIPAL: FINALIZAR QUIZ
  // ⭐ ÚNICO PUNTO DE ACTUALIZACIÓN DE ESTADÍSTICAS
  // ============================================
  Future<QuizResult?> getQuizResult(AuthProv.AuthProvider authProvider) async {
    // ═══════════════════════════════════════
    // 🛡️ VALIDACIÓN ANTI-DUPLICACIÓN
    // ═══════════════════════════════════════
    if (_isSavingResult) {
      print('⚠️ Ya se está guardando el quiz, ignorando llamada duplicada');
      return _lastResult;
    }
    
    _isSavingResult = true;
    
    try {
      print('═══════════════════════════════════════');
      print('🏁 FINALIZANDO QUIZ');
      print('═══════════════════════════════════════');

      if (_currentQuiz.isEmpty) {
        print('❌ Error: No hay preguntas en el quiz');
        return null;
      }

      if (_answers.isEmpty) {
        print('⚠️ Advertencia: No hay respuestas registradas');
      }

      // ═══════════════════════════════════════
      // 📊 CALCULAR MÉTRICAS
      // ═══════════════════════════════════════
      final correctCount = _answers.where((a) => a.isCorrect).length;
      final incorrectCount = _answers.length - correctCount;
      final totalTime = elapsedTime;
      final totalQuestionsCount = _currentQuiz.length;
      final accuracy = totalQuestionsCount > 0 
          ? (correctCount / totalQuestionsCount) * 100 
          : 0.0;

      print('📊 Score final: $correctCount/$totalQuestionsCount');
      print('   - Precisión: ${accuracy.toStringAsFixed(1)}%');
      print('   - Tiempo: ${totalTime}s');

      // ═══════════════════════════════════════
      // 🏷️ DETERMINAR SUBJECT CORRECTO
      // ═══════════════════════════════════════
      String resultSubject = _currentSubject;
      
      final subjectMapping = {
        'diagnostico': 'diagnostico_inicial',
        'simulacro': 'simulacro_completo',
        'practica_rapida': 'practica_rapida',
      };
      
      resultSubject = subjectMapping[_currentSubject] ?? _currentSubject;
      print('📚 Subject: $_currentSubject → $resultSubject');

      // ═══════════════════════════════════════
      // 📝 CREAR QUIZRESULT CON ID ÚNICO
      // ═══════════════════════════════════════
      final resultId = DateTime.now().millisecondsSinceEpoch.toString();
      final now = DateTime.now();
      
      // ⭐ VALIDAR SI ESTE RESULTADO YA FUE GUARDADO
      if (_lastSavedResultId == resultId) {
        print('⚠️ Resultado duplicado detectado, retornando resultado previo');
        return _lastResult;
      }
      
      final result = QuizResult(
        id: resultId,
        userId: userId ?? authProvider.user?.id ?? 'anonymous',
        subject: resultSubject,
        quizType: resultSubject,
        completedAt: now,
        newAchievements: [],
        score: correctCount,
        totalQuestions: totalQuestionsCount,
        correctCount: correctCount,
        incorrectCount: incorrectCount,
        accuracy: accuracy,
        totalTimeInSeconds: totalTime,
        timeSpent: totalTime,
        questionResults: _answers,
        answers: _answers,
        isPassed: accuracy >= 60.0,
      );

      print('✅ QuizResult creado:');
      print('   - ID: $resultId');
      print('   - Subject: ${result.subject}');
      print('   - Score: ${result.score}/${result.totalQuestions}');

      // ═══════════════════════════════════════
      // ⭐ ACTUALIZAR ESTADÍSTICAS (UNA SOLA VEZ)
      // ⭐ ESTE ES EL ÚNICO LUGAR DONDE SE ACTUALIZAN
      // ═══════════════════════════════════════
      print('📈 Actualizando estadísticas...');
      
      final progress = await authProvider.updateStatsAfterQuiz(
        quizResult: result,
      );
      
      print('✅ Estadísticas actualizadas');
      
      if (progress.isNotEmpty) {
        if (progress['leveledUp'] == true) {
          print('   🎉 ¡NIVEL SUBIDO! → ${progress['newLevel']}');
        }
        
        if (progress['xpEarned'] != null) {
          print('   💎 XP ganado: +${progress['xpEarned']}');
        }
        
        if (progress['streakIncreased'] == true) {
          print('   🔥 Racha: ${progress['newStreak']}');
          if (progress['isNewRecord'] == true) {
            print('   🏆 ¡NUEVO RÉCORD DE RACHA!');
          }
        }
        
        final newlyUnlocked = progress['newlyUnlocked'] as List<dynamic>?;
        if (newlyUnlocked != null && newlyUnlocked.isNotEmpty) {
          print('   🏆 ${newlyUnlocked.length} logro(s) desbloqueado(s)');
        }
      }
      
      print('═══════════════════════════════════════');
      print('✅ QUIZ FINALIZADO CORRECTAMENTE');
      print('═══════════════════════════════════════');

      // ═══════════════════════════════════════
      // 💾 GUARDAR RESULTADO Y ACTUALIZAR ESTADO
      // ═══════════════════════════════════════
      _lastResult = result;
      _lastSavedResultId = resultId; // ⭐ Marcar como guardado
      _quizCompleted = true;

      SchedulerBinding.instance.addPostFrameCallback((_) {
        notifyListeners();
      });

      return result;

    } catch (e, stackTrace) {
      print('═══════════════════════════════════════');
      print('❌ ERROR AL FINALIZAR QUIZ');
      print('═══════════════════════════════════════');
      print('Error: $e');
      print('Stack trace:');
      print(stackTrace);
      print('═══════════════════════════════════════');
      
      return null;
      
    } finally {
      _isSavingResult = false;
    }
  }

  // ============================================
  // MÉTODOS AUXILIARES
  // ============================================
  
  int? getUserAnswer(int index) {
    if (_userAnswers.containsKey(index)) {
      return _userAnswers[index];
    }
    
    if (index < _currentQuiz.length) {
      final questionId = _currentQuiz[index].id;
      final answer = _answers.firstWhereOrNull(
        (a) => a.questionId == questionId,
      );
      
      if (answer?.userAnswer != null) {
        final letter = answer!.userAnswer!.substring(0, 1);
        const letters = ['A', 'B', 'C', 'D', 'E', 'F'];
        return letters.indexOf(letter);
      }
    }
    
    return null;
  }

  QuestionResult? getQuestionResult(int index) {
    if (_lastResult == null || index >= _lastResult!.questionResults.length) {
      return null;
    }
    return _lastResult!.questionResults[index];
  }

  double get progressPercentage {
    if (_questions.isEmpty) return 0.0;
    return (_currentQuestionIndex / _questions.length) * 100;
  }

  bool isQuestionAnswered(int index) {
    return _userAnswers.containsKey(index) || 
           _answers.any((a) => a.questionId == _currentQuiz[index].id);
  }

  Map<String, dynamic> getCurrentQuizStats() {
    int answered = _userAnswers.length;
    int correct = 0;
    
    for (var entry in _userAnswers.entries) {
      final questionIndex = entry.key;
      final answerIndex = entry.value;
      
      if (questionIndex < _currentQuiz.length) {
        final question = _currentQuiz[questionIndex];
        final isCorrect = answerIndex == question.correctAnswer;
        
        if (isCorrect) {
          correct++;
        }
      }
    }
    
    return {
      'answered': answered,
      'unanswered': _questions.length - answered,
      'correct': correct,
      'incorrect': answered - correct,
      'accuracy': answered > 0 ? (correct / answered) * 100 : 0.0,
    };
  }

  void resetQuiz() {
    _currentQuiz = [];
    _currentQuestionIndex = 0;
    _answers = [];
    _timeSpent = 0;
    _score = 0;
    _currentSubject = '';
    _quizCompleted = false;
    _isSavingResult = false;
    _lastResult = null;
    _lastSavedResultId = null;
    notifyListeners();
  }

  void initialize() {
    print('🚀 Inicializando QuizProvider...');
    if (!_questionsLoaded) {
      loadSampleQuestions();
    }
  }

  void loadSampleQuestions() {
  print('🔄 Cargando preguntas ICFES...');
  
  _questions = [
    Question(
      id: 'm1',
      subject: 'matemáticas',
      question: 'Si 2x + 3 = 11, ¿cuál es el valor de x?',
      options: ['x = 4', 'x = 5', 'x = 6', 'x = 7'],
      correctAnswer: 0,
      explanation: 'Despejando la ecuación: 2x = 11 - 3 = 8, por lo tanto x = 4',
      difficulty: 'medio',
    ),
    Question(
      id: 'm2',
      subject: 'matemáticas',
      question: '¿Cuál es el área de un triángulo con base 8 cm y altura 6 cm?',
      options: ['24 cm²', '48 cm²', '14 cm²', '28 cm²'],
      correctAnswer: 0,
      explanation: 'Área = (base × altura) / 2 = (8 × 6) / 2 = 24 cm²',
      difficulty: 'facil',
    ),
    Question(
      id: 'm3',
      subject: 'matemáticas',
      question: '¿Cuál es el resultado de √81?',
      options: ['7', '8', '9', '10'],
      correctAnswer: 2,
      explanation: 'La raíz cuadrada de 81 es 9, porque 9 × 9 = 81',
      difficulty: 'facil',
    ),
    Question(
      id: 'm4',
      subject: 'matemáticas',
      question: 'Si una función f(x) = 2x + 5, ¿cuál es f(3)?',
      options: ['11', '10', '9', '8'],
      correctAnswer: 0,
      explanation: 'f(3) = 2(3) + 5 = 6 + 5 = 11',
      difficulty: 'medio',
    ),
    Question(
      id: 'm5',
      subject: 'matemáticas',
      question: '¿Cuánto es 25% de 80?',
      options: ['15', '20', '25', '30'],
      correctAnswer: 1,
      explanation: '25% de 80 = 0.25 × 80 = 20',
      difficulty: 'facil',
    ),
    Question(
      id: 'm6',
      subject: 'matemáticas',
      question: 'En una progresión aritmética donde a₁ = 3 y d = 4, ¿cuál es a₅?',
      options: ['19', '17', '15', '21'],
      correctAnswer: 0,
      explanation: 'a₅ = a₁ + (n-1)d = 3 + (5-1)4 = 3 + 16 = 19',
      difficulty: 'medio',
    ),
    Question(
      id: 'm7',
      subject: 'matemáticas',
      question: '¿Cuál es el perímetro de un rectángulo de 12 cm de largo y 8 cm de ancho?',
      options: ['40 cm', '20 cm', '96 cm', '32 cm'],
      correctAnswer: 0,
      explanation: 'Perímetro = 2(largo + ancho) = 2(12 + 8) = 2(20) = 40 cm',
      difficulty: 'facil',
    ),
    Question(
      id: 'm8',
      subject: 'matemáticas',
      question: 'Si log₂(x) = 3, ¿cuál es el valor de x?',
      options: ['6', '8', '9', '12'],
      correctAnswer: 1,
      explanation: 'log₂(x) = 3 significa que 2³ = x, por lo tanto x = 8',
      difficulty: 'dificil',
    ),
    Question(
      id: 'm9',
      subject: 'matemáticas',
      question: '¿Cuál es la derivada de f(x) = 3x²?',
      options: ['6x', '3x', '6x²', '9x'],
      correctAnswer: 0,
      explanation: 'La derivada de 3x² es 3 × 2x = 6x',
      difficulty: 'dificil',
    ),
    Question(
      id: 'm10',
      subject: 'matemáticas',
      question: 'En un círculo de radio 5 cm, ¿cuál es su área?',
      options: ['25π cm²', '10π cm²', '5π cm²', '50π cm²'],
      correctAnswer: 0,
      explanation: 'Área = πr² = π(5)² = 25π cm²',
      difficulty: 'medio',
    ),
    Question(
      id: 'm11',
      subject: 'matemáticas',
      question: 'Si sen(θ) = 3/5, ¿cuál es cos(θ) en el primer cuadrante?',
      options: ['4/5', '3/4', '5/4', '5/3'],
      correctAnswer: 0,
      explanation: 'Usando la identidad sen²(θ) + cos²(θ) = 1: cos²(θ) = 1 - (3/5)² = 1 - 9/25 = 16/25, entonces cos(θ) = 4/5',
      difficulty: 'dificil',
    ),
    Question(
      id: 'm12',
      subject: 'matemáticas',
      question: '¿Cuál es la solución de la ecuación x² - 5x + 6 = 0?',
      options: ['x = 2, x = 3', 'x = 1, x = 6', 'x = -2, x = -3', 'x = 2, x = -3'],
      correctAnswer: 0,
      explanation: 'Factorizando: (x-2)(x-3) = 0, por lo tanto x = 2 o x = 3',
      difficulty: 'medio',
    ),
    Question(
      id: 'm13',
      subject: 'matemáticas',
      question: '¿Cuántos lados tiene un dodecágono?',
      options: ['10', '11', '12', '13'],
      correctAnswer: 2,
      explanation: 'Un dodecágono tiene 12 lados',
      difficulty: 'facil',
    ),
    Question(
      id: 'm14',
      subject: 'matemáticas',
      question: 'Si una caja contiene 5 bolas rojas y 3 azules, ¿cuál es la probabilidad de sacar una bola roja?',
      options: ['5/8', '3/8', '5/3', '8/5'],
      correctAnswer: 0,
      explanation: 'P(roja) = bolas rojas / total de bolas = 5/8',
      difficulty: 'medio',
    ),
    Question(
      id: 'm15',
      subject: 'matemáticas',
      question: '¿Cuál es el volumen de un cubo de lado 4 cm?',
      options: ['16 cm³', '48 cm³', '64 cm³', '12 cm³'],
      correctAnswer: 2,
      explanation: 'Volumen = lado³ = 4³ = 64 cm³',
      difficulty: 'facil',
    ),
    Question(
      id: 'm16',
      subject: 'matemáticas',
      question: 'En la ecuación de la recta y = mx + b, si pasa por (2,7) y tiene pendiente 3, ¿cuál es b?',
      options: ['1', '2', '3', '4'],
      correctAnswer: 0,
      explanation: '7 = 3(2) + b, entonces 7 = 6 + b, por lo tanto b = 1',
      difficulty: 'medio',
    ),
    Question(
      id: 'm17',
      subject: 'matemáticas',
      question: '¿Cuál es la media aritmética de 8, 12, 15, 9, 6?',
      options: ['10', '11', '9', '12'],
      correctAnswer: 0,
      explanation: 'Media = (8+12+15+9+6)/5 = 50/5 = 10',
      difficulty: 'facil',
    ),
    Question(
      id: 'm18',
      subject: 'matemáticas',
      question: 'Si 3^x = 27, ¿cuál es el valor de x?',
      options: ['2', '3', '4', '9'],
      correctAnswer: 1,
      explanation: '3^x = 27 = 3³, por lo tanto x = 3',
      difficulty: 'medio',
    ),
    Question(
      id: 'm19',
      subject: 'matemáticas',
      question: '¿Cuál es la suma de los ángulos interiores de un pentágono?',
      options: ['540°', '360°', '720°', '180°'],
      correctAnswer: 0,
      explanation: 'Suma = (n-2) × 180° = (5-2) × 180° = 540°',
      difficulty: 'medio',
    ),
    Question(
      id: 'm20',
      subject: 'matemáticas',
      question: 'Si una inversión de \$1000 genera 5% de interés anual simple, ¿cuánto dinero hay después de 3 años?',
      options: ['\$1150', '\$1157.63', '\$1050', '\$1500'],
      correctAnswer: 0,
      explanation: 'Interés simple = Capital × tasa × tiempo = 1000 × 0.05 × 3 = 150. Total = 1000 + 150 = \$1150',
      difficulty: 'medio',
    ),
    Question(
      id: 'm21',
      subject: 'matemáticas',
      question: '¿Cuál es el valor de |−7|?',
      options: ['−7', '7', '0', '14'],
      correctAnswer: 1,
      explanation: 'El valor absoluto de −7 es 7',
      difficulty: 'facil',
    ),
    Question(
      id: 'm22',
      subject: 'matemáticas',
      question: 'En una matriz 3×3, ¿cuántos elementos hay en total?',
      options: ['6', '9', '12', '3'],
      correctAnswer: 1,
      explanation: 'Una matriz 3×3 tiene 3 × 3 = 9 elementos',
      difficulty: 'facil',
    ),
    Question(
      id: 'm23',
      subject: 'matemáticas',
      question: 'Si f(x) = x² + 2x − 3, ¿cuál es f(−1)?',
      options: ['−6', '−4', '0', '2'],
      correctAnswer: 1,
      explanation: 'f(−1) = (−1)² + 2(−1) − 3 = 1 − 2 − 3 = −4',
      difficulty: 'medio',
    ),
    Question(
      id: 'm24',
      subject: 'matemáticas',
      question: '¿Cuál es la distancia entre los puntos (1,2) y (4,6)?',
      options: ['5', '3', '4', '7'],
      correctAnswer: 0,
      explanation: 'd = √[(4-1)² + (6-2)²] = √[9 + 16] = √25 = 5',
      difficulty: 'medio',
    ),
    Question(
      id: 'm25',
      subject: 'matemáticas',
      question: 'En una proporción a:b = c:d, si a=6, b=8 y c=9, ¿cuál es d?',
      options: ['10', '11', '12', '13'],
      correctAnswer: 2,
      explanation: '6/8 = 9/d, entonces 6d = 72, por lo tanto d = 12',
      difficulty: 'medio',
    ),
    Question(
      id: 'm26',
      subject: 'matemáticas',
      question: '¿Cuál es el coeficiente de x² en la expresión (x+2)²?',
      options: ['1', '2', '4', '0'],
      correctAnswer: 0,
      explanation: '(x+2)² = x² + 4x + 4, el coeficiente de x² es 1',
      difficulty: 'medio',
    ),
    Question(
      id: 'm27',
      subject: 'matemáticas',
      question: 'Si un hexágono regular tiene perímetro 42 cm, ¿cuánto mide cada lado?',
      options: ['6 cm', '7 cm', '8 cm', '9 cm'],
      correctAnswer: 1,
      explanation: 'Lado = Perímetro ÷ 6 = 42 ÷ 6 = 7 cm',
      difficulty: 'facil',
    ),
    Question(
      id: 'm28',
      subject: 'matemáticas',
      question: '¿Cuál es el límite de (2x + 1) cuando x tiende a 3?',
      options: ['5', '6', '7', '8'],
      correctAnswer: 2,
      explanation: 'lim(x→3) (2x + 1) = 2(3) + 1 = 7',
      difficulty: 'dificil',
    ),
    Question(
      id: 'm29',
      subject: 'matemáticas',
      question: 'En un sistema de ecuaciones 2x + y = 7 y x − y = 2, ¿cuál es x?',
      options: ['2', '3', '4', '5'],
      correctAnswer: 1,
      explanation: 'Sumando las ecuaciones: 3x = 9, entonces x = 3',
      difficulty: 'medio',
    ),
    Question(
      id: 'm30',
      subject: 'matemáticas',
      question: 'Si tan(θ) = 1, ¿cuál es θ en el primer cuadrante?',
      options: ['30°', '45°', '60°', '90°'],
      correctAnswer: 1,
      explanation: 'tan(45°) = 1',
      difficulty: 'medio',
    ),
        // ============ MATEMÁTICAS - 60 PREGUNTAS ESTILO ICFES ============
    Question(
      id: 'm31',
      subject: 'matemáticas',
      question: 'Un parqueadero cobra \$2,000 por la primera hora y \$1,500 por cada hora adicional. Si María pagó \$8,000, ¿cuántas horas estuvo su carro en el parqueadero?',
      options: ['4 horas', '5 horas', '6 horas', '7 horas'],
      correctAnswer: 1,
      explanation: 'Primera hora: \$2,000. Adicionales: \$8,000 - \$2,000 = \$6,000. Horas adicionales: \$6,000 ÷ \$1,500 = 4. Total: 1 + 4 = 5 horas',
      difficulty: 'medio',
    ),
    
    Question(
      id: 'm32',
      subject: 'matemáticas',
      question: 'En una empresa, el 40% de los empleados son mujeres. Si hay 120 mujeres, ¿cuántos empleados hombres hay en la empresa?',
      options: ['180', '200', '240', '300'],
      correctAnswer: 0,
      explanation: 'Si 120 mujeres = 40%, entonces total = 120 ÷ 0.4 = 300 empleados. Hombres = 300 - 120 = 180',
      difficulty: 'medio',
    ),

    Question(
      id: 'm33',
      subject: 'matemáticas',
      question: 'Una bacteria se duplica cada 3 horas. Si inicialmente hay 50 bacterias, ¿cuántas habrá después de 12 horas?',
      options: ['400', '600', '800', '1000'],
      correctAnswer: 2,
      explanation: 'En 12 horas hay 4 períodos de 3 horas. 50 × 2⁴ = 50 × 16 = 800 bacterias',
      difficulty: 'medio',
    ),

    Question(
      id: 'm34',
      subject: 'matemáticas',
      question: 'Un tanque cilíndrico tiene un radio de 2m y una altura de 5m. ¿Cuántos litros de agua puede contener? (1 m³ = 1000 litros)',
      options: ['20,000 π litros', '40,000 π litros', '10,000 π litros', '60,000 π litros'],
      correctAnswer: 0,
      explanation: 'Volumen = π × r² × h = π × 2² × 5 = 20π m³ = 20,000π litros',
      difficulty: 'medio',
    ),

    Question(
      id: 'm35',
      subject: 'matemáticas',
      question: 'En un triángulo rectángulo, un cateto mide 3 cm y la hipotenusa mide 5 cm. ¿Cuánto mide el otro cateto?',
      options: ['4 cm', '6 cm', '7 cm', '8 cm'],
      correctAnswer: 0,
      explanation: 'Por el teorema de Pitágoras: c² = 5² - 3² = 25 - 9 = 16, entonces c = 4 cm',
      difficulty: 'facil',
    ),

    Question(
      id: 'm36',
      subject: 'matemáticas',
      question: 'Una tienda ofrece un descuento del 25% en todos sus productos. Si un artículo cuesta \$80,000 después del descuento, ¿cuál era su precio original?',
      options: ['\$100,000', '\$105,000', '\$106,667', '\$120,000'],
      correctAnswer: 2,
      explanation: 'Si después del 25% de descuento queda el 75% del precio original: 0.75x = 80,000, entonces x = 80,000 ÷ 0.75 = 106,667',
      difficulty: 'medio',
    ),

    Question(
      id: 'm37',
      subject: 'matemáticas',
      question: 'Un auto consume 1 galón de gasolina por cada 40 km. Si un galón cuesta \$12,000, ¿cuánto gastará en gasolina para recorrer 240 km?',
      options: ['\$60,000', '\$72,000', '\$80,000', '\$90,000'],
      correctAnswer: 1,
      explanation: 'Galones necesarios: 240 ÷ 40 = 6 galones. Costo: 6 × \$12,000 = \$72,000',
      difficulty: 'facil',
    ),

    Question(
      id: 'm38',
      subject: 'matemáticas',
      question: 'En una progresión aritmética, el primer término es 5 y el quinto término es 21. ¿Cuál es la diferencia común?',
      options: ['3', '4', '5', '6'],
      correctAnswer: 1,
      explanation: 'a₅ = a₁ + 4d, entonces 21 = 5 + 4d, por lo tanto 4d = 16 y d = 4',
      difficulty: 'medio',
    ),

    Question(
      id: 'm39',
      subject: 'matemáticas',
      question: 'Si log₂(x) = 4, entonces el valor de x es:',
      options: ['8', '12', '16', '32'],
      correctAnswer: 2,
      explanation: 'log₂(x) = 4 significa que 2⁴ = x, por lo tanto x = 16',
      difficulty: 'dificil',
    ),

    Question(
      id: 'm40',
      subject: 'matemáticas',
      question: 'Una función lineal pasa por los puntos (1, 3) y (3, 9). ¿Cuál es la ecuación de la recta?',
      options: ['y = 3x', 'y = 2x + 1', 'y = 3x + 1', 'y = 4x - 1'],
      correctAnswer: 0,
      explanation: 'Pendiente m = (9-3)/(3-1) = 6/2 = 3. Con punto (1,3): y - 3 = 3(x - 1), entonces y = 3x',
      difficulty: 'dificil',
    ),


    // ============ LENGUAJE Y COMUNICACIÓN - 40 PREGUNTAS ============
    Question(
      id: 'l1',
      subject: 'lenguaje',
      question: 'En un texto argumentativo, la tesis es:',
      options: ['Un ejemplo que ilustra', 'La idea principal que se defiende', 'Una pregunta retórica', 'La conclusión final'],
      correctAnswer: 1,
      explanation: 'La tesis es la proposición principal que el autor sostiene y defiende en su argumentación',
      difficulty: 'medio',
    ),
    Question(
      id: 'l2',
      subject: 'lenguaje',
      question: '¿Cuál es el sinónimo más apropiado de "perspicaz"?',
      options: ['Ingenuo', 'Astuto', 'Perezoso', 'Tímido'],
      correctAnswer: 1,
      explanation: 'Perspicaz significa que tiene agudeza mental, penetración intelectual, por tanto su sinónimo es astuto',
      difficulty: 'medio',
    ),
    Question(
      id: 'l3',
      subject: 'lenguaje',
      question: 'La figura literaria en "Sus lágrimas eran perlas" es:',
      options: ['Símil', 'Metáfora', 'Hipérbole', 'Personificación'],
      correctAnswer: 1,
      explanation: 'Es una metáfora porque establece una comparación implícita entre lágrimas y perlas',
      difficulty: 'medio',
    ),
    Question(
      id: 'l4',
      subject: 'lenguaje',
      question: 'En la comunicación, el canal se refiere a:',
      options: ['Quien envía el mensaje', 'El contenido del mensaje', 'El medio por donde se transmite', 'Quien recibe el mensaje'],
      correctAnswer: 2,
      explanation: 'El canal es el medio físico por el cual se transmite el mensaje',
      difficulty: 'facil',
    ),
    Question(
      id: 'l5',
      subject: 'lenguaje',
      question: 'La función apelativa del lenguaje se caracteriza por:',
      options: ['Informar objetivamente', 'Influir en el receptor', 'Expresar sentimientos', 'Crear belleza con palabras'],
      correctAnswer: 1,
      explanation: 'La función apelativa busca influir, persuadir o convencer al receptor',
      difficulty: 'medio',
    ),
    Question(
      id: 'l6',
      subject: 'lenguaje',
      question: '¿Cuál es el antónimo de "proclive"?',
      options: ['Inclinado', 'Reacio', 'Propenso', 'Dado'],
      correctAnswer: 1,
      explanation: 'Proclive significa inclinado hacia algo, su antónimo es reacio (que se resiste)',
      difficulty: 'dificil',
    ),
    Question(
      id: 'l7',
      subject: 'lenguaje',
      question: 'En el análisis sintáctico, el complemento directo:',
      options: ['Siempre lleva preposición', 'Responde a "¿qué?" o "¿a quién?"', 'Es siempre una persona', 'No puede ser pronombralizado'],
      correctAnswer: 1,
      explanation: 'El complemento directo responde a las preguntas "¿qué?" o "¿a quién?" hechas al verbo',
      difficulty: 'medio',
    ),
    Question(
      id: 'l8',
      subject: 'lenguaje',
      question: 'Un texto expositivo se caracteriza por:',
      options: ['Presentar argumentos a favor o en contra', 'Contar una historia', 'Explicar o informar sobre un tema', 'Expresar sentimientos'],
      correctAnswer: 2,
      explanation: 'Los textos expositivos tienen como propósito explicar, informar o dar a conocer un tema',
      difficulty: 'facil',
    ),
    Question(
      id: 'l9',
      subject: 'lenguaje',
      question: 'En la oración "El libro que compré es interesante", la palabra "que" es:',
      options: ['Conjunción', 'Pronombre relativo', 'Adverbio', 'Preposición'],
      correctAnswer: 1,
      explanation: 'En este caso "que" es un pronombre relativo que introduce una oración subordinada adjetiva',
      difficulty: 'dificil',
    ),
    Question(
      id: 'l10',
      subject: 'lenguaje',
      question: '¿Cuál de estas palabras es paroxítona?',
      options: ['Médico', 'Canción', 'Cántaro', 'Reloj'],
      correctAnswer: 0,
      explanation: 'Las palabras paroxítonas tienen el acento en la penúltima sílaba. "Médico" es MÉ-di-co',
      difficulty: 'medio',
    ),
    Question(
      id: 'l11',
      subject: 'lenguaje',
      question: 'El narrador omnisciente se caracteriza por:',
      options: ['Solo conoce lo que ve', 'Participa en los hechos', 'Conoce todo sobre personajes y hechos', 'Narra en primera persona'],
      correctAnswer: 2,
      explanation: 'El narrador omnisciente conoce todo: pensamientos, sentimientos y acciones de los personajes',
      difficulty: 'medio',
    ),
    Question(
      id: 'l12',
      subject: 'lenguaje',
      question: '¿Cuál es la diferencia entre denotación y connotación?',
      options: ['No hay diferencia', 'Denotación es subjetiva, connotación objetiva', 'Denotación es objetiva, connotación subjetiva', 'Ambas son subjetivas'],
      correctAnswer: 2,
      explanation: 'Denotación es el significado literal y objetivo; connotación son los significados adicionales y subjetivos',
      difficulty: 'dificil',
    ),
    Question(
      id: 'l13',
      subject: 'lenguaje',
      question: 'En poesía, una estrofa de cuatro versos se llama:',
      options: ['Terceto', 'Cuarteto', 'Quintilla', 'Sextilla'],
      correctAnswer: 1,
      explanation: 'Un cuarteto es una estrofa de cuatro versos',
      difficulty: 'facil',
    ),
    Question(
      id: 'l14',
      subject: 'lenguaje',
      question: 'La coherencia textual se refiere a:',
      options: ['El uso correcto de la gramática', 'La conexión lógica entre ideas', 'La ortografía perfecta', 'La extensión del texto'],
      correctAnswer: 1,
      explanation: 'La coherencia es la propiedad que hace que un texto tenga unidad semántica y lógica',
      difficulty: 'medio',
    ),
    Question(
      id: 'l15',
      subject: 'lenguaje',
      question: '¿Cuál es el tiempo verbal en "Habré terminado mañana"?',
      options: ['Futuro simple', 'Futuro perfecto', 'Condicional', 'Presente perfecto'],
      correctAnswer: 1,
      explanation: '"Habré terminado" es futuro perfecto, indica una acción futura completada antes de otro momento futuro',
      difficulty: 'dificil',
    ),
    Question(
      id: 'l16',
      subject: 'lenguaje',
      question: 'Un hiperónimo es:',
      options: ['Una palabra muy larga', 'Un término de significado más general', 'Un sinónimo perfecto', 'Una palabra compuesta'],
      correctAnswer: 1,
      explanation: 'Un hiperónimo es una palabra de significado más amplio que incluye a otras (ej: "animal" incluye "perro")',
      difficulty: 'medio',
    ),
    Question(
      id: 'l17',
      subject: 'lenguaje',
      question: 'La función metalingüística del lenguaje se usa para:',
      options: ['Expresar emociones', 'Hablar sobre el lenguaje mismo', 'Dar órdenes', 'Describir la realidad'],
      correctAnswer: 1,
      explanation: 'La función metalingüística se centra en el código mismo, habla sobre el lenguaje',
      difficulty: 'dificil',
    ),
    Question(
      id: 'l18',
      subject: 'lenguaje',
      question: 'En "Caminó lentamente", la palabra "lentamente" funciona como:',
      options: ['Adjetivo', 'Adverbio de modo', 'Sustantivo', 'Verbo'],
      correctAnswer: 1,
      explanation: '"Lentamente" es un adverbio de modo que modifica la forma en que se realiza la acción',
      difficulty: 'facil',
    ),
    Question(
      id: 'l19',
      subject: 'lenguaje',
      question: 'El género épico se caracteriza por:',
      options: ['Expresar sentimientos', 'Narrar hechos heroicos', 'Representar conflictos', 'Reflexionar sobre la vida'],
      correctAnswer: 1,
      explanation: 'El género épico narra hazañas heroicas de personajes legendarios o históricos',
      difficulty: 'medio',
    ),
    Question(
      id: 'l20',
      subject: 'lenguaje',
      question: '¿Cuál es el complemento circunstancial en "Estudié en la biblioteca"?',
      options: ['Estudié', 'en la biblioteca', 'la biblioteca', 'No hay complemento'],
      correctAnswer: 1,
      explanation: '"En la biblioteca" es complemento circunstancial de lugar',
      difficulty: 'medio',
    ),
    Question(
      id: 'l21',
      subject: 'lenguaje',
      question: 'Una oración compuesta coordinada copulativa usa conectores como:',
      options: ['pero, sino', 'y, e, ni', 'o, u', 'por tanto, así que'],
      correctAnswer: 1,
      explanation: 'Las copulativas usan conectores que suman o añaden información: y, e, ni',
      difficulty: 'medio',
    ),
    Question(
      id: 'l22',
      subject: 'lenguaje',
      question: 'El estilo directo en narrativa consiste en:',
      options: ['Narrar en primera persona', 'Reproducir textualmente las palabras', 'Usar muchos adjetivos', 'Contar sin diálogos'],
      correctAnswer: 1,
      explanation: 'El estilo directo reproduce exactamente las palabras de los personajes, usando comillas o guiones',
      difficulty: 'medio',
    ),
    Question(
      id: 'l23',
      subject: 'lenguaje',
      question: '¿Cuál es la sílaba tónica en "universidad"?',
      options: ['u-ni-ver-si-DAD', 'u-ni-VER-si-dad', 'u-NI-ver-si-dad', 'U-ni-ver-si-dad'],
      correctAnswer: 0,
      explanation: 'En "universidad" la sílaba tónica es la última: DAD',
      difficulty: 'facil',
    ),
    Question(
      id: 'l24',
      subject: 'lenguaje',
      question: 'Un texto prescriptivo tiene como función:',
      options: ['Contar historias', 'Dar instrucciones o normas', 'Expresar opiniones', 'Describir paisajes'],
      correctAnswer: 1,
      explanation: 'Los textos prescriptivos dan instrucciones, normas o pautas sobre cómo hacer algo',
      difficulty: 'medio',
    ),
    Question(
      id: 'l25',
      subject: 'lenguaje',
      question: 'La aliteración es una figura que consiste en:',
      options: ['Repetir ideas', 'Repetir sonidos consonánticos', 'Exagerar características', 'Comparar elementos'],
      correctAnswer: 1,
      explanation: 'La aliteración es la repetición de sonidos consonánticos similares en un texto',
      difficulty: 'dificil',
    ),
    
    Question(
      id: 'l26',
      subject: 'lenguaje',
      question: 'En el texto "La educación es el arma más poderosa que puedes usar para cambiar el mundo", ¿cuál es la figura retórica empleada?',
      options: ['Metáfora', 'Hipérbole', 'Personificación', 'Símil'],
      correctAnswer: 0,
      explanation: 'Se compara directamente la educación con un arma, estableciendo una relación de identidad sin usar conectores como "como" o "parece"',
      difficulty: 'medio',
    ),

    Question(
      id: 'l27',
      subject: 'lenguaje',
      question: 'Un texto argumentativo se caracteriza principalmente por:',
      options: ['Narrar hechos cronológicamente', 'Defender una tesis con argumentos', 'Describir detalladamente', 'Expresar sentimientos'],
      correctAnswer: 1,
      explanation: 'El texto argumentativo busca convencer al lector mediante la presentación de una tesis y argumentos que la sustentan',
      difficulty: 'facil',
    ),

    Question(
      id: 'l28',
      subject: 'lenguaje',
      question: 'En la oración "María, quien estudió medicina, trabaja en un hospital", la expresión entre comas es:',
      options: ['Aposición', 'Vocativo', 'Proposición subordinada', 'Circunstancial'],
      correctAnswer: 2,
      explanation: 'Es una proposición subordinada adjetiva explicativa introducida por el pronombre relativo "quien"',
      difficulty: 'dificil',
    ),

    Question(
      id: 'l29',
      subject: 'lenguaje',
      question: '¿Cuál de las siguientes opciones presenta un uso correcto de la coma?',
      options: ['El gato, subió al árbol', 'María estudia, matemáticas', 'En la mañana, salí temprano', 'Compré pan, y leche'],
      correctAnswer: 2,
      explanation: 'Se usa coma para separar complementos circunstanciales cuando van al inicio de la oración',
      difficulty: 'medio',
    ),

    Question(
      id: 'l30',
      subject: 'lenguaje',
      question: 'El género épico se caracteriza por:',
      options: ['Expresar sentimientos íntimos', 'Representar acciones teatrales', 'Narrar hechos heroicos', 'Enseñar mediante fábulas'],
      correctAnswer: 2,
      explanation: 'El género épico narra hazañas y hechos heroicos de personajes legendarios o históricos',
      difficulty: 'facil',
    ),

    Question(
      id: 'l31',
      subject: 'lenguaje',
      question: 'En el verso "Volverán las oscuras golondrinas", ¿qué recurso estilístico se emplea?',
      options: ['Hipérbaton', 'Anáfora', 'Metáfora', 'Aliteración'],
      correctAnswer: 0,
      explanation: 'Hay hipérbaton porque se altera el orden sintáctico normal (las golondrinas oscuras volverán)',
      difficulty: 'dificil',
    ),

    Question(
      id: 'l32',
      subject: 'lenguaje',
      question: '¿Cuál es la función principal de un ensayo?',
      options: ['Informar objetivamente', 'Reflexionar y opinar', 'Entretener al lector', 'Describir lugares'],
      correctAnswer: 1,
      explanation: 'El ensayo es un género que permite al autor reflexionar y expresar sus opiniones sobre un tema específico',
      difficulty: 'facil',
    ),

    Question(
      id: 'l33',
      subject: 'lenguaje',
      question: 'En la expresión "Era de complexión recia, seco de carnes, enjuto de rostro", predomina:',
      options: ['La narración', 'La descripción', 'La argumentación', 'El diálogo'],
      correctAnswer: 1,
      explanation: 'Se describen las características físicas del personaje mediante adjetivos y complementos descriptivos',
      difficulty: 'medio',
    ),

    Question(
      id: 'l34',
      subject: 'lenguaje',
      question: '¿Qué función del lenguaje predomina en "¿Podrías cerrar la ventana?"?',
      options: ['Expresiva', 'Apelativa', 'Referencial', 'Fática'],
      correctAnswer: 1,
      explanation: 'La función apelativa busca influir en el comportamiento del receptor, en este caso solicitando una acción',
      difficulty: 'medio',
    ),

    Question(
      id: 'l35',
      subject: 'lenguaje',
      question: 'El Realismo Mágico se caracteriza por:',
      options: ['Narrar solo hechos reales', 'Combinar realidad y fantasía', 'Usar solo elementos fantásticos', 'Describir paisajes únicamente'],
      correctAnswer: 1,
      explanation: 'El Realismo Mágico integra elementos fantásticos o mágicos en situaciones cotidianas y realistas',
      difficulty: 'medio',
    ),
    Question(
  id: 'l36',
  subject: 'lenguaje',
  question: 'En un texto argumentativo, la función principal de la tesis es:',
  options: [
    'Describir un hecho histórico',
    'Presentar la idea central que se defiende',
    'Narrar un suceso personal',
    'Resumir las conclusiones del autor'
  ],
  correctAnswer: 1,
  explanation: 'La tesis es la idea central que guía el argumento del texto y sobre la cual se construyen las razones de apoyo.',
  difficulty: 'medio',
),

    Question(
    id: 'l37',
    subject: 'lenguaje',
    question: 'En la oración: "Aunque estaba cansado, continuó estudiando", la palabra "aunque" cumple la función de:',
    options: ['Conjunción causal', 'Conjunción condicional', 'Conjunción concesiva', 'Conjunción consecutiva'],
    correctAnswer: 2,
    explanation: 'La conjunción "aunque" introduce una idea que contrasta con la acción principal, siendo una concesiva.',
    difficulty: 'facil',
),

    Question(
    id: 'l38',
    subject: 'lenguaje',
    question: 'El propósito de un texto expositivo es:',
    options: [
    'Convencer al lector mediante argumentos',
    'Explicar y transmitir información de manera clara y objetiva',
    'Relatar hechos reales o ficticios',
    'Describir sentimientos personales'
  ],
    correctAnswer: 1,
    explanation: 'El texto expositivo busca informar y explicar un tema de forma objetiva y organizada.',
    difficulty: 'facil',
),

Question(
  id: 'l39',
  subject: 'lenguaje',
  question: '¿Cuál de las siguientes características es propia de un texto narrativo?',
  options: [
    'Presenta un conflicto y personajes',
    'Expone ideas para convencer al lector',
    'Explica conceptos científicos',
    'Describe un objeto con precisión'
  ],
  correctAnswer: 0,
  explanation: 'Un texto narrativo relata hechos con personajes, un conflicto y una secuencia temporal.',
  difficulty: 'facil',
),

Question(
  id: 'l40',
  subject: 'lenguaje',
  question: 'En un poema, el recurso literario que consiste en atribuir cualidades humanas a objetos inanimados se denomina:',
  options: ['Hipérbole', 'Metáfora', 'Personificación', 'Paradoja'],
  correctAnswer: 2,
  explanation: 'La personificación consiste en otorgar características humanas a animales, objetos o fenómenos naturales.',
  difficulty: 'medio',
),


        // ============ CIENCIAS NATURALES - 40 PREGUNTAS ============
    Question(
      id: 'c1',
      subject: 'ciencias',
      question: '¿Cuál es la función principal de los ribosomas?',
      options: ['Respiración celular', 'Síntesis de proteínas', 'Fotosíntesis', 'Digestión celular'],
      correctAnswer: 1,
      explanation: 'Los ribosomas son organelos responsables de la síntesis de proteínas',
      difficulty: 'medio',
    ),
    Question(
      id: 'c2',
      subject: 'ciencias',
      question: '¿Cuál es la fórmula química del dióxido de carbono?',
      options: ['CO', 'CO₂', 'C₂O', 'C₂O₂'],
      correctAnswer: 1,
      explanation: 'El dióxido de carbono está formado por un átomo de carbono y dos de oxígeno: CO₂',
      difficulty: 'facil',
    ),
    Question(
      id: 'c3',
      subject: 'ciencias',
      question: 'En la tabla periódica, los elementos del mismo grupo tienen:',
      options: ['El mismo número de protones', 'La misma masa atómica', 'El mismo número de electrones de valencia', 'El mismo número de neutrones'],
      correctAnswer: 2,
      explanation: 'Los elementos del mismo grupo tienen el mismo número de electrones en su capa de valencia',
      difficulty: 'medio',
    ),
    Question(
      id: 'c4',
      subject: 'ciencias',
      question: '¿Qué tipo de célula NO tiene núcleo definido?',
      options: ['Eucariota', 'Procariota', 'Animal', 'Vegetal'],
      correctAnswer: 1,
      explanation: 'Las células procariotas no tienen núcleo definido, su material genético está disperso en el citoplasma',
      difficulty: 'medio',
    ),
    Question(
      id: 'c5',
      subject: 'ciencias',
      question: '¿Cuál es la velocidad de la luz en el vacío?',
      options: ['300,000 km/s', '300,000,000 m/s', '299,792,458 m/s', '3 × 10⁸ km/s'],
      correctAnswer: 2,
      explanation: 'La velocidad de la luz en el vacío es exactamente 299,792,458 metros por segundo',
      difficulty: 'dificil',
    ),
      Question(
        id: 'c6',
        subject: 'ciencias',
        question: '¿Cuál es la función principal del sistema respiratorio?',
        options: ['Transportar nutrientes', 'Intercambiar gases', 'Producir energía', 'Eliminar desechos'],
        correctAnswer: 1,
        explanation: 'El sistema respiratorio se encarga del intercambio de oxígeno y dióxido de carbono',
        difficulty: 'facil',
      ),
      Question(
        id: 'c7',
        subject: 'ciencias',
        question: '¿Cuál es la fórmula química del agua?',
        options: ['H2O', 'CO2', 'NaCl', 'CH4'],
        correctAnswer: 0,
        explanation: 'El agua está formada por dos átomos de hidrógeno y uno de oxígeno: H2O',
        difficulty: 'facil',
      ),
      Question(
        id: 'c8',
        subject: 'ciencias',
        question: '¿Cuántos planetas hay en nuestro sistema solar?',
        options: ['7', '8', '9', '10'],
        correctAnswer: 1,
        explanation: 'Desde 2006, nuestro sistema solar tiene 8 planetas oficialmente reconocidos',
        difficulty: 'facil',
      ),
      Question(
        id: 'c9',
        subject: 'ciencias',
        question: '¿Qué gas es más abundante en la atmósfera terrestre?',
        options: ['Oxígeno', 'Nitrógeno', 'Dióxido de carbono', 'Argón'],
        correctAnswer: 1,
        explanation: 'El nitrógeno representa aproximadamente el 78% de la atmósfera',
        difficulty: 'medio',
      ),
      Question(
        id: 'c10',
        subject: 'ciencias',
        question: '¿En qué organelo celular se produce la fotosíntesis?',
        options: ['Núcleo', 'Mitocondria', 'Cloroplasto', 'Vacuola'],
        correctAnswer: 2,
        explanation: 'Los cloroplastos contienen clorofila y son donde ocurre la fotosíntesis',
        difficulty: 'medio',
      ),
    Question(
      id: 'c11',
      subject: 'ciencias',
      question: 'En un experimento, se observa que las plantas expuestas a luz solar directa crecen más que las que están en sombra. ¿Cuál es la variable independiente?',
      options: ['El crecimiento de las plantas', 'El tipo de planta', 'La exposición a la luz solar', 'La altura final'],
      correctAnswer: 2,
      explanation: 'La variable independiente es la que el investigador manipula, en este caso la exposición a la luz solar',
      difficulty: 'medio',
    ),

    Question(
      id: 'c12',
      subject: 'ciencias',
      question: 'Un ecosistema acuático presenta una disminución en la población de peces. ¿Cuál de las siguientes causas es más probable?',
      options: ['Aumento de la temperatura del agua', 'Incremento en la cantidad de oxígeno', 'Mayor disponibilidad de alimento', 'Reducción de depredadores'],
      correctAnswer: 0,
      explanation: 'El aumento de temperatura reduce el oxígeno disuelto en el agua, afectando la supervivencia de los peces',
      difficulty: 'medio',
    ),

    Question(
      id: 'c13',
      subject: 'ciencias',
      question: 'En la fotosíntesis, el oxígeno que se libera proviene de:',
      options: ['El dióxido de carbono', 'La glucosa', 'El agua', 'La clorofila'],
      correctAnswer: 2,
      explanation: 'Durante la fotosíntesis, las moléculas de agua se descomponen liberando oxígeno como subproducto',
      difficulty: 'dificil',
    ),

    Question(
      id: 'c14',
      subject: 'ciencias',
      question: 'Si un objeto tiene una masa de 10 kg y se mueve con una aceleración de 5 m/s², ¿cuál es la fuerza aplicada?',
      options: ['2 N', '15 N', '50 N', '100 N'],
      correctAnswer: 2,
      explanation: 'Según la segunda ley de Newton: F = m × a = 10 kg × 5 m/s² = 50 N',
      difficulty: 'medio',
    ),

    Question(
      id: 'c15',
      subject: 'ciencias',
      question: 'En una cadena alimentaria: hierba → conejo → zorro → águila. ¿Qué nivel trófico ocupa el zorro?',
      options: ['Productor primario', 'Consumidor primario', 'Consumidor secundario', 'Consumidor terciario'],
      correctAnswer: 2,
      explanation: 'El zorro se alimenta del conejo (consumidor primario), por lo tanto es consumidor secundario',
      difficulty: 'medio',
    ),

    Question(
      id: 'c16',
      subject: 'ciencias',
      question: 'Un gas ideal se encuentra a una temperatura de 300 K y presión de 2 atm. Si la temperatura aumenta a 600 K manteniendo el volumen constante, ¿cuál será la nueva presión?',
      options: ['1 atm', '2 atm', '4 atm', '6 atm'],
      correctAnswer: 2,
      explanation: 'Por la ley de Gay-Lussac: P₁/T₁ = P₂/T₂, entonces P₂ = P₁ × T₂/T₁ = 2 × 600/300 = 4 atm',
      difficulty: 'dificil',
    ),

    Question(
      id: 'c17',
      subject: 'ciencias',
      question: 'Durante la meiosis, el número de cromosomas:',
      options: ['Se duplica', 'Permanece igual', 'Se reduce a la mitad', 'Se triplica'],
      correctAnswer: 2,
      explanation: 'La meiosis es un proceso de división celular que reduce el número de cromosomas a la mitad para formar gametos',
      difficulty: 'medio',
    ),

    Question(
      id: 'c18',
      subject: 'ciencias',
      question: 'En un circuito eléctrico, si la resistencia es de 10 Ω y la corriente de 2 A, ¿cuál es el voltaje?',
      options: ['5 V', '12 V', '20 V', '25 V'],
      correctAnswer: 2,
      explanation: 'Por la ley de Ohm: V = I × R = 2 A × 10 Ω = 20 V',
      difficulty: 'facil',
    ),

    Question(
      id: 'c19',
      subject: 'ciencias',
      question: 'La configuración electrónica del átomo de carbono (Z=6) es:',
      options: ['1s² 2s² 2p²', '1s² 2s⁴', '1s² 2p⁴', '2s² 2p⁴'],
      correctAnswer: 0,
      explanation: 'El carbono tiene 6 electrones distribuidos: 2 en 1s, 2 en 2s y 2 en 2p',
      difficulty: 'dificil',
    ),

    Question(
      id: 'c20',
      subject: 'ciencias',
      question: 'Un organismo que se alimenta tanto de plantas como de animales se denomina:',
      options: ['Herbívoro', 'Carnívoro', 'Omnívoro', 'Detritívoro'],
      correctAnswer: 2,
      explanation: 'Los omnívoros tienen una dieta mixta que incluye tanto materia vegetal como animal',
      difficulty: 'facil',
    ),
    Question(
  id: 'c21',
  subject: 'ciencias',
  question: 'En la fotosíntesis, la clorofila de las plantas cumple la función principal de:',
  options: ['Absorber oxígeno', 'Transformar energía solar en energía química', 'Liberar dióxido de carbono', 'Absorber agua del suelo'],
  correctAnswer: 1,
  explanation: 'La clorofila permite capturar la energía solar y transformarla en energía química durante la fotosíntesis.',
  difficulty: 'facil',
),

Question(
  id: 'c22',
  subject: 'ciencias',
  question: 'El agua en estado sólido tiene menor densidad que en estado líquido. Esto explica por qué:',
  options: ['El hielo se hunde en el agua', 'El hielo flota en el agua', 'El agua hierve más rápido', 'El agua nunca se congela'],
  correctAnswer: 1,
  explanation: 'La estructura molecular del hielo forma una red con más espacio, haciéndolo menos denso y permitiendo que flote.',
  difficulty: 'medio',
),

Question(
  id: 'c23',
  subject: 'ciencias',
  question: '¿Cuál de las siguientes es una fuente de energía renovable?',
  options: ['Carbón', 'Petróleo', 'Energía solar', 'Gas natural'],
  correctAnswer: 2,
  explanation: 'La energía solar es renovable, a diferencia de los combustibles fósiles como carbón, petróleo y gas.',
  difficulty: 'facil',
),

Question(
  id: 'c24',
  subject: 'ciencias',
  question: 'El ADN es importante porque:',
  options: ['Produce energía en la célula', 'Almacena la información genética', 'Permite la respiración celular', 'Controla el transporte de oxígeno en la sangre'],
  correctAnswer: 1,
  explanation: 'El ADN contiene la información genética necesaria para el funcionamiento y reproducción de los organismos.',
  difficulty: 'facil',
),

Question(
  id: 'c25',
  subject: 'ciencias',
  question: 'En el ciclo del agua, la evaporación ocurre cuando:',
  options: ['El agua se convierte en vapor por el calor', 'El vapor de agua se condensa en nubes', 'El agua cae en forma de lluvia', 'El agua se infiltra en el suelo'],
  correctAnswer: 0,
  explanation: 'La evaporación es el paso del agua líquida a vapor debido al calor solar.',
  difficulty: 'facil',
),

Question(
  id: 'c26',
  subject: 'ciencias',
  question: 'El movimiento de la Tierra alrededor del Sol recibe el nombre de:',
  options: ['Rotación', 'Traslación', 'Evolución', 'Reflexión'],
  correctAnswer: 1,
  explanation: 'La traslación es el movimiento de la Tierra alrededor del Sol y dura aproximadamente 365 días.',
  difficulty: 'facil',
),

Question(
  id: 'c27',
  subject: 'ciencias',
  question: 'En el sistema digestivo, la absorción de nutrientes ocurre principalmente en:',
  options: ['El estómago', 'El intestino delgado', 'El hígado', 'El intestino grueso'],
  correctAnswer: 1,
  explanation: 'El intestino delgado posee vellosidades intestinales que permiten la absorción de nutrientes.',
  difficulty: 'medio',
),

Question(
  id: 'c28',
  subject: 'ciencias',
  question: 'El efecto invernadero se produce por:',
  options: ['La acumulación de gases como CO₂ que retienen calor en la atmósfera', 'La falta de oxígeno en la atmósfera', 'La rotación de la Tierra', 'El movimiento de las placas tectónicas'],
  correctAnswer: 0,
  explanation: 'El exceso de gases como dióxido de carbono intensifica el efecto invernadero, aumentando la temperatura global.',
  difficulty: 'medio',
),

Question(
  id: 'c29',
  subject: 'ciencias',
  question: '¿Cuál es la unidad básica de los seres vivos?',
  options: ['Tejido', 'Átomo', 'Célula', 'Órgano'],
  correctAnswer: 2,
  explanation: 'La célula es la unidad estructural y funcional de todos los seres vivos.',
  difficulty: 'facil',
),

Question(
  id: 'c30',
  subject: 'ciencias',
  question: 'La Teoría de la Deriva Continental de Wegener planteaba que:',
  options: ['Los continentes siempre estuvieron fijos', 'Los continentes se desplazan lentamente sobre la superficie terrestre', 'Los continentes flotan sobre el océano', 'La Tierra es completamente plana'],
  correctAnswer: 1,
  explanation: 'Wegener propuso que los continentes se movían y antes formaban parte de un supercontinente llamado Pangea.',
  difficulty: 'medio',
),

Question(
  id: 'c31',
  subject: 'ciencias',
  question: 'El cambio de un líquido a gas sin necesidad de hervir se denomina:',
  options: ['Condensación', 'Sublimación', 'Evaporación', 'Solidificación'],
  correctAnswer: 2,
  explanation: 'La evaporación ocurre cuando las moléculas más energéticas de un líquido pasan al estado gaseoso sin hervir.',
  difficulty: 'facil',
),

Question(
  id: 'c32',
  subject: 'ciencias',
  question: 'La teoría de la evolución de Charles Darwin se basa principalmente en:',
  options: ['La selección natural', 'La herencia de caracteres adquiridos', 'La creación divina', 'La mutación espontánea'],
  correctAnswer: 0,
  explanation: 'Darwin propuso que las especies evolucionan a través de la selección natural, donde sobreviven los más aptos.',
  difficulty: 'medio',
),

Question(
  id: 'c33',
  subject: 'ciencias',
  question: 'En física, la velocidad se define como:',
  options: ['La distancia recorrida en una unidad de tiempo', 'La cantidad de masa de un objeto', 'La fuerza aplicada sobre un cuerpo', 'El espacio total ocupado por un objeto'],
  correctAnswer: 0,
  explanation: 'La velocidad mide el cambio de posición en un intervalo de tiempo (m/s).',
  difficulty: 'facil',
),

Question(
  id: 'c34',
  subject: 'ciencias',
  question: 'Un ecosistema se define como:',
  options: ['La interacción entre seres vivos y su entorno físico', 'Un grupo de animales de la misma especie', 'Un tipo de planta en peligro de extinción', 'Una cadena alimenticia incompleta'],
  correctAnswer: 0,
  explanation: 'Un ecosistema integra factores bióticos (seres vivos) y abióticos (ambiente físico).',
  difficulty: 'facil',
),

Question(
  id: 'c35',
  subject: 'ciencias',
  question: 'La capa de la atmósfera donde se encuentra la capa de ozono es:',
  options: ['Troposfera', 'Estratosfera', 'Mesosfera', 'Exosfera'],
  correctAnswer: 1,
  explanation: 'La capa de ozono se encuentra en la estratosfera y protege de la radiación ultravioleta.',
  difficulty: 'medio',
),

Question(
  id: 'c36',
  subject: 'ciencias',
  question: 'Los antibióticos son efectivos contra:',
  options: ['Virus', 'Bacterias', 'Hongos', 'Parásitos'],
  correctAnswer: 1,
  explanation: 'Los antibióticos actúan contra bacterias, pero no son efectivos contra virus como la gripe.',
  difficulty: 'medio',
),

Question(
  id: 'c37',
  subject: 'ciencias',
  question: 'El sonido se propaga mejor en:',
  options: ['El vacío', 'El aire', 'El agua', 'Los sólidos'],
  correctAnswer: 3,
  explanation: 'El sonido se transmite más rápido en sólidos porque las partículas están más juntas.',
  difficulty: 'medio',
),

Question(
  id: 'c38',
  subject: 'ciencias',
  question: 'En la tabla periódica, los elementos que forman enlaces metálicos se encuentran principalmente en:',
  options: ['La parte izquierda y central', 'La parte superior derecha', 'La parte inferior derecha', 'Los gases nobles'],
  correctAnswer: 0,
  explanation: 'Los metales ocupan la parte izquierda y central de la tabla periódica.',
  difficulty: 'medio',
),

Question(
  id: 'c39',
  subject: 'ciencias',
  question: 'El corazón humano tiene:',
  options: ['Dos aurículas y dos ventrículos', 'Cuatro aurículas', 'Dos ventrículos únicamente', 'Un solo ventrículo y una aurícula'],
  correctAnswer: 0,
  explanation: 'El corazón posee cuatro cavidades: dos aurículas y dos ventrículos.',
  difficulty: 'facil',
),

Question(
  id: 'c40',
  subject: 'ciencias',
  question: 'Los terremotos se producen principalmente por:',
  options: ['El choque o deslizamiento de placas tectónicas', 'La evaporación del agua', 'El movimiento de los vientos', 'La atracción gravitacional de la Luna'],
  correctAnswer: 0,
  explanation: 'Los sismos son causados por la liberación de energía al chocar o deslizarse placas tectónicas.',
  difficulty: 'dificil',
),

      // ============ CIENCIAS SOCIALES - 60 PREGUNTAS ============

    Question(
  id: 's1',
  subject: 'sociales',
  question: 'Durante la Revolución Francesa, la toma de la Bastilla en 1789 simbolizó:',
  options: ['El fin de la monarquía absoluta', 'El inicio de la Primera Guerra Mundial', 'La independencia de las colonias americanas', 'La caída del Imperio Romano'],
  correctAnswer: 0,
  explanation: 'La toma de la Bastilla marcó el inicio de la Revolución Francesa y simbolizó la lucha contra la monarquía absoluta.',
  difficulty: 'facil',
),

Question(
  id: 's2',
  subject: 'sociales',
  question: 'La Constitución de 1991 en Colombia se caracteriza principalmente por:',
  options: ['Eliminar los derechos fundamentales', 'Reconocer la diversidad étnica y cultural', 'Restablecer la esclavitud', 'Prohibir la libertad de prensa'],
  correctAnswer: 1,
  explanation: 'La Constitución de 1991 reconoció la pluralidad cultural y fortaleció los derechos fundamentales.',
  difficulty: 'medio',
),

Question(
  id: 's3',
  subject: 'sociales',
  question: '¿Cuál fue una de las principales causas de la independencia de las colonias americanas en el siglo XIX?',
  options: ['El dominio militar europeo', 'La influencia de ideas ilustradas', 'La llegada de los vikingos', 'El control del Imperio Bizantino'],
  correctAnswer: 1,
  explanation: 'Las ideas de libertad, igualdad y soberanía influyeron en los movimientos independentistas en América.',
  difficulty: 'facil',
),

Question(
  id: 's4',
  subject: 'sociales',
  question: 'El Frente Nacional en Colombia (1958-1974) consistió en:',
  options: ['La alternancia en el poder entre liberales y conservadores', 'Un gobierno dictatorial militar', 'Un acuerdo de paz con la guerrilla', 'Un pacto entre Colombia y Venezuela'],
  correctAnswer: 0,
  explanation: 'El Frente Nacional fue un acuerdo político que estableció la alternancia en el poder entre liberales y conservadores durante 16 años.',
  difficulty: 'medio',
),

Question(
  id: 's5',
  subject: 'sociales',
  question: 'La Guerra Fría se caracterizó por:',
  options: ['El enfrentamiento directo entre EE.UU. y la URSS', 'Una competencia ideológica, política y tecnológica sin enfrentamiento directo', 'La derrota de Napoleón', 'La expansión del feudalismo en Europa'],
  correctAnswer: 1,
  explanation: 'La Guerra Fría fue una rivalidad indirecta entre Estados Unidos y la Unión Soviética en varios ámbitos, sin guerra directa.',
  difficulty: 'medio',
),

Question(
  id: 's6',
  subject: 'sociales',
  question: 'Simón Bolívar es recordado en la historia latinoamericana como:',
  options: ['El libertador de varios países sudamericanos', 'El emperador de Brasil', 'El fundador del Imperio Inca', 'El primer presidente de EE.UU.'],
  correctAnswer: 0,
  explanation: 'Bolívar lideró procesos de independencia en Colombia, Venezuela, Ecuador, Perú y Bolivia.',
  difficulty: 'facil',
),

Question(
  id: 's7',
  subject: 'sociales',
  question: 'La Revolución Industrial del siglo XVIII tuvo como una de sus principales consecuencias:',
  options: ['El aumento del trabajo manual en el campo', 'La urbanización y el crecimiento de fábricas', 'El fortalecimiento del sistema feudal', 'La desaparición del comercio'],
  correctAnswer: 1,
  explanation: 'La Revolución Industrial impulsó la urbanización y el trabajo en fábricas, transformando las economías.',
  difficulty: 'medio',
),

Question(
  id: 's8',
  subject: 'sociales',
  question: 'En el contexto de la Segunda Guerra Mundial, el Holocausto se refiere a:',
  options: ['La firma del Tratado de Versalles', 'El genocidio contra judíos y otros grupos perseguidos por los nazis', 'La caída del Imperio Otomano', 'La independencia de la India'],
  correctAnswer: 1,
  explanation: 'El Holocausto fue el exterminio sistemático de millones de judíos y otros grupos por el régimen nazi.',
  difficulty: 'dificil',
),

Question(
  id: 's9',
  subject: 'sociales',
  question: 'El derecho al voto de las mujeres en Colombia se reconoció en:',
  options: ['1930', '1954', '1970', '1991'],
  correctAnswer: 1,
  explanation: 'Las mujeres en Colombia obtuvieron el derecho al voto en 1954, ejerciéndolo por primera vez en 1957.',
  difficulty: 'medio',
),

Question(
  id: 's10',
  subject: 'sociales',
  question: 'El modelo económico conocido como neoliberalismo promueve principalmente:',
  options: ['La intervención total del Estado en la economía', 'La apertura de mercados y la reducción del papel estatal', 'El fortalecimiento de monopolios estatales', 'El aislamiento económico de los países'],
  correctAnswer: 1,
  explanation: 'El neoliberalismo busca apertura de mercados, privatización y reducción de la intervención estatal.',
  difficulty: 'medio',
),

Question(
  id: 's11',
  subject: 'sociales',
  question: 'La Primera Guerra Mundial inició en 1914 como consecuencia inmediata de:',
  options: ['La invasión de Polonia', 'El asesinato del archiduque Francisco Fernando', 'La caída del muro de Berlín', 'La firma de la Carta de la ONU'],
  correctAnswer: 1,
  explanation: 'El asesinato del archiduque austrohúngaro en Sarajevo fue el detonante del conflicto en 1914.',
  difficulty: 'medio',
),

Question(
  id: 's12',
  subject: 'sociales',
  question: 'La ONU fue creada en 1945 con el objetivo principal de:',
  options: ['Promover la guerra', 'Mantener la paz y la seguridad internacional', 'Colonizar territorios', 'Reemplazar al Imperio Romano'],
  correctAnswer: 1,
  explanation: 'La ONU se fundó para evitar nuevos conflictos mundiales y promover la cooperación internacional.',
  difficulty: 'facil',
),

Question(
  id: 's13',
  subject: 'sociales',
  question: 'En Colombia, la Minga indígena es una expresión de:',
  options: ['Protesta y organización comunitaria de pueblos indígenas', 'Una fiesta tradicional española', 'Una política estatal de exportaciones', 'Una forma de esclavitud'],
  correctAnswer: 0,
  explanation: 'La Minga es una movilización colectiva de pueblos indígenas en defensa de sus derechos y territorio.',
  difficulty: 'medio',
),

Question(
  id: 's14',
  subject: 'sociales',
  question: 'La globalización se caracteriza por:',
  options: ['El aislamiento de los países', 'La interconexión económica, cultural y tecnológica', 'La eliminación del comercio internacional', 'La desaparición de internet'],
  correctAnswer: 1,
  explanation: 'La globalización implica integración de mercados, culturas y tecnologías a nivel mundial.',
  difficulty: 'facil',
),

Question(
  id: 's15',
  subject: 'sociales',
  question: 'En el periodo colonial en América, las encomiendas consistían en:',
  options: ['El derecho de los indígenas a gobernarse solos', 'Un sistema de trabajo impuesto a los indígenas bajo control de colonos', 'El comercio entre Europa y Asia', 'Una forma de abolir la esclavitud'],
  correctAnswer: 1,
  explanation: 'La encomienda obligaba a indígenas a trabajar para colonos bajo supervisión de la Corona.',
  difficulty: 'dificil',
),

Question(
  id: 's16',
  subject: 'sociales',
  question: 'El apartheid en Sudáfrica fue un sistema de:',
  options: ['Segregación racial', 'Gobierno democrático', 'Independencia cultural', 'Relaciones pacíficas'],
  correctAnswer: 0,
  explanation: 'El apartheid fue un régimen de segregación racial vigente en Sudáfrica hasta 1994.',
  difficulty: 'medio',
),

Question(
  id: 's17',
  subject: 'sociales',
  question: 'El acuerdo de paz de 2016 en Colombia se firmó entre el gobierno y:',
  options: ['El ELN', 'Las FARC-EP', 'Los paramilitares', 'El M-19'],
  correctAnswer: 1,
  explanation: 'El acuerdo de paz de 2016 fue suscrito con las FARC-EP, principal grupo guerrillero del país.',
  difficulty: 'medio',
),

Question(
  id: 's18',
  subject: 'sociales',
  question: 'El Renacimiento en Europa se caracterizó por:',
  options: ['Un retorno al arte y pensamiento clásico grecolatino', 'El fin de la ciencia', 'La imposición del feudalismo', 'El aislamiento cultural'],
  correctAnswer: 0,
  explanation: 'El Renacimiento fue un movimiento cultural que retomó la filosofía y el arte clásico.',
  difficulty: 'facil',
),

Question(
  id: 's19',
  subject: 'sociales',
  question: 'El Canal de Panamá es importante porque:',
  options: ['Une el océano Atlántico con el Pacífico facilitando el comercio mundial', 'Separa Europa de Asia', 'Sirve solo para turismo local', 'Fue construido por los romanos'],
  correctAnswer: 0,
  explanation: 'El canal permite el tránsito marítimo entre el Atlántico y el Pacífico, clave para el comercio.',
  difficulty: 'medio',
),

Question(
  id: 's20',
  subject: 'sociales',
  question: 'La Revolución Mexicana de 1910 se originó principalmente por:',
  options: ['La dictadura de Porfirio Díaz y la desigualdad social', 'La invasión de EE.UU.', 'El fin del feudalismo europeo', 'La abolición de la esclavitud en Brasil'],
  correctAnswer: 0,
  explanation: 'El movimiento inició como rechazo a la dictadura de Díaz y la concentración de tierras.',
  difficulty: 'dificil',
),

Question(
  id: 's21',
  subject: 'sociales',
  question: 'La Doctrina Monroe, proclamada en 1823, establecía que:',
  options: ['Europa no debía intervenir en América', 'EE.UU. debía ser colonia británica', 'América debía invadir Europa', 'Se debía restaurar la monarquía española'],
  correctAnswer: 0,
  explanation: 'La Doctrina Monroe afirmaba "América para los americanos", rechazando intervención europea.',
  difficulty: 'medio',
),

Question(
  id: 's22',
  subject: 'sociales',
  question: 'El desplazamiento forzado en Colombia se relaciona principalmente con:',
  options: ['El narcotráfico y el conflicto armado interno', 'Las migraciones voluntarias', 'Los viajes turísticos', 'El comercio internacional'],
  correctAnswer: 0,
  explanation: 'Millones de personas han sido desplazadas en Colombia debido al conflicto y violencia armada.',
  difficulty: 'medio',
),

Question(
  id: 's23',
  subject: 'sociales',
  question: 'La Revolución Cubana de 1959 fue liderada por:',
  options: ['Che Guevara y Fidel Castro', 'Simón Bolívar y San Martín', 'Mao Zedong y Stalin', 'George Washington y Jefferson'],
  correctAnswer: 0,
  explanation: 'Castro y Guevara encabezaron el proceso revolucionario que derrocó a Batista.',
  difficulty: 'facil',
),

Question(
  id: 's24',
  subject: 'sociales',
  question: 'El Mercosur es un organismo internacional que busca:',
  options: ['Integración económica de países sudamericanos', 'La colonización de África', 'El fin del comercio en América', 'La creación de un solo idioma mundial'],
  correctAnswer: 0,
  explanation: 'Mercosur fomenta la cooperación y el comercio entre países de América del Sur.',
  difficulty: 'medio',
),

Question(
  id: 's25',
  subject: 'sociales',
  question: 'La caída del muro de Berlín en 1989 simbolizó:',
  options: ['El fin de la Guerra Fría y la división de Europa', 'El inicio del Imperio Romano', 'El descubrimiento de América', 'La independencia de la India'],
  correctAnswer: 0,
  explanation: 'El derrumbe del muro representó el fin de la división entre bloques comunista y capitalista.',
  difficulty: 'medio',
),
      Question(
        id: 's26',
        subject: 'sociales',
        question: '¿En qué año se independizó Colombia?',
        options: ['1810', '1819', '1820', '1821'],
        correctAnswer: 1,
        explanation: 'Colombia se independizó el 7 de agosto de 1819 después de la Batalla de Boyacá',
        difficulty: 'facil',
      ),
      Question(
        id: 's27',
        subject: 'sociales',
        question: '¿Cuál es la capital de Colombia?',
        options: ['Medellín', 'Cali', 'Bogotá', 'Barranquilla'],
        correctAnswer: 2,
        explanation: 'Bogotá es la capital y ciudad más grande de Colombia',
        difficulty: 'facil',
      ),
      Question(
        id: 's28',
        subject: 'sociales',
        question: '¿Quién fue el libertador de varios países sudamericanos?',
        options: ['José Martí', 'Simón Bolívar', 'San Martín', 'Sucre'],
        correctAnswer: 1,
        explanation: 'Simón Bolívar fue conocido como El Libertador por liberar varios países de Sudamérica',
        difficulty: 'facil',
      ),
      Question(
        id: 's29',
        subject: 'sociales',
        question: '¿En qué continente se encuentra Colombia?',
        options: ['América del Norte', 'América del Sur', 'América Central', 'El Caribe'],
        correctAnswer: 1,
        explanation: 'Colombia está ubicada en América del Sur, al noroeste del continente',
        difficulty: 'facil',
      ),
      Question(
        id: 's30',
        subject: 'sociales',
        question: '¿Cuál es el río más largo de Colombia?',
        options: ['Río Cauca', 'Río Magdalena', 'Río Meta', 'Río Atrato'],
        correctAnswer: 1,
        explanation: 'El río Magdalena es el río más importante y largo de Colombia',
        difficulty: 'medio',
      ),
    Question(
      id: 's31',
      subject: 'sociales',
      question: 'La Constitución de 1991 estableció a Colombia como un Estado:',
      options: ['Federal y democrático', 'Social de derecho', 'Unitario y centralizado', 'Confederado y republicano'],
      correctAnswer: 1,
      explanation: 'El artículo 1° de la Constitución define a Colombia como un Estado Social de Derecho',
      difficulty: 'medio',
    ),

    Question(
      id: 's32',
      subject: 'sociales',
      question: 'El proceso de independencia de Colombia culminó definitivamente con:',
      options: ['El Grito de Independencia (1810)', 'La Batalla de Boyacá (1819)', 'La Batalla de Carabobo (1821)', 'La Batalla de Pichincha (1822)'],
      correctAnswer: 1,
      explanation: 'La Batalla de Boyacá el 7 de agosto de 1819 selló la independencia de Colombia',
      difficulty: 'facil',
    ),

    Question(
      id: 's33',
      subject: 'sociales',
      question: 'La violencia partidista en Colombia (1948-1958) se caracterizó por:',
      options: ['Conflictos entre conservadores y liberales', 'Guerras de independencia', 'Conflictos con países vecinos', 'Disputas territoriales internas'],
      correctAnswer: 0,
      explanation: 'La Violencia fue un período de enfrentamiento entre los partidos Conservador y Liberal',
      difficulty: 'medio',
    ),

    Question(
      id: 's34',
      subject: 'sociales',
      question: 'El Frente Nacional (1958-1974) se estableció para:',
      options: ['Fortalecer un solo partido', 'Alternar el poder entre liberales y conservadores', 'Establecer una dictadura', 'Crear nuevos partidos políticos'],
      correctAnswer: 1,
      explanation: 'El Frente Nacional acordó la alternancia presidencial entre liberales y conservadores durante 16 años',
      difficulty: 'medio',
    ),

    Question(
      id: 's35',
      subject: 'sociales',
      question: 'Las regiones naturales de Colombia son:',
      options: ['Cuatro: Andina, Caribe, Pacífica y Amazonía', 'Cinco: Andina, Caribe, Pacífica, Orinoquía y Amazonía', 'Seis: Andina, Caribe, Pacífica, Orinoquía, Amazonía e Insular', 'Tres: Andina, Caribe y Pacífica'],
      correctAnswer: 2,
      explanation: 'Colombia se divide en seis regiones naturales, incluyendo la región Insular',
      difficulty: 'facil',
    ),

    Question(
      id: 's36',
      subject: 'sociales',
      question: 'La Gran Colombia, creada en 1819, estaba conformada por:',
      options: ['Solo Colombia actual', 'Colombia y Venezuela', 'Colombia, Venezuela y Ecuador', 'Colombia, Venezuela, Ecuador y Panamá'],
      correctAnswer: 3,
      explanation: 'La Gran Colombia incluía los territorios actuales de Colombia, Venezuela, Ecuador y Panamá',
      difficulty: 'medio',
    ),

    Question(
      id: 's37',
      subject: 'sociales',
      question: 'La economía colonial en América se basó principalmente en:',
      options: ['El comercio libre', 'El sistema de encomienda y la minería', 'La industrialización', 'El desarrollo tecnológico'],
      correctAnswer: 1,
      explanation: 'La economía colonial se sustentó en la encomienda, la minería de oro y plata, y la agricultura',
      difficulty: 'medio',
    ),

    Question(
      id: 's38',
      subject: 'sociales',
      question: 'El mestizaje en América colonial se refiere a:',
      options: ['La mezcla de culturas únicamente', 'La unión solo de españoles e indígenas', 'La mezcla racial y cultural entre españoles, indígenas y africanos', 'El intercambio comercial entre grupos'],
      correctAnswer: 2,
      explanation: 'El mestizaje involucró la mezcla racial y cultural entre españoles, indígenas y africanos',
      difficulty: 'medio',
    ),

    Question(
      id: 's39',
      subject: 'sociales',
      question: 'La Revolución Industrial se caracterizó por:',
      options: ['El retorno a la agricultura', 'La mecanización de la producción', 'La disminución de la población urbana', 'El fortalecimiento del feudalismo'],
      correctAnswer: 1,
      explanation: 'La Revolución Industrial transformó la producción artesanal en producción mecanizada y fabril',
      difficulty: 'facil',
    ),

    Question(
      id: 's40',
      subject: 'sociales',
      question: 'Los Derechos Humanos se fundamentan en:',
      options: ['La capacidad económica', 'La dignidad inherente del ser humano', 'El nivel educativo', 'La nacionalidad'],
      correctAnswer: 1,
      explanation: 'Los Derechos Humanos se basan en la dignidad inherente e inalienable de toda persona',
      difficulty: 'facil',
    ),

      Question(
  id: 'i1',
  subject: 'inglés',
  question: 'Choose the correct option: She ___ to the gym every morning.',
  options: ['go', 'goes', 'going', 'gone'],
  correctAnswer: 1,
  explanation: 'The subject "she" requires the verb in third person singular: "goes".',
  difficulty: 'facil',
),

Question(
  id: 'i2',
  subject: 'inglés',
  question: 'Select the word that is opposite in meaning to "difficult":',
  options: ['Easy', 'Hard', 'Complicated', 'Tough'],
  correctAnswer: 0,
  explanation: 'The antonym of "difficult" is "easy".',
  difficulty: 'facil',
),

Question(
  id: 'i3',
  subject: 'inglés',
  question: 'Which sentence is grammatically correct?',
  options: ['He don’t like pizza', 'She doesn’t like pizza', 'They doesn’t like pizza', 'I doesn’t like pizza'],
  correctAnswer: 1,
  explanation: 'With "she" we use "doesn’t": "She doesn’t like pizza".',
  difficulty: 'facil',
),

Question(
  id: 'i4',
  subject: 'inglés',
  question: 'Complete the sentence: If it ___ tomorrow, we will cancel the picnic.',
  options: ['rain', 'rains', 'rained', 'is raining'],
  correctAnswer: 1,
  explanation: 'In first conditional, the verb goes in present simple: "If it rains, we will cancel the picnic".',
  difficulty: 'medio',
),

Question(
  id: 'i5',
  subject: 'inglés',
  question: 'Choose the correct question: ___ you speak English?',
  options: ['Do', 'Does', 'Is', 'Are'],
  correctAnswer: 0,
  explanation: 'The auxiliary for "you" in present simple is "Do": "Do you speak English?"',
  difficulty: 'facil',
),

Question(
  id: 'i6',
  subject: 'inglés',
  question: 'Find the synonym of "begin":',
  options: ['Start', 'End', 'Finish', 'Close'],
  correctAnswer: 0,
  explanation: 'The synonym of "begin" is "start".',
  difficulty: 'facil',
),

Question(
  id: 'i7',
  subject: 'inglés',
  question: 'Which sentence is in the past continuous tense?',
  options: ['I eat dinner', 'I was eating dinner', 'I will eat dinner', 'I have eaten dinner'],
  correctAnswer: 1,
  explanation: 'Past continuous uses "was/were + verb + ing": "I was eating dinner".',
  difficulty: 'medio',
),

Question(
  id: 'i8',
  subject: 'inglés',
  question: 'Choose the correct option: They have lived in Bogotá ___ 2010.',
  options: ['since', 'for', 'from', 'at'],
  correctAnswer: 0,
  explanation: '"Since" is used for a specific starting point in time.',
  difficulty: 'medio',
),

Question(
  id: 'i9',
  subject: 'inglés',
  question: 'What does the word "environment" mean?',
  options: ['The natural world around us', 'The furniture of a room', 'A type of food', 'A type of sport'],
  correctAnswer: 0,
  explanation: '"Environment" refers to the natural world and surroundings.',
  difficulty: 'facil',
),

Question(
  id: 'i10',
  subject: 'inglés',
  question: 'Choose the correct option: I have never ___ to London.',
  options: ['be', 'been', 'being', 'was'],
  correctAnswer: 1,
  explanation: 'In present perfect, we use "been": "I have never been to London".',
  difficulty: 'medio',
),

Question(
  id: 'i11',
  subject: 'inglés',
  question: 'Select the correct sentence:',
  options: ['There is three books on the table', 'There are three books on the table', 'There be three books on the table', 'There has three books on the table'],
  correctAnswer: 1,
  explanation: '"There are" is used for plural nouns: "There are three books".',
  difficulty: 'facil',
),

Question(
  id: 'i12',
  subject: 'inglés',
  question: 'What is the correct reported speech? He said, "I am tired."',
  options: ['He said he is tired', 'He said he was tired', 'He says he was tired', 'He said he tired'],
  correctAnswer: 1,
  explanation: 'Reported speech requires backshift: "He said he was tired".',
  difficulty: 'medio',
),

Question(
  id: 'i13',
  subject: 'inglés',
  question: 'Choose the correct option: By this time tomorrow, I ___ my exam.',
  options: ['finish', 'will finish', 'will have finished', 'finished'],
  correctAnswer: 2,
  explanation: 'Future perfect: "I will have finished my exam".',
  difficulty: 'dificil',
),

Question(
  id: 'i14',
  subject: 'inglés',
  question: 'Select the option that best completes: She sings ___ than her sister.',
  options: ['good', 'better', 'the best', 'more good'],
  correctAnswer: 1,
  explanation: 'Comparative of "good" is "better".',
  difficulty: 'facil',
),

Question(
  id: 'i15',
  subject: 'inglés',
  question: 'What is the meaning of the phrasal verb "give up"?',
  options: ['Continue', 'Stop trying', 'Start something', 'Take care of'],
  correctAnswer: 1,
  explanation: '"Give up" means to stop doing something or stop trying.',
  difficulty: 'medio',
),

Question(
  id: 'i16',
  subject: 'inglés',
  question: 'Choose the correct question tag: You are Colombian, ___?',
  options: ['aren’t you', 'isn’t you', 'don’t you', 'won’t you'],
  correctAnswer: 0,
  explanation: 'The correct tag for "You are" is "aren’t you?".',
  difficulty: 'medio',
),

Question(
  id: 'i17',
  subject: 'inglés',
  question: 'What does "headline" mean in a newspaper?',
  options: ['The main title of an article', 'The last page', 'The editor’s name', 'The price of the newspaper'],
  correctAnswer: 0,
  explanation: '"Headline" is the main title in a newspaper article.',
  difficulty: 'medio',
),

Question(
  id: 'i18',
  subject: 'inglés',
  question: 'Choose the correct relative pronoun: The man ___ lives next door is very kind.',
  options: ['which', 'who', 'where', 'whose'],
  correctAnswer: 1,
  explanation: '"Who" is used for people: "The man who lives next door".',
  difficulty: 'facil',
),

Question(
  id: 'i19',
  subject: 'inglés',
  question: 'Complete the sentence: If I had studied more, I ___ the exam.',
  options: ['pass', 'will pass', 'would have passed', 'would pass'],
  correctAnswer: 2,
  explanation: 'Third conditional: "If I had studied, I would have passed".',
  difficulty: 'dificil',
),

Question(
  id: 'i20',
  subject: 'inglés',
  question: 'What is the plural of "child"?',
  options: ['Childs', 'Children', 'Childes', 'Childrens'],
  correctAnswer: 1,
  explanation: 'The correct plural form of "child" is "children".',
  difficulty: 'facil',
),

Question(
  id: 'i21',
  subject: 'inglés',
  question: 'Choose the correct preposition: I am interested ___ learning English.',
  options: ['in', 'on', 'at', 'for'],
  correctAnswer: 0,
  explanation: 'The correct collocation is "interested in".',
  difficulty: 'medio',
),

Question(
  id: 'i22',
  subject: 'inglés',
  question: 'Which of the following sentences is passive voice?',
  options: ['She writes a letter', 'A letter is written by her', 'She wrote a letter', 'She is writing a letter'],
  correctAnswer: 1,
  explanation: 'Passive voice: object + verb to be + past participle.',
  difficulty: 'medio',
),

Question(
  id: 'i23',
  subject: 'inglés',
  question: 'What does "affordable" mean?',
  options: ['Too expensive', 'Cheap enough to buy', 'Impossible to find', 'Dangerous'],
  correctAnswer: 1,
  explanation: '"Affordable" means something is reasonably priced and possible to buy.',
  difficulty: 'medio',
),

Question(
  id: 'i24',
  subject: 'inglés',
  question: 'Choose the correct comparative sentence:',
  options: ['My house is more big than yours', 'My house is bigger than yours', 'My house is the bigger than yours', 'My house bigger than yours'],
  correctAnswer: 1,
  explanation: 'Correct comparative form: "bigger".',
  difficulty: 'facil',
),

Question(
  id: 'i25',
  subject: 'inglés',
  question: 'Select the correct conditional: If I ___ rich, I would travel the world.',
  options: ['am', 'was', 'were', 'be'],
  correctAnswer: 2,
  explanation: 'In second conditional we use "were" with all subjects: "If I were rich".',
  difficulty: 'dificil',
),

          // ============ INGLÉS - 40 PREGUNTAS ============
      Question(
        id: 'i26',
        subject: 'inglés',
        question: 'Choose the correct sentence:',
        options: ['She don\'t like apples', 'She doesn\'t likes apples', 'She doesn\'t like apples', 'She not like apples'],
        correctAnswer: 2,
        explanation: 'En tercera persona singular se usa "doesn\'t" + verbo en infinitivo',
        difficulty: 'medio',
      ),
      Question(
        id: 'i27',
        subject: 'inglés',
        question: 'What is the past tense of "go"?',
        options: ['goed', 'went', 'gone', 'going'],
        correctAnswer: 1,
        explanation: 'El pasado simple de "go" es "went"',
        difficulty: 'facil',
      ),
      Question(
        id: 'i28',
        subject: 'inglés',
        question: 'How do you say "Hola" in English?',
        options: ['Goodbye', 'Hello', 'Thanks', 'Please'],
        correctAnswer: 1,
        explanation: '"Hola" se traduce como "Hello" en inglés',
        difficulty: 'facil',
      ),
      Question(
        id: 'i29',
        subject: 'inglés',
        question: 'What is the plural of "child"?',
        options: ['childs', 'childes', 'children', 'child'],
        correctAnswer: 2,
        explanation: 'El plural irregular de "child" es "children"',
        difficulty: 'medio',
      ),
      Question(
        id: 'i30',
        subject: 'inglés',
        question: 'Which is correct?',
        options: ['I am student', 'I am a student', 'I am the student', 'I student'],
        correctAnswer: 1,
        explanation: 'Se usa el artículo "a" antes de sustantivos contables en singular',
        difficulty: 'facil',
      ),
    Question(
      id: 'i31',
      subject: 'inglés',
      question: 'Choose the correct form: "She _______ to work every day."',
      options: ['go', 'goes', 'going', 'gone'],
      correctAnswer: 1,
      explanation: 'Con la tercera persona singular (she) se usa "goes" en presente simple',
      difficulty: 'facil',
    ),

    Question(
      id: 'i32',
      subject: 'inglés',
      question: 'Complete the sentence: "If it _______ tomorrow, we will stay home."',
      options: ['rain', 'rains', 'will rain', 'rained'],
      correctAnswer: 1,
      explanation: 'En las oraciones condicionales tipo 1, se usa presente simple después de "if"',
      difficulty: 'medio',
    ),

    Question(
      id: 'i33',
      subject: 'inglés',
      question: 'What is the past participle of "write"?',
      options: ['wrote', 'written', 'writing', 'writes'],
      correctAnswer: 1,
      explanation: 'El participio pasado de "write" es "written" (verbo irregular)',
      difficulty: 'medio',
    ),

    Question(
      id: 'i34',
      subject: 'inglés',
      question: 'Choose the correct option: "There _______ many people at the party last night."',
      options: ['was', 'were', 'is', 'are'],
      correctAnswer: 1,
      explanation: 'Con "many people" (plural) y "last night" (pasado) se usa "were"',
      difficulty: 'facil',
    ),

    Question(
      id: 'i35',
      subject: 'inglés',
      question: 'Complete with the appropriate modal: "You _______ study harder if you want to pass the exam."',
      options: ['can', 'should', 'may', 'will'],
      correctAnswer: 1,
      explanation: '"Should" expresa consejo o recomendación, es la opción más apropiada',
      difficulty: 'medio',
    ),

    Question(
      id: 'i36',
      subject: 'inglés',
      question: 'Which sentence is in passive voice?',
      options: ['John wrote the letter', 'The letter was written by John', 'John is writing a letter', 'John will write the letter'],
      correctAnswer: 1,
      explanation: 'La voz pasiva usa la estructura "be + past participle", como en "was written"',
      difficulty: 'dificil',
    ),

    Question(
      id: 'i37',
      subject: 'inglés',
      question: 'Complete: "I have lived here _______ 2010."',
      options: ['for', 'since', 'during', 'from'],
      correctAnswer: 1,
      explanation: '"Since" se usa con puntos específicos en el tiempo (2010)',
      difficulty: 'medio',
    ),

    Question(
      id: 'i38',
      subject: 'inglés',
      question: 'Choose the correct comparative: "This book is _______ than that one."',
      options: ['more interesting', 'most interesting', 'interestinger', 'more interested'],
      correctAnswer: 0,
      explanation: 'Los adjetivos largos forman el comparativo con "more + adjective"',
      difficulty: 'medio',
    ),

    Question(
      id: 'i39',
      subject: 'inglés',
      question: 'What does the phrasal verb "give up" mean?',
      options: ['To start something', 'To continue trying', 'To stop trying', 'To give a present'],
      correctAnswer: 2,
      explanation: '"Give up" significa rendirse o dejar de intentar algo',
      difficulty: 'medio',
    ),

    Question(
      id: 'i40',
      subject: 'inglés',
      question: 'Complete the reported speech: He said, "I am tired." → He said that he _______ tired.',
      options: ['is', 'was', 'were', 'will be'],
      correctAnswer: 1,
      explanation: 'En el discurso indirecto, "am" cambia a "was" cuando el verbo principal está en pasado',
      difficulty: 'dificil',
    ),

Question(
  id: 'f1',
  subject: 'filosofía',
  question: 'Según Platón, ¿cuál es el verdadero conocimiento?',
  options: ['El que se obtiene a través de los sentidos', 'El que se adquiere mediante la opinión', 'El que se alcanza por medio de la razón y las ideas', 'El que proviene de la experiencia práctica'],
  correctAnswer: 2,
  explanation: 'Para Platón, el conocimiento verdadero es el que se obtiene mediante la razón, ya que los sentidos solo muestran apariencias.',
  difficulty: 'medio',
),

Question(
  id: 'f2',
  subject: 'filosofía',
  question: 'Aristóteles definía al ser humano como:',
  options: ['Un animal racional', 'Un animal político', 'Un ser trascendente', 'Un ser sensible'],
  correctAnswer: 1,
  explanation: 'Aristóteles definía al hombre como un animal político, pues solo en comunidad puede desarrollar plenamente su racionalidad.',
  difficulty: 'facil',
),

Question(
  id: 'f3',
  subject: 'filosofía',
  question: '¿Cuál fue el aporte central de René Descartes a la filosofía moderna?',
  options: ['La teoría del conocimiento empírico', 'El método de la duda y el cogito', 'La crítica a la moral cristiana', 'El contrato social'],
  correctAnswer: 1,
  explanation: 'Descartes fundamenta la filosofía moderna con el método de la duda metódica y el famoso “pienso, luego existo”.',
  difficulty: 'medio',
),

Question(
  id: 'f4',
  subject: 'filosofía',
  question: 'Para Santo Tomás de Aquino, la relación entre fe y razón es:',
  options: ['Contradictoria, pues una excluye a la otra', 'Complementaria, la razón apoya a la fe', 'Independiente, pues no tienen vínculo', 'La fe es superior y elimina a la razón'],
  correctAnswer: 1,
  explanation: 'Santo Tomás de Aquino sostenía que fe y razón no se contradicen, sino que se complementan en la búsqueda de la verdad.',
  difficulty: 'facil',
),

Question(
  id: 'f5',
  subject: 'filosofía',
  question: 'El empirismo defendido por John Locke sostiene que:',
  options: ['El conocimiento proviene de ideas innatas', 'Todo conocimiento proviene de la experiencia', 'La razón es la única fuente válida de conocimiento', 'El conocimiento es imposible de alcanzar'],
  correctAnswer: 1,
  explanation: 'Locke afirmaba que la mente es una “tabla rasa” y que todo conocimiento surge de la experiencia.',
  difficulty: 'medio',
),

Question(
  id: 'f6',
  subject: 'filosofía',
  question: '¿Qué significa la frase de Nietzsche “Dios ha muerto”?',
  options: ['Que la religión ya no es necesaria', 'Que Dios dejó de existir', 'Que los valores tradicionales han perdido vigencia', 'Que el ateísmo debe imponerse'],
  correctAnswer: 2,
  explanation: 'Nietzsche usa esta frase para señalar la crisis de los valores tradicionales y el fin de la autoridad de la moral cristiana.',
  difficulty: 'dificil',
),

Question(
  id: 'f7',
  subject: 'filosofía',
  question: 'Según Kant, el imperativo categórico implica:',
  options: ['Actuar buscando la felicidad personal', 'Obrar solo según máximas que puedan convertirse en leyes universales', 'Seguir las costumbres de cada sociedad', 'Obedecer siempre a la autoridad'],
  correctAnswer: 1,
  explanation: 'El imperativo categórico de Kant es una ley moral universal: actuar de forma que tu conducta pueda convertirse en norma general.',
  difficulty: 'dificil',
),

Question(
  id: 'f8',
  subject: 'filosofía',
  question: 'El materialismo histórico de Karl Marx plantea que:',
  options: ['La religión determina las relaciones sociales', 'La conciencia determina el ser social', 'La economía y la lucha de clases determinan la historia', 'La moral es independiente de la realidad material'],
  correctAnswer: 2,
  explanation: 'Marx sostiene que la estructura económica es la base sobre la cual se construyen las instituciones y la ideología.',
  difficulty: 'medio',
),

Question(
  id: 'f9',
  subject: 'filosofía',
  question: '¿Qué afirmaba Sócrates con la frase “solo sé que nada sé”?',
  options: ['Que el conocimiento humano es imposible', 'Que la duda es el inicio de la sabiduría', 'Que no hay verdades absolutas', 'Que la ignorancia es preferible al conocimiento'],
  correctAnswer: 1,
  explanation: 'Sócrates reconocía la limitación del conocimiento humano, haciendo de la duda un punto de partida para la filosofía.',
  difficulty: 'facil',
),

Question(
  id: 'f10',
  subject: 'filosofía',
  question: 'El existencialismo de Sartre sostiene que:',
  options: ['La esencia precede a la existencia', 'La existencia precede a la esencia', 'Esencia y existencia son iguales', 'No existe diferencia entre ambas'],
  correctAnswer: 1,
  explanation: 'Sartre afirma que los seres humanos existen primero y luego definen su esencia a través de sus acciones.',
  difficulty: 'dificil',
),

Question(
  id: 'f11',
  subject: 'filosofía',
  question: '¿Qué caracteriza al pensamiento sofista en la Grecia clásica?',
  options: ['El relativismo y la enseñanza de la retórica', 'La búsqueda de la verdad objetiva', 'La crítica a la política democrática', 'El estudio de la naturaleza'],
  correctAnswer: 0,
  explanation: 'Los sofistas defendían el relativismo y enseñaban retórica para triunfar en la vida política.',
  difficulty: 'medio',
),

Question(
  id: 'f12',
  subject: 'filosofía',
  question: '¿Qué filósofo afirmó que “el hombre es la medida de todas las cosas”?',
  options: ['Platón', 'Protágoras', 'Sócrates', 'Aristóteles'],
  correctAnswer: 1,
  explanation: 'Protágoras defendía una postura relativista en la que el hombre es el criterio de verdad.',
  difficulty: 'facil',
),

Question(
  id: 'f13',
  subject: 'filosofía',
  question: 'En la filosofía de Hume, el concepto de causa es:',
  options: ['Una conexión necesaria entre hechos', 'Una ilusión creada por la costumbre', 'Una verdad universal', 'Un principio racional innato'],
  correctAnswer: 1,
  explanation: 'Para Hume, la causalidad no es una necesidad objetiva, sino un hábito mental adquirido por repetición.',
  difficulty: 'dificil',
),

Question(
  id: 'f14',
  subject: 'filosofía',
  question: 'Según Epicuro, la felicidad se alcanza mediante:',
  options: ['El placer moderado y la ausencia de dolor', 'El cumplimiento del deber', 'La contemplación de las ideas', 'La búsqueda del poder'],
  correctAnswer: 0,
  explanation: 'Epicuro defendía el hedonismo racional: vivir con placer moderado y evitando el dolor.',
  difficulty: 'facil',
),

Question(
  id: 'f15',
  subject: 'filosofía',
  question: 'El utilitarismo de Jeremy Bentham sostiene que:',
  options: ['El bien consiste en la felicidad individual', 'El bien consiste en la mayor felicidad para el mayor número', 'El deber es más importante que la felicidad', 'La justicia se basa en derechos naturales'],
  correctAnswer: 1,
  explanation: 'El utilitarismo mide la moralidad de los actos por su capacidad de generar felicidad al mayor número de personas.',
  difficulty: 'medio',
),

Question(
  id: 'f16',
  subject: 'filosofía',
  question: 'Michel Foucault estudió principalmente:',
  options: ['La razón pura', 'El poder y los discursos sociales', 'La esencia del ser', 'El contrato social'],
  correctAnswer: 1,
  explanation: 'Foucault analizó cómo el poder se ejerce a través de discursos e instituciones sociales.',
  difficulty: 'medio',
),

Question(
  id: 'f17',
  subject: 'filosofía',
  question: '¿Qué significa para Heidegger el concepto de “ser-en-el-mundo”?',
  options: ['El hombre como observador del mundo', 'La existencia humana como parte inseparable del mundo', 'La dualidad entre cuerpo y alma', 'El aislamiento de la conciencia'],
  correctAnswer: 1,
  explanation: 'Para Heidegger, el Dasein (ser-ahí) existe siempre en relación con el mundo que lo rodea.',
  difficulty: 'dificil',
),

Question(
  id: 'f18',
  subject: 'filosofía',
  question: 'Thomas Hobbes en su obra "Leviatán" defendía:',
  options: ['Un estado de naturaleza pacífico', 'La necesidad de un poder absoluto para evitar el caos', 'La democracia directa', 'La división de poderes'],
  correctAnswer: 1,
  explanation: 'Hobbes sostenía que, para evitar la violencia del estado de naturaleza, era necesario un soberano absoluto.',
  difficulty: 'medio',
),

Question(
  id: 'f19',
  subject: 'filosofía',
  question: 'Para Rousseau, el contrato social busca:',
  options: ['Imponer un poder absoluto', 'Garantizar la propiedad privada', 'Asegurar la libertad a través de la voluntad general', 'Eliminar la política'],
  correctAnswer: 2,
  explanation: 'Rousseau planteaba que el contrato social debe fundarse en la voluntad general que garantice la libertad.',
  difficulty: 'medio',
),

Question(
  id: 'f20',
  subject: 'filosofía',
  question: 'En la alegoría de la caverna, Platón busca mostrar:',
  options: ['La importancia de la vida política', 'La diferencia entre opinión y conocimiento verdadero', 'La superioridad de los sofistas', 'La imposibilidad de alcanzar la verdad'],
  correctAnswer: 1,
  explanation: 'La alegoría ilustra la diferencia entre la ignorancia basada en apariencias y el verdadero conocimiento de las ideas.',
  difficulty: 'facil',
),

Question(
  id: 'f21',
  subject: 'filosofía',
  question: 'Para Wittgenstein, el límite del lenguaje es:',
  options: ['El límite de la moral', 'El límite del mundo', 'El límite de la política', 'El límite de la razón'],
  correctAnswer: 1,
  explanation: 'Wittgenstein afirmaba que el límite de lo que puede decirse con claridad en el lenguaje es también el límite del mundo.',
  difficulty: 'dificil',
),

Question(
  id: 'f22',
  subject: 'filosofía',
  question: 'El pensamiento de Simone de Beauvoir se centra en:',
  options: ['El análisis del lenguaje', 'La condición femenina y el existencialismo', 'La teoría del contrato social', 'La fenomenología de la percepción'],
  correctAnswer: 1,
  explanation: 'Simone de Beauvoir vinculó el existencialismo con el feminismo, defendiendo que “no se nace mujer, se llega a serlo”.',
  difficulty: 'medio',
),

Question(
  id: 'f23',
  subject: 'filosofía',
  question: 'El escepticismo filosófico sostiene que:',
  options: ['El conocimiento absoluto es imposible', 'La razón es la única fuente de conocimiento', 'La experiencia es la base de toda verdad', 'La moral depende de la religión'],
  correctAnswer: 0,
  explanation: 'El escepticismo defiende que no es posible alcanzar un conocimiento absoluto y seguro.',
  difficulty: 'medio',
),

Question(
  id: 'f24',
  subject: 'filosofía',
  question: 'La dialéctica en Hegel se caracteriza por:',
  options: ['Ser un método empírico', 'El movimiento de tesis, antítesis y síntesis', 'La crítica al relativismo', 'El rechazo a la historia'],
  correctAnswer: 1,
  explanation: 'Hegel explicaba el desarrollo de la historia mediante la dialéctica de tesis, antítesis y síntesis.',
  difficulty: 'medio',
),

Question(
  id: 'f25',
  subject: 'filosofía',
  question: '¿Qué planteaba Maquiavelo en “El Príncipe”?',
  options: ['La política debe estar subordinada a la moral', 'El poder debe ejercerse con virtud cristiana', 'El fin justifica los medios en la política', 'La democracia es la mejor forma de gobierno'],
  correctAnswer: 2,
  explanation: 'Maquiavelo defendía la autonomía de la política y que el fin justifica los medios.',
  difficulty: 'medio',
),

Question(
  id: 'f26',
  subject: 'filosofía',
  question: 'Para Auguste Comte, la sociedad progresa gracias a:',
  options: ['La voluntad divina', 'La evolución biológica', 'El desarrollo científico y la ley de los tres estados', 'La moral cristiana'],
  correctAnswer: 2,
  explanation: 'Comte defendía el positivismo, donde la sociedad evoluciona a través de tres etapas: teológica, metafísica y positiva.',
  difficulty: 'facil',
),

Question(
  id: 'f27',
  subject: 'filosofía',
  question: '¿Qué defiende el pragmatismo filosófico?',
  options: ['La verdad como correspondencia con la realidad', 'La verdad como aquello que funciona en la práctica', 'La verdad como idea innata', 'La verdad como revelación religiosa'],
  correctAnswer: 1,
  explanation: 'El pragmatismo, defendido por filósofos como William James, entiende la verdad como lo que tiene utilidad práctica.',
  difficulty: 'medio',
),

Question(
  id: 'f28',
  subject: 'filosofía',
  question: 'Según Kierkegaard, el ser humano alcanza la autenticidad cuando:',
  options: ['Acepta la angustia y se relaciona con Dios en un salto de fe', 'Vive de acuerdo a la razón universal', 'Se refugia en la masa social', 'Evita la desesperación mediante la ciencia'],
  correctAnswer: 0,
  explanation: 'Kierkegaard afirmaba que la autenticidad se logra al enfrentar la angustia y dar un salto de fe hacia Dios.',
  difficulty: 'dificil',
),

Question(
  id: 'f29',
  subject: 'filosofía',
  question: '¿Cuál fue la principal crítica de Popper al positivismo lógico?',
  options: ['Que no tenía en cuenta la moral', 'Que no consideraba la importancia de la política', 'Que la verificación no es criterio adecuado, sino la falsación', 'Que rechazaba el empirismo'],
  correctAnswer: 2,
  explanation: 'Popper sostenía que las teorías científicas no pueden verificarse definitivamente, sino que deben ser falsables.',
  difficulty: 'dificil',
),

Question(
  id: 'f30',
  subject: 'filosofía',
  question: '¿Qué defendía Hannah Arendt sobre el totalitarismo?',
  options: ['Que es una forma política legítima', 'Que se fundamenta en el miedo y en la destrucción de la pluralidad', 'Que surge solo en sociedades primitivas', 'Que fortalece la democracia'],
  correctAnswer: 1,
  explanation: 'Arendt analizó el totalitarismo como un régimen que destruye la pluralidad y se mantiene mediante el terror.',
  difficulty: 'medio',
),
Question(
 id: 'f31',
 subject: 'filosofía',
 question: '¿Quién es considerado el padre de la filosofía occidental?',
 options: ['Platón', 'Aristóteles', 'Sócrates', 'Tales de Mileto'],
 correctAnswer: 2,
 explanation: 'Sócrates es considerado el padre de la filosofía occidental por su método de preguntas',
 difficulty: 'medio',
      ),
Question(
  id: 'f32',
  subject: 'filosofía',
  question: '¿Qué significa la frase "Pienso, luego existo"?',
  options: ['Que el cuerpo existe', 'Que la mente es real', 'Que dudar de todo prueba la existencia', 'Que los sentidos son confiables'],
  correctAnswer: 2,
  explanation: 'Descartes estableció que el acto de dudar demuestra la existencia del pensamiento y por tanto del ser',
  difficulty: 'dificil',
      ),
Question(
  id: 'f33',
  subject: 'filosofía',
  question: '¿Qué estudia la ética?',
  options: ['La belleza', 'El conocimiento', 'La moral y las costumbres', 'La existencia'],
  correctAnswer: 2,
  explanation: 'La ética es la rama de la filosofía que estudia la moral, las costumbres y el comportamiento humano',
  difficulty: 'medio',
      ),
  Question(
   id: 'f34',
   subject: 'filosofía',
   question: '¿Cuál es la pregunta fundamental de la metafísica?',
   options: ['¿Qué es bello?', '¿Qué es bueno?', '¿Qué es el ser?', '¿Qué es verdad?'],
   correctAnswer: 2,
   explanation: 'La metafísica se pregunta por el ser, la existencia y la realidad fundamental',
   difficulty: 'dificil',
      ),
  Question(
   id: 'f35',
   subject: 'filosofía',
   question: '¿Qué defendía el estoicismo?',
   options: ['El placer como bien supremo', 'La apatía y autocontrol', 'La duda constante', 'El materialismo'],
   correctAnswer: 1,
   explanation: 'Los estoicos defendían la apatía (ausencia de pasiones) y el autocontrol como camino a la felicidad',
   difficulty: 'medio',
      ),
  Question(
   id: 'f36',
   subject: 'filosofía',
        question: 'Según Aristóteles, el ser humano es por naturaleza:',
        options: ['Un animal racional', 'Un ser político', 'Una tabula rasa', 'Un ser espiritual'],
      correctAnswer: 1,
      explanation: 'Aristóteles definió al humano como "zoon politikon", un animal político que necesita vivir en sociedad',
      difficulty: 'medio',
    ),

    Question(
      id: 'f37',
      subject: 'filosofía',
      question: 'El "cogito ergo sum" de Descartes significa:',
      options: ['Existo, luego pienso', 'Pienso, luego existo', 'Dudo, luego creo', 'Siento, luego soy'],
      correctAnswer: 1,
      explanation: 'Descartes estableció que el acto mismo de dudar confirma la existencia del yo pensante',
      difficulty: 'medio',
    ),

    Question(
      id: 'f38',
      subject: 'filosofía',
      question: 'Para Platón, el mundo de las Ideas representa:',
      options: ['La realidad sensible', 'La realidad verdadera e inmutable', 'Las opiniones humanas', 'El mundo físico'],
      correctAnswer: 1,
      explanation: 'Platón distinguía entre el mundo sensible (aparente) y el mundo de las Ideas (realidad verdadera)',
      difficulty: 'dificil',
    ),

    Question(
      id: 'f39',
      subject: 'filosofía',
      question: 'La ética se define como la disciplina que estudia:',
      options: ['Las leyes jurídicas', 'La moral y las costumbres', 'Los sentimientos', 'La política'],
      correctAnswer: 1,
      explanation: 'La ética es la rama de la filosofía que reflexiona sobre la moral y el comportamiento humano',
      difficulty: 'facil',
    ),

    Question(
      id: 'f40',
      subject: 'filosofía',
      question: 'El existencialismo de Sartre sostiene que:',
      options: ['La esencia precede a la existencia', 'La existencia precede a la esencia', 'Esencia y existencia son iguales', 'No existe diferencia entre ambas'],
      correctAnswer: 1,
      explanation: 'Sartre afirma que los seres humanos existen primero y luego definen su esencia a través de sus acciones',
      difficulty: 'dificil',
    ),
    ];
    
    _questionsLoaded = true;
    print('✅ Preguntas cargadas: ${_questions.length}');
    
    // Debug: mostrar cantidad por materia
    Map<String, int> count = {};
    for (var q in _questions) {
      count[q.subject] = (count[q.subject] ?? 0) + 1;
    }
    print('📊 Preguntas por materia: $count');
    
    notifyListeners();
  }

  // ============================================
  // MÉTODOS ESPECIALES DE QUIZ
  // ============================================
  
  void startDiagnosticQuiz({int questionCount = 50}) {
    print('🎯 Iniciando DIAGNÓSTICO con $questionCount preguntas');

    List<String> subjects = ['matemáticas', 'lenguaje', 'ciencias', 'sociales', 'inglés', 'filosofía'];
    int questionsPerSubject = (questionCount / subjects.length).round();
    
    List<Question> diagnosticQuestions = [];
    
    for (String subject in subjects) {
      List<Question> subjectQuestions = _questions.where((q) {
        return normalizeSubjectName(q.subject) == subject;
      }).toList();
      
      if (subjectQuestions.isNotEmpty) {
        subjectQuestions.shuffle();
        diagnosticQuestions.addAll(subjectQuestions.take(questionsPerSubject));
      }
    }
    
    if (diagnosticQuestions.length < questionCount) {
      List<Question> remainingQuestions = _questions.where((q) => 
        !diagnosticQuestions.contains(q)
      ).toList();
      remainingQuestions.shuffle();
      diagnosticQuestions.addAll(remainingQuestions.take(questionCount - diagnosticQuestions.length));
    }
    
    diagnosticQuestions.shuffle();
    
    _currentQuiz = diagnosticQuestions.take(questionCount).toList();
    _currentQuestionIndex = 0;
    _answers.clear();
    _userAnswers.clear();
    _timeSpent = 0;
    _score = 0;
    _currentSubject = 'diagnostico';
    _quizStartTime = DateTime.now();
    _quizCompleted = false;
    _isSavingResult = false;
    _lastResult = null;
    _lastSavedResultId = null;
    
    print('✅ Diagnóstico iniciado con ${_currentQuiz.length} preguntas');
    notifyListeners();
  }

  void startSimulacroCompleto({int questionCount = 150}) {
    print('📝 Iniciando SIMULACRO COMPLETO con $questionCount preguntas');
    
    Map<String, int> distribution = {
      'matemáticas': 25,
      'lenguaje': 30,
      'ciencias': 25,
      'sociales': 25,
      'inglés': 25,
      'filosofía': 20,
    };
    
    int totalDistribution = distribution.values.reduce((a, b) => a + b);
    if (questionCount != totalDistribution) {
      distribution.forEach((subject, count) {
        distribution[subject] = ((count / totalDistribution) * questionCount).round();
      });
    }
    
    List<Question> simulacroQuestions = [];
    
    distribution.forEach((subject, count) {
      List<Question> subjectQuestions = _questions.where((q) {
        return normalizeSubjectName(q.subject) == subject;
      }).toList();
      
      if (subjectQuestions.isNotEmpty) {
        subjectQuestions.shuffle();
        simulacroQuestions.addAll(subjectQuestions.take(count));
        print('   $subject: ${subjectQuestions.take(count).length} preguntas');
      }
    });
    
    simulacroQuestions.shuffle();
    
    _currentQuiz = simulacroQuestions.take(questionCount).toList();
    _currentQuestionIndex = 0;
    _answers.clear();
    _userAnswers.clear();
    _timeSpent = 0;
    _score = 0;
    _currentSubject = 'simulacro';
    _quizStartTime = DateTime.now();
    _quizCompleted = false;
    _isSavingResult = false;
    _lastResult = null;
    _lastSavedResultId = null;
    
    print('✅ Simulacro iniciado con ${_currentQuiz.length} preguntas');
    notifyListeners();
  }

  void startPracticaRapida({int questionCount = 30}) {
    print('⚡ Iniciando PRÁCTICA RÁPIDA con $questionCount preguntas');

    List<String> subjects = ['matemáticas', 'lenguaje', 'ciencias', 'sociales', 'inglés', 'filosofía'];
    int questionsPerSubject = (questionCount / subjects.length).round();
    
    List<Question> practicaQuestions = [];
    
    for (String subject in subjects) {
      List<Question> subjectQuestions = _questions.where((q) {
        return normalizeSubjectName(q.subject) == subject;
      }).toList();
      
      if (subjectQuestions.isNotEmpty) {
        subjectQuestions.shuffle();
        practicaQuestions.addAll(subjectQuestions.take(questionsPerSubject));
      }
    }
    
    if (practicaQuestions.length < questionCount) {
      List<Question> allRemaining = _questions.where((q) => 
        !practicaQuestions.contains(q)
      ).toList();
      allRemaining.shuffle();
      practicaQuestions.addAll(allRemaining.take(questionCount - practicaQuestions.length));
    }
    
    practicaQuestions.shuffle();
    
    _currentQuiz = practicaQuestions.take(questionCount).toList();
    _currentQuestionIndex = 0;
    _answers.clear();
    _userAnswers.clear();
    _timeSpent = 0;
    _score = 0;
    _currentSubject = 'practica_rapida';
    _quizStartTime = DateTime.now();
    _quizCompleted = false;
    _isSavingResult = false;
    _lastResult = null;
    _lastSavedResultId = null;
    
    print('✅ Práctica rápida iniciada con ${_currentQuiz.length} preguntas');
    notifyListeners();
  }

  // ============================================
  // MÉTODOS DE ESTADÍSTICAS Y ANÁLISIS
  // ============================================
  
  Map<String, dynamic> getDashboardStats() {
    int totalQuestions = 0;
    int totalCorrect = 0;
    double totalAccuracy = 0.0;

    print('🔍 DEBUG: Calculando estadísticas del dashboard...');
    print('📚 Estadísticas por materia disponibles: ${_unifiedStats.length}');

    if (_unifiedStats.isNotEmpty) {
      for (String subject in _unifiedStats.keys) {
        UnifiedSubjectStats stats = _unifiedStats[subject]!;

        print('📊 $subject:');
        print('   - Preguntas respondidas: ${stats.totalQuestions}');
        print('   - Precisión: ${stats.accuracy}%');
        
        totalQuestions += stats.totalQuestions;
        int correctForSubject = (stats.totalQuestions * stats.accuracy / 100).round();
        totalCorrect += correctForSubject;
      }
      
      if (totalQuestions > 0) {
        totalAccuracy = (totalCorrect / totalQuestions) * 100;
      }
    }

    print('📈 TOTALES:');
    print('   - Total preguntas: $totalQuestions');
    print('   - Total correctas: $totalCorrect');  
    print('   - Precisión general: ${totalAccuracy.toStringAsFixed(1)}%');

    return {
      'totalQuestions': totalQuestions,
      'correctAnswers': totalCorrect, 
      'accuracy': totalAccuracy,
      'quizSubjectStats': _unifiedStats,
    };
  }

  double getUnifiedSubjectStats(String subject) {
    try {
      final stats = _unifiedStats[normalizeSubjectName(subject)];
      
      if (stats == null) {
        return 0.0;
      }
      
      double progressScore = 0.0;
      
      progressScore += stats.accuracy * 0.4;
      
      int targetQuestions = _getTargetQuestionsForSubject(subject);
      double completionRate = (stats.totalQuestions / targetQuestions).clamp(0.0, 1.0);
      progressScore += completionRate * 0.3;
      
      double consistency = _calculateConsistency(stats);
      progressScore += consistency * 0.2;
      
      double improvement = _calculateImprovement(stats);
      progressScore += improvement * 0.1;
      
      return progressScore.clamp(0.0, 1.0);
      
    } catch (e) {
      print('❌ Error al calcular progreso para $subject: $e');
      return 0.0;
    }
  }

  int _getTargetQuestionsForSubject(String subject) {
    const Map<String, int> subjectTargets = {
      'matemáticas': 50,
      'lenguaje': 50,
      'ciencias': 50,
      'sociales': 50,
      'inglés': 50,
      'filosofía': 50,
    };
    
    return subjectTargets[subject] ?? 40;
  }

  double _calculateConsistency(UnifiedSubjectStats stats) {
    if (stats.recentScores.isEmpty) return 0.0;
    if (stats.recentScores.length < 2) return 0.5;
    
    List<double> scores = stats.recentScores;
    double mean = scores.reduce((a, b) => a + b) / scores.length;
    double variance = scores.map((score) => pow(score - mean, 2)).reduce((a, b) => a + b) / scores.length;
    double stdDev = sqrt(variance);
    
    double consistencyScore = 1.0 - (stdDev / 100.0).clamp(0.0, 1.0);
    return consistencyScore;
  }

  double _calculateImprovement(UnifiedSubjectStats stats) {
    if (stats.recentScores.length < 3) return 0.0;
    
    List<double> scores = stats.recentScores;
    int midPoint = scores.length ~/ 2;
    List<double> firstHalf = scores.sublist(0, midPoint);
    List<double> secondHalf = scores.sublist(midPoint);
    
    double firstAverage = firstHalf.reduce((a, b) => a + b) / firstHalf.length;
    double secondAverage = secondHalf.reduce((a, b) => a + b) / secondHalf.length;
    
    double improvement = (secondAverage - firstAverage) / 100.0;
    return (improvement + 0.5).clamp(0.0, 1.0);
  }

  UnifiedSubjectStats? getSubjectStats(String subject) {
    return _unifiedStats[normalizeSubjectName(subject)];
  }

  int get totalAnsweredQuestions {
    return _unifiedStats.values.fold(0, (total, stats) => total + stats.totalQuestions);
  }

  int get totalCorrectAnswers {
    return _unifiedStats.values.fold(0, (total, stats) {
      return total + (stats.totalQuestions * stats.accuracy / 100).round();
    });
  }

  double get overallAccuracy {
    if (totalAnsweredQuestions == 0) return 0.0;
    return (totalCorrectAnswers / totalAnsweredQuestions) * 100;
  }

  int get totalQuestionsAccumulated {
    return _unifiedStats.values.fold(0, (sum, stats) => sum + stats.totalQuestions);
  }

  int get totalCorrectAccumulated {
    return _unifiedStats.values.fold(0, (sum, stats) => sum + stats.correctAnswers);
  }

  double get accuracyAccumulated {
    int total = totalQuestionsAccumulated;
    if (total == 0) return 0.0;
    return (totalCorrectAccumulated / total) * 100;
  }

  double get averageScore {
    if (_unifiedStats.isEmpty) return 0.0;
    double sum = _unifiedStats.values.fold(0.0, (sum, stats) => sum + stats.averageScore);
    return sum / _unifiedStats.length;
  }

  String getProgressLevel(double progress) {
    if (progress == 0.0) return 'Sin comenzar';
    if (progress < 0.25) return 'Inicial';
    if (progress < 0.50) return 'Básico';
    if (progress < 0.75) return 'Intermedio';
    if (progress < 0.90) return 'Avanzado';
    return 'Excelente';
  }

  List<String> getAvailableSubjects() {
    Set<String> subjects = _questions.map((q) => q.subject).toSet();
    print('📚 Materias disponibles: $subjects');
    return subjects.toList();
  }

  void debugQuestionDistribution() {
    Map<String, int> distribution = {};
    
    for (Question q in _questions) {
      String normalized = normalizeSubjectName(q.subject);
      distribution[normalized] = (distribution[normalized] ?? 0) + 1;
    }
    
    print('📊 Distribución de preguntas por materia:');
    distribution.forEach((subject, count) {
      print('   $subject: $count preguntas');
    });
    print('   TOTAL: ${_questions.length} preguntas');
  }

  void debugQuizStart(String subject) {
    print('🔍 DEBUG: Iniciando quiz de "$subject"');
    String normalized = normalizeSubjectName(subject);
    print('🔄 Materia normalizada: "$normalized"');
    
    Set<String> availableSubjects = _questions.map((q) => q.subject).toSet();
    print('📚 Materias disponibles en preguntas:');
    for (String availableSubject in availableSubjects) {
      String normalizedAvailable = normalizeSubjectName(availableSubject);
      bool matches = normalizedAvailable == normalized;
      print('   "$availableSubject" -> "$normalizedAvailable" ${matches ? "✅ MATCH" : "❌"}');
    }
  }

  void debugStatsIntegrity() {
    print('\n=== DEBUG: Integridad de Estadísticas ===');
    
    _unifiedStats.forEach((subject, stats) {
      List<QuizResult> history = _quizHistory[subject] ?? [];
      
      int expectedTotal = history.fold(0, (sum, result) => sum + result.totalQuestions);
      int expectedCorrect = history.fold(0, (sum, result) => sum + result.score);
      
      print('📊 $subject:');
      print('   Guardado: ${stats.totalQuestions} preguntas, ${stats.correctAnswers} correctas');
      print('   Esperado: $expectedTotal preguntas, $expectedCorrect correctas');
      
      if (stats.totalQuestions != expectedTotal || stats.correctAnswers != expectedCorrect) {
        print('   ⚠️ INCONSISTENCIA DETECTADA');
      } else {
        print('   ✅ Datos consistentes');
      }
    });
    
    print('=== Fin Debug ===\n');
  }

  Map<String, dynamic> getDashboardStatsImproved() {
    debugQuestionDistribution();
    Map<String, dynamic> stats = getDashboardStats();
    
    stats['recentScores.length'] = _quizHistory.values.fold(0, (sum, list) => sum + list.length);
    stats['subjectsWithData'] = _unifiedStats.keys.toList();
    stats['questionsAvailable'] = _questions.length;

    return stats;
  }

  void updateUserStats(AuthProv.AuthProvider authProvider) {
    if (authProvider.user == null) return;
    final userStats = authProvider.user!.stats;
    Map<String, UnifiedSubjectStats> updatedStats = {};

    for (final entry in _unifiedStats.entries) {
      updatedStats[entry.key] = entry.value;
    }

    final newStats = UserStats(
      totalQuestions: userStats.totalQuestions,
      correctAnswers: userStats.correctAnswers,
      accuracy: userStats.accuracy,
      streak: userStats.streak,
      totalPoints: userStats.totalPoints,
      subjectStats: updatedStats,
    );

    authProvider.updateUserStats(newStats);
  }
}