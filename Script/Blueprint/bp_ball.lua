---@class bp_ball_C:AActor
---@field Sphere UStaticMeshComponent
---@field DefaultSceneRoot USceneComponent
--Edit Below--
local UGCLog = UGCGameSystem.UGCRequire("Script.Common.UGCLog")
---@type bp_ball_C
local bp_ball = {}

-- 1 表示强制 LOD0；0 表示自动选择。用于排查远处小球消失。
bp_ball.ForcedLOD = 1
-- 只扩大渲染包围盒，不改变球的实际尺寸或碰撞。
bp_ball.VisibilityBoundsScale = 2

local warnedMethods = {}
local function callRenderingMethod(mesh, method, ...)
    if mesh[method] then
        mesh[method](mesh, ...)
    elseif not warnedMethods[method] then
        warnedMethods[method] = true
        UGCLog.Log("[Ball] Rendering method unavailable:", method)
    end
end

function bp_ball:ConfigureVisibility()
    local mesh = self.Sphere
    if not UGCObjectUtility.IsObjectValid(mesh) then
        UGCLog.LogError("[Ball] Missing Sphere component")
        return
    end
    -- 0 = 不按最大距离剔除；第二个参数为本编辑器的 EnableIncrease。
    callRenderingMethod(mesh, "SetCullDistance", 0, true)
    callRenderingMethod(mesh, "SetForcedLodModel", self.ForcedLOD)
    callRenderingMethod(mesh, "SetBoundsScale", self.VisibilityBoundsScale)
end
 
function bp_ball:ReceiveBeginPlay()
    bp_ball.SuperClass.ReceiveBeginPlay(self)
    self:ConfigureVisibility()
end

--[[
function bp_ball:ReceiveTick(DeltaTime)
    bp_ball.SuperClass.ReceiveTick(self, DeltaTime)
end
--]]

--[[
function bp_ball:ReceiveEndPlay()
    bp_ball.SuperClass.ReceiveEndPlay(self) 
end
--]]

--[[
function bp_ball:GetReplicatedProperties()
    return
end
--]]

--[[
function bp_ball:GetAvailableServerRPCs()
    return
end
--]]

return bp_ball
