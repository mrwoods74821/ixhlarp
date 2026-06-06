-- Bio character vars for the HLA character creation interview.
-- These are prompted between faction selection and name/description/model
-- and persist on the character so they can surface in /CharInfo later.
--
-- IMPORTANT: bio vars are split into two non-overlapping sets — the default
-- human catalog (Citizen, CP, IRT, Cremator) and the Vortigaunt catalog.
-- The server-side Helix character validator iterates ALL registered vars,
-- so every bio var's OnValidate must be faction-aware: it should only
-- enforce non-empty for the faction that owns it, and pass through empty
-- for every other faction. Without this guard, creating a Citizen would
-- fail validation because the Vortigaunt-only bio vars are never answered.

do
	-- Map of bio var name -> faction index that owns it.
	-- nil means "owned by every non-Vortigaunt faction" (the default set).
	-- We only need to track the Vortigaunt-owned entries because they are
	-- the only ones that ever need to be empty for a different faction.
	local VORT_BIO_VARS = {
		bio_vort_origin  = true,
		bio_vort_kin     = true,
		bio_vort_capture = true,
		bio_vort_role    = true,
	}

	local function MakeBioVar(name, maxLength)
		ix.char.RegisterVar(name, {
			field = name,
			fieldType = ix.type.string,
			default = "",
			bNoDisplay = true, -- hide from the default CharInfo panel for now; we'll render our own
			OnValidate = function(self, value, payload, client)
				-- Faction gate: skip validation for bio vars that don't belong
				-- to the faction being created. We have to do this here because
				-- Helix runs OnValidate for every registered var against the
				-- incoming payload, and only one faction's bio catalog is ever
				-- in the payload at a time. Returning the empty string (instead
				-- of false) keeps the validator happy and stores "" in the DB
				-- for the unused fields.
				local faction = payload and payload.faction or nil
				local isVortVar = VORT_BIO_VARS[name] or false
				if faction == FACTION_VORTIGAUNT and !isVortVar then
					return ""
				end
				if faction != FACTION_VORTIGAUNT and isVortVar then
					return ""
				end

				if value == nil then return false, "invalid", name end

				value = tostring(value):gsub("\r\n", ""):gsub("\n", "")
				value = string.Trim(value)

				if value:utf8len() < 1 then
					return false, "invalid", name
				elseif value:utf8len() > maxLength then
					return false, "maxLen", maxLength
				end

				return value
			end,
		})
	end

	-- max lengths agreed for the bio interview
	-- Citizen bio (default set — used by Citizen, CP, IRT, Cremator)
	MakeBioVar("bio_birthplace",   100)
	MakeBioVar("bio_transferfrom", 100)
	MakeBioVar("bio_occupation",   100)
	MakeBioVar("bio_reason",       150)

	-- Vortigaunt bio (separate field set so the two factions don't share answers)
	MakeBioVar("bio_vort_origin",      100) -- borderworld origin / first memory
	MakeBioVar("bio_vort_kin",         100) -- kin or collective the vort was bound to
	MakeBioVar("bio_vort_capture",     150) -- how they came under Combine control
	MakeBioVar("bio_vort_role",        100) -- their function under captivity (or escape)
end
