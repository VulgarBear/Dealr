-- UI.lua - User interface for Dealr
local Dealr = Dealr or {}

-- Theme colors (define directly for backward compatibility)
local ACCENT_R, ACCENT_G, ACCENT_B = 0.486, 0.302, 1.0
local CHECK_BG = {0.12, 0.12, 0.15, 1}
local CHECK_BG_HOVER = {0.16, 0.16, 0.2, 1}
local BUTTON_BG = {0.18, 0.18, 0.22, 1}
local BUTTON_BG_HOVER = {ACCENT_R, ACCENT_G, ACCENT_B, 1}
local BUTTON_TEXT = {0.95, 0.95, 0.98, 1}

-- Utility references (will be set when available, but keep local implementations for compatibility)
local UIUtils
local Utils

-- Initialize utility references when needed
local function InitUtilities()
    if not Utils and Dealr.Utils then
        Utils = Dealr.Utils
    end
    if not UIUtils and Dealr.UIUtils then
        UIUtils = Dealr.UIUtils
    end
end

-- Minimal flat checkbox skin
local function StyleCheckButton(btn)
    if not btn then return end
    btn:SetSize(20, 20)
    btn:SetNormalTexture("")
    btn:SetPushedTexture("")
    btn:SetHighlightTexture("")
    btn:SetCheckedTexture("")

    -- Hide any template-provided textures to avoid Blizzard-style box/mark
    local texList = {
        btn:GetNormalTexture(),
        btn:GetPushedTexture(),
        btn:GetHighlightTexture(),
        btn:GetCheckedTexture(),
        btn:GetDisabledCheckedTexture(),
        (btn.GetDisabledTexture and btn:GetDisabledTexture()),
    }
    for _, tex in ipairs(texList) do
        if tex then
            tex:SetTexture("")
            tex:Hide()
        end
    end

    if not btn.bg then
        btn.bg = btn:CreateTexture(nil, "BACKGROUND")
        btn.bg:SetAllPoints()
    end
    btn.bg:SetColorTexture(unpack(CHECK_BG))

    if not btn.check then
        btn.check = btn:CreateTexture(nil, "ARTWORK")
        btn.check:SetPoint("CENTER")
        btn.check:SetSize(12, 12)
    end
    btn.check:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)

    -- Tweak label positioning and color
    if btn.Text then
        btn.Text:ClearAllPoints()
        btn.Text:SetPoint("LEFT", btn, "RIGHT", 8, 0)
        btn.Text:SetTextColor(ACCENT_R, ACCENT_G, ACCENT_B, 1)
    end

    local function Refresh()
        if btn:GetChecked() then
            btn.check:Show()
        else
            btn.check:Hide()
        end
    end

    btn:HookScript("OnEnter", function()
        btn.bg:SetColorTexture(unpack(CHECK_BG_HOVER))
    end)
    btn:HookScript("OnLeave", function()
        btn.bg:SetColorTexture(unpack(CHECK_BG))
    end)
    btn:HookScript("OnClick", Refresh)
    btn:HookScript("OnShow", Refresh)
    Refresh()
end

-- Minimal flat button skin
local function StyleFlatButton(btn)
    if not btn then return end
    btn:SetNormalTexture("")
    btn:SetPushedTexture("")
    btn:SetHighlightTexture("")
    btn:SetDisabledTexture("")

    local texList = {
        btn:GetNormalTexture(),
        btn:GetPushedTexture(),
        btn:GetHighlightTexture(),
        btn:GetDisabledTexture(),
    }
    for _, tex in ipairs(texList) do
        if tex then
            tex:SetTexture("")
            tex:Hide()
        end
    end

    if not btn.bg then
        btn.bg = btn:CreateTexture(nil, "BACKGROUND")
        btn.bg:SetAllPoints()
    end
    btn.bg:SetColorTexture(unpack(BUTTON_BG))

    if not btn.text then
        btn.text = btn:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        btn.text:SetPoint("CENTER")
    end
    btn.text:SetTextColor(unpack(BUTTON_TEXT))

    btn:HookScript("OnEnter", function()
        btn.bg:SetColorTexture(unpack(BUTTON_BG_HOVER))
        btn.text:SetTextColor(1, 1, 1, 1)
    end)
    btn:HookScript("OnLeave", function()
        btn.bg:SetColorTexture(unpack(BUTTON_BG))
        btn.text:SetTextColor(unpack(BUTTON_TEXT))
    end)
end

-- Minimal flat editbox for slider values
local function CreateSliderEditBox(parent, slider, minVal, maxVal, step)
    local editBox = CreateFrame("EditBox", nil, parent)
    editBox:SetSize(50, 22)
    editBox:SetAutoFocus(false)
    editBox:SetMaxLetters(5)
    editBox:SetNumeric(true)

    -- Background
    local bg = editBox:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.18, 0.18, 0.22, 1)

    -- Font
    editBox:SetFontObject("GameFontHighlight")
    editBox:SetTextInsets(5, 5, 0, 0)
    editBox:SetTextColor(0.95, 0.95, 0.98, 1)

    -- Disable default highlight texture
    if editBox.HighlightTexture then
        editBox.HighlightTexture:SetTexture(nil)
    end

    -- Create custom border frame that sits outside the editbox
    local borderFrame = CreateFrame("Frame", nil, editBox)
    borderFrame:SetAllPoints(editBox)
    borderFrame:SetFrameLevel(editBox:GetFrameLevel() + 1)

    local borderTop = borderFrame:CreateTexture(nil, "OVERLAY")
    borderTop:SetHeight(2)
    borderTop:SetPoint("TOPLEFT", editBox, "TOPLEFT", -1, 1)
    borderTop:SetPoint("TOPRIGHT", editBox, "TOPRIGHT", 1, 1)
    borderTop:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 0)

    local borderBottom = borderFrame:CreateTexture(nil, "OVERLAY")
    borderBottom:SetHeight(2)
    borderBottom:SetPoint("BOTTOMLEFT", editBox, "BOTTOMLEFT", -1, -1)
    borderBottom:SetPoint("BOTTOMRIGHT", editBox, "BOTTOMRIGHT", 1, -1)
    borderBottom:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 0)

    local borderLeft = borderFrame:CreateTexture(nil, "OVERLAY")
    borderLeft:SetWidth(2)
    borderLeft:SetPoint("TOPLEFT", editBox, "TOPLEFT", -1, 1)
    borderLeft:SetPoint("BOTTOMLEFT", editBox, "BOTTOMLEFT", -1, -1)
    borderLeft:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 0)

    local borderRight = borderFrame:CreateTexture(nil, "OVERLAY")
    borderRight:SetWidth(2)
    borderRight:SetPoint("TOPRIGHT", editBox, "TOPRIGHT", 1, 1)
    borderRight:SetPoint("BOTTOMRIGHT", editBox, "BOTTOMRIGHT", 1, -1)
    borderRight:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 0)

    editBox:SetScript("OnEnter", function()
        bg:SetColorTexture(0.22, 0.22, 0.26, 1)
    end)

    editBox:SetScript("OnLeave", function()
        bg:SetColorTexture(0.18, 0.18, 0.22, 1)
    end)

    editBox:SetScript("OnEditFocusGained", function()
        borderTop:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)
        borderBottom:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)
        borderLeft:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)
        borderRight:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)
    end)

    editBox:SetScript("OnEditFocusLost", function()
        borderTop:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 0)
        borderBottom:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 0)
        borderLeft:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 0)
        borderRight:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 0)
    end)

    editBox:SetScript("OnEnterPressed", function(self)
        local value = tonumber(self:GetText()) or slider:GetValue()
        value = math.max(minVal, math.min(maxVal, value))
        if step then
            value = math.floor((value / step) + 0.5) * step
        end
        slider:SetValue(value)
        self:ClearFocus()
    end)

    editBox:SetScript("OnEscapePressed", function(self)
        self:SetText(tostring(math.floor(slider:GetValue())))
        self:ClearFocus()
    end)

    return editBox
