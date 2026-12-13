import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../data/model/paye_return.dart';
import 'currency_formatter.dart';
import 'paye_preview_calculator.dart';

class PdfExporter {
  /// Generates a branded PDF summary for a PAYE return
  static Future<Uint8List> generatePayeSummaryPdf(PayeReturn payeReturn) async {
    final pdf = pw.Document();
    final breakdown = payeReturn.breakdown ??
        PayePreviewCalculator.calculate(payeReturn.grossSalary);

    final primaryNavy = PdfColor.fromHex('#0F2C59');
    final accentTeal = PdfColor.fromHex('#00A884');
    final bgLight = PdfColor.fromHex('#F8FAFC');

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header Banner
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: primaryNavy,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Etaxfiler PAYE Return Summary',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 20,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Kenya Revenue Authority iTax Helper',
                          style: const pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: pw.BoxDecoration(
                        color: payeReturn.isSubmitted
                            ? accentTeal
                            : PdfColor.fromHex('#F6995C'),
                        borderRadius: pw.BorderRadius.circular(12),
                      ),
                      child: pw.Text(
                        payeReturn.status.toUpperCase(),
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 24),

              // Taxpayer Details Table
              pw.Text(
                'Taxpayer Information',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                  color: primaryNavy,
                ),
              ),
              pw.SizedBox(height: 8),

              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: bgLight,
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: PdfColors.grey300),
                ),
                child: pw.Column(
                  children: [
                    _buildPdfMetaRow('Taxpayer Name', payeReturn.taxpayerName),
                    pw.Divider(color: PdfColors.grey200),
                    _buildPdfMetaRow('KRA PIN', payeReturn.kraPin),
                    pw.Divider(color: PdfColors.grey200),
                    _buildPdfMetaRow('Return Month', payeReturn.month),
                    if (payeReturn.email != null &&
                        payeReturn.email!.isNotEmpty) ...[
                      pw.Divider(color: PdfColors.grey200),
                      _buildPdfMetaRow('Email Address', payeReturn.email!),
                    ],
                  ],
                ),
              ),

              pw.SizedBox(height: 24),

              // Breakdown Title
              pw.Text(
                'Statutory Tax Breakdown',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                  color: primaryNavy,
                ),
              ),
              pw.SizedBox(height: 8),

              // Itemized Table
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text('Item Description',
                            style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text('Amount (KES)',
                            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                            textAlign: pw.TextAlign.right),
                      ),
                    ],
                  ),
                  _buildPdfTableRow('Gross Salary',
                      CurrencyFormatter.formatKES(breakdown.grossSalary),
                      isBold: true),
                  _buildPdfTableRow('NSSF Deduction (Tier I & II)',
                      '- ${CurrencyFormatter.formatKES(breakdown.nssf)}'),
                  _buildPdfTableRow('SHIF Deduction (2.75%)',
                      '- ${CurrencyFormatter.formatKES(breakdown.shif)}'),
                  _buildPdfTableRow('Housing Levy (1.5%)',
                      '- ${CurrencyFormatter.formatKES(breakdown.housingLevy)}'),
                  _buildPdfTableRow('Taxable Pay',
                      CurrencyFormatter.formatKES(breakdown.taxablePay),
                      isBold: true),
                  _buildPdfTableRow('Tax Before Relief (Gross Tax)',
                      CurrencyFormatter.formatKES(breakdown.taxBeforeRelief)),
                  _buildPdfTableRow('Personal Relief',
                      '- ${CurrencyFormatter.formatKES(breakdown.personalRelief)}'),
                ],
              ),

              pw.SizedBox(height: 16),

              // Total PAYE Due Box
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  color: primaryNavy,
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'Net PAYE Tax Payable',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      CurrencyFormatter.formatKES(breakdown.payeDue),
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              pw.Spacer(),

              // Footer
              pw.Divider(color: PdfColors.grey300),
              pw.SizedBox(height: 4),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Generated via Etaxfiler PAYE Return Helper',
                    style: const pw.TextStyle(
                        fontSize: 9, color: PdfColors.grey600),
                  ),
                  pw.Text(
                    'Date: ${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}',
                    style: const pw.TextStyle(
                        fontSize: 9, color: PdfColors.grey600),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  static pw.TableRow _buildPdfTableRow(String label, String value,
      {bool isBold = false}) {
    return pw.TableRow(
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.all(8),
          child: pw.Text(
            label,
            style: pw.TextStyle(
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.all(8),
          child: pw.Text(
            value,
            style: pw.TextStyle(
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
            textAlign: pw.TextAlign.right,
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildPdfMetaRow(String label, String value) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: const pw.TextStyle(color: PdfColors.grey700)),
        pw.Text(value, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
      ],
    );
  }

  /// Triggers PDF preview or native share dialog
  static Future<void> exportAndSharePdf(PayeReturn payeReturn) async {
    final pdfBytes = await generatePayeSummaryPdf(payeReturn);
    final cleanPin = payeReturn.kraPin.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    final cleanMonth = payeReturn.month.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');

    await Printing.sharePdf(
      bytes: pdfBytes,
      filename: 'PAYE_${cleanPin}_$cleanMonth.pdf',
    );
  }
}
