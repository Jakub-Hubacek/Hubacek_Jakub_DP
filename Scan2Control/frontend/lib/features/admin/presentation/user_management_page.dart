import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/api_client.dart';
import '../../../l10n/app_localizations.dart';
import '../../../state/auth_state.dart';

class UserManagementPage extends ConsumerStatefulWidget {
  const UserManagementPage({super.key});

  @override
  ConsumerState<UserManagementPage> createState() => _UserManagementPageState();
}

class _UserManagementPageState extends ConsumerState<UserManagementPage> {
  List<Map<String, dynamic>> _pendingUsers = [];
  List<Map<String, dynamic>> _approvedUsers = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  ApiClient get _client => ApiClient(token: ref.read(authProvider).token);

  Future<void> _loadUsers() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final response = await _client.get('/users/');
      if (response.statusCode == 200) {
        final List<dynamic> all = json.decode(response.body);
        final users = all.cast<Map<String, dynamic>>();
        setState(() {
          _pendingUsers = users.where((u) => u['is_approved'] == false).toList();
          _approvedUsers = users.where((u) => u['is_approved'] == true).toList();
          _loading = false;
        });
      } else {
        setState(() {
          _error = 'Error: ${response.statusCode}';
          _loading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _approveUser(int userId, String role) async {
    final response = await _client.post('/users/$userId/approve', body: {'role': role});
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;
    if (response.statusCode == 200) {
      _showSnack(t.userApproved, Colors.green);
      _loadUsers();
    }
  }

  Future<void> _changeRole(int userId, String role) async {
    final response = await _client.put('/users/$userId/role', body: {'role': role});
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;
    if (response.statusCode == 200) {
      _showSnack(t.roleChanged, Colors.green);
      _loadUsers();
    }
  }

  Future<void> _deleteUser(int userId) async {
    final response = await _client.delete('/users/$userId');
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;
    if (response.statusCode == 204) {
      _showSnack(t.userDeleted, Colors.green);
      _loadUsers();
    }
  }

  Future<void> _createUser(String email, String password, String role, String name, String surname) async {
    final response = await _client.post('/users/', body: {
      'email': email,
      'password': password,
      'role': role,
      'name': name,
      'surname': surname,
    });
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;
    if (response.statusCode == 201) {
      _showSnack(t.userCreated, Colors.green);
      _loadUsers();
    } else if (response.statusCode == 400) {
      _showSnack(t.userAlreadyExists, Colors.orange);
    }
  }

  Future<void> _updateUser(int userId, {String? name, String? surname, String? email}) async {
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (surname != null) body['surname'] = surname;
    if (email != null) body['email'] = email;
    final response = await _client.put('/users/$userId', body: body);
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;
    if (response.statusCode == 200) {
      _showSnack(t.userUpdated, Colors.green);
      _loadUsers();
    } else if (response.statusCode == 400) {
      _showSnack(t.userAlreadyExists, Colors.orange);
    }
  }

  Future<void> _resetPassword(int userId, String newPassword) async {
    final response = await _client.post('/users/$userId/reset-password', body: {
      'new_password': newPassword,
    });
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;
    if (response.statusCode == 200) {
      _showSnack(t.passwordReset, Colors.green);
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color),
    );
  }

  void _showApproveDialog(Map<String, dynamic> user) {
    _showRolePickerDialog(
      title: '${AppLocalizations.of(context)!.approve}: ${user['email']}',
      initialRole: 'operator',
      confirmLabel: AppLocalizations.of(context)!.approve,
      onConfirm: (role) => _approveUser(user['id'], role),
    );
  }

  void _showEditRoleDialog(Map<String, dynamic> user) {
    _showRolePickerDialog(
      title: '${AppLocalizations.of(context)!.editRole}: ${user['email']}',
      initialRole: user['role'] ?? 'operator',
      confirmLabel: AppLocalizations.of(context)!.save,
      onConfirm: (role) => _changeRole(user['id'], role),
    );
  }

  void _showRolePickerDialog({
    required String title,
    required String initialRole,
    required String confirmLabel,
    required void Function(String role) onConfirm,
  }) {
    final t = AppLocalizations.of(context)!;
    String selectedRole = initialRole;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.selectRole),
              const SizedBox(height: 8),
              ...['operator', 'admin', 'manager', 'maintenance'].map((role) {
                return RadioListTile<String>(
                  title: Text(_localizedRole(role, t)),
                  value: role,
                  groupValue: selectedRole,
                  onChanged: (v) => setDialogState(() => selectedRole = v!),
                  dense: true,
                );
              }),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(t.cancel),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                onConfirm(selectedRole);
              },
              child: Text(confirmLabel),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteDialog(Map<String, dynamic> user) {
    final t = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.warning, color: Colors.red, size: 36),
        title: Text(t.deleteUser),
        content: Text(t.deleteUserConfirm(user['email'] ?? '')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(ctx);
              _deleteUser(user['id']);
            },
            child: Text(t.delete),
          ),
        ],
      ),
    );
  }

  void _showResetPasswordDialog(Map<String, dynamic> user) {
    final t = AppLocalizations.of(context)!;
    final passC = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.lock_reset, color: Colors.orange, size: 36),
        title: Text(t.resetPassword),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(t.resetPasswordConfirm(user['email'] ?? '')),
            const SizedBox(height: 12),
            TextField(
              controller: passC,
              decoration: InputDecoration(
                labelText: t.newPassword,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              obscureText: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t.cancel),
          ),
          FilledButton(
            onPressed: () {
              final pass = passC.text;
              if (pass.isEmpty) return;
              Navigator.pop(ctx);
              _resetPassword(user['id'], pass);
            },
            child: Text(t.resetPassword),
          ),
        ],
      ),
    );
  }

  void _showEditUserDialog(Map<String, dynamic> user) {
    final t = AppLocalizations.of(context)!;
    final nameC = TextEditingController(text: user['name'] ?? '');
    final surnameC = TextEditingController(text: user['surname'] ?? '');
    final emailC = TextEditingController(text: user['email'] ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.editUser),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameC,
                decoration: InputDecoration(
                  labelText: t.name,
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: surnameC,
                decoration: InputDecoration(
                  labelText: t.surname,
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailC,
                decoration: InputDecoration(
                  labelText: t.email,
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
                keyboardType: TextInputType.emailAddress,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t.cancel),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              _updateUser(
                user['id'],
                name: nameC.text.trim(),
                surname: surnameC.text.trim(),
                email: emailC.text.trim(),
              );
            },
            child: Text(t.save),
          ),
        ],
      ),
    );
  }

  void _showCreateDialog() {
    final t = AppLocalizations.of(context)!;
    final nameC = TextEditingController();
    final surnameC = TextEditingController();
    final emailC = TextEditingController();
    final passC = TextEditingController();
    String selectedRole = 'operator';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(t.addUser),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameC,
                  decoration: InputDecoration(
                    labelText: t.name,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: surnameC,
                  decoration: InputDecoration(
                    labelText: t.surname,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailC,
                  decoration: InputDecoration(
                    labelText: t.email,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passC,
                  decoration: InputDecoration(
                    labelText: t.password,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  obscureText: true,
                ),
                const SizedBox(height: 12),
                ...['operator', 'admin', 'manager', 'maintenance'].map((role) {
                  return RadioListTile<String>(
                    title: Text(_localizedRole(role, t)),
                    value: role,
                    groupValue: selectedRole,
                    onChanged: (v) => setDialogState(() => selectedRole = v!),
                    dense: true,
                  );
                }),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(t.cancel),
            ),
            FilledButton(
              onPressed: () {
                final name = nameC.text.trim();
                final surname = surnameC.text.trim();
                final email = emailC.text.trim();
                final pass = passC.text;
                if (email.isEmpty || pass.isEmpty) return;
                Navigator.pop(ctx);
                _createUser(email, pass, selectedRole, name, surname);
              },
              child: Text(t.addUser),
            ),
          ],
        ),
      ),
    );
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

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final currentUserId = ref.read(authProvider).user?.id;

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
        title: Text(t.userManagement),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadUsers),
          IconButton(
            icon: const Icon(Icons.person_add),
            tooltip: t.addUser,
            onPressed: _showCreateDialog,
          ),
        ],
      ),
      body: kIsWeb
          ? Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 900), child: _buildBody(t, currentUserId)))
          : _buildBody(t, currentUserId),
    );
  }

  Widget _buildBody(AppLocalizations t, int? currentUserId) {
    return _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
            ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
            : RefreshIndicator(
                onRefresh: _loadUsers,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                    children: [
                      Text(
                        t.pendingApproval,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 8),
                      if (_pendingUsers.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Center(
                              child: Text(t.noPendingUsers, style: TextStyle(color: Colors.grey[500])),
                            ),
                          ),
                        )
                      else
                        ..._pendingUsers.map((user) {
                          final pendingName = [user['name'] ?? '', user['surname'] ?? '']
                              .where((s) => s.isNotEmpty)
                              .join(' ');
                          return Card(
                              child: ListTile(
                                leading: const CircleAvatar(
                                  backgroundColor: Colors.orange,
                                  child: Icon(Icons.hourglass_top, color: Colors.white),
                                ),
                                title: Text(pendingName.isNotEmpty ? pendingName : user['email']),
                                subtitle: Text(
                                  '${user['email']} • ${user['created_at']?.toString().substring(0, 10) ?? ''}',
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.check_circle, color: Colors.green),
                                      tooltip: t.approve,
                                      onPressed: () => _showApproveDialog(user),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.cancel, color: Colors.red),
                                      tooltip: t.reject,
                                      onPressed: () => _showDeleteDialog(user),
                                    ),
                                  ],
                                ),
                              ),
                            );
                        }),

                      const SizedBox(height: 24),

                      Text(
                        t.approvedUsers,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 8),
                      ..._approvedUsers.map((user) {
                        final isSelf = user['id'] == currentUserId;
                        final fullName = [user['name'] ?? '', user['surname'] ?? '']
                            .where((s) => s.isNotEmpty)
                            .join(' ');
                        final displayName = fullName.isNotEmpty ? fullName : user['email'];
                        return Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: isSelf
                                  ? Colors.green
                                  : Theme.of(context).colorScheme.primary,
                              child: Text(
                                (user['name'] ?? user['email'] ?? '?').toString().substring(0, 1).toUpperCase(),
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                              ),
                            ),
                            title: Text(displayName),
                            subtitle: Text('${user['email']} • ${_localizedRole(user['role'] ?? '', t)}'),
                            trailing: isSelf
                                ? null
                                : PopupMenuButton<String>(
                                    onSelected: (action) {
                                      if (action == 'edit_user') {
                                        _showEditUserDialog(user);
                                      } else if (action == 'edit_role') {
                                        _showEditRoleDialog(user);
                                      } else if (action == 'reset_password') {
                                        _showResetPasswordDialog(user);
                                      } else if (action == 'delete') {
                                        _showDeleteDialog(user);
                                      }
                                    },
                                    itemBuilder: (_) => [
                                      PopupMenuItem(
                                        value: 'edit_user',
                                        child: Row(
                                          children: [
                                            const Icon(Icons.person, size: 20),
                                            const SizedBox(width: 8),
                                            Text(t.editUser),
                                          ],
                                        ),
                                      ),
                                      PopupMenuItem(
                                        value: 'edit_role',
                                        child: Row(
                                          children: [
                                            const Icon(Icons.badge, size: 20),
                                            const SizedBox(width: 8),
                                            Text(t.editRole),
                                          ],
                                        ),
                                      ),
                                      PopupMenuItem(
                                        value: 'reset_password',
                                        child: Row(
                                          children: [
                                            const Icon(Icons.lock_reset, size: 20, color: Colors.orange),
                                            const SizedBox(width: 8),
                                            Text(t.resetPassword),
                                          ],
                                        ),
                                      ),
                                      PopupMenuItem(
                                        value: 'delete',
                                        child: Row(
                                          children: [
                                            const Icon(Icons.delete, size: 20, color: Colors.red),
                                            const SizedBox(width: 8),
                                            Text(t.deleteUser, style: const TextStyle(color: Colors.red)),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        );
                      }),
                      const SizedBox(height: 16),
                    ],
                  ),
                );
  }
}
