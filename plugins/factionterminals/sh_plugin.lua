-- Faction Terminals plugin
-- Placeable console entities that let an already-loaded character switch
-- factions in place, without making a new character. Using the terminal opens
-- a placeholder menu listing every faction the character may switch to; using
-- it again lets them sign off and revert to the faction they had before.
--
-- The faction switch reuses the same calls the admin PlyTransfer command uses
-- (helix/gamemode/core/sh_commands.lua): Player:HasWhitelist gates access,
-- character:SetFaction does the actual transfer, and a client:Spawn() re-runs
-- Setup() so the new faction's model + default class apply. The "sign off"
-- mechanic escrows the citizen inventory + appearance (char:SetData under the
-- ft_inv_citizen / ft_appearance_citizen keys) when leaving Citizen and restores
-- them on revert, which always targets Citizen.
--
-- The plugin loader auto-includes this folder's derma/ and entities/
-- subfolders (see sh_plugin.lua lines 49-50), mirroring the vendor plugin, so
-- no manual ix.util.Include is needed for the SENT or the UI panel.

local PLUGIN = PLUGIN

PLUGIN.name = "Faction Terminals"
PLUGIN.author = "dayflare"
PLUGIN.description = "Placeable consoles that let characters switch factions in place."

ix.lang.AddTable("english", {
	ftJoined = "You have joined the %s faction.",
	ftReverted = "You have reverted to the %s faction.",
	ftNotWhitelisted = "You are not whitelisted for the %s faction.",
	ftCannotUse = "You cannot use this terminal right now.",
})

-- The factions a faction terminal can move players between, keyed by faction
-- uniqueID (stable across faction-index load-order changes). All four are
-- non-default and require a whitelist — buttons for factions the player isn't
-- whitelisted for still show but are disabled (handled in the UI).
--
-- NOTE: faction.uniqueID is derived from the filename MINUS only the "sh_" prefix
-- and ".lua" suffix (sh_faction.lua:39, niceName = v:sub(4, -5)) — the numeric
-- ordering prefix stays in, so it's "3_civilprotection", not "civilprotection".
PLUGIN.factionFilter = {
	["3_civilprotection"] = true,   -- FACTION_CPF
	["4_responseteam"] = true,      -- FACTION_IRT
	["5_cremator"] = true,          -- FACTION_CREMATOR
	["6_securitycouncil"] = true,   -- FACTION_SECURITYCOUNCIL
}

