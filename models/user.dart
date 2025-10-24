// models/user.dart
import 'package:icfes_app/models/unified_stats.dart';
import 'package:icfes_app/utils/stats_calculator.dart';

class AppUser {
  final String id;
  final String email;
  final String displayName;
  final UserStats stats;
  final int? totalXP;  // ⭐ NUEVO
  final DateTime? lastStudyDate;  // ⭐ NUEVO
  final List<String>? unlockedAchievements;  // ⭐ NUEVO

  AppUser({
    required this.id,
    required this.email,
    required this.displayName,
    required this.stats,
    this.totalXP,
    this.lastStudyDate,
    this.unlockedAchievements,
  });

  AppUser copyWith({
    String? id,
    String? email,
    String? displayName,
    UserStats? stats,
    int? totalXP,
    DateTime? lastStudyDate,
    List<String>? unlockedAchievements,
  }) {
    return AppUser(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      stats: stats ?? this.stats,
      totalXP: totalXP ?? this.totalXP,
      lastStudyDate: lastStudyDate ?? this.lastStudyDate,
      unlockedAchievements: unlockedAchievements ?? this.unlockedAchievements,
    );
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] ?? '',
      email: json['email'] ?? '',
      displayName: json['displayName'] ?? '',
      stats: UserStats.fromJson(json['stats'] ?? {}),
      totalXP: json['totalXP'] ?? 0,
      lastStudyDate: json['lastStudyDate'] != null
          ? DateTime.parse(json['lastStudyDate'])
          : null,
      unlockedAchievements: json['unlockedAchievements'] != null
          ? List<String>.from(json['unlockedAchievements'] as List)
          : [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'displayName': displayName,
      'stats': stats.toJson(),
      'totalXP': totalXP,
      'lastStudyDate': lastStudyDate?.toIso8601String(),
      'unlockedAchievements': unlockedAchievements,
    };
  }

  factory AppUser.empty() => AppUser(
        id: '',
        email: '',
        displayName: '',
        stats: UserStats.empty(),
        totalXP: 0,
        lastStudyDate: null,
        unlockedAchievements: [],
      );
}

class UserStats {
  final int totalQuestions;
  final int correctAnswers;
  final double accuracy;
  final int streak;
  final int bestStreak; // 🆕 AGREGAR ESTO
  final int totalPoints;
  final Map<String, UnifiedSubjectStats> subjectStats;
  final List<String> unlockedAchievements;
  final int totalXP;
  final DateTime? lastStudyDate;

