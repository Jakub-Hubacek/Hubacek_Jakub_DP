import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';
import 'core/api_config.dart';
import 'state/auth_state.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiConfig.init();

  final container = ProviderContainer();
  await container.read(authProvider.notifier).tryRestoreSession();

  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(UncontrolledProviderScope(container: container, child: const MyApp()));
}
