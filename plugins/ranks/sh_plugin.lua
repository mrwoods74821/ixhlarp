-- Ranks plugin
-- Per-faction rank system. Ranks are authored per faction (e.g. CPF ranks like
-- Recruit → Officer → Elite) and stored on the character. The registry below is
-- data-driven via ix.ranks.Register so individual ranks can be tweaked without
-- editing the rank-logic code, mirroring the traits plugin's approach.
--
-- Faction indices are referenced via the FACTION_* globals (FACTION_CITIZEN,
-- FACTION_CPF, FACTION_VORTIGAUNT, FACTION_CREMATOR, FACTION_RESPONSETEAM),
-- which all exist by the time schema plugins load.

PLUGIN.name = "Ranks"
PLUGIN.author = "dayflare"
PLUGIN.description = "Per-faction rank definitions and character rank tracking."

-- Define the rank registry on the shared `ix` table so both server and client
-- read the same source of truth.
ix.ranks = ix.ranks or {}
ix.ranks.List = ix.ranks.List or {}

-- Register a rank within a faction.
-- factionIndex : the FACTION_* index this rank belongs to.
-- id           : unique stable key within the faction (e.g. "officer").
-- name         : display name shown to players.
-- description  : short flavor/role text.
-- data         : optional table of plugin-specific fields (access flags, pay,
--                etc.). Left open-ended until the rank logic is fleshed out.
function ix.ranks.Register(factionIndex, id, name, description, data)
	if !factionIndex or !id or !name then return end

	ix.ranks.List[factionIndex] = ix.ranks.List[factionIndex] or {}
	ix.ranks.List[factionIndex][id] = {
		id = id,
		name = name,
		description = description or "",
		data = data
	}
end

-- Convenience: returns the rank table for a faction's rank id, or nil.
function ix.ranks.Get(factionIndex, id)
	local factionRanks = ix.ranks.List[factionIndex]
	if !factionRanks then return nil end
	return factionRanks[id]
end

-- Convenience: returns the full {id = rankTable, ...} map for a faction, or {}.
function ix.ranks.GetForFaction(factionIndex)
	return ix.ranks.List[factionIndex] or {}
end

-- Rank definitions live in the faction files as plain data (FACTION.ranks), not
-- here, because factions load BEFORE schema plugins (ix.plugin.Load runs
-- factions, then plugins), so ix.ranks doesn't exist yet when those files run.
-- Each entry is {id, name, description}. We ingest every faction's list here
-- once the plugin — and therefore ix.faction.indices — is available.
local function IngestFactionRanks()
	for _, faction in ipairs(ix.faction.indices) do
		if faction.ranks then
			for _, rank in ipairs(faction.ranks) do
				ix.ranks.Register(faction.index, rank[1], rank[2], rank[3])
			end
		end
	end
end

IngestFactionRanks()
