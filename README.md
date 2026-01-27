# Dealr

**Dealr** is a World of Warcraft addon that automatically sells selected items and junk when you visit a vendor. Mark items for auto-sell with a simple Alt+click, and never worry about accidentally keeping trash items again.

## Features

### Core Functionality
- **Auto-Sell Whitelisted Items** - Alt+click any item in your bags to mark it for automatic selling
- **Auto-Sell Junk** - Automatically sells all gray (poor quality) items
- **Smart Selling** - Only sells items when you open a vendor window
- **Quiet Mode** - Optional suppression of all chat messages for a cleaner experience

### Visual Display
- **Floating Whitelist Frame** - Shows all whitelisted items in a customizable icon grid
- **Fully Customizable** - Adjust icon size, columns, rows, and position
- **Combat Awareness** - Optionally hide the frame during combat
- **Interactive Icons** - Alt+click icons in the floating frame to remove items from the list
- **Lock/Unlock** - Lock the frame in place or unlock to reposition

### TradeSkillMaster Integration
- **TSM Price Checking** - Warns you before vendoring items worth more on the Auction House
- **Configurable Threshold** - Set a custom percentage threshold (100%-300%) for AH value warnings
- **Optional** - Works great with or without TSM installed

### User Interface
- **Modern Settings Window** - Clean, intuitive interface with multiple categories
- **Minimap Button** - Quick access to settings with a draggable minimap button
- **In-Game Configuration** - All settings accessible without reloading

## Installation

1. Download the latest release
2. Extract the `Dealr` folder into your `World of Warcraft\_retail_\Interface\AddOns\` directory
3. Restart World of Warcraft or reload your UI (`/reload`)
4. Click the minimap button or type `/dealr` to open settings

## Usage

### Basic Usage
1. **Enable the addon** - Open settings and ensure "Enable Dealr" is checked
2. **Mark items for auto-sell** - Alt+click any item in your bags to add it to the whitelist
3. **Visit a vendor** - Your marked items (and junk, if enabled) will automatically sell

### Floating Display
- Enable the floating display in **Settings > Whitelist > Display**
- Unlock the frame to reposition it anywhere on your screen
- Customize icon size, grid layout (columns/rows)
- Alt+click icons in the floating frame to remove items from the whitelist

### Commands
- `/dealr` or `/dlr` - Open settings window
- `/dlr on` - Enable auto-selling
- `/dlr off` - Disable auto-selling
- `/dlr status` - Show current addon status

## Configuration

Access all settings through the settings window (`/dealr`):

### General Settings
- **Enable Dealr** - Master on/off switch
- **Sell junk** - Auto-sell all gray (poor quality) items
- **Quiet mode** - Suppress chat messages
- **TSM Integration** - Enable price checking with TradeSkillMaster
- **AH Value Threshold** - Set the percentage threshold for TSM warnings (100%-300%)

### Whitelist Settings
- **Enable Display Frame** - Show/hide the floating whitelist display
- **Unlock Display** - Allow repositioning of the floating frame
- **Hide in Combat** - Automatically hide the frame during combat
- **Icon Size** - Adjust icon size (16-64px)
- **Columns** - Set number of columns (1-8)
- **Rows** - Set number of rows (1-8)

## Known Issues

- Items must be fully loaded before they can be marked (wait for item tooltips to appear)
- TSM integration requires TradeSkillMaster to be installed and loaded

## Feedback & Support

Found a bug or have a feature request? Please report it on the project's issue tracker.

## Credits

**Author:** VulgarBear
**Version:** 1.0.0

## License

All rights reserved. This addon is provided as-is for personal use in World of Warcraft.
