// lib/screens/report_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import 'package:printing/printing.dart';
import '../models/extraction_data.dart';
import '../providers/analysis_provider.dart';
import '../utils/pdf_generator.dart';
import '../utils/math_calculator.dart';

class ReportScreen extends StatefulWidget {
  final String imagePath;
  final ExtractionData extractionData;
  final double oilHeightMm;

  const ReportScreen({
    Key? key,
    required this.imagePath,
    required this.extractionData,
    required this.oilHeightMm,
  }) : super(key: key);

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  bool _isGeneratingPdf = false;

  @override
  void initState() {
    super.initState();
    // Save to provider
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<AnalysisProvider>(context, listen: false);
      provider.updateMeasurementData(widget.extractionData);
    });
  }

  Future<void> _generateAndSharePdf() async {
    setState(() => _isGeneratingPdf = true);

    try {
      final provider = Provider.of<AnalysisProvider>(context, listen: false);

      final pdfFile = await PdfGenerator.generateReport(
        data: widget.extractionData,
        imagePath: widget.imagePath,
        oilHeightMm: widget.oilHeightMm,
        historyData: provider.history,
        batchId: widget.extractionData.batchId,
      );

      // Share PDF
      await Printing.sharePdf(
        bytes: await pdfFile.readAsBytes(),
        filename:
            'quantifier_report_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('PDF generated successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error generating PDF: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isGeneratingPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AnalysisProvider>(context);
    final recentData = provider.getRecentExtractions(5);
    final lab = MathCalculator.rgbToLab(
      widget.extractionData.detectedColor.red,
      widget.extractionData.detectedColor.green,
      widget.extractionData.detectedColor.blue,
    );
    final interfaceQuality = MathCalculator.getInterfaceQuality(
      widget.extractionData.meniscusFactor,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text('Analysis Report'),
        backgroundColor: Colors.black87,
        actions: [
          IconButton(
            icon: Icon(Icons.home),
            onPressed: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header Card
              Card(
                elevation: 4,
                color: Colors.blue.shade50,
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Icon(Icons.check_circle, color: Colors.green, size: 60),
                      SizedBox(height: 10),
                      Text(
                        'Analysis Complete',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        widget.extractionData.timestamp.toString().split(
                          '.',
                        )[0],
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ),

              SizedBox(height: 20),

              // Results Card
              Card(
                elevation: 4,
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Measurement Results',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Divider(),
                      SizedBox(height: 10),
                      _buildResultRow(
                        'Tube Diameter',
                        '${widget.extractionData.tubeDiameter.toStringAsFixed(2)} mm',
                      ),
                      _buildResultRow(
                        'Oil Height',
                        '${widget.oilHeightMm.toStringAsFixed(2)} mm',
                      ),
                      _buildResultRow(
                        'Calculated Volume',
                        '${widget.extractionData.oilVolume.toStringAsFixed(3)} mL',
                        highlight: true,
                      ),
                      _buildResultRow(
                        'Oil Position',
                        widget.extractionData.isOilFloating
                            ? 'Floating (Top)'
                            : 'Sunk (Bottom)',
                      ),
                      _buildResultRow('Interface Quality', interfaceQuality),
                    ],
                  ),
                ),
              ),

              SizedBox(height: 20),

              // Color Analysis Card
              Card(
                elevation: 4,
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Color Analysis',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Divider(),
                      SizedBox(height: 10),
                      Row(
                        children: [
                          Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              color: widget.extractionData.detectedColor,
                              border: Border.all(color: Colors.grey),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'RGB: (${widget.extractionData.detectedColor.red}, ${widget.extractionData.detectedColor.green}, ${widget.extractionData.detectedColor.blue})',
                                ),
                                SizedBox(height: 5),
                                Text('L*: ${lab['L']!.toStringAsFixed(1)}'),
                                Text('a*: ${lab['a']!.toStringAsFixed(1)}'),
                                Text('b*: ${lab['b']!.toStringAsFixed(1)}'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              SizedBox(height: 20),

              // Historical Chart
              if (recentData.length > 1)
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Volume Trend (Last ${recentData.length} Extractions)',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 20),
                        Container(
                          height: 200,
                          child: LineChart(
                            LineChartData(
                              gridData: FlGridData(show: true),
                              titlesData: FlTitlesData(
                                leftTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 40,
                                  ),
                                ),
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 30,
                                  ),
                                ),
                                rightTitles: AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                topTitles: AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                              ),
                              borderData: FlBorderData(show: true),
                              lineBarsData: [
                                LineChartBarData(
                                  spots: recentData
                                      .asMap()
                                      .entries
                                      .map(
                                        (e) => FlSpot(
                                          e.key.toDouble(),
                                          e.value.oilVolume,
                                        ),
                                      )
                                      .toList(),
                                  isCurved: true,
                                  color: Colors.blue,
                                  barWidth: 3,
                                  dotData: FlDotData(show: true),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              SizedBox(height: 32),

              // Action Buttons
              ElevatedButton.icon(
                onPressed: _isGeneratingPdf ? null : _generateAndSharePdf,
                icon: _isGeneratingPdf
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(Icons.picture_as_pdf),
                label: Text(
                  _isGeneratingPdf
                      ? 'Generating PDF...'
                      : 'Generate & Share PDF',
                  style: TextStyle(fontSize: 18),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 16),
                ),
              ),

              SizedBox(height: 12),

              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
                icon: Icon(Icons.refresh),
                label: Text('New Analysis', style: TextStyle(fontSize: 18)),
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultRow(String label, String value, {bool highlight = false}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 16, color: Colors.grey.shade700),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: highlight ? FontWeight.bold : FontWeight.normal,
              color: highlight ? Colors.blue : Colors.black,
            ),
          ),
        ],
      ),
    );
  }
}
