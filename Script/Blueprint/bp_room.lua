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
local UGCLog = UGCGameSystem.UGCRequire("Script.Common.UGCLog")
---@type bp_room_C
local bp_room = {}

-- 单位为厘米。横向净空 = HorizontalSpacing - Diameter。
-- 这些球是静止的本地装饰，不进行物理模拟或网络复制。
bp_room.SphereSettings = {
    Enabled = true,
    Diameter = 20,
    HorizontalSpacing = 120,
    VerticalSpacing = 60,
    WallPadding = 20,
    AisleWidth = 140, -- 门口沿 Y 轴贯穿房间的无球通道
    MaxCount = 512,
    ClassPath = "Asset/Blueprint/bp_ball.bp_ball_C",
    BaseDiameter = 100, -- bp_ball 的 Sphere 保持 1 倍缩放时的直径
}

-- 当前房间由原始尺寸 100cm 的 Cube 组成，组件直接挂在房间根节点下。
local function cubeBounds(component)
    if not UGCObjectUtility.IsObjectValid(component) then
        return nil
    end
    local transform = UGCActorComponentUtility.GetComponentRelativeTransform(component)
    local location, rotation, scale = UGCMathUtility.BreakTransform(transform)
    local roll, pitch, yaw = UGCMathUtility.BreakRotator(rotation)
    if math.abs(roll) + math.abs(pitch) + math.abs(yaw) > 0.01 then
        return nil -- 墙组件应通过缩放调整尺寸，房间 Actor 本身可以旋转。
    end
    return {
        MinX = location.X - math.abs(scale.X) * 50,
        MaxX = location.X + math.abs(scale.X) * 50,
        MinY = location.Y - math.abs(scale.Y) * 50,
        MaxY = location.Y + math.abs(scale.Y) * 50,
        MinZ = location.Z - math.abs(scale.Z) * 50,
        MaxZ = location.Z + math.abs(scale.Z) * 50,
    }
end

local function centeredAxis(minimum, maximum, spacing)
    local count = math.floor((maximum - minimum) / spacing) + 1
    local start = (minimum + maximum - (count - 1) * spacing) / 2
    return start, count
end

-- 名称不决定方向：从两块墙的实际位置判断哪块在负轴侧。
local function betweenComponents(first, second, axis)
    local low, high = first, second
    local minKey, maxKey = "Min" .. axis, "Max" .. axis
    if first[minKey] + first[maxKey] > second[minKey] + second[maxKey] then
        low, high = second, first
    end
    return low[maxKey], high[minKey]
end

function bp_room:ClearRoomSpheres()
    for _, actor in ipairs(self._RoomSpheres or {}) do
        if UGCObjectUtility.IsObjectValid(actor) then
            UGCActorComponentUtility.DestroyActor(actor)
        end
    end
    self._RoomSpheres = {}
end

