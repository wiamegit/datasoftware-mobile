import 'package:flutter/material.dart';
import '../config/api.dart';

class HistoriqueScreen extends StatefulWidget {
  const HistoriqueScreen({super.key});
  @override
  State<HistoriqueScreen> createState() => _HistoriqueScreenState();
}

class _HistoriqueScreenState extends State<HistoriqueScreen> {
  List<dynamic> sales = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _fetchSales();
  }

  Future<void> _fetchSales() async {
    setState(() => loading = true);
    try {
      final dio = await ApiConfig.getDio();
      final res = await dio.get('/sales');
      setState(() {
        sales = res.data;
        loading = false;
      });
    } catch (e) {
      setState(() => loading = false);
    }
  }

  String _formatDate(String dateStr) {
    final date = DateTime.parse(dateStr);
    return '${date.day.toString().padLeft(2,'0')}/${date.month.toString().padLeft(2,'0')}/${date.year} ${date.hour.toString().padLeft(2,'0')}:${date.minute.toString().padLeft(2,'0')}';
  }

  Color _paymentColor(String mode) {
    switch (mode) {
      case 'CASH': return const Color(0xFF10B981);
      case 'CARD': return const Color(0xFF06B6D4);
      case 'CHECK': return const Color(0xFFF59E0B);
      case 'CREDIT': return const Color(0xFFEF4444);
      default: return const Color(0xFF94A3B8);
    }
  }

  String _paymentIcon(String mode) {
    switch (mode) {
      case 'CASH': return '💵';
      case 'CARD': return '💳';
      case 'CHECK': return '📝';
      case 'CREDIT': return '⏳';
      default: return '💰';
    }
  }

  void _showSaleDetail(Map<String, dynamic> sale) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A2E),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        maxChildSize: 0.9,
        minChildSize: 0.3,
        expand: false,
        builder: (_, controller) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 40, height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 16),
              Text('Ticket #${sale['id']}',
                style: const TextStyle(color: Colors.white,
                  fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(_formatDate(sale['date_vente'].toString()),
                style: const TextStyle(color: Color(0xFF94A3B8))),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${_paymentIcon(sale['mode_paiement'])} ${sale['mode_paiement']}',
                    style: TextStyle(color: _paymentColor(sale['mode_paiement']),
                      fontWeight: FontWeight.bold)),
                  Text('${double.parse(sale['total_ttc'].toString()).toStringAsFixed(2)} MAD',
                    style: const TextStyle(color: Color(0xFF6C3DE0),
                      fontSize: 20, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 8),
              Text('Caissier: ${sale['caissier_nom'] ?? 'N/A'}',
                style: const TextStyle(color: Color(0xFF94A3B8))),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('📄 Historique',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1A1A2E),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFF6C3DE0)),
            onPressed: _fetchSales,
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF6C3DE0)))
          : sales.isEmpty
              ? const Center(
                  child: Text('Aucune vente trouvée',
                    style: TextStyle(color: Color(0xFF94A3B8))))
              : RefreshIndicator(
                  onRefresh: _fetchSales,
                  color: const Color(0xFF6C3DE0),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: sales.length,
                    itemBuilder: (_, i) {
                      final sale = sales[i];
                      return GestureDetector(
                        onTap: () => _showSaleDetail(Map<String, dynamic>.from(sale)),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A1A2E),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFF6C3DE0).withOpacity(0.15)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44, height: 44,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF6C3DE0).withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Center(
                                  child: Text(
                                    _paymentIcon(sale['mode_paiement']),
                                    style: const TextStyle(fontSize: 20)),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Ticket #${sale['id']}',
                                      style: const TextStyle(
                                        color: Colors.white, fontWeight: FontWeight.bold)),
                                    Text(_formatDate(sale['date_vente'].toString()),
                                      style: const TextStyle(
                                        color: Color(0xFF94A3B8), fontSize: 12)),
                                  ],
                                ),
                              ),
                              Text(
                                '${double.parse(sale['total_ttc'].toString()).toStringAsFixed(2)} MAD',
                                style: const TextStyle(
                                  color: Color(0xFF6C3DE0),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}