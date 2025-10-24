// ============================================
// lib/models/quiz_result.dart
// ============================================
import 'question_result.dart';
import 'unified_stats.dart';

/// Modelo unificado de QuizResult con todos los campos requeridos
class QuizResult {
  // ============================================
  // CAMPOS REQUERIDOS
  // ============================================
  final String id;
  final String userId;
  final String subject;
  final int correctCount;
  final int incorrectCount;
  final double accuracy;
  final int totalTimeInSeconds;
  final List<QuestionResult> questionResults;
  final List<String>? newAchievements; 
  final int score;
  final int totalQuestions;
  final int timeSpent;
  final DateTime completedAt;
  final List<QuestionResult> answers;
  
  // ============================================
  // CAMPOS OPCIONALES
  // ============================================
  final bool isPassed;
  final String quizType;
  final UnifiedSubjectStats? stats;
  final bool isProcessed;

  QuizResult({
    required this.id,
    required this.userId,
    required this.subject,
    required this.correctCount,
    required this.incorrectCount,
    required this.accuracy,
    required this.totalTimeInSeconds,
    required this.questionResults,
    required this.newAchievements,
    required this.score,
    required this.totalQuestions,
    required this.timeSpent,
    required this.completedAt,
    required this.answers,
    bool? isPassed,
    String? quizType,
    this.stats,
    this.isProcessed = false,
  })  : isPassed = isPassed ?? (accuracy >= 60.0),
        quizType = quizType ?? subject {
    // ⭐ VALIDACIÓN EN CONSTRUCTOR
    _validate();
  }

  /// Validación interna
  void _validate() {
    assert(id.isNotEmpty, 'ID no puede estar vacío');
    assert(userId.isNotEmpty, 'UserID no puede estar vacío');
    assert(subject.isNotEmpty, 'Subject no puede estar vacío');
    assert(totalQuestions > 0, 'Total de preguntas debe ser > 0');
    assert(score >= 0 && score <= totalQuestions, 'Score inválido');
    assert(newAchievements != null, 'newAchievements no puede ser nulo');
    assert(correctCount >= 0 && correctCount <= totalQuestions, 'correctCount inválido');
    assert(incorrectCount >= 0 && incorrectCount <= totalQuestions, 'incorrectCount inválido');
    assert(correctCount + incorrectCount == totalQuestions, 
      'correctCount ($correctCount) + incorrectCount ($incorrectCount) debe ser igual a totalQuestions ($totalQuestions)');
    assert(accuracy >= 0.0 && accuracy <= 100.0, 'Accuracy debe estar entre 0 y 100');
    assert(timeSpent >= 0, 'Tiempo debe ser >= 0');
    assert(totalTimeInSeconds >= 0, 'Tiempo total debe ser >= 0');
  }

  // ============================================
  // GETTERS CALCULADOS
  // ============================================
  
  int get correctAnswers => score;
  int get incorrectAnswers => totalQuestions - score;
  
  double get percentage => totalQuestions > 0 
      ? (score / totalQuestions) * 100 
      : 0.0;
  
  DateTime get date => completedAt;
  
  String get grade {
    if (percentage >= 90) return 'A+';
    if (percentage >= 85) return 'A';
    if (percentage >= 80) return 'A-';
    if (percentage >= 75) return 'B+';
    if (percentage >= 70) return 'B';
    if (percentage >= 65) return 'B-';
    if (percentage >= 60) return 'C+';
    if (percentage >= 55) return 'C';
    if (percentage >= 50) return 'C-';
    if (percentage >= 45) return 'D';
    return 'F';
  }
  
  String get performanceColor {
    if (percentage >= 80) return 'green';
    if (percentage >= 60) return 'orange';
    return 'red';
  }
  
  String get performanceMessage {
    if (percentage >= 90) return '¡Excelente! 🎉';
    if (percentage >= 80) return '¡Muy bien! 👏';
    if (percentage >= 70) return '¡Buen trabajo! 👍';
    if (percentage >= 60) return 'Puedes mejorar 💪';
    return 'Sigue practicando 📚';
  }
  
  double get avgTimePerQuestion => totalQuestions > 0 
      ? timeSpent / totalQuestions 
      : 0.0;
  
