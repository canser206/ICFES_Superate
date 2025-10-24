// ============================================
// lib/models/unified_stats.dart
// ============================================

class UnifiedSubjectStats {
  final String subjectName;
  final double accuracy;
  final double progress;
  final int totalQuestions;
  final int correctAnswers;
  final int incorrectAnswers;
  final List<double> recentScores;
  final DateTime lastUpdated;
  final String? quizType;
  final double averageScore;
  final int currentStreak;
  final int bestStreak;
  final int quizzesTaken;
  final int targetQuestions;
  final DateTime? lastStudyDate;
  final double averageTimePerQuestion;
  final int totalXP;
  final int questionsAttempted;

  UnifiedSubjectStats({
    required this.subjectName,
    this.accuracy = 0.0,
    this.progress = 0.0,
    int? totalQuestions,
    int? correctAnswers,
    int? incorrectAnswers,
    List<double>? recentScores,
    DateTime? lastUpdated,
    this.questionsAttempted = 0,
    this.quizType,
    this.totalXP = 0,
    double? averageScore,
    int? total,
    int? correct,
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.quizzesTaken = 0,
    this.targetQuestions = 50,
    this.lastStudyDate,
    this.averageTimePerQuestion = 0.0,
  })  : totalQuestions = totalQuestions ?? total ?? 0,
        correctAnswers = correctAnswers ?? correct ?? 0,
        // ⭐ CÁLCULO AUTOMÁTICO DE INCORRECTAS
        incorrectAnswers = incorrectAnswers ?? 
                          ((totalQuestions ?? total ?? 0) - (correctAnswers ?? correct ?? 0)),
        recentScores = recentScores ?? const [],
        lastUpdated = lastUpdated ?? DateTime.now(),
        averageScore = averageScore ?? 0.0 {
    // ⭐ VALIDACIÓN EN CONSTRUCTOR
    _validate();
  }

  /// Validación interna
  void _validate() {
    assert(totalQuestions >= 0, 'totalQuestions debe ser >= 0');
    assert(correctAnswers >= 0, 'correctAnswers debe ser >= 0');
    assert(incorrectAnswers >= 0, 'incorrectAnswers debe ser >= 0');
    assert(correctAnswers <= totalQuestions, 'correctAnswers no puede ser mayor que totalQuestions');
    assert(incorrectAnswers <= totalQuestions, 'incorrectAnswers no puede ser mayor que totalQuestions');
    
    // ⭐ VALIDACIÓN CRÍTICA
    final expectedTotal = correctAnswers + incorrectAnswers;
    assert(expectedTotal == totalQuestions, 
      'correctAnswers ($correctAnswers) + incorrectAnswers ($incorrectAnswers) = $expectedTotal != totalQuestions ($totalQuestions)');
    
    assert(accuracy >= 0.0 && accuracy <= 100.0, 'accuracy debe estar entre 0 y 100');
    assert(progress >= 0.0 && progress <= 1.0, 'progress debe estar entre 0 y 1');
  }

  // Getters de compatibilidad
  int get total => totalQuestions;
  int get correct => correctAnswers;
  int get incorrect => incorrectAnswers;
  int get totalQuestionsAnswered => totalQuestions;
  int get totalQuizzes => quizzesTaken > 0 ? quizzesTaken : recentScores.length;

  factory UnifiedSubjectStats.empty({String subjectName = ''}) {
    return UnifiedSubjectStats(
      subjectName: subjectName,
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
      totalXP: 0,
      questionsAttempted: 0,
    );
  }

  factory UnifiedSubjectStats.fromJson(Map<String, dynamic> json) {
    final totalQ = json['totalQuestions'] ?? json['total'] ?? 0;
    final correctA = json['correctAnswers'] ?? json['correct'] ?? 0;
    // ⭐ CALCULAR INCORRECTAS AUTOMÁTICAMENTE
    final incorrectA = json['incorrectAnswers'] ?? (totalQ - correctA);

    return UnifiedSubjectStats(
      subjectName: json['subjectName'] ?? '',
      accuracy: (json['accuracy'] ?? 0.0).toDouble(),
      progress: (json['progress'] ?? 0.0).toDouble(),
      totalQuestions: totalQ,
      correctAnswers: correctA,
      incorrectAnswers: incorrectA,
      questionsAttempted: json['questionsAttempted'] ?? 0,
      totalXP: json['totalXP'] ?? 0,
      recentScores: (json['recentScores'] as List<dynamic>? ?? [])
          .map((e) => (e as num).toDouble())
          .toList(),
      lastUpdated: json['lastUpdated'] != null
          ? DateTime.tryParse(json['lastUpdated']) ?? DateTime.now()
          : DateTime.now(),
      quizType: json['quizType'],
      averageScore: (json['averageScore'] ?? 0.0).toDouble(),
      currentStreak: json['currentStreak'] ?? 0,
      bestStreak: json['bestStreak'] ?? 0,
      quizzesTaken: json['quizzesTaken'] ?? json['totalQuizzes'] ?? 0,
      targetQuestions: json['targetQuestions'] ?? 50,
      lastStudyDate: json['lastStudyDate'] != null
          ? DateTime.tryParse(json['lastStudyDate']) 
          : null,
      averageTimePerQuestion: (json['averageTimePerQuestion'] ?? 0.0).toDouble(),
    );
  }

