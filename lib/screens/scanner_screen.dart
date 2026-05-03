import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../config/api.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});
  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  bool _scanned = false;
  Map<String, dynamic>? _product;
  final MobileScannerController _controller = MobileScannerController();

  Future<void> _searchProduct(String code) async {
    if (_scanned) return;
    setState(() => _scanned = true);

    try {
      final dio = await ApiConfig.getDio();
      final res = await dio.get('/products/search?q=$code');
      if (res.data.isNotEmpty) {
        setState(() => _product = res.data[0]);
        _showProductModal(res.data[0]);
      } else {
        _showNotFound(code);
      }
    } catch (e) {
      setState(() => _scanned = false);
    }
  }

  void _showProductModal(Map<String, dynamic> product) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A2E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4,
              decoration: BoxDecoration(
                color: Colors.white24, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            const Text('✅ Produit trouvé',
              style: TextStyle(color: Color(0xFF10B981),
                fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('${product['nom']}',
              style: const TextStyle(color: Colors.white,
                fontSize: 20, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center),
            const SizedBox(height: 20),
            _InfoRow('💰 Prix',
              '${double.parse(product['prix_vente'].toString()).toStringAsFixed(2)} MAD',
              const Color(0xFF6C3DE0)),
            _InfoRow('📦 Stock',
              '${product['stock_quantite']} unités',
              product['stock_quantite'] > product['stock_alerte']
                ? const Color(0xFF10B981) : const Color(0xFFEF4444)),
            _InfoRow('🏷️ Catégorie',
              '${product['category_nom'] ?? 'N/A'}',
              const Color(0xFF06B6D4)),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  setState(() => _scanned = false);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6C3DE0),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Scanner à nouveau',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    ).then((_) => setState(() => _scanned = false));
  }

  void _showNotFound(String code) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        title: const Text('❌ Produit introuvable',
          style: TextStyle(color: Colors.white)),
        content: Text('Code: $code',
          style: const TextStyle(color: Color(0xFF94A3B8))),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() => _scanned = false);
            },
            child: const Text('OK', style: TextStyle(color: Color(0xFF6C3DE0))),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('📦 Scanner',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1A1A2E),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on, color: Color(0xFF6C3DE0)),
            onPressed: () => _controller.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: (capture) {
              final barcode = capture.barcodes.first;
              if (barcode.rawValue != null) {
                _searchProduct(barcode.rawValue!);
              }
            },
          ),
          // Overlay
          Container(
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.4),
            ),
          ),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Pointez vers un code-barres',
                  style: TextStyle(color: Colors.white, fontSize: 16)),
                const SizedBox(height: 24),
                Container(
                  width: 260, height: 160,
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFF6C3DE0), width: 3),
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                const SizedBox(height: 24),
                if (_scanned)
                  const CircularProgressIndicator(color: Color(0xFF6C3DE0)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class _InfoRow extends StatelessWidget {
  final String label, value;
  final Color valueColor;
  const _InfoRow(this.label, this.value, this.valueColor);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFF94A3B8))),
          Text(value, style: TextStyle(
            color: valueColor, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}