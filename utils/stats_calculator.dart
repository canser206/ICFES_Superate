// lib/utils/stats_calculator.dart

import 'dart:math' as math;
import '../models/unified_stats.dart';
import '../models/quiz_result.dart';

/// Calculadora centralizada para todas las operaciones de estadísticas
/// ÚNICO PUNTO donde se realizan cálculos para evitar inconsistencias
class StatsCalculator {
  
  // ========================================
  // CÁLCULOS BÁSICOS
  // ========================================
  
  /// Calcula la precisión (accuracy) basada en respuestas correctas y totales
  static double calculateAccuracy(int correct, int total) {
    if (total <= 0) return 0.0;
    return ((correct / total) * 100.0).clamp(0.0, 100.0);
  }

  /// Calcula el promedio de una lista de puntajes recientes
  static double calculateAverageScore(List<double> recentScores) {
    if (recentScores.isEmpty) return 0.0;
    final average = recentScores.reduce((a, b) => a + b) / recentScores.length;
    return average.clamp(0.0, 100.0);
  }

  // ========================================
  // CÁLCULOS AVANZADOS
  // ========================================
  
  static UnifiedSubjectStats updateStatsFromQuizResult(
    UnifiedSubjectStats currentStats,
    QuizResult quizResult,
  ) {
    final newTotalQuestions = currentStats.totalQuestions + quizResult.totalQuestions;
    final newCorrectAnswers = currentStats.correctAnswers + quizResult.score;
    final newIncorrectAnswers = currentStats.incorrectAnswers + quizResult.incorrectAnswers;
    
    final newAccuracy = calculateAccuracy(newCorrectAnswers, newTotalQuestions);
    
    // Actualizar racha
    final newStreak = quizResult.accuracy >= 60 
        ? currentStats.currentStreak + 1 
        : 0;
    final newBestStreak = newStreak > currentStats.bestStreak 
        ? newStreak 
        : currentStats.bestStreak;

    // Agregar score reciente
    final updatedScores = [...currentStats.recentScores, quizResult.accuracy];
    if (updatedScores.length > 10) {
      updatedScores.removeAt(0); // Mantener solo los últimos 10
    }

    return UnifiedSubjectStats(
      subjectName: currentStats.subjectName,
      totalQuestions: newTotalQuestions,
      correctAnswers: newCorrectAnswers,
      incorrectAnswers: newIncorrectAnswers,
      accuracy: newAccuracy,
      currentStreak: newStreak,
      bestStreak: newBestStreak,
      quizzesTaken: currentStats.quizzesTaken + 1,
      recentScores: updatedScores,
      averageScore: calculateAverageScore(updatedScores),
      lastStudyDate: DateTime.now(),
      lastUpdated: DateTime.now(),
      progress: calculateSimpleProgress(newCorrectAnswers, newTotalQuestions, currentStats.targetQuestions),
    );
  }

  static double calculateSimpleProgress(int correct, int total, int target) {
    if (target <= 0) return 0.0;

    double accuracyProgress = total > 0 ? (correct / total) : 0.0;
    double completionProgress = (total / target).clamp(0.0, 1.0);
    
    return ((accuracyProgress * 0.4) + (completionProgress * 0.6)) * 100;
  }

  /// Calcula la consistencia basada en la desviación estándar de puntajes
  /// Retorna un valor entre 0.0 (inconsistente) y 1.0 (muy consistente)
  static double calculateConsistency(UnifiedSubjectStats stats) {
    final scores = stats.recentScores;
    if (scores.isEmpty) return 0.0;
    if (scores.length < 2) return 0.5;
    
    double mean = scores.reduce((a, b) => a + b) / scores.length;
    double variance = scores
        .map((score) => (score - mean) * (score - mean))
        .reduce((a, b) => a + b) / scores.length;
    
    double stdDev = variance > 0 ? math.sqrt(variance) : 0.0;
    return (1.0 - (stdDev / 100.0)).clamp(0.0, 1.0);
  }

