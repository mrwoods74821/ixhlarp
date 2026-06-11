
local animationTime = 1
local matrixZScale = Vector(1, 1, 0.0001)
local defaultIcon = ix.util.GetMaterial("icon16/user.png", "smooth mips")
local gradient = ix.util.GetMaterial("vgui/gradient-d")
local whooshSounds = {
    "helix/ui/whoosh1.wav",
    "helix/ui/whoosh2.wav",
    "helix/ui/whoosh3.wav",
    "helix/ui/whoosh4.wav",
    "helix/ui/whoosh5.wav",
    "helix/ui/whoosh6.wav"
}

DEFINE_BASECLASS("ixSubpanelParent")
local PANEL = {}

AccessorFunc(PANEL, "bCharacterOverview", "CharacterOverview", FORCE_BOOL)

function PANEL:Init()
    if (IsValid(ix.gui.menu)) then
        ix.gui.menu:Remove()
    end

    ix.gui.menu = self

    // properties
    self.manualChildren = {}
    self.noAnchor = CurTime() + 0.4
    self.anchorMode = true
    self.rotationOffset = Angle(0, 180, 0)
    self.projectedTexturePosition = Vector(0, 0, 6)
    self.projectedTextureRotation = Angle(-45, 60, 0)

    self.bCharacterOverview = false
    self.bOverviewOut = false
    self.overviewFraction = 0

    self.currentAlpha = 0
    self.currentBlur = 0

    // setup
    self:SetPadding(ScreenScale(16), true)
    self:SetSize(ScrW(), ScrH())
    self:SetPos(0, 0)
    
    // main button panel
    self.buttons = self:Add("Panel")
    self.buttons:SetSize(ScreenScale(48), self:GetTall() - self:GetPadding())
    self.buttons:SetPos(self:GetPadding() / 2, self:GetPadding() / 2)

    local characters = self.buttons:Add("ixMenuButton")
    characters:SetIcon("mrp/icons/logout.png")
    characters:SetIconFlipH(true)
    characters:SetText("")
    characters:SetTall(ScreenScale(48))
    characters:Dock(BOTTOM)
    characters.DoClick = function()
        self:Remove()
        vgui.Create("ixCharMenu")
    end

    // character model
    local ply = LocalPlayer()

    self.previewmodel = self:Add("ixModelPanel")
    self.previewmodel:SetSize(ScrW() * 0.4, ScrH())
    self.previewmodel:SetPos(self.buttons:GetWide(), 0)
    self.previewmodel:SetModel(ply:GetModel(), ply:GetSkin())
    self.previewmodel:SetFOV(5)
    self.previewmodel:SetLookAt(Vector(0, 0, 56))
    self.previewmodel:SetCamPos(Vector(384, 0, 50))

    local entity = self.previewmodel.Entity
    entity:SetEyeTarget(Vector(96, 0, 64))

    self.previewmodel.LayoutEntity = function(this, entity)
        entity:SetAngles(Angle(0, 0, 0))

        local bodygroups = ply:GetBodyGroups()
        for k, v in pairs(bodygroups) do
            entity:SetBodygroup(v.id, ply:GetBodygroup(v.id))
        end

        local model = entity:GetModel()
        local skin = entity:GetSkin()
        if ( model != ply:GetModel() or skin != ply:GetSkin() ) then
            this:SetModel(ply:GetModel(), ply:GetSkin())
        end

        this:RunAnimation()
    end

    // stat bars overlay (shown when inventory tab is active)
    self.statBars = self:Add("DPanel")
    self.statBars:SetSize(self.previewmodel:GetWide() * 0.7, ScreenScale(40))
    self.statBars:SetPos(
        self.previewmodel:GetX() + (self.previewmodel:GetWide() - self.statBars:GetWide()) / 2 + ScreenScale(15),
        ScrH() - self.statBars:GetTall() - ScreenScale(56)
    )
    self.statBars:SetMouseInputEnabled(false)
    self.statBars:MoveToFront()
    self.statBars.Paint = function(this, width, height)
        if (!IsValid(ix.gui.menu)) then return end
        local activeTab = ix.gui.menu:GetActiveTab()
        if (activeTab != "inventory") then return end

        local ply = LocalPlayer()
        local char = ply:GetCharacter()
        if (!char) then return end

        local barHeight = ScreenScale(3)
        local rowHeight = height / 4
        local labelWidth = width * 0.3
        local barWidth = width - labelWidth - ScreenScale(4)
        local barX = labelWidth + ScreenScale(2)
        local cornerRadius = math.max(1, barHeight * 0.5)

        local stats = {
            {
                getValue = function() return math.Clamp(ply:Health(), 0, 100) end,
                getText = function()
                    local text, col = hook.Run("GetInjuredText", ply)
                    return text or "Healthy", col or Color(200, 100, 100)
                end
            },
            {
                getValue = function()
                    return (char.GetHunger and char:GetHunger()) or 0
                end,
                getText = function()
                    local text, col = hook.Run("GetHungerText", ply)
                    return text or "Satisfied", col or Color(200, 180, 100)
                end
            },
            {
                getValue = function()
                    return (char.GetThirst and char:GetThirst()) or 0
                end,
                getText = function()
                    local text, col = hook.Run("GetThirstText", ply)
                    return text or "Dry", col or Color(140, 180, 200)
                end
            },
            {
                getValue = function()
                    return (char.GetSleep and char:GetSleep()) or 0
                end,
                getText = function()
                    local text, col = hook.Run("GetSleepText", ply)
                    return text or "Alert", col or Color(120, 100, 180)
                end
            }
        }

        for i, stat in ipairs(stats) do
            local y = (i - 1) * rowHeight + (rowHeight - barHeight) / 2

            local value = math.Clamp(stat.getValue(), 0, 100)
            local text, color = stat.getText()

            // Label with outline for visibility
            draw.SimpleTextOutlined(text, "BlackwatchGenericFont8", 0, y + barHeight / 2, Color(220, 220, 220, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 200))

            // Background track (rounded)
            draw.RoundedBox(cornerRadius, barX, y, barWidth, barHeight, Color(100, 100, 100, 200))

            // Fill (rounded)
            local fillWidth = math.max(barHeight, barWidth * (value / 100))
            draw.RoundedBox(cornerRadius, barX, y, fillWidth, barHeight, ColorAlpha(color, 240))
        end
    end

    // 5 quick inventory slots under the bars (real ixInventory panel)
    local quickSlotsInv = ix.char.GetQuickSlots(ply:GetCharacter())

    if (quickSlotsInv) then
        self.quickSlots = vgui.Create("ixInventory")
        self.quickSlots.bIsQuickSlots = true
        self:AddManuallyPaintedChild(self.quickSlots)
        self.quickSlots:SetDraggable(false)
        self.quickSlots:SetSizable(false)
        self.quickSlots:SetTitle(nil)
        self.quickSlots.bNoBackgroundBlur = true
        self.quickSlots:SetInventory(quickSlotsInv)
        self.quickSlots:SetPos(
            self.previewmodel:GetX() + (self.previewmodel:GetWide() - self.quickSlots:GetWide()) / 2 + ScreenScale(15),
            self.statBars:GetY() + self.statBars:GetTall() + ScreenScale(16)
        )

        local invID = quickSlotsInv:GetID()
        ix.gui["inv" .. invID] = self.quickSlots

        local oldOnRemove = self.quickSlots.OnRemove
        self.quickSlots.OnRemove = function(pnl)
            if (ix.gui["inv" .. invID] == pnl) then
                ix.gui["inv" .. invID] = nil
            end

            if (oldOnRemove) then
                oldOnRemove(pnl)
            end
        end
    end

    // character info (icon + name/faction)
    local faction = ix.faction.indices[ply:Team()]
    local iconPath = faction and faction.icon
    local characterIconMaterial = isstring(iconPath) and ix.util.GetMaterial(iconPath, "smooth mips") or defaultIcon

    // character name
    self.characterName = self:Add("DLabel")
    self.characterName:SetFont("BlackwatchGenericFont12")
    self.characterName:SetText(ply:Name())
    self.characterName:SizeToContents()

    // character faction
    self.characterFaction = self:Add("DLabel")
    self.characterFaction:SetFont("BlackwatchGenericFont10")
    self.characterFaction:SetText(faction and faction.name or "Unknown")
    self.characterFaction:SetTextColor(faction and faction.color or color_white)
    self.characterFaction:SizeToContents()

    // character level
    self.characterLevel = self:Add("DLabel")
    self.characterLevel:SetFont("BlackwatchGenericFont10")
    self.characterLevel:SetText("Level 0")
    self.characterLevel:SetTextColor(Color(200, 200, 200))
    self.characterLevel:SizeToContents()

    local iconSize = ScreenScale(32)
    local textGap = ScreenScale(8)
    local textBlockW = math.max(self.characterName:GetWide(), self.characterFaction:GetWide(), self.characterLevel:GetWide())
    local textBlockH = self.characterName:GetTall() + self.characterFaction:GetTall() + self.characterLevel:GetTall()
    local totalW = iconSize + textGap + textBlockW

    local centerX = self.previewmodel:GetX() + self.previewmodel:GetWide() / 2
    local baseY = self.previewmodel:GetY() + iconSize / 2

    // character icon
    self.characterIcon = self:Add("DPanel")
    self.characterIcon:SetSize(iconSize, iconSize)
    self.characterIcon:SetPos(centerX - totalW / 2, baseY)
    self.characterIcon.Paint = function(this, width, height)
        local iconColor = faction and faction.iconColor or color_white
        surface.SetDrawColor(iconColor)
        surface.SetMaterial(characterIconMaterial)
        surface.DrawTexturedRect(0, 0, width, height)
    end

    // position text to the right of the icon, vertically centered
    local textX = self.characterIcon:GetX() + iconSize + textGap
    local textY = baseY + (iconSize - textBlockH) / 2

    self.characterName:SetPos(textX, textY)
    self.characterFaction:SetPos(textX, textY + self.characterName:GetTall())
    self.characterLevel:SetPos(textX, textY + self.characterName:GetTall() + self.characterFaction:GetTall())

    // watermark
    local watermarkW = ScreenScale(140)
    local watermarkH = watermarkW * (211 / 1152)
    local watermarkMat = ix.util.GetMaterial("transcend/transcend-title.png", "smooth mips")

    self.watermark = self:Add("DPanel")
    self.watermark:SetSize(watermarkW, watermarkH)
    self.watermark:SetPos(ScrW() - watermarkW - self:GetPadding(), ScrH() - watermarkH - self:GetPadding())
    self.watermark.Paint = function(this, width, height)
        surface.SetDrawColor(175, 175, 175, 255)
        surface.SetMaterial(watermarkMat)
        surface.DrawTexturedRect(0, 0, width, height)
    end

    self:SetLeftOffset(self:GetPadding() + self.buttons:GetWide() + self.previewmodel:GetWide())

    // @todo make a better way to avoid clicks in the padding PLEASE
    self.guard = self:Add("Panel")
    self.guard:SetPos(0, 0)
    self.guard:SetSize(self:GetPadding(), self:GetTall())

    // tabs
    self.tabs = self.buttons:Add("Panel")
    self.tabs.buttons = {}
    self.tabs:Dock(FILL)
    self:PopulateTabs()

    self:MakePopup()
    self:OnOpened()
