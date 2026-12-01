import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../models/notification_model.dart';
import '../../services/client_service.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/error_state_widget.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  NotificationModel? _notificationData;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = await ClientService.getNotifications();
      if (mounted) {
        setState(() {
          _notificationData = data;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _markAllRead() async {
    try {
      await ClientService.markNotificationsRead();
      if (!mounted) return;
      if (_notificationData != null) {
        setState(() {
          _notificationData = NotificationModel(
            notifications: _notificationData!.notifications
                .map((n) => NotificationItem(
                      id: n.id,
                      titre: n.titre,
                      message: n.message,
                      date: n.date,
                      isRead: true,
                      type: n.type,
                      invoiceData: n.invoiceData,
                    ))
                .toList(),
            unreadCount: 0,
          );
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.lightBlueBg,
      appBar: AppBar(
        title: const Text('Notifications'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_notificationData != null && _notificationData!.unreadCount > 0)
            TextButton(
              onPressed: _markAllRead,
              child: const Text(
                'Tout marquer comme lu',
                style: TextStyle(
                  color: AppTheme.primaryBlue,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const LoadingIndicator(message: 'Chargement des notifications...')
          : _errorMessage != null
              ? ErrorStateWidget(errorMessage: _errorMessage!, onRetry: _loadNotifications)
              : _notificationData == null || _notificationData!.notifications.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.notifications_none, size: 64, color: AppTheme.textMuted),
                          SizedBox(height: 16),
                          Text(
                            'Aucune notification pour le moment',
                            style: TextStyle(color: AppTheme.textSecondary, fontSize: 16),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _notificationData!.notifications.length,
                      itemBuilder: (context, index) {
                        final item = _notificationData!.notifications[index];
                        final isInvoice = item.type == 'invoice';
                        final isAlert = item.type == 'alert';

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          elevation: item.isRead ? 0 : 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: item.isRead ? const Color(0xFFE2E8F0) : AppTheme.primaryBlue.withValues(alpha: 0.3),
                              width: item.isRead ? 1 : 1.5,
                            ),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(16),
                            leading: CircleAvatar(
                              backgroundColor: isInvoice
                                  ? const Color(0xFFFEF3C7)
                                  : isAlert
                                      ? const Color(0xFFFEE2E2)
                                      : AppTheme.cardBlueBg,
                              child: Icon(
                                isInvoice
                                    ? Icons.receipt_long
                                    : isAlert
                                        ? Icons.warning_amber_rounded
                                        : Icons.info_outline,
                                color: isInvoice
                                    ? AppTheme.warningAmber
                                    : isAlert
                                        ? AppTheme.dangerRed
                                        : AppTheme.primaryBlue,
                              ),
                            ),
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.titre,
                                    style: TextStyle(
                                      fontWeight: item.isRead ? FontWeight.w600 : FontWeight.bold,
                                      fontSize: 15,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                ),
                                if (!item.isRead)
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: AppTheme.primaryBlue,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 6),
                                Text(
                                  item.message,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppTheme.textSecondary,
                                    height: 1.3,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  item.date,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                              ],
                            ),
                            onTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(item.message),
                                  duration: const Duration(seconds: 3),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
    );
  }
}
