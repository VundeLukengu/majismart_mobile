import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../services/client_service.dart';

class MeterSettingsDialog extends StatefulWidget {
  final double currentThreshold;
  final Function(double) onThresholdUpdated;

  const MeterSettingsDialog({
    super.key,
    required this.currentThreshold,
    required this.onThresholdUpdated,
  });

  @override
  State<MeterSettingsDialog> createState() => _MeterSettingsDialogState();
}

class _MeterSettingsDialogState extends State<MeterSettingsDialog> {
  late TextEditingController _thresholdController;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final isM3 = globalUnitNotifier.value == WaterUnit.cubicMeters;
    final initialValue = isM3 ? widget.currentThreshold / 1000.0 : widget.currentThreshold;
    _thresholdController = TextEditingController(
      text: initialValue.toStringAsFixed(isM3 ? 2 : 1),
    );
  }

  @override
  void dispose() {
    _thresholdController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    final parsed = double.tryParse(_thresholdController.text.trim().replaceAll(',', '.'));
    if (parsed == null || parsed <= 0) {
      setState(() {
        _errorMessage = 'Veuillez entrer un seuil valide.';
      });
      return;
    }

    final valInLiters = globalUnitNotifier.value == WaterUnit.cubicMeters ? parsed * 1000.0 : parsed;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final updatedMeter = await ClientService.updateMeter(seuilActuel: valInLiters);
      widget.onThresholdUpdated(updatedMeter.seuilActuel);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Seuil d\'alerte mis à jour.')),
      );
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
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Seuil d\'alerte',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ValueListenableBuilder<WaterUnit>(
              valueListenable: globalUnitNotifier,
              builder: (context, unit, child) {
                return Text(
                  'Définissez la limite de consommation maximale (${Formatters.unitSymbol(unit: unit)}) pour recevoir une notification d\'alerte.',
                  style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                );
              },
            ),
            const SizedBox(height: 16),

            if (_errorMessage != null) ...[
              Text(
                _errorMessage!,
                style: const TextStyle(color: AppTheme.dangerRed, fontSize: 12),
              ),
              const SizedBox(height: 12),
            ],

            TextFormField(
              controller: _thresholdController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Seuil de consommation',
                prefixIcon: const Icon(Icons.notifications_active_outlined),
                suffixText: Formatters.unitSymbol(),
              ),
            ),
            const SizedBox(height: 20),

            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Annuler'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _isLoading ? null : _handleSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryBlue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    minimumSize: const Size(110, 44),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('Enregistrer'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
