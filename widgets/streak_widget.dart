// lib/widgets/streak_widget.dart

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class StreakWidget extends StatefulWidget {
  final int currentStreak;
  final int bestStreak;
  final DateTime? lastStudyDate;

  const StreakWidget({
    Key? key,
    required this.currentStreak,
    required this.bestStreak,
    this.lastStudyDate,
  }) : super(key: key);

  @override
  State<StreakWidget> createState() => _StreakWidgetState();
}

class _StreakWidgetState extends State<StreakWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isActiveToday = _isActiveToday();
    final hasStreak = widget.currentStreak > 0;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: hasStreak
              ? [Colors.orange[400]!, Colors.deepOrange[600]!, Colors.red[600]!]
              : [Colors.grey[300]!, Colors.grey[400]!, Colors.grey[500]!],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: hasStreak
                ? Colors.orange.withOpacity(0.5)
                : Colors.grey.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (hasStreak && isActiveToday)
                          AnimatedBuilder(
                            animation: _pulseAnimation,
                            builder: (context, child) {
                              return Transform.scale(
                                scale: _pulseAnimation.value,
                                child: Icon(
                                  Icons.local_fire_department,
                                  color: Colors.white,
                                  size: 40,
                                ),
                              );
                            },
                          )
                        else
                          Icon(
                            Icons.local_fire_department,
                            color: hasStreak ? Colors.white : Colors.grey[600],
                            size: 40,
                          ),
                        const SizedBox(width: 12),
                        Text(
                          'Racha',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: hasStreak ? Colors.white : Colors.grey[700],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TweenAnimationBuilder<int>(
                      duration: const Duration(milliseconds: 1000),
                      tween: IntTween(begin: 0, end: widget.currentStreak),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, child) {
                        return Text(
                          '$value',
                          style: TextStyle(
                            fontSize: 64,
                            fontWeight: FontWeight.bold,
                            color: hasStreak ? Colors.white : Colors.grey[600],
                            height: 1,
                            letterSpacing: -2,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.currentStreak == 1 ? "día" : "días",
                      style: TextStyle(
                        fontSize: 18,
                        color: hasStreak
                            ? Colors.white.withOpacity(0.9)
                            : Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isActiveToday ? Icons.check_circle : Icons.info_outline,
                            color: hasStreak ? Colors.white : Colors.grey[600],
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _getStatusMessage(isActiveToday),
                            style: TextStyle(
                              fontSize: 13,
                              color: hasStreak
                                  ? Colors.white.withOpacity(0.95)
                                  : Colors.grey[600],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              
              // Mejor racha
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.3),
                    width: 2,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.emoji_events_rounded,
                      color: hasStreak ? Colors.amber[300] : Colors.grey[600],
                      size: 40,
                    ),
                    const SizedBox(height: 8),
                    TweenAnimationBuilder<int>(
                      duration: const Duration(milliseconds: 1000),
                      tween: IntTween(begin: 0, end: widget.bestStreak),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, child) {
                        return Text(
                          '$value',
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                            color: hasStreak ? Colors.white : Colors.grey[600],
                          ),
                        );
                      },
                    ),
                    Text(
                      'Récord',
                      style: TextStyle(
                        fontSize: 13,
                        color: hasStreak
                            ? Colors.white.withOpacity(0.9)
                            : Colors.grey[600],
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 24),
          
          // Calendario semanal
          _buildWeekCalendar(),
          
          const SizedBox(height: 20),
          
          // Mensaje motivacional
          if (hasStreak)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withOpacity(0.3),
                  width: 1.5,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _getMotivationalIcon(widget.currentStreak),
                    color: Colors.white,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _getMotivationalMessage(widget.currentStreak),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.3),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.rocket_launch,
                    color: Colors.grey[700],
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '¡Estudia hoy y comienza tu racha!',
                      style: TextStyle(
                        color: Colors.grey[700],
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildWeekCalendar() {
    final today = DateTime.now();
    final days = List.generate(7, (index) {
      return today.subtract(Duration(days: 6 - index));
    });

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Actividad semanal',
                style: TextStyle(
                  color: widget.currentStreak > 0
                      ? Colors.white.withOpacity(0.9)
                      : Colors.grey[700],
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${_getActiveDaysInWeek(days)} de 7 días',
                style: TextStyle(
                  color: widget.currentStreak > 0
                      ? Colors.white.withOpacity(0.8)
                      : Colors.grey[600],
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: days.map((day) {
              final isToday = _isSameDay(day, today);
              final isActive = _isDayActive(day);

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Column(
                    children: [
                      Text(
                        DateFormat('EEE', 'es')
                            .format(day)
                            .substring(0, 1)
                            .toUpperCase(),
                        style: TextStyle(
                          color: widget.currentStreak > 0
                              ? Colors.white.withOpacity(0.8)
                              : Colors.grey[600],
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: isActive
                              ? Colors.white
                              : isToday
                                  ? Colors.white.withOpacity(0.4)
                                  : Colors.transparent,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isToday
                                ? Colors.white
                                : Colors.white.withOpacity(0.3),
                            width: isToday ? 2.5 : 2,
                          ),
                          boxShadow: isActive
                              ? [
                                  BoxShadow(
                                    color: Colors.white.withOpacity(0.4),
                                    blurRadius: 8,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : null,
                        ),
                        child: Center(
                          child: isActive
                              ? Icon(
                                  Icons.check_rounded,
                                  color: widget.currentStreak > 0
                                      ? Colors.orange[600]
                                      : Colors.grey[600],
                                  size: 26,
                                )
                              : Text(
                                  '${day.day}',
                                  style: TextStyle(
                                    color: widget.currentStreak > 0
                                        ? Colors.white
                                        : Colors.grey[600],
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  bool _isActiveToday() {
    if (widget.lastStudyDate == null) return false;
    final today = DateTime.now();
    return _isSameDay(widget.lastStudyDate!, today);
  }

  bool _isDayActive(DateTime day) {
    if (widget.lastStudyDate == null || widget.currentStreak == 0) {
      return false;
    }

    final today = DateTime.now();
    final normalizedToday = DateTime(today.year, today.month, today.day);
    final normalizedDay = DateTime(day.year, day.month, day.day);
    final normalizedLastStudy = DateTime(
      widget.lastStudyDate!.year,
      widget.lastStudyDate!.month,
      widget.lastStudyDate!.day,
    );

    // Calcular cuántos días atrás está 'day' desde hoy
    final daysDiff = normalizedToday.difference(normalizedDay).inDays;

    // Si el día está en el futuro, no está activo
    if (daysDiff < 0) return false;

    // Si el día es hoy, verificar si se estudió hoy
    if (daysDiff == 0) {
      return _isSameDay(widget.lastStudyDate!, today);
    }

    // Calcular cuántos días atrás está 'day' desde lastStudyDate
    final daysFromLastStudy = normalizedLastStudy.difference(normalizedDay).inDays;

    // El día está activo si:
    // 1. Está dentro del rango de la racha actual
    // 2. No está más lejos que la racha actual desde lastStudyDate
    return daysFromLastStudy >= 0 && daysFromLastStudy < widget.currentStreak;
  }

  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
        date1.month == date2.month &&
        date1.day == date2.day;
  }

  int _getActiveDaysInWeek(List<DateTime> days) {
    return days.where((day) => _isDayActive(day)).length;
  }

  String _getStatusMessage(bool isActiveToday) {
    if (isActiveToday) {
      return '¡Activo hoy! 🎉';
    } else if (widget.currentStreak > 0) {
      return '¡Estudia hoy para mantener tu racha!';
    } else {
      return 'Comienza tu racha hoy';
    }
  }

  String _getMotivationalMessage(int streak) {
    if (streak >= 100) {
      return '¡Increíble! 100 días de dedicación. ¡Eres una leyenda absoluta! 👑🔥';
    }
    if (streak >= 60) {
      return '¡2 meses consecutivos! Tu disciplina es inspiradora 🌟';
    }
    if (streak >= 30) {
      return '¡Un mes completo! Tu constancia es admirable 💎';
    }
    if (streak >= 21) {
      return '¡3 semanas! Ya es un hábito consolidado 🎯';
    }
    if (streak >= 14) {
      return '¡2 semanas seguidas! Imparable y enfocado 🚀';
    }
    if (streak >= 7) {
      return '¡Una semana completa! Excelente compromiso 💪';
    }
    if (streak >= 5) {
      return '¡5 días consecutivos! El momentum está de tu lado ⚡';
    }
    if (streak >= 3) {
      return '¡3 días seguidos! Estás construyendo un gran hábito 🔥';
    }
    if (streak >= 2) {
      return '¡Segundo día! El camino al éxito comienza así 🌱';
    }
    return '¡Primer día! Todo gran viaje comienza con un paso 🎯';
  }

  IconData _getMotivationalIcon(int streak) {
    if (streak >= 100) return Icons.diamond;
    if (streak >= 60) return Icons.stars_rounded;
    if (streak >= 30) return Icons.military_tech;
    if (streak >= 21) return Icons.workspace_premium;
    if (streak >= 14) return Icons.rocket_launch;
    if (streak >= 7) return Icons.emoji_events;
    if (streak >= 5) return Icons.flash_on;
    if (streak >= 3) return Icons.local_fire_department;
    if (streak >= 2) return Icons.trending_up;
    return Icons.celebration;
  }
}

// ═══════════════════════════════════════════════════════════════
// 🎯 WIDGET DE RACHA COMPACTO (para dashboard)
// ═══════════════════════════════════════════════════════════════

class CompactStreakWidget extends StatelessWidget {
  final int streak;
  final VoidCallback onTap;

  const CompactStreakWidget({
    Key? key,
    required this.streak,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final hasStreak = streak > 0;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: hasStreak
                ? [Colors.orange[400]!, Colors.deepOrange[600]!]
                : [Colors.grey[300]!, Colors.grey[400]!],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: hasStreak
                  ? Colors.orange.withOpacity(0.4)
                  : Colors.grey.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.25),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.local_fire_department,
                color: hasStreak ? Colors.white : Colors.grey[600],
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$streak ${streak == 1 ? "día" : "días"}',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: hasStreak ? Colors.white : Colors.grey[700],
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Racha actual',
                    style: TextStyle(
                      fontSize: 12,
                      color: hasStreak
                          ? Colors.white.withOpacity(0.9)
                          : Colors.grey[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.chevron_right_rounded,
                color: hasStreak ? Colors.white : Colors.grey[600],
                size: 24,
              ),
            ),
          ],
        ),
      ),
    );
  }
}