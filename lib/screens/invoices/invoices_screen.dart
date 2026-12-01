import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';

class InvoicesScreen extends StatelessWidget {
  const InvoicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Representative client invoices derived from notifications / summary estimates
    final List<Map<String, dynamic>> invoices = [
      {
        'id': 'FAC-2025-05',
        'periode': 'Mai 2025',
        'dates': '01 Mai - 31 Mai 2025',
        'consommation_liters': 12450.0,
        'montant_fcfa': 12600,
        'statut': 'En attente',
        'date_echeance': '30/06/2025',
      },
      {
        'id': 'FAC-2025-04',
        'periode': 'Avril 2025',
        'dates': '01 Avr - 30 Avr 2025',
        'consommation_liters': 18640.0,
        'montant_fcfa': 18800,
        'statut': 'Payée',
        'date_echeance': '31/05/2025',
      },
      {
        'id': 'FAC-2025-03',
        'periode': 'Mars 2025',
        'dates': '01 Mar - 31 Mar 2025',
        'consommation_liters': 19260.0,
        'montant_fcfa': 19400,
        'statut': 'Payée',
        'date_echeance': '30/04/2025',
      },
    ];

    return Scaffold(
      backgroundColor: AppTheme.lightBlueBg,
      appBar: AppBar(
        title: const Text('Mes Factures d\'eau'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ValueListenableBuilder<WaterUnit>(
        valueListenable: globalUnitNotifier,
        builder: (context, currentUnit, child) {
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: invoices.length,
            itemBuilder: (context, index) {
              final invoice = invoices[index];
              final isPaid = invoice['statut'] == 'Payée';

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppTheme.cardBlueBg,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.receipt_long_rounded,
                                  color: AppTheme.primaryBlue,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    invoice['periode'],
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    invoice['id'],
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: isPaid ? AppTheme.successBg : AppTheme.warningBg,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              invoice['statut'],
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: isPaid ? AppTheme.successGreen : AppTheme.warningAmber,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Divider(color: Color(0xFFF1F5F9)),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Consommation',
                                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                Formatters.formatVolume(invoice['consommation_liters'], unit: currentUnit),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text(
                                'Montant total',
                                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${invoice['montant_fcfa']} FCFA',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.primaryBlue,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Échéance: ${invoice['date_echeance']}',
                            style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Facture ${invoice['id']} téléchargée (Aperçu).'),
                                ),
                              );
                            },
                            icon: const Icon(Icons.download_outlined, size: 16),
                            label: const Text('Détails'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppTheme.primaryBlue,
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(50, 30),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
