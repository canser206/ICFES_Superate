// lib/utils/xp_system.dart

class XPSystem {
  // ═══════════════════════════════════════════════════════════════
  // 📊 CÁLCULO DE XP
  // ═══════════════════════════════════════════════════════════════
  
  /// Calcular XP ganado por quiz con sistema mejorado
  static int calculateXP({
    required int correctAnswers,
    required int totalQuestions,
    required double accuracy,
    required int timeSpent,
    required int streak,
    bool isPerfectScore = false,
    bool isFirstAttempt = false,
  }) {
    int baseXP = correctAnswers * 10; // 10 XP por respuesta correcta
    
    // 🎯 Bonus por precisión (mejorado)
    int accuracyBonus = 0;
    if (accuracy == 100) {
      accuracyBonus = 150; // ¡Perfección absoluta!
    } else if (accuracy >= 95) {
      accuracyBonus = 100; // Casi perfecto
    } else if (accuracy >= 90) {
      accuracyBonus = 75;
    } else if (accuracy >= 80) {
      accuracyBonus = 50;
    } else if (accuracy >= 70) {
      accuracyBonus = 25;
    }
    
    // ⚡ Bonus por velocidad (menos tiempo = más bonus)
    int speedBonus = 0;
    if (totalQuestions > 0) {
      double avgTimePerQuestion = timeSpent / totalQuestions;
      if (avgTimePerQuestion < 15) {
        speedBonus = 50; // ¡Relámpago!
      } else if (avgTimePerQuestion < 20) {
        speedBonus = 30; // Muy rápido
      } else if (avgTimePerQuestion < 30) {
        speedBonus = 15; // Rápido
      }
    }
    
    // 🔥 Bonus por racha (mejorado)
    int streakBonus = 0;
    if (streak >= 30) {
      streakBonus = 200; // ¡Un mes completo!
    } else if (streak >= 14) {
      streakBonus = 100; // Dos semanas
    } else if (streak >= 7) {
      streakBonus = 50; // Una semana
    } else if (streak >= 3) {
      streakBonus = 25; // Inicio de racha
    } else {
      streakBonus = streak * 5; // 5 XP por día
    }
    
    // 🎖️ Bonus especiales
    int perfectBonus = accuracy == 100 ? 200 : 0;
    int firstAttemptBonus = isFirstAttempt ? 50 : 0;
    
    // 📊 Bonus por cantidad de preguntas
    int quantityBonus = 0;
    if (totalQuestions >= 20) {
      quantityBonus = 30;
    } else if (totalQuestions >= 10) {
      quantityBonus = 15;
    }
    
    int totalXP = baseXP + 
                  accuracyBonus + 
                  speedBonus + 
                  streakBonus + 
                  perfectBonus + 
                  firstAttemptBonus +
                  quantityBonus;
    
    // Mínimo 10 XP por completar un quiz
    return totalXP < 10 ? 10 : totalXP;
  }
  
  // ═══════════════════════════════════════════════════════════════
  // 🎯 SISTEMA DE NIVELES
  // ═══════════════════════════════════════════════════════════════
  
  /// XP necesario para cada nivel (curva equilibrada)
  static int xpForLevel(int level) {
    // Fórmula cuadrática para crecimiento balanceado
    return (100 * level * level / 2).toInt();
  }
  
  /// Calcular nivel basado en XP total
  static int calculateLevel(int totalXP) {
    int level = 1;
    while (xpForLevel(level + 1) <= totalXP) {
      level++;
    }
    return level;
  }
  
  /// XP necesario para el siguiente nivel
  static int xpToNextLevel(int totalXP) {
    int currentLevel = calculateLevel(totalXP);
    int nextLevelXP = xpForLevel(currentLevel + 1);
    return nextLevelXP - totalXP;
  }
  
  /// Progreso hacia el siguiente nivel (0.0 - 1.0)
  static double levelProgress(int totalXP) {
    int currentLevel = calculateLevel(totalXP);
    int currentLevelXP = xpForLevel(currentLevel);
    int nextLevelXP = xpForLevel(currentLevel + 1);
    int xpInCurrentLevel = totalXP - currentLevelXP;
    int xpNeededForLevel = nextLevelXP - currentLevelXP;
    return xpNeededForLevel > 0 ? (xpInCurrentLevel / xpNeededForLevel).clamp(0.0, 1.0) : 1.0;
  }
  
