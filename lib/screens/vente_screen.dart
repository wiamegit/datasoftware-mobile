import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api.dart';
import '../services/connectivity_service.dart';
import '../services/database_service.dart';
import 'ticket_screen.dart';

class VenteScreen extends StatefulWidget {
  const VenteScreen({super.key});
  @override
  State<VenteScreen> createState() => _VenteScreenState();
}

class _VenteScreenState extends State<VenteScreen> {
  final _searchController = TextEditingController();
  List<dynamic> _searchResults = [];
  List<Map<String, dynamic>> _cart = [];
  String _paymentMode = 'CASH';
  final _amountController = TextEditingController();
  bool _loading = false;
  bool _searching = false;

  @override
  void dispose() {
    _searchController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _searchProduct(String query) async {
    if (query.trim().isEmpty) {
      setState(() => _searchResults = []);
      return;
    }
    setState(() => _searching = true);

    try {
      final isOnline = ConnectivityService().isOnline;

      if (isOnline) {
        // Recherche en ligne
        final dio = await ApiConfig.getDio();
        final res =
            await dio.get('/products/search?q=${query.trim()}');
        setState(() {
          _searchResults = res.data;
          _searching = false;
        });
        if (res.data.length == 1) {
          _addToCart(res.data[0]);
          _searchController.clear();
          setState(() => _searchResults = []);
        }
      } else {
        // Recherche hors ligne dans SQLite
        final results =
            await DatabaseService().searchProducts(query.trim());
        setState(() {
          _searchResults = results;
          _searching = false;
        });
        if (results.length == 1) {
          _addToCart(results[0]);
          _searchController.clear();
          setState(() => _searchResults = []);
        }
      }
    } catch (e) {
      setState(() => _searching = false);
    }
  }

  void _addToCart(dynamic product) {
    HapticFeedback.lightImpact();
    final existingIndex =
        _cart.indexWhere((item) => item['id'] == product['id']);

    if (existingIndex >= 0) {
      final currentQty = _cart[existingIndex]['quantite'] as int;
      final maxStock =
          int.tryParse(product['stock_quantite'].toString()) ?? 0;
      if (currentQty < maxStock) {
        setState(
            () => _cart[existingIndex]['quantite'] = currentQty + 1);
        _showToast('${product['nom']} +1');
      } else {
        _showToast('Stock maximum atteint !', isError: true);
      }
    } else {
      final stock =
          int.tryParse(product['stock_quantite'].toString()) ?? 0;
      if (stock > 0) {
        setState(() {
          _cart.add({
            'id': product['id'],
            'nom': product['nom'],
            'prix_vente':
                double.parse(product['prix_vente'].toString()),
            'stock_quantite': stock,
            'quantite': 1,
          });
        });
        _showToast('${product['nom']} ajouté ✅');
      } else {
        _showToast('Produit en rupture de stock !', isError: true);
      }
    }
  }

  void _removeFromCart(int index) {
    setState(() => _cart.removeAt(index));
  }

  void _increaseQty(int index) {
    final item = _cart[index];
    if (item['quantite'] < item['stock_quantite']) {
      setState(() => _cart[index]['quantite']++);
    } else {
      _showToast('Stock maximum atteint !', isError: true);
    }
  }

  void _decreaseQty(int index) {
    if (_cart[index]['quantite'] > 1) {
      setState(() => _cart[index]['quantite']--);
    } else {
      _removeFromCart(index);
    }
  }

  double get _total => _cart.fold(
      0,
      (sum, item) =>
          sum +
          (item['prix_vente'] as double) *
              (item['quantite'] as int));

  double get _change {
    final paid = double.tryParse(_amountController.text) ?? 0;
    return paid - _total;
  }

  void _showToast(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor:
          isError ? const Color(0xFFEF4444) : const Color(0xFF059669),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10)),
    ));
  }

  void _openScanner() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.black,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.6,
        child: Stack(
          children: [
            MobileScanner(
              onDetect: (capture) {
                final barcode = capture.barcodes.first;
                if (barcode.rawValue != null) {
                  Navigator.pop(context);
                  _searchController.text = barcode.rawValue!;
                  _searchProduct(barcode.rawValue!);
                  HapticFeedback.mediumImpact();
                }
              },
            ),
            Container(color: Colors.black.withOpacity(0.3)),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Scannez un code-barres',
                      style: TextStyle(
                          color: Colors.white, fontSize: 16)),
                  const SizedBox(height: 24),
                  Container(
                    width: 260,
                    height: 140,
                    decoration: BoxDecoration(
                      border: Border.all(
                          color: const Color(0xFF3B82F6), width: 3),
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 16,
              right: 16,
              child: IconButton(
                icon: const Icon(Icons.close,
                    color: Colors.white, size: 28),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _validateSale() async {
    if (_cart.isEmpty) {
      _showToast('Le panier est vide !', isError: true);
      return;
    }
    setState(() => _loading = true);

    try {
      final prefs = await _getPrefs();
      final userId = prefs['user_id'] ?? 1;
      final amountPaid =
          double.tryParse(_amountController.text) ?? _total;

      final saleItems = _cart
          .map((item) => ({
                'product_id': item['id'],
                'quantite': item['quantite'],
                'prix_unitaire': item['prix_vente'],
                'subtotal': item['prix_vente'] * item['quantite'],
              }))
          .toList();

      final isOnline = ConnectivityService().isOnline;

      if (isOnline) {
        // ── Mode en ligne ────────────────────────────
        final dio = await ApiConfig.getDio();
        final res = await dio.post('/sales', data: {
          'user_id': userId,
          'total_ttc': _total,
          'mode_paiement': _paymentMode,
          'amount_received': amountPaid,
          'change_amount':
              amountPaid > _total ? amountPaid - _total : 0,
          'items': saleItems,
        });

        setState(() => _loading = false);

        final cartSnapshot =
            List<Map<String, dynamic>>.from(_cart);
        final venteInfo = {
          'id': res.data['sale_id'],
          'total_ttc': _total,
          'mode_paiement': _paymentMode,
          'amount_received': amountPaid,
          'change_amount':
              amountPaid > _total ? amountPaid - _total : 0,
          'date_vente': DateTime.now().toIso8601String(),
          'caissier': prefs['user_name'] ?? 'Admin',
        };
        _showSuccessDialog(venteInfo, cartSnapshot);
      } else {
        // ── Mode hors ligne ──────────────────────────
        await DatabaseService().savePendingSale({
          'user_id': userId,
          'total_ttc': _total,
          'mode_paiement': _paymentMode,
          'amount_received': amountPaid,
          'change_amount':
              amountPaid > _total ? amountPaid - _total : 0,
          'items': json.encode(saleItems),
        });

        setState(() => _loading = false);

        final cartSnapshot =
            List<Map<String, dynamic>>.from(_cart);
        final venteInfo = {
          'id': 'OFFLINE-${DateTime.now().millisecondsSinceEpoch}',
          'total_ttc': _total,
          'mode_paiement': _paymentMode,
          'amount_received': amountPaid,
          'change_amount':
              amountPaid > _total ? amountPaid - _total : 0,
          'date_vente': DateTime.now().toIso8601String(),
          'caissier': prefs['user_name'] ?? 'Admin',
        };

        _showToast(
            '✅ Vente sauvegardée hors ligne — sera synchronisée à la reconnexion');
        _showSuccessDialog(venteInfo, cartSnapshot);
      }
    } catch (e) {
      setState(() => _loading = false);
      _showToast('Erreur lors de l\'enregistrement', isError: true);
    }
  }

  Future<Map<String, dynamic>> _getPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'user_id': prefs.getInt('user_id') ?? 1,
      'user_name': prefs.getString('user') ?? 'Admin',
    };
  }

  void _showSuccessDialog(
    Map<String, dynamic> venteData,
    List<Map<String, dynamic>> cartSnapshot,
  ) {
    final isOffline =
        venteData['id'].toString().startsWith('OFFLINE');

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: isOffline
                    ? const Color(0xFFFFFBEB)
                    : const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(36),
              ),
              child: Icon(
                isOffline
                    ? Icons.cloud_off
                    : Icons.check_circle_rounded,
                color: isOffline
                    ? const Color(0xFFD97706)
                    : const Color(0xFF059669),
                size: 44,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isOffline
                  ? 'Vente sauvegardée hors ligne !'
                  : 'Vente enregistrée !',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              ),
            ),
            if (isOffline) ...[
              const SizedBox(height: 8),
              const Text(
                'Sera synchronisée dès la reconnexion',
                style: TextStyle(
                    fontSize: 13, color: Color(0xFF94A3B8)),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'Total : ${double.parse(venteData['total_ttc'].toString()).toStringAsFixed(2)} MAD',
              style: const TextStyle(
                fontSize: 16,
                color: Color(0xFF1E3A8A),
                fontWeight: FontWeight.w600,
              ),
            ),
            if (_paymentMode == 'CASH' &&
                double.parse(
                        venteData['change_amount'].toString()) >
                    0) ...[
              const SizedBox(height: 4),
              Text(
                'Monnaie : ${double.parse(venteData['change_amount'].toString()).toStringAsFixed(2)} MAD',
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF059669),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              'Ticket N° ${venteData['id']}',
              style: const TextStyle(
                  color: Color(0xFF94A3B8), fontSize: 13),
            ),
          ],
        ),
        actions: [
          // Voir le ticket
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TicketScreen(
                      vente: venteData,
                      articles: cartSnapshot
                          .map((item) => {
                                'nom': item['nom'],
                                'quantite': item['quantite'],
                                'prix_unitaire': item['prix_vente'],
                              })
                          .toList(),
                    ),
                  ),
                );
                setState(() {
                  _cart.clear();
                  _amountController.clear();
                  _paymentMode = 'CASH';
                });
              },
              icon: const Icon(Icons.receipt_long, size: 18),
              label: const Text('Voir le ticket'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF059669),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Nouvelle vente
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                setState(() {
                  _cart.clear();
                  _amountController.clear();
                  _paymentMode = 'CASH';
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E3A8A),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Nouvelle vente',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isOnline = ConnectivityService().isOnline;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
        title: const Text('Point de Vente',
            style: TextStyle(
                fontWeight: FontWeight.bold, fontSize: 18)),
        centerTitle: true,
        actions: [
          // Badge hors ligne
          if (!isOnline)
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(
                  horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.3),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(
                children: [
                  Icon(Icons.wifi_off, color: Colors.white, size: 14),
                  SizedBox(width: 4),
                  Text('Hors ligne',
                      style: TextStyle(
                          color: Colors.white, fontSize: 12)),
                ],
              ),
            ),
          if (_cart.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20)),
              child: Text('${_cart.length} article(s)',
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13)),
            ),
        ],
      ),
      body: Column(
        children: [
          // Barre recherche + scanner
          Container(
            color: const Color(0xFF1E3A8A),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Rechercher produit...',
                      hintStyle:
                          const TextStyle(color: Colors.white60),
                      prefixIcon: const Icon(Icons.search,
                          color: Colors.white70),
                      suffixIcon: _searching
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2)))
                          : null,
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.15),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                    ),
                    onSubmitted: _searchProduct,
                    onChanged: (v) {
                      if (v.isEmpty) {
                        setState(() => _searchResults = []);
                      } else if (v.length >= 1) {
                        _searchProduct(v);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: _openScanner,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.qr_code_scanner,
                        color: Colors.white, size: 24),
                  ),
                ),
              ],
            ),
          ),

          // Résultats recherche
          if (_searchResults.isNotEmpty)
            Container(
              color: Colors.white,
              constraints: const BoxConstraints(maxHeight: 200),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _searchResults.length,
                itemBuilder: (_, i) {
                  final p = _searchResults[i];
                  return ListTile(
                    leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(8)),
                        child: const Icon(Icons.inventory_2_outlined,
                            color: Color(0xFF1E3A8A), size: 20)),
                    title: Text('${p['nom']}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14)),
                    subtitle: Text(
                        '${double.parse(p['prix_vente'].toString()).toStringAsFixed(2)} MAD • Stock: ${p['stock_quantite']}',
                        style: const TextStyle(fontSize: 12)),
                    trailing: IconButton(
                      icon: const Icon(Icons.add_circle,
                          color: Color(0xFF1E3A8A), size: 28),
                      onPressed: () {
                        _addToCart(p);
                        _searchController.clear();
                        setState(() => _searchResults = []);
                      },
                    ),
                    onTap: () {
                      _addToCart(p);
                      _searchController.clear();
                      setState(() => _searchResults = []);
                    },
                  );
                },
              ),
            ),

          // Panier
          Expanded(
            child: _cart.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.shopping_cart_outlined,
                            size: 80,
                            color: Colors.grey.shade300),
                        const SizedBox(height: 16),
                        const Text('Panier vide',
                            style: TextStyle(
                                color: Color(0xFF94A3B8),
                                fontSize: 18,
                                fontWeight: FontWeight.w500)),
                        const SizedBox(height: 8),
                        Text(
                          isOnline
                              ? 'Recherchez ou scannez un produit'
                              : 'Mode hors ligne — catalogue local disponible',
                          style: TextStyle(
                              color: isOnline
                                  ? const Color(0xFFCBD5E1)
                                  : Colors.orange,
                              fontSize: 14),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _cart.length,
                    itemBuilder: (_, i) {
                      final item = _cart[i];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                                color:
                                    Colors.black.withOpacity(0.04),
                                blurRadius: 8,
                                offset: const Offset(0, 2)),
                          ],
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text('${item['nom']}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF1E293B),
                                          fontSize: 14)),
                                  Text(
                                      '${(item['prix_vente'] as double).toStringAsFixed(2)} MAD/unité',
                                      style: const TextStyle(
                                          color: Color(0xFF94A3B8),
                                          fontSize: 12)),
                                ],
                              ),
                            ),
                            Row(
                              children: [
                                GestureDetector(
                                  onTap: () => _decreaseQty(i),
                                  child: Container(
                                      width: 32,
                                      height: 32,
                                      decoration: BoxDecoration(
                                          color: const Color(
                                              0xFFEFF6FF),
                                          borderRadius:
                                              BorderRadius.circular(
                                                  8)),
                                      child: const Icon(Icons.remove,
                                          color: Color(0xFF1E3A8A),
                                          size: 16)),
                                ),
                                Container(
                                  width: 40,
                                  alignment: Alignment.center,
                                  child: Text('${item['quantite']}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: Color(0xFF1E293B))),
                                ),
                                GestureDetector(
                                  onTap: () => _increaseQty(i),
                                  child: Container(
                                      width: 32,
                                      height: 32,
                                      decoration: BoxDecoration(
                                          color: const Color(
                                              0xFF1E3A8A),
                                          borderRadius:
                                              BorderRadius.circular(
                                                  8)),
                                      child: const Icon(Icons.add,
                                          color: Colors.white,
                                          size: 16)),
                                ),
                              ],
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.end,
                              children: [
                                Text(
                                    '${((item['prix_vente'] as double) * (item['quantite'] as int)).toStringAsFixed(2)}',
                                    style: const TextStyle(
                                        color: Color(0xFF1E3A8A),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14)),
                                const Text('MAD',
                                    style: TextStyle(
                                        color: Color(0xFF94A3B8),
                                        fontSize: 11)),
                              ],
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: () => _removeFromCart(i),
                              child: const Icon(Icons.close,
                                  color: Color(0xFFEF4444),
                                  size: 20)),
                          ],
                        ),
                      );
                    },
                  ),
          ),

          // Section paiement
          if (_cart.isNotEmpty)
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 20,
                      offset: const Offset(0, -4)),
                ],
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('TOTAL',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E293B))),
                      Text('${_total.toStringAsFixed(2)} MAD',
                          style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E3A8A))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _PaymentButton(
                        label: 'Espèces',
                        icon: Icons.payments_outlined,
                        isActive: _paymentMode == 'CASH',
                        onTap: () => setState(
                            () => _paymentMode = 'CASH'),
                      ),
                      const SizedBox(width: 8),
                      _PaymentButton(
                        label: 'Carte',
                        icon: Icons.credit_card,
                        isActive: _paymentMode == 'CARD',
                        onTap: () => setState(
                            () => _paymentMode = 'CARD'),
                      ),
                      const SizedBox(width: 8),
                      _PaymentButton(
                        label: 'Chèque',
                        icon: Icons.description_outlined,
                        isActive: _paymentMode == 'CHECK',
                        onTap: () => setState(
                            () => _paymentMode = 'CHECK'),
                      ),
                      const SizedBox(width: 8),
                      _PaymentButton(
                        label: 'Crédit',
                        icon: Icons.access_time,
                        isActive: _paymentMode == 'CREDIT',
                        onTap: () => setState(
                            () => _paymentMode = 'CREDIT'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_paymentMode == 'CASH') ...[
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _amountController,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(
                                color: Color(0xFF1E293B)),
                            decoration: InputDecoration(
                              labelText: 'Montant reçu (MAD)',
                              labelStyle: const TextStyle(
                                  color: Color(0xFF94A3B8)),
                              filled: true,
                              fillColor: const Color(0xFFF8FAFC),
                              border: OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                      color: Color(0xFFE2E8F0))),
                              enabledBorder: OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                      color: Color(0xFFE2E8F0))),
                              focusedBorder: OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                      color: Color(0xFF1E3A8A),
                                      width: 2)),
                              contentPadding:
                                  const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12),
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        if ((double.tryParse(
                                    _amountController.text) ??
                                0) >
                            _total) ...[
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                                color: const Color(0xFFECFDF5),
                                borderRadius:
                                    BorderRadius.circular(10)),
                            child: Column(
                              children: [
                                const Text('Monnaie',
                                    style: TextStyle(
                                        color: Color(0xFF059669),
                                        fontSize: 11)),
                                Text(
                                    '${_change.toStringAsFixed(2)} MAD',
                                    style: const TextStyle(
                                        color: Color(0xFF059669),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14)),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _loading ? null : _validateSale,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E3A8A),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(14)),
                      ),
                      child: _loading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5))
                          : Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.center,
                              children: [
                                const Icon(
                                    Icons.check_circle_outline,
                                    size: 22),
                                const SizedBox(width: 8),
                                Text(
                                    'Valider la vente • ${_total.toStringAsFixed(2)} MAD',
                                    style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight:
                                            FontWeight.w600)),
                              ],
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

class _PaymentButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;

  const _PaymentButton({
    required this.label,
    required this.icon,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isActive
                ? const Color(0xFF1E3A8A)
                : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: isActive
                    ? const Color(0xFF1E3A8A)
                    : const Color(0xFFE2E8F0)),
          ),
          child: Column(
            children: [
              Icon(icon,
                  color: isActive
                      ? Colors.white
                      : const Color(0xFF94A3B8),
                  size: 20),
              const SizedBox(height: 4),
              Text(label,
                  style: TextStyle(
                      color: isActive
                          ? Colors.white
                          : const Color(0xFF94A3B8),
                      fontSize: 11,
                      fontWeight: isActive
                          ? FontWeight.bold
                          : FontWeight.normal)),
            ],
          ),
        ),
      ),
    );
  }
}