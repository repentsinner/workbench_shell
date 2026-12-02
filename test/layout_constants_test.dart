import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workbench_shell/workbench_shell.dart';

void main() {
  group('WorkbenchLayoutConstants corner radius ladder', () {
    // VS Code registers the ladder in `baseSizes.ts`; these assertions pin
    // each package name to the value upstream registers for it
    // (SPEC §spec:design-size-ladders).
    test('cornerRadius ladder matches baseSizes.ts registrations', () {
      expect(WorkbenchLayoutConstants.cornerRadiusXSmall, 2.0);
      expect(WorkbenchLayoutConstants.cornerRadiusSmall, 4.0);
      expect(WorkbenchLayoutConstants.cornerRadiusMedium, 6.0);
      expect(WorkbenchLayoutConstants.cornerRadiusLarge, 8.0);
      expect(WorkbenchLayoutConstants.cornerRadiusXLarge, 12.0);
      expect(WorkbenchLayoutConstants.cornerRadiusCircle, 9999.0);
    });

    test('strokeThickness matches baseSizes.ts strokeThickness (1px)', () {
      expect(WorkbenchLayoutConstants.strokeThickness, 1.0);
    });

    test('buttonPadding matches .monaco-text-button horizontal padding', () {
      // `button.css`: `.monaco-text-button { padding: 4px 8px }`. Height is
      // governed by buttonHeight, so only the horizontal pair carries over.
      expect(
        WorkbenchLayoutConstants.buttonPadding,
        const EdgeInsets.symmetric(horizontal: 8),
      );
    });

    test('selectBoxPadding matches selectBox.css leading inset', () {
      // `selectBox.css`: `padding: 2px 23px 2px 8px`; the chevron owns the
      // trailing slot, so the 8px leading inset is the field's padding.
      expect(
        WorkbenchLayoutConstants.selectBoxPadding,
        const EdgeInsets.symmetric(horizontal: 8),
      );
    });

    test('buttonShape rounds to the controls tier (cornerRadius.small)', () {
      expect(
        WorkbenchLayoutConstants.buttonShape,
        const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(4)),
        ),
      );
    });
  });

  group('WorkbenchLayoutConstants spacing ramp', () {
    // Every step VS Code registers in `baseSizes.ts`, pinned to the value
    // upstream registers for it (SPEC §spec:design-size-ladders).
    test('spacing ramp matches baseSizes.ts registrations', () {
      expect(WorkbenchLayoutConstants.spacingNone, 0.0);
      expect(WorkbenchLayoutConstants.spacingSize20, 2.0);
      expect(WorkbenchLayoutConstants.spacingSize40, 4.0);
      expect(WorkbenchLayoutConstants.spacingSize60, 6.0);
      expect(WorkbenchLayoutConstants.spacingSize80, 8.0);
      expect(WorkbenchLayoutConstants.spacingSize100, 10.0);
      expect(WorkbenchLayoutConstants.spacingSize120, 12.0);
      expect(WorkbenchLayoutConstants.spacingSize160, 16.0);
      expect(WorkbenchLayoutConstants.spacingSize200, 20.0);
      expect(WorkbenchLayoutConstants.spacingSize240, 24.0);
      expect(WorkbenchLayoutConstants.spacingSize280, 28.0);
      expect(WorkbenchLayoutConstants.spacingSize320, 32.0);
      expect(WorkbenchLayoutConstants.spacingSize360, 36.0);
      expect(WorkbenchLayoutConstants.spacingSize400, 40.0);
    });

    test('notification stack metrics sit on the ramp', () {
      // Pins the chosen step, not the definition. Asserting against
      // `spacingSize160` would restate how the constant is declared and
      // could never fail; the literal makes a re-tiering visible in the diff.
      expect(WorkbenchLayoutConstants.notificationStackInset, 16.0);
      expect(WorkbenchLayoutConstants.notificationStackGap, 8.0);
    });
  });

  group(
    'WorkbenchLayoutConstants VS Code canon (SPEC §spec:layout-constants-canon)',
    () {
      // Records the canonical literal values so an accidental edit fails
      // loudly. Each value cites its VS Code upstream in SPEC §spec:layout-constants-canon's
      // canonical source table.
      test('statusBarHeight matches statusbarpart.css (22px)', () {
        expect(WorkbenchLayoutConstants.statusBarHeight, 22.0);
      });

      test('sidebarMinWidth matches sidebarPart.ts minimumWidth (170)', () {
        expect(WorkbenchLayoutConstants.sidebarMinWidth, 170.0);
      });

      test('panelMinHeight matches panelPart.ts minimumHeight (77)', () {
        expect(WorkbenchLayoutConstants.panelMinHeight, 77.0);
      });

      test('notificationCardWidth matches notificationsToasts.ts MAX_WIDTH '
          '(450)', () {
        expect(WorkbenchLayoutConstants.notificationCardWidth, 450.0);
      });

      test('toast lifecycle matches notificationsToasts.ts', () {
        expect(WorkbenchLayoutConstants.notificationToastsMaxVisible, 3);
        expect(
          WorkbenchLayoutConstants.notificationToastsSpamInterval,
          const Duration(milliseconds: 800),
        );
        expect(
          WorkbenchLayoutConstants.notificationToastsStackHeightRatio,
          0.618,
        );
        expect(
          WorkbenchLayoutConstants.notificationToastsHorizontalPadding,
          8.0,
        );
        expect(WorkbenchLayoutConstants.notificationToastsVerticalPadding, 12.0);
        expect(
          WorkbenchLayoutConstants.notificationToastTimeoutInfo,
          const Duration(seconds: 10),
        );
        expect(
          WorkbenchLayoutConstants.notificationToastTimeoutWarning,
          const Duration(seconds: 12),
        );
        expect(
          WorkbenchLayoutConstants.notificationToastTimeoutError,
          const Duration(seconds: 15),
        );
        expect(
          WorkbenchLayoutConstants.notificationToastAnimationDuration,
          const Duration(milliseconds: 300),
        );
      });

      test('toast insets match notificationsToasts.css and '
          'notificationsDialogs.css', () {
        expect(WorkbenchLayoutConstants.notificationToastInset, 7.0);
        expect(WorkbenchLayoutConstants.notificationToastGap, 8.0);
        expect(WorkbenchLayoutConstants.modernNotificationToastInset, 8.0);
        expect(WorkbenchLayoutConstants.modernNotificationToastGap, 4.0);
      });

      test('center geometry matches notificationsCenter.ts/.css and '
          'notificationsViewer.ts', () {
        expect(WorkbenchLayoutConstants.notificationCenterMaxHeight, 400.0);
        expect(WorkbenchLayoutConstants.notificationCenterHeaderHeight, 35.0);
        expect(WorkbenchLayoutConstants.notificationRowHeight, 42.0);
        expect(WorkbenchLayoutConstants.modernNotificationRowHeight, 34.0);
        expect(WorkbenchLayoutConstants.notificationRowLineHeight, 22.0);
        expect(WorkbenchLayoutConstants.notificationRowInset, 5.0);
      });

      test('viewPaneHeaderHeight matches paneHeaders.css --pane-header-size '
          '(28px)', () {
        expect(WorkbenchLayoutConstants.viewPaneHeaderHeight, 28.0);
      });

      test('panelTabStripHeight matches part.css .part > .title (35px)', () {
        expect(WorkbenchLayoutConstants.panelTabStripHeight, 35.0);
      });

      test('sidebarHeadingHeight shares the 35px .part > .title container', () {
        expect(
          WorkbenchLayoutConstants.sidebarHeadingHeight,
          WorkbenchLayoutConstants.panelTabStripHeight,
        );
      });
    },
  );

  group('WorkbenchLayoutConstants Modern UI surface treatment', () {
    // Pins the values VS Code 1.138.0 uses for the floating-card treatment
    // (SPEC §spec:modern-ui-surfaces). Each constant's doc comment cites the
    // upstream registration it came from.
    test('floatingCardGap matches layoutService.ts FLOATING_PANEL_MARGIN', () {
      expect(WorkbenchLayoutConstants.floatingCardGap, 4.0);
    });

    test('floatingCardRadius takes the cornerRadius.large tier', () {
      expect(WorkbenchLayoutConstants.floatingCardRadius, 8.0);
    });

    test('modernPartTitleHeight matches padding.css .part > .title (32px)', () {
      expect(WorkbenchLayoutConstants.modernPartTitleHeight, 32.0);
    });

    test('activity bar rail metrics match activitybarPart.ts', () {
      // FLOATING_ACTIVITYBAR_WIDTH / FLOATING_LANE / FLOATING_ACTION_HEIGHT /
      // FLOATING_ACTION_GAP.
      expect(WorkbenchLayoutConstants.activityBarRailWidth, 36.0);
      expect(WorkbenchLayoutConstants.activityBarLane, 8.0);
      expect(WorkbenchLayoutConstants.activityBarItemHeight, 36.0);
      expect(WorkbenchLayoutConstants.activityBarItemGap, 8.0);
    });

    test('the rail allocation is the card plus its perimeter gutter', () {
      // ActivitybarPart.minimumWidth = baseWidth + floatingHorizontalGutter,
      // i.e. 36 + (8 lane + 4 outer gutter) = 48. The gutter is the cluster
      // perimeter, not the inter-card gap — the two are equal here and
      // diverge under compact.
      expect(
        WorkbenchLayoutConstants.activityBarWidth,
        WorkbenchLayoutConstants.activityBarRailWidth +
            WorkbenchLayoutConstants.activityBarLane +
            WorkbenchLayoutConstants.floatingCardPerimeter,
      );
    });

    test('the item indicator is the item box less 4px, on the small tier', () {
      // activityBar.css sizes it calc(action-height - 4px), rounded at
      // cornerRadius.small.
      expect(WorkbenchLayoutConstants.activityBarItemIndicatorSize, 32.0);
      expect(WorkbenchLayoutConstants.activityBarItemIndicatorRadius, 4.0);
    });

    test('the icon column inset centres it in the card content box', () {
      // floatingPanels.css: calc((lane - 2px) / 2) — the lane less the card's
      // two strokes, halved.
      expect(WorkbenchLayoutConstants.activityBarIconInset, 3.0);
    });
  });

  group('WorkbenchLayoutDensity (§spec:modern-ui-surfaces)', () {
    // Pins what each density resolves, read at VS Code 1.148.0. The two
    // quantities that look alike at the default density — the gap between
    // cards and the cluster's perimeter gutter — are separate constants
    // upstream, though compact closes both.
    test('the inter-card gap closes under compact', () {
      // layoutService.ts FLOATING_PANEL_MARGIN = 4 /
      // COMPACT_FLOATING_PANEL_MARGIN = 0, via getFloatingPanelMargin.
      expect(WorkbenchLayoutConstants.compactFloatingCardGap, 0.0);
      expect(WorkbenchLayoutDensity.standard.cardGap, 4.0);
      expect(WorkbenchLayoutDensity.compact.cardGap, 0.0);
    });

    test('the cluster perimeter gutter closes under compact', () {
      // layoutService.ts getFloatingPanelOuterMargin resolves
      // FLOATING_PANEL_MARGIN = 4 or COMPACT_FLOATING_PANEL_OUTER_MARGIN = 0.
      expect(WorkbenchLayoutConstants.floatingCardPerimeter, 4.0);
      expect(WorkbenchLayoutConstants.compactFloatingCardPerimeter, 0.0);
      expect(WorkbenchLayoutDensity.standard.cardPerimeter, 4.0);
      expect(WorkbenchLayoutDensity.compact.cardPerimeter, 0.0);
    });

    test('compact narrows the status bar skirt', () {
      // statusbarPart.ts FLOATING_BOTTOM_PADDING = 6 /
      // COMPACT_DENSITY_FLOATING_BOTTOM_PADDING = 4, via floatingBottomPadding.
      expect(WorkbenchLayoutDensity.standard.statusBarSkirt, 6.0);
      expect(WorkbenchLayoutDensity.compact.statusBarSkirt, 4.0);
    });

    test('compact squares the card corners', () {
      // floatingPanels.css / editorBorder.css: border-radius: 0.
      expect(WorkbenchLayoutConstants.compactFloatingCardRadius, 0.0);
      expect(WorkbenchLayoutDensity.standard.cardRadius, 8.0);
      expect(WorkbenchLayoutDensity.compact.cardRadius, 0.0);
    });

    test('compact tightens the rail lane and item gap', () {
      // activitybarPart.ts FLOATING_LANE = 8 / FLOATING_COMPACT_LANE = 4 and
      // FLOATING_ACTION_GAP = 8 / FLOATING_COMPACT_ACTION_GAP = 4.
      expect(WorkbenchLayoutDensity.standard.activityBarLane, 8.0);
      expect(WorkbenchLayoutDensity.compact.activityBarLane, 4.0);
      expect(WorkbenchLayoutDensity.standard.activityBarItemGap, 8.0);
      expect(WorkbenchLayoutDensity.compact.activityBarItemGap, 4.0);
    });

    test('the rail icon column keeps its own width in both densities', () {
      // activitybarPart.ts baseWidth branches on the activity bar's *size*
      // setting, not on the density, so FLOATING_ACTIVITYBAR_WIDTH = 36 holds
      // either way. The allocation narrows because the lane and the perimeter
      // gutter do: 36 + 8 + 4 = 48 becomes 36 + 4 + 0 = 40.
      expect(
        WorkbenchLayoutDensity.standard.activityBarWidth,
        WorkbenchLayoutConstants.activityBarWidth,
      );
      expect(WorkbenchLayoutDensity.compact.activityBarWidth, 40.0);
    });

    test('each density halves its own lane to inset the icon column', () {
      // floatingPanels.css: calc((lane - 2px) / 2), the lane less the card's
      // two strokes.
      expect(WorkbenchLayoutDensity.standard.activityBarIconInset, 3.0);
      expect(WorkbenchLayoutDensity.compact.activityBarIconInset, 1.0);
    });
  });

  group('WorkbenchLayoutConstants editor tab geometry', () {
    test('matches the base multi-tab strip (§spec:editor-tab-rendering)', () {
      // editorTabsControl.ts EDITOR_TAB_HEIGHT.normal; multieditortabscontrol.css
      // `.tab { padding-left: 10px }`, `.tab.sizing-fit { width: 120px }` and
      // `.close-action-off { padding-right: 10px }`; the icon label's
      // `::before { padding-right: 6px }`.
      expect(WorkbenchLayoutConstants.editorTabHeight, 35.0);
      expect(WorkbenchLayoutConstants.editorTabMinWidth, 120.0);
      expect(WorkbenchLayoutConstants.editorTabPaddingStart, 10.0);
      expect(WorkbenchLayoutConstants.editorTabPaddingEnd, 10.0);
      expect(WorkbenchLayoutConstants.editorTabIconGap, 6.0);
      // `.tab > .tab-actions { width: 28px }`.
      expect(WorkbenchLayoutConstants.editorTabActionsWidth, 28.0);
    });

    test('matches the Modern UI pills (§spec:editor-tab-rendering)', () {
      // editorTabsControl.ts EDITOR_TAB_HEIGHT.modernUI (32); tabs.css
      // `--editor-group-tab-height: 24px`, `border-block: spacing.size40`,
      // `.tabs-and-actions-container { padding-left: spacing.size20 }`,
      // `.tab-fill { inset: 0 spacing.size20 }`, `.tab { padding: 0
      // spacing.size80 0 spacing.size60 }` and `.tab-actions { width: 24px;
      // margin: 0 spacing.size20 }`.
      expect(WorkbenchLayoutConstants.modernEditorTabStripHeight, 32.0);
      expect(WorkbenchLayoutConstants.modernEditorTabHeight, 24.0);
      expect(WorkbenchLayoutConstants.modernEditorTabRowInset, 4.0);
      expect(WorkbenchLayoutConstants.modernEditorTabStripInset, 2.0);
      expect(WorkbenchLayoutConstants.modernEditorTabFillInset, 2.0);
      expect(WorkbenchLayoutConstants.modernEditorTabPadding, 8.0);
      expect(WorkbenchLayoutConstants.modernEditorTabPaddingStart, 6.0);
      expect(WorkbenchLayoutConstants.modernEditorTabActionsWidth, 24.0);
      expect(WorkbenchLayoutConstants.modernEditorTabActionsMargin, 2.0);
    });

    test('matches the tab strip scrollbar (§spec:editor-tab-overflow)', () {
      // multiEditorTabsControl.ts SCROLLBAR_SIZES.default; scrollbarState.ts
      // MINIMUM_SLIDER_SIZE; scrollableElement.ts HIDE_TIMEOUT; scrollbars.css
      // `.visible` and `.invisible.fade` transitions.
      expect(WorkbenchLayoutConstants.editorTabScrollbarSize, 3.0);
      expect(WorkbenchLayoutConstants.editorTabScrollbarMinSliderSize, 20.0);
      expect(
        WorkbenchLayoutConstants.editorTabScrollbarHideDelay,
        const Duration(milliseconds: 500),
      );
      expect(
        WorkbenchLayoutConstants.editorTabScrollbarFadeInDuration,
        const Duration(milliseconds: 100),
      );
      expect(
        WorkbenchLayoutConstants.editorTabScrollbarFadeOutDuration,
        const Duration(milliseconds: 800),
      );
    });
  });
}
