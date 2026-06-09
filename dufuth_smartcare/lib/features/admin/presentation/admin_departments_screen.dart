import 'package:flutter/material.dart';

import '../../../core/models/department.dart';
import '../../../core/services/admin_service.dart';
import '../../../core/services/api_service.dart';
import '../../../core/theme/app_theme.dart';
import 'admin_form_dialog.dart';
import 'admin_page_header.dart';

class AdminDepartmentsScreen extends StatefulWidget {
  const AdminDepartmentsScreen({
    super.key,
    required this.adminService,
  });

  final AdminService adminService;

  @override
  State<AdminDepartmentsScreen> createState() => _AdminDepartmentsScreenState();
}

class _AdminDepartmentsScreenState extends State<AdminDepartmentsScreen> {
  late Future<List<Department>> _departmentsFuture;
  List<Department> _cachedDepartments = const [];
  bool _hasLoadedDepartments = false;
  String? _message;
  bool _messageIsError = false;

  @override
  void initState() {
    super.initState();
    _departmentsFuture = _fetchDepartments();
  }

  Future<List<Department>> _fetchDepartments() async {
    final items = await widget.adminService.fetchDepartments();
    if (mounted) {
      _cachedDepartments = items;
      _hasLoadedDepartments = true;
    }
    return items;
  }

  Future<void> _refresh() async {
    final nextFuture = _fetchDepartments();
    setState(() {
      _departmentsFuture = nextFuture;
    });
    await nextFuture;
  }

  String _friendlyError(Object error) {
    if (error is ApiException) {
      return error.detail;
    }
    return 'We could not load departments right now.';
  }

  Future<void> _openDepartmentForm({Department? department}) async {
    final result = await showDialog<_DepartmentFormResult>(
      context: context,
      builder: (context) => _DepartmentDialog(
        initialDepartment: department,
      ),
    );

    if (result == null) {
      return;
    }

    try {
      if (department == null) {
        await widget.adminService.createDepartment(
          name: result.name,
          description: result.description,
          icon: result.icon,
          isActive: result.isActive,
        );
      } else {
        await widget.adminService.updateDepartment(
          departmentId: department.id,
          name: result.name,
          description: result.description,
          icon: result.icon,
          isActive: result.isActive,
        );
      }
      await _refresh();
      if (!mounted) {
        return;
      }
      setState(() {
        _message = department == null
            ? 'Department created successfully.'
            : 'Department updated successfully.';
        _messageIsError = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _message = _friendlyError(error);
        _messageIsError = true;
      });
    }
  }