  /// Calcula la mejora comparando la primera mitad vs la segunda mitad de scores
  /// Retorna un valor entre 0.0 (empeoró) y 1.0 (mejoró mucho)
  static double calculateImprovement(UnifiedSubjectStats stats) {
    final scores = stats.recentScores;
    if (scores.length < 3) return 0.0;
    
    int mid = scores.length ~/ 2;
    if (mid == 0) return 0.0;
    
    double firstAvg = scores.sublist(0, mid).reduce((a, b) => a + b) / mid;
    double secondAvg = scores.sublist(mid).reduce((a, b) => a + b) / 
                       (scores.length - mid);
    
    double improvement = (secondAvg - firstAvg) / 100.0;
    return (improvement + 0.5).clamp(0.0, 1.0);
  }

  /// Calcula el progreso general considerando múltiples factores
  /// - 40% Precisión
  /// - 30% Completitud
  /// - 20% Consistencia
  /// - 10% Mejora
  static double calculateProgress(
    UnifiedSubjectStats stats, {
    int targetQuestions = 50,
  }) {
    double accuracyScore = (stats.accuracy / 100.0) * 0.4;
    
    double completionRate = (stats.totalQuestions / targetQuestions)
        .clamp(0.0, 1.0);
    double completionScore = completionRate * 0.3;
    
    double consistency = calculateConsistency(stats) * 0.2;
    double improvement = calculateImprovement(stats) * 0.1;
    
    double progressScore = accuracyScore + 
                          completionScore + 
                          consistency + 
                          improvement;
    
    return progressScore.clamp(0.0, 1.0);
  }

  // ========================================
  // ACTUALIZACIÓN DE ESTADÍSTICAS
  // ========================================
  