end

function PANEL:OnOpened()
    self:SetAlpha(0)

    self:CreateAnimation(animationTime, {
        target = {currentAlpha = 255},
        easing = "outSine",

        Think = function(animation, panel)
            panel:SetAlpha(panel.currentAlpha)
        end
    })
end

function PANEL:GetActiveTab()
    return (self:GetActiveSubpanel() or {}).subpanelName
end

function PANEL:TransitionSubpanel(id)
    local lastSubpanel = self:GetActiveSubpanel()

    // don't transition to the same panel
    if (IsValid(lastSubpanel) and lastSubpanel.subpanelID == id) then
        return
    end

    local subpanel = self:GetSubpanel(id)

    if (IsValid(subpanel)) then
        if (!subpanel.bPopulated) then
            // we need to set the size of the subpanel if it's a section since it will be 0, 0
            if (subpanel.sectionParent) then
                subpanel:SetSize(self:GetStandardSubpanelSize())
            end

            local info = subpanel.info
            subpanel.Paint = nil

            if (istable(info) and info.Create) then
                info:Create(subpanel)
            elseif (isfunction(info)) then
                info(subpanel)
            end

            hook.Run("MenuSubpanelCreated", subpanel.subpanelName, subpanel)
            subpanel.bPopulated = true
        end

        // only play whoosh sound only when the menu was already open
        if (IsValid(lastSubpanel)) then
            LocalPlayer():EmitSound(whooshSounds[math.random(#whooshSounds)])
        end

        // hide other subpanels
        for i = 1, #self.subpanels do
            local panel = self.subpanels[i]

            if (panel.subpanelID != id) then
                panel:SetVisible(false)
            end
        end

        // unhide the subpanel
        subpanel:SetVisible(true)

        self:SetActiveSubpanel(id, 0)
    end

    subpanel = self:GetActiveSubpanel()

    local info = subpanel.info
    local bHideBackground = istable(info) and (info.bHideBackground != nil and info.bHideBackground or false) or false

    if (bHideBackground) then
        self:HideBackground()
    else
        self:ShowBackground()
    end

    // call hooks if we've changed subpanel
    if (IsValid(lastSubpanel) and istable(lastSubpanel.info) and lastSubpanel.info.OnDeselected) then
        lastSubpanel.info:OnDeselected(lastSubpanel)
    end

    if (IsValid(subpanel) and istable(subpanel.info) and subpanel.info.OnSelected) then
        subpanel.info:OnSelected(subpanel)
    end

    ix.gui.lastMenuTab = id
end

function PANEL:SetCharacterOverview(bValue, length)
    bValue = tobool(bValue)
    length = length or animationTime

    if (bValue) then
        if (!IsValid(self.projectedTexture)) then
            self.projectedTexture = ProjectedTexture()
        end

        local faction = ix.faction.indices[LocalPlayer():Team()]
        local color = faction and faction.color or color_white

        self.projectedTexture:SetEnableShadows(false)
        self.projectedTexture:SetNearZ(12)
        self.projectedTexture:SetFarZ(64)
        self.projectedTexture:SetFOV(90)
        self.projectedTexture:SetColor(color)
        self.projectedTexture:SetTexture("effects/flashlight/soft")

        self:CreateAnimation(length, {
            index = 3,
            target = {overviewFraction = 1},
            easing = "outSine",
            bIgnoreConfig = true
        })

        self.bOverviewOut = false
        self.bCharacterOverview = true
    else
        self:CreateAnimation(length, {
            index = 3,
            target = {overviewFraction = 0},
            easing = "outSine",
            bIgnoreConfig = true,

            OnComplete = function(animation, panel)
                panel.bCharacterOverview = false

                if (IsValid(panel.projectedTexture)) then
                    panel.projectedTexture:Remove()
                end
            end
        })

        self.bOverviewOut = true
    end
end

function PANEL:GetOverviewInfo(origin, angles, fov)
    local originAngles = Angle(0, angles.yaw, angles.roll)
    local target = LocalPlayer():GetObserverTarget()
    local fraction = self.overviewFraction
    local bDrawPlayer = ((fraction > 0.2) or (!self.bOverviewOut and (fraction > 0.2))) and !IsValid(target)
    local forward = originAngles:Forward() * 58 - originAngles:Right() * 16
    forward.z = 0

    local newOrigin

    if (IsValid(target)) then
        newOrigin = target:GetPos() + forward
    else
        newOrigin = origin - LocalPlayer():OBBCenter() * 0.6 + forward
    end

    local newAngles = originAngles + self.rotationOffset
    newAngles.pitch = 5
    newAngles.roll = 0

    return LerpVector(fraction, origin, newOrigin), LerpAngle(fraction, angles, newAngles), Lerp(fraction, fov, 90), bDrawPlayer
end

function PANEL:HideBackground()
    self:CreateAnimation(animationTime, {
        index = 2,
        target = {currentBlur = 0},
        easing = "outSine"
    })
end

function PANEL:ShowBackground()
    self:CreateAnimation(animationTime, {
        index = 2,
        target = {currentBlur = 1},
        easing = "outSine"
    })
end

function PANEL:GetStandardSubpanelSize()
    return ScrW() - self:GetPadding() * 2 - self:GetLeftOffset(), ScrH() - self:GetPadding() * 3
end

function PANEL:SetupTab(name, info, sectionParent)
    local bTable = istable(info)
    local buttonColor = (bTable and info.buttonColor) or (ix.config.Get("color") or Color(140, 140, 140, 255))
    local bDefault = (bTable and info.bDefault) or false
    local qualifiedName = sectionParent and (sectionParent.name .. "/" .. name) or name

    // setup subpanels without populating them so we can retain the order
    local subpanel = self:AddSubpanel(qualifiedName, true)
    local id = subpanel.subpanelID
    subpanel.info = info
    subpanel.sectionParent = sectionParent and qualifiedName
    subpanel:SetPaintedManually(true)
    local titleText = (name == "attributes") and "STATISTICS" or L(name)
    subpanel:SetTitle(titleText)

    local titleLine = subpanel:Add("DPanel")
    titleLine:Dock(TOP)
    titleLine:SetTall(1)
    titleLine:DockMargin(0, 0, 0, 12)
    titleLine.Paint = function(_, w, h)
        surface.SetDrawColor(60, 68, 80, 200)
        surface.DrawRect(0, 0, w, h)
    end

    if (sectionParent) then
        // hide section subpanels if they haven't been populated to seeing more subpanels than necessary
        // fly by as you navigate tabs in the menu
        subpanel:SetSize(0, 0)
    else
        subpanel:SetSize(self:GetStandardSubpanelSize())

        // this is called while the subpanel has not been populated
        subpanel.Paint = function(panel, width, height)
            derma.SkinFunc("PaintPlaceholderPanel", panel, width, height)
        end
    end

    local button

    if (sectionParent) then
        button = sectionParent:AddSection(L(name))
        name = qualifiedName
    else
        button = self.tabs:Add("ixMenuSelectionButton")
        button:SetText(L(name))
        button:SizeToContents()
        button:Dock(TOP)
        button:SetButtonList(self.tabs.buttons)
        button:SetBackgroundColor(buttonColor)
    end

    button.name = name
    button.id = id
    button.OnSelected = function()
        self:TransitionSubpanel(id)
    end

    if (bTable and info.PopulateTabButton) then
        info:PopulateTabButton(button)
    end

    // don't allow sections in sections
    if (sectionParent or !bTable or !info.Sections) then
        return bDefault, button, subpanel
    end

    // create button sections
    for sectionName, sectionInfo in pairs(info.Sections) do
        self:SetupTab(sectionName, sectionInfo, button)
    end

    return bDefault, button, subpanel
end

function PANEL:PopulateTabs()
    local default
    local tabs = {}

    hook.Run("CreateMenuButtons", tabs)

    for name, info in SortedPairs(tabs) do
        local bDefault, button = self:SetupTab(name, info)

        if (bDefault) then
            default = button
        end
    end

    if (ix.gui.lastMenuTab) then
        for i = 1, #self.tabs.buttons do
            local button = self.tabs.buttons[i]

            if (button.id == ix.gui.lastMenuTab) then
                default = button
                break
            end
        end
    end

    if (!IsValid(default) and #self.tabs.buttons > 0) then
        default = self.tabs.buttons[1]
    end

    if (IsValid(default)) then
        default:SetSelected(true)
        self:SetActiveSubpanel(default.id, 0)
    end

    self.buttons:MoveToFront()
    self.guard:MoveToBefore(self.buttons)
end

function PANEL:AddManuallyPaintedChild(panel)
    panel:SetParent(self)
    panel:SetPaintedManually(panel)

    self.manualChildren[#self.manualChildren + 1] = panel
end

function PANEL:OnKeyCodePressed(key)
    self.noAnchor = CurTime() + 0.5

    if (key == KEY_TAB) then
        self:Remove()
    end
end

function PANEL:Think()
    if (IsValid(self.quickSlots)) then
        local shouldShow = (self:GetActiveTab() == "inventory")
        if (self.quickSlots:IsVisible() != shouldShow) then
            self.quickSlots:SetVisible(shouldShow)
        end
    end

    if (IsValid(self.projectedTexture)) then
        local forward = LocalPlayer():GetForward()
        forward.z = 0

        local right = LocalPlayer():GetRight()
        right.z = 0

        self.projectedTexture:SetBrightness(self.overviewFraction * 4)
        self.projectedTexture:SetPos(LocalPlayer():GetPos() + right * 16 - forward * 8 + self.projectedTexturePosition)
        self.projectedTexture:SetAngles(forward:Angle() + self.projectedTextureRotation)
        self.projectedTexture:Update()
    end

    if (self.bClosing) then
        return
    end

    local bTabDown = input.IsKeyDown(KEY_TAB)

    if (bTabDown and (self.noAnchor or CurTime() + 0.4) < CurTime() and self.anchorMode) then
        self.anchorMode = false
    end

    if ((!self.anchorMode and !bTabDown) or gui.IsGameUIVisible()) then
        self:Remove()

        if (ix.option.Get("escCloseMenu", false)) then
            gui.HideGameUI()
        end
    end
end

function PANEL:Paint(width, height)
    surface.SetDrawColor(ColorAlpha(ix.config.Get("color"), 255 / 10))
    surface.DrawRect(0, 0, width, height)

    surface.SetDrawColor(50, 50, 50, 255 / 1.25)
    surface.DrawRect(0, 0, width, height)

    surface.SetDrawColor(25, 25, 25, 255)
    surface.SetMaterial(gradient)
    surface.DrawTexturedRect(0, 0, width, height)

    BaseClass.Paint(self, width, height)

    self:PaintSubpanels(width, height)
    self.buttons:PaintManual()

    for i = 1, #self.manualChildren do
        local panel = self.manualChildren[i]

        if (IsValid(panel) and panel:IsVisible()) then
            panel:PaintManual()
        end
    end

    if (self:GetActiveTab() == "inventory" and IsValid(ix.gui.inv1) and ix.gui.inv1.childPanels) then
        for i = 1, #ix.gui.inv1.childPanels do
            local panel = ix.gui.inv1.childPanels[i]

            if (IsValid(panel) and panel:IsVisible()) then
                panel:PaintManual()
            end
        end
    end
end

function PANEL:PerformLayout()
    self.guard:SetSize(self.tabs:GetWide() + self:GetPadding() * 2, self:GetTall())
end

function PANEL:Remove()
    self.bClosing = true
    self:SetMouseInputEnabled(false)
    self:SetKeyboardInputEnabled(false)
    self:SetCharacterOverview(false, animationTime * 0.5)

    if ( IsValid(self.previewmodel) ) then
        self.previewmodel:Remove()
    end

    // remove input from opened child panels since they grab focus
    if (IsValid(ix.gui.inv1) and ix.gui.inv1.childPanels) then
        for i = 1, #ix.gui.inv1.childPanels do
            local panel = ix.gui.inv1.childPanels[i]

            if (IsValid(panel)) then
                panel:SetMouseInputEnabled(false)
                panel:SetKeyboardInputEnabled(false)
            end
        end
    end

    CloseDermaMenus()
    gui.EnableScreenClicker(false)

    self:CreateAnimation(animationTime * 0.5, {
        index = 2,
        target = {currentBlur = 0},
        easing = "outSine"
    })

    self:CreateAnimation(animationTime * 0.5, {
        target = {currentAlpha = 0},
        easing = "outSine",

        // we don't animate the blur because blurring doesn't draw things
        // with amount < 1 very well, resulting in jarring transition
        Think = function(animation, panel)
            panel:SetAlpha(panel.currentAlpha)
        end,

        OnComplete = function(animation, panel)
            if (IsValid(panel.projectedTexture)) then
                panel.projectedTexture:Remove()
            end

            BaseClass.Remove(panel)
        end
    })
end

vgui.Register("ixMenu", PANEL, "ixSubpanelParent")

if (IsValid(ix.gui.menu)) then
    ix.gui.menu:Remove()

    timer.Simple(0.1, function()
        vgui.Create("ixMenu")
    end)
end

ix.gui.lastMenuTab = nil

hook.Remove("CreateMenuButtons", "ixScoreboard")