  Future<void> _toggleDepartment(Department department) async {
    if (department.isActive) {
      final action = await showDialog<_DepartmentDeactivateAction>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Deactivate Department?'),
          content: Text(
            '${department.name} will disappear from patient booking screens. You can deactivate it to keep its records, or delete it completely if it has no linked doctors, slots, or appointment history.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Keep Active'),
            ),
            OutlinedButton(
              style: AdminActionButtonStyles.destructive(),
              onPressed: () => Navigator.of(context).pop(
                _DepartmentDeactivateAction.delete,
              ),
              child: const Text('Delete'),
            ),
            FilledButton(
              style: AdminActionButtonStyles.cautionFilled(),
              onPressed: () => Navigator.of(context).pop(
                _DepartmentDeactivateAction.deactivate,
              ),
              child: const Text('Deactivate'),
            ),
          ],
        ),
      );

      if (action == null) {
        return;
      }

      if (action == _DepartmentDeactivateAction.delete) {
        await _deleteDepartment(department);
        return;
      }
    }

    try {
      await widget.adminService.updateDepartment(
        departmentId: department.id,
        isActive: !department.isActive,
      );
      await _refresh();
      if (!mounted) {
        return;
      }
      setState(() {
        _message = department.isActive
            ? 'Department deactivated.'
            : 'Department activated.';
        _messageIsError = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _message = _friendlyError(error);
        _messageIsError = true;
      });
    }
  }

  Future<void> _deleteDepartment(Department department) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Department?'),
        content: Text(
          'Delete ${department.name} completely? This only works if it has no linked doctors, slots, or appointment history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: AdminActionButtonStyles.cautionFilled(),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    try {
      await widget.adminService.deleteDepartment(
        departmentId: department.id,
      );
      await _refresh();
      if (!mounted) {
        return;
      }
      setState(() {
        _message = 'Department deleted successfully.';
        _messageIsError = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _message = _friendlyError(error);
        _messageIsError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FF),
      appBar: AppBar(
        title: const Text('Manage Departments'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openDepartmentForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Department'),
      ),
      body: FutureBuilder<List<Department>>(
        future: _departmentsFuture,
        builder: (context, snapshot) {
          final departments = snapshot.data ?? _cachedDepartments;
          final hasVisibleDepartments =
              _hasLoadedDepartments || snapshot.data != null;
          final isRefreshingWithVisibleData =
              snapshot.connectionState != ConnectionState.done &&
                  hasVisibleDepartments;

          if (snapshot.connectionState != ConnectionState.done &&
              !hasVisibleDepartments) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError && !hasVisibleDepartments) {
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
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 90),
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
                  title: 'Departments',
                  description:
                      'Create, update, activate, and deactivate hospital departments.',
                  icon: Icons.apartment_rounded,
                ),
                const SizedBox(height: 14),
                if (_message != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _messageIsError
                          ? const Color(0xFFFEE4E2)
                          : const Color(0xFFE8FBF4),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      _message!,
                      style: TextStyle(
                        color: _messageIsError
                            ? const Color(0xFFB42318)
                            : const Color(0xFF067647),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                if (departments.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.apartment_rounded,
                          size: 42,
                          color: AppTheme.brandBlue,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'No departments yet',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.brandBlueDark,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Create your first department to start building the hospital directory.',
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
                    itemCount: departments.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final department = departments[index];
                      return _DepartmentListCard(
                        department: department,
                        onEdit: () => _openDepartmentForm(department: department),
                        onToggleStatus: () => _toggleDepartment(department),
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

class _DepartmentDialog extends StatefulWidget {
  const _DepartmentDialog({
    this.initialDepartment,
  });

  final Department? initialDepartment;

  @override
  State<_DepartmentDialog> createState() => _DepartmentDialogState();
}

class _DepartmentListCard extends StatelessWidget {
  const _DepartmentListCard({
    required this.department,
    required this.onEdit,
    required this.onToggleStatus,
  });

  final Department department;
  final VoidCallback onEdit;
  final VoidCallback onToggleStatus;

  @override
  Widget build(BuildContext context) {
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
            children: [
              Expanded(
                child: Text(
                  department.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: AppTheme.brandBlueDark,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: department.isActive
                      ? const Color(0xFFE8FBF4)
                      : const Color(0xFFFEE4E2),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  department.isActive ? 'ACTIVE' : 'INACTIVE',
                  style: TextStyle(
                    color: department.isActive
                        ? const Color(0xFF067647)
                        : const Color(0xFFB42318),
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            department.description?.trim().isNotEmpty == true
                ? department.description!
                : 'No description added yet.',
            style: const TextStyle(color: AppTheme.textMuted),
          ),
          const SizedBox(height: 10),
          Text(
            'Icon: ${department.icon?.trim().isNotEmpty == true ? department.icon : 'not set'}',
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: AdminActionButtonStyles.neutral(),
                  onPressed: onEdit,
                  child: const Text('Edit'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton(
                  style: department.isActive
                      ? AdminActionButtonStyles.caution()
                      : AdminActionButtonStyles.positive(),
                  onPressed: onToggleStatus,
                  child: Text(
                    department.isActive ? 'Deactivate' : 'Activate',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

enum _DepartmentDeactivateAction {
  deactivate,
  delete,
}

class _DepartmentDialogState extends State<_DepartmentDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _iconController;
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.initialDepartment?.name ?? '',
    );
    _descriptionController = TextEditingController(
      text: widget.initialDepartment?.description ?? '',
    );
    _iconController = TextEditingController(
      text: widget.initialDepartment?.icon ?? '',
    );
    _isActive = widget.initialDepartment?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _iconController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialDepartment != null;
    return AdminFormDialog(
      title: isEditing ? 'Edit Department' : 'Create Department',
      subtitle: 'Enter the department details below.',
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) {
              return;
            }
            Navigator.of(context).pop(
              _DepartmentFormResult(
                name: _nameController.text.trim(),
                description: _nullable(_descriptionController.text),
                icon: _nullable(_iconController.text),
                isActive: _isActive,
              ),
            );
          },
          child: Text(isEditing ? 'Save Changes' : 'Create Department'),
        ),
      ],
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AdminFormSection(
              title: 'Department Details',
              description: 'Basic information patients and staff will see.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Department Name',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Enter a department name.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _iconController,
                    decoration: const InputDecoration(
                      labelText: 'Icon Key',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            AdminFormSection(
              title: 'Visibility',
              description: 'Control whether patients can choose this department.',
              child: SwitchListTile.adaptive(
                value: _isActive,
                onChanged: (value) {
                  setState(() {
                    _isActive = value;
                  });
                },
                contentPadding: EdgeInsets.zero,
                title: const Text('Active'),
                subtitle:
                    const Text('Inactive departments will not appear to patients.'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _nullable(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

class _DepartmentFormResult {
  const _DepartmentFormResult({
    required this.name,
    required this.description,
    required this.icon,
    required this.isActive,
  });

  final String name;
  final String? description;
  final String? icon;
  final bool isActive;
}
