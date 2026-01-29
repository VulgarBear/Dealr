# Changelog

All notable changes to Dealr will be documented in this file.

## Jan 29, 2026 (Code Refactoring)

### Code Optimization
- **Major Code Refactoring**
  - Created Utils.lua module with shared utility functions
  - Created UIUtils.lua module with shared UI styling components
  - Reduced code duplication by ~30% through centralized functions
  - Implemented event dispatcher pattern in Core.lua for cleaner event handling
  - Extracted common item validation, bag scanning, and formatting functions
  - Centralized sell decision logic into single source of truth (Utils.ShouldSellItem)
  - Simplified FloatingWhitelist.lua using shared bag scanning utilities
  - Improved code maintainability and readability

### Technical Improvements
- Consolidated FormatCoins function (single implementation in Utils)
- Unified item utility functions (IsEquippable, IsOneTimeUse, IsVendorSellable)
- Created reusable bag scanning function (Utils.ScanBags)
- Extracted TSM integration functions to Utils module
- Standardized UI component styling (checkboxes, buttons, editboxes, scrollbars)
- Reduced overall line count while maintaining all functionality
- Better separation of concerns with modular architecture

### Performance
- Cached WoW API functions in Utils for faster access
- Optimized bag scanning with filter functions
- Reduced redundant item info lookups

### Developer Benefits
- Easier to add new features with centralized utilities
- Less risk of bugs from duplicated code
- Clearer code organization with dedicated modules
- Single source of truth for sell logic and formatting

## Jan 27, 2026 (Latest)

### Added
- Item Protection System
  - Equipment detection automatically marks weapons and armor as one-time sells
  - Recipe detection for patterns and formulas
  - One-time protection for containers, gems, tradeskill items, and item enhancements
  - Gold tint visual indicator on protected items in the floating display
  - Items automatically removed from the whitelist after first sale to prevent accidental reselling
- Buyback Detection System
  - Real-time detection when you buy back items from vendors
  - Session total instantly updates when you purchase back sold items
  - Only tracks items the addon actually sold (won't deduct manual sales)
  - Works seamlessly across multiple vendor sessions without closing the addon
- Session Management
  - Reset Session button added to floating display (refresh icon)
  - Reset Session button added to settings window header
  - Both buttons reset session gold total to zero for a fresh start

### Fixed
- Item pricing now uses the most reliable method for accurate sell prices
- Buyback detection properly handles multiple items with different prices
- Session tracking persists correctly across vendor window close and reopen

## Jan 27, 2026

### Added
- Stats Display Options
  - Show or hide your total gold value
  - Show or hide your session earnings
  - Display adapts to save space when stats are hidden
- Better Layout for Small Screens
  - Text automatically rearranges on narrow displays
  - Prevents text from overlapping
- Improved Settings Organization
  - Better organized Whitelist settings panel
  - Cleaner scrollbar design

### Changed
- Item grid now shows 6-12 columns instead of 1-8 (more control over spacing)
- Items display larger by default for better visibility
- Better visual styling for the display frame unlock button
- Grid layout preview is more accurate

## Jan 27, 2026

### Added
- **Core Features**
  - Automatically sell items on your whitelist to any vendor
  - Alt+click items in your bags to mark them for auto-sell
  - Sell gray (junk) quality items option
  - Option to hide chat messages while selling
- **Settings Window**
  - Easy-to-use settings with tabs (General, Whitelist, About)
  - Open with `/dealr` command
- **Floating Display Window**
  - See all your marked items at a glance
  - Alt+click items in the display to remove them
  - Customize item icon size (small to large)
  - Arrange items in any grid layout
  - Move the window around or lock it in place
  - Auto-hide while in combat (optional)
- **Price Protection**
  - Check Auction House prices before selling
  - Get warnings if items are worth more on the AH
- **Quick Access**
  - Minimap button for easy access
  - Close settings window with ESC key
- **Other**
  - Clean purple-themed user interface
  - Slash commands: `/dealr`, `/dlr`, `/dlr on`, `/dlr off`, `/dlr status`

---

## Future Plans

### Planned Features
- Search and filter items in your whitelist
- Earnings statistics and history tracking
- Custom item groups and categories
