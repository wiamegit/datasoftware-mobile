import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../config/api.dart';

class AnalytiqueScreen extends StatefulWidget {
  const AnalytiqueScreen({super.key});

  @override
  State<AnalytiqueScreen> createState() => _AnalytiqueScreenState();
}

class _AnalytiqueScreenState extends State<AnalytiqueScreen> {
  bool _loading = true;
  List<dynamic> _ventes30j = [];
  List<dynamic> _categories = [];
  List<dynamic> _comparaison = [];
  List<dynamic> _topProduits = [];

  final List<Color> _chartColors = [
    const Color(0xFF1E3A8A),
    const Color(0xFF3B82F6),
    const Color(0xFF0891B2),
    const Color(0xFF059669),
    const Color(0xFF6C3DE0),
    const Color(0xFFD97706),
  ];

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
        dio.get('/dashboard/ventes-30j'),
        dio.get('/dashboard/ventes-categories'),
        dio.get('/dashboard/comparaison-mois'),
        dio.get('/dashboard/top-produits-30j'),
      ]);
      setState(() {
        _ventes30j = results[0].data;
        _categories = results[1].data;
        _comparaison = results[2].data;
        _topProduits = results[3].data;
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
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Analytique',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18)),
            Text('Tableau de bord avancé',
                style: TextStyle(color: Colors.white70, fontSize: 12)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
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
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildCourbeVentes(),
                  const SizedBox(height: 16),
                  _buildComparaisonMois(),
                  const SizedBox(height: 16),
                  _buildTopProduits(),
                  const SizedBox(height: 16),
                  _buildCategories(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }

  // ── 1. Courbe ventes 30 jours ──────────────────────────
  Widget _buildCourbeVentes() {
    if (_ventes30j.isEmpty) return _buildEmptyCard('Ventes sur 30 jours', 'Aucune donnée disponible');

    final spots = _ventes30j.asMap().entries.map((e) {
      final ca = double.tryParse(e.value['ca'].toString()) ?? 0;
      return FlSpot(e.key.toDouble(), ca);
    }).toList();

    final maxY = spots.map((s) => s.y).reduce((a, b) => a > b ? a : b);

    return _buildCard(
      title: 'Ventes sur 30 jours',
      icon: Icons.trending_up,
      child: SizedBox(
        height: 200,
        child: LineChart(
          LineChartData(
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: maxY > 0 ? maxY / 4 : 1,
              getDrawingHorizontalLine: (_) => FlLine(
                color: Colors.grey.shade100,
                strokeWidth: 1,
              ),
            ),
            titlesData: FlTitlesData(
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 50,
                  getTitlesWidget: (value, _) => Text(
                    '${(value / 1000).toStringAsFixed(0)}k',
                    style: const TextStyle(
                        fontSize: 10, color: Color(0xFF94A3B8)),
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  interval: (_ventes30j.length / 5).ceilToDouble(),
                  getTitlesWidget: (value, _) {
                    final idx = value.toInt();
                    if (idx >= 0 && idx < _ventes30j.length) {
                      final date = _ventes30j[idx]['jour'].toString();
                      final parts = date.split('-');
                      if (parts.length >= 3) {
                        return Text('${parts[2]}/${parts[1]}',
                            style: const TextStyle(
                                fontSize: 9, color: Color(0xFF94A3B8)));
                      }
                    }
                    return const Text('');
                  },
                ),
              ),
              rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false)),
              topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false)),
            ),
            borderData: FlBorderData(show: false),
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: true,
                color: const Color(0xFF1E3A8A),
                barWidth: 2.5,
                isStrokeCapRound: true,
                dotData: FlDotData(
                  show: spots.length <= 10,
                  getDotPainter: (_, __, ___, ____) =>
                      FlDotCirclePainter(
                    radius: 3,
                    color: const Color(0xFF1E3A8A),
                    strokeWidth: 2,
                    strokeColor: Colors.white,
                  ),
                ),
                belowBarData: BarAreaData(
                  show: true,
                  color: const Color(0xFF1E3A8A).withOpacity(0.08),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── 2. Comparaison mois ────────────────────────────────
  Widget _buildComparaisonMois() {
    if (_comparaison.isEmpty) return _buildEmptyCard('Comparaison mensuelle', 'Aucune donnée');

    return _buildCard(
      title: 'Comparaison mensuelle CA',
      icon: Icons.compare_arrows,
      child: SizedBox(
        height: 180,
        child: BarChart(
          BarChartData(
            alignment: BarChartAlignment.spaceAround,
            maxY: _comparaison.map((m) =>
                double.tryParse(m['ca'].toString()) ?? 0)
                .reduce((a, b) => a > b ? a : b) * 1.2,
            barGroups: _comparaison.asMap().entries.map((e) {
              final ca = double.tryParse(
                  e.value['ca'].toString()) ?? 0;
              return BarChartGroupData(
                x: e.key,
                barRods: [
                  BarChartRodData(
                    toY: ca,
                    color: _chartColors[e.key % _chartColors.length],
                    width: 40,
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(6)),
                  ),
                ],
              );
            }).toList(),
            titlesData: FlTitlesData(
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, _) {
                    final idx = value.toInt();
                    if (idx >= 0 && idx < _comparaison.length) {
                      final mois = _comparaison[idx]['mois']
                          .toString()
                          .trim()
                          .split(' ');
                      return Text(
                        mois.isNotEmpty ? mois[0].substring(0, 3) : '',
                        style: const TextStyle(
                            fontSize: 11, color: Color(0xFF64748B)),
                      );
                    }
                    return const Text('');
                  },
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 55,
                  getTitlesWidget: (value, _) => Text(
                    '${(value / 1000).toStringAsFixed(0)}k MAD',
                    style: const TextStyle(
                        fontSize: 9, color: Color(0xFF94A3B8)),
                  ),
                ),
              ),
              rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false)),
              topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false)),
            ),
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              getDrawingHorizontalLine: (_) => FlLine(
                color: Colors.grey.shade100,
                strokeWidth: 1,
              ),
            ),
            borderData: FlBorderData(show: false),
          ),
        ),
      ),
    );
  }

  // ── 3. Top produits ────────────────────────────────────
  Widget _buildTopProduits() {
    if (_topProduits.isEmpty) return _buildEmptyCard('Top produits', 'Aucune vente ce mois');

    final maxVal = _topProduits
        .map((p) => double.tryParse(p['total_vendu'].toString()) ?? 0)
        .reduce((a, b) => a > b ? a : b);

    return _buildCard(
      title: 'Top 5 produits vendus',
      icon: Icons.emoji_events,
      child: SizedBox(
        height: _topProduits.length * 52.0,
        child: BarChart(
          BarChartData(
            alignment: BarChartAlignment.center,
            maxY: maxVal * 1.2,
            barGroups: _topProduits.asMap().entries.map((e) {
              final val = double.tryParse(
                  e.value['total_vendu'].toString()) ?? 0;
              return BarChartGroupData(
                x: e.key,
                barRods: [
                  BarChartRodData(
                    toY: val,
                    color: _chartColors[e.key % _chartColors.length],
                    width: 18,
                    borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(6)),
                  ),
                ],
              );
            }).toList(),
            titlesData: FlTitlesData(
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 110,
                  getTitlesWidget: (value, _) {
                    final idx = value.toInt();
                    if (idx >= 0 && idx < _topProduits.length) {
                      final nom = _topProduits[idx]['nom'].toString();
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Text(
                          nom.length > 14
                              ? '${nom.substring(0, 14)}...'
                              : nom,
                          style: const TextStyle(
                              fontSize: 10,
                              color: Color(0xFF64748B)),
                          textAlign: TextAlign.right,
                        ),
                      );
                    }
                    return const Text('');
                  },
                ),
              ),
              rightTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 30,
                  getTitlesWidget: (value, _) {
                    final idx = value.toInt();
                    if (idx >= 0 && idx < _topProduits.length) {
                      return Text(
                        '${_topProduits[idx]['total_vendu']}',
                        style: const TextStyle(
                            fontSize: 10,
                            color: Color(0xFF1E3A8A),
                            fontWeight: FontWeight.bold),
                      );
                    }
                    return const Text('');
                  },
                ),
              ),
              topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false)),
              bottomTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false)),
            ),
            gridData: const FlGridData(show: false),
            borderData: FlBorderData(show: false),
          ),
          swapAnimationDuration: const Duration(milliseconds: 400),
        ),
      ),
    );
  }

  // ── 4. Répartition catégories ──────────────────────────
  Widget _buildCategories() {
    if (_categories.isEmpty) return _buildEmptyCard('Répartition par catégorie', 'Aucune donnée');

    final total = _categories.fold<double>(
        0, (sum, c) => sum + (double.tryParse(c['ca'].toString()) ?? 0));

    return _buildCard(
      title: 'Répartition par catégorie',
      icon: Icons.pie_chart,
      child: Row(
        children: [
          SizedBox(
            width: 160,
            height: 160,
            child: PieChart(
              PieChartData(
                sections: _categories.asMap().entries.map((e) {
                  final ca = double.tryParse(
                      e.value['ca'].toString()) ?? 0;
                  final pct = total > 0 ? (ca / total * 100) : 0;
                  return PieChartSectionData(
                    color: _chartColors[e.key % _chartColors.length],
                    value: ca,
                    title: '${pct.toStringAsFixed(0)}%',
                    radius: 55,
                    titleStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.white),
                  );
                }).toList(),
                sectionsSpace: 2,
                centerSpaceRadius: 30,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: _categories.asMap().entries.map((e) {
                final ca = double.tryParse(
                    e.value['ca'].toString()) ?? 0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: _chartColors[
                              e.key % _chartColors.length],
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          e.value['categorie'].toString(),
                          style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF64748B)),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '${ca.toStringAsFixed(0)} MAD',
                        style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1E293B)),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ── Helpers ────────────────────────────────────────────
  Widget _buildCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E3A8A).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: const Color(0xFF1E3A8A), size: 16),
              ),
              const SizedBox(width: 10),
              Text(title,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B))),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildEmptyCard(String title, String message) {
    return _buildCard(
      title: title,
      icon: Icons.bar_chart,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(message,
              style: const TextStyle(
                  color: Color(0xFF94A3B8), fontSize: 13)),
        ),
      ),
    );
  }
}