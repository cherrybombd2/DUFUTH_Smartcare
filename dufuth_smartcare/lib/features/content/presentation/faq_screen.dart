import 'package:flutter/material.dart';

import '../../../core/models/faq_item.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/content_service.dart';
import '../../../core/theme/app_theme.dart';

class FaqScreen extends StatefulWidget {
  const FaqScreen({
    super.key,
    required this.contentService,
    this.embedded = false,
  });

  final ContentService contentService;
  final bool embedded;

  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> {
  late Future<List<FaqItem>> _faqFuture;
  List<FaqItem> _cachedItems = const [];

  @override
  void initState() {
    super.initState();
    _faqFuture = _fetchFaqItems();
  }

  Future<List<FaqItem>> _fetchFaqItems({bool forceRefresh = false}) async {
    final items = await widget.contentService.fetchFaqItems(
      forceRefresh: forceRefresh,
    );
    if (mounted) {
      _cachedItems = items;
    }
    return items;
  }

  Future<void> _refresh() async {
    final nextFuture = _fetchFaqItems(forceRefresh: true);
    setState(() {
      _faqFuture = nextFuture;
    });
    await nextFuture;
  }

  String _friendlyError(Object error) {
    if (error is ApiException) {
      return error.detail;
    }
    return 'We could not load FAQ content right now.';
  }

  @override
  Widget build(BuildContext context) {
    final body = FutureBuilder<List<FaqItem>>(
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
          return _FaqErrorState(
            message: _friendlyError(snapshot.error!),
            onRetry: _refresh,
          );
        }

        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            children: [
              if (isRefreshing) ...[
                const LinearProgressIndicator(
                  minHeight: 3,
                  color: AppTheme.brandBlue,
                  backgroundColor: Color(0xFFDCE8FF),
                ),
                const SizedBox(height: 14),
              ],
              if (!widget.embedded) ...[
                const Text(
                  'Frequently Asked Questions',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.brandBlueDark,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Common answers about appointments, timing, and visiting the hospital.',
                  style: TextStyle(color: AppTheme.textMuted),
                ),
                const SizedBox(height: 18),
              ],
              if (items.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.help_outline_rounded,
                        size: 46,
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
                        'Helpful patient answers will appear here once hospital content is configured.',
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
                    return Container(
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
                      child: Theme(
                        data: Theme.of(context).copyWith(
                          dividerColor: Colors.transparent,
                        ),
                        child: ExpansionTile(
                          tilePadding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 8,
                          ),
                          childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                          title: Text(
                            item.question,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.brandBlueDark,
                            ),
                          ),
                          subtitle: item.category != null &&
                                  item.category!.trim().isNotEmpty
                              ? Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    item.category!,
                                    style: const TextStyle(
                                      color: AppTheme.brandBlue,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                )
                              : null,
                          children: [
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                item.answer,
                                style: const TextStyle(
                                  color: AppTheme.textMuted,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );

    if (widget.embedded) {
      return body;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FF),
      appBar: AppBar(title: const Text('FAQ')),
      body: body,
    );
  }
}

class _FaqErrorState extends StatelessWidget {
  const _FaqErrorState({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Color(0xFFB42318),
              size: 46,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.textMuted),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => onRetry(),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
