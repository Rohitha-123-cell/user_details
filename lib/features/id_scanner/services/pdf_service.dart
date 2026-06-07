import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../models/id_card.dart';

class PdfService {
  static Future<void> shareIdCardPdf(IdCard card) async {
    try {
      final pdf = pw.Document();

      pdf.addPage(
        pw.Page(
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  '${card.documentType.label} Card Details',
                  style: pw.TextStyle(
                    fontSize: 26,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 30),
                pw.Text(
                  'PERSONAL INFORMATION',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Text(
                  'Name: ${card.name ?? "Not found"}',
                  style: const pw.TextStyle(fontSize: 18),
                ),
                pw.Text('Date of Birth: ${card.dob ?? "Not found"}'),
                pw.Text("Father's Name: ${card.fatherName ?? "Not found"}"),
                pw.Text('Gender: ${card.gender ?? "Not found"}'),
                pw.SizedBox(height: 20),
                pw.Text(
                  'DOCUMENT INFORMATION',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Text('ID Number: ${card.idNumber ?? "Not found"}'),
                pw.SizedBox(height: 20),
                pw.Text(
                  'CONTACT INFORMATION',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Text('Mobile: ${card.mobile ?? "Not found"}'),
                if (card.address != null)
                  pw.Text(
                    'Address:\n${card.address}',
                    style: const pw.TextStyle(fontSize: 16),
                  ),
                pw.SizedBox(height: 30),
                pw.Text(
                  'Generated on: ${DateTime.now().toString().substring(0, 16)}',
                  style: const pw.TextStyle(fontSize: 14),
                ),
              ],
            );
          },
        ),
      );

      final dir = await getTemporaryDirectory();
      final fileName = 'id_card_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final file = File('${dir.path}/$fileName');

      await file.writeAsBytes(await pdf.save());

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: 'My ${card.documentType.label} Card Details',
          subject: '${card.documentType.label} - ${card.name ?? ""}',
        ),
      );
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'pdf_service',
          context: ErrorDescription('while generating or sharing an ID PDF'),
        ),
      );
    }
  }
}
