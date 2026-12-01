class NotificationItem {
  final dynamic id;
  final String titre;
  final String message;
  final String date;
  final bool isRead;
  final String? type; // 'invoice', 'alert', 'info'
  final Map<String, dynamic>? invoiceData;

  NotificationItem({
    required this.id,
    required this.titre,
    required this.message,
    required this.date,
    required this.isRead,
    this.type,
    this.invoiceData,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    String msg = json['message']?.toString() ?? json['content']?.toString() ?? '';
    String title = json['titre']?.toString() ?? json['title']?.toString() ?? 
        (json['type_alerte'] != null ? 'Alerte de surconsommation' : 'Notification');

    String dateStr = json['date_envoi']?.toString() ?? 
        json['date_alerte']?.toString() ?? 
        json['date']?.toString() ?? 
        json['created_at']?.toString() ?? '';

    bool readStatus = json['est_lue'] == true || 
        json['read'] == true || 
        json['lu'] == true || 
        json['is_read'] == true;

    bool isInvoice = title.toLowerCase().contains('facture') || msg.toLowerCase().contains('facture');
    bool isAlert = json['type_alerte'] != null || json['type'] == 'alert' || title.toLowerCase().contains('alerte');

    return NotificationItem(
      id: json['id'] ?? DateTime.now().millisecondsSinceEpoch,
      titre: title,
      message: msg,
      date: dateStr,
      isRead: readStatus,
      type: isInvoice ? 'invoice' : (isAlert ? 'alert' : (json['type']?.toString() ?? 'info')),
      invoiceData: json['invoice_data'] is Map<String, dynamic> ? json['invoice_data'] : null,
    );
  }
}

class NotificationModel {
  final List<NotificationItem> notifications;
  final int unreadCount;

  NotificationModel({
    required this.notifications,
    required this.unreadCount,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    List<NotificationItem> list = [];

    if (json['alerts'] is List) {
      list.addAll((json['alerts'] as List).map((i) => NotificationItem.fromJson(i)));
    }

    if (json['notifications'] is List) {
      list.addAll((json['notifications'] as List).map((i) => NotificationItem.fromJson(i)));
    }

    int unread = list.where((n) => !n.isRead).length;
    if (json['unread_count'] is int) {
      unread = json['unread_count'];
    }

    return NotificationModel(
      notifications: list,
      unreadCount: unread,
    );
  }
}
