import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/api_client.dart';
import '../../../core/api_config.dart';
import '../../../l10n/app_localizations.dart';
import '../../../state/auth_state.dart';
import '../../../state/locale_state.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  late final TextEditingController _urlController;
  late final TextEditingController _assistantUrlController;
  late final TextEditingController _nameController;
  late final TextEditingController _surnameController;
  bool _savingProfile = false;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: ApiConfig.baseUrl);
    _assistantUrlController = TextEditingController(text: ApiConfig.assistantUrl);
    final user = ref.read(authProvider).user;
    _nameController = TextEditingController(text: user?.name ?? '');
    _surnameController = TextEditingController(text: user?.surname ?? '');
  }

  @override
  void dispose() {
    _urlController.dispose();
    _assistantUrlController.dispose();
    _nameController.dispose();
    _surnameController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    final name = _nameController.text.trim();
    final surname = _surnameController.text.trim();
    if (name.isEmpty || surname.isEmpty) return;
    setState(() => _savingProfile = true);
    try {
      final token = ref.read(authProvider).token;
      final client = ApiClient(token: token);
      final response = await client.put('/auth/me', body: {'name': name, 'surname': surname});
      if (!mounted) return;
      if (response.statusCode == 200) {
        final updated = AuthUser.fromJson(json.decode(response.body));
        ref.read(authProvider.notifier).updateUser(updated);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.profileSaved), backgroundColor: Colors.green),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error ${response.statusCode}: ${response.body}'), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _savingProfile = false);
    }
  }

  Future<void> _saveUrl() async {
    final url = _urlController.text.trim();
    final assistantUrl = _assistantUrlController.text.trim();
    if (url.isEmpty || !url.startsWith('http')) {
      final t = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.invalidUrl), backgroundColor: Colors.red),
      );
      return;
    }

    await ApiConfig.setBaseUrl(url);
    if (assistantUrl.isNotEmpty && assistantUrl.startsWith('http')) {
      await ApiConfig.setAssistantUrl(assistantUrl);
    }

    if (!mounted) return;
    final t = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(t.backendUrlSaved), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final currentLocale = ref.watch(localeProvider);

    return Scaffold(
      appBar: AppBar(
        leading: kIsWeb ? null : IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              context.go('/dashboard');
            }
          },
        ),
        title: Text(t.settings),
      ),
      body: kIsWeb
          ? Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 700), child: _buildBody(t, theme, currentLocale)))
          : _buildBody(t, theme, currentLocale),
    );
  }

  Widget _buildBody(AppLocalizations t, ThemeData theme, Locale currentLocale) {
    return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.language, size: 22),
                      const SizedBox(width: 8),
                      Text(t.language, style: theme.textTheme.titleMedium),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _LanguageTile(
                    flag: '🇸🇰',
                    label: t.slovak,
                    selected: currentLocale.languageCode == 'sk',
                    onTap: () =>
                        ref.read(localeProvider.notifier).setLocale(const Locale('sk')),
                  ),
                  _LanguageTile(
                    flag: '🇬🇧',
                    label: t.english,
                    selected: currentLocale.languageCode == 'en',
                    onTap: () =>
                        ref.read(localeProvider.notifier).setLocale(const Locale('en')),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          if (ref.watch(authProvider).isAuthenticated) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.person_outline, size: 22),
                        const SizedBox(width: 8),
                        Text(t.profile, style: theme.textTheme.titleMedium),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: t.name,
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _surnameController,
                      decoration: InputDecoration(
                        labelText: t.surname,
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _savingProfile ? null : _saveProfile,
                        icon: _savingProfile
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.save, size: 18),
                        label: Text(t.save),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const Icon(Icons.lock_outline),
                title: Text(t.changePassword),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/settings/change-password'),
              ),
            ),
            const SizedBox(height: 16),
          ],

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.dns, size: 22),
                      const SizedBox(width: 8),
                      Text(t.backendUrl, style: theme.textTheme.titleMedium),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _urlController,
                    decoration: InputDecoration(
                      hintText: t.backendUrlHint,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    keyboardType: TextInputType.url,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.smart_toy, size: 22),
                      const SizedBox(width: 8),
                      Text(t.assistantUrl, style: theme.textTheme.titleSmall),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _assistantUrlController,
                    decoration: InputDecoration(
                      hintText: t.assistantUrlHint,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    keyboardType: TextInputType.url,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _saveUrl,
                      icon: const Icon(Icons.save, size: 18),
                      label: Text(t.save),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
  }
}

class _LanguageTile extends StatelessWidget {
  final String flag;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LanguageTile({
    required this.flag,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Text(flag, style: const TextStyle(fontSize: 24)),
      title: Text(label),
      trailing: selected
          ? Icon(Icons.check_circle, color: Theme.of(context).colorScheme.primary)
          : const Icon(Icons.circle_outlined, color: Colors.grey),
      onTap: onTap,
    );
  }
}