end

-- Create a dropdown menu
local function CreateDropdown(parent, width, options, getValue, setValue)
    local dropdown = CreateFrame("Button", nil, parent, "BackdropTemplate")
    dropdown:SetSize(width, 26)
    dropdown:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
    })
    dropdown:SetBackdropColor(0.12, 0.12, 0.15, 1)
    dropdown:SetBackdropBorderColor(0.25, 0.25, 0.3, 1)
    dropdown:RegisterForClicks("LeftButtonUp")

    local text = dropdown:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:SetPoint("LEFT", 8, 0)
    text:SetPoint("RIGHT", -20, 0)
    text:SetJustifyH("LEFT")
    text:SetTextColor(0.9, 0.9, 0.9)
    dropdown.text = text

    local arrow = dropdown:CreateTexture(nil, "ARTWORK")
    arrow:SetSize(12, 12)
    arrow:SetPoint("RIGHT", -6, 0)
    arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
    arrow:SetVertexColor(ACCENT_R, ACCENT_G, ACCENT_B)

    local function UpdateText()
        local val = getValue()
        for _, opt in ipairs(options) do
            if opt.value == val then
                text:SetText(opt.label)
                break
            end
        end
    end

    local menu
    dropdown:SetScript("OnClick", function(self)
        if menu and menu:IsShown() then
            menu:Hide()
            return
        end

        if not menu then
            menu = CreateFrame("Frame", nil, dropdown, "BackdropTemplate")
            menu:SetBackdrop({
                bgFile = "Interface\\Buttons\\WHITE8x8",
                edgeFile = "Interface\\Buttons\\WHITE8x8",
                edgeSize = 1,
            })
            menu:SetBackdropColor(0.12, 0.12, 0.15, 1)
            menu:SetBackdropBorderColor(ACCENT_R, ACCENT_G, ACCENT_B, 1)
            menu:SetFrameStrata("DIALOG")
            menu:SetFrameLevel(dropdown:GetFrameLevel() + 10)

            local buttons = {}
            for i, opt in ipairs(options) do
                local btn = CreateFrame("Button", nil, menu)
                btn:SetSize(width - 2, 24)
                btn:SetPoint("TOPLEFT", 1, -(i-1) * 24 - 1)

                local bg = btn:CreateTexture(nil, "BACKGROUND")
                bg:SetAllPoints()
                bg:SetColorTexture(0.12, 0.12, 0.15, 1)
                btn.bg = bg

                local label = btn:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
                label:SetPoint("LEFT", 8, 0)
                label:SetText(opt.label)
                label:SetTextColor(0.85, 0.85, 0.9)
                btn.label = label

                btn:SetScript("OnEnter", function()
                    bg:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 0.3)
                end)
                btn:SetScript("OnLeave", function()
                    bg:SetColorTexture(0.12, 0.12, 0.15, 1)
                end)
                btn:SetScript("OnClick", function()
                    setValue(opt.value)
                    UpdateText()
                    menu:Hide()
                end)

                table.insert(buttons, btn)
            end

            menu:SetSize(width, #options * 24 + 2)
            menu:SetPoint("TOP", dropdown, "BOTTOM", 0, 0)
            menu:Hide()

            menu:SetScript("OnShow", function()
                menu:SetFrameStrata("DIALOG")
            end)
        end

        menu:Show()
    end)

    dropdown:SetScript("OnEnter", function()
        dropdown:SetBackdropBorderColor(ACCENT_R, ACCENT_G, ACCENT_B, 1)
    end)
    dropdown:SetScript("OnLeave", function()
        dropdown:SetBackdropBorderColor(0.25, 0.25, 0.3, 1)
    end)

    dropdown:EnableMouse(true)
    UpdateText()

    -- Add a refresh method to the dropdown
    dropdown.Refresh = UpdateText

    return dropdown
end

