-- FloatingWhitelist.lua - Floating frame displaying whitelisted item icons
local addonName = "Dealr"
local Dealr = Dealr or {}

-- Theme accent (match UI) - define directly since Utils may not be loaded yet
local ACCENT_R, ACCENT_G, ACCENT_B = 0.486, 0.302, 1.0
local MAX_EQUIPPED_BAGS = NUM_TOTAL_EQUIPPED_BAG_SLOTS or 5

-- Utility references (will be set after Utils loads)
local FormatCoins
local Utils
local UIUtils

-- Initialize utility references
local function InitUtilities()
    if not Utils and Dealr.Utils then
        Utils = Dealr.Utils
        FormatCoins = Utils.FormatCoins
    end
    if not UIUtils and Dealr.UIUtils then
        UIUtils = Dealr.UIUtils
    end
end

-- Fallback FormatCoins function in case Utils isn't loaded yet
local function FormatCoinsLocal(copper)
    local gold = math.floor(copper / 10000)
    local silver = math.floor((copper % 10000) / 100)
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

-- Safe FormatCoins that uses Utils version if available
local function SafeFormatCoins(copper)
    InitUtilities()
    if FormatCoins then
        return FormatCoins(copper)
    end
    return FormatCoinsLocal(copper)
end

-- Create the floating frame
local function CreateFloatingWhitelistFrame()
    InitUtilities()  -- Ensure utilities are loaded

    if not DealrDB or not DealrDB.floatingWhitelist then
        return nil
    end

    local frame = CreateFrame("Frame", "DealrFloatingWhitelistFrame", UIParent)
    frame:SetSize(200, 200)
    frame:SetPoint("TOPLEFT", DealrDB.floatingWhitelist.x, -DealrDB.floatingWhitelist.y)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetFrameStrata("MEDIUM")
    frame:SetFrameLevel(100)

    -- Drag handlers
    local function UpdateDrag()
        if DealrDB.floatingWhitelist.locked then
            frame:EnableMouse(false)
            frame:SetMovable(false)
        else
            frame:EnableMouse(true)
            frame:SetMovable(true)
        end
    end

    frame:SetScript("OnDragStart", function(self)
        if not DealrDB.floatingWhitelist.locked then
            self:StartMoving()
        end
    end)

    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        -- Save position
        local point, _, relativePoint, x, y = self:GetPoint()
        DealrDB.floatingWhitelist.x = self:GetLeft()
        DealrDB.floatingWhitelist.y = UIParent:GetHeight() - self:GetTop()
    end)

    -- Header for summary value
    frame.header = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    frame.header:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    frame.header:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    frame.header:SetHeight(20)
    frame.header:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeSize = 1,
        insets = { left = 0, right = 0, top = 0, bottom = 0 }
    })
    frame.header:SetBackdropColor(0.08, 0.08, 0.10, 1)
    frame.header:SetBackdropBorderColor(0, 0, 0, 1)

    frame.valueText = frame.header:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.valueText:SetText("Value: --")

    frame.sessionText = frame.header:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.sessionText:SetText("Session: --")

    -- Create session reset button
    frame.sessionResetBtn = CreateFrame("Button", nil, frame.header)
    frame.sessionResetBtn:SetSize(14, 14)

    -- Create background
    local bg = frame.sessionResetBtn:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.18, 0.18, 0.22, 0.9)
    frame.sessionResetBtn.bg = bg

    -- Create icon texture (refresh/reset icon)
    local icon = frame.sessionResetBtn:CreateTexture(nil, "OVERLAY")
    icon:SetSize(12, 12)
    icon:SetPoint("CENTER")
    icon:SetTexture("Interface\\Buttons\\UI-RefreshButton")
    icon:SetVertexColor(ACCENT_R, ACCENT_G, ACCENT_B, 1)
    frame.sessionResetBtn.icon = icon

    frame.sessionResetBtn:SetScript("OnClick", function()
        DealrDB.sessionTotalGold = 0
        frame:UpdateValue()
        Dealr:Print("Session total reset")
    end)
    frame.sessionResetBtn:SetScript("OnEnter", function(self)
        bg:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)
        icon:SetVertexColor(1, 1, 1, 1)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Reset Session Total", 1, 1, 1)
        GameTooltip:Show()
    end)
    frame.sessionResetBtn:SetScript("OnLeave", function(self)
        bg:SetColorTexture(0.18, 0.18, 0.22, 0.9)
        icon:SetVertexColor(ACCENT_R, ACCENT_G, ACCENT_B, 1)
        GameTooltip:Hide()
    end)

    -- Function to reposition header text based on available width
    function frame:UpdateHeaderLayout()
        local headerWidth = self.header:GetWidth()
        local showValue = DealrDB.floatingWhitelist.showValue ~= false
        local showSession = DealrDB.floatingWhitelist.showSession ~= false

        self.valueText:SetShown(showValue)
        self.sessionText:SetShown(showSession)
        self.sessionResetBtn:SetShown(showSession)

        if not showValue and not showSession then
            self.header:SetAlpha(0)
            self.header:SetHeight(0)
            self.scrollFrame:ClearAllPoints()
            self.scrollFrame:SetPoint("TOPLEFT", self.header, "BOTTOMLEFT", 0, -2)
            self.scrollFrame:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 0, 0)
            return
        end

        self.header:SetAlpha(1)

        -- Estimate text widths for positioning
        local valueEstimate = 100  -- Approximate width of "Value: xxxg..."
        local sessionEstimate = 120 -- Approximate width of "Session: xxxg..."
        local minSpacing = 10      -- Minimum space between texts

        if showValue and showSession then
            -- Check if texts will fit side-by-side
            if headerWidth > (valueEstimate + sessionEstimate + minSpacing) then
                -- Side-by-side layout
                self.header:SetHeight(20)
                self.valueText:ClearAllPoints()
                self.valueText:SetPoint("LEFT", self.header, "LEFT", 6, 0)
                self.sessionText:ClearAllPoints()
                self.sessionText:SetPoint("RIGHT", self.header, "RIGHT", -20, 0)
                self.sessionResetBtn:ClearAllPoints()
                self.sessionResetBtn:SetPoint("RIGHT", self.header, "RIGHT", -4, 0)

                self.scrollFrame:ClearAllPoints()
                self.scrollFrame:SetPoint("TOPLEFT", self.header, "BOTTOMLEFT", 0, -2)
                self.scrollFrame:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 0, 0)
            else
                -- Stack vertically when space is tight
                self.header:SetHeight(32)
                self.valueText:ClearAllPoints()
                self.valueText:SetPoint("TOPLEFT", self.header, "TOPLEFT", 6, -2)
                self.sessionText:ClearAllPoints()
                self.sessionText:SetPoint("TOPLEFT", self.header, "TOPLEFT", 6, -16)
                self.sessionResetBtn:ClearAllPoints()
                self.sessionResetBtn:SetPoint("LEFT", self.sessionText, "RIGHT", 4, 0)

                -- Adjust scroll frame position for taller header
                self.scrollFrame:ClearAllPoints()
                self.scrollFrame:SetPoint("TOPLEFT", self.header, "BOTTOMLEFT", 0, -2)
                self.scrollFrame:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 0, 0)
            end
        else
            -- Only one stat is visible; align it to the left
            self.header:SetHeight(20)
            local visibleText = showValue and self.valueText or self.sessionText
            visibleText:ClearAllPoints()
            visibleText:SetPoint("LEFT", self.header, "LEFT", 6, 0)

            -- Position reset button if session is showing
            if showSession then
                self.sessionResetBtn:ClearAllPoints()
                self.sessionResetBtn:SetPoint("LEFT", self.sessionText, "RIGHT", 4, 0)
            end

            self.scrollFrame:ClearAllPoints()
            self.scrollFrame:SetPoint("TOPLEFT", self.header, "BOTTOMLEFT", 0, -2)
            self.scrollFrame:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 0, 0)
        end
    end

    -- Scroll frame for icons
    frame.scrollFrame = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    frame.scrollFrame:SetPoint("TOPLEFT", frame.header, "BOTTOMLEFT", 0, -2)
    frame.scrollFrame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)

    -- Enable mousewheel scrolling (configured per icon size in UpdateIconGrid)
    frame.scrollFrame:EnableMouseWheel(true)

    -- Style the scrollbar with TSM theme
    local scrollBar = frame.scrollFrame.ScrollBar
    if scrollBar then
        InitUtilities()
        if UIUtils and UIUtils.StyleScrollBar then
            UIUtils.StyleScrollBar(scrollBar)
        else
            -- Fallback scrollbar styling
            if scrollBar.ScrollUpButton then
                scrollBar.ScrollUpButton:SetAlpha(0)
            end
            if scrollBar.ScrollDownButton then
                scrollBar.ScrollDownButton:SetAlpha(0)
            end
            local track = scrollBar:CreateTexture(nil, "BACKGROUND")
            track:SetPoint("TOPLEFT", scrollBar, "TOPLEFT", 4, -16)
            track:SetPoint("BOTTOMRIGHT", scrollBar, "BOTTOMRIGHT", -4, 16)
            track:SetColorTexture(0.12, 0.12, 0.15, 1)
            local thumb = scrollBar.ThumbTexture
            if thumb then
                thumb:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)
            end
        end
    end

    -- Create highlight border
    frame.highlightBorder = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    frame.highlightBorder:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeSize = 1,
        insets = { left = 0, right = 0, top = 0, bottom = 0 }
    })
    frame.highlightBorder:SetBackdropColor(0.08, 0.08, 0.10, 0.25)
    frame.highlightBorder:SetBackdropBorderColor(ACCENT_R, ACCENT_G, ACCENT_B, 1.0)
    frame.highlightBorder:Hide()

    -- Function to size the highlight border to configured display size
    function frame:UpdateHighlightBorder()
        if not self.highlightBorder then return end
        local iconSize = DealrDB.floatingWhitelist.iconSize or 32
        local columns = DealrDB.floatingWhitelist.columns or 6
        local rows = DealrDB.floatingWhitelist.rows or 4
        local headerHeight = self.header and self.header:GetHeight() or 0
        local width = columns * iconSize
        local height = rows * iconSize + headerHeight + 2

        self.highlightBorder:ClearAllPoints()
        self.highlightBorder:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0)
        self.highlightBorder:SetSize(width, height)
    end

    -- Function to show highlight
    function frame:ShowHighlight()
        if self.highlightBorder then
            self:UpdateHighlightBorder()
            self.highlightBorder:Show()
        end
    end

    -- Function to hide highlight
    function frame:HideHighlight()
        if self.highlightBorder then
            self.highlightBorder:Hide()
        end
    end

    -- Content frame (grid layout)
    frame.content = CreateFrame("Frame", nil, frame.scrollFrame)
    frame.content:SetWidth(1)
    frame.content:SetHeight(1)
    frame.scrollFrame:SetScrollChild(frame.content)

    -- Simplified using Utils.CalculateBagValue with fallback
    local function ComputeWhitelistValue()
        if (not DealrDB.autoSellItems or not next(DealrDB.autoSellItems)) and not DealrDB.sellGray then
            return 0
        end

        InitUtilities()

        -- Use utility if available, otherwise fallback to manual calculation
        if Utils and Utils.CalculateBagValue then
            return Utils.CalculateBagValue(function(itemID, itemInfo, bag, slot)
                local itemQuality = C_Item.GetItemQualityByID(itemID)
                local shouldSell, _ = Utils.ShouldSellItem(itemID, itemQuality)
                return shouldSell
            end)
        end

        -- Fallback: manual calculation
        local total = 0
        for bag = 0, MAX_EQUIPPED_BAGS do
            local numSlots = C_Container.GetContainerNumSlots(bag)
            for slot = 1, numSlots do
                local info = C_Container.GetContainerItemInfo(bag, slot)
                if info and info.itemID then
                    -- Get sell price
                    local sellPrice = nil
                    if info.hyperlink then
                        sellPrice = select(11, GetItemInfo(info.hyperlink))
                    end
                    if not sellPrice then
                        sellPrice = select(11, C_Item.GetItemInfo(info.itemID))
                    end

                    local itemQuality = C_Item.GetItemQualityByID(info.itemID)
                    local shouldSell = false

                    -- Check if whitelisted
                    if DealrDB.autoSellItems and DealrDB.autoSellItems[info.itemID] then
                        shouldSell = true
                    end

                    -- Check if grey and sellGray enabled
                    if not shouldSell and DealrDB.sellGray and itemQuality == 0 then
                        shouldSell = true
                    end

                    if shouldSell and sellPrice and sellPrice > 0 then
                        local stackCount = info.stackCount or 1
                        total = total + sellPrice * stackCount
                    end
                end
            end
        end
        return total
    end

    function frame:UpdateValue()
        local value = ComputeWhitelistValue()
        if self.valueText then
            self.valueText:SetText("Value: " .. SafeFormatCoins(value))
        end
        -- Safe access to GetSessionTotal in case Core.lua hasn't loaded yet
        local sessionTotal = 0
        if Dealr and Dealr.GetSessionTotal then
            sessionTotal = Dealr:GetSessionTotal()
        elseif DealrDB and DealrDB.sessionTotalGold then
            sessionTotal = DealrDB.sessionTotalGold
        end
        if self.sessionText then
            self.sessionText:SetText("Session: " .. SafeFormatCoins(sessionTotal))
        end
    end

    -- Function to update icon grid
    function frame:UpdateIconGrid()
        -- Clear existing icons
        for _, icon in ipairs(self.icons or {}) do
            icon:Hide()
        end
        self.icons = {}

        if not DealrDB.floatingWhitelist.enabled then
            self:Hide()
            return
        end

        self:Show()

        if not DealrDB.autoSellItems then
            -- No items whitelisted, but still show header with value
            local headerHeight = self.header and self.header:GetHeight() or 0
            self:SetSize(150, headerHeight + 2)
            self:UpdateValue()
            self:UpdateHeaderLayout()
            self:UpdateHighlightBorder()
            return
        end

        -- Collect and sort items (excluding one-time items that have already been sold)
        local itemList = {}
        for itemID in pairs(DealrDB.autoSellItems) do
            -- Skip items that are one-time type and have already been sold
            if not ((Dealr:IsEquippable(itemID) or Dealr:IsOneTimeUse(itemID)) and DealrDB.soldOnceItems and DealrDB.soldOnceItems[itemID]) then
                table.insert(itemList, itemID)
            end
        end
        table.sort(itemList)

        local iconSize = DealrDB.floatingWhitelist.iconSize
        local columns = DealrDB.floatingWhitelist.columns
        local rows = DealrDB.floatingWhitelist.rows

        local row = 0
        local col = 0

        for _, itemID in ipairs(itemList) do
            local iconBtn = CreateFrame("Button", nil, self.content)
            iconBtn:SetSize(iconSize, iconSize)
            iconBtn:SetPoint("TOPLEFT", self.content, "TOPLEFT", col * iconSize, -row * iconSize)

            -- Icon texture
            local icon = C_Item.GetItemIconByID and C_Item.GetItemIconByID(itemID)
            if not icon then
                icon = 134400 -- Question mark
            end
            iconBtn:SetNormalTexture(icon)

            -- Create and style the normal texture
            local normalTex = iconBtn:GetNormalTexture()
            if normalTex then
                normalTex:SetAllPoints()
                normalTex:SetTexCoord(0, 1, 0, 1)
            end

            -- Tint equippable/recipe items gold (one-time protection)
            local isOneTime = Dealr:IsEquippable(itemID) or Dealr:IsOneTimeUse(itemID)
            if isOneTime and normalTex then
                normalTex:SetVertexColor(1, 0.84, 0, 1)  -- Gold tint
            end

            -- Tooltip on hover
            iconBtn:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetItemByID(itemID)
                if isOneTime then
                    GameTooltip:AddLine("One-time sell", 1, 0.84, 0)
                end
                GameTooltip:Show()
            end)

            iconBtn:SetScript("OnLeave", function()
                GameTooltip:Hide()
            end)

            -- Click to remove from whitelist (alt-click)
            iconBtn:SetScript("OnClick", function(self, button, down)
                if button == "LeftButton" and IsAltKeyDown() then
                    Dealr:ToggleItemAutoSell(itemID)
                    C_Timer.After(0.05, function()
                        frame:UpdateIconGrid()
                    end)
                    return -- Stop event propagation
                end
            end)

            iconBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")

            table.insert(self.icons, iconBtn)

            col = col + 1
            if col >= columns then
                col = 0
                row = row + 1
            end
        end

        -- Update content size
        local totalRows = math.ceil(#itemList / columns)
        local displayRows = math.min(rows, totalRows)
        self.content:SetWidth(columns * iconSize)
        self.content:SetHeight(totalRows * iconSize)

        -- Configure scrollbar to scroll by one row at a time
        local needsScrollBar = totalRows > rows
        if self.scrollFrame.ScrollBar then
            -- Set scroll step to icon size (one row height)
            self.scrollFrame.ScrollBar:SetValueStep(iconSize)

            -- Configure scroll buttons to use the step size
            if self.scrollFrame.ScrollBar.ScrollUpButton then
                self.scrollFrame.ScrollBar.ScrollUpButton:SetScript("OnClick", function()
                    local scrollBar = self.scrollFrame.ScrollBar
                    local current = scrollBar:GetValue()
                    scrollBar:SetValue(current - iconSize)
                end)
            end

            if self.scrollFrame.ScrollBar.ScrollDownButton then
                self.scrollFrame.ScrollBar.ScrollDownButton:SetScript("OnClick", function()
                    local scrollBar = self.scrollFrame.ScrollBar
                    local current = scrollBar:GetValue()
                    scrollBar:SetValue(current + iconSize)
                end)
            end

            -- Show/hide scroll bar based on content
            if needsScrollBar then
                self.scrollFrame.ScrollBar:Show()
            else
                self.scrollFrame.ScrollBar:Hide()
            end
        end

        -- Update mousewheel to scroll by one row
        self.scrollFrame:SetScript("OnMouseWheel", function(scrollFrame, delta)
            local scrollBar = scrollFrame.ScrollBar
            if scrollBar and scrollBar:IsShown() then
                local current = scrollBar:GetValue()
                local minVal, maxVal = scrollBar:GetMinMaxValues()
                local newValue = current - (delta * iconSize)
                if newValue < minVal then
                    newValue = minVal
                elseif newValue > maxVal then
                    newValue = maxVal
                end
                scrollBar:SetValue(newValue)
            end
        end)

        -- Update frame size (add space for scroll bar if needed)
        local scrollBarWidth = needsScrollBar and 18 or 0
        local frameWidth = columns * iconSize + scrollBarWidth
        local headerHeight = self.header and self.header:GetHeight() or 0
        local frameHeight = displayRows * iconSize + headerHeight + 2
        self:SetSize(frameWidth, frameHeight)

        self:UpdateValue()
        self:UpdateHeaderLayout()
        self:UpdateHighlightBorder()
    end

    -- Function to apply settings
    function frame:ApplySettings()
        UpdateDrag()
        self:UpdateIconGrid()
        self:UpdateHighlightBorder()
    end

    frame.icons = {}
    UpdateDrag()
    frame:UpdateHeaderLayout()
    frame:UpdateHighlightBorder()

    return frame
end

-- Main floating frame instance
Dealr.floatingWhitelistFrame = nil

-- Initialize the floating frame
function Dealr:InitFloatingWhitelist()
    if not DealrDB or not DealrDB.floatingWhitelist then
        return
    end
    if not Dealr.floatingWhitelistFrame then
        Dealr.floatingWhitelistFrame = CreateFloatingWhitelistFrame()
        if Dealr.floatingWhitelistFrame then
            Dealr.floatingWhitelistFrame:ApplySettings()
            Dealr.floatingWhitelistFrame:UpdateIconGrid()
        end
    end
end

-- Update the floating frame (refresh icons)
function Dealr:UpdateFloatingWhitelist()
    if Dealr.floatingWhitelistFrame then
        Dealr.floatingWhitelistFrame:UpdateIconGrid()
    end
end

-- Handle combat and bag update events
local combatFrame = CreateFrame("Frame")
combatFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
combatFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
combatFrame:RegisterEvent("BAG_UPDATE")
combatFrame:RegisterEvent("BAG_UPDATE_DELAYED")
combatFrame:SetScript("OnEvent", function(self, event)
    if not Dealr.floatingWhitelistFrame then return end

    if event == "PLAYER_REGEN_DISABLED" then
        -- Entered combat
        if DealrDB.floatingWhitelist.hideInCombat then
            Dealr.floatingWhitelistFrame:Hide()
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        -- Left combat
        if DealrDB.floatingWhitelist.enabled then
            Dealr.floatingWhitelistFrame:Show()
        end
    elseif event == "BAG_UPDATE" or event == "BAG_UPDATE_DELAYED" then
        -- Bag contents changed, update value display
        if Dealr.floatingWhitelistFrame.UpdateValue then
            Dealr.floatingWhitelistFrame:UpdateValue()
        end
    end
end)

-- Handle addon reload
local addonFrame = CreateFrame("Frame")
addonFrame:RegisterEvent("ADDON_LOADED")
addonFrame:SetScript("OnEvent", function(self, event, loadedAddon)
    if loadedAddon == addonName then
        Dealr:InitFloatingWhitelist()
        addonFrame:UnregisterEvent("ADDON_LOADED")
    end
end)
