import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;
  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const Map<String, Map<String, String>> _strings = {
    'fr': {
      'appName': 'DataSoftware POS',
      'dashboard': 'Tableau de bord',
      'sales': 'Ventes',
      'products': 'Produits',
      'profile': 'Profil',
      'analytics': 'Analytique',
      'history': 'Historique',
      'alerts': 'Alertes Stock',
      'predictions': 'Prédictions IA',
      'scanner': 'Scanner',
      'databot': 'DataBot',
      'menu': 'Menu',
      'search': 'Rechercher...',
      'logout': 'Déconnexion',
      'darkMode': 'Mode sombre',
      'language': 'Langue',
      'noData': 'Aucune donnée',
      'loading': 'Chargement...',
      'error': 'Erreur de connexion',
      'retry': 'Réessayer',
      'welcome': 'Bienvenue',
      'tools': 'OUTILS',
      'navigation': 'NAVIGATION',
      'account': 'COMPTE',
      'assistant': 'ASSISTANT',
      'advancedAnalytics': 'Analytique avancée',
      'salesHistory': 'Historique des ventes',
      'barcodeScanner': 'Scanner code-barre',
      'aiPredictions': 'Prédictions IA',
      'stockAlerts': 'Alertes Stock',
      'myProfile': 'Mon profil',
      'version': 'DataSoftware POS v1.0',
      'searchHint': 'Rechercher produit, vente...',
      'noResults': 'Aucun résultat pour',
      'typeToSearch': 'Tapez pour rechercher',
      'inStock': 'En stock',
      'outOfStock': 'Rupture',
      'caJour': 'CA du jour',
      'nbVentes': 'Ventes',
      'totalProduits': 'Produits',
      'nbAlertes': 'Alertes',
      'connexion': 'Connexion',
      'email': 'Email',
      'password': 'Mot de passe',
      'login': 'Se connecter',
      'fillFields': 'Remplissez tous les champs',
      'wrongCredentials': 'Email ou mot de passe incorrect',
    },
    'en': {
      'appName': 'DataSoftware POS',
      'dashboard': 'Dashboard',
      'sales': 'Sales',
      'products': 'Products',
      'profile': 'Profile',
      'analytics': 'Analytics',
      'history': 'History',
      'alerts': 'Stock Alerts',
      'predictions': 'AI Predictions',
      'scanner': 'Scanner',
      'databot': 'DataBot',
      'menu': 'Menu',
      'search': 'Search...',
      'logout': 'Logout',
      'darkMode': 'Dark Mode',
      'language': 'Language',
      'noData': 'No data available',
      'loading': 'Loading...',
      'error': 'Connection error',
      'retry': 'Retry',
      'welcome': 'Welcome',
      'tools': 'TOOLS',
      'navigation': 'NAVIGATION',
      'account': 'ACCOUNT',
      'assistant': 'ASSISTANT',
      'advancedAnalytics': 'Advanced Analytics',
      'salesHistory': 'Sales History',
      'barcodeScanner': 'Barcode Scanner',
      'aiPredictions': 'AI Predictions',
      'stockAlerts': 'Stock Alerts',
      'myProfile': 'My Profile',
      'version': 'DataSoftware POS v1.0',
      'searchHint': 'Search product, sale...',
      'noResults': 'No results for',
      'typeToSearch': 'Type to search',
      'inStock': 'In stock',
      'outOfStock': 'Out of stock',
      'caJour': 'Today\'s Revenue',
      'nbVentes': 'Sales',
      'totalProduits': 'Products',
      'nbAlertes': 'Alerts',
      'connexion': 'Login',
      'email': 'Email',
      'password': 'Password',
      'login': 'Sign in',
      'fillFields': 'Please fill all fields',
      'wrongCredentials': 'Wrong email or password',
    },
  };

  String t(String key) {
    return _strings[locale.languageCode]?[key]
        ?? _strings['fr']?[key]
        ?? key;
  }
}

class AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {

  // ← supprime const ici
  AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      ['fr', 'en'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(AppLocalizationsDelegate old) => false;
}