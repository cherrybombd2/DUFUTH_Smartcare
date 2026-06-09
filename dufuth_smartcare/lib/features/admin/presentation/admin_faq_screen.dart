import 'package:flutter/material.dart';

import '../../../core/models/faq_item.dart';
import '../../../core/services/admin_service.dart';
import '../../../core/services/api_service.dart';
import '../../../core/theme/app_theme.dart';
import 'admin_form_dialog.dart';
import 'admin_page_header.dart';

class AdminFaqScreen extends StatefulWidget {
  const AdminFaqScreen({
    super.key,
    required this.adminService,
  });

  final AdminService adminService;

  @override
  State<AdminFaqScreen> createState() => _AdminFaqScreenState();
}

class _AdminFaqScreenState extends State<AdminFaqScreen> {
  late Future<List<FaqItem>> _faqFuture;
  List<FaqItem> _cachedItems = const [];
  String? _message;
  bool _messageIsError = false;

  @override
  void initState() {
    super.initState();
    _faqFuture = _fetchFaqItems();
  }

  Future<List<FaqItem>> _fetchFaqItems() async {
    final items = await widget.adminService.fetchFaqItems();
    if (mounted) {
      _cachedItems = items;
    }
    return items;
  }

  Future<void> _refresh() async {
    final nextFuture = _fetchFaqItems();
    setState(() {
      _faqFuture = nextFuture;
    });
    await nextFuture;
  }

  String _friendlyError(Object error) {
    if (error is ApiException) {
      return error.detail;
    }
    return 'We could not load FAQ items right now.';
  }