  /// Título del nivel con más rangos
  static String getLevelTitle(int level) {
    if (level >= 100) return 'Gran Maestro ICFES 👑';
    if (level >= 75) return 'Leyenda Viviente 🌟';
    if (level >= 50) return 'Maestro ICFES 🏆';
    if (level >= 40) return 'Experto Supremo 💎';
    if (level >= 30) return 'Avanzado 🎯';
    if (level >= 25) return 'Competente Superior 📊';
    if (level >= 20) return 'Competente 📚';
    if (level >= 15) return 'Estudiante Dedicado 💪';
    if (level >= 10) return 'Estudiante Aplicado 📖';
    if (level >= 5) return 'Aprendiz Activo 🌱';
    return 'Principiante 🚀';
  }
  
  /// Color del nivel (más variedad)
  static String getLevelColor(int level) {
    if (level >= 100) return '#FF0080'; // Hot Pink (Gran Maestro)
    if (level >= 75) return '#FFD700'; // Gold (Leyenda)
    if (level >= 50) return '#E5E4E2'; // Platinum
    if (level >= 40) return '#B9F2FF'; // Diamond Blue
    if (level >= 30) return '#C0C0C0'; // Silver
    if (level >= 20) return '#CD7F32'; // Bronze
    if (level >= 10) return '#4CAF50'; // Green
    return '#2196F3'; // Blue
  }
  
  /// Descripción del nivel
  static String getLevelDescription(int level) {
    if (level >= 100) return '¡Has alcanzado la cúspide del conocimiento!';
    if (level >= 75) return 'Tu dominio es legendario';
    if (level >= 50) return 'Eres un verdadero maestro';
    if (level >= 40) return 'Tu experiencia es invaluable';
    if (level >= 30) return 'Tienes un nivel avanzado impresionante';
    if (level >= 20) return 'Tu competencia es notable';
    if (level >= 10) return 'Tu dedicación está dando frutos';
    if (level >= 5) return 'Estás progresando muy bien';
    return '¡Bienvenido! Tu viaje apenas comienza';
  }
  
  // ═══════════════════════════════════════════════════════════════
  // 🏆 SISTEMA DE LOGROS EXPANDIDO
  // ═══════════════════════════════════════════════════════════════
  
