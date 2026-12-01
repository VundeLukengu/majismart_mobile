class MeterModel {
  final String id;
  final String etat;
  final double seuilActuel;
  final String? instruction;
  final bool? modeIa;

  MeterModel({
    required this.id,
    required this.etat,
    required this.seuilActuel,
    this.instruction,
    this.modeIa,
  });

  factory MeterModel.fromJson(Map<String, dynamic> json) {
    return MeterModel(
      id: json['id']?.toString() ?? json['meter_id']?.toString() ?? '',
      etat: json['etat']?.toString() ?? 'active',
      seuilActuel: (json['seuil_actuel'] as num?)?.toDouble() ?? 400.0,
      instruction: json['instruction']?.toString(),
      modeIa: json['mode_ia'] as bool?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'etat': etat,
      'seuil_actuel': seuilActuel,
      'instruction': instruction,
      'mode_ia': modeIa,
    };
  }
}
