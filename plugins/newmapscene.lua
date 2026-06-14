local PLUGIN = PLUGIN

PLUGIN.name = "Map Scene"
PLUGIN.description = "Custom mapscene camera for character menu"
PLUGIN.author = "dayflare"

-- Custom map scene configuration
local SCENE = {
	origin = Vector(5074.707031, 9551.146484, 2737.831543),
	angles = Angle(-5.898748, -44.409840, 0.000000),
	fov = 75
}

if (CLIENT) then
	function PLUGIN:CalcView(client, origin, angles, fov)
		if (!IsValid(ix.gui.characterMenu) or IsValid(ix.gui.menu) or
			ix.gui.characterMenu:IsClosing()) then
			return
		end

		local view = {}
		view.origin = SCENE.origin
		view.angles = SCENE.angles
		view.fov = SCENE.fov
		view.drawviewer = false

		return view
	end
end
