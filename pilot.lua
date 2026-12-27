local perh = {
    front_speed = peripheral.wrap("Create_RotationSpeedController_11") or error(),
    back_speed = peripheral.wrap("Create_RotationSpeedController_12") or error(),
    redstone_bridge = peripheral.wrap("redstone_link_bridge_6") or error(),
    hud = peripheral.wrap("hud_glasses_7") or error()
}

local params = {
    level = 0
}

local function update_hud(param)
    perh.hud.clear()
    perh.hud.setCursorPos(1, 1)
    perh.hud.write(param)
end

local function receive_redstone()
    local a = perh.redstone_bridge.getLinkSignal("minecraft:red_wool", "minecraft:red_wool")
    local b = perh.redstone_bridge.getLinkSignal("minecraft:green_wool", "minecraft:green_wool")
    return { a = a, b = b }
end

local function update_speed(name, value, reverse)
    local current = math.abs(perh[name].getTargetSpeed())
    current = current + value
    if current > 256 then
        current = 256
    elseif current < 0 then
        current = 0
    end
    if reverse then
        current = current * -1
    end
    perh[name].setTargetSpeed(current)
end

perh.front_speed.setTargetSpeed(1)
perh.back_speed.setTargetSpeed(-1)

while true do
    local signal = receive_redstone()
    if signal.a ~= 0 then
        params.level = params.level + 1
        update_speed("front_speed", 16, true)
        update_speed("back_speed", 16, true)
    end
    if signal.b ~= 0 then
        params.level = params.level - 1
        update_speed("front_speed", -16, true)
        update_speed("back_speed", -16, true)
    end
    update_hud(params.level)
    sleep(0.02)
end
