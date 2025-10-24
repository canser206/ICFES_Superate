// models/question.dart
class Question {
  final String id;
  final String subject;
  final String? text;
  final String question;
  final List<String> options;
  final int correctAnswer;
  final String? explanation;
  final String? topic;
  final String difficulty;

  Question({
    required this.id,
    required this.subject,
    required this.question,
    required this.options,
    required this.correctAnswer,
    required this.explanation,
    required this.difficulty,
    this.topic,
    this.text,
  });

  factory Question.fromJson(Map<String, dynamic> json) {
    return Question(
      id: json['id'],
      subject: json['subject'],
      question: json['question'],
      options: List<String>.from(json['options']),
      correctAnswer: json['correctAnswer'],
      explanation: json['explanation'],
      difficulty: json['difficulty'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'subject': subject,
      'question': question,
      'options': options,
      'correctAnswer': correctAnswer,
      'explanation': explanation,
      'difficulty': difficulty,
    };
  }
}
