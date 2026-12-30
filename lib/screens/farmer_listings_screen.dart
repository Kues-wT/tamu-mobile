import 'package:flutter/material.dart' hide Text;

import '../i18n.dart';
import '../widgets/skeleton.dart';
import '../api_service.dart';
import '../widgets/crop_photo.dart';
import '../theme.dart';
import '../widgets/choice_pill.dart';
import '../widgets/farmer_bottom_nav.dart';
import '../widgets/number_stepper.dart';
import 'add_crop_screen.dart' as add_crop;

/// Farmer's own listings, separated from the dashboard to match the Figma tab.
class FarmerListingsScreen extends StatefulWidget {
  const FarmerListingsScreen({super.key});

  @override
  State<FarmerListingsScreen> createState() => _FarmerListingsScreenState();
}

class _FarmerListingsScreenState extends State<FarmerListingsScreen> {
  late Future<List<Product>> _productsFuture;
  String _filter = 'active';

  @override
  void initState() {
    super.initState();
    _productsFuture = ApiService.fetchMyProducts();
  }

  Future<void> _refresh() async {
    setState(() {
      _productsFuture = ApiService.fetchMyProducts();
    });
    await _productsFuture;
  }

  bool _isEnded(Product product) {
    final until = product.availableUntil;
    final hasEnded =
        until != null &&
        DateUtils.dateOnly(DateTime.now()).isAfter(DateUtils.dateOnly(until));
    return product.isOutOfStock || hasEnded;
  }

  bool _isSampleAccount() {
    const demoEmails = {
      'siti.tamu@gmail.com',
      'jumat.tamu@gmail.com',
      'gundoh.tamu@gmail.com',
    };
    return demoEmails.contains(ApiService.currentUser?.email.toLowerCase());
  }

