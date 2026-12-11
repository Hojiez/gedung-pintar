import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/loyalty/loyalty_rules.dart';
import '../../../models/loyalty_account.dart';

class PointAdjustmentInput {
  const PointAdjustmentInput({
    required this.mode,
    required this.amount,
    required this.reason,
  });

  final PointAdjustmentMode mode;
  final int amount;
  final String reason;
}

/// Dialog for building admin to add, subtract, or set an employee's points
/// with a preset or custom reason.
Future<PointAdjustmentInput?> showAdjustPointsDialog(
  BuildContext context, {
  required EmployeePointSummary employee,
}) {
  return showDialog<PointAdjustmentInput>(
    context: context,
    builder: (context) => _AdjustPointsDialog(employee: employee),
  );
}

class _AdjustPointsDialog extends StatefulWidget {
  const _AdjustPointsDialog({required this.employee});

  final EmployeePointSummary employee;

  @override
  State<_AdjustPointsDialog> createState() => _AdjustPointsDialogState();
}

class _AdjustPointsDialogState extends State<_AdjustPointsDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _customReasonController = TextEditingController();

  PointAdjustmentMode _mode = PointAdjustmentMode.add;
  String _selectedReason = LoyaltyRules.adjustmentReasonPresets.first;

  bool get _isOtherReason => _selectedReason == LoyaltyRules.otherReasonLabel;

  int? get _previewPoints {
    final parsed = int.tryParse(_amountController.text.trim());
    if (parsed == null) return null;
    return switch (_mode) {
      PointAdjustmentMode.add => widget.employee.points + parsed,
      PointAdjustmentMode.subtract => widget.employee.points - parsed,
      PointAdjustmentMode.set => parsed,
    };
  }

  @override
  void dispose() {
    _amountController.dispose();
    _customReasonController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final amount = int.parse(_amountController.text.trim());
    final reason = _isOtherReason
        ? _customReasonController.text.trim()
        : _selectedReason;
    Navigator.of(context).pop(
      PointAdjustmentInput(mode: _mode, amount: amount, reason: reason),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final preview = _previewPoints;
    return AlertDialog(
      title: const Text(AppStrings.adjustPointsTitle),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.employee.name,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  [
                    widget.employee.companyName,
                    ?widget.employee.employeeNumber,
                  ].where((s) => s.isNotEmpty).join(' · '),
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 8),
                Text(
                  '${AppStrings.currentPoints}: ${widget.employee.points} ${AppStrings.pointsUnit}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                SegmentedButton<PointAdjustmentMode>(
                  segments: const [
                    ButtonSegment(
                      value: PointAdjustmentMode.add,
                      label: Text(AppStrings.modeAdd),
                      icon: Icon(Icons.add),
                    ),
                    ButtonSegment(
                      value: PointAdjustmentMode.subtract,
                      label: Text(AppStrings.modeSubtract),
                      icon: Icon(Icons.remove),
                    ),
                    ButtonSegment(
                      value: PointAdjustmentMode.set,
                      label: Text(AppStrings.modeSet),
                      icon: Icon(Icons.tune),
                    ),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (selected) {
                    setState(() => _mode = selected.first);
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: _mode == PointAdjustmentMode.set
                        ? AppStrings.targetPointsLabel
                        : AppStrings.pointsAmountLabel,
                    suffixText: AppStrings.pointsUnit,
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (value) {
                    final parsed = int.tryParse((value ?? '').trim());
                    if (parsed == null) return AppStrings.invalidPointsAmount;
                    if (_mode != PointAdjustmentMode.set && parsed <= 0) {
                      return AppStrings.invalidPointsAmount;
                    }
                    final next = switch (_mode) {
                      PointAdjustmentMode.add => widget.employee.points + parsed,
                      PointAdjustmentMode.subtract =>
                        widget.employee.points - parsed,
                      PointAdjustmentMode.set => parsed,
                    };
                    if (next < 0) return 'Poin tidak boleh kurang dari 0.';
                    return null;
                  },
                ),
                if (preview != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    '${AppStrings.pointsResultPreview}: $preview ${AppStrings.pointsUnit}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: preview < 0
                          ? theme.colorScheme.error
                          : theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _selectedReason,
                  decoration: const InputDecoration(
                    labelText: AppStrings.pointsReasonLabel,
                  ),
                  items: [
                    for (final reason in LoyaltyRules.adjustmentReasonPresets)
                      DropdownMenuItem(value: reason, child: Text(reason)),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _selectedReason = value);
                  },
                ),
                if (_isOtherReason) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _customReasonController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: AppStrings.customReasonLabel,
                    ),
                    validator: (value) {
                      if (_isOtherReason && (value ?? '').trim().isEmpty) {
                        return AppStrings.customReasonRequired;
                      }
                      return null;
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text(AppStrings.save),
        ),
      ],
    );
  }
}
