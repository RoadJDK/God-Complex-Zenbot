Version = "1.0"
orb = module.internal('orb')
ts = module.internal('TS')
pred = module.internal('pred')
damage = module.internal('damage')

local authenticated = false

zed_menu = menu("menu", "God Complex", "\xef\x9b\x9e")
zed_menu:header("quote"," \"The unseen blade is the deadliest\"")

SpellQ = {
	range = 875,
	width = 100,
	delay = 0.25,
	speed = 1700,
	collision = {
		minion = false,
		walls = true,
		terrain = false
	}
}

SpellW = {
	range = 650,
	width = 290,
	delay = 0,
	speed = 2500,
	collision = {
		minion = false,
		walls = true,
		terrain = false
	}
}

SpellE = {
	width = 290,
	delay = 0
}

SpellR = {
	range = 625,
	delay = 0
}

Shadows = {}

local getDamageNoR = function(target)
    local spell_dmg = 0
    local q_multiplier = 1

    if player:spellState(SpellSlot.W) == SpellState.Ready then
        q_multiplier = q_multiplier + 1
    end

    spell_dmg = spell_dmg + damage.spell(player, target, SpellSlot.Q) * q_multiplier
    spell_dmg = spell_dmg + damage.spell(player, target, SpellSlot.E)

    spell_dmg = spell_dmg + damage.autoattack(player, target, true)

    return spell_dmg
end

local getDamage = function(target)
    local spell_dmg = 0
    local q_multiplier = 1
    local r_active = false

    for i = 0, player.buffManager.count - 1 do
        local buff = player.buffManager:get(i)
        if buff.valid then
            if buff.name == "ZedR2" then
                r_active = true
            end
        end
    end

    if player:spellState(SpellSlot.W) == SpellState.Ready then
        q_multiplier = q_multiplier + 1
    end

    if player:spellState(SpellSlot.R) == SpellState.Ready then
        q_multiplier = q_multiplier + 1
    end
    
    local q_dmg = damage.spell(player, target, SpellSlot.Q) * q_multiplier
    local e_dmg = damage.spell(player, target, SpellSlot.E)
    local passive_dmg = damage.autoattack(player, target, true)

    spell_dmg = spell_dmg + damage.spell(player, target, SpellSlot.Q) * q_multiplier
    spell_dmg = spell_dmg + damage.spell(player, target, SpellSlot.E)

    spell_dmg = spell_dmg + damage.calc(player, target, { physicalDamage = player.totalAttackDamage * 0.65, appliesOnHitDamage = false })
    
    spell_dmg = spell_dmg + (q_dmg * 0.25) + (e_dmg * 0.25) + (passive_dmg * 0.25)

    spell_dmg = spell_dmg + damage.autoattack(player, target, true)

    return spell_dmg
end

local removeShadow = function(shadow)
    for _, e in ipairs(Shadows) do
		if e == shadow then
			table.remove(Shadows, 1)
		end
	end
end

local onCreate = function(object)
    if object.valid and object.name == "Shadow" then
        table.insert(Shadows, object)

        local r_active = false

        for i = 0, player.buffManager.count - 1 do
            local buff = player.buffManager:get(i)
            if buff.valid then
                if buff.name == "ZedR2" then
                    r_active = true
                end
            end
        end

        if r_active then
            cb.delay_action(removeShadow, 9.2, { object })
        else
            cb.delay_action(removeShadow, 5.5, { object })
        end

    end
end
cb.add(cb.create_object, onCreate)