  Future<void> _openCrop({Product? existing}) async {
    final name = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => add_crop.AddCropScreen(existing: existing),
      ),
    );
    if (!mounted || name == null) return;
    await _refresh();
    if (!mounted) return;
    final action = existing == null ? 'added' : 'updated';
    _snack('$name $action', TamuColors.primary);
  }

  Future<void> _delete(Product product) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this listing?'),
        content: Text(
          '"${product.name}" will be removed from the marketplace.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep listing'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Delete',
              style: TextStyle(color: TamuColors.danger),
            ),
          ),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await ApiService.deleteProduct(product.id);
      if (!mounted) return;
      await _refresh();
      if (mounted) _snack('${product.name} deleted', TamuColors.primary);
    } catch (e) {
      if (mounted) {
        _snack(e.toString().replaceFirst('Exception: ', ''), TamuColors.danger);
      }
    }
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
            child: Column(
              children: [
                _buildHeader(),
                _buildFilters(),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _refresh,
                    child: FutureBuilder<List<Product>>(
                      future: _productsFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const SkeletonList(kind: SkeletonKind.listing);
                        }
                        if (snapshot.hasError) {
                          return _buildError(snapshot.error.toString());
                        }
                        final all = snapshot.data ?? [];
                        final products = all
                            .where(
                              (p) => _filter == 'active'
                                  ? !_isEnded(p)
                                  : _isEnded(p),
                            )
                            .toList();
                        if (products.isEmpty) return _buildEmpty();
                        return ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
                          children: [...products.map(_buildListingCard)],
                        );
                      },
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                  child: ElevatedButton.icon(
                    onPressed: () => _openCrop(),
                    icon: const Icon(Icons.add),
                    label: const Text('Add a crop listing'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: FarmerBottomNav(
        currentIndex: 1,
        onTap: (index) {
          if (index != 1) navigateToFarmerTab(context, index);
        },
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 10),
      // Wrap: the Add crop button drops below the title with large text.
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 8,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'My listings',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
              ),
              FutureBuilder<List<Product>>(
                future: _productsFuture,
                builder: (context, snapshot) {
                  final count = snapshot.data?.length;
                  final plural = count == 1 ? '' : 's';
                  final sampleSuffix = _isSampleAccount()
                      ? ' · Sample data'
                      : '';
                  final label = count == null
                      ? 'Your crop listings'
                      : '$count crop$plural';
                  return Text(
                    '$label$sampleSuffix',
                    style: const TextStyle(
                      fontSize: 14,
                      color: TamuColors.textSecondary,
                    ),
                  );
                },
              ),
            ],
          ),
          // A labelled button: older farmers find "+" alone unclear.
          ElevatedButton.icon(
            onPressed: () => _openCrop(),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            icon: const Icon(Icons.add),
            label: const Text('Add crop'),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return FutureBuilder<List<Product>>(
      future: _productsFuture,
      builder: (context, snapshot) {
        final products = snapshot.data ?? [];
        final activeCount = products.where((p) => !_isEnded(p)).length;
        final endedCount = products.where(_isEnded).length;
        return Container(
          width: double.infinity,
          color: TamuColors.background,
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _filterChip('active', 'Active $activeCount'),
              _filterChip('ended', 'Ended $endedCount'),
            ],
          ),
        );
      },
    );
  }

  Widget _filterChip(String value, String label) {
    return ChoicePill(
      label: label,
      selected: _filter == value,
      onTap: () => setState(() => _filter = value),
    );
  }

  /// Quick stock and availability-date change, without opening the full
  /// edit form (examiner feedback: farmers should not have to type or dig).
  /// The same fields can still be changed in Edit listing.
  Future<void> _updateStock(Product product) async {
    var stock = product.stockQuantity;
    DateTime? from = product.availableFrom;
    DateTime? until = product.availableUntil;
    String? error;
    final saved = await showModalBottomSheet<(int, DateTime?, DateTime?)>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          void change(int delta) =>
              setSheet(() => stock = (stock + delta).clamp(0, 99999));

          Future<void> pickDate({required bool isFrom}) async {
            final today = DateUtils.dateOnly(DateTime.now());
            var initial = (isFrom ? from : until) ?? today;
            if (initial.isBefore(today)) initial = today;
            final picked = await showDatePicker(
              context: ctx,
              initialDate: initial,
              firstDate: today,
              lastDate: DateTime(today.year + 5),
              helpText: tr(
                isFrom
                    ? 'When will this crop be available?'
                    : 'Last day this crop is available',
              ),
            );
            if (picked == null) return;
            setSheet(() {
              error = null;
              if (isFrom) {
                from = DateUtils.dateOnly(picked);
              } else {
                until = DateUtils.dateOnly(picked);
              }
            });
          }

          Widget dateTile({required bool isFrom}) {
            final value = isFrom ? from : until;
            return Expanded(
              child: OutlinedButton(
                onPressed: () => pickDate(isFrom: isFrom),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  alignment: Alignment.centerLeft,
                  side: BorderSide(
                    color: value == null
                        ? TamuColors.border
                        : TamuColors.primary,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isFrom ? 'Available from' : 'Available until',
                      style: const TextStyle(
                        fontSize: 14,
                        color: TamuColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value == null
                          ? 'Choose date'
                          : MaterialLocalizations.of(ctx)
                                .formatMediumDate(value),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Stock and dates: ${product.name}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      StepButton(
                        icon: Icons.remove,
                        tooltip: 'Decrease',
                        size: 64,
                        onPressed: stock > 0 ? () => change(-1) : null,
                      ),
                      SizedBox(
                        width: 130,
                        child: Text(
                          formatUnitQuantity(stock, product.unit),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      StepButton(
                        icon: Icons.add,
                        tooltip: 'Increase',
                        size: 64,
                        onPressed: () => change(1),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final n in const [5, 10])
                        ActionChip(
                          label: Text('+$n'),
                          onPressed: () => change(n),
                        ),
                      ActionChip(
                        label: const Text('Sold out (0)'),
                        onPressed: () => setSheet(() => stock = 0),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      dateTile(isFrom: true),
                      const SizedBox(width: 8),
                      dateTile(isFrom: false),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          error ??
                              'Leave the dates empty if the crop is '
                                  'available now with no end date.',
                          style: TextStyle(
                            fontSize: 14,
                            color: error == null
                                ? TamuColors.textSecondary
                                : TamuColors.danger,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: from == null && until == null
                            ? null
                            : () => setSheet(() {
                                from = null;
                                until = null;
                                error = null;
                              }),
                        child: const Text('Clear dates'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        if (from != null &&
                            until != null &&
                            until!.isBefore(from!)) {
                          setSheet(
                            () => error = 'Available until must be on or after available from.',
                          );
                          return;
                        }
                        Navigator.of(ctx).pop((stock, from, until));
                      },
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                      child: const Text('Save'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (saved == null || !mounted) return;
    final (newStock, newFrom, newUntil) = saved;
    if (newStock == product.stockQuantity &&
        newFrom == product.availableFrom &&
        newUntil == product.availableUntil) {
      return;
    }
    try {
      await ApiService.updateProduct(
        id: product.id,
        stockQuantity: newStock,
        availableFrom: newFrom,
        availableUntil: newUntil,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: TamuColors.primary,
          content: Text('${product.name} updated'),
        ),
      );
      setState(() => _productsFuture = ApiService.fetchMyProducts());
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: TamuColors.danger,
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Widget _buildListingCard(Product product) {
    final ended = _isEnded(product);
    final availability = product.availableUntil == null
        ? ''
        : ' · Ends ${MaterialLocalizations.of(context).formatShortDate(product.availableUntil!)}';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: TamuColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            onTap: () => _openCrop(existing: product),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CropPhoto(
                    photoUrl: product.photoUrl,
                    category: product.category,
                    width: 72,
                    height: 72,
                    radius: 10,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'RM ${product.pricePerUnit.toStringAsFixed(2)} / ${product.unit}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${formatUnitQuantity(product.stockQuantity, product.unit)}$availability',
                          style: TextStyle(
                            fontSize: 14,
                            color: ended
                                ? TamuColors.textSecondary
                                : TamuColors.textPrimary,
                          ),
                        ),
                        if (product.hasArModel)
                          const Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Text(
                              '◇ Ready-made 3D model',
                              style: TextStyle(
                                fontSize: 14,
                                color: TamuColors.forestDark,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Status on the left, actions on the right. Their text wraps
          // instead of overflowing when phone text is enlarged.
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 4, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Sold out: hidden from buyers until the farmer adds stock.
                Flexible(
                  child: _statusBadge(
                    ended
                        ? 'Ended'
                        : product.stockQuantity <= 0
                        ? 'Sold out'
                        : 'Active',
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  flex: 2,
                  // Named button instead of a bare icon, so farmers know
                  // what it does.
                  child: TextButton.icon(
                    onPressed: () => _updateStock(product),
                    style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
                    icon: const Icon(Icons.inventory_2_outlined, size: 22),
                    label: const Text('Stock and dates'),
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: tr('Listing actions'),
                  onSelected: (value) {
                    if (value == 'stock') _updateStock(product);
                    if (value == 'edit') _openCrop(existing: product);
                    if (value == 'delete') _delete(product);
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'stock',
                      child: Text('Stock and dates'),
                    ),
                    PopupMenuItem(value: 'edit', child: Text('Edit listing')),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete listing'),
                    ),
                  ],
                  child: const SizedBox(
                    width: 48,
                    height: 48,
                    child: Icon(
                      Icons.more_horiz,
                      color: TamuColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(String label) {
    final ended = label == 'Ended';
    final soldOut = label == 'Sold out';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: soldOut
            ? const Color(0xFFFDECEA)
            : ended
            ? const Color(0xFFEEEEEE)
            : TamuColors.lightGreen,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: soldOut
              ? TamuColors.danger
              : ended
              ? TamuColors.textSecondary
              : TamuColors.forestDark,
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 65, 20, 20),
      children: [
        const Center(child: Text('🌱', style: TextStyle(fontSize: 42))),
        const SizedBox(height: 10),
        Center(
          child: Text(
            _filter == 'active' ? 'No active listings' : 'No ended listings',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 4),
        const Center(
          child: Text(
            'Your crop listings will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: TamuColors.textSecondary),
          ),
        ),
      ],
    );
  }

  Widget _buildError(String message) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 42),
        const Icon(Icons.wifi_off, size: 48, color: TamuColors.textSecondary),
        const SizedBox(height: 10),
        const Text(
          'Could not load your listings',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(
          message.replaceFirst('Exception: ', ''),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, color: TamuColors.danger),
        ),
        const SizedBox(height: 12),
        ElevatedButton(onPressed: _refresh, child: const Text('Try again')),
      ],
    );
  }
}
