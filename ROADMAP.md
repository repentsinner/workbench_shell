# workbench_shell Roadmap

Workstream queue for `workbench_shell`. Each section closes a
documented gap between the current implementation and SPEC.md.
Workstreams are sized to fit one agent session; rationale and
design decisions live in the cited spec sections, not here.
Completed work leaves this file rather than accumulating in it; the
release history in CHANGELOG.md is the record.

Canon is VS Code 1.148.0. Every workstream reads the upstream source at
that tag for the surface it touches before changing it.

## Canon Parity Fixes §road:canon-parity-fixes

Corrections to complete sections where the 1.148.0 audit found the
implementation, and in places the spec text, departing from canon.

### Panel Alignment Direction §road:panel-alignment-direction

Swap the `left` and `right` panel-alignment mappings in
`lib/src/workbench_layout.dart` so `left` extends the panel under the
left side, and correct the enum docs and the section text
(§spec:panel-alignment).

### Short Hex Colours §road:short-hex-colours

Parse `#RGB` and `#RGBA` theme colours in the hex colour parser under
`lib/src/theming/` instead of dropping them (§spec:vscode-theme-format).

### Theme Fallback Chains §road:theme-fallback-chains

Replace fixed fallback colours and wrong fallback keys in
`lib/src/workbench_theme.dart` with upstream's registered chains,
including notification buttons on `button.*`, menu highlight on
`list.hoverBackground`, badges on `badge.*`, `focusBorder`,
`errorForeground`, `textLink`, `progressBar`, `panelTitle.*`,
`notifications.*`, `menu.border` and `sideBarSectionHeader.border`
(§spec:theming).

### Activity Bar Geometry §road:activity-bar-geometry

Draw activity bar icons at 24px, paint the base active indicator in
`activityBar.activeBorder`, and keep the bar full height when the panel
is justified, in the activity bar and layout widgets
(§spec:workbench-layout, §spec:layout-constants-canon).

### Panel Tab Switching §road:panel-tab-switching

Switch panel tabs instantly with no slide animation or swipe gesture in
`lib/src/workbench_tabbed_panel.dart` (§spec:tabbed-panel). Starts once
the connected-tabs change is on `main`, because it rewrites the same
widget.

### Status Bar Items §road:status-bar-items

Give status bar items upstream's label padding and item margin per
density, a `statusBarItem.activeBackground` press state with no ripple,
16px icons and tabular numerals, in `lib/src/workbench_status_bar*.dart`
(§spec:status-bar). Starts once the compact-density status bar change
is on `main`.

### Pane Header Behaviour §road:pane-header-behaviour

Reveal pane header actions while the pointer is anywhere over the pane,
truncate titles with an ellipsis, and indent a lone non-collapsible pane
by 8px, in the view pane widgets (§spec:section-header-actions,
§spec:view-stack).

### Menu Geometry §road:menu-geometry

Render menus at 13px text, 8px panel radius and 160px minimum width,
with a chevron submenu glyph and dimmed disabled rows, and close the
Views overflow menu after a toggle, in the menu widgets
(§spec:menu-bar, §spec:view-container-title).

### Menu Rows §road:menu-rows

Draw checkable and radio menu rows as upstream does, with a check mark
in a shared 26px gutter and keybindings at reduced opacity, in place of
Material checkbox and radio controls (§spec:menu-model). Depends on
§road:menu-geometry.

### Sash Behaviour §road:sash-behaviour

Show the sash highlight after upstream's 300ms delay in full
`sash.hoverBorder` with rounded ends, use macOS resize cursors, reset
the panel to 0.4 of the band height and the side bar to its canon
default, and correct the section text that records the base treatment
as canon (§spec:resize-geometry, §spec:workbench-layout).

### Editor Tab Middle Click §road:editor-tab-middle-click

Close an editor tab on middle click in `lib/src/workbench_editor_tabs.dart`
(§spec:editor-tab-interaction). Starts once the connected-tabs change is
on `main`.

**Verify:** Run the example app under Dark Modern and Light+. Set panel
alignment to `left` and confirm the panel spans under the side bar. In
Light+ the active activity bar icon is white on the dark bar. Switch
panel tabs and confirm no slide. Middle-click an editor tab and confirm
it closes. Open the View menu and confirm 13px rows with check marks in
a gutter and no checkbox boxes.

## Hovers, Scrollbars and Frosted Glass §road:overlay-chrome

### Hover Theming §road:hovers

Replace Material tooltips on shell chrome with a themed hover that
follows the platform delay and skips the delay between neighbouring
items, and theme host tooltips through `applyWorkbenchChrome`
(§spec:hovers).

### Scrollbar Theming §road:scrollbars

Theme scrollbars in shell scroll regions and through
`applyWorkbenchChrome` with upstream's sizes, slider colours and scroll
shadow (§spec:scrollbars).

### Frosted Glass §road:frosted-glass

Blur the workbench behind menus, hovers and notification surfaces under
Modern UI, off in high contrast and when the host reports reduced
transparency, in the surface treatment (§spec:frosted-glass). Depends on
§road:hovers.

