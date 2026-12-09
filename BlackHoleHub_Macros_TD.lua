--[[

    BlackHoleHub_Macros_TD  by  ART1XL1S      (UI: Rayfield)

    Макрорекордер для ЛЮБЫХ Tower Defense игр на Roblox.

    Известные игры (профили): Legacy TD (LTTD), OFNTD. Остальные определяются автоматически.



    Папка BlackHoleHub_Macros_TD/

        Player/Settings.json      настройки скрипта

        Player/Player.json        выбранный макрос, AutoPlay

        Macros/<Игра>/<имя>.json  макрос (у каждой игры своя папка)

        Macros/<Игра>/<имя>.bak   резервная копия

    (макросы из старой папки MacrosBHL_LTTD переносятся автоматически)



    ПК:      F8 = запись старт/стоп, F5 = запуск/стоп макроса, F6 = POSITION (спавн)

    Телефон: кнопки Record / Play, на плашке REC — синяя кнопка POSITION



    Для Auto Execute: SELF_URL (raw-ссылка на этот файл) ИЛИ файл BlackHoleHub_Macros_TD/BlackHoleHub_Macros_TD.lua



    ВКЛАДКИ: «Universal TD» — любые TD-игры (макросы в Macros/Universal/<игра>), «OFNTD» — только OFNTD (Macros/OFNTD).

    У каждой вкладки свой выбранный макрос, AutoPlay, Auto Execute и режим клика; F8 / F5 / F6 и кнопки REC / POSITION

    работают с той вкладкой, где ты нажал последнюю кнопку.

    OFNTD: POSITION запоминает спавн (имя / номер), у которого стоит персонаж; при Play остальные спавны удаляются.

    Телепорта на старт во вкладке OFNTD нет. Во вкладке Universal TD ничего не удаляется.



    ЯКОРЬ КАРТЫ: карта в каждом матче появляется в другом месте мира, поэтому всё пишется относительно

    детали самой карты. Порядок поиска: якорь из макроса → выбранный вручную (Settings → Anchor) → известные

    имена → автопоиск (Start / Spawn / Waypoint / Path и цифровые точки пути) → корневой Spawn → самая большая

    деталь. Какой якорь взят — видно в консоли (F9) и в Settings → Anchor.

    ВАЖНО: макросы, записанные БЕЗ якоря («абсолютные позиции»), на другой позиции карты работать не будут — перезапиши.

    Папка башен, волна и деньги в незнакомых играх ищутся сами; папка башен ещё и обучается по первой постановке при записи.

]]



local SELF_URL = "https://raw.githubusercontent.com/ArtCommunityExploitRB/BlackHoleHub_Macros_TD/refs/heads/main/BlackHoleHub_Macros_TD.lua"



if not game:IsLoaded() then game.Loaded:Wait() end



local genv = (getgenv and getgenv()) or _G

if genv.BHL_TD and type(genv.BHL_TD.Cleanup) == "function" then

    pcall(genv.BHL_TD.Cleanup)

end

local State = { Alive = true, Conns = {} }

genv.BHL_TD = State

local function track(c) State.Conns[#State.Conns + 1] = c return c end

local cfg -- настройки: объявлены заранее, чтобы их видели функции поиска ниже (заполняются в разделе «Файлы»)



---------------------------------------------------------------------

-- Сервисы

---------------------------------------------------------------------

local Players           = game:GetService("Players")

local RunService        = game:GetService("RunService")

local UIS               = game:GetService("UserInputService")

local HttpService       = game:GetService("HttpService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuiService        = game:GetService("GuiService")

local VirtualUser       = game:GetService("VirtualUser")

local okVIM, VIM = pcall(function() return game:GetService("VirtualInputManager") end)

if not okVIM then VIM = nil end



local LocalPlayer = Players.LocalPlayer

local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")



---------------------------------------------------------------------

-- АДАПТЕР ИГРЫ. Скрипт работает в ЛЮБЫХ TD:

--  • для известных игр есть профиль (LTTD, OFNTD),

--  • для остальных всё определяется автоматически по типичным названиям

--    (папка башен, значение волны, надпись с деньгами, точка карты, кнопки).

---------------------------------------------------------------------

local function resolveFrom(root, path)

    local cur = root

    for _, n in ipairs(path) do

        cur = cur and cur:FindFirstChild(n)

        if not cur then return nil end

    end

    return cur

end



local PROFILES = {

    {

        key = "LTTD", name = "Legacy TD",

        places = { [131703399727686] = true, [93712201161812] = true },

        match = { [131703399727686] = true },

        towers = { "Troops" },

        wave = { { "MatchData", "CurrentWave" } },

        state = { "MatchData" },

        money = { { "Match", "MoneyFrame", "GameMoney" } },

        mapId = { { "MatchData", "MapId" } },

        anchors = { { "Route", "Start" }, { "Route", "End" }, { "Ground", "Map Base" }, { "SpawnLocation" } },

        ghosts = { "PlacingModels" },

    },

    {

        key = "OFNTD", name = "OFNTD",

        places = { [136111221974160] = true, [108020068529535] = true },

        match = { [136111221974160] = true },

        towers = { "Towers" },

        wave = { { "Values", "Wave" } },

        state = { "Values" },

        money = { { "Top", "Money" } },

        anchors = { { "Map", "Spawn" }, { "Map", "PathPart" } },

        ghosts = { "TowerHelpers", "Visuals" },

    },

}



-- то, что ищем в играх без профиля

local GENERIC = {

    towers  = { "Troops", "Towers", "Units", "Tower", "Defenders", "PlacedTowers", "Allies", "PlacedUnits", "Placed" },

    wave    = { { "MatchData", "CurrentWave" }, { "Values", "Wave" }, { "GameValues", "Wave" }, { "GameData", "Wave" },

                { "GameData", "CurrentWave" }, { "State", "Wave" }, { "GameState", "Wave" }, { "Game", "Wave" },

                { "Match", "Wave" }, { "Stats", "Wave" }, { "Info", "Wave" }, { "Wave" }, { "CurrentWave" } },

    state   = { "MatchData", "Values", "GameData", "GameValues", "State", "GameState", "Match", "Game" },

    money   = { { "Match", "MoneyFrame", "GameMoney" }, { "Top", "Money" }, { "HUD", "Money" }, { "MainGui", "Money" },

                { "Main", "Money" }, { "GUI", "Money" } },

    mapId   = { { "MatchData", "MapId" }, { "Values", "MapId" }, { "Values", "Map" }, { "Values", "MapName" },

                { "GameData", "Map" }, { "State", "Map" }, { "GameState", "Map" } },

    -- имена ВНУТРИ карты. Корневые Spawn / SpawnLocation сюда НЕ входят: в лобби / на базе они стоят на месте

    -- и не двигаются вместе с картой, из-за этого координаты «уезжали» (они в anchorsLast — самый последний вариант)

    anchors = { { "Route", "Start" }, { "Map", "Spawn" }, { "Map", "PathPart" }, { "Map", "Start" }, { "Map", "Waypoints", "1" },

                { "Map", "Path", "1" }, { "Map", "Route", "Start" }, { "Path", "Start" }, { "Paths", "Start" },

                { "Waypoints", "Start" }, { "Waypoints", "1" }, { "Ground", "Map Base" } },

    anchorsLast = { { "Spawn" }, { "SpawnLocation" } },

    ghosts  = { "PlacingModels", "Placement", "Ghosts", "Preview", "TowerHelpers", "Enemies", "Attackers", "Mobs" },

}



local PROFILE

for _, pr in ipairs(PROFILES) do

    if pr.places[game.PlaceId] then PROFILE = pr break end

end

local GAME_KEY  = PROFILE and PROFILE.key or ("Game_" .. tostring(game.GameId))

local GAME_NAME = PROFILE and PROFILE.name or ("Game " .. tostring(game.GameId))



-- список: сначала то, что задано в профиле, потом общее

local function merged(field)

    local out = {}

    if PROFILE and PROFILE[field] then for _, v in ipairs(PROFILE[field]) do out[#out + 1] = v end end

    for _, v in ipairs(GENERIC[field]) do out[#out + 1] = v end

    return out

end



local cache = {}



-- путь вида { "Map", "Spawn" } -> Instance от корня (workspace / ReplicatedStorage ...)

local function splitPath(str)

    local out = {}

    for part in tostring(str or ""):gmatch("[^%.]+") do out[#out + 1] = part end

    return out

end



local function learnedFor(field)

    local l = cfg and cfg.learned and cfg.learned[GAME_KEY]

    return l and l[field] or nil

end



-- имена, по которым папка с башнями ЗА ПРЕДЕЛАМИ списка тоже находится (Toilet TD и другие)

GENERIC.towerWords = { "tower", "troop", "unit", "defender", "toilet", "placed", "turret", "hero", "character" }

GENERIC.notTower = { "enemy", "enemies", "mob", "npc", "attacker", "helper", "visual", "ghost", "preview", "placing",

                      "projectile", "bullet", "effect", "map", "lobby", "player", "camera", "terrain" }



local function looksLikeTowers(inst)

    if not (inst:IsA("Folder") or inst:IsA("Model")) then return false end

    local ln = inst.Name:lower()

    for _, bad in ipairs(GENERIC.notTower) do if ln:find(bad, 1, true) then return false end end

    for _, w in ipairs(GENERIC.towerWords) do

        if ln:find(w, 1, true) then

            if w == "character" and inst:FindFirstChildOfClass("Humanoid") then return false end

            return true

        end

    end

    return false

end



local function towersFolder()

    local c = cache.towers

    if c and c.Parent then return c end

    cache.towers = nil

    for _, n in ipairs(merged("towers")) do

        local f = workspace:FindFirstChild(n)

        if f then cache.towers = f return f end

    end

    -- папка, найденная при прошлой записи (автообучение)

    local lp = learnedFor("towers")

    if type(lp) == "table" then

        local f = resolveFrom(workspace, lp)

        if f then cache.towers = f return f end

    end

    -- эвристика по названию: корень workspace и один уровень вглубь (не чаще раза в 3 сек)

    if os.clock() - (cache.towersScanAt or -10) > 3 then

        cache.towersScanAt = os.clock()

        local found

        for _, ch in ipairs(workspace:GetChildren()) do

            if looksLikeTowers(ch) then found = ch break end

        end

        if not found then

            for _, ch in ipairs(workspace:GetChildren()) do

                if (ch:IsA("Folder") or ch:IsA("Model")) and not ch:FindFirstChildOfClass("Humanoid") then

                    for _, ch2 in ipairs(ch:GetChildren()) do

                        if looksLikeTowers(ch2) then found = ch2 break end

                    end

                end

                if found then break end

            end

        end

        if found then cache.towers = found return found end

    end

    return nil

end



local function waveValue()

    local c = cache.wave

    if c and c.Parent then return c end

    cache.wave = nil

    for _, path in ipairs(merged("wave")) do

        local v = resolveFrom(ReplicatedStorage, path)

        if v and v:IsA("ValueBase") then cache.wave = v return v end

    end

    -- запасной вариант: значение с именем Wave / CurrentWave где-то в ReplicatedStorage (не чаще раза в 5 сек)

    if os.clock() - (cache.waveScanAt or -10) > 5 then

        cache.waveScanAt = os.clock()

        local n = 0

        for _, d in ipairs(ReplicatedStorage:GetDescendants()) do

            n = n + 1

            if n > 6000 then break end

            if d:IsA("ValueBase") then

                local ln = d.Name:lower()

                if ln == "wave" or ln == "currentwave" or ln == "waves" then cache.wave = d return d end

            end

        end

    end

    return nil

end



-- запасной вариант, если значения волны нет: надпись «Wave 5» / «5/30» на экране

local function waveLabel()

    local l = cache.waveLabel

    if l and l.Parent then return l end

    cache.waveLabel = nil

    if os.clock() - (cache.waveLabelAt or -10) < 4 then return nil end

    cache.waveLabelAt = os.clock()

    local n = 0

    for _, d in ipairs(PlayerGui:GetDescendants()) do

        n = n + 1

        if n > 8000 then break end

        if d:IsA("TextLabel") and d.Name:sub(1, 4) ~= "BHL_" then

            local t = d.Text

            if type(t) == "string" and #t < 40 and (t:lower():match("wave[^%d]*%d+") or (d.Name:lower() == "wave" and t:match("^%s*%d+"))) then

                cache.waveLabel = d

                return d

            end

        end

    end

    return nil

end



local function curWave()

    local v = waveValue()

    if not v then

        local l = waveLabel()

        if not l then return 0 end

        local okl, txt = pcall(function() return l.Text end)

        local num = okl and tostring(txt):match("%d+")

        return tonumber(num) or 0

    end

    local ok, x = pcall(function() return v.Value end)

    if not ok then return 0 end

    return tonumber(x) or 0

end



-- папка со значениями матча (волна, здоровье базы, скорость...)

local function stateFolder()

    for _, n in ipairs(merged("state")) do

        local f = ReplicatedStorage:FindFirstChild(n)

        if f and f:FindFirstChildWhichIsA("ValueBase") then return f end

    end

    return nil

end



local mapSigFn -- «отпечаток» карты, если в игре нет значения с её названием (задаётся ниже, после поиска якоря)

local function mapName()

    for _, path in ipairs(merged("mapId")) do

        local v = resolveFrom(ReplicatedStorage, path)

        if v and v:IsA("ValueBase") then

            local ok, x = pcall(function() return v.Value end)

            if ok and x ~= nil and tostring(x) ~= "" then return tostring(x) end

        end

    end

    if mapSigFn then return mapSigFn() end

    return nil

end



-- «матч» = есть папка башен и значение волны (или PlaceId матча из профиля)

local function inMatch()

    if PROFILE and PROFILE.match and PROFILE.match[game.PlaceId] then return true end

    return towersFolder() ~= nil and (waveValue() ~= nil or waveLabel() ~= nil)

end



-- папки, которые нельзя учитывать при луче от курсора (призрак постановки, враги, эффекты)

local function ghostFolders()

    local out = {}

    for _, n in ipairs(merged("ghosts")) do

        local f = workspace:FindFirstChild(n)

        if f then out[#out + 1] = f end

    end

    return out

end



-- деньги -------------------------------------------------------------------

local function parseMoneyText(txt)

    if type(txt) ~= "string" then return nil end

    local t = txt:gsub("[%$,%s]", "")

    local num, suf = t:match("^([%d%.]+)([KkMmBbTt]?)$")

    num = tonumber(num)

    if not num then return nil end

    local mult = ({ k = 1e3, m = 1e6, b = 1e9, t = 1e12 })[(suf or ""):lower()] or 1

    return math.floor(num * mult + 0.5)

end



local function moneyLabel()

    local l = cache.money

    if l and l.Parent then return l end

    cache.money = nil

    for _, path in ipairs(merged("money")) do

        local o = resolveFrom(PlayerGui, path)

        if o and o:IsA("TextLabel") then cache.money = o return o end

    end

    -- автопоиск по названию и формату текста (не чаще раза в 4 сек)

    if os.clock() - (cache.moneyScanAt or -10) > 4 then

        cache.moneyScanAt = os.clock()

        local n = 0

        for _, d in ipairs(PlayerGui:GetDescendants()) do

            n = n + 1

            if n > 8000 then break end

            if d:IsA("TextLabel") then

                local ln = d.Name:lower()

                if (ln:find("money") or ln:find("cash") or ln:find("coin") or ln:find("gold") or ln:find("currency"))

                    and parseMoneyText(d.Text) then

                    cache.money = d

                    return d

                end

            end

        end

        -- имя не подсказало: берём ВЕРХНЮЮ видимую надпись вида «$800» (цены в хотбаре снизу не подходят)

        local best, bestY

        n = 0

        for _, d in ipairs(PlayerGui:GetDescendants()) do

            n = n + 1

            if n > 8000 then break end

            if d:IsA("TextLabel") and d.Name:sub(1, 4) ~= "BHL_" and d.Visible and d.Text:sub(1, 1) == "$" and parseMoneyText(d.Text) then

                local y = d.AbsolutePosition.Y

                if d.AbsoluteSize.Y > 0 and (not bestY or y < bestY) then best, bestY = d, y end

            end

        end

        if best then cache.money = best return best end

    end

    return nil

end



local function getMoney()

    local lbl = moneyLabel()

    if lbl then

        local v = parseMoneyText(lbl.Text)

        if v then return v end

    end

    local ls = LocalPlayer:FindFirstChild("leaderstats")

    if ls then

        for _, c in ipairs(ls:GetChildren()) do

            local ln = c.Name:lower()

            if c:IsA("ValueBase") and (ln == "cash" or ln == "money" or ln == "coins" or ln == "gold") then

                local x = tonumber(c.Value)

                if x then return math.floor(x) end

            end

        end

    end

    return nil

end



-- Устройство определяется автоматически

local function pcMode()

    return not (UIS.TouchEnabled and not UIS.KeyboardEnabled)

end



---------------------------------------------------------------------

-- Файлы

---------------------------------------------------------------------

local ROOT          = "BlackHoleHub_Macros_TD"

local OLD_ROOT      = "MacrosBHL_LTTD" -- прежняя папка (макросы переносятся автоматически)

local PLAYER_DIR    = ROOT .. "/Player"

local MACROS_ROOT   = ROOT .. "/Macros"

local MACROS_DIR -- папка макросов ТЕКУЩЕЙ вкладки (выставляется в setMode)

-- Две вкладки с раздельными папками, чтобы макросы не смешивались:

--   Universal TD — любые TD-игры (Macros/Universal/<игра>), OFNTD — только OFNTD (Macros/OFNTD)

local TABS = {

    UNI   = { id = "UNI",   title = "Universal TD" },

    OFNTD = { id = "OFNTD", title = "OFNTD", spawnLock = true },

}

local function tabDir(id)

    if id == "OFNTD" then return MACROS_ROOT .. "/OFNTD" end

    return MACROS_ROOT .. "/Universal/" .. GAME_KEY

end

State.mode = (GAME_KEY == "OFNTD") and "OFNTD" or "UNI" -- какая вкладка активна (последняя, где что-то нажали)

local SETTINGS_FILE = PLAYER_DIR .. "/Settings.json"

local PLAYER_FILE   = PLAYER_DIR .. "/Player.json"

local MAIN_FILE     = ROOT .. "/BlackHoleHub_Macros_TD.lua"



local FS_OK = (writefile and readfile and isfile and isfolder and makefolder) and true or false

if FS_OK then

    for _, d in ipairs({ ROOT, PLAYER_DIR, MACROS_ROOT, MACROS_ROOT .. "/Universal", tabDir("UNI"), tabDir("OFNTD") }) do

        if not isfolder(d) then pcall(makefolder, d) end

    end

end



-- перенос настроек и макросов из старой папки MacrosBHL_LTTD

if FS_OK and listfiles then

    pcall(function()

        if not isfolder(OLD_ROOT) then return end

        local function copyFile(from, to)

            if isfile(to) or not isfile(from) then return end

            local ok, data = pcall(readfile, from)

            if ok and data then pcall(writefile, to, data) end

        end

        for _, nm in ipairs({ "Settings.json", "Player.json" }) do

            copyFile(OLD_ROOT .. "/Player/" .. nm, PLAYER_DIR .. "/" .. nm)

        end

        if GAME_KEY == "LTTD" and isfolder(OLD_ROOT .. "/Macros") then

            for _, f in ipairs(listfiles(OLD_ROOT .. "/Macros")) do

                local nm = tostring(f):match("([^/\\]+)$")

                if nm and (nm:match("%.json$") or nm:match("%.bak$")) then

                    copyFile(OLD_ROOT .. "/Macros/" .. nm, tabDir("UNI") .. "/" .. nm)

                end

            end

        end

    end)

    -- макросы из прежней общей папки Macros/<игра> -> вкладка Universal TD (если игра не OFNTD)

    pcall(function()

        local legacy = MACROS_ROOT .. "/" .. GAME_KEY

        if GAME_KEY == "OFNTD" or not isfolder(legacy) then return end

        for _, f in ipairs(listfiles(legacy)) do

            local nm = tostring(f):match("([^/\\]+)$")

            if nm and (nm:match("%.json$") or nm:match("%.bak$")) then

                local to = tabDir("UNI") .. "/" .. nm

                if not isfile(to) then

                    local okr, data = pcall(readfile, f)

                    if okr and data then pcall(writefile, to, data) end

                end

            end

        end

    end)

end



local function readJson(path, default)

    if FS_OK and isfile(path) then

        local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)

        if ok and type(data) == "table" then return data end

    end

    return default

end



local function writeJson(path, data)

    if not FS_OK then return false end

    return (pcall(function() writefile(path, HttpService:JSONEncode(data)) end))

end



local function mergeDefaults(t, defaults)

    for k, v in pairs(defaults) do

        if t[k] == nil then t[k] = v end

    end

    return t

end



local NO_MACRO = "(нет макросов)"



cfg = mergeDefaults(readJson(SETTINGS_FILE, {}), {

    antiAfk      = true,

    autoExecute  = false,

    clickMode    = "Roblox", -- "Roblox" (внутри игры) | "Human" (реальный курсор ПК)

    clickOffsetY = 0,

    recordRemote = true,  -- писать вызовы сервера (Remote) при записи

    showMarkers  = true,  -- точки кликов на экране (зелёная = запись, красная = повтор)

    waitMoney    = true,  -- не жать «поставить/прокачать», пока не хватает денег на эту покупку

})

-- настройки игрока ПО ВКЛАДКАМ: свой выбранный макрос, Auto Play, Auto Execute и режим клика

local PL = readJson(PLAYER_FILE, {})

if type(PL.tabs) ~= "table" then PL.tabs = {} end

if PL.selectedMacro ~= nil or PL.autoPlay ~= nil then -- перенос из старого формата (одна вкладка)

    local tid = (GAME_KEY == "OFNTD") and "OFNTD" or "UNI"

    PL.tabs[tid] = PL.tabs[tid] or { selectedMacro = PL.selectedMacro or "", autoPlay = PL.autoPlay and true or false }

    PL.selectedMacro, PL.autoPlay = nil, nil

end

for id in pairs(TABS) do

    PL.tabs[id] = mergeDefaults(type(PL.tabs[id]) == "table" and PL.tabs[id] or {}, {

        selectedMacro = "", autoPlay = false, autoExec = cfg.autoExecute and true or false,

        -- OFNTD: юниты по умолчанию ставятся ПО ПОЗИЦИЯМ (Remote), в Universal — кликами

        clickMode = (id == "OFNTD") and "Remote" or (cfg.clickMode or "Roblox"),

        -- авто-функции (используются во вкладке OFNTD)

        autoSkip = false, autoVote = false, voteDiff = "Easy", voteNight = "1", voteLevel = "1", anchorTp = true,

        autoMod = false, modSelN = {}, modSelE = {}, modKnownN = {}, modKnownE = {}, autoSpeed = false, speed = "2x", spawnLock = true,

    })

end

if not PL.tabs.OFNTD.v3 then -- одноразово: во вкладке OFNTD юниты теперь по позициям (Remote)

    PL.tabs.OFNTD.v3 = true

    PL.tabs.OFNTD.clickMode = "Remote"

end

local pcfg -- настройки текущей вкладки (меняется в setMode)



local function setMode(id)

    if not TABS[id] then return end

    State.mode = id

    MACROS_DIR = tabDir(id)

    if FS_OK and not isfolder(MACROS_DIR) then pcall(makefolder, MACROS_DIR) end

    pcfg = PL.tabs[id]

    cfg.clickMode = pcfg.clickMode or "Roblox"

    if pcfg.anchorPath == nil and cfg.anchorPath and not pcfg.anchorMigrated then pcfg.anchorPath = cfg.anchorPath end

    pcfg.anchorMigrated = true

    cfg.anchorPath = pcfg.anchorPath -- якорь у каждой вкладки свой

end

setMode(State.mode)



local saveQueued = false

local function saveAll()

    if saveQueued then return end

    saveQueued = true

    task.delay(0.4, function()

        saveQueued = false

        writeJson(SETTINGS_FILE, cfg)

        writeJson(PLAYER_FILE, PL)

    end)

end



---------------------------------------------------------------------

-- Утилиты

---------------------------------------------------------------------

local Rayfield -- загружается позже, в потоке интерфейса

local function notify(title, content, duration)

    if not Rayfield then print("[BHL] " .. tostring(title) .. ": " .. tostring(content or "")) return end

    pcall(function()

        Rayfield:Notify({ Title = tostring(title), Content = tostring(content or ""), Duration = duration or 3 })

    end)

end



local setStatus = function() end



local function r3(x) return math.floor(x * 1000 + 0.5) / 1000 end



local function viewport()

    local cam = workspace.CurrentCamera

    return cam and cam.ViewportSize or Vector2.new(1920, 1080)

end



local function toScreen(rx, ry)

    local vp = viewport()

    return Vector2.new(rx * vp.X, ry * vp.Y + (cfg.clickOffsetY or 0))

end



local function isShown(obj)

    if not obj then return false end

    local cur = obj

    while cur and cur ~= PlayerGui do

        if cur:IsA("GuiObject") and not cur.Visible then return false end

        if cur:IsA("ScreenGui") and not cur.Enabled then return false end

        cur = cur.Parent

    end

    return true

end



-- точка внутри GUI-объекта (ox, oy от 0 до 1) в координатах экрана

local function guiPoint(obj, ox, oy)

    local ap, sz = obj.AbsolutePosition, obj.AbsoluteSize

    local pos = Vector2.new(ap.X + sz.X * ox, ap.Y + sz.Y * oy)

    local sg = obj:FindFirstAncestorOfClass("ScreenGui")

    if sg and not sg.IgnoreGuiInset then pos = pos + GuiService:GetGuiInset() end

    return pos

end



local function inputToPos(input)

    local vp = viewport()

    local pos

    if input.UserInputType == Enum.UserInputType.Touch then

        pos = Vector2.new(input.Position.X, input.Position.Y) + GuiService:GetGuiInset()

    else

        pos = UIS:GetMouseLocation()

    end

    return {

        x = math.floor(pos.X), y = math.floor(pos.Y),

        rx = math.floor(pos.X / vp.X * 10000 + 0.5) / 10000,

        ry = math.floor(pos.Y / vp.Y * 10000 + 0.5) / 10000,

    }

end



local function comps12(cf)

    local c = { cf:GetComponents() }

    for i = 1, #c do c[i] = r3(c[i]) end

    return c

end



-- CFrame из 12 записанных чисел. Числа округлены, поэтому матрицу поворота нельзя подставлять как есть

-- (кривой CFrame = персонаж/камера «улетают»). Собираем через lookAt — он всегда даёт ровный CFrame.

local function cfFrom(c)

    if type(c) ~= "table" or #c < 12 then return nil end

    for i = 1, 12 do

        local v = c[i]

        if type(v) ~= "number" or v ~= v or math.abs(v) > 1e6 then return nil end

    end

    local pos = Vector3.new(c[1], c[2], c[3])

    local look = -Vector3.new(c[6], c[9], c[12])

    local up = Vector3.new(c[5], c[8], c[11])

    if look.Magnitude < 1e-3 then return CFrame.new(pos) end

    if up.Magnitude < 1e-3 then up = Vector3.new(0, 1, 0) end

    if math.abs(look.Unit:Dot(up.Unit)) > 0.999 then up = Vector3.new(0, 1, 0) end

    local ok, cf = pcall(CFrame.lookAt, pos, pos + look.Unit, up.Unit)

    if ok then return cf end

    return CFrame.new(pos)

end



local function sameComps(a, b)

    if not a or not b then return false end

    for i = 1, #a do if a[i] ~= b[i] then return false end end

    return true

end



-- ЯКОРЬ КАРТЫ. Карта в каждом матче появляется в СЛУЧАЙНОМ месте мира, поэтому абсолютные

-- координаты из прошлого матча указывают мимо. Все позиции (спавн, путь, камера, точки кликов,

-- юниты) хранятся относительно точки самой карты и при повторе пересчитываются в мировые.

local anchorPart, anchorName, anchorPath, anchorQuality

local AnchorPref = { path = nil } -- якорь, записанный в макросе: при повторе ищем именно его

local function anchorCFOf(inst)

    if inst:IsA("BasePart") then return inst.CFrame end

    if inst:IsA("Model") then

        local ok, cf = pcall(function() return inst:GetPivot() end)

        if ok then return cf end

    end

    return nil

end



-- путь от workspace до объекта: { "Map", "Spawn" }

local function pathFromWorkspace(inst)

    local p, cur = {}, inst

    while cur and cur ~= workspace do

        table.insert(p, 1, cur.Name)

        cur = cur.Parent

    end

    if cur ~= workspace then return nil end

    return p

end



-- НЕ якорь: персонажи, враги, башни, призраки постановки, камера, террейн

local function anchorExcluded(inst)

    local troops = towersFolder()

    local ghosts = ghostFolders()

    local cur, depth = inst, 0

    while cur and cur ~= workspace and depth < 24 do

        depth = depth + 1

        if cur == troops or cur == workspace.CurrentCamera or cur == workspace.Terrain then return true end

        for _, g in ipairs(ghosts) do if cur == g then return true end end

        if cur:IsA("Model") and cur:FindFirstChildOfClass("Humanoid") then return true end

        local ln = cur.Name:lower()

        if ln:find("lobby", 1, true) or ln:find("elevator", 1, true) or ln:find("portal", 1, true) then return true end

        cur = cur.Parent

    end

    return false

end



GENERIC.mapWords = { "map", "path", "route", "waypoint", "lane", "track", "arena", "level", "stage", "battlefield" }



-- оценка детали как «точки карты»: чем выше, тем лучше подходит в якорь

local function anchorScore(part, numericSiblings)

    local ln = part.Name:lower()

    local sc = 0

    if ln == "start" or ln == "spawn" or ln == "spawnlocation" or ln == "enemyspawn" or ln == "begin"

        or ln == "startpoint" or ln == "spawnpoint" or ln == "entrance" or ln == "start1" then

        sc = sc + 100

    elseif ln:find("start", 1, true) or ln:find("spawn", 1, true) then

        sc = sc + 60

    end

    if ln:find("waypoint", 1, true) or ln == "pathpart" or ln:find("^node") or ln:find("^point") or ln:find("checkpoint", 1, true) then

        sc = sc + 50

    end

    local num = tonumber(ln)

    if num and numericSiblings and numericSiblings >= 3 then sc = sc + 45 - math.min(num, 30) * 0.1 end

    if ln:find("path", 1, true) or ln:find("route", 1, true) or ln:find("track", 1, true) or ln:find("lane", 1, true) then

        sc = sc + 30

    end

    if sc <= 0 then return 0 end

    local bonus, cur, d = 0, part.Parent, 0

    while cur and cur ~= workspace and d < 4 do

        local pn = cur.Name:lower()

        for _, w in ipairs(GENERIC.mapWords) do

            if pn:find(w, 1, true) then bonus = bonus + 15 break end

        end

        cur = cur.Parent

        d = d + 1

    end

    sc = sc + math.min(bonus, 30)

    if part.Parent == workspace then sc = sc - 40 end -- прямо в корне мира: часто стоит на месте

    return sc

end



-- Сканируем мир и возвращаем список кандидатов { inst, score, path }

-- (не чаще раза в 2 сек; при пустом результате тоже запоминаем, чтобы не сканировать каждый кадр)

local anchorScan = { at = -10, list = {}, weak = nil }

local function scanAnchors(force)

    if not force and os.clock() - anchorScan.at < 2 then return anchorScan.list, anchorScan.weak end

    anchorScan.at = os.clock()

    local list, weak, weakVol = {}, nil, 0

    local numericCount = {}

    local n = 0

    local all = workspace:GetDescendants()

    for _, d in ipairs(all) do

        n = n + 1

        if n > 25000 then break end

        if d:IsA("BasePart") and d.Parent and tonumber(d.Name) then

            numericCount[d.Parent] = (numericCount[d.Parent] or 0) + 1

        end

    end

    n = 0

    for _, d in ipairs(all) do

        n = n + 1

        if n > 25000 then break end

        if d:IsA("BasePart") and d.Anchored and not d:IsA("Terrain") then

            local sc = anchorScore(d, numericCount[d.Parent])

            if sc >= 45 then

                if not anchorExcluded(d) then

                    local p = pathFromWorkspace(d)

                    if p then list[#list + 1] = { inst = d, score = sc, path = p, key = table.concat(p, "/") } end

                end

            elseif d.CanCollide and d.Parent ~= workspace then

                -- запасной вариант без имён: самая большая закреплённая деталь (основание карты)

                local sz = d.Size

                local vol = sz.X * sz.Y * sz.Z

                local ln = d.Name:lower()

                if vol > weakVol and math.max(sz.X, sz.Y, sz.Z) < 1500 and not ln:find("baseplate", 1, true)

                    and not ln:find("sky", 1, true) and not anchorExcluded(d) then

                    local p = pathFromWorkspace(d)

                    if p then weak, weakVol = { inst = d, score = 0, path = p, key = table.concat(p, "/") }, vol end

                end

            end

        end

    end

    table.sort(list, function(x, y)

        if x.score ~= y.score then return x.score > y.score end

        if #x.path ~= #y.path then return #x.path < #y.path end

        return x.key < y.key

    end)

    anchorScan.list, anchorScan.weak = list, weak

    return list, weak

end



local function pathValid(p)

    return type(p) == "table" and #p > 0

end



AnchorPref.locked = function() return false end -- переопределяется ниже: во время записи / повтора якорь менять нельзя

AnchorPref.upgradeAt = 0



local function currentAnchor()

    if anchorPart and anchorPart.Parent then

        -- слабый якорь (корневой Spawn / самая большая деталь) пересматриваем раз в 3 сек: вдруг уже загрузилась настоящая карта

        local weakQ = (anchorQuality == "root" or anchorQuality == "weak")

        if not weakQ or os.clock() - AnchorPref.upgradeAt < 3 or AnchorPref.locked() then

            local cf = anchorCFOf(anchorPart)

            if cf then return cf, anchorName end

        else

            AnchorPref.upgradeAt = os.clock()

        end

    end

    anchorPart, anchorName, anchorPath, anchorQuality = nil, nil, nil, nil



    local function take(inst, quality)

        if not inst or not (inst:IsA("BasePart") or inst:IsA("Model")) then return nil end

        local cf = anchorCFOf(inst)

        if not cf then return nil end

        anchorPart, anchorQuality = inst, quality

        anchorPath = pathFromWorkspace(inst)

        anchorName = anchorPath and table.concat(anchorPath, ".") or inst.Name

        return cf, anchorName

    end



    -- 1) якорь, записанный в макросе (при повторе)

    if pathValid(AnchorPref.path) then

        local cf, nm = take(resolveFrom(workspace, AnchorPref.path), "macro")

        if cf then return cf, nm end

    end

    -- 2) якорь, выбранный вручную (Settings → Anchor)

    if pathValid(cfg.anchorPath) then

        local cf, nm = take(resolveFrom(workspace, cfg.anchorPath), "manual")

        if cf then return cf, nm end

    end

    -- 3) игра сама указывает точку спавна: ObjectValue Spawn / Start в ReplicatedStorage (у OFNTD Values.Spawn)

    do

        local want = { spawn = true, start = true, spawnpoint = true, startpoint = true }

        local holders = { ReplicatedStorage }

        for _, n in ipairs(merged("state")) do

            local f = ReplicatedStorage:FindFirstChild(n)

            if f then holders[#holders + 1] = f end

        end

        for _, h in ipairs(holders) do

            for _, ch in ipairs(h:GetChildren()) do

                if ch:IsA("ObjectValue") and want[ch.Name:lower()] then

                    local v = ch.Value

                    if v and v:IsDescendantOf(workspace) and not (v:IsA("BasePart") and not v.Anchored) then

                        local cf, nm = take(v, "game")

                        if cf then return cf, nm end

                    end

                end

            end

        end

    end

    -- 4) известные имена (профиль игры и общий список)

    for _, path in ipairs(merged("anchors")) do

        local cf, nm = take(resolveFrom(workspace, path), "named")

        if cf then return cf, nm end

    end

    -- 5) автопоиск по названиям и структуре карты

    local list, weak = scanAnchors(false)

    for _, c in ipairs(list) do

        if c.inst.Parent then

            local cf, nm = take(c.inst, "scan")

            if cf then return cf, nm end

        end

    end

    -- 6) корневые Spawn / SpawnLocation: могут стоять на месте (поэтому почти последний вариант)

    for _, path in ipairs(GENERIC.anchorsLast) do

        local inst = resolveFrom(workspace, path)

        if inst and inst:IsA("BasePart") and not inst.Anchored then inst = nil end

        local cf, nm = take(inst, "root")

        if cf then return cf, nm end

    end

    -- 7) самая большая деталь карты

    if weak and weak.inst.Parent then

        local cf, nm = take(weak.inst, "weak")

        if cf then return cf, nm end

    end

    return nil

