# Changelog

All notable changes to Dealr will be documented in this file.

## 2026-01-27

### Added
- Toggle options for Value and Session stats display in floating frame
  - Individually show/hide Value and Session currency counters
  - Header becomes transparent when both stats are hidden
- Dynamic header layout that adapts to narrow column widths
  - Text automatically stacks vertically when space is tight
  - Prevents text overlap on smaller displays
- Scrollable display settings panel in Whitelist tab for better layout management
- TSM-themed scrollbar styling for all scrollable elements

### Changed
- Floating frame column range expanded from 1-8 to 6-12 for better spacing control
- Default column setting increased to 6 for improved visibility
- Unlock Display highlight border styling updated to match project theme
  - Uses purple accent color (rgb(124, 77, 255))
  - Increased opacity for better visibility
  - Now dynamically sizes to reflect current row/column configuration
- Highlight border now shows correct preview size even with zero items selected
- Improved whitelist display settings spacing to prevent cutoff

## [1.0.0] - 2026-01-27

### Added
- Initial release of Dealr
- Core auto-sell functionality for whitelisted items
- Alt+click items in bags to add/remove from whitelist
- Auto-sell gray (junk) items option
- Quiet mode to suppress chat messages
- Modern settings window with tabbed interface (General, Whitelist, About)
- Floating whitelist display frame showing all marked items
- Customizable floating frame settings:
  - Icon size adjustment (16-64px)
  - Configurable grid layout (columns and rows)
  - Draggable and lockable positioning
  - Hide in combat option
- Alt+click icons in floating frame to remove items
- TradeSkillMaster integration:
  - Price checking before vendoring items
  - Configurable AH value threshold (100%-300%)
  - Warnings when items are worth more on Auction House
- Draggable minimap button for quick access
- Slash commands: `/dealr`, `/dlr`, `/dlr on`, `/dlr off`, `/dlr status`
- ESC key support to close settings window
- Custom UI styling with purple accent theme (rgb(124, 77, 255))
- Per-character saved variables via SavedVariables

### Technical Details
- Interface version: 120000 (WoW 12.0.0 / Midnight)
- SavedVariables: DealrDB
- Files: Core.lua, UI.lua, FloatingWhitelist.lua
- Custom flat UI components (checkboxes, buttons, sliders, dropdowns)
- Scrollable item list in whitelist view
- Real-time settings updates without UI reload

---

## Future Plans

### Planned Features
- Item search/filter in whitelist view
- Sell statistics and earnings tracker
- Additional TSM integration options
- Custom item categories/groups

---

**Note:** This changelog follows [Keep a Changelog](https://keepachangelog.com/) formatting principles.
