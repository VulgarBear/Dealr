-- Core.lua - Main addon functionality
local addonName = "Dealr"

-- Create global namespace for the addon
Dealr = Dealr or {}
local Dealr = Dealr

-- Import utilities (safe access)
local Utils = Dealr.Utils or {}
local MAX_EQUIPPED_BAGS = NUM_TOTAL_EQUIPPED_BAG_SLOTS or 5

-- Version from TOC file
Dealr.Version = C_AddOns.GetAddOnMetadata(addonName, "Version") or GetAddOnMetadata(addonName, "Version") or "1.0.1"

-- Initialize saved variables with defaults (will be overridden by SavedVariables system)
DealrDB = DealrDB or {
    enabled = true,
    sellGray = true,
    autoSellItems = {}, -- Table of item IDs to auto-sell
    onceOnlySellItems = {}, -- Table of item IDs to sell once then never again (equipment, recipes, etc)
    soldOnceItems = {}, -- Track items that have been sold once (itemID = timestamp)
    sessionTotalGold = 0,  -- Cumulative gold earned this session
    lastSessionTime = 0,  -- Server time of last session for detecting new logins
    tsmCheckEnabled = true,  -- Check TSM prices before selling
    tsmThresholdPercent = 120,  -- Warn if AH value is 120%+ of vendor price
    floatingWhitelist = {
        enabled = true,
        locked = false,
        hideInCombat = true,
        iconSize = 32,
        columns = 6,
        rows = 4,
        showValue = true,
        showSession = true,
        x = 100,
        y = 100
    }
}

-- Create main frame for event handling
local frame = CreateFrame("Frame")

-- Variables to track sales
local totalSold = 0
local totalValue = 0
local sessionSoldValue = 0  -- Track total value of items sold this session
local merchantMoneyStart = 0  -- Track money when merchant opens
local isMerchantOpen = false
local lastMoney = 0  -- Track last known money for buyback detection
local soldPricesThisSession = {}  -- Track each individual sale price: { 21000 (copper), 42750, ... }

-- Function to print messages to chat
function Dealr:Print(msg)
    if not DealrDB.quietMode then
        print("|cFF7C4DFF[Dealr]|r " .. msg)
    end
end

-- Function to print warnings (always shown, even in quiet mode)
function Dealr:PrintWarning(msg)
    print("|cFF7C4DFF[Dealr]|r |cFFFFAA00Warning:|r " .. msg)
end

-- Function to print errors (always shown, even in quiet mode)
function Dealr:PrintError(msg)
    print("|cFF7C4DFF[Dealr]|r |cFFFF0000Error:|r " .. msg)
end

-- Function to print setting changes (always shown, even in quiet mode)
function Dealr:PrintSetting(msg)
    print("|cFF7C4DFF[Dealr]|r " .. msg)
end

-- Get session total gold earned
function Dealr:GetSessionTotal()
    return DealrDB.sessionTotalGold or 0
end

-- Use FormatCoins from Utils with fallback
local function FormatCoins(amount)
    if Utils and Utils.FormatCoins then
        return Utils.FormatCoins(amount)
    else
        -- Fallback: basic coin formatting
        if not amount or amount == 0 then return "0c" end

        local gold = math.floor(amount / 10000)
        local silver = math.floor((amount % 10000) / 100)
        local copper = amount % 100

        local result = ""
        if gold > 0 then
            result = result .. gold .. "g"
        end
        if silver > 0 then
            result = result .. (gold > 0 and " " or "") .. silver .. "s"
        end
        if copper > 0 or result == "" then
            result = result .. ((gold > 0 or silver > 0) and " " or "") .. copper .. "c"
        end

        return result
    end
end

-- Use item utility functions from Utils (with fallbacks)
function Dealr:IsEquippable(itemID)
    if Utils and Utils.IsEquippable then
        return Utils.IsEquippable(itemID)
    end
    -- Fallback implementation
    if not itemID then return false end
    local _, _, _, _, _, itemType = C_Item.GetItemInfoInstant(itemID)
    return itemType == 2 or itemType == 4
end

function Dealr:IsOneTimeUse(itemID)
    if Utils and Utils.IsOneTimeUse then
        return Utils.IsOneTimeUse(itemID)
    end
    -- Fallback implementation
    if not itemID then return false end
    
    -- Try GetItemInfo first for more reliable subtype data
    local _, _, _, _, _, itemType, itemSubType = GetItemInfo(itemID)
    
    -- Fallback to GetItemInfoInstant if item isn't cached
    if not itemType then
        _, _, _, _, _, itemType, itemSubType = C_Item.GetItemInfoInstant(itemID)
    end
    
    if not itemType then return false end
    
    -- For Tradeskill items (type 7), treat all as normal items (not one-time)
    -- Actual recipes are type 9, not type 7
    if itemType == 7 then
        return false
    end
    
    -- Container (1), Gem (3), Item Enhancement (8), Recipe (9), Glyph (16)
    return itemType == 1 or itemType == 3 or itemType == 8 or itemType == 9 or itemType == 16
