import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/categories.dart';
import '../../core/utils/date_utils.dart';
import '../../data/local/app_database.dart';
import '../../providers/database_provider.dart';

Future<void> showQuickExpenseSheet({
  required BuildContext context,
  required String cycleId,
  Expense? existing,
}) {
  final isWide = MediaQuery.sizeOf(context).width >= 800;
  if (isWide) {
    return showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: QuickExpenseForm(cycleId: cycleId, existing: existing),
        ),
      ),
    );
  }

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: QuickExpenseForm(cycleId: cycleId, existing: existing),
    ),
  );
}

class QuickExpenseForm extends ConsumerStatefulWidget {
  const QuickExpenseForm({
    super.key,
    required this.cycleId,
    this.existing,
  });

  final String cycleId;
  final Expense? existing;

  @override
  ConsumerState<QuickExpenseForm> createState() => _QuickExpenseFormState();
}

class _QuickExpenseFormState extends ConsumerState<QuickExpenseForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _itemController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late String _category;
  late DateTime _date;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _itemController = TextEditingController(text: ex?.itemName ?? '');
    _amountController = TextEditingController(
      text: ex != null ? ex.amount.toString() : '',
    );
    _noteController = TextEditingController(text: ex?.note ?? '');
    _category = ex?.category ?? ExpenseCategories.all.first.name;
    _date = ex?.date.toLocal() ?? DateTime.now();
  }

  @override
  void dispose() {
    _itemController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _date = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _date.hour,
          _date.minute,
        );
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);

    final repo = ref.read(expenseRepositoryProvider);
    final amount = double.parse(_amountController.text.trim());

    if (widget.existing == null) {
      await repo.addExpense(
        cycleId: widget.cycleId,
        itemName: _itemController.text,
        amount: amount,
        category: _category,
        date: _date,
        note: _noteController.text,
      );
    } else {
      await repo.updateExpense(
        existing: widget.existing!,
        itemName: _itemController.text,
        amount: amount,
        category: _category,
        date: _date,
        note: _noteController.text,
      );
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  isEdit ? 'Edit Expense' : 'Quick Add Expense',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _itemController,
              autofocus: !isEdit,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Item Name',
                hintText: 'e.g., Milk, Tomatoes, Electricity Bill',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter item name' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Amount (₹)',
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
            Text(
              'Category',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ExpenseCategories.all.map((cat) {
                final selected = _category == cat.name;
                return ChoiceChip(
                  avatar: Icon(cat.icon, size: 16),
                  label: Text(cat.name),
                  selected: selected,
                  onSelected: (_) => setState(() => _category = cat.name),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today_outlined, size: 18),
                    label: Text(AppDateUtils.shortDate.format(_date)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _noteController,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : _submit,
              icon: const Icon(Icons.check),
              label: Text(_saving
                  ? 'Saving...'
                  : (isEdit ? 'Save Changes' : 'Add Expense')),
            ),
          ],
        ),
      ),
    );
  }
}
