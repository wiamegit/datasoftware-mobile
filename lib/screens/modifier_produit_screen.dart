import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:flutter/services.dart';
import '../config/api.dart';

class ModifierProduitScreen extends StatefulWidget {
  final Map<String, dynamic> product;
  const ModifierProduitScreen({super.key, required this.product});

  @override
  State<ModifierProduitScreen> createState() => _ModifierProduitScreenState();
}

class _ModifierProduitScreenState extends State<ModifierProduitScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nomController;
  late final TextEditingController _codeBarreController;
  late final TextEditingController _prixAchatController;
  late final TextEditingController _prixVenteController;
  late final TextEditingController _stockController;
  late final TextEditingController _seuilAlerteController;
  late final TextEditingController _descriptionController;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _nomController = TextEditingController(
      text: widget.product['nom']?.toString() ?? '');
    _codeBarreController = TextEditingController(
      text: widget.product['code_barre']?.toString() ?? '');
    _prixAchatController = TextEditingController(
      text: widget.product['prix_achat']?.toString() ?? '0');
    _prixVenteController = TextEditingController(
      text: widget.product['prix_vente']?.toString() ?? '0');
    _stockController = TextEditingController(
      text: widget.product['stock_quantite']?.toString() ?? '0');
    _seuilAlerteController = TextEditingController(
      text: widget.product['stock_alerte']?.toString() ?? '5');
    _descriptionController = TextEditingController(
      text: widget.product['description']?.toString() ?? '');
  }

  @override
  void dispose() {
    _nomController.dispose();
    _codeBarreController.dispose();
    _prixAchatController.dispose();
    _prixVenteController.dispose();
    _stockController.dispose();
    _seuilAlerteController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _updateProduit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final dio = await ApiConfig.getDio();
      await dio.put('/products/${widget.product['id']}', data: {
        'nom': _nomController.text.trim(),
        'code_barre': _codeBarreController.text.trim(),
        'prix_achat': double.tryParse(_prixAchatController.text) ?? 0,
        'prix_vente': double.tryParse(_prixVenteController.text) ?? 0,
        'stock_quantite': int.tryParse(_stockController.text) ?? 0,
        'stock_alerte': int.tryParse(_seuilAlerteController.text) ?? 5,
        'description': _descriptionController.text.trim(),
        'category_id': widget.product['category_id'] ?? 1,
      });
      setState(() => _loading = false);
      _showSuccess();
    } catch (e) {
      setState(() => _loading = false);
      _showError('Erreur lors de la modification');
    }
  }

  void _showSuccess() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64, height: 64,
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(32),
              ),
              child: const Icon(Icons.check_circle_rounded,
                color: Color(0xFF059669), size: 36),
            ),
            const SizedBox(height: 16),
            const Text('Produit modifié !',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              )),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context, true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E3A8A),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('OK', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: const Color(0xFFEF4444),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  void _openScanner() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.black,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.6,
        child: Stack(
          children: [
            MobileScanner(
              onDetect: (capture) {
                final barcode = capture.barcodes.first;
                if (barcode.rawValue != null) {
                  setState(() {
                    _codeBarreController.text = barcode.rawValue!;
                  });
                  Navigator.pop(context);
                  HapticFeedback.mediumImpact();
                }
              },
            ),
            Container(color: Colors.black.withOpacity(0.3)),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Pointez vers un code-barres',
                    style: TextStyle(color: Colors.white, fontSize: 16)),
                  const SizedBox(height: 24),
                  Container(
                    width: 260, height: 140,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: const Color(0xFF3B82F6), width: 3),
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 16, right: 16,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 28),
                onPressed: () => Navigator.pop(context),
              ),
            ),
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
        title: const Text('Modifier le produit',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        elevation: 0,
        centerTitle: true,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionHeader(title: 'Code-barres', icon: Icons.qr_code),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      controller: _codeBarreController,
                      label: 'Code-barres',
                      hint: 'Ex: 6191234567890',
                      icon: Icons.numbers,
                      keyboardType: TextInputType.number,
                      required: false,
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: _openScanner,
                    child: Container(
                      height: 56, width: 56,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E3A8A),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.qr_code_scanner,
                        color: Colors.white, size: 26),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              _SectionHeader(title: 'Informations', icon: Icons.info_outline),
              const SizedBox(height: 12),
              _buildTextField(
                controller: _nomController,
                label: 'Nom du produit',
                hint: 'Ex: Clavier Gaming RGB',
                icon: Icons.inventory_2_outlined,
                required: true,
              ),
              const SizedBox(height: 14),
              _buildTextField(
                controller: _descriptionController,
                label: 'Description',
                hint: 'Description du produit...',
                icon: Icons.description_outlined,
                maxLines: 3,
                required: false,
              ),
              const SizedBox(height: 24),

              _SectionHeader(title: 'Prix', icon: Icons.attach_money),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      controller: _prixAchatController,
                      label: 'Prix d\'achat (MAD)',
                      hint: '0.00',
                      icon: Icons.arrow_downward,
                      keyboardType: TextInputType.number,
                      required: true,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildTextField(
                      controller: _prixVenteController,
                      label: 'Prix de vente (MAD)',
                      hint: '0.00',
                      icon: Icons.arrow_upward,
                      keyboardType: TextInputType.number,
                      required: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              _SectionHeader(title: 'Stock', icon: Icons.warehouse_outlined),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      controller: _stockController,
                      label: 'Stock actuel',
                      hint: '0',
                      icon: Icons.add_box_outlined,
                      keyboardType: TextInputType.number,
                      required: true,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildTextField(
                      controller: _seuilAlerteController,
                      label: 'Seuil d\'alerte',
                      hint: '5',
                      icon: Icons.warning_amber_outlined,
                      keyboardType: TextInputType.number,
                      required: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _loading ? null : _updateProduit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E3A8A),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 24, height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2.5))
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.save_rounded, size: 20),
                            SizedBox(width: 8),
                            Text('Enregistrer les modifications',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              )),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    required bool required,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Color(0xFF374151),
          )),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          style: const TextStyle(color: Color(0xFF1E293B), fontSize: 15),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFFCBD5E1)),
            prefixIcon: Icon(icon, color: const Color(0xFF94A3B8), size: 20),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFF1E3A8A), width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFEF4444)),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16, vertical: 14),
          ),
          validator: required
              ? (val) => val == null || val.isEmpty ? 'Champ requis' : null
              : null,
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  const _SectionHeader({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: const Color(0xFF1E3A8A).withOpacity(0.08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: const Color(0xFF1E3A8A), size: 16),
        ),
        const SizedBox(width: 8),
        Text(title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1E293B),
          )),
        const SizedBox(width: 8),
        Expanded(
          child: Container(height: 1, color: const Color(0xFFE2E8F0)),
        ),
      ],
    );
  }
}