
local animationTime = 1

-- Wrap a string into at most `maxLines` lines so it fits within `maxWidth`
-- when rendered with `font`. Breaks at word boundaries; if a single word is
-- wider than maxWidth it stays on its own line and overflows (rare for our
-- prompts at the sizes we use).
local function WrapTextToWidth(text, font, maxWidth, maxLines)
	if not text or text == "" then return {""} end
	maxLines = maxLines or 2
	surface.SetFont(font)

	local function Measure(s)
		return surface.GetTextSize(s)
	end

	-- Hard-truncate a string (with ellipsis) so its rendered width never
	-- exceeds maxWidth. Used when a line is the last allowed line and the
	-- next word would overflow — instead of letting the line grow indefinitely
	-- (the old behavior, which caused visible overflow), we trim it cleanly.
	local function TruncateToWidth(s)
		if Measure(s) <= maxWidth then return s end
		local ellipsis = "…"
		local ellipsisW = Measure(ellipsis)
		-- Binary search the longest prefix that fits with the ellipsis.
		local lo, hi = 1, #s
		local best = ""
		while lo <= hi do
			local mid = math.floor((lo + hi) / 2)
			local prefix = string.sub(s, 1, mid)
			if Measure(prefix) + ellipsisW <= maxWidth then
				best = prefix
				lo = mid + 1
			else
				hi = mid - 1
			end
		end
		if best == "" then return ellipsis end
		return string.TrimRight(best) .. ellipsis
	end

	local words = {}
	for word in string.gmatch(text, "%S+") do
		table.insert(words, word)
	end

	if #words == 0 then return {""} end

	local lines = {}
	local current = words[1]
	for i = 2, #words do
		local word = words[i]
		local trial = current .. " " .. word
		if Measure(trial) <= maxWidth then
			-- Fits on the current line — keep growing it.
			current = trial
		elseif #lines + 1 < maxLines then
			-- Doesn't fit, but we have spare lines — flush and start a new one.
			table.insert(lines, current)
			current = word
		else
			-- Last allowed line — append and hard-truncate to the bound.
			current = TruncateToWidth(trial)
			break
		end
	end
	-- Flush whatever's left, truncating the final line if it overflows.
	if #lines < maxLines then
		current = TruncateToWidth(current)
		table.insert(lines, current)
	end
	return lines
end

-- Hard-truncate a string with ellipsis so it fits within `maxWidth` when
-- rendered with `font`. Used for single-line readouts (name/description
-- boxes) where wrapping would overflow the container.
local function TruncateTextToWidth(text, font, maxWidth)
	if not text or text == "" then return text end
	surface.SetFont(font)
	if surface.GetTextSize(text) <= maxWidth then return text end

	local ellipsis = "…"
	local ellipsisW = surface.GetTextSize(ellipsis)
	local lo, hi = 1, #text
	local best = ""
	while lo <= hi do
		local mid = math.floor((lo + hi) / 2)
		local prefix = string.sub(text, 1, mid)
		if surface.GetTextSize(prefix) + ellipsisW <= maxWidth then
			best = prefix
			lo = mid + 1
		else
			hi = mid - 1
		end
	end
	if best == "" then return ellipsis end
	return string.TrimRight(best) .. ellipsis
end

-- Bio interview questions shown between faction selection and the
-- name/description/model step. Each entry drives one row in the bio panel.
-- field: must match the ix.char.RegisterVar name in schema/hooks/sh_bio_vars.lua
-- maxLength: must match the OnValidate cap in the same file
--
-- Per-faction catalogs. The panel resolves which set to use via
-- GetBioQuestionsForFaction() so vorts get vort-flavored prompts and
-- everyone else gets the human/citizen set.
local BIO_QUESTIONS_DEFAULT = {
	{
		prompt     = "Where were you born?",
		hint       = "City, country, or region.",
		field      = "bio_birthplace",
		maxLength  = 100,
	},
	{
		prompt     = "Where are you being transferred from?",
		hint       = "Where were you living before relocation to City 17?",
		field      = "bio_transferfrom",
		maxLength  = 100,
	},
	{
		prompt     = "What was your previous occupation?",
		hint       = "Your trade, profession, or field of work before the Combine.",
		field      = "bio_occupation",
		maxLength  = 100,
	},
	{
		prompt     = "What is your reason for relocation?",
		hint       = "Voluntary transfer, forced relocation, etc.",
		field      = "bio_reason",
		maxLength  = 150,
	},
}

local BIO_QUESTIONS_VORTIGAUNT = {
	{
		prompt     = "Where do your first memories begin?",
		hint       = "A place in the borderworld, or a moment of awakening.",
		field      = "bio_vort_origin",
		maxLength  = 100,
	},
	{
		prompt     = "To which kin or collective were you bound?",
		hint       = "A named group, a teacher, or simply 'the many'.",
		field      = "bio_vort_kin",
		maxLength  = 100,
	},
	{
		prompt     = "How did you come under Combine control?",
		hint       = "Capture, surrender, or taking in chains.",
		field      = "bio_vort_capture",
		maxLength  = 150,
	},
	{
		prompt     = "What is your current function?",
		hint       = "A duty under captivity, or the trade of an escapee.",
		field      = "bio_vort_role",
		maxLength  = 100,
	},
}

-- Resolve the active bio question set for the currently selected faction.
-- Falls back to the default/human set for any unknown faction.
local function GetBioQuestionsForFaction(factionIndex)
	if factionIndex == FACTION_VORTIGAUNT then
		return BIO_QUESTIONS_VORTIGAUNT
	end
	return BIO_QUESTIONS_DEFAULT
end

-- Story selection shown between traits and customize. Each entry defines one
-- selectable origin card. The id is what gets persisted on the character
-- payload ("story" key) and matched server-side. Layout-wise each card is a
-- 2-column-wide box; the catalog length must match the rendered columns (2).
--
-- Per-faction catalogs. Vortigaunts get Enslaved/Free instead of the
-- Non-Citizen/Transferred pair used by humans.
local STORY_CATALOG_DEFAULT = {
	{
		id    = "non_citizen",
		name  = "NON-CITIZEN",
		flavor = "You exist beyond the Combine's reach.",
		details = {
			"No belongings",
		},
	},
	{
		id    = "transferred",
		name  = "TRANSFERRED",
		flavor = "A fresh arrival under monthly relocation.",
		details = {
			"Relocation Coupon",
			"Suitcase",
		},
	},
}

local STORY_CATALOG_VORTIGAUNT = {
	{
		id    = "enslaved",
		name  = "ENSLAVED",
		flavor = "A collar upon the neck; a master at the end of the chain.",
		details = {
			"Bound to Combine handlers",
			"Limited free will",
		},
	},
	{
		id    = "free",
		name  = "FREE",
		flavor = "Collar cast off. The world is wide, and the kin are few.",
		details = {
			"No master to answer to",
			"Hunted, but unshackled",
		},
	},
}

local function GetStoryCatalogForFaction(factionIndex)
	if factionIndex == FACTION_VORTIGAUNT then
		return STORY_CATALOG_VORTIGAUNT
	end
	return STORY_CATALOG_DEFAULT
end

