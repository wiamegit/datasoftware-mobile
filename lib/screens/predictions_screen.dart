import 'package:flutter/material.dart';
import '../config/api.dart';

class PredictionsScreen extends StatefulWidget {
  const PredictionsScreen({super.key});
  @override
  State<PredictionsScreen> createState() => _PredictionsScreenState();
}

class _PredictionsScreenState extends State<PredictionsScreen> {
  bool _loading = true;
  String _resume = '';
  String _conseilGeneral = '';
  List<Map<String, dynamic>> _predictions = [];
  String _erreur = '';

  @override
  void initState() {
    super.initState();
    _genererPredictions();
  }

  Future<void> _genererPredictions() async {
    setState(() { _loading = true; _erreur = ''; });
    try {
      final dio = await ApiConfig.getDio();
      final res = await dio.get('/predictions');
      setState(() {
        _resume = res.data['resume'] ?? '';
        _conseilGeneral = res.data['conseil_general'] ?? '';
        _predictions = List<Map<String, dynamic>>.from(
            res.data['predictions'] ?? []);
        _loading = false;
      });
    } catch (e) {
      setState(() { _erreur = 'Erreur : $e'; _loading = false; });
    }
  }

  Color _getRisqueColor(String risque) {
    switch (risque.toLowerCase()) {
      case 'élevé': return Colors.red;
      case 'moyen': return Colors.orange;
      default: return const Color(0xFF059669);
    }
  }

  Color _getRisqueBg(String risque) {
    switch (risque.toLowerCase()) {
      case 'élevé': return Colors.red.shade50;
      case 'moyen': return Colors.orange.shade50;
      default: return Colors.green.shade50;
    }
  }

  IconData _getRisqueIcon(String risque) {
    switch (risque.toLowerCase()) {
      case 'élevé': return Icons.error_outline;
      case 'moyen': return Icons.warning_amber_rounded;
      default: return Icons.check_circle_outline;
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
            Text('Prédictions IA',
                style: TextStyle(color: Colors.white,
                    fontWeight: FontWeight.bold, fontSize: 18)),
            Text('Analyse intelligente Gemini',
                style: TextStyle(color: Colors.white70, fontSize: 12)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _genererPredictions,
          ),
        ],
      ),
      body: _loading ? _buildLoading()
          : _erreur.isNotEmpty ? _buildErreur()
          : _buildContenu(),
    );
  }

  Widget _buildLoading() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: Color(0xFF1E3A8A)),
          SizedBox(height: 20),
          Text('Gemini analyse vos données...',
              style: TextStyle(fontSize: 15,
                  fontWeight: FontWeight.w600, color: Color(0xFF1E293B))),
          SizedBox(height: 8),
          Text('Cela peut prendre quelques secondes',
              style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8))),
        ],
      ),
    );
  }

  Widget _buildErreur() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.cloud_off, size: 64, color: Color(0xFF94A3B8)),
          const SizedBox(height: 16),
          const Text('Impossible de générer les prédictions',
              style: TextStyle(fontSize: 16,
                  fontWeight: FontWeight.w600, color: Color(0xFF1E293B))),
          const SizedBox(height: 8),
          Text(_erreur, textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8))),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _genererPredictions,
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E3A8A),
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContenu() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Badge Gemini
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF1E3A8A).withOpacity(0.08),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.auto_awesome,
                      size: 14, color: Color(0xFF1E3A8A)),
                  const SizedBox(width: 6),
                  Text(
                    'Gemini IA · ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
                    style: const TextStyle(fontSize: 12,
                        color: Color(0xFF1E3A8A),
                        fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Résumé
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF1E3A8A),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.insights, color: Colors.white70, size: 16),
                  SizedBox(width: 8),
                  Text('Résumé de situation',
                      style: TextStyle(color: Colors.white70, fontSize: 13)),
                ],
              ),
              const SizedBox(height: 10),
              Text(_resume, style: const TextStyle(
                  color: Colors.white, fontSize: 14, height: 1.5)),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Titre
        const Row(
          children: [
            Icon(Icons.psychology, color: Color(0xFF1E3A8A), size: 20),
            SizedBox(width: 8),
            Text('Produits à surveiller',
                style: TextStyle(fontSize: 16,
                    fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
          ],
        ),
        const SizedBox(height: 12),

        // Cartes prédictions
        ..._predictions.map((pred) {
          final risque = pred['risque'] ?? 'faible';
          final jours = pred['jours_restants'];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: _getRisqueColor(risque).withOpacity(0.3)),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.04),
                    blurRadius: 8, offset: const Offset(0, 2)),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _getRisqueBg(risque),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(_getRisqueIcon(risque),
                            color: _getRisqueColor(risque), size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(pred['produit'] ?? '',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                    color: Color(0xFF1E293B))),
                            if (jours != null)
                              Text('Rupture dans ~$jours jour(s)',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: _getRisqueColor(risque))),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getRisqueBg(risque),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(risque.toUpperCase(),
                          style: TextStyle(
                              color: _getRisqueColor(risque),
                              fontSize: 11,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(pred['message'] ?? '',
                      style: const TextStyle(fontSize: 13,
                          color: Color(0xFF64748B), height: 1.4)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.lightbulb_outline,
                            size: 16, color: Color(0xFF1E3A8A)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(pred['action'] ?? '',
                              style: const TextStyle(fontSize: 13,
                                  color: Color(0xFF1E3A8A),
                                  fontWeight: FontWeight.w500)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),

        // Conseil général
        if (_conseilGeneral.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.shade200),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.star_outline,
                    color: Colors.amber.shade700, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(_conseilGeneral,
                      style: TextStyle(fontSize: 13,
                          color: Colors.amber.shade900, height: 1.4)),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
      ],
    );
  }
}