  factory UnifiedSubjectStats.fromLegacy({
    required String subjectName,
    int correct = 0,
    int total = 0,
    double averageScore = 0.0,
  }) {
    return UnifiedSubjectStats(
      subjectName: subjectName,
      averageScore: averageScore,
      accuracy: total > 0 ? (correct / total) * 100 : 0.0,
      totalQuestions: total,
      correctAnswers: correct,
      incorrectAnswers: total - correct,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'subjectName': subjectName,
      'accuracy': accuracy,
      'progress': progress,
      'totalQuestions': totalQuestions,
      'correctAnswers': correctAnswers,
      'incorrectAnswers': incorrectAnswers,
      'questionsAttempted': questionsAttempted,
      'recentScores': recentScores,
      'lastUpdated': lastUpdated.toIso8601String(),
      'quizType': quizType,
      'totalXP': totalXP,
      'averageScore': averageScore,
      'currentStreak': currentStreak,
      'bestStreak': bestStreak,
      'quizzesTaken': quizzesTaken,
      'targetQuestions': targetQuestions,
      'lastStudyDate': lastStudyDate?.toIso8601String(),
      'averageTimePerQuestion': averageTimePerQuestion,
    };
  }

  UnifiedSubjectStats copyWith({
    String? subjectName,
    double? accuracy,
    double? progress,
    int? totalQuestions,
    int? correctAnswers,
    int? incorrectAnswers,
    int? questionsAttempted,
    List<double>? recentScores,
    DateTime? lastUpdated,
    String? quizType,
    int? totalXP,
    double? averageScore,
    int? currentStreak,
    int? bestStreak,
    int? quizzesTaken,
    int? targetQuestions,
    DateTime? lastStudyDate,
    double? averageTimePerQuestion,
  }) {
    return UnifiedSubjectStats(
      subjectName: subjectName ?? this.subjectName,
      accuracy: accuracy ?? this.accuracy,
      progress: progress ?? this.progress,
      totalQuestions: totalQuestions ?? this.totalQuestions,
      correctAnswers: correctAnswers ?? this.correctAnswers,
      incorrectAnswers: incorrectAnswers ?? this.incorrectAnswers,
      totalXP: totalXP ?? this.totalXP,
      recentScores: recentScores ?? this.recentScores,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      quizType: quizType ?? this.quizType,
      questionsAttempted: questionsAttempted ?? this.questionsAttempted,
      averageScore: averageScore ?? this.averageScore,
      currentStreak: currentStreak ?? this.currentStreak,
      bestStreak: bestStreak ?? this.bestStreak,
      quizzesTaken: quizzesTaken ?? this.quizzesTaken,
      targetQuestions: targetQuestions ?? this.targetQuestions,
      lastStudyDate: lastStudyDate ?? this.lastStudyDate,
      averageTimePerQuestion: averageTimePerQuestion ?? this.averageTimePerQuestion,
    );
  }

  @override
  String toString() {
    return 'UnifiedSubjectStats('
        'subjectName: $subjectName, '
        'accuracy: $accuracy, '
        'totalQuestions: $totalQuestions, '
        'correctAnswers: $correctAnswers, '
        'incorrectAnswers: $incorrectAnswers, '
        'quizzesTaken: $quizzesTaken, '
        'currentStreak: $currentStreak, '
        'totalXP: $totalXP'
        ')';
  }

