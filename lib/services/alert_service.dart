import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../config/api.dart';

class AlertService {
  static final AlertService _instance = AlertService._internal();
  factory AlertService() => _instance;
  AlertService._internal();

  final FlutterLocalNotificationsPlugin _notifPlugin =
      FlutterLocalNotificationsPlugin();

  int _alertCount = 0;
  List<Map<String, dynamic>> _produitsEnAlerte = [];

  int get alertCount => _alertCount;
  List<Map<String, dynamic>> get produitsEnAlerte => _produitsEnAlerte;

  Future<void> init() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings settings =
        InitializationSettings(android: androidSettings);
    await _notifPlugin.initialize(settings);
  }

  Future<void> verifierAlertes(BuildContext context,
      {bool showSnackbar = false}) async {
    try {
      final token = await _getToken();
      if (token.isEmpty) return;

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/products'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> produits = json.decode(response.body);
        _produitsEnAlerte = [];

        for (var p in produits) {
          final int quantite = (p['stock_quantite'] ?? 0) as int;
          final int seuilMin = (p['seuil_min'] ?? 5) as int;

          if (quantite == 0) {
            _produitsEnAlerte.add({
              'nom': p['nom'],
              'stock_quantite': quantite,
              'seuil_min': seuilMin,
              'type_alerte': 'rupture',
            });
          } else if (quantite < seuilMin) {
            _produitsEnAlerte.add({
              'nom': p['nom'],
              'stock_quantite': quantite,
              'seuil_min': seuilMin,
              'type_alerte': 'faible',
            });
          }
        }

        _alertCount = _produitsEnAlerte.length;

        if (_alertCount > 0) {
          await _envoyerNotificationPush();
          if (showSnackbar && context.mounted) {
            _afficherSnackbar(context);
          }
        }
      }
    } catch (e) {
      debugPrint('Erreur AlertService: $e');
    }
  }

  Future<void> _envoyerNotificationPush() async {
    int ruptures = _produitsEnAlerte
        .where((p) => p['type_alerte'] == 'rupture')
        .length;
    int faibles = _produitsEnAlerte
        .where((p) => p['type_alerte'] == 'faible')
        .length;

    String body = '';
    if (ruptures > 0) body += '$ruptures produit(s) en rupture. ';
    if (faibles > 0) body += '$faibles produit(s) à stock faible.';

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'stock_alerts',
      'Alertes Stock',
      channelDescription: 'Notifications de stock faible ou rupture',
      importance: Importance.high,
      priority: Priority.high,
      color: Color(0xFF1E3A8A),
    );

    await _notifPlugin.show(
      0,
      '⚠️ Alerte Stock — $_alertCount produit(s)',
      body.trim(),
      const NotificationDetails(android: androidDetails),
    );
  }

  void _afficherSnackbar(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '$_alertCount produit(s) nécessitent votre attention',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF1E3A8A),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'Voir',
          textColor: Colors.amber,
          onPressed: () {},
        ),
      ),
    );
  }

  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token') ?? '';
  }
}