  Future<void> _openFaqForm({FaqItem? item}) async {
    final result = await showDialog<_FaqFormResult>(
      context: context,
      builder: (context) => _FaqDialog(initialItem: item),
    );

    if (result == null) {
      return;
    }

    try {
      if (item == null) {
        await widget.adminService.createFaqItem(
          question: result.question,
          answer: result.answer,
          category: result.category,
          sortOrder: result.sortOrder,
          isActive: result.isActive,
        );
      } else {
        await widget.adminService.updateFaqItem(
          faqId: item.id,
          question: result.question,
          answer: result.answer,
          category: result.category,
          sortOrder: result.sortOrder,
          isActive: result.isActive,
        );
      }
      await _refresh();
      if (!mounted) {
        return;
      }
      setState(() {
        _message =
            item == null ? 'FAQ item created successfully.' : 'FAQ item updated successfully.';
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

  Future<void> _toggleFaqStatus(FaqItem item) async {
    try {
      await widget.adminService.updateFaqItem(
        faqId: item.id,
        isActive: !item.isActive,
      );
      await _refresh();
      if (!mounted) {
        return;
      }
      setState(() {
        _message = item.isActive ? 'FAQ item hidden.' : 'FAQ item activated.';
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
      appBar: AppBar(title: const Text('Manage FAQ')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openFaqForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add FAQ'),
      ),
      body: FutureBuilder<List<FaqItem>>(
        future: _faqFuture,
        builder: (context, snapshot) {
          final items = snapshot.data ?? _cachedItems;
          final hasVisibleData = items.isNotEmpty;
          final isRefreshing =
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
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 90),
              children: [
                if (isRefreshing) ...[
                  const LinearProgressIndicator(
                    minHeight: 3,
                    color: AppTheme.brandBlue,
                    backgroundColor: Color(0xFFDCE8FF),
                  ),
                  const SizedBox(height: 14),
                ],
                const AdminPageHeader(
                  title: 'Frequently Asked Questions',
                  description:
                      'Create and maintain the patient help answers shown in the app.',
                  assetPath: 'assets/nav/faq_tryout.png',
                  iconTint: Color(0xFFFFF7EA),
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
                if (items.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.quiz_outlined,
                          size: 42,
                          color: AppTheme.brandBlue,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'No FAQ items yet',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.brandBlueDark,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Create patient help answers so the support section becomes more useful.',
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
                    itemCount: items.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return _AdminFaqCard(
                        item: item,
                        onEdit: () => _openFaqForm(item: item),
                        onToggleStatus: () => _toggleFaqStatus(item),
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

class _FaqDialog extends StatefulWidget {
  const _FaqDialog({
    this.initialItem,
  });

  final FaqItem? initialItem;

  @override
  State<_FaqDialog> createState() => _FaqDialogState();
}

class _AdminFaqCard extends StatelessWidget {
  const _AdminFaqCard({
    required this.item,
    required this.onEdit,
    required this.onToggleStatus,
  });

  final FaqItem item;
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
                  item.question,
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
                  color: item.isActive
                      ? const Color(0xFFE8FBF4)
                      : const Color(0xFFFEE4E2),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  item.isActive ? 'ACTIVE' : 'INACTIVE',
                  style: TextStyle(
                    color: item.isActive
                        ? const Color(0xFF067647)
                        : const Color(0xFFB42318),
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          if (item.category != null && item.category!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              item.category!,
              style: const TextStyle(
                color: AppTheme.brandBlue,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            item.answer,
            style: const TextStyle(
              color: AppTheme.textMuted,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Sort order: ${item.sortOrder}',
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
                  style: item.isActive
                      ? AdminActionButtonStyles.caution()
                      : AdminActionButtonStyles.positive(),
                  onPressed: onToggleStatus,
                  child: Text(
                    item.isActive ? 'Hide' : 'Activate',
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

class _FaqDialogState extends State<_FaqDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _questionController;
  late final TextEditingController _answerController;
  late final TextEditingController _categoryController;
  late final TextEditingController _sortOrderController;
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    _questionController = TextEditingController(
      text: widget.initialItem?.question ?? '',
    );
    _answerController = TextEditingController(
      text: widget.initialItem?.answer ?? '',
    );
    _categoryController = TextEditingController(
      text: widget.initialItem?.category ?? '',
    );
    _sortOrderController = TextEditingController(
      text: '${widget.initialItem?.sortOrder ?? 0}',
    );
    _isActive = widget.initialItem?.isActive ?? true;
  }

  @override
  void dispose() {
    _questionController.dispose();
    _answerController.dispose();
    _categoryController.dispose();
    _sortOrderController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialItem != null;
    return AdminFormDialog(
      title: isEditing ? 'Edit FAQ' : 'Create FAQ',
      subtitle: 'Write the question and answer exactly as patients should see them.',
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
              _FaqFormResult(
                question: _questionController.text.trim(),
                answer: _answerController.text.trim(),
                category: _nullable(_categoryController.text),
                sortOrder: int.tryParse(_sortOrderController.text.trim()) ?? 0,
                isActive: _isActive,
              ),
            );
          },
          child: Text(isEditing ? 'Save Changes' : 'Create FAQ'),
        ),
      ],
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AdminFormSection(
              title: 'FAQ Content',
              description: 'Write the exact question and answer patients should read.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _questionController,
                    decoration: const InputDecoration(labelText: 'Question'),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Enter a question.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _answerController,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: 'Answer'),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Enter an answer.';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            AdminFormSection(
              title: 'Organization',
              description: 'Group related questions together and control their order.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _categoryController,
                    decoration: const InputDecoration(labelText: 'Category'),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _sortOrderController,
                    decoration: const InputDecoration(labelText: 'Sort Order'),
                    keyboardType: TextInputType.number,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            AdminFormSection(
              title: 'Visibility',
              description: 'Control whether this answer is shown to patients.',
              child: SwitchListTile.adaptive(
                value: _isActive,
                onChanged: (value) {
                  setState(() {
                    _isActive = value;
                  });
                },
                contentPadding: EdgeInsets.zero,
                title: const Text('Active'),
                subtitle: const Text('Inactive items stay hidden from patients.'),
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

class _FaqFormResult {
  const _FaqFormResult({
    required this.question,
    required this.answer,
    required this.category,
    required this.sortOrder,
    required this.isActive,
  });

  final String question;
  final String answer;
  final String? category;
  final int sortOrder;
  final bool isActive;
}
