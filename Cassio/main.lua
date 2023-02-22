Version = "1.0"
orb = module.internal('orb')
ts = module.internal('TS')
pred = module.internal('pred')
damage = module.internal('damage')

cassio_menu = menu("menu", "God Complex")
cassio_menu:header("title","unbind r ingame ;)")
cassio_menu:keybind("r_keybind", "r hold key", 'R', nil, false)
cassio_menu:keybind("r_flash", "r flash key", 'T', nil, true)
cassio_menu:keybind("toggle_q", "toggle q farm", nil, nil, true)

local FlashSlot = nil
if player:spellSlot(4).name == "SummonerFlash" then
    FlashSlot = 4
elseif player:spellSlot(5).name == "SummonerFlash" then
    FlashSlot = 5
end

SpellQ = {
    range = 850,
    radius = 200,
    delay = 0.25,
    aoe = true
}

SpellW = {
    range = 600,
    radius = 200,
    delay = 0.25,
    speed = 3000
}

SpellE = {
    range = 700,
    delay = 0.125
}

SpellR = {
    range = 825,
    delay = 0.5,
    angle = 80
}

local rLogic = function()
	if cassio_menu.r_keybind:get() and player:spellState(SpellSlot.R) == SpellState.Ready then
		if (orb.core.is_mode_active(OrbwalkingMode.Combo)) then
			local target = orb.core.get_target()

			if target then
                if not target:isFacing(player.pos) then
                    return
                end

				local pred = pred.conical.get_prediction(SpellR, target)
				if pred then
					player:castSpell('pos', SpellSlot.R, pred.endPos)
				end
			else
				for target in ts.get_targets() do
					if target:dist() < SpellR.range and player:spellState(SpellSlot.R) == SpellState.Ready then
                        if not target:isFacing(player.pos) then
                            return
                        end
                        
						local pred = pred.conical.get_prediction(SpellE, target)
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

local flashRLogic = function()
	if cassio_menu.r_flash:get() then
        player:move(mousePos)
		for target in ts.get_targets() do
            if target:dist() < SpellR.range + 400 and player:spellState(SpellSlot.R) == SpellState.Ready then
                if not target:isFacing(player.pos) then
                    return
                end
                
                if pred then
                    player:castSpell('pos', SpellSlot.R, player.pos:extend(target.pos, 100))
                    player:castSpell('pos', FlashSlot, target)
                end
            end
        end
	end
end

local farm = function()
    local pointList = {}
    for minion in objManager.minions{ exclude_team = player.team, dist = 700, valid_target = true } do
        local dmg = damage.spell(player, minion, SpellSlot.E)
            
        if damage.predict(minion, 0.24) < dmg then
            player:castSpell('obj', SpellSlot.E, minion)
        end

        if cassio_menu.toggle_q:get() then
            pointList[#pointList + 1] = minion.pos
            if #pointList >= 3 then
                local center = geometry.mec(pointList)
                if center.radius <= 200 then
                    player:castSpell("pos", SpellSlot.Q, center.center)
                end
            end
        end
    end
end

local onTick = function()
    rLogic()
    flashRLogic()

    if orb.core.is_mode_active(OrbwalkingMode.LastHit) or orb.core.is_mode_active(OrbwalkingMode.LaneClear) then
        farm()
    end

    if orb.core.is_mode_active(OrbwalkingMode.Combo) then
        for target in ts.get_targets() do
			if target then
                for i = 0, target.buffManager.count - 1 do
                    local buff = target.buffManager:get(i)

                    if buff.valid then
                        if buff.name == "cassiopeiaqdebuff" then
                            player:castSpell('obj', SpellSlot.E, target)
                        end
                    end
                end

				if target:dist() < SpellQ.range then
                    local pred = pred.circular.get_prediction(SpellQ, target)
                    if pred then
                        player:castSpell('pos', SpellSlot.Q, pred.endPos)
                    end
                end

                if target:dist() < SpellW.range then
                    local pred = pred.conical.get_prediction(SpellW, target)
                    if pred then
                        player:castSpell('pos', SpellSlot.W, pred.endPos)
                    end
                end
            end
        end
    end
end
cb.add(cb.tick, onTick)


local onLoad = function()
	print("god complex is here xd")

	chat.print("god complex is here xd")
end
cb.add(cb.load, onLoad)