function bp_room:GenerateRoomSpheres()
    -- 纯装饰效果由每个客户端本地生成，服务器不生成，不会网络同步出第二份。
    if UGCGameSystem.IsServer() then
        return
    end
    self:ClearRoomSpheres()
    local settings = self.SphereSettings
    if not settings.Enabled then
        return
    end
    if settings.Diameter <= 0 or settings.BaseDiameter <= 0 or settings.HorizontalSpacing <= settings.Diameter
        or settings.VerticalSpacing <= settings.Diameter or settings.WallPadding < 0
        or settings.AisleWidth < 0 or settings.MaxCount < 1 then
        UGCLog.LogError("[Room] Invalid sphere settings; generation skipped")
        return
    end

    local left, right = cubeBounds(self.LeftWall), cubeBounds(self.RightWall)
    local front, back = cubeBounds(self.FrontWallLeft), cubeBounds(self.BackWall)
    local floor, roof = cubeBounds(self.Floor), cubeBounds(self.Roof)
    local door = cubeBounds(self.DoorTop)
    if not (left and right and front and back and floor and roof and door) then
        UGCLog.LogError("[Room] Missing/rotated Cube components; check walls, Floor, Roof and DoorTop")
        return
    end

    local inset = settings.Diameter / 2 + settings.WallPadding
    local minX, maxX = betweenComponents(left, right, "X")
    local minY, maxY = betweenComponents(front, back, "Y")
    local minZ, maxZ = betweenComponents(floor, roof, "Z")
    UGCLog.Log("[Room] Interior bounds cm:",
        {MinX = minX, MaxX = maxX, MinY = minY, MaxY = maxY, MinZ = minZ, MaxZ = maxZ})
    minX, maxX = minX + inset, maxX - inset
    minY, maxY = minY + inset, maxY - inset
    minZ, maxZ = minZ + inset, maxZ - inset
    if minX > maxX or minY > maxY or minZ > maxZ then
        UGCLog.LogError("[Room] Room is too small for these sphere settings")
        return
    end

    local classPath = UGCGameSystem.GetUGCResourcesFullPath(settings.ClassPath)
    local actorClass = UGCObjectUtility.LoadClass(classPath)
    if not UGCObjectUtility.IsObjectValid(actorClass) then
        UGCLog.LogError("[Room] Cannot load ball blueprint:", classPath)
        return
    end

    local roomTransform = UGCActorComponentUtility.GetActorTransform(self)
    local _, roomRotation, roomScale = UGCMathUtility.BreakTransform(roomTransform)
    local factor = settings.Diameter / settings.BaseDiameter
    local sphereScale = {X = math.abs(roomScale.X) * factor,
        Y = math.abs(roomScale.Y) * factor, Z = math.abs(roomScale.Z) * factor}
    local startX, countX = centeredAxis(minX, maxX, settings.HorizontalSpacing)
    local startY, countY = centeredAxis(minY, maxY, settings.HorizontalSpacing)
    local startZ, countZ = centeredAxis(minZ, maxZ, settings.VerticalSpacing)
    local aisleX = (door.MinX + door.MaxX) / 2
    local radius = settings.Diameter / 2
    local count = 0
    for ix = 0, countX - 1 do
        local x = startX + ix * settings.HorizontalSpacing
        -- 整条通道保持空白（同时避让球半径），方便从门口走进房间。
        if settings.AisleWidth == 0 or math.abs(x - aisleX) >= settings.AisleWidth / 2 + radius then
            for iy = 0, countY - 1 do
                for iz = 0, countZ - 1 do
                    if count >= settings.MaxCount then
                        UGCLog.Log("[Room] Sphere count reached MaxCount; generation stopped")
                        return
                    end
                    local localPosition = {X = x, Y = startY + iy * settings.HorizontalSpacing,
                        Z = startZ + iz * settings.VerticalSpacing}
                    local worldPosition = UGCMathUtility.TransformLocation(roomTransform, localPosition)
                    local actor = UGCActorComponentUtility.SpawnActor(
                        self, actorClass, worldPosition, roomRotation, sphereScale, self)
                    if not UGCObjectUtility.IsObjectValid(actor) then
                        UGCLog.LogError("[Room] Sphere actor spawn failed")
                        return
                    end
                    -- bp_ball 的根节点是 DefaultSceneRoot，实际网格是 Sphere。
                    -- 不再覆盖静态网格或材质，统一使用蓝图中配置的外观。
                    local mesh = actor.Sphere
                    if not UGCObjectUtility.IsObjectValid(mesh) then
                        UGCActorComponentUtility.DestroyActor(actor)
                        UGCLog.LogError("[Room] bp_ball needs a Static Mesh component named Sphere")
                        return
                    end
                    if actor.ConfigureVisibility then
                        actor:ConfigureVisibility()
                    else
                        UGCActorComponentUtility.DestroyActor(actor)
                        UGCLog.LogError("[Room] bp_ball.lua is not bound; compile and save bp_ball")
                        return
                    end
                    count = count + 1
                    self._RoomSpheres[count] = actor
                    if count == 1 then
                        UGCLog.Log("[Room] bp_ball render settings:", "MaxDrawDistance", mesh.CachedMaxDrawDistance,
                            "CullingScreenSize", mesh.CullingScreenSize, "BoundsScale", mesh:GetBoundsScale())
                    end
                end
            end
        end
    end
    UGCLog.Log("[Room] Created bp_ball instances on client:", count)
end
 

function bp_room:ReceiveBeginPlay()
    bp_room.SuperClass.ReceiveBeginPlay(self)
    UGCLog.Log("[Room] BeginPlay: room script is running")
    self:GenerateRoomSpheres()
end


--[[
function bp_room:ReceiveTick(DeltaTime)
    bp_room.SuperClass.ReceiveTick(self, DeltaTime)
end
--]]

function bp_room:ReceiveEndPlay()
    self:ClearRoomSpheres()
    bp_room.SuperClass.ReceiveEndPlay(self) 
end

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
