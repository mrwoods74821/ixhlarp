local PANEL = {}

DEFINE_BASECLASS("ixSubpanelParent")

function PANEL:Init()
    if (IsValid(LocalPlayer()) and LocalPlayer():GetNetVar("isSleeping")) then
        self:Remove()
        return
    end

    if ( IsValid(ix.gui.scoreboard) ) then
        ix.gui.scoreboard:Remove()
    end

    ix.gui.scoreboard = self

    self.x = -self:GetWide()
    self.padding = ScreenScale(16)
    self.noAnchor = CurTime() + 0.3
    self.anchorMode = true

    self:SetSize(ScrW() / 3, ScrH())
    self:SetPos(-self:GetWide(), 0)
    self:MakePopup()

    LocalPlayer():EmitSound("Helix.Whoosh")

    local topPanel = self:Add("DPanel")
    topPanel:Dock(TOP)
    topPanel:SetSize(self:GetWide(), self.padding)
    topPanel:SetPaintBackground(false)

    local label = topPanel:Add("DLabel")
    label:Dock(LEFT)
    label:DockMargin(self.padding / 4, 0, 0, 0)
    label:SetFont("BlackwatchTitleFont10")
    label:SetText("BLACKWATCH")
    label:SetTextColor(ix.config.Get("color"))
    label:SizeToContents()

    local button = topPanel:Add("ixMenuButton")
    button:Dock(FILL)
    button:DockMargin(8, 8, 8, 8)
    button:SetWide(topPanel:GetWide() / 3)
    button:SetText("Discord")
    button.DoClick = function()
        gui.OpenURL("https://minerva-servers.com/discord/")
    end

    local scroller = self:Add("DScrollPanel")
    scroller:Dock(FILL)
    scroller:DockMargin(self.padding / 2, 0, self.padding / 2, 0)

    local players = {}
    for k, v in player.Iterator() do
        players[#players + 1] = v
    end

    table.sort(players, function(a, b)
        local aUserGroup = CAMI.GetUsergroup(a:GetUserGroup())
        local bUserGroup = CAMI.GetUsergroup(b:GetUserGroup())

        if ( !aUserGroup or !bUserGroup ) then
            return ( aUserGroup.Order or 0 ) > ( bUserGroup.Order or 0 )
        end
    end)

    for k, v in ipairs(players) do
        if ( !IsValid(v) ) then continue end

        local panel = scroller:Add("DButton")
        panel:Dock(TOP)
        panel:SetText("")
        panel:SetTall(self.padding / 1.25)

        panel.alpha = 255 / 2
        panel.Paint = function(this, width, height)
            surface.SetDrawColor(100, 100, 100, this.alpha)
            surface.DrawRect(0, 0, width, height)
        end

        panel.OnCursorEntered = function(this)
            this:CreateAnimation(0.25, {
                index = 1,
                target = {alpha = 255},
                easing = "outSine"
            })
        end

        panel.OnCursorExited = function(this)
            this:CreateAnimation(0.25, {
                index = 1,
                target = {alpha = 255 / 2},
                easing = "outSine"
            })
        end

        panel.DoRightClick = function(this)
            local menu = DermaMenu()

            menu:AddOption(L("viewProfile"), function()
                v:ShowProfile()
            end)

            menu:AddOption(L("copySteamID"), function()
                SetClipboardText(v:IsBot() and v:EntIndex() or v:SteamID())
            end)

            hook.Run("PopulateScoreboardPlayerMenu", v, menu)

            menu:Open()
        end

        local avatar = panel:Add("AvatarImage")
        avatar:SetSize(panel:GetTall(), panel:GetTall())
        avatar:Dock(LEFT)
        avatar:SetPlayer(v, 64)
        avatar:SetMouseInputEnabled(false)

        local name = panel:Add("DLabel")
        name:Dock(FILL)
        name:DockMargin(8, 0, 0, 0)
        name:SetFont("BlackwatchGenericFont10")
        name:SetText(v:SteamName())
        name:SetTextColor(color_white)
        name:SizeToContents()
        name:SetContentAlignment(4)
        name:SetMouseInputEnabled(false)

        local ping = panel:Add("DLabel")
        ping:Dock(RIGHT)
        ping:DockMargin(0, 0, 8, 0)
        ping:SetFont("BlackwatchGenericFont10")
        ping:SetText(v:Ping())
        ping:SetTextColor(color_white)
        ping:SetWide(self.padding)
        ping:SetContentAlignment(5)
        ping:SetMouseInputEnabled(false)
        ping.Think = function(this)
            if ( !IsValid(v) ) then
                return
            end

            if ( ( this.nextUpdate or 0 ) < CurTime( )) then
                this.nextUpdate = CurTime() + 1

                this:SetText(v:Ping())

                if ( v:Ping() > 200 ) then
                    this:SetTextColor(derma.GetColor("Error", this))
                elseif ( v:Ping() > 100 ) then
                    this:SetTextColor(derma.GetColor("Warning", this))
                else
                    this:SetTextColor(color_white)
                end
            end
        end

        local userGroupLabel = panel:Add("DLabel")
        userGroupLabel:Dock(RIGHT)
        userGroupLabel:DockMargin(0, 0, 8, 0)
        userGroupLabel:SetFont("BlackwatchGenericFont10")
        userGroupLabel:SetText(ix.util.CapitalizeFirst(v:GetUserGroup()))
        userGroupLabel:SetTextColor(color_white)
        userGroupLabel:SetWide(self.padding * 3)
        userGroupLabel:SetContentAlignment(5)
        userGroupLabel:SetMouseInputEnabled(false)

        userGroupLabel.Think = function(this)
            if ( !IsValid(v) ) then
                return
            end

            if ( ( this.nextUpdate or 0 ) < CurTime() ) then
                this.nextUpdate = CurTime() + 1

                local userGroupInfo = CAMI.GetUsergroup(v:GetUserGroup())
                if ( !userGroupInfo ) then return end

                if ( userGroupInfo.Color ) then
                    this:SetTextColor(userGroupInfo.Color)
                end

                if ( userGroupInfo.DisplayName ) then
                    this:SetText(userGroupInfo.DisplayName)
                else
                    this:SetText(ix.util.CapitalizeFirst(v:GetUserGroup()))
                end
            end
        end
    end

    self:OpenSequence()
end

function PANEL:OpenSequence()
    self:CreateAnimation(0.25, {
        index = 1,
        target = {x = 0},
        easing = "outSine",
        Think = function(animation, panel)
            panel:SetPos(panel.x, 0)
        end
    })
end

function PANEL:CloseSequence()
    self:CreateAnimation(0.25, {
        index = 1,
        target = {x = -self:GetWide()},
        easing = "outSine",
        Think = function(animation, panel)
            panel:SetPos(panel.x, 0)
        end,
        OnComplete = function(animation, panel)
            BaseClass.Remove(panel)
        end
    })
end

function PANEL:Remove()
    if ( self.bClosing ) then
        return
    end

    self.bClosing = true
    self:SetKeyboardInputEnabled(false)
    self:SetMouseInputEnabled(false)

    LocalPlayer():EmitSound("Helix.Whoosh")

    self:CloseSequence()
end

function PANEL:Think()
    if ( self.bClosing ) then
        return
    end

    local bTabDown = input.IsKeyDown(KEY_TAB) or input.IsKeyDown(KEY_ESCAPE) or input.IsKeyDown(KEY_F4)
    if ( bTabDown and ( self.noAnchor or CurTime() + 0.4 ) < CurTime() and self.anchorMode ) then
        self.anchorMode = false
    end

    if ( ( !self.anchorMode and !bTabDown ) or gui.IsGameUIVisible() ) then
        self:Remove()
    end
end

function PANEL:OnKeyCodePressed(key)
    self.noAnchor = CurTime() + 0.3

    if ( key == KEY_TAB or key == KEY_ESCAPE or key == KEY_F4 ) then
        self:Remove()
    end
end

local gradient = ix.util.GetMaterial("vgui/gradient-l")
function PANEL:Paint(width, height)
    ix.util.DrawBlur(self, 10, 0)
    
    surface.SetDrawColor(ColorAlpha(ix.config.Get("color"), 255 / 10))
    surface.DrawRect(0, 0, width, height)

    surface.SetDrawColor(50, 50, 50, 255 / 1.25)
    surface.DrawRect(0, 0, width, height)

    surface.SetDrawColor(25, 25, 25, 255)
    surface.SetMaterial(gradient)
    surface.DrawTexturedRect(0, 0, width, height)

    BaseClass.Paint(self, width, height)
end

vgui.Register("ixScoreboard", PANEL, "ixSubpanelParent")

if ( IsValid(ix.gui.scoreboard) ) then
    ix.gui.scoreboard:Remove()
end