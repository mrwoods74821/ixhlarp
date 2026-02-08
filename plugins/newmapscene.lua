
PLUGIN.name = "Map Scene with Parallax"
PLUGIN.description = "Mapscene camera with mouse parallax"
PLUGIN.author = "dayflare"

-- Parallax variables
local x3, y3 = 0, 0

if (CLIENT) then
	-- Nuclear option: completely remove base mapscene CalcView
	hook.Add("InitPostEntity", "ixRemoveMapSceneParallax", function()
		local mapscene = ix.plugin.Get("mapscene")
		if (mapscene and mapscene.CalcView) then
			mapscene.CalcView = nil
		end
		
		-- Also remove from hook table directly
		local hooks = hook.GetTable()
		if (hooks.CalcView and hooks.CalcView.ixMapScenes) then
			hooks.CalcView.ixMapScenes = nil
		end
	end)

	-- Our CalcView with parallax - runs INSTEAD of base mapscene
	function PLUGIN:CalcView(client, origin, angles, fov)
		local mapscene = ix.plugin.Get("mapscene")
		
		if (!mapscene or !IsValid(ix.gui.characterMenu) or IsValid(ix.gui.menu) or 
			ix.gui.characterMenu:IsClosing() or table.IsEmpty(mapscene.scenes)) then
			return
		end

		local scenes = mapscene.scenes
		local key = mapscene.index
		local value = scenes[mapscene.index]

		if (!mapscene.index or !value) then
			value, key = table.Random(scenes)
			mapscene.index = key
		end

		local realOrigin = Vector(0, 0, 0)
		local realAngles = Angle(0, 0, 0)

		if (mapscene.orderedIndex or value.origin or isvector(key)) then
			local curTime = CurTime()

			mapscene.orderedIndex = mapscene.orderedIndex or 1

			local ordered = mapscene.ordered[mapscene.orderedIndex]

			if (ordered) then
				key = ordered[1]
				value = ordered[2]
			end

			if (!mapscene.startTime) then
				mapscene.startTime = curTime
				mapscene.finishTime = curTime + 30
			end

			local fraction = math.min(math.TimeFraction(mapscene.startTime, mapscene.finishTime, CurTime()), 1)

			if (value) then
				realOrigin = LerpVector(fraction, key, value[1])
				realAngles = LerpAngle(fraction, value[2], value[3])
			end

			if (fraction >= 1) then
				mapscene.startTime = curTime
				mapscene.finishTime = curTime + 30

				if (ordered) then
					mapscene.orderedIndex = mapscene.orderedIndex + 1

					if (mapscene.orderedIndex > #mapscene.ordered) then
						mapscene.orderedIndex = 1
					end
				else
					local keys = {}

					for k, _ in pairs(scenes) do
						if (isvector(k)) then
							keys[#keys + 1] = k
						end
					end

					mapscene.index = keys[math.random(#keys)]
				end
			end
		elseif (value) then
			realOrigin = value[1]
			realAngles = value[2]
		end

		-- Add parallax mouse movement
		local x, y = gui.MousePos()
		local x2, y2 = surface.ScreenWidth() * 0.5, surface.ScreenHeight() * 0.5
		local frameTime = FrameTime() * 0.5

		y3 = Lerp(frameTime, y3, math.Clamp((y - y2) / y2, -1, 1) * -6)
		x3 = Lerp(frameTime, x3, math.Clamp((x - x2) / x2, -1, 1) * 6)

		local view = {}
		view.origin = realOrigin + realAngles:Up()*y3 + realAngles:Right()*x3
		view.angles = realAngles + Angle(y3 * -0.5, x3 * -0.5, 0)
		view.fov = fov

		return view
	end
end