  static List<Achievement> checkAchievements({
    required int totalQuestions,
    required int correctAnswers,
    required double accuracy,
    required int streak,
    required int quizzesTaken,
    required int level,
    int perfectQuizzes = 0,
    double bestAccuracy = 0.0,
    int longestStreak = 0,
  }) {
    List<Achievement> unlocked = [];
    
    // 📊 LOGROS POR CANTIDAD DE PREGUNTAS
    if (totalQuestions >= 10) unlocked.add(Achievement.firstSteps);
    if (totalQuestions >= 25) unlocked.add(Achievement.quarterCentury);
    if (totalQuestions >= 50) unlocked.add(Achievement.dedicated);
    if (totalQuestions >= 100) unlocked.add(Achievement.century);
    if (totalQuestions >= 250) unlocked.add(Achievement.persistent);
    if (totalQuestions >= 500) unlocked.add(Achievement.master);
    if (totalQuestions >= 750) unlocked.add(Achievement.unstoppable);
    if (totalQuestions >= 1000) unlocked.add(Achievement.legend);
    if (totalQuestions >= 2500) unlocked.add(Achievement.epic);
    if (totalQuestions >= 5000) unlocked.add(Achievement.mythical);
    
    // 🎯 LOGROS POR PRECISIÓN
    if (accuracy >= 70 && totalQuestions >= 10) {
      unlocked.add(Achievement.goodStart);
    }
    if (accuracy >= 80 && totalQuestions >= 20) {
      unlocked.add(Achievement.sharpshooter);
    }
    if (accuracy >= 85 && totalQuestions >= 30) {
      unlocked.add(Achievement.accurate);
    }
    if (accuracy >= 90 && totalQuestions >= 50) {
      unlocked.add(Achievement.perfectionist);
    }
    if (accuracy >= 95 && totalQuestions >= 100) {
      unlocked.add(Achievement.flawless);
    }
    if (accuracy >= 98 && totalQuestions >= 200) {
      unlocked.add(Achievement.godMode);
    }
    
    // 🔥 LOGROS POR RACHA
    if (streak >= 3) unlocked.add(Achievement.onFire);
    if (streak >= 5) unlocked.add(Achievement.hotStreak);
    if (streak >= 7) unlocked.add(Achievement.weekWarrior);
    if (streak >= 14) unlocked.add(Achievement.twoWeeks);
    if (streak >= 21) unlocked.add(Achievement.threeWeeks);
    if (streak >= 30) unlocked.add(Achievement.monthlyChampion);
    if (streak >= 60) unlocked.add(Achievement.twoMonths);
    if (streak >= 100) unlocked.add(Achievement.centuryStreak);
    if (longestStreak >= 50) unlocked.add(Achievement.dedication);
    
    // 🎮 LOGROS POR QUIZZES COMPLETADOS
    if (quizzesTaken >= 5) unlocked.add(Achievement.fiveQuizzes);
    if (quizzesTaken >= 10) unlocked.add(Achievement.tenQuizzes);
    if (quizzesTaken >= 25) unlocked.add(Achievement.twentyFiveQuizzes);
    if (quizzesTaken >= 50) unlocked.add(Achievement.fiftyQuizzes);
    if (quizzesTaken >= 100) unlocked.add(Achievement.hundredQuizzes);
    if (quizzesTaken >= 250) unlocked.add(Achievement.quizMaster);
    
    // 🌟 LOGROS POR NIVEL
    if (level >= 5) unlocked.add(Achievement.levelFive);
    if (level >= 10) unlocked.add(Achievement.levelTen);
    if (level >= 15) unlocked.add(Achievement.levelFifteen);
    if (level >= 20) unlocked.add(Achievement.levelTwenty);
    if (level >= 25) unlocked.add(Achievement.levelTwentyFive);
    if (level >= 30) unlocked.add(Achievement.levelThirty);
    if (level >= 40) unlocked.add(Achievement.levelForty);
    if (level >= 50) unlocked.add(Achievement.levelFifty);
    if (level >= 75) unlocked.add(Achievement.levelSeventyFive);
    if (level >= 100) unlocked.add(Achievement.levelHundred);
    
    // 💎 LOGROS ESPECIALES
    if (perfectQuizzes >= 1) unlocked.add(Achievement.firstPerfect);
    if (perfectQuizzes >= 5) unlocked.add(Achievement.perfectionist5);
    if (perfectQuizzes >= 10) unlocked.add(Achievement.perfectionist10);
    if (correctAnswers >= 100) unlocked.add(Achievement.hundredCorrect);
    if (correctAnswers >= 500) unlocked.add(Achievement.fiveHundredCorrect);
    if (correctAnswers >= 1000) unlocked.add(Achievement.thousandCorrect);
    
    // 🎖️ LOGROS SECRETOS
    if (totalQuestions >= 100 && accuracy >= 85 && streak >= 7) {
      unlocked.add(Achievement.tripleThreat);
    }
    if (level >= 50 && accuracy >= 90) {
      unlocked.add(Achievement.eliteMaster);
    }
    
    return unlocked;
  }
  
  /// Obtener logros recientemente desbloqueados
  static List<Achievement> getNewlyUnlocked(
    List<Achievement> current,
    List<Achievement> previous,
  ) {
    return current.where((achievement) {
      return !previous.any((prev) => prev.id == achievement.id);
    }).toList();
  }
}

// ═══════════════════════════════════════════════════════════════
// 🏆 MODELO DE LOGRO EXPANDIDO
// ═══════════════════════════════════════════════════════════════

