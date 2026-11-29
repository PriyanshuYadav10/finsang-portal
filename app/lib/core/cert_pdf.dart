import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'api.dart';
import 'store.dart';

/// Builds the certificate as an A4 landscape PDF.
Future<Uint8List> buildCertificatePdf(J cert, String programName, {String? issuer}) async {
  final doc = pw.Document(title: 'Finsang certificate ${cert['id']}');
  const gold = PdfColor.fromInt(0xFFB8913A), ink = PdfColor.fromInt(0xFF11110F), muted = PdfColor.fromInt(0xFF6F6D66);
  doc.addPage(pw.Page(
    pageFormat: PdfPageFormat.a4.landscape,
    margin: const pw.EdgeInsets.all(24),
    build: (c) => pw.Container(
      decoration: pw.BoxDecoration(border: pw.Border.all(color: gold, width: 5)),
      padding: const pw.EdgeInsets.all(8),
      child: pw.Container(
        decoration: pw.BoxDecoration(border: pw.Border.all(color: gold, width: 1)),
        padding: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 24),
        child: pw.Column(mainAxisAlignment: pw.MainAxisAlignment.center, children: [
          pw.Text('FINSANG 360°', style: pw.TextStyle(color: gold, fontSize: 16, fontWeight: pw.FontWeight.bold, letterSpacing: 6)),
          pw.SizedBox(height: 6),
          pw.Text('CERTIFICATE OF COMPLETION', style: pw.TextStyle(color: ink, fontSize: 30, fontWeight: pw.FontWeight.bold, letterSpacing: 2)),
          pw.SizedBox(height: 22),
          pw.Text('This is to certify that', style: const pw.TextStyle(color: muted, fontSize: 14)),
          pw.SizedBox(height: 8),
          pw.Text(s(cert['name']), style: pw.TextStyle(color: ink, fontSize: 38, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),
          pw.Container(width: 260, height: 1.5, color: gold),
          pw.SizedBox(height: 14),
          pw.Text('has successfully completed the Finsang 360° Career Program', style: const pw.TextStyle(color: ink, fontSize: 15)),
          pw.SizedBox(height: 6),
          pw.Text(programName, style: pw.TextStyle(color: ink, fontSize: 20, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 18),
          pw.Text('Issued ${s(cert['date'])}  ·  Score ${cert['score']}%', style: const pw.TextStyle(color: muted, fontSize: 13)),
          pw.SizedBox(height: 4),
          pw.Text('Certificate ID: ${s(cert['id'])}', style: pw.TextStyle(color: ink, fontSize: 14, fontWeight: pw.FontWeight.bold, letterSpacing: 1)),
          pw.Spacer(),
          pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
            pw.Column(children: [pw.Container(width: 150, height: 1, color: muted), pw.SizedBox(height: 4), pw.Text('Program Director', style: const pw.TextStyle(color: muted, fontSize: 10))]),
            pw.Text('Verify this certificate with its ID on the Finsang portal', style: const pw.TextStyle(color: muted, fontSize: 10)),
            pw.Column(children: [pw.Container(width: 150, height: 1, color: muted), pw.SizedBox(height: 4), pw.Text(issuer ?? 'Finsang India Digital Solution Pvt. Ltd.', style: const pw.TextStyle(color: muted, fontSize: 10))]),
          ]),
        ]),
      ),
    ),
  ));
  return doc.save();
}

Future<void> shareCertificatePdf(J cert, String programName) async {
  final bytes = await buildCertificatePdf(cert, programName);
  await Printing.sharePdf(bytes: bytes, filename: 'Finsang-certificate-${s(cert['id'])}.pdf');
}