end

function Dealr:IsVendorSellable(itemID, bagID, slotID)
    if Utils and Utils.IsVendorSellable then
        return Utils.IsVendorSellable(itemID, bagID, slotID)
    end
    -- Fallback implementation
    if not itemID then return false, "unknown item" end

    if bagID and slotID then
        local info = C_Container.GetContainerItemInfo(bagID, slotID)
        if info and info.hasNoValue then
            return false, "no vendor value"
        end
    end

    local sellPrice = select(11, C_Item.GetItemInfo(itemID))
    if sellPrice then
        return sellPrice > 0, sellPrice == 0 and "no vendor value" or nil
    end

    return true
end

-- Function to toggle an item for auto-selling
function Dealr:ToggleItemAutoSell(itemID, bagID, slotID)
    if not itemID then return end

    -- Ensure the table exists
    if not DealrDB.autoSellItems then
        DealrDB.autoSellItems = {}
    end

    -- Check if item is already in autoSell list
    if DealrDB.autoSellItems[itemID] then
        DealrDB.autoSellItems[itemID] = nil
        local itemName = C_Item.GetItemNameByID(itemID)
        Dealr:Print("Removed " .. (itemName or "Item") .. " from auto-sell list")
    else
        local ok, reason = Dealr:IsVendorSellable(itemID, bagID, slotID)
        if not ok then
            local name = C_Item.GetItemNameByID(itemID) or ("Item " .. tostring(itemID))
            Dealr:PrintWarning("Cannot add to whitelist: " .. name .. " (" .. tostring(reason) .. ")")
            return
        end

        local itemName = C_Item.GetItemNameByID(itemID)
        DealrDB.autoSellItems[itemID] = true

        -- Clear from soldOnceItems if re-adding (allow selling again)
        if DealrDB.soldOnceItems and DealrDB.soldOnceItems[itemID] then
            DealrDB.soldOnceItems[itemID] = nil
        end

        -- Additional info for equippable/recipe items
        if Dealr:IsEquippable(itemID) or Dealr:IsOneTimeUse(itemID) then
            Dealr:Print("Added " .. (itemName or "Item") .. " to auto-sell list (one-time protection enabled)")
        else
            Dealr:Print("Added " .. (itemName or "Item") .. " to auto-sell list")
        end
    end

    -- Indicator visuals removed; tooltip/list reflect state instantly

    -- Refresh UI whitelist tab if it exists
    if Dealr.SettingsWindow and Dealr.SettingsWindow.RefreshCurrentCategory then
        Dealr.SettingsWindow:RefreshCurrentCategory()
    end

    -- Update floating whitelist frame
    if Dealr.UpdateFloatingWhitelist then
        Dealr:UpdateFloatingWhitelist()
    end
end

-- Function to toggle one-time-sale for equippable/recipe items
function Dealr:ToggleOneTimeSellItem(itemID, bagID, slotID)
    if not itemID then return end

    -- Ensure tables exist
    if not DealrDB.onceOnlySellItems then
        DealrDB.onceOnlySellItems = {}
    end
    if not DealrDB.soldOnceItems then
        DealrDB.soldOnceItems = {}
    end

    if DealrDB.onceOnlySellItems[itemID] then
        DealrDB.onceOnlySellItems[itemID] = nil
        local itemName = C_Item.GetItemNameByID(itemID)
        Dealr:Print("Removed " .. (itemName or "Item") .. " from one-time sell list")
    else
        local ok, reason = Dealr:IsVendorSellable(itemID, bagID, slotID)
        if not ok then
            local name = C_Item.GetItemNameByID(itemID) or ("Item " .. tostring(itemID))
            Dealr:PrintWarning("Cannot add to one-time list: " .. name .. " (" .. tostring(reason) .. ")")
            return
        end
        DealrDB.onceOnlySellItems[itemID] = true
        local itemName = C_Item.GetItemNameByID(itemID)
        Dealr:Print("Marked " .. (itemName or "Item") .. " for one-time sell")
    end

    -- Update floating whitelist frame
    if Dealr.UpdateFloatingWhitelist then
        Dealr:UpdateFloatingWhitelist()
    end
end

-- Use TSM functions from Utils
local function IsTSMAvailable()
    if Utils and Utils.IsTSMAvailable then
        return Utils.IsTSMAvailable()
    else
        -- Fallback: check if TSM is loaded
        return TSM_API ~= nil
    end
end

