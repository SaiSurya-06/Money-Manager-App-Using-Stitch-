import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:money_manager/core/currency/money.dart';
import 'package:money_manager/core/domain/entities/financial_entities.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Offline Ledger PDF Generator using `package:pdf`.
class LedgerPdfExporter {
  static Future<Uint8List> generateLedgerPdf({
    required String profileName,
    required List<TransactionEntity> transactions,
    required Map<String, String> accountNames,
    required Map<String, String> categoryNames,
    LedgerFilter? filter,
    bool excludePrivate = true,
  }) async {
    final doc = pw.Document();
    final now = DateTime.now();
    final dateFmt = DateFormat('dd MMM yyyy, hh:mm a');
    final rowDateFmt = DateFormat('dd MMM yyyy');

    final visibleTxns = excludePrivate
        ? transactions.where((t) => !t.isPrivate).toList()
        : transactions;

    var incomePaise = 0;
    var expensePaise = 0;
    for (final t in visibleTxns) {
      if (t.type == TransactionType.income) {
        incomePaise += t.amount.paise;
      } else if (t.type == TransactionType.expense) {
        expensePaise += t.amount.paise;
      }
    }

    final totalIncome = Money.fromPaise(incomePaise);
    final totalExpense = Money.fromPaise(expensePaise);
    final netCashFlow = totalIncome - totalExpense;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
          ),
        ),
        build: (context) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Money Manager V2 - Ledger Statement',
                    style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text('Profile: $profileName', style: const pw.TextStyle(fontSize: 11)),
                  pw.Text(
                    'Generated: ${dateFmt.format(now)}',
                    style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                  ),
                ],
              ),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#F5B800'),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Text(
                  'OFFLINE VERIFIED',
                  style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey300),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
              children: [
                _summaryBox('Total Income', totalIncome.format(includeSymbol: false)),
                _summaryBox('Total Expenses', totalExpense.format(includeSymbol: false)),
                _summaryBox('Net Cash Flow', netCashFlow.format(includeSymbol: false)),
                _summaryBox('Entries', '${visibleTxns.length}'),
              ],
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            'Note: Internal account transfers and credit card repayments conserve net worth and are excluded from income/expense totals.',
            style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
          ),
          pw.SizedBox(height: 14),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            headers: ['Date', 'Title / Note', 'Category', 'Account', 'Type', 'Amount (INR)'],
            data: visibleTxns.map((t) {
              final acc = accountNames[t.sourceAccountId] ?? t.sourceAccountId;
              final dest = t.destinationAccountId != null
                  ? ' -> ${accountNames[t.destinationAccountId] ?? t.destinationAccountId}'
                  : '';
              final cat = t.type == TransactionType.transfer
                  ? 'Transfer'
                  : (categoryNames[t.categoryId] ?? 'Uncategorized');
              final sign = t.type == TransactionType.income
                  ? '+'
                  : (t.type == TransactionType.expense ? '-' : '');
              return [
                rowDateFmt.format(t.transactionDate.toLocal()),
                t.title ?? t.note ?? '-',
                cat,
                '$acc$dest',
                t.type.name.toUpperCase(),
                '$sign${t.amount.format(includeSymbol: false)}',
              ];
            }).toList(),
          ),
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _summaryBox(String label, String value) {
    return pw.Column(
      children: [
        pw.Text(label, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
        pw.SizedBox(height: 3),
        pw.Text(value, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
      ],
    );
  }
}
