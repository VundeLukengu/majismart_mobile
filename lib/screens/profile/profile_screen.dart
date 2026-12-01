import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/user_model.dart';
import '../../models/meter_model.dart';
import '../../services/auth_service.dart';
import '../../services/client_service.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/error_state_widget.dart';
import '../auth/login_screen.dart';
import 'edit_profile_dialog.dart';
import 'change_password_dialog.dart';
import 'meter_settings_dialog.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  UserModel? _user;
  MeterModel? _meter;
  double _currentThreshold = 400.0;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final user = await ClientService.getProfile();
      final meter = await AuthService.getCurrentMeter();

      setState(() {
        _user = user;
        _meter = meter;
        if (meter != null) {
          _currentThreshold = meter.seuilActuel;
        }
      });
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

  Future<void> _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Êtes-vous sûr de vouloir vous déconnecter de votre espace client MajiSmart ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerRed),
            child: const Text('Se déconnecter'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await AuthService.logout();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  void _showUnitPicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return ValueListenableBuilder<WaterUnit>(
          valueListenable: globalUnitNotifier,
          builder: (context, currentUnit, child) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Unité de mesure de l\'eau',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Choisissez l\'unité d\'affichage principale pour votre consommation.',
                    style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  _buildUnitTile(
                    label: 'Litre (L) — Recommandé',
                    subtitle: 'Affichage en Litres (ex: 320 L)',
                    isSelected: currentUnit == WaterUnit.liters,
                    onTap: () {
                      globalUnitNotifier.setUnit(WaterUnit.liters);
                      Navigator.pop(context);
                    },
                  ),
                  _buildUnitTile(
                    label: 'Mètre cube (m³)',
                    subtitle: 'Affichage en Mètres cubes (ex: 0,32 m³)',
                    isSelected: currentUnit == WaterUnit.cubicMeters,
                    onTap: () {
                      globalUnitNotifier.setUnit(WaterUnit.cubicMeters);
                      Navigator.pop(context);
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildUnitTile({
    required String label,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? AppTheme.primaryBlue : const Color(0xFFCBD5E1),
                  width: 2,
                ),
                color: isSelected ? AppTheme.primaryBlue : Colors.transparent,
              ),
              child: isSelected
                  ? const Icon(Icons.check, color: Colors.white, size: 12)
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected ? AppTheme.primaryBlue : AppTheme.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const LoadingIndicator(message: 'Chargement de votre profil...');
    }

    if (_errorMessage != null) {
      return ErrorStateWidget(
        errorMessage: _errorMessage!,
        onRetry: _loadProfile,
      );
    }

    if (_user == null) {
      return ErrorStateWidget(
        errorMessage: 'Impossible de charger le profil abonné.',
        onRetry: _loadProfile,
      );
    }

    final user = _user!;
    final meterId = _meter?.id ?? user.meterId ?? 'Non assigné';

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Card (Matching MajiSmart profile.png)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                // Avatar Circle
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.cardBlueBg,
                    border: Border.all(color: AppTheme.primaryBlue.withValues(alpha: 0.3), width: 2),
                  ),
                  child: const Center(
                    child: Icon(Icons.person, color: AppTheme.primaryBlue, size: 36),
                  ),
                ),
                const SizedBox(width: 16),

                // Name & Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.nom,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: const [
                          Icon(Icons.person, size: 14, color: AppTheme.primaryBlue),
                          SizedBox(width: 4),
                          Text(
                            'Client',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryBlue,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'ID Client : MS-CLT-00${user.id}',
                        style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                      ),
                    ],
                  ),
                ),

                // Edit Button
                OutlinedButton.icon(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (context) => EditProfileDialog(
                        user: user,
                        onUserUpdated: (updatedUser) {
                          setState(() {
                            _user = updatedUser;
                          });
                        },
                      ),
                    );
                  },
                  icon: const Icon(Icons.edit_outlined, size: 16, color: AppTheme.primaryBlue),
                  label: const Text(
                    'Modifier',
                    style: TextStyle(fontSize: 13, color: AppTheme.primaryBlue),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    side: const BorderSide(color: AppTheme.primaryBlue),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Informations du compte Section Title
          const Text(
            'Informations du compte',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 12),

          // Account Info Card List
          Card(
            child: Column(
              children: [
                _buildProfileInfoRow(
                  icon: Icons.speed_outlined,
                  title: 'Numéro du compteur',
                  value: meterId,
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                _buildProfileInfoRow(
                  icon: Icons.home_outlined,
                  title: 'Adresse',
                  value: (user.adresse != null && user.adresse!.trim().isNotEmpty)
                      ? user.adresse!
                      : 'Non renseigné',
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                _buildProfileInfoRow(
                  icon: Icons.phone_outlined,
                  title: 'Téléphone',
                  value: (user.telephone != null && user.telephone!.trim().isNotEmpty)
                      ? user.telephone!
                      : 'Non renseigné',
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                _buildProfileInfoRow(
                  icon: Icons.email_outlined,
                  title: 'Email',
                  value: user.email.trim().isNotEmpty ? user.email : 'Non renseigné',
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Paramètres Section Title
          const Text(
            'Paramètres',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 12),

          // Settings Card List
          Card(
            child: Column(
              children: [
                _buildSettingRow(
                  icon: Icons.lock_outline,
                  title: 'Modifier le mot de passe',
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (context) => const ChangePasswordDialog(),
                    );
                  },
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                ValueListenableBuilder<WaterUnit>(
                  valueListenable: globalUnitNotifier,
                  builder: (context, currentUnit, child) {
                    return _buildSettingRow(
                      icon: Icons.notifications_none_outlined,
                      title: 'Seuil d\'alerte',
                      subtitle: 'Recevoir une alerte si consommation dépasse le seuil',
                      trailingText: Formatters.formatVolume(_currentThreshold, unit: currentUnit),
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (context) => MeterSettingsDialog(
                            currentThreshold: _currentThreshold,
                            onThresholdUpdated: (newVal) {
                              setState(() {
                                _currentThreshold = newVal;
                              });
                            },
                          ),
                        );
                      },
                    );
                  },
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                // Unit Picker Switch
                ValueListenableBuilder<WaterUnit>(
                  valueListenable: globalUnitNotifier,
                  builder: (context, currentUnit, child) {
                    return _buildSettingRow(
                      icon: Icons.water_drop_outlined,
                      title: 'Unité de mesure',
                      trailingText: currentUnit == WaterUnit.liters ? 'L (litre)' : 'm³ (mètre cube)',
                      onTap: _showUnitPicker,
                    );
                  },
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                _buildSettingRow(
                  icon: Icons.language_outlined,
                  title: 'Langue',
                  trailingText: 'Français',
                  onTap: () {},
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                _buildSettingRow(
                  icon: Icons.info_outline,
                  title: 'À propos de MajiSmart',
                  trailingText: 'Version 1.0.0',
                  onTap: () {
                    showAboutDialog(
                      context: context,
                      applicationName: 'MajiSmart Client',
                      applicationVersion: '1.0.0',
                      applicationLegalese: '© 2026 MajiSmart - Espace Abonné Client',
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Logout Red Button (Matching MajiSmart profile.png)
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton.icon(
              onPressed: _handleLogout,
              icon: const Icon(Icons.logout, color: AppTheme.dangerRed, size: 20),
              label: const Text(
                'Se déconnecter',
                style: TextStyle(
                  color: AppTheme.dangerRed,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppTheme.dangerRed),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(26),
                ),
              ),
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildProfileInfoRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.cardBlueBg,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppTheme.primaryBlue, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppTheme.textMuted),
        ],
      ),
    );
  }

  Widget _buildSettingRow({
    required IconData icon,
    required String title,
    String? subtitle,
    String? trailingText,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppTheme.cardBlueBg,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: AppTheme.primaryBlue, size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: AppTheme.textPrimary,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
            )
          : null,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailingText != null) ...[
            Text(
              trailingText,
              style: const TextStyle(fontSize: 13, color: AppTheme.primaryBlue, fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 8),
          ],
          const Icon(Icons.chevron_right, color: AppTheme.textMuted),
        ],
      ),
      onTap: onTap,
    );
  }
}
