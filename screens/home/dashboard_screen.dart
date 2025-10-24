import 'dart:math';
import 'package:icfes_app/models/user.dart';
import 'package:icfes_app/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:percent_indicator/percent_indicator.dart';
import '../../providers/quiz_provider.dart';
import '../../utils/theme.dart';
import '../quiz/subject_selection_screen.dart';
import '../quiz/quiz_screen.dart';
import 'package:icfes_app/models/unified_stats.dart';
import 'package:icfes_app/utils/stats_calculator.dart';
import 'package:icfes_app/models/quiz_result.dart';
import 'package:icfes_app/models/question_result.dart';
import 'package:icfes_app/models/question.dart';
import 'package:icfes_app/utils/xp_system.dart';
import 'package:icfes_app/widgets/xp_gain_animation.dart';
import 'package:icfes_app/widgets/streak_widget.dart';
import 'package:icfes_app/screens/achievements/achievements_screen.dart';


class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    _initializeDashboard();
  }

  // ═══════════════════════════════════════════════════════════════
  // 🚀 INICIALIZACIÓN
  // ═══════════════════════════════════════════════════════════════
  Future<void> _initializeDashboard() async {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      
      final authProvider = context.read<AuthProvider>();
      final quizProvider = context.read<QuizProvider>();
      
      print('');
      print('═══════════════════════════════════════');
      print('🏠 DASHBOARD INICIADO');
      print('═══════════════════════════════════════');
      
      // Cargar preguntas si no están cargadas
      if (!quizProvider.questionsLoaded || quizProvider.questions.isEmpty) {
        print('📚 Cargando preguntas...');
        quizProvider.initialize();
      }
      
      print('✅ Preguntas disponibles: ${quizProvider.questions.length}');
      print('🎯 Materias: ${quizProvider.getAvailableSubjects().length}');
      
      // Mostrar stats del usuario
      if (authProvider.user != null) {
        final stats = authProvider.user!.stats;
        print('👤 Usuario: ${authProvider.user!.displayName} (${authProvider.user!.email})');
        print('📊 Estadísticas:');
        print('   - Total preguntas: ${stats.totalQuestions}');
        print('   - Correctas: ${stats.correctAnswers}');
        print('   - Precisión: ${stats.accuracy.toStringAsFixed(1)}%');
        print('   - Materias registradas: ${stats.subjectStats.length}');
        
        // Debug de cada materia
        stats.subjectStats.forEach((key, value) {
          print('   📚 $key: ${value.totalQuestions} preguntas, ${value.accuracy.toStringAsFixed(1)}%');
        });
      }
      
      print('═══════════════════════════════════════');
      print('');
    });
  }

  // ═══════════════════════════════════════════════════════════════
  // 🎨 BUILD PRINCIPAL
  // ═══════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: _buildAppBar(),
      body: Consumer<AuthProvider>(
        builder: (context, authProvider, child) {
          if (authProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (authProvider.user == null) {
            return _buildNoUserView();
          }

          return RefreshIndicator(
            onRefresh: () async {
              await authProvider.refreshUserData();
              setState(() {});
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildStreakCard(context),
                  const SizedBox(height: 16),
                  _buildUserHeader(),
                  const SizedBox(height: 24),
                  _buildAchievementsCard(context),
                  const SizedBox(height: 24),
                  _buildProgressSection(),
                  const SizedBox(height: 24),
                  _buildQuickActions(),
                  const SizedBox(height: 24),
                  _buildSubjectsGrid(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
// 📱 APP BAR MEJORADO
// ═══════════════════════════════════════════════════════════════

PreferredSizeWidget _buildAppBar() {
  return AppBar(
    elevation: 0,
    backgroundColor: Colors.transparent,
    flexibleSpace: Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.black,
            Colors.purple[700]!,
            Colors.deepPurple[600]!,
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              // Logo/Icono animado
              TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 1000),
                curve: Curves.elasticOut,
                tween: Tween(begin: 0.0, end: 1.0),
                builder: (context, value, child) {
                  return Transform.scale(
                    scale: value.clamp(0.0, 1.0),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.school,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(width: 12),
              // Título
              const Expanded(
                child: Text(
                  'ICFES Supérate',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 24,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              // Botón de logros
              IconButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AchievementsScreen(),
                    ),
                  );
                },
                icon: Stack(
                  children: [
                    const Icon(Icons.emoji_events, color: Colors.amber, size: 28),
                    // Badge de notificación (opcional)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: const Text(
                          '!',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                tooltip: 'Logros',
              ),
              // Botón de logout
              IconButton(
                onPressed: () {
                  _showLogoutDialog(context);
                },
                icon: const Icon(Icons.logout, color: Colors.white, size: 24),
                tooltip: 'Cerrar sesión',
              ),
            ],
          ),
        ),
      ),
    ),
  );
}


// Diálogo de confirmación de logout
void _showLogoutDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.logout, color: Colors.red, size: 24),
            ),
            const SizedBox(width: 12),
            const Text('Cerrar Sesión'),
          ],
        ),
        content: const Text(
          '¿Estás seguro que deseas cerrar sesión?',
          style: TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              'Cancelar',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.read<AuthProvider>().logout();
              Navigator.of(context).pushReplacementNamed('/login');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Cerrar Sesión'),
          ),
        ],
      );
    },
  );
}

