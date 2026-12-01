import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../core/network/api_client.dart';
import '../services/client_service.dart';
import '../widgets/custom_header.dart';
import 'home/home_screen.dart';
import 'consumption/consumption_screen.dart';
import 'history/history_screen.dart';
import 'predictions/predictions_screen.dart';
import 'profile/profile_screen.dart';
import 'notifications/notifications_screen.dart';
import 'auth/login_screen.dart';

class MainShell extends StatefulWidget {
  final int initialTab;

  const MainShell({super.key, this.initialTab = 0});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _currentIndex;
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTab;

    // Attach 401 unauthorized callback to return clean to login screen
    ApiClient.onUnauthorized = () {
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const LoginScreen()),
          (route) => false,
        );
      }
    };

    _loadUnreadNotifications();
  }

  Future<void> _loadUnreadNotifications() async {
    try {
      final data = await ClientService.getNotifications();
      if (mounted) {
        setState(() {
          _unreadCount = data.unreadCount;
        });
      }
    } catch (_) {
      // Keep current badge count if background refresh fails
    }
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
    _loadUnreadNotifications();
  }

  Future<void> _openNotifications() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const NotificationsScreen(),
      ),
    );
    _loadUnreadNotifications();
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      HomeScreen(onNavigateToTab: _onTabTapped),
      const ConsumptionScreen(),
      const HistoryScreen(),
      const PredictionsScreen(),
      const ProfileScreen(),
    ];

    final List<String> titles = [
      'MajiSmart',
      'Consommation',
      'Historique',
      'Prévisions',
      'Profil',
    ];

    final List<String> subtitles = [
      'Votre eau, en toute clarté',
      'Suivez votre consommation en temps réel',
      'Consultez vos relevés antérieurs',
      'Anticipez votre consommation',
      'Gérez votre espace abonné',
    ];

    return Scaffold(
      backgroundColor: AppTheme.lightBlueBg,
      appBar: CustomHeader(
        title: titles[_currentIndex],
        subtitle: subtitles[_currentIndex],
        unreadCount: _unreadCount,
        showBackButton: false,
        onNotificationPressed: _openNotifications,
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 15,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _onTabTapped,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: AppTheme.primaryBlue,
          unselectedItemColor: AppTheme.textSecondary,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Accueil',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart_outlined),
              activeIcon: Icon(Icons.bar_chart_rounded),
              label: 'Consommation',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.history_outlined),
              activeIcon: Icon(Icons.history_rounded),
              label: 'Historique',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.show_chart_outlined),
              activeIcon: Icon(Icons.show_chart_rounded),
              label: 'Prévisions',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person_rounded),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}