class Achievement {
  final String id;
  final String title;
  final String description;
  final String icon;
  final int xpReward;
  final String category;
  final AchievementRarity rarity; // ⭐ NUEVO
  
  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.xpReward,
    required this.category,
    this.rarity = AchievementRarity.common,
  });
  
  // ════════════════════════════════════════════════════════════
  // 📊 LOGROS DE CANTIDAD (11 logros)
  // ════════════════════════════════════════════════════════════
  
  static const firstSteps = Achievement(
    id: 'first_steps',
    title: 'Primeros Pasos',
    description: 'Responde 10 preguntas',
    icon: '👶',
    xpReward: 50,
    category: 'Cantidad',
    rarity: AchievementRarity.common,
  );
  
  static const quarterCentury = Achievement(
    id: 'quarter_century',
    title: 'Cuarto de Siglo',
    description: 'Responde 25 preguntas',
    icon: '🎯',
    xpReward: 75,
    category: 'Cantidad',
    rarity: AchievementRarity.common,
  );
  
  static const dedicated = Achievement(
    id: 'dedicated',
    title: 'Dedicado',
    description: 'Responde 50 preguntas',
    icon: '📚',
    xpReward: 100,
    category: 'Cantidad',
    rarity: AchievementRarity.uncommon,
  );
  
  static const century = Achievement(
    id: 'century',
    title: 'Centurión',
    description: 'Responde 100 preguntas',
    icon: '💯',
    xpReward: 200,
    category: 'Cantidad',
    rarity: AchievementRarity.uncommon,
  );
  
  static const persistent = Achievement(
    id: 'persistent',
    title: 'Persistente',
    description: 'Responde 250 preguntas',
    icon: '💪',
    xpReward: 350,
    category: 'Cantidad',
    rarity: AchievementRarity.rare,
  );
  
  static const master = Achievement(
    id: 'master',
    title: 'Maestro',
    description: 'Responde 500 preguntas',
    icon: '🎓',
    xpReward: 500,
    category: 'Cantidad',
    rarity: AchievementRarity.rare,
  );
  
  static const unstoppable = Achievement(
    id: 'unstoppable',
    title: 'Imparable',
    description: 'Responde 750 preguntas',
    icon: '🚀',
    xpReward: 750,
    category: 'Cantidad',
    rarity: AchievementRarity.epic,
  );
  
  static const legend = Achievement(
    id: 'legend',
    title: 'Leyenda',
    description: 'Responde 1000 preguntas',
    icon: '👑',
    xpReward: 1000,
    category: 'Cantidad',
    rarity: AchievementRarity.epic,
  );
  
  static const epic = Achievement(
    id: 'epic',
    title: 'Épico',
    description: 'Responde 2500 preguntas',
    icon: '⚡',
    xpReward: 2000,
    category: 'Cantidad',
    rarity: AchievementRarity.legendary,
  );
  
  static const mythical = Achievement(
    id: 'mythical',
    title: 'Mítico',
    description: 'Responde 5000 preguntas',
    icon: '🌟',
    xpReward: 5000,
    category: 'Cantidad',
    rarity: AchievementRarity.legendary,
  );
  
  // ════════════════════════════════════════════════════════════
  // 🎯 LOGROS DE PRECISIÓN (6 logros)
  // ════════════════════════════════════════════════════════════
  
  static const goodStart = Achievement(
    id: 'good_start',
    title: 'Buen Comienzo',
    description: '70%+ de precisión en 10 preguntas',
    icon: '🎪',
    xpReward: 75,
    category: 'Precisión',
    rarity: AchievementRarity.common,
  );
  
  static const sharpshooter = Achievement(
    id: 'sharpshooter',
    title: 'Tirador Experto',
    description: '80%+ de precisión en 20 preguntas',
    icon: '🎯',
    xpReward: 150,
    category: 'Precisión',
    rarity: AchievementRarity.uncommon,
  );
  
  static const accurate = Achievement(
    id: 'accurate',
    title: 'Preciso',
    description: '85%+ de precisión en 30 preguntas',
    icon: '🎲',
    xpReward: 200,
    category: 'Precisión',
    rarity: AchievementRarity.rare,
  );
  
  static const perfectionist = Achievement(
    id: 'perfectionist',
    title: 'Perfeccionista',
    description: '90%+ de precisión en 50 preguntas',
    icon: '⭐',
    xpReward: 300,
    category: 'Precisión',
    rarity: AchievementRarity.rare,
  );
  
  static const flawless = Achievement(
    id: 'flawless',
    title: 'Impecable',
    description: '95%+ de precisión en 100 preguntas',
    icon: '💎',
    xpReward: 500,
    category: 'Precisión',
    rarity: AchievementRarity.epic,
  );
  
  static const godMode = Achievement(
    id: 'god_mode',
    title: 'Modo Dios',
    description: '98%+ de precisión en 200 preguntas',
    icon: '👼',
    xpReward: 1000,
    category: 'Precisión',
    rarity: AchievementRarity.legendary,
  );
  
  // ════════════════════════════════════════════════════════════
  // 🔥 LOGROS DE RACHA (9 logros)
  // ════════════════════════════════════════════════════════════
  
  static const onFire = Achievement(
    id: 'on_fire',
    title: '¡En Llamas!',
    description: 'Racha de 3 días',
    icon: '🔥',
    xpReward: 75,
    category: 'Racha',
    rarity: AchievementRarity.common,
  );
  
  static const hotStreak = Achievement(
    id: 'hot_streak',
    title: 'Racha Caliente',
    description: 'Racha de 5 días',
    icon: '🌡️',
    xpReward: 100,
    category: 'Racha',
    rarity: AchievementRarity.uncommon,
  );
  
  static const weekWarrior = Achievement(
    id: 'week_warrior',
    title: 'Guerrero Semanal',
    description: 'Racha de 7 días',
    icon: '⚔️',
    xpReward: 200,
    category: 'Racha',
    rarity: AchievementRarity.uncommon,
  );
  
  static const twoWeeks = Achievement(
    id: 'two_weeks',
    title: 'Dos Semanas',
    description: 'Racha de 14 días',
    icon: '🗡️',
    xpReward: 350,
    category: 'Racha',
    rarity: AchievementRarity.rare,
  );
  
  static const threeWeeks = Achievement(
    id: 'three_weeks',
    title: 'Tres Semanas',
    description: 'Racha de 21 días',
    icon: '🛡️',
    xpReward: 500,
    category: 'Racha',
    rarity: AchievementRarity.rare,
  );
  
  static const monthlyChampion = Achievement(
    id: 'monthly_champion',
    title: 'Campeón Mensual',
    description: 'Racha de 30 días',
    icon: '🏆',
    xpReward: 1000,
    category: 'Racha',
    rarity: AchievementRarity.epic,
  );
  
  static const twoMonths = Achievement(
    id: 'two_months',
    title: 'Dos Meses',
    description: 'Racha de 60 días',
    icon: '🥇',
    xpReward: 2000,
    category: 'Racha',
    rarity: AchievementRarity.epic,
  );
  
  static const centuryStreak = Achievement(
    id: 'century_streak',
    title: 'Racha Centenaria',
    description: 'Racha de 100 días',
    icon: '💯',
    xpReward: 5000,
    category: 'Racha',
    rarity: AchievementRarity.legendary,
  );
  
  static const dedication = Achievement(
    id: 'dedication',
    title: 'Dedicación Total',
    description: 'Mejor racha de 50+ días',
    icon: '🌟',
    xpReward: 1500,
    category: 'Racha',
    rarity: AchievementRarity.legendary,
  );
  
  // ════════════════════════════════════════════════════════════
  // 🎮 LOGROS POR QUIZZES (6 logros)
  // ════════════════════════════════════════════════════════════
  
  static const fiveQuizzes = Achievement(
    id: 'five_quizzes',
    title: '5 Quizzes',
    description: 'Completa 5 quizzes',
    icon: '5️⃣',
    xpReward: 50,
    category: 'Quizzes',
    rarity: AchievementRarity.common,
  );
  
  static const tenQuizzes = Achievement(
    id: 'ten_quizzes',
    title: '10 Quizzes',
    description: 'Completa 10 quizzes',
    icon: '🔟',
    xpReward: 100,
    category: 'Quizzes',
    rarity: AchievementRarity.common,
  );
  
  static const twentyFiveQuizzes = Achievement(
    id: 'twenty_five_quizzes',
    title: '25 Quizzes',
    description: 'Completa 25 quizzes',
    icon: '🎯',
    xpReward: 200,
    category: 'Quizzes',
    rarity: AchievementRarity.uncommon,
  );
  
  static const fiftyQuizzes = Achievement(
    id: 'fifty_quizzes',
    title: '50 Quizzes',
    description: 'Completa 50 quizzes',
    icon: '🎪',
    xpReward: 400,
    category: 'Quizzes',
    rarity: AchievementRarity.rare,
  );
  
  static const hundredQuizzes = Achievement(
    id: 'hundred_quizzes',
    title: '100 Quizzes',
    description: 'Completa 100 quizzes',
    icon: '💯',
    xpReward: 800,
    category: 'Quizzes',
    rarity: AchievementRarity.epic,
  );
  
  static const quizMaster = Achievement(
    id: 'quiz_master',
    title: 'Maestro de Quizzes',
    description: 'Completa 250 quizzes',
    icon: '👑',
    xpReward: 2000,
    category: 'Quizzes',
    rarity: AchievementRarity.legendary,
  );
  
  // ════════════════════════════════════════════════════════════
  // 🌟 LOGROS POR NIVEL (10 logros)
  // ════════════════════════════════════════════════════════════
  
  static const levelFive = Achievement(
    id: 'level_5',
    title: 'Nivel 5',
    description: 'Alcanza el nivel 5',
    icon: '🌱',
    xpReward: 100,
    category: 'Nivel',
    rarity: AchievementRarity.common,
  );
  
  static const levelTen = Achievement(
    id: 'level_10',
    title: 'Nivel 10',
    description: 'Alcanza el nivel 10',
    icon: '⭐',
    xpReward: 250,
    category: 'Nivel',
    rarity: AchievementRarity.uncommon,
  );
  
  static const levelFifteen = Achievement(
    id: 'level_15',
    title: 'Nivel 15',
    description: 'Alcanza el nivel 15',
    icon: '🌟',
    xpReward: 350,
    category: 'Nivel',
    rarity: AchievementRarity.uncommon,
  );
  
  static const levelTwenty = Achievement(
    id: 'level_20',
    title: 'Nivel 20',
    description: 'Alcanza el nivel 20',
    icon: '✨',
    xpReward: 500,
    category: 'Nivel',
    rarity: AchievementRarity.rare,
  );
  
  static const levelTwentyFive = Achievement(
    id: 'level_25',
    title: 'Nivel 25',
    description: 'Alcanza el nivel 25',
    icon: '💎',
    xpReward: 750,
    category: 'Nivel',
    rarity: AchievementRarity.rare,
  );
  
  static const levelThirty = Achievement(
    id: 'level_30',
    title: 'Nivel 30',
    description: 'Alcanza el nivel 30',
    icon: '🏅',
    xpReward: 1000,
    category: 'Nivel',
    rarity: AchievementRarity.epic,
  );
  
  static const levelForty = Achievement(
    id: 'level_40',
    title: 'Nivel 40',
    description: 'Alcanza el nivel 40',
    icon: '🥇',
    xpReward: 1500,
    category: 'Nivel',
    rarity: AchievementRarity.epic,
  );
  
  static const levelFifty = Achievement(
    id: 'level_50',
    title: 'Nivel 50',
    description: 'Alcanza el nivel 50',
    icon: '👑',
    xpReward: 2000,
    category: 'Nivel',
    rarity: AchievementRarity.legendary,
  );
  
  static const levelSeventyFive = Achievement(
    id: 'level_75',
    title: 'Nivel 75',
    description: 'Alcanza el nivel 75',
    icon: '💫',
    xpReward: 5000,
    category: 'Nivel',
    rarity: AchievementRarity.legendary,
  );
  
  static const levelHundred = Achievement(
    id: 'level_100',
    title: 'Nivel 100',
    description: 'Alcanza el nivel 100',
    icon: '🌌',
    xpReward: 10000,
    category: 'Nivel',
    rarity: AchievementRarity.legendary,
  );
  
  // ════════════════════════════════════════════════════════════
  // 💎 LOGROS ESPECIALES (6 logros)
  // ════════════════════════════════════════════════════════════
  
  static const firstPerfect = Achievement(
    id: 'first_perfect',
    title: 'Primer Perfecto',
    description: 'Obtén 100% en un quiz',
    icon: '🎯',
    xpReward: 200,
    category: 'Especial',
    rarity: AchievementRarity.rare,
  );
  
  static const perfectionist5 = Achievement(
    id: 'perfectionist_5',
    title: '5 Perfectos',
    description: 'Obtén 100% en 5 quizzes',
    icon: '⭐',
    xpReward: 500,
    category: 'Especial',
    rarity: AchievementRarity.epic,
  );
  
  static const perfectionist10 = Achievement(
    id: 'perfectionist_10',
    title: '10 Perfectos',
    description: 'Obtén 100% en 10 quizzes',
    icon: '🌟',
    xpReward: 1000,
    category: 'Especial',
    rarity: AchievementRarity.legendary,
  );
  
  static const hundredCorrect = Achievement(
    id: 'hundred_correct',
    title: '100 Correctas',
    description: 'Responde 100 preguntas correctamente',
    icon: '💯',
    xpReward: 300,
    category: 'Especial',
    rarity: AchievementRarity.uncommon,
  );
  
  static const fiveHundredCorrect = Achievement(
    id: 'five_hundred_correct',
    title: '500 Correctas',
    description: 'Responde 500 preguntas correctamente',
    icon: '🎖️',
    xpReward: 800,
    category: 'Especial',
    rarity: AchievementRarity.epic,
  );
  
  static const thousandCorrect = Achievement(
    id: 'thousand_correct',
    title: '1000 Correctas',
    description: 'Responde 1000 preguntas correctamente',
    icon: '🏆',
    xpReward: 2000,
    category: 'Especial',
    rarity: AchievementRarity.legendary,
  );
  
  // ════════════════════════════════════════════════════════════
  // 🎖️ LOGROS SECRETOS (2 logros)
  // ════════════════════════════════════════════════════════════
  
  static const tripleThreat = Achievement(
    id: 'triple_threat',
    title: 'Triple Amenaza',
    description: '100+ preguntas, 85%+ precisión y racha de 7 días',
    icon: '🔱',
    xpReward: 1500,
    category: 'Secreto',
    rarity: AchievementRarity.legendary,
  );
  
  static const eliteMaster = Achievement(
    id: 'elite_master',
    title: 'Maestro Élite',
    description: 'Nivel 50+ con 90%+ de precisión',
    icon: '👑',
    xpReward: 3000,
    category: 'Secreto',
    rarity: AchievementRarity.legendary,
  );
  
  // ════════════════════════════════════════════════════════════
  // 📋 LISTA DE TODOS LOS LOGROS (60 LOGROS TOTALES)
  // ════════════════════════════════════════════════════════════
  
  static List<Achievement> get allAchievements => [
    // Cantidad (10)
    firstSteps, quarterCentury, dedicated, century, persistent,
    master, unstoppable, legend, epic, mythical,
    
    // Precisión (6)
    goodStart, sharpshooter, accurate, perfectionist, flawless, godMode,
    
    // Racha (9)
    onFire, hotStreak, weekWarrior, twoWeeks, threeWeeks,
    monthlyChampion, twoMonths, centuryStreak, dedication,
    
    // Quizzes (6)
    fiveQuizzes, tenQuizzes, twentyFiveQuizzes, fiftyQuizzes,
    hundredQuizzes, quizMaster,
    
    // Nivel (10)
    levelFive, levelTen, levelFifteen, levelTwenty, levelTwentyFive,
    levelThirty, levelForty, levelFifty, levelSeventyFive, levelHundred,
    
    // Especial (6)
    firstPerfect, perfectionist5, perfectionist10,
    hundredCorrect, fiveHundredCorrect, thousandCorrect,
    
    // Secreto (2)
    tripleThreat, eliteMaster,
  ];
}

