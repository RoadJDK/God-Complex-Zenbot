Version = "1.0"
orb = module.internal('orb')
ts = module.internal('TS')
pred = module.internal('pred')
damage = module.internal('damage')

local authenticated = false

draven_menu = menu("menu", "God Complex", "\xef\x9b\x9e")
draven_menu:header("quote"," \"Got axes, need victims\"")
draven_menu:header("title", "Unbind your E+R Key And Use The Semi Keys")
draven_menu:boolean("drawings", " - Drawings Enabled", true, "\xef\x95\xa8")
draven_menu:boolean("show_range", "   ^ Show Catch Range Too", false, "\xef\x95\xa8")
draven_menu:keybind("e_keybind", " - Semi E Key", 'E', nil, false, "\xef\x83\xa7")
draven_menu:keybind("r_keybind", " - Semi R Key", 'R', nil, false, "\xef\x83\xa7")
draven_menu:slider("catch_strength", " - Axe Catch Strength", 6, 1, 12, 1, "\xef\x91\x8b")
draven_menu:boolean("custom_pred", " - Use Custom Prediction", true)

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
    if not authenticated then
        return
    end

	if string.find(object.name, "Q_reticle_self") then
		table.insert(Axes, object)
	end
end
cb.add(cb.create_object, createObject)

local deleteObject = function(object)
    if not authenticated then
        return
    end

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
    if not authenticated then
        return
    end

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
    if not authenticated then
        return
    end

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
	module.update(header.id, "God Complex Cassio")
    chat.print("God Complex: Authenticating...")
    print("God Complex: Authenticating...")

    zenbot.auth()("fe4050178c72c04796f2", function(authed, time_remaining)
        if (authed) then
            local d = math.floor(time_remaining / (3600*24))
            local h = math.floor(time_remaining % (3600*24) / 3600)
            local m = math.floor(time_remaining % 3600 / 60)
            local s = time_remaining % 60
			
			authenticated = true
			print("Welcome to God Complex!")
			chat.print("Welcome to God Complex!")
			print("Time Left: ".. d .. "d:" .. h .. "h:" .. m .. "m:" .. s .. "s")
        else
            print("No Valid Key Found In The Clipboard...")
        end
    end)
end
cb.add(cb.load, onLoad)