end



-- сбросить выбранный якорь (смена макроса / начало записи): path = якорь из макроса или nil

-- отпечаток карты: корень якоря + число объектов в его папках + размер якоря. У разных карт он разный,

-- поэтому макрос от одной карты не запустит движение на другой

mapSigFn = function()

    if not currentAnchor() or not anchorPart or not anchorPath then return nil end

    local root = workspace:FindFirstChild(anchorPath[1])

    if not root then return nil end

    local cnt = 0

    cnt = #root:GetChildren() -- только верхний уровень: глубже число объектов меняется по ходу матча

    local sz = anchorPart:IsA("BasePart") and anchorPart.Size or Vector3.zero

    return ("sig:%s:%d:%.1f,%.1f,%.1f"):format(table.concat(anchorPath, "."), cnt, sz.X, sz.Y, sz.Z)

end



local function resetAnchor(path)

    AnchorPref.path = pathValid(path) and path or nil

    anchorPart, anchorName, anchorPath, anchorQuality = nil, nil, nil, nil

    anchorScan.at = -10

end



local function anchorQualityText(q)

    return ({ macro = "из макроса", manual = "вручную", game = "указано игрой", named = "по имени", scan = "автопоиск",

              root = "корневой Spawn (может стоять на месте!)", weak = "по размеру детали (ненадёжно)" })[q or ""] or "нет"

end



-- якорь макроса из файла (в старых макросах был только текст «Map.Spawn»)

local function macroAnchorPath(macro)

    if type(macro) ~= "table" then return nil end

    if pathValid(macro.AnchorPath) then return macro.AnchorPath end

    if type(macro.Anchor) == "string" and macro.Anchor ~= "" then return splitPath(macro.Anchor) end

    return nil

end



---------------------------------------------------------------------

-- Спавны (ТОЛЬКО вкладка OFNTD): запоминаем, у какого спавна стоит персонаж,

-- а при Play остальные спавны удаляются (у вкладки Universal TD ничего не удаляется)

---------------------------------------------------------------------

