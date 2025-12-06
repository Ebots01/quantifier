// lib/utils/pdf_generator.dart
import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:flutter/services.dart' show rootBundle;
import '../models/extraction_data.dart';
import '../utils/math_calculator.dart';

class PdfGenerator {
  static Future<File> generateReport({
    required ExtractionData data,
    required String imagePath,
    required double oilHeightMm,
    required List<ExtractionData> historyData,
    String? batchId,
  }) async {
    final pdf = pw.Document();

    // Load image
    final imageFile = File(imagePath);
    final imageBytes = await imageFile.readAsBytes();
    final image = pw.MemoryImage(imageBytes);

    // Get color values
    final rgb = data.detectedColor;
    final lab = MathCalculator.rgbToLab(rgb.red, rgb.green, rgb.blue);
    final interfaceQuality = MathCalculator.getInterfaceQuality(
      data.meniscusFactor,
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            // Header
            pw.Header(
              level: 0,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'QUANTIFIER ANALYSIS REPORT',
                    style: pw.TextStyle(
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Divider(thickness: 2),
                  pw.SizedBox(height: 8),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'Date: ${data.timestamp.toString().split('.')[0]}',
                        style: pw.TextStyle(fontSize: 12),
                      ),
                      if (batchId != null)
                        pw.Text(
                          'Batch ID: $batchId',
                          style: pw.TextStyle(fontSize: 12),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 24),

            // Sample Image
            pw.Container(
              alignment: pw.Alignment.center,
              child: pw.Column(
                children: [
                  pw.Text(
                    'Sample Image',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  pw.Container(
                    height: 300,
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.grey),
                    ),
                    child: pw.Image(image, fit: pw.BoxFit.contain),
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 32),

            // Results Table
            pw.Text(
              'Measurement Results',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 10),

            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey),
              children: [
                _buildTableRow('Parameter', 'Value', isHeader: true),
                _buildTableRow(
                  'Tube Diameter',
                  '${data.tubeDiameter.toStringAsFixed(2)} mm',
                ),
                _buildTableRow(
                  'Oil Layer Height',
                  '${oilHeightMm.toStringAsFixed(2)} mm',
                ),
                _buildTableRow(
                  'Calculated Volume',
                  '${data.oilVolume.toStringAsFixed(3)} mL',
                ),
                _buildTableRow(
                  'Meniscus Factor',
                  data.meniscusFactor.toStringAsFixed(2),
                ),
                _buildTableRow(
                  'Oil Position',
                  data.isOilFloating ? 'Floating (Top)' : 'Sunk (Bottom)',
                ),
              ],
            ),

            pw.SizedBox(height: 24),

            // Color Analysis
            pw.Text(
              'Color Analysis',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 10),

            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey),
              children: [
                _buildTableRow('Color Space', 'Values', isHeader: true),
                _buildTableRow(
                  'RGB',
                  '(${rgb.red}, ${rgb.green}, ${rgb.blue})',
                ),
                _buildTableRow(
                  'Lab',
                  'L*: ${lab['L']!.toStringAsFixed(1)}, '
                      'a*: ${lab['a']!.toStringAsFixed(1)}, '
                      'b*: ${lab['b']!.toStringAsFixed(1)}',
                ),
              ],
            ),

            pw.SizedBox(height: 24),

            // Quality Assessment
            pw.Text(
              'Quality Assessment',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 10),

            pw.Container(
              padding: pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey200,
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Interface Quality: $interfaceQuality',
                    style: pw.TextStyle(fontSize: 14),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Text(
                    'Pixel Scale: ${data.pixelScale.toStringAsFixed(2)} pixels/mm',
                    style: pw.TextStyle(fontSize: 12, color: PdfColors.grey700),
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 24),

            // Historical Data Chart (Text representation)
            if (historyData.length > 1) ...[
              pw.Text(
                'Recent Extraction History',
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey),
                children: [
                  _buildTableRow(
                    'Sample',
                    'Volume (mL)',
                    'Date',
                    isHeader: true,
                  ),
                  ...historyData.take(5).map((record) {
                    final index = historyData.indexOf(record) + 1;
                    return _buildTableRow(
                      '#$index',
                      record.oilVolume.toStringAsFixed(3),
                      record.timestamp.toString().split(' ')[0],
                    );
                  }).toList(),
                ],
              ),
            ],

            pw.SizedBox(height: 32),

            // Footer / Disclaimer
            pw.Container(
              padding: pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'DISCLAIMER',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'This report is generated by Quantifier App for laboratory reference only. '
                    'Results should be verified by standard analytical methods. '
                    'The accuracy depends on proper calibration and measurement technique.',
                    style: pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
                  ),
                ],
              ),
            ),
          ];
        },
      ),
    );

    // Save PDF
    final output = await _getOutputFile();
    await output.writeAsBytes(await pdf.save());
    return output;
  }

  static pw.TableRow _buildTableRow(
    String col1,
    String col2, [
    String? col3,
    bool isHeader = false,
  ]) {
    final style = pw.TextStyle(
      fontSize: isHeader ? 12 : 10,
      fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
      color: isHeader ? PdfColors.white : PdfColors.black,
    );

    final bgColor = isHeader ? PdfColors.blue : PdfColors.white;

    return pw.TableRow(
      decoration: pw.BoxDecoration(color: bgColor),
      children: [
        pw.Padding(
          padding: pw.EdgeInsets.all(8),
          child: pw.Text(col1, style: style),
        ),
        pw.Padding(
          padding: pw.EdgeInsets.all(8),
          child: pw.Text(col2, style: style),
        ),
        if (col3 != null)
          pw.Padding(
            padding: pw.EdgeInsets.all(8),
            child: pw.Text(col3, style: style),
          ),
      ],
    );
  }

  static Future<File> _getOutputFile() async {
    final directory = Directory('/storage/emulated/0/Download');
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return File('${directory.path}/quantifier_report_$timestamp.pdf');
  }
}
