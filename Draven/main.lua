Version = "1.0"
orb = module.internal('orb')
ts = module.internal('TS')
pred = module.internal('pred')
damage = module.internal('damage')

draven_menu = menu("menu", "God Complex")
draven_menu:header("title",":)")
draven_menu:boolean("drawings", "drawings", true)
draven_menu:boolean("show_range", "show catch range too", false)
draven_menu:keybind("e_keybind", "e key", 'E', false)
draven_menu:keybind("r_keybind", "e key", 'R', false)
draven_menu:slider("catch_strength", "catch strength", 4, 1, 12, 1)

SpellE = {
	range = 1100,
	width = 260,
	delay = 0.25,
	speed = 1400,
	collision = {
		minion = true,
		walls = false,
		terrain = false
	}
}

SpellR = {
	range = 1750,
	width = 160,
	delay = 0.5,
	speed = 2000,
	collision = {
		minion = true,
		walls = false,
		terrain = false
	}
}

local eLogic = function()
	if draven_menu.e_keybind:get() and player:spellState(SpellSlot.E) == SpellState.Ready then
		if (orb.core.is_mode_active(OrbwalkingMode.Combo)) then
			local target = orb.core.get_target()

			if target then
				local pred = pred.linear.get_prediction(SpellE, target)
				if pred then
					player:castSpell('pos', SpellSlot.E, pred.endPos)
				end
			else
				for target in ts.get_targets() do
					if target:dist() < SpellE.range and player:spellState(SpellSlot.E) == SpellState.Ready then
						local pred = pred.linear.get_prediction(SpellE, target)
						if pred then
							player:castSpell('pos', SpellSlot.E, pred.endPos)
						end
					end
				end
			end
        else
			if not keyboard.isKeyDown(0x11) then
				player:castSpell('pos', SpellSlot.E, mousePos)
			end
		end
	end
end

local rLogic = function()
	if draven_menu.r_keybind:get() and player:spellState(SpellSlot.R) == SpellState.Ready then
		if (orb.core.is_mode_active(OrbwalkingMode.Combo)) then
			local target = orb.core.get_target()

			if target then
				local pred = pred.linear.get_prediction(SpellR, target)
				if pred then
					player:castSpell('pos', SpellSlot.R, pred.endPos)
				end
			else
				for target in ts.get_targets() do
					if target:dist() < SpellR.range and player:spellState(SpellSlot.R) == SpellState.Ready then
						local pred = pred.linear.get_prediction(SpellR, target)
						if pred then
							player:castSpell('pos', SpellSlot.R, pred.endPos)
						end
					end
				end
			end
        else
			if not keyboard.isKeyDown(0x11) then
				player:castSpell('pos', SpellSlot.R, mousePos)
			end
		end
	end
end

local onTick = function()
	eLogic()
	rLogic()
end
cb.add(cb.tick, onTick)

local onLoad = function()
	print("god complex is here xd")

	chat.print("god complex is here xd")
end
cb.add(cb.load, onLoad)