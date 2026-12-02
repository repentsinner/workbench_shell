import 'package:meta/meta.dart';

import 'workbench_badge.dart';

/// Name of the "…" item that holds a composite bar's overflowing items.
/// VS Code `compositeBarActions.ts` `CompositeOverflowActivityAction`:
/// `localize('additionalViews', "Additional Views")`.
@internal
const String additionalViewsLabel = 'Additional Views';

/// One entry of the Additional Views menu: [label], followed by a number
/// badge's count as " (n)" (`compositeBarActions.ts`
/// `CompositeOverflowActivityActionViewItem.getActions`). Upstream appends the
/// raw count, not the abbreviated one, and skips a count of 0.
@internal
String additionalViewsEntryLabel(String label, WorkbenchBadge? badge) =>
    badge is WorkbenchNumberBadge && badge.value != 0
    ? '$label (${badge.value})'
    : label;

/// The items a composite bar shows, in display order, when [limit] cannot
/// hold every item of [items] (§spec:activity-bar-overflow).
///
/// A port of VS Code's `CompositeBar.updateCompositeSwitcher`
/// (`compositeBar.ts`, 1.148.0). Items are added while they fit. The active
/// item is then re-added at the end if it was cut, and the item before it
/// leaves until the set fits. Once anything overflows, [overflowActionSize]
/// is reserved for the "…" item and more items leave to make room, again
/// sparing the active one while another remains. Whatever is not returned
/// overflows; the caller lists it in bar order.
@internal
List<T> compositeBarVisibleItems<T>({
  required List<T> items,
  required T? active,
  required double Function(T item) sizeOf,
  required double limit,
  required double overflowActionSize,
}) {
  var shown = List<T>.of(items);
  final total = shown.length;
  var size = 0.0;

  // Add items while they fit.
  var maxVisible = total;
  for (var i = 0; i < shown.length; i++) {
    final itemSize = sizeOf(shown[i]);
    if (size + itemSize > limit) {
      maxVisible = i;
      break;
    }
    size += itemSize;
  }
  if (total > maxVisible) shown = shown.sublist(0, maxVisible);

  // Always try to show the active item; re-add it if it was cut.
  if (active != null && items.contains(active) && !shown.contains(active)) {
    size += sizeOf(active);
    shown.add(active);
  }

  // The active item may have pushed past the limit: drop the item before it
  // until it fits, and the active item itself only when it stands alone.
  while (size > limit && shown.isNotEmpty) {
    final removed = shown.length > 1
        ? shown.removeAt(shown.length - 2)
        : shown.removeLast();
    size -= sizeOf(removed);
  }

  // Overflowing: reserve the overflow item.
  if (total > shown.length) size += overflowActionSize;

  // Make room for the overflow item, sparing a trailing active item.
  while (size > limit && shown.isNotEmpty) {
    final removed = shown.length > 1 && shown.last == active
        ? shown.removeAt(shown.length - 2)
        : shown.removeLast();
    size -= sizeOf(removed);
  }

  return shown;
}
