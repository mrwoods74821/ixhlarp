local PLUGIN = PLUGIN

-- Traits plugin
-- Project-Zomboid-style trait system: positive traits cost points, negative
-- traits refund points. A character's point budget must be balanced (sum of
-- selected trait costs must equal 0) before they can finish creating.
--
-- The trait list itself is data-driven via ix.traits.Register so individual
-- traits can be tweaked without editing the panel code. Selected traits
-- persist on the character as a comma-separated string in `traits`.

PLUGIN.name = "Traits"
PLUGIN.author = "dayflare"
PLUGIN.description = "Project-Zomboid-inspired balanced trait system for character creation."

-- We define the trait registry on the shared `ix` table so both server and
-- client (including the charcreate derma panel) read the same source of truth.
ix.traits = ix.traits or {}
ix.traits.List = ix.traits.List or {}

-- Register a trait.
-- id         : unique stable key (e.g. "brave", "slow_runner")
-- name       : display name shown in the panel
-- cost       : integer point cost. Positive = the trait is beneficial and
--              spends the player's budget. Negative = the trait is a drawback
--              and refunds budget. The trait's polarity is derived from the
--              sign of cost so call sites can stay consistent.
-- description: short flavor/mechanic text shown under the trait name.
-- factions   : optional table of faction indices that can pick this trait.
--              nil/empty = available to all factions. Used to gate
--              faction-specific traits (e.g. vortigaunt-only traits).
function ix.traits.Register(id, name, cost, description, factions)
	if !id or !name then return end
	ix.traits.List[id] = {
		id = id,
		name = name,
		cost = tonumber(cost) or 0,
		description = description or "",
		factions = factions -- nil or { [FACTION_X] = true, ... }
	}
end

-- Convenience: returns true if a trait is available to the given faction index.
-- A trait with no `factions` field is available to everyone.
function ix.traits.IsAvailableFor(id, factionIndex)
	local t = ix.traits.List[id]
	if !t then return false end
	if !t.factions or table.IsEmpty(t.factions) then return true end
	return t.factions[factionIndex] == true
end

-- Convenience: returns true if a trait spends budget (beneficial).
function ix.traits.IsPositive(id)
	local t = ix.traits.List[id]
	return t and t.cost > 0
end

-- Convenience: returns true if a trait refunds budget (drawback).
function ix.traits.IsNegative(id)
	local t = ix.traits.List[id]
	return t and t.cost < 0
end

-- Default trait catalog. Costs are tuned so a typical character picks 1-3
-- positive traits and offsets them with negatives. The positive and negative
-- lists are kept the same length so the two-column layout in charcreate
-- renders symmetrically. These values are easy to rebalance later via
-- ix.traits.Register overrides in faction/schema code.

local CITIZEN_FACTIONS = { [FACTION_CITIZEN] = true }

-- POSITIVE TRAITS (cost points) — 8 entries
ix.traits.Register("brave",         "Brave",          2, "Reduced fear response; steady aim under pressure.", CITIZEN_FACTIONS)
ix.traits.Register("quick",         "Quick",          3, "Moves slightly faster than average.", CITIZEN_FACTIONS)
ix.traits.Register("sturdy",        "Sturdy",         2, "Can take a little more punishment before going down.", CITIZEN_FACTIONS)
ix.traits.Register("sharp_eye",     "Sharp Eye",      2, "Notices small details others miss.", CITIZEN_FACTIONS)
ix.traits.Register("silver_tongue", "Silver Tongue",  3, "Talk your way out of (or into) trouble.", CITIZEN_FACTIONS)
ix.traits.Register("handy",         "Handy",          2, "Better at repair and crafting tasks.", CITIZEN_FACTIONS)
ix.traits.Register("iron_lung",     "Iron Lung",      1, "Can sprint longer without gasping for air.", CITIZEN_FACTIONS)
ix.traits.Register("lucky",         "Lucky",          1, "Things just tend to work out in your favor.", CITIZEN_FACTIONS)

-- NEGATIVE TRAITS (refund points) — 8 entries
ix.traits.Register("timid",         "Timid",         -2, "Hesitant under fire; slower to react to threats.", CITIZEN_FACTIONS)
ix.traits.Register("slow_runner",   "Slow Runner",   -3, "Noticeably slower than your peers.", CITIZEN_FACTIONS)
ix.traits.Register("frail",         "Frail",         -2, "Goes down faster when hurt.", CITIZEN_FACTIONS)
ix.traits.Register("oblivious",     "Oblivious",     -2, "Misses obvious environmental cues.", CITIZEN_FACTIONS)
ix.traits.Register("mute",          "Soft-spoken",   -3, "Hard to be heard; weaker social presence.", CITIZEN_FACTIONS)
ix.traits.Register("clumsy",        "Clumsy",        -2, "Repair and crafting attempts fail more often.", CITIZEN_FACTIONS)
ix.traits.Register("short_wind",    "Short-winded",  -1, "Stamina drains fast under exertion.", CITIZEN_FACTIONS)
ix.traits.Register("glasses",       "Four-Eyed",     -2, "Needs glasses to see clearly; blurry aim without them.", CITIZEN_FACTIONS)

