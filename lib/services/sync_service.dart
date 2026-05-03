import 'dart:convert';
import 'package:flutter/material.dart';
import '../config/api.dart';
import 'database_service.dart';
import 'connectivity_service.dart';

class SyncService {
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance;
  SyncService._internal();

  bool _isSyncing = false;

  Future<void> syncAll() async {
    if (_isSyncing) return;
    if (!ConnectivityService().isOnline) return;

    _isSyncing = true;
    debugPrint('🔄 Sync démarré...');

    try {
      await Future.wait([
        _syncProducts(),
        _syncDashboard(),
        _syncPendingSales(),
      ]);
      debugPrint('✅ Sync terminé !');
    } catch (e) {
      debugPrint('❌ Erreur sync: $e');
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> _syncProducts() async {
    try {
      final dio = await ApiConfig.getDio();
      final res = await dio.get('/products');
      await DatabaseService().saveProducts(res.data);
      debugPrint('✅ Produits synchronisés: ${res.data.length}');
    } catch (e) {
      debugPrint('❌ Sync produits échoué: $e');
    }
  }

  Future<void> _syncDashboard() async {
    try {
      final dio = await ApiConfig.getDio();
      final results = await Future.wait([
        dio.get('/dashboard/stats'),
        dio.get('/dashboard/low-stock'),
      ]);
      await DatabaseService().saveDashboardStats(results[0].data);
      await DatabaseService().saveLowStock(results[1].data);
      debugPrint('✅ Dashboard synchronisé');
    } catch (e) {
      debugPrint('❌ Sync dashboard échoué: $e');
    }
  }

  Future<void> _syncPendingSales() async {
    try {
      final pending = await DatabaseService().getPendingSales();
      if (pending.isEmpty) return;

      debugPrint('🔄 ${pending.length} vente(s) en attente...');
      final dio = await ApiConfig.getDio();

      for (var sale in pending) {
        try {
          final items = json.decode(sale['items']);
          await dio.post('/sales', data: {
            'user_id': sale['user_id'],
            'total_ttc': sale['total_ttc'],
            'mode_paiement': sale['mode_paiement'],
            'amount_received': sale['amount_received'],
            'change_amount': sale['change_amount'],
            'items': items,
          });
          await DatabaseService().markSaleSynced(sale['id']);
          debugPrint('✅ Vente #${sale['id']} synchronisée');
        } catch (e) {
          debugPrint('❌ Vente #${sale['id']} échouée: $e');
        }
      }
    } catch (e) {
      debugPrint('❌ Sync ventes échoué: $e');
    }
  }
}