import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/api_client.dart';
import '../../../l10n/app_localizations.dart';
import '../../../state/auth_state.dart';

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  bool? _backendOnline;
  Map<String, dynamic>? _stats;
  Timer? _statsTimer;

  @override
  void initState() {
    super.initState();
    _checkBackend();
    _loadStats();
    _statsTimer = Timer.periodic(const Duration(seconds: 10), (_) => _loadStats());
  }

  @override
  void dispose() {
    _statsTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadStats() async {
    try {
      final token = ref.read(authProvider).token;
      final client = ApiClient(token: token);
      final response = await client.get('/plc/stats');
      if (mounted && response.statusCode == 200) {
        setState(() => _stats = json.decode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
  }

  String _localizedRole(String role, AppLocalizations t) {
    switch (role) {
      case 'admin': return t.roleAdmin;
      case 'operator': return t.roleOperator;
      case 'manager': return t.roleManager;
      case 'maintenance': return t.roleMaintenance;
      default: return role;
    }
  }

  Future<void> _checkBackend() async {
    try {
      final token = ref.read(authProvider).token;
      final client = ApiClient(token: token);
      final response = await client.get('/plc/health');
      if (mounted) setState(() => _backendOnline = response.statusCode == 200);
    } catch (_) {
      if (mounted) setState(() => _backendOnline = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final user = authState.user;

    return Scaffold(
      appBar: kIsWeb ? null : AppBar(
        title: Text(t.appTitle),
        actions: [
          if (_backendOnline != null)
            IconButton(
              icon: Icon(
                _backendOnline! ? Icons.cloud_done : Icons.cloud_off,
                color: _backendOnline! ? Colors.green : Colors.red,
              ),
              tooltip: _backendOnline! ? t.serverOnline : t.serverOffline,
              onPressed: _checkBackend,
            ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: t.logout,
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(t.logoutConfirm),
                  content: Text(t.logoutMessage),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(t.cancel),
                    ),
                    FilledButton(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await ref.read(authProvider.notifier).logout();
                        if (mounted) context.go('/login');
                      },
                      child: Text(t.logoutButton),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(kIsWeb ? 32 : 20),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: kIsWeb ? 900 : 420),
              child: kIsWeb ? _buildWebDashboard(t, theme, user) : Column(
                children: [
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.asset(
                      'assets/images/logo.png',
                      width: 90,
                      height: 90,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    t.appTitle,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    t.plcManagement,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[600],
                    ),
                  ),
                  if (user != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      '${t.welcome}, ${user.fullName.split(' ').first}!',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${user.email} • ${_localizedRole(user.role, t)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                  if (_backendOnline == false) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.warning_amber, size: 16, color: Colors.red),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              t.serverOffline,
                              style: const TextStyle(fontSize: 12, color: Colors.red),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (_stats != null) ...[
                    const SizedBox(height: 20),
                    _StatsRow(stats: _stats!, t: t, theme: theme),
                  ],
                  const SizedBox(height: 32),

                  // ArUco skener — operator, admin, maintenance
                  if (user != null && user.canControlLine) ...[
                    _DashboardCard(
                      icon: Icons.grid_4x4,
                      title: t.arucoScanner,
                      subtitle: t.arucoScannerDesc,
                      color: theme.colorScheme.primary,
                      onTap: () => context.push('/aruco-scanner'),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Zoznam zariadení — admin, manager, maintenance
                  if (user != null && user.canViewDevices) ...[
                    _DashboardCard(
                      icon: Icons.devices_other,
                      title: t.devices,
                      subtitle: t.devicesDesc,
                      color: theme.colorScheme.secondary,
                      onTap: () => context.push('/devices'),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Správa používateľov — admin
                  if (user != null && user.canManageUsers) ...[
                    _DashboardCard(
                      icon: Icons.people,
                      title: t.userManagement,
                      subtitle: t.userManagementDesc,
                      color: Colors.orange,
                      onTap: () => context.push('/admin/users'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  // Databáza vedomostí — admin, maintenance
                  if (user != null && user.canManageKB) ...[
                    _DashboardCard(
                      icon: Icons.menu_book,
                      title: t.knowledgeBase,
                      subtitle: t.knowledgeBaseDesc,
                      color: Colors.teal,
                      onTap: () => context.push('/admin/knowledge-base'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  // Logy príkazov — admin, manager, maintenance
                  if (user != null && user.canViewLogs) ...[
                    _DashboardCard(
                      icon: Icons.history,
                      title: t.commandLogs,
                      subtitle: t.commandLogsDesc,
                      color: Colors.indigo,
                      onTap: () => context.push('/admin/command-logs'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  // Nastavenia — všetci
                  _DashboardCard(
                    icon: Icons.settings,
                    title: t.settings,
                    subtitle: t.settingsDesc,
                    color: Colors.blueGrey,
                    onTap: () => context.push('/settings'),
                  ),
                  const SizedBox(height: 32),
                  const Divider(),
                  const SizedBox(height: 12),
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.info_outline, size: 20, color: Colors.grey[500]),
                              const SizedBox(width: 8),
                              Text(
                                t.aboutApp,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            t.appTitle,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            t.aboutDescription,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '${t.thesis}\n'
                            'Jakub\n'
                            'v1.0.0',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWebDashboard(AppLocalizations t, ThemeData theme, AuthUser? user) {
    final cards = <_DashboardCardData>[
      if (user?.canManageDevices == true || user?.canControlLine == true)
        _DashboardCardData(icon: Icons.developer_board_outlined, title: t.devices, subtitle: t.devicesDesc, color: theme.colorScheme.secondary, route: '/devices'),
      if (user?.canManageUsers == true)
        _DashboardCardData(icon: Icons.people_outline, title: t.userManagement, subtitle: t.userManagementDesc, color: Colors.orange, route: '/admin/users'),
      if (user?.canManageKB == true)
        _DashboardCardData(icon: Icons.menu_book_outlined, title: t.knowledgeBase, subtitle: t.knowledgeBaseDesc, color: Colors.teal, route: '/admin/knowledge-base'),
      if (user?.canViewLogs == true)
        _DashboardCardData(icon: Icons.history_outlined, title: t.commandLogs, subtitle: t.commandLogsDesc, color: Colors.indigo, route: '/admin/command-logs'),
      _DashboardCardData(icon: Icons.settings_outlined, title: t.settings, subtitle: t.settingsDesc, color: Colors.blueGrey, route: '/settings'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.asset('assets/images/logo.png', width: 56, height: 56),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.appTitle, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                  Text(t.plcManagement, style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey[600])),
                ],
              ),
            ),
            if (user != null) ...[
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${t.welcome}, ${user.fullName.split(' ').first}', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                  Text('${user.email} · ${_localizedRole(user.role, t)}', style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey[500])),
                ],
              ),
              const SizedBox(width: 12),
              if (_backendOnline != null)
                Tooltip(
                  message: _backendOnline! ? t.serverOnline : t.serverOffline,
                  child: Icon(_backendOnline! ? Icons.cloud_done : Icons.cloud_off,
                      color: _backendOnline! ? Colors.green : Colors.red),
                ),
            ],
          ],
        ),
        if (_backendOnline == false) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.warning_amber, size: 16, color: Colors.red),
                const SizedBox(width: 6),
                Text(t.serverOffline, style: const TextStyle(fontSize: 12, color: Colors.red)),
              ],
            ),
          ),
        ],
        if (_stats != null) ...[
          const SizedBox(height: 24),
          _StatsRow(stats: _stats!, t: t, theme: theme),
        ],
        const SizedBox(height: 32),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 2.2,
          children: cards.map((c) => _WebDashboardCard(data: c, onTap: () => context.go(c.route))).toList(),
        ),
        const SizedBox(height: 32),
        Text(t.aboutDescription, style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey[500])),
      ],
    );
  }
}

class _DashboardCardData {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final String route;
  const _DashboardCardData({required this.icon, required this.title, required this.subtitle, required this.color, required this.route});
}

class _WebDashboardCard extends StatelessWidget {
  final _DashboardCardData data;
  final VoidCallback onTap;
  const _WebDashboardCard({required this.data, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(color: data.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                child: Icon(data.icon, color: data.color, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(data.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14), overflow: TextOverflow.ellipsis),
                    Text(data.subtitle, style: TextStyle(fontSize: 11, color: Colors.grey[600]), overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _DashboardCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  final Map<String, dynamic> stats;
  final AppLocalizations t;
  final ThemeData theme;

  const _StatsRow({required this.stats, required this.t, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StatCard(
          icon: Icons.developer_board,
          label: t.statsMachines,
          value: '${stats['machines_online'] ?? 0}',
          sub: t.statsOnline,
          color: Colors.green,
          theme: theme,
        ),
        const SizedBox(width: 8),
        _StatCard(
          icon: Icons.developer_board_outlined,
          label: t.statsMachines,
          value: '${stats['machines_offline'] ?? 0}',
          sub: t.statsOffline,
          color: Colors.grey,
          theme: theme,
        ),
        const SizedBox(width: 8),
        _StatCard(
          icon: Icons.person,
          label: t.statsUsers,
          value: '${stats['users_online'] ?? 0}',
          sub: t.statsOnline,
          color: Colors.blue,
          theme: theme,
        ),
        const SizedBox(width: 8),
        _StatCard(
          icon: Icons.person_outline,
          label: t.statsUsers,
          value: '${stats['users_offline'] ?? 0}',
          sub: t.statsOffline,
          color: Colors.grey,
          theme: theme,
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String sub;
  final Color color;
  final ThemeData theme;

  const _StatCard({
    required this.icon, required this.label, required this.value,
    required this.sub, required this.color, required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Column(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 4),
              Text(value, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: color)),
              Text(label, style: theme.textTheme.labelSmall?.copyWith(color: Colors.grey[600]), overflow: TextOverflow.ellipsis),
              Text(sub, style: theme.textTheme.labelSmall?.copyWith(color: color)),
            ],
          ),
        ),
      ),
    );
  }
}
