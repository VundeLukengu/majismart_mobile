import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/consumption_model.dart';
import '../../models/prediction_model.dart';
import '../../services/client_service.dart';
import '../../widgets/chart_widgets.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/error_state_widget.dart';

class PredictionsScreen extends StatefulWidget {
  const PredictionsScreen({super.key});

  @override
  State<PredictionsScreen> createState() => _PredictionsScreenState();
}

class _PredictionsScreenState extends State<PredictionsScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  PredictionModel? _predictionData;

  @override
  void initState() {
    super.initState();
    _loadPrediction();
  }

  ConsumptionModel? _historyData;

  Future<void> _loadPrediction() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final prediction = await ClientService.getPrediction();
      ConsumptionModel? history;
      try {
        history = await ClientService.getHistory(limit: 30);
      } catch (_) {}

      setState(() {
        _predictionData = prediction;
        _historyData = history;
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
      return const LoadingIndicator(message: 'Chargement des prévisions IA...');
    }

    if (_errorMessage != null) {
      return ErrorStateWidget(
        errorMessage: _errorMessage!,
        onRetry: _loadPrediction,
      );
    }

    final hasPrediction = _predictionData != null && _predictionData!.predictions.isNotEmpty;
    final PredictionItem? predItem = hasPrediction ? _predictionData!.predictions.first : null;

    final double? predictedLiters = predItem?.resultat;

    return ValueListenableBuilder<WaterUnit>(
      valueListenable: globalUnitNotifier,
      builder: (context, currentUnit, child) {
        // Build real FlSpot for history and forecast graph
        List<FlSpot>? realSpots;
        List<FlSpot>? forecastSpots;

        if (_historyData != null && _historyData!.history.isNotEmpty) {
          realSpots = [];
          final histList = _historyData!.history.take(15).toList().reversed.toList();
          for (int i = 0; i < histList.length; i++) {
            final vol = currentUnit == WaterUnit.cubicMeters ? histList[i].volume / 1000 : histList[i].volume;
            realSpots.add(FlSpot((i + 1).toDouble(), vol));
          }

          if (predictedLiters != null && realSpots.isNotEmpty) {
            final lastReal = realSpots.last;
            final predVol = currentUnit == WaterUnit.cubicMeters ? predictedLiters / 1000 : predictedLiters;
            forecastSpots = [
              lastReal,
              FlSpot(lastReal.x + 5, predVol),
            ];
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
                        'Prévisions IA',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Résultats des traitements IA du serveur central',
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

              if (!hasPrediction)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(24.0),
                    child: Center(
                      child: Text(
                        'Aucune prédiction disponible pour le moment',
                        style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                      ),
                    ),
                  ),
                )
              else ...[
                // Top Forecast Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppTheme.cardBlueBg,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppTheme.primaryBlue.withValues(alpha: 0.15)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                            ),
                            child: const Icon(Icons.psychology_outlined, color: AppTheme.primaryBlue, size: 28),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'VOLUME PRÉDIT (BACKEND)',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.textSecondary,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  Formatters.formatVolume(predictedLiters!, unit: currentUnit),
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.primaryBlue,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Divider(color: Color(0xFFCBD5E1)),
                      const SizedBox(height: 12),

                      // 4 AI Metrics Grid (Model Name, Target Date, Peak Probability, Confidence)
                      Row(
                        children: [
                          _buildAiMetricPill(
                            title: 'Modèle IA',
                            value: predItem!.modele,
                            icon: Icons.memory,
                          ),
                          const SizedBox(width: 8),
                          _buildAiMetricPill(
                            title: 'Date cible',
                            value: predItem.targetDate.isNotEmpty
                                ? Formatters.formatDate(predItem.targetDate)
                                : 'Prochaine période',
                            icon: Icons.event,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _buildAiMetricPill(
                            title: 'Risque de pic',
                            value: '${predItem.probabilitePic.toStringAsFixed(1)} %',
                            icon: Icons.trending_up,
                          ),
                          const SizedBox(width: 8),
                          _buildAiMetricPill(
                            title: 'Confiance modèle',
                            value: '${predItem.confianceModele.toStringAsFixed(1)} %',
                            icon: Icons.verified,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Forecast Chart Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'COURBE D\'ÉVOLUTION PRÉVISIONNELLE (${Formatters.unitSymbol(unit: currentUnit)})',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 180,
                          child: ForecastLineChart(
                            realSpots: realSpots,
                            forecastSpots: forecastSpots,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAiMetricPill({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.primaryBlue, size: 16),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 9, color: AppTheme.textSecondary),
                  ),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
