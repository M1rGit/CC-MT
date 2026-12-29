---@diagnostic disable: undefined-global

-- local perh = {
--     front = peripheral.wrap("Create_RotationSpeedController_0") or error("C_RSC_0"),
--     back = peripheral.wrap("Create_RotationSpeedController_2") or error("C_RSP_2"),
--     bridge = peripheral.find("redstone_link_bridge") or error("RLB"),
--     hud = peripheral.find("hud_glasses") or error("HG"),
--     monitor = peripheral.find("monitor") or error("MTR"),
--     gimbal = peripheral.find("gimbal_sensor") or error("GBS"),
--     geo = peripheral.find("geo_scanner") or error("GS")
-- }

local perh = {
    front = peripheral.wrap("Create_RotationSpeedController_11") or error("C_RSC_0"),
    back = peripheral.wrap("Create_RotationSpeedController_12") or error("C_RSP_2"),
    bridge = peripheral.find("redstone_link_bridge") or error("RLB"),
    hud = peripheral.find("hud_glasses") or error("HG"),
    monitor = peripheral.find("monitor") or error("MTR"),
    gimbal = peripheral.find("gimbal_sensor") or error("GBS"),
    geo = peripheral.find("geo_scanner") or error("GS")
}

local params = {
    step = 8,
    front_speed = {
        default = -1,
        mod = -1,
        current = -1
    },
    back_speed = {
        default = -244,
        mod = -1,
        current = -1,
    },
    active_stability = {
        enabled = false,
        default = 1,
        current = 1,
        reverse = false,
        threshold = 5,
        step = 0.01
    }
}

-- SOUNDS

local sounds = {
    basepath = "sounds/",
    names = {
        AI_engine_up = "AI_engine_up"
    }

}

local function play_sound(name, speaker)
    local decoder = dfpwm.make_decoder()
    for chunk in io.lines("data/example.dfpwm", 16 * 1024) do
        local buffer = decoder(chunk)

        while not speaker.playAudio(buffer) do
            os.pullEvent("speaker_audio_empty")
        end
    end
end

-- UTILITY

local function restore_nils(signals)
    local tbl = signals
    for i, ii in pairs(signals) do
        if ii == 0 then
            tbl[i] = nil
        end
    end
    return tbl
end

local function receive_redstone_signals()
    local signals = {
        space = perh.bridge.getLinkSignal("minecraft:red_wool", "minecraft:red_wool"),
        c = perh.bridge.getLinkSignal("minecraft:green_wool", "minecraft:green_wool")
    }
    signals = restore_nils(signals)
    return signals
end

-- FLIGHT LEVEL

local function set_sc_speed(obj, value)
    perh[obj].setTargetSpeed(value)
end

local function get_sc_speed(obj)
    return math.abs(perh[obj].getTargetSpeed())
end

local function update_speed(direction)
    if direction == "up" then
        params.front_speed.current = params.front_speed.current + params.step
        params.back_speed.current = params.back_speed.current + params.step
    end
    if direction == "down" then
        params.front_speed.current = params.front_speed.current - params.step
        params.back_speed.current = params.back_speed.current - params.step
    end
end

local function normalize_speed()
    if params.front_speed.current > 256 then
        params.front_speed.current = 256
    end
    if params.front_speed.current < 1 then
        params.front_speed.current = 1
    end
    if params.back_speed.current > 256 then
        params.back_speed.current = 256
    end
    if params.back_speed.current < 1 then
        params.back_speed.current = 1
    end
end

local function update_sc_speed()
    set_sc_speed("front", params.front_speed.current * params.front_speed.mod)
    set_sc_speed("back", params.back_speed.current * params.back_speed.mod)
end

-- STABILITATION

local function get_degree()
    local angles = perh.gimbal.getAnglesRad()
    return math.floor(angles[2] * 180 / math.pi) -- z
end                                              -- z > nose up, z < nose down

local function calculate_k(degree)
    if degree > params.active_stability.threshold then
        params.active_stability.current = params.active_stability.current - params.active_stability.step
    elseif degree < -(params.active_stability.threshold) then
        params.active_stability.current = params.active_stability.current + params.active_stability.step
    end
end -- nose is central of calc

local function apply_k()
    if params.active_stability.current < 1 then
        local k = 1 / params.active_stability.current
        params.front_speed.current = params.back_speed.current * k
    elseif params.active_stability.current > 1 then
        local k = params.active_stability.current
        params.back_speed.current = params.front_speed.current * k
    end
end

-- HUD

local function update_hud()
    perh.hud.clear()
    perh.hud.setCursorPos(1, 1)
    perh.hud.write(params.front_speed.current)
    perh.hud.setCursorPos(1, 2)
    perh.hud.write(params.back_speed.current)
    perh.hud.setCursorPos(1, 4)
    perh.hud.write(params.active_stability.current)
end

-- MAIN

local function update(signals)
    if signals.space then
        update_speed("up")
    end
    if signals.c then
        update_speed("down")
    end
    if params.active_stability.enabled then
        local degree = get_degree()
        calculate_k(degree)
        apply_k()
    end
    normalize_speed()
    update_sc_speed()
end

while true do
    local signals = receive_redstone_signals()
    update(signals)
    update_hud()
    sleep(0.02)
end
