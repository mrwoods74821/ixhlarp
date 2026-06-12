local COLOR_PANEL = Color(24, 28, 34, 245)
local COLOR_BORDER = Color(60, 68, 80, 120)
local COLOR_TEXT = Color(226, 230, 234)
local COLOR_TEXT_DIM = Color(140, 150, 165)
local COLOR_ACCENT = Color(80, 140, 220)

local function DrawDarkPanel(x, y, w, h, accent)
	surface.SetDrawColor(COLOR_PANEL)
	surface.DrawRect(x, y, w, h)
	surface.SetDrawColor(COLOR_BORDER)
	surface.DrawOutlinedRect(x, y, w, h, 1)

	if (accent) then
		surface.SetDrawColor(ColorAlpha(COLOR_ACCENT, 180))
		surface.DrawRect(x, y, 2, h)
	end
end

local PANEL = {}

function PANEL:Init()
	self:SetSize(900, 550)
	self:Center()
	self:MakePopup()

	-- Header Panel
	self.header = self:Add("Panel")
	self.header:Dock(TOP)
	self.header:SetTall(50)
	self.header.Paint = function(this, w, h)
		surface.SetDrawColor(0, 0, 0, 100)
		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(COLOR_BORDER)
		surface.DrawLine(0, h - 1, w, h - 1)

		draw.SimpleText("CAMPFIRE CONTROLS & RECIPES", "BlackwatchTitleFont16", 15, h / 2, COLOR_TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	-- Close Button
	self.closeButton = self.header:Add("DButton")
	self.closeButton:SetText("✕")
	self.closeButton:SetFont("BlackwatchGenericFont12")
	self.closeButton:SetTextColor(COLOR_TEXT_DIM)
	self.closeButton:SetSize(40, 40)
	self.closeButton:Dock(RIGHT)
	self.closeButton:DockMargin(0, 5, 10, 5)
	self.closeButton.Paint = function(this, w, h)
		if (this:IsHovered()) then
			this:SetTextColor(Color(255, 100, 100))
		else
			this:SetTextColor(COLOR_TEXT_DIM)
		end
	end
	self.closeButton.DoClick = function()
		self:Remove()
	end

	-- Left Sidebar for Campfire Controls
	self.sidebar = self:Add("Panel")
	self.sidebar:Dock(LEFT)
	self.sidebar:SetWide(240)
	self.sidebar:DockPadding(15, 15, 15, 15)
	self.sidebar.Paint = function(this, w, h)
		surface.SetDrawColor(COLOR_PANEL)
		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(COLOR_BORDER)
		surface.DrawLine(w - 1, 0, w - 1, h)
	end

	-- State label
	self.stateLabel = self.sidebar:Add("DLabel")
	self.stateLabel:SetFont("BlackwatchTitleFont14")
	self.stateLabel:SetTextColor(COLOR_TEXT)
	self.stateLabel:SetText("CAMPFIRE STATUS")
	self.stateLabel:SizeToContents()
	self.stateLabel:Dock(TOP)

	-- Active status display
	self.statusIndicator = self.sidebar:Add("Panel")
	self.statusIndicator:Dock(TOP)
	self.statusIndicator:SetTall(40)
	self.statusIndicator:DockMargin(0, 10, 0, 15)
	self.statusIndicator.Paint = function(this, w, h)
		if (!IsValid(self.entity)) then return end
		local active = self.entity:GetNetVar("active", false)

		surface.SetDrawColor(active and Color(40, 25, 15) or Color(30, 30, 30))
		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(active and Color(255, 150, 50, 50) or Color(150, 150, 150, 50))
		surface.DrawOutlinedRect(0, 0, w, h, 1)

		local txt = active and "BURNING / LIT" or "UNLIT / COLD"
		local clr = active and Color(255, 150, 50) or Color(150, 150, 150)
		draw.SimpleText(txt, "BlackwatchGenericFont10", w / 2, h / 2, clr, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	-- Fuel label
	self.fuelLabel = self.sidebar:Add("DLabel")
	self.fuelLabel:SetFont("BlackwatchTitleFont14")
	self.fuelLabel:SetTextColor(COLOR_TEXT)
	self.fuelLabel:SetText("CAMPFIRE FUEL")
	self.fuelLabel:SizeToContents()
	self.fuelLabel:Dock(TOP)

	-- Fuel progress bar
	self.fuelBar = self.sidebar:Add("Panel")
	self.fuelBar:Dock(TOP)
	self.fuelBar:SetTall(30)
	self.fuelBar:DockMargin(0, 10, 0, 20)
	self.fuelBar.Paint = function(this, w, h)
		if (!IsValid(self.entity)) then return end
		local fuel = self.entity:GetNetVar("fuel", 0)

		-- background
		surface.SetDrawColor(30, 30, 30, 200)
		surface.DrawRect(0, 0, w, h)

		-- progress
		local fillW = (fuel / 100) * w
		surface.SetDrawColor(220, 120, 40, 180)
		surface.DrawRect(0, 0, fillW, h)

		surface.SetDrawColor(COLOR_BORDER)
		surface.DrawOutlinedRect(0, 0, w, h, 1)

		draw.SimpleText(string.format("%d%% FIREWOOD", fuel), "BlackwatchGenericFont10", w / 2, h / 2, COLOR_TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	-- Ignite campfire button
	self.toggleBtn = self.sidebar:Add("DButton")
	self.toggleBtn:SetText("")
	self.toggleBtn:SetFont("BlackwatchGenericFont12")
	self.toggleBtn:SetTextColor(COLOR_TEXT)
	self.toggleBtn:SetTall(40)
	self.toggleBtn:Dock(TOP)
	self.toggleBtn:DockMargin(0, 0, 0, 10)
	self.toggleBtn.Paint = function(this, w, h)
		if (!IsValid(self.entity)) then return end
		local active = self.entity:GetNetVar("active", false)

		surface.SetDrawColor(this:IsHovered() and Color(60, 68, 80) or Color(40, 48, 56))
		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(COLOR_BORDER)
		surface.DrawOutlinedRect(0, 0, w, h, 1)

		local txt = active and "EXTINGUISH FIRE" or "IGNITE WITH MATCHES"
		draw.SimpleText(txt, "BlackwatchGenericFont10", w / 2, h / 2, COLOR_TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	self.toggleBtn.DoClick = function()
		if (IsValid(self.entity)) then
			net.Start("ixCookingCampfireIgnite")
				net.WriteEntity(self.entity)
			net.SendToServer()
		end
	end

	-- Add Firewood button
	self.refuelBtn = self.sidebar:Add("DButton")
	self.refuelBtn:SetText("")
	self.refuelBtn:SetFont("BlackwatchGenericFont12")
	self.refuelBtn:SetTextColor(COLOR_TEXT)
	self.refuelBtn:SetTall(40)
	self.refuelBtn:Dock(TOP)
	self.refuelBtn.Paint = function(this, w, h)
		surface.SetDrawColor(this:IsHovered() and Color(60, 68, 80) or Color(40, 48, 56))
		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(COLOR_BORDER)
		surface.DrawOutlinedRect(0, 0, w, h, 1)

		draw.SimpleText("ADD FIREWOOD", "BlackwatchGenericFont10", w / 2, h / 2, COLOR_TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	self.refuelBtn.DoClick = function()
		if (IsValid(self.entity)) then
			net.Start("ixCookingCampfireAddWood")
				net.WriteEntity(self.entity)
			net.SendToServer()
		end
	end

	-- Right Panel for Recipes
	self.content = self:Add("Panel")
	self.content:Dock(FILL)
	self.content:DockPadding(15, 15, 15, 15)
	self.content.Paint = function(this, w, h)
		surface.SetDrawColor(20, 24, 28, 250)
		surface.DrawRect(0, 0, w, h)
	end

	self.recipesLabel = self.content:Add("DLabel")
	self.recipesLabel:SetFont("BlackwatchTitleFont14")
	self.recipesLabel:SetTextColor(COLOR_TEXT)
	self.recipesLabel:SetText("AVAILABLE CAMPFIRE RECIPES")
	self.recipesLabel:SizeToContents()
	self.recipesLabel:Dock(TOP)
	self.recipesLabel:DockMargin(0, 0, 0, 15)

	self.scroll = self.content:Add("DScrollPanel")
	self.scroll:Dock(FILL)

	-- Populate recipes list on load
	self:PopulateRecipes()
end

function PANEL:SetEntity(entity)
	self.entity = entity
end

function PANEL:PopulateRecipes()
	self.scroll:Clear()

	local PLUGIN = ix.plugin.Get("cooking")
	if (!PLUGIN or !PLUGIN.recipes) then return end

	-- Get player's inventory items to count ingredients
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
		local recipe = recipe -- capture for closure
		-- Only show recipes compatible with the campfire
		if (recipe.station != "campfire" and recipe.station != "both") then
			continue
		end

		local itemCard = self.scroll:Add("Panel")
		itemCard:Dock(TOP)
		itemCard:SetTall(140)
		itemCard:DockMargin(0, 0, 10, 12)
		itemCard.Paint = function(this, w, h)
			DrawDarkPanel(0, 0, w, h, true)
		end

		-- Spawnicon / Icon
		local spawnIcon = itemCard:Add("SpawnIcon")
		spawnIcon:SetSize(72, 72)
		spawnIcon:SetPos(15, 24)
		spawnIcon:SetModel(recipe.model)
		spawnIcon:SetToolTip(recipe.name)

		-- Info Panel (Name + description + time)
		local infoPanel = itemCard:Add("Panel")
		infoPanel:SetPos(100, 10)
		infoPanel:SetSize(250, 115)

		local nameLbl = infoPanel:Add("DLabel")
		nameLbl:SetFont("BlackwatchTitleFont14")
		nameLbl:SetTextColor(Color(255, 150, 50))
		nameLbl:SetText(recipe.name)
		nameLbl:SetPos(0, 0)
		nameLbl:SizeToContents()

		local descLbl = infoPanel:Add("DLabel")
		descLbl:SetFont("BlackwatchGenericFont8")
		descLbl:SetTextColor(COLOR_TEXT_DIM)
		descLbl:SetText(recipe.description)
		descLbl:SetPos(0, 32)
		descLbl:SetSize(250, 55)
		descLbl:SetWrap(true)

		local timeLbl = infoPanel:Add("DLabel")
		timeLbl:SetFont("BlackwatchGenericFont10")
		timeLbl:SetTextColor(Color(255, 180, 80))
		timeLbl:SetText(string.format("Cook Time: %ds", recipe.cookTime))
		timeLbl:SetPos(0, 92)
		timeLbl:SizeToContents()

		-- Ingredients Required
		local ingPanel = itemCard:Add("Panel")
		ingPanel:SetPos(365, 10)
		ingPanel:SetSize(140, 115)

		local ingTitle = ingPanel:Add("DLabel")
		ingTitle:SetFont("BlackwatchGenericFont10")
		ingTitle:SetTextColor(COLOR_TEXT)
		ingTitle:SetText("Ingredients:")
		ingTitle:SizeToContents()
		ingTitle:Dock(TOP)

		local canCook = true

		for ingID, amount in pairs(recipe.ingredients) do
			local count = inventoryItems[ingID] or 0
			if (count < amount) then
				canCook = false
			end

			-- Look up ingredient's friendly name
			local name = ingID
			local itemTable = ix.item.list[ingID]
			if (itemTable) then
				name = itemTable.name
			end

			local ingRow = ingPanel:Add("DLabel")
			ingRow:SetFont("BlackwatchGenericFont8")
			ingRow:SetTextColor(count >= amount and Color(100, 220, 100) or Color(220, 100, 100))
			ingRow:SetText(string.format("• %s (%d/%d)", name, count, amount))
			ingRow:SetWrap(true)
			ingRow:SetAutoStretchVertical(true)
			ingRow:Dock(TOP)
			ingRow:DockMargin(0, 2, 0, 2)
		end

		-- Cook Button (Disabled / Prototyping)
		local cookBtn = itemCard:Add("DButton")
		cookBtn:SetSize(80, 36)
		cookBtn:SetPos(515, 42)
		cookBtn:SetText("")
		cookBtn:SetFont("BlackwatchGenericFont10")
		cookBtn:SetTextColor(COLOR_TEXT)
		cookBtn.Paint = function(this, w, h)
			local hover = this:IsHovered()
			if (!canCook) then
				surface.SetDrawColor(30, 30, 30, 100)
			else
				surface.SetDrawColor(hover and Color(180, 110, 50) or Color(130, 80, 35))
			end
			surface.DrawRect(0, 0, w, h)
			surface.SetDrawColor(COLOR_BORDER)
			surface.DrawOutlinedRect(0, 0, w, h, 1)

			draw.SimpleText("COOK", "BlackwatchGenericFont10", w / 2, h / 2, COLOR_TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		cookBtn.DoClick = function()
			if (!canCook) then
				LocalPlayer():Notify("You do not have all the required ingredients!")
				return
			end
			if (!IsValid(self.entity) or !self.entity:GetNetVar("active", false)) then
				LocalPlayer():Notify("The campfire is not burning!")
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
	DrawDarkPanel(0, 0, width, height, false)
end

vgui.Register("ixCookingCampfireMenu", PANEL, "EditablePanel")