// ═══════════════════════════════════════════════════════════════
// 🏆 TARJETA DE LOGROS Y NIVEL MEJORADA
// ═══════════════════════════════════════════════════════════════

Widget _buildAchievementsCard(BuildContext context) {
  return Consumer<AuthProvider>(
    builder: (context, authProvider, child) {
      final user = authProvider.user;
      if (user == null) return const SizedBox();

      final stats = user.stats;
      final level = XPSystem.calculateLevel(stats.totalPoints);
      final progress = XPSystem.levelProgress(stats.totalPoints);
      final levelTitle = XPSystem.getLevelTitle(level);
      
      final unlockedCount = XPSystem.checkAchievements(
        totalQuestions: stats.totalQuestions,
        correctAnswers: stats.correctAnswers,
        accuracy: stats.accuracy,
        streak: stats.streak,
        quizzesTaken: stats.subjectStats.values.fold(0, (sum, s) => sum + s.quizzesTaken),
        level: level,
      ).length;

      return TweenAnimationBuilder<double>(
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeOutCubic,
        tween: Tween(begin: 0.0, end: 1.0),
        builder: (context, animValue, child) {
          return Transform.scale(
            scale: (0.95 + (0.05 * animValue)).clamp(0.0, 1.0),
            child: Opacity(
              opacity: animValue.clamp(0.0, 1.0),
              child: GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AchievementsScreen(),
                    ),
                  );
                },
                child: Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.black,
                        Colors.purple[600]!,
                        Colors.deepPurple[700]!,
                      ],
                      stops: const [0.0, 0.6, 1.0],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.purple.withOpacity(0.4),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      // Avatar de nivel animado
                      TweenAnimationBuilder<double>(
                        duration: const Duration(milliseconds: 1000),
                        curve: Curves.elasticOut,
                        tween: Tween(begin: 0.0, end: 1.0),
                        builder: (context, value, child) {
                          return Transform.scale(
                            scale: value.clamp(0.0, 1.0),
                            child: Container(
                              width: 70,
                              height: 70,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [Colors.amber, Colors.orange],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.amber.withOpacity(0.5),
                                    blurRadius: 20,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Container(
                                  width: 64,
                                  height: 64,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '$level',
                                      style: TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.purple[700],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      
                      const SizedBox(width: 20),
                      
                      // Información
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Título animado
                            TweenAnimationBuilder<double>(
                              duration: const Duration(milliseconds: 600),
                              curve: Curves.easeOut,
                              tween: Tween(begin: 0.0, end: 1.0),
                              builder: (context, value, child) {
                                return Transform.translate(
                                  offset: Offset(20 * (1 - value), 0),
                                  child: Opacity(
                                    opacity: value.clamp(0.0, 1.0),
                                    child: Text(
                                      levelTitle,
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 6),
                            // Logros badge
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.amber.withOpacity(0.3),
                                    Colors.orange.withOpacity(0.3),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.amber.withOpacity(0.5),
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.emoji_events,
                                    size: 16,
                                    color: Colors.amber,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '$unlockedCount/${Achievement.allAchievements.length} Logros',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            // Barra de progreso animada
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: TweenAnimationBuilder<double>(
                                duration: const Duration(milliseconds: 1500),
                                curve: Curves.easeOutCubic,
                                tween: Tween(begin: 0.0, end: progress),
                                builder: (context, value, child) {
                                  return LinearProgressIndicator(
                                    value: value.clamp(0.0, 1.0),
                                    minHeight: 10,
                                    backgroundColor: Colors.white.withOpacity(0.3),
                                    valueColor: const AlwaysStoppedAnimation<Color>(
                                      Colors.amber,
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${(progress * 100).toInt()}% al siguiente nivel',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withOpacity(0.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                      
                      const SizedBox(width: 12),
                      
                      // Icono de flecha
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.arrow_forward_ios,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

// ═══════════════════════════════════════════════════════════════
// 🔥 TARJETA DE RACHA COMPACTA (CORREGIDA)
// ═══════════════════════════════════════════════════════════════

Widget _buildStreakCard(BuildContext context) {
  return Consumer<AuthProvider>(
    builder: (context, authProvider, child) {
      final user = authProvider.user;
      if (user == null) return const SizedBox();

      final streak = user.stats.streak;

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOut,
          tween: Tween(begin: 0.0, end: 1.0),
          builder: (context, value, child) {
            return Transform.translate(
              offset: Offset(0, 20 * (1 - value)),
              child: Opacity(
                opacity: value.clamp(0.0, 1.0),
                child: InkWell(
                  onTap: () => _showStreakDetails(context, user),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: streak > 0
                          ? [Colors.orange[600]!, Colors.deepOrange[700]!]
                          : [Colors.grey[600]!, Colors.grey[700]!],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: streak > 0
                            ? Colors.orange.withOpacity(0.4)
                            : Colors.grey.withOpacity(0.3),
                          blurRadius: 15,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        // Icono de fuego animado
                        TweenAnimationBuilder<double>(
                          duration: const Duration(milliseconds: 1000),
                          curve: Curves.elasticOut,
                          tween: Tween(begin: 0.0, end: 1.0),
                          builder: (context, iconValue, child) {
                            return Transform.scale(
                              scale: iconValue.clamp(0.0, 1.0),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.local_fire_department,
                                  color: streak > 0 ? Colors.white : Colors.grey[300],
                                  size: 32,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 16),
                        // Información de racha
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Racha Actual',
                                style: TextStyle(
                                  fontSize: 22,
                                  color: Colors.white.withOpacity(0.9),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              TweenAnimationBuilder<int>(
                                duration: const Duration(milliseconds: 1000),
                                curve: Curves.easeOut,
                                tween: IntTween(begin: 0, end: streak),
                                builder: (context, animValue, child) {
                                  return Text(
                                    '$animValue ${animValue == 1 ? "día" : "días"}',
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
                        // Flecha
                        Icon(
                          Icons.chevron_right,
                          color: Colors.white.withOpacity(0.8),
                          size: 28,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      );
    },
  );
}

// ═══════════════════════════════════════════════════════════════
// 📊 MODAL DE DETALLES DE RACHA (CORREGIDO)
// ═══════════════════════════════════════════════════════════════

void _showStreakDetails(BuildContext context, AppUser? user) {
  if (user == null) {
    print('❌ User es null');
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Error: Usuario no encontrado')),
    );
    return;
  }

  final stats = user.stats;

  print('✅ Mostrando modal de racha');
  print('   Streak: ${stats.streak}');
  print('   Best Streak: ${stats.bestStreak}');
  print('   Last Study: ${stats.lastStudyDate}');

  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (BuildContext modalContext) {
      return Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle indicador
                Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 20),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                
                // Widget de racha completo
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: StreakWidget(
                    currentStreak: stats.streak ?? 0,
                    bestStreak: stats.bestStreak ?? 0,
                    lastStudyDate: stats.lastStudyDate,
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Botón cerrar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(modalContext),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple[600],
                      minimumSize: const Size(double.infinity, 54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 4,
                    ),
                    child: const Text(
                      'Cerrar',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      );
    },
  );
}
// ═══════════════════════════════════════════════════════════════
// 👤 HEADER DE USUARIO
// ═══════════════════════════════════════════════════════════════
Widget _buildUserHeader() {
  return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final user = authProvider.user!;
        final stats = user.stats;

       return TweenAnimationBuilder<double>(
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeOutCubic,
        tween: Tween(begin: 0.0, end: 1.0),
        builder: (context, animValue, child) {
          return Transform.scale(
            scale: (0.95 + (0.05 * animValue)).clamp(0.0, 1.0),
            child: Opacity(
              opacity: animValue.clamp(0.0, 1.0),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.black,
                      Colors.purple[600]!,
                      Colors.deepPurple[700]!,
                    ],
                    stops: const [0.0, 0.6, 1.0],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.purple.withOpacity(0.4),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                      spreadRadius: 2,
                    ),
                    BoxShadow(
                      color: Colors.blue.withOpacity(0.2),
                      blurRadius: 30,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // ═══════════════════════════════════════════
                    // 👤 SECCIÓN DE PERFIL
                    // ═══════════════════════════════════════════
                    Row(
                      children: [
                        // Avatar animado
                        TweenAnimationBuilder<double>(
                          duration: const Duration(milliseconds: 1000),
                          curve: Curves.elasticOut,
                          tween: Tween(begin: 0.0, end: 1.0),
                          builder: (context, value, child) {
                            return Transform.scale(
                              scale: value.clamp(0.0, 1.0),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.amber,
                                      Colors.orange,
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.amber.withOpacity(0.5),
                                      blurRadius: 15,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                                child: CircleAvatar(
                                  radius: 32,
                                  backgroundColor: Colors.white.withOpacity(0.2),
                                  child: Text(
                                    user.displayName.isNotEmpty
                                        ? user.displayName[0].toUpperCase()
                                        : 'U',
                                    style: const TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        
                        const SizedBox(width: 16),
                        
                        // Información del usuario
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Saludo animado
                              TweenAnimationBuilder<double>(
                                duration: const Duration(milliseconds: 600),
                                curve: Curves.easeOut,
                                tween: Tween(begin: 0.0, end: 1.0),
                                builder: (context, value, child) {
                                  return Transform.translate(
                                    offset: Offset(20 * (1 - value), 0),
                                    child: Opacity(
                                      opacity: value.clamp(0.0, 1.0),
                                      child: Text(
                                        '¡Hola, ${user.displayName}!',
                                        style: const TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  );
                                },
                              ),
                              
                              const SizedBox(height: 8),
                              
                              // Badge de nivel
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.amber.withOpacity(0.8),
                                      Colors.orange.withOpacity(0.8),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.amber.withOpacity(0.3),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.stars,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Nivel ${stats.level}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              
                              const SizedBox(height: 6),
                              
                              // Nivel de maestría
                              Row(
                                children: [
                                  Text(
                                    StatsCalculator.getMasteryEmoji(stats.accuracy),
                                    style: const TextStyle(fontSize: 16),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      StatsCalculator.getMasteryLevel(stats.accuracy),
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.9),
                                        fontWeight: FontWeight.w500,
                                        fontSize: 13,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // Separador elegante
                    Container(
                      height: 1,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            Colors.white.withOpacity(0.3),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // ═══════════════════════════════════════════
                    // 📊 ESTADÍSTICAS RÁPIDAS
                    // ═══════════════════════════════════════════
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildAnimatedQuickStat(
                          icon: Icons.quiz,
                          label: 'Preguntas',
                          value: stats.totalQuestions,
                          color: Colors.blue,
                          delay: 200,
                        ),
                        _buildAnimatedQuickStat(
                          icon: Icons.check_circle,
                          label: 'Correctas',
                          value: stats.correctAnswers,
                          color: Colors.green,
                          delay: 400,
                        ),
                        _buildAnimatedQuickStat(
                          icon: Icons.trending_up,
                          label: 'Precisión',
                          value: stats.accuracy.toInt(),
                          suffix: '%',
                          color: Colors.orange,
                          delay: 600,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

Widget _buildAnimatedQuickStat({
  required IconData icon,
  required String label,
  required int value,
  String suffix = '',
  required Color color,
  int delay = 0,
}) {
  return TweenAnimationBuilder<double>(
    duration: Duration(milliseconds: 800 + delay),
    curve: Curves.easeOutBack,
    tween: Tween(begin: 0.0, end: 1.0),
    builder: (context, animValue, child) {
      return Transform.scale(
        scale: animValue.clamp(0.0, 1.0),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: color.withOpacity(0.3),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.2),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icono con efecto glow
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: color.withOpacity(0.4),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 24,
                ),
              ),
              
              const SizedBox(height: 12),
              
              // Valor animado
              TweenAnimationBuilder<int>(
                duration: Duration(milliseconds: 1500 + delay),
                curve: Curves.easeOut,
                tween: IntTween(begin: 0, end: value),
                builder: (context, animatedValue, child) {
                  return Text(
                    '$animatedValue$suffix',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  );
                },
              ),
              
              const SizedBox(height: 6),
              
              // Label
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.white.withOpacity(0.7),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

  // ═══════════════════════════════════════════════════════════════
// 📊 SECCIÓN DE PROGRESO COMPLETA - VERSIÓN MEJORADA
// ═══════════════════════════════════════════════════════════════

Widget _buildProgressSection() {
  return Consumer<AuthProvider>(
    builder: (context, authProvider, child) {
      final user = authProvider.user!;
      final stats = user.stats;
      final hasData = stats.totalQuestions > 0;
      
      return TweenAnimationBuilder<double>(
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeOut,
        tween: Tween(begin: 0.0, end: 1.0),
        builder: (context, value, child) {
          return Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: Opacity(
              opacity: value.clamp(0.0, 1.0),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: hasData 
                      ? [Colors.black!, Colors.purple[700]!, Colors.deepPurple[800]!]
                      : [Colors.black, Colors.purple[800]!],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: hasData 
                        ? Colors.purple.withOpacity(0.4)
                        : Colors.grey.withOpacity(0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Encabezado mejorado
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            hasData ? Icons.trending_up : Icons.rocket_launch,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Progreso General',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              if (hasData)
                                Text(
                                  '${stats.totalQuestions} preguntas completadas',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.white.withOpacity(0.8),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // Contenido condicional
                    if (!hasData) ...[
                      _buildStartDiagnosticCard(),
                    ] else ...[
                      _buildProgressIndicator(stats),
                      const SizedBox(height: 24),
                      _buildSubjectProgressBars(stats),
                      const SizedBox(height: 24),
                      _buildStatsRow(stats),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

// ═══════════════════════════════════════════════════════════════
// 🚀 TARJETA DE INICIO (Sin datos)
// ═══════════════════════════════════════════════════════════════

Widget _buildStartDiagnosticCard() {
  return TweenAnimationBuilder<double>(
    duration: const Duration(milliseconds: 600),
    curve: Curves.easeOut,
    tween: Tween(begin: 0.0, end: 1.0),
    builder: (context, value, child) {
      return Transform.scale(
        scale: (0.95 + (0.05 * value)).clamp(0.0, 1.0),
        child: Opacity(
          opacity: value.clamp(0.0, 1.0),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withOpacity(0.3),
                width: 2,
              ),
            ),
            child: Column(
              children: [
                // Icono animado
                TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 1000),
                  curve: Curves.elasticOut,
                  tween: Tween(begin: 0.0, end: 1.0),
                  builder: (context, iconValue, child) {
                    return Transform.scale(
                      scale: iconValue.clamp(0.0, 1.0),
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.white.withOpacity(0.3),
                              blurRadius: 20,
                              spreadRadius: 5,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.rocket_launch,
                          size: 60,
                          color: Colors.white,
                        ),
                      ),
                    );
                  },
                ),
                
                const SizedBox(height: 24),
                
                const Text(
                  '¡Comienza tu viaje!',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                
                const SizedBox(height: 12),
                
                Text(
                  'Realiza tu primer diagnóstico para ver tu progreso aquí',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white.withOpacity(0.8),
                  ),
                  textAlign: TextAlign.center,
                ),
                
                const SizedBox(height: 24),
                
                // Botón mejorado
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const QuizScreen(
                          subject: 'diagnostico',
                          isDiagnostico: true,
                          questionCount: 30,
                          includeAllSubjects: true,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.play_arrow, size: 24),
                  label: const Text(
                    'Iniciar Diagnóstico',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.purple[700],
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 8,
                    shadowColor: Colors.white.withOpacity(0.5),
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
// 📊 INDICADOR DE PROGRESO CIRCULAR MEJORADO
// ═══════════════════════════════════════════════════════════════

Widget _buildProgressIndicator(UserStats stats) {
  final overallProgress = stats.totalQuestions > 0
      ? (stats.correctAnswers / stats.totalQuestions)
      : 0.0;

  return Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(0.1),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: Colors.white.withOpacity(0.2),
        width: 1,
      ),
    ),
    child: Column(
      children: [
        // Indicador circular animado
        TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 1500),
          curve: Curves.easeOutCubic,
          tween: Tween(begin: 0.0, end: overallProgress.clamp(0.0, 1.0)),
          builder: (context, value, child) {
            return Stack(
              alignment: Alignment.center,
              children: [
                // Círculo de fondo
                Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.1),
                  ),
                ),
                // Indicador circular
                SizedBox(
                  width: 140,
                  height: 140,
                  child: CircularProgressIndicator(
                    value: value.clamp(0.0, 1.0),
                    strokeWidth: 12,
                    backgroundColor: Colors.white.withOpacity(0.2),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _getAccuracyColor(stats.accuracy),
                    ),
                  ),
                ),
                // Contenido central
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TweenAnimationBuilder<double>(
                      duration: const Duration(milliseconds: 1500),
                      curve: Curves.easeOut,
                      tween: Tween(begin: 0.0, end: stats.accuracy),
                      builder: (context, animValue, child) {
                        return Text(
                          "${animValue.toInt()}%",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 36,
                            color: Colors.white,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 4),
                    Text(
                      StatsCalculator.getMasteryEmoji(stats.accuracy),
                      style: const TextStyle(fontSize: 24),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
        
        const SizedBox(height: 20),
        
        // Información adicional
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildMiniStat(
              icon: Icons.check_circle,
              label: 'Correctas',
              value: '${stats.correctAnswers}',
              color: Colors.green,
            ),
            Container(
              width: 1,
              height: 40,
              color: Colors.white.withOpacity(0.2),
            ),
            _buildMiniStat(
              icon: Icons.quiz,
              label: 'Total',
              value: '${stats.totalQuestions}',
              color: Colors.blue,
            ),
          ],
        ),
      ],
    ),
  );
}

Widget _buildMiniStat({
  required IconData icon,
  required String label,
  required String value,
  required Color color,
}) {
  return Column(
    children: [
      Icon(icon, color: color, size: 28),
      const SizedBox(height: 8),
      TweenAnimationBuilder<int>(
        duration: const Duration(milliseconds: 1000),
        curve: Curves.easeOut,
        tween: IntTween(begin: 0, end: int.tryParse(value) ?? 0),
        builder: (context, animValue, child) {
          return Text(
            '$animValue',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          );
        },
      ),
      Text(
        label,
        style: TextStyle(
          fontSize: 12,
          color: Colors.white.withOpacity(0.7),
        ),
      ),
    ],
  );
}

// ═══════════════════════════════════════════════════════════════
// 📚 BARRAS DE PROGRESO POR MATERIA MEJORADAS
// ═══════════════════════════════════════════════════════════════

Widget _buildSubjectProgressBars(UserStats stats) {
  final subjects = [
    {'name': 'Matemáticas', 'key': 'matemáticas', 'color': Colors.blue, 'icon': Icons.calculate},
    {'name': 'Lenguaje', 'key': 'lenguaje', 'color': Colors.green, 'icon': Icons.book},
    {'name': 'Ciencias', 'key': 'ciencias', 'color': Colors.cyan, 'icon': Icons.science},
    {'name': 'Sociales', 'key': 'sociales', 'color': Colors.orange, 'icon': Icons.public},
    {'name': 'Inglés', 'key': 'inglés', 'color': Colors.red, 'icon': Icons.language},
    {'name': 'Filosofía', 'key': 'filosofía', 'color': Colors.purple, 'icon': Icons.psychology},
  ];

  return Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(0.1),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: Colors.white.withOpacity(0.2),
        width: 1,
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.school, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            const Text(
              'Progreso por Materia',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ...subjects.asMap().entries.map((entry) {
          final index = entry.key;
          final subject = entry.value;
          final subjectStats = _getSubjectStats(subject['key'] as String, stats);
          final progress = subjectStats.totalQuestions > 0
              ? subjectStats.accuracy / 100.0
              : 0.0;

          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: _buildAnimatedSubjectBar(
              subject: subject['name'] as String,
              icon: subject['icon'] as IconData,
              progress: progress,
              accuracy: subjectStats.accuracy,
              questions: subjectStats.totalQuestions,
              color: subject['color'] as Color,
              delay: index * 100,
            ),
          );
        }).toList(),
      ],
    ),
  );
}

Widget _buildAnimatedSubjectBar({
  required String subject,
  required IconData icon,
  required double progress,
  required double accuracy,
  required int questions,
  required Color color,
  required int delay,
}) {
  return TweenAnimationBuilder<double>(
    duration: Duration(milliseconds: 800 + delay),
    curve: Curves.easeOut,
    tween: Tween(begin: 0.0, end: 1.0),
    builder: (context, value, child) {
      return Transform.translate(
        offset: Offset(20 * (1 - value), 0),
        child: Opacity(
          opacity: value.clamp(0.0, 1.0),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withOpacity(0.08),
                  Colors.white.withOpacity(0.12),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: color.withOpacity(0.3),
                width: 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(icon, color: color, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          subject,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        questions > 0
                            ? '${accuracy.toStringAsFixed(0)}%'
                            : 'Sin datos',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: color,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: TweenAnimationBuilder<double>(
                    duration: Duration(milliseconds: 1200 + delay),
                    curve: Curves.easeOutCubic,
                    tween: Tween(begin: 0.0, end: progress.clamp(0.0, 1.0)),
                    builder: (context, progressValue, child) {
                      return Stack(
                        children: [
                          Container(
                            height: 12,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          FractionallySizedBox(
                            widthFactor: progressValue.clamp(0.0, 1.0),
                            child: Container(
                              height: 12,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [color.withOpacity(0.7), color],
                                ),
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: [
                                  BoxShadow(
                                    color: color.withOpacity(0.5),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  questions > 0
                      ? '$questions preguntas • ${(progress * 100).toInt()}% completado'
                      : 'Aún no hay datos',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.6),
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
// 📈 FILA DE ESTADÍSTICAS MEJORADA
// ═══════════════════════════════════════════════════════════════

Widget _buildStatsRow(UserStats stats) {
  return Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withOpacity(0.08),
          Colors.white.withOpacity(0.12),
        ],
      ),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: Colors.white.withOpacity(0.2),
        width: 1,
      ),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildStatItem(
          label: 'Racha',
          value: stats.streak,
          icon: Icons.local_fire_department,
          color: Colors.orange,
          delay: 0,
        ),
        Container(
          width: 1,
          height: 60,
          color: Colors.white.withOpacity(0.2),
        ),
        _buildStatItem(
          label: 'Nivel',
          value: stats.level,
          icon: Icons.star,
          color: Colors.amber,
          delay: 200,
        ),
        Container(
          width: 1,
          height: 60,
          color: Colors.white.withOpacity(0.2),
        ),
        _buildStatItem(
          label: 'Puntos',
          value: stats.totalPoints,
          icon: Icons.emoji_events,
          color: Colors.purple,
          delay: 400,
        ),
      ],
    ),
  );
}

Widget _buildStatItem({
  required String label,
  required int value,
  required IconData icon,
  required Color color,
  required int delay,
}) {
  return TweenAnimationBuilder<double>(
    duration: Duration(milliseconds: 800 + delay),
    curve: Curves.easeOutBack,
    tween: Tween(begin: 0.0, end: 1.0),
    builder: (context, animValue, child) {
      return Transform.scale(
        scale: animValue.clamp(0.0, 1.0),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.3),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: 8),
            TweenAnimationBuilder<int>(
              duration: Duration(milliseconds: 1500 + delay),
              curve: Curves.easeOut,
              tween: IntTween(begin: 0, end: value),
              builder: (context, animatedValue, child) {
                return Text(
                  '$animatedValue',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 24,
                    color: Colors.white,
                  ),
                );
              },
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: Colors.white.withOpacity(0.7),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    },
  );
}

  Widget _buildQuickActions() {
  return TweenAnimationBuilder<double>(
    duration: const Duration(milliseconds: 600),
    curve: Curves.easeOut,
    tween: Tween(begin: 0.0, end: 1.0),
    builder: (context, value, child) {
      return Transform.translate(
        offset: Offset(0, 20 * (1 - value)),
        child: Opacity(
          opacity: value.clamp(0.0, 1.0),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.black54!,
                  Colors.purple[600]!,
                  Colors.deepPurple[800]!,
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.deepPurple.withOpacity(0.4),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Encabezado con icono
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.rocket_launch,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Acciones Rápidas',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 20),
                
                // Botones principales
                Row(
                  children: [
                    Expanded(
                      child: _buildAnimatedActionButton(
                        title: 'Simulacro Completo',
                        icon: Icons.quiz,
                        gradient: LinearGradient(
                          colors: [Colors.orange[600]!, Colors.red[600]!],
                        ),
                        onPressed: () => _startQuiz(
                          subject: 'simulacro',
                          isSimulacro: true,
                          questionCount: 150,
                          includeAllSubjects: true,
                        ),
                        delay: 0,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildAnimatedActionButton(
                        title: 'Práctica Rápida',
                        icon: Icons.flash_on,
                        gradient: LinearGradient(
                          colors: [Colors.amber[600]!, Colors.orange[600]!],
                        ),
                        onPressed: () => _startQuiz(
                          subject: 'Práctica Rápida',
                          questionCount: 30,
                          includeAllSubjects: true,
                        ),
                        delay: 100,
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 12),
                
                // Botón de materia (ancho completo)
                _buildAnimatedActionButton(
                  title: 'Practicar por Materia',
                  icon: Icons.school,
                  gradient: LinearGradient(
                    colors: [Colors.green[600]!, Colors.teal[600]!],
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const SubjectSelectionScreen(),
                      ),
                    );
                  },
                  isFullWidth: true,
                  delay: 200,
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
// 🎯 BOTÓN DE ACCIÓN ANIMADO
// ═══════════════════════════════════════════════════════════════

Widget _buildAnimatedActionButton({
  required String title,
  required IconData icon,
  required LinearGradient gradient,
  required VoidCallback onPressed,
  bool isFullWidth = false,
  int delay = 0,
}) {
  return TweenAnimationBuilder<double>(
    duration: Duration(milliseconds: 600 + delay),
    curve: Curves.easeOutBack,
    tween: Tween(begin: 0.0, end: 1.0),
    builder: (context, value, child) {
      return Transform.scale(
        scale: (0.9 + (0.1 * value)).clamp(0.0, 1.0),
        child: Opacity(
          opacity: value.clamp(0.0, 1.0),
          child: Container(
            width: isFullWidth ? double.infinity : null,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onPressed,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  decoration: BoxDecoration(
                    gradient: gradient,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: gradient.colors.first.withOpacity(0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, size: 32, color: Colors.white),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

// ═══════════════════════════════════════════════════════════════
// 📚 GRID DE MATERIAS MEJORADO
// ═══════════════════════════════════════════════════════════════

Widget _buildSubjectsGrid() {
  return Consumer<AuthProvider>(
    builder: (context, authProvider, child) {
      final user = authProvider.user!;
      final subjects = [
        {
          'name': 'Matemáticas',
          'key': 'matemáticas',
          'icon': Icons.calculate,
          'color': Colors.blue,
          'emoji': '📐'
        },
        {
          'name': 'Lenguaje',
          'key': 'lenguaje',
          'icon': Icons.book,
          'color': Colors.green,
          'emoji': '📚'
        },
        {
          'name': 'Ciencias',
          'key': 'ciencias',
          'icon': Icons.science,
          'color': Colors.cyan,
          'emoji': '🔬'
        },
        {
          'name': 'Sociales',
          'key': 'sociales',
          'icon': Icons.public,
          'color': Colors.orange,
          'emoji': '🌍'
        },
        {
          'name': 'Inglés',
          'key': 'inglés',
          'icon': Icons.language,
          'color': Colors.red,
          'emoji': '🇬🇧'
        },
        {
          'name': 'Filosofía',
          'key': 'filosofía',
          'icon': Icons.psychology,
          'color': Colors.purple,
          'emoji': '🧠'
        },
      ];

      return TweenAnimationBuilder<double>(
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOut,
        tween: Tween(begin: 0.0, end: 1.0),
        builder: (context, value, child) {
          return Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: Opacity(
              opacity: value.clamp(0.0, 1.0),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.black54!,
                  Colors.purple[600]!,
                  Colors.deepPurple[800]!,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.indigo.withOpacity(0.4),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Encabezado
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.library_books,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'Materias Disponibles',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 20),
                    
                    // Grid de materias
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: 0.95,
                      ),
                      itemCount: subjects.length,
                      itemBuilder: (context, index) {
                        final subject = subjects[index];
                        final stats = _getSubjectStats(
                          subject['key'] as String,
                          user.stats,
                        );

                        return _buildSubjectCard(
                          name: subject['name'] as String,
                          key: subject['key'] as String,
                          icon: subject['icon'] as IconData,
                          color: subject['color'] as Color,
                          emoji: subject['emoji'] as String,
                          stats: stats,
                          index: index,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

// ═══════════════════════════════════════════════════════════════
// 🎴 TARJETA DE MATERIA MEJORADA
// ═══════════════════════════════════════════════════════════════

Widget _buildSubjectCard({
  required String name,
  required String key,
  required IconData icon,
  required Color color,
  required String emoji,
  required UnifiedSubjectStats stats,
  required int index,
}) {
  final hasData = stats.totalQuestions > 0;

  return TweenAnimationBuilder<double>(
    duration: Duration(milliseconds: 400 + (index * 100)),
    curve: Curves.easeOutBack,
    tween: Tween(begin: 0.0, end: 1.0),
    builder: (context, value, child) {
      return Transform.scale(
        scale: value.clamp(0.0, 1.0),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _startQuiz(subject: key),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.black.withOpacity(0.15),
                    Colors.purple.withOpacity(0.08),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: color.withOpacity(0.4),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  // Emoji de fondo decorativo
                  Positioned(
                    right: -10,
                    bottom: -10,
                    child: Opacity(
                      opacity: 0.1,
                      child: Text(
                        emoji,
                        style: const TextStyle(fontSize: 80),
                      ),
                    ),
                  ),
                  
                  // Contenido principal
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Icono con efecto glow
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.2),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: color.withOpacity(0.4),
                                blurRadius: 16,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: Icon(
                            icon,
                            size: 50,
                            color: Colors.white,
                          ),
                        ),
                        
                        const SizedBox(height: 12),
                        
                        // Nombre de la materia
                        Text(
                          name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                            color: Colors.white,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        
                        const SizedBox(height: 12),
                        
                        // Estadísticas
                        if (hasData) ...[
                          // Badge de precisión
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: color.withOpacity(0.5),
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle,
                                  size: 18,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 6),
                                TweenAnimationBuilder<double>(
                                  duration: const Duration(milliseconds: 1000),
                                  curve: Curves.easeOut,
                                  tween: Tween(begin: 0.0, end: stats.accuracy),
                                  builder: (context, animValue, child) {
                                    return Text(
                                      '${animValue.toInt()}%',
                                      style: const TextStyle(
                                        fontSize: 18,
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          // Contador de preguntas
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.quiz,
                                size: 16,
                                color: Colors.white.withOpacity(0.7),
                              ),
                              const SizedBox(width: 4),
                              TweenAnimationBuilder<int>(
                                duration: const Duration(milliseconds: 1000),
                                curve: Curves.easeOut,
                                tween: IntTween(begin: 0, end: stats.totalQuestions),
                                builder: (context, animValue, child) {
                                  return Text(
                                    '$animValue preguntas',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.white.withOpacity(0.8),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ] else ...[
                          Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  size: 16,
                                  color: Colors.white.withOpacity(0.7),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Sin datos',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.white.withOpacity(0.7),
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  
                  // Indicador de "nuevo" o destacado (opcional)
                  if (!hasData)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amber,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          '¡Nuevo!',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

// ═══════════════════════════════════════════════════════════════
// 🧰 HELPERS Y UTILIDADES
// ═══════════════════════════════════════════════════════════════

UnifiedSubjectStats _getSubjectStats(String subjectKey, UserStats userStats) {
    // Intentar obtener con el key exacto
    var stats = userStats.subjectStats[subjectKey];
    
    if (stats != null) return stats;
    
    // Intentar variaciones del nombre
    final variations = [
      subjectKey,
      subjectKey.toLowerCase(),
      _normalizeSubjectName(subjectKey),
    ];
    
    for (final variation in variations) {
      stats = userStats.subjectStats[variation];
      if (stats != null) return stats;
    }
    
    // Retornar stats vacías
    return UnifiedSubjectStats.empty(subjectName: subjectKey);
  }

  String _normalizeSubjectName(String subject) {
    final normalized = subject.toLowerCase().trim();
    final mapping = {
      'matematicas': 'matemáticas',
      'ingles': 'inglés',
      'filosofia': 'filosofía',
      'lectura': 'lenguaje',
      'español': 'lenguaje',
    };
    return mapping[normalized] ?? normalized;
  }

  Color _getAccuracyColor(double accuracy) {
  if (accuracy >= 80) return Colors.greenAccent;
  if (accuracy >= 60) return Colors.amber;
  if (accuracy >= 40) return Colors.orange;
  return Colors.red;
}

  void _startQuiz({
    required String subject,
    bool isSimulacro = false,
    bool isDiagnostico = false,
    int questionCount = 30,
    bool includeAllSubjects = false,
  }) {
    print('🎯 Iniciando quiz:');
    print('   Subject: $subject');
    print('   Preguntas: $questionCount');
    print('   Simulacro: $isSimulacro');
    
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuizScreen(
          subject: subject,
          isSimulacro: isSimulacro,
          isDiagnostico: isDiagnostico,
          questionCount: questionCount,
          includeAllSubjects: includeAllSubjects,
        ),
      ),
    );
  }

  Widget _buildNoUserView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.person_outline,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 24),
            Text(
              'No hay sesión activa',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                Navigator.pushReplacementNamed(context, '/login');
              },
              child: const Text('Iniciar Sesión'),
            ),
          ],
        ),
      ),
    );
  }
}
