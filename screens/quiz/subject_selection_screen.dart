import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/quiz_provider.dart';
import '../../utils/theme.dart';
import '../../utils/stats_calculator.dart';
import '../../models/unified_stats.dart';
import '../quiz/quiz_screen.dart';

class SubjectSelectionScreen extends StatefulWidget {
  const SubjectSelectionScreen({Key? key}) : super(key: key);

  @override
  State<SubjectSelectionScreen> createState() => _SubjectSelectionScreenState();
}

class _SubjectSelectionScreenState extends State<SubjectSelectionScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedMode = 'practica';
  bool _isLoadingQuestions = false;

  final List<Map<String, dynamic>> _subjects = [
    {
      'name': 'Matemáticas',
      'key': 'matemáticas',
      'icon': Icons.calculate,
      'color': Colors.purple[600]!,
      'description': 'Álgebra, geometría, cálculo y más',
      'topics': ['Álgebra', 'Geometría', 'Trigonometría', 'Cálculo'],
    },
    {
      'name': 'Lenguaje',
      'key': 'lenguaje',
      'icon': Icons.book,
      'color': Colors.green[600]!,
      'description': 'Lectura crítica y comprensión',
      'topics': ['Lectura Crítica', 'Gramática', 'Literatura', 'Redacción'],
    },
    {
      'name': 'Ciencias',
      'key': 'ciencias',
      'icon': Icons.science,
      'color': Colors.blue[600]!,
      'description': 'Física, química y biología',
      'topics': ['Física', 'Química', 'Biología', 'Ecología'],
    },
    {
      'name': 'Sociales',
      'key': 'sociales',
      'icon': Icons.public,
      'color': Colors.orange[600]!,
      'description': 'Historia, geografía y cívica',
      'topics': ['Historia', 'Geografía', 'Política', 'Economía'],
    },
    {
      'name': 'Inglés',
      'key': 'inglés',
      'icon': Icons.language,
      'color': Colors.red[600]!,
      'description': 'Comprensión y gramática inglesa',
      'topics': ['Reading', 'Grammar', 'Vocabulary', 'Listening'],
    },
    {
      'name': 'Filosofía',
      'key': 'filosofía',
      'icon': Icons.psychology,
      'color': Colors.indigo[600]!,
      'description': 'Pensamiento crítico y ética',
      'topics': ['Ética', 'Lógica', 'Epistemología', 'Metafísica'],
    },
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {
          _selectedMode = ['practica', 'estudio', 'desafio'][_tabController.index];
        });
      }
    });
    _loadInitialQuestions();
  }

  Future<void> _loadInitialQuestions() async {
    setState(() => _isLoadingQuestions = true);
    
    final quizProvider = Provider.of<QuizProvider>(context, listen: false);
    
    try {
      // Intenta cargar o inicializar el provider
      // Ajusta esto según los métodos disponibles en tu QuizProvider
      if (quizProvider.questions.isEmpty) {
        print('⚠️ Provider sin preguntas iniciales');
      }
    } catch (e) {
      print('⚠️ Error al verificar preguntas iniciales: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoadingQuestions = false);
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              _buildAppBar(),
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    _buildModeSelector(),
                    _buildRecommendationBanner(),
                  ],
                ),
              ),
              _buildSubjectsGrid(),
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    const SizedBox(height: 24),
                    _buildQuickStats(),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          ),
          
          if (_isLoadingQuestions)
            Container(
              color: Colors.black.withOpacity(0.7),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.purple[400]!),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Cargando preguntas...',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 200,
      floating: false,
      pinned: true,
      backgroundColor: Colors.transparent,
      flexibleSpace: FlexibleSpaceBar(
        title: TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOut,
          tween: Tween(begin: 0.0, end: 1.0),
          builder: (context, value, child) {
            return Opacity(
              opacity: value,
              child: const Text(
                'Selecciona tu Materia',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
            );
          },
        ),
        background: TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeOut,
          tween: Tween(begin: 0.0, end: 1.0),
          builder: (context, value, child) {
            return Transform.scale(
              scale: 0.8 + (0.2 * value),
              child: Opacity(
                opacity: value,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.purple[600]!,
                        Colors.blue[700]!,
                      ],
                    ),
                  ),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.purple.withOpacity(0.5),
                            blurRadius: 30,
                            spreadRadius: 10,
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.school,
                        size: 80,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildModeSelector() {
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutBack,
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(4),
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
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicator: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.purple[600]!, Colors.blue[700]!],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.purple.withOpacity(0.5),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.grey[400],
                  labelStyle: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                  tabs: const [
                    Tab(
                      icon: Icon(Icons.play_circle_outline),
                      text: 'Práctica',
                    ),
                    Tab(
                      icon: Icon(Icons.book_outlined),
                      text: 'Estudio',
                    ),
                    Tab(
                      icon: Icon(Icons.emoji_events_outlined),
                      text: 'Desafío',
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

  Widget _buildRecommendationBanner() {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final user = authProvider.user;
        if (user == null || user.stats.totalQuestions == 0) {
          return TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOut,
            tween: Tween(begin: 0.0, end: 1.0),
            builder: (context, value, child) {
              return Transform.translate(
                offset: Offset(20 * (1 - value), 0),
                child: Opacity(
                  opacity: value,
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.blue[400]!, Colors.blue[600]!],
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
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.lightbulb,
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
                                '¡Comienza tu práctica!',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Selecciona una materia para empezar',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontSize: 13,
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

        final weakestSubject = _getWeakestSubject(user.stats.subjectStats);
        
        if (weakestSubject != null) {
          return TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOut,
            tween: Tween(begin: 0.0, end: 1.0),
            builder: (context, value, child) {
              return Transform.translate(
                offset: Offset(20 * (1 - value), 0),
                child: Opacity(
                  opacity: value,
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Colors.amber, Colors.orange],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.orange.withOpacity(0.4),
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
                            Icons.trending_up,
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
                                'Recomendación',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Practica ${weakestSubject['name']} para mejorar tu precisión',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward,
                          color: Colors.white.withOpacity(0.8),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildSubjectsGrid() {
    return Consumer2<AuthProvider, QuizProvider>(
      builder: (context, authProvider, quizProvider, child) {
        final user = authProvider.user;

        return SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 1.25,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final subject = _subjects[index];
                final stats = user != null
                    ? _getSubjectStats(subject['key'], user.stats.subjectStats)
                    : null;
                
                final hasQuestions = _hasQuestionsAvailable(quizProvider, subject['key']);

                return TweenAnimationBuilder<double>(
                  duration: Duration(milliseconds: 400 + (index * 50)),
                  curve: Curves.easeOutBack,
                  tween: Tween(begin: 0.0, end: 1.0),
                  builder: (context, value, child) {
                    return Transform.translate(
                      offset: Offset(20 * (1 - value), 0),
                      child: Opacity(
                        opacity: value,
                        child: _buildSubjectCard(subject, stats, hasQuestions),
                      ),
                    );
                  },
                );
              },
              childCount: _subjects.length,
            ),
          ),
        );
      },
    );
  }

  bool _hasQuestionsAvailable(QuizProvider quizProvider, String subjectKey) {
    if (quizProvider.questions.isEmpty) return true;
    
    return quizProvider.questions.any((q) => 
      q.subject.toLowerCase() == subjectKey.toLowerCase() ||
      _normalizeSubjectName(q.subject) == _normalizeSubjectName(subjectKey)
    );
  }

  Widget _buildSubjectCard(
    Map<String, dynamic> subject,
    UnifiedSubjectStats? stats,
    bool hasQuestions,
  ) {
    final isDisabled = !hasQuestions;
    
    return Hero(
      tag: 'subject_${subject['key']}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isDisabled ? null : () => _openSubjectDetail(subject, stats),
          borderRadius: BorderRadius.circular(24),
          child: Opacity(
            opacity: isDisabled ? 0.5 : 1.0,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.black,
                    subject['color'].withOpacity(0.3),
                  ],
                ),
                border: Border.all(
                  color: subject['color'].withOpacity(0.5),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: subject['color'].withOpacity(0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -20,
                    top: -20,
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: subject['color'].withOpacity(0.3),
                            blurRadius: 40,
                            spreadRadius: 20,
                          ),
                        ],
                      ),
                      child: Icon(
                        subject['icon'],
                        size: 100,
                        color: subject['color'].withOpacity(0.2),
                      ),
                    ),
                  ),

                  if (isDisabled)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.8),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Sin preguntas',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),

                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [subject['color'], subject['color'].withOpacity(0.7)],
                            ),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: subject['color'].withOpacity(0.6),
                                blurRadius: 16,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: Icon(
                            subject['icon'],
                            color: Colors.white,
                            size: 28,
                          ),
                        ),

                        const SizedBox(height: 12),

                        Text(
                          subject['name'],
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),

                        const SizedBox(height: 4),

                        Text(
                          subject['description'],
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[400],
                            height: 1.3,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),

                        const Spacer(),

                        if (stats != null && stats.totalQuestions > 0) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.2),
                                width: 0.5,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.bar_chart,
                                  size: 14,
                                  color: subject['color'],
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${stats.accuracy.toStringAsFixed(0)}%',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: subject['color'],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '•',
                                  style: TextStyle(color: Colors.grey[400]),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${stats.totalQuestions} Q',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ] else if (!isDisabled) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Colors.amber, Colors.orange],
                              ),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.orange.withOpacity(0.4),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(
                                  Icons.play_arrow,
                                  size: 14,
                                  color: Colors.white,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Comenzar',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickStats() {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final user = authProvider.user;
        if (user == null || user.stats.totalQuestions == 0) {
          return const SizedBox.shrink();
        }

        return TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOut,
          tween: Tween(begin: 0.0, end: 1.0),
          builder: (context, value, child) {
            return Transform.scale(
              scale: 0.8 + (0.2 * value),
              child: Opacity(
                opacity: value,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.black, Colors.purple[600]!.withOpacity(0.3)],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Colors.purple.withOpacity(0.5),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.purple.withOpacity(0.4),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tu Progreso Global',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildQuickStatItem(
                            icon: Icons.quiz,
                            label: 'Preguntas',
                            value: '${user.stats.totalQuestions}',
                            color: Colors.purple[400]!,
                            delay: 0,
                          ),
                          _buildQuickStatItem(
                            icon: Icons.check_circle,
                            label: 'Correctas',
                            value: '${user.stats.correctAnswers}',
                            color: Colors.green[400]!,
                            delay: 100,
                          ),
                          _buildQuickStatItem(
                            icon: Icons.trending_up,
                            label: 'Precisión',
                            value: '${user.stats.accuracy.toStringAsFixed(1)}%',
                            color: Colors.blue[400]!,
                            delay: 200,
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

  Widget _buildQuickStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required int delay,
  }) {
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 500 + delay),
      curve: Curves.easeOutBack,
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, animValue, child) {
        return Transform.scale(
          scale: animValue,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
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
              const SizedBox(height: 8),
              TweenAnimationBuilder<int>(
                duration: const Duration(milliseconds: 1000),
                tween: IntTween(
                  begin: 0,
                  end: int.tryParse(value.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
                ),
                builder: (context, intValue, child) {
                  return Text(
                    value.contains('%') ? '$intValue%' : '$intValue',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  );
                },
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[400],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _openSubjectDetail(
    Map<String, dynamic> subject,
    UnifiedSubjectStats? stats,
  ) {
    final quizProvider = Provider.of<QuizProvider>(context, listen: false);
    final hasQuestions = _hasQuestionsAvailable(quizProvider, subject['key']);
    
    if (!hasQuestions) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'No hay preguntas disponibles para ${subject['name']}',
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.orange[700],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildSubjectDetailSheet(subject, stats),
    );
  }

  Widget _buildSubjectDetailSheet(
    Map<String, dynamic> subject,
    UnifiedSubjectStats? stats,
  ) {
    return DraggableScrollableSheet(
      initialChildSize: 0.8,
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
            color: subject['color'].withOpacity(0.5),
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

            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    subject['color'].withOpacity(0.3),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [subject['color'], subject['color'].withOpacity(0.7)],
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: subject['color'].withOpacity(0.6),
                          blurRadius: 20,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                    child: Icon(
                      subject['icon'],
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          subject['name'],
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subject['description'],
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[400],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.all(20),
                children: [
                  if (stats != null && stats.totalQuestions > 0) ...[
                    _buildStatsSection(stats, subject['color']),
                    const SizedBox(height: 24),
                  ],

                  _buildTopicsSection(subject),
                  const SizedBox(height: 24),

                  _buildPracticeModes(subject),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsSection(UnifiedSubjectStats stats, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tus Estadísticas',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                color.withOpacity(0.3),
                color.withOpacity(0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: color.withOpacity(0.5),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.3),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatColumn(
                    'Precisión',
                    '${stats.accuracy.toStringAsFixed(1)}%',
                    color,
                  ),
                  _buildStatColumn(
                    'Preguntas',
                    '${stats.totalQuestions}',
                    color,
                  ),
                  _buildStatColumn(
                    'Racha',
                    '${stats.currentStreak}',
                    color,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 1500),
                curve: Curves.easeOutCubic,
                tween: Tween(begin: 0.0, end: stats.accuracy / 100),
                builder: (context, value, child) {
                  return Container(
                    height: 12,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: value,
                        backgroundColor: Colors.transparent,
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                        minHeight: 12,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              Text(
                StatsCalculator.getMasteryLevel(stats.accuracy),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatColumn(String label, String value, Color color) {
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOut,
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, animValue, child) {
        return Transform.scale(
          scale: animValue,
          child: Column(
            children: [
              TweenAnimationBuilder<int>(
                duration: const Duration(milliseconds: 1000),
                tween: IntTween(
                  begin: 0,
                  end: int.tryParse(value.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
                ),
                builder: (context, intValue, child) {
                  return Text(
                    value.contains('%') ? '$intValue%' : '$intValue',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  );
                },
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[400],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTopicsSection(Map<String, dynamic> subject) {
    final topics = subject['topics'] as List<String>;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Temas Disponibles',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: topics.asMap().entries.map((entry) {
            final index = entry.key;
            final topic = entry.value;
            return TweenAnimationBuilder<double>(
              duration: Duration(milliseconds: 300 + (index * 100)),
              curve: Curves.easeOut,
              tween: Tween(begin: 0.0, end: 1.0),
              builder: (context, value, child) {
                return Transform.scale(
                  scale: value,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: subject['color'].withOpacity(0.5),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle,
                          size: 16,
                          color: subject['color'],
                        ),
                        const SizedBox(width: 6),
                        Text(
                          topic,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildPracticeModes(Map<String, dynamic> subject) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Modos de Práctica',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        
        TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
          tween: Tween(begin: 0.0, end: 1.0),
          builder: (context, value, child) {
            return Transform.translate(
              offset: Offset(20 * (1 - value), 0),
              child: Opacity(
                opacity: value,
                child: _buildPracticeModeCard(
                  title: 'Práctica Rápida',
                  description: '15 preguntas en 10 minutos',
                  icon: Icons.flash_on,
                  color: Colors.amber,
                  onTap: () {
                    Navigator.pop(context);
                    _startQuiz(
                      subject: subject['key'],
                      questionCount: 15,
                    );
                  },
                ),
              ),
            );
          },
        ),
        
        const SizedBox(height: 12),
        
        TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOut,
          tween: Tween(begin: 0.0, end: 1.0),
          builder: (context, value, child) {
            return Transform.translate(
              offset: Offset(20 * (1 - value), 0),
              child: Opacity(
                opacity: value,
                child: _buildPracticeModeCard(
                  title: 'Práctica Estándar',
                  description: '30 preguntas sin límite de tiempo',
                  icon: Icons.school,
                  color: Colors.purple[600]!,
                  onTap: () {
                    Navigator.pop(context);
                    _startQuiz(
                      subject: subject['key'],
                      questionCount: 30,
                    );
                  },
                ),
              ),
            );
          },
        ),
        
        const SizedBox(height: 12),
        
        TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOut,
          tween: Tween(begin: 0.0, end: 1.0),
          builder: (context, value, child) {
            return Transform.translate(
              offset: Offset(20 * (1 - value), 0),
              child: Opacity(
                opacity: value,
                child: _buildPracticeModeCard(
                  title: 'Modo Desafío',
                  description: '50 preguntas de alta dificultad',
                  icon: Icons.emoji_events,
                  color: Colors.red[600]!,
                  onTap: () {
                    Navigator.pop(context);
                    _startQuiz(
                      subject: subject['key'],
                      questionCount: 50,
                    );
                  },
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildPracticeModeCard({
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                color.withOpacity(0.3),
                color.withOpacity(0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: color.withOpacity(0.5),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.3),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color, color.withOpacity(0.7)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: color.withOpacity(0.5),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Icon(
                  icon,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[400],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 18,
                color: color,
              ),
            ],
          ),
        ),
      ),
    );
  }

  UnifiedSubjectStats? _getSubjectStats(
    String subjectKey,
    Map<String, UnifiedSubjectStats> allStats,
  ) {
    return allStats[subjectKey] ?? 
           allStats[subjectKey.toLowerCase()] ?? 
           allStats[_normalizeSubjectName(subjectKey)];
  }

  String _normalizeSubjectName(String subject) {
    final normalized = subject.toLowerCase().trim();
    final mapping = {
      'matematicas': 'matemáticas',
      'ingles': 'inglés',
      'filosofia': 'filosofía',
      'lectura': 'lenguaje',
    };
    return mapping[normalized] ?? normalized;
  }

  Map<String, dynamic>? _getWeakestSubject(
    Map<String, UnifiedSubjectStats> allStats,
  ) {
    if (allStats.isEmpty) return null;

    String? weakestKey;
    double lowestAccuracy = 101.0;

    allStats.forEach((key, stats) {
      if (stats.totalQuestions >= 5 && stats.accuracy < lowestAccuracy) {
        lowestAccuracy = stats.accuracy;
        weakestKey = key;
      }
    });

    if (weakestKey == null) return null;

    final subjectData = _subjects.firstWhere(
      (s) => s['key'] == weakestKey || 
             s['key'].toLowerCase() == weakestKey!.toLowerCase(),
      orElse: () => _subjects.first,
    );

    return subjectData;
  }

  Future<void> _startQuiz({
    required String subject,
    int questionCount = 30,
  }) async {
    print('🎯 Iniciando quiz: $subject ($questionCount preguntas)');
    
    final quizProvider = Provider.of<QuizProvider>(context, listen: false);
    
    setState(() => _isLoadingQuestions = true);
    
    try {
      // Verificar si ya hay preguntas disponibles
      final availableQuestions = quizProvider.questions.where((q) =>
        q.subject.toLowerCase() == subject.toLowerCase() ||
        _normalizeSubjectName(q.subject) == _normalizeSubjectName(subject)
      ).toList();
      
      if (availableQuestions.isEmpty) {
        if (mounted) {
          setState(() => _isLoadingQuestions = false);
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.error_outline, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'No hay preguntas disponibles para $subject. Por favor, inicia desde el menú principal.',
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.red[700],
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              duration: const Duration(seconds: 4),
            ),
          );
        }
        return;
      }
      
      if (availableQuestions.length < questionCount) {
        print('⚠️ Solo hay ${availableQuestions.length} preguntas disponibles');
        
        if (mounted) {
          final shouldContinue = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              backgroundColor: Colors.grey[900],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.amber[400]),
                  const SizedBox(width: 12),
                  const Text(
                    'Preguntas limitadas',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
              content: Text(
                'Solo hay ${availableQuestions.length} preguntas disponibles para esta materia. ¿Deseas continuar?',
                style: const TextStyle(color: Colors.white70),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(
                    'Cancelar',
                    style: TextStyle(color: Colors.grey[400]),
                  ),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple[600],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('Continuar'),
                ),
              ],
            ),
          );
          
          if (shouldContinue != true) {
            setState(() => _isLoadingQuestions = false);
            return;
          }
          
          questionCount = availableQuestions.length;
        }
      }
      
      if (mounted) {
        setState(() => _isLoadingQuestions = false);
        
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => QuizScreen(
              subject: subject,
              isSimulacro: false,
              isDiagnostico: false,
              questionCount: questionCount,
              includeAllSubjects: false,
            ),
          ),
        );
      }
      
    } catch (e) {
      print('❌ Error al iniciar quiz: $e');
      
      if (mounted) {
        setState(() => _isLoadingQuestions = false);
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Error al iniciar quiz: ${e.toString()}',
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.red[700],
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }
}