local function GetTSMMarketValue(itemString)
    if Utils and Utils.GetTSMMarketValue then
        return Utils.GetTSMMarketValue(itemString)
    else
        -- Fallback: try to get TSM value directly
        if TSM_API and TSM_API.GetCustomPriceValue then
            return TSM_API.GetCustomPriceValue("dbmarket", itemString)
        end
        return nil
    end
end

-- Function to check if an item should be auto-sold (delegates to Utils)
function Dealr:ShouldAutoSellItem(itemID, itemQuality)
    if Utils and Utils.ShouldSellItem then
        local shouldSell, reason = Utils.ShouldSellItem(itemID, itemQuality)
        return shouldSell
    else
        -- Fallback: manual implementation
        -- Check if item is in the auto-sell list
        if DealrDB.autoSellItems and DealrDB.autoSellItems[itemID] then
            -- Check if we're protecting one-time use items
            if DealrDB.protectOneTimeUse then
                if Dealr:IsEquippable(itemID) or Dealr:IsOneTimeUse(itemID) then
                    return false
                end
            end
            return true
        end

        -- Check if gray quality and sell gray enabled
        if DealrDB.sellGray and itemQuality == 0 then
            return true
        end

        return false
    end
end

-- Function to check if an item should be sold once
function Dealr:ShouldSellOnceItem(itemID)
    if not DealrDB.onceOnlySellItems or not DealrDB.onceOnlySellItems[itemID] then
        return false
    end
    -- Don't sell if already sold once
    if DealrDB.soldOnceItems and DealrDB.soldOnceItems[itemID] then
        return false
    end
    return true
end