-- Create Settings Window
local function CreateSettingsWindow()
    -- Main window frame (flat, no Blizzard chrome)
    local window = CreateFrame("Frame", "DealrSettingsWindow", UIParent, "BackdropTemplate")
    window:SetSize(900, 600)
    window:SetPoint("CENTER")
    window:SetMovable(true)
    window:EnableMouse(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", window.StopMovingOrSizing)
    window:SetFrameStrata("DIALOG")
    window:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeSize = 1,
        insets = { left = 0, right = 0, top = 0, bottom = 0 }
    })
    window:SetBackdropColor(0.05, 0.05, 0.07, 0.98)
    window:SetBackdropBorderColor(0, 0, 0, 1)
    window:Hide()

    -- Simple header strip
    local header = window:CreateTexture(nil, "ARTWORK")
    header:SetPoint("TOPLEFT", window, "TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", window, "TOPRIGHT", -1, -1)
    header:SetHeight(28)
    header:SetColorTexture(0.08, 0.08, 0.12, 0.98)

    -- Register with UISpecialFrames so ESC key closes the window
    table.insert(UISpecialFrames, "DealrSettingsWindow")

    -- Logo icon in header
    local logo = window:CreateTexture(nil, "OVERLAY")
    logo:SetSize(20, 20)
    logo:SetPoint("LEFT", header, "LEFT", 8, 0)
    logo:SetTexture("Interface\\AddOns\\Dealr\\logo.tga")

    -- Title
    window.title = window:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    window.title:SetPoint("LEFT", logo, "RIGHT", 6, 0)
    window.title:SetText("Dealr")

    -- Version in title bar
    local versionText = window:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    versionText:SetPoint("RIGHT", header, "RIGHT", -28, 0)
    versionText:SetText("|cFF7C4DFFv" .. Dealr.Version .. "|r")

    -- Session reset button (TSM-style)
    local sessionResetBtn = CreateFrame("Button", nil, window)
    sessionResetBtn:SetSize(94, 20)
    sessionResetBtn:SetPoint("RIGHT", versionText, "LEFT", -10, 0)

    -- Background
    local bg = sessionResetBtn:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.18, 0.18, 0.22, 1)
    sessionResetBtn.bg = bg

    -- Text
    local btnText = sessionResetBtn:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    btnText:SetPoint("CENTER")
    btnText:SetTextColor(0.95, 0.95, 0.98, 1)
    btnText:SetText("Reset Session")
    sessionResetBtn.text = btnText

    -- Hover effects
    sessionResetBtn:SetScript("OnEnter", function(self)
        bg:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)
        btnText:SetTextColor(1, 1, 1, 1)
    end)
    sessionResetBtn:SetScript("OnLeave", function(self)
        bg:SetColorTexture(0.18, 0.18, 0.22, 1)
        btnText:SetTextColor(0.95, 0.95, 0.98, 1)
    end)

    -- Click action
    sessionResetBtn:SetScript("OnClick", function()
        DealrDB.sessionTotalGold = 0
        if Dealr.floatingWhitelistFrame and Dealr.floatingWhitelistFrame.UpdateValue then
            Dealr.floatingWhitelistFrame:UpdateValue()
        end
        Dealr:Print("Session total reset")
    end)

    -- Flat close button (TSM-style) using a font glyph
    local closeBtn = CreateFrame("Button", nil, window)
    closeBtn:SetSize(20, 20)
    closeBtn:SetPoint("TOPRIGHT", window, "TOPRIGHT", -6, -6)

    closeBtn.text = closeBtn:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    closeBtn.text:SetPoint("CENTER")
    closeBtn.text:SetText("X")
    closeBtn.text:SetTextColor(0.9, 0.9, 0.95, 1)
    closeBtn.text:SetShadowColor(0, 0, 0, 0.6)
    closeBtn.text:SetShadowOffset(0, -1)

    closeBtn:SetScript("OnEnter", function()
        closeBtn.text:SetTextColor(1, 1, 1, 1)
    end)
    closeBtn:SetScript("OnLeave", function()
        closeBtn.text:SetTextColor(0.9, 0.9, 0.95, 1)
    end)
    closeBtn:SetScript("OnClick", function()
        window:Hide()
    end)

    -- Left sidebar background
    local sidebar = CreateFrame("Frame", nil, window, "BackdropTemplate")
    sidebar:SetPoint("TOPLEFT", window, "TOPLEFT", 4, -27)
    sidebar:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 4, 4)
    sidebar:SetWidth(150)
    sidebar:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        tile = true, tileSize = 16,
        insets = { left = 0, right = 0, top = 0, bottom = 0 }
    })
    sidebar:SetBackdropColor(0.12, 0.12, 0.15, 1)
    sidebar:SetBackdropBorderColor(0, 0, 0, 0)

    -- Content area background
    local contentBg = CreateFrame("Frame", nil, window, "BackdropTemplate")
    contentBg:SetPoint("TOPLEFT", sidebar, "TOPRIGHT", 0, 0)
    contentBg:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -4, 4)
    contentBg:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        tile = true, tileSize = 16,
        insets = { left = 0, right = 0, top = 0, bottom = 0 }
    })
    contentBg:SetBackdropColor(0.08, 0.08, 0.1, 1)
    contentBg:SetBackdropBorderColor(0, 0, 0, 0)

    -- Content container (no scroll frame needed)
    local content = CreateFrame("Frame", nil, contentBg)
    content:SetPoint("TOPLEFT", contentBg, "TOPLEFT", 12, -12)
    content:SetPoint("BOTTOMRIGHT", contentBg, "BOTTOMRIGHT", -12, 8)

    -- Store references for category switching
    window.content = content
    window.categoryFrames = {} -- Store frames to reuse
    window.currentCategory = "general" -- Track current category

    -- Category buttons data
    local categories = {
        {name = "General", key = "general"},
        {name = "Whitelist", key = "whitelist"},
        {name = "About", key = "about"}
    }

    -- Function to clear all category content
    local function ClearContent()
        for key, frames in pairs(window.categoryFrames) do
            for _, frame in ipairs(frames) do
                frame:Hide()
            end
        end
    end

    -- Function to destroy frames for a specific category
    local function DestroyCategory(category)
        if window.categoryFrames[category] then
            for _, frame in ipairs(window.categoryFrames[category]) do
                frame:SetParent(nil)
                frame = nil
            end
            window.categoryFrames[category] = {}
        end
    end

    -- Function to create content for each category
    local function ShowCategory(category)
        -- Clear all content first
        ClearContent()

        -- For whitelist, destroy old frames to prevent stacking
        if category == "whitelist" then
            DestroyCategory("whitelist")
        end

        -- Initialize storage for this category if needed
        if not window.categoryFrames[category] then
            window.categoryFrames[category] = {}
        end

        -- Show existing frames for this category
        for _, frame in ipairs(window.categoryFrames[category]) do
            frame:Show()
        end

        -- Refresh cached settings values
        if category == "general" then
            -- Refresh checkboxes
            if window.enableCheckbox then
                window.enableCheckbox:SetChecked(DealrDB.enabled)
            end
            if window.grayCheckbox then
                window.grayCheckbox:SetChecked(DealrDB.sellGray)
            end
            if window.quietCheckbox then
                window.quietCheckbox:SetChecked(DealrDB.quietMode)
            end
            if window.tsmCheckbox then
                window.tsmCheckbox:SetChecked(DealrDB.tsmCheckEnabled)
            end
            -- Refresh TSM threshold slider
            if window.tsmThresholdSlider then
                local savedValue = DealrDB.tsmThresholdPercent or 120
                window.tsmThresholdSlider:SetValue(savedValue)
                if window.tsmThresholdEditBox then
                    window.tsmThresholdEditBox:SetText(tostring(savedValue))
                end
                if window.tsmThresholdValueText then
                    window.tsmThresholdValueText:SetText(string.format("Warn if AH value is %d%% or more of vendor price", savedValue))
                end
            end
        elseif category == "whitelist" then
            -- Refresh icon size slider
            if window.iconSizeSlider then
                local savedSize = DealrDB.floatingWhitelist.iconSize
                window.iconSizeSlider:SetValue(savedSize)
                if window.iconSizeLabel then
                    window.iconSizeLabel:SetText("Icon Size: " .. savedSize .. "px")
                end
            end
        end

        -- If frames already exist and we're not refreshing whitelist, don't recreate them
        if #window.categoryFrames[category] > 0 and category ~= "whitelist" then
            return
        end

        window.currentCategory = category

        local yOffset = -20
        local frames = window.categoryFrames[category]

        if category == "general" then
            -- General Settings Header
            local header = content:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
            header:SetPoint("TOPLEFT", content, "TOPLEFT", 8, yOffset)
            header:SetText("|cFF7C4DFFGeneral Settings|r")
            table.insert(frames, header)
            yOffset = yOffset - 35

            -- Enable checkbox
            local enableCheck = CreateFrame("CheckButton", nil, content, "InterfaceOptionsCheckButtonTemplate")
            enableCheck:SetPoint("TOPLEFT", content, "TOPLEFT", 8, yOffset)
            enableCheck.Text:SetText("Enable Dealr")
            enableCheck:SetChecked(DealrDB.enabled)
            enableCheck:SetScript("OnClick", function(self)
                DealrDB.enabled = self:GetChecked()
                Dealr:PrintSetting(DealrDB.enabled and "Enabled" or "Disabled")
            end)
            StyleCheckButton(enableCheck)
            window.enableCheckbox = enableCheck  -- Store reference for updates
            table.insert(frames, enableCheck)
            yOffset = yOffset - 25

            local enableDesc = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            enableDesc:SetPoint("TOPLEFT", content, "TOPLEFT", 32, yOffset)
            enableDesc:SetPoint("RIGHT", content, "RIGHT", -8, 0)
            enableDesc:SetJustifyH("LEFT")
            enableDesc:SetTextColor(0.7, 0.7, 0.7)
            enableDesc:SetText("Enable or disable Dealr functionality.")
            table.insert(frames, enableDesc)
            yOffset = yOffset - 40

            -- Gray items checkbox
            local grayCheck = CreateFrame("CheckButton", nil, content, "InterfaceOptionsCheckButtonTemplate")
            grayCheck:SetPoint("TOPLEFT", content, "TOPLEFT", 8, yOffset)
            grayCheck.Text:SetText("Sell junk")
            grayCheck:SetChecked(DealrDB.sellGray)
            grayCheck:SetScript("OnClick", function(self)
                DealrDB.sellGray = self:GetChecked()
            end)
            StyleCheckButton(grayCheck)
            window.grayCheckbox = grayCheck
            table.insert(frames, grayCheck)
            yOffset = yOffset - 25

            local grayDesc = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            grayDesc:SetPoint("TOPLEFT", content, "TOPLEFT", 32, yOffset)
            grayDesc:SetPoint("RIGHT", content, "RIGHT", -8, 0)
            grayDesc:SetJustifyH("LEFT")
            grayDesc:SetTextColor(0.7, 0.7, 0.7)
            grayDesc:SetText("Automatically sell all |cFF9D9D9Dgray|r (poor quality) items to vendors.")
            table.insert(frames, grayDesc)
            yOffset = yOffset - 40

            -- Quiet mode checkbox
            local quietCheck = CreateFrame("CheckButton", nil, content, "InterfaceOptionsCheckButtonTemplate")
            quietCheck:SetPoint("TOPLEFT", content, "TOPLEFT", 8, yOffset)
            quietCheck.Text:SetText("Quiet mode")
            quietCheck:SetChecked(DealrDB.quietMode)
            quietCheck:SetScript("OnClick", function(self)
                DealrDB.quietMode = self:GetChecked()
                if not DealrDB.quietMode then
                    Dealr:PrintSetting("Chat messages enabled")
                end
            end)
            StyleCheckButton(quietCheck)
            window.quietCheckbox = quietCheck
            table.insert(frames, quietCheck)
            yOffset = yOffset - 25

            local quietDesc = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            quietDesc:SetPoint("TOPLEFT", content, "TOPLEFT", 32, yOffset)
            quietDesc:SetPoint("RIGHT", content, "RIGHT", -8, 0)
            quietDesc:SetJustifyH("LEFT")
            quietDesc:SetTextColor(0.7, 0.7, 0.7)
            quietDesc:SetText("Suppress all chat messages from Dealr (items added/removed, sales, etc.).")
            table.insert(frames, quietDesc)
            yOffset = yOffset - 40

            -- Add more settings here as needed
            yOffset = yOffset - 50

            -- TSM Integration Section
            local tsmHeader = content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
            tsmHeader:SetPoint("TOPLEFT", content, "TOPLEFT", 8, yOffset)
            tsmHeader:SetText("|cFF7C4DFFTradeSkillMaster Integration|r")
            table.insert(frames, tsmHeader)
            yOffset = yOffset - 25

            -- TSM Check checkbox
            local tsmCheck = CreateFrame("CheckButton", nil, content, "InterfaceOptionsCheckButtonTemplate")
            tsmCheck:SetPoint("TOPLEFT", content, "TOPLEFT", 8, yOffset)
            tsmCheck.Text:SetText("Check TSM prices before selling")
            tsmCheck:SetChecked(DealrDB.tsmCheckEnabled)
            tsmCheck:SetScript("OnClick", function(self)
                DealrDB.tsmCheckEnabled = self:GetChecked()
            end)
            StyleCheckButton(tsmCheck)
            window.tsmCheckbox = tsmCheck
            table.insert(frames, tsmCheck)
            yOffset = yOffset - 25

            local tsmDesc = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            tsmDesc:SetPoint("TOPLEFT", content, "TOPLEFT", 32, yOffset)
            tsmDesc:SetPoint("RIGHT", content, "RIGHT", -8, 0)
            tsmDesc:SetJustifyH("LEFT")
            tsmDesc:SetTextColor(0.7, 0.7, 0.7)
            tsmDesc:SetText("If TradeSkillMaster is installed, warn before vendoring items worth more on the Auction House.")
            table.insert(frames, tsmDesc)
            yOffset = yOffset - 40

            -- TSM Threshold slider
            local tsmSliderLabel = content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
            tsmSliderLabel:SetPoint("TOPLEFT", content, "TOPLEFT", 8, yOffset)
            tsmSliderLabel:SetText("AH Value Threshold:")
            tsmSliderLabel:SetTextColor(ACCENT_R, ACCENT_G, ACCENT_B, 1)
            table.insert(frames, tsmSliderLabel)
            yOffset = yOffset - 30

            -- Create custom slider
            local tsmSlider = CreateFrame("Slider", nil, content)
            tsmSlider:SetPoint("TOPLEFT", content, "TOPLEFT", 20, yOffset)
            tsmSlider:SetSize(240, 18)
            tsmSlider:SetOrientation("HORIZONTAL")
            tsmSlider:SetMinMaxValues(100, 300)
            tsmSlider:SetValueStep(10)
            tsmSlider:SetObeyStepOnDrag(true)
            tsmSlider:EnableMouseWheel(true)

            -- Slider background track
            local sliderBg = tsmSlider:CreateTexture(nil, "BACKGROUND")
            sliderBg:SetPoint("CENTER")
            sliderBg:SetSize(240, 4)
            sliderBg:SetColorTexture(0.18, 0.18, 0.22, 1)

            -- Slider thumb
            local thumb = tsmSlider:CreateTexture(nil, "OVERLAY")
            thumb:SetSize(14, 18)
            thumb:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)
            tsmSlider:SetThumbTexture(thumb)

            -- EditBox for manual input
            local tsmEditBox = CreateSliderEditBox(content, tsmSlider, 100, 300, 10)
            tsmEditBox:SetPoint("LEFT", tsmSlider, "RIGHT", 10, 0)
            tsmEditBox:SetText(tostring(DealrDB.tsmThresholdPercent or 120))
            table.insert(frames, tsmEditBox)

            -- Low/High labels
            local lowText = tsmSlider:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
            lowText:SetPoint("TOPLEFT", tsmSlider, "BOTTOMLEFT", 0, -2)
            lowText:SetText("100%")
            lowText:SetTextColor(0.7, 0.7, 0.7)

            local highText = tsmSlider:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
            highText:SetPoint("TOPRIGHT", tsmSlider, "BOTTOMRIGHT", 0, -2)
            highText:SetText("300%")
            highText:SetTextColor(0.7, 0.7, 0.7)

            -- Value display
            local sliderValue = content:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            sliderValue:SetPoint("TOP", tsmSlider, "BOTTOM", 0, -20)
            sliderValue:SetText(string.format("Warn if AH value is %d%% or more of vendor price", DealrDB.tsmThresholdPercent or 120))
            sliderValue:SetTextColor(0.95, 0.95, 0.98, 1)
            table.insert(frames, sliderValue)

            -- Hover effect for thumb
            tsmSlider:SetScript("OnEnter", function(self)
                thumb:SetColorTexture(1, 1, 1, 1)
            end)
            tsmSlider:SetScript("OnLeave", function(self)
                thumb:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)
            end)

            tsmSlider:SetScript("OnValueChanged", function(self, value)
                DealrDB.tsmThresholdPercent = value
                sliderValue:SetText(string.format("Warn if AH value is %d%% or more of vendor price", value))
                tsmEditBox:SetText(tostring(math.floor(value)))
            end)

            tsmSlider:SetScript("OnMouseWheel", function(self, delta)
                local value = self:GetValue()
                if delta > 0 then
                    self:SetValue(math.min(300, value + 10))
                else
                    self:SetValue(math.max(100, value - 10))
                end
            end)

            -- Set initial value after OnValueChanged is registered
            tsmSlider:SetValue(DealrDB.tsmThresholdPercent or 120)

            table.insert(frames, tsmSlider)
            -- Store reference to refresh later
            window.tsmThresholdSlider = tsmSlider
            window.tsmThresholdEditBox = tsmEditBox
            window.tsmThresholdValueText = sliderValue
            yOffset = yOffset - 60

            content:SetHeight(math.abs(yOffset) + 40)

        elseif category == "whitelist" then
            -- Whitelist Header
            local header = content:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
            header:SetPoint("TOPLEFT", content, "TOPLEFT", 8, yOffset)
            header:SetText("|cFF7C4DFFWhitelisted Items|r")
            table.insert(frames, header)
            yOffset = yOffset - 40

            -- Info text
            local infoText = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            infoText:SetPoint("TOPLEFT", content, "TOPLEFT", 8, yOffset)
            infoText:SetPoint("RIGHT", content, "RIGHT", -8, 0)
            infoText:SetJustifyH("LEFT")
            infoText:SetTextColor(0.7, 0.7, 0.7)
            infoText:SetText("Alt+click items in your bags to add or remove them from the auto-sell list.")
            table.insert(frames, infoText)
            yOffset = yOffset - 50

            -- Create two-column layout
            local leftColumn = CreateFrame("Frame", nil, content)
            leftColumn:SetPoint("TOPLEFT", content, "TOPLEFT", 8, yOffset)
            leftColumn:SetSize(310, 450)
            table.insert(frames, leftColumn)

            local rightColumnScroll = CreateFrame("ScrollFrame", nil, content, "UIPanelScrollFrameTemplate")
            rightColumnScroll:SetPoint("TOPLEFT", leftColumn, "TOPRIGHT", 20, 0)
            rightColumnScroll:SetSize(370, 450)
            rightColumnScroll:EnableMouseWheel(true)
            rightColumnScroll:SetScript("OnMouseWheel", function(self, delta)
                local scrollBar = self.ScrollBar
                if not scrollBar then return end
                local current = scrollBar:GetValue()
                local minVal, maxVal = scrollBar:GetMinMaxValues()
                local step = 20
                local newValue = current - (delta * step)
                if newValue < minVal then
                    newValue = minVal
                elseif newValue > maxVal then
                    newValue = maxVal
                end
                scrollBar:SetValue(newValue)
            end)

            -- Style the scrollbar with TSM theme
            local rightScrollBar = rightColumnScroll.ScrollBar
            if rightScrollBar then
                -- Hide default textures
                if rightScrollBar.ScrollUpButton then
                    rightScrollBar.ScrollUpButton:SetAlpha(0)
                end
                if rightScrollBar.ScrollDownButton then
                    rightScrollBar.ScrollDownButton:SetAlpha(0)
                end

                -- Style track
                local track = rightScrollBar:CreateTexture(nil, "BACKGROUND")
                track:SetPoint("TOPLEFT", rightScrollBar, "TOPLEFT", 4, -16)
                track:SetPoint("BOTTOMRIGHT", rightScrollBar, "BOTTOMRIGHT", -4, 16)
                track:SetColorTexture(0.12, 0.12, 0.15, 1)

                -- Style thumb
                local thumb = rightScrollBar.ThumbTexture
                if thumb then
                    thumb:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)

                    rightScrollBar:HookScript("OnEnter", function()
                        thumb:SetColorTexture(1, 1, 1, 1)
                    end)
                    rightScrollBar:HookScript("OnLeave", function()
                        thumb:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)
                    end)
                end
            end
            table.insert(frames, rightColumnScroll)

            local rightColumn = CreateFrame("Frame", nil, rightColumnScroll)
            rightColumn:SetWidth(350)
            rightColumn:SetHeight(1)
            rightColumnScroll:SetScrollChild(rightColumn)
            table.insert(frames, rightColumn)

            -- LEFT COLUMN: Marked Items List
            local leftYOffset = 0
            local itemsHeader = leftColumn:CreateFontString(nil, "ARTWORK", "GameFontNormal")
            itemsHeader:SetPoint("TOPLEFT", leftColumn, "TOPLEFT", 0, leftYOffset)
            itemsHeader:SetText("|cFFFFFFFFMarked Items:|r")
            table.insert(frames, itemsHeader)
            leftYOffset = leftYOffset - 30

            -- List whitelisted items
            local hasItems = DealrDB.autoSellItems and next(DealrDB.autoSellItems)
            if hasItems then
                -- Create a container for scrollable items list
                local itemListContainer = CreateFrame("Frame", nil, leftColumn)
                itemListContainer:SetPoint("TOPLEFT", leftColumn, "TOPLEFT", 0, leftYOffset)
                itemListContainer:SetPoint("BOTTOMRIGHT", leftColumn, "BOTTOMRIGHT", 0, 0)
                table.insert(frames, itemListContainer)

                local itemListScrollFrame = CreateFrame("ScrollFrame", nil, itemListContainer, "UIPanelScrollFrameTemplate")
                itemListScrollFrame:SetPoint("TOPLEFT", itemListContainer, "TOPLEFT", 0, 0)
                itemListScrollFrame:SetPoint("BOTTOMRIGHT", itemListContainer, "BOTTOMRIGHT", -18, 0)
                table.insert(frames, itemListScrollFrame)

                -- Style the scrollbar with TSM theme
                local scrollBar = itemListScrollFrame.ScrollBar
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
                        thumb:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)

                        scrollBar:HookScript("OnEnter", function()
                            thumb:SetColorTexture(1, 1, 1, 1)
                        end)
                        scrollBar:HookScript("OnLeave", function()
                            thumb:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)
                        end)
                    end
                end

                local itemListContent = CreateFrame("Frame", nil, itemListScrollFrame)
                itemListContent:SetWidth(itemListScrollFrame:GetWidth())
                itemListContent:SetHeight(1)
                itemListScrollFrame:SetScrollChild(itemListContent)
                table.insert(frames, itemListContent)

                -- Collect items and sort for consistent ordering
                local itemList = {}
                for itemID in pairs(DealrDB.autoSellItems) do
                    -- Skip items that are one-time type and have already been sold
                    if not ((Dealr:IsEquippable(itemID) or Dealr:IsOneTimeUse(itemID)) and DealrDB.soldOnceItems and DealrDB.soldOnceItems[itemID]) then
                        table.insert(itemList, itemID)
                    end
                end
                table.sort(itemList)

                local itemYOffset = 0
                local rowIndex = 0
                for _, itemID in ipairs(itemList) do
                    rowIndex = rowIndex + 1
                    local itemName = C_Item.GetItemNameByID(itemID)
                    local itemQuality = C_Item.GetItemQualityByID(itemID)
                    local r, g, b
                    if itemQuality then
                        r, g, b = C_Item.GetItemQualityColor(itemQuality)
                    end

                    -- Create item frame
                    local itemFrame = CreateFrame("Frame", nil, itemListContent)
                    itemFrame:SetSize(280, 24)
                    itemFrame:SetPoint("TOPLEFT", itemListContent, "TOPLEFT", 0, itemYOffset)
                    table.insert(frames, itemFrame)

                    -- Alternating row shading for readability
                    local bg = itemFrame:CreateTexture(nil, "BACKGROUND")
                    bg:SetAllPoints()
                    if (rowIndex % 2) == 0 then
                        bg:SetColorTexture(0.10, 0.10, 0.12, 1)
                    else
                        bg:SetColorTexture(0.12, 0.12, 0.14, 1)
                    end

                    -- Icon
                    local iconTexture = itemFrame:CreateTexture(nil, "ARTWORK")
                    iconTexture:SetSize(20, 20)
                    iconTexture:SetPoint("LEFT", itemFrame, "LEFT", 2, 0)
                    local icon = C_Item.GetItemIconByID and C_Item.GetItemIconByID(itemID)
                    if not icon then
                        icon = 134400
                    end
                    iconTexture:SetTexture(icon)

                    -- Item name
                    local nameStr = itemFrame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
                    nameStr:SetPoint("LEFT", iconTexture, "RIGHT", 6, 0)
                    nameStr:SetWidth(260)
                    nameStr:SetJustifyH("LEFT")
                    if r and g and b then
                        nameStr:SetTextColor(r, g, b)
                    end
                    nameStr:SetText(itemName or ("Item " .. itemID))

                    -- Remove button
                    local removeBtn = CreateFrame("Button", nil, itemFrame)
                    removeBtn:SetSize(70, 20)
                    removeBtn:SetPoint("RIGHT", itemFrame, "RIGHT", 0, 0)
                    removeBtn.text = removeBtn.text or removeBtn:CreateFontString(nil, "ARTWORK", "GameFontNormal")
                    removeBtn.text:SetText("Remove")
                    removeBtn.text:SetPoint("CENTER")
                    removeBtn:SetScript("OnClick", function()
                        Dealr:ToggleItemAutoSell(itemID)
                        C_Timer.After(0.05, function()
                            ShowCategory("whitelist")
                        end)
                    end)
                    StyleFlatButton(removeBtn)
                    table.insert(frames, removeBtn)

                    itemYOffset = itemYOffset - 28
                end

                itemListContent:SetHeight(math.abs(itemYOffset))
            else
                local emptyText = leftColumn:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
                emptyText:SetPoint("TOPLEFT", leftColumn, "TOPLEFT", 0, leftYOffset)
                emptyText:SetTextColor(0.7, 0.7, 0.7)
                emptyText:SetText("No items marked for auto-selling yet.")
                table.insert(frames, emptyText)
            end

            -- RIGHT COLUMN: Floating Display Settings
            local rightYOffset = 0
            local floatingHeader = rightColumn:CreateFontString(nil, "ARTWORK", "GameFontNormal")
            floatingHeader:SetPoint("TOPLEFT", rightColumn, "TOPLEFT", 0, rightYOffset)
            floatingHeader:SetText("|cFFFFFFFFDisplay:|r")
            table.insert(frames, floatingHeader)
            rightYOffset = rightYOffset - 30

            -- Floating Info text
            local floatingInfo = rightColumn:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            floatingInfo:SetPoint("TOPLEFT", rightColumn, "TOPLEFT", 0, rightYOffset)
            floatingInfo:SetPoint("RIGHT", rightColumn, "RIGHT", 0, 0)
            floatingInfo:SetJustifyH("LEFT")
            floatingInfo:SetTextColor(0.7, 0.7, 0.7)
            floatingInfo:SetText("Display a movable frame showing whitelisted item icons. Alt+click icons to remove items.")
            table.insert(frames, floatingInfo)
            rightYOffset = rightYOffset - 50

            -- Ensure floatingWhitelist exists
            if not DealrDB.floatingWhitelist then
                DealrDB.floatingWhitelist = {
                    enabled = true,
                    locked = false,
                    hideInCombat = true,
                    iconSize = 32,
                    columns = 4,
                    rows = 4,
                    x = 100,
                    y = 100
                }
            end

            -- Enable checkbox
            local enableCheck = CreateFrame("CheckButton", nil, rightColumn, "InterfaceOptionsCheckButtonTemplate")
            enableCheck:SetPoint("TOPLEFT", rightColumn, "TOPLEFT", 0, rightYOffset)
            enableCheck.Text:SetText("Enable Display Frame")
            enableCheck:SetChecked(DealrDB.floatingWhitelist.enabled)
            enableCheck:SetScript("OnClick", function(self)
                DealrDB.floatingWhitelist.enabled = self:GetChecked()
                if DealrDB.floatingWhitelist.enabled and Dealr.floatingWhitelistFrame then
                    Dealr.floatingWhitelistFrame:Show()
                    Dealr:UpdateFloatingWhitelist()
                elseif Dealr.floatingWhitelistFrame then
                    Dealr.floatingWhitelistFrame:Hide()
                end
            end)
            StyleCheckButton(enableCheck)
            table.insert(frames, enableCheck)
            rightYOffset = rightYOffset - 30

            -- Unlock Display checkbox
            local lockCheck = CreateFrame("CheckButton", nil, rightColumn, "InterfaceOptionsCheckButtonTemplate")
            lockCheck:SetPoint("TOPLEFT", rightColumn, "TOPLEFT", 0, rightYOffset)
            lockCheck.Text:SetText("Unlock Display")
            lockCheck:SetChecked(not DealrDB.floatingWhitelist.locked)
            lockCheck:SetScript("OnClick", function(self)
                DealrDB.floatingWhitelist.locked = not self:GetChecked()
                if Dealr.floatingWhitelistFrame then
                    Dealr.floatingWhitelistFrame:ApplySettings()
                    if not DealrDB.floatingWhitelist.locked then
                        Dealr.floatingWhitelistFrame:ShowHighlight()
                    else
                        Dealr.floatingWhitelistFrame:HideHighlight()
                    end
                end
            end)
            StyleCheckButton(lockCheck)
            table.insert(frames, lockCheck)
            rightYOffset = rightYOffset - 30

            -- Hide in combat checkbox
            local combatCheck = CreateFrame("CheckButton", nil, rightColumn, "InterfaceOptionsCheckButtonTemplate")
            combatCheck:SetPoint("TOPLEFT", rightColumn, "TOPLEFT", 0, rightYOffset)
            combatCheck.Text:SetText("Hide in Combat")
            combatCheck:SetChecked(DealrDB.floatingWhitelist.hideInCombat)
            combatCheck:SetScript("OnClick", function(self)
                DealrDB.floatingWhitelist.hideInCombat = self:GetChecked()
            end)
            StyleCheckButton(combatCheck)
            table.insert(frames, combatCheck)
            rightYOffset = rightYOffset - 30

            -- Show Value checkbox
            local showValueCheck = CreateFrame("CheckButton", nil, rightColumn, "InterfaceOptionsCheckButtonTemplate")
            showValueCheck:SetPoint("TOPLEFT", rightColumn, "TOPLEFT", 0, rightYOffset)
            showValueCheck.Text:SetText("Show Value")
            showValueCheck:SetChecked(DealrDB.floatingWhitelist.showValue ~= false)
            showValueCheck:SetScript("OnClick", function(self)
                DealrDB.floatingWhitelist.showValue = self:GetChecked()
                if Dealr.floatingWhitelistFrame then
                    Dealr.floatingWhitelistFrame:UpdateIconGrid()
                end
            end)
            StyleCheckButton(showValueCheck)
            table.insert(frames, showValueCheck)
            rightYOffset = rightYOffset - 24

            -- Show Session checkbox
            local showSessionCheck = CreateFrame("CheckButton", nil, rightColumn, "InterfaceOptionsCheckButtonTemplate")
            showSessionCheck:SetPoint("TOPLEFT", rightColumn, "TOPLEFT", 0, rightYOffset)
            showSessionCheck.Text:SetText("Show Session")
            showSessionCheck:SetChecked(DealrDB.floatingWhitelist.showSession ~= false)
            showSessionCheck:SetScript("OnClick", function(self)
                DealrDB.floatingWhitelist.showSession = self:GetChecked()
                if Dealr.floatingWhitelistFrame then
                    Dealr.floatingWhitelistFrame:UpdateIconGrid()
                end
            end)
            StyleCheckButton(showSessionCheck)
            table.insert(frames, showSessionCheck)
            rightYOffset = rightYOffset - 34

            -- Icon size slider
            local iconSizeLabel = rightColumn:CreateFontString(nil, "ARTWORK", "GameFontNormal")
            iconSizeLabel:SetPoint("TOPLEFT", rightColumn, "TOPLEFT", 0, rightYOffset)
            iconSizeLabel:SetText("Icon Size: " .. DealrDB.floatingWhitelist.iconSize .. "px")
            iconSizeLabel:SetTextColor(ACCENT_R, ACCENT_G, ACCENT_B, 1)
            table.insert(frames, iconSizeLabel)
            rightYOffset = rightYOffset - 20

            local iconSizeSlider = CreateFrame("Slider", nil, rightColumn)
            iconSizeSlider:SetPoint("TOPLEFT", rightColumn, "TOPLEFT", 0, rightYOffset)
            iconSizeSlider:SetSize(240, 18)
            iconSizeSlider:SetOrientation("HORIZONTAL")
            iconSizeSlider:SetMinMaxValues(16, 64)
            iconSizeSlider:SetValue(DealrDB.floatingWhitelist.iconSize)
            iconSizeSlider:SetValueStep(4)
            iconSizeSlider:SetObeyStepOnDrag(true)
            iconSizeSlider:EnableMouseWheel(true)

            local iconSizeBg = iconSizeSlider:CreateTexture(nil, "BACKGROUND")
            iconSizeBg:SetPoint("CENTER")
            iconSizeBg:SetSize(240, 4)
            iconSizeBg:SetColorTexture(0.18, 0.18, 0.22, 1)

            local iconSizeThumb = iconSizeSlider:CreateTexture(nil, "OVERLAY")
            iconSizeThumb:SetSize(14, 18)
            iconSizeThumb:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)
            iconSizeSlider:SetThumbTexture(iconSizeThumb)

            iconSizeSlider:SetScript("OnEnter", function(self)
                iconSizeThumb:SetColorTexture(1, 1, 1, 1)
            end)
            iconSizeSlider:SetScript("OnLeave", function(self)
                iconSizeThumb:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)
            end)

            iconSizeSlider:SetScript("OnValueChanged", function(self, value)
                value = math.floor(value)
                DealrDB.floatingWhitelist.iconSize = value
                iconSizeLabel:SetText("Icon Size: " .. value .. "px")
                if Dealr.floatingWhitelistFrame then
                    Dealr.floatingWhitelistFrame:UpdateIconGrid()
                end
            end)

            iconSizeSlider:SetScript("OnMouseWheel", function(self, delta)
                local value = self:GetValue()
                if delta > 0 then
                    self:SetValue(math.min(64, value + 4))
                else
                    self:SetValue(math.max(16, value - 4))
                end
            end)

            table.insert(frames, iconSizeSlider)
            window.iconSizeSlider = iconSizeSlider
            window.iconSizeLabel = iconSizeLabel
            rightYOffset = rightYOffset - 32

            -- Columns slider
            local colsLabel = rightColumn:CreateFontString(nil, "ARTWORK", "GameFontNormal")
            colsLabel:SetPoint("TOPLEFT", rightColumn, "TOPLEFT", 0, rightYOffset)
            colsLabel:SetText("Columns: " .. DealrDB.floatingWhitelist.columns)
            colsLabel:SetTextColor(ACCENT_R, ACCENT_G, ACCENT_B, 1)
            table.insert(frames, colsLabel)
            rightYOffset = rightYOffset - 20

            local colsSlider = CreateFrame("Slider", nil, rightColumn)
            colsSlider:SetPoint("TOPLEFT", rightColumn, "TOPLEFT", 0, rightYOffset)
            colsSlider:SetSize(240, 18)
            colsSlider:SetOrientation("HORIZONTAL")
            colsSlider:SetMinMaxValues(6, 12)
            colsSlider:SetValue(DealrDB.floatingWhitelist.columns)
            colsSlider:SetValueStep(1)
            colsSlider:SetObeyStepOnDrag(true)
            colsSlider:EnableMouseWheel(true)

            local colsBg = colsSlider:CreateTexture(nil, "BACKGROUND")
            colsBg:SetPoint("CENTER")
            colsBg:SetSize(240, 4)
            colsBg:SetColorTexture(0.18, 0.18, 0.22, 1)

            local colsThumb = colsSlider:CreateTexture(nil, "OVERLAY")
            colsThumb:SetSize(14, 18)
            colsThumb:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)
            colsSlider:SetThumbTexture(colsThumb)

            -- EditBox for manual input
            local colsEditBox = CreateSliderEditBox(rightColumn, colsSlider, 6, 12, 1)
            colsEditBox:SetPoint("LEFT", colsSlider, "RIGHT", 10, 0)
            colsEditBox:SetText(tostring(DealrDB.floatingWhitelist.columns))
            table.insert(frames, colsEditBox)

            colsSlider:SetScript("OnEnter", function(self)
                colsThumb:SetColorTexture(1, 1, 1, 1)
            end)
            colsSlider:SetScript("OnLeave", function(self)
                colsThumb:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)
            end)

            colsSlider:SetScript("OnValueChanged", function(self, value)
                value = math.floor(value)
                DealrDB.floatingWhitelist.columns = value
                colsLabel:SetText("Columns: " .. value)
                colsEditBox:SetText(tostring(value))
                if Dealr.floatingWhitelistFrame then
                    Dealr.floatingWhitelistFrame:UpdateIconGrid()
                end
            end)

            colsSlider:SetScript("OnMouseWheel", function(self, delta)
                local value = self:GetValue()
                if delta > 0 then
                    self:SetValue(math.min(12, value + 1))
                else
                    self:SetValue(math.max(6, value - 1))
                end
            end)

            table.insert(frames, colsSlider)
            rightYOffset = rightYOffset - 32

            -- Rows slider
            local rowsLabel = rightColumn:CreateFontString(nil, "ARTWORK", "GameFontNormal")
            rowsLabel:SetPoint("TOPLEFT", rightColumn, "TOPLEFT", 0, rightYOffset)
            rowsLabel:SetText("Rows: " .. DealrDB.floatingWhitelist.rows)
            rowsLabel:SetTextColor(ACCENT_R, ACCENT_G, ACCENT_B, 1)
            table.insert(frames, rowsLabel)
            rightYOffset = rightYOffset - 20

            local rowsSlider = CreateFrame("Slider", nil, rightColumn)
            rowsSlider:SetPoint("TOPLEFT", rightColumn, "TOPLEFT", 0, rightYOffset)
            rowsSlider:SetSize(240, 18)
            rowsSlider:SetOrientation("HORIZONTAL")
            rowsSlider:SetMinMaxValues(1, 8)
            rowsSlider:SetValue(DealrDB.floatingWhitelist.rows)
            rowsSlider:SetValueStep(1)
            rowsSlider:SetObeyStepOnDrag(true)
            rowsSlider:EnableMouseWheel(true)

            local rowsBg = rowsSlider:CreateTexture(nil, "BACKGROUND")
            rowsBg:SetPoint("CENTER")
            rowsBg:SetSize(240, 4)
            rowsBg:SetColorTexture(0.18, 0.18, 0.22, 1)

            local rowsThumb = rowsSlider:CreateTexture(nil, "OVERLAY")
            rowsThumb:SetSize(14, 18)
            rowsThumb:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)
            rowsSlider:SetThumbTexture(rowsThumb)

            -- EditBox for manual input
            local rowsEditBox = CreateSliderEditBox(rightColumn, rowsSlider, 1, 8, 1)
            rowsEditBox:SetPoint("LEFT", rowsSlider, "RIGHT", 10, 0)
            rowsEditBox:SetText(tostring(DealrDB.floatingWhitelist.rows))
            table.insert(frames, rowsEditBox)

            rowsSlider:SetScript("OnEnter", function(self)
                rowsThumb:SetColorTexture(1, 1, 1, 1)
            end)
            rowsSlider:SetScript("OnLeave", function(self)
                rowsThumb:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)
            end)

            rowsSlider:SetScript("OnValueChanged", function(self, value)
                value = math.floor(value)
                DealrDB.floatingWhitelist.rows = value
                rowsLabel:SetText("Rows: " .. value)
                rowsEditBox:SetText(tostring(value))
                if Dealr.floatingWhitelistFrame then
                    Dealr.floatingWhitelistFrame:UpdateIconGrid()
                end
            end)

            rowsSlider:SetScript("OnMouseWheel", function(self, delta)
                local value = self:GetValue()
                if delta > 0 then
                    self:SetValue(math.min(8, value + 1))
                else
                    self:SetValue(math.max(1, value - 1))
                end
            end)

            table.insert(frames, rowsSlider)
            rightYOffset = rightYOffset - 32

            rightColumn:SetHeight(math.abs(rightYOffset) + 20)
            content:SetHeight(460)

        elseif category == "about" then
            -- About Header
            local header = content:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
            header:SetPoint("TOPLEFT", content, "TOPLEFT", 8, yOffset)
            header:SetText("|cFF7C4DFFAbout Dealr|r")
            table.insert(frames, header)
            yOffset = yOffset - 35

            -- Description
            local desc = content:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
            desc:SetPoint("TOPLEFT", content, "TOPLEFT", 8, yOffset)
            desc:SetPoint("RIGHT", content, "RIGHT", -8, 0)
            desc:SetJustifyH("LEFT")
            desc:SetSpacing(3)
            desc:SetText("Dealr automatically sells selected items when you open a vendor window.\n\nVersion: " .. Dealr.Version)
            table.insert(frames, desc)
            yOffset = yOffset - 80

            -- Commands section
            local cmdHeader = content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
            cmdHeader:SetPoint("TOPLEFT", content, "TOPLEFT", 8, yOffset)
            cmdHeader:SetText("|cFF7C4DFFCommands:|r")
            table.insert(frames, cmdHeader)
            yOffset = yOffset - 25

            local commands = {
                "/dealr or /dlr - Open settings menu",
                "/dlr status - Show current status"
            }

            for i, cmd in ipairs(commands) do
                local cmdText = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
                cmdText:SetPoint("TOPLEFT", content, "TOPLEFT", 8, yOffset)
                cmdText:SetTextColor(0.9, 0.9, 0.9)
                cmdText:SetText("  " .. cmd)
                table.insert(frames, cmdText)
                yOffset = yOffset - 18
            end

            content:SetHeight(math.abs(yOffset) + 40)
        end
    end

    -- Create category buttons
    local lastButton = nil
    for i, cat in ipairs(categories) do
        local btn = CreateFrame("Button", nil, sidebar)
        btn:SetSize(140, 30)
        if i == 1 then
            btn:SetPoint("TOPLEFT", sidebar, "TOPLEFT", 5, -10)
        else
            btn:SetPoint("TOPLEFT", lastButton, "BOTTOMLEFT", 0, -2)
        end

        -- Button background
        btn.bg = btn:CreateTexture(nil, "BACKGROUND")
        btn.bg:SetAllPoints()
        btn.bg:SetColorTexture(0.15, 0.15, 0.18, 1)

        -- Button text
        btn.text = btn:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        btn.text:SetPoint("LEFT", btn, "LEFT", 10, 0)
        btn.text:SetText(cat.name)
        btn.text:SetTextColor(0.85, 0.85, 0.9)

        -- Click handler
        btn:SetScript("OnClick", function(self)
            ShowCategory(cat.key)

            -- Update button appearances
            for _, button in ipairs(sidebar.buttons) do
                if button == self then
                    button.bg:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)
                    button.text:SetTextColor(1, 1, 1)
                else
                    button.bg:SetColorTexture(0.15, 0.15, 0.18, 1)
                    button.text:SetTextColor(0.85, 0.85, 0.9)
                end
            end
        end)

        -- Store button reference
        if not sidebar.buttons then
            sidebar.buttons = {}
        end
        table.insert(sidebar.buttons, btn)

        lastButton = btn
    end

    -- Set initial selected state
    sidebar.buttons[1].bg:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 0.9)
    sidebar.buttons[1].text:SetTextColor(1, 1, 1)
    ShowCategory("general")

    -- Function to refresh the currently displayed category
    function window:RefreshCurrentCategory()
        if self.currentCategory == "whitelist" then
            ShowCategory("whitelist")
        elseif self.currentCategory == "general" then
            -- Update checkbox state without recreating
            if self.enableCheckbox then
                self.enableCheckbox:SetChecked(DealrDB.enabled)
                -- Trigger visual refresh
                if self.enableCheckbox.check then
                    if DealrDB.enabled then
                        self.enableCheckbox.check:Show()
                    else
                        self.enableCheckbox.check:Hide()
                    end
                end
            end
        end
    end

    return window
