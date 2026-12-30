import 'package:flutter/material.dart' hide Text;
import '../i18n.dart';
import '../theme.dart';

const _farmerTabRoutes = [
  '/farmer/home',
  '/farmer/listings',
  '/farmer/orders',
  '/farmer/profile',
];

/// Replaces the current farmer tab so there is only one main tab on the stack.
void navigateToFarmerTab(BuildContext context, int index) {
  if (index < 0 || index >= _farmerTabRoutes.length) return;
  Navigator.of(context).pushNamedAndRemoveUntil(
    _farmerTabRoutes[index],
    (route) => false,
  );
}

class FarmerBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const FarmerBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const _icons = [
    Icons.home_outlined,
    Icons.eco_outlined,
    Icons.receipt_long_outlined,
    Icons.person_outline,
  ];
  static const _labels = ['Home', 'Listings', 'Orders', 'Profile'];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        height: kNavBarHeight,
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: TamuColors.border)),
        ),
        child: Row(
          children: [
            for (var i = 0; i < _labels.length; i++)
              Expanded(
                child: NavBarItem(
                  icon: _icons[i],
                  label: _labels[i],
                  selected: i == currentIndex,
                  onTap: () => onTap(i),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Height of the bottom menu bar (big enough for older users' thumbs).
const double kNavBarHeight = 72;

/// One button of a bottom menu bar, used by the farmer and buyer menus.
/// Label at 14 px; a long word ("Permintaan") shrinks to fit its quarter of
/// the bar instead of overflowing when phone text is enlarged.
class NavBarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const NavBarItem({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? TamuColors.primary : TamuColors.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            Container(
              width: 32,
              height: 3,
              decoration: BoxDecoration(
                color: selected ? TamuColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 5),
            Icon(icon, size: 28, color: color),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                        color: color,
                      )),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
