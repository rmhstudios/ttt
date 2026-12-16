FPSBoost = FPSBoost or {}

local CAP = 256
local GRAPH_CAP = 60
local GRAPH_STEP = 0.25
local buffer = {}
local index = 0
local count = 0
local graph = {}
local graphIndex = 0
local graphCount = 0
local bucketSum = 0
local bucketCount = 0
local nextGraph = 0
local cached
local cachedAt = 0

local function PushGraph(now)
    if bucketCount > 0 then
        local avgFt = bucketSum / bucketCount
        if avgFt < GRAPH_STEP then
            graphIndex = (graphIndex % GRAPH_CAP) + 1
            graph[graphIndex] = bucketCount / bucketSum
            if graphCount < GRAPH_CAP then
                graphCount = graphCount + 1
            end
        end
    end
    bucketSum = 0
    bucketCount = 0
    nextGraph = now + GRAPH_STEP
end

hook.Add("Think", "FPSBoost_Sample", function()
    local ft = RealFrameTime()
    if ft <= 0 then return end
    index = (index % CAP) + 1
    buffer[index] = ft
    if count < CAP then
        count = count + 1
    end

    bucketSum = bucketSum + ft
    bucketCount = bucketCount + 1
    local now = CurTime()
    if nextGraph == 0 then
        nextGraph = now + GRAPH_STEP
        return
    end
    if now >= nextGraph then
        PushGraph(now)
    end
end)

local function SlotAt(i)
    if count < CAP then return i end
    return (index + i - 1) % CAP + 1
end

local function GraphSlot(i)
    if graphCount < GRAPH_CAP then return i end
    return (graphIndex + i - 1) % GRAPH_CAP + 1
end

local function GraphBounds(lowPoint, highPoint)
    local low = lowPoint
    local high = highPoint
    if high - low < 40 then
        local mid = (low + high) / 2
        low = mid - 20
        high = mid + 20
    else
        low = low - 10
        high = high + 10
    end
    if low < 0 then
        low = 0
    end
    low = math.floor(low / 30) * 30
    high = math.ceil(high / 30) * 30
    if high <= low then
        high = low + 30
    end
    return low, high
end

function FPSBoost.GetStats()
    local now = CurTime()
    if cached and now - cachedAt < 0.25 then
        return cached
    end

    if count == 0 then
        cached = {
            current = 0,
            average = 0,
            min = 0,
            max = 0,
            low = 0,
            frameMs = 0,
            graphLow = 0,
            graphHigh = 60,
            history = {},
        }
        cachedAt = now
        return cached
    end

    local history = {}
    local sorted = {}
    local sum = 0
    local minFps = math.huge
    local maxFps = 0

    for i = 1, count do
        local ft = buffer[SlotAt(i)]
        local fps = 1 / ft
        sorted[i] = ft
        sum = sum + ft
        if fps < minFps then minFps = fps end
        if fps > maxFps then maxFps = fps end
    end

    local graphLow = 0
    local graphHigh = 60
    if graphCount > 0 then
        local gMin = math.huge
        local gMax = 0
        for i = 1, graphCount do
            local fps = graph[GraphSlot(i)]
            history[i] = fps
            if fps < gMin then gMin = fps end
            if fps > gMax then gMax = fps end
        end
        graphLow, graphHigh = GraphBounds(gMin, gMax)
    end

    table.sort(sorted)
    local rank = math.Clamp(math.ceil(count * 0.99), 1, count)
    local newest = buffer[index]

    cached = {
        current = math.Round(1 / newest),
        average = math.Round(count / sum),
        min = math.floor(minFps),
        max = math.floor(maxFps),
        low = math.floor(1 / sorted[rank]),
        frameMs = math.floor(newest * 1000 + 0.5),
        graphLow = graphLow,
        graphHigh = graphHigh,
        history = history,
    }
    cachedAt = now
    return cached
end