local onTick = function()
    for i, shadow in pairs(Shadows) do
        if shadow and shadow.valid then
            if shadow.isDashing then
			    table.remove(Shadows, i)
            end
            if orb.core.is_mode_active(OrbwalkingMode.Combo) then
                for target in objManager.iheroes do
                    if target and target.isEnemy and not target.isDead then
                        if target:dist(shadow) < 290 then
                            player:castSpell('self', SpellSlot.E)
                        end
                    end
                end
            end
        end
    end
    
    if orb.core.is_mode_active(OrbwalkingMode.Combo) then
        for target in ts.get_targets() do
            if target and target:dist() < 1250 then
                target_health = target:totalShield() + target:totalHealth()

                if getDamageNoR(target) > target_health then
                    print("combo1")
                    if target:dist() > 310 and target:dist() < 950 then
                        if player:spellSlot(SpellSlot.W).name == "ZedW" then
                            player:castSpell('pos', SpellSlot.W, target.pos)
                            cb.delay_action(function() player:castSpell('self', SpellSlot.W) end, 0.1, {})
                        end
                    end

                    if target:dist() < 290 then
                        player:castSpell('self', SpellSlot.E)
                    end

                    if target:dist() < SpellQ.range then
                        local pred = pred.linear.get_prediction(SpellQ, target)
                        if pred and #pred.collisionObjects == 0 then
                            local path_pred = pred.endPos:extend(target.path.endPos, 300)
                            player:castSpell('pos', SpellSlot.Q, path_pred)
                        end
                    end
                    return
                end

                if getDamage(target) > target_health then
                    print("combo2")
                    local r_active = false
        
                    for i = 0, player.buffManager.count - 1 do
                        local buff = player.buffManager:get(i)
                        if buff.valid then
                            if buff.name == "ZedR2" then
                                r_active = true
                            end
                        end
                    end

                    if player:spellSlot(SpellSlot.W).name == "ZedW2" then
                        if target:dist() < 625 and not r_active then
                            player:castSpell('obj', SpellSlot.R, target)
                        else
                            for i, shadow in pairs(Shadows) do
                                if shadow and shadow.valid then
                                    if shadow:dist(target) < 625 and not r_active then
                                        player:castSpell('self', SpellSlot.W)
                                    end
                                end
                                if not r_active then
                                    player:castSpell('obj', SpellSlot.R, target)
                                end
                            end
                        end
                    else
                        if player:spellSlot(SpellSlot.W).name == "ZedW" then
                            if target:dist() < 625 then
                                player:castSpell('pos', SpellSlot.W, player.pos:extend(target.pos, 200))
                                if not r_active then
                                    player:castSpell('obj', SpellSlot.R, target)
                                end
                            else
                                player:castSpell('pos', SpellSlot.W, target.pos)
                                if not r_active then
                                    player:castSpell('obj', SpellSlot.R, target)
                                end
                            end
                        end
                    end

                    local pred = pred.linear.get_prediction(SpellQ, target)
                    if pred and #pred.collisionObjects == 0 then
                        local path_pred = pred.endPos:extend(target.path.endPos, 300)
                        player:castSpell('pos', SpellSlot.Q, path_pred)
                    end
                    return
                end

                if target:dist() < 290 then
                    player:castSpell('self', SpellSlot.E)
                end

                local pred = pred.linear.get_prediction(SpellQ, target)
                if pred and #pred.collisionObjects == 0 then
                    local path_pred = pred.endPos:extend(target.path.endPos, 300)
                    player:castSpell('pos', SpellSlot.Q, path_pred)
                end
            end
        end
    end
end
cb.add(cb.tick, onTick)

local onDmgDraw = function()
    for target in objManager.iheroes do
        if target and target.isEnemy and not target.isDead then
            local r_active = false

            for i = 0, player.buffManager.count - 1 do
                local buff = player.buffManager:get(i)
                if buff.valid then
                    if buff.name == "ZedR2" then
                        r_active = true
                    end
                end
            end

            if player:spellState(SpellSlot.R) == SpellState.Ready and not r_active then
                local damage = getDamage(target)
                graphics.draw_damage(target, damage, 0x7f7f007f)
            else
                local damage = getDamage(target)
                graphics.draw_damage(target, damage, 0x7f7f007f)
            end
        end
    end
end
cb.add(cb.draw2, onDmgDraw)

local onDraw = function()
    for i, shadow in pairs(Shadows) do
        if shadow and shadow.valid then
            graphics.draw_circle(shadow.pos, SpellE.width, -1, 0x7fffffff)
        end
    end
end
cb.add(cb.draw_world, onDraw)