import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../auth/data/auth_repository.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../l10n/app_localizations.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final nameC = TextEditingController();
  final surnameC = TextEditingController();
  final emailC = TextEditingController();
  final passC = TextEditingController();
  final repo = AuthRepository();
  bool loading = false;
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    nameC.dispose();
    surnameC.dispose();
    emailC.dispose();
    passC.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.asset(
                          'assets/images/logo.png',
                          width: 80,
                          height: 80,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(t.registration, style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 16),
                      AppTextField(
                        label: t.name,
                        controller: nameC,
                        requiredField: true,
                        validator: (v) => (v ?? '').trim().isEmpty ? t.nameRequired : null,
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: t.surname,
                        controller: surnameC,
                        requiredField: true,
                        validator: (v) => (v ?? '').trim().isEmpty ? t.surnameRequired : null,
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: t.email,
                        controller: emailC,
                        requiredField: true,
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) {
                          final s = (v ?? '').trim();
                          if (s.isEmpty) return t.emailRequired;
                          if (!s.contains('@')) return t.emailInvalid;
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: t.passwordMin6,
                        controller: passC,
                        requiredField: true,
                        obscure: true,
                        validator: (v) {
                          final s = v ?? '';
                          if (s.isEmpty) return t.passwordRequired;
                          if (s.length < 6) return t.passwordTooShort;
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: loading ? null : () async {
                            if (!_formKey.currentState!.validate()) return;
                            setState(() => loading = true);
                            final result = await repo.register(
                              emailC.text.trim(),
                              passC.text,
                              name: nameC.text.trim(),
                              surname: surnameC.text.trim(),
                            );
                            setState(() => loading = false);
                            if (!mounted) return;
                            if (result == 'success') {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(t.registrationSent)),
                              );
                              context.go('/login');
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(t.registrationFailed)),
                              );
                            }
                          },
                          child: Text(loading ? t.registering : t.register),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () => context.go('/login'),
                        child: Text(t.hasAccount),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
