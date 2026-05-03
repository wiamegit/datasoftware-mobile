import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FournisseursScreen extends StatefulWidget {
  const FournisseursScreen({super.key});

  @override
  State<FournisseursScreen> createState() => _FournisseursScreenState();
}

class _FournisseursScreenState extends State<FournisseursScreen> {
  List<dynamic> fournisseurs = [];
  List<dynamic> filteredFournisseurs = [];
  bool isLoading = true;
  final searchController = TextEditingController();

  final _formKey = GlobalKey<FormState>();
  final nomController = TextEditingController();
  final telephoneController = TextEditingController();
  final emailController = TextEditingController();
  final adresseController = TextEditingController();
  final iceController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadFournisseurs();
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  Future<void> loadFournisseurs() async {
    try {
      final token = await getToken();
      final dio = Dio();
      final response = await dio.get(
        'http://192.168.1.33:3000/api/fournisseurs',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      setState(() {
        fournisseurs = response.data;
        filteredFournisseurs = response.data;
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  void filterFournisseurs(String query) {
    setState(() {
      filteredFournisseurs = fournisseurs.where((f) =>
        f['nom'].toString().toLowerCase().contains(query.toLowerCase()) ||
        (f['telephone'] ?? '').toString().contains(query)
      ).toList();
    });
  }

  Future<void> saveFournisseur({int? id}) async {
    if (!_formKey.currentState!.validate()) return;
    try {
      final token = await getToken();
      final dio = Dio();
      final data = {
        'nom': nomController.text,
        'telephone': telephoneController.text,
        'email': emailController.text,
        'adresse': adresseController.text,
        'ice': iceController.text,
      };
      if (id != null) {
        await dio.put(
          'http://192.168.1.33:3000/api/fournisseurs/$id',
          data: data,
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        );
      } else {
        await dio.post(
          'http://192.168.1.33:3000/api/fournisseurs',
          data: data,
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        );
      }
      Navigator.pop(context);
      loadFournisseurs();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(id != null ? 'Fournisseur modifié !' : 'Fournisseur ajouté !'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erreur'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> deleteFournisseur(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmer'),
        content: const Text('Supprimer ce fournisseur ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      final token = await getToken();
      final dio = Dio();
      await dio.delete(
        'http://192.168.1.33:3000/api/fournisseurs/$id',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      loadFournisseurs();
    }
  }

  void openModal({Map<String, dynamic>? fournisseur}) {
    if (fournisseur != null) {
      nomController.text = fournisseur['nom'] ?? '';
      telephoneController.text = fournisseur['telephone'] ?? '';
      emailController.text = fournisseur['email'] ?? '';
      adresseController.text = fournisseur['adresse'] ?? '';
      iceController.text = fournisseur['ice'] ?? '';
    } else {
      nomController.clear();
      telephoneController.clear();
      emailController.clear();
      adresseController.clear();
      iceController.clear();
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
          left: 20, right: 20, top: 20,
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fournisseur != null ? 'Modifier le fournisseur' : 'Nouveau fournisseur',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0f766e),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: nomController,
                  decoration: _inputDecoration('Nom *', Icons.business),
                  validator: (v) => v!.isEmpty ? 'Obligatoire' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: telephoneController,
                  decoration: _inputDecoration('Téléphone', Icons.phone),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: emailController,
                  decoration: _inputDecoration('Email', Icons.email),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: adresseController,
                  decoration: _inputDecoration('Adresse', Icons.location_on),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: iceController,
                  decoration: _inputDecoration('ICE', Icons.numbers),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => saveFournisseur(id: fournisseur?['id']),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0f766e),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      fournisseur != null ? 'Modifier' : 'Enregistrer',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: const Color(0xFF0f766e)),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF0f766e), width: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Gestion des Fournisseurs',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0f766e),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton.icon(
              onPressed: () => openModal(),
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('Nouveau', style: TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Barre de recherche
          Container(
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
              ],
            ),
            child: TextField(
              controller: searchController,
              onChanged: filterFournisseurs,
              decoration: const InputDecoration(
                hintText: 'Rechercher un fournisseur...',
                prefixIcon: Icon(Icons.search, color: Color(0xFF0f766e)),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),
          ),

          // Compteur
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0f766e),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${filteredFournisseurs.length} fournisseur(s)',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Liste
          Expanded(
            child: isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFF0f766e)),
                )
              : filteredFournisseurs.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.local_shipping_outlined, size: 80, color: Colors.grey[300]),
                        const SizedBox(height: 16),
                        Text(
                          'Aucun fournisseur trouvé',
                          style: TextStyle(color: Colors.grey[500], fontSize: 18),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () => openModal(),
                          icon: const Icon(Icons.add),
                          label: const Text('Ajouter un fournisseur'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0f766e),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: filteredFournisseurs.length,
                    itemBuilder: (context, index) {
                      final f = filteredFournisseurs[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(16),
                          leading: CircleAvatar(
                            backgroundColor: const Color(0xFF0f766e),
                            radius: 25,
                            child: Text(
                              f['nom'][0].toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Text(
                            f['nom'],
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (f['telephone'] != null)
                                Row(children: [
                                  const Icon(Icons.phone, size: 14, color: Colors.grey),
                                  const SizedBox(width: 4),
                                  Text(f['telephone'],
                                    style: const TextStyle(color: Colors.grey)),
                                ]),
                              if (f['email'] != null)
                                Row(children: [
                                  const Icon(Icons.email, size: 14, color: Colors.grey),
                                  const SizedBox(width: 4),
                                  Text(f['email'],
                                    style: const TextStyle(color: Colors.grey)),
                                ]),
                              if (f['adresse'] != null)
                                Row(children: [
                                  const Icon(Icons.location_on, size: 14, color: Colors.grey),
                                  const SizedBox(width: 4),
                                  Text(f['adresse'],
                                    style: const TextStyle(color: Colors.grey)),
                                ]),
                              if (f['ice'] != null)
                                Row(children: [
                                  const Icon(Icons.numbers, size: 14, color: Colors.grey),
                                  const SizedBox(width: 4),
                                  Text('ICE: ${f['ice']}',
                                    style: const TextStyle(color: Colors.grey)),
                                ]),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit, color: Color(0xFF0f766e)),
                                onPressed: () => openModal(
                                  fournisseur: Map<String, dynamic>.from(f),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () => deleteFournisseur(f['id']),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}