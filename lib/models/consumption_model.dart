class ConsumptionHistoryItem {
  final dynamic id;
  final double volume;
  final String dateMesure;

  ConsumptionHistoryItem({
    required this.id,
    required this.volume,
    required this.dateMesure,
  });

  String get date => dateMesure;

  factory ConsumptionHistoryItem.fromJson(Map<String, dynamic> json) {
    return ConsumptionHistoryItem(
      id: json['id'],
      volume: (json['volume'] as num?)?.toDouble() ?? 0.0,
      dateMesure: json['date_mesure']?.toString() ?? json['date']?.toString() ?? '',
    );
  }
}

class ConsumptionModel {
  final String meterId;
  final int count;
  final double totalVolume;
  final double averageVolume;
  final double maxVolume;
  final List<ConsumptionHistoryItem> history;

  ConsumptionModel({
    required this.meterId,
    required this.count,
    required this.totalVolume,
    required this.averageVolume,
    required this.maxVolume,
    required this.history,
  });

  factory ConsumptionModel.fromJson(Map<String, dynamic> json) {
    var rawList = json['history'] as List? ?? [];
    List<ConsumptionHistoryItem> parsedHistory =
        rawList.map((i) => ConsumptionHistoryItem.fromJson(i)).toList();

    return ConsumptionModel(
      meterId: json['meter_id']?.toString() ?? '',
      count: json['count'] is int ? json['count'] : int.tryParse(json['count']?.toString() ?? '0') ?? 0,
      totalVolume: (json['total_volume'] as num?)?.toDouble() ?? 0.0,
      averageVolume: (json['average_volume'] as num?)?.toDouble() ?? 0.0,
      maxVolume: (json['max_volume'] as num?)?.toDouble() ?? 0.0,
      history: parsedHistory,
    );
  }
}
