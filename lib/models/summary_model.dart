class LatestPredictionModel {
  final String modele;
  final double resultat;
  final double probabilitePic;
  final double confianceModele;
  final String targetDate;

  LatestPredictionModel({
    required this.modele,
    required this.resultat,
    required this.probabilitePic,
    required this.confianceModele,
    required this.targetDate,
  });

  factory LatestPredictionModel.fromJson(Map<String, dynamic> json) {
    return LatestPredictionModel(
      modele: json['modele']?.toString() ?? 'IA Model',
      resultat: (json['resultat'] as num?)?.toDouble() ?? 0.0,
      probabilitePic: (json['probabilite_pic'] as num?)?.toDouble() ?? 0.0,
      confianceModele: (json['confiance_modele'] as num?)?.toDouble() ?? 0.0,
      targetDate: json['target_date']?.toString() ?? '',
    );
  }
}

class SummaryModel {
  final String meterId;
  final String etat;
  final String instruction;
  final bool modeIa;
  final double seuilActuel;
  final double lastConso;
  final String lastSync;
  final double totalConso;
  final LatestPredictionModel? latestPrediction;

  SummaryModel({
    required this.meterId,
    required this.etat,
    required this.instruction,
    required this.modeIa,
    required this.seuilActuel,
    required this.lastConso,
    required this.lastSync,
    required this.totalConso,
    this.latestPrediction,
  });

  factory SummaryModel.fromJson(Map<String, dynamic> json) {
    return SummaryModel(
      meterId: json['meter_id']?.toString() ?? '',
      etat: json['etat']?.toString() ?? 'active',
      instruction: json['instruction']?.toString() ?? 'ON',
      modeIa: json['mode_ia'] as bool? ?? true,
      seuilActuel: (json['seuil_actuel'] as num?)?.toDouble() ?? 400.0,
      lastConso: (json['last_conso'] as num?)?.toDouble() ?? 0.0,
      lastSync: json['last_sync']?.toString() ?? '',
      totalConso: (json['total_conso'] as num?)?.toDouble() ?? 0.0,
      latestPrediction: json['latest_prediction'] != null
          ? LatestPredictionModel.fromJson(json['latest_prediction'])
          : null,
    );
  }
}
