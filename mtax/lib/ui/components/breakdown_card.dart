import 'package:flutter/material.dart';
import '../../data/model/paye_return.dart';
import '../../theme/app_theme.dart';
import '../../util/currency_formatter.dart';

class BreakdownCard extends StatelessWidget {
  final PayeBreakdown breakdown;
  final bool isLivePreview;

  const BreakdownCard({
    super.key,
    required this.breakdown,
    this.isLivePreview = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isLivePreview
              ? AppTheme.accentAmber.withAlpha(120)
              : AppTheme.primaryNavy.withAlpha(50),
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      isLivePreview ? Icons.insights : Icons.receipt_long,
                      color: isLivePreview
                          ? AppTheme.accentAmber
                          : AppTheme.primaryNavy,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isLivePreview ? 'Live Preview' : 'Tax Breakdown',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: isLivePreview
                                ? const Color(0xFFC2410C)
                                : AppTheme.primaryNavy,
                          ),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isLivePreview
                        ? AppTheme.accentAmber.withAlpha(30)
                        : AppTheme.primaryBlue.withAlpha(20),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    isLivePreview ? 'Estimated' : 'Official',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isLivePreview
                          ? const Color(0xFFC2410C)
                          : AppTheme.primaryBlue,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            _buildRow(
              context,
              'Gross Salary',
              CurrencyFormatter.formatKES(breakdown.grossSalary),
              isBold: true,
            ),
            const SizedBox(height: 8),
            _buildSectionHeader(context, 'Statutory Deductions'),
            _buildRow(
              context,
              'NSSF (Tier I & II)',
              '- ${CurrencyFormatter.formatKES(breakdown.nssf)}',
              textColor: Colors.red.shade700,
            ),
            _buildRow(
              context,
              'SHIF (2.75%)',
              '- ${CurrencyFormatter.formatKES(breakdown.shif)}',
              textColor: Colors.red.shade700,
            ),
            _buildRow(
              context,
              'Housing Levy (1.5%)',
              '- ${CurrencyFormatter.formatKES(breakdown.housingLevy)}',
              textColor: Colors.red.shade700,
            ),
            const SizedBox(height: 8),
            const Divider(),
            const SizedBox(height: 8),
            _buildRow(
              context,
              'Taxable Pay',
              CurrencyFormatter.formatKES(breakdown.taxablePay),
              isBold: true,
            ),
            _buildRow(
              context,
              'Tax Before Relief (Gross Tax)',
              CurrencyFormatter.formatKES(breakdown.taxBeforeRelief),
            ),
            _buildRow(
              context,
              'Personal Relief',
              '- ${CurrencyFormatter.formatKES(breakdown.personalRelief)}',
              textColor: Colors.green.shade700,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.primaryNavy,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PAYE Tax Due',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          'Net Monthly Payable',
                          style: TextStyle(
                            color: Colors.white54,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 6,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        CurrencyFormatter.formatKES(breakdown.payeDue),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppTheme.textMuted,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildRow(
    BuildContext context,
    String label,
    String value, {
    bool isBold = false,
    Color? textColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isBold ? FontWeight.w600 : FontWeight.w400,
                color: AppTheme.textDark,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            flex: 6,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
                  color: textColor ?? AppTheme.textDark,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
