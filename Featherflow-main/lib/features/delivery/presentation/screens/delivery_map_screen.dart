import 'package:flutter/material.dart';
import 'package:featherflow/core/services/api_service.dart';
import 'package:featherflow/core/services/delivery_tracking_service.dart';
import 'package:featherflow/core/theme/theme.dart';

class DeliveryMapScreen extends StatefulWidget {
  const DeliveryMapScreen({super.key});

  @override
  State<DeliveryMapScreen> createState() => _DeliveryMapScreenState();
}

class _DeliveryMapScreenState extends State<DeliveryMapScreen> {
  bool _loading = true;
  Map<String, dynamic>? _activeOrder;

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
      final res = await ApiService.get('/delivery/orders/');
      final raw = (res.data as Map?)?['data'] ?? res.data;
      final list = _extractList(raw).cast<Map<String, dynamic>>();
      // Find first accepted/in-transit order
      final active = list.where((o) {
        final s = (o['status'] ?? '').toString().toLowerCase();
        return s == 'accepted' || s == 'in_transit' || s == 'in transit';
      }).firstOrNull;
      setState(() {
        _activeOrder = active;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Delivery Map',
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w700, fontSize: 18)),
        iconTheme: const IconThemeData(color: Colors.black87),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_outlined), onPressed: _load),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Map placeholder
                Container(
                  height: 280,
                  width: double.infinity,
                  color: const Color(0xFFE8F5E9),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Grid lines for visual map feel
                      CustomPaint(
                        size: const Size(double.infinity, 280),
                        painter: _GridPainter(),
                      ),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.map_outlined, size: 60, color: AppColors.primary.withOpacity(0.4)),
                          const SizedBox(height: 12),
                          Text(
                            _activeOrder != null
                                ? 'Active Delivery Route'
                                : 'No Active Delivery',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary.withOpacity(0.6),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Live maps coming soon',
                            style: TextStyle(fontSize: 12, color: Colors.black.withOpacity(0.35)),
                          ),
                        ],
                      ),
                      if (_activeOrder != null) ...[
                        Positioned(
                          top: 60,
                          left: 80,
                          child: _MapPin(color: Colors.green, label: 'Pickup'),
                        ),
                        Positioned(
                          bottom: 70,
                          right: 70,
                          child: _MapPin(color: Colors.red, label: 'Deliver'),
                        ),
                        Positioned(
                          top: 12,
                          right: 12,
                          child: _LiveLocationBadge(
                            orderId: _activeOrder!['id']?.toString() ?? '',
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                // Active order details
                Expanded(
                  child: _activeOrder == null
                      ? const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.local_shipping_outlined, size: 48, color: Colors.black26),
                              SizedBox(height: 12),
                              Text('No active delivery right now',
                                  style: TextStyle(color: Colors.black38, fontSize: 15)),
                              SizedBox(height: 6),
                              Text('Accept an order to see route details',
                                  style: TextStyle(color: Colors.black26, fontSize: 12)),
                            ],
                          ),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Active Order',
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black87)),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
                                ),
                                child: Column(
                                  children: [
                                    _RouteRow(
                                      icon: Icons.radio_button_on,
                                      iconColor: Colors.green,
                                      label: 'Pickup Location',
                                      address: _activeOrder!['pickup_address']?.toString() ??
                                          _activeOrder!['pickup_location']?.toString() ??
                                          'Address not specified',
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.only(left: 12),
                                      child: Container(height: 24, width: 2, color: Colors.grey.shade300),
                                    ),
                                    _RouteRow(
                                      icon: Icons.location_on,
                                      iconColor: Colors.red,
                                      label: 'Delivery Location',
                                      address: _activeOrder!['delivery_address']?.toString() ??
                                          _activeOrder!['delivery_location']?.toString() ??
                                          'Address not specified',
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
                                ),
                                child: Row(
                                  children: [
                                    _OrderDetail(
                                      label: 'Order ID',
                                      value: '#${_activeOrder!['id']}',
                                    ),
                                    _OrderDetail(
                                      label: 'Fee',
                                      value: '৳${_activeOrder!['delivery_fee'] ?? _activeOrder!['fee'] ?? 0}',
                                    ),
                                    _OrderDetail(
                                      label: 'Status',
                                      value: _activeOrder!['status']?.toString() ?? 'Active',
                                    ),
                                  ],
                                ),
                              ),
                              if (_activeOrder!['customer_name'] != null ||
                                  _activeOrder!['customer_phone'] != null) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
                                  ),
                                  child: Row(
                                    children: [
                                      const CircleAvatar(
                                        radius: 20,
                                        backgroundColor: Color(0xFFE8F5E9),
                                        child: Icon(Icons.person_outline, color: AppColors.primary),
                                      ),
                                      const SizedBox(width: 12),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _activeOrder!['customer_name']?.toString() ?? 'Customer',
                                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                                          ),
                                          if (_activeOrder!['customer_phone'] != null)
                                            Text(
                                              _activeOrder!['customer_phone'].toString(),
                                              style: const TextStyle(fontSize: 13, color: Colors.black45),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                ),
              ],
            ),
    );
  }
}

class _MapPin extends StatelessWidget {
  final Color color;
  final String label;
  const _MapPin({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
          child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
        ),
        Icon(Icons.location_on, color: color, size: 28),
      ],
    );
  }
}

class _RouteRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String address;
  const _RouteRow({required this.icon, required this.iconColor, required this.label, required this.address});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: iconColor, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 11, color: Colors.black45, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(address, style: const TextStyle(fontSize: 14, color: Colors.black87, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ],
    );
  }
}

class _OrderDetail extends StatelessWidget {
  final String label;
  final String value;
  const _OrderDetail({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black87)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.black45)),
        ],
      ),
    );
  }
}

class _LiveLocationBadge extends StatelessWidget {
  final String orderId;
  const _LiveLocationBadge({required this.orderId});

  @override
  Widget build(BuildContext context) {
    if (orderId.isEmpty) return const SizedBox.shrink();
    return StreamBuilder<Map<String, dynamic>?>(
      stream: DeliveryTrackingService.streamOrderLocation(orderId),
      builder: (ctx, snap) {
        final data = snap.data;
        final lat = (data?['lat'] as num?)?.toStringAsFixed(4) ?? '--';
        final lng = (data?['lng'] as num?)?.toStringAsFixed(4) ?? '--';
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.9),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 6),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.my_location, size: 14, color: Colors.green),
              const SizedBox(width: 6),
              Text('$lat, $lng',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
            ],
          ),
        );
      },
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF4CAF50).withOpacity(0.08)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 40) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += 40) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}
