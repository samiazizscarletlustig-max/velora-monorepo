import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/app_colors.dart';
import '../providers/settings_providers.dart';
import '../../data/settings_data.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeModeAsync = ref.watch(themeModeProvider);
    final languageAsync = ref.watch(languageCodeProvider);
    final notificationsAsync = ref.watch(notificationsEnabledProvider);
    final autoRefreshAsync = ref.watch(autoRefreshEnabledProvider);
    final supabaseStatusAsync = ref.watch(supabaseStatusProvider);
    final appInfo = ref.watch(appInfoProvider);
    final supportedLanguages = ref.watch(supportedLanguagesProvider);

    return Scaffold(
      backgroundColor: AppColors.getBackground(isDark),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ═══ Header ═══
            Text(
              context.tr('settings.title'),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              context.tr('settings.subtitle'),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.getSecondaryText(isDark),
                  ),
            ),
            const SizedBox(height: 32),

            // ═══ Appearance Section ═══
            _SectionHeader(
              icon: Icons.palette_outlined,
              title: context.tr('settings.appearance'),
              subtitle: context.tr('settings.appearance_subtitle'),
              isDark: isDark,
            ),
            const SizedBox(height: 12),
            _SettingsCard(
              isDark: isDark,
              child: Column(
                children: [
                  themeModeAsync.when(
                    data: (mode) => _ThemeSelector(
                      currentMode: mode,
                      onChanged: (newMode) async {
                        await ref.read(setThemeModeProvider)(newMode);
                      },
                      isDark: isDark,
                    ),
                    loading: () => const _SettingsLoadingTile(),
                    error: (e, _) => _ErrorTile(error: e.toString(), isDark: isDark),
                  ),
                  const Divider(height: 1, thickness: 1),
                  languageAsync.when(
                    data: (code) => _LanguageSelector(
                      currentCode: code,
                      languages: supportedLanguages,
                      onChanged: (newCode) async {
                        await ref.read(setLanguageCodeProvider)(newCode);
                        if (context.mounted) {
                          final language = supportedLanguages.firstWhere(
                            (l) => l.code == newCode,
                            orElse: () => supportedLanguages.first,
                          );
                          await context.setLocale(language.locale);
                        }
                      },
                      isDark: isDark,
                    ),
                    loading: () => const _SettingsLoadingTile(),
                    error: (e, _) => _ErrorTile(error: e.toString(), isDark: isDark),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ═══ Notifications Section ═══
            _SectionHeader(
              icon: Icons.notifications_outlined,
              title: context.tr('settings.notifications'),
              subtitle: context.tr('settings.notifications_subtitle'),
              isDark: isDark,
            ),
            const SizedBox(height: 12),
            _SettingsCard(
              isDark: isDark,
              child: Column(
                children: [
                  notificationsAsync.when(
                    data: (enabled) => _ToggleTile(
                      icon: Icons.notifications_active_outlined,
                      title: context.tr('settings.enable_notifications'),
                      subtitle: context.tr('settings.enable_notifications_desc'),
                      value: enabled,
                      onChanged: (value) async {
                        await ref.read(setNotificationsEnabledProvider)(value);
                      },
                      isDark: isDark,
                    ),
                    loading: () => const _SettingsLoadingTile(),
                    error: (e, _) => _ErrorTile(error: e.toString(), isDark: isDark),
                  ),
                  const Divider(height: 1, thickness: 1),
                  autoRefreshAsync.when(
                    data: (enabled) => _ToggleTile(
                      icon: Icons.refresh,
                      title: context.tr('settings.auto_refresh'),
                      subtitle: context.tr('settings.auto_refresh_desc'),
                      value: enabled,
                      onChanged: (value) async {
                        await ref.read(setAutoRefreshEnabledProvider)(value);
                      },
                      isDark: isDark,
                    ),
                    loading: () => const _SettingsLoadingTile(),
                    error: (e, _) => _ErrorTile(error: e.toString(), isDark: isDark),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ═══ Connection Section ═══
            _SectionHeader(
              icon: Icons.cloud_outlined,
              title: context.tr('settings.connection'),
              subtitle: context.tr('settings.connection_subtitle'),
              isDark: isDark,
            ),
            const SizedBox(height: 12),
            supabaseStatusAsync.when(
              data: (status) => _SettingsCard(
                isDark: isDark,
                child: _SupabaseStatusTile(status: status, isDark: isDark),
              ),
              loading: () => const _SettingsCard(isDark: true, child: _SettingsLoadingTile()),
              error: (e, _) => _SettingsCard(
                isDark: isDark,
                child: _ErrorTile(error: e.toString(), isDark: isDark),
              ),
            ),
            const SizedBox(height: 24),

            // ═══ Data Management Section ═══
            _SectionHeader(
              icon: Icons.storage_outlined,
              title: context.tr('settings.data_management'),
              subtitle: context.tr('settings.data_management_subtitle'),
              isDark: isDark,
            ),
            const SizedBox(height: 12),
            _SettingsCard(
              isDark: isDark,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.dangerBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(
                    Icons.cleaning_services_outlined,
                    color: AppColors.danger,
                    size: 16,
                  ),
                ),
                title: Text(
                  context.tr('settings.clear_cache'),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                subtitle: Text(
                  context.tr('settings.clear_cache_desc'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.getSecondaryText(isDark),
                      ),
                ),
                trailing: Icon(Icons.chevron_right, size: 18, color: AppColors.getSecondaryText(isDark)),
                onTap: () => _showClearCacheDialog(context, ref, isDark),
              ),
            ),
            const SizedBox(height: 24),

            // ═══ About Section ═══
            _SectionHeader(
              icon: Icons.info_outline,
              title: context.tr('settings.about'),
              subtitle: context.tr('settings.about_subtitle'),
              isDark: isDark,
            ),
            const SizedBox(height: 12),
            _SettingsCard(
              isDark: isDark,
              child: Column(
                children: [
                  _AboutTile(
                    icon: Icons.apps,
                    label: context.tr('settings.app_name'),
                    value: appInfo.name,
                    isDark: isDark,
                  ),
                  const Divider(height: 1, thickness: 1),
                  _AboutTile(
                    icon: Icons.tag,
                    label: context.tr('settings.version'),
                    value: appInfo.fullVersion,
                    isDark: isDark,
                  ),
                  const Divider(height: 1, thickness: 1),
                  _AboutTile(
                    icon: Icons.description_outlined,
                    label: context.tr('settings.description'),
                    value: appInfo.description,
                    isDark: isDark,
                  ),
                  const Divider(height: 1, thickness: 1),
                  _AboutTile(
                    icon: Icons.person_outline,
                    label: context.tr('settings.author'),
                    value: appInfo.author,
                    isDark: isDark,
                  ),
                  const Divider(height: 1, thickness: 1),
                  _AboutLinkTile(
                    icon: Icons.language,
                    label: context.tr('settings.website'),
                    url: appInfo.website,
                    isDark: isDark,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // ═══ Footer ═══
            Center(
              child: Text(
                appInfo.copyright,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.getSecondaryText(isDark).withOpacity(0.7),
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showClearCacheDialog(BuildContext context, WidgetRef ref, bool isDark) {
    showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.getSurface(isDark),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.getBorder(isDark)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('settings.clear_cache_title'),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 12),
              Text(
                context.tr('settings.clear_cache_confirm'),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.getSecondaryText(isDark),
                    ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: Text(
                      context.tr('common.cancel'),
                      style: TextStyle(color: AppColors.getSecondaryText(isDark)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(dialogContext);
                      final result = await ref.read(clearCacheProvider)();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              result ? context.tr('settings.cache_cleared') : context.tr('settings.cache_clear_failed'),
                            ),
                            backgroundColor: AppColors.getSurface(isDark),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.danger,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Text(context.tr('common.delete'), style: const TextStyle(fontSize: 13)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════
// SETTINGS CARD
// ═══════════════════════════════════════════
class _SettingsCard extends StatelessWidget {
  final Widget child;
  final bool isDark;

  const _SettingsCard({required this.child, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.getSurface(isDark),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.getBorder(isDark)),
      ),
      child: child,
    );
  }
}

// ═══════════════════════════════════════════
// SECTION HEADER
// ═══════════════════════════════════════════
class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isDark;

  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.infoBg,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(icon, color: AppColors.info, size: 16),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.getSecondaryText(isDark),
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════
// THEME SELECTOR
// ═══════════════════════════════════════════
class _ThemeSelector extends StatelessWidget {
  final ThemeMode currentMode;
  final Function(ThemeMode) onChanged;
  final bool isDark;

  const _ThemeSelector({required this.currentMode, required this.onChanged, required this.isDark});

  @override
  Widget build(BuildContext context) {
    IconData icon;
    String label;
    switch (currentMode) {
      case ThemeMode.light:
        icon = Icons.light_mode;
        label = context.tr('settings.theme_light');
        break;
      case ThemeMode.dark:
        icon = Icons.dark_mode;
        label = context.tr('settings.theme_dark');
        break;
      case ThemeMode.system:
        icon = Icons.settings_brightness;
        label = context.tr('settings.theme_system');
        break;
    }

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: AppColors.infoBg,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon, color: AppColors.info, size: 16),
      ),
      title: Text(
        context.tr('settings.theme'),
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.getSecondaryText(isDark)),
      ),
      trailing: PopupMenuButton<ThemeMode>(
        initialValue: currentMode,
        onSelected: onChanged,
        itemBuilder: (context) => [
          PopupMenuItem(
            value: ThemeMode.dark,
            child: Row(
              children: [
                const Icon(Icons.dark_mode, size: 16),
                const SizedBox(width: 8),
                Text(context.tr('settings.theme_dark')),
              ],
            ),
          ),
          PopupMenuItem(
            value: ThemeMode.light,
            child: Row(
              children: [
                const Icon(Icons.light_mode, size: 16),
                const SizedBox(width: 8),
                Text(context.tr('settings.theme_light')),
              ],
            ),
          ),
          PopupMenuItem(
            value: ThemeMode.system,
            child: Row(
              children: [
                const Icon(Icons.settings_brightness, size: 16),
                const SizedBox(width: 8),
                Text(context.tr('settings.theme_system')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════
// LANGUAGE SELECTOR
// ═══════════════════════════════════════════
class _LanguageSelector extends StatelessWidget {
  final String currentCode;
  final List<SupportedLanguage> languages;
  final Function(String) onChanged;
  final bool isDark;

  const _LanguageSelector({required this.currentCode, required this.languages, required this.onChanged, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final currentLang = languages.firstWhere(
      (l) => l.code == currentCode,
      orElse: () => languages.first,
    );

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: AppColors.successBg,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(currentLang.flag, style: const TextStyle(fontSize: 16)),
      ),
      title: Text(
        context.tr('settings.language'),
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        currentLang.name,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.getSecondaryText(isDark)),
      ),
      trailing: PopupMenuButton<String>(
        initialValue: currentCode,
        onSelected: onChanged,
        itemBuilder: (context) => languages.map((lang) {
          return PopupMenuItem(
            value: lang.code,
            child: Row(
              children: [
                Text(lang.flag, style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 8),
                Text(lang.name),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ═══════════════════════════════════════════
// TOGGLE TILE
// ═══════════════════════════════════════════
class _ToggleTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final Function(bool) onChanged;
  final bool isDark;

  const _ToggleTile({required this.icon, required this.title, required this.subtitle, required this.value, required this.onChanged, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      secondary: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: AppColors.warningBg,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon, color: AppColors.warning, size: 16),
      ),
      title: Text(
        title,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        subtitle,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.getSecondaryText(isDark)),
      ),
      value: value,
      onChanged: onChanged,
    );
  }
}

// ═══════════════════════════════════════════
// SUPABASE STATUS TILE
// ═══════════════════════════════════════════
class _SupabaseStatusTile extends StatelessWidget {
  final SupabaseStatus status;
  final bool isDark;

  const _SupabaseStatusTile({required this.status, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: status.statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(status.statusIcon, color: status.statusColor, size: 16),
          ),
          title: Text(
            context.tr('settings.supabase_status'),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            status.statusText,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: status.statusColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        if (status.url != null && status.isConnected)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Icon(Icons.link, size: 12, color: AppColors.getSecondaryText(isDark)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    status.url!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.getSecondaryText(isDark),
                      fontFamily: 'monospace',
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ═══════════════════════════════════════════
// ABOUT TILE
// ═══════════════════════════════════════════
class _AboutTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isDark;

  const _AboutTile({required this.icon, required this.label, required this.value, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.getSecondaryText(isDark)),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.getSecondaryText(isDark)),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w500),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutLinkTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String url;
  final bool isDark;

  const _AboutLinkTile({required this.icon, required this.label, required this.url, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final uri = Uri.parse(url);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Icon(icon, size: 16, color: AppColors.info),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.info,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const Icon(Icons.open_in_new, size: 14, color: AppColors.info),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════
// LOADING & ERROR WIDGETS
// ═══════════════════════════════════════════
class _SettingsLoadingTile extends StatelessWidget {
  const _SettingsLoadingTile();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(16.0),
      child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
    );
  }
}

class _ErrorTile extends StatelessWidget {
  final String error;
  final bool isDark;

  const _ErrorTile({required this.error, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.danger, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Error: $error',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
  }
}