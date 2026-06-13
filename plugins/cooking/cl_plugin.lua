local PLUGIN = PLUGIN

ix.util.Include("derma/cl_stove.lua")
ix.util.Include("derma/cl_campfire.lua")

-- Net message receivers to open menus
net.Receive("ixCookingStoveOpen", function()
	local ent = net.ReadEntity()
	if (IsValid(ent)) then
		if (IsValid(ix.gui.stoveMenu)) then
			ix.gui.stoveMenu:Remove()
			ix.gui.stoveMenu = nil
		else
			ix.gui.stoveMenu = vgui.Create("ixCookingStoveMenu")
			if (IsValid(ix.gui.stoveMenu)) then
				ix.gui.stoveMenu:SetEntity(ent)
			end
		end
	end
end)

net.Receive("ixCookingCampfireOpen", function()
	local ent = net.ReadEntity()
	if (IsValid(ent)) then
		if (IsValid(ix.gui.campfireMenu)) then
			ix.gui.campfireMenu:Remove()
			ix.gui.campfireMenu = nil
		else
			ix.gui.campfireMenu = vgui.Create("ixCookingCampfireMenu")
			if (IsValid(ix.gui.campfireMenu)) then
				ix.gui.campfireMenu:SetEntity(ent)
			end
		end
	end
end)