local function spawnList()

    local troops, ghosts = towersFolder(), ghostFolders()

    local out = {}

    for _, d in ipairs(workspace:GetDescendants()) do

        if d:IsA("BasePart") and (d:IsA("SpawnLocation") or (d.Anchored and d.Name:lower():match("^spawn%d*$"))) then

            local bad, cur, depth = false, d.Parent, 0

            while cur and cur ~= workspace and depth < 24 do

                depth = depth + 1

                if cur == troops or (cur:IsA("Model") and cur:FindFirstChildOfClass("Humanoid")) then bad = true break end

                for _, g in ipairs(ghosts) do

                    if cur == g then bad = true break end

                end

                if bad then break end

                cur = cur.Parent

            end

            if not bad then

                local p = pathFromWorkspace(d)

                if p then out[#out + 1] = { inst = d, path = p, key = table.concat(p, "/") } end

            end

        end

    end

    table.sort(out, function(a, b) return a.key < b.key end)

    for i, v in ipairs(out) do v.index = i end

    return out

end



-- какой спавн ближе всего к персонажу (там он заспавнился / телепортировался) -> запись для макроса

local SpawnLock = {}

function SpawnLock.remember()

    local char = LocalPlayer.Character

    local hrp = char and char:FindFirstChild("HumanoidRootPart")

    if not hrp then return nil, "персонаж не найден" end

    local list = spawnList()

    if #list == 0 then return nil, "спавнов на карте не найдено" end

    local best, bd

    for _, sp in ipairs(list) do

        local d = (sp.inst.Position - hrp.Position).Magnitude

        if not bd or d < bd then best, bd = sp, d end

    end

    return { Name = best.inst.Name, Path = best.path, Index = best.index, Count = #list,

             Class = best.inst.ClassName, Dist = r3(bd) }, nil

end



-- оставить запомненный спавн, остальные удалить. Возвращает: сколько удалено, ошибка, имя оставленного

function SpawnLock.apply(sl)

    if type(sl) ~= "table" then return 0, "нет данных о спавне" end

    local list = spawnList()

    if #list == 0 then return 0, "спавнов на карте нет" end

    local keep

    if pathValid(sl.Path) then

        local inst = resolveFrom(workspace, sl.Path)

        for _, sp in ipairs(list) do

            if sp.inst == inst then keep = sp break end

        end

    end

    if not keep and sl.Name then

        for _, sp in ipairs(list) do

            if sp.inst.Name == sl.Name then keep = sp break end

        end

    end

    if not keep and sl.Index and sl.Count == #list and list[sl.Index] then keep = list[sl.Index] end

    if not keep then return 0, "нужный спавн («" .. tostring(sl.Name) .. "») не найден — ничего не удалено" end

    local removed = 0

    for _, sp in ipairs(list) do

        if sp ~= keep and sp.inst ~= anchorPart then -- точку отсчёта карты (якорь) не трогаем

            if pcall(function() sp.inst:Destroy() end) then removed = removed + 1 end

        end

    end

    return removed, nil, keep.inst.Name

end



local Space = { mode = "World" } -- "Map" = координаты относительно якоря карты

local function relCF(cf)

    if Space.mode == "Map" then

        local a = currentAnchor()

        if a then return a:ToObjectSpace(cf) end

    end

    return cf

end

local function relPt(v)

    if Space.mode == "Map" then

        local a = currentAnchor()

        if a then v = a:PointToObjectSpace(v) end

    end

    return { r3(v.X), r3(v.Y), r3(v.Z) }

end

local function relVec(v)

    if Space.mode == "Map" then

        local a = currentAnchor()

        if a then v = a:VectorToObjectSpace(v) end

    end

    return { r3(v.X), r3(v.Y), r3(v.Z) }

end



---------------------------------------------------------------------

-- Макро-файлы

---------------------------------------------------------------------

local function sanitize(name)

    name = tostring(name or "")

    name = name:gsub("[\\/:%*%?\"<>|%c]", "")

    name = name:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", "_")

    return name

end



local function macroPath(name) return MACROS_DIR .. "/" .. name .. ".json" end

local function macroBak(name)  return MACROS_DIR .. "/" .. name .. ".bak" end



local function listMacros(dir)

    local out = {}

    if FS_OK and listfiles then

        local ok, files = pcall(listfiles, dir or MACROS_DIR)

        if ok and files then

            for _, f in ipairs(files) do

                local n = tostring(f):match("([^/\\]+)%.json$")

                if n then out[#out + 1] = n end

            end

        end

    end

    table.sort(out)

    return out

end



local function toHex(str)

    return (str:gsub(".", function(c) return ("%02x"):format(c:byte()) end))

end



-- Очистка данных перед JSON: NaN/inf, «битые» строки, смешанные таблицы, чужие типы

local function cleanValue(v, depth)

    depth = depth or 0

    if depth > 24 then return nil end

    local t = type(v)

    if t == "number" then

        if v ~= v or v == math.huge or v == -math.huge then return 0 end

        return v

    elseif t == "string" then

        if utf8.len(v) == nil then return "bin:" .. toHex(v) end

        return v

    elseif t == "boolean" then

        return v

    elseif t == "table" then

        local n = #v

        local out = {}

        if n > 0 then

            for i = 1, n do

                local c = cleanValue(v[i], depth + 1)

                if c == nil then c = false end

                out[i] = c

            end

        else

            for k, val in pairs(v) do

                local c = cleanValue(val, depth + 1)

                if c ~= nil then out[tostring(k)] = c end

            end

        end

        return out

    end

    return nil

end



-- возвращает json, примечание  |  nil, текст ошибки

local function encodeSafe(data)

    local ok, json = pcall(function() return HttpService:JSONEncode(data) end)

    if ok then return json end

    local firstErr = tostring(json)

    local cleaned = cleanValue(data)

    local ok2, json2 = pcall(function() return HttpService:JSONEncode(cleaned) end)

    if ok2 then return json2, "данные очищены" end

    if type(cleaned) == "table" and type(cleaned.Actions) == "table" then

        local keep = {}

        for _, a in ipairs(cleaned.Actions) do

            if type(a) == "table" and a.Kind ~= "Remote" then keep[#keep + 1] = a end

        end

        cleaned.Actions = keep

        local ok3, json3 = pcall(function() return HttpService:JSONEncode(cleaned) end)

        if ok3 then return json3, "без Remote-действий (их не удалось закодировать)" end

    end

    return nil, firstErr

end



-- возвращает true/false, сообщение

local function saveMacro(name, data)

    if not FS_OK then return false, "executor без writefile" end

    local json, note = encodeSafe(data)

    if not json then return false, "JSON: " .. tostring(note) end



    local path = macroPath(name)

    -- .bak = предыдущая версия файла (если была), иначе копия текущей

    local bak = json

    local okExists, exists = pcall(isfile, path)

    if okExists and exists then

        local okr, old = pcall(readfile, path)

        if okr and old and #old > 50 then bak = old end

    end

    pcall(writefile, macroBak(name), bak)



    local okw, err = pcall(writefile, path, json)

    if okw then return true, note end

    -- запасной файл, если основной записать не вышло

    local alt = MACROS_DIR .. "/" .. name .. "_" .. os.time() .. ".json"

    local oka = pcall(writefile, alt, json)

    if oka then return true, "основной файл не записался, сохранено как " .. alt end

    return false, "writefile: " .. tostring(err)

end



local function loadMacro(name)

    if not name or name == "" or name == NO_MACRO then return nil end

    return readJson(macroPath(name), nil)

end



local function newMacroData(name)

    local vp = viewport()

    return {

        Name = name, Game = GAME_KEY, GameName = GAME_NAME, Version = 2, Created = os.time(),

        Device = pcMode() and "PC" or "Mobile",

        Viewport = { X = vp.X, Y = vp.Y },

        TimeOrigin = "Start", TimeBasis = "Seconds",

        Duration = 0, ActionCount = 0, Actions = {},

    }

end



local function createMacro(name)

    name = sanitize(name)

    if name == "" then notify("Macros", "Введи название макроса", 3) return nil end

    if FS_OK and isfile(macroPath(name)) then notify("Macros", "«" .. name .. "» уже существует", 3) return nil end

    local okc, errc = saveMacro(name, newMacroData(name))

    if not okc then notify("Macros", "Не удалось создать файл: " .. tostring(errc), 5) return nil end

    notify("Macros", "Создан: " .. name, 3)

    return name

end



---------------------------------------------------------------------

-- Поиск целей клика: GUI-кнопка / точка в мире / юнит

---------------------------------------------------------------------

local rayParams = RaycastParams.new()

rayParams.FilterType = Enum.RaycastFilterType.Exclude



local function guiPathOf(obj)

    local p, cur = {}, obj

    while cur and cur ~= PlayerGui do

        table.insert(p, 1, cur.Name)

        cur = cur.Parent

    end

    if cur ~= PlayerGui then return nil end

    return p

end



-- реальные элементы интерфейса, а не прозрачные контейнеры

local function meaningful(o)

    if o:IsA("GuiButton") then return true end

    if o:IsA("TextLabel") then return o.Text ~= "" end

    if o:IsA("ImageLabel") then return o.ImageTransparency < 1 end

    return o.BackgroundTransparency < 1

end



-- возвращает путь к самому «точному» элементу под курсором и смещение внутри него

local function guiTargetAt(x, y)

    local vp = viewport()

    local inset = GuiService:GetGuiInset()

    local best, bestBtn

    for _, ignore in ipairs({ false, true }) do

        local ok, list = pcall(function()

            return PlayerGui:GetGuiObjectsAtPosition(x, ignore and y or (y - inset.Y))

        end)

        if ok and list then

            for _, o in ipairs(list) do

                local sg = o:FindFirstAncestorOfClass("ScreenGui")

                local sz = o.AbsoluteSize

                if sg and sg.Name:sub(1, 4) ~= "BHL_" and sg.Name ~= "TouchGui" and sg.IgnoreGuiInset == ignore and sz.X > 0 and sz.Y > 0

                    and sz.X < vp.X * 0.6 and sz.Y < vp.Y * 0.6 and meaningful(o) then

                    local area = sz.X * sz.Y

                    local item = { o = o, a = area, gy = ignore and y or (y - inset.Y) }

                    if o:IsA("GuiButton") and (not bestBtn or area < bestBtn.a) then bestBtn = item end

                    if not best or area < best.a then best = item end

                end

            end

        end

    end

    local pick = bestBtn or best

    if not pick then return nil end

    local o = pick.o

    local ap, sz = o.AbsolutePosition, o.AbsoluteSize

    local ox = math.clamp((x - ap.X) / sz.X, 0, 1)

    local oy = math.clamp((pick.gy - ap.Y) / sz.Y, 0, 1)

    return guiPathOf(o), { r3(ox), r3(oy) }

end



local function worldInfo(x, y)

    local cam = workspace.CurrentCamera

    if not cam then return nil end

    local ok, res = pcall(function()

        local filter = {}

        local char = LocalPlayer.Character

        if char then filter[#filter + 1] = char end

        for _, gf in ipairs(ghostFolders()) do filter[#filter + 1] = gf end

        rayParams.FilterDescendantsInstances = filter

        local ray = cam:ViewportPointToRay(x, y)

        local hit = workspace:Raycast(ray.Origin, ray.Direction * 2000, rayParams)

        local pt = hit and hit.Position or (ray.Origin + ray.Direction * 500)

        local info = { Pos = relPt(pt) }

        local troops = towersFolder()

        if hit and troops then

            local cur = hit.Instance

            while cur and cur ~= workspace do

                if cur.Parent == troops then

                    local pv = cur:GetPivot().Position

                    info.Model = cur

                    info.UnitPos = relPt(pv)

                    info.Off = relVec(pt - pv)

                    break

                end

                cur = cur.Parent

            end

        end

        return info

    end)

    return ok and res or nil

end



-- Вид действия по GUI-элементу

local function classifyGui(path)

    local s = table.concat(path, "/"):lower()

    if s:find("autoskip", 1, true) then return "AutoSkip" end

    if s:find("skip", 1, true) then return "Skip" end

    if s:find("vote", 1, true) or s:find("modif", 1, true) or s:find("difficulty", 1, true) or s:find("mutator", 1, true)

        or s:find("choose", 1, true) or s:find("perk", 1, true) or s:find("boon", 1, true) or s:find("curse", 1, true) then return "Vote" end

    if s:find("playagain", 1, true) or s:find("replay", 1, true) or s:find("retry", 1, true) or s:find("again", 1, true) then return "PlayAgain" end

    if s:find("lobby", 1, true) or s:find("leave", 1, true) then return "Lobby" end

    if s:find("upgrade", 1, true) then return "Upgrade" end

    if s:find("sell", 1, true) then return "Sell" end

    if s:find("target", 1, true) then return "Target" end

    if s:find("troop%d") or s:find("unit%d") or s:find("tower%d") or s:find("slot", 1, true) or s:find("hotbar", 1, true) then return "Slot" end

    return "Click"

end



---------------------------------------------------------------------

-- Ввод (воспроизведение): Roblox / Human / Touch

---------------------------------------------------------------------

local HUMAN_OK = (mousemoveabs and mouse1press and mouse1release) and true or false

local function humanMode()

    return cfg.clickMode == "Human" and HUMAN_OK and pcMode()

end



local VK = {

    Space = 0x20, Return = 0x0D, Tab = 0x09, Backspace = 0x08, Escape = 0x1B,

    LeftShift = 0xA0, RightShift = 0xA1, LeftControl = 0xA2, RightControl = 0xA3,

    LeftAlt = 0xA4, RightAlt = 0xA5, Left = 0x25, Up = 0x26, Right = 0x27, Down = 0x28,

    Delete = 0x2E, End = 0x23, Home = 0x24, PageUp = 0x21, PageDown = 0x22, Insert = 0x2D,

    Backquote = 0xC0, Minus = 0xBD, Equals = 0xBB, Comma = 0xBC, Period = 0xBE, Slash = 0xBF,

    One = 0x31, Two = 0x32, Three = 0x33, Four = 0x34, Five = 0x35,

    Six = 0x36, Seven = 0x37, Eight = 0x38, Nine = 0x39, Zero = 0x30,

}

local function vkOf(kc)

    local n = kc.Name

    if #n == 1 and n:match("%a") then return string.byte(n:upper()) end

    local f = n:match("^F(%d+)$")

    if f and tonumber(f) >= 1 and tonumber(f) <= 12 then return 0x6F + tonumber(f) end

    return VK[n]

end



local heldKeys = {}



local function sendKey(kc, down)

    local vk = humanMode() and keypress and keyrelease and vkOf(kc)

    if vk then

        pcall(down and keypress or keyrelease, vk)

    elseif VIM then

        pcall(function() VIM:SendKeyEvent(down, kc, false, game) end)

    end

end



local function sendMouse(button, down, pos)

    local hp, hr

    if button == 1 then hp, hr = mouse1press, mouse1release

    elseif button == 2 then hp, hr = mouse2press, mouse2release end

    if humanMode() and hp and hr then

        pcall(mousemoveabs, pos.X, pos.Y)

        pcall(down and hp or hr)

    elseif VIM then

        pcall(function()

            VIM:SendMouseMoveEvent(pos.X, pos.Y, game)

            VIM:SendMouseButtonEvent(pos.X, pos.Y, button - 1, down, game, 0)

        end)

    end

end



local function sendMove(pos)

    if humanMode() then

        pcall(mousemoveabs, pos.X, pos.Y)

    elseif VIM then

        pcall(function() VIM:SendMouseMoveEvent(pos.X, pos.Y, game) end)

    end

end



local function sendWheel(pos, d)

    if humanMode() and mousescroll then

        pcall(mousescroll, d > 0 and 120 or -120)

    elseif VIM then

        pcall(function() VIM:SendMouseWheelEvent(pos.X, pos.Y, d > 0, game) end)

    end

end



local markerGui

local function marker(pos, color)

    if not cfg.showMarkers or not pos then return end

    pcall(function()

        if not markerGui or not markerGui.Parent then

            markerGui = Instance.new("ScreenGui")

            markerGui.Name = "BHL_Marker"

            markerGui.IgnoreGuiInset = true

            markerGui.ResetOnSpawn = false

            markerGui.DisplayOrder = 2147483000

            markerGui.Parent = PlayerGui

        end

        local f = Instance.new("Frame")

        f.Size = UDim2.fromOffset(16, 16)

        f.AnchorPoint = Vector2.new(0.5, 0.5)

        f.Position = UDim2.fromOffset(pos.X, pos.Y)

        f.BackgroundColor3 = color

        f.BorderSizePixel = 0

        f.Active = false

        pcall(function() f.Interactable = false end)

        local c = Instance.new("UICorner")

        c.CornerRadius = UDim.new(1, 0)

        c.Parent = f

        f.Parent = markerGui

        game:GetService("Debris"):AddItem(f, 0.6)

    end)

end



local heldClicks = {}



local function pressDown(a, pos)

    local useTouch = (not pcMode()) and VIM and a.Button == 1 and not humanMode()

    a._touch = false

    if useTouch then

        a._touch = pcall(function() VIM:SendTouchEvent(1, 0, pos.X, pos.Y) end)

    end

    if not a._touch then sendMouse(a.Button, true, pos) end

    a._down = true

    heldClicks[a] = true

    marker(pos, Color3.fromRGB(255, 50, 50))

end



local function pressUp(a)

    if not a._down then return end

    local pos = a._pos

    if a._touch then

        pcall(function() VIM:SendTouchEvent(1, 2, pos.X, pos.Y) end)

    else

        sendMouse(a.Button, false, pos)

    end

    a._down = false

    heldClicks[a] = nil

end



---------------------------------------------------------------------

-- Запись

---------------------------------------------------------------------

local Recorder = {

    active = false, armed = false, starting = false, t0 = 0, actions = {},

    pendClick = {}, pendKey = {}, unitKey = {}, nextKey = 0,

    selectedKey = nil, lastWorld = nil, lastWorldClock = 0,

    lastMove = nil, lastCam = nil, lastFov = nil,

    lastMouseT = -1, lastMouseX = -100, lastMouseY = -100,

    conns = {}, waveStart = 0, snapshot = nil,

    seen = 0, skipped = { ui = 0, touch = 0, err = 0 },

}

local Replay = { space = "World", playing = false, token = 0, sameView = false, cross = false, cal = Vector2.new(0, 0), moveEnabled = false, anchorUntil = 0, t0 = 0 }



AnchorPref.locked = function() return Recorder.active or Replay.playing or false end



local function nowSec() return math.floor((os.clock() - Recorder.t0) * 1000 + 0.5) / 1000 end



-- light = true: только Time (Move / Camera / Mouse / State). Иначе + Wave, WaveTime, Money

local function addAction(a, light)

    a.Time = nowSec()

    if not light then

        a.Wave = curWave()

        a.WaveTime = r3(os.clock() - Recorder.waveStart) -- секунда внутри текущей волны

        local m = getMoney()

        if m then a.Money = m end

    end

    Recorder.actions[#Recorder.actions + 1] = a

    return a

end



local function unitKeyFor(model)

    local k = Recorder.unitKey[model]

    if not k then

        Recorder.nextKey = Recorder.nextKey + 1

        k = "T" .. Recorder.nextKey

        Recorder.unitKey[model] = k

    end

    return k

end



-- Rayfield: ищем окно где бы оно ни лежало (gethui / CoreGui / PlayerGui)

local function guiRoots()

    local roots = {}

    pcall(function() if gethui then roots[#roots + 1] = gethui() end end)

    pcall(function() roots[#roots + 1] = game:GetService("CoreGui") end)

    roots[#roots + 1] = PlayerGui

    return roots

end



-- какие ScreenGui существовали ДО загрузки Rayfield (чтобы потом найти новые = его окно)

local function snapshotGuis()

    local set = {}

    for _, r in ipairs(guiRoots()) do

        pcall(function() for _, g in ipairs(r:GetChildren()) do set[g] = true end end)

    end

    return set

end



local rfKnown = {}

local function markRayfieldGuis(before)

    for _, r in ipairs(guiRoots()) do

        pcall(function()

            for _, g in ipairs(r:GetChildren()) do

                if not before[g] and g:IsA("ScreenGui") and g.Name:sub(1, 4) ~= "BHL_"

                    and (g:FindFirstChild("Main") or g.Name:find("Rayfield")) then

                    rfKnown[g] = true

                end

            end

        end)

    end

end



local rfGui

local function findRayfield()

    for g in pairs(rfKnown) do

        if g.Parent then rfGui = g return g end

    end

    if rfGui and rfGui.Parent then return rfGui end

    rfGui = nil

    for _, root in ipairs(guiRoots()) do

        pcall(function()

            for _, g in ipairs(root:GetChildren()) do

                if g:IsA("ScreenGui") and g.Name:sub(1, 4) ~= "BHL_" then

                    local m = g:FindFirstChild("Main")

                    if m and (m:FindFirstChild("Topbar") or g.Name:find("Rayfield")) then rfGui = g return end

                end

            end

        end)

        if rfGui then return rfGui end

    end

    return nil

end



-- Скрываем Rayfield на время записи / воспроизведения и возвращаем после.

-- Сторож каждые 0.25 с повторно скрывает окно, если оно само включилось.

local rfPrev

local rfHideToken = 0

local function hideRayfield()

    local g = findRayfield()

    if g then

        if rfPrev == nil then rfPrev = g.Enabled end

        g.Enabled = false

    end

    if Rayfield then pcall(function() Rayfield:SetVisibility(false) end) end

    rfHideToken = rfHideToken + 1

    local tok = rfHideToken

    task.spawn(function()

        while rfHideToken == tok and State.Alive and (Recorder.active or Replay.playing) do

            local gg = findRayfield()

            if gg and gg.Enabled then gg.Enabled = false end

            task.wait(0.25)

        end

    end)

end

local function restoreRayfield()

    rfHideToken = rfHideToken + 1

    local g = findRayfield()

    if g and rfPrev ~= nil then g.Enabled = rfPrev end

    rfPrev = nil

    if Rayfield then pcall(function() Rayfield:SetVisibility(true) end) end

end



-- Плашка «● REC» / «▶ PLAY» — наша собственная, кликабельна как «Стоп» (нужна на телефоне).

-- Клики по ней не записываются.

local recGui, recBtn, posBtn

local ovNote, ovNoteUntil = nil, 0

local function overlayNote(text, secs)

    ovNote, ovNoteUntil = text, os.clock() + (secs or 3)

    print("[BHL] " .. tostring(text))

    pcall(function() if recBtn then recBtn.Text = text end end)

end



local function hideRecOverlay()

    pcall(function() if recGui then recGui:Destroy() end end)

    recGui, recBtn, posBtn = nil, nil, nil

end



local function showOverlay(kind)

    hideRecOverlay()

    pcall(function()

        local isRec = (kind == "REC")

        recGui = Instance.new("ScreenGui")

        recGui.Name = "BHL_Rec"

        recGui.IgnoreGuiInset = true

        recGui.ResetOnSpawn = false

        recGui.DisplayOrder = 2147483001



        local function mkBtn(w, x, y, color, text)

            local b = Instance.new("TextButton")

            b.Size = UDim2.fromOffset(w, 34)

            b.AnchorPoint = Vector2.new(1, 0)

            b.Position = UDim2.new(1, x, 0, y)

            b.BackgroundColor3 = color

            b.TextColor3 = Color3.new(1, 1, 1)

            b.Font = Enum.Font.GothamBold

            b.TextSize = 15

            b.Text = text

            local c = Instance.new("UICorner")

            c.CornerRadius = UDim.new(0, 8)

            c.Parent = b

            b.Parent = recGui

            return b

        end



        local b = mkBtn(270, -10, 10, isRec and Color3.fromRGB(170, 25, 25) or Color3.fromRGB(30, 130, 60), isRec and "● REC" or "▶ PLAY")

        recBtn = b

        if isRec and not TABS[State.mode].spawnLock then

            -- POS: сохранить текущую позицию персонажа (точка маршрута) — F6 на ПК

            posBtn = mkBtn(270, -10, 50, Color3.fromRGB(40, 90, 170), pcMode() and "POSITION (F6)" or "POSITION")

            posBtn.Activated:Connect(function() Recorder.addPosition() end)

        end

        recGui.Parent = PlayerGui



        b.Activated:Connect(function()

            if isRec then

                if Recorder.active or Recorder.armed then Recorder.stop(false) end

            else

                if Replay.playing then Replay.stop() end

            end

        end)

        local t0 = os.clock()

        task.spawn(function()

            while recBtn == b do

                local alive = (isRec and (Recorder.active or Recorder.armed)) or ((not isRec) and Replay.playing)

                if not alive then break end

                if ovNote and os.clock() < ovNoteUntil then

                    b.Text = ovNote

                elseif isRec and Recorder.armed then

                    b.Text = "● REC · жду POSITION"

                else

                    local sec = math.floor(os.clock() - (isRec and Recorder.t0 or t0))

                    local key = pcMode() and (isRec and "F8" or "F5") or "STOP"

                    b.Text = ("%s %d:%02d  [%s]"):format(isRec and "● REC" or "▶ PLAY", sec // 60, sec % 60, key)

                end

                task.wait(0.4)

            end

        end)

    end)

end



local function overBtn(btn, x, y)

    if not btn or not btn.Parent then return false end

    local ap, sz = btn.AbsolutePosition, btn.AbsoluteSize

    return x >= ap.X - 4 and x <= ap.X + sz.X + 4 and y >= ap.Y - 4 and y <= ap.Y + sz.Y + 4

end



local function overRec(x, y)

    return overBtn(recBtn, x, y) or overBtn(posBtn, x, y)

end



-- клик по нашей плашке или по открытому окну Rayfield

local function overUI(x, y)

    if overRec(x, y) then return true end

    local g = findRayfield()

    if not g or not g.Enabled then return false end

    local main = g:FindFirstChild("Main")

    if not main or not main.Visible then return false end

    local pos, size = main.AbsolutePosition, main.AbsoluteSize

    local inset = GuiService:GetGuiInset()

    for _, off in ipairs({ Vector2.new(0, 0), inset }) do

        local p = pos + off

        if x >= p.X - 6 and x <= p.X + size.X + 6 and y >= p.Y - 6 and y <= p.Y + size.Y + 6 then

            return true

        end

    end

    return false

end



---------------------------------------------------------------------

-- Remote: запись вызовов сервера (точнее кликов — не зависит от экрана)

---------------------------------------------------------------------

local function instPath(inst)

    local p, cur = {}, inst

    while cur and cur ~= game do

        local n = cur.Name

        if n == LocalPlayer.Name then n = "%LP%" end

        table.insert(p, 1, n)

        cur = cur.Parent

    end

    if cur ~= game then return nil end

    return p

end



local function resolvePath(p)

    local cur = game

    for _, n in ipairs(p) do

        if n == "%LP%" then n = LocalPlayer.Name end

        cur = cur and cur:FindFirstChild(n)

        if not cur then return nil end

    end

    return cur

end



local function unitModelOf(inst)

    local troops = towersFolder()

    if not troops then return nil end

    local cur = inst

    while cur and cur ~= workspace do

        if cur.Parent == troops then return cur end

        cur = cur.Parent

    end

    return nil

end



local function findUnit(name, pos)

    local troops = towersFolder()

    if not troops then return nil end

    local want = Vector3.new(pos[1], pos[2], pos[3])

    local best, bestD

    for _, m in ipairs(troops:GetChildren()) do

        local okp, pv = pcall(function() return m:GetPivot().Position end)

        if okp then

            local d = (pv - want).Magnitude

            if d < 8 and (not bestD or d < bestD) and (not name or m.Name == name) then

                best, bestD = m, d

            end

        end

    end

    return best

end



local function ser(v, depth)

    depth = depth or 0

    if depth > 6 then return { t = "nil" } end

    local ty = typeof(v)

    if ty == "nil" then return { t = "nil" }

    elseif ty == "boolean" then return v

    elseif ty == "string" then

        if utf8.len(v) == nil then return { t = "bin", v = (v:gsub(".", function(c) return ("%02x"):format(c:byte()) end)) } end

        return v

    elseif ty == "number" then

        if v ~= v or v == math.huge or v == -math.huge then return { t = "num", v = tostring(v) } end

        return v

    elseif ty == "Vector3" then

        if Space.mode == "Map" and v.Magnitude > 3 then

            local a = currentAnchor()

            if a then local r = a:PointToObjectSpace(v) return { t = "rv3", v = { r.X, r.Y, r.Z } } end

        end

        return { t = "v3", v = { v.X, v.Y, v.Z } }

    elseif ty == "Vector2" then return { t = "v2", v = { v.X, v.Y } }

    elseif ty == "CFrame" then

        if Space.mode == "Map" then

            local a = currentAnchor()

            if a then return { t = "rcf", v = { a:ToObjectSpace(v):GetComponents() } } end

        end

        return { t = "cf", v = { v:GetComponents() } }

    elseif ty == "Color3" then return { t = "c3", v = { v.R, v.G, v.B } }

    elseif ty == "EnumItem" then return { t = "en", v = tostring(v) }

    elseif ty == "Instance" then

        if v == LocalPlayer then return { t = "lp" } end

        local u = unitModelOf(v)

        if u == v then

            local pv = u:GetPivot().Position

            return { t = "unit", key = unitKeyFor(u), name = u.Name, pos = relPt(pv), rel = (Space.mode == "Map") or nil }

        end

        return { t = "inst", p = instPath(v), n = v.Name }

    elseif ty == "table" then

        local n = #v

        local arr, hash = {}, nil

        for i = 1, n do arr[i] = ser(v[i], depth + 1) end

        for k, val in pairs(v) do

            if not (type(k) == "number" and k >= 1 and k <= n and math.floor(k) == k) then

                hash = hash or {}

                hash[#hash + 1] = { ser(k, depth + 1), ser(val, depth + 1) }

            end

        end

        return { t = "tbl", n = n, a = arr, h = hash }

    end

    return { t = "unsup", ty = ty }

end



local function deser(v)

    if type(v) ~= "table" then return v end

    local t = v.t

    if t == "nil" or t == "unsup" then return nil

    elseif t == "num" then return tonumber(v.v)

    elseif t == "bin" then return (tostring(v.v):gsub("%x%x", function(h) return string.char(tonumber(h, 16)) end))

    elseif t == "v3" then return Vector3.new(v.v[1], v.v[2], v.v[3])

    elseif t == "v2" then return Vector2.new(v.v[1], v.v[2])

    elseif t == "cf" then return CFrame.new(unpack(v.v))

    elseif t == "c3" then return Color3.new(v.v[1], v.v[2], v.v[3])

    elseif t == "en" then

        local en, item = tostring(v.v):match("^Enum%.([^%.]+)%.(.+)$")

        local ok, res = pcall(function() return Enum[en][item] end)

        return ok and res or nil

    elseif t == "lp" then return LocalPlayer

    elseif t == "rv3" then

        local a = currentAnchor()

        return a and a:PointToWorldSpace(Vector3.new(v.v[1], v.v[2], v.v[3])) or nil

    elseif t == "rcf" then

        local a = currentAnchor()

        local rc = cfFrom(v.v)

        return (a and rc) and (a * rc) or nil

    elseif t == "unit" then

        local pos = v.pos

        if v.rel then

            local a = currentAnchor()

            if not a then return nil end

            local w = a:PointToWorldSpace(Vector3.new(pos[1], pos[2], pos[3]))

            pos = { w.X, w.Y, w.Z }

        end

        return findUnit(v.name, pos)

    elseif t == "inst" then return v.p and resolvePath(v.p) or nil

    elseif t == "tbl" then

        local out = {}

        for i = 1, (v.n or #v.a) do out[i] = deser(v.a[i]) end

        if v.h then

            for _, kv in ipairs(v.h) do

                local k = deser(kv[1])

                if k ~= nil then out[k] = deser(kv[2]) end

            end

        end

        return out

    end

    return nil

end



local function isExcludedRemotePath(path)

    for _, seg in ipairs(path) do

        local sg = tostring(seg)

        local lsg = sg:lower()

        if sg:find("Test Remotes", 1, true) or sg == "CmdrClient" or sg == "AdminTools"

            or lsg == "adminpanel" or lsg == "admin" or lsg:find("cmdr", 1, true) then return true end

    end

    return false

end



-- логгер вызывается из хука (ставится один раз за сессию, ТОЛЬКО при первой записи)

genv.BHL_RemoteLogger = function(remote, method, ...)

    if not Recorder.active then return end

    local packed = table.pack(...)

    pcall(function()

        if typeof(remote) ~= "Instance" then return end

        local cn = remote.ClassName

        if cn ~= "RemoteEvent" and cn ~= "RemoteFunction" and cn ~= "UnreliableRemoteEvent" then return end

        local path = instPath(remote)

        if not path or isExcludedRemotePath(path) then return end

        local args = {}

        for i = 1, packed.n do args[i] = ser(packed[i]) end

        addAction({ Kind = "Remote", Remote = path, Method = method, N = packed.n, Args = args })

    end)

end



local HOOK_OK = false

local function installHook()

    if genv.BHL_HookInstalled then HOOK_OK = true return true end

    if not (hookmetamethod and getnamecallmethod and newcclosure and checkcaller) then return false end

    local ok = pcall(function()

        local old

        old = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)

            local m = getnamecallmethod()

            if (m == "FireServer" or m == "InvokeServer") and not checkcaller() then

                local lg = genv.BHL_RemoteLogger

                if lg then

                    lg(self, m, ...)

                    if setnamecallmethod then setnamecallmethod(m) end

                end

            end

            return old(self, ...)

        end))

    end)

    if ok then genv.BHL_HookInstalled = true HOOK_OK = true end

    return ok

end



local function simple(v)

    local t = type(v)

    return t == "number" or t == "string" or t == "boolean"

end



local function snapAttrs(model)

    local at, vals = {}, {}

    pcall(function()

        for k, v in pairs(model:GetAttributes()) do

            if simple(v) then at[k] = v end

        end

        for _, c in ipairs(model:GetChildren()) do

            if c:IsA("ValueBase") then

                local ok, v = pcall(function() return c.Value end)

                if ok and simple(v) then vals[c.Name] = v end

            end

        end

    end)

    return at, vals

end



-- слушаем атрибуты и Value-объекты юнита (уровень, цель и т.п.)

local function hookUnit(model)

    local conns = Recorder.conns

    conns[#conns + 1] = model.AttributeChanged:Connect(function(attr)

        if not Recorder.active then return end

        local ok, val = pcall(function() return model:GetAttribute(attr) end)

        if ok and simple(val) then

            addAction({ Kind = "UnitAttr", Key = unitKeyFor(model), Name = model.Name, Attr = attr, Value = val })

        end

    end)

    for _, c in ipairs(model:GetChildren()) do

        if c:IsA("ValueBase") then

            conns[#conns + 1] = c.Changed:Connect(function(nv)

                if Recorder.active and simple(nv) then

                    addAction({ Kind = "UnitValue", Key = unitKeyFor(model), Name = model.Name, Attr = c.Name, Value = nv })

                end

            end)

        end

    end

end



-- Волна, состояние матча, деньги, юниты — пишем всё

local function hookRecorderSources()

    Recorder.waveStart = os.clock()

    local snap = { Wave = curWave(), Money = getMoney(), State = {}, Units = {} }

    local conns = Recorder.conns



    local md = stateFolder()

    if md then

        local wv = waveValue()

        for _, v in ipairs(md:GetChildren()) do

            if v:IsA("ValueBase") then

                local ok, val = pcall(function() return v.Value end)

                if ok and simple(val) then

                    snap.State[v.Name] = val

                    conns[#conns + 1] = v.Changed:Connect(function(nv)

                        if not Recorder.active then return end

                        if v == wv then

                            Recorder.waveStart = os.clock()

                            addAction({ Kind = "Wave", Value = nv })

                        else

                            addAction({ Kind = "State", Name = v.Name, Value = nv }, true)

                        end

                    end)

                end

            end

        end

    end



    local lbl = moneyLabel()

    if lbl then

        conns[#conns + 1] = lbl:GetPropertyChangedSignal("Text"):Connect(function()

            if not Recorder.active then return end

            local m = getMoney()

            if m then addAction({ Kind = "Money", Value = m }, true) end

        end)

    end



    local troops = towersFolder()

    if troops then

        for _, u in ipairs(troops:GetChildren()) do

            local okp, pv = pcall(function() return u:GetPivot().Position end)

            snap.Units[#snap.Units + 1] = {

                Key = unitKeyFor(u), Name = u.Name,

                Pos = okp and relPt(pv) or nil,

            }

            hookUnit(u)

        end

    end

    Recorder.snapshot = snap

end



-- F8 / Record: запись идёт СРАЗУ — клики, клавиши, камера, всё остальное.

-- Где ты стоишь при старте НЕ записывается. Позиция спавна сохраняется только когда

-- нажмёшь POSITION (F6 на ПК / синяя кнопка под REC): первое нажатие = спавн (стартовая

-- позиция макроса), следующие = точки маршрута.

function Recorder.start()

    if Recorder.active or Recorder.starting then return end

    if Recorder.saving then notify("Запись", "Подожди, идёт сохранение…", 2) return end

    if os.clock() < (Recorder.busyUntil or 0) then return end

    if Replay.playing then notify("Запись", "Сначала останови макрос", 3) return end

    local name = pcfg.selectedMacro

    if not name or name == "" or name == NO_MACRO then

        notify("Запись", "Сначала создай и выбери макрос", 3) return

    end

    if not FS_OK then notify("Запись", "Executor без writefile", 4) return end



    Recorder.armed = false

    Recorder.actions, Recorder.pendClick, Recorder.pendKey = {}, {}, {}

    Recorder.unitKey, Recorder.nextKey, Recorder.selectedKey = {}, 0, nil

    Recorder.lastWorld, Recorder.lastMove, Recorder.lastCam, Recorder.lastFov = nil, nil, nil, nil

    Recorder.lastMouseT, Recorder.lastMouseX, Recorder.lastMouseY = -1, -100, -100

    Recorder.conns = {}

    Recorder.seen, Recorder.skipped = 0, { ui = 0, touch = 0, err = 0 }

    Recorder.posCount, Recorder.startPos, Recorder.startPosTime = 0, nil, nil

    -- спавн, заданный раньше кнопкой POSITION (вне записи), сохраняется

    local prev = loadMacro(name)

    local lockTab = TABS[State.mode].spawnLock

    -- вкладка OFNTD: телепорта на старт нет вообще, вместо него запоминается спавн (SpawnLock)

    Recorder.manualStart = (not lockTab and prev and prev.StartPositionManual and type(prev.StartPosition) == "table") and prev.StartPosition or nil

    Recorder.manualSpawn = (lockTab and prev and type(prev.SpawnLock) == "table") and prev.SpawnLock or nil

    Recorder.spawnLock = nil

    Recorder.touchInfo = setmetatable({}, { __mode = "k" })

    if cfg.recordRemote or lockTab then pcall(installHook) end -- OFNTD: Remote нужен всегда (юниты по позициям)



    -- позицию персонажа тут НЕ пишем: запоминаем «исходное» молча (чтобы писать только

    -- реальное движение). Делается ДО любых хуков, поэтому сбой хука его не ломает.

    local char = LocalPlayer.Character

    local hrp = char and char:FindFirstChild("HumanoidRootPart")

    -- пространство координат: относительно карты (если нашли якорь) или мировое.

    -- Якорь выбираем заново (не берём старый из прошлого повтора) и ждём карту до 4 сек, если она ещё грузится.

    Recorder.starting = true

    resetAnchor(nil)

    local anc, ancName = currentAnchor()

    local waitedAnchor = 0

    while (not anc or anchorQuality == "root" or anchorQuality == "weak") and waitedAnchor < 4 and State.Alive do

        task.wait(0.5)

        waitedAnchor = waitedAnchor + 0.5

        anc, ancName = currentAnchor()

    end

    Recorder.starting = false

    Space.mode = anc and "Map" or "World"

    Recorder.spaceUsed, Recorder.anchorName = Space.mode, ancName

    Recorder.anchorPath, Recorder.anchorQuality = anchorPath, anchorQuality

    if hrp then Recorder.lastMove = comps12(relCF(hrp.CFrame)) end

    local cam = workspace.CurrentCamera

    if cam then Recorder.lastCam, Recorder.lastFov = comps12(relCF(cam.CFrame)), r3(cam.FieldOfView) end



    Recorder.t0 = os.clock()

    Recorder.name = name

    Recorder.active = true

    hideRayfield()

    showOverlay("REC")

    if Space.mode ~= "Map" then

        overlayNote("⚠ нет якоря карты — позиции абсолютные", 5)

    elseif anchorQuality == "root" or anchorQuality == "weak" then

        overlayNote("⚠ якорь ненадёжный (" .. anchorQualityText(anchorQuality) .. ") — выбери точку карты в Settings → Anchor", 6)

    end

    print(("[BHL] Якорь карты: %s (%s)"):format(tostring(ancName), anchorQualityText(anchorQuality)))

    if lockTab and pcfg.spawnLock ~= false then

        -- спавн, у которого стоит персонаж прямо сейчас (если он рядом)

        local sl = SpawnLock.remember()

        if sl and sl.Dist <= 80 then Recorder.spawnLock = sl end

    end

    if Recorder.learnTowers then pcall(Recorder.learnTowers) end

    local okh, errh = pcall(hookRecorderSources)

    if not okh then warn("[BHL] hookRecorderSources:", errh) end

    -- камера пишется сразу — от неё зависят клики по карте

    if cam then addAction({ Kind = "Camera", CFrame = Recorder.lastCam, Fov = Recorder.lastFov }, true) end

    notify("Запись", "● ИДЁТ ЗАПИСЬ «" .. name .. "»" .. (lockTab and "" or ". Спавн: кнопка POSITION" .. (pcMode() and " (F6)" or "")), 5)

    setStatus("● Запись: " .. name)

end



-- Стоп: запись выключается СРАЗУ, а тяжёлое сохранение идёт в фоне.

-- Пока идёт сохранение (и ещё пару секунд после) новая запись не стартует —

-- раньше повторное нажатие F8 во время «зависания» запускало запись заново.

function Recorder.stop(byUi, sync)

    if Recorder.armed and not Recorder.active then

        Recorder.armed = false

        hideRecOverlay()

        restoreRayfield()

        notify("Запись", "Запись отменена (позиция не была задана)", 3)

        setStatus("Отменено")

        return

    end

    if not Recorder.active then return end

    Recorder.active = false

    Recorder.saving = true

    Recorder.busyUntil = os.clock() + 3

    hideRecOverlay()

    restoreRayfield()

    Recorder.endT = nowSec()

    for _, c in ipairs(Recorder.conns or {}) do pcall(function() c:Disconnect() end) end

    Recorder.conns = {}

    if sync then -- телепорт: сохраняем сразу, фоновый поток может не успеть

        pcall(Recorder.finish, byUi)

        Recorder.saving = false

        return

    end

    notify("Запись", "■ Остановлено, сохраняю…", 3)

    setStatus("Сохраняю…")

    task.spawn(function()

        task.wait(0.1)

        local ok, err = pcall(Recorder.finish, byUi)

        if not ok then

            warn("[BHL] save error:", err)

            notify("Запись", "Ошибка сохранения: " .. tostring(err):sub(1, 140), 8)

        end

        Recorder.saving = false

        Recorder.busyUntil = os.clock() + 1

    end)

end



function Recorder.finish(byUi)

    local endT = Recorder.endT or nowSec()



    -- закрываем незавершённые нажатия

    for _, a in pairs(Recorder.pendClick) do a.Hold = r3(math.max(endT - a.Time, 0.05)) end

    for _, a in pairs(Recorder.pendKey) do a.Hold = r3(math.max(endT - a.Time, 0.05)) end

    Recorder.pendClick, Recorder.pendKey = {}, {}



    local actions = Recorder.actions

    if byUi then

        -- вырезаем клик по кнопке «Record» (последние 0.6 сек)

        local clean = {}

        for _, a in ipairs(actions) do

            if not (a.Button and a.Time >= endT - 0.6) then clean[#clean + 1] = a end

        end

        actions = clean

    end



    if Recorder.startPos and Recorder.startPosTime then

        local keep = {}

        for _, a in ipairs(actions) do

            if not (a.Kind == "Move" and a.Time < Recorder.startPosTime) then keep[#keep + 1] = a end

        end

        actions = keep

    end



    local stats = {}

    for _, a in ipairs(actions) do stats[a.Kind] = (stats[a.Kind] or 0) + 1 end

    stats.ClicksSeen = Recorder.seen

    stats.ClicksSkippedMenu = Recorder.skipped.ui

    stats.ClicksSkippedTouch = Recorder.skipped.touch

    stats.ClicksFallback = Recorder.skipped.err



    local data = newMacroData(Recorder.name)

    data.Map = mapName()

    data.GameName = GAME_NAME

    data.Space = Recorder.spaceUsed or "World"

    data.Anchor = Recorder.anchorName

    data.AnchorPath = Recorder.anchorPath

    data.AnchorQuality = Recorder.anchorQuality

    data.StartPosition = Recorder.startPos or Recorder.manualStart

    data.StartPositionManual = (data.StartPosition ~= nil) and true or nil -- задана вручную кнопкой POSITION

    data.Tab = State.mode

    if TABS[State.mode].spawnLock then

        data.StartPosition, data.StartPositionManual = nil, nil -- OFNTD: автотелепорта нет

        data.SpawnLock = Recorder.spawnLock or Recorder.manualSpawn

    end

    data.Snapshot = Recorder.snapshot

    data.Stats = stats

    data.Duration = endT

    data.ActionCount = #actions

    data.Actions = actions



    local ok, saveNote = saveMacro(Recorder.name, data)

    if ok then

        notify("Запись", ("■ Сохранено «%s»: %d действий, %.0f сек\nКликов нажато: %d (мимо меню: %d, тач без кнопки: %d)"):format(Recorder.name, #actions, endT, Recorder.seen, Recorder.skipped.ui, Recorder.skipped.touch), 5)

        if saveNote then notify("Запись", "Примечание: " .. tostring(saveNote), 5) end

        if TABS[State.mode].spawnLock then

            if data.SpawnLock then

                notify("Запись", ("Спавн запомнен: «%s» ✔ (при Play остальные спавны удаляются, телепорта нет)"):format(tostring(data.SpawnLock.Name)), 5)

            else

                notify("Запись", "Спавн не запомнен (рядом нет спавнов) — лишние спавны при Play удаляться не будут", 6)

            end

        elseif data.StartPosition then

            notify("Запись", "Спавн в макросе: ✔ (при Play персонаж телепортируется туда)", 5)

        else

            notify("Запись", "⚠ Спавн НЕ сохранён — при Play телепорта не будет. Нажми POSITION во время записи.", 7)

        end

    else

        warn("[BHL] save failed:", saveNote)

        notify("Запись", "Ошибка сохранения: " .. tostring(saveNote):sub(1, 140), 8)

    end

    setStatus(ok and ("Сохранено: %s (%d действий)"):format(Recorder.name, #actions) or "Ошибка сохранения")

    Recorder.actions = {}

end



-- каждый кадр: движение, камера (позиция + FOV)

track(RunService.Heartbeat:Connect(function()

    if not Recorder.active then return end

    local char = LocalPlayer.Character

    local hrp = char and char:FindFirstChild("HumanoidRootPart")

    if hrp then

        local c = comps12(relCF(hrp.CFrame))

        if not sameComps(c, Recorder.lastMove) then

            Recorder.lastMove = c

            addAction({ Kind = "Move", CFrame = c }, true)

        end

    end

    local cam = workspace.CurrentCamera

    if cam then

        local c, fov = comps12(relCF(cam.CFrame)), r3(cam.FieldOfView)

        if not sameComps(c, Recorder.lastCam) or fov ~= Recorder.lastFov then

            Recorder.lastCam, Recorder.lastFov = c, fov

            addAction({ Kind = "Camera", CFrame = c, Fov = fov }, true)

        end

    end

end))



-- ANCHOR (F6 в OFNTD): запомнить деталь карты под персонажем как якорь

function Recorder.setAnchor()

    if Recorder.active or Replay.playing then notify("Anchor", "Stop first", 3) return end

    local char = LocalPlayer.Character

    local hrp = char and char:FindFirstChild("HumanoidRootPart")

    if not hrp then notify("Anchor", "No character", 3) return end

    local filter = { char }

    for _, gf in ipairs(ghostFolders()) do filter[#filter + 1] = gf end

    local inst

    for _ = 1, 5 do

        rayParams.FilterDescendantsInstances = filter

        local hit = workspace:Raycast(hrp.Position, Vector3.new(0, -80, 0), rayParams)

        if not hit then break end

        local m = hit.Instance:FindFirstAncestorOfClass("Model")

        if m and m:FindFirstChildOfClass("Humanoid") then

            filter[#filter + 1] = m

        else

            inst = hit.Instance

            break

        end

    end

    if not inst then notify("Anchor", "No part under you", 3) return end

    local p = pathFromWorkspace(inst)

    if not p then notify("Anchor", "Bad part", 3) return end

    pcfg.anchorPath, cfg.anchorPath = p, p

    resetAnchor(nil)

    writeJson(PLAYER_FILE, PL)

    writeJson(SETTINGS_FILE, cfg)

    saveAll()

    notify("Anchor", "Saved forever: " .. table.concat(p, "."), 4)

end



-- POSITION: при записи — точка маршрута (персонаж придёт сюда при повторе);

-- вне записи — задаёт СТАРТОВУЮ позицию выбранного макроса (персонаж встанет сюда перед запуском)

function Recorder.addPosition()

    local char = LocalPlayer.Character

    local hrp = char and char:FindFirstChild("HumanoidRootPart")

    if not hrp then notify("Position", "Персонаж не найден", 3) return end



    if Recorder.active and TABS[State.mode].spawnLock then

        -- OFNTD: запоминаем спавн (имя / номер), в котором стоит персонаж. Телепорта и точки старта нет

        local sl, err = SpawnLock.remember()

        if not sl then notify("Position", tostring(err), 4) return end

        Recorder.spawnLock = sl

        pcall(function() if posBtn then posBtn:Destroy() end end)

        posBtn = nil

        overlayNote("✔ СПАВН «" .. sl.Name .. "» ЗАПОМНЕН", 2.5)

        notify("Position", ("Спавн «%s» (№%d из %d) запомнен. При Play остальные удаляются"):format(sl.Name, sl.Index, sl.Count), 4)

        return

    end



    if Recorder.active then

        if Recorder.startPos then

            notify("Position", "Спавн уже сохранён", 2)

            return

        end

        -- единственное нажатие = позиция спавна (стартовая позиция макроса); кнопка после него пропадает

        local c = comps12(relCF(hrp.CFrame))

        Recorder.startPos = c

        Recorder.startPosTime = nowSec()

        addAction({ Kind = "Position", Name = "Start", CFrame = c })

        pcall(function() if posBtn then posBtn:Destroy() end end)

        posBtn = nil

        overlayNote("✔ СПАВН СОХРАНЁН", 2.5)

        notify("Position", ("Спавн сохранён (%.0f, %.0f, %.0f). Дальше пишется всё остальное"):format(c[1], c[2], c[3]), 4)

        return

    end



    -- вне записи: задаём стартовую позицию выбранного макроса (в его же системе координат)

    if Recorder.saving or Replay.playing then return end

    local name = pcfg.selectedMacro

    if not name or name == "" or name == NO_MACRO then

        notify("Position", "Сначала создай и выбери макрос", 3) return

    end

    if TABS[State.mode].spawnLock then

        local sl, err = SpawnLock.remember()

        if not sl then notify("Position", tostring(err), 4) return end

        local macro = loadMacro(name) or newMacroData(name)

        macro.SpawnLock = sl

        macro.StartPosition, macro.StartPositionManual = nil, nil

        macro.Tab = State.mode

        local oks, errs = saveMacro(name, macro)

        if oks then

            notify("Position", ("Спавн «%s» (№%d из %d) запомнен в «%s». При Play остальные спавны удаляются"):format(sl.Name, sl.Index, sl.Count, name), 5)

        else

            notify("Position", "Не удалось сохранить: " .. tostring(errs), 6)

        end

        return

    end

    local worldCf = hrp.CFrame

    task.spawn(function()

        local macro = loadMacro(name) or newMacroData(name)

        local hasActions = type(macro.Actions) == "table" and #macro.Actions > 0

        resetAnchor(hasActions and macroAnchorPath(macro) or nil) -- у записанного макроса свой якорь

        local mode

        if macro.Space ~= nil then mode = macro.Space

        elseif hasActions then mode = "World"

        else mode = currentAnchor() and "Map" or "World" end

        local cf = worldCf

        if mode == "Map" then

            local a = currentAnchor()

            if not a then notify("Position", "Нет якоря карты — встань в матче или выбери точку в Settings → Anchor", 5) return end

            cf = a:ToObjectSpace(cf)

            if not hasActions or not pathValid(macro.AnchorPath) then

                macro.AnchorPath, macro.Anchor, macro.AnchorQuality = anchorPath, anchorName, anchorQuality

            end

        end

        local c = comps12(cf)

        macro.StartPosition = c

        macro.StartPositionManual = true

        macro.Space = mode

        macro.Map = macro.Map or mapName()

        local ok, err = saveMacro(name, macro)

        if ok then

            notify("Position", ("Стартовая позиция «%s» сохранена (%s)"):format(name, mode == "Map" and "от карты" or "абсолютная"), 4)

        else

            notify("Position", "Не удалось сохранить: " .. tostring(err), 6)

        end

    end)

end



local function buttonIndex(ut)

    if ut == Enum.UserInputType.MouseButton1 or ut == Enum.UserInputType.Touch then return 1 end

    if ut == Enum.UserInputType.MouseButton2 then return 2 end

    if ut == Enum.UserInputType.MouseButton3 then return 3 end

    return nil

end



-- сборка действия-клика (цель: кнопка GUI / юнит / точка в мире)

local function buildClick(input, ut, b, p, gp)

    local gui, go = guiTargetAt(p.x, p.y)

    -- тач, который съела игра и не привязан к кнопке (джойстик, прыжок) — пропускаем

    if ut == Enum.UserInputType.Touch and gp and not gui then return false end



    local a = { Kind = "Click", Button = b, Hold = 0, Rx = p.rx, Ry = p.ry, X = p.x, Y = p.y }

    if gui then

        a.Gui, a.Go = gui, go

        a.Kind = classifyGui(gui)

        if a.Kind == "Vote" then a.Name = gui[#gui] end

        if a.Kind == "Upgrade" or a.Kind == "Target" or a.Kind == "Sell" then a.Key = Recorder.selectedKey end

    else

        local w = worldInfo(p.x, p.y)

        if w then

            a.Pos = w.Pos

            if w.Model then

                a.Kind = "Select"

                a.Key = unitKeyFor(w.Model)

                a.Name = w.Model.Name

                a.UnitPos, a.Off = w.UnitPos, w.Off

                Recorder.selectedKey = a.Key

            else

                Recorder.lastWorld, Recorder.lastWorldClock = a, os.clock()

            end

        end

    end

    return a

end



local function onInput(input, down, gp)

    if not Recorder.active then return end

    local ut = input.UserInputType



    if ut == Enum.UserInputType.Keyboard then

        if input.KeyCode == Enum.KeyCode.Unknown then return end

        local kn = input.KeyCode.Name

        if pcMode() and (kn == "F8" or kn == "F5" or kn == "F6") then return end

        if UIS:GetFocusedTextBox() then return end

        if down then

            local a = addAction({ Kind = "Key", Key = kn, Hold = 0 })

            Recorder.pendKey[kn] = a

        else

            local a = Recorder.pendKey[kn]

            if a then a.Hold = r3(math.max(nowSec() - a.Time, 0.03)) Recorder.pendKey[kn] = nil end

        end

        return

    end



    local b = buttonIndex(ut)

    if not b then return end

    local p = inputToPos(input)



    if down then

        Recorder.seen = Recorder.seen + 1

        if overUI(p.x, p.y) then

            Recorder.skipped.ui = Recorder.skipped.ui + 1

            return

        end

        local ok, a = pcall(buildClick, input, ut, b, p, gp)

        if ok and a == false then

            Recorder.skipped.touch = Recorder.skipped.touch + 1

            return

        end

        if not ok or not a then

            -- ошибка при разборе цели: клик всё равно записываем (по координатам), чтобы ничего не терять

            Recorder.skipped.err = Recorder.skipped.err + 1

            a = { Kind = "Click", Button = b, Hold = 0, Rx = p.rx, Ry = p.ry, X = p.x, Y = p.y }

        end

        addAction(a)

        -- тач: у каждого пальца своя запись (раньше два пальца затирали друг друга)

        local pkey = (ut == Enum.UserInputType.Touch) and input or b

        Recorder.pendClick[pkey] = a

        if ut == Enum.UserInputType.Touch and not a.Gui and Recorder.touchInfo then

            Recorder.touchInfo[a] = { x = p.x, y = p.y, t = os.clock() }

        end

        marker(Vector2.new(p.x, p.y), Color3.fromRGB(0, 255, 80))

        if a.Kind == "Upgrade" or a.Kind == "Sell" then

            task.delay(0.5, function()

                local m = getMoney()

                if m and a.Money then a.Cost = a.Money - m end -- минус = получили деньги

            end)

        end

    else

        local pkey = (ut == Enum.UserInputType.Touch) and input or b

        local a = Recorder.pendClick[pkey]

        if a then

            Recorder.pendClick[pkey] = nil

            -- касание мира, которое оказалось свайпом (камера) или долгим «ведением» пальца, — это не клик: убираем

            local ti = Recorder.touchInfo and Recorder.touchInfo[a]

            if ti and (a.Kind == "Click" or a.Kind == "Select") then

                local moved = (Vector2.new(p.x, p.y) - Vector2.new(ti.x, ti.y)).Magnitude

                if moved > 16 or (os.clock() - ti.t > 0.7 and moved > 6) then

                    for i = #Recorder.actions, 1, -1 do

                        if Recorder.actions[i] == a then table.remove(Recorder.actions, i) break end

                    end

                    if Recorder.lastWorld == a then Recorder.lastWorld = nil end

                    Recorder.skipped.touch = Recorder.skipped.touch + 1

                    return

                end

            end

            a.Hold = r3(math.max(nowSec() - a.Time, 0.04))

        end

    end

end



-- Юниты: любой новый юнит пишем (UnitAdded), а если он появился сразу после

-- моего клика по земле — этот клик помечается как Place (название, позиция, цена)

do

    local hooked = setmetatable({}, { __mode = "k" })

    local function hookTowers(troops)

        track(troops.ChildAdded:Connect(function(child)

            if not Recorder.active then return end

            local placeA

            local a0 = Recorder.lastWorld

            if a0 and os.clock() - Recorder.lastWorldClock <= 2.5 then

                placeA = a0

                Recorder.lastWorld = nil

            end

            local added = addAction({ Kind = "UnitAdded", Name = child.Name, Key = unitKeyFor(child) })

            task.wait(0.1)

            pcall(function()

                local pv = child:GetPivot().Position

                added.Pos = relPt(pv)

                added.Attrs, added.Values = snapAttrs(child)

                if Recorder.active then hookUnit(child) end

                if placeA then

                    placeA.Kind = "Place"

                    placeA.Name = child.Name

                    placeA.Key = added.Key

                    placeA.UnitPos = added.Pos

                    Recorder.selectedKey = placeA.Key

                    task.delay(0.5, function()

                        local m = getMoney()

                        if m and placeA.Money then placeA.Cost = placeA.Money - m end

                    end)

                end

            end)

        end))

        track(troops.ChildRemoved:Connect(function(child)

            if not Recorder.active then return end

            addAction({ Kind = "UnitRemoved", Name = child.Name, Key = Recorder.unitKey[child] })

        end))

    end



    -- Папка башен может появиться позже или пересоздаваться каждый матч — следим постоянно (дёшево: всё в кэше)

    task.spawn(function()

        while State.Alive do

            local troops = towersFolder()

            if troops and not hooked[troops] then

                hooked[troops] = true

                pcall(hookTowers, troops)

            end

            task.wait(0.5)

        end

    end)



    -- АВТООБУЧЕНИЕ: в незнакомой игре папку башен не угадать по имени. Пока идёт запись и папка не найдена,

    -- смотрим, куда игра кладёт новую модель сразу после клика по земле, — это и есть папка башен.

    function Recorder.learnTowers()

        if towersFolder() then return end

        local conn

        conn = workspace.DescendantAdded:Connect(function(inst)

            if towersFolder() then conn:Disconnect() return end

            if not inst:IsA("Model") then return end

            if not Recorder.lastWorld or os.clock() - Recorder.lastWorldClock > 2.5 then return end

            local par = inst.Parent

            if not par or par == workspace or par == workspace.CurrentCamera then return end

            if inst:FindFirstChildOfClass("Humanoid") and Players:GetPlayerFromCharacter(inst) then return end

            local pn = par.Name:lower()

            for _, bad in ipairs(GENERIC.notTower) do

                if pn:find(bad, 1, true) and not pn:find("tower", 1, true) then return end

            end

            local p = pathFromWorkspace(par)

            if not p then return end

            cfg.learned = type(cfg.learned) == "table" and cfg.learned or {}

            cfg.learned[GAME_KEY] = type(cfg.learned[GAME_KEY]) == "table" and cfg.learned[GAME_KEY] or {}

            cfg.learned[GAME_KEY].towers = p

            cache.towers = par

            saveAll()

            conn:Disconnect()

            notify("Автообучение", "Папка башен найдена: " .. table.concat(p, "."), 5)

        end)

        Recorder.conns[#Recorder.conns + 1] = conn

    end

end



---------------------------------------------------------------------

-- Воспроизведение: TimeTask — точный планировщик по времени записи

---------------------------------------------------------------------

local prevCamType, prevFov

local LEAD = 0.05 -- курсор приходит в точку за 50 мс до клика



function Replay.stop(silent)

    if not Replay.playing then return end

    Replay.playing = false

    Replay.token = Replay.token + 1

    if Replay.conn then Replay.conn:Disconnect() Replay.conn = nil end

    pcall(function() RunService:UnbindFromRenderStep("BHL_Cam") end)

    Replay.camTarget = nil

    for a in pairs(heldClicks) do pcall(pressUp, a) end

    for kc in pairs(heldKeys) do sendKey(kc, false) end

    heldClicks, heldKeys = {}, {}

    local cam = workspace.CurrentCamera

    if cam then

        if prevCamType then pcall(function() cam.CameraType = prevCamType end) end

        if prevFov then pcall(function() cam.FieldOfView = prevFov end) end

    end

    prevCamType, prevFov = nil, nil



    -- скорость обнуляем; если персонаж упал / улетел за карту — возвращаем на место старта

    local char = LocalPlayer.Character

    local hrp = char and char:FindFirstChild("HumanoidRootPart")

    if hrp then

        hrp.AssemblyLinearVelocity = Vector3.zero

        hrp.AssemblyAngularVelocity = Vector3.zero

        if Replay.startCF and Replay.moveEnabled then

            local p = hrp.Position

            local unsafe = p.Y < workspace.FallenPartsDestroyHeight + 30

                or (p - Replay.startCF.Position).Magnitude > 2000

            if unsafe then hrp.CFrame = Replay.startCF end

        end

    end

    local hum = char and char:FindFirstChildOfClass("Humanoid")

    if cam and hum then pcall(function() cam.CameraSubject = hum end) end

    Replay.startCF, Replay.moveCF, Replay.anchorCF = nil, nil, nil

    pcall(function() local hm = char and char:FindFirstChildOfClass("Humanoid") if hm and hrp then hm:MoveTo(hrp.Position) end end)



    hideRecOverlay()

    restoreRayfield()

    if not silent then notify("Macros", "■ Остановлено", 2) end

    setStatus("Остановлено")

end



-- записанное (относительно карты) -> мировое, по текущей позиции карты в ЭТОМ матче

local function worldCF(c)

    local cf = cfFrom(c)

    if not cf then return nil end

    if Replay.space == "Map" then

        local a = currentAnchor()

        if not a then return nil end

        return a * cf

    end

    return cf

end

local function worldPt(arr)

    if type(arr) ~= "table" then return nil end

    local v = Vector3.new(arr[1], arr[2], arr[3])

    if Replay.space == "Map" then

        local a = currentAnchor()

        if not a then return nil end

        return a:PointToWorldSpace(v)

    end

    return v

end

local function worldVec(arr)

    if type(arr) ~= "table" then return Vector3.zero end

    local v = Vector3.new(arr[1], arr[2], arr[3])

    if Replay.space == "Map" then

        local a = currentAnchor()

        if a then return a:VectorToWorldSpace(v) end

    end

    return v

end



-- Куда кликнуть на ЭТОМ экране

local function resolveClick(a)

    local off = Vector2.new(0, cfg.clickOffsetY or 0)



    -- 1) кнопка интерфейса (Skip / Vote / Upgrade / Target / Slot ...)

    if a.Gui then

        -- окно того же размера: интерфейс стоит там же, повторяем точку записи

        if Replay.sameView and a.Rx and a.Ry then return toScreen(a.Rx, a.Ry) end

        local obj = resolveFrom(PlayerGui, a.Gui)

        if obj and obj:IsA("GuiObject") and isShown(obj) then

            local ox = a.Go and a.Go[1] or 0.5

            local oy = a.Go and a.Go[2] or 0.5

            return guiPoint(obj, ox, oy) + off

        end

        if a.Rx and a.Ry then return toScreen(a.Rx, a.Ry) end

        return nil

    end



    local cam = workspace.CurrentCamera



    -- 2) юнит: ищем заново рядом с записанной позицией (с учётом того, где карта в этом матче)

    if cam and a.UnitPos then

        local troops = towersFolder()

        local want = worldPt(a.UnitPos)

        if troops and want then

            local best, bestD

            for _, m in ipairs(troops:GetChildren()) do

                local okp, pv = pcall(function() return m:GetPivot().Position end)

                if okp then

                    local d = (pv - want).Magnitude

                    if d < 8 and (not bestD or d < bestD) and (not a.Name or m.Name == a.Name) then

                        best, bestD = pv, d

                    end

                end

            end

            if best then

                local v, on = cam:WorldToViewportPoint(best + worldVec(a.Off))

                if on and v.Z > 0 then return Vector2.new(v.X, v.Y) + off end

            end

        end

    end



    -- 3) точка в мире (постановка юнита и т.п.): проецируем её через ТЕКУЩУЮ камеру,

    --    поэтому клик попадает в то же место карты, даже если карта стоит в другом месте мира

    if cam and a.Pos then

        local wp = worldPt(a.Pos)

        if wp then

            local v, on = cam:WorldToViewportPoint(wp)

            if on and v.Z > 0 then return Vector2.new(v.X, v.Y) + off end

        end

    end



    if a.Rx and a.Ry then return toScreen(a.Rx, a.Ry) end

    return nil

end



-- Самопроверка: куда реально попадает виртуальный курсор.

-- Если ввод смещён относительно координат записи — смещение запоминается и добавляется к кликам.

local function autoCalibrate()

    Replay.cal = Vector2.new(0, 0)

    if not VIM or humanMode() or not pcMode() then return end

    local vp = viewport()

    local pts = {

        Vector2.new(vp.X * 0.5, vp.Y * 0.5),

        Vector2.new(vp.X * 0.3, vp.Y * 0.35),

        Vector2.new(vp.X * 0.7, vp.Y * 0.6),

    }

    local d = {}

    for _, pt in ipairs(pts) do

        pcall(function() VIM:SendMouseMoveEvent(pt.X, pt.Y, game) end)

        task.wait(0.08)

        d[#d + 1] = pt - UIS:GetMouseLocation()

    end

    local function close(a, b) return (a - b).Magnitude <= 2 end

    if close(d[1], d[2]) and close(d[2], d[3]) and d[1].Magnitude >= 1 and d[1].Magnitude <= 80 then

        Replay.cal = d[1]

        notify("Macros", ("Калибровка кликов: %+d, %+d px"):format(d[1].X, d[1].Y), 3)

    end

end



local MOVE_KEYS = { W = true, A = true, S = true, D = true, Up = true, Down = true, Left = true, Right = true }



-- Все действия раскладываются в одну временную шкалу (нажатие, удержание, отпускание)

local function buildTimeline(actions, remoteMode)

    local tl, n = {}, 0

    local function push(t, f, a)

        n = n + 1

        tl[n] = { t = t, i = n, f = f, a = a }

    end

    for _, a in ipairs(actions) do

        local k, t = a.Kind, (a.Time or 0)

        if k == "Position" then

            if a.Name ~= "Start" then push(t, k, a) end

        elseif k == "Move" then

            push(t, k, a)

        elseif k == "Remote" then

            if remoteMode then push(t, "Remote", a) end

        elseif not remoteMode then

            if k == "Mouse" or k == "Wheel" then

                push(t, k, a)

            elseif k == "Key" then

                if not MOVE_KEYS[a.Key] then

                    push(t, "KeyDown", a)

                    push(t + math.max(a.Hold or 0.05, 0.03), "KeyUp", a)

                end

            elseif a.Button then

                push(math.max(t - LEAD, 0), "ClickMove", a)

                push(t, "ClickDown", a)

                push(t + math.max(a.Hold or 0.08, 0.04), "ClickUp", a)

            end

        end

        -- Wave / State / Money / Unit* — журнал, при запуске не исполняется

    end

    table.sort(tl, function(x, y)

        if x.t ~= y.t then return x.t < y.t end

        return x.i < y.i

    end)

    return tl

end



local function keyOf(a)

    local ok, kc = pcall(function() return Enum.KeyCode[a.Key] end)

    return ok and kc or nil

end



local function fireRemote(a)

    if type(a.Remote) ~= "table" or isExcludedRemotePath(a.Remote) then return end

    local remote = resolvePath(a.Remote)

    if not remote then return end

    local args = {}

    local n = a.N or #a.Args

    for i = 1, n do args[i] = deser(a.Args[i]) end

    if a.Method == "InvokeServer" then

        task.spawn(function() pcall(function() remote:InvokeServer(unpack(args, 1, n)) end) end)

    else

        pcall(function() remote:FireServer(unpack(args, 1, n)) end)

    end

end



-- Нажатие кнопки интерфейса событиями (без координат):

-- выбираем первый сигнал с реальными подписчиками, чтобы не нажать кнопку 2-3 раза за клик

local function fireButton(obj)

    if not obj or not obj.Parent then return false end

    if getconnections then

        for _, sigName in ipairs({ "Activated", "MouseButton1Click", "MouseButton1Down" }) do

            local okc, conns = pcall(getconnections, obj[sigName])

            if okc and type(conns) == "table" and #conns > 0 then

                if firesignal and pcall(function() firesignal(obj[sigName]) end) then

                    return true

                end

                local fired = false

                for _, c in ipairs(conns) do

                    local okf = pcall(function()

                        if c.Fire then c:Fire() elseif c.Function then c.Function() end

                    end)

                    fired = fired or okf

                end

                if fired then return true end

            end

        end

    end

    if firesignal then

        if pcall(function() firesignal(obj.Activated) end) then return true end

        if pcall(function() firesignal(obj.MouseButton1Click) end) then return true end

        local fired = false

        for _, sig in ipairs({ "MouseButton1Down", "MouseButton1Up" }) do

            local ok = pcall(function() firesignal(obj[sig]) end)

            fired = fired or ok

        end

        if fired then return true end

    end

    return false

end



-- мгновенно поставить персонажа (один раз в начале и при сильном отставании)

local function snapTo(cf)

    if not cf then return false end

    local char = LocalPlayer.Character

    local hrp = char and char:FindFirstChild("HumanoidRootPart")

    if not hrp then return false end

    local ok = pcall(function() char:PivotTo(cf) end)

    if not ok then hrp.CFrame = cf end

    hrp.AssemblyLinearVelocity = Vector3.zero

    hrp.AssemblyAngularVelocity = Vector3.zero

    return true

end



-- Персонаж ИДЁТ к записанной точке (Humanoid:MoveTo) — без телепорта каждый кадр.

-- Телепорт только при сильном рассинхроне (> 40 studs).

local lastSnap = 0

local function followMove()

    local cf = Replay.moveCF

    if not cf or not Replay.moveEnabled then return end

    local char = LocalPlayer.Character

    local hrp = char and char:FindFirstChild("HumanoidRootPart")

    local hum = char and char:FindFirstChildOfClass("Humanoid")

    if not hrp or not hum or hum.Health <= 0 then return end



    -- первые секунды после телепорта на спавн игра (или её скрипты) может вернуть персонажа на старт —

    -- пока записанное движение ещё не началось, ставим его на спавн заново

    local anc = Replay.anchorCF

    if anc and os.clock() < Replay.anchorUntil and cf == anc then

        if (hrp.Position - anc.Position).Magnitude > 4 and os.clock() - lastSnap > 0.3 then

            lastSnap = os.clock()

            snapTo(anc)

        end

        return

    end

    local dist = (hrp.Position - cf.Position).Magnitude

    if dist > 40 then

        if os.clock() - lastSnap > 1.5 then

            lastSnap = os.clock()

            snapTo(cf)

        end

    else

        local flat = Vector3.new(hrp.Position.X - cf.Position.X, 0, hrp.Position.Z - cf.Position.Z).Magnitude

        if flat > 0.7 then hum:MoveTo(cf.Position) end

    end

end



local function runEntry(e)

    local a, f = e.a, e.f

    if f == "Position" then

        if not Replay.moveEnabled then return end

        local cf = worldCF(a.CFrame)

        if not cf or cf.Position.Y < workspace.FallenPartsDestroyHeight + 30 then return end

        Replay.moveCF, Replay.moved = cf, true

        snapTo(cf) -- телепорт в записанную позицию ровно в её секунду по макросу

        print(("[BHL] Position «%s» на %.2f с → телепорт (%.0f, %.0f, %.0f)"):format(tostring(a.Name), a.Time or 0, cf.Position.X, cf.Position.Y, cf.Position.Z))

    elseif f == "Move" then

        if not Replay.moveEnabled then return end

        local cf = worldCF(a.CFrame)

        -- не отправляем в пустоту / под карту

        if not cf or cf.Position.Y < workspace.FallenPartsDestroyHeight + 30 then return end

        -- путь движения: персонаж идёт за ним (followMove). Телепортов отсюда нет —

        -- телепорты делают только Position-точки в свою секунду.

        Replay.moveCF = cf

    elseif f == "Camera" then

        local cam = workspace.CurrentCamera

        local ccf = cam and cfFrom(a.CFrame)

        if cam and ccf then

            if cam.CameraType ~= Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Scriptable end

            cam.CFrame = ccf

            if a.Fov then cam.FieldOfView = a.Fov end

            Replay.camTarget = { cf = cam.CFrame, fov = a.Fov }

        end

    elseif f == "Remote" then

        fireRemote(a)

    elseif f == "Mouse" then

        if pcMode() and not Replay.cross then sendMove(toScreen(a.Rx, a.Ry) + Replay.cal) end

    elseif f == "Wheel" then

        if not Replay.cross then sendWheel(toScreen(a.Rx or 0.5, a.Ry or 0.5) + Replay.cal, a.Dir or 0) end

    elseif f == "KeyDown" then

        local kc = keyOf(a)

        if kc then heldKeys[kc] = true sendKey(kc, true) end

    elseif f == "KeyUp" then

        local kc = keyOf(a)

        if kc then sendKey(kc, false) heldKeys[kc] = nil end

    elseif f == "ClickMove" then

        local pos = resolveClick(a)

        if pos then pos = pos + Replay.cal end

        a._pos = pos

        if pos and pcMode() then sendMove(pos) end

    elseif f == "ClickDown" then

        -- режим Signal: кнопки интерфейса жмём событиями, остальное — как обычно

        if cfg.clickMode == "Signal" and a.Gui and a.Button == 1 then

            local obj = resolveFrom(PlayerGui, a.Gui)

            while obj and obj ~= PlayerGui and not obj:IsA("GuiButton") do obj = obj.Parent end

            if obj and obj ~= PlayerGui and isShown(obj) and fireButton(obj) then

                marker(guiPoint(obj, 0.5, 0.5), Color3.fromRGB(255, 200, 0))

                return

            end

        end

        local pos = a._pos

        if not pos then

            pos = resolveClick(a)

            if pos then pos = pos + Replay.cal end

        end

        if pos then a._pos = pos pressDown(a, pos) end

    elseif f == "ClickUp" then

        pressUp(a)

    end

end



function Replay.start(name)

    if Replay.starting then return end

    if Replay.playing then Replay.stop(true) end

    if Recorder.active or Recorder.armed then notify("Macros", "Идёт запись", 3) return end

    local macro = loadMacro(name)

    if not macro or type(macro.Actions) ~= "table" or #macro.Actions == 0 then

        notify("Macros", "Макрос пуст или в старом формате — запиши заново", 4) return

    end



    local mg = macro.Game

    if mg == "LegacyTD" then mg = "LTTD" end

    if mg and mg ~= GAME_KEY then

        notify("Macros", "Макрос записан для другой игры (" .. tostring(mg) .. ")", 4) return

    end



    local remoteMode = (cfg.clickMode == "Remote")

    if remoteMode then

        local has = false

        for _, a in ipairs(macro.Actions) do if a.Kind == "Remote" then has = true break end end

        if not has then

            notify("Macros", "В макросе нет Remote-действий — запускаю кликами", 4)

            remoteMode = false

        end

    end

    if not remoteMode and not VIM and not humanMode() then

        notify("Macros", "Нет способа ввода (VirtualInputManager)", 4) return

    end



    local vp = viewport()

    local mv = macro.Viewport

    Replay.sameView = (mv and math.abs((mv.X or 0) - vp.X) <= 2 and math.abs((mv.Y or 0) - vp.Y) <= 2) and true or false

    Replay.cross = (macro.Device ~= nil and macro.Device ~= (pcMode() and "PC" or "Mobile"))

    Replay.cal = Vector2.new(0, 0)

    Replay.space = macro.Space or "World"



    -- якорь карты берём ТОТ ЖЕ, что был при записи; если его нет в этом матче — автопоиск и предупреждение

    resetAnchor(macroAnchorPath(macro))

    if Replay.space == "Map" then

        local acf, aname = currentAnchor()

        if not acf then

            Replay.starting = true

            local t0a = os.clock()

            while not acf and os.clock() - t0a < 6 and State.Alive do

                task.wait(0.5)

                acf, aname = currentAnchor()

            end

            Replay.starting = false

            if Recorder.active or Recorder.armed or not State.Alive then return end

        end

        if acf and anchorQuality ~= "macro" then

            notify("Macros", ("Якорь из макроса «%s» не найден — беру «%s» (%s). Если позиции съезжают, выбери точку в Settings → Anchor и перезапиши макрос"):format(

                tostring(macro.Anchor), tostring(aname), anchorQualityText(anchorQuality)), 8)

        end

        print(("[BHL] Якорь повтора: %s (%s)"):format(tostring(aname), anchorQualityText(anchorQuality)))

    end



    -- вкладка OFNTD: оставляем запомненный спавн, остальные спавны удаляем (сразу при Play).

    -- Делается ПОСЛЕ выбора якоря карты, чтобы случайно не удалить точку отсчёта.

    if TABS[State.mode].spawnLock and pcfg.spawnLock ~= false and macro.SpawnLock then

        currentAnchor()

        local removed, errSp, kept = SpawnLock.apply(macro.SpawnLock)

        if errSp then

            notify("Спавн", errSp, 5)

        else

            notify("Спавн", ("Оставлен «%s», удалено лишних спавнов: %d"):format(tostring(kept), removed), 4)

        end

    end



    -- OFNTD: телепорт ровно на середину сохранённого Anchor-парта (или текущего якоря)

    if TABS[State.mode].spawnLock and pcfg.anchorTp ~= false then

        local tpPart

        if pathValid(pcfg.anchorPath) then

            tpPart = resolveFrom(workspace, pcfg.anchorPath)

            if not tpPart then

                local w0 = os.clock()

                while not tpPart and os.clock() - w0 < 6 and State.Alive do

                    task.wait(0.3)

                    tpPart = resolveFrom(workspace, pcfg.anchorPath)

                end

            end

        end

        if not tpPart and currentAnchor() and anchorQuality ~= "weak" and anchorPart and anchorPart.Parent then

            tpPart = anchorPart

        end

        if tpPart and tpPart.Parent then

            local ch = LocalPlayer.Character

            local hr = ch and ch:FindFirstChild("HumanoidRootPart")

            if not hr then

                local w0 = os.clock()

                while not hr and os.clock() - w0 < 4 and State.Alive do

                    task.wait(0.2)

                    ch = LocalPlayer.Character

                    hr = ch and ch:FindFirstChild("HumanoidRootPart")

                end

            end

            local hm = ch and ch:FindFirstChildOfClass("Humanoid")

            if hr then

                local hip = (hm and hm.HipHeight and hm.HipHeight > 0) and hm.HipHeight or 2

                local targetPos

                if tpPart:IsA("BasePart") then

                    local cf, sz = tpPart.CFrame, tpPart.Size

                    local halfH = (math.abs(cf.RightVector.Y) * sz.X + math.abs(cf.UpVector.Y) * sz.Y + math.abs(cf.LookVector.Y) * sz.Z) * 0.5

                    targetPos = tpPart.Position + Vector3.new(0, halfH + hip + hr.Size.Y * 0.5 + 0.5, 0)

                elseif tpPart:IsA("Model") then

                    local okb, bbCF, bbSz = pcall(function() return tpPart:GetBoundingBox() end)

                    if okb and bbCF and bbSz then

                        targetPos = bbCF.Position + Vector3.new(0, bbSz.Y * 0.5 + hip + hr.Size.Y * 0.5 + 0.5, 0)

                    end

                end

                if targetPos then

                    local _, yaw, _ = hr.CFrame:ToOrientation()

                    snapTo(CFrame.new(targetPos) * CFrame.Angles(0, yaw, 0))

                end

            end

        end

    end



    local tl = buildTimeline(macro.Actions, remoteMode)

    if #tl == 0 then notify("Macros", "В макросе нет исполняемых действий", 3) return end



    -- движение отключаем, если макрос записан на другой карте (иначе персонаж окажется за картой / упадёт)

    local curMap = mapName()

    Replay.noMove = (not inMatch()) or (macro.Map ~= nil and curMap ~= nil and macro.Map ~= curMap)

    if Replay.space == "Map" and not currentAnchor() then

        Replay.noMove = true -- не нашли точку карты, от которой записаны координаты

    end

    if Replay.noMove then

        notify("Macros", ("Движение отключено: карта макроса «%s», сейчас «%s»"):format(tostring(macro.Map), tostring(curMap)), 5)

    end

    local ch0 = LocalPlayer.Character

    local hrp0 = ch0 and ch0:FindFirstChild("HumanoidRootPart")

    Replay.startCF = hrp0 and hrp0.CFrame or nil



    -- ПОКА СПАВН НЕ СОХРАНЁН В МАКРОСЕ — ПЕРСОНАЖ НИКУДА НЕ ТЕЛЕПОРТИРУЕТСЯ И ПО ПУТИ НЕ ХОДИТ.

    -- Если спавн сохранён: встаёт туда, потом идёт по записи.

    Replay.moveEnabled = (not Replay.noMove) and (macro.StartPosition ~= nil)

    if TABS[State.mode].spawnLock then Replay.moveEnabled = false end -- OFNTD: никакого автотелепорта / хождения

    if not macro.StartPosition then

        print("[BHL] В макросе нет сохранённого спавна — персонаж не телепортируется")

    end

    Replay.moved, Replay.moveCF = false, nil

    Replay.playing = true

    Replay.token = Replay.token + 1

    local myToken = Replay.token

    hideRayfield()      -- после playing = true, иначе «сторож» сразу завершится

    showOverlay("PLAY")

    if Replay.noMove then

        overlayNote(Replay.space == "Map" and not currentAnchor() and "⚠ не найдена точка карты — без телепорта" or "⚠ другая карта — без телепорта", 6)

    elseif not macro.StartPosition and not TABS[State.mode].spawnLock then

        overlayNote("⚠ в макросе нет спавна — без телепорта", 6)

    end

    local cam = workspace.CurrentCamera

    prevCamType = cam and cam.CameraType

    prevFov = cam and cam.FieldOfView

    notify("Macros", ("▶ «%s» — %d действий, %.0f сек (%s)"):format(name, #macro.Actions, tl[#tl].t, remoteMode and "Remote" or "клики"), 3)



    task.spawn(function()

        if not remoteMode then autoCalibrate() end

        if not Replay.playing or Replay.token ~= myToken or not State.Alive then return end



        -- стартовая позиция макроса: телепортируемся туда и идём дальше

        if macro.StartPosition and Replay.moveEnabled then

            local cf = worldCF(macro.StartPosition)

            if cf and cf.Position.Y >= workspace.FallenPartsDestroyHeight + 30 then

                if snapTo(cf) then

                    Replay.moveCF, Replay.moved = cf, true

                    Replay.anchorCF, Replay.anchorUntil = cf, os.clock() + 3

                    overlayNote("✔ телепорт на спавн", 2.5)

                    -- проверка: не отменила ли игра телепорт

                    task.delay(0.9, function()

                        if not Replay.playing or Replay.token ~= myToken then return end

                        local ch = LocalPlayer.Character

                        local hr = ch and ch:FindFirstChild("HumanoidRootPart")

                        if hr and (hr.Position - cf.Position).Magnitude > 8 and Replay.anchorCF == cf and Replay.moveCF == cf then

                            overlayNote("⚠ игра возвращает персонажа с спавна", 6)

                        end

                    end)

                else

                    overlayNote("⚠ персонаж не найден — телепорта нет", 5)

                end

            end

        end



        -- камера: каждый кадр ставим ту, что была в записи в этот момент (ступенями, без сглаживания)

        local camT, camC, camF = {}, {}, {}

        for _, a in ipairs(macro.Actions) do

            if a.Kind == "Camera" then

                local ccf = cfFrom(a.CFrame)

                if ccf then

                    camT[#camT + 1] = a.Time or 0

                    camC[#camC + 1] = ccf

                    camF[#camF + 1] = a.Fov

                end

            end

        end



        local i, lastStatus = 1, 0

        Replay.t0 = os.clock()

        local blockedSince



        pcall(function() RunService:UnbindFromRenderStep("BHL_Cam") end)

        if #camT > 0 then

            local ci = 1

            RunService:BindToRenderStep("BHL_Cam", Enum.RenderPriority.Camera.Value + 1, function()

                if not Replay.playing or Replay.token ~= myToken then return end

                local c = workspace.CurrentCamera

                if not c then return end

                local tnow = os.clock() - Replay.t0

                while camT[ci + 1] and camT[ci + 1] <= tnow do ci = ci + 1 end

                local ccf = camC[ci]

                if Replay.space == "Map" then

                    local an = currentAnchor()

                    if not an then return end

                    ccf = an * ccf

                end

                c.CameraType = Enum.CameraType.Scriptable

                c.CFrame = ccf

                if camF[ci] then c.FieldOfView = camF[ci] end

            end)

        end



        -- покупка (Place / Upgrade) не имеет смысла, если денег не хватает: клик просто не пройдёт

        -- (юнит остаётся красным «призраком»). Ждём деньги, но не дольше 2 минут на одно действие.

        local function unaffordable(a)

            if not cfg.waitMoney or a._noWait then return false end

            if a.Kind ~= "Place" and a.Kind ~= "Upgrade" then return false end

            if type(a.Cost) ~= "number" or a.Cost <= 0 then return false end

            local m = getMoney()

            return m ~= nil and m < a.Cost, m

        end



        -- голосование (Vote / модификатор) показывается только в свой момент матча: если окна ещё нет —

        -- время макроса стоит и ждёт его (до 25 сек), а не жмёт мимо

        local function guiNotReady(a)

            if a.Kind ~= "Vote" or not a.Gui or a._noWait then return false end

            local obj = resolveFrom(PlayerGui, a.Gui)

            return not (obj and isShown(obj))

        end



        Replay.conn = RunService.Heartbeat:Connect(function(dt)

            if not Replay.playing or Replay.token ~= myToken then return end

            local now = os.clock() - Replay.t0

            followMove()

            local e = tl[i]

            local blocked, needA, haveM = false, nil, nil

            while e and e.t <= now do

                if e.f == "ClickMove" then

                    local bad, m = unaffordable(e.a)

                    if bad then blocked, needA, haveM = true, e.a, m break end

                    if guiNotReady(e.a) then blocked, needA, haveM = true, e.a, nil break end

                end

                local ok, err = pcall(runEntry, e)

                if not ok then warn("[BHL] action error:", err) end

                i = i + 1

                e = tl[i]

            end

            if blocked then

                blockedSince = blockedSince or os.clock()

                if os.clock() - blockedSince > (needA.Kind == "Vote" and 25 or 120) then

                    needA._noWait = true -- ждали слишком долго — жмём как есть

                    blockedSince = nil

                else

                    Replay.t0 = Replay.t0 + dt -- время макроса стоит, пока не хватает денег

                    if os.clock() - lastStatus > 0.5 then

                        lastStatus = os.clock()

                        if needA.Kind == "Vote" then

                            setStatus("⏳ жду окно выбора (Vote / модификатор)")

                        else

                            setStatus(("⏳ жду деньги: нужно $%d, есть $%d"):format(needA.Cost or 0, haveM or 0))

                        end

                    end

                    return

                end

            else

                blockedSince = nil

            end

            if not e then

                Replay.stop(true)

                notify("Macros", "✔ Готово", 3)

                setStatus("Готово: " .. name)

                return

            end

            if os.clock() - lastStatus > 0.5 then

                lastStatus = os.clock()

                setStatus(("▶ %d/%d | %.0f с | волна %d"):format(i - 1, #tl, now, curWave()))

            end

        end)

    end)

end



---------------------------------------------------------------------

-- Ввод: горячие клавиши и запись

---------------------------------------------------------------------

track(UIS.InputBegan:Connect(function(input, gp)

    if pcMode() and input.UserInputType == Enum.UserInputType.Keyboard and not UIS:GetFocusedTextBox() then

        local kn = input.KeyCode.Name

        if kn == "F8" then

            if Recorder.active or Recorder.armed then Recorder.stop(false) else task.spawn(Recorder.start) end

            return

        elseif kn == "F5" then

            if Replay.playing then Replay.stop() else Replay.start(pcfg.selectedMacro) end

            return

        elseif kn == "F6" then

            if TABS[State.mode].spawnLock then Recorder.setAnchor() else Recorder.addPosition() end

            return

        end

    end

    onInput(input, true, gp)

end))

track(UIS.InputEnded:Connect(function(input, gp) onInput(input, false, gp) end))

track(UIS.InputChanged:Connect(function(input)

    if not Recorder.active then return end

    local ut = input.UserInputType

    if ut == Enum.UserInputType.MouseWheel then

        local p = inputToPos(input)

        addAction({ Kind = "Wheel", Dir = input.Position.Z > 0 and 1 or -1, Rx = p.rx, Ry = p.ry })

    elseif ut == Enum.UserInputType.MouseMovement then

        -- путь курсора: не чаще 50 раз/сек и сдвиг от 2 px

        local t = nowSec()

        if t - Recorder.lastMouseT < 0.02 then return end

        local p = inputToPos(input)

        if math.abs(p.x - Recorder.lastMouseX) + math.abs(p.y - Recorder.lastMouseY) < 2 then return end

        if overUI(p.x, p.y) then return end

        Recorder.lastMouseT, Recorder.lastMouseX, Recorder.lastMouseY = t, p.x, p.y

        addAction({ Kind = "Mouse", Rx = p.rx, Ry = p.ry, X = p.x, Y = p.y }, true)

    end

end))



---------------------------------------------------------------------

-- Anti AFK

---------------------------------------------------------------------

track(LocalPlayer.Idled:Connect(function()

    if not cfg.antiAfk then return end

    pcall(function()

        VirtualUser:CaptureController()

        VirtualUser:ClickButton2(Vector2.new(0, 0))

    end)

end))



---------------------------------------------------------------------

-- Auto Execute

---------------------------------------------------------------------

local queueFn = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)

local queued = false



local function buildQueueSource()

    local loader

    if SELF_URL ~= "" then

        loader = ("loadstring(game:HttpGet(%q))()"):format(SELF_URL)

    elseif FS_OK and isfile(MAIN_FILE) then

        loader = ("loadstring(readfile(%q))()"):format(MAIN_FILE)

    else

        return nil

    end

    return ([[

if not game:IsLoaded() then game.Loaded:Wait() end

local okc, c = pcall(function() return game:GetService("HttpService"):JSONDecode(readfile(%q)) end)

if okc and type(c) == "table" and c.autoExecute then

    task.wait(1)

    %s

end

]]):format(SETTINGS_FILE, loader)

end



local function queueSelf(showNotify)

    if queued then return true end

    if not queueFn then

        if showNotify then notify("Auto Execute", "Нет queue_on_teleport", 4) end

        return false

    end

    local src = buildQueueSource()

    if not src then

        if showNotify then notify("Auto Execute", "Укажи SELF_URL или сохрани скрипт как " .. MAIN_FILE, 6) end

        return false

    end

    queued = true

    pcall(queueFn, src)

    if showNotify then notify("Auto Execute", "Запустится после телепорта", 3) end

    return true

end



track(LocalPlayer.OnTeleport:Connect(function()

    if Recorder.active or Recorder.armed then Recorder.stop(false, true) end -- запись не теряется при телепорте

    if cfg.autoExecute then queueSelf(false) end

end))

if cfg.autoExecute then task.defer(queueSelf, false) end



---------------------------------------------------------------------

-- AutoPlay every match:

--   1) скрипт загрузился в матче -> через 5 сек запускается выбранный макрос

--   2) начался новый матч без перезагрузки скрипта (волна снова 1) -> тоже запуск

-- Работает сразу при загрузке, не ждёт интерфейс.

---------------------------------------------------------------------

local lastAutoStart = -100

---------------------------------------------------------------------

-- АВТО-ФУНКЦИИ вкладки OFNTD: Auto Skip / Auto Vote / Auto Modifiers / Auto Speed.

-- Работают сами по себе (макрос не нужен) и смотрят на интерфейс игры: Top.SkipWave, Top.Modifiers,

-- GameSelection, Top.Speed. Включаются переключателями во вкладке OFNTD.

---------------------------------------------------------------------

do

    local last = {}

    local function ready(key, sec)

        local n = os.clock()

        if n - (last[key] or -99) < sec then return false end

        last[key] = n

        return true

    end



    -- только события кнопки (без мыши / VIM), чтобы не сбивать клики макроса;

    -- если firesignal/getconnections отсутствуют и макрос сейчас не играет — запасной клик через VIM

    local function pressButton(btn)

        if not btn or not btn.Parent then return false end

        if fireButton(btn) then return true end

        if VIM and not Replay.playing and isShown(btn) then

            local pos = guiPoint(btn, 0.5, 0.5)

            return pcall(function()

                VIM:SendMouseMoveEvent(pos.X, pos.Y, game)

                VIM:SendMouseButtonEvent(pos.X, pos.Y, 0, true, game, 0)

                VIM:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 0)

            end)

        end

        return false

    end



    -- «+30% TOKENS» -> 30, «x2.5 TOKENS» -> 250, «-20% COOKIES» -> -20

    local function parseBonus(txt)

        txt = tostring(txt or "")

        local m = txt:match("[xX]%s*([%d%.]+)")

        if m and tonumber(m) then return tonumber(m) * 100 end

        local p = txt:match("([%+%-]?[%d%.]+)%s*%%")

        return p and tonumber(p) or nil

    end



    local function cardTitle(card)

        local ti = card:FindFirstChild("Title", true)

        if ti and ti:IsA("TextLabel") and ti.Text ~= "" then return (ti.Text:gsub("^%s+", ""):gsub("%s+$", "")) end

        return nil

    end



    local function cardsOf(container)

        local out = {}

        for _, card in ipairs(container:GetChildren()) do

            if card:IsA("GuiObject") then

                local title = cardTitle(card)

                if title then out[#out + 1] = { card = card, title = title } end

            end

        end

        -- Если карточки лежат внутри дочернего списка (Cards / List / Holder / ScrollingFrame)

        if #out <= 1 then

            for _, ch in ipairs(container:GetChildren()) do

                if ch:IsA("GuiObject") and not ch:IsA("GuiButton") then

                    local sub = {}

                    for _, card in ipairs(ch:GetChildren()) do

                        if card:IsA("GuiObject") then

                            local title = cardTitle(card)

                            if title then sub[#sub + 1] = { card = card, title = title } end

                        end

                    end

                    if #sub > #out then out = sub end

                end

            end

        end

        return out

    end



    -- обычные модификаторы = Top.Modifiers; ивентовые = любое другое окно со словом «modifier» (kind "E")

    local function findContainers(onlyShown, generic)

        local res = {}

        local top = PlayerGui:FindFirstChild("Top")

        local m = top and top:FindFirstChild("Modifiers")

        if m and m:IsA("GuiObject") and (not onlyShown or isShown(m)) then res[#res + 1] = { c = m, kind = "N" } end

        if generic then

            local n = 0

            for _, d in ipairs(PlayerGui:GetDescendants()) do

                n = n + 1

                if n > 8000 then break end

                if (d:IsA("GuiObject") or d:IsA("ScreenGui")) and not d:IsA("GuiButton") and d ~= m then

                    local ln = d.Name:lower()

                    if ln:find("modifier", 1, true) and not ln:find("banner", 1, true)

                        and not ln:find("bhl_", 1, true)

                        and not (m and d:IsDescendantOf(m)) then

                        local shown = d:IsA("ScreenGui") and d.Enabled or isShown(d)

                        if (not onlyShown or shown) and #cardsOf(d) > 0 then

                            res[#res + 1] = { c = d, kind = "E" }

                        end

                    end

                end

            end

        end

        return res

    end



    -- запомнить названия модификаторов (для списков выбора)

    local function learn(kind, container)

        local t = PL.tabs.OFNTD

        local known = kind == "N" and t.modKnownN or t.modKnownE

        if type(known) ~= "table" then

            known = {}

            if kind == "N" then t.modKnownN = known else t.modKnownE = known end

        end

        local added = 0

        for _, cd in ipairs(cardsOf(container)) do

            if not table.find(known, cd.title) then known[#known + 1] = cd.title added = added + 1 end

        end

        if added > 0 then

            saveAll()

            if State.refreshMods then pcall(State.refreshMods) end

        end

        return added

    end



    function State.scanMods()

        local total = 0

        for _, r in ipairs(findContainers(false, true)) do total = total + learn(r.kind, r.c) end

        return total

    end



    local function pickModifier(container, selected)

        selected = type(selected) == "table" and selected or {}

        local cards = cardsOf(container)

        local best, bestRank, fb, fbScore = nil, 1e9, nil, nil

        for _, cd in ipairs(cards) do

            local btn = cd.card:IsA("GuiButton") and cd.card or cd.card:FindFirstChild("Click")

            if not (btn and btn:IsA("GuiButton")) then btn = cd.card:FindFirstChildWhichIsA("GuiButton", true) end

            local lk = cd.card:FindFirstChild("Locked", true)

            if btn and not (lk and lk:IsA("GuiObject") and lk.Visible) then

                local score = 0

                local bonus = cd.card:FindFirstChild("Bonus", true)

                if bonus and bonus:IsA("TextLabel") then score = parseBonus(bonus.Text) or 0 end

                local rank = table.find(selected, cd.title)

                if rank and rank < bestRank then best, bestRank = { btn = btn, title = cd.title }, rank end

                if not fbScore or score > fbScore then fb, fbScore = { btn = btn, title = cd.title }, score end

            end

        end

        return best or fb

    end



    local speedTries, speedLast, speedWarned = 0, 0, false

    local votedAtKind, seenVote = { N = -99, E = -99 }, {}

    local lastGsActive = 0



    task.spawn(function()

        while State.Alive do

            task.wait(0.6)

            local t = PL.tabs.OFNTD

            if t then

                local rec = Recorder.active or Recorder.armed or Recorder.saving -- при записи авто-функции молчат

                local top = PlayerGui:FindFirstChild("Top")



                -- AUTO SKIP: «Skip Wave?» -> YES

                if t.autoSkip and top and not rec then

                    pcall(function()

                        local sk = top:FindFirstChild("SkipWave")

                        if sk and sk:IsA("GuiObject") and isShown(sk) then

                            local yes = sk:FindFirstChild("Yes", true)

                            if yes and not yes:IsA("GuiButton") then yes = yes:FindFirstChildWhichIsA("GuiButton", true) end

                            if yes and yes:IsA("GuiButton") and isShown(yes) and ready("skip", 1.2) then

                                pressButton(yes)

                            end

                        end

                    end)

                end



                -- MODIFIERS: сканируем окна (обычное и ивентовое отдельно), выбираем из отмеченных

                if ready("modscan", 1.5) then

                    pcall(function()

                        for _, r in ipairs(findContainers(true, t.autoMod and ready("evscan", 4))) do

                            learn(r.kind, r.c)

                            if t.autoMod and not rec and os.clock() - (votedAtKind[r.kind] or -99) > 3 then

                                local pick = pickModifier(r.c, r.kind == "N" and t.modSelN or t.modSelE)

                                if pick and pressButton(pick.btn) then

                                    votedAtKind[r.kind] = os.clock()

                                    notify("Modifier", pick.title, 3)

                                end

                            end

                        end

                    end)

                end



                -- AUTO VOTE: окно выбора игры (GameSelection): [ночь] -> [уровень] -> [сложность] -> VOTE

                if t.autoVote and not rec then

                    pcall(function()

                        local gs = PlayerGui:FindFirstChild("GameSelection")

                        local gsOn = gs and ((gs:IsA("ScreenGui") and gs.Enabled) or (gs:IsA("GuiObject") and gs.Visible))

                        if gsOn then

                            local vote, diff, night, level

                            local nn, ll = tostring(t.voteNight), tostring(t.voteLevel)

                            local wantDiff = tostring(t.voteDiff or "Easy"):lower()

                            local function under(d, word)

                                local p = d.Parent

                                while p and p ~= gs do

                                    if p.Name:lower():find(word, 1, true) then return true end

                                    p = p.Parent

                                end

                                return false

                            end

                            local function label(d)

                                local txt = d:IsA("TextButton") and d.Text or ""

                                if txt == "" then

                                    local tl = d:FindFirstChildWhichIsA("TextLabel", true)

                                    if tl then txt = tl.Text end

                                end

                                return tostring(txt):gsub("^%s+", ""):gsub("%s+$", ""):lower()

                            end

                            for _, d in ipairs(gs:GetDescendants()) do

                                if d:IsA("GuiButton") and isShown(d) then

                                    local nm, lb = d.Name, label(d)

                                    local pnm = (d.Parent and d.Parent ~= gs) and d.Parent.Name or ""

                                    local nml = nm:lower()

                                    if nml == "vote" or nml == "votebutton" or lb:match("^vote") then

                                        vote = d

                                    elseif nml == wantDiff or pnm:lower() == wantDiff or lb == wantDiff then

                                        diff = d

                                    elseif nm:match("^Game0*" .. nn .. "$") or nm:match("^Night0*" .. nn .. "$")

                                        or pnm:match("^Game0*" .. nn .. "$") or pnm:match("^Night0*" .. nn .. "$")

                                        or lb:match("^night%s*0*" .. nn .. "$")

                                        or ((nm:match("^0*" .. nn .. "$") or pnm:match("^0*" .. nn .. "$")) and (under(d, "night") or under(d, "game"))) then

                                        night = d

                                    elseif nm:match("^Level0*" .. ll .. "$") or nm:match("^Lvl0*" .. ll .. "$")

                                        or pnm:match("^Level0*" .. ll .. "$") or pnm:match("^Lvl0*" .. ll .. "$")

                                        or lb:match("^level%s*0*" .. ll .. "$")

                                        or ((nm:match("^0*" .. ll .. "$") or pnm:match("^0*" .. ll .. "$")) and under(d, "level")) then

                                        level = d

                                    end

                                end

                            end

                            if vote or diff or night or level then

                                lastGsActive = os.clock()

                                -- каждую кнопку жмём один раз за появление окна: ночь -> уровень -> сложность -> VOTE

                                if night and not seenVote[night] then

                                    if pressButton(night) then seenVote[night] = true end

                                elseif level and not seenVote[level] then

                                    if pressButton(level) then seenVote[level] = true end

                                elseif diff and not seenVote[diff] then

                                    if pressButton(diff) then seenVote[diff] = true end

                                elseif vote and ready("vote", 2.5) then

                                    pressButton(vote)

                                end

                            end

                        end

                        if os.clock() - lastGsActive > 4 then seenVote = {} end

                    end)

                end



                -- AUTO SPEED: кнопка скорости переключает 1x -> 1.5x -> 2x ... жмём пока не станет нужная

                if t.autoSpeed and top and not rec and inMatch() then

                    pcall(function()

                        local sp = top:FindFirstChild("Speed")

                        local btn = sp and (sp:IsA("GuiButton") and sp or sp:FindFirstChildWhichIsA("GuiButton", true))

                        local rawTxt

                        if btn and btn:IsA("TextButton") and btn.Text ~= "" then

                            rawTxt = btn.Text

                        else

                            local lbl = (btn and btn:FindFirstChildWhichIsA("TextLabel", true))

                                or (sp and sp:FindFirstChildWhichIsA("TextLabel", true))

                            rawTxt = lbl and lbl.Text

                        end

                        if btn and rawTxt and isShown(btn) then

                            local curNum = tonumber(tostring(rawTxt):match("([%d%.]+)"))

                            local wantNum = tonumber(tostring(t.speed):match("([%d%.]+)"))

                            if curNum and wantNum and math.abs(curNum - wantNum) < 0.01 then

                                speedTries, speedWarned = 0, false

                            elseif ready("speed", 0.9) then

                                if os.clock() - speedLast > 30 then speedTries = 0 end

                                speedLast = os.clock()

                                speedTries = speedTries + 1

                                if speedTries <= 6 then

                                    pressButton(btn)

                                elseif not speedWarned then

                                    speedWarned = true

                                    notify("Auto Speed", "Не удалось включить " .. tostring(t.speed) .. " (возможно, нет геймпасса)", 5)

                                end

                            end

                        end

                    end)

                end

            end

        end

    end)

end



-- какая вкладка запускает макрос сама: в OFNTD — сначала вкладка OFNTD, потом Universal; в других играх только Universal

local function pickAutoTab()

    local order = (GAME_KEY == "OFNTD") and { "OFNTD", "UNI" } or { "UNI" }

    for _, id in ipairs(order) do

        local t = PL.tabs[id]

        if t and t.autoPlay and t.selectedMacro and t.selectedMacro ~= "" and t.selectedMacro ~= NO_MACRO then return id end

    end

    return nil

end



local function tryAutoPlay(reason)

    if not State.Alive or not inMatch() then return end

    if Recorder.active or Recorder.armed or Recorder.saving then return end

    local tid = pickAutoTab()

    if not tid then return end

    setMode(tid)

    local name = pcfg.selectedMacro

    -- карта в новом матче может ещё грузиться: ждём точку карты (до 8 сек), иначе позиции не пересчитать

    local waited = 0

    while State.Alive and not currentAnchor() and waited < 8 do

        task.wait(0.5)

        waited = waited + 0.5

    end

    if os.clock() - lastAutoStart < 15 then return end

    if Replay.playing then

        if reason ~= "new match" then return end

        Replay.stop(true) -- старый прогон ещё идёт, а матч уже новый

    end

    lastAutoStart = os.clock()

    print("[BHL] AutoPlay (" .. reason .. "): " .. name)

    Replay.start(name)

end



do

    task.spawn(function()

        local t0 = os.clock()

        while State.Alive and os.clock() - t0 < 25 do

            local ch = LocalPlayer.Character

            if ch and ch:FindFirstChild("HumanoidRootPart") and towersFolder() and (waveValue() or waveLabel()) then break end

            task.wait(0.25)

        end

        local rest = 5 - (os.clock() - t0)

        if rest > 0 then task.wait(rest) end

        tryAutoPlay("load")



        local lastMD = waveValue()

        local lastWave = curWave()

        while State.Alive do

            task.wait(1)

            local md = waveValue()

            local w = curWave()

            if (md and md ~= lastMD) or (w < lastWave and lastWave > 1) then

                task.wait(5)

                tryAutoPlay("new match")

                w = curWave()

            end

            lastMD, lastWave = md, w

        end

    end)

end



---------------------------------------------------------------------

-- Интерфейс Rayfield (создаётся последним, в отдельном потоке)

---------------------------------------------------------------------

function State.Cleanup()

    State.Alive = false

    Recorder.active, Recorder.armed = false, false

    pcall(function() Replay.stop(true) end)

    pcall(hideRecOverlay)

    pcall(function() if markerGui then markerGui:Destroy() end end)

    for _, c in ipairs(State.Conns) do pcall(function() c:Disconnect() end) end

    pcall(function() if Rayfield then Rayfield:Destroy() end end)

end



task.spawn(function()

    local urls = {

        "https://sirius.menu/rayfield",

        "https://raw.githubusercontent.com/SiriusSoftwareLtd/Rayfield/main/source.lua",

    }

    local guisBefore = snapshotGuis()

    for _, url in ipairs(urls) do

        local ok, lib = pcall(function() return loadstring(game:HttpGet(url))() end)

        if ok and lib then Rayfield = lib break end

    end

    if not Rayfield or not State.Alive then

        warn("[BlackHoleHub_Macros_TD] Rayfield не загрузился (скрипт работает по F8 / F5)")

        return

    end



    -- уменьшаем окно как только оно появится

    task.spawn(function()

        for _ = 1, 100 do

            local done = false

            pcall(function()

                local root = (gethui and gethui()) or game:GetService("CoreGui")

                local g = root:FindFirstChild("Rayfield")

                local main = g and g:FindFirstChild("Main")

                if main then

                    if not main:FindFirstChild("BHL_Scale") then

                        local sc = Instance.new("UIScale")

                        sc.Name = "BHL_Scale"

                        sc.Scale = cfg.uiScale or (pcMode() and 0.92 or 0.72)

                        sc.Parent = main

                    end

                    done = true

                end

            end)

            if done then break end

            task.wait(0.05)

        end

    end)



    local Window = Rayfield:CreateWindow({

        Name = "BlackHoleHub_Macros_TD by ART1XL1S",

        LoadingTitle = "BlackHoleHub_Macros_TD",

        LoadingSubtitle = "by ART1XL1S",

        ConfigurationSaving = { Enabled = false },

        Discord = { Enabled = false },

        KeySystem = false,

        DisableRayfieldPrompts = true,

        DisableBuildWarnings = true,

    })

    if not State.Alive then return end

    markRayfieldGuis(guisBefore) -- теперь точно знаем, какой ScreenGui принадлежит Rayfield



    local function optName(o)

        if type(o) == "table" then return o.Title or o.Name or o[1] end

        return o

    end



    local SettingsTab

    local TabUI = {}            -- id -> { tab, dropdown, status, newName }

    local statusText = pcMode() and "F8 rec | F5 play" or "Ready"



    setStatus = function(text)

        statusText = tostring(text)

        for _, T in pairs(TabUI) do

            if T.status then pcall(function() T.status:Set(statusText) end) end

        end

    end



    -- любое действие во вкладке делает её активной (F8 / F5 / F6 и кнопки Rec / Position работают с активной вкладкой)

    local function activate(id)

        if State.mode == id then return true end

        if Recorder.active or Recorder.armed or Recorder.saving or Replay.playing then

            notify("Macros", "Идёт запись / повтор в другой вкладке — сначала останови", 4)

            return false

        end

        setMode(id)

        return true

    end



    local function refreshMacros(id, selectName)

        local T, pc = TabUI[id], PL.tabs[id]

        local list = listMacros(tabDir(id))

        local values = #list > 0 and list or { NO_MACRO }

        if selectName then pc.selectedMacro = selectName end

        if not table.find(values, pc.selectedMacro) then

            pc.selectedMacro = (values[1] ~= NO_MACRO) and values[1] or ""

        end

        if T and T.dropdown then

            pcall(function() T.dropdown:Refresh(values) end)

            pcall(function() T.dropdown:Set({ pc.selectedMacro ~= "" and pc.selectedMacro or NO_MACRO }) end)

        end

        saveAll()

    end



    -- ПК: кнопки меню отключены (только F8 / F5), чтобы клик не включал запись. Телефон: кнопки.

    local function buttonsAllowed()

        if pcMode() then

            notify("Macros", "ПК: F8 — запись, F5 — запуск/стоп, F6 — позиция", 3)

            return false

        end

        return true

    end



    local function buildMacroTab(def)

        local id = def.id

        local pc = PL.tabs[id]

        local T = { newName = "" }

        TabUI[id] = T

        T.tab = Window:CreateTab(def.title, id == "OFNTD" and "gamepad-2" or "layers")



        T.tab:CreateInput({

            Name = "Macro name", PlaceholderText = "Name",

            RemoveTextAfterFocusLost = false,

            Callback = function(txt) T.newName = txt end,

        })

        T.tab:CreateButton({

            Name = "Create",

            Callback = function()

                if not activate(id) then return end

                local n = createMacro(T.newName)

                if n then refreshMacros(id, n) end

            end,

        })



        do

            local initial = listMacros(tabDir(id))

            local values = #initial > 0 and initial or { NO_MACRO }

            if not table.find(values, pc.selectedMacro) then

                pc.selectedMacro = (values[1] ~= NO_MACRO) and values[1] or ""

            end

            T.dropdown = T.tab:CreateDropdown({

                Name = "Macro", Options = values,

                CurrentOption = { pc.selectedMacro ~= "" and pc.selectedMacro or NO_MACRO },

                MultipleOptions = false,

                Callback = function(o)

                    o = optName(o)

                    if o and o ~= NO_MACRO then

                        pc.selectedMacro = o

                        saveAll()

                    end

                end,

            })

        end



        T.tab:CreateButton({

            Name = "Record",

            Callback = function()

                if not buttonsAllowed() or not activate(id) then return end

                if Recorder.active or Recorder.armed then Recorder.stop(false) else task.spawn(Recorder.start) end

            end,

        })

        T.tab:CreateButton({

            Name = "Play",

            Callback = function()

                if not buttonsAllowed() or not activate(id) then return end

                if Recorder.active or Recorder.armed then notify("Macros", "Recording", 3) return end

                if Replay.playing then Replay.stop() else Replay.start(pc.selectedMacro) end

            end,

        })

        if not def.spawnLock then

            T.tab:CreateButton({

                Name = "Position",

                Callback = function()

                    if not activate(id) then return end

                    Recorder.addPosition()

                end,

            })

        end

        T.tab:CreateButton({

            Name = "Anchor",

            Callback = function()

                if not activate(id) then return end

                Recorder.setAnchor()

            end,

        })

        T.tab:CreateDropdown({

            Name = "Click Mode",

            Options = { "Roblox", "Signal", "Human", "Remote" }, CurrentOption = { pc.clickMode or "Roblox" },

            MultipleOptions = false,

            Callback = function(o)

                local m = optName(o)

                if m == "Signal" and not firesignal then

                    m = "Roblox"

                    notify("Click", "No firesignal -> Roblox", 4)

                elseif m == "Human" and not (HUMAN_OK and pcMode()) then

                    m = "Roblox"

                    notify("Click", "Human needs PC + mousemoveabs -> Roblox", 4)

                elseif m == "Human" then

                    notify("Click", "Human: Roblox fullscreen (F11)", 4)

                end

                pc.clickMode = m

                if State.mode == id then cfg.clickMode = m end

                saveAll()

            end,

        })

        if def.spawnLock then

            T.tab:CreateToggle({

                Name = "TP to Anchor", CurrentValue = pc.anchorTp ~= false,

                Callback = function(v) pc.anchorTp = v saveAll() end,

            })

            T.tab:CreateToggle({

                Name = "Remove other spawns", CurrentValue = pc.spawnLock ~= false,

                Callback = function(v) pc.spawnLock = v saveAll() end,

            })

        end

        T.tab:CreateToggle({

            Name = "Auto Execute", CurrentValue = pc.autoExec and true or false,

            Callback = function(v)

                pc.autoExec = v

                cfg.autoExecute = (PL.tabs.UNI.autoExec or PL.tabs.OFNTD.autoExec) and true or false

                saveAll()

                if v then task.delay(0.6, function() queueSelf(true) end) end

            end,

        })

        T.tab:CreateToggle({

            Name = "Auto Replay", CurrentValue = pc.autoPlay and true or false,

            Callback = function(v) pc.autoPlay = v saveAll() end,

        })



        local okA, errA = pcall(function()

        if def.spawnLock then

            local nights, levels = { "1", "2", "3", "4", "5", "6", "7" }, { "1", "2", "3", "4", "5", "6", "7", "8", "9", "10" }

            T.tab:CreateToggle({

                Name = "Auto Skip", CurrentValue = pc.autoSkip and true or false,

                Callback = function(v) pc.autoSkip = v saveAll() end,

            })

            T.tab:CreateToggle({

                Name = "Auto Vote", CurrentValue = pc.autoVote and true or false,

                Callback = function(v) pc.autoVote = v saveAll() end,

            })

            T.tab:CreateDropdown({

                Name = "Night", Options = nights, CurrentOption = { tostring(pc.voteNight or "1") }, MultipleOptions = false,

                Callback = function(o) pc.voteNight = optName(o) or "1" saveAll() end,

            })

            T.tab:CreateDropdown({

                Name = "Level", Options = levels, CurrentOption = { tostring(pc.voteLevel or "1") }, MultipleOptions = false,

                Callback = function(o) pc.voteLevel = optName(o) or "1" saveAll() end,

            })

            T.tab:CreateDropdown({

                Name = "Difficulty", Options = { "Easy", "Nightmare" },

                CurrentOption = { pc.voteDiff or "Easy" }, MultipleOptions = false,

                Callback = function(o) pc.voteDiff = optName(o) or "Easy" saveAll() end,

            })

            T.tab:CreateToggle({

                Name = "Auto Modifiers", CurrentValue = pc.autoMod and true or false,

                Callback = function(v) pc.autoMod = v saveAll() end,

            })

            local function opts(list) return #list > 0 and list or { "Scan first" } end

            local function clean(o)

                local r = {}

                for _, v in ipairs(type(o) == "table" and o or { o }) do

                    if v ~= "Scan first" then r[#r + 1] = v end

                end

                return r

            end

            T.modN = T.tab:CreateDropdown({

                Name = "Normal mods", Options = opts(pc.modKnownN), CurrentOption = pc.modSelN, MultipleOptions = true,

                Callback = function(o) pc.modSelN = clean(o) saveAll() end,

            })

            T.modE = T.tab:CreateDropdown({

                Name = "Event mods", Options = opts(pc.modKnownE), CurrentOption = pc.modSelE, MultipleOptions = true,

                Callback = function(o) pc.modSelE = clean(o) saveAll() end,

            })

            State.refreshMods = function()

                pcall(function() T.modN:Refresh(opts(pc.modKnownN)) T.modN:Set(pc.modSelN) end)

                pcall(function() T.modE:Refresh(opts(pc.modKnownE)) T.modE:Set(pc.modSelE) end)

            end

            T.tab:CreateButton({

                Name = "Scan Modifiers",

                Callback = function()

                    local n = State.scanMods()

                    notify("Modifiers", n > 0 and ("New: " .. n) or "Nothing new", 3)

                end,

            })

            T.tab:CreateToggle({

                Name = "Auto Speed", CurrentValue = pc.autoSpeed and true or false,

                Callback = function(v) pc.autoSpeed = v saveAll() end,

            })

            T.tab:CreateDropdown({

                Name = "Speed", Options = { "1.5x", "2x", "3x" },

                CurrentOption = { pc.speed or "2x" }, MultipleOptions = false,

                Callback = function(o) pc.speed = optName(o) or "2x" saveAll() end,

            })

        end

        end)

        if not okA then

            warn("[BHL] auto UI: " .. tostring(errA))

            notify("UI error", tostring(errA):sub(1, 140), 10)

        end

        T.status = T.tab:CreateLabel(statusText)

    end



    -- сначала вкладка, подходящая к текущей игре

    local orderIds = (State.mode == "OFNTD") and { "OFNTD", "UNI" } or { "UNI", "OFNTD" }

    for _, id in ipairs(orderIds) do

        local okT, errT = pcall(buildMacroTab, TABS[id])

        if not okT then

            warn("[BHL] tab " .. id .. ": " .. tostring(errT))

            notify("UI error", tostring(errT):sub(1, 140), 10)

        end

    end

    SettingsTab = Window:CreateTab("Settings", "settings")



    ---------------------------------------------- Settings

    SettingsTab:CreateSlider({

        Name = "Window size", Range = { 50, 140 }, Increment = 2, Suffix = "%",

        CurrentValue = math.floor((cfg.uiScale or (pcMode() and 0.92 or 0.72)) * 100),

        Callback = function(v)

            cfg.uiScale = v / 100

            saveAll()

            pcall(function()

                for _, g in ipairs({ game:GetService("CoreGui"), PlayerGui }) do

                    for _, d in ipairs(g:GetDescendants()) do

                        if d:IsA("UIScale") and d.Name == "BHL_Scale" then d.Scale = cfg.uiScale end

                    end

                end

            end)

        end,

    })

    SettingsTab:CreateToggle({

        Name = "Anti AFK", CurrentValue = cfg.antiAfk,

        Callback = function(v) cfg.antiAfk = v saveAll() end,

    })

    SettingsTab:CreateToggle({

        Name = "Record Remotes", CurrentValue = cfg.recordRemote,

        Callback = function(v) cfg.recordRemote = v saveAll() end,

    })

    SettingsTab:CreateToggle({

        Name = "Wait for money", CurrentValue = cfg.waitMoney,

        Callback = function(v) cfg.waitMoney = v saveAll() end,

    })

    SettingsTab:CreateToggle({

        Name = "Click markers", CurrentValue = cfg.showMarkers,

        Callback = function(v) cfg.showMarkers = v saveAll() end,

    })

    SettingsTab:CreateLabel(GAME_NAME)

    SettingsTab:CreateSlider({

        Name = "Click Y offset", Range = { -60, 60 }, Increment = 1, Suffix = " px",

        CurrentValue = math.clamp(cfg.clickOffsetY or 0, -60, 60),

        Callback = function(v) cfg.clickOffsetY = math.floor(v) saveAll() end,

    })





    for _, id in ipairs(orderIds) do refreshMacros(id) end

    if Replay.playing or Recorder.active then task.defer(hideRayfield) end -- UI создался уже во время записи/запуска

    notify("BlackHoleHub_Macros_TD", "by ART1XL1S — " .. GAME_NAME, 3)

end)
