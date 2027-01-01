import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_utils.dart';
import '../../providers/cycle_providers.dart';
import '../../providers/database_provider.dart';

Future<void> showNewCycleDialog(BuildContext context, WidgetRef ref) {
  return showDialog<void>(
    context: context,
    builder: (_) => const _NewCycleDialog(),
  );
}

class _NewCycleDialog extends ConsumerStatefulWidget {
  const _NewCycleDialog();

  @override
  ConsumerState<_NewCycleDialog> createState() => _NewCycleDialogState();
}

class _NewCycleDialogState extends ConsumerState<_NewCycleDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  final _amountController = TextEditingController();
  DateTime _startDate = DateTime.now();
  bool _rollOver = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: 'Allowance (${AppDateUtils.shortDate.format(_startDate)})',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _startDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);

    final amount = double.parse(_amountController.text.trim());
    await ref.read(cycleRepositoryProvider).createCycle(
          title: _titleController.text.trim(),
          amountReceived: amount,
          startDate: _startDate,
          rollOverRemaining: _rollOver,
        );

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeSummary = ref.watch(activeCycleSummaryProvider).valueOrNull;
    final remaining = activeSummary != null
        ? math.max(0.0, activeSummary.remainingBalance)
        : 0.0;

    return AlertDialog(
      title: const Text('Start New Lump-Sum Cycle'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Cycle Title / Note',
                    hintText: 'e.g., January Groceries Pool',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter a title' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Amount Received (₹)',
                    prefixText: '₹ ',
                  ),
                  validator: (v) {
                    final parsed = double.tryParse((v ?? '').trim());
                    if (parsed == null || parsed <= 0) {
                      return 'Enter a valid amount > 0';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today_outlined),
                  title: const Text('Start Date'),
                  subtitle: Text(AppDateUtils.shortDate.format(_startDate)),
                  onTap: _pickDate,
                ),
                if (activeSummary != null) ...[
                  const Divider(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Roll over remaining balance'),
                    subtitle: Text(
                      remaining > 0
                          ? 'Adds ${CurrencyFormatter.format(remaining)} from "${activeSummary.cycle.title}"'
                          : 'Previous cycle has ₹0 remaining (will be closed)',
                    ),
                    value: _rollOver,
                    onChanged: (v) => setState(() => _rollOver = v),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(_saving ? 'Saving...' : 'Start Cycle'),
        ),
      ],
    );
  }
}
