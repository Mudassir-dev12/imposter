import 'package:flutter/material.dart';
import '../core/theme.dart';

class PillSegment<T> {
  final T value;
  final String label;
  final bool enabled;

  const PillSegment({
    required this.value,
    required this.label,
    this.enabled = true,
  });
}

class PillSegmentedControl<T> extends StatelessWidget {
  final List<PillSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onSelected;

  const PillSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.charcoalNavy, width: 1.3),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18.7),
        child: IntrinsicHeight(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(segments.length, (index) {
              final seg = segments[index];
              final isSelected = seg.value == selected;
              final isEnabled = seg.enabled;

              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (index > 0)
                    Container(
                      width: 1.2,
                      color: AppTheme.charcoalNavy,
                    ),
                  GestureDetector(
                    onTap: isEnabled ? () => onSelected(seg.value) : null,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 44),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: isSelected ? AppTheme.goldenYellow : Colors.transparent,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (isSelected) ...[
                            const Icon(
                              Icons.check_rounded,
                              size: 15,
                              color: AppTheme.charcoalNavy,
                            ),
                            const SizedBox(width: 3),
                          ],
                          Text(
                            seg.label,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                              color: !isEnabled
                                  ? AppTheme.mutedGrey.withAlpha(100)
                                  : isSelected
                                      ? AppTheme.charcoalNavy
                                      : const Color(0xFF8E95A0),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }
}

