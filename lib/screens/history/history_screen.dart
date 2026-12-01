import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/consumption_model.dart';
import '../../services/client_service.dart';
import '../../widgets/chart_widgets.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/error_state_widget.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _selectedPeriod = 'Mois';
  bool _isLoading = true;
  String? _errorMessage;
  ConsumptionModel? _historyData;
  int _selectedMonthIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = await ClientService.getHistory(limit: 365);
      setState(() {
        _historyData = data;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const LoadingIndicator(message: 'Chargement de l\'historique...');
    }

    if (_errorMessage != null) {
      return ErrorStateWidget(
        errorMessage: _errorMessage!,
        onRetry: _loadHistory,
      );
    }

    final hasHistory = _historyData != null && _historyData!.history.isNotEmpty;

    // Dynamic Aggregation by _selectedPeriod (Jour / Semaine / Mois / Année) from real history records
    final List<Map<String, dynamic>> periodAggregates = [];
    if (hasHistory) {
      final Map<String, List<ConsumptionHistoryItem>> groups = {};
      final monthNames = [
        '', 'Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin',
        'Juillet', 'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre'
      ];

      final sortedHistory = _historyData!.history
          .where((item) => DateTime.tryParse(item.date) != null)
          .toList()
        ..sort((a, b) => DateTime.parse(b.date).compareTo(DateTime.parse(a.date)));

      for (var item in sortedHistory) {
        final dt = DateTime.parse(item.date);
        late String key;
        if (_selectedPeriod == 'Jour') {
          key = '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
        } else if (_selectedPeriod == 'Semaine') {
          final monday = dt.subtract(Duration(days: dt.weekday - 1));
          key = '${monday.year}-${monday.month.toString().padLeft(2, '0')}-${monday.day.toString().padLeft(2, '0')}';
        } else if (_selectedPeriod == 'Mois') {
          key = '${dt.year}-${dt.month.toString().padLeft(2, '0')}';
        } else {
          key = '${dt.year}';
        }
        groups.putIfAbsent(key, () => []).add(item);
      }

      final sortedKeys = groups.keys.toList()..sort((a, b) => b.compareTo(a));

      for (var key in sortedKeys) {
        final items = groups[key]!;
        final firstDt = DateTime.parse(items.last.date);
        final lastDt = DateTime.parse(items.first.date);
        final totalLiters = items.fold<double>(0.0, (sum, i) => sum + i.volume);

        late String title;
        late String dateRange;
        if (_selectedPeriod == 'Jour') {
          title = '${firstDt.day.toString().padLeft(2, '0')} ${monthNames[firstDt.month]} ${firstDt.year}';
          dateRange = '${items.length} relevé${items.length > 1 ? 's' : ''}';
        } else if (_selectedPeriod == 'Semaine') {
          final monday = firstDt.subtract(Duration(days: firstDt.weekday - 1));
          final sunday = monday.add(const Duration(days: 6));
          title = 'Semaine du ${monday.day.toString().padLeft(2, '0')}/${monday.month.toString().padLeft(2, '0')}';
          dateRange = '${monday.day.toString().padLeft(2, '0')}/${monday.month.toString().padLeft(2, '0')} - ${sunday.day.toString().padLeft(2, '0')}/${sunday.month.toString().padLeft(2, '0')}';
        } else if (_selectedPeriod == 'Mois') {
          title = '${monthNames[firstDt.month]} ${firstDt.year}';
          dateRange = '${firstDt.day.toString().padLeft(2, '0')}/${firstDt.month.toString().padLeft(2, '0')} - ${lastDt.day.toString().padLeft(2, '0')}/${lastDt.month.toString().padLeft(2, '0')}';
        } else {
          title = 'Année ${firstDt.year}';
          dateRange = '${firstDt.day.toString().padLeft(2, '0')}/${firstDt.month.toString().padLeft(2, '0')} - ${lastDt.day.toString().padLeft(2, '0')}/${lastDt.month.toString().padLeft(2, '0')}';
        }

        periodAggregates.add({
          'key': key,
          'mois': title,
          'dates': dateRange,
          'volume_liters': totalLiters,
          'items': items,
        });
      }
    }

    final double totalConsumLiters = periodAggregates.fold(0.0, (sum, m) => sum + (m['volume_liters'] as double));
    final double avgPeriodLiters = periodAggregates.isNotEmpty ? totalConsumLiters / periodAggregates.length : 0.0;

    final String avgLabel = _selectedPeriod == 'Jour'
        ? 'Moyenne par jour'
        : _selectedPeriod == 'Semaine'
            ? 'Moyenne par semaine'
            : _selectedPeriod == 'Mois'
                ? 'Moyenne par mois civil'
                : 'Moyenne par année';
    final String groupTitle = _selectedPeriod == 'Jour'
        ? 'REGROUPEMENT PAR JOUR'
        : _selectedPeriod == 'Semaine'
            ? 'REGROUPEMENT PAR SEMAINE'
            : _selectedPeriod == 'Mois'
                ? 'REGROUPEMENT PAR MOIS'
                : 'REGROUPEMENT PAR ANNÉE';

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: ValueListenableBuilder<WaterUnit>(
        valueListenable: globalUnitNotifier,
        builder: (context, currentUnit, child) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Screen Title Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Historique',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Consultez l\'historique de vos consommations',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Period Selector
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    _buildPeriodPill('Jour', Icons.calendar_today_outlined),
                    _buildPeriodPill('Semaine', Icons.date_range_outlined),
                    _buildPeriodPill('Mois', Icons.calendar_month_outlined),
                    _buildPeriodPill('Année', Icons.bar_chart_outlined),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Summary Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppTheme.cardBlueBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.primaryBlue.withValues(alpha: 0.15)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'CUMUL HISTORIQUE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        // Total
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.water_drop, color: AppTheme.primaryBlue, size: 18),
                                  const SizedBox(width: 4),
                                  Text(
                                    Formatters.formatVolume(totalConsumLiters, unit: currentUnit),
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Consommation enregistrée',
                                style: TextStyle(fontSize: 10, color: AppTheme.textMuted),
                              ),
                            ],
                          ),
                        ),
                        Container(height: 40, width: 1, color: const Color(0xFFCBD5E1)),
                        const SizedBox(width: 8),
                        // Average
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                Formatters.formatVolume(avgPeriodLiters, unit: currentUnit),
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                avgLabel,
                                style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // HISTORIQUE MENSUEL Section Title
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    groupTitle,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                      letterSpacing: 0.5,
                    ),
                  ),
                  Text(
                    'Unité : ${Formatters.unitSymbol(unit: currentUnit)}',
                    style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (periodAggregates.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(24.0),
                    child: Center(
                      child: Text(
                        'Aucun historique de consommation disponible',
                        style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                      ),
                    ),
                  ),
                )
              else
                Card(
                  child: Column(
                    children: List.generate(periodAggregates.length, (index) {
                      final item = periodAggregates[index];
                      final isSelected = index == _selectedMonthIndex;

                      return Column(
                        children: [
                          ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: isSelected ? AppTheme.primaryBlue : AppTheme.cardBlueBg,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.calendar_month_outlined,
                                color: isSelected ? Colors.white : AppTheme.primaryBlue,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              item['mois'],
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              item['dates'],
                              style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  Formatters.formatVolume(item['volume_liters'], unit: currentUnit),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.primaryBlue,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  isSelected ? Icons.keyboard_arrow_up : Icons.chevron_right,
                                  color: AppTheme.textMuted,
                                ),
                              ],
                            ),
                            onTap: () {
                              setState(() {
                                _selectedMonthIndex = isSelected ? -1 : index;
                              });
                            },
                          ),
                          if (index < periodAggregates.length - 1 && !isSelected)
                            const Divider(height: 1, color: Color(0xFFF1F5F9)),
                        ],
                      );
                    }),
                  ),
                ),
              const SizedBox(height: 16),

              // Expanded Selected Period Detailed Bar Chart Card
              if (_selectedMonthIndex >= 0 && _selectedMonthIndex < periodAggregates.length) ...[
                Builder(builder: (context) {
                  final selItem = periodAggregates[_selectedMonthIndex];
                  final List<ConsumptionHistoryItem> items = selItem['items'];
                  final sortedItems = items.reversed.toList();

                  final dailyValues = sortedItems.map((i) => currentUnit == WaterUnit.cubicMeters ? i.volume / 1000 : i.volume).toList();
                  final dayLabels = sortedItems.map((i) {
                    final dt = DateTime.tryParse(i.date);
                    return dt != null ? '${dt.day}' : '';
                  }).toList();

                  final double maxVolLiters = items.map((i) => i.volume).reduce(max);
                  final double minVolLiters = items.map((i) => i.volume).reduce(min);

                  return Card(
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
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
                                      color: AppTheme.primaryBlue,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Icon(Icons.calendar_month, color: Colors.white, size: 20),
                                  ),
                                  const SizedBox(width: 12),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        selItem['mois'],
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        selItem['dates'],
                                        style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              Text(
                                Formatters.formatVolume(
                                  selItem['volume_liters'],
                                  unit: currentUnit,
                                ),
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.primaryBlue,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Divider(color: Color(0xFFF1F5F9)),
                          const SizedBox(height: 12),
                          Text(
                            'CONSOMMATION QUOTIDIENNE (${Formatters.unitSymbol(unit: currentUnit)})',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 180,
                            child: DailyBarChart(
                              dailyValues: dailyValues,
                              dayLabels: dayLabels,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Divider(color: Color(0xFFF1F5F9)),
                          const SizedBox(height: 12),
                          // 3 Detailed Metric Cards
                          Row(
                            children: [
                              _buildMiniMetricPill(
                                icon: Icons.water_drop,
                                value: Formatters.formatVolume(maxVolLiters, unit: currentUnit),
                                label: 'Consommation max.\n(un jour)',
                              ),
                              const SizedBox(width: 8),
                              _buildMiniMetricPill(
                                icon: Icons.water_drop_outlined,
                                value: Formatters.formatVolume(minVolLiters, unit: currentUnit),
                                label: 'Consommation min.\n(un jour)',
                              ),
                              const SizedBox(width: 8),
                              _buildMiniMetricPill(
                                icon: Icons.calendar_today,
                                value: '${items.length} relevés',
                                label: 'Nombre de jours\nenregistrés',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 24),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildPeriodPill(String label, IconData icon) {
    final isSelected = _selectedPeriod == label;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedPeriod = label;
            _selectedMonthIndex = 0;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.primaryBlue : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: isSelected ? Colors.white : AppTheme.textSecondary,
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? Colors.white : AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMiniMetricPill({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppTheme.cardBlueBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.primaryBlue, size: 20),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  Text(
                    label,
                    style: const TextStyle(fontSize: 8, color: AppTheme.textMuted),
                    maxLines: 2,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
