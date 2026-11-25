--------------------------------------------------------------------------------
-- Cyberpunk Build Manager - CET Global Storage Companion
-- Handles reading and writing global cross-save presets to presets.json
--------------------------------------------------------------------------------

local PRESETS_FILE = "presets.json"
local hasSyncedInitial = false

local function loadPresetsFromDisk()
    local file = io.open(PRESETS_FILE, "r")
    if not file then
        return {}
    end
    local content = file:read("*a")
    file:close()
    if not content or #content == 0 then
        return {}
    end
    local ok, data = pcall(function() return json.decode(content) end)
    if not ok or type(data) ~= "table" then
        return {}
    end

    local stringList = {}
    for _, item in ipairs(data) do
        if type(item) == "string" then
            table.insert(stringList, item)
        elseif type(item) == "table" and type(item.data) == "string" then
            table.insert(stringList, item.data)
        end
    end
    return stringList
end

local function savePresetsToDisk()
    local ssc = Game.GetScriptableSystemsContainer()
    if not ssc then return end
    local system = ssc:Get(CName.new("CyberpunkBuildManager.Storage.BuildPresetSystem"))
    if not system then
        system = ssc:Get("CyberpunkBuildManager.Storage.BuildPresetSystem")
    end
    if not system then return end

    local count = system:GetGlobalCount()
    local formatted = {}
    for i = 0, count - 1 do
        local s = system:GetSerializedGlobalPreset(i)
        if s and #s > 0 then
            local name = s:match("^([^|]+)") or "Build"
            local time = s:match("^[^|]+|([^|]+)") or ""
            table.insert(formatted, {
                name = name,
                timestamp = time,
                data = s
            })
        end
    end

    local ok, encoded = pcall(function() return json.encode(formatted) end)
    if not ok or type(encoded) ~= "string" or #encoded == 0 then
        return
    end

    local file = io.open(PRESETS_FILE, "w")
    if file then
        file:write(encoded)
        file:close()
    end
end

local function syncToGame()
    local ssc = Game.GetScriptableSystemsContainer()
    if not ssc then return end
    local system = ssc:Get(CName.new("CyberpunkBuildManager.Storage.BuildPresetSystem"))
    if not system then
        system = ssc:Get("CyberpunkBuildManager.Storage.BuildPresetSystem")
    end
    if system then
        local rawPresets = loadPresetsFromDisk()
        local validPresets = {}
        for _, str in ipairs(rawPresets) do
            if type(str) == "string" and #str > 0 then
                table.insert(validPresets, str)
            end
        end
        system:LoadSerializedGlobalPresets(validPresets)
    end
end

registerForEvent("onInit", function()
    -- Hook observer for when player attaches to the game
    Observe("PlayerPuppet", "OnGameAttached", function(self)
        syncToGame()
    end)

    -- Hook observer for when user views or refreshes preset list
    Observe("CyberpunkBuildManager.UI.BuildManagerPageController", "RefreshList", function(self)
        syncToGame()
    end)

    -- Hook observer for when global presets change in Redscript (add, delete, export)
    Observe("CyberpunkBuildManager.Storage.BuildPresetSystem", "OnGlobalPresetsChanged", function(self)
        savePresetsToDisk()
    end)

    -- Immediate sync if game is already running (e.g. mod reload)
    local player = Game.GetPlayer()
    if player then
        syncToGame()
        hasSyncedInitial = true
    end
end)

registerForEvent("onUpdate", function(delta)
    if not hasSyncedInitial then
        local player = Game.GetPlayer()
        if player then
            syncToGame()
            hasSyncedInitial = true
        end
    end
end)