  /// ⭐ Actualiza las estadísticas de una materia después de completar un quiz
  static UnifiedSubjectStats updateStatsAfterQuiz(
    UnifiedSubjectStats current,
    QuizResult result,
  ) {
    print('');
    print('─────────────────────────────────────');
    print('📊 Actualizando estadísticas después del quiz');
    print('─────────────────────────────────────');
    
    // ═══════════════════════════════════════
    // 🔢 CALCULAR NUEVOS TOTALES
    // ═══════════════════════════════════════
    int newTotal = current.totalQuestions + result.totalQuestions;
    int newCorrect = current.correctAnswers + result.score;
    
    // ⭐ VALIDACIÓN CRÍTICA: Asegurar que incorrect nunca sea negativo
    int newIncorrect = (newTotal - newCorrect).clamp(0, newTotal);
    
    print('📈 Antes: ${current.correctAnswers}/${current.totalQuestions}');
    print('➕ Quiz: ${result.score}/${result.totalQuestions}');
    print('📊 Después: $newCorrect/$newTotal (incorrectas: $newIncorrect)');
    
    // ⭐ Verificación de integridad crítica
    if (newTotal != newCorrect + newIncorrect) {
      print('⚠️ ADVERTENCIA: Inconsistencia detectada');
      print('   Expected: $newTotal');
      print('   Got: ${newCorrect + newIncorrect}');
      print('   Ajustando newIncorrect...');
      newIncorrect = newTotal - newCorrect;
    }

    // ═══════════════════════════════════════
    // 🎯 CALCULAR NUEVA PRECISIÓN (CON CLAMP)
    // ═══════════════════════════════════════
    double newAccuracy = calculateAccuracy(newCorrect, newTotal);
    newAccuracy = newAccuracy.clamp(0.0, 100.0); // ⭐ Clamp adicional
    
    print('🎯 Precisión: ${current.accuracy.toStringAsFixed(1)}% → ${newAccuracy.toStringAsFixed(1)}%');

    // ═══════════════════════════════════════
    // 📊 ACTUALIZAR SCORES RECIENTES
    // ═══════════════════════════════════════
    List<double> newRecentScores = List<double>.from(current.recentScores);
    
    // ⭐ Validar que el score del quiz esté en rango
    double validatedQuizAccuracy = result.accuracy.clamp(0.0, 100.0);
    newRecentScores.add(validatedQuizAccuracy);
    
    // Mantener solo los últimos 10 scores
    if (newRecentScores.length > 10) {
      newRecentScores = newRecentScores.sublist(newRecentScores.length - 10);
    }

    // ═══════════════════════════════════════
    // 📈 CALCULAR NUEVO PROMEDIO (CON CLAMP)
    // ═══════════════════════════════════════
    double newAverageScore = calculateAverageScore(newRecentScores);
    newAverageScore = newAverageScore.clamp(0.0, 100.0); // ⭐ Clamp adicional
    
    print('📈 Score promedio: ${current.averageScore.toStringAsFixed(1)}% → ${newAverageScore.toStringAsFixed(1)}%');

    // ═══════════════════════════════════════
    // 🔥 ACTUALIZAR RACHA
    // ═══════════════════════════════════════
    int newStreak = validatedQuizAccuracy >= 60.0 
        ? current.currentStreak + 1 
        : 0;
    
    int newBestStreak = newStreak > current.bestStreak 
        ? newStreak 
        : current.bestStreak;

    if (newStreak > 0) {
      print('🔥 Racha: ${current.currentStreak} → $newStreak ${newStreak > current.currentStreak ? "🎉" : ""}');
    } else {
      print('💔 Racha perdida (precisión: ${validatedQuizAccuracy.toStringAsFixed(1)}%)');
    }

    if (newBestStreak > current.bestStreak) {
      print('🏆 ¡Nueva mejor racha! $newBestStreak');
    }

    // ═══════════════════════════════════════
    // ⏱️ CALCULAR NUEVO TIEMPO PROMEDIO
    // ═══════════════════════════════════════
    double totalTime = (current.averageTimePerQuestion * current.totalQuestions) + 
                       result.totalTimeInSeconds;
    double newAverageTime = newTotal > 0 ? totalTime / newTotal : 0.0;
    newAverageTime = newAverageTime.clamp(0.0, double.infinity);
    
    print('⏱️ Tiempo promedio por pregunta: ${current.averageTimePerQuestion.toStringAsFixed(1)}s → ${newAverageTime.toStringAsFixed(1)}s');

    // ═══════════════════════════════════════
    // 📊 CALCULAR NUEVO PROGRESO (CON CLAMP)
    // ═══════════════════════════════════════
    final targetQuestions = current.targetQuestions > 0 
        ? current.targetQuestions 
        : 50;
    
    // Crear stats temporales para calcular progreso
    UnifiedSubjectStats tempStats = current.copyWith(
      totalQuestions: newTotal,
      correctAnswers: newCorrect,
      incorrectAnswers: newIncorrect,
      accuracy: newAccuracy,
    );
    
    double newProgress = calculateProgress(
      tempStats,
      targetQuestions: targetQuestions,
    ) * 100; // Convertir a porcentaje (0-100)
    
    // ⭐ CLAMP CRÍTICO: Asegurar que el progreso esté en rango válido
    newProgress = newProgress.clamp(0.0, 100.0);
    
    print('📊 Progreso: ${current.progress.toStringAsFixed(1)}% → ${newProgress.toStringAsFixed(1)}%');

    // ═══════════════════════════════════════
    // 💾 RETORNAR ESTADÍSTICAS ACTUALIZADAS
    // ═══════════════════════════════════════
    final updatedStats = current.copyWith(
      totalQuestions: newTotal,
      correctAnswers: newCorrect,
      incorrectAnswers: newIncorrect,
      accuracy: newAccuracy,
      recentScores: newRecentScores,
      averageScore: newAverageScore,
      currentStreak: newStreak,
      bestStreak: newBestStreak,
      progress: newProgress,
      lastUpdated: DateTime.now(),
      lastStudyDate: DateTime.now(),
      averageTimePerQuestion: newAverageTime,
      quizzesTaken: current.quizzesTaken + 1,
      quizType: result.quizType,
    );

    // ⭐ Validación final
    if (!_validateUpdatedStats(updatedStats, current, result)) {
      print('⚠️ ADVERTENCIA: Validación de estadísticas falló');
    }

    print('✅ Estadísticas actualizadas correctamente');
    print('─────────────────────────────────────');
    print('');

    return updatedStats;
  }

