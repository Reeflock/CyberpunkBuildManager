--------------------------------------------------------------------------------
-- Cyberpunk Build Manager - CET Global Storage Companion
-- Handles reading and writing global cross-save presets to presets.json
--------------------------------------------------------------------------------

local PRESETS_FILE = "presets.json"
local hasSyncedInitial = false

-- Only write over the exact library that we successfully loaded.
local lastRead
local function readFile(path)
    local file, err, code = io.open(path, "rb")
    if not file then return nil, code, err end
    local data = file:read("*a")
    if not file:close() then return nil end
    return data
end

local function loadPresetsFromDisk()
    local content, code, err = readFile(PRESETS_FILE)
    if not content then
        if code == 2 or (err and err:find("No such file", 1, true)) then
            return {}, false
        end
        return nil
    end
    if not content:match("^%s*%[") and not content:match("^%s*{%s*}%s*$") then return nil end
    local ok, data = pcall(json.decode, content)
    if not ok or type(data) ~= "table" then return nil end
    local list = {}
    local count = 0
    for key, item in pairs(data) do
        if type(key) ~= "number" or key < 1 or key > #data then return nil end
        local raw = type(item) == "table" and item.data or item
        if type(raw) ~= "string" or raw == "" then return nil end
        list[key] = raw
        count = count + 1
    end
    if count ~= #data then return nil end
    return list, content
end

local function writeVerified(path, data)
    local file = io.open(path, "wb")
    if not file then return false end
    local written = file:write(data)
    local closed = file:close()
    return written and closed and readFile(path) == data
end

local function disableWrites(system, message)
    lastRead = nil
    system:DisableGlobalWrites()
    print("[CBM] " .. message)
end

local function savePresetsToDisk()
    if lastRead == nil then return end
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

    if #formatted ~= count then return disableWrites(system, "Incomplete global preset data.") end
    local ok, encoded = pcall(function() return json.encode(formatted) end)
    if not ok or type(encoded) ~= "string" or #encoded == 0 then
        return disableWrites(system, "Could not encode global presets.")
    end

    local _, current = loadPresetsFromDisk()
    if current ~= lastRead then
        disableWrites(system, "Global library changed or unreadable. Reload before saving.")
        return
    end
    -- CET may restrict os.rename. Keep verified recovery copies on either side of the write.
    if not writeVerified(PRESETS_FILE .. ".tmp", encoded)
        or (current and not writeVerified(PRESETS_FILE .. ".bak", current))
        or not writeVerified(PRESETS_FILE, encoded) then
        disableWrites(system, "Global save failed. Check presets.json.bak and presets.json.tmp.")
        return
    end
    lastRead = encoded
    return true
end

local function syncToGame(refresh)
    local ssc = Game.GetScriptableSystemsContainer()
    if not ssc then return end
    local system = ssc:Get(CName.new("CyberpunkBuildManager.Storage.BuildPresetSystem"))
    if not system then
        system = ssc:Get("CyberpunkBuildManager.Storage.BuildPresetSystem")
    end
    if system then
        local rawPresets, content = loadPresetsFromDisk()
        -- A UI refresh must not replace the selected object when disk is unchanged.
        if refresh and rawPresets and lastRead == content then return end
        lastRead = nil
        if rawPresets and system:LoadSerializedGlobalPresets(rawPresets) then
            lastRead = content
        else
            disableWrites(system, "Cannot read global presets. Writes disabled to protect the library.")
        end
    end
end

registerForEvent("onInit", function()
    -- Hook observer for when player attaches to the game
    Observe("PlayerPuppet", "OnGameAttached", function(self)
        syncToGame()
    end)

    -- Hook observer for when user views or refreshes preset list
    Observe("CyberpunkBuildManager.UI.BuildManagerPageController", "RefreshList", function(self)
        syncToGame(true)
    end)

    -- Hook observer for when global presets change in Redscript (add, delete, export)
    Observe("CyberpunkBuildManager.Storage.BuildPresetSystem", "OnGlobalPresetsChanged", function(self)
        local ok, saved = pcall(savePresetsToDisk)
        if self and (not ok or not saved) then
            disableWrites(self, "Write not confirmed. Reload the global library before retrying.")
        end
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