-- Function to scan all bags and sell marked items
local function SellMarkedItems()
    if not DealrDB.enabled then
        Dealr:PrintError("Addon is disabled")
        return
    end

    if not DealrDB.sellGray and not next(DealrDB.autoSellItems) then
        Dealr:PrintWarning("No items configured for auto-sell")
        return
    end

    totalSold = 0
    totalValue = 0

    local itemsToSell = {}

    -- Use utility function to scan bags if available, otherwise use fallback
    if Utils and Utils.ScanBags and Utils.ShouldSellItem and Utils.GetItemSellPrice then
        -- Use utility function to scan bags
        local filterFunc = function(itemID, itemInfo, bag, slot)
            local itemQuality = C_Item.GetItemQualityByID(itemID)
            local shouldSell, reason = Utils.ShouldSellItem(itemID, itemQuality)

            if shouldSell then
                -- Get item sell price using utility
                local sellPrice = Utils.GetItemSellPrice(itemID, itemInfo.hyperlink)
                return sellPrice and sellPrice > 0
            end

            return false
        end

        local bagItems = Utils.ScanBags(filterFunc)

        -- Convert to itemsToSell format
        for _, item in ipairs(bagItems) do
            local sellPrice = Utils.GetItemSellPrice(item.itemID, item.itemLink)
            local isOneTime = Dealr:IsEquippable(item.itemID) or Dealr:IsOneTimeUse(item.itemID)

            table.insert(itemsToSell, {
                bag = item.bag,
                slot = item.slot,
                itemLink = item.itemLink,
                itemID = item.itemID,
                stackCount = item.stackCount,
                sellPrice = sellPrice,
                isOneTime = isOneTime
            })
        end
    else
        -- Fallback: manual bag scanning
        for bag = 0, MAX_EQUIPPED_BAGS do
            local numSlots = C_Container.GetContainerNumSlots(bag)
            for slot = 1, numSlots do
                local itemInfo = C_Container.GetContainerItemInfo(bag, slot)

                if itemInfo then
                    local itemLink = itemInfo.hyperlink
                    local itemID = itemInfo.itemID
                    local itemQuality = C_Item.GetItemQualityByID(itemID)

                    -- Get item sell price
                    local sellPrice = nil
                    if itemLink then
                        sellPrice = select(11, GetItemInfo(itemLink))
                    end
                    if not sellPrice then
                        sellPrice = select(11, C_Item.GetItemInfo(itemID))
                    end

                    -- Check if item should be auto-sold
                    if Dealr:ShouldAutoSellItem(itemID, itemQuality) and sellPrice and sellPrice > 0 then
                        local isOneTime = Dealr:IsEquippable(itemID) or Dealr:IsOneTimeUse(itemID)
                        table.insert(itemsToSell, {
                            bag = bag,
                            slot = slot,
                            itemLink = itemLink,
                            itemID = itemID,
                            stackCount = itemInfo.stackCount or 1,
                            sellPrice = sellPrice,
                            isOneTime = isOneTime
                        })
                    elseif Dealr:ShouldSellOnceItem(itemID) and sellPrice and sellPrice > 0 then
                        table.insert(itemsToSell, {
                            bag = bag,
                            slot = slot,
                            itemLink = itemLink,
                            itemID = itemID,
                            stackCount = itemInfo.stackCount or 1,
                            sellPrice = sellPrice,
                            isOneTime = true
                        })
                    end
                end
            end
        end
    end

    if #itemsToSell == 0 then
        Dealr:Print("No items found to sell")
        return
    end

    -- Check TSM prices if enabled
    local highValueItems = {}
    if DealrDB.tsmCheckEnabled and IsTSMAvailable() then
        for _, item in ipairs(itemsToSell) do
            local itemString = "i:" .. item.itemID
            local marketValue = GetTSMMarketValue(itemString)
            if marketValue then
                local vendorValue = item.sellPrice * item.stackCount
                local threshold = (DealrDB.tsmThresholdPercent or 120) / 100
                if marketValue >= (vendorValue * threshold) then
                    table.insert(highValueItems, {
                        item = item,
                        marketValue = marketValue,
                        vendorValue = vendorValue
                    })
                end
            end
        end
    end

    -- If there are high-value items, show confirmation dialog
    if #highValueItems > 0 then
        Dealr:ShowTSMConfirmDialog(itemsToSell, highValueItems)
    else
        -- No high-value items, proceed with normal selling
        Dealr:Print("Found " .. #itemsToSell .. " item(s) to sell")
        Dealr:ProcessItemSales(itemsToSell)
    end
end

-- Process item sales (separated for reuse)
function Dealr:ProcessItemSales(itemsToSell)
    local delay = 0
    for _, item in ipairs(itemsToSell) do
        C_Timer.After(delay, function()
            local itemValue = item.sellPrice * item.stackCount

            -- Use the container item (sells when merchant is open)
            C_Container.UseContainerItem(item.bag, item.slot)

            -- Track all possible buyback amounts for this item:
            -- - Individual item price (for buying back 1 item)
            -- - Total stack price (for buying back the whole stack)
            for i = 1, item.stackCount do
                table.insert(soldPricesThisSession, item.sellPrice)  -- Individual prices
            end
            table.insert(soldPricesThisSession, itemValue)  -- Stack total

            sessionSoldValue = sessionSoldValue + itemValue

            -- Track totals
            totalSold = totalSold + item.stackCount
            totalValue = totalValue + itemValue
            DealrDB.sessionTotalGold = (DealrDB.sessionTotalGold or 0) + itemValue

            -- Mark one-time items as sold
            if item.isOneTime then
                if not DealrDB.soldOnceItems then
                    DealrDB.soldOnceItems = {}
                end
                DealrDB.soldOnceItems[item.itemID] = GetServerTime()
                -- Remove from whitelist so it doesn't sell again
                if DealrDB.autoSellItems then
                    DealrDB.autoSellItems[item.itemID] = nil
                end
            end

            -- Per-item output
            local countText = item.stackCount > 1 and ("x" .. item.stackCount .. " ") or ""
            Dealr:Print(string.format("%s%s for %s", countText, item.itemLink or "[item]", FormatCoins(itemValue)))

            -- Update floating display after each sale
            if Dealr.floatingWhitelistFrame then
                if Dealr.floatingWhitelistFrame.UpdateValue then
                    Dealr.floatingWhitelistFrame:UpdateValue()
                end
                if Dealr.floatingWhitelistFrame.UpdateIconGrid then
                    Dealr.floatingWhitelistFrame:UpdateIconGrid()
                end
            end
        end)
        delay = delay + 0.2
    end

    -- Print summary after all items are queued
    if #itemsToSell > 0 then
        C_Timer.After(delay + 0.1, function()
            Dealr:Print("Total: " .. FormatCoins(totalValue))
        end)
    end
end

-- Helper function to style flat buttons for TSM dialog
local function StyleDialogButton(btn, buttonText)
    btn:SetNormalTexture("")
    btn:SetPushedTexture("")
    btn:SetHighlightTexture("")
    btn:SetDisabledTexture("")

    local texList = {btn:GetNormalTexture(), btn:GetPushedTexture(), btn:GetHighlightTexture(), btn:GetDisabledTexture()}
    for _, tex in ipairs(texList) do
        if tex then tex:SetTexture(""); tex:Hide() end
    end

    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.18, 0.18, 0.22, 1)
    btn.bg = bg

    local text = btn:GetFontString() or btn:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    text:SetPoint("CENTER")
    text:SetTextColor(0.95, 0.95, 0.98, 1)
    if buttonText then
        text:SetText(buttonText)
    end
    btn.text = text

    btn:HookScript("OnEnter", function()
        bg:SetColorTexture(0.486, 0.302, 1.0, 1)
        text:SetTextColor(1, 1, 1, 1)
    end)
    btn:HookScript("OnLeave", function()
        bg:SetColorTexture(0.18, 0.18, 0.22, 1)
        text:SetTextColor(0.95, 0.95, 0.98, 1)
    end)
end