-- VORTIGAUNT-ONLY TRAITS — only surfaced when the selected faction is
-- FACTION_VORTIGAUNT. These replace the human catalog for that faction.
-- Kept to 8 positive + 8 negative so the vort trait grid renders with the
-- same column symmetry as the human one.

-- Vortigaunt positive traits — 8 entries
ix.traits.Register("vort_resonant",  "Resonant",       3, "Stronger connection to the Vortessence; channeling comes easily.",
	{ [FACTION_VORTIGAUNT] = true })
ix.traits.Register("vort_insight",   "Far-Seeing",     2, "Glimpses of the collective memory surface unbidden.",
	{ [FACTION_VORTIGAUNT] = true })
ix.traits.Register("vort_stalwart",  "Stalwart",       2, "Harder to subdue; the body remembers its strength.",
	{ [FACTION_VORTIGAUNT] = true })
ix.traits.Register("vort_healer",    "Healing Hand",   3, "A trained touch for mending wounds of the flesh.",
	{ [FACTION_VORTIGAUNT] = true })
ix.traits.Register("vort_swift",     "Swift",          2, "Moves with a quiet, deliberate speed.",
	{ [FACTION_VORTIGAUNT] = true })
ix.traits.Register("vort_perceptive","Perceptive",     2, "Senses the currents of the world others miss.",
	{ [FACTION_VORTIGAUNT] = true })
ix.traits.Register("vort_patient",   "Patient",        1, "The long years have taught stillness.",
	{ [FACTION_VORTIGAUNT] = true })
ix.traits.Register("vort_calm",      "Unshakable",     1, "Fear rarely finds a grip.",
	{ [FACTION_VORTIGAUNT] = true })

-- Vortigaunt negative traits — 8 entries
ix.traits.Register("vort_broken",     "Broken",        -3, "The collar left scars that go deeper than the skin.",
	{ [FACTION_VORTIGAUNT] = true })
ix.traits.Register("vort_dim",        "Dimmed",        -3, "The Vortessence feels far away, muffled by old wounds.",
	{ [FACTION_VORTIGAUNT] = true })
ix.traits.Register("vort_lame",       "Lamed",         -2, "An old injury still drags at every step.",
	{ [FACTION_VORTIGAUNT] = true })
ix.traits.Register("vort_solitary",   "Severed",       -2, "Long separated from kin; the silence is loud.",
	{ [FACTION_VORTIGAUNT] = true })
ix.traits.Register("vort_distracted", "Distracted",    -2, "Thoughts drift when they should be sharp.",
	{ [FACTION_VORTIGAUNT] = true })
ix.traits.Register("vort_fragile",    "Fragile",       -2, "Lesser constitution; injury takes hold faster.",
	{ [FACTION_VORTIGAUNT] = true })
ix.traits.Register("vort_wary",       "Wary",          -1, "Slow to trust; cooperation does not come easily.",
	{ [FACTION_VORTIGAUNT] = true })
ix.traits.Register("vort_colorblind", "Colorblind",    -1, "The world shows itself in drab shades.",
	{ [FACTION_VORTIGAUNT] = true })

-- Persist selected traits on the character as a comma-separated string.
-- We use a string field instead of a JSON blob because Helix's character
-- var system treats strings as the cheapest reliable cross-realm transport.
ix.char.RegisterVar("traits", {
	field = "traits",
	fieldType = ix.type.string,
	default = "",
	bNoDisplay = true, -- we'll render our own row in CharInfo later

	-- Validate the trait list during character creation:
	--  - the value must parse to a list of known trait ids
	--  - exactly one positive and one negative trait must be selected
	OnValidate = function(self, value, payload, client)
		if value == nil or value == "" then
			return false, "noTraits"
		end

		if !isstring(value) then
			return false, "invalid", "traits"
		end

		local seen = {}
		local posCount, negCount = 0, 0

		for id in string.gmatch(value, "[^,]+") do
			id = string.Trim(id)
			if id == "" then continue end

			local trait = ix.traits.List[id]
			if !trait then
				return false, "unknownTrait", id
			end

			if seen[id] then
				return false, "duplicateTrait", id
			end

			seen[id] = true
			if trait.cost > 0 then posCount = posCount + 1
			elseif trait.cost < 0 then negCount = negCount + 1 end
		end

		if posCount != 1 or negCount != 1 then
			return false, "traitCount", {pos = posCount, neg = negCount}
		end

		return value
	end,

	-- Helper exposed on character instances: get the parsed trait table.
	GetDisplayValue = function(character)
		local raw = character:GetTraits()
		if !raw or raw == "" then return {} end

		local out = {}
		for id in string.gmatch(raw, "[^,]+") do
			id = string.Trim(id)
			local trait = ix.traits.List[id]
			if trait then
				table.insert(out, trait)
			end
		end
		return out
	end
})
