-- 项目日志入口，参考官方“更方便的自定义日志打印工具”：
-- https://developer.gp.qq.com/oasiswikiweb/#/?path_hash=CplApOBZ
local UGCLog = {}

local MAX_LENGTH = 10 * 1024 - 100
local MAX_DEPTH = 5
local MAX_ITEMS = 100

local function describe(value, depth, seen, budget)
    local kind = type(value)
    if kind == "userdata" then
        -- 无效对象及 UE 查询失败时，日志本身仍可输出。
        local ok, name = pcall(function()
            if UE.IsValid(value) then
                return UE.GetFullName(value)
            end
            return "[Invalid UE Object]"
        end)
        return ok and tostring(name) or tostring(value)
    end
    if kind ~= "table" then
        return tostring(value)
    end
    if seen[value] then
        return "[Circular]"
    end
    if depth >= MAX_DEPTH then
        return "{...}"
    end
    seen[value] = true
    local parts = {}
    for key, item in pairs(value) do
        if budget.remaining <= 0 then
            parts[#parts + 1] = "..."
            break
        end
        budget.remaining = budget.remaining - 1
        parts[#parts + 1] = describe(key, depth + 1, seen, budget)
            .. "=" .. describe(item, depth + 1, seen, budget)
    end
    seen[value] = nil
    return "{" .. table.concat(parts, ", ") .. "}"
end

local function message(...)
    local parts = {}
    local budget = {remaining = MAX_ITEMS}
    -- select 保留参数中间及末尾的 nil；不依赖稀疏数组的长度。
    local length = 0
    for index = 1, select("#", ...) do
        local value = describe(select(index, ...), 0, {}, budget)
        parts[#parts + 1] = value
        length = length + #value + 1
        if length >= MAX_LENGTH then
            break
        end
    end
    local text = table.concat(parts, "\t")
    if #text > MAX_LENGTH then
        text = text:sub(1, MAX_LENGTH) .. "..."
    end
    return text
end

function UGCLog.IsServer()
    -- 不跨 PIE 会话缓存端类型。
    return UGCGameSystem.IsServer()
end

local function prefix()
    return UGCLog.IsServer() and "[UGC][服务器]" or "[UGC][客户端]"
end

function UGCLog.Log(...)
    -- 与官方示例一致：开发日志受引擎开关和控制台开关控制。
    if UGC_DEV_LOG and (_G.bEnableUGCDebugLog == nil or _G.bEnableUGCDebugLog > 0) then
        ugcprint(prefix() .. message(...))
    end
end

function UGCLog.LogIf(condition, ...)
    if condition then
        UGCLog.Log(...)
    end
end

function UGCLog.LogError(...)
    -- 与官方示例一致：错误走 print，不受开发日志开关控制。
    print(prefix() .. "[Error]" .. message(...))
end

function UGCLog.LogErrorIf(condition, ...)
    if condition then
        UGCLog.LogError(...)
    end
end

function UGCLog.LogUEObj(object)
    UGCLog.Log("[UEObj]", object)
end

function UGCLog.LogUEObjList(objects)
    for _, object in pairs(objects or {}) do
        UGCLog.LogUEObj(object)
    end
end

function UGCLog.LogUEPawnList(pawns)
    for _, pawn in pairs(pawns or {}) do
        UGCLog.Log("[Pawn]", pawn.PlayerKey, pawn)
    end
end

function UGCLog.LogNetStatus(playerKey)
    local state = UGCGameSystem.GetPlayerStateByPlayerKey(playerKey)
    if state == nil then
        UGCLog.Log("[Net] Missing PlayerState", playerKey)
        return
    end
    UGCLog.Log("[Net]", playerKey, "isLostConnection", state.isLostConnection,
        "isReconnected", state.isReconnected)
end

UGCLog.GameFlowStep = 1
function UGCLog.LogGameFlow(...)
    print(prefix() .. "[GameFlow][" .. UGCLog.GameFlowStep .. "]" .. message(...))
    UGCLog.GameFlowStep = UGCLog.GameFlowStep + 1
end

return UGCLog
