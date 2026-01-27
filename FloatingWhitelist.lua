-- FloatingWhitelist.lua - Floating frame displaying whitelisted item icons
local addonName = "Dealr"
local Dealr = Dealr or {}

-- Theme accent (match UI)
local ACCENT_R, ACCENT_G, ACCENT_B = 0.486, 0.302, 1.0

local MAX_EQUIPPED_BAGS = NUM_TOTAL_EQUIPPED_BAG_SLOTS or 5

local function FormatCoins(copper)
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

-- Create the floating frame
local function CreateFloatingWhitelistFrame()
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

    -- Function to reposition header text based on available width
    function frame:UpdateHeaderLayout()
        local headerWidth = self.header:GetWidth()
        local showValue = DealrDB.floatingWhitelist.showValue ~= false
        local showSession = DealrDB.floatingWhitelist.showSession ~= false

        self.valueText:SetShown(showValue)
        self.sessionText:SetShown(showSession)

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
                self.sessionText:SetPoint("RIGHT", self.header, "RIGHT", -6, 0)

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
        -- Completely hide and disable arrow buttons
        if scrollBar.ScrollUpButton then
            scrollBar.ScrollUpButton:SetAlpha(0)
            scrollBar.ScrollUpButton:SetSize(1, 1)
        end
        if scrollBar.ScrollDownButton then
            scrollBar.ScrollDownButton:SetAlpha(0)
            scrollBar.ScrollDownButton:SetSize(1, 1)
        end

        -- Hide all default scrollbar textures including thumb
        for _, region in pairs({scrollBar:GetRegions()}) do
            if region:GetObjectType() == "Texture" then
                region:SetTexture(nil)
                region:Hide()
            end
        end

        -- Hide thumb completely
        local thumb = scrollBar.ThumbTexture
        if thumb then
            thumb:SetTexture(nil)
            thumb:SetAlpha(0)
            thumb:Hide()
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

    local function ComputeWhitelistValue()
        if (not DealrDB.autoSellItems or not next(DealrDB.autoSellItems)) and not DealrDB.sellGray then
            return 0
        end
        local total = 0
        for bag = 0, MAX_EQUIPPED_BAGS do
            local numSlots = C_Container.GetContainerNumSlots(bag)
            for slot = 1, numSlots do
                local info = C_Container.GetContainerItemInfo(bag, slot)
                if info and info.itemID then
                    local sellPrice = select(11, C_Item.GetItemInfo(info.itemID))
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
            self.valueText:SetText("Value: " .. FormatCoins(value))
        end
        local sessionTotal = Dealr:GetSessionTotal()
        if self.sessionText then
            self.sessionText:SetText("Session: " .. FormatCoins(sessionTotal))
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

        -- Collect and sort items
        local itemList = {}
        for itemID in pairs(DealrDB.autoSellItems) do
            table.insert(itemList, itemID)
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

            -- Tooltip on hover
            iconBtn:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetItemByID(itemID)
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