  /// ⭐ VALIDACIÓN MEJORADA DE INTEGRIDAD
  bool isValid() {
    try {
      // Validación básica
      if (subjectName.isEmpty) {
        print('❌ SubjectName vacío');
        return false;
      }

      if (totalQuestions < 0 || correctAnswers < 0 || incorrectAnswers < 0) {
        print('❌ Valores negativos detectados');
        return false;
      }

      if (correctAnswers > totalQuestions || incorrectAnswers > totalQuestions) {
        print('❌ Correctas o incorrectas exceden el total');
        return false;
      }

      // ⭐ VALIDACIÓN CRÍTICA: suma debe ser igual al total
      if (correctAnswers + incorrectAnswers != totalQuestions) {
        print('❌ correctAnswers ($correctAnswers) + incorrectAnswers ($incorrectAnswers) != totalQuestions ($totalQuestions)');
        return false;
      }

      if (accuracy < 0.0 || accuracy > 100.0) {
        print('❌ Accuracy fuera de rango: $accuracy');
        return false;
      }

      if (progress < 0.0 || progress > 1.0) {
        print('❌ Progress fuera de rango: $progress');
        return false;
      }

      return true;
    } catch (e) {
      print('❌ Error en validación de UnifiedSubjectStats: $e');
      return false;
    }
  }

  /// Factory para migración desde modelos antiguos
  factory UnifiedSubjectStats.fromSubjectStats(Map<String, dynamic> json) {
    final total = json['total'] ?? json['totalQuestions'] ?? 0;
    final correct = json['correct'] ?? json['correctAnswers'] ?? 0;
    final incorrect = json['incorrect'] ?? json['incorrectAnswers'] ?? (total - correct);
    
    return UnifiedSubjectStats(
      subjectName: json['subject'] ?? json['subjectName'] ?? '',
      accuracy: (json['accuracy'] ?? json['averageScore'] ?? 0.0).toDouble(),
      totalQuestions: total,
      correctAnswers: correct,
      incorrectAnswers: incorrect,
      questionsAttempted: json['questionsAttempted'] ?? 0,
      totalXP: json['totalXP'] ?? 0,
      recentScores: (json['recentScores'] as List<dynamic>? ?? [])
          .map((e) => (e as num).toDouble())
          .toList(),
      lastUpdated: json['lastAttempt'] != null
          ? DateTime.tryParse(json['lastAttempt']) ?? DateTime.now()
          : DateTime.now(),
      quizType: json['quizType'],
      progress: (json['progress'] ?? 0.0).toDouble(),
      currentStreak: json['currentStreak'] ?? 0,
      bestStreak: json['bestStreak'] ?? 0,
      quizzesTaken: json['quizzesTaken'] ?? 0,
    );
  }

  factory UnifiedSubjectStats.fromQuizSubjectStats(Map<String, dynamic> json) {
    final total = json['totalQuestionsAnswered'] ?? json['totalQuestions'] ?? 0;
    final correct = json['correctAnswers'] ?? json['correct'] ?? 0;
    final incorrect = json['incorrectAnswers'] ?? (total - correct);
    
    return UnifiedSubjectStats(
      subjectName: json['subject'] ?? json['subjectName'] ?? '',
      accuracy: (json['accuracy'] ?? 0.0).toDouble(),
      questionsAttempted: json['questionsAttempted'] ?? 0,
      totalQuestions: total,
      correctAnswers: correct,
      incorrectAnswers: incorrect,
      totalXP: json['totalXP'] ?? 0,
      recentScores: (json['recentScores'] as List<dynamic>? ?? [])
          .map((e) => (e as num).toDouble())
          .toList(),
      lastUpdated: json['lastAttempt'] != null
          ? DateTime.tryParse(json['lastAttempt']) ?? DateTime.now()
          : DateTime.now(),
      quizType: json['quizType'],
      progress: (json['progress'] ?? 0.0).toDouble(),
      currentStreak: json['currentStreak'] ?? 0,
      bestStreak: json['bestStreak'] ?? 0,
      quizzesTaken: json['quizzesTaken'] ?? 0,
    );
  }

  /// Método helper para recalcular accuracy basado en correct/total
  static double calculateAccuracy(int correct, int total) {
    if (total == 0) return 0.0;
    return (correct / total) * 100;
  }

  /// Método helper para recalcular progress basado en varios factores
  static double calculateProgress(int totalQuestions, int targetQuestions, double accuracy) {
    if (targetQuestions == 0) return 0.0;
    
    final completionFactor = (totalQuestions / targetQuestions).clamp(0.0, 1.0);
    final accuracyFactor = (accuracy / 100.0).clamp(0.0, 1.0);
    
    // Peso: 60% completitud, 40% precisión
    return (completionFactor * 0.6 + accuracyFactor * 0.4).clamp(0.0, 1.0);
  }

  /// Crear una nueva instancia con valores recalculados
  UnifiedSubjectStats recalculate() {
    final newAccuracy = calculateAccuracy(correctAnswers, totalQuestions);
    final newProgress = calculateProgress(totalQuestions, targetQuestions, newAccuracy);
    
    return copyWith(
      accuracy: newAccuracy,
      progress: newProgress,
    );
  }
}