  // ========================================
  // VALIDACIONES
  // ========================================
  
  /// Valida estadísticas después de actualización
  static bool _validateUpdatedStats(
    UnifiedSubjectStats updated,
    UnifiedSubjectStats previous,
    QuizResult result,
  ) {
    bool isValid = true;

    // Validar que los totales aumentaron correctamente
    final expectedTotal = previous.totalQuestions + result.totalQuestions;
    if (updated.totalQuestions != expectedTotal) {
      print('⚠️ Total de preguntas no coincide: ${updated.totalQuestions} != $expectedTotal');
      isValid = false;
    }

    // Validar suma
    if (updated.totalQuestions != updated.correctAnswers + updated.incorrectAnswers) {
      print('⚠️ Suma incorrecta: ${updated.correctAnswers} + ${updated.incorrectAnswers} != ${updated.totalQuestions}');
      isValid = false;
    }

    // Validar rangos
    if (updated.accuracy < 0 || updated.accuracy > 100) {
      print('⚠️ Precisión fuera de rango: ${updated.accuracy}');
      isValid = false;
    }

    if (updated.progress < 0 || updated.progress > 100) {
      print('⚠️ Progreso fuera de rango: ${updated.progress}');
      isValid = false;
    }

    // ⭐ NUEVA VALIDACIÓN: averageScore en rango
    if (updated.averageScore < 0 || updated.averageScore > 100) {
      print('⚠️ Average score fuera de rango: ${updated.averageScore}');
      isValid = false;
    }

    // ⭐ NUEVA VALIDACIÓN: recentScores no excede 10
    if (updated.recentScores.length > 10) {
      print('⚠️ RecentScores excede límite: ${updated.recentScores.length} > 10');
      isValid = false;
    }

    // ⭐ NUEVA VALIDACIÓN: Cada score en recentScores en rango
    for (int i = 0; i < updated.recentScores.length; i++) {
      final score = updated.recentScores[i];
      if (score < 0 || score > 100) {
        print('⚠️ Score [$i] fuera de rango: $score');
        isValid = false;
      }
    }

    if (updated.currentStreak > updated.bestStreak) {
      print('⚠️ Racha actual > mejor racha');
      isValid = false;
    }

    if (updated.quizzesTaken != previous.quizzesTaken + 1) {
      print('⚠️ Contador de quizzes incorrecto');
      isValid = false;
    }

    // ⭐ NUEVA VALIDACIÓN: incorrectAnswers no puede ser negativo
    if (updated.incorrectAnswers < 0) {
      print('⚠️ Respuestas incorrectas negativas: ${updated.incorrectAnswers}');
      isValid = false;
    }

    return isValid;
  }

  // ═══════════════════════════════════════════════════════════════
  // ✅ VALIDACIÓN DE ESTADÍSTICAS
  // ═══════════════════════════════════════════════════════════════

