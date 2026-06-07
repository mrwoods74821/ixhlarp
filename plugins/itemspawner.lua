PLUGIN.name = "Item Spawner"
PLUGIN.description = "Adds a Helix Items category to the spawn menu for spawning items."
PLUGIN.author = "dayflare"

if (SERVER) then
	util.AddNetworkString("ixSpawnItem")

	net.Receive("ixSpawnItem", function(_, client)
		if (!client:IsAdmin()) then return end

		local uniqueID = net.ReadString()
		local itemTable = ix.item.list[uniqueID]

		if (!itemTable) then return end

		local trace = client:GetEyeTrace()
		if (!trace.Hit) then return end

		local spawnPos = trace.HitPos + trace.HitNormal * 16

		ix.item.Instance(0, uniqueID, {}, 0, 0, function(item)
			item:Spawn(spawnPos)
		end)
	end)
end

if (CLIENT) then
	hook.Add("PopulateContent", "ixItemSpawner", function(pnlContent, tree, node)
		local viewPanel = vgui.Create("ContentContainer", pnlContent)
		viewPanel:SetVisible(false)
		viewPanel.IconList:SetReadOnly(true)

		local rootNode = node:AddNode("Helix Items", "icon16/box.png")
		rootNode.pnlContent = pnlContent
		rootNode.ViewPanel = viewPanel

		-- Group items by category
		local categories = {}

		for uniqueID, itemTable in pairs(ix.item.list) do
			local category = itemTable.category or "Miscellaneous"

			if (!categories[category]) then
				categories[category] = {}
			end

			categories[category][#categories[category] + 1] = {
				uniqueID = uniqueID,
				itemTable = itemTable
			}
		end

		-- Sort category names
		local sortedCategories = {}
		for name, _ in pairs(categories) do
			sortedCategories[#sortedCategories + 1] = name
		end
		table.sort(sortedCategories)

		for _, categoryName in ipairs(sortedCategories) do
			local categoryNode = rootNode:AddNode(categoryName, "icon16/folder.png")

			categoryNode.DoClick = function()
				viewPanel:Clear(true)

				local items = categories[categoryName]

				-- Sort items by name
				table.sort(items, function(a, b)
					return a.itemTable.name < b.itemTable.name
				end)

				for _, itemData in ipairs(items) do
					local icon = vgui.Create("ContentIcon", viewPanel)
					icon:SetMaterial("icon16/box.png")
					icon:SetName(itemData.itemTable.name or itemData.uniqueID)

					if (itemData.itemTable.model) then
						icon:SetSpawnIcon(itemData.itemTable.model)
					end

					icon.DoClick = function()
						net.Start("ixSpawnItem")
							net.WriteString(itemData.uniqueID)
						net.SendToServer()
					end

					icon.OpenMenu = function(self)
						local menu = DermaMenu()
						menu:AddOption("Copy Unique ID: " .. itemData.uniqueID, function()
							SetClipboardText(itemData.uniqueID)
						end):SetIcon("icon16/page_copy.png")
						menu:Open()
					end

					viewPanel:Add(icon)
				end

				rootNode.pnlContent:SwitchPanel(viewPanel)
			end
		end
	end)
end
