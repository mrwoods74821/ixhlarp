local PLUGIN = PLUGIN

PLUGIN.name = "Buffs"
PLUGIN.description = "Status effects like bleeding, parasites, and spores."
PLUGIN.author = "dayflare"

PLUGIN.buffs = {
	bleeding = {
		name = "Bleeding",
		icon = "vgui/buffs/bleeding.png",
		overlay = "overlays/blood_vignette.png",
		overlayVort = "overlays/blood_vignette_xen.png"
	},
	parasites = {
		name = "Parasites",
		icon = "vgui/buffs/parasites.png"
	},
	spores = {
		name = "Spores",
		icon = "vgui/buffs/spores.png"
	}
}

PLUGIN.affectedFactions = {
	["Citizen"] = true,
	["Vortigaunt"] = true,
	["Civil Protection"] = true,
	["Security Council"] = true
}

function PLUGIN:CanGetBuffs(ply)
	local char = ply:GetCharacter()
	if (!char) then return false end

	local faction = ix.faction.GetByID(char:GetFaction())
	if (!faction) then return false end

	return self.affectedFactions[faction.name] or false
end

function PLUGIN:GetBuffs(ply)
	if (!IsValid(ply)) then return {} end

	local buffs = {}
	local now = os.time()

	for buffID, buffData in pairs(self.buffs) do
		local expires = ply:GetNetVar(buffID .. "Expires", 0)
		if (expires == 0) then continue end
		if (expires >= 9999999999 or expires > now) then
			buffs[buffID] = buffData
		end
	end

	return buffs
end

function PLUGIN:HasBuff(ply, buffID)
	if (!IsValid(ply)) then return false end

	local expires = ply:GetNetVar(buffID .. "Expires", 0)
	if (expires == 0) then return false end
	if (expires >= 9999999999) then return true end
	return expires > os.time()
end

function PLUGIN:ApplyBuff(ply, buffID, duration)
	if (!self:CanGetBuffs(ply)) then return false end

	local expires = os.time() + duration
	ply:SetNetVar(buffID .. "Expires", expires)

	return true
end

function PLUGIN:RemoveBuff(ply, buffID)
	if (!IsValid(ply)) then return false end

	ply:SetNetVar(buffID .. "Expires", 0)
	return true
end

if (CLIENT) then
	local PANEL = {}

	function PANEL:Init()
		self:SetSize(ScreenScale(24), 100)
		self.icons = {}
	end

	function PANEL:Think()
		local ply = LocalPlayer()
		if (!IsValid(ply)) then return end

		local buffs = PLUGIN:GetBuffs(ply)

		-- Remove icons for inactive buffs
		for buffID, icon in pairs(self.icons) do
			if (!buffs[buffID]) then
				icon:Remove()
				self.icons[buffID] = nil
			end
		end

		-- Add/update icons for active buffs
		local i = 0
		local iconSize = ScreenScale(24)
		local iconGap = 4

		for buffID, buffData in SortedPairs(buffs) do
			if (!self.icons[buffID]) then
				local icon = self:Add("DImageButton")
				icon:SetSize(iconSize, iconSize)
				icon:SetImage(buffData.icon)
				icon:SetHelixTooltip(function(tooltip)
					local title = tooltip:AddRow("name")
					title:SetText(buffData.name)
					title:SetFont("BlackwatchGenericFont10")
					title:SetTextColor(Color(255, 150, 150))
					title:SizeToContents()
				end)
				self.icons[buffID] = icon
			end

			self.icons[buffID]:SetPos(0, i * (iconSize + iconGap))
			i = i + 1
		end

		self:SetTall(math.max(1, i * (iconSize + iconGap)))
	end

	vgui.Register("ixBuffIcons", PANEL, "Panel")
end
