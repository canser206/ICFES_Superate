import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/quiz_provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/theme.dart';
import 'quiz_result_screen.dart';
import '../../widgets/xp_gain_animation.dart';
import '../achievements/achievements_screen.dart';
import '../../utils/xp_system.dart';
import 'package:icfes_app/models/quiz_result.dart';

class QuizScreen extends StatefulWidget {
  final String subject;
  final bool isSimulacro;
  final bool isDiagnostico;
  final int questionCount;
  final bool includeAllSubjects;

  const QuizScreen({
    Key? key,
    required this.subject,
    this.isSimulacro = false,
    this.isDiagnostico = false,
    this.questionCount = 30,
    this.includeAllSubjects = false,
  }) : super(key: key);

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> with TickerProviderStateMixin {
  int? selectedAnswer;
  bool isAnswering = false;
  int _currentQuestionIndex = 0;
  late AnimationController _fadeController;
  late AnimationController _scaleController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _initializeQuiz();
  }

  void _initializeAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeIn),
    );

    _scaleAnimation = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeOut),
    );

    _fadeController.forward();
    _scaleController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  Future<void> _initializeQuiz() async {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      
      final quizProvider = context.read<QuizProvider>();
      
      print('═══════════════════════════════════════');
      print('🎮 INICIANDO QUIZ');
      print('═══════════════════════════════════════');
      print('📚 Materia: ${widget.subject}');
      print('🔢 Preguntas: ${widget.questionCount}');
      
      try {
        quizProvider.startQuiz(
          widget.subject,
          questionCount: widget.questionCount,
        );
        print('✅ Quiz iniciado correctamente');
      } catch (e) {
        print('❌ Error: $e');
        _showErrorDialog('Error', 'No se pudo iniciar el quiz: $e');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => await _showExitDialog(),
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.deepPurple[700]!,
                Colors.blue[700]!,
                Colors.cyan[600]!,
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
          child: SafeArea(
            child: Consumer<QuizProvider>(
              builder: (context, quizProvider, child) {
                if (quizProvider.currentQuiz.isEmpty) {
                  return _buildLoadingView();
                }

                if (_currentQuestionIndex >= quizProvider.currentQuiz.length) {
                  return _buildCompletedView();
                }

                final question = quizProvider.currentQuiz[_currentQuestionIndex];

                return Column(
                  children: [
                    _buildModernAppBar(quizProvider),
                    _buildEnhancedProgressBar(quizProvider),
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.all(20),
                        child: FadeTransition(
                          opacity: _fadeAnimation,
                          child: ScaleTransition(
                            scale: _scaleAnimation,
                            child: Column(
                              children: [
                                _buildModernQuestionCard(question),
                                const SizedBox(height: 24),
                                _buildModernOptionsSection(question),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    _buildModernBottomBar(quizProvider),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // 📱 APP BAR MODERNO
  // ═══════════════════════════════════════════════════════════════
  Widget _buildModernAppBar(QuizProvider quizProvider) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        border: Border(
          bottom: BorderSide(
            color: Colors.white.withOpacity(0.2),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // Botón cerrar
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: () async {
                if (await _showExitDialog()) {
                  Navigator.pop(context);
                }
              },
            ),
          ),
          const SizedBox(width: 16),
          // Título
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getQuizTitle(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                Text(
                  'Pregunta ${_currentQuestionIndex + 1} de ${quizProvider.currentQuiz.length}',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          // Score
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.amber, Colors.orange],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.amber.withOpacity(0.5),
                  blurRadius: 12,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star, color: Colors.white, size: 20),
                const SizedBox(width: 6),
                Text(
                  '${quizProvider.score}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // 📊 BARRA DE PROGRESO MEJORADA
  // ═══════════════════════════════════════════════════════════════
  Widget _buildEnhancedProgressBar(QuizProvider quizProvider) {
    final progress = (_currentQuestionIndex + 1) / quizProvider.currentQuiz.length;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${(progress * 100).toInt()}% Completado',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.green.withOpacity(0.5),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.check_circle, color: Colors.white, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      '${quizProvider.score}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
              tween: Tween(begin: 0.0, end: progress),
              builder: (context, value, child) {
                return Stack(
                  children: [
                    Container(
                      height: 12,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    FractionallySizedBox(
                      widthFactor: value,
                      child: Container(
                        height: 12,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.amber, Colors.orange, Colors.pink],
                          ),
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.amber.withOpacity(0.5),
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
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // ❓ TARJETA DE PREGUNTA MODERNA
  // ═══════════════════════════════════════════════════════════════
  Widget _buildModernQuestionCard(dynamic question) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white,
            Colors.blue.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.purple[600]!, Colors.blue[600]!],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.purple.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.help_outline, color: Colors.white, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      'Pregunta ${_currentQuestionIndex + 1}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (question.difficulty != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _getDifficultyColor(question.difficulty).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _getDifficultyColor(question.difficulty).withOpacity(0.5),
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _getDifficultyIcon(question.difficulty),
                        size: 16,
                        color: _getDifficultyColor(question.difficulty),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _getDifficultyText(question.difficulty),
                        style: TextStyle(
                          color: _getDifficultyColor(question.difficulty),
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            question.question ?? question.text ?? '',
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w600,
              height: 1.5,
              color: Colors.black87,
            ),
          ),
          if (question.topic != null && question.topic!.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.label, size: 16, color: Colors.blue[700]),
                  const SizedBox(width: 8),
                  Text(
                    question.topic!,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.blue[700],
                      fontWeight: FontWeight.w600,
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

  // Continuará en la Parte 2...
  
  String _getQuizTitle() {
    if (widget.isDiagnostico) return 'Diagnóstico';
    if (widget.isSimulacro) return 'Simulacro Completo';
    return widget.subject[0].toUpperCase() + widget.subject.substring(1);
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'fácil':
      case 'facil':
        return Colors.green;
      case 'medio':
        return Colors.orange;
      case 'difícil':
      case 'dificil':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getDifficultyIcon(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'fácil':
      case 'facil':
        return Icons.sentiment_satisfied;
      case 'medio':
        return Icons.sentiment_neutral;
      case 'difícil':
      case 'dificil':
        return Icons.sentiment_very_dissatisfied;
      default:
        return Icons.help_outline;
    }
  }

  String _getDifficultyText(String difficulty) {
    return difficulty[0].toUpperCase() + difficulty.substring(1);
  }
// ═══════════════════════════════════════════════════════════════
  // 📝 SECCIÓN DE OPCIONES MODERNA
  // ═══════════════════════════════════════════════════════════════
  Widget _buildModernOptionsSection(dynamic question) {
    if (question.options == null || question.options.isEmpty) {
      return Center(
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Text('No hay opciones disponibles'),
        ),
      );
    }

    return Column(
      children: List.generate(
        question.options.length,
        (index) => _buildModernOptionCard(index, question.options[index]),
      ),
    );
  }

  Widget _buildModernOptionCard(int index, String option) {
    final isSelected = selectedAnswer == index;
    const letters = ['A', 'B', 'C', 'D', 'E', 'F'];
    final letter = index < letters.length ? letters[index] : '${index + 1}';

    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 300 + (index * 50)),
      curve: Curves.easeOutBack,
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(20 * (1 - value), 0),
          child: Opacity(
            opacity: value,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: isAnswering ? null : () {
                    setState(() {
                      selectedAnswer = index;
                    });
                    // Vibración suave al seleccionar
                    _scaleController.reset();
                    _scaleController.forward();
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: isSelected
                          ? LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Colors.purple[600]!,
                                Colors.blue[600]!,
                              ],
                            )
                          : null,
                      color: isSelected ? null : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected
                            ? Colors.transparent
                            : Colors.grey[300]!,
                        width: isSelected ? 0 : 2,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: Colors.purple.withOpacity(0.4),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ]
                          : [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                    ),
                    child: Row(
                      children: [
                        // Letra
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            gradient: isSelected
                                ? LinearGradient(
                                    colors: [Colors.amber, Colors.orange],
                                  )
                                : null,
                            color: isSelected ? null : Colors.grey[200],
                            shape: BoxShape.circle,
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: Colors.amber.withOpacity(0.5),
                                      blurRadius: 12,
                                      spreadRadius: 2,
                                    ),
                                  ]
                                : null,
                          ),
                          child: Center(
                            child: Text(
                              letter,
                              style: TextStyle(
                                color: isSelected ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.bold,
                                fontSize: 20,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        // Texto de la opción
                        Expanded(
                          child: Text(
                            option,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                              color: isSelected ? Colors.white : Colors.black87,
                              height: 1.4,
                            ),
                          ),
                        ),
                        // Check icon
                        if (isSelected) ...[
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.3),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                        ],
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
  // 🔘 BARRA INFERIOR MODERNA
  // ═══════════════════════════════════════════════════════════════
  Widget _buildModernBottomBar(QuizProvider quizProvider) {
    final isLastQuestion = _currentQuestionIndex >= quizProvider.currentQuiz.length - 1;
    final canProceed = selectedAnswer != null;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withOpacity(0.0),
            Colors.white.withOpacity(0.15),
          ],
        ),
        border: Border(
          top: BorderSide(
            color: Colors.white.withOpacity(0.2),
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        child: Row(
          children: [
            // Botón Anterior
            if (_currentQuestionIndex > 0) ...[
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: IconButton(
                  onPressed: isAnswering ? null : _previousQuestion,
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  iconSize: 28,
                ),
              ),
              const SizedBox(width: 12),
            ],
            
            // Botón Siguiente/Finalizar
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                child: ElevatedButton(
                  onPressed: (canProceed && !isAnswering)
                      ? () => _submitAnswer(quizProvider, isLastQuestion)
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.white.withOpacity(0.1),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ).copyWith(
                    backgroundColor: MaterialStateProperty.resolveWith((states) {
                      if (states.contains(MaterialState.disabled)) {
                        return Colors.white.withOpacity(0.1);
                      }
                      return null;
                    }),
                  ),
                  child: Container(
                    decoration: canProceed
                        ? BoxDecoration(
                            gradient: LinearGradient(
                              colors: isLastQuestion
                                  ? [Colors.green[600]!, Colors.teal[600]!]
                                  : [Colors.amber, Colors.orange],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: (isLastQuestion ? Colors.green : Colors.amber)
                                    .withOpacity(0.5),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          )
                        : null,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isLastQuestion ? Icons.check_circle : Icons.arrow_forward,
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          isLastQuestion ? 'Finalizar Quiz' : 'Siguiente Pregunta',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 17,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // 🎯 VISTAS AUXILIARES
  // ═══════════════════════════════════════════════════════════════
  
  Widget _buildLoadingView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              strokeWidth: 3,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Cargando preguntas...',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Preparando tu quiz',
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withOpacity(0.8),
            ),
          ),
        ],
      ),
    );
  }

 Widget _buildCompletedView() {
  return Center(
    child: Container(
      margin: const EdgeInsets.all(24),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ✅ Ícono central con gradiente circular
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.green[400]!, Colors.teal[600]!],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.green.withOpacity(0.4),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: const Icon(
              Icons.check_circle_outline,
              size: 80,
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 24),
          const Text(
            '¡Quiz Completado!',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Has terminado todas las preguntas',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),

          // ✅ Botón con gradiente corregido
          ElevatedButton(
            onPressed: _finishQuiz,
            style: ElevatedButton.styleFrom(
              padding: EdgeInsets.zero, // muy importante
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
            ),
            child: Ink(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.purple[600]!, Colors.blue[600]!],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.assessment, size: 24, color: Colors.white),
                    SizedBox(width: 12),
                    Text(
                      'Ver Resultados',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}


  // ═══════════════════════════════════════════════════════════════
  // 🎯 LÓGICA DE NAVEGACIÓN Y PROCESAMIENTO
  // ═══════════════════════════════════════════════════════════════
  
  void _previousQuestion() {
    if (_currentQuestionIndex > 0) {
      setState(() {
        _currentQuestionIndex--;
        selectedAnswer = null;
      });
      _fadeController.reset();
      _fadeController.forward();
    }
  }

  Future<void> _submitAnswer(QuizProvider quizProvider, bool isLastQuestion) async {
    if (selectedAnswer == null) return;

    setState(() {
      isAnswering = true;
    });

    try {
      quizProvider.answerQuestion(selectedAnswer!);
      await Future.delayed(const Duration(milliseconds: 300));

      if (isLastQuestion) {
        await _finishQuiz();
      } else {
        if (mounted) {
          setState(() {
            _currentQuestionIndex++;
            selectedAnswer = null;
            isAnswering = false;
          });
          _fadeController.reset();
          _fadeController.forward();
        }
      }
    } catch (e) {
      print('❌ Error: $e');
      if (mounted) {
        setState(() {
          isAnswering = false;
        });
       _showErrorDialog('Error', 'Error al procesar respuesta');
      }
    }
  }

Future<void> _finishQuiz() async {
  final quizProvider = context.read<QuizProvider>();
  final authProvider = context.read<AuthProvider>();

  // ═══════════════════════════════════════
  // 🎨 MOSTRAR DIÁLOGO DE CARGA
  // ═══════════════════════════════════════
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => WillPopScope(
      onWillPop: () async => false,
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(32),
          margin: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.purple[600]!, Colors.blue[600]!],
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.purple.withOpacity(0.5),
                blurRadius: 30,
                offset: const Offset(0, 15),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                strokeWidth: 3,
              ),
              const SizedBox(height: 24),
              const Text(
                'Procesando resultados...',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Calculando tu puntaje y actualizando estadísticas',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  try {
    // ═══════════════════════════════════════
    // 📊 FINALIZAR QUIZ Y ACTUALIZAR STATS
    // ═══════════════════════════════════════
    // IMPORTANTE: getQuizResult() ya actualiza las estadísticas
    // internamente, NO es necesario hacer nada más aquí
    
    print('🎯 Finalizando quiz desde UI...');
    
    final result = await quizProvider.getQuizResult(authProvider);

    if (!mounted) return;

    // Cerrar diálogo de carga
    Navigator.pop(context);

    // ═══════════════════════════════════════
    // ✅ VALIDAR RESULTADO
    // ═══════════════════════════════════════
    if (result == null) {
      throw Exception('No se pudo generar el resultado del quiz');
    }

    print('✅ Resultado obtenido exitosamente');
    print('   Score: ${result.score}/${result.totalQuestions}');
    print('   Accuracy: ${result.accuracy.toStringAsFixed(1)}%');

    // ═══════════════════════════════════════
    // 🎉 MOSTRAR ANIMACIÓN DE XP
    // ═══════════════════════════════════════
    // Opcional: Mostrar animación celebratoria con info de progreso
    await _showXPAnimation(context, result, authProvider);

    if (!mounted) return;

    // ═══════════════════════════════════════
    // 🧭 NAVEGAR A RESULTADOS
    // ═══════════════════════════════════════
    // IMPORTANTE: QuizResultScreen solo MUESTRA los datos
    // NO debe actualizar estadísticas
    
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => QuizResultScreen(
          result: result,
          // ✅ Las estadísticas ya están actualizadas en authProvider
          // QuizResultScreen las leerá directamente del provider
        ),
      ),
    );

    print('✅ Navegación a resultados completada');

  } catch (e, stackTrace) {
    print('');
    print('❌ Error en _finishQuiz:');
    print('   Error: $e');
    print('   StackTrace: $stackTrace');
    print('');

    if (mounted) {
      // Cerrar diálogo de carga si está abierto
      Navigator.pop(context);
      
      // Mostrar error al usuario
      _showErrorDialog(
        'Error al finalizar el quiz',
        'No se pudieron guardar los resultados. Por favor intenta de nuevo.\n\nDetalle: $e',
      );
    }
  }
}
Future<void> _showXPAnimation(
  BuildContext context,
  QuizResult result,
  AuthProvider authProvider,
) async {
  // ✅ Leer estadísticas actualizadas del provider
  final user = authProvider.currentUser;
  if (user == null) return;

 final currentLevel = XPSystem.calculateLevel(user.totalXP ?? 0);
  final xpForCurrentLevel = XPSystem.xpForLevel(currentLevel);
  final xpForNextLevel = XPSystem.xpForLevel(currentLevel + 1);
  final xpProgress = (user.totalXP ?? 0) - xpForCurrentLevel;
  final xpNeeded = xpForNextLevel - xpForCurrentLevel;
  
  // Calcular XP ganado en este quiz
  final baseXP = result.score * 10;
  var bonusXP = 0;
  
  if (result.accuracy >= 90) {
    bonusXP = 50;
  } else if (result.accuracy >= 80) {
    bonusXP = 30;
  } else if (result.accuracy >= 70) {
    bonusXP = 15;
  }
  
  final totalXPEarned = baseXP + bonusXP;

  await showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.purple[700]!,
              Colors.blue[700]!,
              Colors.cyan[600]!,
            ],
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.purple.withOpacity(0.5),
              blurRadius: 30,
              offset: const Offset(0, 15),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icono de estrella
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.star,
                size: 60,
                color: Colors.amber,
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Título
            const Text(
              '¡Quiz Completado!',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Score
            Text(
              '${result.score}/${result.totalQuestions}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 48,
                fontWeight: FontWeight.bold,
              ),
            ),
            
            Text(
              '${result.accuracy.toStringAsFixed(1)}% correcto',
              style: TextStyle(
                color: Colors.white.withOpacity(0.9),
                fontSize: 18,
              ),
            ),
            
            const SizedBox(height: 24),
            
            // XP ganado
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.bolt,
                        color: Colors.amber,
                        size: 32,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '+$totalXPEarned XP',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  
                  if (bonusXP > 0) ...[
                    const SizedBox(height: 8),
                    Text(
                      '(Base: $baseXP + Bonus: $bonusXP)',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Nivel y progreso
            Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.emoji_events,
                      color: Colors.amber,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Nivel $currentLevel',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 12),
                
                // Barra de progreso de XP
                Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: xpProgress / xpNeeded,
                        backgroundColor: Colors.white.withOpacity(0.3),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Colors.amber,
                        ),
                        minHeight: 8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$xpProgress / $xpNeeded XP para nivel ${currentLevel + 1}',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            
            // Racha (si está activa)
            if (user.stats.streak > 0) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.orange,
                    width: 2,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.local_fire_department,
                      color: Colors.orange,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Racha: ${user.stats.streak} día${user.stats.streak == 1 ? '' : 's'}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            
            const SizedBox(height: 24),
            
            // Botón continuar
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.purple[700],
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Ver Resultados',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}


  void _showLevelUpNotification(BuildContext context, int oldLevel, int newLevel) {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: Colors.amber,
                    shape: BoxShape.circle,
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
                        '¡NIVEL AUMENTADO!',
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
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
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
    });
  }

  // ═══════════════════════════════════════════════════════════════
  // 🛠️ DIÁLOGOS
  // ═══════════════════════════════════════════════════════════════
  
  Future<bool> _showExitDialog() async {
    return await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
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
              child: const Icon(Icons.warning_amber, color: Colors.red, size: 28),
            ),
            const SizedBox(width: 12),
            const Text('¿Salir del quiz?'),
          ],
        ),
        content: const Text(
          'Si sales ahora, perderás todo tu progreso. ¿Estás seguro?',
          style: TextStyle(fontSize: 15),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancelar',
              style: TextStyle(color: Colors.grey[600], fontSize: 16),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text(
              'Salir',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    ) ?? false;
  }

  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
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
              child: const Icon(Icons.error_outline, color: Colors.red, size: 28),
            ),
            const SizedBox(width: 12),
            const Text('Error'),
          ],
        ),
        content: Text(message, style: const TextStyle(fontSize: 15)),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text(
              'Entendido',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}