**Verify:** Under Modern UI on macOS, hover an activity bar item and
confirm the themed hover appears after 1.5s, then moves to the next item
with no delay. Scroll an overflowing pane and confirm an 8px themed
thumb. Open a menu over editor text and confirm the text shows blurred
through it.

## Notification Center §road:notification-center

### Notification Model §road:notification-model

Rework `lib/src/notifications/` so notifications live in a newest-first
list with dedupe, sticky rules, silent priority, source, secondary
actions and progress orthogonal to severity, keeping the existing API
source-compatible through deprecations (§spec:notification-model).

### Toast Lifecycle §road:notification-toasts

Show at most three toasts newest on top, with the 800ms rate limit,
per-severity timeouts that leave the notification in the center, and
the slide-in animation, in `lib/src/notifications/notification_host.dart`
(§spec:notification-toasts). Depends on §road:notification-model.

### Center Panel §road:notification-center-panel

Add the notification center panel with its header, Clear All, expandable
rows, keyboard handling and show, hide and toggle intents
(§spec:notification-center-panel). Depends on §road:notification-toasts.

### Status Bar Bell and Do Not Disturb §road:notification-bell

Render the bell as the trailing status bar item with its states and
tooltips, toggling the center, and add the host-persistable Do Not
Disturb mode (§spec:notification-bell, §spec:notification-center).
Depends on §road:notification-center-panel and on the Codicons change
being on `main`.

**Verify:** In the example app, fire five info notifications quickly.
Confirm three toasts newest on top and the rest only in the center.
Wait 10 seconds and confirm the toasts leave while the bell shows a dot.
Click the bell, confirm all five are listed, and Clear All empties and
hides the center. Turn on Do Not Disturb, fire an info and an error, and
confirm only the error toasts.

## Context Menus §road:context-menus

### Context Menu Presenter §road:context-menu-presenter

Add the shell context menu that renders `WorkbenchMenuEntry` trees at a
pointer or element anchor, opened by secondary click, the context-menu
key and Shift+F10, and wire it to editor tabs with their Close entries
and host entries (§spec:context-menus).

### Pane and Container Menus §road:pane-context-menus

Open context menus on pane headers and view container titles with Hide
and the per-view visibility entries plus host entries
(§spec:context-menus, §spec:view-container-title). Depends on
§road:context-menu-presenter.

**Verify:** In the example app, right-click an editor tab and choose
Close Others; only that tab remains. Right-click the only remaining tab
and confirm Close Others is disabled. Right-click a pane header, hide a
view, and confirm the Views menu shows it unchecked.

## Activity Bar Badges, Overflow and Order §road:activity-bar-items

### Badges §road:activity-bar-badges

Add `WorkbenchBadge` (number, icon with severity, progress) to activity
bar items and panel tabs with upstream geometry, colours and number
formatting, and deprecate `PanelTabBadge` (§spec:activity-bar-badges).

### Overflow §road:activity-bar-overflow

Move items that do not fit into a "…" Additional Views menu that keeps
the active item on the bar, on the activity bar and the panel tab strip
(§spec:activity-bar-overflow).

### Order and Visibility §road:activity-bar-order

Add activity bar and panel order, hidden items and hidden badges to
`WorkbenchLayoutState` with reconciliation, drag-to-reorder with drop
indicators, and the activity bar and panel tab context menus with Hide,
Hide Badge and the empty-area check list (§spec:activity-bar-order,
§spec:context-menus). Depends on §road:context-menu-presenter and
§road:activity-bar-badges.

**Verify:** In the example app, give an activity bar item a badge of
1200 and confirm "1K+". Shrink the window until items overflow and
confirm the active item stays on the bar. Drag the third item to the
top, hide another through its context menu, restart with the saved
layout state, and confirm both survive.

## High Contrast Themes §road:high-contrast

### Theme Type and Defaults §road:high-contrast-defaults

Carry VS Code's four theme types through the theme loader and resolve
every `WorkbenchTheme` default per type, adding `contrastBorder` and
`contrastActiveBorder` (§spec:high-contrast).

### Outline Drawing §road:high-contrast-outlines

Draw solid, dashed and dotted outlines in place of fills on the activity
bar, editor tabs, panel and sidebar titles, status bar items, toolbar
buttons and menu rows when `contrastActiveBorder` resolves, and drop
fills, shadows and glass under Modern UI (§spec:high-contrast). Depends
on §road:high-contrast-defaults.

### Bundled Themes and OS Signal §road:high-contrast-themes

Bundle Dark High Contrast and Light High Contrast, and switch to them
from `WorkbenchThemeController` when the theme mode follows the system
and the high-contrast flag is set (§spec:high-contrast,
§spec:platform-brightness-sync). Depends on §road:high-contrast-outlines.

**Verify:** In the example app, choose Dark High Contrast. Confirm
cyan borders between every part, a solid outline and no fill on the
active activity bar item, and a dashed outline on hover. On Windows,
turn on the OS high-contrast setting with the theme mode on system and
confirm the workbench switches theme.
