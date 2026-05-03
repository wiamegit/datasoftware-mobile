import 'package:flutter/material.dart';
import '../config/api.dart';
import 'ajouter_produit_screen.dart';
import 'modifier_produit_screen.dart';

class ProduitsScreen extends StatefulWidget {
  const ProduitsScreen({super.key});
  @override
  State<ProduitsScreen> createState() => _ProduitsScreenState();
}

class _ProduitsScreenState extends State<ProduitsScreen> {
  List<dynamic> _allProducts = [];
  List<dynamic> _filtered = [];
  bool _loading = true;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchProducts();
    _searchController.addListener(_onSearch);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchProducts() async {
    setState(() => _loading = true);
    try {
      final dio = await ApiConfig.getDio();
      final res = await dio.get('/products');
      setState(() {
        _allProducts = res.data;
        _filtered = res.data;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  void _onSearch() {
    final q = _searchController.text.toLowerCase();
    setState(() {
      _filtered = q.isEmpty
          ? _allProducts
          : _allProducts.where((p) =>
              p['nom'].toString().toLowerCase().contains(q) ||
              (p['code_barre'] ?? '').toString().contains(q)).toList();
    });
  }

  Color _stockColor(dynamic product) {
    final stock = int.tryParse(product['stock_quantite'].toString()) ?? 0;
    final alerte = int.tryParse(product['stock_alerte'].toString()) ?? 5;
    if (stock == 0) return const Color(0xFFEF4444);
    if (stock <= alerte) return const Color(0xFFF59E0B);
    return const Color(0xFF10B981);
  }

  String _stockLabel(dynamic product) {
    final stock = int.tryParse(product['stock_quantite'].toString()) ?? 0;
    if (stock == 0) return 'Rupture';
    return '$stock unités';
  }

  Future<void> _deleteProduit(Map<String, dynamic> product) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Supprimer le produit',
          style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(
          'Voulez-vous vraiment supprimer "${product['nom']}" ?',
          style: const TextStyle(color: Color(0xFF64748B)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler',
              style: TextStyle(color: Color(0xFF64748B))),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Supprimer',
              style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final dio = await ApiConfig.getDio();
        await dio.delete('/products/${product['id']}');
        _fetchProducts();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('✅ "${product['nom']}" supprimé'),
            backgroundColor: const Color(0xFF059669),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
          ));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('❌ Erreur lors de la suppression'),
            backgroundColor: Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
          ));
        }
      }
    }
  }

  void _showDetail(Map<String, dynamic> product) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.inventory_2_outlined,
                    color: Color(0xFF1E3A8A), size: 28)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${product['nom']}',
                        style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B))),
                      if (product['code_barre'] != null)
                        Text('${product['code_barre']}',
                          style: const TextStyle(
                            color: Color(0xFF94A3B8), fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _DetailRow('Prix de vente',
              '${double.parse(product['prix_vente'].toString()).toStringAsFixed(2)} MAD',
              const Color(0xFF1E3A8A)),
            _DetailRow('Stock', _stockLabel(product), _stockColor(product)),
            _DetailRow('Seuil alerte',
              '${product['stock_alerte']} unités',
              const Color(0xFFF59E0B)),
            if (product['description'] != null &&
                product['description'].toString().isNotEmpty)
              _DetailRow('Description', '${product['description']}',
                const Color(0xFF64748B)),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(
                        builder: (_) => ModifierProduitScreen(
                          product: product)))
                        .then((updated) {
                          if (updated == true) _fetchProducts();
                        });
                    },
                    icon: const Icon(Icons.edit, size: 18),
                    label: const Text('Modifier'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E3A8A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _deleteProduit(product);
                    },
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Supprimer'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFEF4444),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
        title: const Text('Produits',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const AjouterProduitScreen()))
              .then((_) => _fetchProducts()),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchProducts,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: const Color(0xFF1E3A8A),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Rechercher par nom ou code-barres...',
                hintStyle: const TextStyle(color: Colors.white60),
                prefixIcon: const Icon(Icons.search, color: Colors.white70),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.white70),
                        onPressed: () {
                          _searchController.clear();
                          _onSearch();
                        })
                    : null,
                filled: true,
                fillColor: Colors.white.withOpacity(0.15),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 12),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: Colors.white,
            child: Row(
              children: [
                Text('${_filtered.length} produit(s)',
                  style: const TextStyle(
                    color: Color(0xFF64748B), fontSize: 13)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(20)),
                  child: Text('Total: ${_allProducts.length}',
                    style: const TextStyle(
                      color: Color(0xFF1E3A8A),
                      fontWeight: FontWeight.bold,
                      fontSize: 12)),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF1E3A8A)))
                : _filtered.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search_off,
                              size: 64, color: Color(0xFFCBD5E1)),
                            SizedBox(height: 12),
                            Text('Aucun produit trouvé',
                              style: TextStyle(color: Color(0xFF94A3B8))),
                          ],
                        ))
                    : RefreshIndicator(
                        onRefresh: _fetchProducts,
                        color: const Color(0xFF1E3A8A),
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _filtered.length,
                          itemBuilder: (_, i) {
                            final p = _filtered[i];
                            final stockColor = _stockColor(p);
                            return GestureDetector(
                              onTap: () => _showDetail(
                                Map<String, dynamic>.from(p)),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.04),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2)),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 48, height: 48,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEFF6FF),
                                        borderRadius:
                                          BorderRadius.circular(12)),
                                      child: const Icon(
                                        Icons.inventory_2_outlined,
                                        color: Color(0xFF1E3A8A), size: 22)),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                        children: [
                                          Text('${p['nom']}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF1E293B),
                                              fontSize: 14)),
                                          if (p['code_barre'] != null)
                                            Text('${p['code_barre']}',
                                              style: const TextStyle(
                                                color: Color(0xFF94A3B8),
                                                fontSize: 12)),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                        CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          '${double.parse(p['prix_vente'].toString()).toStringAsFixed(2)} MAD',
                                          style: const TextStyle(
                                            color: Color(0xFF1E3A8A),
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14)),
                                        const SizedBox(height: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: stockColor.withOpacity(0.1),
                                            borderRadius:
                                              BorderRadius.circular(20)),
                                          child: Text(_stockLabel(p),
                                            style: TextStyle(
                                              color: stockColor,
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold)),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(width: 8),
                                    Column(
                                      children: [
                                        GestureDetector(
                                          onTap: () => Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                ModifierProduitScreen(
                                                  product: Map<String,
                                                    dynamic>.from(p))))
                                            .then((updated) {
                                              if (updated == true)
                                                _fetchProducts();
                                            }),
                                          child: Container(
                                            padding: const EdgeInsets.all(6),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFEFF6FF),
                                              borderRadius:
                                                BorderRadius.circular(8)),
                                            child: const Icon(Icons.edit,
                                              color: Color(0xFF1E3A8A),
                                              size: 16)),
                                        ),
                                        const SizedBox(height: 6),
                                        GestureDetector(
                                          onTap: () => _deleteProduit(
                                            Map<String, dynamic>.from(p)),
                                          child: Container(
                                            padding: const EdgeInsets.all(6),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFFEF2F2),
                                              borderRadius:
                                                BorderRadius.circular(8)),
                                            child: const Icon(
                                              Icons.delete_outline,
                                              color: Color(0xFFEF4444),
                                              size: 16)),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label, value;
  final Color valueColor;
  const _DetailRow(this.label, this.value, this.valueColor);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(
            color: Color(0xFF64748B), fontSize: 14)),
          Text(value, style: TextStyle(
            color: valueColor,
            fontWeight: FontWeight.bold,
            fontSize: 14)),
        ],
      ),
    );
  }
}