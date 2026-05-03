import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../config/api.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  List<dynamic> _produits = [];
  List<dynamic> _ventes = [];
  bool _loading = false;
  bool _hasSearched = false;

  Future<void> _search(String query) async {
    if (query.trim().length < 2) return;
    setState(() { _loading = true; _hasSearched = true; });
    try {
      final dio = await ApiConfig.getDio();
      final results = await Future.wait([
        dio.get('/products?search=${Uri.encodeComponent(query)}'),
        dio.get('/sales?search=${Uri.encodeComponent(query)}'),
      ]);
      setState(() {
        _produits = results[0].data is List ? results[0].data : [];
        _ventes = results[1].data is List ? results[1].data : [];
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E3A8A),
        iconTheme: const IconThemeData(color: Colors.white),
        title: TextField(
          controller: _controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white, fontSize: 16),
          decoration: const InputDecoration(
            hintText: 'Rechercher produit, vente...',
            hintStyle: TextStyle(color: Colors.white60),
            border: InputBorder.none,
          ),
          onChanged: (val) {
            if (val.length >= 2) _search(val);
          },
        ),
        actions: [
          if (_controller.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear, color: Colors.white),
              onPressed: () {
                _controller.clear();
                setState(() {
                  _produits = [];
                  _ventes = [];
                  _hasSearched = false;
                });
              },
            ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF1E3A8A)))
          : !_hasSearched
              ? _buildInitial()
              : _buildResults(),
    );
  }

  Widget _buildInitial() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.search, size: 72, color: Color(0xFFCBD5E1)),
          const SizedBox(height: 16),
          const Text('Tapez pour rechercher',
              style: TextStyle(fontSize: 16, color: Color(0xFF94A3B8))),
          const SizedBox(height: 8),
          const Text('Produits, ventes, catégories...',
              style: TextStyle(fontSize: 13, color: Color(0xFFCBD5E1))),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  Widget _buildResults() {
    if (_produits.isEmpty && _ventes.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search_off, size: 64, color: Color(0xFFCBD5E1)),
            const SizedBox(height: 16),
            Text('Aucun résultat pour "${_controller.text}"',
                style: const TextStyle(
                    fontSize: 15, color: Color(0xFF94A3B8))),
          ],
        ),
      ).animate().fadeIn(duration: 300.ms);
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Produits
        if (_produits.isNotEmpty) ...[
          _buildSectionTitle('Produits', _produits.length),
          const SizedBox(height: 8),
          ..._produits.take(5).toList().asMap().entries.map((e) =>
            _buildProduitCard(e.value, e.key)),
          const SizedBox(height: 16),
        ],

        // Ventes
        if (_ventes.isNotEmpty) ...[
          _buildSectionTitle('Ventes', _ventes.length),
          const SizedBox(height: 8),
          ..._ventes.take(5).toList().asMap().entries.map((e) =>
            _buildVenteCard(e.value, e.key)),
        ],
      ],
    );
  }

  Widget _buildSectionTitle(String title, int count) {
    return Row(
      children: [
        Text(title,
            style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B))),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0xFF1E3A8A).withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text('$count',
              style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF1E3A8A),
                  fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }

  Widget _buildProduitCard(dynamic p, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ?? Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: ListTile(
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFF1E3A8A).withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.inventory_2_outlined,
              color: Color(0xFF1E3A8A), size: 20),
        ),
        title: Text(p['nom'] ?? '',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        subtitle: Text('${p['prix_vente']} MAD · Stock: ${p['stock_quantite']}',
            style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: (p['stock_quantite'] ?? 0) == 0
                ? Colors.red.shade50
                : Colors.green.shade50,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            (p['stock_quantite'] ?? 0) == 0 ? 'Rupture' : 'En stock',
            style: TextStyle(
              fontSize: 11,
              color: (p['stock_quantite'] ?? 0) == 0
                  ? Colors.red
                  : Colors.green,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    ).animate().fadeIn(delay: (index * 50).ms).slideX(begin: 0.1, end: 0);
  }

  Widget _buildVenteCard(dynamic v, int index) {
    final date = DateTime.tryParse(v['date_vente'] ?? '');
    final dateStr = date != null
        ? '${date.day}/${date.month}/${date.year}'
        : '';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ?? Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: ListTile(
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFF059669).withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.receipt_long,
              color: Color(0xFF059669), size: 20),
        ),
        title: Text('Vente #${v['id']}',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        subtitle: Text('$dateStr · ${v['mode_paiement']}',
            style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
        trailing: Text('${v['total_ttc']} MAD',
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF059669),
                fontSize: 14)),
      ),
    ).animate().fadeIn(delay: (index * 50).ms).slideX(begin: 0.1, end: 0);
  }
}