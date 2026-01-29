-- UIUtils.lua - Shared UI styling and widget creation functions
local Dealr = Dealr or {}
Dealr.UIUtils = {}

-- Define colors directly (to avoid dependency on Utils.lua loading order)
local ACCENT_R, ACCENT_G, ACCENT_B = 0.486, 0.302, 1.0
local Colors = {
    ACCENT_R = ACCENT_R,
    ACCENT_G = ACCENT_G,
    ACCENT_B = ACCENT_B,
    CHECK_BG = {0.12, 0.12, 0.15, 1},
    CHECK_BG_HOVER = {0.16, 0.16, 0.2, 1},
    BUTTON_BG = {0.18, 0.18, 0.22, 1},
    BUTTON_BG_HOVER = {ACCENT_R, ACCENT_G, ACCENT_B, 1},
    BUTTON_TEXT = {0.95, 0.95, 0.98, 1}
}

-- Also store colors in Utils if it exists
if Dealr.Utils then
    Dealr.Utils.Colors = Colors
end

-- ============================================================================
-- CHECKBOX STYLING
-- ============================================================================

-- Style a flat minimal checkbox
function Dealr.UIUtils.StyleCheckButton(btn)
    if not btn then return end

    btn:SetSize(20, 20)
    btn:SetNormalTexture("")
    btn:SetPushedTexture("")
    btn:SetHighlightTexture("")
    btn:SetCheckedTexture("")

    -- Hide template textures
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

    -- Background
    if not btn.bg then
        btn.bg = btn:CreateTexture(nil, "BACKGROUND")
        btn.bg:SetAllPoints()
    end
    btn.bg:SetColorTexture(unpack(Colors.CHECK_BG))

    -- Check mark
    if not btn.check then
        btn.check = btn:CreateTexture(nil, "ARTWORK")
        btn.check:SetPoint("CENTER")
        btn.check:SetSize(12, 12)
    end
    btn.check:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)

    -- Label styling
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
        btn.bg:SetColorTexture(unpack(Colors.CHECK_BG_HOVER))
    end)
    btn:HookScript("OnLeave", function()
        btn.bg:SetColorTexture(unpack(Colors.CHECK_BG))
    end)
    btn:HookScript("OnClick", Refresh)
    btn:HookScript("OnShow", Refresh)
    Refresh()
end

-- ============================================================================
-- BUTTON STYLING
-- ============================================================================

-- Style a flat minimal button
function Dealr.UIUtils.StyleFlatButton(btn, buttonText)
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
        if tex then tex:SetTexture(""); tex:Hide() end
    end

    if not btn.bg then
        btn.bg = btn:CreateTexture(nil, "BACKGROUND")
        btn.bg:SetAllPoints()
    end
    btn.bg:SetColorTexture(unpack(Colors.BUTTON_BG))

    if not btn.text then
        btn.text = btn:GetFontString() or btn:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        btn.text:SetPoint("CENTER")
    end
    btn.text:SetTextColor(unpack(Colors.BUTTON_TEXT))

    if buttonText then
        btn.text:SetText(buttonText)
    end

    btn:HookScript("OnEnter", function()
        btn.bg:SetColorTexture(unpack(Colors.BUTTON_BG_HOVER))
        btn.text:SetTextColor(1, 1, 1, 1)
    end)
    btn:HookScript("OnLeave", function()
        btn.bg:SetColorTexture(unpack(Colors.BUTTON_BG))
        btn.text:SetTextColor(unpack(Colors.BUTTON_TEXT))
    end)
end

-- ============================================================================
-- EDITBOX STYLING
-- ============================================================================

-- Create a styled editbox for slider values
function Dealr.UIUtils.CreateSliderEditBox(parent, slider, minVal, maxVal, step)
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

    -- Disable default highlight
    if editBox.HighlightTexture then
        editBox.HighlightTexture:SetTexture(nil)
    end

    -- Border frame
    local borderFrame = CreateFrame("Frame", nil, editBox)
    borderFrame:SetAllPoints(editBox)
    borderFrame:SetFrameLevel(editBox:GetFrameLevel() + 1)

    local function CreateBorder(point1, x1, y1, point2, x2, y2, size)
        local border = borderFrame:CreateTexture(nil, "OVERLAY")
        if point2 then
            border:SetPoint(point1, editBox, point1, x1, y1)
            border:SetPoint(point2, editBox, point2, x2, y2)
            if size == "h" then border:SetHeight(2) else border:SetWidth(2) end
        end
        border:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 0)
        return border
    end

    local borderTop = CreateBorder("TOPLEFT", -1, 1, "TOPRIGHT", 1, 1, "h")
    local borderBottom = CreateBorder("BOTTOMLEFT", -1, -1, "BOTTOMRIGHT", 1, -1, "h")
    local borderLeft = CreateBorder("TOPLEFT", -1, 1, "BOTTOMLEFT", -1, -1, "v")
    local borderRight = CreateBorder("TOPRIGHT", 1, 1, "BOTTOMRIGHT", 1, -1, "v")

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

-- ============================================================================
-- SCROLLBAR STYLING
-- ============================================================================

-- Style a scrollbar with theme colors
function Dealr.UIUtils.StyleScrollBar(scrollBar)
    if not scrollBar then return end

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

-- ============================================================================
-- DROPDOWN MENU
-- ============================================================================

-- Create a styled dropdown menu
function Dealr.UIUtils.CreateDropdown(parent, width, options, getValue, setValue)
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
            end

            menu:SetSize(width, #options * 24 + 2)
            menu:SetPoint("TOP", dropdown, "BOTTOM", 0, 0)
            menu:Hide()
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

    dropdown.Refresh = UpdateText
    return dropdown
end
