import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/summary_model.dart';
import '../../models/user_model.dart';
import '../../models/consumption_model.dart';
import '../../models/prediction_model.dart';
import '../../services/auth_service.dart';
import '../../services/client_service.dart';
import '../../widgets/chart_widgets.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/error_state_widget.dart';

class HomeScreen extends StatefulWidget {
  final Function(int)? onNavigateToTab;

  const HomeScreen({super.key, this.onNavigateToTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  SummaryModel? _summary;
  UserModel? _user;

  @override
  void initState() {
    super.initState();
    _loadHomeData();
  }

  ConsumptionModel? _history;
  PredictionModel? _prediction;

  Future<void> _loadHomeData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      UserModel? user = await AuthService.getCurrentUser();
      if (user == null) {
        try {
          user = await ClientService.getProfile();
        } catch (_) {}
      }
      final summary = await ClientService.getSummary();
      
      ConsumptionModel? history;
      try {
        history = await ClientService.getHistory(limit: 50);
      } catch (_) {}

      PredictionModel? prediction;
      try {
        prediction = await ClientService.getPrediction();
      } catch (_) {}

      setState(() {
        _user = user;
        _summary = summary;
        _history = history;
        _prediction = prediction;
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
      return const LoadingIndicator(message: 'Chargement de votre tableau de bord...');
    }

    if (_errorMessage != null) {
      return ErrorStateWidget(
        errorMessage: _errorMessage!,
        onRetry: _loadHomeData,
      );
    }

    final userFullName = _user?.nom ?? 'Abonné Client';

    // Calculate real monthly volume from history if summary.totalConso is 0
    double? monthlyVolumeLiters;
    if (_summary != null && _summary!.totalConso > 0) {
      monthlyVolumeLiters = _summary!.totalConso;
    } else if (_history != null && _history!.history.isNotEmpty) {
      final now = DateTime.now();
      final currentMonthItems = _history!.history.where((item) {
        final dt = DateTime.tryParse(item.date);
        return dt != null && dt.month == now.month && dt.year == now.year;
      });
      if (currentMonthItems.isNotEmpty) {
        monthlyVolumeLiters = currentMonthItems.fold<double>(0.0, (sum, i) => sum + i.volume);
      }
    }

    // Prediction volume and target date from AI backend (always in Liters)
    double? nextPredictionLiters;
    String? predictionTargetDate;
    if (_prediction != null && _prediction!.predictions.isNotEmpty) {
      nextPredictionLiters = _prediction!.predictions.first.resultat;
      predictionTargetDate = _prediction!.predictions.first.targetDate;
    } else if (_summary?.latestPrediction != null) {
      nextPredictionLiters = _summary!.latestPrediction!.resultat;
      predictionTargetDate = _summary!.latestPrediction!.targetDate;
    }

    // Today volume from summary or latest history item (always in Liters)
    double? todayVolumeLiters;
    if (_summary != null && _summary!.lastConso > 0) {
      todayVolumeLiters = _summary!.lastConso;
    } else if (_history != null && _history!.history.isNotEmpty) {
      todayVolumeLiters = _history!.history.first.volume;
    }

    return ValueListenableBuilder<WaterUnit>(
      valueListenable: globalUnitNotifier,
      builder: (context, currentUnit, child) {
        // Prepare 7-day mini bar chart values from real history
        List<double>? weeklyValues;
        List<String>? weeklyLabels;
        if (_history != null && _history!.history.isNotEmpty) {
          final recent7 = _history!.history.take(7).toList().reversed.toList();
          weeklyValues = recent7.map((i) => currentUnit == WaterUnit.cubicMeters ? i.volume / 1000 : i.volume).toList();
          weeklyLabels = recent7.map((i) {
            final dt = DateTime.tryParse(i.date);
            if (dt == null) return i.date;
            return '${dt.day}/${dt.month}';
          }).toList();
        }

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Greeting & Meter Pill Header Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bonjour, $userFullName',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Voici un aperçu de votre consommation',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Main Blue Gradient Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: AppTheme.waterCardGradient,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryBlue.withValues(alpha: 0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    // Left Side: Consumption of the month
                    Expanded(
                      flex: 11,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'CONSOMMATION DU MOIS',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Colors.white70,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            monthlyVolumeLiters != null
                                ? Formatters.formatVolume(monthlyVolumeLiters, unit: currentUnit)
                                : 'Indisponible',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Période en cours',
                            style: TextStyle(fontSize: 11, color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                    // Divider line
                    Container(
                      height: 80,
                      width: 1,
                      color: Colors.white.withValues(alpha: 0.2),
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    // Right Side: Next AI prediction
                    Expanded(
                      flex: 9,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'PROCHAINE PRÉDICTION IA',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            nextPredictionLiters != null
                                ? Formatters.formatVolume(nextPredictionLiters, unit: currentUnit)
                                : 'Indisponible',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          if (predictionTargetDate != null && predictionTargetDate.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Cible : ${Formatters.formatDate(predictionTargetDate)}',
                              style: const TextStyle(fontSize: 11, color: Colors.white70),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ACCÈS RAPIDE Title
              const Text(
                'ACCÈS RAPIDE',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 12),

              // 4 Quick Access Action Cards Grid
              Row(
                children: [
                  _buildQuickAccessCard(
                    title: 'Consommation',
                    subtitle: 'Voir',
                    icon: Icons.bar_chart_rounded,
                    iconColor: AppTheme.primaryBlue,
                    onTap: () => widget.onNavigateToTab?.call(1),
                  ),
                  const SizedBox(width: 10),
                  _buildQuickAccessCard(
                    title: 'Historique',
                    subtitle: 'Voir',
                    icon: Icons.history_rounded,
                    iconColor: const Color(0xFF6B46C1),
                    onTap: () => widget.onNavigateToTab?.call(2),
                  ),
                  const SizedBox(width: 10),
                  _buildQuickAccessCard(
                    title: 'Prévisions',
                    subtitle: 'Voir',
                    icon: Icons.show_chart_rounded,
                    iconColor: AppTheme.successGreen,
                    onTap: () => widget.onNavigateToTab?.call(3),
                  ),
                  const SizedBox(width: 10),
                  _buildQuickAccessCard(
                    title: 'Profil',
                    subtitle: 'Mon compte',
                    icon: Icons.person_outline_rounded,
                    iconColor: AppTheme.warningAmber,
                    onTap: () => widget.onNavigateToTab?.call(4),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // RÉSUMÉ AUJOURD'HUI Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'RÉSUMÉ AUJOURD\'HUI',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                      letterSpacing: 0.5,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => widget.onNavigateToTab?.call(1),
                    child: const Text(
                      'Voir plus',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryBlue,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Today summary card (Gauge circle + 7-day mini bar chart)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      // Gauge Ring
                      Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.primaryBlue, width: 8),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.water_drop, color: AppTheme.primaryBlue, size: 20),
                              const SizedBox(height: 2),
                              Text(
                                todayVolumeLiters != null
                                    ? Formatters.formatVolume(todayVolumeLiters, unit: currentUnit)
                                    : 'N/A',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textPrimary,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const Text(
                                'AUJOURD\'HUI',
                                style: TextStyle(fontSize: 7, color: AppTheme.textMuted),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),

                      // 7-day mini bars
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Consommation des 7 derniers jours (${Formatters.unitSymbol(unit: currentUnit)})',
                              style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                            ),
                            const SizedBox(height: 8),
                            WeeklyMiniBarChart(
                              weeklyValues: weeklyValues,
                              dayLabels: weeklyLabels,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Daily Tip Banner Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.cardBlueBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        color: Color(0xFFDBEAFE),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.lightbulb_outline, color: AppTheme.primaryBlue, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Conseil du jour',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryBlue,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Réparez les fuites rapidement pour éviter les pertes d\'eau et réduire votre facture.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: AppTheme.primaryBlue),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQuickAccessCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            children: [
              Icon(icon, color: iconColor, size: 26),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 9,
                  color: AppTheme.textMuted,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
