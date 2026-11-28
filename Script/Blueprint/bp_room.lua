---@class bp_room_C:AActor
---@field RightWall UStaticMeshComponent
---@field Roof UStaticMeshComponent
---@field DoorTop UStaticMeshComponent
---@field FrontWallRight UStaticMeshComponent
---@field FrontWallLeft UStaticMeshComponent
---@field LeftWall UStaticMeshComponent
---@field BackWall UStaticMeshComponent
---@field Floor UStaticMeshComponent
---@field DefaultSceneRoot USceneComponent
--Edit Below--
---@type bp_room_C
local bp_room = {}
 
--[[
function bp_room:ReceiveBeginPlay()
    bp_room.SuperClass.ReceiveBeginPlay(self)
end
--]]

--[[
function bp_room:ReceiveTick(DeltaTime)
    bp_room.SuperClass.ReceiveTick(self, DeltaTime)
end
--]]

--[[
function bp_room:ReceiveEndPlay()
    bp_room.SuperClass.ReceiveEndPlay(self) 
end
--]]

--[[
function bp_room:GetReplicatedProperties()
    return
end
--]]

--[[
function bp_room:GetAvailableServerRPCs()
    return
end
--]]

return bp_room