import 'package:material_ui/material_ui.dart';
import 'package:meta/meta.dart';

import '../layout_constants.dart';
import '../workbench_theme.dart';

/// VS Code's scrollbar as a [ScrollbarThemeData] (§spec:scrollbars).
///
/// The slider runs the scrollbar's full thickness with no margin: 10px off the
/// Modern UI treatment and square, 8px under it and rounded at the controls
/// tier (`roundedCorners.css`). It fills `scrollbarSlider.background`,
/// `scrollbarSlider.hoverBackground` under the pointer and
/// `scrollbarSlider.activeBackground` while dragged, and keeps one thickness
/// in every state, where Material widens a hovered scrollbar. Shell scroll
/// regions and the chrome's Material theme share it, so a shell pane body and
/// a host's list scroll alike.
@internal
ScrollbarThemeData workbenchScrollbarTheme(
  WorkbenchTheme chrome, {
  required bool modernUI,
}) {
  return ScrollbarThemeData(
    thickness: WidgetStatePropertyAll(
      modernUI
          ? WorkbenchLayoutConstants.modernScrollbarSize
          : WorkbenchLayoutConstants.scrollbarSize,
    ),
    radius: modernUI
        ? const Radius.circular(WorkbenchLayoutConstants.cornerRadiusSmall)
        : Radius.zero,
    thumbColor: _SliderColor(chrome),
    trackVisibility: const WidgetStatePropertyAll(false),
    crossAxisMargin: 0,
    mainAxisMargin: 0,
    minThumbLength: WorkbenchLayoutConstants.scrollbarMinSliderSize,
  );
}

/// The slider fill by state. A value class rather than a closure so two
/// themes built from one [WorkbenchTheme] compare equal.
@immutable
class _SliderColor extends WidgetStateProperty<Color> {
  final WorkbenchTheme chrome;

  _SliderColor(this.chrome);

  @override
  Color resolve(Set<WidgetState> states) {
    if (states.contains(WidgetState.dragged)) {
      return chrome.scrollbarSliderActiveBackground;
    }
    if (states.contains(WidgetState.hovered)) {
      return chrome.scrollbarSliderHoverBackground;
    }
    return chrome.scrollbarSliderBackground;
  }

  @override
  bool operator ==(Object other) =>
      other is _SliderColor && other.chrome == chrome;

  @override
  int get hashCode => chrome.hashCode;
}
