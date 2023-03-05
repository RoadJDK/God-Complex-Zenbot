Version = "1.0"
orb = module.internal('orb')
ts = module.internal('TS')
pred = module.internal('pred')
damage = module.internal('damage')

local authenticated = false

cassio_menu = menu("menu", "God Complex", "\xef\x9b\x9e")
cassio_menu:header("quote"," \"Do Not Tempt A Viper\"")
cassio_menu:header("title","Rebind The Hotkeys To Your Liking")
cassio_menu:keybind("r_keybind", " - Semi R Holding Key", 'T', nil, false, "\xef\x83\xa7")
cassio_menu:keybind("r_flash", " - Semi R Flash Key", 'G', nil, true, "\xef\x83\xa7")
cassio_menu:keybind("toggle_q", " - Toggle Q Farm", 'H', nil, true)
cassio_menu:slider("r_min_enemies", " - Auto R Min Enemies", 2, 1, 5, 1, "\xef\x91\x8b")
cassio_menu:boolean("use_rylais", " - Start Combo with E (Rylai's only)", true)
cassio_menu:boolean("custom_pred", " - Use Custom Prediction", true)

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
    speed = 3000,
    aoe = true,
    collision = {
        hero = false,
        minion = false,
        walls = true
    }
}

SpellE = {
    range = 700,
    delay = 0.125,
    collision = {
        walls = true
    }
}

SpellR = {
    range = 800,
    delay = 0.5,
    angle = 80,
    aoe = true
}

local rLogic = function()
	if cassio_menu.r_keybind:get() and player:spellState(SpellSlot.R) == SpellState.Ready then
		if (orb.core.is_mode_active(OrbwalkingMode.Combo)) then
			local target = orb.core.get_target()

			if target and target:dist() < SpellR.range and player:spellState(SpellSlot.R) == SpellState.Ready then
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
                        
						local pred = pred.conical.get_prediction(SpellR, target)
						if pred then
							player:castSpell('pos', SpellSlot.R, pred.endPos)
						end
					end
				end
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
                    if target:dist() < SpellR.range then
                        local pred = pred.conical.get_prediction(SpellR, target)
						if pred then
							player:castSpell('pos', SpellSlot.R, pred.endPos)
						end
                    else
                        if player:spellState(FlashSlot) == SpellState.Ready then
                            player:castSpell('pos', SpellSlot.R, player.pos:extend(target.pos, 100))
                            player:castSpell('pos', FlashSlot, target)
                        end
                    end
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

        if orb.core.is_mode_active(OrbwalkingMode.Harass) then
            return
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

        if minion.isNeutral then
            if cassio_menu.toggle_q:get() then
                pointList[#pointList + 1] = minion.pos
                if #pointList >= 3 then
                    local center = geometry.mec(pointList)
                    if center.radius <= 200 then
                        player:castSpell("pos", SpellSlot.Q, center.center)
                    end
                else
                    local pred = pred.circular.get_prediction(SpellQ, minion)
                    if pred then
                        player:castSpell('pos', SpellSlot.Q, pred.endPos)
                    end
                end
                if minion:dist() < SpellE.range then
                    for i = 0, minion.buffManager.count - 1 do
                        local buff = minion.buffManager:get(i)
    
                        if buff.valid then
                            if buff.name == "cassiopeiaqdebuff" or buff.name == "cassiopeiawpoison" or buff.name == "twitchdeadlyvenom" or buff.name == "poisontrailtarget" or buff.name == "ToxicShotParticle" then
                                player:castSpell('obj', SpellSlot.E, minion)
                            end
                        end
                    end
                end
            end
        end
    end
end

local onTick = function()
    if not authenticated then
        return
    end
    
    rLogic()
    flashRLogic()

    if orb.core.is_mode_active(OrbwalkingMode.LastHit) or orb.core.is_mode_active(OrbwalkingMode.LaneClear) or orb.core.is_mode_active(OrbwalkingMode.Harass) then
        farm()
    end

    --auto R
    if orb.core.is_mode_active(OrbwalkingMode.Combo) then
        local facing_enemies = 0
        for champion in objManager.heroes{ exclude_team = player.team, dist = 825, valid_target = true } do
            if champion:isFacing(player.pos) then
                facing_enemies = facing_enemies + 1
            end
        end
        
        if facing_enemies >= cassio_menu.r_min_enemies:get() then
            local target = orb.core.get_target()
            if target then
                local pred = pred.conical.get_prediction(SpellR, target)
                if pred then
                    player:castSpell('pos', SpellSlot.R, pred.endPos)
                end
            end
        end
    end
    --combo
    if orb.core.is_mode_active(OrbwalkingMode.Combo) or orb.core.is_mode_active(OrbwalkingMode.Harass) then
        local target = orb.core.get_target()
        if not target then
            for targets in ts.get_targets() do
                target = targets
            end
        end

        if target then
            if target:dist() < SpellE.range then
                for i = 0, target.buffManager.count - 1 do
                    local buff = target.buffManager:get(i)
                    local rylais = player:findItem(3116)
                    
                    if buff.valid then
                        if buff.name == "cassiopeiaqdebuff" or buff.name == "cassiopeiawpoison" or buff.name == "twitchdeadlyvenom" or buff.name == "poisontrailtarget" or buff.name == "ToxicShotParticle" then
                            player:castSpell('obj', SpellSlot.E, target)
                        end
                    else
                        if rylais and cassio_menu.use_rylais:get() then
                            player:castSpell('obj', SpellSlot.E, target)
                        end
                    end
                end
            end

            if orb.core.is_mode_active(OrbwalkingMode.Combo) then
                if target:dist() < SpellW.range then
                    if cassio_menu.custom_pred:get() then
                        if target.isMoving then
                            local pred = pred.circular.get_prediction(SpellW, target)
                            if pred and #pred.collisionObjects == 0 then
                                local path_pred = pred.endPos:extend(target.path.endPos, 300)
                                player:castSpell('pos', SpellSlot.W, path_pred)
                            end
                        else
                            local pred = pred.circular.get_prediction(SpellW, target)
                            if pred and #pred.collisionObjects == 0 then
                                local path_pred = pred.endPos:extend(target.path.endPos, 300)
                                player:castSpell('pos', SpellSlot.W, target.pos)
                            end
                        end
                    else
                        local pred = pred.circular.get_prediction(SpellW, target)
                        if pred and #pred.collisionObjects == 0 then
                            player:castSpell('pos', SpellSlot.W, pred.endPos)
                        end
                    end
                end
            end

            if target:dist() < SpellQ.range then
                if cassio_menu.custom_pred:get() then
                    if target.isMoving then
                        local pred = pred.circular.get_prediction(SpellQ, target)
                        if pred then
                            local path_pred = pred.endPos:extend(target.path.endPos, 200)
                            player:castSpell('pos', SpellSlot.Q, path_pred)
                        end
                    else
                        player:castSpell('pos', SpellSlot.Q, target.pos)
                    end
                else
                    local pred = pred.circular.get_prediction(SpellQ, target)
                    if pred then
                        player:castSpell('pos', SpellSlot.Q, pred.endPos)
                    end
                end
            end
        end
    end
end
cb.add(cb.tick, onTick)

local onLoad = function()
	module.update(header.id, "God Complex Cassio")
    chat.print("God Complex: Authenticating...")
    print("God Complex: Authenticating...")

    zenbot.auth()("92bd809a13e9786fa8e5", function(authed, time_remaining)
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
