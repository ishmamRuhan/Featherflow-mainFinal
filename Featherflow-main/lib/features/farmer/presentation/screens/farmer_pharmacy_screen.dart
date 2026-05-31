import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:featherflow/core/services/api_service.dart';
import 'package:featherflow/core/theme/theme.dart';

class FarmerPharmacyScreen extends StatefulWidget {
  const FarmerPharmacyScreen({super.key});

  @override
  State<FarmerPharmacyScreen> createState() => _FarmerPharmacyScreenState();
}

class _FarmerPharmacyScreenState extends State<FarmerPharmacyScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _medicines = [];
  String _search = '';
  final Map<int, int> _cart = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  List<dynamic> _extractList(dynamic data) {
    if (data is Map && data['results'] != null) return data['results'] as List;
    if (data is List) return data;
    return [];
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.get('/pharmacy/medicines/');
      final raw = (res.data as Map?)?['data'] ?? res.data;
      setState(() {
        _medicines = _extractList(raw).cast<Map<String, dynamic>>();
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> get _filtered {
    if (_search.trim().isEmpty) return _medicines;
    final q = _search.toLowerCase();
    return _medicines.where((m) =>
      m['name']?.toString().toLowerCase().contains(q) == true ||
      m['description']?.toString().toLowerCase().contains(q) == true,
    ).toList();
  }

  int get _cartTotal => _cart.values.fold(0, (a, b) => a + b);

  String _fmtPrice(dynamic v) {
    final d = double.tryParse(v?.toString() ?? '0') ?? 0;
    return '৳${d.toStringAsFixed(0)}';
  }

  void _addToCart(int id) => setState(() => _cart[id] = (_cart[id] ?? 0) + 1);
  void _removeFromCart(int id) {
    setState(() {
      if ((_cart[id] ?? 0) > 1) {
        _cart[id] = _cart[id]! - 1;
      } else {
        _cart.remove(id);
      }
    });
  }

  void _showCart() {
    final items = _cart.entries.map((e) {
      final med = _medicines.firstWhere((m) => m['id'] == e.key, orElse: () => {});
      return {'medicine': med, 'qty': e.value};
    }).where((e) => (e['medicine'] as Map).isNotEmpty).toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _CartSheet(
        items: items,
        onOrder: _placeOrder,
      ),
    );
  }

  Future<void> _placeOrder(String address) async {
    if (_cart.isEmpty) return;
    final orderItems = _cart.entries.map((e) => {
      'medicine': e.key,
      'quantity': e.value,
    }).toList();

    try {
      await ApiService.post('/pharmacy/orders/', data: {
        'items': orderItems,
        'delivery_address': address,
      });
      if (mounted) {
        setState(() => _cart.clear());
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Order placed successfully!'),
          backgroundColor: AppColors.primary,
        ));
      }
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.response?.data?['message']?.toString() ?? 'Failed to place order'),
          backgroundColor: Colors.red,
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Pharmacy',
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w700, fontSize: 18)),
        iconTheme: const IconThemeData(color: Colors.black87),
        actions: [
          if (_cartTotal > 0)
            Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.shopping_cart_outlined, color: Colors.black87),
                  onPressed: _showCart,
                ),
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                    child: Text('$_cartTotal',
                        style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          IconButton(icon: const Icon(Icons.refresh_outlined), onPressed: _load),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    style: const TextStyle(color: Colors.black87, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Search medicines...',
                      hintStyle: const TextStyle(color: Colors.black38, fontSize: 13),
                      prefixIcon: const Icon(Icons.search, size: 20, color: Colors.black38),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: Colors.grey.shade200)),
                      enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: Colors.grey.shade200)),
                      focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppColors.primary)),
                    ),
                    onChanged: (v) => setState(() => _search = v),
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _load,
                    child: _filtered.isEmpty
                        ? const Center(
                            child: Text('No medicines found',
                                style: TextStyle(color: Colors.black38, fontSize: 15)))
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                            itemCount: _filtered.length,
                            itemBuilder: (_, i) {
                              final med = _filtered[i];
                              final id = med['id'] as int? ?? 0;
                              final qty = _cart[id] ?? 0;
                              return Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)
                                  ],
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 48,
                                        height: 48,
                                        decoration: BoxDecoration(
                                          color: AppColors.primary.withOpacity(0.08),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: const Icon(Icons.medication_outlined,
                                            color: AppColors.primary, size: 24),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(med['name']?.toString() ?? '',
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 14,
                                                    color: Colors.black87)),
                                            if (med['description'] != null &&
                                                med['description'].toString().isNotEmpty)
                                              Text(med['description'].toString(),
                                                  style: const TextStyle(
                                                      fontSize: 12, color: Colors.black45),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                if (med['price'] != null)
                                                  Text(_fmtPrice(med['price']),
                                                      style: const TextStyle(
                                                          fontSize: 13,
                                                          fontWeight: FontWeight.w700,
                                                          color: AppColors.primary)),
                                                if (med['unit'] != null) ...[
                                                  const SizedBox(width: 6),
                                                  Text('/ ${med['unit']}',
                                                      style: const TextStyle(
                                                          fontSize: 11, color: Colors.black38)),
                                                ],
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      qty == 0
                                          ? TextButton(
                                              onPressed: () => _addToCart(id),
                                              style: TextButton.styleFrom(
                                                backgroundColor: AppColors.primary,
                                                foregroundColor: Colors.white,
                                                padding: const EdgeInsets.symmetric(
                                                    horizontal: 12, vertical: 6),
                                                shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(8)),
                                              ),
                                              child: const Text('Add',
                                                  style: TextStyle(
                                                      fontSize: 13, fontWeight: FontWeight.w600)),
                                            )
                                          : Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                _QtyButton(
                                                    icon: Icons.remove,
                                                    onTap: () => _removeFromCart(id)),
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.symmetric(horizontal: 8),
                                                  child: Text('$qty',
                                                      style: const TextStyle(
                                                          fontWeight: FontWeight.w700,
                                                          fontSize: 15)),
                                                ),
                                                _QtyButton(
                                                    icon: Icons.add,
                                                    onTap: () => _addToCart(id)),
                                              ],
                                            ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ),
              ],
            ),
      bottomNavigationBar: _cartTotal > 0
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ElevatedButton.icon(
                  onPressed: _showCart,
                  icon: const Icon(Icons.shopping_cart_outlined),
                  label: Text('View Cart ($_cartTotal items)'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    textStyle:
                        const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}

class _QtyButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _QtyButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.1),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon, size: 16, color: AppColors.primary),
      ),
    );
  }
}

