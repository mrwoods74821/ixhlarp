
local statuses = {
    {
        text = "Health",
        callback = function(info, ply, char)
            local healthText, healthColor = hook.Run("GetInjuredText", ply)
            return ply:Health(), healthText, healthColor
        end
    },
    {
        text = "Hunger",
        callback = function(info, ply, char)
            local hungerText, hungerColor = hook.Run("GetHungerText", ply)
            return char and char.GetHunger and char:GetHunger() or 0, hungerText, hungerColor
        end
    },
    {
        text = "Thirst",
        callback = function(info, ply, char)
            local thirstText, thirstColor = hook.Run("GetThirstText", ply)
            return char and char.GetThirst and char:GetThirst() or 0, thirstText, thirstColor
        end
    },
    {
        text = "Sleep",
        callback = function(info, ply, char)
            local sleepText, sleepColor = hook.Run("GetSleepText", ply)
            return char and char.GetSleep and char:GetSleep() or 0, sleepText, sleepColor
        end
    },
    {
        text = "Odour",
        callback = function(info, ply, char)
            local odourText, odourColor = hook.Run("GetOdourText", ply)
            return char and char.GetOdour and char:GetOdour() or 0, odourText, odourColor
        end
    },
    {
        text = "Temperature",
        callback = function(info, ply, char)
            local temperatureText, temperatureColor = hook.Run("GetTemperatureText", ply)
            return (char and char.GetTemperature and char:GetTemperature() or 0) + 50, temperatureText, temperatureColor
        end
    },
}

local PANEL = {}