-- Show confirmation dialog for high-value items detected by TSM
function Dealr:ShowTSMConfirmDialog(allItems, highValueItems)
    local dialog = CreateFrame("Frame", "DealrTSMConfirmDialog", UIParent, "BackdropTemplate")
    dialog:SetSize(450, 320)
    dialog:SetPoint("CENTER")
    dialog:SetFrameStrata("DIALOG")
    dialog:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1
    })
    dialog:SetBackdropColor(0.1, 0.1, 0.1, 0.95)
    dialog:SetBackdropBorderColor(0.486, 0.302, 1.0, 1)

    -- Title
    local title = dialog:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", 0, -15)
    title:SetText("TSM Price Warning")
    title:SetTextColor(0.486, 0.302, 1.0)

    -- Warning text
    local warning = dialog:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    warning:SetPoint("TOP", title, "BOTTOM", 0, -10)
    warning:SetWidth(410)
    warning:SetJustifyH("LEFT")
    warning:SetText(string.format("The following %d item(s) may be worth more on the Auction House:", #highValueItems))

    -- Scrollable item list
    local scrollFrame = CreateFrame("ScrollFrame", nil, dialog, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOP", warning, "BOTTOM", 0, -10)
    scrollFrame:SetSize(390, 150)

    -- Style the scrollbar with TSM theme
    local scrollBar = scrollFrame.ScrollBar
    if scrollBar then
        -- Hide default textures
        if scrollBar.ScrollUpButton then
            scrollBar.ScrollUpButton:SetAlpha(0)
        end
        if scrollBar.ScrollDownButton then
            scrollBar.ScrollDownButton:SetAlpha(0)
        end

        -- Style track
        local track = scrollBar:CreateTexture(nil, "BACKGROUND")
        track:SetPoint("TOPLEFT", scrollBar, "TOPLEFT", 4, -16)
        track:SetPoint("BOTTOMRIGHT", scrollBar, "BOTTOMRIGHT", -4, 16)
        track:SetColorTexture(0.12, 0.12, 0.15, 1)

        -- Style thumb
        local thumb = scrollBar.ThumbTexture
        if thumb then
            thumb:SetColorTexture(0.486, 0.302, 1.0, 1)

            scrollBar:HookScript("OnEnter", function()
                thumb:SetColorTexture(1, 1, 1, 1)
            end)
            scrollBar:HookScript("OnLeave", function()
                thumb:SetColorTexture(0.486, 0.302, 1.0, 1)
            end)
        end
    end

    local scrollChild = CreateFrame("Frame", nil, scrollFrame)
    scrollChild:SetSize(390, 1)
    scrollFrame:SetScrollChild(scrollChild)

    local yOffset = -5
    for _, hvItem in ipairs(highValueItems) do
        local item = hvItem.item
        local itemName = C_Item.GetItemNameByID(item.itemID) or "Unknown Item"
        local itemQuality = C_Item.GetItemQualityByID(item.itemID) or 1
        local r, g, b = C_Item.GetItemQualityColor(itemQuality)

        -- Item icon
        local icon = scrollChild:CreateTexture(nil, "ARTWORK")
        icon:SetSize(32, 32)
        icon:SetPoint("TOPLEFT", 5, yOffset)
        icon:SetTexture(C_Item.GetItemIconByID(item.itemID))

        -- Stack count overlay
        if item.stackCount > 1 then
            local count = scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            count:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -2, 2)
            count:SetText(item.stackCount)
            count:SetTextColor(1, 1, 1)
            count:SetShadowOffset(1, -1)
        end

        -- Item name and prices
        local text = scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        text:SetPoint("TOPLEFT", icon, "TOPRIGHT", 8, 0)
        text:SetWidth(315)
        text:SetJustifyH("LEFT")
        text:SetText(itemName)
        text:SetTextColor(r, g, b)

        local prices = scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        prices:SetPoint("TOPLEFT", text, "BOTTOMLEFT", 0, -4)
        prices:SetWidth(315)
        prices:SetJustifyH("LEFT")
        prices:SetText(string.format("Vendor: %s | AH: %s",
            FormatCoins(hvItem.vendorValue),
            FormatCoins(hvItem.marketValue)))
        prices:SetTextColor(0.9, 0.9, 0.9)

        yOffset = yOffset - 40
    end
    scrollChild:SetHeight(math.abs(yOffset) + 5)

    -- Info text
    local info = dialog:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    info:SetPoint("TOP", scrollFrame, "BOTTOM", 0, -10)
    info:SetWidth(410)
    info:SetJustifyH("CENTER")
    info:SetText("Do you want to vendor these items anyway?")
    info:SetTextColor(0.7, 0.7, 0.7)

    -- Sell All button
    local sellAllBtn = CreateFrame("Button", nil, dialog)
    sellAllBtn:SetSize(130, 28)
    sellAllBtn:SetPoint("BOTTOMLEFT", 15, 15)
    StyleDialogButton(sellAllBtn, "Sell All")
    sellAllBtn:SetScript("OnClick", function()
        Dealr:Print("Selling all items to vendor...")
        Dealr:ProcessItemSales(allItems)
        dialog:Hide()
    end)

    -- Sell Others button (sell non-high-value items)
    local sellOthersBtn = CreateFrame("Button", nil, dialog)
    sellOthersBtn:SetSize(130, 28)
    sellOthersBtn:SetPoint("BOTTOM", 0, 15)
    StyleDialogButton(sellOthersBtn, "Sell Others")
    sellOthersBtn:SetScript("OnClick", function()
        local highValueItemIDs = {}
        for _, hvItem in ipairs(highValueItems) do
            highValueItemIDs[hvItem.item.itemID] = true
        end

        local itemsToSell = {}
        for _, item in ipairs(allItems) do
            if not highValueItemIDs[item.itemID] then
                table.insert(itemsToSell, item)
            end
        end

        if #itemsToSell > 0 then
            Dealr:Print(string.format("Selling %d item(s), keeping %d for AH...", #itemsToSell, #highValueItems))
            Dealr:ProcessItemSales(itemsToSell)
        else
            Dealr:Print("No items to sell after excluding high-value items")
        end
        dialog:Hide()
    end)

    -- Cancel button
    local cancelBtn = CreateFrame("Button", nil, dialog)
    cancelBtn:SetSize(130, 28)
    cancelBtn:SetPoint("BOTTOMRIGHT", -15, 15)
    StyleDialogButton(cancelBtn, "Cancel")
    cancelBtn:SetScript("OnClick", function()
        Dealr:Print("Cancelled auto-sell")
        dialog:Hide()
    end)

    dialog:Show()
end

-- ============================================================================
-- EVENT HANDLER DISPATCHER
-- ============================================================================

-- Event handler functions organized by event type
local eventHandlers = {}

eventHandlers.ADDON_LOADED = function(self, loadedAddon)
    if loadedAddon ~= addonName then return end
    -- Ensure saved variables tables exist
    if DealrDB.enabled == nil then
                DealrDB.enabled = true
            end
            if not DealrDB.autoSellItems then
                DealrDB.autoSellItems = {}
            end
            if not DealrDB.onceOnlySellItems then
                DealrDB.onceOnlySellItems = {}
            end
            if not DealrDB.soldOnceItems then
                DealrDB.soldOnceItems = {}
            end
            if not DealrDB.sessionTotalGold then
                DealrDB.sessionTotalGold = 0
            end
            if not DealrDB.lastSessionTime then
                DealrDB.lastSessionTime = 0
            end
            if DealrDB.tsmCheckEnabled == nil then
                DealrDB.tsmCheckEnabled = true
            end
            if not DealrDB.tsmThresholdPercent then
                DealrDB.tsmThresholdPercent = 120
            end
            if DealrDB.quietMode == nil then
                DealrDB.quietMode = false
            end
            if not DealrDB.minimapButton then
                DealrDB.minimapButton = { angle = 45 }
            end
            if not DealrDB.floatingWhitelist then
                DealrDB.floatingWhitelist = {
                    enabled = true,
                    locked = false,
                    hideInCombat = true,
                    iconSize = 32,
                    columns = 6,
                    rows = 4,
                    showValue = true,
                    showSession = true,
                    x = 100,
                    y = 100
                }
            else
                -- Ensure all sub-fields exist
                if DealrDB.floatingWhitelist.enabled == nil then
                    DealrDB.floatingWhitelist.enabled = true
                end
                if DealrDB.floatingWhitelist.locked == nil then
                    DealrDB.floatingWhitelist.locked = false
                end
                if DealrDB.floatingWhitelist.hideInCombat == nil then
                    DealrDB.floatingWhitelist.hideInCombat = true
                end
                if not DealrDB.floatingWhitelist.iconSize then
                    DealrDB.floatingWhitelist.iconSize = 32
                end
                if not DealrDB.floatingWhitelist.columns then
                    DealrDB.floatingWhitelist.columns = 6
                end
                -- Clamp columns to allowed range
                if DealrDB.floatingWhitelist.columns < 6 then
                    DealrDB.floatingWhitelist.columns = 6
                elseif DealrDB.floatingWhitelist.columns > 12 then
                    DealrDB.floatingWhitelist.columns = 12
                end
                if not DealrDB.floatingWhitelist.rows then
                    DealrDB.floatingWhitelist.rows = 4
                end
                if DealrDB.floatingWhitelist.showValue == nil then
                    DealrDB.floatingWhitelist.showValue = true
                end
                if DealrDB.floatingWhitelist.showSession == nil then
                    DealrDB.floatingWhitelist.showSession = true
                end
                if not DealrDB.floatingWhitelist.x then
                    DealrDB.floatingWhitelist.x = 100
                end
                if not DealrDB.floatingWhitelist.y then
                    DealrDB.floatingWhitelist.y = 100
                end
            end

            -- Create settings window now that DealrDB is initialized
            if Dealr.CreateSettingsWindow then
                Dealr.SettingsWindow = Dealr:CreateSettingsWindow()
            end

            Dealr:Print("Loaded! Type /dealr to open settings")
end

eventHandlers.PLAYER_LOGIN = function(self)
    -- Reset session total if more than 5 minutes since last session (actual logout)
    local currentTime = GetServerTime()
    local timeDiff = currentTime - (DealrDB.lastSessionTime or 0)

    if timeDiff > 300 then  -- 300 seconds = 5 minutes
        DealrDB.sessionTotalGold = 0
        if Dealr.floatingWhitelistFrame and Dealr.floatingWhitelistFrame.UpdateValue then
            Dealr.floatingWhitelistFrame:UpdateValue()
        end
    end

    -- Update session time
    DealrDB.lastSessionTime = currentTime

    -- Create minimap button
    if Dealr.CreateMinimapButton then
        Dealr.minimapButton = Dealr:CreateMinimapButton()
    end
end

eventHandlers.PLAYER_ENTERING_WORLD = function(self)
    -- Nothing needed here for now
end

eventHandlers.PLAYER_LOGOUT = function(self)
    -- Update last session time on logout
    DealrDB.lastSessionTime = GetServerTime()
end

eventHandlers.MERCHANT_SHOW = function(self)
    -- Merchant window opened
    isMerchantOpen = true
    merchantMoneyStart = GetMoney()
    lastMoney = merchantMoneyStart
    Dealr:Print("Merchant detected, selling marked items...")
    C_Timer.After(0.1, SellMarkedItems)
end

eventHandlers.PLAYER_MONEY = function(self)
    -- Real-time buyback detection while merchant is open
    if not isMerchantOpen then return end

    local currentMoney = GetMoney()
    if currentMoney >= lastMoney then
        lastMoney = currentMoney
        return
    end

    local spentAmount = lastMoney - currentMoney

    -- Check if spent amount matches any item we sold this session
    if sessionSoldValue > 0 then
        local matchesItemPrice = false
        for _, soldPrice in ipairs(soldPricesThisSession) do
            if spentAmount == soldPrice then
                matchesItemPrice = true
                break
            end
        end

        -- If amount matches an item we sold, it's a buyback
        if matchesItemPrice then
            DealrDB.sessionTotalGold = math.max(0, (DealrDB.sessionTotalGold or 0) - spentAmount)
            Dealr:Print("Buyback detected, session adjusted: -" .. FormatCoins(spentAmount))
            if Dealr.floatingWhitelistFrame and Dealr.floatingWhitelistFrame.UpdateValue then
                Dealr.floatingWhitelistFrame:UpdateValue()
            end
        end
    end

    lastMoney = currentMoney
end

eventHandlers.MERCHANT_CLOSED = function(self)
    -- Merchant window closed
    isMerchantOpen = false

    -- Update floating display
    if Dealr.floatingWhitelistFrame and Dealr.floatingWhitelistFrame.UpdateValue then
        Dealr.floatingWhitelistFrame:UpdateValue()
    end

    totalSold = 0
    totalValue = 0
    merchantMoneyStart = 0
    lastMoney = 0
end

-- Main event dispatcher
-- Main event dispatcher
local function OnEvent(self, event, ...)
    local handler = eventHandlers[event]
    if handler then
        handler(self, ...)
    end
end

-- Register events
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("PLAYER_LOGOUT")
frame:RegisterEvent("MERCHANT_SHOW")
frame:RegisterEvent("MERCHANT_CLOSED")
frame:RegisterEvent("PLAYER_MONEY")
frame:SetScript("OnEvent", OnEvent)

-- Slash command handler
local function SlashHandler(msg)
    msg = string.lower(msg)

    if msg == "" then
        -- No argument, open settings window
        if Dealr.SettingsWindow then
            Dealr.SettingsWindow:Show()
        end
    elseif msg == "status" then
        Dealr:Print("Status: " .. (DealrDB.enabled and "Enabled" or "Disabled"))
        local count = 0
        for _ in pairs(DealrDB.autoSellItems or {}) do count = count + 1 end
        Dealr:Print("Whitelisted items: " .. count)
    elseif msg == "debug" then
        Dealr:Print("=== DEBUG INFO ===")
        Dealr:Print("DealrDB type: " .. type(DealrDB))
        Dealr:Print("autoSellItems type: " .. type(DealrDB.autoSellItems))
        Dealr:Print("autoSellItems has next: " .. tostring(next(DealrDB.autoSellItems) ~= nil))
        local count = 0
        for itemID, value in pairs(DealrDB.autoSellItems) do
            count = count + 1
            local itemName = C_Item.GetItemNameByID(itemID)
            Dealr:Print("  [" .. count .. "] ItemID: " .. tostring(itemID) .. " (Value: " .. tostring(value) .. ") Name: " .. (itemName or "nil"))
        end
        if count == 0 then
            Dealr:Print("  (No items in whitelist)")
        end
        Dealr:Print("=== END DEBUG ===")
    else
        Dealr:Print("Commands:")
        Dealr:Print("/dlr - Open settings menu")
        Dealr:Print("/dlr status - Show current status")
    end
end

-- Register slash commands
SLASH_DEALR1 = "/dealr"
SLASH_DEALR2 = "/dlr"
SlashCmdList.DEALR = SlashHandler

-- Tooltip line to show whitelist membership without relying on bag indicators
local function DealrTooltipAddLine(tooltip, data)
    local itemID
    if data and data.id then
        itemID = data.id
    else
        local _, link = tooltip:GetItem()
        if link and C_Item and C_Item.GetItemInfoInstant then
            itemID = C_Item.GetItemInfoInstant(link)
        end
    end
    if itemID and DealrDB.autoSellItems and DealrDB.autoSellItems[itemID] then
        -- Check if this is a one-time protection item
        local isOneTime = Dealr:IsEquippable(itemID) or Dealr:IsOneTimeUse(itemID)
        if isOneTime then
            tooltip:AddLine("Dealr: auto-sell marked (one-time protection enabled)", 1, 0.82, 0)
        else
            tooltip:AddLine("Dealr: auto-sell marked", 1, 0.82, 0)
        end
        tooltip:Show()
    end
end

if TooltipDataProcessor and Enum and Enum.TooltipDataType and TooltipDataProcessor.AddTooltipPostCall then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, DealrTooltipAddLine)
else
    -- Fallback: only hook if the script exists
    if GameTooltip and GameTooltip:HasScript("OnTooltipSetItem") then
        GameTooltip:HookScript("OnTooltipSetItem", DealrTooltipAddLine)
    end
end

-- Hook into bag buttons for click functionality (alt-click)
local function Dealr_HandleBagItemClick(self, mouseButton)
    if not (mouseButton == "LeftButton" and IsAltKeyDown()) then
        return
    end

    local bagID = (self.GetBagID and self:GetBagID()) or (self:GetParent() and self:GetParent():GetID())
    local slotID = (self.GetID and self:GetID())
    if not bagID or not slotID then
        return
    end

    local itemInfo = C_Container.GetContainerItemInfo(bagID, slotID)
    if itemInfo then
        -- Toggle the item (adds or removes from whitelist) with vendorability enforcement
        Dealr:ToggleItemAutoSell(itemInfo.itemID, bagID, slotID)
        -- Visual indicators removed; tooltip reflects state
    end
end

-- This hook works for default bags and most bag addons using ContainerFrameItemButtonMixin
if ContainerFrameItemButtonMixin then
    hooksecurefunc(ContainerFrameItemButtonMixin, "OnClick", Dealr_HandleBagItemClick)
end

-- Register with Interface Options
local function RegisterInterfaceOptions()
    -- Create a simple panel that appears in Interface > AddOns
    local panel = CreateFrame("Frame", "DealrOptionsPanel")
    panel.name = "Dealr"

    -- Create title
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Dealr Settings")

    -- Create description
    local desc = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -16)
    desc:SetPoint("RIGHT", panel, "RIGHT", -32, 0)
    desc:SetJustifyH("LEFT")
    desc:SetTextColor(0.7, 0.7, 0.7)
    desc:SetText("Click the button below to open the Dealr settings window where you can manage your auto-sell whitelist and floating display options.")

    -- Create button to open settings
    local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    button:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -16)
    button:SetSize(120, 25)
    button:SetText("Open Settings")
    button:SetScript("OnClick", function()
        if Dealr.SettingsWindow and Dealr.SettingsWindow:IsShown() then
            Dealr.SettingsWindow:Hide()
        elseif Dealr.SettingsWindow then
            Dealr.SettingsWindow:Show()
        end
    end)

    -- Register the panel with Interface Options (use new API for 10.0+)
    if Settings and Settings.RegisterCanvasLayoutCategory then
        local category, layout = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
        category.ID = panel.name
        Settings.RegisterAddOnCategory(category)
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    end
end

-- Register when addon loads
local addonFrame = CreateFrame("Frame")
addonFrame:RegisterEvent("ADDON_LOADED")
addonFrame:SetScript("OnEvent", function(self, event, loadedAddon)
    if loadedAddon == addonName then
        RegisterInterfaceOptions()
        addonFrame:UnregisterEvent("ADDON_LOADED")
    end
end)