  /// Valida que las estadísticas sean consistentes
  static bool validateStats(UnifiedSubjectStats stats) {
    print('🔍 Validando estadísticas de ${stats.subjectName}...');
    
    bool isValid = true;
    
    // Total de preguntas debe ser suma de correctas e incorrectas
    if (stats.totalQuestions != stats.correctAnswers + stats.incorrectAnswers) {
      print('❌ Error: totalQuestions (${stats.totalQuestions}) != '
            'correctAnswers (${stats.correctAnswers}) + '
            'incorrectAnswers (${stats.incorrectAnswers})');
      isValid = false;
    }

    // Precisión debe estar entre 0 y 100
    if (stats.accuracy < 0 || stats.accuracy > 100) {
      print('❌ Error: accuracy (${stats.accuracy}) fuera de rango [0, 100]');
      isValid = false;
    }

    // Progreso debe estar entre 0 y 100
    if (stats.progress < 0 || stats.progress > 100) {
      print('❌ Error: progress (${stats.progress}) fuera de rango [0, 100]');
      isValid = false;
    }

    // Racha actual no puede ser mayor que mejor racha
    if (stats.currentStreak > stats.bestStreak) {
      print('❌ Error: currentStreak (${stats.currentStreak}) > '
            'bestStreak (${stats.bestStreak})');
      isValid = false;
    }

    // ⭐ VALIDACIONES ADICIONALES
    
    // Average score debe estar entre 0 y 100
    if (stats.averageScore < 0 || stats.averageScore > 100) {
      print('❌ Error: averageScore (${stats.averageScore}) fuera de rango [0, 100]');
      isValid = false;
    }

    // Correctas no pueden exceder el total
    if (stats.correctAnswers > stats.totalQuestions) {
      print('❌ Error: correctAnswers (${stats.correctAnswers}) > totalQuestions (${stats.totalQuestions})');
      isValid = false;
    }

    // Incorrectas no pueden exceder el total
    if (stats.incorrectAnswers > stats.totalQuestions) {
      print('❌ Error: incorrectAnswers (${stats.incorrectAnswers}) > totalQuestions (${stats.totalQuestions})');
      isValid = false;
    }

    // ⭐ Incorrectas no pueden ser negativas
    if (stats.incorrectAnswers < 0) {
      print('❌ Error: incorrectAnswers (${stats.incorrectAnswers}) es negativo');
      isValid = false;
    }

    // Recent scores no debe exceder 10
    if (stats.recentScores.length > 10) {
      print('⚠️ Advertencia: recentScores tiene ${stats.recentScores.length} elementos (máximo: 10)');
      isValid = false;
    }

    // Verificar que todos los scores recientes estén en rango
    for (int i = 0; i < stats.recentScores.length; i++) {
      if (stats.recentScores[i] < 0 || stats.recentScores[i] > 100) {
        print('❌ Error: recentScores[$i] = ${stats.recentScores[i]} fuera de rango');
        isValid = false;
      }
    }

    // Quizzes tomados no puede ser negativo
    if (stats.quizzesTaken < 0) {
      print('❌ Error: quizzesTaken (${stats.quizzesTaken}) es negativo');
      isValid = false;
    }

    // Target questions debe ser positivo
    if (stats.targetQuestions <= 0) {
      print('⚠️ Advertencia: targetQuestions (${stats.targetQuestions}) debe ser > 0');
    }

    // Average time no puede ser negativo
    if (stats.averageTimePerQuestion < 0) {
      print('❌ Error: averageTimePerQuestion (${stats.averageTimePerQuestion}) es negativo');
      isValid = false;
    }

    if (isValid) {
      print('✅ Validación exitosa');
    } else {
      print('❌ Validación falló');
    }

    return isValid;
  }

  // ═══════════════════════════════════════════════════════════════
  // 🔄 UTILIDADES DE RESETEO Y LIMPIEZA
  // ═══════════════════════════════════════════════════════════════

  /// Resetea las estadísticas de una materia
  static UnifiedSubjectStats resetStats(String subject) {
    print('🔄 Reseteando estadísticas de $subject');
    
    return UnifiedSubjectStats(
      subjectName: subject,
      correctAnswers: 0,
      incorrectAnswers: 0,
      totalQuestions: 0,
      accuracy: 0.0,
      currentStreak: 0,
      bestStreak: 0,
      progress: 0.0,
      lastStudyDate: null,
      averageTimePerQuestion: 0.0,
      quizzesTaken: 0,
      targetQuestions: 50,
      recentScores: [],
      averageScore: 0.0,
      lastUpdated: DateTime.now(),
      quizType: null,
    );
  }

  /// ⭐ Resetea todas las estadísticas de un usuario
  static Map<String, UnifiedSubjectStats> resetAllStats(List<String> subjects) {
    print('🔄 Reseteando todas las estadísticas');
    
    final Map<String, UnifiedSubjectStats> stats = {};
    
    for (final subject in subjects) {
      stats[subject] = resetStats(subject);
    }
    
    return stats;
  }