-- Returns the array of faction tables (from ix.faction.indices) that the
-- terminal offers to `client`: every factionFilter faction except the one the
-- character is currently in. Whitelist status is NOT filtered here — the UI
-- dims/disables non-whitelisted buttons so all options stay visible, and the
-- server re-checks the whitelist authoritatively on selection.
function PLUGIN:GetTerminalFactions(client)
	local character = client:GetCharacter()
	if (!character) then return {} end

	local current = character:GetFaction()
	local out = {}

	for _, faction in ipairs(ix.faction.indices) do
		if (faction.index != current and self.factionFilter and self.factionFilter[faction.uniqueID]) then
			out[#out + 1] = faction
		end
	end

	return out
end

-- Shared gate for whether `client` may open a terminal at all. Default true;
-- schema/plugins can override to restrict (e.g. only when not in combat).
function PLUGIN:CanUseTerminal(client)
	return true
end

-- Finds the default class (isDefault = true) for the given faction index, or
-- the first class found for that faction as a fallback. Used after a faction
-- switch so the character lands on a valid class in the new faction — their
-- stored class index belongs to the old faction and is invalid there.
local function GetDefaultClassForFaction(factionIndex)
	local fallback

	for _, class in ipairs(ix.class.list) do
		if (class.faction == factionIndex) then
			if (class.isDefault) then
				return class.index
			end

			fallback = fallback or class.index
		end
	end

	return fallback
end

-- Character-data keys for the citizen escrow: the citizen inventory item ids
-- and the citizen appearance (model + bodygroups + skin) saved when a character
-- leaves the Citizen faction, restored when they revert back to it.
local FT_INV_CITIZEN = "ft_inv_citizen"
local FT_APP_CITIZEN = "ft_appearance_citizen"

-- Picks a model from the faction's pool and applies it to the character,
-- resetting skin/bodygroups. Mirrors char-creation OnAdjust (sh_character.lua:498):
-- pool entries are either model strings or {model, skin, bodygroups} tables.
-- Must run BEFORE client:Spawn() so Setup() re-applies the new model.
local function ApplyFactionModel(character, factionIndex)
	local faction = ix.faction.indices[factionIndex]
	if (!faction) then return end

	local models = faction:GetModels(character:GetPlayer())
	if (!models or #models < 1) then return end

	local entry = models[math.random(#models)]
	local model = istable(entry) and entry[1] or entry

	character:SetModel(model)

	-- a new faction model has no saved bodygroups/skin from the old model
	character:SetData("groups", {})
	character:SetData("skin", 0)
end

-- Snapshot of the character's appearance (model + bodygroups + skin) so it can
-- be restored verbatim on revert — e.g. the exact citizen model the player had.
local function SnapshotAppearance(character)
	return {
		model = character:GetModel(),
		groups = character:GetData("groups", {}),
		skin = character:GetData("skin", 0)
	}
end

local function RestoreAppearance(character, snap)
	if (!snap or !snap.model) then
		return
	end

	character:SetModel(snap.model)
	character:SetData("groups", snap.groups or {})
	character:SetData("skin", snap.skin or 0)
end

-- Removes every item from the character's main inventory WITHOUT deleting the
-- item instances (bNoDelete = true keeps ix.item.instances[id] and the DB row
-- alive), recording the ids under `key`. The instances can then be transferred
-- straight back in via inventory:Add(id, 1). onlyMain = true skips bag contents
-- so nested items aren't double-counted.
local function StashInventory(character, key)
	local inventory = character:GetInventory()
	if (!inventory) then return end

	local ids = {}

	for _, item in pairs(inventory:GetItems(true)) do
		ids[#ids + 1] = item.id
		inventory:Remove(item.id, false, true)
	end

	character:SetData(key, ids)
end

-- Re-inserts the stashed item ids back into the character's inventory by
-- passing the numeric id to inventory:Add, which transfers the existing
-- instance (data intact) rather than creating a new one. Clears the stash.
local function RestoreInventory(character, key)
	local inventory = character:GetInventory()
	if (!inventory) then return end

	local ids = character:GetData(key, {})

	for _, id in ipairs(ids) do
		if (ix.item.instances[id]) then
			inventory:Add(id, 1)
		end
	end

	character:SetData(key, nil)
end

-- Permanently wipes the character's main inventory (items deleted, not stashed).
-- Used when switching between two non-citizen factions — the non-citizen
-- inventory does not survive; only the Citizen escrow does.
local function WipeInventory(character)
	local inventory = character:GetInventory()
	if (!inventory) then return end

	for _, item in pairs(inventory:GetItems(true)) do
		inventory:Remove(item.id)
	end
end

-- Performs the actual faction transfer for `client`'s character. `faction` is a
-- faction table (ignored when `revert` is true). If `revert` is true, the
-- character signs off back to Citizen — only if a citizen life was escrowed.
-- Returns true on success.
--
-- Beyond team/class, this also handles appearance and inventory so the switch
-- feels like a real role change:
--   * Leaving Citizen for a non-citizen faction stashes the citizen inventory
--     and appearance (one-level escrow); the new faction gets a fresh model
--     (random from its pool) and an empty inventory.
--   * Reverting (Sign Off) returns to Citizen and restores the exact citizen
--     model + stashed items.
--   * Switching between two non-citizen factions wipes the non-citizen
--     inventory (only Citizen is escrowed).
function PLUGIN:TransferFaction(client, faction, revert)
	local character = client:GetCharacter()
	if (!character) then return false end

	local currentFaction = character:GetFaction()
	local targetIndex

	if (revert) then
		-- Revert means one thing: sign off back to Citizen. Only allowed if there
		-- actually is a stashed citizen life to return to.
		if (!character:GetData(FT_INV_CITIZEN)) then
			return false
		end

		targetIndex = FACTION_CITIZEN
	else
		targetIndex = faction.index
	end

	local targetFaction = ix.faction.indices[targetIndex]
	if (!targetFaction) then return false end

	-- SetFaction sets the var, networks it (ixCharacterVarChanged), and updates
	-- the player's team. It does NOT touch the model, class, or inventory.
	character:SetFaction(targetIndex)

	local defaultClass = GetDefaultClassForFaction(targetIndex)
	if (defaultClass) then
		character:SetClass(defaultClass)
	end

	-- Inventory + appearance handling, keyed on Citizen as the escrow "home".
	-- FACTION_CITIZEN is set by schema/factions/sh_1_citizen.lua at load time.
	local leavingCitizen = currentFaction == FACTION_CITIZEN and targetIndex != FACTION_CITIZEN
	local returningToCitizen = targetIndex == FACTION_CITIZEN

	if (leavingCitizen) then
		-- escrow the citizen inventory + appearance for the return trip
		StashInventory(character, FT_INV_CITIZEN)
		character:SetData(FT_APP_CITIZEN, SnapshotAppearance(character))
	elseif (returningToCitizen) then
		-- restore exactly what they had as a citizen
		RestoreInventory(character, FT_INV_CITIZEN)
		RestoreAppearance(character, character:GetData(FT_APP_CITIZEN))
		character:SetData(FT_APP_CITIZEN, nil)
	elseif (!revert) then
		-- moving between two non-citizen factions: wipe, don't escrow
		WipeInventory(character)
	end

	-- Apply a fresh model from the new faction's pool on a forward switch into
	-- a non-citizen faction. Skip this on revert: reverting always targets
	-- Citizen, and RestoreAppearance already put the saved citizen model back.
	if (!returningToCitizen) then
		ApplyFactionModel(character, targetIndex)
	end

	-- capture where the player is standing BEFORE the respawn teleports them
	local position, angles = client:GetPos(), client:EyeAngles()

	-- Respawn in place so CHAR:Setup() re-applies the model/skin/bodygroups and
	-- the new class's loadout runs.
	client:Spawn()

	-- the engine's PlayerSelectSpawn moved us to a spawn point; put us back.
	-- deferred one tick because the engine finalizes spawn position after the
	-- PlayerSpawn hook returns (a same-tick SetPos gets overwritten).
	timer.Simple(0, function()
		if (IsValid(client)) then
			client:SetPos(position)
			client:SetEyeAngles(angles)
		end
	end)

	if (revert) then
		client:NotifyLocalized("ftReverted", L(targetFaction.name, client))
	else
		client:NotifyLocalized("ftJoined", L(targetFaction.name, client))
	end

	ix.log.Add(client, "factionTerminal", L(targetFaction.name, client), revert and "reverted to" or "joined")

	return true
end

if (SERVER) then
	util.AddNetworkString("ixFactionTerminalOpen")
	util.AddNetworkString("ixFactionTerminalSelect")
	util.AddNetworkString("ixFactionTerminalClose")

	-- Persist placed terminals across restarts, same shape as the vendor plugin.
	function PLUGIN:SaveData()
		local data = {}

		for _, entity in ipairs(ents.FindByClass("ix_factionterminal")) do
			data[#data + 1] = {
				pos = entity:GetPos(),
				angles = entity:GetAngles(),
				name = entity:GetDisplayName()
			}
		end

		self:SetData(data)
	end

	function PLUGIN:LoadData()
		for _, v in ipairs(self:GetData() or {}) do
			local entity = ents.Create("ix_factionterminal")
			entity:SetPos(v.pos)
			entity:SetAngles(v.angles)
			entity:Spawn()

			entity:SetDisplayName(v.name or "Faction Terminal")
		end
	end

	ix.log.AddType("factionTerminal", function(client, ...)
		local arg = {...}
		return string.format("%s %s the '%s' faction via a terminal.", client:Name(), arg[2] or "joined", arg[1])
	end)

	-- Client requests a faction switch (or a revert via the sentinel string).
	net.Receive("ixFactionTerminalSelect", function(length, client)
		-- rate-limit, mirroring the vendor trade guard
		if ((client.ixFTTry or 0) >= CurTime()) then
			return
		end
		client.ixFTTry = CurTime() + 0.5

		local entity = net.ReadEntity()

		-- the player must be near the terminal they claim to be using
		if (!IsValid(entity) or entity:GetClass() != "ix_factionterminal") then
			return
		end

		if (client:GetPos():Distance(entity:GetPos()) > 192) then
			return
		end

		local character = client:GetCharacter()
		if (!character or !hook.Run("CanUseFactionTerminal", client, entity)) then
			return
		end

		local requested = net.ReadString()

		if (requested == "__revert__") then
			PLUGIN:TransferFaction(client, nil, true)
			return
		end

		local faction = ix.faction.teams[requested]

		if (!faction) then
			return
		end

		-- never allow switching to the faction already in
		if (faction.index == character:GetFaction()) then
			return
		end

		-- whitelist gate (default factions always pass; others need a grant)
		if (!client:HasWhitelist(faction.index)) then
			client:NotifyLocalized("ftNotWhitelisted", L(faction.name, client))
			return
		end

		-- honor the optional factionFilter here too, server-side
		if (PLUGIN.factionFilter and !PLUGIN.factionFilter[faction.uniqueID]) then
			return
		end

		PLUGIN:TransferFaction(client, faction, false)
	end)

	-- Optional: client signaled it closed the menu. Currently informational; the
	-- entity holds no per-player state between uses, so nothing to clean up.
	net.Receive("ixFactionTerminalClose", function(length, client)
	end)
else
	net.Receive("ixFactionTerminalOpen", function()
		local entity = net.ReadEntity()

		if (!IsValid(entity)) then
			return
		end

		local client = LocalPlayer()
		local character = client:GetCharacter()
		local factions = PLUGIN:GetTerminalFactions(client)

		-- The Sign Off button only appears if there's a stashed citizen life to
		-- return to — i.e. the player left Citizen for a non-citizen faction.
		local hasCitizenEscrow = character and character:GetData(FT_INV_CITIZEN)
		local revertName = hasCitizenEscrow and ix.faction.indices[FACTION_CITIZEN]
			and L(ix.faction.indices[FACTION_CITIZEN].name, client) or nil

		if (IsValid(ix.gui.factionTerminal)) then
			ix.gui.factionTerminal:Remove()
		end

		-- Content panel for the in-world 2D3D screen (NOT a popup). It only renders
		-- via PaintManual inside the entity's Draw; clicks come from the crosshair
		-- raycast in the entity's Think. Park it off-screen and ignore its input so
		-- it never shows or captures the mouse in normal 2D space.
		ix.gui.factionTerminal = vgui.Create("ixFactionTerminal")
		ix.gui.factionTerminal:SetParent(vgui.GetWorldPanel())
		ix.gui.factionTerminal:SetPos(-9999, -9999)
		ix.gui.factionTerminal:SetMouseInputEnabled(false)
		ix.gui.factionTerminal:SetKeyboardInputEnabled(false)
		ix.gui.factionTerminal:Setup(entity, factions, revertName)
		ix.gui.factionTerminal.entity = entity
	end)
end

-- Hook override point: returning false from CanUseFactionTerminal blocks the
-- switch. Declared on the shared PLUGIN table so a schema/plugin can replace it.
function PLUGIN:CanUseFactionTerminal(client, entity)
	return true
end
