import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../l10n/app_localizations.dart';
import '../state/auth_state.dart';
import '../core/api_client.dart';

class WebShell extends ConsumerStatefulWidget {
  final Widget child;
  const WebShell({super.key, required this.child});

  @override
  ConsumerState<WebShell> createState() => _WebShellState();
}

class _WebShellState extends ConsumerState<WebShell> {
  bool? _backendOnline;

  @override
  void initState() {
    super.initState();
    _checkBackend();
  }

  Future<void> _checkBackend() async {
    try {
      final token = ref.read(authProvider).token;
      final response = await ApiClient(token: token).get('/plc/health');
      if (mounted) setState(() => _backendOnline = response.statusCode == 200);
    } catch (_) {
      if (mounted) setState(() => _backendOnline = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final user = ref.watch(authProvider).user;
    final location = GoRouterState.of(context).matchedLocation;

    return Scaffold(
      body: Row(
        children: [
          _Sidebar(
            currentLocation: location,
            user: user,
            t: t,
            backendOnline: _backendOnline,
            onCheckBackend: _checkBackend,
            onLogout: () => _confirmLogout(context, t),
          ),
          const VerticalDivider(width: 1, thickness: 1),
          Expanded(child: widget.child),
        ],
      ),
    );
  }

  void _confirmLogout(BuildContext context, AppLocalizations t) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.logoutConfirm),
        content: Text(t.logoutMessage),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t.cancel)),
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
  }
}

class _Sidebar extends ConsumerWidget {
  final String currentLocation;
  final AuthUser? user;
  final AppLocalizations t;
  final bool? backendOnline;
  final VoidCallback onCheckBackend;
  final VoidCallback onLogout;

  const _Sidebar({
    required this.currentLocation,
    required this.user,
    required this.t,
    required this.backendOnline,
    required this.onCheckBackend,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    final items = <_NavItem>[
      _NavItem(icon: Icons.dashboard_outlined, label: t.appTitle, route: '/dashboard'),
      if (user?.canViewDevices == true || user?.canControlLine == true)
        _NavItem(icon: Icons.developer_board_outlined, label: t.devices, route: '/devices'),
      if (user?.canManageUsers == true)
        _NavItem(icon: Icons.people_outline, label: t.userManagement, route: '/admin/users'),
      if (user?.canManageKB == true)
        _NavItem(icon: Icons.menu_book_outlined, label: t.knowledgeBase, route: '/admin/knowledge-base'),
      if (user?.canViewLogs == true)
        _NavItem(icon: Icons.history_outlined, label: t.commandLogs, route: '/admin/command-logs'),
      _NavItem(icon: Icons.settings_outlined, label: t.settings, route: '/settings'),
    ];

    return SizedBox(
      width: 220,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset('assets/images/logo.png', width: 36, height: 36),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Scan2Control',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      t.plcManagement,
                      style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey[500], fontSize: 10),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          const SizedBox(height: 8),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: items.map((item) {
                final selected = currentLocation == item.route ||
                    (item.route != '/dashboard' && currentLocation.startsWith(item.route));
                return _NavTile(item: item, selected: selected);
              }).toList(),
            ),
          ),

          const Divider(height: 1),

          if (backendOnline != null)
            InkWell(
              onTap: onCheckBackend,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    Icon(
                      backendOnline! ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
                      size: 16,
                      color: backendOnline! ? Colors.green : Colors.red,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      backendOnline! ? t.serverOnline : t.serverOffline,
                      style: TextStyle(
                        fontSize: 12,
                        color: backendOnline! ? Colors.green : Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          if (user != null)
            Container(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Text(
                      user!.fullName.isNotEmpty ? user!.fullName[0].toUpperCase() : '?',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user!.fullName.split(' ').first,
                          style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          user!.role,
                          style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey[500]),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.logout, size: 18),
                    tooltip: t.logout,
                    onPressed: onLogout,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  final String route;
  const _NavItem({required this.icon, required this.label, required this.route});
}

class _NavTile extends StatelessWidget {
  final _NavItem item;
  final bool selected;
  const _NavTile({required this.item, required this.selected});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      decoration: BoxDecoration(
        color: selected ? color.withValues(alpha: 0.10) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        dense: true,
        leading: Icon(item.icon, size: 20, color: selected ? color : Colors.grey[600]),
        title: Text(
          item.label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
            color: selected ? color : null,
          ),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        onTap: () => context.go(item.route),
      ),
    );
  }
}
