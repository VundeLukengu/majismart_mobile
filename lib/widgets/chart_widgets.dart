import 'dart:math';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

class TodayIntradayChart extends StatelessWidget {
  final List<FlSpot>? customSpots;
  final List<String>? bottomLabels;

  const TodayIntradayChart({super.key, this.customSpots, this.bottomLabels});

  @override
  Widget build(BuildContext context) {
    if (customSpots == null || customSpots!.isEmpty) {
      return const Center(
        child: Text(
          'Données de consommation indisponibles',
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
        ),
      );
    }

    final spots = customSpots!;
    double maxY = spots.map((s) => s.y).reduce(max);
    if (maxY <= 0) maxY = 1.0;
    maxY = (maxY * 1.2).ceilToDouble();

    final double minX = spots.first.x;
    final double maxX = spots.length > 1 ? spots.last.x : minX + 1;

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) => const FlLine(
            color: Color(0xFFF1F5F9),
            strokeWidth: 1,
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              getTitlesWidget: (value, meta) {
                return Text(
                  value.toStringAsFixed(1),
                  style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              interval: 1,
              getTitlesWidget: (value, meta) {
                int index = value.round();
                if ((value - index).abs() > 0.01) return const SizedBox.shrink();
                if (bottomLabels != null && bottomLabels!.isNotEmpty) {
                  if (index < 0 || index >= bottomLabels!.length) return const SizedBox.shrink();
                  final int step = bottomLabels!.length <= 5 ? 1 : (bottomLabels!.length / 4).ceil();
                  if (index == 0 || index == bottomLabels!.length - 1 || index % step == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        bottomLabels![index],
                        style: const TextStyle(fontSize: 9, color: AppTheme.textSecondary),
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                }
                if (index % 4 == 0) {
                  String label = index < 10 ? '0$index:00' : '$index:00';
                  return Text(
                    label,
                    style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        minX: minX,
        maxX: maxX,
        minY: 0,
        maxY: maxY,
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppTheme.primaryBlue,
            barWidth: 2.5,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(
                radius: 3.5,
                color: AppTheme.primaryBlue,
                strokeWidth: 1.5,
                strokeColor: Colors.white,
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              color: AppTheme.primaryBlue.withValues(alpha: 0.08),
            ),
          ),
        ],
      ),
    );
  }
}

class DailyBarChart extends StatelessWidget {
  final List<double>? dailyValues;
  final List<String>? dayLabels;

  const DailyBarChart({super.key, this.dailyValues, this.dayLabels});

  @override
  Widget build(BuildContext context) {
    if (dailyValues == null || dailyValues!.isEmpty) {
      return const Center(
        child: Text(
          'Aucun relevé disponible pour cette période',
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
        ),
      );
    }

    final values = dailyValues!;
    double maxY = values.reduce(max);
    if (maxY <= 0) maxY = 1.0;
    maxY = (maxY * 1.25);

    return BarChart(
      BarChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) => const FlLine(
            color: Color(0xFFF1F5F9),
            strokeWidth: 1,
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              getTitlesWidget: (value, meta) {
                return Text(
                  value.toStringAsFixed(1),
                  style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              getTitlesWidget: (value, meta) {
                int index = value.toInt();
                if (index < 0 || index >= values.length) return const SizedBox.shrink();
                
                String label = dayLabels != null && index < dayLabels!.length
                    ? dayLabels![index]
                    : '${index + 1}';

                if (values.length > 15 && index % 3 != 0 && index != values.length - 1) {
                  return const SizedBox.shrink();
                }

                return Text(
                  label,
                  style: const TextStyle(fontSize: 9, color: AppTheme.textSecondary),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        maxY: maxY,
        barGroups: List.generate(values.length, (index) {
          return BarChartGroupData(
            x: index,
            barRods: [
              BarChartRodData(
                toY: values[index],
                color: AppTheme.primaryBlue,
                width: values.length > 15 ? 5 : 12,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(3),
                  topRight: Radius.circular(3),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class WeeklyMiniBarChart extends StatelessWidget {
  final List<double>? weeklyValues;
  final List<String>? dayLabels;

  const WeeklyMiniBarChart({super.key, this.weeklyValues, this.dayLabels});

  @override
  Widget build(BuildContext context) {
    if (weeklyValues == null || weeklyValues!.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16.0),
        child: Center(
          child: Text(
            'Relevés récents indisponibles',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
          ),
        ),
      );
    }

    final values = weeklyValues!;
    final labels = dayLabels ?? List.generate(values.length, (i) => 'J-${values.length - i - 1}');
    double maxY = values.reduce(max);
    if (maxY <= 0) maxY = 1.0;
    maxY = maxY * 1.25;

    return Column(
      children: [
        SizedBox(
          height: 100,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              gridData: const FlGridData(show: false),
              titlesData: const FlTitlesData(show: false),
              borderData: FlBorderData(show: false),
              maxY: maxY,
              barGroups: List.generate(values.length, (index) {
                final isToday = index == values.length - 1;
                return BarChartGroupData(
                  x: index,
                  barRods: [
                    BarChartRodData(
                      toY: values[index],
                      color: isToday ? AppTheme.primaryBlue : const Color(0xFFC7DCF8),
                      width: 14,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(values.length, (index) {
            final isToday = index == values.length - 1;
            return Column(
              children: [
                Text(
                  values[index].toStringAsFixed(1),
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                    color: isToday ? AppTheme.primaryBlue : AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  labels[index],
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                    color: isToday ? AppTheme.primaryBlue : AppTheme.textSecondary,
                  ),
                ),
              ],
            );
          }),
        ),
      ],
    );
  }
}

class ForecastLineChart extends StatelessWidget {
  final List<FlSpot>? realSpots;
  final List<FlSpot>? forecastSpots;

  const ForecastLineChart({
    super.key,
    this.realSpots,
    this.forecastSpots,
  });

  @override
  Widget build(BuildContext context) {
    final hasReal = realSpots != null && realSpots!.isNotEmpty;
    final hasForecast = forecastSpots != null && forecastSpots!.isNotEmpty;

    if (!hasReal && !hasForecast) {
      return const Center(
        child: Text(
          'Données de prévision indisponibles',
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
        ),
      );
    }

    final allSpots = [...?realSpots, ...?forecastSpots];
    double maxY = allSpots.map((s) => s.y).reduce(max);
    if (maxY <= 0) maxY = 1.0;
    maxY = (maxY * 1.25);

    double maxX = allSpots.map((s) => s.x).reduce(max);
    if (maxX <= 0) maxX = 31.0;

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) => const FlLine(
            color: Color(0xFFF1F5F9),
            strokeWidth: 1,
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              getTitlesWidget: (value, meta) {
                return Text(
                  value.toStringAsFixed(1),
                  style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              getTitlesWidget: (value, meta) {
                int day = value.toInt();
                if (day == 1 || day % 5 == 0 || day == maxX.toInt()) {
                  String label = day < 10 ? '0$day' : '$day';
                  return Text(
                    label,
                    style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        minX: 1,
        maxX: maxX,
        minY: 0,
        maxY: maxY,
        lineBarsData: [
          if (hasReal)
            LineChartBarData(
              spots: realSpots!,
              isCurved: true,
              color: AppTheme.primaryBlue,
              barWidth: 3,
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(
                  radius: 3,
                  color: AppTheme.primaryBlue,
                  strokeWidth: 1,
                  strokeColor: Colors.white,
                ),
              ),
            ),
          if (hasForecast)
            LineChartBarData(
              spots: forecastSpots!,
              isCurved: true,
              color: const Color(0xFF0066FF),
              barWidth: 2.5,
              dashArray: [5, 5],
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(
                  radius: 4,
                  color: const Color(0xFF0066FF),
                  strokeWidth: 1.5,
                  strokeColor: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
