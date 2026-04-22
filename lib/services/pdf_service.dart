import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';

class PdfService {
  static Future<void> generateBlogPdf({
    required String title,
    required String content,
    required String author,
    required DateTime date,
  }) async {
    final pdf = pw.Document();

    // Load a Unicode-compatible font
    final font = await PdfGoogleFonts.notoSansRegular();
    final fontBold = await PdfGoogleFonts.notoSansBold();
    final fontItalic = await PdfGoogleFonts.notoSansItalic();

    final formattedDate = DateFormat('MMMM dd, yyyy').format(date);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        theme: pw.ThemeData.withFont(
          base: font,
          bold: fontBold,
          italic: fontItalic,
        ),
        build: (pw.Context context) {
          return [
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Header
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        "ECHO BLOG",
                        style: pw.TextStyle(
                          font: fontBold,
                          color: PdfColors.indigo900,
                          fontSize: 12,
                        ),
                      ),
                      pw.Text(
                        formattedDate,
                        style: pw.TextStyle(
                          font: font,
                          color: PdfColors.grey700,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 16),
                  pw.Divider(color: PdfColors.grey300),
                  pw.SizedBox(height: 32),

                  // Title
                  pw.Text(
                    title,
                    style: pw.TextStyle(
                      font: fontBold,
                      fontSize: 26,
                      color: PdfColors.black,
                    ),
                  ),
                  pw.SizedBox(height: 14),

                  // Author
                  pw.Row(
                    children: [
                      pw.Text(
                        "Author: ",
                        style: pw.TextStyle(
                          font: fontBold,
                          fontSize: 11,
                          color: PdfColors.grey800,
                        ),
                      ),
                      pw.Text(
                        author,
                        style: pw.TextStyle(
                          font: font,
                          fontSize: 11,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 32),

                  // Content
                  pw.Text(
                    content,
                    style: pw.TextStyle(
                      font: font,
                      fontSize: 12,
                      lineSpacing: 3,
                      color: PdfColors.grey900,
                    ),
                  ),
                ],
              ),
            ),
          ];
        },
        footer: (pw.Context context) {
          return pw.Container(
            alignment: pw.Alignment.center,
            margin: const pw.EdgeInsets.only(top: 12),
            child: pw.Column(
              children: [
                pw.Divider(color: PdfColors.grey300),
                pw.SizedBox(height: 6),
                pw.Text(
                  "Generated via Echo Blog Platform  |  Page ${context.pageNumber} of ${context.pagesCount}",
                  style: pw.TextStyle(
                    font: fontItalic,
                    fontSize: 8,
                    color: PdfColors.grey500,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    // Save and print/download
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: '${title.replaceAll(' ', '_')}.pdf',
    );
  }
}
