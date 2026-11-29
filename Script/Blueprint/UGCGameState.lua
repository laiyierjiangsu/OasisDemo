---@class UGCGameState_C:BP_UGCGameState_C
--Edit Below--
UGCGameSystem.UGCRequire('Script.Common.ue_enum_custom')
local UGCLog = UGCGameSystem.UGCRequire("Script.Common.UGCLog")
local UGCGameState = {};

local BALL_CLASS_PATH = "Asset/Blueprint/bp_ball.bp_ball_C"
-- PrintToScreen 只能从左上角逐行输出。前后各垫几条透明空行，把数量
-- 文字压到“剩余/淘汰”HUD 下方；行数可用 BALL_COUNT_TOP_PADDING 调整。
local BALL_COUNT_PREFIX = "[BallCount] "
local BALL_COUNT_TOP_PADDING = 5
local BALL_COUNT_INTERVAL = 0.5

function UGCGameState:StopBallCountStartupTimer()
    if self._BallCountStartupTimer then
        UGCGameSystem.ClearTimer(self, self._BallCountStartupTimer)
        self._BallCountStartupTimer = nil
        self._BallCountStartupDelegate = nil
    end
end

function UGCGameState:StopBallCountTimer()
    if self._BallCountTimer then
        UGCGameSystem.ClearTimer(self, self._BallCountTimer)
        self._BallCountTimer = nil
        self._BallCountDelegate = nil
    end
    self._BallCountText = nil
end

-- 只使用屏幕调试文字输出小球数量，不创建 UMG / WidgetLayout 控件。
-- 数量每 0.5 秒统计一次，只在变化时刷新；数量不变时文字保持静止。
function UGCGameState:UpdateBallCount()
    if not UGCObjectUtility.IsObjectValid(self._BallClass) then
        return
    end

    local count = 0
    local actors = UGCActorComponentUtility.GetAllActorsOfClass(self, self._BallClass)
    for _, actor in ipairs(actors or {}) do
        if UGCObjectUtility.IsObjectValid(actor) then
            count = count + 1
        end
    end

    if count ~= self._LastBallCount or not self._BallCountText then
        self._LastBallCount = count
        self._BallCountText = BALL_COUNT_PREFIX .. tostring(count)
        UGCDebugSystem.FlushOnScreenDebugMessages()
        for _ = 1, BALL_COUNT_TOP_PADDING do
            UGCDebugSystem.PrintToScreen(" ", { A = 1, B = 1, G = 1, R = 1 }, 3600)
        end
        UGCDebugSystem.PrintToScreen(self._BallCountText, { A = 1, B = 0, G = 1, R = 1 }, 3600)
        -- 新旧消息排序不保证；前后各垫空行，无论新消息在上还是在下，
        -- 数量文字都会落在第 6 行左右。
        for _ = 1, BALL_COUNT_TOP_PADDING do
            UGCDebugSystem.PrintToScreen(" ", { A = 1, B = 1, G = 1, R = 1 }, 3600)
        end
        UGCLog.Log("[BallCount] Updated:", count)
    end
end

function UGCGameState:StartBallCountDisplay()
    if self._BallCountTimer then
        return true
    end

    local classPath = UGCGameSystem.GetUGCResourcesFullPath(BALL_CLASS_PATH)
    self._BallClass = UGCObjectUtility.LoadClass(classPath)
    if not UGCObjectUtility.IsObjectValid(self._BallClass) then
        UGCLog.LogError("[BallCount] Cannot load bp_ball:", classPath)
        return true -- 资源错误不循环重试刷日志
    end

    self._LastBallCount = nil
    self._BallCountText = nil
    self:UpdateBallCount()
    self._BallCountTimer, self._BallCountDelegate = UGCGameSystem.SetTimer(self, function()
        self:UpdateBallCount()
    end, BALL_COUNT_INTERVAL, true)
    UGCLog.Log("[BallCount] On-screen count started")
    return true
end

function UGCGameState:TryStartBallCountDisplay()
    if not UGCObjectUtility.IsObjectValid(UGCGameSystem.GetLocalPlayerController()) then
        return false
    end
    return self:StartBallCountDisplay()
end

function UGCGameState:ReceiveBeginPlay()
    UGCGameState.SuperClass.ReceiveBeginPlay(self)
    if not UGCGameSystem.IsServer() then
        if self:TryStartBallCountDisplay() then
            return
        end
        self:StopBallCountStartupTimer()
        local attempts = 0
        self._BallCountStartupTimer, self._BallCountStartupDelegate = UGCGameSystem.SetTimer(self, function()
            attempts = attempts + 1
            if self:TryStartBallCountDisplay() then
                self:StopBallCountStartupTimer()
            elseif attempts >= 120 then
                self:StopBallCountStartupTimer()
                UGCLog.LogError("[BallCount] Timed out waiting for local player controller")
            end
        end, 0.5, true)
    end
end

function UGCGameState:ReceiveEndPlay()
    self:StopBallCountStartupTimer()
    self:StopBallCountTimer()
    self._BallClass = nil
    UGCGameState.SuperClass.ReceiveEndPlay(self)
end
return UGCGameState;
