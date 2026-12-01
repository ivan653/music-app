import 'package:flutter/material.dart';
import 'package:music_player/auth_controller.dart';
import 'package:music_player/data_types/user.dart';
import 'package:provider/provider.dart';

class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({super.key});

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  List<User> _users = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final users = await context.read<AuthController>().adminFetchUsers();
      if (!mounted) return;
      setState(() => _users = users);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updateStatus(User user, String newStatus) async {
    try {
      await context.read<AuthController>().adminUpdateUserStatus(
            user.id,
            newStatus,
          );
      await _loadUsers();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Помилка: $e')),
      );
    }
  }

  Future<void> _updateRole(User user, String newRole) async {
    try {
      await context.read<AuthController>().adminUpdateUserRole(
            user.id,
            newRole,
          );
      await _loadUsers();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Помилка: $e')),
      );
    }
  }

  Future<void> _deleteUser(User user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Видалити користувача?'),
        content: Text('Видалити акаунт "${user.username}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Скасувати'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Видалити', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await context.read<AuthController>().adminDeleteUser(user.id);
      await _loadUsers();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Помилка: $e')),
      );
    }
  }

  Future<void> _showCreateUserDialog() async {
    final usernameController = TextEditingController();
    final passwordController = TextEditingController();
    String selectedRole = 'USER';

    final created = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Створити користувача'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: usernameController,
                    decoration: const InputDecoration(labelText: 'Логін'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Пароль (мін. 6)'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedRole,
                    decoration: const InputDecoration(labelText: 'Роль'),
                    items: const [
                      DropdownMenuItem(value: 'USER', child: Text('USER')),
                      DropdownMenuItem(value: 'ADMIN', child: Text('ADMIN')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => selectedRole = value);
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Скасувати'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    try {
                      await context.read<AuthController>().adminCreateUser(
                            username: usernameController.text,
                            password: passwordController.text,
                            role: selectedRole,
                            status: 'ACTIVE',
                          );
                      if (context.mounted) Navigator.pop(context, true);
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('$e')),
                        );
                      }
                    }
                  },
                  child: const Text('Створити'),
                ),
              ],
            );
          },
        );
      },
    );

    usernameController.dispose();
    passwordController.dispose();

    if (created == true) {
      await _loadUsers();
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'ACTIVE':
        return Colors.green;
      case 'PENDING':
        return Colors.orange;
      case 'DISABLED':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.watch<AuthController>().currentUser?.id;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Керування користувачами'),
        backgroundColor: Theme.of(context).secondaryHeaderColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadUsers,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateUserDialog,
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.black,
        child: const Icon(Icons.person_add),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : ListView.separated(
                  itemCount: _users.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final user = _users[index];
                    final isSelf = user.id == currentUserId;

                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: _statusColor(user.status),
                        foregroundColor: Colors.white,
                        child: Icon(
                          user.isAdmin ? Icons.admin_panel_settings : Icons.person,
                        ),
                      ),
                      title: Text(
                        isSelf ? '${user.username} (Ви)' : user.username,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text('Роль: ${user.role} • Статус: ${user.status}'),
                      trailing: isSelf
                          ? null
                          : PopupMenuButton<String>(
                              onSelected: (action) {
                                switch (action) {
                                  case 'approve':
                                    _updateStatus(user, 'ACTIVE');
                                    break;
                                  case 'disable':
                                    _updateStatus(user, 'DISABLED');
                                    break;
                                  case 'make_admin':
                                    _updateRole(user, 'ADMIN');
                                    break;
                                  case 'make_user':
                                    _updateRole(user, 'USER');
                                    break;
                                  case 'delete':
                                    _deleteUser(user);
                                    break;
                                }
                              },
                              itemBuilder: (context) => [
                                if (!user.isActive)
                                  const PopupMenuItem(
                                    value: 'approve',
                                    child: Text('Активувати / Схвалити'),
                                  ),
                                if (!user.isDisabled)
                                  const PopupMenuItem(
                                    value: 'disable',
                                    child: Text('Заблокувати'),
                                  ),
                                if (!user.isAdmin)
                                  const PopupMenuItem(
                                    value: 'make_admin',
                                    child: Text('Зробити адміністратором'),
                                  ),
                                if (user.isAdmin)
                                  const PopupMenuItem(
                                    value: 'make_user',
                                    child: Text('Зробити звичайним користувачем'),
                                  ),
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Text(
                                    'Видалити',
                                    style: TextStyle(color: Colors.red),
                                  ),
                                ),
                              ],
                            ),
                    );
                  },
                ),
    );
  }
}
