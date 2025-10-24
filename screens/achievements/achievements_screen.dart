// lib/screens/achievements_screen.dart
// PARTE 1 DE 5

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:icfes_app/providers/auth_provider.dart';
import 'package:icfes_app/utils/xp_system.dart';
import 'dart:math' as math;

class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({Key? key}) : super(key: key);

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen>
    with TickerProviderStateMixin {
  late AnimationController _animController;
  late AnimationController _floatingAnimController;
  late AnimationController _pulseAnimController;
  String _filterCategory = 'Todos';
  AchievementRarity? _filterRarity;

  @override
  void initState() {
    super.initState();
    
    _animController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _floatingAnimController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);
    
    _pulseAnimController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
    
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    _floatingAnimController.dispose();
    _pulseAnimController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildAppBar(context),
          _buildLevelSection(context),
          _buildStatsCards(context),
          _buildFilterSection(context),
          _buildAchievementsGrid(context),
          const SliverPadding(padding: EdgeInsets.only(bottom: 20)),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // 🎨 APP BAR MEJORADO CON ANIMACIONES
  // ═══════════════════════════════════════════════════════════════
  Widget _buildAppBar(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 220,
      pinned: true,
      stretch: true,
      elevation: 0,
      flexibleSpace: FlexibleSpaceBar(
        title: const Text(
          'Logros y Progreso',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
            shadows: [
              Shadow(
                offset: Offset(0, 2),
                blurRadius: 4.0,
                color: Color.fromARGB(100, 0, 0, 0),
              ),
            ],
          ),
        ),
        background: AnimatedBuilder(
          animation: _floatingAnimController,
          builder: (context, child) {
            return Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.purple[600]!,
                    Colors.blue[700]!,
                    Colors.indigo[600]!,
                  ],
                ),
              ),
              child: Stack(
                children: [
                  // Partículas flotantes animadas
                  Positioned.fill(
                    child: CustomPaint(
                      painter: ParticlesPainter(_floatingAnimController),
                    ),
                  ),
                  
                  // Icono central con animación flotante
                  Center(
                    child: Transform.translate(
                      offset: Offset(
                        0,
                        math.sin(_floatingAnimController.value * 2 * math.pi) * 15,
                      ),
                      child: Transform.rotate(
                        angle: math.sin(_floatingAnimController.value * math.pi) * 0.1,
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.15),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.white.withOpacity(0.2),
                                blurRadius: 30,
                                spreadRadius: 10,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.emoji_events_rounded,
                            size: 80,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                  
                  // Brillo pulsante
                  Positioned.fill(
                    child: AnimatedBuilder(
                      animation: _pulseAnimController,
                      builder: (context, child) {
                        return Container(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              colors: [
                                Colors.white.withOpacity(
                                  0.1 * _pulseAnimController.value
                                ),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
  // ═══════════════════════════════════════════════════════════════
  // 🎯 SECCIÓN DE NIVEL MEJORADA
  // ═══════════════════════════════════════════════════════════════
  Widget _buildLevelSection(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final user = authProvider.user;
        if (user == null) {
          return const SliverToBoxAdapter(child: SizedBox());
        }

        final totalXP = user.stats.totalPoints;
        final level = XPSystem.calculateLevel(totalXP);
        final progress = XPSystem.levelProgress(totalXP);
        final xpToNext = XPSystem.xpToNextLevel(totalXP);
        final levelTitle = XPSystem.getLevelTitle(level);
        final levelDescription = XPSystem.getLevelDescription(level);
        final currentLevelXP = XPSystem.xpForLevel(level);
        final xpInCurrentLevel = totalXP - currentLevelXP;

        return SliverToBoxAdapter(
          child: Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.indigo[500]!,
                  Colors.blue[600]!,
                  Colors.purple[500]!,
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.indigo.withOpacity(0.4),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                // Avatar de nivel con animación de entrada
                TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 1000),
                  curve: Curves.elasticOut,
                  tween: Tween(begin: 0.0, end: 1.0),
                  builder: (context, value, child) {
                    return Transform.scale(
                      scale: value,
                      child: AnimatedBuilder(
                        animation: _pulseAnimController,
                        builder: (context, child) {
                          final pulseScale = 1.0 + (_pulseAnimController.value * 0.05);
                          return Transform.scale(
                            scale: pulseScale,
                            child: Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.amber.withOpacity(0.5),
                                    blurRadius: 20,
                                    spreadRadius: 5,
                                  ),
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.2),
                                    blurRadius: 15,
                                  ),
                                ],
                                border: Border.all(
                                  color: Colors.amber,
                                  width: 4,
                                ),
                              ),
                              child: Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      '$level',
                                      style: TextStyle(
                                        fontSize: 48,
                                        fontWeight: FontWeight.bold,
                                        foreground: Paint()
                                          ..shader = LinearGradient(
                                            colors: [
                                              Colors.indigo[700]!,
                                              Colors.purple[600]!,
                                            ],
                                          ).createShader(
                                            const Rect.fromLTWH(0, 0, 200, 70),
                                          ),
                                      ),
                                    ),
                                    Text(
                                      'NIVEL',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.grey[600],
                                        letterSpacing: 1.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
                
                const SizedBox(height: 20),
                
                // Título del nivel con animación
                TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 800),
                  curve: Curves.easeOut,
                  tween: Tween(begin: 0.0, end: 1.0),
                  builder: (context, value, child) {
                    return Opacity(
                      opacity: value,
                      child: Transform.translate(
                        offset: Offset(0, 20 * (1 - value)),
                        child: Column(
                          children: [
                            Text(
                              levelTitle,
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                letterSpacing: 0.5,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              levelDescription,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.white.withOpacity(0.9),
                                fontStyle: FontStyle.italic,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                
                const SizedBox(height: 16),
                
                // XP Total con ícono
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.stars_rounded,
                        color: Colors.amber,
                        size: 24,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$totalXP XP Total',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Barra de progreso animada mejorada
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Stack(
                      children: [
                        // Barra de fondo
                        Container(
                          height: 24,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        
                        // Barra de progreso animada
                        TweenAnimationBuilder<double>(
                          duration: const Duration(milliseconds: 2000),
                          curve: Curves.easeOutCubic,
                          tween: Tween(begin: 0.0, end: progress),
                          builder: (context, value, child) {
                            return FractionallySizedBox(
                              widthFactor: value,
                              child: Container(
                                height: 24,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.amber[300]!,
                                      Colors.orange[400]!,
                                      Colors.amber[300]!,
                                    ],
                                    stops: const [0.0, 0.5, 1.0],
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.amber.withOpacity(0.5),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Text(
                                    '${(value * 100).toInt()}%',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                      shadows: [
                                        Shadow(
                                          offset: Offset(0, 1),
                                          blurRadius: 2,
                                          color: Colors.black26,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Información de XP
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Nivel $level',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            '$xpInCurrentLevel XP',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Nivel ${level + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            '$xpToNext XP restante',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
  // ═══════════════════════════════════════════════════════════════
  // 📊 TARJETAS DE ESTADÍSTICAS MEJORADAS
  // ═══════════════════════════════════════════════════════════════
  Widget _buildStatsCards(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final user = authProvider.user;
        if (user == null) {
          return const SliverToBoxAdapter(child: SizedBox());
        }

        final stats = user.stats;
        final level = XPSystem.calculateLevel(stats.totalPoints);
        
        final unlockedAchievements = XPSystem.checkAchievements(
          totalQuestions: stats.totalQuestions,
          correctAnswers: stats.correctAnswers,
          accuracy: stats.accuracy,
          streak: stats.streak,
          quizzesTaken: stats.subjectStats.values
              .fold(0, (sum, s) => sum + s.quizzesTaken),
          level: level,
          perfectQuizzes: 0, // Aquí deberías obtener el valor real
          bestAccuracy: stats.accuracy,
          longestStreak: stats.streak,
        );

        return SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                        icon: Icons.emoji_events_rounded,
                        label: 'Logros',
                        value: '${unlockedAchievements.length}/${Achievement.allAchievements.length}',
                        color: Colors.amber,
                        delay: 0,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatCard(
                        icon: Icons.local_fire_department_rounded,
                        label: 'Racha',
                        value: '${stats.streak}',
                        suffix: ' días',
                        color: Colors.orange,
                        delay: 100,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                        icon: Icons.percent_rounded,
                        label: 'Precisión',
                        value: '${stats.accuracy.toStringAsFixed(1)}%',
                        color: Colors.green,
                        delay: 200,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatCard(
                        icon: Icons.question_answer_rounded,
                        label: 'Preguntas',
                        value: '${stats.totalQuestions}',
                        color: Colors.blue,
                        delay: 300,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
    String suffix = '',
    required Color color,
    required int delay,
  }) {
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 600 + delay),
      curve: Curves.easeOutBack,
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, animValue, child) {
        return Transform.scale(
          scale: animValue,
          child: Opacity(
            opacity: animValue,
            child: Container(
              padding: const EdgeInsets.all(20),
              margin: const EdgeInsets.only(top: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.2),
                    blurRadius: 15,
                    offset: const Offset(0, 6),
                  ),
                ],
                border: Border.all(
                  color: color.withOpacity(0.1),
                  width: 2,
                ),
              ),
              child: Column(
                children: [
                  // Ícono con gradiente
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          color.withOpacity(0.2),
                          color.withOpacity(0.1),
                        ],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      icon,
                      color: color,
                      size: 32,
                    ),
                  ),
                  
                  const SizedBox(height: 12),
                  
                  // Valor
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        value,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[800],
                        ),
                      ),
                      if (suffix.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text(
                            suffix,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ),
                    ],
                  ),
                  
                  const SizedBox(height: 4),
                  
                  // Label
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[600],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // 🔍 SECCIÓN DE FILTROS MEJORADA
  // ═══════════════════════════════════════════════════════════════
  Widget _buildFilterSection(BuildContext context) {
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Filtro por categoría
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
            child: Text(
              'Categorías',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
              ),
            ),
          ),
          
          Container(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              physics: const BouncingScrollPhysics(),
              children: [
                _buildCategoryChip('Todos', Icons.grid_view_rounded),
                _buildCategoryChip('Cantidad', Icons.format_list_numbered_rounded),
                _buildCategoryChip('Precisión', Icons.gps_fixed_rounded),
                _buildCategoryChip('Racha', Icons.local_fire_department_rounded),
                _buildCategoryChip('Nivel', Icons.trending_up_rounded),
                _buildCategoryChip('Quizzes', Icons.quiz_rounded),
                _buildCategoryChip('Especial', Icons.star_rounded),
                _buildCategoryChip('Secreto', Icons.lock_rounded),
              ],
            ),
          ),
          
          // Filtro por rareza
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              'Rareza',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
              ),
            ),
          ),
          
          Container(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              physics: const BouncingScrollPhysics(),
              children: [
                _buildRarityChip(null, 'Todas', Colors.grey),
                _buildRarityChip(AchievementRarity.common, 'Común', _parseColor(AchievementRarity.common.color)),
                _buildRarityChip(AchievementRarity.uncommon, 'Poco Común', _parseColor(AchievementRarity.uncommon.color)),
                _buildRarityChip(AchievementRarity.rare, 'Raro', _parseColor(AchievementRarity.rare.color)),
                _buildRarityChip(AchievementRarity.epic, 'Épico', _parseColor(AchievementRarity.epic.color)),
                _buildRarityChip(AchievementRarity.legendary, 'Legendario', _parseColor(AchievementRarity.legendary.color)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChip(String category, IconData icon) {
    final isSelected = _filterCategory == category;
    
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: TweenAnimationBuilder<double>(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        tween: Tween(begin: 0.95, end: isSelected ? 1.0 : 0.95),
        builder: (context, scale, child) {
          return Transform.scale(
            scale: scale,
            child: FilterChip(
              avatar: Icon(
                icon,
                size: 18,
                color: isSelected ? Colors.indigo[700] : Colors.grey[600],
              ),
              label: Text(category),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  _filterCategory = category;
                });
              },
              backgroundColor: Colors.grey[100],
              selectedColor: Colors.indigo[50],
              checkmarkColor: Colors.indigo[700],
              labelStyle: TextStyle(
                color: isSelected ? Colors.indigo[700] : Colors.grey[700],
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              elevation: isSelected ? 4 : 0,
              shadowColor: Colors.indigo.withOpacity(0.3),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRarityChip(AchievementRarity? rarity, String label, Color color) {
    final isSelected = _filterRarity == rarity;
    
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: TweenAnimationBuilder<double>(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        tween: Tween(begin: 0.95, end: isSelected ? 1.0 : 0.95),
        builder: (context, scale, child) {
          return Transform.scale(
            scale: scale,
            child: FilterChip(
              avatar: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  boxShadow: isSelected ? [
                    BoxShadow(
                      color: color.withOpacity(0.5),
                      blurRadius: 6,
                      spreadRadius: 1,
                    ),
                  ] : null,
                ),
              ),
              label: Text(label),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  _filterRarity = rarity;
                });
              },
              backgroundColor: Colors.grey[100],
              selectedColor: color.withOpacity(0.15),
              checkmarkColor: color,
              labelStyle: TextStyle(
                color: isSelected ? color : Colors.grey[700],
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              elevation: isSelected ? 4 : 0,
              shadowColor: color.withOpacity(0.3),
            ),
          );
        },
      ),
    );
  }

  Color _parseColor(String hexColor) {
    final hex = hexColor.replaceAll('#', '');
    return Color(int.parse('FF$hex', radix: 16));
  }
  // ═══════════════════════════════════════════════════════════════
  // 🏆 GRID DE LOGROS MEJORADO
  // ═══════════════════════════════════════════════════════════════
  Widget _buildAchievementsGrid(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final user = authProvider.user;
        if (user == null) {
          return const SliverToBoxAdapter(child: SizedBox());
        }

        final stats = user.stats;
        final level = XPSystem.calculateLevel(stats.totalPoints);
        
        final unlockedAchievements = XPSystem.checkAchievements(
          totalQuestions: stats.totalQuestions,
          correctAnswers: stats.correctAnswers,
          accuracy: stats.accuracy,
          streak: stats.streak,
          quizzesTaken: stats.subjectStats.values
              .fold(0, (sum, s) => sum + s.quizzesTaken),
          level: level,
          perfectQuizzes: 0,
          bestAccuracy: stats.accuracy,
          longestStreak: stats.streak,
        );

        var filteredAchievements = Achievement.allAchievements;
        
        // Aplicar filtro de categoría
        if (_filterCategory != 'Todos') {
          filteredAchievements = filteredAchievements.where((achievement) {
            return achievement.category == _filterCategory;
          }).toList();
        }
        
        // Aplicar filtro de rareza
        if (_filterRarity != null) {
          filteredAchievements = filteredAchievements.where((achievement) {
            return achievement.rarity == _filterRarity;
          }).toList();
        }

        if (filteredAchievements.isEmpty) {
          return SliverToBoxAdapter(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(48),
                child: Column(
                  children: [
                    Icon(
                      Icons.search_off_rounded,
                      size: 80,
                      color: Colors.grey[300],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No hay logros en esta categoría',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.8,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final achievement = filteredAchievements[index];
                final isUnlocked = unlockedAchievements
                    .any((a) => a.id == achievement.id);

                return _buildAchievementCard(
                  achievement: achievement,
                  isUnlocked: isUnlocked,
                  index: index,
                );
              },
              childCount: filteredAchievements.length,
            ),
          ),
        );
      },
    );
  }

  Widget _buildAchievementCard({
    required Achievement achievement,
    required bool isUnlocked,
    required int index,
  }) {
    final rarityColors = achievement.rarity.gradientColors
        .map((hex) => _parseColor(hex))
        .toList();

    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 400 + (index * 50)),
      curve: Curves.easeOutCubic,
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 30 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: GestureDetector(
              onTap: () => _showAchievementDetails(achievement, isUnlocked),
              child: AnimatedBuilder(
                animation: _pulseAnimController,
                builder: (context, child) {
                  final shouldPulse = isUnlocked && achievement.rarity == AchievementRarity.legendary;
                  final pulseScale = shouldPulse 
                      ? 1.0 + (_pulseAnimController.value * 0.03)
                      : 1.0;
                  
                  return Transform.scale(
                    scale: pulseScale,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: isUnlocked
                            ? LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: rarityColors,
                              )
                            : LinearGradient(
                                colors: [Colors.grey[300]!, Colors.grey[400]!],
                              ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: isUnlocked
                                ? rarityColors[0].withOpacity(0.4)
                                : Colors.grey.withOpacity(0.2),
                            blurRadius: 15,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Stack(
                        children: [
                          // Patrón de fondo
                          if (isUnlocked)
                            Positioned.fill(
                              child: CustomPaint(
                                painter: PatternPainter(
                                  color: Colors.white.withOpacity(0.1),
                                ),
                              ),
                            ),

                          // Icono de fondo grande
                          Positioned(
                            right: -30,
                            bottom: -30,
                            child: Opacity(
                              opacity: 0.15,
                              child: Text(
                                achievement.icon,
                                style: const TextStyle(fontSize: 140),
                              ),
                            ),
                          ),

                          // Contenido principal
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Badge de rareza
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isUnlocked
                                        ? Colors.white.withOpacity(0.3)
                                        : Colors.grey[200],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    achievement.rarity.name,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: isUnlocked 
                                          ? Colors.white 
                                          : Colors.grey[600],
                                    ),
                                  ),
                                ),

                                const Spacer(),

                                // Icono principal del logro
                                Center(
                                  child: Container(
                                    width: 80,
                                    height: 80,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.15),
                                          blurRadius: 10,
                                          spreadRadius: 2,
                                        ),
                                      ],
                                    ),
                                    child: Center(
                                      child: Text(
                                        achievement.icon,
                                        style: TextStyle(
                                          fontSize: 45,
                                          color: isUnlocked ? null : Colors.grey[400],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 12),

                                // Título
                                Text(
                                  achievement.title,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: isUnlocked ? Colors.white : Colors.grey[700],
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),

                                const SizedBox(height: 6),

                                // Descripción
                                Text(
                                  achievement.description,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isUnlocked
                                        ? Colors.white.withOpacity(0.9)
                                        : Colors.grey[600],
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),

                                const Spacer(),

                                // Recompensa XP
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isUnlocked
                                        ? Colors.white.withOpacity(0.25)
                                        : Colors.grey[200],
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.stars_rounded,
                                        size: 16,
                                        color: isUnlocked ? Colors.amber[200] : Colors.grey,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '+${achievement.xpReward} XP',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: isUnlocked ? Colors.white : Colors.grey[600],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Indicador de estado
                          Positioned(
                            top: 12,
                            right: 12,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: isUnlocked 
                                    ? Colors.green.withOpacity(0.9)
                                    : Colors.grey[600],
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: isUnlocked 
                                        ? Colors.green.withOpacity(0.5)
                                        : Colors.transparent,
                                    blurRadius: 8,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: Icon(
                                isUnlocked ? Icons.check_rounded : Icons.lock_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
  // ═══════════════════════════════════════════════════════════════
  // 💬 MODAL DE DETALLES DEL LOGRO
  // ═══════════════════════════════════════════════════════════════
  void _showAchievementDetails(Achievement achievement, bool isUnlocked) {
    final rarityColor = _parseColor(achievement.rarity.color);
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        padding: const EdgeInsets.all(32),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Indicador de arrastre
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Icono grande con animación
            TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 600),
              curve: Curves.elasticOut,
              tween: Tween(begin: 0.0, end: 1.0),
              builder: (context, value, child) {
                return Transform.scale(
                  scale: value,
                  child: Transform.rotate(
                    angle: (1 - value) * math.pi * 2,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        gradient: isUnlocked
                            ? LinearGradient(
                                colors: achievement.rarity.gradientColors
                                    .map((hex) => _parseColor(hex))
                                    .toList(),
                              )
                            : LinearGradient(
                                colors: [Colors.grey[300]!, Colors.grey[400]!],
                              ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: isUnlocked
                                ? rarityColor.withOpacity(0.4)
                                : Colors.grey.withOpacity(0.3),
                            blurRadius: 20,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          achievement.icon,
                          style: const TextStyle(fontSize: 70),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            
            const SizedBox(height: 24),
            
            // Badge de rareza
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: rarityColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: rarityColor.withOpacity(0.3),
                  width: 1.5,
                ),
              ),
              child: Text(
                achievement.rarity.name,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: rarityColor,
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Título
            Text(
              achievement.title,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            
            const SizedBox(height: 12),
            
            // Categoría
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                achievement.category,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[700],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Descripción
            Text(
              achievement.description,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
                height: 1.5,
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Recompensa XP
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.amber[100]!, Colors.orange[100]!],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.amber.withOpacity(0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.stars_rounded,
                    color: Colors.orange,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Recompensa',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.orange,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '+${achievement.xpReward} XP',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                          color: Colors.orange,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Estado
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isUnlocked ? Colors.green[50] : Colors.grey[100],
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isUnlocked ? Colors.green[200]! : Colors.grey[300]!,
                  width: 2,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isUnlocked ? Colors.green : Colors.grey[400],
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isUnlocked ? Icons.check_rounded : Icons.lock_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isUnlocked ? '¡Logro Desbloqueado!' : 'Logro Bloqueado',
                        style: TextStyle(
                          color: isUnlocked ? Colors.green[700] : Colors.grey[700],
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        isUnlocked 
                            ? '¡Felicitaciones por tu logro!'
                            : 'Sigue trabajando para desbloquearlo',
                        style: TextStyle(
                          color: isUnlocked ? Colors.green[600] : Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// 🎨 CUSTOM PAINTERS
// ═══════════════════════════════════════════════════════════════

class ParticlesPainter extends CustomPainter {
  final Animation<double> animation;

  ParticlesPainter(this.animation) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.6)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < 80; i++) {
      final progress = (animation.value + (i / 80)) % 1.0;
      final x = (i * 37.5) % size.width;
      final y = size.height * progress;
      final radius = ((i % 4) + 1.0) * (1 - progress);
      
      canvas.drawCircle(
        Offset(x, y),
        radius,
        paint..color = Colors.white.withOpacity(0.3 * (1 - progress)),
      );
    }
  }

  @override
  bool shouldRepaint(ParticlesPainter oldDelegate) => true;
}

class PatternPainter extends CustomPainter {
  final Color color;

  PatternPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    const spacing = 20.0;
    
    // Líneas diagonales
    for (double i = -size.height; i < size.width + size.height; i += spacing) {
      canvas.drawLine(
        Offset(i, 0),
        Offset(i + size.height, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(PatternPainter oldDelegate) => oldDelegate.color != color;
}

class StarsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final random = math.Random(42); // Seed fijo para consistencia

    for (int i = 0; i < 100; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final radius = random.nextDouble() * 2 + 0.5;
      
      canvas.drawCircle(
        Offset(x, y),
        radius,
        paint..color = Colors.white.withOpacity(random.nextDouble() * 0.5 + 0.3),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}