// ═══════════════════════════════════════════════════════════════
// 🎨 RAREZA DE LOGROS
// ═══════════════════════════════════════════════════════════════

enum AchievementRarity {
  common,
  uncommon,
  rare,
  epic,
  legendary,
}

extension AchievementRarityExtension on AchievementRarity {
  String get name {
    switch (this) {
      case AchievementRarity.common:
        return 'Común';
      case AchievementRarity.uncommon:
        return 'Poco Común';
      case AchievementRarity.rare:
        return 'Raro';
      case AchievementRarity.epic:
        return 'Épico';
      case AchievementRarity.legendary:
        return 'Legendario';
    }
  }
  
  String get color {
    switch (this) {
      case AchievementRarity.common:
        return '#9E9E9E'; // Gris
      case AchievementRarity.uncommon:
        return '#4CAF50'; // Verde
      case AchievementRarity.rare:
        return '#2196F3'; // Azul
      case AchievementRarity.epic:
        return '#9C27B0'; // Púrpura
      case AchievementRarity.legendary:
        return '#FF9800'; // Dorado
    }
  }
  
  List<String> get gradientColors {
    switch (this) {
      case AchievementRarity.common:
        return ['#BDBDBD', '#9E9E9E'];
      case AchievementRarity.uncommon:
        return ['#66BB6A', '#4CAF50'];
      case AchievementRarity.rare:
        return ['#42A5F5', '#2196F3'];
      case AchievementRarity.epic:
        return ['#AB47BC', '#9C27B0'];
      case AchievementRarity.legendary:
        return ['#FFD700', '#FF9800'];
    }
  }
}