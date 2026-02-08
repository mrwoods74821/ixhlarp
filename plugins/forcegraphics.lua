--[[
	Force Graphics Plugin
	
	Automatically enables and locks all post-processing shaders from ixhlarp-graphics addon.
	This plugin forcibly turns on SSAO, FXAA, SSR, Physically Based Bloom, Contact Shadows,
	and Sun Shafts permanently for all players, ensuring a consistent visual experience.
	
	Features:
	- Automatically enables all shaders on player spawn
	- Prevents players from disabling shaders
	- Applies optimal default settings for each shader
	- Locks shader convars to prevent manual changes
	- Works seamlessly with the ixhlarp-graphics addon
]]--

local PLUGIN = PLUGIN

PLUGIN.name = "Force Graphics"
PLUGIN.description = "Forcibly enables all post-processing shaders permanently"
PLUGIN.author = "dayflare"
PLUGIN.schema = "Any"

if CLIENT then
	-- Default shader settings (optimized for quality and performance)
	local shaderSettings = {
		-- SSAO (Screen Space Ambient Occlusion)
		ssao = {
			["pp_ssao_plus"] = "1",
			["pp_ssao_plus_size"] = "1",
			["pp_ssao_plus_contrast"] = "2",
			["pp_ssao_plus_radius"] = "16",
			["pp_ssao_plus_bias"] = "0.2",
			["pp_ssao_plus_bias_offset"] = "130",
			["pp_ssao_plus_translucent"] = "1",
			["pp_ssao_plus_weapon"] = "0",
			["pp_ssao_plus_quality"] = "2", -- Medium quality
		},
		
		-- FXAA (Fast Approximate Anti-Aliasing)
		fxaa = {
			["r_fxaa"] = "1",
			["r_fxaa_debug_show"] = "0",
		},
		
		-- SSR (Screen Space Reflections)
		ssr = {
			["r_ssr"] = "1",
			["r_ssr_stencil"] = "1",
			["r_ssr_intensity"] = "4",
			["r_ssr_stencil_intensity"] = "4",
			["r_ssr_luma"] = "1",
			["r_ssr_distance"] = "5000",
			["r_ssr_length"] = "14",
			["r_ssr_quality"] = "2", -- Medium quality
			["r_ssr_debug"] = "0",
			["r_ssr_nomaks"] = "0",
			["r_ssr_contrast"] = "0",
			["r_ssr_saturation_r"] = "255",
			["r_ssr_saturation_g"] = "255",
			["r_ssr_saturation_b"] = "255",
			["r_ssr_tint_r"] = "128",
			["r_ssr_tint_g"] = "128",
			["r_ssr_tint_b"] = "128",
		},
		
		-- Physically Based Bloom
		bloom = {
			["pp_pbb"] = "1",
			["pp_pbb_treshold"] = "1",
			["pp_pbb_solftreshold"] = "0.1",
			["pp_pbb_tr_intensity"] = "0.5",
			["pp_pbb_debug"] = "0",
			["pp_pbb_r"] = "255",
			["pp_pbb_g"] = "255",
			["pp_pbb_b"] = "255",
			["pp_pbb_colormultiply"] = "2",
			["pp_pbb_scale_x"] = "1",
			["pp_pbb_scale_y"] = "1",
			["pp_pbb_scale_z"] = "1",
			["pp_pbb_strength"] = "0.15",
			["pp_pbb_intensity"] = "2",
			["pp_pbb_chromatic"] = "1",
			["pp_pbb_power"] = "1.5",
			["pp_pbb_chroma_r"] = "0.05",
			["pp_pbb_chroma_g"] = "-0.05",
			["pp_pbb_chroma_b"] = "0",
			["pp_pbb_format"] = "0",
		},
		
		-- Contact Shadows
		contactShadows = {
			["r_contact_shadows"] = "1",
			["r_contact_shadows_debug"] = "0",
			["r_contact_shadows_power"] = "1",
			["r_contact_shadows_dist"] = "5",
			["r_contact_shadows_tickness"] = "15",
			["r_contact_shadows_delta"] = "2000",
		},
		
		-- SSSS (Screen Space Sun Shafts / God Rays)
		ssss = {
			["pp_ssss"] = "1",
			["pp_ssss_debug"] = "0",
			["pp_ssss_densitymode"] = "0",
			["pp_ssss_sunscale"] = "1",
			["pp_ssss_density"] = "0.85",
			["pp_ssss_decay"] = "0.7",
			["pp_ssss_weight"] = "0.59",
			["pp_ssss_exposure"] = "0.4",
			["pp_ssss_scale"] = "0.25",
			["pp_ssss_quality"] = "2", -- Medium quality
		},
		
		-- Required shader library settings
		shaderlib = {
			["r_shaderlib"] = "1",
			["r_shaderlib_depthbuffer"] = "1",
		}
	}
	
	-- Store original ConVar values to prevent changes
	PLUGIN.lockedConVars = {}
	
	-- Apply all shader settings
	function PLUGIN:ApplyShaderSettings()
		print("[Force Graphics] Applying shader settings...")
		
		for category, settings in pairs(shaderSettings) do
			for convar, value in pairs(settings) do
				RunConsoleCommand(convar, value)
			end
		end
		
		print("[Force Graphics] All shaders enabled!")
	end
	
	-- Lock convars to prevent players from changing them
	function PLUGIN:LockConVars()
		for category, settings in pairs(shaderSettings) do
			for convar, value in pairs(settings) do
				local cvar = GetConVar(convar)
				if cvar then
					-- Store the locked value
					self.lockedConVars[convar] = value
					
					-- Add callback to reset if changed
					cvars.AddChangeCallback(convar, function(name, old, new)
						if new ~= value then
							timer.Simple(0, function()
								RunConsoleCommand(convar, value)
							end)
						end
					end, "ForceGraphics_Lock_" .. convar)
				end
			end
		end
		
		print("[Force Graphics] ConVars locked to prevent changes")
	end
	
	-- Monitor and enforce shader states
	function PLUGIN:MonitorShaders()
		timer.Create("ForceGraphics_Monitor", 5, 0, function()
			-- Check if main shaders are still enabled
			local mainShaders = {
				"pp_ssao_plus",
				"r_fxaa",
				"r_ssr",
				"pp_pbb",
				"r_contact_shadows",
				"pp_ssss"
			}
			
			for _, convar in ipairs(mainShaders) do
				local cvar = GetConVar(convar)
				if cvar and cvar:GetBool() == false then
					RunConsoleCommand(convar, "1")
					print("[Force Graphics] Re-enabled " .. convar)
				end
			end
		end)
	end
	
	-- Initialize when player spawns
	function PLUGIN:InitPostEntity()
		-- Wait a bit for the graphics addon to fully load
		timer.Simple(2, function()
			self:ApplyShaderSettings()
			self:LockConVars()
			self:MonitorShaders()
		end)
	end
	
	-- Re-apply settings when character loads
	function PLUGIN:PlayerLoadedCharacter(client, character, currentChar)
		if client == LocalPlayer() then
			timer.Simple(1, function()
				self:ApplyShaderSettings()
			end)
		end
	end
	
	-- Re-apply on map change
	function PLUGIN:OnReloaded()
		timer.Simple(2, function()
			self:ApplyShaderSettings()
		end)
	end
	
	-- Prevent F1 menu from showing shader options
	function PLUGIN:PostProcessPermitted(name)
		-- Block access to post-process menu for these shaders
		local blockedShaders = {
			"#pp_ssao.name",
			"#r_fxaa.name",
			"#r_ssr.name",
			"#pp_pbb.name",
			"#r_contact_shadows.name",
			"#pp_ssss.name"
		}
		
		if table.HasValue(blockedShaders, name) then
			return false
		end
	end
	
	-- Add notification on first load
	hook.Add("InitPostEntity", "ForceGraphics_Notify", function()
		timer.Simple(3, function()
			chat.AddText(Color(100, 255, 100), "[Graphics] ", Color(255, 255, 255), "Enhanced graphics enabled automatically!")
		end)
	end)
	
	-- Console command to check status
	concommand.Add("ix_graphics_status", function()
		print("=== Force Graphics Status ===")
		print("SSAO: " .. (GetConVar("pp_ssao_plus"):GetBool() and "Enabled" or "Disabled"))
		print("FXAA: " .. (GetConVar("r_fxaa"):GetBool() and "Enabled" or "Disabled"))
		print("SSR: " .. (GetConVar("r_ssr"):GetBool() and "Enabled" or "Disabled"))
		print("Bloom: " .. (GetConVar("pp_pbb"):GetBool() and "Enabled" or "Disabled"))
		print("Contact Shadows: " .. (GetConVar("r_contact_shadows"):GetBool() and "Enabled" or "Disabled"))
		print("Sun Shafts: " .. (GetConVar("pp_ssss"):GetBool() and "Enabled" or "Disabled"))
		print("Shader Library: " .. (GetConVar("r_shaderlib"):GetBool() and "Enabled" or "Disabled"))
		print("===========================")
	end)
	
	-- Console command to force re-apply (admin only)
	concommand.Add("ix_graphics_reapply", function(client)
		if LocalPlayer():IsAdmin() then
			PLUGIN:ApplyShaderSettings()
			print("[Force Graphics] Settings re-applied!")
		else
			print("[Force Graphics] Admin only command")
		end
	end)
	
	print("[Force Graphics] Plugin loaded - All shaders will be enabled automatically")
end

-- Server-side: Notify clients about graphics requirements
if SERVER then
	function PLUGIN:PlayerInitialSpawn(client)
		timer.Simple(5, function()
			if IsValid(client) then
				client:ChatPrint("[Graphics] This server uses enhanced graphics. Make sure your PC can handle it!")
			end
		end)
	end
end
