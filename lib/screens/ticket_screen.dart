import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'dart:typed_data';

class TicketScreen extends StatelessWidget {
  final Map<String, dynamic> vente;
  final List<Map<String, dynamic>> articles;

  const TicketScreen({
    super.key,
    required this.vente,
    required this.articles,
  });

  Future<Uint8List> _generatePdf() async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        margin: const pw.EdgeInsets.all(16),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            // En-tête
            pw.Text(
              'DataSoftware POS',
              style: pw.TextStyle(
                fontSize: 20,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              'Magasin Informatique',
              style: const pw.TextStyle(fontSize: 12),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              'Tel: +212 600 000 000',
              style: const pw.TextStyle(fontSize: 10),
            ),
            pw.Divider(thickness: 1),
            pw.SizedBox(height: 8),

            // Infos ticket
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Ticket #${vente['id']}',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.Text(
                  _formatDate(vente['date_vente']?.toString() ?? ''),
                  style: const pw.TextStyle(fontSize: 10),
                ),
              ],
            ),
            pw.Text(
              'Caissier: ${vente['caissier'] ?? 'Admin'}',
              style: const pw.TextStyle(fontSize: 10),
            ),
            pw.SizedBox(height: 8),
            pw.Divider(thickness: 0.5),

            // Articles
            pw.SizedBox(height: 8),
            pw.Row(
              children: [
                pw.Expanded(
                  flex: 3,
                  child: pw.Text('Article',
                      style:
                          pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
                ),
                pw.Expanded(
                  child: pw.Text('Qté',
                      style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold, fontSize: 11),
                      textAlign: pw.TextAlign.center),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text('Prix',
                      style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold, fontSize: 11),
                      textAlign: pw.TextAlign.right),
                ),
              ],
            ),
            pw.SizedBox(height: 4),
            pw.Divider(thickness: 0.5),

            ...articles.map((article) => pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 3),
                  child: pw.Row(
                    children: [
                      pw.Expanded(
                        flex: 3,
                        child: pw.Text(
                          article['nom'] ?? '',
                          style: const pw.TextStyle(fontSize: 10),
                          overflow: pw.TextOverflow.clip,
                        ),
                      ),
                      pw.Expanded(
                        child: pw.Text(
                          '${article['quantite']}',
                          style: const pw.TextStyle(fontSize: 10),
                          textAlign: pw.TextAlign.center,
                        ),
                      ),
                      pw.Expanded(
                        flex: 2,
                        child: pw.Text(
                          '${double.parse(article['prix_unitaire'].toString()).toStringAsFixed(2)} MAD',
                          style: const pw.TextStyle(fontSize: 10),
                          textAlign: pw.TextAlign.right,
                        ),
                      ),
                    ],
                  ),
                )),

            pw.Divider(thickness: 0.5),
            pw.SizedBox(height: 8),

            // Total
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Sous-total :',
                    style: const pw.TextStyle(fontSize: 11)),
                pw.Text(
                  '${double.parse(vente['total_ttc'].toString()).toStringAsFixed(2)} MAD',
                  style: const pw.TextStyle(fontSize: 11),
                ),
              ],
            ),
            pw.SizedBox(height: 4),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Mode paiement :',
                    style: const pw.TextStyle(fontSize: 11)),
                pw.Text(
                  vente['mode_paiement'] ?? 'CASH',
                  style: const pw.TextStyle(fontSize: 11),
                ),
              ],
            ),
            if (vente['amount_received'] != null) ...[
              pw.SizedBox(height: 4),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Montant reçu :',
                      style: const pw.TextStyle(fontSize: 11)),
                  pw.Text(
                    '${double.parse(vente['amount_received'].toString()).toStringAsFixed(2)} MAD',
                    style: const pw.TextStyle(fontSize: 11),
                  ),
                ],
              ),
              pw.SizedBox(height: 4),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Monnaie :',
                      style: const pw.TextStyle(fontSize: 11)),
                  pw.Text(
                    '${double.parse(vente['change_amount'].toString()).toStringAsFixed(2)} MAD',
                    style: const pw.TextStyle(fontSize: 11),
                  ),
                ],
              ),
            ],

            pw.SizedBox(height: 8),
            pw.Divider(thickness: 1),

            // TOTAL
            pw.SizedBox(height: 8),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('TOTAL :',
                    style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold)),
                pw.Text(
                  '${double.parse(vente['total_ttc'].toString()).toStringAsFixed(2)} MAD',
                  style: pw.TextStyle(
                      fontSize: 16, fontWeight: pw.FontWeight.bold),
                ),
              ],
            ),

            pw.SizedBox(height: 16),
            pw.Divider(thickness: 0.5),
            pw.SizedBox(height: 8),

            // Pied de page
            pw.Text(
              'Merci pour votre achat !',
              style: pw.TextStyle(
                  fontSize: 12, fontWeight: pw.FontWeight.bold),
              textAlign: pw.TextAlign.center,
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              'www.bitstore.ma',
              style: const pw.TextStyle(fontSize: 10),
              textAlign: pw.TextAlign.center,
            ),
          ],
        ),
      ),
    );

    return pdf.save();
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year} '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = double.parse(vente['total_ttc'].toString());
    final received = double.parse(
        (vente['amount_received'] ?? vente['total_ttc']).toString());
    final change = double.parse(
        (vente['change_amount'] ?? 0).toString());

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E3A8A),
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          'Ticket #${vente['id']}',
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          // Bouton imprimer
          IconButton(
            icon: const Icon(Icons.print, color: Colors.white),
            tooltip: 'Imprimer',
            onPressed: () async {
              final pdfData = await _generatePdf();
              await Printing.layoutPdf(
                onLayout: (_) => pdfData,
                name: 'Ticket_${vente['id']}',
              );
            },
          ),
          // Bouton partager
          IconButton(
            icon: const Icon(Icons.share, color: Colors.white),
            tooltip: 'Partager',
            onPressed: () async {
              final pdfData = await _generatePdf();
              await Printing.sharePdf(
                bytes: pdfData,
                filename: 'Ticket_${vente['id']}.pdf',
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Aperçu PDF
          Expanded(
            child: PdfPreview(
              build: (_) => _generatePdf(),
              allowPrinting: true,
              allowSharing: true,
              canChangePageFormat: false,
              canChangeOrientation: false,
              canDebug: false,
              pdfFileName: 'Ticket_${vente['id']}.pdf',
            ),
          ),

          // Boutons en bas
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 10,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: Row(
              children: [
                // Bouton Imprimer Bluetooth
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final pdfData = await _generatePdf();
                      await Printing.layoutPdf(
                        onLayout: (_) => pdfData,
                        name: 'Ticket_${vente['id']}',
                      );
                    },
                    icon: const Icon(Icons.bluetooth, size: 18),
                    label: const Text('Imprimer'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E3A8A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Bouton Partager
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final pdfData = await _generatePdf();
                      await Printing.sharePdf(
                        bytes: pdfData,
                        filename: 'Ticket_${vente['id']}.pdf',
                      );
                    },
                    icon: const Icon(Icons.share, size: 18),
                    label: const Text('Partager'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF059669),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}