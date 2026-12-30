import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import '../i18n.dart';
import '../widgets/skeleton.dart';
import '../api_service.dart';
import '../theme.dart';
import '../widgets/farmer_bottom_nav.dart';
import '../widgets/badge_ticker.dart';
import 'add_crop_screen.dart' as add_crop;
import 'notifications_screen.dart' as notifications;
import 'requests_screen.dart' as requests;
import 'sales_report_screen.dart' as reports;

/// Farmer dashboard. Farmer listings and orders are separate tabs.
class FarmerHomeScreen extends StatefulWidget {
  const FarmerHomeScreen({super.key});

  @override
  State<FarmerHomeScreen> createState() => _FarmerHomeScreenState();
}

class _FarmerHomeScreenState extends State<FarmerHomeScreen> {
  late Future<Badges> _badgesFuture;
  late Future<SalesReport> _salesFuture;
  late Future<List<Order>> _attentionOrdersFuture;
  late final BadgeTicker _ticker = BadgeTicker(_tickBadges);
  Badges? _lastBadges;

  @override
  void initState() {
    super.initState();
    _load();
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  /// FR8: every 30 s while this screen is showing, refresh the badges. A
  /// new pending order also refreshes the "Needs your attention" list.
  void _tickBadges() {
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    final last = _lastBadges;
    setState(() {
      _badgesFuture = ApiService.fetchBadges().then((b) {
        if (mounted && last != null && b.pendingOrders != last.pendingOrders) {
          setState(() => _attentionOrdersFuture =
              ApiService.fetchOrders(status: 'pending'));
        }
        _lastBadges = b;
        return b;
        // A network blip keeps the last counts instead of showing 0.
      }, onError: (_) => last ?? const Badges());
    });
  }

  void _load() {
    _badgesFuture = ApiService.fetchBadges().then((b) => _lastBadges = b);
    _salesFuture = ApiService.fetchSalesReport(months: 6);
    _attentionOrdersFuture = ApiService.fetchOrders(status: 'pending');
  }

  Future<void> _refresh() async {
    setState(_load);
    await Future.wait([
      _badgesFuture,
      _salesFuture,
      _attentionOrdersFuture,
    ]);
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  String get _dateLabel {
    const weekdays = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
    ];
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    final now = DateTime.now();
    return '${tr(weekdays[now.weekday - 1]).toUpperCase()}, '
        '${now.day} ${tr(months[now.month - 1]).toUpperCase()}';
  }

  bool get _isSampleAccount {
    const demoEmails = {
      'siti.tamu@gmail.com',
      'jumat.tamu@gmail.com',
      'gundoh.tamu@gmail.com',
    };
    return demoEmails.contains(ApiService.currentUser?.email.toLowerCase());
  }

  Future<void> _openAddCrop() async {
    final name = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const add_crop.AddCropScreen()),
    );
    if (!mounted || name == null) return;
    await _refresh();
    if (mounted) _snack('$name added successfully', TamuColors.primary);
  }

  Future<void> _openNotifications() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
          builder: (_) => const notifications.NotificationsScreen()),
    );
    if (mounted) {
      setState(() {
        _badgesFuture = ApiService.fetchBadges();
      });
    }
  }

  Future<void> _openRequests() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const requests.RequestsScreen()),
    );
    if (mounted) {
      setState(() {
        _badgesFuture = ApiService.fetchBadges();
      });
    }
  }

  void _openListings() {
    Navigator.of(context).pushNamed('/farmer/listings');
  }

  void _openOrders() {
    Navigator.of(context).pushNamed('/farmer/orders');
  }

  void _openReport() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const reports.SalesReportScreen()),
    );
  }

  void _snack(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: color,
        content: Text(message, style: const TextStyle(color: Colors.white)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TamuColors.background,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                children: [
                  _buildHeader(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_isSampleAccount) _buildSampleDataLabel(),
                        _buildSalesCard(),
                        const SizedBox(height: 10),
                        _buildAttentionCounts(),
                        const SizedBox(height: 18),
                        _buildSectionHeading('Quick actions', 'Common tasks'),
                        const SizedBox(height: 10),
                        _buildQuickActions(),
                        const SizedBox(height: 20),
                        _buildNeedsAttentionHeading(),
                        const SizedBox(height: 10),
                        _buildNeedsAttention(),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: FarmerBottomNav(
        currentIndex: 0,
        onTap: (index) {
          if (index != 0) navigateToFarmerTab(context, index);
        },
      ),
    );
  }

  Widget _buildHeader() {
    final user = ApiService.currentUser;
    final farmerName = user?.fullName ?? 'Farmer';
    final farmName = user?.farmName?.trim().isNotEmpty == true
        ? user!.farmName!.trim()
        : (user?.fullName ?? 'Your farm');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 14, 12, 24),
      decoration: const BoxDecoration(
        color: TamuColors.darkGreen,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_dateLabel,
                    style: const TextStyle(
                        fontSize: 14,
                        letterSpacing: 0.5,
                        fontWeight: FontWeight.bold,
                        color: TamuColors.secondary)),
                const SizedBox(height: 8),
                Text('$_greeting, $farmerName',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w600,
                        color: Colors.white)),
                const SizedBox(height: 4),
                Text(farmName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 15, color: Color(0xFFA5D6A7))),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _notificationButton(),
        ],
      ),
    );
  }

  Widget _notificationButton() {
    return FutureBuilder<Badges>(
      future: _badgesFuture,
      builder: (context, snapshot) {
        final count = snapshot.data?.unreadNotifications ?? 0;
        return Semantics(
          button: true,
          label: '${tr('Notifications')}${count > 0 ? ' ($count)' : ''}',
          excludeSemantics: true,
          onTap: _openNotifications,
          child: InkWell(
            onTap: _openNotifications,
            borderRadius: BorderRadius.circular(28),
            child: Container(
              width: 52,
              height: 52,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(Icons.notifications_none,
                      color: TamuColors.darkGreen, size: 28),
                  if (count > 0)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        constraints:
                            const BoxConstraints(minWidth: 22, minHeight: 22),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: TamuColors.warning,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Text(count > 9 ? '9+' : '$count',
                            textAlign: TextAlign.center,
                            // The circle has a fixed size, so the number too.
                            textScaler: TextScaler.noScaling,
                            style: const TextStyle(
                                fontSize: 14,
                                height: 1.5,
                                fontWeight: FontWeight.bold,
                                color: TamuColors.darkGreen)),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSampleDataLabel() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: TamuColors.border),
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Text('SAMPLE DATA',
                style: TextStyle(
                    fontSize: 14,
                    letterSpacing: 0.3,
                    fontWeight: FontWeight.bold,
                    color: TamuColors.textSecondary)),
          ),
          const Text('Illustrative business data',
              style: TextStyle(fontSize: 14, color: TamuColors.textSecondary)),
        ],
      ),
    );
  }

  Widget _buildSalesCard() {
    return FutureBuilder<SalesReport>(
      future: _salesFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildSalesUnavailable();
        }
        if (!snapshot.hasData) {
          return Container(
            height: 150,
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              color: TamuColors.primary,
              borderRadius: BorderRadius.circular(18),
            ),
            // Placeholder lines in the shape of the sales card.
            padding: const EdgeInsets.all(18),
            child: const Shimmer(
              onDark: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Bone(width: 120, height: 13),
                  SizedBox(height: 16),
                  Bone(width: 150, height: 28),
                  SizedBox(height: 10),
                  Bone(width: 110, height: 12),
                ],
              ),
            ),
          );
        }
        final report = snapshot.data!;
        final maxRevenue = report.monthly.fold<double>(
          0,
          (maxValue, item) => math.max(maxValue, item.revenue).toDouble(),
        );
        return Container(
          padding: const EdgeInsets.fromLTRB(16, 13, 12, 10),
          decoration: BoxDecoration(
            color: TamuColors.primary,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x22000000), blurRadius: 10, offset: Offset(0, 4)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Wrap: the report button moves below the title when the
              // phone's text is enlarged, instead of squeezing it.
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  const Text('Sales this month',
                      style: TextStyle(fontSize: 16, color: Colors.white)),
                  TextButton(
                    onPressed: _openReport,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      backgroundColor: TamuColors.forestDark,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('View report  ›',
                        style: TextStyle(fontSize: 15)),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child:               Text('RM ${report.thisMonthRevenue.toStringAsFixed(2)}',
                  style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white)),
              ),
              Text('${report.thisMonthOrders} completed orders',
                  style: const TextStyle(fontSize: 15, color: Colors.white)),
              const SizedBox(height: 6),
              SizedBox(
                height: 34,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final month in report.monthly)
                      Expanded(
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          height: maxRevenue <= 0
                              ? 4
                              : math
                                  .max(4.0, 30 * month.revenue / maxRevenue)
                                  .toDouble(),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.24),
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(3)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSalesUnavailable() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TamuColors.primary,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text('Sales summary is unavailable right now.',
                style: TextStyle(fontSize: 14, color: Colors.white)),
          ),
          TextButton(
            onPressed: _openReport,
            child: const Text('View report',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildAttentionCounts() {
    return FutureBuilder<Badges>(
      future: _badgesFuture,
      builder: (context, snapshot) {
        final badges = snapshot.data ?? const Badges();
        return Row(
          children: [
            Expanded(
              child: _countCard(
                icon: Icons.receipt_long_outlined,
                count: badges.pendingOrders,
                label: 'Pending orders',
                // Darker than the warning yellow, so the number is readable.
                color: TamuColors.amberDark,
                onTap: _openOrders,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _countCard(
                icon: Icons.forum_outlined,
                count: badges.openRequests,
                label: 'Open requests',
                color: TamuColors.primary,
                onTap: _openRequests,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _countCard({
    required IconData icon,
    required int count,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(minHeight: 88),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: TamuColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, size: 22, color: color),
                  ),
                  const Spacer(),
                  Text('$count',
                      style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: color)),
                ],
              ),
              const SizedBox(height: 8),
              Text(label,
                  style: const TextStyle(
                      fontSize: 14, color: TamuColors.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeading(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 2),
        Text(subtitle,
            style: const TextStyle(fontSize: 14, color: TamuColors.textSecondary)),
      ],
    );
  }

  Widget _buildQuickActions() {
    final actions = [
      _quickAction(Icons.add, 'Add crop', _openAddCrop),
      _quickAction(Icons.eco_outlined, 'My listings', _openListings),
      _quickAction(
          Icons.receipt_long_outlined, 'Manage orders', _openOrders),
    ];
    // With enlarged phone text three side by side get too narrow, so they
    // are stacked as full-width buttons instead.
    if (MediaQuery.textScalerOf(context).scale(14) > 18) {
      return Column(
        children: [
          for (final action in actions)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SizedBox(width: double.infinity, child: action),
            ),
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: actions[0]),
          const SizedBox(width: 8),
          Expanded(child: actions[1]),
          const SizedBox(width: 8),
          Expanded(child: actions[2]),
        ],
      ),
    );
  }

  Widget _quickAction(IconData icon, String label, VoidCallback onTap) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 80),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: TamuColors.border),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 28, color: TamuColors.primary),
              const SizedBox(height: 4),
              Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNeedsAttentionHeading() {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text('Needs your attention',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
        TextButton(
          onPressed: _openOrders,
          child: const Text('View all'),
        ),
      ],
    );
  }

  Widget _buildNeedsAttention() {
    return FutureBuilder<List<Order>>(
      future: _attentionOrdersFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LinearProgressIndicator(minHeight: 2);
        }
        if (snapshot.hasError) {
          return _simpleInfoCard('Unable to load pending orders. Tap View all to retry.');
        }
        final orders = snapshot.data ?? [];
        if (orders.isEmpty) {
          return _simpleInfoCard('No pending orders right now.');
        }
        final order = orders.first;
        final name = order.productName ?? 'Crop order';
        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: _openOrders,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: TamuColors.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: TamuColors.amberBg,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(Icons.receipt_long_outlined,
                        size: 24, color: TamuColors.amberDark),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(
                          '${formatUnitQuantity(order.quantity, order.unit)} · '
                          'RM ${order.totalPrice.toStringAsFixed(2)}',
                          style: const TextStyle(
                              fontSize: 14, color: TamuColors.textSecondary),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: TamuColors.amberBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text('Pending',
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: TamuColors.amberDark)),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right,
                      color: TamuColors.textSecondary),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _simpleInfoCard(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: TamuColors.border),
      ),
      child: Text(text,
          style: const TextStyle(fontSize: 15, color: TamuColors.textSecondary)),
    );
  }
}
