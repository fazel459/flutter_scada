import 'dart:convert';
import 'dart:ui' as ui;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../providers/providers.dart';
import '../../utils/file_saver_stub.dart'
    if (dart.library.io) '../../utils/file_saver_io.dart';

class WorkspaceExporter {
  final GlobalKey repaintBoundaryKey;
  final GlobalKey fullCanvasRepaintKey;

  WorkspaceExporter({
    required this.repaintBoundaryKey,
    required this.fullCanvasRepaintKey,
  });

  Future<Uint8List?> captureScreenshot(
      {bool fullCanvas = false, required bool mounted}) async {
    try {
      final key = fullCanvas ? fullCanvasRepaintKey : repaintBoundaryKey;
      final boundary =
          key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return null;
      final image =
          await boundary.toImage(pixelRatio: fullCanvas ? 1.0 : 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (e) {
      debugPrint('Screenshot error: $e');
      return null;
    }
  }

  Future<void> exportFullCanvasPng(BuildContext context, WidgetRef ref,
      {required VoidCallback setLoading,
      required VoidCallback clearLoading}) async {
    setLoading();
    try {
      final bytes = await captureScreenshot(fullCanvas: true, mounted: true);
      if (bytes == null || !context.mounted) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to capture full canvas')),
          );
        }
        return;
      }
      final page = ref.read(currentPageProvider);
      final title = page?.title ?? 'workspace';
      final filename =
          '${title}_full_${DateTime.now().millisecondsSinceEpoch}.png';
      final saved = await saveFileToDownloads(bytes, filename);
      if (context.mounted) {
        if (saved != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Full canvas saved: $saved')),
          );
        } else {
          final pdf = pw.Document();
          pdf.addPage(pw.Page(
            pageFormat: PdfPageFormat.a4.landscape,
            build: (_) => pw.Image(pw.MemoryImage(bytes)),
          ));
          await Printing.sharePdf(
            bytes: await pdf.save(),
            filename: filename.replaceAll('.png', '.pdf'),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Full canvas export error: $e')),
        );
      }
    } finally {
      clearLoading();
    }
  }

  Future<void> exportPng(BuildContext context, WidgetRef ref,
      {required VoidCallback setLoading,
      required VoidCallback clearLoading}) async {
    setLoading();
    try {
      final bytes = await captureScreenshot(mounted: true);
      if (bytes == null || !context.mounted) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to capture screenshot')),
          );
        }
        return;
      }
      final page = ref.read(currentPageProvider);
      final title = page?.title ?? 'workspace';
      final filename =
          '${title}_${DateTime.now().millisecondsSinceEpoch}.png';
      final saved = await saveFileToDownloads(bytes, filename);
      if (context.mounted) {
        if (saved != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Saved: $saved')),
          );
        } else {
          final pdf = pw.Document();
          pdf.addPage(
            pw.Page(
              pageFormat: PdfPageFormat.a4.landscape,
              build: (_) => pw.Image(pw.MemoryImage(bytes)),
            ),
          );
          await Printing.sharePdf(
            bytes: await pdf.save(),
            filename: filename.replaceAll('.png', '.pdf'),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export error: $e')),
        );
      }
    } finally {
      clearLoading();
    }
  }

  Future<void> exportPdf(BuildContext context, WidgetRef ref,
      {required VoidCallback setLoading,
      required VoidCallback clearLoading}) async {
    setLoading();
    try {
      final pngBytes = await captureScreenshot(mounted: true);
      if (pngBytes == null || !context.mounted) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to capture screenshot')),
          );
        }
        return;
      }
      final page = ref.read(currentPageProvider);
      final title = page?.title ?? 'SCADA Workspace';

      final pdf = pw.Document();
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(20),
          build: (pw.Context ctx) {
            return pw.Column(
              children: [
                pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    color: PdfColor.fromHex('#1E293B'),
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(title,
                          style: const pw.TextStyle(
                              fontSize: 18,
                              color: PdfColors.white,
                              fontWeight: pw.FontWeight.bold)),
                      pw.Text(
                        '${DateTime.now().year}/${DateTime.now().month}/${DateTime.now().day}',
                        style: const pw.TextStyle(
                            fontSize: 10, color: PdfColors.grey400),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 12),
                pw.Expanded(
                  child: pw.Image(pw.MemoryImage(pngBytes)),
                ),
              ],
            );
          },
        ),
      );
      final pdfBytes = await pdf.save();
      final filename =
          '${title}_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final saved = await saveFileToDownloads(pdfBytes, filename);
      if (context.mounted) {
        if (saved != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Saved: $saved')),
          );
        } else {
          await Printing.sharePdf(bytes: pdfBytes, filename: filename);
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export PDF error: $e')),
        );
      }
    } finally {
      clearLoading();
    }
  }

  Future<void> exportJson(BuildContext context, WidgetRef ref) async {
    final page = ref.read(currentPageProvider);
    if (page == null) return;

    try {
      final jsonData = {
        'scada_version': '1.0.0',
        'exportedAt': DateTime.now().toIso8601String(),
        'page': page.toSaveJson(),
        'widgetCount': page.widgets.length,
      };

      final jsonString =
          const JsonEncoder.withIndent('  ').convert(jsonData);
      final bytes = utf8.encode(jsonString);
      final filename =
          '${page.title.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')}.scada.json';

      bool saved = false;
      try {
        final result = await FilePicker.platform.saveFile(
          dialogTitle: 'Export SCADA Page',
          fileName: filename,
          type: FileType.custom,
          allowedExtensions: ['json'],
          bytes: bytes,
        );
        if (result != null) saved = true;
      } catch (_) {}

      if (!saved) {
        final path =
            await saveFileToDownloads(Uint8List.fromList(bytes), filename);
        if (path != null) saved = true;
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(saved
                ? 'Exported: $filename'
                : 'Could not save file. Copying to clipboard instead.'),
            backgroundColor:
                saved ? const Color(0xFF16A34A) : Colors.orange,
            duration: const Duration(seconds: 2),
          ),
        );

        if (!saved) {
          await Clipboard.setData(ClipboardData(text: jsonString));
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('JSON copied to clipboard!'),
                backgroundColor: Color(0xFF2563EB),
                duration: Duration(seconds: 2),
              ),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Export JSON error: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Export error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }
}
