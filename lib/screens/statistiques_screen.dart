import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../config/api.dart';

class StatistiquesScreen extends StatefulWidget {
  const StatistiquesScreen({super.key});
  @override
  State<StatistiquesScreen> createState() => _StatistiquesScreenState();
}

class _StatistiquesScreenState extends State<StatistiquesScreen> {
  bool _loading = true;
  List<dynamic> _salesChart = [];
  List<dynamic> _topProducts = [];
  Map<String, dynamic> _stats = {};

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => _loading = true);
    try {
      final dio = await ApiConfig.getDio();
      final results = await Future.wait([
        dio.get('/dashboard/sales-chart'),
        dio.get('/dashboard/top-products'),
        dio.get('/dashboard/stats'),
      ]);
      setState(() {
        _salesChart = results[0].data;
        _topProducts = results[1].data;
        _stats = results[2].data;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
        title: const Text('Statistiques',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchData,
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF1E3A8A)))
          : RefreshIndicator(
              onRefresh: _fetchData,
              color: const Color(0xFF1E3A8A),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Cartes résumé
                    Row(
                      children: [
                        Expanded(
                          child: _MiniStatCard(
                            label: 'CA du mois',
                            value: '${double.parse((_stats['ca_jour'] ?? 0).toString()).toStringAsFixed(0)} MAD',
                            icon: Icons.trending_up,
                            color: const Color(0xFF1E3A8A),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _MiniStatCard(
                            label: 'Ventes',
                            value: '${_stats['nb_ventes'] ?? 0}',
                            icon: Icons.shopping_cart,
                            color: const Color(0xFF0891B2),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _MiniStatCard(
                            label: 'Produits',
                            value: '${_stats['total_produits'] ?? 0}',
                            icon: Icons.inventory_2,
                            color: const Color(0xFF059669),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _MiniStatCard(
                            label: 'Alertes stock',
                            value: '${_stats['nb_alertes'] ?? 0}',
                            icon: Icons.warning_amber,
                            color: const Color(0xFFD97706),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Graphique ventes
                    if (_salesChart.isNotEmpty) ...[
                      _SectionTitle(
                        title: 'Ventes des 30 derniers jours',
                        icon: Icons.bar_chart),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 2)),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Chiffre d\'affaires (MAD)',
                              style: TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 12)),
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 200,
                              child: BarChart(
                                BarChartData(
                                  alignment: BarChartAlignment.spaceAround,
                                  maxY: _salesChart
                                    .map((e) => double.parse(
                                      (e['ca'] ?? 0).toString()))
                                    .reduce((a, b) => a > b ? a : b) * 1.2,
                                  barTouchData: BarTouchData(
                                    touchTooltipData: BarTouchTooltipData(
                                      getTooltipItem: (group, groupIndex,
                                          rod, rodIndex) {
                                        return BarTooltipItem(
                                          '${rod.toY.toStringAsFixed(0)} MAD',
                                          const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12),
                                        );
                                      },
                                    ),
                                  ),
                                  titlesData: FlTitlesData(
                                    show: true,
                                    bottomTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        getTitlesWidget: (value, meta) {
                                          final idx = value.toInt();
                                          if (idx >= 0 &&
                                              idx < _salesChart.length) {
                                            final date = _salesChart[idx]
                                              ['date'].toString();
                                            final parts = date.split('-');
                                            if (parts.length >= 3) {
                                              return Text(
                                                '${parts[2]}/${parts[1]}',
                                                style: const TextStyle(
                                                  fontSize: 9,
                                                  color: Color(0xFF94A3B8)),
                                              );
                                            }
                                          }
                                          return const Text('');
                                        },
                                        reservedSize: 30,
                                      ),
                                    ),
                                    leftTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        getTitlesWidget: (value, meta) =>
                                          Text(
                                            value.toInt().toString(),
                                            style: const TextStyle(
                                              fontSize: 9,
                                              color: Color(0xFF94A3B8)),
                                          ),
                                        reservedSize: 40,
                                      ),
                                    ),
                                    topTitles: const AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: false)),
                                    rightTitles: const AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: false)),
                                  ),
                                  gridData: FlGridData(
                                    show: true,
                                    drawVerticalLine: false,
                                    getDrawingHorizontalLine: (value) =>
                                      FlLine(
                                        color: const Color(0xFFE2E8F0),
                                        strokeWidth: 1),
                                  ),
                                  borderData: FlBorderData(show: false),
                                  barGroups: _salesChart
                                    .asMap()
                                    .entries
                                    .map((e) => BarChartGroupData(
                                      x: e.key,
                                      barRods: [
                                        BarChartRodData(
                                          toY: double.parse(
                                            (e.value['ca'] ?? 0)
                                              .toString()),
                                          color: const Color(0xFF1E3A8A),
                                          width: 16,
                                          borderRadius:
                                            const BorderRadius.vertical(
                                              top: Radius.circular(4)),
                                        ),
                                      ],
                                    ))
                                    .toList(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Graphique top produits
                    if (_topProducts.isNotEmpty) ...[
                      _SectionTitle(
                        title: 'Top 5 produits vendus',
                        icon: Icons.emoji_events),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 2)),
                          ],
                        ),
                        child: Column(
                          children: [
                            SizedBox(
                              height: 220,
                              child: PieChart(
                                PieChartData(
                                  sectionsSpace: 3,
                                  centerSpaceRadius: 50,
                                  sections: _topProducts
                                    .asMap()
                                    .entries
                                    .map((e) {
                                      final colors = [
                                        const Color(0xFF1E3A8A),
                                        const Color(0xFF3B82F6),
                                        const Color(0xFF0891B2),
                                        const Color(0xFF059669),
                                        const Color(0xFFD97706),
                                      ];
                                      final qty = double.parse(
                                        (e.value['quantite_vendue'] ?? 0)
                                          .toString());
                                      return PieChartSectionData(
                                        value: qty,
                                        color: colors[e.key %
                                          colors.length],
                                        radius: 60,
                                        title: '${qty.toInt()}',
                                        titleStyle: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12),
                                      );
                                    })
                                    .toList(),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            // Légende
                            ..._topProducts.asMap().entries.map((e) {
                              final colors = [
                                const Color(0xFF1E3A8A),
                                const Color(0xFF3B82F6),
                                const Color(0xFF0891B2),
                                const Color(0xFF059669),
                                const Color(0xFFD97706),
                              ];
                              return Padding(
                                padding:
                                  const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 12, height: 12,
                                      decoration: BoxDecoration(
                                        color: colors[e.key %
                                          colors.length],
                                        shape: BoxShape.circle),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '${e.value['nom']}',
                                        style: const TextStyle(
                                          color: Color(0xFF1E293B),
                                          fontSize: 13),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Text(
                                      '${e.value['quantite_vendue']} unités',
                                      style: const TextStyle(
                                        color: Color(0xFF64748B),
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _MiniStatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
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
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                  style: TextStyle(
                    color: color,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
                Text(label,
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final IconData icon;
  const _SectionTitle({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: const Color(0xFF1E3A8A).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: const Color(0xFF1E3A8A), size: 18),
        ),
        const SizedBox(width: 10),
        Text(title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1E293B))),
      ],
    );
  }
}