Version = "1.0"
orb = module.internal('orb')
ts = module.internal('TS')
pred = module.internal('pred')
damage = module.internal('damage')

draven_menu = menu("menu", "God Complex")
draven_menu:header("title",":)")
draven_menu:boolean("drawings", "drawings", true)
draven_menu:boolean("show_range", "show catch range too", false)
draven_menu:keybind("e_keybind", "e key", 'E', nil, false)
draven_menu:keybind("r_keybind", "e key", 'R', nil, false)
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

local Axes = {}

local createObject = function(object)
	if string.find(object.name, "Q_reticle_self") then
		table.insert(Axes, object)
	end
end
cb.add(cb.create_object, createObject)

local deleteObject = function(object)
	for _, e in ipairs(Axes) do
		if e == object then
			table.remove(Axes, 1)
		end
	end
end
cb.add(cb.delete_object, deleteObject)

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

local catchAxe = function()
	local orb_pos = mousePos

	if #Axes <= 0 then
		orb_pos = mousePos
	else
		local axe = Axes[1]

		if axe then
			if axe.pos:dist(player) >= 100 then
				if axe.pos:dist(mousePos) >= 600 then
					orb_pos = mousePos
				else
					local is_under_turret = false

					if player.pos:isUnderEnemyTurret() then
						is_under_turret = true
					end
					if not is_under_turret then
						orb_pos = axe.pos
						player:move(orb_pos)
					else
						orb_pos = mousePos
					end
				end
			else
				orb_pos = mousePos
			end
		else
			orb_pos = mousePos
		end
	end
end

local alternator = 12

local onTick = function()
	eLogic()
	rLogic()

	if orb.core.is_mode_active(OrbwalkingMode.Combo) or orb.core.is_mode_active(OrbwalkingMode.Harass) then
		for target in ts.get_targets() do
			if target then
				if target:dist() < SpellE.range then
					local dmg = damage.spell(player, target, SpellSlot.Q) + damage.autoattack(player, target, true) * 2
					local target_health = target:totalHealth() + target:totalShield()

					if dmg > target_health then
						return
					end

					if alternator <= draven_menu.catch_strength:get() then
						alternator = 12
						catchAxe()
					else
						alternator = alternator - 1
					end
				end
			end
		end
	end
	if orb.core.is_mode_active(OrbwalkingMode.Laneclear) or orb.core.is_mode_active(OrbwalkingMode.LastHit) then
		if alternator <= draven_menu.catch_strength:get() then
			alternator = 12
			catchAxe()
		else
			alternator = alternator - 1
		end
	end
end
cb.add(cb.tick, onTick)

local onDraw = function()
	if draven_menu.drawings:get() then
		local orb_pos = mousePos

		if #Axes <= 0 then
			orb_pos = mousePos
		else
			local axe = Axes[1]

			if axe then
				if axe.pos:dist(player) >= 100 then
					if axe.pos:dist(mousePos) >= 600 then
						orb_pos = mousePos
					else
						local is_under_turret = false

						if player.pos:isUnderEnemyTurret() then
							is_under_turret = true
						end
						if not is_under_turret then
							orb_pos = axe.pos
						else
							orb_pos = mousePos
						end
					end
				else
					orb_pos = mousePos
				end
			else
				orb_pos = mousePos
			end
		end

		graphics.draw_circle(orb_pos, 100, -1, 0x7fffffff)
		
		if draven_menu.show_range:get() then
			graphics.draw_circle(mousePos, 600, -1, 0x7fffffff)
		end
	end
end
cb.add(cb.draw_world, onDraw)

local onLoad = function()
	print("god complex is here xd")

	chat.print("god complex is here xd")
end
cb.add(cb.load, onLoad)