  String get formattedTime {
    final minutes = timeSpent ~/ 60;
    final seconds = timeSpent % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
  
  String get difficultyLevel {
    if (percentage >= 80) return 'Fácil';
    if (percentage >= 60) return 'Medio';
    return 'Difícil';
  }
  
  int get pointsEarned {
    int points = score * 10;
    if (percentage >= 90) points += 50;
    else if (percentage >= 80) points += 30;
    else if (percentage >= 70) points += 15;
    return points;
  }

  // ============================================
  // SERIALIZACIÓN
  // ============================================
  
  factory QuizResult.fromJson(Map<String, dynamic> json) {
    final totalQ = json['totalQuestions'] as int;
    final correctC = json['correctCount'] as int? ?? json['score'] as int;
    final incorrectC = json['incorrectCount'] as int? ?? (totalQ - correctC);
    
    return QuizResult(
      id: json['id'] as String,
      userId: json['userId'] as String,
      subject: json['subject'] as String,
      correctCount: correctC,
      incorrectCount: incorrectC,
      accuracy: (json['accuracy'] as num).toDouble(),
      totalTimeInSeconds: json['totalTimeInSeconds'] as int? ?? json['timeSpent'] as int? ?? 0,
      questionResults: (json['questionResults'] as List<dynamic>)
          .map((result) => QuestionResult.fromJson(result as Map<String, dynamic>))
          .toList(),
      score: json['score'] as int,
      newAchievements: (json['newAchievements'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      totalQuestions: totalQ,
      timeSpent: json['timeSpent'] as int,
      completedAt: DateTime.parse(json['completedAt'] as String),
      answers: (json['answers'] as List<dynamic>)
          .map((answer) => QuestionResult.fromJson(answer as Map<String, dynamic>))
          .toList(),
      isPassed: json['isPassed'] as bool?,
      quizType: json['quizType'] as String?,
      stats: json['stats'] != null
          ? UnifiedSubjectStats.fromJson(json['stats'] as Map<String, dynamic>)
          : null,
      isProcessed: json['isProcessed'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'subject': subject,
      'correctCount': correctCount,
      'incorrectCount': incorrectCount,
      'accuracy': accuracy,
      'totalTimeInSeconds': totalTimeInSeconds,
      'questionResults': questionResults.map((r) => r.toJson()).toList(),
      'score': score,
      'newAchievements': newAchievements,
      'totalQuestions': totalQuestions,
      'timeSpent': timeSpent,
      'completedAt': completedAt.toIso8601String(),
      'answers': answers.map((a) => a.toJson()).toList(),
      'isPassed': isPassed,
      'quizType': quizType,
      'stats': stats?.toJson(),
      'isProcessed': isProcessed,
      // Incluir getters calculados
      'percentage': percentage,
      'correctAnswers': correctAnswers,
      'incorrectAnswers': incorrectAnswers,
      'grade': grade,
      'pointsEarned': pointsEarned,
    };
  }

  factory QuizResult.fromLegacyJson(Map<String, dynamic> json) {
    final totalQ = json['totalQuestions'] as int;
    final scoreValue = json['score'] as int? ?? json['correctAnswers'] as int? ?? 0;
    final correctC = json['correctCount'] as int? ?? scoreValue;
    final incorrectC = json['incorrectCount'] as int? ?? (totalQ - correctC);
    
    return QuizResult(
      id: json['id'] as String? ?? DateTime.now().millisecondsSinceEpoch.toString(),
      userId: json['userId'] as String? ?? 'unknown',
      subject: json['subject'] as String,
      correctCount: correctC,
      incorrectCount: incorrectC,
      accuracy: (json['accuracy'] as num? ?? 0.0).toDouble(),
      totalTimeInSeconds: json['totalTimeInSeconds'] as int? ?? json['timeSpent'] as int? ?? 0,
      questionResults: json['questionResults'] != null
          ? (json['questionResults'] as List<dynamic>)
              .map((r) => QuestionResult.fromJson(r as Map<String, dynamic>))
              .toList()
          : [],
      score: scoreValue,
      newAchievements: (json['newAchievements'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      totalQuestions: totalQ,
      timeSpent: json['timeSpent'] as int? ?? 0,
      completedAt: json['completedAt'] != null 
          ? DateTime.parse(json['completedAt'] as String)
          : DateTime.now(),
      answers: json['answers'] != null
          ? (json['answers'] as List<dynamic>)
              .map((a) => QuestionResult.fromJson(a as Map<String, dynamic>))
              .toList()
          : [],
      isPassed: json['isPassed'] as bool?,
      quizType: json['quizType'] as String? ?? json['subject'] as String,
      stats: json['stats'] != null
          ? UnifiedSubjectStats.fromJson(json['stats'] as Map<String, dynamic>)
          : null,
    );
  }

  // ============================================
  // MÉTODOS ÚTILES
  // ============================================
  
  QuizResult copyWith({
    String? id,
    String? userId,
    String? subject,
    int? correctCount,
    int? incorrectCount,
    double? accuracy,
    int? totalTimeInSeconds,
    List<QuestionResult>? questionResults,
    int? score,
    List<String>? newAchievements,
    int? totalQuestions,
    int? timeSpent,
    DateTime? completedAt,
    List<QuestionResult>? answers,
    bool? isPassed,
    String? quizType,
    UnifiedSubjectStats? stats,
    bool? isProcessed,
  }) {
    return QuizResult(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      subject: subject ?? this.subject,
      correctCount: correctCount ?? this.correctCount,
      incorrectCount: incorrectCount ?? this.incorrectCount,
      accuracy: accuracy ?? this.accuracy,
      totalTimeInSeconds: totalTimeInSeconds ?? this.totalTimeInSeconds,
      questionResults: questionResults ?? this.questionResults,
      score: score ?? this.score,
      newAchievements: newAchievements ?? this.newAchievements,
      totalQuestions: totalQuestions ?? this.totalQuestions,
      timeSpent: timeSpent ?? this.timeSpent,
      completedAt: completedAt ?? this.completedAt,
      answers: answers ?? this.answers,
      isPassed: isPassed ?? this.isPassed,
      quizType: quizType ?? this.quizType,
      stats: stats ?? this.stats,
      isProcessed: isProcessed ?? this.isProcessed,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is QuizResult &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          userId == other.userId;

  @override
  int get hashCode => id.hashCode ^ userId.hashCode;

  @override
  String toString() {
    return 'QuizResult('
        'id: $id, '
        'subject: $subject, '
        'score: $score/$totalQuestions, '
        'correct: $correctCount, '
        'incorrect: $incorrectCount, '
        'percentage: ${percentage.toStringAsFixed(1)}%, '
        'newAchievements: ${newAchievements?.join(', ') ?? 'Ninguna'}, '
        'grade: $grade'
        ')';
  }

  String get detailedSummary {
    return '''
Quiz Result Summary:
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
📝 Subject: $subject
🎯 Score: $score/$totalQuestions ($grade)
📊 Percentage: ${percentage.toStringAsFixed(1)}%
✅ Correct: $correctCount
✅ Nuevas Conquistas: ${newAchievements?.join(', ') ?? 'Ninguna'}
❌ Incorrect: $incorrectCount
⏱️ Time: $formattedTime
🏆 Points: $pointsEarned
${isPassed ? '✅ PASSED' : '❌ FAILED'}
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
$performanceMessage
    ''';
  }

  Map<String, dynamic> getBasicStats() {
    return {
      'correctAnswers': correctAnswers,
      'incorrectAnswers': incorrectAnswers,
      'totalQuestions': totalQuestions,
      'percentage': percentage,
      'newAchievements': newAchievements,
      'grade': grade,
      'timeSpent': timeSpent,
      'formattedTime': formattedTime,
      'avgTimePerQuestion': avgTimePerQuestion,
      'isPassed': isPassed,
      'pointsEarned': pointsEarned,
      'performanceMessage': performanceMessage,
    };
  }

  /// ⭐ VALIDACIÓN MEJORADA
  bool isValid() {
    try {
      // Validaciones básicas
      if (id.isEmpty || userId.isEmpty || subject.isEmpty) {
        print('❌ Validación falló: campos vacíos');
        return false;
      }
      
      if (totalQuestions <= 0) {
        print('❌ Validación falló: totalQuestions <= 0');
        return false;
      }
      
      if (score < 0 || score > totalQuestions) {
        print('❌ Validación falló: score fuera de rango');
        return false;
      }
      
      if (correctCount < 0 || correctCount > totalQuestions) {
        print('❌ Validación falló: correctCount fuera de rango');
        return false;
      }
      
      if (incorrectCount < 0 || incorrectCount > totalQuestions) {
        print('❌ Validación falló: incorrectCount fuera de rango');
        return false;
      }
      
      // ⭐ VALIDACIÓN CRÍTICA: correctCount + incorrectCount = totalQuestions
      if (correctCount + incorrectCount != totalQuestions) {
        print('❌ Validación falló: correctCount ($correctCount) + incorrectCount ($incorrectCount) != totalQuestions ($totalQuestions)');
        return false;
      }
      
      if (timeSpent < 0 || totalTimeInSeconds < 0) {
        print('❌ Validación falló: tiempo negativo');
        return false;
      }
      
      if (accuracy < 0.0 || accuracy > 100.0) {
        print('❌ Validación falló: accuracy fuera de rango');
        return false;
      }
      
      // Validar que answers y questionResults coincidan
      if (answers.length != totalQuestions) {
        print('⚠️ Advertencia: answers.length (${answers.length}) != totalQuestions ($totalQuestions)');
      }
      
      return true;
    } catch (e) {
      print('❌ Error en validación: $e');
      return false;
    }
  }

  List<QuestionResult> get incorrectQuestions {
    return answers.where((answer) => !answer.isCorrect).toList();
  }

  List<QuestionResult> get correctQuestions {
    return answers.where((answer) => answer.isCorrect).toList();
  }

  Map<String, double> getAccuracyByTopic() {
    final topicStats = <String, List<bool>>{};
    
    for (var answer in answers) {
      final topic = answer.topic ?? 'General';
      topicStats.putIfAbsent(topic, () => []);
      topicStats[topic]!.add(answer.isCorrect);
    }
    
    return topicStats.map((topic, results) {
      final correct = results.where((r) => r).length;
      final total = results.length;
      return MapEntry(topic, total > 0 ? (correct / total) * 100 : 0.0);
    });
  }
}