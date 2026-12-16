import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:playmus/presentation/assets/app_colors.dart';
import 'package:playmus/presentation/assets/app_icons.dart';
import 'package:playmus/presentation/theme/app_spacing.dart';
import 'package:playmus/services/api_client.dart';
import 'package:playmus/services/session.dart';
import 'package:playmus/services/settings_controller.dart';

class ConfigPage extends StatefulWidget {
  const ConfigPage({super.key});

  @override
  State<ConfigPage> createState() => _ConfigPageState();
}

class _ConfigPageState extends State<ConfigPage> {
  @override
  Widget build(BuildContext context) {
    return Consumer<SettingsController>(
      builder: (context, settings, _) {
        if (!settings.isLoaded) {
          return const Center(child: CircularProgressIndicator());
        }
        return ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text(
              'Configuración',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Ajusta tu experiencia de uso de PlayMus.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.xl),
            _buildSettingsCard(
              context,
              title: 'Apariencia',
              children: [
                _SettingRow(
                  icon: Icons.dark_mode_outlined,
                  title: 'Tema oscuro',
                  subtitle: 'Activa el tema oscuro en la aplicación',
                  trailing: Switch.adaptive(
                    value: settings.darkMode,
                    onChanged: (value) => settings.setDarkMode(value),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildSettingsCard(
              context,
              title: 'Sonido',
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.volume_up_rounded,
                              size: 20, color: AppColors.textMedium),
                          const SizedBox(width: AppSpacing.sm),
                          const Text('Volumen'),
                          const Spacer(),
                          Text(
                            '${(settings.volume * 100).round()}%',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 4,
                          thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 8),
                        ),
                        child: Slider(
                          value: settings.volume,
                          onChanged: (v) => settings.setVolume(v),
                          divisions: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildSettingsCard(
              context,
              title: 'Notificaciones',
              children: [
                _SettingRow(
                  icon: Icons.notifications_outlined,
                  title: settings.notificationsEnabled
                      ? 'Notificaciones activas'
                      : 'Notificaciones desactivadas',
                  subtitle: 'Recibe alertas de partidas y amigos',
                  trailing: Switch.adaptive(
                    value: settings.notificationsEnabled,
                    onChanged: (value) =>
                        settings.setNotificationsEnabled(value),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildSettingsCard(
              context,
              title: 'Feedback',
              children: [
                _SettingRow(
                  icon: Icons.lightbulb_outline_rounded,
                  title: 'Enviar sugerencia',
                  subtitle: 'Cuéntanos qué mejorarías',
                  trailing: Icon(Icons.chevron_right_rounded,
                      color: AppColors.grayMedium),
                  onTap: () => _showSuggestionDialog(context),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline_rounded,
                            size: 20, color: AppColors.textMedium),
                        const SizedBox(width: AppSpacing.sm),
                        Text('Acerca de PlayMus',
                            style: Theme.of(context).textTheme.titleSmall),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Versión MVP con partidas sociales, gestión de amigos, chat y configuración personalizable.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
          ],
        );
      },
    );
  }

  Widget _buildSettingsCard(
    BuildContext context, {
    required String title,
    required List<Widget> children,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child:
                  Text(title, style: Theme.of(context).textTheme.titleSmall),
            ),
            const SizedBox(height: AppSpacing.sm),
            ...children,
          ],
        ),
      ),
    );
  }

  Future<void> _showSuggestionDialog(BuildContext context) async {
    final session = context.read<Session>();
    final controller = TextEditingController();
    bool submitting = false;
    String? error;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              title: const Text('Enviar sugerencia'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cuéntanos qué mejorarías o qué te gustaría ver en PlayMus.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: controller,
                    maxLines: 5,
                    maxLength: 500,
                    decoration: const InputDecoration(
                      hintText: 'Escribe tu sugerencia...',
                    ),
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: Text(error!,
                          style: const TextStyle(
                              color: AppColors.danger, fontSize: 13)),
                    ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: submitting
                      ? null
                      : () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: submitting
                      ? null
                      : () async {
                          final message = controller.text.trim();
                          if (message.isEmpty) {
                            setModalState(() {
                              error =
                                  'Escribe una sugerencia antes de enviarla.';
                            });
                            return;
                          }
                          setModalState(() {
                            submitting = true;
                            error = null;
                          });
                          try {
                            await session.api.post('/api/support/suggestion', {
                              'message': message,
                              'targetEmail': session.email ?? '',
                            });
                            if (dialogContext.mounted) {
                              Navigator.of(dialogContext).pop(true);
                            }
                          } on ApiError catch (e) {
                            setModalState(() {
                              submitting = false;
                              error = 'No se pudo enviar: ${e.code}';
                            });
                          } catch (e) {
                            setModalState(() {
                              submitting = false;
                              error = 'Error inesperado.';
                            });
                          }
                        },
                  child: submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Enviar'),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();
    if (!context.mounted) return;
    if (result == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('¡Sugerencia enviada! Gracias.')),
      );
    }
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
        child: Row(
          children: [
            Icon(icon, size: 22, color: AppColors.textMedium),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(fontWeight: FontWeight.w500)),
                  Text(subtitle,
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }
}
