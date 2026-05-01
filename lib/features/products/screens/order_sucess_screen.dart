import 'package:ecom_/features/orders/model/oder_items.dart';
import 'package:flutter/material.dart';
import 'dart:math' as math;

class OrderSuccessScreen extends StatefulWidget {
  // ✅ ONE param only — no more orderData/order confusion
  final OrderData order;

  const OrderSuccessScreen({super.key, required this.order});

  @override
  State<OrderSuccessScreen> createState() => _OrderSuccessScreenState();
}

class _OrderSuccessScreenState extends State<OrderSuccessScreen>
    with TickerProviderStateMixin {
  late AnimationController _checkController;
  late AnimationController _confettiController;
  late AnimationController _cardController;
  late AnimationController _pulseController;

  late Animation<double> _checkScale;
  late Animation<double> _checkOpacity;
  late Animation<double> _cardSlide;
  late Animation<double> _cardOpacity;
  late Animation<double> _pulseAnim;

  final List<_ConfettiParticle> _particles = [];

  static const _confettiColors = [
    Color(0xFF4CAF50),
    Color(0xFF2196F3),
    Color(0xFFFF9800),
    Color(0xFFE91E63),
    Color(0xFF9C27B0),
    Color(0xFF00BCD4),
    Color(0xFFFFEB3B),
  ];

  @override
  void initState() {
    super.initState();

    final random = math.Random();
    for (int i = 0; i < 40; i++) {
      _particles.add(
        _ConfettiParticle(
          x: random.nextDouble(),
          y: random.nextDouble() * -0.2,
          color: _confettiColors[random.nextInt(_confettiColors.length)],
          size: 6 + random.nextDouble() * 8,
          speed: 0.3 + random.nextDouble() * 0.7,
          angle: random.nextDouble() * math.pi * 2,
          rotSpeed: random.nextDouble() * 0.1 - 0.05,
        ),
      );
    }

    _checkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );
    _cardController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _checkScale = CurvedAnimation(
      parent: _checkController,
      curve: Curves.elasticOut,
    );
    _checkOpacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _checkController, curve: const Interval(0, 0.3)),
    );
    _cardSlide = Tween<double>(begin: 60, end: 0).animate(
      CurvedAnimation(parent: _cardController, curve: Curves.easeOutCubic),
    );
    _cardOpacity = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _cardController, curve: Curves.easeIn));
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    Future.delayed(
      const Duration(milliseconds: 100),
      () => mounted ? _checkController.forward() : null,
    );
    Future.delayed(
      const Duration(milliseconds: 300),
      () => mounted ? _confettiController.forward() : null,
    );
    Future.delayed(
      const Duration(milliseconds: 500),
      () => mounted ? _cardController.forward() : null,
    );
  }

  @override
  void dispose() {
    _checkController.dispose();
    _confettiController.dispose();
    _cardController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  // ── Getters — all read from widget.order ─────────────────────────────────

  String get _displayOrderId {
    final id = widget.order.id.trim();
    if (id.isEmpty) return "N/A";
    return "#${id.length >= 8 ? id.substring(0, 8).toUpperCase() : id.toUpperCase()}";
  }

  String get _paymentLabel =>
      widget.order.isPaid ? "eSewa ✓" : "Cash on Delivery";

  String get _statusLabel {
    final s = widget.order.status;
    if (s.isEmpty) return "Confirmed";
    return s[0].toUpperCase() + s.substring(1);
  }

  // ✅ Maps status string → which delivery steps are highlighted
  bool _isStepDone(int index) {
    switch (widget.order.status) {
      case 'pending':
        return index <= 1;
      case 'paid':
        return index <= 2;
      case 'delivered':
        return true;
      default:
        return index <= 1;
    }
  }

  String get _formattedDate {
    final d = widget.order.createdAt;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final hour = d.hour > 12
        ? d.hour - 12
        : d.hour == 0
        ? 12
        : d.hour;
    final minute = d.minute.toString().padLeft(2, '0');
    final ampm = d.hour >= 12 ? 'PM' : 'AM';
    return "${d.day} ${months[d.month - 1]} ${d.year}, $hour:$minute $ampm";
  }

  int get _totalItemCount => widget.order.items.fold<int>(
    0,
    (sum, item) => sum + ((item['quantity'] as int?) ?? 1),
  );

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      canPop: false, // ✅ no back navigation from success
      child: Scaffold(
        backgroundColor: isDark
            ? const Color(0xFF0F1117)
            : const Color(0xFFF6F8FF),
        body: Stack(
          children: [
            // 🎊 Confetti
            AnimatedBuilder(
              animation: _confettiController,
              builder: (_, __) => CustomPaint(
                painter: _ConfettiPainter(
                  particles: _particles,
                  progress: _confettiController.value,
                ),
                size: Size.infinite,
              ),
            ),

            // 📄 Main scroll content
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 32, 20, 40),
                child: Column(
                  children: [
                    // ✅ Check icon with elastic + pulse animation
                    AnimatedBuilder(
                      animation: _checkController,
                      builder: (_, __) => Opacity(
                        opacity: _checkOpacity.value,
                        child: Transform.scale(
                          scale: _checkScale.value,
                          child: AnimatedBuilder(
                            animation: _pulseController,
                            builder: (_, __) => Transform.scale(
                              scale: _pulseAnim.value,
                              child: _buildCheckCircle(),
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // 🎉 Title + date
                    FadeTransition(
                      opacity: _cardOpacity,
                      child: Column(
                        children: [
                          Text(
                            "Order Placed! 🎉",
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: cs.onSurface,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "Your order is confirmed and\nbeing prepared for delivery.",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              color: cs.onSurface.withOpacity(0.5),
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _formattedDate,
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurface.withOpacity(0.35),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),

                    _animated(offset: 1.0, child: _buildOrderCard(cs, isDark)),
                    const SizedBox(height: 16),
                    _animated(
                      offset: 1.2,
                      child: _buildItemsSummaryCard(cs, isDark),
                    ),
                    const SizedBox(height: 16),
                    _animated(
                      offset: 1.3,
                      child: _buildAddressCard(cs, isDark),
                    ),
                    const SizedBox(height: 16),
                    _animated(
                      offset: 1.5,
                      child: _buildDeliverySteps(cs, isDark),
                    ),

                    const SizedBox(height: 32),

                    // 🏠 Back to home
                    _animated(
                      offset: 1.0,
                      child: SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: () =>
                              Navigator.of(context).popUntil((r) => r.isFirst),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF4CAF50),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.home_rounded, size: 20),
                              SizedBox(width: 8),
                              Text(
                                "Back to Home",
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // 📦 View orders
                    _animated(
                      offset: 1.0,
                      child: SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: OutlinedButton(
                          onPressed: () =>
                              Navigator.of(context).popUntil((r) => r.isFirst),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: cs.onSurface,
                            side: BorderSide(
                              color: cs.outline.withOpacity(0.3),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.receipt_long_rounded, size: 20),
                              SizedBox(width: 8),
                              Text(
                                "View My Orders",
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Slide+fade animation wrapper ──────────────────────────────────────────

  Widget _animated({required double offset, required Widget child}) {
    return AnimatedBuilder(
      animation: _cardController,
      builder: (_, c) => Opacity(
        opacity: _cardOpacity.value,
        child: Transform.translate(
          offset: Offset(0, _cardSlide.value * offset),
          child: c,
        ),
      ),
      child: child,
    );
  }

  // ── Check circle ──────────────────────────────────────────────────────────

  Widget _buildCheckCircle() {
    return Container(
      width: 110,
      height: 110,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF56CF6F), Color(0xFF30A84B)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4CAF50).withOpacity(0.4),
            blurRadius: 30,
            spreadRadius: 4,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: const Icon(Icons.check_rounded, color: Colors.white, size: 56),
    );
  }

  // ── Order details card ────────────────────────────────────────────────────

  Widget _buildOrderCard(ColorScheme cs, bool isDark) {
    return _card(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardHeader(
            icon: Icons.receipt_rounded,
            iconColor: const Color(0xFF4CAF50),
            label: "Order Details",
            cs: cs,
          ),
          const SizedBox(height: 16),
          _detailRow("Order ID", _displayOrderId, cs),
          const SizedBox(height: 10),
          _detailRow(
            "Amount Paid",
            "NPR ${widget.order.total.toStringAsFixed(0)}",
            cs,
            valueColor: const Color(0xFF4CAF50),
            valueBold: true,
          ),
          const SizedBox(height: 10),
          _detailRow(
            "Items",
            "$_totalItemCount item${_totalItemCount == 1 ? '' : 's'}",
            cs,
          ),
          const SizedBox(height: 10),
          _detailRow("Payment", _paymentLabel, cs),
          const SizedBox(height: 10),
          _detailRow(
            "Status",
            _statusLabel,
            cs,
            valueColor: widget.order.isDelivered
                ? const Color(0xFF4CAF50)
                : widget.order.isPaid
                ? const Color(0xFF2196F3)
                : const Color(0xFFFF9800),
          ),
        ],
      ),
    );
  }

  // ── Items summary card ────────────────────────────────────────────────────

  Widget _buildItemsSummaryCard(ColorScheme cs, bool isDark) {
    final items = widget.order.items;
    if (items.isEmpty) return const SizedBox.shrink();

    return _card(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardHeader(
            icon: Icons.shopping_bag_rounded,
            iconColor: const Color(0xFF9C27B0),
            label: "Items Ordered",
            cs: cs,
          ),
          const SizedBox(height: 14),
          ...items.map((item) {
            final name = (item['name'] ?? 'Item').toString();
            final qty = (item['quantity'] as int?) ?? 1;
            final price = (item['price'] ?? 0).toDouble();
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: const Color(0xFF9C27B0).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      "×$qty",
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF9C27B0),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      name,
                      style: TextStyle(
                        fontSize: 13,
                        color: cs.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Text(
                    "NPR ${(price * qty).toStringAsFixed(0)}",
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface,
                    ),
                  ),
                ],
              ),
            );
          }),
          Divider(color: cs.onSurface.withOpacity(0.08), height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Total",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
              ),
              Text(
                "NPR ${widget.order.total.toStringAsFixed(0)}",
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF4CAF50),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Address card ──────────────────────────────────────────────────────────

  Widget _buildAddressCard(ColorScheme cs, bool isDark) {
    final addr = widget.order.address;
    final name = (addr['name'] ?? '').toString();
    final phone = (addr['phone'] ?? '').toString();
    final address = (addr['address'] ?? '').toString();
    final city = (addr['city'] ?? '').toString();

    if (name.isEmpty && address.isEmpty) return const SizedBox.shrink();

    return _card(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardHeader(
            icon: Icons.location_on_rounded,
            iconColor: const Color(0xFFE91E63),
            label: "Delivery Address",
            cs: cs,
          ),
          const SizedBox(height: 14),
          if (name.isNotEmpty)
            Text(
              name,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: cs.onSurface,
              ),
            ),
          if (phone.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              phone,
              style: TextStyle(
                fontSize: 13,
                color: cs.onSurface.withOpacity(0.55),
              ),
            ),
          ],
          if (address.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              city.isNotEmpty ? "$address, $city" : address,
              style: TextStyle(
                fontSize: 13,
                color: cs.onSurface.withOpacity(0.55),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Delivery steps ────────────────────────────────────────────────────────

  Widget _buildDeliverySteps(ColorScheme cs, bool isDark) {
    final steps = [
      ("Order Confirmed", Icons.check_circle_rounded),
      ("Being Prepared", Icons.inventory_2_rounded),
      ("Out for Delivery", Icons.local_shipping_rounded),
      ("Delivered", Icons.home_rounded),
    ];

    return _card(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardHeader(
            icon: Icons.local_shipping_rounded,
            iconColor: const Color(0xFF2196F3),
            label: "Delivery Status",
            cs: cs,
          ),
          const SizedBox(height: 20),
          ...steps.asMap().entries.map((entry) {
            final idx = entry.key;
            final (label, icon) = entry.value;
            final done = _isStepDone(idx);
            final isLast = idx == steps.length - 1;

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: done
                            ? const Color(0xFF4CAF50)
                            : cs.onSurface.withOpacity(0.1),
                      ),
                      child: Icon(
                        icon,
                        size: 16,
                        color: done
                            ? Colors.white
                            : cs.onSurface.withOpacity(0.3),
                      ),
                    ),
                    if (!isLast)
                      Container(
                        width: 2,
                        height: 28,
                        color: done
                            ? const Color(0xFF4CAF50).withOpacity(0.4)
                            : cs.onSurface.withOpacity(0.1),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: done ? FontWeight.w600 : FontWeight.w400,
                      color: done
                          ? cs.onSurface
                          : cs.onSurface.withOpacity(0.35),
                    ),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  // ── Shared helpers ────────────────────────────────────────────────────────

  Widget _card({required bool isDark, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1C1F2E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.07),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _cardHeader({
    required IconData icon,
    required Color iconColor,
    required String label,
    required ColorScheme cs,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor, size: 18),
        ),
        const SizedBox(width: 10),
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
            color: cs.onSurface,
          ),
        ),
      ],
    );
  }

  Widget _detailRow(
    String label,
    String value,
    ColorScheme cs, {
    Color? valueColor,
    bool valueBold = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 13, color: cs.onSurface.withOpacity(0.5)),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: valueBold ? FontWeight.w700 : FontWeight.w600,
            color: valueColor ?? cs.onSurface,
          ),
        ),
      ],
    );
  }
}

// ─── Confetti ─────────────────────────────────────────────────────────────────

class _ConfettiParticle {
  final double x;
  final double y;
  final Color color;
  final double size;
  final double speed;
  final double angle;
  final double rotSpeed;

  _ConfettiParticle({
    required this.x,
    required this.y,
    required this.color,
    required this.size,
    required this.speed,
    required this.angle,
    required this.rotSpeed,
  });
}

class _ConfettiPainter extends CustomPainter {
  final List<_ConfettiParticle> particles;
  final double progress;

  _ConfettiPainter({required this.particles, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final px = p.x * size.width;
      final py = (p.y + progress * p.speed * 1.8) * size.height;
      if (py > size.height + 20) continue;

      final opacity = (1 - progress * 0.6).clamp(0.0, 1.0);
      final paint = Paint()
        ..color = p.color.withOpacity(opacity)
        ..style = PaintingStyle.fill;

      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(p.angle + progress * p.rotSpeed * 20);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: p.size,
            height: p.size * 0.5,
          ),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.progress != progress;
}