function PANEL:Init()
    local parent = self:GetParent()

    self:SetSize(parent:GetWide(), parent:GetTall())
    self:Dock(FILL)

    self.VBar:SetWide(0)

    // entry setup
    local suppress = {}
    hook.Run("CanCreateCharacterInfo", suppress)

    if ( !suppress.name ) then
        self.name = self:Add("ixLabel")
        self.name:Dock(TOP)
        self.name:DockMargin(0, 0, 0, 8)
        self.name:SetFont("BlackwatchGenericFont14")
        self.name:SetContentAlignment(5)
        self.name:SetTextColor(color_white)
        self.name:SetPadding(8)
        self.name:SetScaleWidth(true)
    end

    if ( !suppress.description ) then
        self.description = self:Add("DLabel")
        self.description:Dock(TOP)
        self.description:DockMargin(0, 0, 0, 8)
        self.description:SetFont("BlackwatchGenericFont10")
        self.description:SetTextColor(color_white)
        self.description:SetContentAlignment(5)
        self.description:SetMouseInputEnabled(true)
        self.description:SetCursor("hand")

        self.description.Paint = function(this, width, height)
            surface.SetDrawColor(0, 0, 0, 150)
            surface.DrawRect(0, 0, width, height)
        end

        self.description.OnMousePressed = function(this, code)
            if ( code == MOUSE_LEFT ) then
                ix.command.Send("CharDesc")

                if ( IsValid(ix.gui.menu) ) then
                    ix.gui.menu:Remove()
                end
            end
        end

        self.description.SizeToContents = function(this)
            if ( this.bWrap ) then
                // sizing contents after initial wrapping does weird things so we'll just ignore (lol)
                return
            end

            local width, height = this:GetContentSize()

            if (width > self:GetWide()) then
                this:SetWide(self:GetWide())
                this:SetTextInset(16, 8)
                this:SetWrap(true)
                this:SizeToContentsY()
                this:SetTall(this:GetTall() + 16) // eh

                // wrapping doesn't like middle alignment so we'll do top-center
                self.description:SetContentAlignment(8)
                this.bWrap = true
            else
                this:SetSize(width + 16, height + 16)
            end
        end
    end

    if ( !suppress.characterInfo ) then
        self.characterInfo = self:Add("Panel")
        self.characterInfo.list = {}
        self.characterInfo:Dock(TOP) // no dock margin because this is handled by ixListRow
        self.characterInfo.SizeToContents = function(this)
            local height = 0

            for _, v in ipairs(this:GetChildren()) do
                if (IsValid(v) and v:IsVisible()) then
                    local _, top, _, bottom = v:GetDockMargin()
                    height = height + v:GetTall() + top + bottom
                end
            end

            this:SetTall(height)
        end

        if ( !suppress.faction ) then
            self.faction = self.characterInfo:Add("ixListRow")
            self.faction:SetList(self.characterInfo.list)
            self.faction:Dock(TOP)
        end

        if ( !suppress.class ) then
            self.class = self.characterInfo:Add("ixListRow")
            self.class:SetList(self.characterInfo.list)
            self.class:Dock(TOP)
        end

        if ( !suppress.rank ) then
            self.rank = self.characterInfo:Add("ixListRow")
            self.rank:SetList(self.characterInfo.list)
            self.rank:Dock(TOP)
        end

        if (!suppress.money) then
            local row = self.characterInfo:Add("ixListRow")
            row:SetList(self.characterInfo.list)
            row:Dock(TOP)
            row:SizeToContents()

            row:SetLabelText(L("money"))

            local nextThink = 0
            row.Think = function(this)
                if ( nextThink > CurTime() ) then return end
                nextThink = CurTime() + 1

                local char = LocalPlayer():GetCharacter()
                if (char) then
                    this:SetText(ix.currency.Get(char:GetMoney()))
                end
            end
        end

        hook.Run("CreateCharacterInfo", self.characterInfo)
        self.characterInfo:SizeToContents()
    end

    local ply = LocalPlayer()
    local char = ply:GetCharacter()
    if ( !char ) then return end

    local layout = self:Add("DIconLayout")
    layout:Dock(FILL)
    layout:SetSpaceX(8)
    layout:SetSpaceY(8)

    local size = self:GetWide() / 4 - 6

    -- FACTION_IRT doesn't have survival stats; skip their status circles
    local localChar = LocalPlayer():GetCharacter()
    local isIRT = localChar and localChar:GetFaction() == FACTION_IRT or false
    local survivalStatuses = { Hunger = true, Thirst = true, Sleep = true }

    for k, v in SortedPairs(statuses) do
        if (isIRT and survivalStatuses[v.text]) then continue end

        local circle = layout:Add("DPanel")
        circle:SetSize(size, size)
        circle.Paint = function(this, width, height)
            surface.SetDrawColor(0, 0, 0, 150)
            surface.DrawRect(0, 0, width, height)

            local callback = v.callback
            local _, text = callback(info, ply, char)
            text = text or "Unknown"

            draw.SimpleText(v.text, "BlackwatchGenericFont8", width / 2, height / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(text, "BlackwatchGenericFont6", width / 2, height / 2 + ScreenScale(6), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    hook.Run("CreateCharacterInfoCategory", self)
end

function PANEL:Update(character)
    if (!character) then
        return
    end

    local faction = ix.faction.indices[character:GetFaction()]
    local class = ix.class.list[character:GetClass()]
    local rank = ix.rank and character.GetRank and ix.rank.list[character:GetRank()]

    if (self.name) then
        self.name:SetText(character:GetName())

        if (faction) then
            self.name.backgroundColor = ColorAlpha(faction.color, 150) or Color(0, 0, 0, 150)
        end

        self.name:SizeToContents()
    end

    if (self.description) then
        self.description:SetText(character:GetDescription() or L("noDesc"))
        self.description:SizeToContents()
    end

    if (self.faction) then
        self.faction:SetLabelText(L("faction"))
        self.faction:SetText(L(faction.name))
        self.faction:SizeToContents()
    end

    if (self.class) then
        // don't show class label if the class is the same name as the faction
        if (class and class.name != faction.name) then
            local name = L("unknown")
            if (class) then
                name = L(class.name)

                if (class.abbreviation) then
                    name = name .. " (" .. L(class.abbreviation) .. ")"
                end
            end

            self.class:SetLabelText(L("class"))
            self.class:SetText(name)
            self.class:SizeToContents()
        else
            self.class:SetVisible(false)
        end
    end

    if (self.rank) then
        local name = L("unknown")
        if (rank and rank.name != faction.name) then
            name = L(rank.name)

            if (rank.abbreviation) then
                name = name .. " (" .. L(rank.abbreviation) .. ")"
            end
        end

        self.rank:SetLabelText(L("rank"))
        self.rank:SetText(name)
        self.rank:SizeToContents()
    else
        self.rank:SetVisible(false)
    end

    hook.Run("UpdateCharacterInfo", self.characterInfo, character)

    self.characterInfo:SizeToContents()

    hook.Run("UpdateCharacterInfoCategory", self, character)
end

function PANEL:OnSubpanelRightClick()
    properties.OpenEntityMenu(LocalPlayer())
end

vgui.Register("ixCharacterInfo", PANEL, "DScrollPanel")

hook.Add("CreateMenuButtons", "ixInventoryTab", function(tabs)
    if ( hook.Run("CanPlayerViewInventory") == false ) then
        return
    end

    tabs["inventory"] = {
        PopulateTabButton = function(info, button)
            button:SetIcon("icons/inventory/backpack_icon.png")
            button:SetText("")
            button:SetTall(ScreenScale(48))
        end,
        Create = function(info, container)
            local canvas = container:Add("DTileLayout")
            local canvasLayout = canvas.PerformLayout
            canvas.PerformLayout = nil
            canvas:SetBorder(0)
            canvas:SetSpaceX(2)
            canvas:SetSpaceY(2)
            canvas:Dock(FILL)

            ix.gui.menuInventoryContainer = canvas

            local gradient = ix.util.GetMaterial("vgui/gradient-d")

            // Group container for main inventory + custom equip slots
            local inventoryGroup = canvas:Add("Panel")

            local barWidth = ScreenScale(4)
            local barGap = ScreenScale(3)

            -- FACTION_IRT only sees Health; other factions see Health/Hunger/Thirst/Sleep
            local localChar = LocalPlayer():GetCharacter()
            local isIRT = localChar and localChar:GetFaction() == FACTION_IRT or false
            local numStats = isIRT and 1 or 4

            local totalBarsWidth = numStats * barWidth + (numStats - 1) * barGap
            local barsSpacing = ScreenScale(6)
            local buffIconWidth = ScreenScale(24)
            local buffIconGap = ScreenScale(4)
            local leftOffset = buffIconWidth + buffIconGap

            local panel = inventoryGroup:Add("ixInventory")
            panel:SetPos(leftOffset + totalBarsWidth + barsSpacing, 0)
            panel:SetDraggable(false)
            panel:SetSizable(false)
            panel:SetTitle(nil)
            panel.bNoBackgroundBlur = true
            panel.childPanels = {}

            local inventory = LocalPlayer():GetCharacter():GetInventory()

            if (inventory) then
                panel:SetInventory(inventory)
            end

            ix.gui.inv1 = panel

            // Create buff icons panel to the left of stat bars
            local buffPanel = inventoryGroup:Add("ixBuffIcons")
            buffPanel:SetSize(buffIconWidth, panel:GetTall())
            buffPanel:SetPos(0, 0)

            // Create vertical stat bars beside the inventory
            local statBarsPanel = inventoryGroup:Add("DPanel")
            statBarsPanel:SetSize(totalBarsWidth, panel:GetTall())
            statBarsPanel:SetPos(leftOffset, 0)
            statBarsPanel.Paint = nil

            local stats = {
                {
                    name = "Health",
                    getValue = function() return math.Clamp(LocalPlayer():Health(), 0, 100) end,
                    getText = function()
                        local text, col = hook.Run("GetInjuredText", LocalPlayer())
                        return text or "Healthy", col or Color(200, 100, 100)
                    end,
                    color = Color(200, 100, 100)
                }
            }

            -- Survival bars are hidden for FACTION_IRT
            if (!isIRT) then
                stats[#stats + 1] = {
                    name = "Hunger",
                    getValue = function()
                        local char = LocalPlayer():GetCharacter()
                        return (char and char.GetHunger and char:GetHunger()) or 0
                    end,
                    getText = function()
                        local text, col = hook.Run("GetHungerText", LocalPlayer())
                        return text or "Satisfied", col or Color(200, 180, 100)
                    end,
                    color = Color(200, 180, 100)
                }
                stats[#stats + 1] = {
                    name = "Thirst",
                    getValue = function()
                        local char = LocalPlayer():GetCharacter()
                        return (char and char.GetThirst and char:GetThirst()) or 0
                    end,
                    getText = function()
                        local text, col = hook.Run("GetThirstText", LocalPlayer())
                        return text or "Dry", col or Color(140, 180, 200)
                    end,
                    color = Color(140, 180, 200)
                }
                stats[#stats + 1] = {
                    name = "Sleep",
                    getValue = function()
                        local char = LocalPlayer():GetCharacter()
                        return (char and char.GetSleep and char:GetSleep()) or 0
                    end,
                    getText = function()
                        local text, col = hook.Run("GetSleepText", LocalPlayer())
                        return text or "Alert", col or Color(120, 100, 180)
                    end,
                    color = Color(120, 100, 180)
                }
            end

            for i, stat in ipairs(stats) do
                local barPnl = statBarsPanel:Add("DPanel")
                barPnl:SetSize(barWidth, panel:GetTall())
                barPnl:SetPos((i - 1) * (barWidth + barGap), 0)
                
                barPnl.Paint = function(this, w, h)
                    local value = math.Clamp(stat.getValue(), 0, 100)
                    local text, color = stat.getText()
                    
                    local cornerRadius = math.max(1, w * 0.5)
                    
                    -- Background track (rounded)
                    draw.RoundedBox(cornerRadius, 0, 0, w, h, Color(30, 30, 30, 100))
                    
                    -- Fill (rounded from bottom up)
                    local fillHeight = h * (value / 100)
                    if (fillHeight > 0) then
                        local fillY = h - fillHeight
                        draw.RoundedBox(cornerRadius, 0, fillY, w, fillHeight, ColorAlpha(stat.color, 150))
                    end
                end

                barPnl.ixTooltipOverride = true
                barPnl:SetHelixTooltip(function(tooltip)
                    local title = tooltip:AddRow("name")
                    title:SetFont("BlackwatchGenericFont10")
                    title:SetTextColor(stat.color)

                    local desc = tooltip:AddRow("desc")
                    desc:SetFont("BlackwatchGenericFont8")
                    desc:SetTextColor(Color(180, 180, 180))

                    local function updateTooltip()
                        if (!IsValid(title) or !IsValid(desc) or !IsValid(tooltip)) then return end

                        local value = math.Clamp(stat.getValue(), 0, 100)
                        local text, color = stat.getText()

                        local newTitleText = stat.name .. " (" .. math.Round(value) .. "%)"
                        local newDescText = "Status: " .. text

                        if (title:GetText() != newTitleText) then
                            title:SetText(newTitleText)
                            title:SizeToContents()
                        end

                        if (desc:GetText() != newDescText) then
                            desc:SetText(newDescText)
                            desc:SizeToContents()
                        end

                        tooltip:SizeToContents()
                    end

                    updateTooltip()

                    local oldThink = tooltip.Think
                    tooltip.Think = function(this)
                        updateTooltip()
                        if (oldThink) then
                            oldThink(this)
                        end
                    end
                end)
            end

            // Sync quickslots icon size to match main inventory
            if (IsValid(ix.gui.menu) and IsValid(ix.gui.menu.quickSlots)) then
                ix.gui.menu.quickSlots:SetIconSize(panel:GetIconSize())
                ix.gui.menu.quickSlots:RebuildItems()
            end

            // Calculate sizes and add the Clothing and Equipment slots
            local iconSize = panel:GetIconSize()
            local bgHeight = iconSize + 8
            local rowSpacing = ScreenScale(8)

            // 1. Clothing row
            local clothingY = panel:GetTall() + rowSpacing

            local clothingBg = inventoryGroup:Add("ixInventory")
            clothingBg:SetDraggable(false)
            clothingBg:SetSizable(false)
            clothingBg:SetTitle(nil)
            clothingBg.bNoBackgroundBlur = true
            clothingBg:SetPos(leftOffset + totalBarsWidth + barsSpacing, clothingY)

            local clothingSlots = {
                { name = "Head", icon = "icons/icon_headgear.png" },
                { name = "Face", icon = "icons/icon_head.png" },
                { name = "Torso", icon = "icons/icon_torso.png" },
                { name = "Hands", icon = "icons/icon_hands.png" },
                { name = "Legs", icon = "icons/icon_leggings.png" },
                { name = "Feet", icon = "icons/icon_feet.png" }
            }

            local clothingInv = ix.char.GetClothing()
            if (clothingInv) then
                clothingBg:SetInventory(clothingInv)
                clothingBg:SetIconSize(iconSize)
                clothingBg:SetGridSize(6, 1)

                ix.gui["inv" .. clothingInv:GetID()] = clothingBg

                for x = 1, 6 do
                    local slotPnl = clothingBg.slots[x][1]
                    if (IsValid(slotPnl)) then
                        local slotInfo = clothingSlots[x]
                        local iconMat = ix.util.GetMaterial(slotInfo.icon, "smooth mips")
                        slotPnl.Paint = function(pnl, w, h)
                            // Background
                            surface.SetDrawColor(35, 35, 35, 85)
                            surface.DrawRect(1, 1, w - 2, h - 2)

                            // Gradient
                            surface.SetDrawColor(0, 0, 0, 150)
                            surface.SetMaterial(gradient)
                            surface.DrawTexturedRect(1, 1, w - 2, h - 2)

                            // Outline
                            surface.SetDrawColor(0, 0, 0, 150)
                            surface.DrawOutlinedRect(1, 1, w - 2, h - 2)

                            // Silhouette Icon (only if empty)
                            if (!IsValid(pnl.item) and iconMat and not iconMat:IsError()) then
                                local sizePercent = 0.6
                                local iconSize = math.min(w, h) * sizePercent
                                local iconX = (w - iconSize) / 2
                                local iconY = (h - iconSize) / 2
                                surface.SetDrawColor(0, 0, 0, 180)
                                surface.SetMaterial(iconMat)
                                surface.DrawTexturedRect(iconX, iconY, iconSize, iconSize)
                            end
                        end

                        slotPnl:SetHelixTooltip(function(tooltip)
                            local title = tooltip:AddRow("name")
                            title:SetText(slotInfo.name)
                            title:SetFont("BlackwatchGenericFont10")
                            title:SizeToContents()
                        end)
                    end
                end
            end

            // 2. Equipment row
            local equipmentY = clothingY + bgHeight + rowSpacing

            local equipmentBg = inventoryGroup:Add("ixInventory")
            equipmentBg:SetDraggable(false)
            equipmentBg:SetSizable(false)
            equipmentBg:SetTitle(nil)
            equipmentBg.bNoBackgroundBlur = true
            equipmentBg:SetPos(leftOffset + totalBarsWidth + barsSpacing, equipmentY)

            local equipmentSlots = {
                { name = "Key", icon = "mrp/icons/key.png" },
                { name = "Armor", icon = "mrp/icons/shield.png" },
                { name = "Melee", icon = "mrp/icons/knife.png" },
                { name = "Secondary", icon = "mrp/icons/pistol.png" },
                { name = "Primary", icon = "mrp/icons/rifle.png" }
            }

            local equipmentInv = ix.char.GetEquipment()
            if (equipmentInv) then
                equipmentBg:SetInventory(equipmentInv)
                equipmentBg:SetIconSize(iconSize)
                equipmentBg:SetGridSize(5, 1)

                ix.gui["inv" .. equipmentInv:GetID()] = equipmentBg

                for x = 1, 5 do
                    local slotPnl = equipmentBg.slots[x][1]
                    if (IsValid(slotPnl)) then
                        local slotInfo = equipmentSlots[x]
                        local iconMat = ix.util.GetMaterial(slotInfo.icon, "smooth mips")
                        slotPnl.Paint = function(pnl, w, h)
                            // Background
                            surface.SetDrawColor(35, 35, 35, 85)
                            surface.DrawRect(1, 1, w - 2, h - 2)

                            // Gradient
                            surface.SetDrawColor(0, 0, 0, 150)
                            surface.SetMaterial(gradient)
                            surface.DrawTexturedRect(1, 1, w - 2, h - 2)

                            // Outline
                            surface.SetDrawColor(0, 0, 0, 150)
                            surface.DrawOutlinedRect(1, 1, w - 2, h - 2)

                            // Silhouette Icon (only if empty)
                            if (!IsValid(pnl.item) and iconMat and not iconMat:IsError()) then
                                local sizePercent = 0.6
                                local iconSize = math.min(w, h) * sizePercent
                                local iconX = (w - iconSize) / 2
                                local iconY = (h - iconSize) / 2
                                surface.SetDrawColor(0, 0, 0, 180)
                                surface.SetMaterial(iconMat)
                                surface.DrawTexturedRect(iconX, iconY, iconSize, iconSize)
                            end
                        end

                        slotPnl:SetHelixTooltip(function(tooltip)
                            local title = tooltip:AddRow("name")
                            title:SetText(slotInfo.name)
                            title:SetFont("BlackwatchGenericFont10")
                            title:SizeToContents()
                        end)
                    end
                end
            end

            // Set the size of the entire group panel
            local totalHeight = equipmentY + bgHeight + rowSpacing
            local totalWidth = math.max(panel:GetWide(), 6 * iconSize + 8) + leftOffset + totalBarsWidth + barsSpacing
            inventoryGroup:SetSize(totalWidth, totalHeight)

            if (ix.option.Get("openBags", true)) then
                for _, v in pairs(inventory:GetItems()) do
                    if (!v.isBag) then
                        continue
                    end

                    v.functions.View.OnClick(v)
                end
            end

            canvas.PerformLayout = canvasLayout
            canvas:Layout()
        end
    }
end)

hook.Add("CreateMenuButtons", "ixAttributesTab", function(tabs)
    tabs["attributes"] = {
        PopulateTabButton = function(info, button)
            button:SetIcon("icons/skills_icon.png")
            button:SetText("")
            button:SetTall(ScreenScale(48))
        end,
        Create = function(info, container)
            local ply = LocalPlayer()
            local char = ply:GetCharacter()

            if (!char) then return end

            local scroll = container:Add("DScrollPanel")
            scroll:Dock(FILL)
            scroll:GetVBar():SetWide(4)
            scroll:GetVBar():SetHideButtons(true)
            scroll:GetVBar().Paint = function() end
            scroll:GetVBar().btnGrip.Paint = function(_, w, h)
                surface.SetDrawColor(80, 88, 100, 200)
                surface.DrawRect(0, 0, w, h)
            end

            -- TRAITS SECTION
            local traitsHeader = scroll:Add("DLabel")
            traitsHeader:Dock(TOP)
            traitsHeader:SetFont("BlackwatchGenericFont14")
            traitsHeader:SetTextColor(Color(233, 184, 81))
            traitsHeader:SetText("TRAITS")
            traitsHeader:SizeToContents()
            traitsHeader:DockMargin(8, 8, 8, 8)

            local traitList = {}
            local rawTraits = char:GetTraits() or ""
            for id in string.gmatch(rawTraits, "[^,]+") do
                id = string.Trim(id)
                local trait = ix.traits.List[id]
                if (trait) then
                    table.insert(traitList, trait)
                end
            end

            if (#traitList > 0) then
                for _, trait in ipairs(traitList) do
                    local nameLabel = scroll:Add("DLabel")
                    nameLabel:Dock(TOP)
                    nameLabel:SetFont("BlackwatchGenericFont10")
                    nameLabel:SetTextColor(color_white)
                    nameLabel:SetText(trait.name or "Unknown")
                    nameLabel:DockMargin(8, 4, 8, 0)
                    nameLabel:SizeToContents()

                    if (trait.description and trait.description != "") then
                        local descLabel = scroll:Add("DLabel")
                        descLabel:Dock(TOP)
                        descLabel:SetFont("BlackwatchGenericFont8")
                        descLabel:SetTextColor(Color(180, 180, 180))
                        descLabel:SetText(trait.description)
                        descLabel:DockMargin(8, 0, 8, 8)
                        descLabel:SetWrap(true)
                        descLabel:SetAutoStretchVertical(true)
                        descLabel:SizeToContents()
                    end
                end
            else
                local noTraits = scroll:Add("DLabel")
                noTraits:Dock(TOP)
                noTraits:SetFont("BlackwatchGenericFont8")
                noTraits:SetTextColor(Color(180, 180, 180))
                noTraits:SetText("No traits selected.")
                noTraits:SizeToContents()
                noTraits:DockMargin(8, 0, 8, 8)
            end

            -- DIVIDER
            local divider = scroll:Add("DPanel")
            divider:Dock(TOP)
            divider:SetTall(1)
            divider:DockMargin(8, 16, 8, 0)
            divider.Paint = function(_, w, h)
                surface.SetDrawColor(60, 68, 80, 200)
                surface.DrawRect(0, 0, w, h)
            end

            -- TOGGLE NAVIGATION BAR (BELOW TRAITS)
            local navBar = scroll:Add("Panel")
            navBar:Dock(TOP)
            navBar:SetTall(ScreenScale(24))
            navBar:DockMargin(8, 16, 8, 16)

            local gradientL = ix.util.GetMaterial("vgui/gradient-l")
            local gradientR = ix.util.GetMaterial("vgui/gradient-r")
            local baseBgColor = Color(25, 25, 25)

            local function TabButtonPaintBackground(this, width, height)
                local alignment = this:GetContentAlignment()
                local alpha = this.bActiveTab and (this.backgroundAlpha * 2) or this.currentBackgroundAlpha

                surface.SetDrawColor(ColorAlpha(baseBgColor, alpha))
                surface.SetMaterial(alignment == 6 and gradientR or gradientL)
                surface.DrawTexturedRect(0, 0, width, height)

                surface.SetDrawColor(ColorAlpha(this.backgroundColor, alpha))

                if ( alignment == 5 ) then
                    return
                end

                if ( alignment == 6 ) then
                    surface.DrawRect(width - this:GetTextInset() / 2, 0, this:GetTextInset() / 2, height)
                else
                    surface.DrawRect(0, 0, this:GetTextInset() / 2, height)
                end
            end

            local btnAttributes = navBar:Add("ixMenuButton")
            btnAttributes:Dock(LEFT)
            btnAttributes:SetWide(ScreenScale(80))
            btnAttributes:SetText("ATTRIBUTES", true, true)
            btnAttributes:SetFont("BlackwatchGenericFont10")
            btnAttributes.PaintBackground = function(this, width, height)
                TabButtonPaintBackground(this, width, height)
            end
            btnAttributes.OnCursorEntered = function(this)
                if (this:GetDisabled()) then
                    return
                end

                LocalPlayer():EmitSound("ui/hls_ui_select.wav")

                local color = this:GetTextColor()
                this:SetTextColorInternal(Color(math.max(color.r - 25, 0), math.max(color.g - 25, 0), math.max(color.b - 25, 0)))

                if (!this.bActiveTab) then
                    this:CreateAnimation(0.15, {
                        index = 1,
                        easing = "outSine",
                        target = {currentBackgroundAlpha = this.backgroundAlpha}
                    })
                end

                if (this.OnHovered) then
                    this:OnHovered()
                end
            end
            btnAttributes.OnCursorExited = function(this)
                if (this:GetDisabled()) then
                    return
                end

                if (this.color) then
                    this:SetTextColor(this.color)
                else
                    this:SetTextColor(color_white)
                end

                if (!this.bActiveTab) then
                    this:CreateAnimation(0.15, {
                        index = 1,
                        easing = "outSine",
                        target = {currentBackgroundAlpha = 0}
                    })
                end

                if (this.OnUnhovered) then
                    this:OnUnhovered()
                end
            end

            local btnFactions = navBar:Add("ixMenuButton")
            btnFactions:Dock(LEFT)
            btnFactions:SetWide(ScreenScale(80))
            btnFactions:SetText("FACTIONS", true, true)
            btnFactions:SetFont("BlackwatchGenericFont10")
            btnFactions:DockMargin(8, 0, 0, 0)
            btnFactions.PaintBackground = function(this, width, height)
                TabButtonPaintBackground(this, width, height)
            end
            btnFactions.OnCursorEntered = function(this)
                if (this:GetDisabled()) then
                    return
                end

                LocalPlayer():EmitSound("ui/hls_ui_select.wav")

                local color = this:GetTextColor()
                this:SetTextColorInternal(Color(math.max(color.r - 25, 0), math.max(color.g - 25, 0), math.max(color.b - 25, 0)))

                if (!this.bActiveTab) then
                    this:CreateAnimation(0.15, {
                        index = 1,
                        easing = "outSine",
                        target = {currentBackgroundAlpha = this.backgroundAlpha}
                    })
                end

                if (this.OnHovered) then
                    this:OnHovered()
                end
            end
            btnFactions.OnCursorExited = function(this)
                if (this:GetDisabled()) then
                    return
                end

                if (this.color) then
                    this:SetTextColor(this.color)
                else
                    this:SetTextColor(color_white)
                end

                if (!this.bActiveTab) then
                    this:CreateAnimation(0.15, {
                        index = 1,
                        easing = "outSine",
                        target = {currentBackgroundAlpha = 0}
                    })
                end

                if (this.OnUnhovered) then
                    this:OnUnhovered()
                end
            end

            local attributeRows = {}
            local factionRows = {}

            -- ATTRIBUTES SECTION (DOCK TOP)
            local customAttrs = {
                scavenging = {
                    name = "Scavenging",
                    description = "The ability to find useful items and materials in the environment. Higher levels increase the quality and quantity of discovered salvage.",
                    icon = "icons/skills/scavenging-icon128.png"
                },
                crafting = {
                    name = "Crafting",
                    description = "Skill in constructing tools, weapons, and equipment from raw materials. Higher levels unlock more complex recipes and improve crafting success.",
                    icon = "icons/skills/crafting-icon128.png"
                },
                cooking = {
                    name = "Cooking",
                    description = "The art of preparing meals from limited ingredients. Higher levels produce more nutritious food and reduce the risk of illness from spoiled rations.",
                    icon = "icons/skills/cooking-icon128.png"
                },
                farming = {
                    name = "Farming",
                    description = "Knowledge of cultivating crops and managing soil in urban and rural environments. Higher levels increase crop yield and growth speed.",
                    icon = "icons/skills/farming-icon128.png"
                },
                chemistry = {
                    name = "Chemistry",
                    description = "Understanding of chemical compounds and reactions. Higher levels improve the effectiveness of crafted medicines, explosives, and industrial chemicals.",
                    icon = "icons/skills/chemistry-icon128.png"
                },
                healing = {
                    name = "Healing",
                    description = "Medical expertise in treating wounds, infections, and ailments. Higher levels increase the effectiveness of bandages, medicine, and surgical procedures.",
                    icon = "icons/skills/healing-icon128.png"
                }
            }

            for attrKey, fallback in SortedPairs(customAttrs) do
                local attr = ix.attributes.list[attrKey]
                local value = char:GetAttribute(attrKey, 0)
                local name = attr and L(attr.name) or fallback.name
                local desc = (attr and attr.description) or fallback.description
                local iconPath = (attr and attr.icon) or fallback.icon

                -- Attribute card
                local row = scroll:Add("Panel")
                row:Dock(TOP)
                row:SetTall(84)
                row:DockMargin(8, 0, 8, 8)
                row.Paint = function(_, w, h)
                    surface.SetDrawColor(0, 0, 0, 150)
                    surface.DrawRect(0, 0, w, h)
                    surface.SetDrawColor(60, 68, 80, 120)
                    surface.DrawOutlinedRect(0, 0, w, h, 1)
                    surface.SetDrawColor(ColorAlpha(Color(233, 184, 81), 60))
                    surface.DrawRect(0, 0, 2, h)
                end

                local icon = row:Add("DPanel")
                icon:Dock(LEFT)
                icon:SetWide(48)
                icon:DockMargin(10, 10, 10, 10)
                icon.Paint = function(_, w, h)
                    if (iconPath) then
                        local mat = Material(iconPath)
                        if (mat and !mat:IsError()) then
                            surface.SetMaterial(mat)
                            surface.SetDrawColor(color_white)
                            surface.DrawTexturedRect(0, 0, w, h)
                        end
                    end
                end

                local textArea = row:Add("Panel")
                textArea:Dock(FILL)
                textArea:DockMargin(0, 8, 10, 8)

                local nameLevel = textArea:Add("DLabel")
                nameLevel:Dock(TOP)
                nameLevel:SetFont("BlackwatchGenericFont10")
                nameLevel:SetTextColor(color_white)
                nameLevel:SetText(name .. "  -  Level " .. math.Round(value))
                nameLevel:SizeToContents()

                if (desc != "") then
                    local descLabel = textArea:Add("DLabel")
                    descLabel:Dock(FILL)
                    descLabel:SetFont("BlackwatchGenericFont8")
                    descLabel:SetTextColor(Color(180, 180, 180))
                    descLabel:SetText(desc)
                    descLabel:SetWrap(true)
                end

                table.insert(attributeRows, row)
            end

            -- FACTIONS SECTION (DOCK TOP)
            local factionPointsNames = {
                ["Citizen"] = "Civic Points",
                ["Vortigaunt"] = "Loyality Points",
                ["Civil Protection"] = "Rank Points",
                --["Infestation Response Team"] = "Rank Points",
                --["Security Council"] = "Loyalty Points"
            }

            for _, faction in ipairs(ix.faction.indices) do
                local name = faction.name
                if (name == "Security Council") then continue end

                local desc = faction.description or ""
                local iconPath = faction.icon
                local factionColor = faction.color or color_white

                local pointsName = factionPointsNames[name]
                local pointsText = pointsName and ("  -  " .. pointsName .. ": 0") or ""

                -- Faction card
                local row = scroll:Add("Panel")
                row:Dock(TOP)
                row:SetTall(84)
                row:DockMargin(8, 0, 8, 8)
                row.Paint = function(_, w, h)
                    surface.SetDrawColor(0, 0, 0, 150)
                    surface.DrawRect(0, 0, w, h)
                    surface.SetDrawColor(60, 68, 80, 120)
                    surface.DrawOutlinedRect(0, 0, w, h, 1)
                    surface.SetDrawColor(ColorAlpha(factionColor, 60))
                    surface.DrawRect(0, 0, 2, h)
                end

                local icon = row:Add("DPanel")
                icon:Dock(LEFT)
                icon:SetWide(48)
                icon:DockMargin(10, 10, 10, 10)
                icon.Paint = function(_, w, h)
                    if (iconPath) then
                        local mat = Material(iconPath)
                        if (mat and !mat:IsError()) then
                            surface.SetMaterial(mat)
                            surface.SetDrawColor(color_white)
                            local iconSize = math.min(w, h) * 1.5
                            local iconX = (w - iconSize) / 2
                            local iconY = (h - iconSize) / 2
                            surface.DrawTexturedRect(iconX, iconY, iconSize, iconSize)
                        end
                    end
                end

                local textArea = row:Add("Panel")
                textArea:Dock(FILL)
                textArea:DockMargin(0, 8, 10, 8)

                local nameLevel = textArea:Add("DLabel")
                nameLevel:Dock(TOP)
                nameLevel:SetFont("BlackwatchGenericFont10")
                nameLevel:SetTextColor(color_white)
                nameLevel:SetText(name .. "  -  Level 0" .. pointsText)
                nameLevel:SizeToContents()

                if (desc != "") then
                    local descLabel = textArea:Add("DLabel")
                    descLabel:Dock(FILL)
                    descLabel:SetFont("BlackwatchGenericFont8")
                    descLabel:SetTextColor(Color(180, 180, 180))
                    descLabel:SetText(desc)
                    descLabel:SetWrap(true)
                end

                table.insert(factionRows, row)
            end

            -- Update active tab style and visibility
            local function ShowTab(tabName)
                activeTab = tabName
                local bAttributes = (tabName == "attributes")

                for _, r in ipairs(attributeRows) do
                    r:SetVisible(bAttributes)
                end
                for _, r in ipairs(factionRows) do
                    r:SetVisible(!bAttributes)
                end

                if (bAttributes) then
                    btnAttributes:SetBackgroundColor(Color(233, 184, 81))
                    btnAttributes:SetTextColor(color_white)
                    btnAttributes.bActiveTab = true
                    btnAttributes.currentBackgroundAlpha = btnAttributes.backgroundAlpha * 2

                    btnFactions:SetBackgroundColor(Color(233, 184, 81))
                    btnFactions:SetTextColor(Color(180, 180, 180))
                    btnFactions.bActiveTab = false
                    btnFactions.currentBackgroundAlpha = 0
                else
                    btnAttributes:SetBackgroundColor(Color(233, 184, 81))
                    btnAttributes:SetTextColor(Color(180, 180, 180))
                    btnAttributes.bActiveTab = false
                    btnAttributes.currentBackgroundAlpha = 0

                    btnFactions:SetBackgroundColor(Color(233, 184, 81))
                    btnFactions:SetTextColor(color_white)
                    btnFactions.bActiveTab = true
                    btnFactions.currentBackgroundAlpha = btnFactions.backgroundAlpha * 2
                end

                scroll:InvalidateLayout(true)
            end

            btnAttributes.DoClick = function()
                ShowTab("attributes")
            end

            btnFactions.DoClick = function()
                ShowTab("factions")
            end

            -- Initialize default selected state styling
            ShowTab("attributes")
        end
    }
end)