  /// ⭐ Limpia scores antiguos (más de 30 días)
  static UnifiedSubjectStats cleanOldScores(
    UnifiedSubjectStats stats, {
    int maxDays = 30,
  }) {
    if (stats.recentScores.length <= 10) {
      return stats;
    }

    print('🧹 Limpiando scores antiguos de ${stats.subjectName}');
    
    final cleanedScores = stats.recentScores.sublist(
      stats.recentScores.length - 10,
    );

    return stats.copyWith(
      recentScores: cleanedScores,
      averageScore: calculateAverageScore(cleanedScores),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // 🌍 ESTADÍSTICAS GLOBALES
  // ═══════════════════════════════════════════════════════════════

  /// Combina estadísticas de múltiples materias para estadísticas globales
  static Map<String, dynamic> calculateGlobalStats(
    Map<String, UnifiedSubjectStats> allStats,
  ) {
    print('');
    print('🌍 Calculando estadísticas globales');
    print('   Materias: ${allStats.length}');
    
    if (allStats.isEmpty) {
      return {
        'totalCorrect': 0,
        'totalIncorrect': 0,
        'totalQuestions': 0,
        'globalAccuracy': 0.0,
        'totalQuizzes': 0,
        'averageProgress': 0.0,
        'bestStreak': 0,
        'averageScore': 0.0,
        'studyTime': 0.0,
        'completionRate': 0.0,
      };
    }

    int totalCorrect = 0;
    int totalIncorrect = 0;
    int totalQuizzes = 0;
    double totalProgress = 0.0;
    int bestStreak = 0;
    double totalStudyTime = 0.0;
    List<double> allScores = [];

    for (var stats in allStats.values) {
      totalCorrect += stats.correctAnswers;
      totalIncorrect += stats.incorrectAnswers;
      totalQuizzes += stats.quizzesTaken;
      totalProgress += stats.progress;
      totalStudyTime += stats.averageTimePerQuestion * stats.totalQuestions;
      
      if (stats.bestStreak > bestStreak) {
        bestStreak = stats.bestStreak;
      }
      
      allScores.addAll(stats.recentScores);
    }

    final totalQuestions = totalCorrect + totalIncorrect;
    final globalAccuracy = calculateAccuracy(totalCorrect, totalQuestions);
    final averageProgress = (allStats.isNotEmpty 
        ? totalProgress / allStats.length 
        : 0.0).clamp(0.0, 100.0);
    final averageScore = (allScores.isNotEmpty 
        ? calculateAverageScore(allScores) 
        : 0.0).clamp(0.0, 100.0);
    
    // Calcular tasa de completación
    int totalTargetQuestions = 0;
    for (var stats in allStats.values) {
      totalTargetQuestions += stats.targetQuestions;
    }
    final completionRate = (totalTargetQuestions > 0
        ? (totalQuestions / totalTargetQuestions * 100)
        : 0.0).clamp(0.0, 100.0);

    print('   Total preguntas: $totalQuestions');
    print('   Precisión global: ${globalAccuracy.toStringAsFixed(1)}%');
    print('   Quizzes totales: $totalQuizzes');

    return {
      'totalCorrect': totalCorrect,
      'totalIncorrect': totalIncorrect,
      'totalQuestions': totalQuestions,
      'globalAccuracy': globalAccuracy,
      'totalQuizzes': totalQuizzes,
      'averageProgress': averageProgress,
      'bestStreak': bestStreak,
      'averageScore': averageScore,
      'studyTime': totalStudyTime,
      'completionRate': completionRate,
    };
  }

  // ═══════════════════════════════════════════════════════════════
  // 🎖️ NIVEL DE MAESTRÍA
  // ═══════════════════════════════════════════════════════════════

  static String getMasteryLevel(double accuracy) {
    if (accuracy >= 90) return 'Experto';
    if (accuracy >= 80) return 'Avanzado';
    if (accuracy >= 70) return 'Intermedio';
    if (accuracy >= 60) return 'Básico';
    return 'Principiante';
  }

  static String getMasteryEmoji(double accuracy) {
    if (accuracy >= 90) return '🌟';
    if (accuracy >= 80) return '🎯';
    if (accuracy >= 70) return '👍';
    if (accuracy >= 60) return '📚';
    return '💪';
  }

  static String getMasteryColor(double accuracy) {
    if (accuracy >= 90) return '#FFD700';
    if (accuracy >= 80) return '#4CAF50';
    if (accuracy >= 70) return '#2196F3';
    if (accuracy >= 60) return '#FF9800';
    return '#F44336';
  }

  static String getMasteryDescription(double accuracy) {
    if (accuracy >= 90) {
      return 'Dominio excepcional del tema. ¡Excelente trabajo!';
    } else if (accuracy >= 80) {
      return 'Gran comprensión del tema. Sigue así.';
    } else if (accuracy >= 70) {
      return 'Buen nivel de conocimiento. Puedes mejorar aún más.';
    } else if (accuracy >= 60) {
      return 'Conocimiento básico adquirido. Practica más.';
    } else {
      return 'Necesitas más práctica. ¡No te rindas!';
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // 🎯 CÁLCULOS DE OBJETIVOS Y METAS
  // ═══════════════════════════════════════════════════════════════

  static int questionsToReachTarget(
    UnifiedSubjectStats stats,
    double targetAccuracy,
  ) {
    if (stats.accuracy >= targetAccuracy) return 0;
    
    int currentCorrect = stats.correctAnswers;
    int currentTotal = stats.totalQuestions;
    
    if (currentTotal == 0) {
      return (50 * (targetAccuracy / 100)).ceil();
    }
    
    double numerator = targetAccuracy * currentTotal - 100 * currentCorrect;
    double denominator = 100 - targetAccuracy;
    
    if (denominator <= 0) return -1;
    
    int questionsNeeded = (numerator / denominator).ceil();
    return questionsNeeded > 0 ? questionsNeeded : 0;
  }

  static double calculateCompletionPercentage(UnifiedSubjectStats stats) {
    if (stats.targetQuestions <= 0) return 0.0;
    
    return ((stats.totalQuestions / stats.targetQuestions) * 100)
        .clamp(0.0, 100.0);
  }

  static Duration estimateTimeToComplete(UnifiedSubjectStats stats) {
    if (stats.averageTimePerQuestion <= 0 || stats.targetQuestions <= 0) {
      return Duration.zero;
    }

    final remainingQuestions = stats.targetQuestions - stats.totalQuestions;
    if (remainingQuestions <= 0) return Duration.zero;

    final secondsNeeded = remainingQuestions * stats.averageTimePerQuestion;
    return Duration(seconds: secondsNeeded.toInt());
  }

  static String getStudyRecommendation(UnifiedSubjectStats stats) {
    final accuracy = stats.accuracy;
    final progress = stats.progress;
    
    if (accuracy >= 90 && progress >= 80) {
      return '🌟 ¡Excelente! Mantén tu nivel con revisiones periódicas.';
    } else if (accuracy >= 80 && progress >= 60) {
      return '🎯 Muy bien. Enfócate en mantener la consistencia.';
    } else if (accuracy >= 70) {
      return '📚 Buen camino. Aumenta la frecuencia de práctica.';
    } else if (accuracy >= 60) {
      return '💪 Necesitas más práctica. Dedica 30 min diarios.';
    } else if (stats.totalQuestions < 10) {
      return '🚀 ¡Comienza tu práctica! Recomendamos empezar con 10 preguntas.';
    } else {
      return '📖 Revisa la teoría antes de continuar practicando.';
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // 📊 ANÁLISIS COMPARATIVO
  // ═══════════════════════════════════════════════════════════════

  static Map<String, dynamic> compareStats(
    UnifiedSubjectStats current,
    UnifiedSubjectStats previous,
  ) {
    final accuracyDiff = current.accuracy - previous.accuracy;
    final progressDiff = current.progress - previous.progress;
    final streakDiff = current.currentStreak - previous.currentStreak;
    final questionsDiff = current.totalQuestions - previous.totalQuestions;

    return {
      'accuracyChange': accuracyDiff,
      'progressChange': progressDiff,
      'streakChange': streakDiff,
      'questionsAdded': questionsDiff,
      'isImproving': accuracyDiff >= 0 && progressDiff >= 0,
      'improvementRate': accuracyDiff / (questionsDiff > 0 ? questionsDiff : 1),
    };
  }

  static Map<String, String> getBestAndWorstSubjects(
    Map<String, UnifiedSubjectStats> allStats,
  ) {
    if (allStats.isEmpty) {
      return {'best': 'N/A', 'worst': 'N/A'};
    }

    String bestSubject = '';
    String worstSubject = '';
    double bestAccuracy = -1;
    double worstAccuracy = 101;

    for (var entry in allStats.entries) {
      final stats = entry.value;
      
      if (stats.totalQuestions < 5) continue;

      if (stats.accuracy > bestAccuracy) {
        bestAccuracy = stats.accuracy;
        bestSubject = entry.key;
      }

      if (stats.accuracy < worstAccuracy) {
        worstAccuracy = stats.accuracy;
        worstSubject = entry.key;
      }
    }

    return {
      'best': bestSubject.isNotEmpty ? bestSubject : 'N/A',
      'worst': worstSubject.isNotEmpty ? worstSubject : 'N/A',
      'bestAccuracy': bestAccuracy.toStringAsFixed(1),
      'worstAccuracy': worstAccuracy.toStringAsFixed(1),
    };
  }

  // ═══════════════════════════════════════════════════════════════
  // 📈 ANÁLISIS DE TENDENCIAS
  // ═══════════════════════════════════════════════════════════════

  static String analyzeTrend(UnifiedSubjectStats stats) {
    if (stats.recentScores.length < 3) {
      return 'insufficient_data';
    }

    final recentScores = stats.recentScores;
    final last3 = recentScores.sublist(recentScores.length - 3);
    
    if (last3[2] > last3[1] && last3[1] > last3[0]) {
      return 'improving';
    } else if (last3[2] < last3[1] && last3[1] < last3[0]) {
      return 'declining';
    } else if ((last3[2] - last3[0]).abs() < 5) {
      return 'stable';
    } else {
      return 'fluctuating';
    }
  }

  static String getTrendEmoji(String trend) {
    switch (trend) {
      case 'improving':
        return '📈';
      case 'declining':
        return '📉';
      case 'stable':
        return '➡️';
      case 'fluctuating':
        return '📊';
      default:
        return '❓';
    }
  }

  static String getTrendMessage(String trend) {
    switch (trend) {
      case 'improving':
        return '¡Excelente! Tus resultados están mejorando.';
      case 'declining':
        return 'Tus resultados han bajado. Revisa tu método de estudio.';
      case 'stable':
        return 'Mantienes un nivel consistente.';
      case 'fluctuating':
        return 'Tus resultados varían. Intenta ser más consistente.';
      default:
        return 'Necesitas más datos para analizar tu tendencia.';
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // 🏆 LOGROS Y BADGES
  // ═══════════════════════════════════════════════════════════════

  static List<String> checkAchievements(UnifiedSubjectStats stats) {
    final achievements = <String>[];

    if (stats.currentStreak >= 10) achievements.add('🔥 Racha de 10');
    if (stats.currentStreak >= 20) achievements.add('🔥🔥 Racha de 20');
    if (stats.bestStreak >= 30) achievements.add('🔥🔥🔥 Mejor racha: 30');

    if (stats.accuracy >= 90) achievements.add('🌟 Maestro (90%+)');
    if (stats.accuracy >= 95) achievements.add('💎 Perfeccionista (95%+)');

    if (stats.totalQuestions >= 50) achievements.add('📚 50 preguntas');
    if (stats.totalQuestions >= 100) achievements.add('📚📚 100 preguntas');
    if (stats.totalQuestions >= 500) achievements.add('📚📚📚 500 preguntas');

    if (stats.quizzesTaken >= 10) achievements.add('🎯 10 quizzes');
    if (stats.quizzesTaken >= 50) achievements.add('🎯🎯 50 quizzes');

    if (stats.progress >= 100) achievements.add('✅ Meta completada');

    return achievements;
  }
}