-- Helper function to draw the styled panel background
local function DrawStyledBackground(width, height, isFocused)
	-- Limit background to content area only (don't draw over buttons)
	local contentHeight = math.min(height, 500)
	
	-- Background
	surface.SetDrawColor(40, 30, 10, 220)
	surface.DrawRect(0, 0, width, contentHeight)
	
	-- Top yellow bar
	surface.SetDrawColor(isFocused and 249 or 220, isFocused and 222 or 170, isFocused and 98 or 74, 255)
	surface.DrawRect(0, 0, width, 12)
	
	-- Horizontal strips
	surface.SetDrawColor(0, 0, 0, 100)
	for i = 12, contentHeight, 80 do
		surface.DrawRect(0, i, width, 40)
	end
	
	-- Animated scanlines
	local scanlineOffset = (CurTime() * 30) % 4
	surface.SetDrawColor(isFocused and 80 or 70, isFocused and 60 or 50, isFocused and 20 or 18, 30)
	for i = 0, contentHeight, 2 do
		surface.DrawRect(0, i + scanlineOffset, width, 1)
	end
	
	-- Screen flicker
	local flickerIntensity = math.sin(CurTime() * 8) * 2 + math.random(-1, 1)
	surface.SetDrawColor(60, 45, 15, math.Clamp(flickerIntensity, 0, 10))
	surface.DrawRect(0, 0, width, contentHeight)
	
	-- Scan bar
	local scanBarY = (CurTime() * 50) % (contentHeight + 100) - 50
	if scanBarY >= 0 and scanBarY <= contentHeight then
		surface.SetDrawColor(isFocused and 249 or 220, isFocused and 222 or 170, isFocused and 98 or 74, 8)
		surface.DrawRect(0, scanBarY, width, 3)
	end
	
	-- Grain effect
	draw.NoTexture()
	for i = 1, math.floor(width * contentHeight * 0.0003) do
		local grainX = math.random(0, width)
		local grainY = math.random(0, contentHeight)
		local grainAlpha = math.random(3, 8)
		surface.SetDrawColor(255, 230, 150, grainAlpha)
		surface.DrawRect(grainX, grainY, 1, 1)
	end
	
	-- Corner frames (only for content area)
	local cornerSize = 40
	local cornerThick = 3
	surface.SetDrawColor(isFocused and 249 or 220, isFocused and 222 or 170, isFocused and 98 or 74, 255)
	
	surface.DrawRect(0, 0, cornerSize, cornerThick)
	surface.DrawRect(0, 0, cornerThick, cornerSize)
	surface.DrawRect(width - cornerSize, 0, cornerSize, cornerThick)
	surface.DrawRect(width - cornerThick, 0, cornerThick, cornerSize)
	surface.DrawRect(0, contentHeight - cornerThick, cornerSize, cornerThick)
	surface.DrawRect(0, contentHeight - cornerSize, cornerThick, cornerSize)
	surface.DrawRect(width - cornerSize, contentHeight - cornerThick, cornerSize, cornerThick)
	surface.DrawRect(width - cornerThick, contentHeight - cornerSize, cornerThick, cornerSize)
end

-- Main character creation container
DEFINE_BASECLASS("ixCharMenuPanel")
local PANEL = {}

function PANEL:Init()
	self:SetSize(600, 570)
	self:SetPaintedManually(true)
	
	self:ResetPayload(true)
	
	self.currentStep = "faction" -- "faction", "bio", "traits", "story", "customize"
	self.factionButtons = {}
	self.modelButtons = {}
	self.modelPanels = {}
	self.selectedFactionIndex = nil
	self.selectedModel = 1
	self.hoveredFaction = nil
	self.hoveredModel = nil
	self.hoveredButton = nil
	self.hoveredBioRow = nil
	self.hoveredTrait = nil -- trait id currently under the cursor (traits step)
	self.focusedTrait = nil -- trait id whose description is currently shown (sticky on select)
	self.selectedTraits = {} -- map of trait id -> true for currently selected traits
	self.lastHoveredItem = nil -- Track last hovered item for sound
	self.nameText = ""
	self.descText = ""
	self.bioAnswers = {} -- {bio_birthplace = "...", bio_transferfrom = "...", ...}
	self.selectedTraits = {} -- map of trait id -> true
	self.focusedTrait = nil
	-- Story selection (story step). selectedStory is "non_citizen" or "transferred".
	-- hoveredStory tracks the card under the cursor for highlight + sound.
	self.selectedStory = nil
	self.hoveredStory = nil
	self.lastHoveredStory = nil

	self.models = {}
	self.modelGender = "male" -- "male" or "female", filters the model grid in customize
	self.hoveredGenderButton = nil -- "male" or "female" when cursor is over the gender toggle
	self.isVisible = false
	self.awaitingResponse = false

	-- String request panel for name/description input
	self.stringRequestPanel = self:Add("ixStringRequest3D2D")
	self.stringRequestPanel:SetPaintedManually(true)
	self.stringRequestPanel:Hide()
	self.showingStringRequest = false
	
	-- Back button (positioned below content)
	self.backButton = self:Add("ix3D2DButton")
	self.backButton:SetSize(140, 50)
	self.backButton:SetPos(10, 510)
	self.backButton:SetText("BACK")
	self.backButton.Paint = function(panel, w, h)
		if panel.hovered then
			surface.SetDrawColor(80, 60, 20, 220)
			surface.DrawRect(0, 0, w, h)
			surface.SetDrawColor(233, 184, 81, 255)
			surface.DrawOutlinedRect(0, 0, w, h, 2)
			surface.SetDrawColor(233, 184, 81, 30)
			surface.DrawRect(2, 2, w - 4, h - 4)
		else
			surface.SetDrawColor(40, 30, 10, 200)
			surface.DrawRect(0, 0, w, h)
			surface.SetDrawColor(255, 210, 50, 180)
			surface.DrawOutlinedRect(0, 0, w, h, 1)
		end
		local textColor = panel.hovered and Color(255, 255, 255) or Color(255, 230, 150)
		draw.SimpleText(panel.text, "ixArialMediumFont", w / 2, h / 2, textColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	self.backButton.DoClick = function()
		surface.PlaySound("ui/hls_ui_menu_return.wav")
		if self.currentStep == "customize" then
			self.currentStep = "story"
			self.selectedModel = 1
		elseif self.currentStep == "story" then
			self.currentStep = "traits"
		elseif self.currentStep == "traits" then
			self.currentStep = "bio"
		elseif self.currentStep == "bio" and #self.factionButtons > 1 then
			self.currentStep = "faction"
			self.selectedFactionIndex = nil
		elseif self.currentStep == "bio" then
			-- Only one faction: nothing to go back to in faction step, drop to main menu
			local parent = self:GetParent()
			self:Hide()
			parent.showingCharCreatePanel = false
			parent.mainPanel:Undim()
		else
			local parent = self:GetParent()
			self:Hide()
			parent.showingCharCreatePanel = false
			parent.mainPanel:Undim()
		end
	end
	
	-- Create button (positioned below content)
	self.createButton = self:Add("ix3D2DButton")
	self.createButton:SetSize(140, 50)
	self.createButton:SetPos(450, 510)
	self.createButton:SetText("CREATE")
	self.createButton.Paint = function(panel, w, h)
		if panel.hovered then
			surface.SetDrawColor(100, 75, 25, 240)
			surface.DrawRect(0, 0, w, h)
			surface.SetDrawColor(233, 184, 81, 255)
			surface.DrawOutlinedRect(0, 0, w, h, 2)
			surface.SetDrawColor(233, 184, 81, 40)
			surface.DrawRect(2, 2, w - 4, h - 4)
		else
			surface.SetDrawColor(50, 40, 15, 200)
			surface.DrawRect(0, 0, w, h)
			surface.SetDrawColor(255, 210, 50, 200)
			surface.DrawOutlinedRect(0, 0, w, h, 1)
		end
		local textColor = panel.hovered and Color(255, 255, 255) or Color(255, 230, 150)
		draw.SimpleText(panel.text, "ixArialMediumFont", w / 2, h / 2, textColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	self.createButton.DoClick = function()
		surface.PlaySound("ui/hls_ui_affirm.wav")
		self:SendPayload()
	end

	-- Next button (bio step -> customize step). Same visual treatment as BACK/CREATE.
	self.nextButton = self:Add("ix3D2DButton")
	self.nextButton:SetSize(140, 50)
	self.nextButton:SetPos(450, 510)
	self.nextButton:SetText("NEXT")
	self.nextButton.Paint = function(panel, w, h)
		if panel.hovered then
			surface.SetDrawColor(100, 75, 25, 240)
			surface.DrawRect(0, 0, w, h)
			surface.SetDrawColor(233, 184, 81, 255)
			surface.DrawOutlinedRect(0, 0, w, h, 2)
			surface.SetDrawColor(233, 184, 81, 40)
			surface.DrawRect(2, 2, w - 4, h - 4)
		else
			surface.SetDrawColor(50, 40, 15, 200)
			surface.DrawRect(0, 0, w, h)
			surface.SetDrawColor(255, 210, 50, 200)
			surface.DrawOutlinedRect(0, 0, w, h, 1)
		end
		local textColor = panel.hovered and Color(255, 255, 255) or Color(255, 230, 150)
		draw.SimpleText(panel.text, "ixArialMediumFont", w / 2, h / 2, textColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	self.nextButton.DoClick = function()
		if self.currentStep == "bio" then
			-- Only advance when every bio field has an answer
			if not self:BioIsComplete() then
				self:GetParent():ShowNotice(3, "Please answer every question before continuing.")
				return
			end
			surface.PlaySound("ui/hls_ui_sub_menu.wav")
			self.currentStep = "traits"
		elseif self.currentStep == "traits" then
			-- Must have exactly one positive and one negative trait selected.
			if not self:TraitsIsComplete() then
				self:GetParent():ShowNotice(3, "Select one positive and one negative trait.")
				return
			end
			surface.PlaySound("ui/hls_ui_sub_menu.wav")
			-- Commit selected traits to payload as a comma-separated string
			self.payload:Set("traits", self:BuildTraitsPayload())
			self.currentStep = "story"
		elseif self.currentStep == "story" then
			if self.selectedStory == nil then
				self:GetParent():ShowNotice(3, "Choose your character's story before continuing.")
				return
			end
			surface.PlaySound("ui/hls_ui_sub_menu.wav")
			self.payload:Set("story", self.selectedStory)
			self.currentStep = "customize"
	end
	end

	self.buttons = {
		self.backButton,
		self.nextButton,
		self.createButton
	}
end

-- Resolve the active PANEL methods for faction-aware catalogs. We need both
-- the bio question set and the story set to follow the selected faction so
-- vortigaunts see vort-flavored prompts and an Enslaved/Free story choice.
function PANEL:GetActiveFactionIndex()
	local row = self.selectedFactionIndex
	if !row or !self.factionButtons[row] then return nil end
	return self.factionButtons[row].factionIndex
end

function PANEL:GetActiveBioQuestions()
	return GetBioQuestionsForFaction(self:GetActiveFactionIndex())
end

function PANEL:GetActiveStoryCatalog()
	return GetStoryCatalogForFaction(self:GetActiveFactionIndex())
end

function PANEL:SendPayload()
	if self.awaitingResponse or !self:VerifyProgression() then
		return
	end
	
	self.awaitingResponse = true
	
	timer.Create("ixCharacterCreateTimeout", 10, 1, function()
		if IsValid(self) then
			local parent = self:GetParent()
			
			self.awaitingResponse = false
			
			if IsValid(parent) then
				parent.showingCharCreatePanel = false
				self.isVisible = false
				parent.mainPanel:Undim()
				parent:ShowNotice(3, L("unknownError"))
			end
		end
	end)
	
	self.payload:Prepare()
	
	net.Start("ixCharacterCreate")
	net.WriteUInt(table.Count(self.payload), 8)
	
	for k, v in pairs(self.payload) do
		net.WriteString(k)
		net.WriteType(v)
	end
	
	net.SendToServer()
end

function PANEL:Show()
	self.isVisible = true
	self:ResetPayload()
	self.currentStep = "faction"
	self.selectedFactionIndex = nil
	self.selectedModel = 1
	self.nameText = ""
	self.descText = ""
	self.bioAnswers = {}
	self.selectedTraits = {}
	self.focusedTrait = nil
	self.selectedStory = nil
	self.hoveredStory = nil
	self.lastHoveredStory = nil
	-- Ensure cursor stays hidden
	self:SetCursor("blank")
	vgui.GetWorldPanel():SetCursor("blank")
	
	-- Add a hook to force cursor hiding every frame
	local self_ref = self
	hook.Add("Think", "ixCharCreate_HideCursor", function()
		if IsValid(self_ref) and self_ref.isVisible then
			vgui.GetWorldPanel():SetCursor("blank")
		else
			hook.Remove("Think", "ixCharCreate_HideCursor")
		end
	end)
	
	-- Clear old model panels
	for _, panel in ipairs(self.modelPanels) do
		if IsValid(panel) then
			panel:Remove()
		end
	end
	self.modelPanels = {}
	
	-- Get whitelisted factions
	self.factionButtons = {}
	for _, faction in SortedPairs(ix.faction.teams) do
		if ix.faction.HasWhitelist(faction.index) then
			table.insert(self.factionButtons, {
				faction = faction,
				factionIndex = faction.index,
				name = L(faction.name),
				description = L(faction.description or ""),
				color = faction.color
			})
		end
	end

	-- If no whitelisted factions, use default faction
	if #self.factionButtons == 0 then
		for _, faction in SortedPairs(ix.faction.teams) do
			if faction.isDefault then
				table.insert(self.factionButtons, {
					faction = faction,
					factionIndex = faction.index,
					name = L(faction.name),
					description = L(faction.description or ""),
					color = faction.color
				})
				break
			end
		end
	end
	
	-- If only one faction, auto-select and skip to bio interview
	if #self.factionButtons == 1 then
		self.selectedFactionIndex = 1
		local factionIndex = self.factionButtons[1].factionIndex
		local faction = ix.faction.indices[factionIndex]
		local models = faction:GetModels(LocalPlayer())
		self.payload:Set("faction", factionIndex)
		self.payload:Set("model", 1)
		self.models = models
		self.currentStep = "bio"
		self.modelGender = "male"
		self:CreateModelPanels()
	end
end

function PANEL:Hide()
	self.isVisible = false
	self.currentStep = "faction"
	
	-- Remove cursor hiding hook
	hook.Remove("Think", "ixCharCreate_HideCursor")
	
	-- Clean up model panels
	for _, panel in ipairs(self.modelPanels) do
		if IsValid(panel) then
			panel:Remove()
		end
	end
	self.modelPanels = {}

end


function PANEL:IsShowing()
	return self.isVisible
end

function PANEL:ShowStringRequest(title, subtitle, default, callback)
	self.showingStringRequest = true
	self.stringRequestPanel:SetData(title, subtitle, default, callback)
	self.stringRequestPanel:Show()
	-- SpawnIcon children render in a separate engine pass after our Paint(),
	-- which would draw model previews on top of the popup. Hide them while
	-- the string request is open so the popup stays on top.
	for _, icon in ipairs(self.modelPanels) do
		if IsValid(icon) then
			icon:SetVisible(false)
		end
	end
end

function PANEL:CloseStringRequest()
	surface.PlaySound("ui/hls_ui_scroll_click.wav")
	self.showingStringRequest = false
	self.stringRequestPanel:Hide()
end

function PANEL:ResetPayload(bWithHooks)
	if bWithHooks then
		self.hooks = {}
	end
	
	self.payload = {}
	
	function self.payload.Set(payload, key, value)
		self:SetPayload(key, value)
	end
	
	function self.payload.AddHook(payload, key, callback)
		self:AddPayloadHook(key, callback)
	end
	
	function self.payload.Prepare(payload)
		self.payload.Set = nil
		self.payload.AddHook = nil
		self.payload.Prepare = nil
	end
end

function PANEL:SetPayload(key, value)
	self.payload[key] = value
	self:RunPayloadHook(key, value)
end

function PANEL:AddPayloadHook(key, callback)
	if !self.hooks[key] then
		self.hooks[key] = {}
	end
	
	self.hooks[key][#self.hooks[key] + 1] = callback
end

function PANEL:RunPayloadHook(key, value)
	local hooks = self.hooks[key] or {}
	
	for _, v in ipairs(hooks) do
		v(value)
	end
end

function PANEL:VerifyProgression()
	-- Basic validation
	if !self.payload.faction then
		return false
	end

	if !self.payload.name or self.payload.name == "" then
		self:GetParent():ShowNotice(3, "Please enter a character name")
		return false
	end

	if !self.payload.description or self.payload.description == "" then
		self:GetParent():ShowNotice(3, "Please enter a character description")
		return false
	end

	-- Bio vars must be present and non-empty
	for _, q in ipairs(self:GetActiveBioQuestions()) do
		local value = self.bioAnswers[q.field]
		if !value or value == "" then
			self:GetParent():ShowNotice(3, "Please answer every bio question")
			return false
		end
	end

	-- Traits must include exactly one positive AND one negative.
	-- The NEXT button enforces this too, but VerifyProgression is the final
	-- gate before the network send so re-check here in case of state drift.
	if !self:TraitsIsComplete() then
		self:GetParent():ShowNotice(3, "Select one positive and one negative trait.")
		return false
	end

	-- Story selection is permanent and required.
	if !self.selectedStory then
		self:GetParent():ShowNotice(3, "Choose your character's story.")
		return false
	end

	return true
end

-- Returns true when every bio field has a non-empty answer.
function PANEL:BioIsComplete()
	for _, q in ipairs(self:GetActiveBioQuestions()) do
		local value = self.bioAnswers[q.field]
		if !value or string.Trim(value) == "" then
			return false
		end
	end
	return true
end

-- Count currently selected traits of a given polarity (positive = cost > 0).
function PANEL:CountSelectedTraits(positive)
	local n = 0
	for id, _ in pairs(self.selectedTraits) do
		local trait = ix.traits.List[id]
		if !trait then continue end
		if positive and trait.cost > 0 then n = n + 1 end
		if !positive and trait.cost < 0 then n = n + 1 end
	end
	return n
end

-- A trait is selectable iff it is not already selected AND its polarity slot
-- is still empty (max 1 positive + 1 negative total). Already-selected traits
-- are always clickable (to deselect).
function PANEL:CanSelectTrait(id)
	if !id or !ix.traits.List[id] then return false end
	if self.selectedTraits[id] then return true end -- deselect always allowed
	local trait = ix.traits.List[id]
	if trait.cost > 0 then return self:CountSelectedTraits(true) == 0 end
	if trait.cost < 0 then return self:CountSelectedTraits(false) == 0 end
	return false
end

-- Returns true iff exactly one positive AND one negative trait are selected.
-- This is the gate the NEXT button requires before advancing to customize.
function PANEL:TraitsIsComplete()
	return self:CountSelectedTraits(true) == 1 and self:CountSelectedTraits(false) == 1
end

-- Build the comma-separated payload string for the traits character var.
-- Order: positive first, then negative, so server-side parsing is stable.
function PANEL:BuildTraitsPayload()
	local pos, neg = {}, {}
	for id, _ in pairs(self.selectedTraits) do
		local trait = ix.traits.List[id]
		if !trait then continue end
		if trait.cost > 0 then table.insert(pos, id)
		elseif trait.cost < 0 then table.insert(neg, id) end
	end
	table.sort(pos)
	table.sort(neg)
	local out = {}
	for _, id in ipairs(pos) do table.insert(out, id) end
	for _, id in ipairs(neg) do table.insert(out, id) end
	return table.concat(out, ",")
end

-- Toggle a trait in/out of the selected set. Respects the 1-per-polarity cap:
-- if the polarity slot is already full, the click is a no-op (the row should
-- also be visually greyed out in Paint, so this is a belt-and-braces guard).
function PANEL:ToggleTrait(id)
	if !id or !ix.traits.List[id] then return end
	if !self:CanSelectTrait(id) then return end
	if self.selectedTraits[id] then
		self.selectedTraits[id] = nil
		if self.focusedTrait == id then
			self.focusedTrait = nil
		end
	else
		self.selectedTraits[id] = true
		self.focusedTrait = id
	end
end

-- Return a stable, sorted list of trait tables filtered by polarity AND by
-- the currently selected faction. Vortigaunts only see the vort catalog;
-- everyone else sees the human catalog. Traits with no `factions` field are
-- available to all factions and appear in both lists.
-- Used by Paint/HandleClick/UpdateHover so all three stay in sync.
function PANEL:GetTraitsList(positive)
	local factionIndex = self:GetActiveFactionIndex()
	local out = {}
	for id, trait in pairs(ix.traits.List) do
		-- Polarity filter
		if !((positive and trait.cost > 0) or (!positive and trait.cost < 0)) then
			continue
		end
		-- Faction filter. ix.traits.IsAvailableFor returns true when the trait
		-- has no faction gate; otherwise it checks the active faction.
		if factionIndex and !ix.traits.IsAvailableFor(id, factionIndex) then
			continue
		end
		table.insert(out, trait)
	end
	table.sort(out, function(a, b)
		if a.cost != b.cost then
			return a.cost > b.cost -- higher cost first within positive; least-negative first within negative
		end
		return a.id < b.id
	end)
	return out
end

-- Open the string request popup for a single bio question.
function PANEL:ShowBioQuestion(index)
	local q = self:GetActiveBioQuestions()[index]
	if !q then return end

	self:ShowStringRequest(
		string.upper(q.prompt),
		q.hint,
		self.bioAnswers[q.field] or "",
		function(text)
			self.bioAnswers[q.field] = text
			self.payload:Set(q.field, text)
		end,
		q.maxLength,
		false
	)
end

-- Returns true if the model list contains at least one male_ and one female_
-- path, meaning the gender toggle is meaningful for this faction.
-- Returns true if the model list contains at least one male and one female
-- path, meaning the gender toggle is meaningful for this faction.
local function GetModelGender(path)
	local lower = string.lower(istable(path) and path[1] or path or "")
	if string.find(lower, "female", 1, true) then return "female" end
	if string.find(lower, "male", 1, true) then return "male" end
	return nil
end

function PANEL:HasGenderedModels()
	if !self.models or #self.models == 0 then return false end
	local hasMale, hasFemale = false, false
	for _, modelPath in ipairs(self.models) do
		local gender = GetModelGender(modelPath)
		if gender == "male" then hasMale = true end
		if gender == "female" then hasFemale = true end
	end
	return hasMale and hasFemale
end

-- Return the subset of self.models whose paths match the current gender.
-- Falls back to the full list if no models match (e.g. vortigaunt models).
function PANEL:GetFilteredModels()
	if !self.models or #self.models == 0 then return {} end

	local targetGender = self.modelGender or "male"
	local out = {}
	for i, modelPath in ipairs(self.models) do
		local gender = GetModelGender(modelPath)
		if gender == targetGender then
			table.insert(out, { index = i, path = modelPath })
		end
	end

	-- If the selected gender has no matches, fall back to the full list so the
	-- panel doesn't render empty for factions without gendered model paths.
	if #out == 0 then
		for i, modelPath in ipairs(self.models) do
			table.insert(out, { index = i, path = modelPath })
		end
	end

	return out
end



function PANEL:RefreshModelPanels()
	self.selectedModel = 1
	self.payload:Set("model", 1)
	self:CreateModelPanels()
end

function PANEL:CreateModelPanels()
	-- Clear existing panels
	for _, panel in ipairs(self.modelPanels) do
		if IsValid(panel) then
			panel:Remove()
		end
	end
	self.modelPanels = {}

	local filtered = self:GetFilteredModels()
	if #filtered == 0 then return end

	-- Create spawn icon panels for model previews
	for i = 1, math.min(#filtered, 10) do
		local buttonX = 50 + ((i - 1) % 5) * 100
		local buttonY = 260 + math.floor((i - 1) / 5) * 80

		local entry = filtered[i]
		local modelPath = entry.path

		local modelIcon = vgui.Create("SpawnIcon", self)
		modelIcon:SetSize(90, 70)
		modelIcon:SetPos(buttonX, buttonY)
		modelIcon:SetTooltip(false)

		-- Get the model path
		if istable(modelPath) then
			modelIcon:SetModel(modelPath[1], modelPath[2] or 0, modelPath[3])
		else
			modelIcon:SetModel(modelPath)
		end

		-- Remove the label text completely
		modelIcon:SetText("")

		-- displayIndex is the slot in the filtered grid; modelIndex is the
		-- original index in self.models so payload/model stays consistent.
		modelIcon.displayIndex = i
		modelIcon.modelIndex = entry.index
		modelIcon.DoClick = function() end -- Disable default click
		modelIcon.DoRightClick = function() end

		-- Force blank cursor always
		modelIcon:SetCursor("blank")
		modelIcon.Think = function(pnl)
			pnl:SetCursor("blank")
		end

		-- Add hover and selection effects
		modelIcon.PaintOver = function(pnl, w, h)
			local isSelected = (self.selectedModel == pnl.modelIndex)
			local isHovered = (self.hoveredModel == pnl.displayIndex)

			-- Dynamic color overlay based on state
			if isSelected then
				-- Bright golden highlight for selected
				surface.SetDrawColor(249, 222, 98, 80)
				surface.DrawRect(0, 0, w, h)
				-- Add inner glow effect
				surface.SetDrawColor(255, 230, 100, 40)
				surface.DrawRect(2, 2, w - 4, h - 4)
			elseif isHovered then
				-- Medium golden highlight for hover
				surface.SetDrawColor(233, 184, 81, 50)
				surface.DrawRect(0, 0, w, h)
			else
				-- Light golden overlay for normal state
				surface.SetDrawColor(255, 200, 100, 15)
				surface.DrawRect(0, 0, w, h)
			end

			-- Border
			if isSelected then
				surface.SetDrawColor(233, 184, 81, 255)
				surface.DrawOutlinedRect(0, 0, w, h, 3)
			elseif isHovered then
				surface.SetDrawColor(233, 184, 81, 150)
				surface.DrawOutlinedRect(0, 0, w, h, 2)
			else
				surface.SetDrawColor(233, 184, 81, 100)
				surface.DrawOutlinedRect(0, 0, w, h, 1)
			end
		end

		-- Store reference
		table.insert(self.modelPanels, modelIcon)

		-- Icons are children of the panel and would auto-render in every step.
		-- Hide them on creation; Paint() toggles visibility for the customize step only.
		modelIcon:SetVisible(false)
	end
end

function PANEL:HandleClick(x, y)
	if !self.isVisible then return end
	
	local width, height = self:GetSize()
	
	-- Check button clicks first
	if IsValid(self.backButton) and x >= 10 and x <= 150 and y >= 510 and y <= 560 then
		self.backButton:DoClick()
		return true
	end
	
	if IsValid(self.createButton) and self.currentStep == "customize" and x >= 450 and x <= 590 and y >= 510 and y <= 560 then
		self.createButton:DoClick()
		return true
	end

	if IsValid(self.nextButton) and (self.currentStep == "bio" or self.currentStep == "traits" or self.currentStep == "story" or self.currentStep == "customize") and x >= 450 and x <= 590 and y >= 510 and y <= 560 then
		self.nextButton:DoClick()
		return true
	end
	
	if self.currentStep == "faction" then
		-- Check faction buttons. Each card is 80px tall starting at y=80,
		-- with a 4px gap between cards. Total column for 5 factions = 416px,
		-- fits inside the 80..480 content area.
		local cardH = 80
		local cardGap = 4
		for i, factionData in ipairs(self.factionButtons) do
			local cardY = 80 + ((i - 1) * (cardH + cardGap))
			if x >= 50 and x <= width - 50 and y >= cardY and y <= cardY + cardH then
				-- Select faction and move to bio interview
				surface.PlaySound("ui/hls_ui_sub_menu.wav")
				self.selectedFactionIndex = i
				local factionIndex = factionData.factionIndex
				local faction = ix.faction.indices[factionIndex]
				self.models = faction:GetModels(LocalPlayer())
				self.payload:Set("faction", factionIndex)
				self.payload:Set("model", 1)
				-- Faction swap invalidates any bio/trait/story state from a
				-- previous faction since each faction has its own catalog.
				self.bioAnswers = {}
				self.selectedTraits = {}
				self.focusedTrait = nil
				self.selectedStory = nil
				self.hoveredStory = nil
				self.lastHoveredStory = nil
				self.currentStep = "bio"
				self.selectedModel = 1
				self.modelGender = "male"
				self:CreateModelPanels()
				return true
			end
		end


	elseif self.currentStep == "bio" then
		-- Check bio question rows
		for i, q in ipairs(self:GetActiveBioQuestions()) do
			local rowY = 80 + ((i - 1) * 100)
			if x >= 50 and x <= width - 50 and y >= rowY and y <= rowY + 90 then
				surface.PlaySound("ui/hls_ui_toggle.wav")
				self:ShowBioQuestion(i)
				return true
			end
		end

	elseif self.currentStep == "traits" then
		-- Trait row click toggles selection. Layout matches the Paint step:
		-- two columns of rows, 30px tall, starting at y=80 in the panel.
		-- Locked rows (polarity slot already filled by a different trait)
		-- silently ignore the click — no sound, no toggle.
		local colW = (width - 100) / 2
		for colIdx, positive in ipairs({true, false}) do
			local colX = 50 + (colIdx - 1) * colW
			local list = self:GetTraitsList(positive)
			for rowIdx, trait in ipairs(list) do
				local rowY = 80 + ((rowIdx - 1) * 30)
				if x >= colX and x <= colX + colW - 10 and y >= rowY and y <= rowY + 28 then
					if self:CanSelectTrait(trait.id) then
						surface.PlaySound("ui/hls_ui_toggle.wav")
						self:ToggleTrait(trait.id)
					end
					return true
				end
			end
		end

	elseif self.currentStep == "story" then
		-- Story card click selects that story. Story choice is exclusive:
		-- clicking a card replaces any previous selection. Click-to-deselect
		-- is NOT allowed — story is mandatory, and the warning at the top
		-- already tells the player this is a permanent choice.
		-- Geometry must match the Paint step (cards at y=110, full width,
		-- ~100px tall, separated by 10px gutter).
		local cardW = (width - 100 - 10) / 2
		for i, story in ipairs(self:GetActiveStoryCatalog()) do
			local cardX = 50 + (i - 1) * (cardW + 10)
			local cardY = 110
			local cardH = 170
			if x >= cardX and x <= cardX + cardW and y >= cardY and y <= cardY + cardH then
				if self.selectedStory != story.id then
					surface.PlaySound("ui/hls_ui_toggle.wav")
					self.selectedStory = story.id
				end
				return true
			end
		end

	elseif self.currentStep == "customize" then
		-- Check name field
		if x >= 60 and x <= width - 60 and y >= 95 and y <= 130 then
			surface.PlaySound("ui/hls_ui_scroll_click.wav")
			self:ShowStringRequest(
				"CHARACTER NAME",
				"Enter your character's name:",
				self.nameText,
				function(text)
					self.nameText = text
					self.payload:Set("name", text)
				end,
				ix.config.Get("maxNameLength", 32),
				false
			)
			return true
		end
		
		-- Check description field
		if x >= 60 and x <= width - 60 and y >= 165 and y <= 200 then
			surface.PlaySound("ui/hls_ui_scroll_click.wav")
			self:ShowStringRequest(
				"CHARACTER DESCRIPTION",
				"Enter your character's description:",
				self.descText,
				function(text)
					self.descText = text
					self.payload:Set("description", text)
				end,
				256,
				true
			)
			return true
		end
		
		-- Check gender toggle buttons (top-right of the model section)
		if self:HasGenderedModels() then
			local genderBtnW = 76
			local genderBtnH = 26
			local genderBtnY = 217
			local femaleBtnX = 446
			local maleBtnX = femaleBtnX - genderBtnW - 10
			if y >= genderBtnY and y <= genderBtnY + genderBtnH then
				if x >= maleBtnX and x <= maleBtnX + genderBtnW and self.modelGender != "male" then
					surface.PlaySound("ui/hls_ui_toggle.wav")
					self.modelGender = "male"
					self:RefreshModelPanels()
					return true
				elseif x >= femaleBtnX and x <= femaleBtnX + genderBtnW and self.modelGender != "female" then
					surface.PlaySound("ui/hls_ui_toggle.wav")
					self.modelGender = "female"
					self:RefreshModelPanels()
					return true
				end
			end
		end

		-- Check model selection boxes (filtered by gender when applicable)
		local filtered = self:GetFilteredModels()
		if #filtered > 0 then
			for i = 1, math.min(#filtered, 10) do
				local buttonX = 50 + ((i - 1) % 5) * 100
				local buttonY = 260 + math.floor((i - 1) / 5) * 80

				if x >= buttonX and x <= buttonX + 90 and y >= buttonY and y <= buttonY + 70 then
					surface.PlaySound("ui/hls_ui_toggle.wav")
					self.selectedModel = filtered[i].index
					self.payload:Set("model", filtered[i].index)
					return true
				end
			end
		end
	end

	
	return false
end

function PANEL:UpdateHover(x, y)
	if !self.isVisible then return end
	
	-- Enforce hidden cursor
	self:SetCursor("blank")
	vgui.GetWorldPanel():SetCursor("blank")
	
	local width, height = self:GetSize()
	local previousHovered = self.hoveredFaction or self.hoveredModel
	self.hoveredFaction = nil
	self.hoveredModel = nil
	self.hoveredButton = nil
	self.hoveredBioRow = nil
	self.hoveredTrait = nil
	self.hoveredStory = nil
	self.hoveredGenderButton = nil
	
	-- Check button hovers first
	if IsValid(self.backButton) and x >= 10 and x <= 150 and y >= 510 and y <= 560 then
		self.backButton:SetHovered(true)
		if self.lastHoveredItem != "back_button" then
			LocalPlayer():EmitSound("ui/hls_ui_rollover.wav", 75, math.random(100, 101), 0.6)
			self.lastHoveredItem = "back_button"
		end
		return true
	else
		if IsValid(self.backButton) then
			self.backButton:SetHovered(false)
		end
	end
	
	if IsValid(self.createButton) and self.currentStep == "customize" and x >= 450 and x <= 590 and y >= 510 and y <= 560 then
		self.createButton:SetHovered(true)
		if self.lastHoveredItem != "create_button" then
			LocalPlayer():EmitSound("ui/hls_ui_rollover.wav", 75, math.random(100, 101), 0.6)
			self.lastHoveredItem = "create_button"
		end
		return true
	else
		if IsValid(self.createButton) then
			self.createButton:SetHovered(false)
		end
	end

	if IsValid(self.nextButton) and (self.currentStep == "bio" or self.currentStep == "traits" or self.currentStep == "story" or self.currentStep == "customize") and x >= 450 and x <= 590 and y >= 510 and y <= 560 then
		self.nextButton:SetHovered(true)
		if self.lastHoveredItem != "next_button" then
			LocalPlayer():EmitSound("ui/hls_ui_rollover.wav", 75, math.random(100, 101), 0.6)
			self.lastHoveredItem = "next_button"
		end
		return true
	else
		if IsValid(self.nextButton) then
			self.nextButton:SetHovered(false)
		end
	end

	if self.currentStep == "faction" then
		-- Check faction buttons (geometry mirrors HandleClick).
		local cardH = 80
		local cardGap = 4
		for i, factionData in ipairs(self.factionButtons) do
			local cardY = 80 + ((i - 1) * (cardH + cardGap))
			if x >= 50 and x <= width - 50 and y >= cardY and y <= cardY + cardH then
				self.hoveredFaction = i
				-- Play sound if hovered item changed
				if self.lastHoveredItem != i then
					LocalPlayer():EmitSound("ui/hls_ui_rollover.wav", 75, math.random(100, 101), 0.6)
					self.lastHoveredItem = i
				end
				return true
			end
		end


	elseif self.currentStep == "bio" then
		for i = 1, #self:GetActiveBioQuestions() do
			local rowY = 80 + ((i - 1) * 100)
			if x >= 50 and x <= width - 50 and y >= rowY and y <= rowY + 90 then
				self.hoveredBioRow = i
				if self.lastHoveredItem != "bio_" .. i then
					LocalPlayer():EmitSound("ui/hls_ui_rollover.wav", 75, math.random(100, 101), 0.6)
					self.lastHoveredItem = "bio_" .. i
				end
				return true
			end
		end

	elseif self.currentStep == "traits" then
		local colW = (width - 100) / 2
		for colIdx, positive in ipairs({true, false}) do
			local colX = 50 + (colIdx - 1) * colW
			local list = self:GetTraitsList(positive)
			for rowIdx, trait in ipairs(list) do
				local rowY = 80 + ((rowIdx - 1) * 30)
				if x >= colX and x <= colX + colW - 10 and y >= rowY and y <= rowY + 28 then
					self.hoveredTrait = trait.id
					if self.lastHoveredItem != "trait_" .. trait.id then
						LocalPlayer():EmitSound("ui/hls_ui_rollover.wav", 75, math.random(100, 101), 0.6)
						self.lastHoveredItem = "trait_" .. trait.id
					end
					return true
				end
			end
		end

	elseif self.currentStep == "story" then
		-- Story card hover. Geometry mirrors HandleClick (cards at y=110,
		-- ~170 tall, full width split into 2 columns with a 10px gutter).
		local cardW = (width - 100 - 10) / 2
		for i, story in ipairs(self:GetActiveStoryCatalog()) do
			local cardX = 50 + (i - 1) * (cardW + 10)
			local cardY = 110
			local cardH = 170
			if x >= cardX and x <= cardX + cardW and y >= cardY and y <= cardY + cardH then
				self.hoveredStory = story.id
				if self.lastHoveredStory != story.id then
					LocalPlayer():EmitSound("ui/hls_ui_rollover.wav", 75, math.random(100, 101), 0.6)
					self.lastHoveredStory = story.id
				end
				return true
			end
		end

	elseif self.currentStep == "customize" then
		-- Check gender toggle buttons first (only when faction has gendered models)
		if self:HasGenderedModels() then
			local genderBtnW = 76
			local genderBtnH = 26
			local genderBtnY = 217
			local femaleBtnX = 446
			local maleBtnX = femaleBtnX - genderBtnW - 10
			if y >= genderBtnY and y <= genderBtnY + genderBtnH then
				if x >= maleBtnX and x <= maleBtnX + genderBtnW then
					self.hoveredGenderButton = "male"
					if self.lastHoveredItem != "gender_male" then
						LocalPlayer():EmitSound("ui/hls_ui_rollover.wav", 75, math.random(100, 101), 0.6)
						self.lastHoveredItem = "gender_male"
					end
					return true
				elseif x >= femaleBtnX and x <= femaleBtnX + genderBtnW then
					self.hoveredGenderButton = "female"
					if self.lastHoveredItem != "gender_female" then
						LocalPlayer():EmitSound("ui/hls_ui_rollover.wav", 75, math.random(100, 101), 0.6)
						self.lastHoveredItem = "gender_female"
					end
					return true
				end
			end
		end

		-- Check model selection boxes (filtered by gender when applicable)
		local filtered = self:GetFilteredModels()
		if #filtered > 0 then
			for i = 1, math.min(#filtered, 10) do
				local buttonX = 50 + ((i - 1) % 5) * 100
				local buttonY = 260 + math.floor((i - 1) / 5) * 80

				if x >= buttonX and x <= buttonX + 90 and y >= buttonY and y <= buttonY + 70 then
					self.hoveredModel = i
					-- Play sound if hovered item changed
					if self.lastHoveredItem != "model_" .. i then
						LocalPlayer():EmitSound("ui/hls_ui_rollover.wav", 75, math.random(100, 101), 0.6)
						self.lastHoveredItem = "model_" .. i
					end
					return true
				end
			end
		end
	end

	-- Reset hover tracking if nothing is hovered
	if !self.hoveredFaction and !self.hoveredModel and !self.hoveredBioRow and !self.hoveredTrait then
		self.lastHoveredItem = nil
	end
	
	return false
end

function PANEL:Paint(width, height)
	if !self.isVisible then return end

	-- Continuously enforce hidden cursor
	self:SetCursor("blank")
	vgui.GetWorldPanel():SetCursor("blank")

	-- Model spawn-icons are children of this panel and would auto-render in
	-- every step. Toggle visibility so they only appear during customization,
	-- and hide them while a string request popup is on screen (their engine
	-- render pass would otherwise paint over the popup).
	local showModels = self.currentStep == "customize" and !self.showingStringRequest
	for _, icon in ipairs(self.modelPanels) do
		if IsValid(icon) and icon:IsVisible() ~= showModels then
			icon:SetVisible(showModels)
		end
	end

	-- Character creation panel is focused when showing and string request is not showing
	local parent = self:GetParent()
	local isFocused = self.isVisible and !self.showingStringRequest
	DrawStyledBackground(width, height, isFocused)
	
	if self.currentStep == "faction" then
		-- Title
		draw.SimpleText("SELECT FACTION", "ixArialMenuButtonFont", width / 2, 35, Color(255, 230, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		-- Faction cards. 80px tall with a 4px gap; mirrors HandleClick/UpdateHover.
		-- Each card shows the faction name (large, gold) over a description line
		-- (small, dim). Selected card uses a brighter tint + thicker border,
		-- matching the story card treatment elsewhere. Reads in the same gold
		-- palette as the rest of the panel — no per-faction accent colors.
		local cardH = 80
		local cardGap = 4
		local cardX = 50
		local cardW = width - 100

		for i, factionData in ipairs(self.factionButtons) do
			local cardY = 80 + ((i - 1) * (cardH + cardGap))
			local isSelected = (self.selectedFactionIndex == i)
			local isHovered = (self.hoveredFaction == i)

			-- Base interior fill. Selected cards "lift" via brighter tint,
			-- matching the story card hierarchy.
			if isSelected then
				surface.SetDrawColor(60, 45, 18, 235)
			elseif isHovered then
				surface.SetDrawColor(48, 36, 14, 225)
			else
				surface.SetDrawColor(28, 21, 8, 215)
			end
			surface.DrawRect(cardX, cardY, cardW, cardH)

			-- Outer border. Weight ramps with state.
			local borderA = isSelected and 255 or (isHovered and 200 or 110)
			surface.SetDrawColor(233, 184, 81, borderA)
			surface.DrawOutlinedRect(cardX, cardY, cardW, cardH, isSelected and 2 or 1)

			-- Corner brackets — matches the terminal motif used elsewhere.
			local cornerLen = isSelected and 12 or 9
			local cornerThick = isSelected and 3 or 2
			local cornerAlpha = isSelected and 255 or (isHovered and 220 or 160)
			surface.SetDrawColor(249, 222, 98, cornerAlpha)
			-- Top-left
			surface.DrawRect(cardX, cardY, cornerLen, cornerThick)
			surface.DrawRect(cardX, cardY, cornerThick, cornerLen)
			-- Top-right
			surface.DrawRect(cardX + cardW - cornerLen, cardY, cornerLen, cornerThick)
			surface.DrawRect(cardX + cardW - cornerThick, cardY, cornerThick, cornerLen)
			-- Bottom-left
			surface.DrawRect(cardX, cardY + cardH - cornerThick, cornerLen, cornerThick)
			surface.DrawRect(cardX, cardY + cardH - cornerLen, cornerThick, cornerLen)
			-- Bottom-right
			surface.DrawRect(cardX + cardW - cornerLen, cardY + cardH - cornerThick, cornerLen, cornerThick)
			surface.DrawRect(cardX + cardW - cornerThick, cardY + cardH - cornerLen, cornerThick, cornerLen)

			-- Text region. Padded from the card edges.
			local textX = cardX + 16
			local textW = cardW - 32

			-- Faction name (large, gold). Color brightens on hover/selection.
			local nameColor = isSelected and Color(255, 245, 200) or
				(isHovered and Color(255, 235, 170) or Color(255, 220, 140))
			draw.SimpleText(factionData.name, "ixArialMenuButtonFont",
				textX, cardY + 22,
				nameColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

			-- Description, wrapped to 2 lines max. Truncates cleanly with an
			-- ellipsis if it overflows the available width.
			local descLines = WrapTextToWidth(factionData.description or "", "ixArialSmallFont", textW, 2)
			local descStartY = cardY + 50
			local descColor = isSelected and Color(230, 215, 170) or Color(200, 180, 130)
			for li, line in ipairs(descLines) do
				draw.SimpleText(line, "ixArialSmallFont",
					textX, descStartY + ((li - 1) * 16),
					descColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			end
		end

	elseif self.currentStep == "bio" then
		-- Title
		draw.SimpleText("BIOGRAPHY", "ixArialMenuButtonFont", width / 2, 35, Color(255, 230, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		-- Interior text width (panel is 600 wide, 50px margin each side).
		local interiorW = width - 100

		-- Draw one row per bio question. Row geometry matches HandleClick/UpdateHover.
		for i, q in ipairs(self:GetActiveBioQuestions()) do
			local rowY = 80 + ((i - 1) * 100)
			local isHovered = (self.hoveredBioRow == i)
			local answer = self.bioAnswers[q.field]
			local hasAnswer = answer and answer ~= ""

			-- Row background (matches faction-button styling)
			if hasAnswer then
				surface.SetDrawColor(233, 184, 81, 60)
				surface.DrawRect(50, rowY, interiorW, 90)
			end
			if isHovered then
				surface.SetDrawColor(233, 184, 81, 80)
				surface.DrawRect(50, rowY, interiorW, 90)
			end

			-- Border (always golden to match the terminal framing)
			local borderColor = isHovered and Color(233, 184, 81, 255) or (hasAnswer and Color(233, 184, 81, 200) or Color(233, 184, 81, 100))
			surface.SetDrawColor(borderColor)
			surface.DrawOutlinedRect(50, rowY, interiorW, 90, isHovered and 2 or 1)

			-- Prompt: wrap to up to 2 lines so long questions fit the row.
			local promptColor = isHovered and Color(255, 255, 255) or Color(255, 230, 150)
			local promptLines = WrapTextToWidth(q.prompt, "ixArialMenuButtonFont", interiorW - 20, 2)

			-- Vertically anchor: top prompt line at rowY + 12, 32px line height.
			-- Answer/hint sits on the bottom line of the row.
			for lineIdx, line in ipairs(promptLines) do
				draw.SimpleText(line, "ixArialMenuButtonFont", 60, rowY + 12 + ((lineIdx - 1) * 30),
					promptColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			end

			-- Answer or hint on the bottom line of the row
			local displayText = hasAnswer and answer or q.hint
			local answerColor = hasAnswer and Color(255, 255, 255) or Color(180, 160, 110, 200)
			-- Wrap answer/hint too so long hints (e.g. "Where were you living before relocation...")
			-- don't bleed past the row edge. Only show first line if it overflows.
			local answerLines = WrapTextToWidth(displayText, "ixArialSmallFont", interiorW - 20, 1)
			draw.SimpleText(answerLines[1] or "", "ixArialSmallFont", 60, rowY + 70, answerColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end

	elseif self.currentStep == "traits" then
		-- Title
		draw.SimpleText("SELECT TRAITS", "ixArialMenuButtonFont", width / 2, 35, Color(255, 230, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		-- Two-column layout: positive (left, costs points) | negative (right, refunds points)
		local colW = (width - 100) / 2
		local colMargin = 10

		-- Column headers (smaller font than the main title so they don't compete with "SELECT TRAITS")
		draw.SimpleText("POSITIVE", "ixArialSmallFont", 50 + colW / 2, 60, Color(255, 230, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText("NEGATIVE", "ixArialSmallFont", 50 + colW + colW / 2, 60, Color(255, 230, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		-- Render each column. Use the same row geometry as HandleClick/UpdateHover
		-- (28px rows starting at y=80) so hover/click align with the drawn boxes.
		for colIdx, positive in ipairs({true, false}) do
			local colX = 50 + (colIdx - 1) * colW
			local list = self:GetTraitsList(positive)
			-- When this polarity's slot is already filled, every OTHER row in
			-- this column is non-selectable. We render them dimmed so players
			-- see at a glance that clicking them will do nothing.
			local slotFull = self:CountSelectedTraits(positive) >= 1

			for rowIdx, trait in ipairs(list) do
				local rowY = 80 + ((rowIdx - 1) * 30)
				local isSelected = self.selectedTraits[trait.id]
				local isHovered = (self.hoveredTrait == trait.id)
				local isLocked = !isSelected and slotFull

				-- Row background — selected > hovered > none, same ordering as bio/faction rows
				if isSelected then
					surface.SetDrawColor(233, 184, 81, 90)
					surface.DrawRect(colX, rowY, colW - colMargin, 28)
				elseif isHovered and !isLocked then
					surface.SetDrawColor(233, 184, 81, 50)
					surface.DrawRect(colX, rowY, colW - colMargin, 28)
				end

				-- Border. Locked rows get a very dim outline so they still read
				-- as boundaries but obviously aren't clickable.
				local borderColor
				if isSelected then
					borderColor = Color(233, 184, 81, 255)
				elseif isLocked then
					borderColor = Color(233, 184, 81, 40)
				elseif isHovered then
					borderColor = Color(233, 184, 81, 180)
				else
					borderColor = Color(233, 184, 81, 80)
				end
				surface.SetDrawColor(borderColor)
				surface.DrawOutlinedRect(colX, rowY, colW - colMargin, 28, isSelected and 2 or 1)

				-- Trait name (left side of row). Locked rows use the empty-bio
				-- hint color to match the "you can't pick this" visual language.
				local nameColor
				if isSelected then
					nameColor = Color(255, 255, 255)
				elseif isLocked then
					nameColor = Color(120, 105, 75, 180)
				elseif isHovered then
					nameColor = Color(255, 230, 150)
				else
					nameColor = Color(200, 180, 130)
				end
				draw.SimpleText(trait.name, "ixArialSmallFont", colX + 8, rowY + 14, nameColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

				-- Point cost (right side of row). Same dim treatment when locked.
				local costText = string.format("%+d", trait.cost)
				local costColor
				if isSelected then
					costColor = Color(255, 255, 255)
				elseif isLocked then
					costColor = Color(120, 105, 75, 180)
				elseif isHovered then
					costColor = Color(255, 230, 150)
				else
					costColor = Color(180, 160, 110, 200)
				end
				draw.SimpleText(costText, "ixArialSmallFont", colX + colW - colMargin - 8, rowY + 14, costColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			end
		end

		-- Description panel sits between the trait columns and the budget
		-- readout. It shows: the hovered trait's description (if any),
		-- otherwise the most recently selected (focused) trait's description,
		-- otherwise a fallback hint.
		local descBgY = 330
		local descBgH = 110
		local descBgX = 50
		local descBgW = width - 100

		-- Background and border match the bio-row styling (dark inner box, golden outline)
		surface.SetDrawColor(40, 30, 10, 200)
		surface.DrawRect(descBgX, descBgY, descBgW, descBgH)
		surface.SetDrawColor(233, 184, 81, 100)
		surface.DrawOutlinedRect(descBgX, descBgY, descBgW, descBgH, 1)

		local shownTrait
		if self.hoveredTrait and ix.traits.List[self.hoveredTrait] then
			shownTrait = ix.traits.List[self.hoveredTrait]
		elseif self.focusedTrait and ix.traits.List[self.focusedTrait] then
			shownTrait = ix.traits.List[self.focusedTrait]
		end

		if shownTrait then
			-- Trait name header line in the standard gold title color
			draw.SimpleText(shownTrait.name, "ixArialMenuButtonFont", descBgX + 12, descBgY + 18,
				Color(255, 230, 150), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

			-- Cost badge on the right side of the header
			local costText = string.format("%+d", shownTrait.cost)
			draw.SimpleText(costText, "ixArialMenuButtonFont", descBgX + descBgW - 12, descBgY + 18,
				Color(255, 230, 150), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

			-- Description body, wrapped to fit the box width. Allow up to 4 lines
			-- so the longest trait description (~60 chars) renders comfortably.
			local descLines = WrapTextToWidth(shownTrait.description, "ixArialSmallFont", descBgW - 24, 4)
			for i, line in ipairs(descLines) do
				draw.SimpleText(line, "ixArialSmallFont", descBgX + 12, descBgY + 42 + ((i - 1) * 18),
					Color(255, 255, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			end
		else
			-- Fallback hint when nothing is hovered or selected
			draw.SimpleText("Hover or select a trait to view its description.",
				"ixArialSmallFont", descBgX + 12, descBgY + descBgH / 2,
				Color(180, 160, 110, 200), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end

		-- Hint line beneath: only show when incomplete.
		local hasPos = self:CountSelectedTraits(true) >= 1
		local hasNeg = self:CountSelectedTraits(false) >= 1
		if !(hasPos and hasNeg) then
			draw.SimpleText("Select one positive and one negative trait to continue.",
				"ixArialSmallFont", width / 2, 460, Color(180, 160, 110, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

	elseif self.currentStep == "story" then
		-- Title
		draw.SimpleText("SELECT YOUR STORY", "ixArialMenuButtonFont", width / 2, 35,
			Color(255, 230, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		-- Permanent-choice warning right under the title. Stays visible at all
		-- times so the player can't miss it before clicking a card.
		draw.SimpleText("This choice is permanent. You cannot change it without creating a new character.",
			"ixArialSmallFont", width / 2, 65,
			Color(255, 200, 100, 220), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		-- Story cards. Layout:
		--   cardW = (600 - 110) / 2 = 245px
		--   cardH = 170, cardY = 110
		-- Each card has:
		--   y+0..28   header bar (title + accent stripe)
		--   y+34..84  flavor (2 lines max)
		--   y+90      divider
		--   y+100..160 details (2 lines @ 18px stride)
		local cardW = (width - 100 - 10) / 2
		local cardH = 170
		local cardY = 110
		local padX = 14
		local textW = cardW - padX * 2

		for i, story in ipairs(self:GetActiveStoryCatalog()) do
			local cardX = 50 + (i - 1) * (cardW + 10)
			local isSelected = (self.selectedStory == story.id)
			local isHovered = (self.hoveredStory == story.id)

			-- Base fill: dark interior with subtle warm tint. Selected cards
			-- get a brighter base so they "lift" off the background.
			if isSelected then
				surface.SetDrawColor(60, 45, 18, 235)
			elseif isHovered then
				surface.SetDrawColor(48, 36, 14, 225)
			else
				surface.SetDrawColor(28, 21, 8, 215)
			end
			surface.DrawRect(cardX, cardY, cardW, cardH)

			-- Header strip (top ~28px). Tinted differently per state to give
			-- the card a clear visual "title bar" without needing a separator
			-- line. Adds depth via a 1-px highlight at the very top.
			if isSelected then
				surface.SetDrawColor(110, 80, 28, 245)
			elseif isHovered then
				surface.SetDrawColor(70, 52, 20, 235)
			else
				surface.SetDrawColor(40, 30, 12, 225)
			end
			surface.DrawRect(cardX, cardY, cardW, 28)
			-- Top-edge highlight: 1px brighter line for a subtle bevel.
			surface.SetDrawColor(255, 220, 130, isSelected and 120 or 60)
			surface.DrawRect(cardX, cardY, cardW, 1)

			-- Outer border. Weight ramps up with state.
			local borderA
			if isSelected then borderA = 255
			elseif isHovered then borderA = 200
			else borderA = 110 end
			surface.SetDrawColor(233, 184, 81, borderA)
			surface.DrawOutlinedRect(cardX, cardY, cardW, cardH, isSelected and 2 or 1)

			-- Corner brackets — match the terminal aesthetic used elsewhere
			-- in the panel. Brighter on the selected card so it reads as
			-- "framed in". Length scales with selection state for a subtle
			-- "expanded" feel when picked.
			local cornerLen = isSelected and 14 or 10
			local cornerThick = isSelected and 3 or 2
			local cornerAlpha = isSelected and 255 or (isHovered and 220 or 160)
			surface.SetDrawColor(249, 222, 98, cornerAlpha)
			-- Top-left
			surface.DrawRect(cardX, cardY, cornerLen, cornerThick)
			surface.DrawRect(cardX, cardY, cornerThick, cornerLen)
			-- Top-right
			surface.DrawRect(cardX + cardW - cornerLen, cardY, cornerLen, cornerThick)
			surface.DrawRect(cardX + cardW - cornerThick, cardY, cornerThick, cornerLen)
			-- Bottom-left
			surface.DrawRect(cardX, cardY + cardH - cornerThick, cornerLen, cornerThick)
			surface.DrawRect(cardX, cardY + cardH - cornerLen, cornerThick, cornerLen)
			-- Bottom-right
			surface.DrawRect(cardX + cardW - cornerLen, cardY + cardH - cornerThick, cornerLen, cornerThick)
			surface.DrawRect(cardX + cardW - cornerThick, cardY + cardH - cornerLen, cornerThick, cornerLen)

			-- Title (centered in header strip).
			local titleColor = isSelected and Color(255, 245, 200) or
				(isHovered and Color(255, 235, 170) or Color(255, 220, 140))
			draw.SimpleText(story.name, "ixArialSmallFont",
				cardX + cardW / 2, cardY + 14,
				titleColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

			-- Flavor block (under the header). 2 lines max, centered.
			local flavorLines = WrapTextToWidth(story.flavor, "ixArialSmallFont", textW, 2)
			local flavorStartY = cardY + 42
			for li, line in ipairs(flavorLines) do
				draw.SimpleText(line, "ixArialSmallFont",
					cardX + cardW / 2, flavorStartY + ((li - 1) * 18),
					Color(255, 230, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end

			-- Thin divider between flavor and details. Adds visual hierarchy
			-- without eating much vertical space. Dims when not selected.
			local dividerY = cardY + 90
			surface.SetDrawColor(233, 184, 81, isSelected and 140 or 70)
			surface.DrawRect(cardX + padX, dividerY, cardW - padX * 2, 1)

			-- Detail bullets. 1 line each, capped at 2 entries.
			local detailY = cardY + 104
			local detailColor = isSelected and Color(230, 215, 170) or Color(200, 180, 130)
			for di, detail in ipairs(story.details) do
				local detailLines = WrapTextToWidth("•  " .. detail, "ixArialSmallFont", textW, 1)
				for li, line in ipairs(detailLines) do
					draw.SimpleText(line, "ixArialSmallFont",
						cardX + padX, detailY,
						detailColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
					detailY = detailY + 18
				end
			end

			-- Selected checkmark badge in the top-right corner. Sits over the
			-- header strip so it doesn't collide with detail text.
			if isSelected then
				local badgeX = cardX + cardW - 16
				local badgeY = cardY + 14
				draw.SimpleText("●", "ixArialSmallFont", badgeX, badgeY,
					Color(249, 222, 98, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		end

		-- Hint line beneath: only show when no story is selected.
		if !self.selectedStory then
			draw.SimpleText("Choose one origin to continue.",
				"ixArialSmallFont", width / 2, 460,
				Color(180, 160, 110, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

	elseif self.currentStep == "customize" then
		-- Title
		draw.SimpleText("CREATE CHARACTER", "ixArialMenuButtonFont", width / 2, 35, Color(255, 230, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		
		-- Name section
		draw.SimpleText("NAME", "ixArialMenuButtonFont", 60, 80, Color(255, 230, 150), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		local nameBoxColor = Color(0, 0, 0, 100)
		surface.SetDrawColor(nameBoxColor)
		surface.DrawRect(60, 95, width - 120, 35)
		local nameDisplay = self.nameText ~= "" and self.nameText or "Click to enter name"
		draw.SimpleText(nameDisplay, "ixArialMenuButtonFont", 70, 112, Color(255, 255, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		
		-- Description section
		draw.SimpleText("DESCRIPTION", "ixArialMenuButtonFont", 60, 150, Color(255, 230, 150), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		local descBoxColor = Color(0, 0, 0, 100)
		surface.SetDrawColor(descBoxColor)
		surface.DrawRect(60, 165, width - 120, 35)
		local descDisplay = self.descText ~= "" and self.descText or "Click to enter description"
		descDisplay = TruncateTextToWidth(descDisplay, "ixArialMenuButtonFont", width - 140)
		draw.SimpleText(descDisplay, "ixArialMenuButtonFont", 70, 182, Color(255, 255, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		
		-- Models section
		draw.SimpleText("MODELS", "ixArialMenuButtonFont", 60, 230, Color(255, 230, 150), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		-- Gender toggle buttons (Male / Female) — only for factions with gendered models.
		-- Positioned top-right of the model section, vertically centered on the MODELS label.
		if self:HasGenderedModels() then
			local genderBtnW = 76
			local genderBtnH = 26
			local genderBtnY = 217
			local femaleBtnX = 446
			local maleBtnX = femaleBtnX - genderBtnW - 10
			local function DrawGenderButton(label, x, isSelected, isHovered)
				if isHovered then
					surface.SetDrawColor(80, 60, 20, 220)
					surface.DrawRect(x, genderBtnY, genderBtnW, genderBtnH)
					surface.SetDrawColor(233, 184, 81, 255)
					surface.DrawOutlinedRect(x, genderBtnY, genderBtnW, genderBtnH, 2)
					surface.SetDrawColor(233, 184, 81, 30)
					surface.DrawRect(x + 2, genderBtnY + 2, genderBtnW - 4, genderBtnH - 4)
				else
					surface.SetDrawColor(isSelected and 60 or 40, isSelected and 45 or 30, isSelected and 15 or 10, 200)
					surface.DrawRect(x, genderBtnY, genderBtnW, genderBtnH)
					surface.SetDrawColor(255, 210, 50, isSelected and 255 or 180)
					surface.DrawOutlinedRect(x, genderBtnY, genderBtnW, genderBtnH, 1)
				end
				local textColor = isHovered and Color(255, 255, 255) or (isSelected and Color(249, 222, 98) or Color(255, 230, 150))
				draw.SimpleText(label, "ixArialMediumFont", x + genderBtnW / 2, genderBtnY + genderBtnH / 2, textColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
			DrawGenderButton("MALE", maleBtnX, self.modelGender == "male", self.hoveredGenderButton == "male")
			DrawGenderButton("FEMALE", femaleBtnX, self.modelGender == "female", self.hoveredGenderButton == "female")
		end

		-- Draw model spawn icons (effects handled by PaintOver)
		for i, modelIcon in ipairs(self.modelPanels) do
			if IsValid(modelIcon) then
				modelIcon:PaintManual()
			end
		end
	
	end
	-- Render string request panel if showing
	if self.showingStringRequest and IsValid(self.stringRequestPanel) then
		self.stringRequestPanel:PaintManual()
	end
	
	-- Render buttons (outside the styled background)
	if IsValid(self.backButton) then
		self.backButton:PaintManual()
	end

	-- Next button shows in bio step, traits step, and story step
	if IsValid(self.nextButton) and (self.currentStep == "bio" or self.currentStep == "traits" or self.currentStep == "story" or self.currentStep == "customize") then
		self.nextButton:PaintManual()
	end

	-- Create button shows in customize step
	if IsValid(self.createButton) and self.currentStep == "customize" then
		self.createButton:PaintManual()
	end
end

vgui.Register("ixCharMenuNew", PANEL, "ixCharMenuPanel")

-- Network handlers (registered once globally)
if !ix.charCreateNetworkSetup then
	ix.charCreateNetworkSetup = true
	
	net.Receive("ixCharacterAuthed", function()
		timer.Remove("ixCharacterCreateTimeout")
		
		local id = net.ReadUInt(32)
		local indices = net.ReadUInt(6)
		local charList = {}
		
		for _ = 1, indices do
			charList[#charList + 1] = net.ReadUInt(32)
		end
		
		ix.characters = charList
		
		-- Get the character menu
		local menu = ix.gui.characterMenu
		if !IsValid(menu) then
			return
		end
		
		local panel = menu.newCharacterPanel
		if IsValid(panel) then
			panel.awaitingResponse = false
			panel:Hide()
		end
		
		menu.showingCharCreatePanel = false
		
		-- Update button visibility (CREATE CHARACTER might be hidden now if at max)
		if IsValid(menu.mainPanel) then
			menu.mainPanel:UpdateReturnButton()
		end
		
		-- Always spawn into the newly created character
		if id then
			net.Start("ixCharacterChoose")
				net.WriteUInt(id, 32)
			net.SendToServer()
		else
			menu.mainPanel:Undim()
			menu:ShowNotice(2, L("charCreated"))
		end
	end)
	
	net.Receive("ixCharacterAuthFailed", function()
		timer.Remove("ixCharacterCreateTimeout")
		
		local fault = net.ReadString()
		local args = net.ReadTable()
		
		-- Get the character menu
		local menu = ix.gui.characterMenu
		if !IsValid(menu) then
			return
		end
		
		local panel = menu.newCharacterPanel
		if IsValid(panel) then
			panel.awaitingResponse = false
			panel:Hide()
		end
		
		menu.showingCharCreatePanel = false
		menu.mainPanel:Undim()
		menu:ShowNotice(3, L(fault, unpack(args)))
	end)
end