end

-- Expose function so it can be called after DealrDB is initialized
Dealr.CreateSettingsWindow = CreateSettingsWindow

-- Settings window will be created after DealrDB is initialized
-- Don't create it here at file load time

-- Create minimap button
function Dealr:CreateMinimapButton()
    local button = CreateFrame("Button", "DealrMinimapButton", Minimap)
    button:SetSize(32, 32)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:SetHighlightTexture([[Interface\Minimap\UI-Minimap-ZoomButton-Highlight]])

    -- Icon
    local icon = button:CreateTexture(nil, "BACKGROUND")
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER", 0, 0)
    icon:SetTexture("Interface\\AddOns\\Dealr\\logo.tga")
    button.icon = icon

    -- Border
    local overlay = button:CreateTexture(nil, "OVERLAY")
    overlay:SetSize(53, 53)
    overlay:SetPoint("TOPLEFT", 0, 0)
    overlay:SetTexture([[Interface\Minimap\MiniMap-TrackingBorder]])

    -- Click handler
    button:SetScript("OnClick", function(self, btn)
        if btn == "LeftButton" then
            if Dealr.SettingsWindow:IsShown() then
                Dealr.SettingsWindow:Hide()
            else
                Dealr.SettingsWindow:Show()
            end
        end
    end)

    -- Tooltip
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("|cFF7C4DFFDealr|r", 1, 1, 1)
        GameTooltip:AddLine("Click to toggle settings", 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function(self)
        GameTooltip:Hide()
    end)

    -- Drag functionality
    button:SetMovable(true)
    button:EnableMouse(true)
    button:RegisterForDrag("LeftButton")

    local function UpdatePosition()
        local angle = DealrDB.minimapButton and DealrDB.minimapButton.angle or 45
        local x = math.cos(math.rad(angle)) * 80
        local y = math.sin(math.rad(angle)) * 80
        button:SetPoint("CENTER", Minimap, "CENTER", x, y)
    end

    button:SetScript("OnDragStart", function(self)
        self:LockHighlight()
        self:SetScript("OnUpdate", function(self)
            local mx, my = Minimap:GetCenter()
            local px, py = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            px, py = px / scale, py / scale

            local angle = math.deg(math.atan2(py - my, px - mx))
            DealrDB.minimapButton.angle = angle
            UpdatePosition()
        end)
    end)

    button:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
        self:UnlockHighlight()
    end)

    UpdatePosition()
    button:Show()

    return button
end