class _CartSheet extends StatefulWidget {
  final List<Map<String, dynamic>> items;
  final Future<void> Function(String address) onOrder;
  const _CartSheet({required this.items, required this.onOrder});

  @override
  State<_CartSheet> createState() => _CartSheetState();
}

class _CartSheetState extends State<_CartSheet> {
  final _addressCtrl = TextEditingController();
  bool _placing = false;

  double get _total => widget.items.fold(0.0, (sum, item) {
    final med = item['medicine'] as Map;
    final price = double.tryParse(med['price']?.toString() ?? '0') ?? 0;
    final qty = item['qty'] as int;
    return sum + (price * qty);
  });

  @override
  void dispose() {
    _addressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                    child: Text('Your Cart',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
                IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                    padding: EdgeInsets.zero),
              ],
            ),
            const SizedBox(height: 12),
            ...widget.items.map((item) {
              final med = item['medicine'] as Map;
              final qty = item['qty'] as int;
              final price = double.tryParse(med['price']?.toString() ?? '0') ?? 0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                        child: Text(med['name']?.toString() ?? '',
                            style: const TextStyle(fontSize: 13, color: Colors.black87))),
                    Text('×$qty',
                        style: const TextStyle(fontSize: 13, color: Colors.black54)),
                    const SizedBox(width: 8),
                    Text('৳${(price * qty).toStringAsFixed(0)}',
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700, color: Colors.black87)),
                  ],
                ),
              );
            }),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                Text('৳${_total.toStringAsFixed(0)}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.primary)),
              ],
            ),
            const SizedBox(height: 14),
            const Text('Delivery Address *',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
            const SizedBox(height: 6),
            TextField(
              controller: _addressCtrl,
              style: const TextStyle(color: Colors.black87, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Enter delivery address',
                hintStyle: const TextStyle(color: Colors.black38, fontSize: 13),
                filled: true,
                fillColor: const Color(0xFFF7FAF8),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFDEEAE5))),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFDEEAE5))),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _placing
                    ? null
                    : () async {
                        if (_addressCtrl.text.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                              content: Text('Please enter delivery address')));
                          return;
                        }
                        setState(() => _placing = true);
                        await widget.onOrder(_addressCtrl.text.trim());
                        if (mounted) setState(() => _placing = false);
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: _placing
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Place Order',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
