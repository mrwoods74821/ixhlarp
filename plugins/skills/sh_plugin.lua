
local PLUGIN = PLUGIN

PLUGIN.name = "Skills"
PLUGIN.author = "ixhlarp"
PLUGIN.description = "Bare-bones skill system with 5 levelable skills."

ix.skills = ix.skills or {}
ix.skills.List = ix.skills.List or {}

function ix.skills.Register(id, name, description, icon)
	ix.skills.List[id] = {
		id = id,
		name = name,
		description = description or "",
		icon = icon
	}
end

ix.skills.Register("crafting",   "Crafting",   "Ability to create and repair items.",   "icons/skills/crafting-icon128")
ix.skills.Register("scavenging", "Scavenging", "Ability to find useful items in the world.", "icons/skills/scavenging-icon128")
ix.skills.Register("cooking",    "Cooking",    "Ability to prepare food and avoid contamination.", "icons/skills/cooking-icon128")
ix.skills.Register("chemistry",  "Chemistry",  "Ability to mix compounds and create chems.", "icons/skills/chemistry-icon128")
ix.skills.Register("farming",    "Farming",    "Ability to grow crops and tend to plants.", "icons/skills/farming-icon128")

ix.char.RegisterVar("skills", {
	field = "skills",
	fieldType = ix.type.string,
	default = "",
	bNoDisplay = true,

	OnValidate = function(self, value, payload, client)
		if value == nil or value == "" then
			return ""
		end

		if !isstring(value) then
			return false, "invalid", "skills"
		end

		for id in string.gmatch(value, "[^,]+") do
			id = string.Trim(id)
			if id == "" then continue end
			if !ix.skills.List[id] then
				return false, "unknownSkill", id
			end
		end

		return value
	end,

	GetDisplayValue = function(character)
		local raw = character:GetSkills()
		if !raw or raw == "" then return {} end

		local out = {}
		for id in string.gmatch(raw, "[^,]+") do
			id = string.Trim(id)
			if ix.skills.List[id] then
				table.insert(out, ix.skills.List[id])
			end
		end
		return out
	end
})
