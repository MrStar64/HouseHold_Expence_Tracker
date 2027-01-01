import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/utils/date_utils.dart';
import '../local/app_database.dart';

class ExportRepository {
  Future<String?> exportCycleCsv({
    required Cycle cycle,
    required List<Expense> expenses,
  }) async {
    final totalSpent = expenses.fold<double>(0, (sum, e) => sum + e.amount);
    final remaining = cycle.amountReceived - totalSpent;

    final rows = <List<dynamic>>[
      ['Cycle', cycle.title],
      ['Start Date', AppDateUtils.shortDate.format(cycle.startDate.toLocal())],
      [
        'End Date',
        cycle.endDate != null
            ? AppDateUtils.shortDate.format(cycle.endDate!.toLocal())
            : 'Active',
      ],
      ['Amount Received (INR)', cycle.amountReceived.toStringAsFixed(2)],
      ['Total Spent (INR)', totalSpent.toStringAsFixed(2)],
      ['Remaining Balance (INR)', remaining.toStringAsFixed(2)],
      [],
      ['Date', 'Item', 'Category', 'Amount (INR)', 'Note'],
      ...expenses.map(
        (e) => [
          AppDateUtils.shortDate.format(e.date.toLocal()),
          e.itemName,
          e.category,
          e.amount.toStringAsFixed(2),
          e.note ?? '',
        ],
      ),
    ];

    final csvString = const ListToCsvConverter().convert(rows);
    final safeTitle = cycle.title.replaceAll(RegExp(r'[^\w\-]+'), '_');
    final fileName = 'cycle_$safeTitle.csv';

    final uri = await FilePicker.saveFile(
      dialogTitle: 'Save Cycle CSV',
      fileName: fileName,
      bytes: Uint8List.fromList(utf8.encode(csvString)),
    );
    return uri?.toString();
  }

  Future<String?> exportCyclePdf({
    required Cycle cycle,
    required List<Expense> expenses,
  }) async {
    final totalSpent = expenses.fold<double>(0, (sum, e) => sum + e.amount);
    final remaining = cycle.amountReceived - totalSpent;

    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text(
              'Household Expense Report: ${cycle.title}',
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            'Period: ${AppDateUtils.shortDate.format(cycle.startDate.toLocal())} - '
            '${cycle.endDate != null ? AppDateUtils.shortDate.format(cycle.endDate!.toLocal()) : "Active"}',
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Received: INR ${cycle.amountReceived.toStringAsFixed(2)}'),
              pw.Text('Spent: INR ${totalSpent.toStringAsFixed(2)}'),
              pw.Text('Remaining: INR ${remaining.toStringAsFixed(2)}'),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: const ['Date', 'Item', 'Category', 'Amount (INR)', 'Note'],
            data: expenses
                .map(
                  (e) => [
                    AppDateUtils.shortDate.format(e.date.toLocal()),
                    e.itemName,
                    e.category,
                    e.amount.toStringAsFixed(2),
                    e.note ?? '',
                  ],
                )
                .toList(),
          ),
        ],
      ),
    );

    final bytes = await doc.save();
    final safeTitle = cycle.title.replaceAll(RegExp(r'[^\w\-]+'), '_');
    final fileName = 'cycle_$safeTitle.pdf';

    final uri = await FilePicker.saveFile(
      dialogTitle: 'Save Cycle PDF',
      fileName: fileName,
      bytes: bytes,
    );
    return uri?.toString();
  }
}
