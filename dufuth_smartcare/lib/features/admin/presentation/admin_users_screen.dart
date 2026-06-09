import 'package:flutter/material.dart';

import '../../../core/models/admin_user.dart';
import '../../../core/services/admin_service.dart';
import '../../../core/services/api_service.dart';
import '../../../core/theme/app_theme.dart';
import 'admin_form_dialog.dart';
import 'admin_page_header.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({
    super.key,
    required this.adminService,
    required this.currentAdminUid,
  });

  final AdminService adminService;
  final String currentAdminUid;

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  late Future<List<AdminUser>> _usersFuture;
  final TextEditingController _queryController = TextEditingController();
  List<AdminUser> _cachedUsers = const [];
  String? _selectedRole;
  String? _selectedStatus;
  String? _actionMessage;
  bool _actionMessageIsError = false;
  String? _busyUserId;

  @override
  void initState() {
    super.initState();
    _usersFuture = _loadUsers();
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  Future<List<AdminUser>> _loadUsers() async {
    final users = await widget.adminService.fetchUsers(
      role: _selectedRole,
      statusFilter: _selectedStatus,
      query: _queryController.text.trim(),
    );
    if (mounted) {
      _cachedUsers = users;
    }
    return users;
  }

  Future<void> _refresh() async {
    final nextFuture = _loadUsers();
    setState(() {
      _usersFuture = nextFuture;
    });
    await nextFuture;
  }

  String _friendlyError(Object error) {
    if (error is ApiException) {
      return error.detail;
    }
    return 'We could not load user accounts right now.';
  }

  Future<void> _setUserStatus(AdminUser user, String nextStatus) async {
    final actionLabel = nextStatus == 'active' ? 'Activate' : 'Deactivate';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$actionLabel Account?'),
        content: Text(
          'Are you sure you want to ${actionLabel.toLowerCase()} ${user.displayName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: nextStatus == 'active'
                ? null
                : AdminActionButtonStyles.cautionFilled(),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(actionLabel),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    setState(() {
      _busyUserId = user.uid;
      _actionMessage = null;
      _actionMessageIsError = false;
    });

    try {
      await widget.adminService.updateUserStatus(
        userId: user.uid,
        status: nextStatus,
      );
      await _refresh();
      if (!mounted) {
        return;
      }
      setState(() {
        _actionMessage =
            '${user.displayName} has been ${nextStatus == 'active' ? 'activated' : 'deactivated'}.';
        _actionMessageIsError = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _actionMessage = _friendlyError(error);
        _actionMessageIsError = true;
      });
    } finally {
      if (mounted) {
        setState(() {
          _busyUserId = null;
        });
      }
    }
  }

  ({Color background, Color foreground}) _statusColors(String? status) {
    switch ((status ?? '').toLowerCase()) {
      case 'inactive':
        return (
          background: const Color(0xFFFEE4E2),
          foreground: const Color(0xFFB42318),
        );
      case 'active':
      default:
        return (
          background: const Color(0xFFE8FBF4),
          foreground: const Color(0xFF067647),
        );
    }
  }

  ({Color background, Color foreground}) _roleColors(String role) {
    switch (role.toLowerCase()) {
      case 'doctor':
        return (
          background: const Color(0xFFEAF2FF),
          foreground: AppTheme.brandBlue,
        );
      case 'admin':
        return (
          background: const Color(0xFFF1EDFF),
          foreground: const Color(0xFF6941C6),
        );
      case 'patient':
      default:
        return (
          background: const Color(0xFFFFF3E7),
          foreground: const Color(0xFFB54708),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FF),
      appBar: AppBar(
        title: const Text('Manage Users'),
      ),
      body: FutureBuilder<List<AdminUser>>(
        future: _usersFuture,
        builder: (context, snapshot) {
          final users = snapshot.data ?? _cachedUsers;
          final hasVisibleData = snapshot.data != null || _cachedUsers.isNotEmpty;
          final isRefreshingWithVisibleData =
              snapshot.connectionState != ConnectionState.done && hasVisibleData;

          if (snapshot.connectionState != ConnectionState.done && !hasVisibleData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError && !hasVisibleData) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 42,
                      color: Color(0xFFB42318),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _friendlyError(snapshot.error!),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppTheme.textMuted),
                    ),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: _refresh,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 100),
              children: [
                if (isRefreshingWithVisibleData) ...[
                  const LinearProgressIndicator(
                    minHeight: 3,
                    color: AppTheme.brandBlue,
                    backgroundColor: Color(0xFFDCE8FF),
                  ),
                  const SizedBox(height: 14),
                ],
                const AdminPageHeader(
                  title: 'Users',
                  description:
                      'Review patient, doctor, and admin accounts. Activate or deactivate access where appropriate.',
                  assetPath: 'assets/admin/manage_users_icon.png',
                  iconTint: Color(0xFFEAF4FF),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x12000000),
                        blurRadius: 16,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Filters',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: AppTheme.brandBlueDark,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _queryController,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          labelText: 'Search by name, email, or phone',
                          suffixIcon: IconButton(
                            onPressed: _refresh,
                            icon: const Icon(Icons.search_rounded),
                          ),
                        ),
                        onSubmitted: (_) => _refresh(),
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedRole,
                        decoration: const InputDecoration(labelText: 'Role'),
                        items: const [
                          DropdownMenuItem<String>(
                            value: '',
                            child: Text('All Roles'),
                          ),
                          DropdownMenuItem<String>(
                            value: 'patient',
                            child: Text('Patient'),
                          ),
                          DropdownMenuItem<String>(
                            value: 'doctor',
                            child: Text('Doctor'),
                          ),
                          DropdownMenuItem<String>(
                            value: 'admin',
                            child: Text('Admin'),
                          ),
                        ],
                        onChanged: (value) async {
                          setState(() {
                            _selectedRole =
                                value == null || value.isEmpty ? null : value;
                          });
                          await _refresh();
                        },
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedStatus,
                        decoration: const InputDecoration(labelText: 'Status'),
                        items: const [
                          DropdownMenuItem<String>(
                            value: '',
                            child: Text('All Statuses'),
                          ),
                          DropdownMenuItem<String>(
                            value: 'active',
                            child: Text('Active'),
                          ),
                          DropdownMenuItem<String>(
                            value: 'inactive',
                            child: Text('Inactive'),
                          ),
                        ],
                        onChanged: (value) async {
                          setState(() {
                            _selectedStatus =
                                value == null || value.isEmpty ? null : value;
                          });
                          await _refresh();
                        },
                      ),
                    ],
                  ),
                ),
                if (_actionMessage != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _actionMessageIsError
                          ? const Color(0xFFFEE4E2)
                          : const Color(0xFFE8FBF4),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      _actionMessage!,
                      style: TextStyle(
                        color: _actionMessageIsError
                            ? const Color(0xFFB42318)
                            : const Color(0xFF067647),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                if (users.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.people_outline_rounded,
                          size: 42,
                          color: AppTheme.brandBlue,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'No matching users',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.brandBlueDark,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Try another search or clear the current filters to see more accounts.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppTheme.textMuted),
                        ),
                      ],
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: users.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final user = users[index];
                      return _AdminUserCard(
                        user: user,
                        isCurrentAdmin: user.uid == widget.currentAdminUid,
                        isBusy: _busyUserId == user.uid,
                        statusColors: _statusColors(user.status),
                        roleColors: _roleColors(user.role),
                        onActivate: user.isActive
                            ? null
                            : () => _setUserStatus(user, 'active'),
                        onDeactivate: !user.isActive
                            ? null
                            : () => _setUserStatus(user, 'inactive'),
                      );
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AdminUserCard extends StatelessWidget {
  const _AdminUserCard({
    required this.user,
    required this.isCurrentAdmin,
    required this.isBusy,
    required this.statusColors,
    required this.roleColors,
    this.onActivate,
    this.onDeactivate,
  });

  final AdminUser user;
  final bool isCurrentAdmin;
  final bool isBusy;
  final ({Color background, Color foreground}) statusColors;
  final ({Color background, Color foreground}) roleColors;
  final VoidCallback? onActivate;
  final VoidCallback? onDeactivate;

  @override
  Widget build(BuildContext context) {
    final isAdmin = user.role.toLowerCase() == 'admin';
    final canChangeStatus = !isAdmin && !isCurrentAdmin;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.displayName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        color: AppTheme.brandBlueDark,
                      ),
                    ),
                    if (user.email != null && user.email!.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        user.email!,
                        style: const TextStyle(color: AppTheme.textMuted),
                      ),
                    ],
                    if (user.phone != null && user.phone!.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        user.phone!,
                        style: const TextStyle(color: AppTheme.textMuted),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _Badge(
                    label: (user.status ?? 'unknown').toUpperCase(),
                    background: statusColors.background,
                    foreground: statusColors.foreground,
                  ),
                  const SizedBox(height: 8),
                  _Badge(
                    label: user.role.toUpperCase(),
                    background: roleColors.background,
                    foreground: roleColors.foreground,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (isCurrentAdmin)
            const Text(
              'This is the admin account currently in use.',
              style: TextStyle(
                color: AppTheme.textMuted,
                fontSize: 12,
              ),
            )
          else if (isAdmin)
            const Text(
              'Admin accounts stay managed outside this screen.',
              style: TextStyle(
                color: AppTheme.textMuted,
                fontSize: 12,
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: user.isActive
                      ? OutlinedButton(
                          onPressed: null,
                          style: AdminActionButtonStyles.positive(),
                          child: const Text('Active'),
                        )
                      : OutlinedButton(
                          style: AdminActionButtonStyles.positive(),
                          onPressed: isBusy || !canChangeStatus ? null : onActivate,
                          child: Text(isBusy ? 'Saving...' : 'Activate'),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    style: AdminActionButtonStyles.caution(),
                    onPressed: isBusy || !canChangeStatus || !user.isActive
                        ? null
                        : onDeactivate,
                    child: Text(isBusy ? 'Saving...' : 'Deactivate'),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontWeight: FontWeight.w700,
          fontSize: 11,
        ),
      ),
    );
  }
}
