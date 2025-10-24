// ============================================
// lib/models/question_result.dart
// ============================================
import 'package:icfes_app/models/question.dart';

/// Modelo para representar el resultado de una pregunta individual
class QuestionResult {
  final String questionId;
  final Question question; // ⭐ REQUERIDO
  final String questionText;
  final String? userAnswer;
  final String correctAnswer;
  final bool isCorrect;
  final int timeSpent;
  final List<String> options;
  final String? topic;
  final String? explanation;

  QuestionResult({
    required this.questionId,
    required this.question, // ⭐ REQUERIDO
    required this.questionText,
    this.userAnswer,
    required this.correctAnswer,
    required this.isCorrect,
    this.timeSpent = 0,
    this.options = const [],
    this.topic,
    this.explanation,
  });

  // ============================================
  // GETTERS ÚTILES
  // ============================================

  String? get selectedOption => userAnswer;
  bool get wasAnswered => userAnswer != null;

  String get formattedTime {
    if (timeSpent < 60) return '${timeSpent}s';
    final minutes = timeSpent ~/ 60;
    final seconds = timeSpent % 60;
    return '${minutes}m ${seconds}s';
  }

  // ============================================
  // SERIALIZACIÓN
  // ============================================

  factory QuestionResult.fromJson(Map<String, dynamic> json) {
    return QuestionResult(
      questionId: json['questionId'] as String,
      question: Question.fromJson(json['question'] as Map<String, dynamic>), // ⭐ REQUERIDO
      questionText: json['questionText'] as String,
      userAnswer: json['userAnswer'] as String?,
      correctAnswer: json['correctAnswer'] as String,
      isCorrect: json['isCorrect'] as bool? ?? false,
      timeSpent: json['timeSpent'] as int? ?? 0,
      options: json['options'] != null
          ? List<String>.from(json['options'] as List)
          : [],
      topic: json['topic'] as String?,
      explanation: json['explanation'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'questionId': questionId,
      'question': question.toJson(), // ⭐ INCLUIR
      'questionText': questionText,
      'userAnswer': userAnswer,
      'correctAnswer': correctAnswer,
      'isCorrect': isCorrect,
      'timeSpent': timeSpent,
      'options': options,
      'topic': topic,
      'explanation': explanation,
    };
  }

  // ============================================
  // MÉTODOS ÚTILES
  // ============================================

  QuestionResult copyWith({
    String? questionId,
    Question? question,
    String? questionText,
    String? userAnswer,
    String? correctAnswer,
    bool? isCorrect,
    int? timeSpent,
    List<String>? options,
    String? topic,
    String? explanation,
  }) {
    return QuestionResult(
      questionId: questionId ?? this.questionId,
      question: question ?? this.question, // ⭐ REQUERIDO
      questionText: questionText ?? this.questionText,
      userAnswer: userAnswer ?? this.userAnswer,
      correctAnswer: correctAnswer ?? this.correctAnswer,
      isCorrect: isCorrect ?? this.isCorrect,
      timeSpent: timeSpent ?? this.timeSpent,
      options: options ?? this.options,
      topic: topic ?? this.topic,
      explanation: explanation ?? this.explanation,
    );
  }

  @override
  String toString() {
    return 'QuestionResult('
        'id: $questionId, '
        'correct: $isCorrect, '
        'userAnswer: $userAnswer, '
        'correctAnswer: $correctAnswer'
        ')';
  }

  /// Validar integridad del resultado
  bool isValid() {
    return questionId.isNotEmpty &&
        questionText.isNotEmpty &&
        correctAnswer.isNotEmpty &&
        options.isNotEmpty;
  }
}
