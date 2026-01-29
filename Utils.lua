-- Utils.lua - Shared utility functions for Dealr
-- This module contains reusable functions to reduce code duplication

local Dealr = Dealr or {}
Dealr.Utils = {}

-- Cache WoW API functions for performance
local GetItemInfo = GetItemInfo
local C_Item = C_Item
local C_Container = C_Container
local math_floor = math.floor

-- ============================================================================
-- CONSTANTS
-- ============================================================================

Dealr.Utils.MAX_EQUIPPED_BAGS = NUM_TOTAL_EQUIPPED_BAG_SLOTS or 5

-- Theme colors (used across UI files)
Dealr.Utils.Colors = {
    ACCENT_R = 0.486,
    ACCENT_G = 0.302,
    ACCENT_B = 1.0,
    CHECK_BG = {0.12, 0.12, 0.15, 1},
    CHECK_BG_HOVER = {0.16, 0.16, 0.2, 1},
    BUTTON_BG = {0.18, 0.18, 0.22, 1},
    BUTTON_BG_HOVER = {0.486, 0.302, 1.0, 1},
    BUTTON_TEXT = {0.95, 0.95, 0.98, 1}
}

-- ============================================================================
-- FORMATTING UTILITIES
-- ============================================================================

-- Format copper amount into readable gold/silver/copper string
function Dealr.Utils.FormatCoins(copper)
    local gold = math_floor(copper / 10000)
    local silver = math_floor((copper % 10000) / 100)
    local copperOnly = copper % 100
    local gTag = "|cFFFFD700g|r"
    local sTag = "s"
    local cTag = "|cFFB87333c|r"

    if gold > 0 then
        return string.format("%d%s %d%s %d%s", gold, gTag, silver, sTag, copperOnly, cTag)
    elseif silver > 0 then
        return string.format("%d%s %d%s", silver, sTag, copperOnly, cTag)
    else
        return string.format("%d%s", copperOnly, cTag)
    end
end

-- ============================================================================
-- ITEM UTILITIES
-- ============================================================================

-- Check if an item is equippable (weapon or armor)
function Dealr.Utils.IsEquippable(itemID)
    if not itemID then return false end
    local _, _, _, _, _, itemType = C_Item.GetItemInfoInstant(itemID)
    return itemType == 2 or itemType == 4 -- Weapon (2) or Armor (4)
end

-- Check if an item is one-time use (recipe, pattern, bags, gems, etc)
function Dealr.Utils.IsOneTimeUse(itemID)
    if not itemID then return false end
    
    -- Try GetItemInfo first for more reliable subtype data
    local _, _, _, _, _, itemType, itemSubType = GetItemInfo(itemID)
    
    -- Fallback to GetItemInfoInstant if item isn't cached
    if not itemType then
        _, _, _, _, _, itemType, itemSubType = C_Item.GetItemInfoInstant(itemID)
    end
    
    if not itemType then return false end
    
    -- For Tradeskill items (type 7), exclude reagents (subtype 5 and 8)
    if itemType == 7 then
        -- Subtypes: 1=Parts, 4=Jewelcrafting, 5=Cloth, 6=Leather, 7=Metal & Stone, 8=Cooking, 9=Herb, 10=Elemental, 11=Other, 12=Enchanting, 16=Inscription
        -- Only recipes/patterns are one-time: subtype 1 (Parts/Devices) often contains recipes
        -- For safety, treat all tradeskill items as non-one-time unless they're clearly recipes
        return false  -- Treat all tradeskill items as normal (not one-time)
    end
    
    -- Recipe (9) is the actual recipe item type, not tradeskill
    -- Container (1), Gem (3), Item Enhancement (8), Recipe (9), Glyph (16)
    return itemType == 1 or itemType == 3 or itemType == 8 or itemType == 9 or itemType == 16
end

