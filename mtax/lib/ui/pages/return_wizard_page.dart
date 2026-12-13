import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/provider.dart';
import '../../theme/app_theme.dart';
import '../../util/currency_formatter.dart';
import '../../util/paye_preview_calculator.dart';
import '../../util/pdf_exporter.dart';
import '../../util/validators.dart';
import '../components/breakdown_card.dart';

class ReturnWizardPage extends ConsumerStatefulWidget {
  final String? returnId;

  const ReturnWizardPage({super.key, this.returnId});

  @override
  ConsumerState<ReturnWizardPage> createState() => _ReturnWizardPageState();
}

class _ReturnWizardPageState extends ConsumerState<ReturnWizardPage> {
  final _step1FormKey = GlobalKey<FormState>();
  final _step2FormKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _kraPinController;
  late TextEditingController _emailController;
  late TextEditingController _monthController;
  late TextEditingController _salaryController;

  @override
  void initState() {
    super.initState();
    final formState = ref.read(returnFormNotifierProvider);
    final user = ref.read(authNotifierProvider).user;

    // Auto-fill from existing form state (e.g. editing draft), or fallback to signed-in user details
    final initialName = formState.taxpayerName.isNotEmpty
        ? formState.taxpayerName
        : (user?.fullName ?? '');

    final initialEmail = (formState.email != null && formState.email!.isNotEmpty)
        ? formState.email!
        : (user?.email ?? '');

    _nameController = TextEditingController(text: initialName);
    _kraPinController = TextEditingController(text: formState.kraPin);
    _emailController = TextEditingController(text: initialEmail);
    _monthController = TextEditingController(
      text: formState.month.isNotEmpty
          ? formState.month
          : '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}',
    );
    _salaryController = TextEditingController(
      text: formState.grossSalary > 0 ? formState.grossSalary.toStringAsFixed(2) : '',
    );

    // If KRA PIN is empty, load last saved KRA PIN from SharedPreferences
    if (formState.kraPin.isEmpty) {
      _loadLastKraPin();
    }
  }

  Future<void> _loadLastKraPin() async {
    final userId = ref.read(authNotifierProvider).user?.id ?? 'default_user';
    final prefs = await SharedPreferences.getInstance();
    final lastPin = prefs.getString('last_kra_pin_$userId');
    if (lastPin != null && lastPin.isNotEmpty && mounted && _kraPinController.text.isEmpty) {
      setState(() {
        _kraPinController.text = lastPin;
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _kraPinController.dispose();
    _emailController.dispose();
    _monthController.dispose();
    _salaryController.dispose();
    super.dispose();
  }

  Future<void> _handleSaveDraft() async {
    _updateFormStateValues();
    final success =
        await ref.read(returnFormNotifierProvider.notifier).saveDraft();
    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Return draft saved successfully!'),
            backgroundColor: AppTheme.accentTeal,
          ),
        );
      } else {
        final err = ref.read(returnFormNotifierProvider).errorMessage;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(err ?? 'Failed to save draft'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _updateFormStateValues() {
    final notifier = ref.read(returnFormNotifierProvider.notifier);
    final kraPin = _kraPinController.text.trim().toUpperCase();
    notifier.updateDetails(
      name: _nameController.text,
      kraPin: kraPin,
      month: _monthController.text,
      email: _emailController.text,
    );
    final salary = CurrencyFormatter.parseDouble(_salaryController.text);
    notifier.updateSalary(salary);

    if (kraPin.isNotEmpty) {
      final userId = ref.read(authNotifierProvider).user?.id ?? 'default_user';
      SharedPreferences.getInstance().then((prefs) {
        prefs.setString('last_kra_pin_$userId', kraPin);
      });
    }
  }

  Future<void> _handleMonthSelection() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      helpText: 'SELECT RETURN MONTH',
    );
    if (picked != null) {
      final formattedMonth =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}';
      setState(() {
        _monthController.text = formattedMonth;
      });
      ref.read(returnFormNotifierProvider.notifier).updateDetails(
            name: _nameController.text,
            kraPin: _kraPinController.text,
            month: formattedMonth,
            email: _emailController.text,
          );
    }
  }

