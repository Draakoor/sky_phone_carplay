-- Vehicle-local parking guides, projected by the active game camera itself.
-- This estimates the swept path on the vehicle's ground plane, not obstacles.
CarplayCamera = {}

function CarplayCamera.path(steering, minimum, maximum)
    local length = math.max(1.0, maximum.y - minimum.y)
    local wheelbase = math.max(1.0, length * 0.6)
    local halfWidth = math.max(0.35, (maximum.x - minimum.x) / 2)
    local overhang = length * 0.2
    local axleY = minimum.y + overhang
    local curvature = math.tan(math.rad(math.max(-40, math.min(40, steering)))) / wheelbase
    local function point(distance, side)
        local travel = -distance
        local angle = curvature * travel
        local x = math.abs(curvature) < 0.00001 and 0 or (math.cos(angle) - 1) / curvature
        local y = axleY + (math.abs(curvature) < 0.00001 and travel or math.sin(angle) / curvature)
        return {
            x = x + overhang * math.sin(angle) + side * halfWidth * math.cos(angle),
            y = y - overhang * math.cos(angle) + side * halfWidth * math.sin(angle)
        }
    end
    local segments = {}
    for step = 1, 12 do
        local near, far = 0.45 + (step - 1) * 0.4, 0.45 + step * 0.4
        local color = step <= 3 and { 255, 86, 92 } or step <= 7 and { 255, 205, 75 } or { 83, 229, 143 }
        for _, side in ipairs({ -1, 1 }) do
            segments[#segments + 1] = { a = point(near, side), b = point(far, side), color = color }
        end
        if step == 1 or step == 4 or step == 8 then
            segments[#segments + 1] = { a = point(near, -1), b = point(near, 1), color = color }
        end
    end
    return segments
end

function CarplayCamera.draw(vehicle, segments)
    local z = -GetEntityHeightAboveGround(vehicle) + 0.06
    for _, segment in ipairs(segments) do
        local a, b, color = segment.a, segment.b, segment.color
        local dx, dy = b.x - a.x, b.y - a.y
        local length = math.sqrt(dx * dx + dy * dy)
        local nx, ny = -dy / length * 0.035, dx / length * 0.035
        local p = GetOffsetFromEntityInWorldCoords(vehicle, a.x + nx, a.y + ny, z)
        local q = GetOffsetFromEntityInWorldCoords(vehicle, a.x - nx, a.y - ny, z)
        local r = GetOffsetFromEntityInWorldCoords(vehicle, b.x - nx, b.y - ny, z)
        local s = GetOffsetFromEntityInWorldCoords(vehicle, b.x + nx, b.y + ny, z)
        -- Both windings keep the strips visible on sloped ground and modded cars.
        DrawPoly(p.x,p.y,p.z, q.x,q.y,q.z, r.x,r.y,r.z, color[1],color[2],color[3],210)
        DrawPoly(p.x,p.y,p.z, r.x,r.y,r.z, s.x,s.y,s.z, color[1],color[2],color[3],210)
        DrawPoly(r.x,r.y,r.z, q.x,q.y,q.z, p.x,p.y,p.z, color[1],color[2],color[3],210)
        DrawPoly(s.x,s.y,s.z, r.x,r.y,r.z, p.x,p.y,p.z, color[1],color[2],color[3],210)
    end
end
