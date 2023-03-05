Version = "1.0"
orb = module.internal('orb')
ts = module.internal('TS')
pred = module.internal('pred')
damage = module.internal('damage')

local authenticated = false

twitch_menu = menu("menu", "God Complex", "\xef\x9b\x9e")
twitch_menu:header("quote"," \"It'll only hurt 'til you die\"")
twitch_menu:header("title", "Unbind your W Key And Use The Semi Key")
twitch_menu:boolean("drawings", " - Drawings Enabled", true, "\xef\x95\xa8")
twitch_menu:keybind("w_keybind", " - Semi W Key", 'W', nil, false, "\xef\x83\xa7")
twitch_menu:boolean("w_combo", " - Use W In Combo", false)

SpellW = {
    range = 900,
    radius = 200,
    delay = 0.5,
    speed = 1400,
    aoe = true,
    collision = {
        hero = false,
        minion = false,
        walls = true
    }
}

SpellE = {
    range = 1200,
    delay = 0.25,
}

local onDraw = function()
    if not authenticated then
        return
    end

    for target in objManager.iheroes do
        if target.isEnemy and not target.isDead then
          graphics.draw_damage(target, damage.spell(player, target, SpellSlot.E), 0x7f007f7f, 0xffffffff)
        end
      end
end
cb.add(cb.draw2, onDraw)

local onTick = function()
    if player.isDead or not authenticated then
        return
    end

    if twitch_menu.w_keybind:get() and player:spellState(SpellSlot.W) == SpellState.Ready then
		if (orb.core.is_mode_active(OrbwalkingMode.Combo)) then
			local target = orb.core.get_target()

			if target then
				local pred = pred.circular.get_prediction(SpellW, target)
                if pred and #pred.collisionObjects == 0 then
                    local path_pred = pred.endPos:extend(target.path.endPos, 300)
                    player:castSpell('pos', SpellSlot.W, target.pos)
                end
			else
				for target in ts.get_targets() do
					if target:dist() < SpellW.range and player:spellState(SpellSlot.R) == SpellState.Ready then
						local pred = pred.circular.get_prediction(SpellW, target)
                        if pred and #pred.collisionObjects == 0 then
                            local path_pred = pred.endPos:extend(target.path.endPos, 300)
                            player:castSpell('pos', SpellSlot.W, target.pos)
                        end
					end
				end
			end
        else
			if not keyboard.isKeyDown(0x11) then
				player:castSpell('pos', SpellSlot.W, mousePos)
			end
		end
	end

    if twitch_menu.w_combo:get() then
        if orb.core.can_spell_after_attack(0.25, true) then
            if (orb.core.is_mode_active(OrbwalkingMode.Combo)) then
                local target = orb.core.get_target()
    
                if target then
                    local pred = pred.linear.get_prediction(SpellW, target)
                    if pred then
                        player:castSpell('pos', SpellSlot.W, pred.endPos)
                    end
                else
                    for target in ts.get_targets() do
                        if target:dist() < SpellW.range and player:spellState(SpellSlot.W) == SpellState.Ready then
                            local pred = pred.circular.get_prediction(SpellW, target)
                            if pred and #pred.collisionObjects == 0 then
                                local path_pred = pred.endPos:extend(target.path.endPos, 300)
                                player:castSpell('pos', SpellSlot.W, path_pred)
                            end
                        end
                    end
                end
            end
        end
    end

    local killable_targets = {}

    if orb.core.is_mode_active(OrbwalkingMode.Combo) or orb.core.is_mode_active(OrbwalkingMode.Harass) then
        local enemy_box = box(objManager.iheroes).where("x => x.team == TEAM_ENEMY")

        local sorted_enemies = enemy_box
            .apply("x => { dist = x:dist(), object = x}")
            .where("x => x.dist < 1200")
            .order("x, y => x.dist < y.dist")

        if sorted_enemies.count == 1 then
            local target = sorted_enemies.first().object
            
            if not target.isDead and target:dist() < SpellE.range then
                local predicted_health = damage.predict(target, 0.25)
                local target_health = predicted_health + target:totalShield()
                local dmg = damage.spell(player, target, SpellSlot.E)
        
                if dmg > target_health then
                    if player:isInAutoAttackRange(target, 0) then
                        if orb.core.can_spell_after_attack(0.25, true) then
                            player:castSpell('obj', SpellSlot.E, target)
                        end
                    else
                        player:castSpell('obj', SpellSlot.E, target)
                    end
                end
            end
        else
            sorted_enemies.for_each(function(x)
                local target = x.object
                
                local predicted_health = damage.predict(target, 0.25)
                local target_health = predicted_health + target:totalShield()
                local dmg = damage.spell(player, target, SpellSlot.E)
        
                if not target.isDead and dmg > target_health then
                    table.insert(killable_targets, target)
                end
            end)
            
            if #killable_targets >= 2 then
                sorted_enemies = enemy_box
                    .apply("x => { dist = x:dist(), object = x}")
                    .where("x => x.dist < 1200")
                    .order("x, y => x.dist > y.dist")

                local target = sorted_enemies.first().object

                if not target.isDead then
                    if player:isInAutoAttackRange(target, 0) then
                        if orb.core.can_spell_after_attack(0.25, true) then
                            player:castSpell('obj', SpellSlot.E, target)
                        end
                    else
                        player:castSpell('obj', SpellSlot.E, target)
                    end
                end
            else
                if #killable_targets == 1 then
                    local target = killable_targets[1]
                    local execute_range = 850

                    for i = 0, player.buffManager.count - 1 do
                        local buff = player.buffManager:get(i)
    
                        if buff.valid then
                            if buff.name == "TwitchFullAutomatic" then
                                execute_range = 1000
                            end
                        end
                    end

                    if target:dist() > execute_range then
                        if target.name == "Target Dummy" then
                            player:castSpell('obj', SpellSlot.E, target)
                        end
                        if target.path.endPos:dist() > target:dist() then
                            player:castSpell('obj', SpellSlot.E, target)
                        end
                    end
                end
            end
        end
    end
end
cb.add(cb.tick, onTick)

local onLoad = function()
	module.update(header.id, "God Complex Twitch")
    chat.print("God Complex: Authenticating...")
    print("God Complex: Authenticating...")
    
    zenbot.auth()("e151c9a9989b7b4f5ccf", function(authed, time_remaining)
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
