import 'package:flutter/material.dart' hide Text;
import '../i18n.dart';
import '../theme.dart';

/// A rounded filter button ("All", "Pending 3"): dark when selected, white
/// with a grey outline otherwise. At least 48 x 48, label at 16 px.
///
/// Used instead of Flutter's ChoiceChip, which keeps the width it measured
/// before the Poppins font has loaded and so cut labels off ("Vegetable").
class ChoicePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const ChoicePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: selected ? TamuColors.darkGreen : Colors.white,
        shape: StadiumBorder(
          side: BorderSide(
              color:
                  selected ? TamuColors.darkGreen : TamuColors.textSecondary),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(label,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : TamuColors.textPrimary,
                    )),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
