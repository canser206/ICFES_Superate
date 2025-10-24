// lib/widgets/xp_gain_animation.dart

import 'package:flutter/material.dart';
import 'dart:math' as math;

class XPGainAnimation extends StatefulWidget {
  final int xpGained;
  final int oldLevel;
  final int oldXP;
  final int newXP;
  final int newLevel;
  final VoidCallback onComplete;
  final int streak;

  const XPGainAnimation({
    Key? key,
    required this.xpGained,
    required this.oldLevel,
    required this.newLevel,
    required this.oldXP,
    required this.newXP,
    required this.streak,
    required this.onComplete,
  }) : super(key: key);

  @override
  State<XPGainAnimation> createState() => _XPGainAnimationState();
}

class _XPGainAnimationState extends State<XPGainAnimation>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late AnimationController _levelUpController;
  late AnimationController _particlesController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _slideAnimation;
  late Animation<double> _glowAnimation;

  bool _showLevelUp = false;

  @override
  void initState() {
    super.initState();

    // Validación de datos
    if (!_isValidData()) {
      // Si los datos no son válidos, completar inmediatamente
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.onComplete();
      });
      return;
    }

    _initAnimations();
    _startAnimationSequence();
  }

  bool _isValidData() {
    // Validar que los parámetros sean válidos
    if (widget.xpGained <= 0) return false;
    if (widget.oldLevel < 0 || widget.newLevel < 0) return false;
    if (widget.oldXP < 0 || widget.newXP < 0) return false;
    if (widget.newLevel < widget.oldLevel) return false;
    if (widget.newXP < widget.oldXP && widget.newLevel == widget.oldLevel) {
      return false;
    }
    return true;
  }

  void _initAnimations() {
    // Animación principal de XP
    _controller = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.elasticOut),
      ),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.4, curve: Curves.easeIn),
      ),
    );

    _slideAnimation = Tween<double>(begin: 150.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOutCubic),
      ),
    );

    _glowAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );

    // Animación de subida de nivel
    _levelUpController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    // Animación de partículas
    _particlesController = AnimationController(
      duration: const Duration(milliseconds: 3000),
      vsync: this,
    );
  }

  void _startAnimationSequence() {
    _controller.forward().then((_) {
      if (widget.newLevel > widget.oldLevel) {
        // Hay subida de nivel
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) {
            setState(() => _showLevelUp = true);
            _levelUpController.forward();
            _particlesController.forward();
          }
        });

        Future.delayed(const Duration(milliseconds: 2800), () {
          if (mounted) {
            widget.onComplete();
          }
        });
      } else {
        // Sin subida de nivel
        Future.delayed(const Duration(milliseconds: 800), () {
          if (mounted) {
            widget.onComplete();
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _levelUpController.dispose();
    _particlesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isValidData()) {
      return const SizedBox.shrink();
    }

    return Material(
      color: Colors.black87,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Partículas de fondo
          if (_showLevelUp) _buildBackgroundParticles(),

          // Animación de XP ganado
          if (!_showLevelUp) _buildXPGainAnimation(),

          // Animación de subida de nivel
          if (_showLevelUp) _buildLevelUpAnimation(),
        ],
      ),
    );
  }

  Widget _buildXPGainAnimation() {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _slideAnimation.value),
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: Opacity(
              opacity: _fadeAnimation.value,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 48,
                  vertical: 32,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.amber[400]!,
                      Colors.orange[600]!,
                      Colors.deepOrange[700]!,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.orange.withOpacity(0.6 * _glowAnimation.value),
                      blurRadius: 30 + (20 * _glowAnimation.value),
                      spreadRadius: 5 + (5 * _glowAnimation.value),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TweenAnimationBuilder<double>(
                      duration: const Duration(milliseconds: 500),
                      tween: Tween(begin: 0.0, end: 1.0),
                      curve: Curves.elasticOut,
                      builder: (context, value, child) {
                        return Transform.scale(
                          scale: value,
                          child: Transform.rotate(
                            angle: (1 - value) * math.pi * 2,
                            child: const Icon(
                              Icons.stars_rounded,
                              color: Colors.white,
                              size: 72,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    TweenAnimationBuilder<int>(
                      duration: const Duration(milliseconds: 1200),
                      tween: IntTween(begin: 0, end: widget.xpGained),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, child) {
                        return Text(
                          '+$value XP',
                          style: const TextStyle(
                            fontSize: 56,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 2,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _getXPMessage(),
                      style: const TextStyle(
                        fontSize: 20,
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (widget.streak > 1) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.local_fire_department,
                              color: Colors.white,
                              size: 20,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${widget.streak} días de racha',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLevelUpAnimation() {
    return AnimatedBuilder(
      animation: _levelUpController,
      builder: (context, child) {
        final scale = Curves.elasticOut.transform(_levelUpController.value);
        final fade = Curves.easeIn.transform(_levelUpController.value);

        return Transform.scale(
          scale: scale,
          child: Opacity(
            opacity: fade,
            child: Container(
              padding: const EdgeInsets.all(48),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.purple[400]!,
                    Colors.pink[500]!,
                    Colors.pink[700]!,
                  ],
                ),
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: Colors.purple.withOpacity(0.6),
                    blurRadius: 40,
                    spreadRadius: 10,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TweenAnimationBuilder<double>(
                    duration: const Duration(milliseconds: 800),
                    tween: Tween(begin: 0.0, end: 1.0),
                    curve: Curves.elasticOut,
                    builder: (context, value, child) {
                      return Transform.scale(
                        scale: value,
                        child: Transform.rotate(
                          angle: (1 - value) * math.pi * 2,
                          child: const Icon(
                            Icons.emoji_events_rounded,
                            color: Colors.amber,
                            size: 96,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    '¡NIVEL AUMENTADO!',
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Nivel ${widget.oldLevel}',
                        style: const TextStyle(
                          fontSize: 28,
                          color: Colors.white70,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 20),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white,
                        size: 36,
                      ),
                      const SizedBox(width: 20),
                      Text(
                        'Nivel ${widget.newLevel}',
                        style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _buildConfetti(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBackgroundParticles() {
    return AnimatedBuilder(
      animation: _particlesController,
      builder: (context, child) {
        return Stack(
          children: List.generate(30, (index) {
            final random = math.Random(index + 100);
            final startX = random.nextDouble() * MediaQuery.of(context).size.width;
            final startY = MediaQuery.of(context).size.height;
            final endY = -100.0;
            final currentY = startY + (endY - startY) * _particlesController.value;

            return Positioned(
              left: startX,
              top: currentY,
              child: Opacity(
                opacity: (1 - _particlesController.value) * 0.6,
                child: Icon(
                  Icons.star,
                  color: Colors.amber[300],
                  size: 20 + random.nextDouble() * 20,
                ),
              ),
            );
          }),
        );
      },
    );
  }

  Widget _buildConfetti() {
    return SizedBox(
      height: 120,
      width: 320,
      child: Stack(
        children: List.generate(25, (index) {
          return AnimatedBuilder(
            animation: _levelUpController,
            builder: (context, child) {
              final random = math.Random(index);
              final xOffset = (random.nextDouble() * 320 - 160) * _levelUpController.value;
              final yOffset = -150 * _levelUpController.value - (random.nextDouble() * 50);
              final rotation = _levelUpController.value * math.pi * (4 + random.nextDouble() * 2);
              final size = 8.0 + random.nextDouble() * 8;

              return Transform.translate(
                offset: Offset(xOffset, yOffset),
                child: Transform.rotate(
                  angle: rotation,
                  child: Opacity(
                    opacity: 1 - _levelUpController.value * 0.5,
                    child: Container(
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        color: Colors.primaries[index % Colors.primaries.length],
                        shape: random.nextBool() ? BoxShape.circle : BoxShape.rectangle,
                        borderRadius: random.nextBool()
                            ? null
                            : BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        }),
      ),
    );
  }

  String _getXPMessage() {
    if (widget.xpGained >= 50) return '¡Excelente trabajo!';
    if (widget.xpGained >= 30) return '¡Muy bien hecho!';
    if (widget.xpGained >= 20) return '¡Buen trabajo!';
    return '¡Sigue así!';
  }
}

// ═══════════════════════════════════════════════════════════════
// 🎯 BARRA DE PROGRESO DE NIVEL ANIMADA
// ═══════════════════════════════════════════════════════════════

class AnimatedLevelBar extends StatelessWidget {
  final int level;
  final int currentXP;
  final int xpForNextLevel;
  final double progress;

  const AnimatedLevelBar({
    Key? key,
    required this.level,
    required this.currentXP,
    required this.xpForNextLevel,
    required this.progress,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Validar datos
    final validProgress = progress.clamp(0.0, 1.0);
    final validXP = currentXP.clamp(0, xpForNextLevel);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.purple[100]!,
            Colors.blue[100]!,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.amber[400]!, Colors.orange[600]!],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.orange.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.military_tech,
                          color: Colors.white,
                          size: 20,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Nivel $level',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (validProgress > 0.8)
                    const Icon(Icons.trending_up, color: Colors.green, size: 28),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$validXP XP',
                    style: TextStyle(
                      color: Colors.grey[800],
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                  Text(
                    'de $xpForNextLevel XP',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 1500),
              curve: Curves.easeOutCubic,
              tween: Tween(begin: 0.0, end: validProgress),
              builder: (context, value, child) {
                return Stack(
                  children: [
                    Container(
                      height: 24,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    FractionallySizedBox(
                      widthFactor: value,
                      child: Container(
                        height: 24,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: _getProgressColors(value),
                          ),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: _getProgressColors(value).last.withOpacity(0.4),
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
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${(validProgress * 100).toInt()}% completado',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[700],
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                _getProgressMessage(validProgress),
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Color> _getProgressColors(double value) {
    if (value > 0.8) return [Colors.green[400]!, Colors.green[600]!];
    if (value > 0.5) return [Colors.orange[400]!, Colors.orange[600]!];
    return [Colors.blue[400]!, Colors.blue[600]!];
  }

  String _getProgressMessage(double value) {
    if (value > 0.9) return '¡Casi en el siguiente nivel!';
    if (value > 0.7) return 'Muy cerca del siguiente nivel';
    if (value > 0.5) return 'Ya superaste la mitad';
    if (value > 0.3) return 'Buen progreso';
    return 'Sigue adelante';
  }
}