  Future<void> _handleSubmitReturn() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        actionsPadding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppTheme.primaryNavy),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Submit PAYE Return?',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: const SingleChildScrollView(
          child: Text(
            'Are you sure you want to submit this PAYE return to KRA?\n\n'
            'Important: Once submitted, the return will be locked and cannot be edited or deleted.',
            style: TextStyle(fontSize: 14, height: 1.4),
          ),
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
                    backgroundColor: AppTheme.primaryNavy,
                    minimumSize: const Size.fromHeight(44),
                  ),
                  child: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Confirm & Submit'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (confirmed == true) {
      _updateFormStateValues();
      final success =
          await ref.read(returnFormNotifierProvider.notifier).submitReturn();
      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('PAYE Return submitted and locked successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          context.pop();
        } else {
          final err = ref.read(returnFormNotifierProvider).errorMessage;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(err ?? 'Failed to submit return'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final formState = ref.watch(returnFormNotifierProvider);
    final isEditing = widget.returnId != null || formState.id != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit PAYE Draft' : 'File PAYE Return'),
        actions: [
          TextButton.icon(
            onPressed: formState.isLoading ? null : _handleSaveDraft,
            icon: const Icon(Icons.save_outlined, color: Colors.white, size: 20),
            label: const Text(
              'Save Draft',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Wizard Stepper Header
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            child: Row(
              children: [
                _buildStepHeader(0, '1. Taxpayer'),
                _buildStepDivider(),
                _buildStepHeader(1, '2. Salary'),
                _buildStepDivider(),
                _buildStepHeader(2, '3. Summary'),
              ],
            ),
          ),
          const Divider(height: 1),
          // Step Content
          Expanded(
            child: formState.isLoading
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (formState.errorMessage != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            margin: const EdgeInsets.only(bottom: 16),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.red.shade300),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.error_outline, color: Colors.red.shade700),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    formState.errorMessage!,
                                    style: TextStyle(color: Colors.red.shade900),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (formState.currentStep == 0) _buildStep1TaxpayerDetails(),
                        if (formState.currentStep == 1) _buildStep2SalaryAndPreview(),
                        if (formState.currentStep == 2) _buildStep3Summary(),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepHeader(int stepIndex, String title) {
    final currentStep = ref.watch(returnFormNotifierProvider).currentStep;
    final isActive = currentStep == stepIndex;
    final isDone = currentStep > stepIndex;

    return Expanded(
      child: InkWell(
        onTap: isDone
            ? () => ref
                .read(returnFormNotifierProvider.notifier)
                .setStep(stepIndex)
            : null,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 12,
              backgroundColor: isActive
                  ? AppTheme.primaryNavy
                  : (isDone ? AppTheme.accentTeal : Colors.grey.shade300),
              child: isDone
                  ? const Icon(Icons.check, size: 14, color: Colors.white)
                  : Text(
                      '${stepIndex + 1}',
                      style: TextStyle(
                        fontSize: 12,
                        color: isActive ? Colors.white : Colors.grey.shade700,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                  color: isActive ? AppTheme.primaryNavy : Colors.grey.shade700,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepDivider() {
    return Container(
      width: 16,
      height: 1,
      color: Colors.grey.shade300,
      margin: const EdgeInsets.symmetric(horizontal: 4),
    );
  }

  // --- Step 1: Taxpayer Details Form ---
  Widget _buildStep1TaxpayerDetails() {
    return Form(
      key: _step1FormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Taxpayer Information',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryNavy,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Enter full taxpayer details as registered on KRA iTax.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          // Taxpayer Full Name
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Taxpayer Full Name *',
              hintText: 'e.g. John Doe',
              prefixIcon: Icon(Icons.person_outline),
            ),
            validator: Validators.validateTaxpayerName,
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 16),
          // KRA PIN
          TextFormField(
            controller: _kraPinController,
            decoration: const InputDecoration(
              labelText: 'KRA PIN *',
              hintText: 'e.g. A123456789B or P123456789Z',
              prefixIcon: Icon(Icons.badge_outlined),
              helperText: 'Must start with A or P, 9 digits, ending with 1 letter',
            ),
            validator: Validators.validateKraPin,
            textCapitalization: TextCapitalization.characters,
          ),
          const SizedBox(height: 16),
          // Return Month Picker
          TextFormField(
            controller: _monthController,
            readOnly: true,
            onTap: _handleMonthSelection,
            decoration: const InputDecoration(
              labelText: 'Return Month (YYYY-MM) *',
              hintText: 'Select Month',
              prefixIcon: Icon(Icons.calendar_month_outlined),
              suffixIcon: Icon(Icons.arrow_drop_down),
            ),
            validator: Validators.validateMonth,
          ),
          const SizedBox(height: 16),
          // Optional Email
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Email Address (Optional)',
              hintText: 'e.g. taxpayer@example.com',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: Validators.validateEmail,
          ),
          const SizedBox(height: 32),
          // Step 1 Actions
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _handleSaveDraft,
                  icon: const Icon(Icons.save_outlined, size: 18),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Save Draft'),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    if (_step1FormKey.currentState!.validate()) {
                      _updateFormStateValues();
                      ref
                          .read(returnFormNotifierProvider.notifier)
                          .setStep(1);
                    }
                  },
                  icon: const Icon(Icons.arrow_forward, size: 18),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Next: Salary'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- Step 2: Salary & Live Preview ---
  Widget _buildStep2SalaryAndPreview() {
    final currentSalary = CurrencyFormatter.parseDouble(_salaryController.text);
    final previewBreakdown = PayePreviewCalculator.calculate(currentSalary);

    return Form(
      key: _step2FormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Monthly Gross Salary',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryNavy,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Enter monthly gross earnings to see instantaneous statutory PAYE estimates.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _salaryController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Gross Salary (KES) *',
              hintText: 'e.g. 100000',
              prefixIcon: Icon(Icons.payments_outlined),
              prefixText: 'KES ',
            ),
            validator: Validators.validateSalary,
            onChanged: (val) {
              setState(() {}); // refresh live preview
            },
          ),
          const SizedBox(height: 24),
          // Live Preview Breakdown Card
          BreakdownCard(
            breakdown: previewBreakdown,
            isLivePreview: true,
          ),
          const SizedBox(height: 32),
          // Step 2 Actions
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    ref
                        .read(returnFormNotifierProvider.notifier)
                        .setStep(0);
                  },
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Back'),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    if (_step2FormKey.currentState!.validate()) {
                      _updateFormStateValues();
                      final notifier =
                          ref.read(returnFormNotifierProvider.notifier);
                      notifier.setStep(2);
                      await notifier.calculateServerPaye();
                    }
                  },
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Calculate & Review'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- Step 3: Server Calculated Summary Screen ---
  Widget _buildStep3Summary() {
    final formState = ref.watch(returnFormNotifierProvider);
    final breakdown = formState.serverBreakdown ??
        PayePreviewCalculator.calculate(formState.grossSalary);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Summary & Submission',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryNavy,
                    ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.refresh, color: AppTheme.primaryBlue),
              tooltip: 'Recalculate with Server',
              onPressed: () {
                ref
                    .read(returnFormNotifierProvider.notifier)
                    .calculateServerPaye();
              },
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Official PAYE Return totals calculated by server. Please verify before submitting.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        // Taxpayer Info Card
        Card(
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                _buildSummaryDetailRow('Taxpayer Name', formState.taxpayerName),
                const Divider(height: 12),
                _buildSummaryDetailRow('KRA PIN', formState.kraPin),
                const Divider(height: 12),
                _buildSummaryDetailRow('Return Month', formState.month),
                if (formState.email != null && formState.email!.isNotEmpty) ...[
                  const Divider(height: 12),
                  _buildSummaryDetailRow('Email', formState.email!),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Server Breakdown Card
        BreakdownCard(
          breakdown: breakdown,
          isLivePreview: false,
        ),
        const SizedBox(height: 16),
        // Export PDF Action
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {
              PdfExporter.exportAndSharePdf(formState.toPayeReturn());
            },
            icon: const Icon(Icons.picture_as_pdf, color: AppTheme.primaryNavy),
            label: const Text(
              'Export / Share PDF Summary',
              style: TextStyle(color: AppTheme.primaryNavy, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(height: 32),
        // Step 3 Actions
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  ref
                      .read(returnFormNotifierProvider.notifier)
                      .setStep(1);
                },
                icon: const Icon(Icons.arrow_back, size: 18),
                label: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Back'),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: formState.isLoading ? null : _handleSubmitReturn,
                icon: const Icon(Icons.send, size: 18),
                label: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Submit Return'),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryNavy,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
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
