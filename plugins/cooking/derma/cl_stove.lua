local PANEL = {}

function PANEL:Init()
	self:SetSize(ScrW() * 0.75, ScrH() * 0.65)
	self:Center()
	self:MakePopup()

	self.header = self:Add("Panel")
	self.header:Dock(TOP)
	self.header:SetTall(48)
	self.header:DockPadding(16, 0, 16, 0)
	self.header.Paint = function(this, w, h)
		surface.SetDrawColor(30, 20, 5, 245)
		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(233, 184, 81, 120)
		surface.DrawRect(0, h - 1, w, 1)

		draw.SimpleText("GAS STOVE CONTROLS & RECIPES", "BlackwatchTitleFont16", 16, h / 2, Color(255, 230, 150), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	self.closeButton = self.header:Add("DButton")
	self.closeButton:SetText("×")
	self.closeButton:SetFont("BlackwatchTitleFont16")
	self.closeButton:SetTextColor(Color(220, 170, 74))
	self.closeButton:SetSize(32, 32)
	self.closeButton:Dock(RIGHT)
	self.closeButton:DockMargin(0, 8, 0, 8)
	self.closeButton.Paint = nil
	self.closeButton.DoClick = function()
		self:Remove()
	end

	self.sidebar = self:Add("Panel")
	self.sidebar:Dock(LEFT)
	self.sidebar:SetWide(240)
	self.sidebar:DockPadding(16, 16, 16, 16)
	self.sidebar.Paint = function(this, w, h)
		surface.SetDrawColor(25, 18, 6, 245)
		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(255, 210, 50, 60)
		surface.DrawLine(w - 1, 0, w - 1, h)
	end

	self.statusLabel = self.sidebar:Add("DLabel")
	self.statusLabel:SetFont("BlackwatchTitleFont14")
	self.statusLabel:SetTextColor(Color(255, 230, 150))
	self.statusLabel:SetText("STOVE STATUS")
	self.statusLabel:SizeToContents()
	self.statusLabel:Dock(TOP)
	self.statusLabel:DockMargin(0, 0, 0, 8)

	self.statusIndicator = self.sidebar:Add("Panel")
	self.statusIndicator:Dock(TOP)
	self.statusIndicator:SetTall(36)
	self.statusIndicator:DockMargin(0, 0, 0, 16)
	self.statusIndicator.Paint = function(this, w, h)
		if (!IsValid(self.entity)) then return end
		local active = self.entity:GetNetVar("active", false)
		local cooking = self.entity:GetNetVar("cooking")

		surface.SetDrawColor(active and Color(60, 40, 10, 220) or Color(35, 25, 8, 220))
		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(active and Color(249, 222, 98, 100) or Color(120, 100, 60, 60))
		surface.DrawOutlinedRect(0, 0, w, h, 1)
		surface.SetDrawColor(active and Color(249, 222, 98, 80) or Color(120, 100, 60, 40))
		surface.DrawRect(0, 0, 2, h)

		local txt, clr
		if (cooking) then
			local remaining = math.max(0, cooking.finishTime - CurTime())
			local minutes = math.floor(remaining / 60)
			local seconds = math.floor(remaining % 60)
			txt = string.format("COOKING... %02d:%02d", minutes, seconds)
			clr = Color(249, 222, 98)
		else
			txt = active and "ACTIVE / IGNITED" or "INACTIVE / COLD"
			clr = active and Color(249, 222, 98) or Color(150, 130, 80)
		end
		draw.SimpleText(txt, "BlackwatchGenericFont10", w / 2, h / 2, clr, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	self.fuelLabel = self.sidebar:Add("DLabel")
	self.fuelLabel:SetFont("BlackwatchTitleFont14")
	self.fuelLabel:SetTextColor(Color(255, 230, 150))
	self.fuelLabel:SetText("GAS RESERVOIR")
	self.fuelLabel:SizeToContents()
	self.fuelLabel:Dock(TOP)
	self.fuelLabel:DockMargin(0, 0, 0, 8)

	self.fuelBar = self.sidebar:Add("Panel")
	self.fuelBar:Dock(TOP)
	self.fuelBar:SetTall(28)
	self.fuelBar:DockMargin(0, 0, 0, 16)
	self.fuelBar.Paint = function(this, w, h)
		if (!IsValid(self.entity)) then return end
		local fuel = self.entity:GetNetVar("fuel", 0)

		surface.SetDrawColor(25, 18, 6, 220)
		surface.DrawRect(0, 0, w, h)

		local fillW = (fuel / 100) * w
		surface.SetDrawColor(233, 184, 81, 180)
		surface.DrawRect(0, 0, fillW, h)

		surface.SetDrawColor(255, 210, 50, 80)
		surface.DrawOutlinedRect(0, 0, w, h, 1)
		surface.SetDrawColor(249, 222, 98, 60)
		surface.DrawRect(0, 0, 2, h)

		draw.SimpleText(string.format("%d%% PROPANE", fuel), "BlackwatchGenericFont10", w / 2, h / 2, Color(255, 230, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	self.toggleBtn = self.sidebar:Add("DButton")
	self.toggleBtn:SetText("")
	self.toggleBtn:SetTall(36)
	self.toggleBtn:Dock(TOP)
	self.toggleBtn:DockMargin(0, 0, 0, 8)
	self.toggleBtn.Paint = function(this, w, h)
		if (!IsValid(self.entity)) then return end
		local active = self.entity:GetNetVar("active", false)
		local hover = this:IsHovered()

		surface.SetDrawColor(hover and Color(60, 45, 15, 220) or Color(40, 30, 10, 200))
		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(hover and Color(233, 184, 81, 120) or Color(255, 210, 50, 80))
		surface.DrawOutlinedRect(0, 0, w, h, 1)
		surface.SetDrawColor(hover and Color(233, 184, 81, 80) or Color(255, 210, 50, 40))
		surface.DrawRect(0, 0, 2, h)

		local txt = active and "TURN OFF STOVE" or "IGNITE BURNER"
		draw.SimpleText(txt, "BlackwatchGenericFont10", w / 2, h / 2, Color(255, 230, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	self.toggleBtn.DoClick = function()
		if (IsValid(self.entity)) then
			net.Start("ixCookingStoveToggle")
				net.WriteEntity(self.entity)
			net.SendToServer()
		end
	end

	self.refuelBtn = self.sidebar:Add("DButton")
	self.refuelBtn:SetText("")
	self.refuelBtn:SetTall(36)
	self.refuelBtn:Dock(TOP)
	self.refuelBtn:DockMargin(0, 0, 0, 8)
	self.refuelBtn.Paint = function(this, w, h)
		local hover = this:IsHovered()
		surface.SetDrawColor(hover and Color(60, 45, 15, 220) or Color(40, 30, 10, 200))
		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(hover and Color(233, 184, 81, 120) or Color(255, 210, 50, 80))
		surface.DrawOutlinedRect(0, 0, w, h, 1)
		surface.SetDrawColor(hover and Color(233, 184, 81, 80) or Color(255, 210, 50, 40))
		surface.DrawRect(0, 0, 2, h)

		draw.SimpleText("REFUEL STOVE", "BlackwatchGenericFont10", w / 2, h / 2, Color(255, 230, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	self.refuelBtn.DoClick = function()
		if (IsValid(self.entity)) then
			net.Start("ixCookingStoveRefuel")
				net.WriteEntity(self.entity)
			net.SendToServer()
		end
	end

	self.content = self:Add("Panel")
	self.content:Dock(FILL)
	self.content:DockPadding(16, 16, 16, 16)
	self.content.Paint = function(this, w, h)
		surface.SetDrawColor(20, 14, 5, 245)
		surface.DrawRect(0, 0, w, h)
	end

	self.recipesLabel = self.content:Add("DLabel")
	self.recipesLabel:SetFont("BlackwatchTitleFont14")
	self.recipesLabel:SetTextColor(Color(255, 230, 150))
	self.recipesLabel:SetText("AVAILABLE STOVE RECIPES")
	self.recipesLabel:SizeToContents()
	self.recipesLabel:Dock(TOP)
	self.recipesLabel:DockMargin(0, 0, 0, 8)

	-- Method filter toggle bar
	self.methodFilter = nil
	self.methodBar = self.content:Add("Panel")
	self.methodBar:Dock(TOP)
	self.methodBar:SetTall(32)
	self.methodBar:DockMargin(0, 0, 0, 10)
	self.methodBar.Paint = function(_, w, h)
		surface.SetDrawColor(30, 20, 5, 200)
		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(255, 210, 50, 40)
		surface.DrawLine(0, h - 1, w, h - 1)
	end

	local stoveMethods = {
		{ id = nil, label = "ALL" },
		{ id = "oven", label = "OVEN" },
		{ id = "pot", label = "POT" },
		{ id = "frying_pan", label = "FRIED" },
		{ id = "raw", label = "RAW" }
	}

	for _, method in ipairs(stoveMethods) do
		local btn = self.methodBar:Add("DButton")
		btn:SetText("")
		btn:SetWide(80)
		btn:Dock(LEFT)
		btn:DockMargin(0, 4, 6, 4)
		btn.methodID = method.id
		btn.Paint = function(this, w, h)
			local active = self.methodFilter == this.methodID
			local hover = this:IsHovered()
			surface.SetDrawColor(active and Color(60, 45, 15, 220) or hover and Color(45, 32, 12, 200) or Color(30, 20, 5, 180))
			surface.DrawRect(0, 0, w, h)
			surface.SetDrawColor(active and Color(249, 222, 98, 120) or Color(255, 210, 50, 60))
			surface.DrawOutlinedRect(0, 0, w, h, 1)
			if (active) then
				surface.SetDrawColor(249, 222, 98, 80)
				surface.DrawRect(0, 0, 2, h)
			end
			draw.SimpleText(this.methodID and method.label or "ALL", "BlackwatchGenericFont8", w / 2, h / 2, active and Color(249, 222, 98) or Color(180, 160, 120), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		btn.DoClick = function()
			if (self.methodFilter == btn.methodID) then
				self.methodFilter = nil
			else
				self.methodFilter = btn.methodID
			end
			self:PopulateRecipes()
		end
	end

	self.scroll = self.content:Add("DScrollPanel")
	self.scroll:Dock(FILL)

	local bar = self.scroll:GetVBar()
	bar:SetWide(6)
	bar.Paint = function(_, w, h) end
	bar.btnUp.Paint = function(_, w, h) end
	bar.btnDown.Paint = function(_, w, h) end
	bar.btnGrip.Paint = function(_, w, h)
		surface.SetDrawColor(233, 184, 81, 120)
		surface.DrawRect(0, 0, w, h)
	end

	self:PopulateRecipes()
end

function PANEL:SetEntity(entity)
	self.entity = entity
end

function PANEL:Think()
	if (IsValid(self.entity) and self.entity:GetNetVar("cooking")) then
		self.statusIndicator:InvalidateLayout()
	end
end

function PANEL:PopulateRecipes()
	self.scroll:Clear()

	local PLUGIN = ix.plugin.Get("cooking")
	if (!PLUGIN or !PLUGIN.recipes) then return end

	local inventoryItems = {}
	local char = LocalPlayer():GetCharacter()
	if (char) then
		local inv = char:GetInventory()
		if (inv) then
			for _, item in pairs(inv:GetItems()) do
				inventoryItems[item.uniqueID] = (inventoryItems[item.uniqueID] or 0) + 1
			end
		end
	end

	for _, recipe in ipairs(PLUGIN.recipes) do
		local recipe = recipe
		if (recipe.station != "stove" and recipe.station != "both") then
			continue
		end

		-- Method filter
		if (self.methodFilter and recipe.method != self.methodFilter) then
			continue
		end

		local itemCard = self.scroll:Add("Panel")
		itemCard:Dock(TOP)
		itemCard:SetTall(165)
		itemCard:DockMargin(0, 0, 10, 10)
		itemCard.Paint = function(this, w, h)
			surface.SetDrawColor(35, 25, 8, 220)
			surface.DrawRect(0, 0, w, h)
			surface.SetDrawColor(255, 210, 50, 60)
			surface.DrawOutlinedRect(0, 0, w, h, 1)
			surface.SetDrawColor(249, 222, 98, 80)
			surface.DrawRect(0, 0, 2, h)
		end

		local spawnIcon = itemCard:Add("SpawnIcon")
		spawnIcon:SetSize(72, 72)
		spawnIcon:SetPos(14, 24)
		spawnIcon:SetModel(recipe.model)
		spawnIcon:SetToolTip(nil)
		spawnIcon:SetDisabled(true)
		spawnIcon.PaintOver = function(this, w, h)
			local x, y = this:LocalToScreen(0, 0)
			local mx, my = gui.MousePos()
			if (mx >= x and mx <= x + w and my >= y and my <= y + h) then
				return true
			end
		end

		local infoPanel = itemCard:Add("Panel")
		infoPanel:SetPos(100, 10)
		infoPanel:SetSize(280, 140)

		local nameLbl = infoPanel:Add("DLabel")
		nameLbl:SetFont("BlackwatchTitleFont14")
		nameLbl:SetTextColor(Color(249, 222, 98))
		nameLbl:SetText(recipe.name)
		nameLbl:SetPos(0, 0)
		nameLbl:SizeToContents()

		local descLbl = infoPanel:Add("DLabel")
		descLbl:SetFont("BlackwatchGenericFont8")
		descLbl:SetTextColor(Color(180, 160, 120))
		descLbl:SetText(recipe.description)
		descLbl:SetPos(0, 32)
		descLbl:SetSize(280, 65)
		descLbl:SetWrap(true)

		local timeLbl = infoPanel:Add("DLabel")
		timeLbl:SetFont("BlackwatchGenericFont10")
		timeLbl:SetTextColor(Color(233, 184, 81))
		timeLbl:SetText(string.format("Cook Time: %d min", recipe.cookTime))
		timeLbl:SetPos(0, 92)
		timeLbl:SizeToContents()

		local ingPanel = itemCard:Add("Panel")
		ingPanel:SetPos(395, 10)
		ingPanel:SetSize(160, 140)

		local ingTitle = ingPanel:Add("DLabel")
		ingTitle:SetFont("BlackwatchGenericFont10")
		ingTitle:SetTextColor(Color(255, 230, 150))
		ingTitle:SetText("Ingredients:")
		ingTitle:SizeToContents()
		ingTitle:Dock(TOP)

		local canCook = true

		for ingID, amount in pairs(recipe.ingredients) do
			local count = inventoryItems[ingID] or 0
			if (count < amount) then canCook = false end

			local name = ingID
			local itemTable = ix.item.list[ingID]
			if (itemTable) then name = itemTable.name end

			local ingRow = ingPanel:Add("DLabel")
			ingRow:SetFont("BlackwatchGenericFont8")
			ingRow:SetTextColor(count >= amount and Color(180, 220, 140) or Color(220, 120, 80))
			ingRow:SetText(string.format("• %s (%d/%d)", name, count, amount))
			ingRow:SetWrap(true)
			ingRow:SetAutoStretchVertical(true)
			ingRow:Dock(TOP)
			ingRow:DockMargin(0, 2, 0, 2)
		end

		local cookBtn = itemCard:Add("DButton")
		cookBtn:SetSize(80, 32)
		cookBtn:SetPos(565, 55)
		cookBtn:SetText("")
		cookBtn.Paint = function(this, w, h)
			local hover = this:IsHovered()
			if (!canCook) then
				surface.SetDrawColor(25, 18, 6, 100)
				surface.DrawRect(0, 0, w, h)
				surface.SetDrawColor(120, 100, 60, 60)
				surface.DrawOutlinedRect(0, 0, w, h, 1)
			else
				surface.SetDrawColor(hover and Color(80, 60, 20, 220) or Color(50, 35, 12, 200))
				surface.DrawRect(0, 0, w, h)
				surface.SetDrawColor(hover and Color(249, 222, 98, 120) or Color(233, 184, 81, 80))
				surface.DrawOutlinedRect(0, 0, w, h, 1)
			end
			surface.SetDrawColor(canCook and Color(249, 222, 98, 60) or Color(120, 100, 60, 30))
			surface.DrawRect(0, 0, 2, h)

			draw.SimpleText("COOK", "BlackwatchGenericFont10", w / 2, h / 2, Color(255, 230, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		cookBtn.DoClick = function()
			if (!canCook) then
				LocalPlayer():Notify("You do not have all the required ingredients!")
				return
			end
			if (!IsValid(self.entity) or !self.entity:GetNetVar("active", false)) then
				LocalPlayer():Notify("The stove burner is not ignited!")
				return
			end
			if (self.entity:GetNetVar("cooking")) then
				LocalPlayer():Notify("Something is already cooking!")
				return
			end

			net.Start("ixCookingCookRecipe")
				net.WriteEntity(self.entity)
				net.WriteString(recipe.uniqueID)
			net.SendToServer()
		end
	end
end

function PANEL:Paint(width, height)
	ix.util.DrawBlurAt(0, 0, width, height)

	surface.SetDrawColor(20, 14, 5, 245)
	surface.DrawRect(0, 0, width, height)

	surface.SetDrawColor(255, 210, 50, 40)
	surface.DrawOutlinedRect(0, 0, width, height, 1)

	surface.SetDrawColor(80, 60, 20, 30)
	for i = 0, height, 4 do
		surface.DrawLine(0, i, width, i)
	end
end

vgui.Register("ixCookingStoveMenu", PANEL, "EditablePanel")