Version = "1.0"
orb = module.internal('orb')
ts = module.internal('TS')
pred = module.internal('pred')
damage = module.internal('damage')

mymenu = menu("god_complex", "God Complex")
mymenu:header("god_complex_title",":)")

local onTick = function()
    print("This ticks after Orbwalker does.")
end
cb.add(cb.tick, onTick)

local onLoad = function()
	print("god complex is here xd")

	chat.print("god complex is here xd")
end
cb.add(cb.load, onLoad)