  UserStats({
    required this.totalQuestions,
    required this.correctAnswers,
    required this.accuracy,
    required this.streak,
    this.bestStreak = 0, // 🆕 AGREGAR ESTO
    required this.totalPoints,
    required this.subjectStats,
    this.unlockedAchievements = const [],
    this.totalXP = 0,
    this.lastStudyDate,
  });

UserStats copyWith({
    int? totalQuestions,
    int? correctAnswers,
    double? accuracy,
    int? streak,
    int? bestStreak, // 🆕 AGREGAR ESTO
    int? totalPoints,
    Map<String, UnifiedSubjectStats>? subjectStats,
    List<String>? unlockedAchievements,
    int? totalXP,
    DateTime? lastStudyDate,
  }) {
    return UserStats(
      totalQuestions: totalQuestions ?? this.totalQuestions,
      correctAnswers: correctAnswers ?? this.correctAnswers,
      accuracy: accuracy ?? this.accuracy,
      streak: streak ?? this.streak,
      bestStreak: bestStreak ?? this.bestStreak, // 🆕 AGREGAR ESTO
      totalPoints: totalPoints ?? this.totalPoints,
      subjectStats: subjectStats ?? this.subjectStats,
      unlockedAchievements: unlockedAchievements ?? this.unlockedAchievements,
      totalXP: totalXP ?? this.totalXP,
      lastStudyDate: lastStudyDate ?? this.lastStudyDate,
    );
  }

factory UserStats.fromJson(Map<String, dynamic> json) {
    final Map<String, UnifiedSubjectStats> statsMap = {};

    // Migración automática desde modelos antiguos
    if (json['subjectStats'] != null) {
      json['subjectStats'].forEach((key, value) {
        statsMap[key] = UnifiedSubjectStats.fromSubjectStats(value);
      });
    } else if (json['quizStats'] != null) {
      json['quizStats'].forEach((key, value) {
        statsMap[key] = UnifiedSubjectStats.fromQuizSubjectStats(value);
      });
    } else if (json['unifiedStats'] != null) {
      json['unifiedStats'].forEach((key, value) {
        statsMap[key] = UnifiedSubjectStats.fromJson(value);
      });
    }

    return UserStats(
      totalQuestions: json['totalQuestions'] ?? 0,
      correctAnswers: json['correctAnswers'] ?? 0,
      accuracy: (json['accuracy'] ?? 0.0).toDouble(),
      streak: json['streak'] ?? 0,
      bestStreak: json['bestStreak'] ?? 0, // 🆕 AGREGAR ESTO
      totalPoints: json['totalPoints'] ?? 0,
      subjectStats: (json['subjectStats'] as Map<String, dynamic>?)?.map(
            (key, value) => MapEntry(
              key,
              UnifiedSubjectStats.fromJson(value as Map<String, dynamic>),
            ),
          ) ?? {},
      unlockedAchievements: json['unlockedAchievements'] != null
          ? List<String>.from(json['unlockedAchievements'] as List)
          : [],
      totalXP: json['totalXP'] ?? 0,
      lastStudyDate: json['lastStudyDate'] != null
          ? DateTime.parse(json['lastStudyDate'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalQuestions': totalQuestions,
      'correctAnswers': correctAnswers,
      'accuracy': accuracy,
      'streak': streak,
      'bestStreak': bestStreak, // 🆕 AGREGAR ESTO
      'totalPoints': totalPoints,
      'subjectStats': subjectStats.map((key, value) => MapEntry(key, value.toJson())),
      'unlockedAchievements': unlockedAchievements,
      'totalXP': totalXP,
      'lastStudyDate': lastStudyDate?.toIso8601String(),
    };
  }

factory UserStats.empty() => UserStats(
        totalQuestions: 0,
        correctAnswers: 0,
        accuracy: 0.0,
        streak: 0,
        bestStreak: 0, // 🆕 AGREGAR ESTO
        totalPoints: 0,
        subjectStats: {},
        unlockedAchievements: [],
        totalXP: 0,
        lastStudyDate: null,
      );

      UserStats updateStreak() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    
    int newStreak = streak;
    int newBestStreak = bestStreak;
    DateTime newLastStudyDate = now;

    if (lastStudyDate == null) {
      // Primera vez estudiando
      newStreak = 1;
      newBestStreak = 1;
    } else {
      final lastStudy = DateTime(
        lastStudyDate!.year,
        lastStudyDate!.month,
        lastStudyDate!.day,
      );
      final daysDifference = today.difference(lastStudy).inDays;

      if (daysDifference == 0) {
        // Ya estudió hoy, mantener racha
        newStreak = streak;
      } else if (daysDifference == 1) {
        // Estudió ayer, incrementar racha
        newStreak = streak + 1;
        if (newStreak > bestStreak) {
          newBestStreak = newStreak;
        }
      } else {
        // Perdió la racha
        newStreak = 1;
      }
    }

    return copyWith(
      streak: newStreak,
      bestStreak: newBestStreak,
      lastStudyDate: newLastStudyDate,
    );
      }

// ✅ Getters calculados dinámicamente
  int get level {
    return (totalQuestions / 100).floor() + 1;
  }
  
  int get currentStreak {
    return _calculateCurrentStreak();
  }
  
  int _calculateCurrentStreak() {
    // Calcular racha basada en últimos resultados
    List<double> recentAccuracies = [];
    subjectStats.values.forEach((stats) {
      recentAccuracies.addAll(stats.recentScores);
    });
    
    if (recentAccuracies.isEmpty) return 0;
    
    // Contar cuántos quiz consecutivos con >70% accuracy
    int streak = 0;
    for (int i = recentAccuracies.length - 1; i >= 0; i--) {
      if (recentAccuracies[i] >= 70.0) {
        streak++;
      } else {
        break;
      }
    }
    return streak;
  }
  
  // ✅ Método para recalcular después de actualización
  UserStats recalculate() {
    return UserStats(
      totalQuestions: totalQuestions,
      correctAnswers: correctAnswers,
      accuracy: accuracy,
      streak: currentStreak, // Usará el getter calculado
      totalPoints: totalPoints,
      subjectStats: subjectStats,
      unlockedAchievements: unlockedAchievements,
      totalXP: totalXP,
      lastStudyDate: lastStudyDate,
    );
  }
// En tu UserStats o donde calcules progreso individual
Map<String, double> getSubjectProgressMap() {
  Map<String, double> progressMap = {};
  
  subjectStats.forEach((subject, stats) {
    if (stats.totalQuestions > 0) {
      // Calcular progreso real basado en datos actuales
      double accuracy = stats.accuracy / 100.0;
      double completion = (stats.totalQuestions / 50.0).clamp(0.0, 1.0);
      progressMap[subject] = (accuracy * 0.7 + completion * 0.3);
    } else {
      progressMap[subject] = 0.0;
    }
  });
  
  return progressMap;
}
}

class SubjectStats {
  final int correct;
  final int total;
  final double averageScore;

  SubjectStats({
    required this.correct,
    required this.total,
    required this.averageScore,
  });

  factory SubjectStats.fromJson(Map<String, dynamic> json) {
    return SubjectStats(
      correct: json['correct'] ?? 0,
      total: json['total'] ?? 0,
      averageScore: (json['averageScore'] ?? 0.0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'correct': correct,
      'total': total,
      'averageScore': averageScore,
    };
  }
}