-- Check if an item is protected (one-time type that's already been sold)
function Dealr.Utils.IsItemProtected(itemID)
    if not itemID then return false end
    local isOneTimeType = Dealr.Utils.IsEquippable(itemID) or Dealr.Utils.IsOneTimeUse(itemID)
    if not isOneTimeType then return false end
    return DealrDB.soldOnceItems and DealrDB.soldOnceItems[itemID] ~= nil
end

-- Check if an item can be sold to vendors
function Dealr.Utils.IsVendorSellable(itemID, bagID, slotID)
    if not itemID then return false, "unknown item" end

    -- Check container info first (most reliable)
    if bagID and slotID then
        local info = C_Container.GetContainerItemInfo(bagID, slotID)
        if info and info.hasNoValue then
            return false, "no vendor value"
        end
    end

    -- Fallback to item sell price
    local sellPrice = select(11, C_Item.GetItemInfo(itemID))
    if sellPrice then
        return sellPrice > 0, sellPrice == 0 and "no vendor value" or nil
    end

    return true -- Allow if data not yet available
end

-- Get item sell price with multiple fallback methods
function Dealr.Utils.GetItemSellPrice(itemID, itemLink)
    local sellPrice = nil

    -- Try from item link first
    if itemLink then
        sellPrice = select(11, GetItemInfo(itemLink))
    end

    -- Fallback to item ID
    if not sellPrice then
        sellPrice = select(11, C_Item.GetItemInfo(itemID))
    end

    return sellPrice
end

-- ============================================================================
-- SETTINGS UTILITIES
-- ============================================================================

-- Get a setting value with default fallback
function Dealr.Utils.GetSetting(key, default)
    local value = DealrDB[key]
    return value ~= nil and value or default
end

-- Get a nested setting from floatingWhitelist
function Dealr.Utils.GetFloatingSetting(key, default)
    if not DealrDB.floatingWhitelist then return default end
    local value = DealrDB.floatingWhitelist[key]
    return value ~= nil and value or default
end

-- Set a setting value
function Dealr.Utils.SetSetting(key, value)
    DealrDB[key] = value
end

-- ============================================================================
-- BAG SCANNING UTILITIES
-- ============================================================================

-- Scan all bags with a filter function
-- filterFunc receives (itemID, itemInfo, bagID, slotID) and returns true to include item
function Dealr.Utils.ScanBags(filterFunc)
    local results = {}

    for bag = 0, Dealr.Utils.MAX_EQUIPPED_BAGS do
        local numSlots = C_Container.GetContainerNumSlots(bag)
        for slot = 1, numSlots do
            local itemInfo = C_Container.GetContainerItemInfo(bag, slot)
            if itemInfo and itemInfo.itemID then
                if not filterFunc or filterFunc(itemInfo.itemID, itemInfo, bag, slot) then
                    table.insert(results, {
                        bag = bag,
                        slot = slot,
                        itemID = itemInfo.itemID,
                        itemLink = itemInfo.hyperlink,
                        stackCount = itemInfo.stackCount or 1,
                        itemInfo = itemInfo
                    })
                end
            end
        end
    end

    return results
end

-- Calculate total vendor value of items in bags matching filter
function Dealr.Utils.CalculateBagValue(filterFunc)
    local total = 0
    local items = Dealr.Utils.ScanBags(filterFunc)

    for _, item in ipairs(items) do
        local sellPrice = Dealr.Utils.GetItemSellPrice(item.itemID, item.itemLink)
        if sellPrice and sellPrice > 0 then
            total = total + (sellPrice * item.stackCount)
        end
    end

    return total
end

-- ============================================================================
-- SELL DECISION LOGIC (Single source of truth)
-- ============================================================================

-- Centralized function to determine if item should be sold
function Dealr.Utils.ShouldSellItem(itemID, itemQuality)
    -- Check if in auto-sell list
    if DealrDB.autoSellItems and DealrDB.autoSellItems[itemID] then
        -- Skip if protected (one-time item already sold)
        if Dealr.Utils.IsItemProtected(itemID) then
            return false, "already sold (protected)"
        end
        return true, "whitelisted"
    end

    -- Check if one-time sell list
    if DealrDB.onceOnlySellItems and DealrDB.onceOnlySellItems[itemID] then
        -- Skip if already sold
        if DealrDB.soldOnceItems and DealrDB.soldOnceItems[itemID] then
            return false, "already sold once"
        end
        return true, "one-time sell"
    end

    -- Check if gray quality and sell gray enabled
    if DealrDB.sellGray and itemQuality == 0 then
        return true, "gray quality"
    end

    return false, "not marked for sale"
end

-- ============================================================================
-- TSM INTEGRATION
-- ============================================================================

-- Check if TradeSkillMaster is available
function Dealr.Utils.IsTSMAvailable()
    return TSM_API ~= nil
end

-- Get TSM market value for an item
function Dealr.Utils.GetTSMMarketValue(itemString)
    if not Dealr.Utils.IsTSMAvailable() then return nil end

    local sources = {"DBMarket", "DBMinBuyout", "DBHistorical", "DBRecent"}
    for _, source in ipairs(sources) do
        local value = TSM_API.GetCustomPriceValue(source, itemString)
        if value and value > 0 then
            return value
        end
    end

    return nil
end

-- ============================================================================
-- DEEP COPY UTILITY
-- ============================================================================

-- Deep copy a table
function Dealr.Utils.DeepCopy(orig)
    local copy
    if type(orig) == 'table' then
        copy = {}
        for k, v in next, orig, nil do
            copy[Dealr.Utils.DeepCopy(k)] = Dealr.Utils.DeepCopy(v)
        end
    else
        copy = orig
    end
    return copy
end

-- Make utilities accessible from main namespace
Dealr.FormatCoins = Dealr.Utils.FormatCoins
