import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/provider.dart';
import '../../theme/app_theme.dart';
import '../../util/currency_formatter.dart';
import '../../util/paye_preview_calculator.dart';
import '../../util/pdf_exporter.dart';
import '../components/breakdown_card.dart';
import '../components/state_views.dart';
import '../components/status_badge.dart';

class ReturnDetailPage extends ConsumerWidget {
  final String returnId;

  const ReturnDetailPage({super.key, required this.returnId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(returnDetailProvider(returnId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Return Details'),
        actions: [
          detailAsync.when(
            data: (payeReturn) => IconButton(
              icon: const Icon(Icons.picture_as_pdf),
              tooltip: 'Export / Share PDF',
              onPressed: () => PdfExporter.exportAndSharePdf(payeReturn),
            ),
            loading: () => const SizedBox.shrink(),
            error: (err, stack) => const SizedBox.shrink(),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(returnDetailProvider(returnId)),
          ),
        ],
      ),
      body: detailAsync.when(
        data: (payeReturn) {
          final isSubmitted = payeReturn.isSubmitted;
          final breakdown = payeReturn.breakdown ??
              PayePreviewCalculator.calculate(payeReturn.grossSalary);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Submitted Lock Banner if submitted
                if (isSubmitted) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: AppTheme.accentTeal.withAlpha(20),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppTheme.accentTeal.withAlpha(100),
                        width: 1,
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.lock, color: AppTheme.accentTeal, size: 24),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'This return has been submitted and locked. Modifications and deletion are disabled.',
                            style: TextStyle(
                              color: Color(0xFF047857),
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Taxpayer Header Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                payeReturn.taxpayerName,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(
                                      fontSize: 20,
                                      color: AppTheme.primaryNavy,
                                    ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusBadge(
                              status: payeReturn.status,
                              isPendingSync: payeReturn.isPendingSync,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Divider(),
                        const SizedBox(height: 12),
                        _buildDetailRow(
                          context,
                          icon: Icons.badge_outlined,
                          label: 'KRA PIN',
                          value: payeReturn.kraPin,
                        ),
                        const SizedBox(height: 10),
                        _buildDetailRow(
                          context,
                          icon: Icons.calendar_month_outlined,
                          label: 'Return Month',
                          value: payeReturn.month,
                        ),
                        if (payeReturn.email != null &&
                            payeReturn.email!.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          _buildDetailRow(
                            context,
                            icon: Icons.email_outlined,
                            label: 'Email',
                            value: payeReturn.email!,
                          ),
                        ],
                        const SizedBox(height: 10),
                        _buildDetailRow(
                          context,
                          icon: Icons.payments_outlined,
                          label: 'Gross Salary',
                          value:
                              CurrencyFormatter.formatKES(payeReturn.grossSalary),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Itemized Breakdown Card
                BreakdownCard(
                  breakdown: breakdown,
                  isLivePreview: false,
                ),

                const SizedBox(height: 20),

                // Export / Share PDF Button
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => PdfExporter.exportAndSharePdf(payeReturn),
                    icon: const Icon(Icons.picture_as_pdf, color: AppTheme.primaryNavy),
                    label: const Text(
                      'Export / Share PDF Summary',
                      style: TextStyle(color: AppTheme.primaryNavy, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),

                const SizedBox(height: 28),

                // Actions: Available ONLY if Draft. Hidden/Disabled if Submitted.
                if (!isSubmitted) ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                title: const Row(
                                  children: [
                                    Icon(Icons.delete_outline, color: Colors.red),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Delete Draft?',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                                content: const Text(
                                  'Are you sure you want to delete this draft return?',
                                ),
                                actions: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton(
                                          onPressed: () => Navigator.pop(ctx, false),
                                          style: OutlinedButton.styleFrom(
                                            minimumSize: const Size.fromHeight(44),
                                          ),
                                          child: const Text('Cancel'),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: ElevatedButton(
                                          onPressed: () => Navigator.pop(ctx, true),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.red,
                                            minimumSize: const Size.fromHeight(44),
                                          ),
                                          child: const Text('Delete'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );

                            if (confirmed == true) {
                              final success = await ref
                                  .read(returnFormNotifierProvider.notifier)
                                  .deleteDraft(payeReturn.id ?? payeReturn.localId!);
                              if (context.mounted) {
                                if (success) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Draft deleted successfully'),
                                    ),
                                  );
                                  context.pop();
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Failed to delete draft'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              }
                            }
                          },
                          icon: const Icon(Icons.delete_outline, color: Colors.red, size: 18),
                          label: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Delete Draft',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.red),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            ref
                                .read(returnFormNotifierProvider.notifier)
                                .loadFromReturn(payeReturn);
                            context.push('/edit/${payeReturn.id ?? payeReturn.localId}');
                          },
                          icon: const Icon(Icons.edit, size: 18),
                          label: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Edit Draft'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          );
        },
        loading: () =>
            const LoadingStateView(message: 'Loading return details...'),
        error: (err, stack) => ErrorStateView(
          errorMessage: err.toString(),
          onRetry: () => ref.invalidate(returnDetailProvider(returnId)),
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppTheme.textMuted),
        const SizedBox(width: 10),
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 14,
            color: AppTheme.textMuted,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
