local resources = {
    'hex_1_hud', 'hex_2_hud', 'hex_4_hud', 'hex_final_hud', 'hex_finalhud_v2',
    'hex_future_hud', 'hex_genesis_hud', 'hex_hud_prem'
}

local function show(data, resource)
    exports[resource]:Notify(data.title, data.message, data.type, data.duration)
end

for _, resource in ipairs(resources) do
    CarplayBridge.notifications[resource] = { resource = resource, show = show }
end
