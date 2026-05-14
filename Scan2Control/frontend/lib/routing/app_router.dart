import 'package:flutter/foundation.dart' show ChangeNotifier, kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/auth/presentation/register_page.dart';
import '../../features/dashboard/presentation/dashboard_page.dart';
import '../../features/splash/presentation/splash_page.dart';
import '../../features/aruco_scanner/presentation/aruco_scanner_page.dart';
import '../../features/plc/presentation/plc_control_page.dart';
import '../../features/plc/presentation/add_device_page.dart';
import '../../features/plc/presentation/devices_list_page.dart';
import '../../features/admin/presentation/user_management_page.dart';
import '../../features/admin/presentation/knowledge_base_page.dart';
import '../../features/admin/presentation/command_logs_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/settings/presentation/settings_change_password_page.dart';
import '../../features/auth/presentation/change_password_page.dart';
import '../../state/auth_state.dart';
import '../web/web_shell.dart';

const _publicRoutes = {'/', '/login', '/register', '/settings', '/change-password'};

final _authenticatedRoutes = <RouteBase>[
  GoRoute(path: '/dashboard', builder: (_, __) => const DashboardPage()),
  GoRoute(path: '/devices', builder: (_, __) => const DevicesListPage()),
  GoRoute(path: '/devices/add', builder: (_, __) => const AddDevicePage()),
  GoRoute(path: '/aruco-scanner', builder: (_, __) => const ArucoScannerPage()),
  GoRoute(path: '/admin/users', builder: (_, __) => const UserManagementPage()),
  GoRoute(path: '/admin/knowledge-base', builder: (_, __) => const KnowledgeBasePage()),
  GoRoute(path: '/admin/command-logs', builder: (_, __) => const CommandLogsPage()),
  GoRoute(path: '/settings', builder: (_, __) => const SettingsPage()),
  GoRoute(path: '/settings/change-password', builder: (_, __) => const SettingsChangePasswordPage()),
  GoRoute(
    path: '/device/:arucoId',
    redirect: (context, state) => kIsWeb ? '/devices' : null,
    builder: (context, state) {
      final arucoId = int.tryParse(state.pathParameters['arucoId'] ?? '0') ?? 0;
      return PlcControlPage(arucoId: arucoId);
    },
  ),
];

class _AuthNotifier extends ChangeNotifier {
  _AuthNotifier(Ref ref) {
    ref.listen(authProvider, (_, __) => notifyListeners());
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = _AuthNotifier(ref);
  return GoRouter(
    initialLocation: '/',
    refreshListenable: notifier,
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final isPublic = _publicRoutes.contains(state.matchedLocation);
      if (!authState.isAuthenticated && !isPublic) return '/login';
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (_, __) => const SplashPage()),
      GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterPage()),
      GoRoute(path: '/change-password', builder: (_, __) => const ChangePasswordPage()),
      if (kIsWeb)
        ShellRoute(
          builder: (context, state, child) => WebShell(child: child),
          routes: _authenticatedRoutes,
        )
      else
        ..._authenticatedRoutes,
    ],
  );
});
