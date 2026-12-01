class PredictionItem {
  final dynamic id;
  final String modele;
  final double resultat;
  final String datePrediction;
  final String targetDate;
  final double probabilitePic;
  final double confianceModele;

  PredictionItem({
    required this.id,
    required this.modele,
    required this.resultat,
    required this.datePrediction,
    required this.targetDate,
    required this.probabilitePic,
    required this.confianceModele,
  });

  factory PredictionItem.fromJson(Map<String, dynamic> json) {
    return PredictionItem(
      id: json['id'],
      modele: json['modele']?.toString() ?? 'IA Model',
      resultat: (json['resultat'] as num?)?.toDouble() ?? 0.0,
      datePrediction: json['date_prediction']?.toString() ?? '',
      targetDate: json['target_date']?.toString() ?? '',
      probabilitePic: (json['probabilite_pic'] as num?)?.toDouble() ?? 0.0,
      confianceModele: (json['confiance_modele'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class PredictionModel {
  final String meterId;
  final List<PredictionItem> predictions;

  PredictionModel({
    required this.meterId,
    required this.predictions,
  });

  factory PredictionModel.fromJson(Map<String, dynamic> json) {
    var rawList = json['predictions'] as List? ?? [];
    List<PredictionItem> parsedPredictions =
        rawList.map((i) => PredictionItem.fromJson(i)).toList();

    return PredictionModel(
      meterId: json['meter_id']?.toString() ?? '',
      predictions: parsedPredictions,
    );
  }
}
