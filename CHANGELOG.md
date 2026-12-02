# [1.6.0](https://github.com/repentsinner/workbench_shell/compare/v1.5.0...v1.6.0) (2026-12-02)


### Features

* **icons:** draw shell chrome with VS Code Codicons ([ff05da2](https://github.com/repentsinner/workbench_shell/commit/ff05da211fac5e217e0db8c61905e6c43044e390))

# [1.5.0](https://github.com/repentsinner/workbench_shell/compare/v1.4.0...v1.5.0) (2026-12-02)


### Bug Fixes

* **layout:** close the compact gutter and re-inset the status bar ([20d3d78](https://github.com/repentsinner/workbench_shell/commit/20d3d78eaf4eec1c9e78f17ee79188aed4dc7fe7))
* **theme:** refresh bundled themes to VS Code 1.148.0 ([04627ff](https://github.com/repentsinner/workbench_shell/commit/04627ffa38441ebee255d6ccaab41384806974a0))


### Features

* **editor:** render editor tabs in the connected style ([5cb712b](https://github.com/repentsinner/workbench_shell/commit/5cb712b4650a7762e79da33445306c91e1b3787d))
* **panel:** render panel tabs in the connected style ([168dde7](https://github.com/repentsinner/workbench_shell/commit/168dde7ab90fce4dc47d99d481bab45c2738b337))

# [1.4.0](https://github.com/repentsinner/workbench_shell/compare/v1.3.1...v1.4.0) (2026-11-30)


### Features

* **layout:** size the bottom panel as a share of the band, bounded by the editor ([ac178d9](https://github.com/repentsinner/workbench_shell/commit/ac178d9c3aea12bafaef63adf0890cccde396354))

## [1.3.1](https://github.com/repentsinner/workbench_shell/compare/v1.3.0...v1.3.1) (2026-11-30)


### Bug Fixes

* **panel:** hover a panel tab in the active pill's box ([c853c66](https://github.com/repentsinner/workbench_shell/commit/c853c66983b68d0855e13eb5d191a19ec62126a4))

# [1.3.0](https://github.com/repentsinner/workbench_shell/compare/v1.2.0...v1.3.0) (2026-11-25)


### Features

* **theming:** hover a link button and an unselected segment to canon ([679763c](https://github.com/repentsinner/workbench_shell/commit/679763ce264f673e9ab492f97dd5b3ea64453093))
* **theming:** paint shell-drawn hovers from VS Code tokens ([717e50f](https://github.com/repentsinner/workbench_shell/commit/717e50f2b9c0feb03f0f35da0edeaedfc24570a2))

# [1.2.0](https://github.com/repentsinner/workbench_shell/compare/v1.1.0...v1.2.0) (2026-11-25)


### Bug Fixes

* **theming:** keep input.foreground off the app's body text ([153b318](https://github.com/repentsinner/workbench_shell/commit/153b3180ed438e06bb27d9285f3663a3537b562f))
* **theming:** load bundled themes past the asset bundle's cache ([bb3cdde](https://github.com/repentsinner/workbench_shell/commit/bb3cdde3b20ca997b47747043ccc326a601ed3ce))


### Features

* **theming:** paint a stock TextField as VS Code's input box ([8e88757](https://github.com/repentsinner/workbench_shell/commit/8e887572ae72499f3bed94bdf14beaf521d3fe4c))
* **theming:** render outlined and elevated buttons as the secondary tier ([0de5fed](https://github.com/repentsinner/workbench_shell/commit/0de5fed91c2dcd8689c2360c0bd8fd3195833b8e))

# [1.1.0](https://github.com/repentsinner/workbench_shell/compare/v1.0.2...v1.1.0) (2026-11-25)


### Features

* **theming:** fill a hovered IconButton from toolbar.hoverBackground ([cc45c79](https://github.com/repentsinner/workbench_shell/commit/cc45c7905d0541b658f84937ba58109676a8d585))
* **theming:** paint a selected IconButton as VS Code's toggle ([2e03acd](https://github.com/repentsinner/workbench_shell/commit/2e03acd5b162ffd607a28d7b8b614abdb9f9603e))

## [1.0.2](https://github.com/repentsinner/workbench_shell/compare/v1.0.1...v1.0.2) (2026-11-17)


### Bug Fixes

* publish the README whose image resolves on pub.dev ([15fc3ec](https://github.com/repentsinner/workbench_shell/commit/15fc3ec7b39cbc785fcc1ec23976d757f1a4fd9f))

## [1.0.1](https://github.com/repentsinner/workbench_shell/compare/v1.0.0...v1.0.1) (2026-11-17)


### Bug Fixes

* shorten pubspec description to pub.dev's 180-character limit ([d57a9c6](https://github.com/repentsinner/workbench_shell/commit/d57a9c6aad39a02ca58cac1df9c968fb1ab9a425)), closes [#157](https://github.com/repentsinner/workbench_shell/issues/157)

# [1.0.0](https://github.com/repentsinner/workbench_shell/compare/v0.41.0...v1.0.0) (2026-11-12)


* feat!: build on the standalone material_ui package ([c95e4d3](https://github.com/repentsinner/workbench_shell/commit/c95e4d3b33cb379267480f2dd7545013a0c0c06d))


### BREAKING CHANGES

* hosts must depend on material_ui and import
package:material_ui/material_ui.dart in place of
package:flutter/material.dart, so the MaterialApp, ThemeData and
widgets they pass to the shell share its types. The minimum supported
Flutter is 3.44.0 (Dart 3.12.0).

# [0.41.0](https://github.com/repentsinner/workbench_shell/compare/v0.40.2...v0.41.0) (2026-10-07)


### Bug Fixes

* **view-stack:** re-derive the weight sum after a floor pin ([6084534](https://github.com/repentsinner/workbench_shell/commit/60845346029dcf703dcedca2bd33aa384acdb6bd))


### Features

* **example:** show a view pane with its own minimum body size ([305a792](https://github.com/repentsinner/workbench_shell/commit/305a7921872407cb4f2a1b6349548db1ae1b215d))
* **view-stack:** give a view pane its own minimum body size ([ec39c73](https://github.com/repentsinner/workbench_shell/commit/ec39c73f723cb12a9675070011efabbae2904531)), closes [#136](https://github.com/repentsinner/workbench_shell/issues/136)

## [0.40.2](https://github.com/repentsinner/workbench_shell/compare/v0.40.1...v0.40.2) (2026-09-17)


### Bug Fixes

* **theme:** refresh bundled themes from VS Code 1.138.0 ([bece823](https://github.com/repentsinner/workbench_shell/commit/bece823b2f369028f4039f536c2f8f2305d96e42))

## [0.40.1](https://github.com/repentsinner/workbench_shell/compare/v0.40.0...v0.40.1) (2026-09-17)


### Bug Fixes

* **button:** pad text buttons 8px horizontally per button.css ([bbbd8da](https://github.com/repentsinner/workbench_shell/commit/bbbd8daadbd3fbde236dd29a85d3a5a5e032ef96))
* **sash:** paint the grip in modernSash.gripForeground ([d3e6ae9](https://github.com/repentsinner/workbench_shell/commit/d3e6ae9ade8d238191856d5839fbedf6ac024caa))
* **status-bar:** inset the rail by statusBar.css's vertical override ([2535ee2](https://github.com/repentsinner/workbench_shell/commit/2535ee26961976a0b396ede58e9e2cde5c340208))
* **theme:** default surface.border to foreground at 15% over the card ([5a1de63](https://github.com/repentsinner/workbench_shell/commit/5a1de6321e64356d5702bbc6843056420cabddf2))
* **typography:** set the badge tier from the pane composite badge ([628a358](https://github.com/repentsinner/workbench_shell/commit/628a3581802efaa95ed14401c8b5a04ff5707045))
* **typography:** set the settings label tier at semibold ([28f400f](https://github.com/repentsinner/workbench_shell/commit/28f400fc56d238c6638c934cde57d4f08a7ab48a))

# [0.40.0](https://github.com/repentsinner/workbench_shell/compare/v0.39.0...v0.40.0) (2026-09-17)


### Bug Fixes

* **editor-tabs:** create the drag-scroll ticker on first use, never in dispose ([c018515](https://github.com/repentsinner/workbench_shell/commit/c018515b0522b46790b05676faafb3fc7b3364ee))
* **editor-tabs:** render VS Code 1.138.0 pill tabs under Modern UI ([14404e6](https://github.com/repentsinner/workbench_shell/commit/14404e6bfcb93fee544c3e02a2aaa673f679774c))


### Features

* **editor-tabs:** scroll an overflowing editor tab strip ([163cfc0](https://github.com/repentsinner/workbench_shell/commit/163cfc0765d44d05564f7a35870f830f216957d7))


### Performance Improvements

* **editor-tabs:** keep one scrollbar hide timer across a run of scrolls ([e660f05](https://github.com/repentsinner/workbench_shell/commit/e660f0517c571fcb031603036720cf54acdc34e8))
* **editor-tabs:** move the scrollbar slider without rebuilding the bar ([815e502](https://github.com/repentsinner/workbench_shell/commit/815e502a776e471345e4e1af535e2fe0544cc926))

# [0.39.0](https://github.com/repentsinner/workbench_shell/compare/v0.38.0...v0.39.0) (2026-09-17)


### Features

* **editor-tabs:** render the connected tab style under Modern UI ([5c61fc7](https://github.com/repentsinner/workbench_shell/commit/5c61fc75d495fa4559b164d0464b94bcadc0e987))
* **editor-tabs:** reorder tabs by dragging them ([508a19e](https://github.com/repentsinner/workbench_shell/commit/508a19eceb865ed04cf3d67d2d89afb7f516145d))


### Performance Improvements

* **editor-tabs:** find the drop slot from the row's child offsets ([67761ec](https://github.com/repentsinner/workbench_shell/commit/67761ecbc898b18dccb2a33ffd2c76f7641a718c))
* **editor-tabs:** isolate strip repaints behind a repaint boundary ([79b6a14](https://github.com/repentsinner/workbench_shell/commit/79b6a14b24da7b2f88e96fdebc54cc0d7497235f))
* **editor-tabs:** paint one strip-level drop bar instead of rebuilding tabs ([21e6932](https://github.com/repentsinner/workbench_shell/commit/21e69322e012bb6960aac871d51d76821d426a75))

# [0.38.0](https://github.com/repentsinner/workbench_shell/compare/v0.37.0...v0.38.0) (2026-09-16)


### Bug Fixes

* **editor-tabs:** reconcile a tab list the host edited in place ([4766f86](https://github.com/repentsinner/workbench_shell/commit/4766f869b5e760d6d5417cf78dbc8051ae3a7677))


### Features

* **editor-tabs:** bind VS Code's editor tab keyboard commands ([2410dac](https://github.com/repentsinner/workbench_shell/commit/2410dac9d919c668ceb3d973eb16a9f3e1c7b4ef))
* **editor-tabs:** own tab order and close through host requests ([9a822c6](https://github.com/repentsinner/workbench_shell/commit/9a822c6f0fe20a06ed6c4c1f5af32bc1f215f093))
* **editor-tabs:** render an editor tab strip over host-supplied editors ([3ebcdb5](https://github.com/repentsinner/workbench_shell/commit/3ebcdb579486f4e9c507dbf74602af8ff15b8556))


### Performance Improvements

* **editor-tabs:** reuse retained tab content while its descriptor is unchanged ([db78510](https://github.com/repentsinner/workbench_shell/commit/db7851034975d773db168eda8367728c5cdf85f3))

# [0.37.0](https://github.com/repentsinner/workbench_shell/compare/v0.36.3...v0.37.0) (2026-09-08)


### Features

* add the split button control ([c64b8ca](https://github.com/repentsinner/workbench_shell/commit/c64b8caff60ad861b63e4acd7e6ef546dd72fea9))
* **example:** demonstrate both split-button tiers ([466f258](https://github.com/repentsinner/workbench_shell/commit/466f258f93ea4adf99b955bfe45907a91c85dd6e))
* **theme:** carry the three missing button.* colours ([947f18e](https://github.com/repentsinner/workbench_shell/commit/947f18e724e916c017ac96220891eaaacc700540))

## [0.36.3](https://github.com/repentsinner/workbench_shell/compare/v0.36.2...v0.36.3) (2026-09-08)


### Bug Fixes

* **theme:** refresh the bundled themes and two registry defaults ([e79c706](https://github.com/repentsinner/workbench_shell/commit/e79c706c7ea6f417ff323d5f155c3b273c6a6513)), closes [#00222c](https://github.com/repentsinner/workbench_shell/issues/00222c) [#000000](https://github.com/repentsinner/workbench_shell/issues/000000) [#616161](https://github.com/repentsinner/workbench_shell/issues/616161)

## [0.36.2](https://github.com/repentsinner/workbench_shell/compare/v0.36.1...v0.36.2) (2026-09-08)


### Bug Fixes

* **chrome:** close three panel and status bar gaps against canon ([983b6a2](https://github.com/repentsinner/workbench_shell/commit/983b6a248d1cc877c98410af475ce7b0119902c1))

## [0.36.1](https://github.com/repentsinner/workbench_shell/compare/v0.36.0...v0.36.1) (2026-09-08)


### Bug Fixes

* **layout:** sit a side bar's sash on the seam it drags ([f9a984e](https://github.com/repentsinner/workbench_shell/commit/f9a984e758550041a22b36babea7886fba8cc63b))

# [0.36.0](https://github.com/repentsinner/workbench_shell/compare/v0.35.0...v0.36.0) (2026-09-08)


### Bug Fixes

* **content:** re-answer the focus ring on each gain of the header's focus ([75d1581](https://github.com/repentsinner/workbench_shell/commit/75d1581a303228d693165dcd18e27d5376ec0200))


### Features

* **content:** ring a pane header for keyboard focus only ([c92e6b9](https://github.com/repentsinner/workbench_shell/commit/c92e6b9763f895207c8c4ddf96c1ff716e576955))
* **layout:** hold the activity bar's zones off the card edges ([b2ece99](https://github.com/repentsinner/workbench_shell/commit/b2ece996994e121a601da05b8777f2595a95ecfa))
* **layout:** tighten the part title band to the treatment's 32px ([95b3516](https://github.com/repentsinner/workbench_shell/commit/95b3516c6d20d5e300c64763e70fd51b51e385ed))
* **notifications:** round the card surfaces at the card tier ([e9ff5d4](https://github.com/repentsinner/workbench_shell/commit/e9ff5d4f8407554e0dba0c006b1aa0310ad14370))
* **status-bar:** inset the rail and round its items as pills ([dd6b777](https://github.com/repentsinner/workbench_shell/commit/dd6b7771e7157824f5da796336571f8b16ce2526))

# [0.35.0](https://github.com/repentsinner/workbench_shell/compare/v0.34.0...v0.35.0) (2026-09-08)


### Features

* **chrome:** render chrome titles in the host's casing ([f4c3a80](https://github.com/repentsinner/workbench_shell/commit/f4c3a806cc03b070fc599f8aea5237415997b88d))
* **layout:** inset part titles at the canon part and label tiers ([aedd6dd](https://github.com/repentsinner/workbench_shell/commit/aedd6dda6a76aebddf70a910e4c1da096c2b6f7d))
* **layout:** mark inter-part sashes with the canon grip ([a5747a7](https://github.com/repentsinner/workbench_shell/commit/a5747a732fe033df9cabd7c5ee3de2af17809d0c))
* **theme:** ground the workbench on the title bar backdrop ([a045f0d](https://github.com/repentsinner/workbench_shell/commit/a045f0dfe6a86d39b4190aa4f1b8b6ddd8f214ab))

# [0.34.0](https://github.com/repentsinner/workbench_shell/compare/v0.33.4...v0.34.0) (2026-09-08)


### Features

* **layout:** gate the Modern UI treatment behind a host flag ([8a89bca](https://github.com/repentsinner/workbench_shell/commit/8a89bcaa8ce123780fd720db3d0dab848b26da15))

## [0.33.4](https://github.com/repentsinner/workbench_shell/compare/v0.33.3...v0.33.4) (2026-09-06)


### Bug Fixes

* **example:** make every select select-only, not a text entry ([2a2af15](https://github.com/repentsinner/workbench_shell/commit/2a2af1550f427956489ec6164f247b88cf5e3564))

## [0.33.3](https://github.com/repentsinner/workbench_shell/compare/v0.33.2...v0.33.3) (2026-09-06)


### Bug Fixes

* **chrome:** drop the status bar's top hairline ([f8d556d](https://github.com/repentsinner/workbench_shell/commit/f8d556d4958cfbc19964a7d59dae3bd90abfae47))
* **layout:** take the editor's height from the band, not its contents ([425c7a3](https://github.com/repentsinner/workbench_shell/commit/425c7a3936716ead954cc6028a1b3f6311d68c1a))

## [0.33.2](https://github.com/repentsinner/workbench_shell/compare/v0.33.1...v0.33.2) (2026-09-06)


### Bug Fixes

* **chrome:** match the pane header to its surface at rest ([cfce2f1](https://github.com/repentsinner/workbench_shell/commit/cfce2f1b8e1698d1bdb72ba6f8ec24f79b4237e3))

## [0.33.1](https://github.com/repentsinner/workbench_shell/compare/v0.33.0...v0.33.1) (2026-09-06)


### Bug Fixes

* **chrome:** size popup menu rows to VS Code's metrics ([c05e623](https://github.com/repentsinner/workbench_shell/commit/c05e623c1b93d0ed751c059c56008c0f6246bb5d))

# [0.33.0](https://github.com/repentsinner/workbench_shell/compare/v0.32.0...v0.33.0) (2026-09-06)


### Features

* **example:** demonstrate the chrome-themed select ([539602c](https://github.com/repentsinner/workbench_shell/commit/539602c9d89a986088cd4e8711486b99e68d9b8c))
* **theme:** add the three missing dropdown.* colors ([4d9693d](https://github.com/repentsinner/workbench_shell/commit/4d9693d5d36872674692aab27112e36c10e5d86e)), closes [#F0F0F0](https://github.com/repentsinner/workbench_shell/issues/F0F0F0) [#CECECE](https://github.com/repentsinner/workbench_shell/issues/CECECE)
* **theming:** bring the menu and select family under the chrome ([7653834](https://github.com/repentsinner/workbench_shell/commit/76538340f8834d0efc4e50fb4cf7d41656dd146a)), closes [#30](https://github.com/repentsinner/workbench_shell/issues/30)
* **theming:** give a host's menu separator the menu hairline ([4013d60](https://github.com/repentsinner/workbench_shell/commit/4013d6006455e5597721edd8e3b67705f7a66b8f))

# [0.32.0](https://github.com/repentsinner/workbench_shell/compare/v0.31.0...v0.32.0) (2026-09-06)


### Bug Fixes

* **layout:** apply simplify-gate findings to the density seam ([530121c](https://github.com/repentsinner/workbench_shell/commit/530121c52e4ac74e4f5f439a8a1de8f8ea6e6ea4))
* **layout:** let the seam's owner draw it in either position ([6a45e85](https://github.com/repentsinner/workbench_shell/commit/6a45e85030659a70be672452ef47b00e586de35e))


### Features

* **example:** add a Density control to the View menu ([dd4fb0d](https://github.com/repentsinner/workbench_shell/commit/dd4fb0df48324c4d3b48a4dbd66d2a865a43f717))
* expose layout density as a host-configurable property ([abaf2a8](https://github.com/repentsinner/workbench_shell/commit/abaf2a87b0fe84fc2f181267271ca1adcec519fd))

# [0.31.0](https://github.com/repentsinner/workbench_shell/compare/v0.30.0...v0.31.0) (2026-09-06)


### Bug Fixes

* **view-pane:** apply simplify-gate findings to the header treatment ([3b54eca](https://github.com/repentsinner/workbench_shell/commit/3b54eca0d2e6c02fd23c38cbd4393754968a04f1))
* **view-pane:** keep the whole header band clickable ([71c5a1f](https://github.com/repentsinner/workbench_shell/commit/71c5a1f02cdb410b785ed6393d93faa59f3a5cda))


### Features

* **view-pane:** adopt VS Code's Modern UI pane header metrics ([24f3626](https://github.com/repentsinner/workbench_shell/commit/24f36263f2127088d48e06bf5ccbc19105120073))

# [0.30.0](https://github.com/repentsinner/workbench_shell/compare/v0.29.0...v0.30.0) (2026-09-06)


### Bug Fixes

* **api:** hide the internal menu style builders from the barrel ([e04b4ee](https://github.com/repentsinner/workbench_shell/commit/e04b4ee63b8f517b3e24581c6963d5316c629940))


### Features

* **theme:** paint popup menus from VS Code's menu.* tokens ([3275f6e](https://github.com/repentsinner/workbench_shell/commit/3275f6e21a99b7f60be3f7bf04e4f1d51a49007a))

# [0.29.0](https://github.com/repentsinner/workbench_shell/compare/v0.28.0...v0.29.0) (2026-09-06)


### Bug Fixes

* **layout:** apply simplify-gate findings to the card treatment ([e02a4c6](https://github.com/repentsinner/workbench_shell/commit/e02a4c6445bee86f8b8fc386ff16be5649285ce1))


### Features

* frame the editor area with a Modern UI hairline border ([ab8342c](https://github.com/repentsinner/workbench_shell/commit/ab8342ce5162fe6af15ea4d920b892327ced2634))
* frame the side bars and bottom panel as Modern UI cards ([560b8d8](https://github.com/repentsinner/workbench_shell/commit/560b8d88153f63a5d213f0483a4f0b9144df387b))
* give the activity bar its Modern UI rail and filled item indicator ([6a193fd](https://github.com/repentsinner/workbench_shell/commit/6a193fdf6cf2c34177584b522cb6377e6ed652e6))

# [0.28.0](https://github.com/repentsinner/workbench_shell/compare/v0.27.0...v0.28.0) (2026-07-10)


### Bug Fixes

* **example:** merge the single-view member and add a multi-pane member ([f3424ce](https://github.com/repentsinner/workbench_shell/commit/f3424ce3728d4e1e003cdeeb4d4d8318afcb7411))


### Features

* replace the secondary side bar's single container with membership tabs ([7359a36](https://github.com/repentsinner/workbench_shell/commit/7359a36bd7bbb491ab6422d48e5ff30ba4aeadd3))

# [0.27.0](https://github.com/repentsinner/workbench_shell/compare/v0.26.0...v0.27.0) (2026-07-02)


### Features

* **view-container:** source the composite title from the spec ([4180181](https://github.com/repentsinner/workbench_shell/commit/418018108bf201eefe923eb8c8d3b5823e427389))

# [0.26.0](https://github.com/repentsinner/workbench_shell/compare/v0.25.0...v0.26.0) (2026-07-02)


### Features

* **example:** persist and restore layout state across restarts ([52ee97d](https://github.com/repentsinner/workbench_shell/commit/52ee97da9a74b74fed43284555a9bda28451a693))
* **layout:** add serializable WorkbenchLayoutState model ([a53c886](https://github.com/repentsinner/workbench_shell/commit/a53c886db344033d2c5afa8adbaa0eb2c696b587))
* **layout:** expose aggregate layout-state seam ([2e1b5cd](https://github.com/repentsinner/workbench_shell/commit/2e1b5cdd755d30c5b397397c7b5461312140c8d6))

# [0.25.0](https://github.com/repentsinner/workbench_shell/compare/v0.24.0...v0.25.0) (2026-07-01)


### Features

* **view-container:** add copyWith to WorkbenchViewContainerSpec and WorkbenchViewDescriptor ([2d53afd](https://github.com/repentsinner/workbench_shell/commit/2d53afdd6be8a7e5d3c827756efc75a83df920cc))

# [0.24.0](https://github.com/repentsinner/workbench_shell/compare/v0.23.0...v0.24.0) (2026-07-01)


### Bug Fixes

* **example:** move file actions to the Folders view, not the Explorer container title ([15b7629](https://github.com/repentsinner/workbench_shell/commit/15b762907d1cfef1fd271b05888ffb30c3551ab7))
* **view-container:** inline Views toggles when they are the overflow's only group ([43761d3](https://github.com/repentsinner/workbench_shell/commit/43761d3280f5da5b119f8b99f5c26238852171b8))


### Features

* **view-container:** add view menuLabel for a distinct Views-menu label ([bd0f9a2](https://github.com/repentsinner/workbench_shell/commit/bd0f9a2c257b0a54fb64aeac184cd5974947c67e))
* **view-container:** Views overflow menu and per-view visibility ([6e65b7b](https://github.com/repentsinner/workbench_shell/commit/6e65b7ba6de5b5583701c4db2f83a20c461e131e))

# [0.23.0](https://github.com/repentsinner/workbench_shell/compare/v0.22.0...v0.23.0) (2026-06-29)


### Bug Fixes

* **example:** nest Align Panel inside Appearance to match canon ([61460a0](https://github.com/repentsinner/workbench_shell/commit/61460a03f79eebac4b0e5afe6f8291aed2fa8333))
* **example:** order Appearance toggles to match canon (Status Bar before Panel) ([4b033a2](https://github.com/repentsinner/workbench_shell/commit/4b033a26f5657a6f3df2a9fd9dc027561292fe49))


### Features

* **example:** rewire View menu to the canon submenu/checkable model ([d626c03](https://github.com/repentsinner/workbench_shell/commit/d626c03bc48d094430d7c33eb72ddb560db8ba42))
* extend View menu to a WorkbenchMenuEntry descriptor tree ([196a9cc](https://github.com/repentsinner/workbench_shell/commit/196a9cc3327373e4c500ba280f6c3d37564e8691))

# [0.22.0](https://github.com/repentsinner/workbench_shell/compare/v0.21.0...v0.22.0) (2026-06-29)


### Features

* **example:** cycle panel alignment from the View menu ([508c0e1](https://github.com/repentsinner/workbench_shell/commit/508c0e1f8ece0d9d01b46bf3dc7b1fcb552bbf41))
* **layout:** align the bottom panel by re-parenting it ([dc189aa](https://github.com/repentsinner/workbench_shell/commit/dc189aaea5a5637c235485ecf7971bb9d67f4a57))

# [0.21.0](https://github.com/repentsinner/workbench_shell/compare/v0.20.0...v0.21.0) (2026-06-29)


### Features

* **layout:** expose status bar visibility as a host property ([beae6e3](https://github.com/repentsinner/workbench_shell/commit/beae6e32e6a873e724f9f3d5d2b3f44cc1c845d2)), closes [#77](https://github.com/repentsinner/workbench_shell/issues/77)

# [0.20.0](https://github.com/repentsinner/workbench_shell/compare/v0.19.0...v0.20.0) (2026-06-29)


### Features

* **layout:** add secondary side bar on the editor's opposite edge ([c270e66](https://github.com/repentsinner/workbench_shell/commit/c270e663cc091372888694f93f973be63e9f9906))
* **layout:** expose primary side bar visibility as a host property ([fb641ca](https://github.com/repentsinner/workbench_shell/commit/fb641ca344e406130ffee3bbe73a30cddbb0aaf7))

# [0.19.0](https://github.com/repentsinner/workbench_shell/compare/v0.18.0...v0.19.0) (2026-06-29)


### Bug Fixes

* **example:** match canon — 'Move Primary Side Bar Right/Left' menu label ([a173f41](https://github.com/repentsinner/workbench_shell/commit/a173f41602a6b486d0a4167231e56590bfe3ce28))
* **layout:** preserve side bar state when moving it across edges ([70ac087](https://github.com/repentsinner/workbench_shell/commit/70ac087006a7af28e7518d8d20d1ff17a4de1b35))


### Features

* **workbench-layout:** primary side bar left/right position ([1f19a44](https://github.com/repentsinner/workbench_shell/commit/1f19a44c3a3ec4a1d264dfaa35e8415699d0ec48))

# [0.18.0](https://github.com/repentsinner/workbench_shell/compare/v0.17.0...v0.18.0) (2026-06-28)


### Features

* **sash:** reset sidebar, panel, and view-pane seams on double-click ([b767863](https://github.com/repentsinner/workbench_shell/commit/b767863b9276d837ce5d715c434e90b0af1fc447))

# [0.17.0](https://github.com/repentsinner/workbench_shell/compare/v0.16.0...v0.17.0) (2026-06-28)


### Features

* **workbench-layout:** own resize geometry, seed-plus-commit ([45b8b8e](https://github.com/repentsinner/workbench_shell/commit/45b8b8e8f70bfebf482b3829f148ba68cdea4256)), closes [#68](https://github.com/repentsinner/workbench_shell/issues/68)

# [0.16.0](https://github.com/repentsinner/workbench_shell/compare/v0.15.0...v0.16.0) (2026-06-28)


### Features

* **workbench-layout:** add Zen and Centered editing modes ([a80f83e](https://github.com/repentsinner/workbench_shell/commit/a80f83ee0289eeaaa3f381bc240054287a25e05c))

# [0.15.0](https://github.com/repentsinner/workbench_shell/compare/v0.14.0...v0.15.0) (2026-06-27)


### Features

* **example:** persist sidebar width and panel height across restarts ([04440a0](https://github.com/repentsinner/workbench_shell/commit/04440a0410a3b9027411fb9f86ae3b43d90038e6))
* **layout:** expose sidebar width and panel height as host-persistable hooks ([c3d1665](https://github.com/repentsinner/workbench_shell/commit/c3d16655d0a3127a26bac89c1e5cd4eda2cfd798))


### Reverts

* **example:** drop disk persistence; keep layout hooks in-memory ([171cb00](https://github.com/repentsinner/workbench_shell/commit/171cb00540f0a5fd1e3191c01af525091bf3b580))

# [0.14.0](https://github.com/repentsinner/workbench_shell/compare/v0.13.0...v0.14.0) (2026-06-18)


### Features

* **view-pane:** add per-pane maximumBodySize with canon clamp ([31e33ed](https://github.com/repentsinner/workbench_shell/commit/31e33ed5776d6f2fcfd8ba7a5ca724d313563f99))

# [0.13.0](https://github.com/repentsinner/workbench_shell/compare/v0.12.1...v0.13.0) (2026-06-17)


### Bug Fixes

* **view-pane:** keep header focus across the collapse reparent ([a857648](https://github.com/repentsinner/workbench_shell/commit/a857648fe5fd4a6289e4ed80ed703bfee36cbe8d))


### Features

* **view-pane:** clear the header focus ring on a tap outside ([1a43daf](https://github.com/repentsinner/workbench_shell/commit/1a43dafd5d50fa81bde34b93b8d95a6ab6294434))
* **view-pane:** focusable header with focus ring and per-pane keys ([b1c047c](https://github.com/repentsinner/workbench_shell/commit/b1c047c793525c872b311040670a88e7bded60ad))
* **view-stack:** up/down focus traversal between pane headers ([c30de5c](https://github.com/repentsinner/workbench_shell/commit/c30de5c162cae51f1fa0cd3b7ad436ec635260e3))

## [0.12.1](https://github.com/repentsinner/workbench_shell/compare/v0.12.0...v0.12.1) (2026-06-17)


### Bug Fixes

* **view-stack:** model sash sizes as proportional weights that always fill ([ecdd4a3](https://github.com/repentsinner/workbench_shell/commit/ecdd4a3a47b98e155d2b79bccced2dd8059f840b))

# [0.12.0](https://github.com/repentsinner/workbench_shell/compare/v0.11.0...v0.12.0) (2026-06-17)


### Features

* **view-container:** host-persistable sash sizing via sizes/onSizesChanged ([28c669d](https://github.com/repentsinner/workbench_shell/commit/28c669d9bd76b6c9f19a20846d2a7e0c321c8e00))
* **view-container:** retain opened containers across activity-bar switches ([1a4050f](https://github.com/repentsinner/workbench_shell/commit/1a4050f20fe822a898026beab67cb1bc7fa33077))

# [0.11.0](https://github.com/repentsinner/workbench_shell/compare/v0.10.0...v0.11.0) (2026-06-17)


### Features

* reorder view panes by dragging the header ([5187d55](https://github.com/repentsinner/workbench_shell/commit/5187d55abc8ff249d17c0456a362f69fb3311de9))

# [0.10.0](https://github.com/repentsinner/workbench_shell/compare/v0.9.0...v0.10.0) (2026-06-16)


### Bug Fixes

* **sash:** panel sash renders full width, not half ([9c56462](https://github.com/repentsinner/workbench_shell/commit/9c564622ab904b6fb480e51b263b79d92c68ce69))
* **sash:** sidebar sash is transparent at rest, matching canon ([f51ec1a](https://github.com/repentsinner/workbench_shell/commit/f51ec1a995e6e7f24975747997eb2d9b6ecbf91d))


### Features

* **sash:** canonical sash.hoverBorder token, centered band, owned size ([2e9f4e6](https://github.com/repentsinner/workbench_shell/commit/2e9f4e6c998527247a153d0a7a7943aff3c586a3))
* **sash:** migrate view-pane sash to WorkbenchSash; add hover/drag highlight ([701b8cd](https://github.com/repentsinner/workbench_shell/commit/701b8cdd841b8dc1d2a913486e5524d1967a39ec))

# [0.9.0](https://github.com/repentsinner/workbench_shell/compare/v0.8.2...v0.9.0) (2026-06-16)


### Bug Fixes

* **view-stack:** anchor sash drag to absolute pointer position ([6161292](https://github.com/repentsinner/workbench_shell/commit/6161292cec5b3fbad32ddd5455ec05d1a7f45a53))


### Features

* **layout:** share a canonical sash for sidebar and panel resize ([d0f7e40](https://github.com/repentsinner/workbench_shell/commit/d0f7e4027a3c25a2f42aaa8ce21ab0f8506c987d))
* **view-stack:** directional sash cursor at clamp limits ([434cd7b](https://github.com/repentsinner/workbench_shell/commit/434cd7b87dbfd70bdc29ba4ef1b19500b04e4d1e))
* **view-stack:** drag the sash to resize adjacent panes ([99b518c](https://github.com/repentsinner/workbench_shell/commit/99b518ca3aa4d792d98ac62a13e32ebd1c3b81cc))

## [0.8.2](https://github.com/repentsinner/workbench_shell/compare/v0.8.1...v0.8.2) (2026-06-16)


### Bug Fixes

* **view-stack:** lay the view stack out as a fixed-height splitview ([453584a](https://github.com/repentsinner/workbench_shell/commit/453584a4b616212eae4f9e4b8a76ecd50bfdc823))

## [0.8.1](https://github.com/repentsinner/workbench_shell/compare/v0.8.0...v0.8.1) (2026-06-16)


### Bug Fixes

* **view-stack:** reserve twisty space so non-collapsible titles align ([919094f](https://github.com/repentsinner/workbench_shell/commit/919094fc2ad3dc4991d8732584497531d58fcb04))

# [0.8.0](https://github.com/repentsinner/workbench_shell/compare/v0.7.0...v0.8.0) (2026-06-16)


### Bug Fixes

* **example:** tighten Explorer body padding to canon density ([1da67b6](https://github.com/repentsinner/workbench_shell/commit/1da67b6f3febd2f21b4023592974a81aec3b23e9))
* **view-stack:** omit first-pane top rule, flush body under header ([39a600e](https://github.com/repentsinner/workbench_shell/commit/39a600ea0edb1aa7039da9b991d923ecef647b7c))


### Features

* **layout:** invert sidebar to typed view descriptors and retire host collapsible flag ([10f7347](https://github.com/repentsinner/workbench_shell/commit/10f7347e1e1c3b8416761546059ab87fa3b44811))
* **view-stack:** add WorkbenchViewContainer with container-derived collapsibility ([76a838b](https://github.com/repentsinner/workbench_shell/commit/76a838b2d9e52052c4bd01e2405e5c90c3b25d07))

# [0.7.0](https://github.com/repentsinner/workbench_shell/compare/v0.6.1...v0.7.0) (2026-06-16)


### Features

* render section-header band and rule on view-pane headers ([e705bfa](https://github.com/repentsinner/workbench_shell/commit/e705bfadb3f0a58ec93b2994afc6d0a35a452b04))

## [0.6.1](https://github.com/repentsinner/workbench_shell/compare/v0.6.0...v0.6.1) (2026-06-16)


### Bug Fixes

* **example:** route view-pane header actions through NotificationService ([e5aed8a](https://github.com/repentsinner/workbench_shell/commit/e5aed8a942f1e2ec8c3ad4a6d0be883af2d444bf)), closes [#35](https://github.com/repentsinner/workbench_shell/issues/35)

# [0.6.0](https://github.com/repentsinner/workbench_shell/compare/v0.5.0...v0.6.0) (2026-06-15)


### Features

* add hover-revealed header actions to WorkbenchViewPane ([117e15d](https://github.com/repentsinner/workbench_shell/commit/117e15d98d7d5c5b481c98522483d1bbc6eb0fc7))

# [0.5.0](https://github.com/repentsinner/workbench_shell/compare/v0.4.0...v0.5.0) (2026-06-15)


### Features

* add opt-in collapse to WorkbenchViewPane ([9710d60](https://github.com/repentsinner/workbench_shell/commit/9710d60e5d6298435324e28f41e3d937080fb446))

# [0.4.0](https://github.com/repentsinner/workbench_shell/compare/v0.3.0...v0.4.0) (2026-06-15)


### Features

* rename WorkbenchSection to WorkbenchViewPane ([15e36a3](https://github.com/repentsinner/workbench_shell/commit/15e36a3802d9cf9f48cb2b8b78d2cce404e3df4b))

# [0.3.0](https://github.com/repentsinner/workbench_shell/compare/v0.2.1...v0.3.0) (2026-06-13)


### Features

* remove the UI extension-slot API ([8e63893](https://github.com/repentsinner/workbench_shell/commit/8e63893d46b61c05c55be36e633a1882c954f9f9))

## [0.2.1](https://github.com/repentsinner/workbench_shell/compare/v0.2.0...v0.2.1) (2026-06-12)


### Bug Fixes

* exclude repo tooling from the pub archive ([20ecf00](https://github.com/repentsinner/workbench_shell/commit/20ecf00c0d21cf012aaecea8cdbd2e4c0a4708f9))

# [0.2.0](https://github.com/repentsinner/workbench_shell/compare/v0.1.0...v0.2.0) (2026-06-12)


### Bug Fixes

* add value equality to WorkbenchTheme ([aae8f99](https://github.com/repentsinner/workbench_shell/commit/aae8f99f22ab20c99abee57f0c92e7f6b49e67dc))
* keep tabbed panel active tab aligned across tab-list reshape ([798b824](https://github.com/repentsinner/workbench_shell/commit/798b824e9dfffbcde69556e250f1533915bba83f))
* **layout:** align layout constants to VS Code canon (SPEC §8.1) ([c31fca2](https://github.com/repentsinner/workbench_shell/commit/c31fca2fa232ee266163b14cf09ff2b7cd0e2d9b))
* parse malformed theme JSON without crashing ([b3cb579](https://github.com/repentsinner/workbench_shell/commit/b3cb579691e6b2377f203d6c8e8a55a79ef7e6f8))
* re-state .gitignore artifact exclusions in .pubignore ([5646fc9](https://github.com/repentsinner/workbench_shell/commit/5646fc9cacddd752c3bb68f374bfe3f61361f330))
* support out-of-order disposal of theme controllers ([f4a2e64](https://github.com/repentsinner/workbench_shell/commit/f4a2e64b8f2228e23ea7c2e5934c7ed1bd8e6ec5))


### Features

* **theming:** theme bare IconButton under chrome via iconForeground ([b02761e](https://github.com/repentsinner/workbench_shell/commit/b02761e21b8bdc970237e82165fd886ba3d188d4)), closes [#C5C5C5](https://github.com/repentsinner/workbench_shell/issues/C5C5C5) [#424242](https://github.com/repentsinner/workbench_shell/issues/424242) [#9](https://github.com/repentsinner/workbench_shell/issues/9)


### Performance Improvements

* cache unmodifiable notifications view ([5e860a4](https://github.com/repentsinner/workbench_shell/commit/5e860a40d5fb7545f624f5cca293d653ebc413fc))
* partition activity bar items once instead of per build ([1d26b1b](https://github.com/repentsinner/workbench_shell/commit/1d26b1b0143cdd8e2f3a075cf3bbd8414e84f177))

# 0.1.0 (2026-06-10)

Initial release.

### Added

- VS Code-style workbench chrome: activity bar, sidebar, editor area,
  tabbed bottom panel, status bar, and menu bar.
- Structural content primitives: section, subsection, card, toggle card,
  and empty state.
- Theming: `WorkbenchTheme` (a Material `ThemeExtension`),
  `WorkbenchThemeController`, and `TokenTheme`, built from bundled VS Code
  color-theme JSON. `applyWorkbenchChrome(base, chrome)` composes the
  chrome's Material theming onto a host's base `ThemeData` in one call
  (SPEC §spec:chrome-material-theming). Per-host `chromeFontFamily`, `editorFontFamily`, and
  `editorFontSize` overrides; editor-derived surfaces (log lines, tabular
  values) share a single monospace style (SPEC §spec:editor-derived-surfaces).
- Intent-driven actions: `ToggleBottomPanelIntent` with Cmd+J / Ctrl+J
  defaults; `WorkbenchViewMenuTab` carries an arbitrary `Intent` dispatched
  through `Actions`.
- Notification center: `NotificationService`, `NotificationHost`, and
  `NotificationProgressController` for stacked toast cards (SPEC §spec:notification-center).
- `WorkbenchLayoutConstants` layout tokens and host-registered extension
  slots (`SlotRegistry`, `SidebarSlot`).
