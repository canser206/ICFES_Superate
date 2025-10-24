import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:icfes_app/providers/auth_provider.dart' as AuthProv;
import 'package:icfes_app/models/quiz_result.dart';
import 'package:icfes_app/models/question_result.dart';
import 'package:icfes_app/screens/quiz/quiz_screen.dart';
import 'package:icfes_app/utils/stats_calculator.dart';
import 'package:icfes_app/utils/xp_system.dart';
import 'package:icfes_app/widgets/xp_gain_animation.dart';
import 'package:icfes_app/screens/achievements/achievements_screen.dart';
import 'package:icfes_app/models/user.dart';
import 'package:confetti/confetti.dart';

class QuizResultScreen extends StatefulWidget {
  final QuizResult result;

  const QuizResultScreen({
    super.key,
    required this.result,
  });

  @override
  State<QuizResultScreen> createState() => _QuizResultScreenState();
}

class _QuizResultScreenState extends State<QuizResultScreen> {
  late ConfettiController _confettiController;
  bool _notificationsShown = false;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );

    // Solo mostrar animaciones/notificaciones (NO actualizar estadísticas)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showResultNotifications();
    });
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  /// Muestra las notificaciones y animaciones basadas en los resultados
  /// Las estadísticas YA fueron actualizadas por QuizProvider
  Future<void> _showResultNotifications() async {
    if (_notificationsShown) return;

    final authProvider = context.read<AuthProv.AuthProvider>();
    final user = authProvider.user;

    if (user == null) {
      print('❌ Usuario no encontrado');
      return;
    }

    setState(() {
      _notificationsShown = true;
    });

    print('');
    print('═══════════════════════════════════════');
    print('🎉 MOSTRANDO RESULTADOS');
    print('═══════════════════════════════════════');
    print('   Puntaje: ${widget.result.score}/${widget.result.totalQuestions}');
    print('   Precisión: ${widget.result.percentage.toStringAsFixed(1)}%');
    print('   XP Ganado: ${widget.result.pointsEarned}');
    print('   XP Total: ${user.stats.totalPoints}');
    print('   Nivel: ${XPSystem.calculateLevel(user.stats.totalPoints)}');
    print('   Racha: ${user.stats.streak}');
    print('═══════════════════════════════════════');
    print('');

    // Calcular datos para animaciones
    final currentXP = user.stats.totalPoints;
    final currentLevel = XPSystem.calculateLevel(currentXP);
    final oldXP = currentXP - widget.result.pointsEarned;
    final oldLevel = XPSystem.calculateLevel(oldXP);
    final leveledUp = currentLevel > oldLevel;

    // Mostrar animación de XP ganado
    if (mounted) {
      await _showXPGainDialog(
        xpGained: widget.result.pointsEarned,
        oldXP: oldXP,
        newXP: currentXP,
        oldLevel: oldLevel,
        newLevel: currentLevel,
        streak: user.stats.streak,
      );
    }

    // Mostrar confetti si corresponde
    if (leveledUp || widget.result.percentage >= 90) {
      _confettiController.play();
    }

    // Mostrar notificación de nivel
    if (mounted && leveledUp) {
      await Future.delayed(const Duration(milliseconds: 500));
      _showLevelUpNotification(oldLevel, currentLevel);
    }

    // Mostrar notificación de racha (si es relevante)
    if (mounted && user.stats.streak > 0) {
      await Future.delayed(const Duration(milliseconds: 300));
      _showStreakNotification(user.stats.streak);
    }

    // Mostrar logros desbloqueados (si hay datos disponibles)
    // Nota: Asume que widget.result tiene un campo newAchievements
    final newAchievements = widget.result.newAchievements ?? [];
    if (mounted && newAchievements.isNotEmpty) {
      await Future.delayed(const Duration(milliseconds: 500));
      _showNewAchievementsNotification(newAchievements);
    }
  }

  Future<void> _showXPGainDialog({
    required int xpGained,
    required int oldXP,
    required int newXP,
    required int oldLevel,
    required int newLevel,
    required int streak,
  }) async {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => XPGainAnimation(
        xpGained: xpGained,
        oldXP: oldXP,
        newXP: newXP,
        oldLevel: oldLevel,
        newLevel: newLevel,
        streak: streak,
        onComplete: () {
          Navigator.pop(context);
        },
      ),
    );
  }

  void _showLevelUpNotification(int oldLevel, int newLevel) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Colors.amber, Colors.orange],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.amber.withOpacity(0.5),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.emoji_events,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      '🎉 ¡NIVEL SUBIDO!',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Nivel $oldLevel → Nivel $newLevel',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        backgroundColor: Colors.purple[600],
        duration: const Duration(seconds: 5),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        action: SnackBarAction(
          label: 'Ver Logros',
          textColor: Colors.amber,
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const AchievementsScreen(),
              ),
            );
          },
        ),
      ),
    );
  }

  void _showStreakNotification(int streak) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Colors.orange, Colors.deepOrange],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.orange.withOpacity(0.5),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Icon(
                Icons.local_fire_department,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    '🔥 ¡Racha Activa!',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    '$streak ${streak == 1 ? "día" : "días"} consecutivos',
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: Colors.orange[600],
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showNewAchievementsNotification(List<String> achievementIds) {
    if (!mounted || achievementIds.isEmpty) return;

    for (int i = 0; i < achievementIds.length; i++) {
      final achievementId = achievementIds[i];

      Future.delayed(Duration(milliseconds: 500 * i), () {
        if (!mounted) return;

        try {
          final achievement = Achievement.allAchievements.firstWhere(
            (a) => a.id == achievementId,
          );

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Text(
                    achievement.icon,
                    style: const TextStyle(fontSize: 32),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          '🏆 ¡Logro Desbloqueado!',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          achievement.title,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.amber[700],
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.all(16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              duration: const Duration(seconds: 4),
              action: SnackBarAction(
                label: 'Ver',
                textColor: Colors.white,
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AchievementsScreen(),
                    ),
                  );
                },
              ),
            ),
          );
        } catch (e) {
          print('❌ Error mostrando logro $achievementId: $e');
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    print('📊 QuizResultScreen renderizando');
    print('   - Score: ${widget.result.score}/${widget.result.totalQuestions}');
    print('   - Precisión: ${widget.result.percentage.toStringAsFixed(1)}%');

    return WillPopScope(
      onWillPop: () async {
        Navigator.pushNamedAndRemoveUntil(
          context,
          '/dashboard',
          (route) => false,
        );
        return false;
      },
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: Colors.black,
            appBar: _buildAppBar(context),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    _buildResultHeader(),
                    const SizedBox(height: 32),
                    _buildScoreCard(),
                    const SizedBox(height: 24),
                    _buildStatsCard(),
                    const SizedBox(height: 24),
                    _buildPerformanceCard(),
                    const SizedBox(height: 32),
                    _buildActionButtons(context),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              particleDrag: 0.05,
              emissionFrequency: 0.05,
              numberOfParticles: 50,
              gravity: 0.05,
              colors: const [
                Colors.purple,
                Colors.blue,
                Colors.pink,
                Colors.orange,
                Colors.green,
                Colors.amber,
              ],
            ),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      flexibleSpace: TweenAnimationBuilder<double>(
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOut,
        tween: Tween(begin: 0.0, end: 1.0),
        builder: (context, value, child) {
          return Opacity(
            opacity: value,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _getResultColor(widget.result.percentage),
                    _getResultColor(widget.result.percentage).withOpacity(0.7),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      title: Text(
        'Resultado: ${_capitalize(widget.result.subject)}',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
      automaticallyImplyLeading: false,
      centerTitle: true,
    );
  }

  Widget _buildResultHeader() {
    final isPassed = widget.result.percentage >= 60;

    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutBack,
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return Transform.scale(
          scale: 0.5 + (0.5 * value),
          child: Opacity(
            opacity: value,
            child: Column(
              children: [
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        _getResultColor(widget.result.percentage),
                        _getResultColor(widget.result.percentage).withOpacity(0.6),
                      ],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: _getResultColor(widget.result.percentage).withOpacity(0.6),
                        blurRadius: 30,
                        spreadRadius: 10,
                      ),
                    ],
                  ),
                  child: Icon(
                    isPassed ? Icons.emoji_events : Icons.school,
                    size: 60,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 1000),
                  curve: Curves.easeOut,
                  tween: Tween(begin: 0.0, end: 1.0),
                  builder: (context, textValue, child) {
                    return Opacity(
                      opacity: textValue,
                      child: Text(
                        widget.result.grade,
                        style: TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          color: _getResultColor(widget.result.percentage),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  _getPerformanceMessage(widget.result.percentage),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  StatsCalculator.getMasteryLevel(widget.result.percentage),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey[400],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildScoreCard() {
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOut,
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.black,
                    _getResultColor(widget.result.percentage).withOpacity(0.3),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: _getResultColor(widget.result.percentage).withOpacity(0.5),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _getResultColor(widget.result.percentage).withOpacity(0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      TweenAnimationBuilder<int>(
                        duration: const Duration(milliseconds: 1500),
                        curve: Curves.easeOutCubic,
                        tween: IntTween(begin: 0, end: widget.result.score),
                        builder: (context, intValue, child) {
                          return Text(
                            '$intValue',
                            style: TextStyle(
                              fontSize: 56,
                              fontWeight: FontWeight.bold,
                              color: _getResultColor(widget.result.percentage),
                            ),
                          );
                        },
                      ),
                      Text(
                        '/${widget.result.totalQuestions}',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TweenAnimationBuilder<int>(
                    duration: const Duration(milliseconds: 1500),
                    curve: Curves.easeOutCubic,
                    tween: IntTween(begin: 0, end: widget.result.percentage.toInt()),
                    builder: (context, intValue, child) {
                      return Text(
                        '$intValue% de precisión',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          _getResultColor(widget.result.percentage),
                          _getResultColor(widget.result.percentage).withOpacity(0.7),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: _getResultColor(widget.result.percentage).withOpacity(0.5),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          StatsCalculator.getMasteryEmoji(widget.result.percentage),
                          style: const TextStyle(fontSize: 20),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          widget.result.isPassed ? '¡Aprobado!' : 'Necesitas más práctica',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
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

  Widget _buildStatsCard() {
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOut,
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withOpacity(0.1),
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Detalles del Quiz',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildStatRow(
                    icon: Icons.check_circle,
                    label: 'Respuestas Correctas',
                    value: '${widget.result.correctCount}',
                    color: Colors.green[400]!,
                    delay: 0,
                  ),
                  const Divider(height: 24, color: Colors.white24),
                  _buildStatRow(
                    icon: Icons.cancel,
                    label: 'Respuestas Incorrectas',
                    value: '${widget.result.incorrectCount}',
                    color: Colors.red[400]!,
                    delay: 100,
                  ),
                  const Divider(height: 24, color: Colors.white24),
                  _buildStatRow(
                    icon: Icons.timer,
                    label: 'Tiempo Total',
                    value: widget.result.formattedTime,
                    color: Colors.blue[400]!,
                    delay: 200,
                  ),
                  const Divider(height: 24, color: Colors.white24),
                  _buildStatRow(
                    icon: Icons.speed,
                    label: 'Tiempo Promedio',
                    value: _getAverageTime(),
                    color: Colors.orange[400]!,
                    delay: 300,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatRow({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required int delay,
  }) {
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 400 + delay),
      curve: Curves.easeOut,
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, animValue, child) {
        return Transform.translate(
          offset: Offset(20 * (1 - animValue), 0),
          child: Opacity(
            opacity: animValue,
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [color, color.withOpacity(0.7)],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: color.withOpacity(0.5),
                        blurRadius: 12,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Icon(icon, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPerformanceCard() {
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOut,
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withOpacity(0.1),
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Análisis de Rendimiento',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Colors.amber, Colors.orange],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.amber.withOpacity(0.4),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.stars,
                            color: Colors.white,
                            size: 32,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Puntos Ganados',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white,
                                ),
                              ),
                              TweenAnimationBuilder<int>(
                                duration: const Duration(milliseconds: 1500),
                                curve: Curves.easeOutCubic,
                                tween: IntTween(begin: 0, end: widget.result.pointsEarned),
                                builder: (context, intValue, child) {
                                  return Text(
                                    '+$intValue',
                                    style: const TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        Text(
                          StatsCalculator.getMasteryEmoji(widget.result.percentage),
                          style: const TextStyle(fontSize: 40),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.blue.withOpacity(0.3),
                        width: 2,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.lightbulb_outline,
                          color: Colors.blue[400],
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Recomendación',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue[400],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _getRecommendation(),
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[300],
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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

  Widget _buildActionButtons(BuildContext context) {
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOut,
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: Column(
              children: [
                if (widget.result.questionResults.isNotEmpty) ...[
                  InkWell(
                    onTap: () => _showAnswersReview(context),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.blue[600]!, Colors.blue[800]!],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.blue.withOpacity(0.4),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.list_alt, color: Colors.white),
                          SizedBox(width: 8),
                          Text(
                            'Ver Respuestas Detalladas',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                InkWell(
                  onTap: () => _practiceAgain(context),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.purple[600]!, Colors.blue[700]!],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.purple.withOpacity(0.4),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.refresh, color: Colors.white),
                        SizedBox(width: 8),
                        Text(
                          'Practicar de Nuevo',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () => _goToDashboard(context),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.3),
                        width: 2,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.home, color: Colors.white),
                        SizedBox(width: 8),
                        Text(
                          'Volver al Inicio',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showAnswersReview(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black,
                Colors.purple[900]!.withOpacity(0.5),
              ],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(
              color: Colors.purple.withOpacity(0.5),
              width: 2,
            ),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.purple[600]!, Colors.blue[700]!],
                  ),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Text(
                      'Revisión de Respuestas',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: Colors.white.withOpacity(0.2)),
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: widget.result.questionResults.length,
                  itemBuilder: (context, index) {
                    return TweenAnimationBuilder<double>(
                      duration: Duration(milliseconds: 300 + (index * 50)),
                      curve: Curves.easeOut,
                      tween: Tween(begin: 0.0, end: 1.0),
                      builder: (context, value, child) {
                        return Transform.translate(
                          offset: Offset(20 * (1 - value), 0),
                          child: Opacity(
                            opacity: value,
                            child: _buildAnswerReviewCard(
                              widget.result.questionResults[index],
                              index + 1,
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnswerReviewCard(QuestionResult answer, int questionNumber) {
    final cardColor = answer.isCorrect ? Colors.green[400]! : Colors.red[400]!;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.black,
            cardColor.withOpacity(0.2),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: cardColor.withOpacity(0.5),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: cardColor.withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [cardColor, cardColor.withOpacity(0.7)],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: cardColor.withOpacity(0.5),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Icon(
                  answer.isCorrect ? Icons.check : Icons.close,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Pregunta $questionNumber',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            answer.questionText,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              height: 1.4,
              color: Colors.grey[200],
            ),
          ),
          const SizedBox(height: 12),
          if (answer.userAnswer != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: cardColor.withOpacity(0.5),
                  width: 1.5,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    answer.isCorrect ? Icons.check_circle : Icons.cancel,
                    color: cardColor,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Tu respuesta: ${answer.userAnswer}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: cardColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (!answer.isCorrect) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.green[400]!.withOpacity(0.2),
                    Colors.green[400]!.withOpacity(0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.green[400]!.withOpacity(0.5),
                  width: 1.5,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.lightbulb_outline,
                    color: Colors.green[400],
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Correcta: ${answer.correctAnswer}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.green[400],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (answer.explanation != null && answer.explanation!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.blue.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Colors.blue[400],
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Explicación',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue[400],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    answer.explanation!,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[300],
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _practiceAgain(BuildContext context) {
    print('🔄 Iniciando nueva práctica de: ${widget.result.subject}');

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => QuizScreen(
          subject: widget.result.subject,
          isSimulacro: widget.result.quizType == 'simulacro_completo',
          isDiagnostico: widget.result.quizType == 'diagnostico_inicial',
          questionCount: widget.result.totalQuestions,
          includeAllSubjects: widget.result.quizType == 'simulacro_completo' ||
              widget.result.quizType == 'diagnostico_inicial',
        ),
      ),
    );
  }

  void _goToDashboard(BuildContext context) {
    print('🏠 Volviendo al dashboard');

    Navigator.pushNamedAndRemoveUntil(
      context,
      '/dashboard',
      (route) => false,
    );
  }

  Color _getResultColor(double percentage) {
    if (percentage >= 80) return Colors.green[400]!;
    if (percentage >= 60) return Colors.orange[400]!;
    return Colors.red[400]!;
  }

  String _getPerformanceMessage(double percentage) {
    if (percentage >= 90) return '¡Excelente! 🎉';
    if (percentage >= 80) return '¡Muy bien! 👏';
    if (percentage >= 70) return '¡Buen trabajo! 👍';
    if (percentage >= 60) return 'Puedes mejorar 💪';
    return 'Sigue practicando 📚';
  }

  String _getRecommendation() {
    if (widget.result.percentage >= 90) {
      return 'Excelente dominio del tema. Mantén tu nivel con revisiones periódicas y desafíos más complejos.';
    } else if (widget.result.percentage >= 80) {
      return 'Muy buen desempeño. Enfócate en los temas donde fallaste para alcanzar la excelencia.';
    } else if (widget.result.percentage >= 70) {
      return 'Buen progreso. Revisa las respuestas incorrectas y practica esos temas específicos.';
    } else if (widget.result.percentage >= 60) {
      return 'Necesitas más práctica. Dedica tiempo a repasar la teoría antes de continuar con más quizzes.';
    } else {
      return 'Revisa el material de estudio y la teoría fundamental antes de volver a practicar.';
    }
  }

  String _getAverageTime() {
    if (widget.result.totalQuestions == 0) return '0s';
    final avgSeconds = widget.result.timeSpent ~/ widget.result.totalQuestions;
    if (avgSeconds < 60) return '${avgSeconds}s';
    final minutes = avgSeconds ~/ 60;
    final seconds = avgSeconds % 60;
    return '${minutes}m ${seconds}s';
  }

  String _capitalize(String text) {
    if (text.isEmpty) return text;

    final specialNames = {
      'practica_rapida': 'Práctica Rápida',
      'simulacro_completo': 'Simulacro Completo',
      'diagnostico_inicial': 'Diagnóstico Inicial',
      'matematicas': 'Matemáticas',
      'ingles': 'Inglés',
      'filosofia': 'Filosofía',
    };

    final normalized = text.toLowerCase().replaceAll(' ', '_');

    if (specialNames.containsKey(normalized)) {
      return specialNames[normalized]!;
    }

    return text[0].toUpperCase() + text.substring(1);
  }
}