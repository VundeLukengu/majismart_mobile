import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/consumption_model.dart';
import '../../services/client_service.dart';
import '../../widgets/chart_widgets.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/error_state_widget.dart';

class ConsumptionScreen extends StatefulWidget {
  const ConsumptionScreen({super.key});

  @override
  State<ConsumptionScreen> createState() => _ConsumptionScreenState();
}

class _ConsumptionScreenState extends State<ConsumptionScreen> {
  String _selectedFilter = 'Jour';
  bool _isLoading = true;
  String? _errorMessage;
  ConsumptionModel? _consumptionData;

  @override
  void initState() {
    super.initState();
    _loadConsumption();
  }

  Future<void> _loadConsumption() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = await ClientService.getHistory(limit: 365);
      setState(() {
        _consumptionData = data;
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
      return const LoadingIndicator(message: 'Chargement des données de consommation...');
    }

    if (_errorMessage != null) {
      return ErrorStateWidget(
        errorMessage: _errorMessage!,
        onRetry: _loadConsumption,
      );
    }

    final hasHistory = _consumptionData != null && _consumptionData!.history.isNotEmpty;

    // Build period-aware aggregated series (all values in Liters)
    final List<Map<String, dynamic>> periodSeries = [];
    if (hasHistory) {
      final parsed = _consumptionData!.history
          .map((item) => MapEntry(DateTime.tryParse(item.date), item))
          .where((e) => e.key != null)
          .toList()
        ..sort((a, b) => a.key!.compareTo(b.key!));

      if (_selectedFilter == 'Jour') {
        for (final entry in parsed) {
          final dt = entry.key!;
          periodSeries.add({
            'label': '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}',
            'volume': entry.value.volume,
          });
        }
      } else {
        final Map<String, double> grouped = {};
        final Map<String, String> labels = {};
        for (final entry in parsed) {
          final dt = entry.key!;
          late String key;
          late String label;
          if (_selectedFilter == 'Semaine') {
            final monday = dt.subtract(Duration(days: dt.weekday - 1));
            key = '${monday.year}-${monday.month.toString().padLeft(2, '0')}-${monday.day.toString().padLeft(2, '0')}';
            label = '${monday.day.toString().padLeft(2, '0')}/${monday.month.toString().padLeft(2, '0')}';
          } else if (_selectedFilter == 'Mois') {
            key = '${dt.year}-${dt.month.toString().padLeft(2, '0')}';
            label = '${dt.month.toString().padLeft(2, '0')}/${dt.year.toString().substring(2)}';
          } else {
            key = '${dt.year}';
            label = '${dt.year}';
          }
          grouped[key] = (grouped[key] ?? 0.0) + entry.value.volume;
          labels[key] = label;
        }
        final sortedKeys = grouped.keys.toList()..sort();
        for (final key in sortedKeys) {
          periodSeries.add({
            'label': labels[key]!,
            'volume': grouped[key]!,
          });
        }
      }
    }

    final bool hasSeries = periodSeries.isNotEmpty;
    final double? currentPeriodLiters = hasSeries ? (periodSeries.last['volume'] as double) : null;
    final double? previousPeriodLiters = periodSeries.length > 1
        ? (periodSeries[periodSeries.length - 2]['volume'] as double)
        : null;
    final double? avgPeriodLiters = hasSeries
        ? (_selectedFilter == 'Jour' && _consumptionData != null && _consumptionData!.averageVolume > 0
            ? _consumptionData!.averageVolume
            : periodSeries.fold<double>(0.0, (s, e) => s + (e['volume'] as double)) / periodSeries.length)
        : null;

    final String currentTitle = _selectedFilter == 'Jour'
        ? 'DERNIER RELEVÉ'
        : _selectedFilter == 'Semaine'
            ? 'DERNIÈRE SEMAINE'
            : _selectedFilter == 'Mois'
                ? 'DERNIER MOIS'
                : 'DERNIÈRE ANNÉE';
    final String avgTitle = _selectedFilter == 'Jour'
        ? 'MOYENNE QUOTIDIENNE'
        : _selectedFilter == 'Semaine'
            ? 'MOYENNE HEBDO.'
            : _selectedFilter == 'Mois'
                ? 'MOYENNE MENSUELLE'
                : 'MOYENNE ANNUELLE';
    final String prevCardTitle = _selectedFilter == 'Jour'
        ? 'Précédent'
        : _selectedFilter == 'Semaine'
            ? 'Semaine préc.'
            : _selectedFilter == 'Mois'
                ? 'Mois préc.'
                : 'Année préc.';

    return ValueListenableBuilder<WaterUnit>(
      valueListenable: globalUnitNotifier,
      builder: (context, currentUnit, child) {
        // Build real FlSpot list + labels for chart
        List<FlSpot>? chartSpots;
        List<String>? chartLabels;
        if (hasSeries) {
          chartSpots = [];
          chartLabels = [];
          final list = periodSeries.length > 15
              ? periodSeries.sublist(periodSeries.length - 15)
              : periodSeries;
          for (int i = 0; i < list.length; i++) {
            final rawVol = list[i]['volume'] as double;
            final vol = currentUnit == WaterUnit.cubicMeters ? rawVol / 1000 : rawVol;
            chartSpots.add(FlSpot(i.toDouble(), vol));
            chartLabels.add(list[i]['label'] as String);
          }
        }

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Screen Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Consommation',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Suivez votre consommation d\'eau en temps réel',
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

              // Segmented Period Filter Bar
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    _buildFilterItem('Jour', Icons.calendar_today_outlined, _selectedFilter == 'Jour'),
                    _buildFilterItem('Semaine', Icons.date_range_outlined, _selectedFilter == 'Semaine'),
                    _buildFilterItem('Mois', Icons.calendar_month_outlined, _selectedFilter == 'Mois'),
                    _buildFilterItem('Année', Icons.bar_chart_outlined, _selectedFilter == 'Année'),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Summary metric card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.cardBlueBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.primaryBlue.withValues(alpha: 0.15)),
                ),
                child: Row(
                  children: [
                    // Left Column: Current period
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            currentTitle,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            currentPeriodLiters != null
                                ? Formatters.formatVolume(currentPeriodLiters, unit: currentUnit)
                                : 'Indisponible',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryBlue,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Consommation enregistrée',
                            style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                          ),
                        ],
                      ),
                    ),
                    Container(height: 60, width: 1, color: const Color(0xFFCBD5E1)),
                    const SizedBox(width: 16),
                    // Right Column: Average
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            avgTitle,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            avgPeriodLiters != null
                                ? Formatters.formatVolume(avgPeriodLiters, unit: currentUnit)
                                : 'Indisponible',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryBlue,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Calculée sur les relevés',
                            style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Chart Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ÉVOLUTION DE LA CONSOMMATION (${Formatters.unitSymbol(unit: currentUnit)})',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 180,
                        child: TodayIntradayChart(
                          customSpots: chartSpots,
                          bottomLabels: chartLabels,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // COMPARAISON Section Title
              const Text(
                'RELEVÉS PRÉCÉDENTS',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 12),

              // Comparison Cards Row
              Row(
                children: [
                  _buildComparisonCard(
                    title: prevCardTitle,
                    volumeLiters: previousPeriodLiters,
                    icon: Icons.calendar_today_outlined,
                    iconBg: AppTheme.cardBlueBg,
                    iconColor: AppTheme.primaryBlue,
                    unit: currentUnit,
                  ),
                  const SizedBox(width: 10),
                  _buildComparisonCard(
                    title: 'Moyenne',
                    volumeLiters: avgPeriodLiters,
                    icon: Icons.date_range_outlined,
                    iconBg: AppTheme.successBg,
                    iconColor: AppTheme.successGreen,
                    unit: currentUnit,
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilterItem(String label, IconData icon, bool isSelected) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedFilter = label;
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

  Widget _buildComparisonCard({
    required String title,
    required double? volumeLiters,
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required WaterUnit unit,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: iconColor, size: 18),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
              maxLines: 2,
            ),
            const SizedBox(height: 4),
            Text(
              volumeLiters != null
                  ? Formatters.formatVolume(volumeLiters, unit: unit)
                  : 'Indisponible',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}
