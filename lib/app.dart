import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'services/auth_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/main_shell.dart';
import 'widgets/loading_indicator.dart';

class MajiSmartApp extends StatelessWidget {
  const MajiSmartApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MajiSmart Client',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: FutureBuilder<bool>(
        future: AuthService.isLoggedIn(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: LoadingIndicator(message: 'Vérification de la session...'),
            );
          }

          if (snapshot.hasData && snapshot.data == true) {
            return const MainShell();
          }

          return const LoginScreen();
        },
      ),
    );
  }
}
