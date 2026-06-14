local PLUGIN = PLUGIN

PLUGIN.name = "Item Spawner"
PLUGIN.description = "Adds a beautiful custom item spawner tab under the settings menu for admins."
PLUGIN.author = "dayflare"

if (SERVER) then
	util.AddNetworkString("ixSpawnItem")

	net.Receive("ixSpawnItem", function(_, client)
		if (!IsValid(client) or !client:IsAdmin()) then return end

		local uniqueID = net.ReadString()
		local amount = math.Clamp(net.ReadUInt(4), 1, 10)
		local itemTable = ix.item.list[uniqueID]

		if (!itemTable) then return end

		local trace = client:GetEyeTrace()
		if (!trace.Hit) then return end

		local spawnPos = trace.HitPos + trace.HitNormal * 16

		for i = 1, amount do
			ix.item.Instance(0, uniqueID, {}, 0, 0, function(item)
				if (item and IsValid(client)) then
					item:Spawn(spawnPos + Vector(0, 0, (i - 1) * 8))
				end
			end)
		end

		client:Notify(string.format("Spawned %dx %s", amount, itemTable.name or uniqueID))
	end)
end

if (CLIENT) then
	ix.lang.AddTable("english", {
		items = "ITEMS"
	})

	hook.Add("CreateMenuButtons", "ixItemSpawnerMenu", function(tabs)
		if (!LocalPlayer():IsAdmin()) then return end

		tabs["settings"] = tabs["settings"] or {}
		tabs["settings"].Sections = tabs["settings"].Sections or {}
		tabs["settings"].Sections["items"] = {
			Create = function(info, container)
				container:Add("ixItemSpawner")
			end
		}
	end)

	local PANEL = {}

	function PANEL:Init()
		self:Dock(FILL)

		-- Search Bar at the Top
		self.searchBar = self:Add("ixIconTextEntry")
		self.searchBar:Dock(TOP)
		self.searchBar:SetEnterAllowed(false)
		self.searchBar:SetPlaceholderText("Search items by name or ID...")
		self.searchBar:DockMargin(0, 0, 0, 8)
		self.searchBar:SetTall(32)
		self.searchBar:SetBackgroundColor(Color(20, 24, 30, 200))
		if (self.searchBar.SetIconColor) then
			self.searchBar:SetIconColor(Color(80, 140, 220))
		end
		if (self.searchBar.SetTextColor) then
			self.searchBar:SetTextColor(Color(226, 230, 234))
		end

		-- Main Layout Container
		self.container = self:Add("Panel")
		self.container:Dock(FILL)

		-- Left Categories List Panel
		self.categoryPanel = self.container:Add("DScrollPanel")
		self.categoryPanel:Dock(LEFT)
		self.categoryPanel:SetWide(160)
		self.categoryPanel:DockMargin(0, 0, 8, 0)
		self.categoryPanel.Paint = function(_, w, h)
			surface.SetDrawColor(20, 24, 30, 150)
			surface.DrawRect(0, 0, w, h)
			surface.SetDrawColor(60, 68, 80, 80)
			surface.DrawOutlinedRect(0, 0, w, h, 1)
		end

		-- Style Categories Scrollbar
		local catVBar = self.categoryPanel:GetVBar()
		catVBar:SetWide(4)
		catVBar:SetHideButtons(true)
		catVBar.Paint = nil
		catVBar.btnGrip.Paint = function(_, width, height)
			surface.SetDrawColor(60, 68, 80, 150)
			surface.DrawRect(0, 0, width, height)
		end

		-- Right Items Grid/Scroll Panel
		self.gridScroll = self.container:Add("DScrollPanel")
		self.gridScroll:Dock(FILL)
		self.gridScroll.Paint = function(_, w, h)
			surface.SetDrawColor(20, 24, 30, 100)
			surface.DrawRect(0, 0, w, h)
			surface.SetDrawColor(60, 68, 80, 80)
			surface.DrawOutlinedRect(0, 0, w, h, 1)
		end

		-- Style Items Grid Scrollbar
		local gridVBar = self.gridScroll:GetVBar()
		gridVBar:SetWide(6)
		gridVBar:SetHideButtons(true)
		gridVBar.Paint = nil
		gridVBar.btnGrip.Paint = function(_, width, height)
			surface.SetDrawColor(80, 140, 220, 180)
			surface.DrawRect(0, 0, width, height)
		end

		-- Item Icons Layout Grid
		self.grid = self.gridScroll:Add("DIconLayout")
		self.grid:Dock(TOP)
		self.grid:SetSpaceX(8)
		self.grid:SetSpaceY(8)
		self.grid:SetBorder(8)

		-- State & Data Setup
		self.categories = {}
		self.activeCategory = "All"
		self.categoryButtons = {}

		self.items = {}
		for uniqueID, itemTable in pairs(ix.item.list) do
			local category = itemTable.category or "Miscellaneous"
			self.items[uniqueID] = {
				uniqueID = uniqueID,
				name = itemTable.name or uniqueID,
				model = itemTable.model or "models/error.mdl",
				category = category,
				skin = itemTable.skin or 0,
				description = itemTable.description or "",
				itemTable = itemTable
			}
		end

		-- Populate categories and main grid
		self:RebuildCategories()
		self:RebuildGrid()

		-- Hook Up Search Change Event
		self.searchBar.OnChange = function()
			self:RebuildGrid()
		end
	end

	function PANEL:RebuildCategories()
		-- Clear any existing buttons
		self.categoryPanel:Clear()
		self.categoryButtons = {}

		-- Gather categories list
		local foundCategories = {["All"] = true}
		for _, item in pairs(self.items) do
			if (item.category and item.category != "") then
				foundCategories[item.category] = true
			end
		end

		-- Sort them alphabetically, keeping "All" at the very top
		local sortedCats = {}
		for cat, _ in pairs(foundCategories) do
			if (cat != "All") then
				table.insert(sortedCats, cat)
			end
		end
		table.sort(sortedCats)
		table.insert(sortedCats, 1, "All")

		-- Populate Buttons
		for _, cat in ipairs(sortedCats) do
			local btn = self.categoryPanel:Add("DButton")
			btn:Dock(TOP)
			btn:SetText(cat:upper())
			btn:SetFont("BlackwatchGenericFont8")
			btn:SetTextColor(Color(180, 190, 200))
			btn:SetTall(28)
			btn:DockMargin(4, 4, 4, 0)

			btn.Paint = function(s, w, h)
				local active = (self.activeCategory == cat)
				if (active) then
					surface.SetDrawColor(80, 140, 220, 150)
					surface.DrawRect(0, 0, w, h)
					surface.SetDrawColor(80, 140, 220, 255)
					surface.DrawOutlinedRect(0, 0, w, h, 1)
					s:SetTextColor(color_white)
				else
					if (s:IsHovered()) then
						surface.SetDrawColor(40, 48, 60, 200)
						surface.DrawRect(0, 0, w, h)
						surface.SetDrawColor(80, 88, 100, 100)
						surface.DrawOutlinedRect(0, 0, w, h, 1)
						s:SetTextColor(color_white)
					else
						surface.SetDrawColor(25, 30, 38, 100)
						surface.DrawRect(0, 0, w, h)
						surface.SetDrawColor(60, 68, 80, 50)
						surface.DrawOutlinedRect(0, 0, w, h, 1)
						s:SetTextColor(Color(180, 190, 200))
					end
				end
			end

			btn.DoClick = function()
				self.activeCategory = cat
				self:RebuildGrid()
			end

			self.categoryButtons[cat] = btn
		end
	end

	function PANEL:RebuildGrid()
		self.grid:Clear(true)

		local query = string.PatternSafe(self.searchBar:GetText():lower())

		-- Filter and gather matching items
		local matchedItems = {}
		for _, item in pairs(self.items) do
			local catMatch = (self.activeCategory == "All" or item.category == self.activeCategory)
			local nameMatch = (query == "" or item.name:lower():find(query, 1, true) or item.uniqueID:lower():find(query, 1, true))

			if (catMatch and nameMatch) then
				table.insert(matchedItems, item)
			end
		end

		-- Sort alphabetically by item name
		table.sort(matchedItems, function(a, b)
			return a.name < b.name
		end)

		-- Create elements in grid
		for _, item in ipairs(matchedItems) do
			local card = self.grid:Add("DPanel")
			card:SetSize(84, 114)
			card.Paint = function(_, w, h)
				surface.SetDrawColor(18, 22, 28, 200)
				surface.DrawRect(0, 0, w, h)
				surface.SetDrawColor(60, 68, 80, 80)
				surface.DrawOutlinedRect(0, 0, w, h, 1)
			end

			-- SpawnIcon for Model Display
			local icon = vgui.Create("SpawnIcon", card)
			icon:Dock(TOP)
			icon:SetTall(76)
			icon:SetModel(item.model, item.skin)
			icon:SetTooltip(string.format("Name: %s\nID: %s\nCategory: %s\nDescription: %s", item.name, item.uniqueID, item.category, item.description))

			-- Left-click direct spawn
			icon.DoClick = function()
				net.Start("ixSpawnItem")
					net.WriteString(item.uniqueID)
					net.WriteUInt(1, 4)
				net.SendToServer()
			end

			-- Right-click context spawn options (1 to 10)
			icon.DoRightClick = function()
				local menu = DermaMenu()

				menu:AddOption("Spawn x1", function()
					net.Start("ixSpawnItem")
						net.WriteString(item.uniqueID)
						net.WriteUInt(1, 4)
					net.SendToServer()
				end):SetIcon("icon16/add.png")

				for i = 2, 10 do
					menu:AddOption("Spawn x" .. i, function()
						net.Start("ixSpawnItem")
							net.WriteString(item.uniqueID)
							net.WriteUInt(i, 4)
						net.SendToServer()
					end):SetIcon("icon16/add.png")
				end

				menu:AddSpacer()
				menu:AddOption("Copy ID: " .. item.uniqueID, function()
					SetClipboardText(item.uniqueID)
					LocalPlayer():Notify("Copied '" .. item.uniqueID .. "' to clipboard.")
				end):SetIcon("icon16/page_copy.png")

				menu:Open()
			end

			-- Label for Item Name
			local label = vgui.Create("DLabel", card)
			label:Dock(FILL)
			label:SetText(item.name)
			label:SetFont("BlackwatchGenericFont8")
			label:SetTextColor(Color(220, 220, 220))
			label:SetContentAlignment(5) -- Center-Center
			label:SetWrap(true)
			label:DockMargin(4, 0, 4, 4)
		end
	end

	vgui.Register("ixItemSpawner", PANEL, "Panel")
end
