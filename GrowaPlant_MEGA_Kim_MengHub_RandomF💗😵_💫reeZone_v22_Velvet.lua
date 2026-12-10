-- ═══════════════════════════════════════════════════════════════════════════
-- 🚀 AUTO22-OPEN BOOTSTRAP: GrowaPlant MEGA + Anti-Lag + Auto Rejoin (v9 UI/boot fixes)
-- • រត់ម្តងដំបូង → រក្សាទុក script ក្នុង workspace executor ដោយស្វ័យប្រវត្តិ
-- • ក្រោយ rejoin / teleport → script បើករត់ឡើងវិញដោយខ្លួនឯង (queue_on_teleport)
-- • ចង់ឲ្យបើកពេលចូលហ្គេមដោយមិនចាំបាច់ paste: ដាក់ឯកសារនេះក្នុងថត autoexec របស់ executor
-- ★ v9 fixes: include MegaV12Mobile in the global Mini UI toggle; harden teleport queue state.
-- ═══════════════════════════════════════════════════════════════════════════
local FILE = "GrowaPlant_MEGA_AntiLag_Merged.lua"

-- កុំឲ្យរត់ជាន់គ្នា (autoexec + queue_on_teleport + execute ដោយដៃ)
if _G.MEGA_BOOT_LOCK then return end
_G.MEGA_BOOT_LOCK = true
task.delay(20, function() _G.MEGA_BOOT_LOCK = nil end)
-- កំណត់ជា true តែបន្ទាប់ពី queue_on_teleport ដំណើរការជោគជ័យ
_G.MEGA_BOOT_QUEUED = false

local SRC = [==[
-- ═══════════════════════════════════════════════════════════════════════════
-- 💧🌱⚡ GrowaPlant MEGA v13.28 + Ultimate Anti-Lag v1.5 (Merged)
-- ដាក់បញ្ចូលគ្នាក្នុង script តែមួយ · ដំណើរការ GrowaPlant មុន រួចបើក Anti-Lag
-- បិទទាំងពីរ: _G.MEGA_COMBINED.Stop()
-- ═══════════════════════════════════════════════════════════════════════════

if _G.MEGA_COMBINED and _G.MEGA_COMBINED.Stop then
    pcall(_G.MEGA_COMBINED.Stop)
    task.wait(0.3)
end

-- ★ Pathfinding: ចៀសទឹក, ចូលចិត្តដើរលើផ្លូវ/ចិញ្ចើមផ្លូវ
local PATH_COSTS = {
    Water = math.huge,
    Asphalt = 1, Pavement = 1, Concrete = 1, Cobblestone = 1, Brick = 1, Slate = 1, Marble = 1,
    Granite = 1, Wood = 1, WoodPlanks = 1, Fabric = 1, Limestone = 1, Sandstone = 1, Basalt = 1,
    Plastic = 1.5, SmoothPlastic = 1.5, Metal = 2, DiamondPlate = 2, Grass = 2, Ground = 2,
    Default = 4,
}

local function RunGrowaPlant()
    -- ═══════════════════════════════════════════════════════════════════════════
    -- 💧🌱 GrowaPlant MEGA v13.28 — Clean Edition (No Ghost Mode)
    -- ★ v8 (from v7): ជួសជុល "too many local variables" (>200) ក្នុង RunGrowaPlant — បែងចែក scope ជា do…end + hoist · logic មិនប្តូរ
    -- ★ v17: Walking 100/100 (ផ្លូវតែមួយជាមួយ Path Guide · ទាញត្រង់ · ចៀសជញ្ជាំង/ជ្រុង)
    -- ★ v13.29: Walking 10/10 (ផ្លូវនៅកណ្តាល · ដើររលូន · ដោះស្រាយជាប់ · គណនាថ្មីពេលចេញផ្លូវ)
    -- ═══════════════════════════════════════════════════════════════════════════
    -- ★ v13.28 (from v13.23): ធ្វើបច្ចុប្បន្នភាពលេខកំណែឲ្យស៊ីគ្នាទាំងអស់ (header, ScriptVersion, banner, UI, save)
    -- ★ v13.23 (from v13.22): ទិញ/លក់ជាបាច់ + ដាំវិញ + កាបូប mini
    --   ✅ ទិញម្តង N (Buy Amount) ម្តងហើយម្តងទៀត រហូតដល់ Buy Up To (ឧ. 10 ម្តង → 100) · ទិញបានទាំងផ្លូវដើរ/ក្នុង cycle
    --   ✅ លក់ម្តង N (Sell batch) រហូតអស់ · គ្រប់ "Sell when ≥ N" ទើបទៅលក់
    --   ✅ លក់/ទិញរួច → ត្រឡប់មកស្រែ ហើយដាំវិញ (🌱 Replant after sell)
    --   ✅ ⚡ Auto Sell ALL (direct remote) + 🎒 Mini Inventory (Status tab)
    --   ✅ ជួសជុល "Harvest inventory full" listener (Notification នៅ RemoteEvents.GrowaPlantRemotes)
    --   ✅ Debug log លំនាំដើមបិទ · banner/version ស៊ីគ្នា
    -- ★ v13.22 (from v13.20): អានចំនួនផ្លែឈើ + លក់ពេលគ្រប់ N (រួមបញ្ចូលគំនិតល្អៗពី DeepSeek)
    --   ✅ PendingHarvest ក្នុងមួយ crop + TTL (ប៉ាន់ស្មានពេលអានមិនបាន)
    --   ✅ មិនដើរទៅផ្សារបើគ្មានផ្លែ (pre-walk check)
    --   ✅ remoteSellCrop return ចំនួនដែលលក់បាន (លក់បានមួយផ្នែក)
    --   ✅ Slider Fail Cooldown + save/load; cooldown តែពេលមានផ្លែតែលក់មិនចេញ
    --   ✅ destroyMobileGUI (ជួសជុល leak) + status label លម្អិត
    --   ✅ readCropCount: អានពីច្រើនប្រភព (Inventory/Attribute/Tool) + ឈ្មោះច្រើនបែប
    --   ✅ អានបាន 0 តែបានច្រូតគ្រប់ → blind sell (ជួសជុលករណីមិនលក់ជារៀងរហូត)
    --   ✅ លក់បរាជ័យ → retry ម្តងទៀត មុន cooldown
    --   ✅ SellAll លំនាំដើម = false (ដើម្បីឲ្យ "លក់ពេលគ្រប់ N" ដំណើរការ)
    -- ★ v13.19 (from v13.18): រក remote ក្នុងទីតាំងថ្មី RemoteEvents.Remotes (ជួសជុលដាំ/កាន់ seed)
    -- ★ v13.18 (from v13.17): Sell fixes
    --   ✅ គ្មានគ្រាប់ពូជ → លក់ទោះមិនទាន់គ្រប់ N (កុំជាប់គាំង)
    --   ✅ លក់បរាជ័យ → cooldown 60s (SellFailCooldown)
    --   ✅ doMarketTrip ផ្លូវមិនដើរ កំណត់ IsShopping (race fix)
    -- ★ v13.17 (from v13.16):
    --   ✅ Version consistency: 13.17 everywhere (6 places)
    --   ✅ SellCrops Guard: reset to all-true when empty (UI+Config sync)
    --   ✅ AllowedCrops Guard: same treatment
    --   ✅ onWindowClosed: _G.MEGA_MobileFrame = nil (leak fix)
    --   ✅ Startup spawns: Loops.Running guards
    -- ★ v13.16: _G.MEGA_MobileFrame = nil in Stop()
    -- ★ v13.15: Removed Ghost Mode + Ghost Anchor; Sell after final harvest
    -- ═══════════════════════════════════════════════════════════════════════════

    if _G.MEGA_GrowaPlant_Instance and _G.MEGA_GrowaPlant_Instance.Stop then
        pcall(_G.MEGA_GrowaPlant_Instance.Stop)
        task.wait(0.6)
    end

    local Rayfield, okRF, Players, UserInputService, ReplicatedStorage, RunService, VirtualInputManager, TeleportService, LocalPlayer, playerGui
    local findRemote, GrowaRemotes, GrowaRequest, PlantAt, InventoryUse, InventoryVisual, HAS_FIRESIGNAL, pbarRemote, ItemVisualData, CROPS
    local POSITIONS, Config, S, Loops, conn, Notify, LogBuf, Log, GetCharacter, GetRawHumanoid
    local GetHRP, GetPosition, formatPos, getDistance, getFieldGround, isJobStarted, safeLoop, saveAll, loadAll
    do -- ★ v8: scope block (កាត់បន្ថយ local ក្រោម 200)
    -- ★ v22: UI = Velvet (DexCodeSX) · adapter ឲ្យ UI code ចាស់ (Create* style) ដំណើរការលើ Velvet ដោយមិនកែ 1000+ បន្ទាត់
    okRF, Rayfield = pcall(function()
        local Velvet = loadstring(game:HttpGet("https://raw.githubusercontent.com/DexCodeSX/Velvet/main/Library.lua"))()
        assert(type(Velvet) == "table", "Velvet load failed")
        local uid = 0
        local function nid() uid = uid + 1; return "mega_" .. uid end
        local function toList(v)
            if type(v) == "table" then return v end
            if v ~= nil and v ~= "" then return {v} end
            return {}
        end
        local Shim = {}
        function Shim:Notify(o)
            o = o or {}
            pcall(function()
                Velvet:Notify({Title = tostring(o.Title or "MEGA"), Content = tostring(o.Content or ""), Duration = o.Duration or 2})
            end)
        end
        function Shim:CreateWindow(wo)
            wo = wo or {}
            local vw = Velvet:CreateWindow({Title = tostring(wo.Name or "MEGA"), SubTitle = "Kim_MengHub"})
            local win = {_destroying = false}
            Velvet:OnDestroy(function()
                if not win._destroying and win._closed then pcall(win._closed) end
            end)
            function win:SetClosedCallback(fn) self._closed = fn end
            function win:Destroy() self._destroying = true; pcall(function() Velvet:Destroy() end) end
            function win:CreateTab(name)
                name = tostring(name or "Tab")
                -- ★ Velvet កាត់ឈ្មោះ tab ជា byte លើទូរស័ព្ទ → ដក emoji នាំមុខចេញ កុំឲ្យអក្សរបែក
                local plain = name:gsub("^[^%w]+", "")
                if plain == "" then plain = name end
                local vt = vw:AddTab(plain)
                local sec
                local tab = {}
                local function cur()
                    if not sec then sec = vt:AddSection(plain) end
                    return sec
                end
                function tab:CreateSection(n)
                    sec = vt:AddSection(tostring(n or plain))
                    return {Set = function() end}
                end
                function tab:CreateDivider() pcall(function() cur():AddDivider() end) end
                function tab:CreateLabel(t)
                    if type(t) == "table" then t = t.Text or t.Title or "" end
                    local p = cur():AddParagraph({Content = tostring(t or "")})
                    return {Set = function(_, txt) pcall(function() p:Set(tostring(txt)) end) end}
                end
                function tab:CreateParagraph(o)
                    o = o or {}
                    local p = cur():AddParagraph({Title = o.Title, Content = tostring(o.Content or "")})
                    return {Set = function(_, a) pcall(function() p:Set(type(a) == "table" and tostring(a.Content or "") or tostring(a)) end) end}
                end
                function tab:CreateButton(o)
                    o = o or {}
                    cur():AddButton({Text = tostring(o.Name or "Button"), Callback = o.Callback or function() end})
                    return {Set = function() end}
                end
                function tab:CreateToggle(o)
                    o = o or {}
                    local t = cur():AddToggle(nid(), {Text = tostring(o.Name or "Toggle"), Default = o.CurrentValue == true,
                        Callback = o.Callback or function() end})
                    return {Set = function(_, v) pcall(function() t:Set(v == true) end) end}
                end
                function tab:CreateSlider(o)
                    o = o or {}
                    local r = o.Range or {0, 100}
                    local cb = o.Callback or function() end
                    local s = cur():AddSlider(nid(), {Text = tostring(o.Name or "Slider"), Min = r[1], Max = r[2],
                        Increment = o.Increment or 1, Suffix = o.Suffix or "", Default = o.CurrentValue, Callback = cb})
                    return {Set = function(_, v) pcall(function() s:Set(v) end) end}
                end
                function tab:CreateInput(o)
                    o = o or {}
                    local cb = o.Callback or function() end
                    local inp = cur():AddInput(nid(), {Text = tostring(o.Name or "Input"), Default = tostring(o.CurrentValue or ""),
                        Placeholder = o.PlaceholderText or "", Callback = function(v) cb(v) end})
                    return {Set = function(_, v) pcall(function() inp:Set(tostring(v)) end) end}
                end
                function tab:CreateDropdown(o)
                    o = o or {}
                    local values = o.Options or {}
                    local multi = o.MultipleOptions == true
                    local cb = o.Callback or function() end
                    -- Velvet multi ឲ្យ map {name=true} · UI ចាស់រំពឹង list → បម្លែងតាមលំដាប់ Options
                    local function toOut(sel)
                        if not multi then return sel end
                        local out = {}
                        for _, v in ipairs(values) do if sel[v] then table.insert(out, v) end end
                        return out
                    end
                    local function toSel(v)
                        if not multi then return toList(v)[1] end
                        local m = {}
                        for _, x in ipairs(toList(v)) do m[x] = true end
                        return m
                    end
                    local d = cur():AddDropdown(nid(), {
                        Text = tostring(o.Name or "Dropdown"), Values = values, Multi = multi,
                        Default = multi and toList(o.CurrentOption) or (toList(o.CurrentOption)[1] or values[1]),
                        Callback = function(sel) cb(toOut(sel)) end})
                    return {
                        Set = function(_, v)
                            pcall(function() d:Set(toSel(v)) end)
                            pcall(cb, multi and toList(v) or toList(v)[1])
                        end,
                        Refresh = function(_, nv) values = nv or values; pcall(function() d:Refresh(values) end) end,
                    }
                end
                return tab
            end
            return win
        end
        return Shim
    end)
    if not okRF or not Rayfield then warn("⚠️ Velvet UI failed", okRF and "" or tostring(Rayfield)); return end

    Players = game:GetService("Players")
    UserInputService = game:GetService("UserInputService")
    ReplicatedStorage = game:GetService("ReplicatedStorage")
    local HttpService = game:GetService("HttpService")
    RunService = game:GetService("RunService")
    VirtualInputManager = game:GetService("VirtualInputManager")
    TeleportService = game:GetService("TeleportService")
    LocalPlayer = Players.LocalPlayer
    playerGui = LocalPlayer:WaitForChild("PlayerGui")

    -- ★ v13.19: ហ្គេមបានផ្លាស់ remote ទៅ ReplicatedStorage.RemoteEvents.Remotes
    -- រកក្នុងទីតាំងចាស់ ទីតាំងថ្មី ហើយបើនៅតែមិនឃើញ ស្វែងរកជ្រៅ (recursive)
    function findRemote(name, timeout)
        local t0 = os.clock()
        repeat
            local c = ReplicatedStorage:FindFirstChild(name)
            if c then return c end
            local re = ReplicatedStorage:FindFirstChild("RemoteEvents")
            if re then
                c = re:FindFirstChild(name)
                if c then return c end
                local r = re:FindFirstChild("Remotes")
                if r then
                    c = r:FindFirstChild(name)
                    if c then return c end
                end
            end
            c = ReplicatedStorage:FindFirstChild(name, true)
            if c then return c end
            if (timeout or 0) > 0 then task.wait(0.5) end
        until os.clock() - t0 >= (timeout or 0)
        return nil
    end

    GrowaRemotes = findRemote("GrowaPlantRemotes", 15)
    GrowaRequest = (GrowaRemotes and GrowaRemotes:FindFirstChild("Request")) or findRemote("Request", 0)
    PlantAt = (GrowaRemotes and GrowaRemotes:FindFirstChild("PlantAt")) or findRemote("PlantAt", 0)
    local ProgressBarBridge = findRemote("ProgressBarBridge", 0)

    InventoryUse = findRemote("InventoryUse", 10)
    InventoryVisual = findRemote("InventoryVisual", 0)
    print("[MEGA] remotes:",
        "GrowaPlantRemotes=" .. tostring(GrowaRemotes and GrowaRemotes:GetFullName()),
        "PlantAt=" .. tostring(PlantAt and PlantAt:GetFullName()),
        "Request=" .. tostring(GrowaRequest and GrowaRequest:GetFullName()),
        "InventoryUse=" .. tostring(InventoryUse and InventoryUse:GetFullName()))
    HAS_FIRESIGNAL = (type(firesignal) == "function")

    pbarRemote = nil
    if ProgressBarBridge then
        pcall(function() pbarRemote = ProgressBarBridge:WaitForChild("Remote", 2) end)
    end

    ItemVisualData = {
        ["Water"]    = {AssetId="rbxassetid://121404752159851", A=10, B=0.94999998807907104, C=1.1100000143051147},
        ["Sandwich"] = {AssetId="rbxassetid://83779669769678",  A=10, B=1.1000000238418579,  C=0.89999997615814209},
    }

    CROPS = {
        {name = "Tomato",     icon = "🍅", seed = 10,  sell = 35,  grow = 60},
        {name = "Corn",       icon = "🌽", seed = 25,  sell = 85,  grow = 120},
        {name = "Strawberry", icon = "🍓", seed = 55,  sell = 165, grow = 240},
        {name = "Carrot",     icon = "🥕", seed = 90,  sell = 270, grow = 360},
        {name = "Watermelon", icon = "🍉", seed = 180, sell = 480, grow = 480},
    }

    -- ★ save ដាច់ដោយឡែកតាមឈ្មោះគណនី (Player.Name) · បើគ្មានឯកសារថ្មី ប្រើឯកសារចាស់ V12 ជាចំណុចចាប់ផ្តើម
    local SAVE_FILE = "GrowaPlant_MEGA_" .. (tostring(LocalPlayer.Name):gsub("[^%w_%-]", "_")) .. "_" .. tostring(LocalPlayer.UserId) .. ".json"
    print("[MEGA] account:", LocalPlayer.Name, "(" .. tostring(LocalPlayer.UserId) .. ") → save file:", SAVE_FILE)

    POSITIONS = {
        WateringZone = Vector3.new(1978.5, 14.774, -271.429),
        Field1       = Vector3.new(1978, 12, -271),
        Field2       = Vector3.new(2035.454, 11.085, -216.876),
        Field3       = Vector3.new(1918.329, 9.835, -340.251),
        Field4       = Vector3.new(2035.329, 9.835, -340.251),
        SeedShop     = Vector3.new(0, 0, 0),
        FarmerSpot   = Vector3.new(0, 0, 0),  -- ★ ទីតាំង FARMER ដែលអ្នក Save (0,0,0 = មិនទាន់កំណត់)
        JobStart     = Vector3.new(0, 0, 0),  -- ★ v13.28: ចំណុចចាប់ផ្តើមការងារ (0,0,0 = មិនទាន់កំណត់ → មិនដើរ)
    }


    Config = {
        ScriptVersion = "13.28",
        AutoKeys = {    "AutoStartJob", "WalkToJobSpot",    "FullCycle", "AutoPlant", "AutoHarvest", "AutoWater", "AutoPatrol",    "AutoBuySeed", "AutoSellCrop", "AutoSellAllDirect", "SellAll",    "AutoEat", "AutoDrink", "AutoRespawn", "AutoReconnect",    "AntiAFKEnabled", "AFKJumpEnabled", "AFKActionEnabled",},  -- ★ v13.28: toggle Auto ទាំងអស់ ដែល save/load
        AutoStartJob = true, WalkToJobSpot = true, StartJobCooldown = 6,
        AnySeed = true, CropPriority = "Selected",
        BuyCrop = "Tomato", AutoCloseShop = true, AutoCloseX = true, AutoCloseXDelay = 1.5,
        AllowedCrops = {Tomato = true, Corn = true, Strawberry = true, Carrot = true, Watermelon = true},
        SelectedField = 1, SelectedCrop = "Watermelon",
        GridRows = 2, GridCols = 3, TargetPlantCount = 6,
        UseCustomPositions = false, CustomPositions = {},
        UseFreeZone = true, FreeZoneA = nil, FreeZoneB = nil, FreeZoneSpacing = 4, FreeZoneNewPct = 50, FreeZoneMemory = 120, ShowFreeZone = true,
        FreeZoneScale = 0.72, FreeZoneCustom = false,
        PlantDelay = 0.35, MaxPlantRetries = 2, MaxPlantPasses = 5,
        HarvestDelay = 1.5, MaxHarvestWait = 480, HarvestWalkDelay = 0.15,
        MinWaterPercent = 10, TargetWaterPercent = 100, WaterDelay = 1.5,
        RefillMaxWait = 30, ProgressBarSmoothDuration = 0.5, AutoSelectCrop = true,
        WalkSpeed = 35, ArrivalDistance = 5, PatrolSpeed = 30, PatrolDelay = 0.5,
        AutoPatrol = false, PatrolTopUp = true, PatrolHarvest = true, PatrolWater = true,
        PatrolCheckInterval = 1, AutoEquipSeed = true, AutoUnequipAfterPlant = true,
        AutoEquipWatering = true, AutoRefill = true, AutoReturn = true,
        AutoReturnField = true, ReturnFieldDist = 50,  -- ★ ឆ្ងាយពីស្រែជាង N studs → ដើរមកដាំវិញ
        SellAll = false, AutoSellAllDirect = false, DirectSellInterval = 3, AutoSellCrop = false, AutoHarvest = false, AutoPlant = false, AutoWater = false,
        FullCycle = false, ShowPreview = false, WaitForGrowth = true,
        TendInterval = 10, TendCheckHarvest = 5,
        ShowMarker = false, ShowZoneSphere = false, ShowWaypointBeam = false,
        ShowPlantPositions = false, ShowCustomSpots = true, SpoofProgressBar = true,
        ZoneColor = Color3.fromRGB(0, 200, 255), ZoneRadius = 15, CycleDelay = 2,
        VerifyRemoteResults = true, RemoteVerifyDelay = 0.5,
        UseRaycastSnap = true, RaycastMaxMisses = 2, Debug = false,
        BuyTarget = 100, AutoLevelCrop = true, LevelCropMap = {"Tomato", "Corn", "Strawberry", "Carrot", "Watermelon"},
        HumanMode = false, HumanSpeed = 24, HumanJitter = 0.35, HumanBreaks = true,
        HumanBreakChance = 0.1, HumanBreakMin = 4, HumanBreakMax = 14,
        SellCrops = {Tomato = true, Corn = true, Strawberry = true, Carrot = true, Watermelon = true},
        SellMinCount = 10, SellBatchSize = 10, ReplantAfterSell = true, SellWalkToShop = true, SellBlindMax = 30, SellPendingTTL = 120, SellStrict = true,
        AutoBuySeed = false, BuyThreshold = 6, BuyAmount = 10, BuyMaxPrice = 10000,
        BuyCooldown = 1.5, BuyFailCooldown = 8,
        WalkToShop = true, BuyWalkTimeout = 60, ReturnFromShop = true, SeedShopRadius = 12,
        AutoEat = true, EatItemName = "Sandwich", EatThreshold = 10, EatIntervalMin = 30,
        AutoDrink = true, DrinkItemName = "Water", DrinkThreshold = 10, DrinkIntervalMin = 30,
        ConsumeCheckInterval = 1, ConsumeFailCooldown = 60,
        ConsumeMinGap = 6, ConsumeForceBelow = 5, ConsumeChainMax = 6,  -- ★ ញ៉ាំ/ផឹកម្តងគត់ ចាំរហូតដល់តម្លៃឡើងលើ threshold+10 (ឬ 150s ប្រសិនបើនៅទាប)
        WaterHoldInterval = 60, WaterHoldDuration = 3,
        SandwichHoldInterval = 60, SandwichHoldDuration = 3,
        HoldOnlyWhenIdle = true, ShowVisualOnUse = true,
        AntiAFKEnabled = true, AntiAFKInterval = 60, AntiAFKRandom = true,
        AFKJumpEnabled = false, AFKJumpInterval = 15, AFKJumpRandom = true, JumpCount = 2,
        AFKActionEnabled = false, AFKActionMode = "Mouse", AFKActionInterval = 15, AFKActionRandom = true,
        AutoRespawn = true, RespawnDelay = 2, RespawnButtonText = "respawn",
        AutoReconnect = false,
        LockPositionEnabled = false, LockPositionTolerance = 1.0,
        LockReturnDelay = 2, LockRetryMax = 5,
    }

    S = {
        PreviewParts = {}, CustomSpotParts = {},
        PlantMarkers = {}, PlantMarkerFolder = nil,
        Marker = nil, ZoneSphere = nil, ZoneRing = nil, Beam = nil, BeamAttachments = {},
        Distance = 0,
        PlantedCount = 0, HarvestedCount = 0, WateredCount = 0,
        RefillCount = 0, FullRefillCount = 0, ReturnCount = 0,
        SoldCount = 0, BoughtCount = 0,
        HarvestBase = 0,
        PendingHarvest = {}, PendingHarvestT = {}, SellBlindFails = 0,
        EquipSeedCount = 0, EquipWaterCount = 0,
        TendCount = 0, PatrolCount = 0, Cycles = 0,
        PatrolIndex = 1, CurrentAction = "IDLE",
        IsBusy = false, IsRefilling = false, IsCycleRunning = false, IsTending = false,
        IsShopping = false, ShopWalkCount = 0,
        StartTime = os.clock(), NC = {},
        LastBuyT = 0, LastBuyFailT = 0,
        LastTripT = 0,
        Consuming = false,
        LastEat = 0, LastDrink = 0, LastEatReal = 0, LastDrinkReal = 0,
        LastEatFail = 0, LastDrinkFail = 0,
        EatCount = 0, DrinkCount = 0,
        AutoEquipWater = false, AutoEquipSandwich = false,
        LastEquipWater = 0, LastEquipSandwich = 0,
        WaterHoldStart = nil, SandwichHoldStart = nil,
        WaterHoldCount = 0, SandwichHoldCount = 0,
        UseItemCount = 0, LastUseItem = 0,
        AFKRunning = false, AFKCount = 0, LastAFK = 0,
        AFKJumpRunning = false, AFKJumpCount = 0, LastAFKJump = 0,
        AFKActionRunning = false, AFKActionCount = 0, LastAFKAction = 0,
        RespawnCount = 0, LastRespawn = 0, RespawnButtonCache = nil, RespawnCacheTime = 0,
        DiedConnection = nil,
        LockPosition = false, LockedCFrame = nil, LockedPosition = nil,
        LockConnection = nil, LockResetCount = 0, LockRetryCount = 0,
    }

    Loops = { Running = true }

    local Conns = {}
    function conn(signal)
        return {Connect = function(_, fn)
            local c = signal:Connect(fn)
            Conns[#Conns + 1] = c
            return c
        end}
    end

    S.DestroyMobileGUI = function()
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        if pg then
            local old = pg:FindFirstChild("MegaV12Mobile")
            if old then pcall(function() old:Destroy() end) end
        end
        _G.MEGA_MobileFrame = nil
    end

    _G.MEGA_GrowaPlant_Instance = {
        Stop = function()
            pcall(saveAll)   -- ★ v19: save មុនបិទ toggle ទាំងអស់
            Loops.Running = false
            for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
            Conns = {}
            Config.FullCycle = false; Config.AutoPlant = false; Config.AutoHarvest = false
            Config.AutoWater = false; Config.AutoPatrol = false; Config.AutoBuySeed = false
            Config.AutoEat = false; Config.AutoDrink = false; Config.AutoSellCrop = false
            Config.AntiAFKEnabled = false; Config.AFKJumpEnabled = false; Config.AFKActionEnabled = false
            Config.AutoRespawn = false; Config.AutoReconnect = false; Config.AutoStartJob = false
            S.IsBusy = false; S.IsRefilling = false; S.IsCycleRunning = false; S.IsTending = false
            S.IsShopping = false; S.Consuming = false
            S.AutoEquipWater = false; S.AutoEquipSandwich = false
            S.WaterHoldStart = nil; S.SandwichHoldStart = nil
            S.AFKRunning = false; S.AFKJumpRunning = false; S.AFKActionRunning = false
            S.LockPosition = false
            if S.LockConnection then pcall(function() S.LockConnection:Disconnect() end); S.LockConnection = nil end
            if S.DiedConnection then pcall(function() S.DiedConnection:Disconnect() end); S.DiedConnection = nil end
            if _G.MEGA_RayfieldWindow then
                pcall(function() _G.MEGA_RayfieldWindow:Destroy() end)
                _G.MEGA_RayfieldWindow = nil
            end
            S.DestroyMobileGUI()
            if S.DestroyInvMini then pcall(S.DestroyInvMini) end
            if _G.MEGA_ClearVisuals then pcall(_G.MEGA_ClearVisuals) end
            if _G.MEGA_ClearPlantMarkers then pcall(_G.MEGA_ClearPlantMarkers) end
            if _G.MEGA_ClearCustomSpotVisuals then pcall(_G.MEGA_ClearCustomSpotVisuals) end
        if _G.MEGA_FZClear then pcall(_G.MEGA_FZClear) end
        end
    }

    -- ═══════════════════════════════════════════════════════════════════════════
    -- HELPERS
    -- ═══════════════════════════════════════════════════════════════════════════
    function Notify(k, t, c, d)
        local now = os.clock(); d = d or 1.5
        if S.NC[k] and now - S.NC[k] < 3 then return end
        S.NC[k] = now
        pcall(function() Rayfield:Notify({Title=t, Content=c, Duration=d}) end)
    end
    LogBuf = {}
    _G.MEGA_LogBuf = LogBuf
    function Log(...)
        -- ★ ចាប់ទុកសារ 60 ចុងក្រោយជានិច្ច (សម្រាប់ផ្ទាំង Farm Info / Copy Log)
        local parts = table.pack(...)
        for i = 1, parts.n do parts[i] = tostring(parts[i]) end
        LogBuf[#LogBuf + 1] = string.format("[%0.0fs] %s", os.clock() - (S and S.StartTime or 0), table.concat(parts, " ", 1, parts.n))
        if #LogBuf > 60 then table.remove(LogBuf, 1) end
        if Config.Debug then print("[MEGA v13.28]", ...) end
    end
    function GetCharacter() return LocalPlayer.Character end
    function GetRawHumanoid()
        local c = GetCharacter(); if not c then return nil end
        return c:FindFirstChildOfClass("Humanoid")
    end
    function GetHRP()
        local c = GetCharacter(); if not c then return nil end
        return c:FindFirstChild("HumanoidRootPart")
    end
    function GetPosition()
        local h = GetHRP(); return h and h.Position or nil
    end
    function formatPos(pos)
        if not pos then return "N/A" end
        return string.format("(%.1f, %.1f, %.1f)", pos.X, pos.Y, pos.Z)
    end
    function getDistance()
        local myPos = GetPosition()
        if not myPos then return 0 end
        return (myPos - POSITIONS.WateringZone).Magnitude
    end

    local _fieldGroundCache, _fieldGroundCacheT = {}, {}
    function getFieldGround(idx)
        idx = idx or Config.SelectedField or 1
        local cached = _fieldGroundCache[idx]
        if cached and cached.Parent and (os.clock() - (_fieldGroundCacheT[idx] or 0)) < 5 then
            return cached
        end
        local name = "GrowaPlantField" .. idx
        local map = workspace:FindFirstChild("Map")
        local farmer = map and map:FindFirstChild("Farmer")
        local f = (farmer and farmer:FindFirstChild(name)) or workspace:FindFirstChild(name, true)
        local result = nil
        if f then result = f:FindFirstChild("Groud") or f:FindFirstChild("Ground") end
        _fieldGroundCache[idx] = result
        _fieldGroundCacheT[idx] = os.clock()
        return result
    end
    function isJobStarted()
        local d = LocalPlayer:FindFirstChild("PlantJobData")
        if not d then return false end
        local s = d:FindFirstChild("JobStarted")
        return s and s.Value == true
    end

    function safeLoop(fn, interval)
        task.spawn(function()
            while Loops.Running do
                task.wait(interval)
                if not Loops.Running then break end
                if S.BankPaused then
                    repeat task.wait(0.2) until not S.BankPaused or not Loops.Running
                    if not Loops.Running then break end
                end
                local ok, err = pcall(fn)
                if not ok then warn("[MEGA] Loop error:", err) end
            end
        end)
    end

    -- ═══════════════════════════════════════════════════════════════════════════
    -- SAVE/LOAD
    -- ═══════════════════════════════════════════════════════════════════════════
    -- ★ v16: ប្រព័ន្ធ save ទូទៅ — ការកំណត់ដែលមិនធ្លាប់ save (Bank, Rejoin, HUD, Walk Speed, Water %, ...)
    _G.MEGA_PERSIST = {}; _G.MEGA_PERSIST_STORE = nil
    local function megaStore()
        if _G.MEGA_PERSIST_STORE then return _G.MEGA_PERSIST_STORE end
        local st = {}
        pcall(function()
            if isfile and readfile and isfile(SAVE_FILE) then
                local d = HttpService:JSONDecode(readfile(SAVE_FILE))
                if type(d) == "table" and type(d.Extra) == "table" then st = d.Extra end
            end
        end)
        _G.MEGA_PERSIST_STORE = st
        return st
    end
    _G.MEGA_Persist = function(name, tbl, keys)
        local st = megaStore()
        local saved = st[name]
        if type(saved) == "table" then
            for _, k in ipairs(keys) do
                local v = saved[k]
                if v ~= nil and type(v) == type(tbl[k]) then tbl[k] = v end
            end
        end
        _G.MEGA_PERSIST[name] = {tbl = tbl, keys = keys}
    end
    _G.MEGA_Persist("Main", Config, {"AutoSelectCrop","CycleDelay","MinWaterPercent","TargetWaterPercent",
        "PatrolHarvest","PatrolTopUp","PatrolWater","ReturnFieldDist","WaitForGrowth","WalkSpeed","RespawnDelay","RespawnButtonText",
        "AutoLevelCrop","AutoReturnField","ReplantAfterSell","Debug","HoldOnlyWhenIdle","AutoCloseX","AutoCloseXDelay"})  -- ★ v19: ការកំណត់ UI ដែលមិនធ្លាប់ save
    function saveAll()
        local data = {}
        for name, pos in pairs(POSITIONS) do
            if pos then data[name] = {X = pos.X, Y = pos.Y, Z = pos.Z} end
        end
        data.GridRows = Config.GridRows; data.GridCols = Config.GridCols
        data.TargetPlantCount = Config.TargetPlantCount
        data.SelectedField = Config.SelectedField; data.SelectedCrop = Config.SelectedCrop
        data.ZoneRadius = Config.ZoneRadius
        data.TendInterval = Config.TendInterval; data.MaxHarvestWait = Config.MaxHarvestWait
        data.PatrolSpeed = Config.PatrolSpeed; data.PatrolDelay = Config.PatrolDelay
        data.ProgressBarSmoothDuration = Config.ProgressBarSmoothDuration
        data.ShowPlantPositions = Config.ShowPlantPositions; data.ShowCustomSpots = Config.ShowCustomSpots
        data.ShowMarker = Config.ShowMarker; data.ShowZoneSphere = Config.ShowZoneSphere
        data.ShowWaypointBeam = Config.ShowWaypointBeam; data.SpoofProgressBar = Config.SpoofProgressBar
        data.ZoneColor = {R = Config.ZoneColor.R, G = Config.ZoneColor.G, B = Config.ZoneColor.B}
        data.UseCustomPositions = Config.UseCustomPositions
        data.UseFreeZone = Config.UseFreeZone; data.FreeZoneNewPct = Config.FreeZoneNewPct; data.FreeZoneSpacing = Config.FreeZoneSpacing; data.ShowFreeZone = Config.ShowFreeZone
        data.FreeZoneScale = Config.FreeZoneScale; data.FreeZoneCustom = Config.FreeZoneCustom
        data.FreeZoneA = Config.FreeZoneA and {X = Config.FreeZoneA.X, Y = Config.FreeZoneA.Y, Z = Config.FreeZoneA.Z} or nil
        data.FreeZoneB = Config.FreeZoneB and {X = Config.FreeZoneB.X, Y = Config.FreeZoneB.Y, Z = Config.FreeZoneB.Z} or nil
        data.CustomPositions = {}
        for _, pos in ipairs(Config.CustomPositions) do
            table.insert(data.CustomPositions, {X = pos.X, Y = pos.Y, Z = pos.Z})
        end
        data.AutoBuySeed = Config.AutoBuySeed; data.BuyThreshold = Config.BuyThreshold
        data.BuyAmount = Config.BuyAmount; data.BuyMaxPrice = Config.BuyMaxPrice
        data.WalkToShop = Config.WalkToShop; data.ReturnFromShop = Config.ReturnFromShop
        data.AutoEat = Config.AutoEat; data.EatItemName = Config.EatItemName
        data.EatThreshold = Config.EatThreshold; data.EatIntervalMin = Config.EatIntervalMin
        data.AutoDrink = Config.AutoDrink; data.DrinkItemName = Config.DrinkItemName
        data.DrinkThreshold = Config.DrinkThreshold; data.DrinkIntervalMin = Config.DrinkIntervalMin
        data.ShowVisualOnUse = Config.ShowVisualOnUse
        data.WaterHoldInterval = Config.WaterHoldInterval; data.WaterHoldDuration = Config.WaterHoldDuration
        data.SandwichHoldInterval = Config.SandwichHoldInterval; data.SandwichHoldDuration = Config.SandwichHoldDuration
        data.AntiAFKEnabled = Config.AntiAFKEnabled; data.AntiAFKInterval = Config.AntiAFKInterval
        data.AntiAFKRandom = Config.AntiAFKRandom
        data.AFKJumpEnabled = Config.AFKJumpEnabled; data.AFKJumpInterval = Config.AFKJumpInterval
        data.AFKJumpRandom = Config.AFKJumpRandom; data.JumpCount = Config.JumpCount
        data.AFKActionEnabled = Config.AFKActionEnabled; data.AFKActionMode = Config.AFKActionMode
        data.AFKActionInterval = Config.AFKActionInterval; data.AFKActionRandom = Config.AFKActionRandom
        data.AutoRespawn = Config.AutoRespawn; data.AutoReconnect = Config.AutoReconnect
        data.LockPositionTolerance = Config.LockPositionTolerance
        data.AnySeed = Config.AnySeed; data.CropPriority = Config.CropPriority
        data.BuyTarget = Config.BuyTarget; data.BuyCrop = Config.BuyCrop; data.AutoCloseShop = Config.AutoCloseShop
        data.AllowedCrops = Config.AllowedCrops
        data.TuneVer = "13.28"; data.HumanMode = Config.HumanMode; data.HumanSpeed = Config.HumanSpeed
        data.HumanJitter = Config.HumanJitter; data.HumanBreaks = Config.HumanBreaks
        data.SellCrops = Config.SellCrops; data.SellStrict = Config.SellStrict; data.SellMinCount = Config.SellMinCount; data.SellBatchSize = Config.SellBatchSize
        data.SellWalkToShop = Config.SellWalkToShop
        data.AutoSellCrop = Config.AutoSellCrop; data.SellAll = Config.SellAll
        -- ★ v13.28: save toggle "Auto" ទាំងអស់
        for _, k in ipairs(Config.AutoKeys) do data[k] = Config[k] end
        data.AutoKeysSaved = true
        do -- ★ v16: ប្រមូលតារាង Persist ទាំងអស់
            local st = megaStore()
            for name, r in pairs(_G.MEGA_PERSIST or {}) do
                local t = {}
                for _, k in ipairs(r.keys) do
                    local v = r.tbl[k]
                    local tv = type(v)
                    if tv == "number" or tv == "boolean" or tv == "string" then t[k] = v end
                end
                st[name] = t
            end
            data.Extra = st
        end

        local ok, json = pcall(function() return HttpService:JSONEncode(data) end)
        if ok and json then
            if json ~= _G.MEGA_LastSaveJson then -- ★ v16: សរសេរតែពេលមានការប្តូរ
                _G.MEGA_LastSaveJson = json
                pcall(function()
                    if writefile then
                        -- ★ v19: បម្រុងទុកកំណែមុន (.bak) បើត្រឹមត្រូវ មុនសរសេរថ្មី
                        if isfile and readfile and isfile(SAVE_FILE) then
                            local okR, prev = pcall(readfile, SAVE_FILE)
                            if okR and type(prev) == "string" and #prev > 2
                               and pcall(function() HttpService:JSONDecode(prev) end) then
                                pcall(writefile, SAVE_FILE .. ".bak", prev)
                            end
                        end
                        writefile(SAVE_FILE, json)
                        S.LastSaveAt = os.time(); S.SaveCount = (S.SaveCount or 0) + 1
                    end
                end)
            end
            return true
        end
        return false
    end

    function loadAll()
        pcall(function()
            local loadPath = nil
            if isfile then
                local nameOnly = "GrowaPlant_MEGA_" .. (tostring(LocalPlayer.Name):gsub("[^%w_%-]", "_")) .. ".json"
                for _, pth in ipairs({SAVE_FILE, SAVE_FILE .. ".bak", nameOnly, "GrowaPlant_MEGA_V12.json"}) do
                    if isfile(pth) then
                        -- ★ v19: ជ្រើសតែឯកសារដែលអានបាន (JSON ត្រឹមត្រូវ) · ខូច → ប្រើ .bak
                        local okR, txt = pcall(readfile, pth)
                        if okR and type(txt) == "string" and txt ~= ""
                           and pcall(function() HttpService:JSONDecode(txt) end) then
                            loadPath = pth
                            if pth == SAVE_FILE .. ".bak" then warn("[MEGA] save ខូច → ប្រើ .bak") end
                            break
                        end
                    end
                end
            end
            if readfile and isfile and loadPath then
                local json = readfile(loadPath)
                if json and json ~= "" then
                    local data = HttpService:JSONDecode(json)
                    for name, pos in pairs(data) do
                        if type(pos) == "table" and pos.X and pos.Y and pos.Z and name ~= "CustomPositions" then
                            if POSITIONS[name] then POSITIONS[name] = Vector3.new(pos.X, pos.Y, pos.Z) end
                        end
                    end
                    if data.GridRows then Config.GridRows = data.GridRows end
                    if data.GridCols then Config.GridCols = data.GridCols end
                    if data.TargetPlantCount then Config.TargetPlantCount = data.TargetPlantCount end
                    if data.SelectedField then Config.SelectedField = data.SelectedField end
                    if data.SelectedCrop then Config.SelectedCrop = data.SelectedCrop end
                    if data.ZoneRadius then Config.ZoneRadius = data.ZoneRadius end
                    if data.TendInterval then Config.TendInterval = data.TendInterval end
                    if data.MaxHarvestWait then Config.MaxHarvestWait = data.MaxHarvestWait end
                    if data.PatrolSpeed then Config.PatrolSpeed = data.PatrolSpeed end
                    if data.PatrolDelay then Config.PatrolDelay = data.PatrolDelay end
                    if data.ProgressBarSmoothDuration then Config.ProgressBarSmoothDuration = data.ProgressBarSmoothDuration end
                    if data.ShowPlantPositions ~= nil then Config.ShowPlantPositions = data.ShowPlantPositions end
                    if data.ShowCustomSpots ~= nil then Config.ShowCustomSpots = data.ShowCustomSpots end
                    if data.ShowMarker ~= nil then Config.ShowMarker = data.ShowMarker end
                    if data.ShowZoneSphere ~= nil then Config.ShowZoneSphere = data.ShowZoneSphere end
                    if data.ShowWaypointBeam ~= nil then Config.ShowWaypointBeam = data.ShowWaypointBeam end
                    if data.SpoofProgressBar ~= nil then Config.SpoofProgressBar = data.SpoofProgressBar end
                    if data.ZoneColor then
                        Config.ZoneColor = Color3.new(data.ZoneColor.R, data.ZoneColor.G, data.ZoneColor.B)
                    end
                    if data.UseCustomPositions ~= nil then Config.UseCustomPositions = data.UseCustomPositions end
                    if data.UseFreeZone ~= nil then Config.UseFreeZone = data.UseFreeZone end
                    if data.ShowFreeZone ~= nil then Config.ShowFreeZone = data.ShowFreeZone end
                    if type(data.FreeZoneScale) == "number" then Config.FreeZoneScale = math.clamp(data.FreeZoneScale, 0.30, 1.00) end
                    if data.FreeZoneCustom ~= nil then Config.FreeZoneCustom = data.FreeZoneCustom == true end
                    if type(data.FreeZoneNewPct) == "number" then Config.FreeZoneNewPct = math.clamp(data.FreeZoneNewPct, 0, 100) end
                    if type(data.FreeZoneSpacing) == "number" then Config.FreeZoneSpacing = data.FreeZoneSpacing end
                    if type(data.FreeZoneA) == "table" and data.FreeZoneA.X then Config.FreeZoneA = Vector3.new(data.FreeZoneA.X, data.FreeZoneA.Y, data.FreeZoneA.Z) end
                    if type(data.FreeZoneB) == "table" and data.FreeZoneB.X then Config.FreeZoneB = Vector3.new(data.FreeZoneB.X, data.FreeZoneB.Y, data.FreeZoneB.Z) end
                    if data.CustomPositions then
                        Config.CustomPositions = {}
                        for _, pos in ipairs(data.CustomPositions) do
                            table.insert(Config.CustomPositions, Vector3.new(pos.X, pos.Y, pos.Z))
                        end
                    end
                    if data.AutoBuySeed ~= nil then Config.AutoBuySeed = data.AutoBuySeed end
                    if data.BuyThreshold then Config.BuyThreshold = data.BuyThreshold end
                    if data.BuyAmount then Config.BuyAmount = data.BuyAmount end
                    if data.BuyMaxPrice then Config.BuyMaxPrice = data.BuyMaxPrice end
                    if data.WalkToShop ~= nil then Config.WalkToShop = data.WalkToShop end
                    if data.ReturnFromShop ~= nil then Config.ReturnFromShop = data.ReturnFromShop end
                    if data.AutoEat ~= nil then Config.AutoEat = data.AutoEat end
                    if data.EatItemName then Config.EatItemName = data.EatItemName end
                    if data.EatThreshold then Config.EatThreshold = data.EatThreshold end
                    if data.EatIntervalMin then Config.EatIntervalMin = data.EatIntervalMin end
                    if data.AutoDrink ~= nil then Config.AutoDrink = data.AutoDrink end
                    if data.DrinkItemName then Config.DrinkItemName = data.DrinkItemName end
                    if data.DrinkThreshold then Config.DrinkThreshold = data.DrinkThreshold end
                    if data.DrinkIntervalMin then Config.DrinkIntervalMin = data.DrinkIntervalMin end
                    if data.ShowVisualOnUse ~= nil then Config.ShowVisualOnUse = data.ShowVisualOnUse end
                    if data.WaterHoldInterval then Config.WaterHoldInterval = data.WaterHoldInterval end
                    if data.WaterHoldDuration then Config.WaterHoldDuration = data.WaterHoldDuration end
                    if data.SandwichHoldInterval then Config.SandwichHoldInterval = data.SandwichHoldInterval end
                    if data.SandwichHoldDuration then Config.SandwichHoldDuration = data.SandwichHoldDuration end
                    if data.AntiAFKEnabled ~= nil then Config.AntiAFKEnabled = data.AntiAFKEnabled end
                    if data.AntiAFKInterval then Config.AntiAFKInterval = data.AntiAFKInterval end
                    if data.AntiAFKRandom ~= nil then Config.AntiAFKRandom = data.AntiAFKRandom end
                    if data.AFKJumpEnabled ~= nil then Config.AFKJumpEnabled = data.AFKJumpEnabled end
                    if data.AFKJumpInterval then Config.AFKJumpInterval = data.AFKJumpInterval end
                    if data.AFKJumpRandom ~= nil then Config.AFKJumpRandom = data.AFKJumpRandom end
                    if data.JumpCount then Config.JumpCount = data.JumpCount end
                    if data.AFKActionEnabled ~= nil then Config.AFKActionEnabled = data.AFKActionEnabled end
                    if data.AFKActionMode then Config.AFKActionMode = data.AFKActionMode end
                    if data.AFKActionInterval then Config.AFKActionInterval = data.AFKActionInterval end
                    if data.AFKActionRandom ~= nil then Config.AFKActionRandom = data.AFKActionRandom end
                    if data.AutoRespawn ~= nil then Config.AutoRespawn = data.AutoRespawn end
                    if data.AutoReconnect ~= nil then Config.AutoReconnect = data.AutoReconnect end
                    if data.LockPositionTolerance then Config.LockPositionTolerance = data.LockPositionTolerance end
                    if data.BuyTarget then Config.BuyTarget = data.BuyTarget end
                    if data.BuyCrop then Config.BuyCrop = data.BuyCrop end
                    if data.AutoCloseShop ~= nil then Config.AutoCloseShop = data.AutoCloseShop end
                    if data.AnySeed ~= nil then Config.AnySeed = data.AnySeed end
                    if data.CropPriority then Config.CropPriority = data.CropPriority end
                    Config.HumanMode = false  -- ★ Human Mode ត្រូវបានដកចេញ
                    if data.HumanSpeed then Config.HumanSpeed = data.HumanSpeed end
                    if data.HumanJitter then Config.HumanJitter = data.HumanJitter end
                    if data.HumanBreaks ~= nil then Config.HumanBreaks = data.HumanBreaks end
                    if type(data.SellCrops) == "table" then for k, v in pairs(data.SellCrops) do if Config.SellCrops[k] ~= nil then Config.SellCrops[k] = v end end end
                    if data.SellStrict ~= nil then Config.SellStrict = data.SellStrict end
                    if data.SellMinCount then Config.SellMinCount = data.SellMinCount end
                    if data.SellBatchSize then Config.SellBatchSize = data.SellBatchSize end
                    if data.SellWalkToShop ~= nil then Config.SellWalkToShop = data.SellWalkToShop end
                    if data.AutoSellCrop ~= nil then Config.AutoSellCrop = data.AutoSellCrop end
                    if data.SellAll ~= nil and (data.TuneVer == "13.22" or data.TuneVer == "13.23" or data.TuneVer == "13.27" or data.TuneVer == "13.28") then Config.SellAll = data.SellAll end -- save ចាស់: មិនយក SellAll
                    if type(data.AllowedCrops) == "table" then for k, v in pairs(data.AllowedCrops) do if Config.AllowedCrops[k] ~= nil then Config.AllowedCrops[k] = v end end end
                    -- ★ v13.28: load toggle "Auto" ទាំងអស់ (តែពី save ថ្មីដែលមាន AutoKeysSaved)
                    if data.AutoKeysSaved then
                        S.KeysLoaded = true   -- ★ v19: មាន save ថ្មី → កុំបង្ខំ default ជាន់
                        for _, k in ipairs(Config.AutoKeys) do
                            if type(data[k]) == "boolean" then Config[k] = data[k] end
                        end
                    end
                end
            end
        end)
    end

    end -- ★ v8: end scope block
    local autoDetectWateringZone, clearAllVisuals, createBeam, updateAllVisuals, hwait, humanBreak, triggerPrompt, walkToCore
    do -- ★ v8: scope block (កាត់បន្ថយ local ក្រោម 200)
    local _loadOk, _loadErr = pcall(loadAll)
    if not _loadOk then warn("[MEGA] loadAll failed:", _loadErr) end

    -- User-requested default workflow: find FARMER, start the job, then run the farm cycle.
    -- ★ v19: ប្រើ default នេះតែពេល "មិនទាន់មាន save" (ដំណើរការលើកដំបូង) · បើមាន save → ប្រើតម្លៃដែលបាន save
    if not S.KeysLoaded then
        Config.AutoStartJob = true
        Config.WalkToJobSpot = true
        Config.FullCycle = true
        Config.AutoPlant = false
        Config.AutoHarvest = false
        Config.AutoWater = false
        Config.AutoPatrol = false
        -- User requested low-cash recovery: sell fruit once inventory reaches 10–20.
        Config.AutoLevelCrop = true
        Config.AutoSellCrop = true
        Config.AutoBuySeed = true
    end
    Config.SellMinCount = math.clamp(tonumber(Config.SellMinCount) or 10, 10, 20)

    -- ═══════════════════════════════════════════════════════════════════════════
    -- AUTO-DETECT WATERINGZONE
    -- ═══════════════════════════════════════════════════════════════════════════
    function autoDetectWateringZone()
        local names = {"WateringZone", "Watering_Zone", "WaterZone", "RefillZone", "WaterStation", "WaterRefill"}
        for _, name in ipairs(names) do
            local obj = workspace:FindFirstChild(name, true)
            if obj and obj:IsA("BasePart") then return obj.Position, name end
        end
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("BasePart") then
                local n = obj.Name:lower()
                if n:find("wateringzone") or n:find("waterzone") or n:find("refillzone") then
                    return obj.Position, obj.Name
                end
            end
        end
        return nil, nil
    end

    -- ═══════════════════════════════════════════════════════════════════════════
    -- VISUALS
    -- ═══════════════════════════════════════════════════════════════════════════
    function clearAllVisuals()
        if S.Marker and S.Marker.Parent then S.Marker:Destroy() end
        if S.ZoneSphere and S.ZoneSphere.Parent then S.ZoneSphere:Destroy() end
        if S.ZoneRing and S.ZoneRing.Parent then S.ZoneRing:Destroy() end
        if S.Beam and S.Beam.Parent then S.Beam:Destroy() end
        for _, a in ipairs(S.BeamAttachments) do if a and a.Parent then a:Destroy() end end
        S.Marker = nil; S.ZoneSphere = nil; S.ZoneRing = nil; S.Beam = nil
        S.BeamAttachments = {}
    end
    _G.MEGA_ClearVisuals = clearAllVisuals

    local function createMarker(pos)
        if S.Marker and S.Marker.Parent then S.Marker:Destroy() end
        local marker = Instance.new("Part")
        marker.Name = "WateringZoneMarker"
        marker.Shape = Enum.PartType.Ball; marker.Size = Vector3.new(4, 4, 4)
        marker.Position = pos + Vector3.new(0, 5, 0)
        marker.Anchored = true; marker.CanCollide = false
        marker.CanQuery = false; marker.CanTouch = false
        marker.Material = Enum.Material.Neon; marker.Color = Config.ZoneColor
        marker.Transparency = 0.3; marker.Parent = workspace
        local bg = Instance.new("BillboardGui")
        bg.Size = UDim2.new(0, 220, 0, 55); bg.StudsOffset = Vector3.new(0, 5, 0)
        bg.AlwaysOnTop = true; bg.Parent = marker
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, 0, 1, 0); lbl.BackgroundTransparency = 0.3
        lbl.BackgroundColor3 = Color3.fromRGB(0, 0, 0); lbl.TextColor3 = Config.ZoneColor
        lbl.Text = "💧 WateringZone"; lbl.TextScaled = true
        lbl.Font = Enum.Font.GothamBold; lbl.Parent = bg
        Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 8)
        S.Marker = marker
    end

    local function createZoneSphere(pos, radius)
        if S.ZoneSphere and S.ZoneSphere.Parent then S.ZoneSphere:Destroy() end
        local sphere = Instance.new("Part")
        sphere.Shape = Enum.PartType.Ball
        sphere.Size = Vector3.new(radius * 2, radius * 2, radius * 2)
        sphere.Position = pos; sphere.Anchored = true; sphere.CanCollide = false
        sphere.CanQuery = false; sphere.CanTouch = false
        sphere.Material = Enum.Material.ForceField; sphere.Color = Config.ZoneColor; sphere.Transparency = 0.85
        sphere.Parent = workspace; S.ZoneSphere = sphere
    end

    local function createRing(pos, radius)
        if S.ZoneRing and S.ZoneRing.Parent then S.ZoneRing:Destroy() end
        local folder = Instance.new("Folder"); folder.Parent = workspace
        for i = 1, 32 do
            local a1 = (i - 1) * (math.pi * 2 / 32)
            local a2 = i * (math.pi * 2 / 32)
            local p1 = pos + Vector3.new(math.cos(a1) * radius, 0.2, math.sin(a1) * radius)
            local p2 = pos + Vector3.new(math.cos(a2) * radius, 0.2, math.sin(a2) * radius)
            local seg = Instance.new("Part")
            seg.Anchored = true; seg.CanCollide = false; seg.CanQuery = false; seg.CanTouch = false
            seg.Material = Enum.Material.Neon; seg.Color = Config.ZoneColor; seg.Transparency = 0.3
            seg.Size = Vector3.new(0.3, 0.15, (p2 - p1).Magnitude)
            seg.CFrame = CFrame.lookAt((p1 + p2) / 2, p2); seg.Parent = folder
        end
        S.ZoneRing = folder
    end

    function createBeam()
        if S.Beam and S.Beam.Parent then S.Beam:Destroy() end
        for _, a in ipairs(S.BeamAttachments) do if a and a.Parent then a:Destroy() end end
        S.BeamAttachments = {}
        local zonePart = Instance.new("Part")
        zonePart.Size = Vector3.new(1, 1, 1); zonePart.Position = POSITIONS.WateringZone + Vector3.new(0, 3, 0)
        zonePart.Anchored = true; zonePart.CanCollide = false; zonePart.CanQuery = false; zonePart.Transparency = 1
        zonePart.Parent = workspace; table.insert(S.BeamAttachments, zonePart)
        local att1 = Instance.new("Attachment"); att1.Parent = zonePart
        local myHRP = GetHRP(); if not myHRP then return end
        local att2 = Instance.new("Attachment"); att2.Parent = myHRP
        table.insert(S.BeamAttachments, att2)
        local beam = Instance.new("Beam")
        beam.Attachment0 = att2; beam.Attachment1 = att1
        beam.Color = ColorSequence.new(Config.ZoneColor)
        beam.LightEmission = 1; beam.LightInfluence = 0
        beam.Transparency = NumberSequence.new(0.4)
        beam.Width0 = 0.5; beam.Width1 = 1.5
        beam.TextureSpeed = 2; beam.FaceCamera = true
        beam.Parent = zonePart; S.Beam = beam
    end

    function updateAllVisuals()
        clearAllVisuals()
        if Config.ShowMarker then createMarker(POSITIONS.WateringZone) end
        if Config.ShowZoneSphere then createZoneSphere(POSITIONS.WateringZone, Config.ZoneRadius) end
        if Config.ShowWaypointBeam then createBeam() end
        if Config.ShowMarker or Config.ShowZoneSphere or Config.ShowWaypointBeam then
            createRing(POSITIONS.WateringZone, Config.ZoneRadius)
        end
    end

    -- ═══════════════════════════════════════════════════════════════════════════
    -- PROMPTS & WALKING
    -- ═══════════════════════════════════════════════════════════════════════════
    function hwait(t)
        t = t or 0
        if Config.HumanMode and t > 0 then
            local j = Config.HumanJitter or 0.3
            t = t * (1 + (math.random() * 2 - 1) * j)
            if math.random() < 0.03 then t = t + 0.3 + math.random() * 0.8 end
        end
        task.wait(t)
    end
    function humanBreak()
        if not (Config.HumanMode and Config.HumanBreaks) then return end
        if math.random() > (Config.HumanBreakChance or 0.2) then return end
        local d = (Config.HumanBreakMin or 5) + math.random() * ((Config.HumanBreakMax or 25) - (Config.HumanBreakMin or 5))
        Log(string.format("human break %.0fs", d))
        local t0 = os.clock()
        while Loops.Running and os.clock() - t0 < d do task.wait(0.5) end
    end

    function triggerPrompt(prompt)
        if not prompt or not prompt.Parent then return false end
        if Config.HumanMode then task.wait(0.08 + math.random() * 0.22) end
        if type(fireproximityprompt) == "function" then
            if pcall(function() fireproximityprompt(prompt) end) then return true end
        end
        pcall(function()
            if prompt.InputHoldBegin then prompt:InputHoldBegin(); task.wait(0.3); prompt:InputHoldEnd() end
        end)
        return true
    end

    local function walkToDirect(targetPos, timeout, speedOverride, arriveOverride)
        if not targetPos then return false end
        local arriveD = arriveOverride or Config.ArrivalDistance
        local h = GetHRP(); local hum = GetRawHumanoid()
        if not h or not hum or hum.Health <= 0 then return false end
        local human = Config.HumanMode
        local startT = os.clock()
        local origSpeed = hum.WalkSpeed
        local lastPos = h.Position; local stuckTimer = 0
        local baseSpeed = speedOverride or Config.WalkSpeed
        if human then baseSpeed = math.min(baseSpeed, Config.HumanSpeed or 20) end
        local aim = targetPos
        if human and not arriveOverride then
            local r = math.min(1.5, (Config.ArrivalDistance or 5) * 0.4)
            aim = targetPos + Vector3.new((math.random() * 2 - 1) * r, 0, (math.random() * 2 - 1) * r)
        end
        local function setSpeed()
            local sp = baseSpeed
            if human then sp = baseSpeed * (0.9 + math.random() * 0.2) end
            pcall(function() hum.WalkSpeed = sp end)
        end
        setSpeed()
        pcall(function() hum:MoveTo(aim) end)
        local tick = 0
        local nextJump = os.clock() + 1 + math.random() * 2
        while os.clock() - startT < (timeout or 25) do
            local cur = GetHRP()
            if not cur then break end
            local d = (cur.Position - targetPos).Magnitude
            if d <= arriveD then
                pcall(function() hum:MoveTo(cur.Position) end)
                pcall(function() hum.WalkSpeed = origSpeed end)
                return true
            end
            if (cur.Position - lastPos).Magnitude < 1 then
                stuckTimer = stuckTimer + 0.15
                if stuckTimer >= 1.5 then
                    pcall(function() hum.Jump = true end)
                    pcall(function() hum:MoveTo(aim) end)
                    stuckTimer = 0; lastPos = cur.Position
                end
            else
                stuckTimer = 0; lastPos = cur.Position
                if human then
                    tick = tick + 1
                    if tick % 12 == 0 then setSpeed() end
                    if d > 10 and os.clock() >= nextJump then
                        pcall(function() hum.Jump = true end)
                        nextJump = os.clock() + 1.5 + math.random() * 3
                    end
                    if d > 12 and math.random() < 0.012 then
                        pcall(function() hum:MoveTo(cur.Position) end)
                        task.wait(0.3 + math.random() * 0.7)
                        pcall(function() hum:MoveTo(aim) end)
                    elseif d > 12 and math.random() < 0.03 then
                        local side = cur.CFrame.RightVector * ((math.random() * 2 - 1) * 4)
                        pcall(function() hum:MoveTo(aim + side) end)
                    end
                end
            end
            if d > 8 and not human then pcall(function() hum:MoveTo(aim) end) end
            if human and d > 8 and tick % 6 == 0 then pcall(function() hum:MoveTo(aim) end) end
            task.wait(human and (0.1 + math.random() * 0.12) or 0.15)
        end
        pcall(function() hum.WalkSpeed = origSpeed end)
        return false
    end

    -- ★ Pathfinding: ដើរតាមផ្លូវជៀសជញ្ជាំង/ឧបសគ្គ (បើគណនាមិនបាន → ដើរត្រង់ដូចមុន)
    -- (hoisted) walkToCore

    -- ═══════════════════════════════════════════════════════════════════════════
    -- ★ v13.29: WALKING 10/10
    --   • ផ្លូវនៅកណ្តាល: រុញចំណុចផ្លូវចេញពីគែមស្ពាន/ទឹក/របង (មិនដើរជិតគែមទៀត)
    --   • AgentRadius ធំមុន (4) → តូចវិញ (3 → 2.5 → 2) ពេលកន្លែងចង្អៀត
    --   • ដើររលូន (lookahead) មិនឈប់-ដើរ ត្រង់រាល់ចំណុច
    --   • ជាប់: លោត → ដើរចៀសចំហៀង → លោតម្តងទៀត → គណនាផ្លូវថ្មី
    --   • ចេញផ្លូវ/ធ្លាក់ → គណនាផ្លូវថ្មីដោយស្វ័យប្រវត្តិ · ចុះពីកៅអី (Sit) ស្វ័យប្រវត្តិ
    -- ═══════════════════════════════════════════════════════════════════════════
    local WALK = {
        Radii = {4, 3, 2.5, 2},   -- ព្យាយាមធំមុន (កណ្តាលផ្លូវ) ហើយបន្ថយបើរកផ្លូវមិនឃើញ
        EdgeProbe = 3,            -- ចម្ងាយពិនិត្យគែមខាងឆ្វេង/ស្តាំ
        EdgeShift = 1.8,          -- ចម្ងាយរុញចេញពីគែម
        Lookahead = 5,            -- ចំណុចគោលដៅនៅខាងមុខ (studs) ដើម្បីដើររលូន
        OffPathMax = 10,          -- ឆ្ងាយពីផ្លូវលើសនេះ → គណនាថ្មី
        WaterCheckEvery = 0.3,
    }

    -- ★ ពិនិត្យទឹក (Terrain Water)
    local function waterParams()
        local rp = RaycastParams.new()
        rp.IgnoreWater = false
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = {LocalPlayer.Character}
        return rp
    end
    local WATER_OFFSETS = {Vector3.zero, Vector3.new(1.2, 0, 0), Vector3.new(-1.2, 0, 0), Vector3.new(0, 0, 1.2), Vector3.new(0, 0, -1.2)}
    local function waterAt(p, rp)
        if not p then return false end
        rp = rp or waterParams()
        for _, off in ipairs(WATER_OFFSETS) do
            local ok, r = pcall(function()
                return workspace:Raycast(p + off + Vector3.new(0, 12, 0), Vector3.new(0, -50, 0), rp)
            end)
            if ok and r and r.Material == Enum.Material.Water then return true end
        end
        return false
    end
    local function lineHasWater(a, b, rp)
        if not a or not b then return true end
        rp = rp or waterParams()
        local d = b - a
        local steps = math.max(1, math.ceil(d.Magnitude / 4))
        for i = 0, steps do
            if waterAt(a + d * (i / steps), rp) then return true end
        end
        return false
    end

    -- ★ ដីមានសុវត្ថិភាព? (មានដីកម្ពស់ប្រហាក់ប្រហែល, មិនមែនទឹក, មិនមែនជញ្ជាំង/របង)
    local function sideSafe(p, y, rp)
        local ok, r = pcall(function()
            return workspace:Raycast(p + Vector3.new(0, 8, 0), Vector3.new(0, -20, 0), rp)
        end)
        if not ok or not r then return false end
        if r.Material == Enum.Material.Water then return false end
        return math.abs(r.Position.Y - y) <= 2.5
    end

    -- ★ រុញចំណុចផ្លូវចេញពីគែម: បើខាងមួយគ្មានដី/ជាទឹក/មានរបង ហើយខាងម្ខាងទៀតសុវត្ថិភាព → រុញទៅខាងសុវត្ថិភាព
    --   (មិនប៉ះចំណុចចាប់ផ្តើម, ចំណុចចុងក្រោយ, ឬចំណុច Jump)
    local function centerPoints(points, rp)
        local n = #points
        local out = {}
        for i = 1, n do out[i] = {Position = points[i].Position, Action = points[i].Action} end
        if n < 3 then return out end
        local J = Enum.PathWaypointAction.Jump
        for i = 2, n - 1 do
            local w = out[i]
            if w.Action ~= J and points[i + 1].Action ~= J then
                local d = points[i + 1].Position - points[i - 1].Position
                d = Vector3.new(d.X, 0, d.Z)
                if d.Magnitude > 0.1 then
                    d = d.Unit
                    local right = Vector3.new(-d.Z, 0, d.X)
                    local p = w.Position
                    local rs = sideSafe(p + right * WALK.EdgeProbe, p.Y, rp)
                    local ls = sideSafe(p - right * WALK.EdgeProbe, p.Y, rp)
                    if rs ~= ls then
                        local np = p + (rs and right or -right) * WALK.EdgeShift
                        if sideSafe(np, p.Y, rp) then w.Position = np end
                    end
                end
            end
        end
        return out
    end

    local function segDist(p, a, b)
        local ab = b - a
        local l2 = ab:Dot(ab)
        if l2 < 1e-4 then return (p - a).Magnitude end
        local t = math.clamp((p - a):Dot(ab) / l2, 0, 1)
        return (p - (a + ab * t)).Magnitude
    end

    -- ★ គោលដៅខាងមុខ (lookahead) ដើម្បីមិនឈប់-ដើរត្រង់រាល់ចំណុច
    local function aimPoint(points, idx, pos)
        local J = Enum.PathWaypointAction.Jump
        local wp = points[idx]
        local wpPos = wp.Position
        local nxt = points[idx + 1]
        if not nxt or nxt.Action == J or wp.Action == J then return wpPos end
        local flat = Vector3.new(pos.X - wpPos.X, 0, pos.Z - wpPos.Z).Magnitude
        local remain = WALK.Lookahead - flat
        if remain <= 0 then return wpPos end
        local seg = nxt.Position - wpPos
        local len = seg.Magnitude
        if len < 0.1 then return wpPos end
        return wpPos + seg.Unit * math.min(remain, len)
    end


    -- ═══════════════════════════════════════════════════════════════════════════
    -- ★ v17: WALKING 100/100
    --   • ផ្លូវតែមួយ: ខ្សែព្រួញ (Path Guide) ប្រើផ្លូវដូចគ្នាជាមួយអ្នកដើរ ១០០% (មិនគណនាដាច់ដោយឡែកទៀត)
    --   • ទាញផ្លូវត្រង់ (string-pulling): លុបចំណុចបត់ឥតប្រយោជន៍ → ដើរត្រង់ រលូន មិន zigzag
    --   • ចៀសជញ្ជាំង/គែម/ជ្រុង: រុញចំណុចបត់ចេញពីជញ្ជាំង (8 ទិស) → នៅកណ្តាលផ្លូវ មិនជាប់ជ្រុង
    --   • PATH_COSTS ថ្មី: ចូលចិត្តព្រំ/ឈើ/ដីរាបស្មើ
    -- ═══════════════════════════════════════════════════════════════════════════
    local WK = {}
    WK.WallProbe = 4.5      -- ចម្ងាយពិនិត្យជញ្ជាំង (studs)
    WK.WallShift = 2.2      -- រុញចេញពីជញ្ជាំងអតិបរមា (studs)
    WK.PullMax = 14         -- ទាញត្រង់ឆ្ងាយបំផុត (ចំនួនចំណុច)
    WK.PullWidth = 1.6      -- ទទឹងពិនិត្យខាងឆ្វេង/ស្តាំ ពេលទាញត្រង់
    WK.Dirs = {}
    for i = 0, 7 do
        local a = math.rad(i * 45)
        WK.Dirs[#WK.Dirs + 1] = Vector3.new(math.cos(a), 0, math.sin(a))
    end

    function WK.solidParams()
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.IgnoreWater = true
        pcall(function() rp.RespectCanCollide = true end)
        local ex = {}
        for _, pl in ipairs(game:GetService("Players"):GetPlayers()) do
            if pl.Character then ex[#ex + 1] = pl.Character end
        end
        rp.FilterDescendantsInstances = ex
        return rp
    end

    -- ខ្សែត្រង់ a→b ទំនេរ? (គ្មានជញ្ជាំង, ដីបន្តរាបស្មើ, មិនមែនទឹក)
    function WK.clearLine(a, b, srp, grp)
        local d = b - a
        local flat = Vector3.new(d.X, 0, d.Z)
        local len = flat.Magnitude
        if len < 0.1 then return true end
        local dir = flat.Unit
        local right = Vector3.new(-dir.Z, 0, dir.X)
        for _, off in ipairs({0, WK.PullWidth, -WK.PullWidth}) do
            local o = Vector3.new(0, 2.2, 0) + right * off
            local ok, r = pcall(function() return workspace:Raycast(a + o, Vector3.new(d.X, 0, d.Z), srp) end)
            if ok and r then return false end
        end
        local steps = math.ceil(len / 2.5)
        local prevY = a.Y
        for i = 1, steps - 1 do
            local p = a + d * (i / steps)
            local ok, r = pcall(function() return workspace:Raycast(p + Vector3.new(0, 4, 0), Vector3.new(0, -14, 0), grp) end)
            if not ok or not r or r.Material == Enum.Material.Water then return false end
            if math.abs(r.Position.Y - prevY) > 1.5 then return false end
            prevY = r.Position.Y
        end
        return true
    end

    -- ទាញផ្លូវត្រង់: រំលងចំណុចកណ្តាលបើខ្សែត្រង់ទំនេរ
    function WK.pull(points, srp, grp)
        local n = #points
        if n < 3 then return points end
        local J = Enum.PathWaypointAction.Jump
        local out = {points[1]}
        local i = 1
        while i < n do
            local best = i + 1
            local jmax = math.min(n, i + WK.PullMax)
            for j = jmax, i + 2, -1 do
                local blocked = false
                for k = i + 1, j do
                    if points[k].Action == J then blocked = true; break end
                end
                if not blocked and WK.clearLine(points[i].Position, points[j].Position, srp, grp) then
                    best = j; break
                end
            end
            out[#out + 1] = points[best]
            i = best
        end
        return out
    end

    -- រុញចំណុចបត់ចេញពីជញ្ជាំង (repulsion 8 ទិស) → នៅកណ្តាលផ្លូវ
    function WK.clearance(points, srp, grp)
        local n = #points
        if n < 3 then return points end
        local J = Enum.PathWaypointAction.Jump
        for i = 2, n - 1 do
            local w = points[i]
            if w.Action ~= J and points[i + 1].Action ~= J and points[i - 1].Action ~= J then
                local p = w.Position
                local o = p + Vector3.new(0, 2.2, 0)
                local push = Vector3.zero
                for _, d in ipairs(WK.Dirs) do
                    local ok, r = pcall(function() return workspace:Raycast(o, d * WK.WallProbe, srp) end)
                    if ok and r then
                        push = push - d * (1 - r.Distance / WK.WallProbe)
                    end
                end
                if push.Magnitude > 0.2 then
                    local np = p + push.Unit * math.min(WK.WallShift, push.Magnitude * WK.WallShift)
                    np = Vector3.new(np.X, p.Y, np.Z)
                    local ok, r = pcall(function() return workspace:Raycast(np + Vector3.new(0, 4, 0), Vector3.new(0, -14, 0), grp) end)
                    if ok and r and r.Material ~= Enum.Material.Water and math.abs(r.Position.Y - p.Y) <= 1.5
                        and WK.clearLine(points[i - 1].Position, np, srp, grp) then
                        w.Position = np
                    end
                end
            end
        end
        return points
    end

    -- ផ្លូវពេញលេញ: ComputeAsync (radius ធំ→តូច) → ទាញត្រង់ → ចៀសជញ្ជាំង → ចៀសគែម → ពិនិត្យទឹក
    -- return points, usedRadius, anyPath
    function WK.build(fromPos, targetPos, startI, deadline)
        local rp = waterParams()
        local srp = WK.solidParams()
        local anyPath = false
        for ri = startI or 1, #WALK.Radii do
            if deadline and os.clock() >= deadline then return nil, nil, anyPath end
            local R = WALK.Radii[ri]
            local cand
            pcall(function()
                local path = game:GetService("PathfindingService"):CreatePath({
                    AgentRadius = R, AgentHeight = 5, AgentCanJump = true,
                    WaypointSpacing = 4, Costs = PATH_COSTS,
                })
                path:ComputeAsync(fromPos, targetPos)
                if path.Status == Enum.PathStatus.Success then cand = path:GetWaypoints() end
            end)
            if cand and #cand >= 2 then
                anyPath = true
                local plain = {}
                for pi, pw in ipairs(cand) do plain[pi] = {Position = pw.Position, Action = pw.Action} end
                cand = plain
                local ok = pcall(function()
                    cand = WK.pull(cand, srp, rp)
                    cand = WK.clearance(cand, srp, rp)
                    cand = centerPoints(cand, rp)
                end)
                if not ok then
                    cand = plain   -- បើកែលម្អបរាជ័យ → ប្រើផ្លូវដើម
                end
                if cand then
                    local wet = false
                    for i = 2, #cand do
                        if waterAt(cand[i].Position, rp) or lineHasWater(cand[i - 1].Position, cand[i].Position, rp) then wet = true; break end
                    end
                    if not wet then return cand, R, true end
                end
            end
        end
        return nil, nil, anyPath
    end

    -- ឲ្យ Path Guide ប្រើផ្លូវដូចគ្នា
    function WK.publish(points, finalPos)
        local arr = {}
        for i, w in ipairs(points) do arr[i] = w.Position end
        _G.MEGA_WalkLive = {points = arr, final = finalPos, t = os.clock()}
    end
    _G.MEGA_Walk = {
        Build = function(a, b)
            local pts = WK.build(a, b, 1, os.clock() + 8)
            if not pts then return nil end
            local arr = {}
            for i, w in ipairs(pts) do arr[i] = w.Position end
            return arr
        end,
    }

    -- ដើរតាមចំណុចផ្លូវជាបន្តបន្ទាប់ + ជៀសទឹក + ចេញពីទឹក + ដោះស្រាយពេលជាប់
    local function followPath(points, deadline, speedOverride, arriveOverride)
        if type(points) ~= "table" or #points < 2 then return false, "invalidpath" end
        local hum = GetRawHumanoid(); local h = GetHRP()
        if not hum or not h or hum.Health <= 0 then return false, "nochar" end
        local base = speedOverride or Config.WalkSpeed
        local orig = hum.WalkSpeed
        pcall(function() hum.WalkSpeed = base end)
        local J = Enum.PathWaypointAction.Jump
        local n = #points
        local final = points[n].Position
        local arriveD = arriveOverride or Config.ArrivalDistance or 5
        local idx, jumpedIdx = 2, nil
        local rp = waterParams()
        local lastDry = h.Position
        local swimStart = nil
        local chkT, chkPos, strikes = os.clock(), h.Position, 0
        local moveT, moveTarget = 0, nil
        local waterT = 0
        local result, why = false, "timeout"
        while os.clock() < deadline and Loops.Running do
            local cur = GetHRP()
            hum = GetRawHumanoid()
            if not cur or not hum or hum.Health <= 0 then why = "nochar"; break end
            local pos = cur.Position
            local now = os.clock()
            if (pos - final).Magnitude <= arriveD then result = true; break end

            if hum:GetState() == Enum.HumanoidStateType.Swimming then
                -- ធ្លាក់ទឹក → ហែលត្រឡប់ទៅដីស្ងួត (អស់ពេល 3 វិនាទី)
                swimStart = swimStart or now
                if now - swimStart > 3 then why = "water"; break end
                pcall(function() hum.Jump = true; hum:MoveTo(lastDry) end)
                task.wait(0.15)
                chkT, chkPos = os.clock(), pos
            else
                swimStart = nil
                lastDry = pos
                if hum.Sit then pcall(function() hum.Sit = false; hum.Jump = true end) end

                -- ទៅចំណុចបន្ទាប់ តែនៅពេលដល់ចំណុចបច្ចុប្បន្នពិតៗប៉ុណ្ណោះ (មិនរំលង)
                while idx < n do
                    local wpPos = points[idx].Position
                    local horizontal = Vector3.new(pos.X - wpPos.X, 0, pos.Z - wpPos.Z).Magnitude
                    local vertical = math.abs(pos.Y - wpPos.Y)
                    if (pos - wpPos).Magnitude <= 4 or (horizontal <= 3.5 and vertical <= 7) then idx = idx + 1 else break end
                end
                local wp = points[idx]

                -- ចេញឆ្ងាយពីផ្លូវ (ត្រូវរុញ/ធ្លាក់) → គណនាផ្លូវថ្មី
                local dOff = segDist(pos, points[idx - 1].Position, wp.Position)
                if points[idx + 1] then dOff = math.min(dOff, segDist(pos, wp.Position, points[idx + 1].Position)) end
                if dOff > WALK.OffPathMax then why = "offpath"; break end

                local aim = aimPoint(points, idx, pos)

                -- ពិនិត្យទឹកនៅខាងមុខ (មិនពិនិត្យរាល់ 0.1s ដើម្បីកុំឲ្យធ្ងន់)
                if now - waterT >= WALK.WaterCheckEvery then
                    waterT = now
                    if lineHasWater(pos, aim, rp) then why = "water"; break end
                end

                -- លោតពេលជិតដល់ចំណុច Jump
                if wp.Action == J and jumpedIdx ~= idx then
                    local hd = Vector3.new(pos.X - wp.Position.X, 0, pos.Z - wp.Position.Z).Magnitude
                    if hd <= 5 then jumpedIdx = idx; pcall(function() hum.Jump = true end) end
                end

                -- MoveTo ពេលគោលដៅប្តូរ ឬ ធ្វើឲ្យស្រស់រាល់ 0.4 វិនាទី
                if not moveTarget or (moveTarget - aim).Magnitude > 1.5 or now - moveT >= 0.4 then
                    moveTarget, moveT = aim, now
                    pcall(function() hum:MoveTo(aim) end)
                end

                -- ពិនិត្យការជាប់ + ដោះស្រាយជាថ្នាក់
                if now - chkT >= 0.6 then
                    local moved = Vector3.new(pos.X - chkPos.X, 0, pos.Z - chkPos.Z).Magnitude
                    if moved < 0.6 then
                        strikes = strikes + 1
                        if strikes == 1 then
                            pcall(function() hum.Jump = true; hum:MoveTo(aim) end)
                        elseif strikes == 2 then
                            local dir = Vector3.new(aim.X - pos.X, 0, aim.Z - pos.Z)
                            if dir.Magnitude > 0.1 then
                                local side = Vector3.new(-dir.Z, 0, dir.X).Unit * (math.random() < 0.5 and 4 or -4)
                                pcall(function() hum.Jump = true; hum:MoveTo(pos + side + dir.Unit * 2) end)
                                task.wait(0.4)
                            end
                        elseif strikes == 3 then
                            pcall(function() hum.Jump = true; hum:MoveTo(aim) end)
                        else
                            why = "stuck"; break
                        end
                        moveTarget = nil
                    else
                        strikes = 0
                    end
                    chkT, chkPos = now, pos
                end
            end
            task.wait(0.1)
        end
        if result then
            local c2 = GetHRP()
            if c2 then pcall(function() hum:MoveTo(c2.Position) end) end
        end
        pcall(function() hum.WalkSpeed = orig end)
        return result, why
    end

    Config.UsePathfinding = true
    walkToCore = function(targetPos, timeout, speedOverride, attempt, arriveOverride)
        if not targetPos then return false end
        attempt = attempt or 0
        local h = GetHRP()
        if not h then return false end
        local deadline = os.clock() + (timeout or 25)
        if attempt > 4 then Log("ដើរមិនបាន: សាកល្បងគ្រប់ដងហើយ"); return false end

        local function straight()
            local cur = GetHRP(); if not cur then return false end
            if lineHasWater(cur.Position, targetPos) then
                Log("ខ្សែត្រង់កាត់ទឹក → មិនដើរ")
                return false
            end
            local W = Enum.PathWaypointAction.Walk
            local ok = followPath({{Position = cur.Position, Action = W}, {Position = targetPos, Action = W}}, deadline, speedOverride, arriveOverride)
            return ok
        end
        if not Config.UsePathfinding or (h.Position - targetPos).Magnitude <= 10 then return straight() end
        if os.clock() >= deadline then return false end

        -- ★ v17: រកផ្លូវ (ទាញត្រង់ + ចៀសជញ្ជាំង + កណ្តាលផ្លូវ + ចៀសទឹក)
        local fromH = GetHRP()
        if not fromH then return false end
        local startI = math.min(#WALK.Radii, 1 + attempt)
        local points, usedR, anyPath = WK.build(fromH.Position, targetPos, startI, deadline)
        if not points then
            if os.clock() >= deadline then return false end
            if not anyPath then
                Log("pathfinding បរាជ័យ → សាកល្បងដើរត្រង់ (ពិនិត្យទឹក)")
                return straight()
            end
            Log("គ្រប់ផ្លូវកាត់ទឹក → មិនដើរ")
            return false
        end
        pcall(WK.publish, points, targetPos)
        Log("path R=" .. tostring(usedR) .. " pts=" .. tostring(#points))

        local ok, why = followPath(points, deadline, speedOverride, arriveOverride)
        if ok then _G.MEGA_WalkLive = nil; return true end
        if (why == "stuck" or why == "water" or why == "offpath") and attempt < 4 and os.clock() < deadline then
            task.wait(0.2)
            return walkToCore(targetPos, math.max(0.1, deadline - os.clock()), speedOverride, attempt + 1, arriveOverride)
        end
        Log("ឈប់ដើរ:", why)
        _G.MEGA_WalkLive = nil
        return false
    end

    end -- ★ v8: end scope block
    local walkTo, teleportTo, getWateringcan, hasWateringcan, getWaterPercent, equipWateringcan, findSeedTool, isSeedToolEquipped, unequipCurrent, equipSeed
    local isMyPlant
    do -- ★ v8: scope block (កាត់បន្ថយ local ក្រោម 200)
    function walkTo(targetPos, timeout, speedOverride, arriveOverride)
        -- Standard walking only; Sprint/Slide automation removed.
        local h = GetHRP()
        local PG = _G.MEGA_PathGuide
        local showed = false
        if PG and PG.Config and PG.Config.AutoShow and h and targetPos and (h.Position - targetPos).Magnitude > 8 then
            local cur = PG.GetTarget and PG.GetTarget()
            if not (cur and (cur - targetPos).Magnitude < 15) then
                showed = pcall(PG.ShowTo, targetPos, "", true)
            end
        end
        local ok, res = pcall(walkToCore, targetPos, timeout, speedOverride, nil, arriveOverride)
        if showed and PG and PG.Clear then pcall(PG.Clear) end
        if not ok then warn("[MEGA] walkTo error:", res); return false end
        return res
    end

    function teleportTo(pos)
        if not pos then return false end
        local h = GetHRP(); if not h then return false end
        return pcall(function() h.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) end)
    end

    -- ★ v13.28: ចាប់ផ្តើមការងារ (Request:InvokeServer("StartJob", {})) · ដើរទៅចំណុច JobStart មុន បើបានកំណត់
    S.StartJobBusy, S.LastStartJobT = false, 0

    -- ★ Job Shop: រកទីតាំងការងារដោយស្វ័យប្រវត្តិ (ប្រើពេលមិនទាន់ Save Job Spot)
    -- ស្កេន ProximityPrompt / Part / Model ដែលមានឈ្មោះទាក់ទង "job" → ជ្រើសទីតាំងជិតបំផុត
    local _jobCache, _jobCacheT = nil, 0
    local JOB_KEYS = {"job", "work", "employ", "hire", "career", "startjob", "farmer"}
    local JOB_EXCLUDE = {"seed", "sell", "buy", "market", "water", "harvest", "plant"}
    local function _nameHas(s, keys)
        s = (s or ""):lower()
        for _, k in ipairs(keys) do if s:find(k, 1, true) then return true end end
        return false
    end
    local function _instPos(o)
        if not o then return nil end
        if o:IsA("BasePart") then return o.Position end
        if o:IsA("Attachment") then return o.WorldPosition end
        if o:IsA("Model") then
            local ok, cf = pcall(function() return o:GetPivot() end)
            if ok and cf then return cf.Position end
        end
        return nil
    end

    -- ស្វែងរក NPC ដែលបង្ហាញ FARMER / PRESS [E] ហើយយកទីតាំងពិតរបស់ NPC
    -- មិនពឹងតែឈ្មោះ Part ឬ ProximityPrompt ដែលមានពាក្យ "job" ទេ។
    S.FindFarmerTarget = function()
        local best, bestDist
        local myPos = GetPosition()
        local roots = {workspace}
        local pg = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
        if pg then roots[#roots + 1] = pg end

        for _, root in ipairs(roots) do
            for _, o in ipairs(root:GetDescendants()) do
                if o:IsA("TextLabel") then
                    local txt = tostring(o.Text or ""):lower()
                    if txt:find("farmer", 1, true) or txt:find("press", 1, true) and txt:find("[e]", 1, true) then
                        local bb = o:FindFirstAncestorOfClass("BillboardGui")
                        if bb then
                            local adornee = bb.Adornee
                            local pos = _instPos(adornee) or _instPos(bb.Parent)
                            local model = nil
                            if adornee then
                                model = adornee:FindFirstAncestorOfClass("Model")
                                if not model and adornee:IsA("Model") then model = adornee end
                            end
                            if not model and bb.Parent then
                                if bb.Parent:IsA("Model") then
                                    model = bb.Parent
                                else
                                    model = bb.Parent:FindFirstAncestorOfClass("Model")
                                end
                            end
                            if model then
                                local ok, pivot = pcall(function() return model:GetPivot() end)
                                if ok and pivot then pos = pivot.Position end
                            end
                            if pos then
                                local d = myPos and (pos - myPos).Magnitude or 0
                                if not bestDist or d < bestDist then
                                    bestDist = d
                                    best = {position = pos, model = model, billboard = bb}
                                end
                            end
                        end
                    end
                end
            end
        end
        return best
    end

    S.FindJobShopPos = function(force)
        if not force and _jobCache and os.clock() - _jobCacheT < 30 then return _jobCache end
        local best, bestScore
        local myPos = GetPosition()
        local farmerTarget = S.FindFarmerTarget and S.FindFarmerTarget()
        if farmerTarget and farmerTarget.position then
            best = farmerTarget.position
            bestScore = 10000 + (myPos and (best - myPos).Magnitude or 0)
        end
        for _, o in ipairs(workspace:GetDescendants()) do
            local score, pos = nil, nil
            if o:IsA("ProximityPrompt") then
                local a, n = o.ActionText or "", o.Name or ""
                local pn = o.Parent and o.Parent.Name or ""
                local gn = o.Parent and o.Parent.Parent and o.Parent.Parent.Name or ""
                if not (_nameHas(a, JOB_EXCLUDE) or _nameHas(n, JOB_EXCLUDE)) then
                    if _nameHas(a, JOB_KEYS) or _nameHas(n, JOB_KEYS) then score = 1
                    elseif _nameHas(pn, JOB_KEYS) or _nameHas(gn, JOB_KEYS) then score = 2 end
                end
                if score and o.Enabled then pos = _instPos(o.Parent) end
            elseif o:IsA("TextLabel") and o:FindFirstAncestorOfClass("BillboardGui") then
                -- FARMER billboard: use NPC's actual model/Adornee position
                local t = (o.Text or ""):lower()
                if t:find("farmer", 1, true) and farmerTarget then
                    score = 1; pos = farmerTarget.position
                end
            elseif o:IsA("Model") or o:IsA("BasePart") then
                if _nameHas(o.Name, JOB_KEYS) and not _nameHas(o.Name, JOB_EXCLUDE) then
                    score = 3; pos = _instPos(o)
                end
            end
            if pos and score then
                local dist = myPos and (pos - myPos).Magnitude or 0
                local key = score * 10000 + dist  -- ប្រើ prompt មុន បន្ទាប់មកជិតបំផុត
                if not bestScore or key < bestScore then best, bestScore = pos, key end
            end
        end
        _jobCache, _jobCacheT = best, os.clock()
        return best
    end
    -- ★ cache 5 វិនាទី: FindFarmerTarget ស្កេន workspace ទាំងមូល (ធ្ងន់) ត្រូវបានហៅច្រើនដង
    do
        local _rawFarmer, _fCache, _fT = S.FindFarmerTarget, nil, 0
        S.FindFarmerTarget = function(force)
            if not force and _fCache and _fCache.billboard and _fCache.billboard.Parent and os.clock() - _fT < 5 then
                return _fCache
            end
            local r = _rawFarmer()
            _fCache, _fT = r, os.clock()
            return r
        end
    end

    S.GetFarmerSaved = function()
        local f = POSITIONS.FarmerSpot
        if f and f.Magnitude > 1 then return f end
        return nil
    end
    S.SaveFarmerSpot = function()
        local pos = GetPosition()
        if not pos then Notify("FARMER", "❌", "រកទីតាំងមិនឃើញ", 3); return false end
        POSITIONS.FarmerSpot = pos
        saveAll()
        Notify("FARMER", "📍", "Save ទីតាំង FARMER: " .. formatPos(pos), 4)
        return true
    end

    S.GetJobSpot = function()
        local savedFarmer = S.GetFarmerSaved()
        if savedFarmer then return savedFarmer end   -- ★ ទីតាំងដែលអ្នក Save មានអាទិភាពខ្ពស់បំផុត
        -- Farmer billboard នៅក្នុងហ្គេមមានអាទិភាព ដើម្បីកុំឱ្យ saved spot ចាស់នាំទៅខុសទីតាំង
        local target = S.FindFarmerTarget and S.FindFarmerTarget()
        if target and target.position then return target.position end
        local saved = POSITIONS.JobStart
        if saved and saved.Magnitude > 1 then return saved end
        return S.FindJobShopPos(true)
    end

    S.StartJob = function(force)
        if S.StartJobBusy then return false end
        if isJobStarted() then return true end
        if not GrowaRequest then return false end
        if not force and os.clock() - S.LastStartJobT < (Config.StartJobCooldown or 6) then return false end
        S.StartJobBusy = true; S.LastStartJobT = os.clock()
        local started = false
        pcall(function()
            local spot = Config.WalkToJobSpot and S.GetJobSpot() or nil
            if Config.WalkToJobSpot and not spot then
                Log("StartJob: រកមិនឃើញ Job Shop — ប្រើ 'Save Job Spot' ឬដើរទៅជិត Job Shop")
                Notify("Job", "⚠️", "រកមិនឃើញ FARMER — ដើរទៅជិត NPC ឬចុច Save Job Spot", 4)
            end
            if spot then
                local h = GetHRP()
                if h and (h.Position - spot).Magnitude > (Config.ArrivalDistance or 5) then
                    S.CurrentAction = "🚶 Walk → FARMER"
                    Log("StartJob: walking to FARMER", tostring(spot))
                    if not walkTo(spot, 180, nil, 5) then
                        S.CurrentAction = "IDLE"
                        Notify("Job", "❌", "មិនអាចដើរទៅ FARMER បាន — សាក Save Job Spot នៅជិត NPC", 4)
                        return
                    end
                end

                -- នៅជិត FARMER: រក ProximityPrompt ទាំងក្នុង NPC និងជុំវិញទីតាំង NPC
                local target = S.FindFarmerTarget and S.FindFarmerTarget()
                local prompt, promptDist = nil, math.huge
                local function considerPrompt(item)
                    if not item or not item:IsA("ProximityPrompt") or not item.Enabled then return end
                    local action = tostring(item.ActionText or ""):lower()
                    local object = tostring(item.ObjectText or ""):lower()
                    local parentName = item.Parent and tostring(item.Parent.Name or ""):lower() or ""
                    local relevant = action:find("job", 1, true) or action:find("work", 1, true)
                        or action:find("talk", 1, true) or action:find("interact", 1, true)
                        or object:find("farmer", 1, true) or object:find("job", 1, true)
                        or parentName:find("farmer", 1, true)
                    if not relevant then return end
                    local p = _instPos(item.Parent)
                    local d = p and (p - spot).Magnitude or math.huge
                    if d < promptDist then prompt, promptDist = item, d end
                end
                if target and target.model then
                    for _, item in ipairs(target.model:GetDescendants()) do considerPrompt(item) end
                end
                if not prompt then
                    for _, item in ipairs(workspace:GetDescendants()) do
                        if item:IsA("ProximityPrompt") then
                            local p = _instPos(item.Parent)
                            if p and (p - spot).Magnitude <= 16 then considerPrompt(item) end
                        end
                    end
                end
                local currentHRP = GetHRP()
                if prompt and currentHRP and (currentHRP.Position - spot).Magnitude <= 14 then
                    S.CurrentAction = "⌨️ Interact FARMER"
                    pcall(triggerPrompt, prompt)
                    task.wait(1.2)
                end
            end
            local ok, res, msg = pcall(function() return GrowaRequest:InvokeServer("StartJob", {}) end)
            if ok and res == true then started = true end
            if not started then
                for _ = 1, 10 do
                    task.wait(0.25)
                    if isJobStarted() then started = true; break end
                end
            end
            Log("StartJob:", ok, res, msg, "JobStarted:", isJobStarted())
            if started then S.CurrentAction = "IDLE"; Notify("Job", "🧑‍🌾", tostring(msg or "Job started."), 3) end
        end)
        S.StartJobBusy = false
        return started
    end

    -- ═══════════════════════════════════════════════════════════════════════════
    -- TOOLS
    -- ═══════════════════════════════════════════════════════════════════════════
    function getWateringcan()
        local c = GetCharacter(); if not c then return nil end
        return c:FindFirstChild("Wateringcan")
    end
    local function findWateringcan()
        local char = GetCharacter(); if not char then return nil end
        if char:FindFirstChild("Wateringcan") then return char:FindFirstChild("Wateringcan") end
        local bp = LocalPlayer:FindFirstChildOfClass("Backpack"); if not bp then return nil end
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") and t.Name:lower():find("watering") then return t end
        end
        return nil
    end
    function hasWateringcan() return findWateringcan() ~= nil end
    function getWaterPercent()
        local can = getWateringcan(); if not can then return 0 end
        return tonumber(can:GetAttribute("WaterPercent")) or 0
    end
    function equipWateringcan()
        local char = GetCharacter(); if not char then return false end
        local hum = GetRawHumanoid(); if not hum or hum.Health <= 0 then return false end
        if char:FindFirstChild("Wateringcan") then return true end
        local can = findWateringcan(); if not can then return false end
        local cur = char:FindFirstChildOfClass("Tool")
        if cur then
            local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
            if bp then pcall(function() cur.Parent = bp end); task.wait(0.2) end
        end
        pcall(function() hum:EquipTool(can) end); task.wait(0.4)
        if char:FindFirstChild("Wateringcan") then S.EquipWaterCount = S.EquipWaterCount + 1; return true end
        return false
    end

    function findSeedTool(cropName)
        cropName = cropName or Config.SelectedCrop
        local char = GetCharacter(); if not char then return nil end
        local held = char:FindFirstChild("HeldPlantSeedTool")
        if held then
            local attrs = {"Crop", "CropName", "SeedType", "PlantType", "Seed"}
            local matched = true
            for _, a in ipairs(attrs) do
                local v = held:GetAttribute(a)
                if v then matched = (tostring(v):lower():find(cropName:lower()) ~= nil); break end
            end
            if matched then return held end
        end
        local bp = LocalPlayer:FindFirstChildOfClass("Backpack"); if not bp then return nil end
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") and t.Name:lower():find(cropName:lower()) and t.Name:lower():find("seed") then return t end
        end
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") then
                local attrs = {"Crop", "CropName", "SeedType", "PlantType", "Seed"}
                for _, a in ipairs(attrs) do
                    local v = t:GetAttribute(a)
                    if v and tostring(v):lower():find(cropName:lower()) then return t end
                end
            end
        end
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") and t.Name == "HeldPlantSeedTool" then return t end
        end
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") and t.Name:lower():find("seed") then return t end
        end
        return nil
    end

    function isSeedToolEquipped(char)
        if not char then return false end
        if char:FindFirstChild("HeldPlantSeedTool") then return true end
        local cur = char:FindFirstChildOfClass("Tool")
        if cur then
            local n = cur.Name
            if n == "HeldPlantSeedTool" or n:lower():find("seed") then return true end
        end
        return false
    end

    function unequipCurrent()
        local char = GetCharacter(); if not char then return end
        local cur = char:FindFirstChildOfClass("Tool"); if not cur then return end
        local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
        if bp then pcall(function() cur.Parent = bp end); task.wait(0.2) end
    end

    function equipSeed(cropOverride)
        local cropName = cropOverride or Config.SelectedCrop
        local char = GetCharacter(); if not char then return false end
        local hum = GetRawHumanoid(); if not hum or hum.Health <= 0 then return false end
        if isSeedToolEquipped(char) then
            local held = char:FindFirstChild("HeldPlantSeedTool")
            if held then
                local attrs = {"Crop", "CropName", "SeedType", "PlantType", "Seed"}
                local matched = false; local hasAttr = false
                for _, a in ipairs(attrs) do
                    local v = held:GetAttribute(a)
                    if v ~= nil then
                        hasAttr = true
                        matched = (tostring(v):lower():find(cropName:lower()) ~= nil); break
                    end
                end
                if not hasAttr then matched = true end
                if matched then return true end
            else
                local cur = char:FindFirstChildOfClass("Tool")
                if cur then
                    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
                    if bp then pcall(function() cur.Parent = bp end); task.wait(0.2) end
                end
            end
        end
        if InventoryUse then
            local seedName = cropName .. " Seed"
            pcall(function() InventoryUse:FireServer(seedName) end); task.wait(0.6)
            if isSeedToolEquipped(char) then S.EquipSeedCount = S.EquipSeedCount + 1; return true end
        end
        local seed = findSeedTool(cropName)
        if not seed then Notify("Equip", "❌", "No " .. cropName .. " seed!", 3); return false end
        local cur = char:FindFirstChildOfClass("Tool")
        if cur and cur ~= seed then
            local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
            if bp then pcall(function() cur.Parent = bp end); task.wait(0.2) end
        end
        for attempt = 1, 2 do
            pcall(function() hum:EquipTool(seed) end); task.wait(0.4)
            if isSeedToolEquipped(char) then S.EquipSeedCount = S.EquipSeedCount + 1; return true end
            if attempt < 2 then task.wait(0.2) end
        end
        return false
    end

    -- ═══════════════════════════════════════════════════════════════════════════
    -- PLANT QUERIES
    -- ═══════════════════════════════════════════════════════════════════════════
    function isMyPlant(p)
        if not p then return false end
        local attrs = {"OwnerUserId", "Owner", "PlantedBy", "UserId", "PlayerId", "PlantedByUserId", "OwnerName", "PlantedByName"}
        for _, attr in ipairs(attrs) do
            local v = p:GetAttribute(attr)
            if v ~= nil then
                if tostring(v) == tostring(LocalPlayer.UserId) or tostring(v):lower() == tostring(LocalPlayer.Name):lower() then return true end
            end
        end
        -- Some game versions store ownership as a child Value rather than an Attribute.
        for _, childName in ipairs(attrs) do
            local v = p:FindFirstChild(childName, true)
            if v and (v:IsA("StringValue") or v:IsA("IntValue") or v:IsA("NumberValue")) then
                if tostring(v.Value) == tostring(LocalPlayer.UserId) or tostring(v.Value):lower() == tostring(LocalPlayer.Name):lower() then return true end
            end
        end
        local creator = p:FindFirstChild("creator") or p:FindFirstChild("Creator")
        if creator and creator:IsA("ObjectValue") and creator.Value == LocalPlayer then return true end
        return false
    end
    end -- ★ v8: end scope block
    local getMyPlants, getHarvestPrompts, getWaterPrompts, findRefillPrompts, getSeedCount, getSeedCountCached, refreshSeedCache, seedStatusText, hasSeeds, getPlayerLevel
    local canUseCrop, pickCrop, readCropCount, selectCrop, remoteSellCrop, recordHarvest, getCropSeedPrice, getMoney
    do -- ★ v8: scope block (កាត់បន្ថយ local ក្រោម 200)
    function getMyPlants()
        local f = workspace:FindFirstChild("GrowaPlantPlants"); if not f then return {} end
        local list = {}
        for _, p in ipairs(f:GetChildren()) do
            if p:IsA("Model") and isMyPlant(p) then table.insert(list, p) end
        end
        return list
    end
    function getHarvestPrompts()
        local list = {}
        for _, p in ipairs(getMyPlants()) do
            for _, c in ipairs(p:GetDescendants()) do
                if c:IsA("ProximityPrompt") and c.ActionText == "Harvest" and c.Enabled then
                    table.insert(list, {prompt = c, plant = p, position = p:GetPivot().Position})
                end
            end
        end
        return list
    end
    function getWaterPrompts()
        local list = {}
        for _, p in ipairs(getMyPlants()) do
            for _, c in ipairs(p:GetDescendants()) do
                if c:IsA("ProximityPrompt") and c.ActionText == "Water" and c.Enabled then
                    table.insert(list, {prompt = c, plant = p, position = p:GetPivot().Position})
                end
            end
        end
        return list
    end

    local _refillCache, _refillCacheT = nil, 0
    function findRefillPrompts(force)
        if not force and _refillCache and os.clock() - _refillCacheT < 30 then
            local valid = {}
            for _, e in ipairs(_refillCache) do
                if e.prompt and e.prompt.Parent and e.prompt.Enabled then table.insert(valid, e) end
            end
            return valid
        end
        local list = {}
        for _, o in ipairs(workspace:GetDescendants()) do
            if o:IsA("ProximityPrompt") then
                local a = (o.ActionText or ""):lower(); local n = (o.Name or ""):lower()
                if a:find("refill") or a:find("fill") or n:find("refill") or n:find("waterstation") or n:find("wateringzone") then
                    if o.Enabled and o.Parent and o.Parent:IsA("BasePart") then
                        table.insert(list, {prompt = o, position = o.Parent.Position})
                    end
                end
            end
        end
        _refillCache, _refillCacheT = list, os.clock()
        return list
    end

    local _uiSeedCache = {}
    local _uiSeedCacheT = 0
    local function scanAllSeedsFromUI()
        local now = os.clock()
        if now - _uiSeedCacheT < 2 then return end
        _uiSeedCacheT = now

        local gui = LocalPlayer.PlayerGui:FindFirstChild("GrowaPlantJob")
        if not gui then return end

        local found = {}
        pcall(function()
            for _, o in ipairs(gui:GetDescendants()) do
                if o:IsA("TextLabel") then
                    local n = tostring(o.Text):match("^%s*[Ss]eeds%s*x%s*(%d+)%s*$")
                    if n then
                        local row = o.Parent
                        for _ = 1, 4 do
                            if not row then break end
                            for _, c in ipairs(row:GetDescendants()) do
                                if c:IsA("TextLabel") then
                                    local txt = tostring(c.Text):lower():gsub("%s", "")
                                    for _, crop in ipairs(CROPS) do
                                        if txt == crop.name:lower() then
                                            found[crop.name] = tonumber(n)
                                            break
                                        end
                                    end
                                end
                            end
                            row = row.Parent
                        end
                    end
                end
            end
        end)

        for k, v in pairs(found) do _uiSeedCache[k] = v end
    end

    function getSeedCount(cropName)
        cropName = cropName or Config.SelectedCrop
        local total = 0
        local d = LocalPlayer:FindFirstChild("PlantJobData")
        if d then
            local invNames = {"Inventory", "Inventories", "Seeds", "Seed", "Items", "Backpack"}
            for _, invName in ipairs(invNames) do
                local inv = d:FindFirstChild(invName)
                if inv then
                    local childNames = {cropName .. "Seed", cropName .. "Seeds", cropName, "Seed_" .. cropName, "Seeds_" .. cropName}
                    for _, cn in ipairs(childNames) do
                        local s = inv:FindFirstChild(cn)
                        if s then
                            local v = 0
                            if s:IsA("IntValue") or s:IsA("NumberValue") then v = math.floor(s.Value)
                            elseif s:IsA("Folder") or s:IsA("Model") then v = #s:GetChildren() end
                            if v > 0 then total = total + v; break end
                        end
                    end
                    if total > 0 then break end
                end
            end
        end
        local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
        if bp then
            local toolCount = 0
            for _, t in ipairs(bp:GetChildren()) do
                if t:IsA("Tool") then
                    local isMatch = false
                    local n = t.Name:lower()
                    if n:find(cropName:lower()) and n:find("seed") then isMatch = true
                    elseif n == "heldplantseedtool" then
                        for _, attr in ipairs({"Crop", "CropName", "SeedType", "PlantType"}) do
                            local av = t:GetAttribute(attr)
                            if av and tostring(av):lower():find(cropName:lower()) then isMatch = true; break end
                        end
                    end
                    if isMatch then toolCount = toolCount + 1 end
                end
            end
            if toolCount > 0 and total == 0 then total = toolCount end
        end
        if total == 0 then
            scanAllSeedsFromUI()
            if _uiSeedCache[cropName] then total = _uiSeedCache[cropName] end
        end
        return total
    end

    local _seedCache, _seedCacheT = {}, 0
    function getSeedCountCached(cropName)
        cropName = cropName or Config.SelectedCrop
        if os.clock() - _seedCacheT > 1.5 then _seedCache = {}; _seedCacheT = os.clock() end
        if _seedCache[cropName] ~= nil then return _seedCache[cropName] end
        local v = getSeedCount(cropName); _seedCache[cropName] = v; return v
    end
    function refreshSeedCache() _seedCache = {}; _seedCacheT = 0; _uiSeedCache = {}; _uiSeedCacheT = 0 end
    _G.MEGA_RefreshSeedCache = refreshSeedCache

    function seedStatusText(cnt, need)
        need = need or Config.TargetPlantCount or 6
        if cnt == 0 then return "❌ អស់" end
        if cnt < need then return "⚠️ តិច" end
        return "✅ គ្រប់"
    end
    function hasSeeds(cropName)
        cropName = cropName or Config.SelectedCrop
        if getSeedCount(cropName) > 0 then return true end
        if findSeedTool(cropName) then return true end
        return false
    end
    local CROP_REQUIRED_LEVEL = {Tomato = 1, Corn = 2, Strawberry = 3, Carrot = 4, Watermelon = 5}
    local LEVEL_THRESHOLDS = {0, 450, 1400, 3000, 5200}
    local function levelFromXP(xp)
        local lvl = 1
        for i, t in ipairs(LEVEL_THRESHOLDS) do if xp >= t then lvl = i end end
        return lvl
    end
    function getPlayerLevel()
        local d = LocalPlayer:FindFirstChild("PlantJobData")
        if d then
            for _, n in ipairs({"Level", "PlantLevel", "JobLevel"}) do
                local v = d:FindFirstChild(n)
                if v and (v:IsA("IntValue") or v:IsA("NumberValue")) then return math.floor(v.Value) end
            end
            for _, n in ipairs({"XP", "Xp", "Exp", "Experience"}) do
                local v = d:FindFirstChild(n)
                if v and (v:IsA("IntValue") or v:IsA("NumberValue")) then return levelFromXP(v.Value) end
            end
        end
        for _, n in ipairs({"Level", "PlantLevel"}) do
            local a = LocalPlayer:GetAttribute(n)
            if type(a) == "number" then return a end
        end
        local xp = LocalPlayer:GetAttribute("XP")
        if type(xp) == "number" then return levelFromXP(xp) end
        return nil
    end
    function canUseCrop(cropName)
        if Config.AnySeed then return true end
        local need = CROP_REQUIRED_LEVEL[cropName] or 1
        local lvl = getPlayerLevel()
        if lvl and lvl < need then
            Notify("Level", "🔒 Level", string.format("%s ត្រូវ Lv%d (អ្នក Lv%d)", cropName, need, lvl), 4)
            return false
        end
        return true
    end
    -- ★ ដាំ/ទិញតាម Level: Lv1=Tomato 2=Corn 3=Strawberry 4=Carrot 5=Watermelon (គ្មាន local ថ្មី)
    function _G.MEGA_LevelSync()
        if not Config.AutoLevelCrop then return nil end
        local lvl = getPlayerLevel()
        if not lvl then return nil end
        lvl = math.clamp(math.floor(lvl), 1, #Config.LevelCropMap)
        local crop = Config.LevelCropMap[lvl]
        if crop and Config.SelectedCrop ~= crop then
            Config.SelectedCrop = crop
            Config.BuyCrop = crop
            Notify("Level", "🎚️", string.format("Lv%d → %s", lvl, crop), 3)
        elseif crop and Config.BuyCrop ~= crop then
            Config.BuyCrop = crop
        end
        return crop
    end
    function pickCrop()
        local lc = _G.MEGA_LevelSync()
        if lc then return lc end
        local selected = Config.SelectedCrop or "Watermelon"
        if not Config.AnySeed then return selected end
        local pool = {}
        local mode = Config.CropPriority or "Selected"
        for _, c in ipairs(CROPS) do
            local allowed = Config.AllowedCrops[c.name] or (mode == "Selected" and c.name == selected)
            if allowed and getSeedCount(c.name) > 0 then table.insert(pool, c) end
        end
        if #pool == 0 then return selected end
        if mode == "Selected" then
            for _, c in ipairs(pool) do if c.name == selected then return c.name end end
            mode = "Expensive"
        end
        if mode == "Expensive" then table.sort(pool, function(a, b) return a.sell > b.sell end)
        elseif mode == "Cheap" then table.sort(pool, function(a, b) return a.sell < b.sell end)
        elseif mode == "Random" then return pool[math.random(1, #pool)].name end
        return pool[1].name
    end

    -- ★ v13.22: អានចំនួនផ្លែឈើពីច្រើនប្រភព (return nil បើរកមិនឃើញប្រភពណាមួយ)
    -- (hoisted) readCropCount
    do
    local CROP_INV_FOLDERS = {"Inventory", "Inventories", "Crops", "Harvest", "Harvested", "Produce"}
    local function cropNameVariants(n)
        return {n, n .. "s", n .. "Crop", n .. "Crops", n .. " Crop", n .. "_Crop", "Crop_" .. n, n .. "Fruit"}
    end
    local function numFromInstance(o)
        if not o then return nil end
        if o:IsA("IntValue") or o:IsA("NumberValue") then return math.floor(o.Value) end
        if o:IsA("StringValue") then local v = tonumber(o.Value); return v and math.floor(v) or nil end
        if o:IsA("Folder") or o:IsA("Model") or o:IsA("Configuration") then
            for _, a in ipairs({"Count", "Amount", "Quantity"}) do
                local av = o:GetAttribute(a)
                if type(av) == "number" then return math.floor(av) end
            end
            local cv = o:FindFirstChild("Count") or o:FindFirstChild("Amount")
            if cv and (cv:IsA("IntValue") or cv:IsA("NumberValue")) then return math.floor(cv.Value) end
            return #o:GetChildren()
        end
        return nil
    end
    local function toolStackCount(t)
        for _, a in ipairs({"Count", "Amount", "Quantity", "Stack"}) do
            local av = t:GetAttribute(a)
            if type(av) == "number" then return math.floor(av) end
        end
        local n = t.Name:match("[xX]%s*(%d+)") or t.Name:match("%((%d+)%)")
        return tonumber(n) or 1
    end
    readCropCount = function(cropName)
        local d = LocalPlayer:FindFirstChild("PlantJobData")
        local lname = cropName:lower()
        local sawInventory = false
        if d then
            for _, invName in ipairs(CROP_INV_FOLDERS) do
                local inv = d:FindFirstChild(invName)
                if inv then
                    sawInventory = true
                    for _, cn in ipairs(cropNameVariants(cropName)) do
                        local v = numFromInstance(inv:FindFirstChild(cn))
                        if v then return v end
                    end
                    local av = inv:GetAttribute(cropName)
                    if type(av) == "number" then return math.floor(av) end
                end
            end
            for _, cn in ipairs(cropNameVariants(cropName)) do
                local av = d:GetAttribute(cn) or d:GetAttribute(cn .. "Count")
                if type(av) == "number" then return math.floor(av) end
                local direct = d:FindFirstChild(cn)
                if direct then
                    local v = numFromInstance(direct)
                    if v then return v end
                end
            end
        end
        for _, cn in ipairs(cropNameVariants(cropName)) do
            local av = LocalPlayer:GetAttribute(cn .. "Count") or LocalPlayer:GetAttribute(cn)
            if type(av) == "number" then return math.floor(av) end
        end
        local total, found = 0, false
        local function scan(container)
            if not container then return end
            for _, t in ipairs(container:GetChildren()) do
                if t:IsA("Tool") then
                    local n = t.Name:lower()
                    if n:find(lname, 1, true) and not n:find("seed", 1, true) and not n:find("watering", 1, true) then
                        found = true; total = total + toolStackCount(t)
                    end
                end
            end
        end
        scan(LocalPlayer:FindFirstChildOfClass("Backpack")); scan(GetCharacter())
        if found then return total end
        if sawInventory then return 0 end
        return nil
    end
    end
    local function getCropCount(cropName)
        return readCropCount(cropName) or 0
    end

    function selectCrop(cropName)
        if not GrowaRequest then return false end
        cropName = cropName or Config.SelectedCrop
        local ok = pcall(function() GrowaRequest:InvokeServer("SelectCrop", {Crop = cropName}) end)
        if ok then Log("selectCrop: " .. cropName) end
        return ok
    end

    -- ═══════════════════════════════════════════════════════════════════════════
    -- SELL
    -- ═══════════════════════════════════════════════════════════════════════════
    -- ★ v13.22: return ចំនួនដែលលក់បាន (number) មិនមែន boolean
    function remoteSellCrop(cropName, amount)
        if not GrowaRequest then Notify("Sell", "❌", "No GrowaRequest remote!", 3); return 0 end
        amount = amount or 1
        local before = readCropCount(cropName)
        if before == nil then return 0 end  -- អានមិនបាន → មិន verify (ទុកឲ្យ blind sell)
        local ok, result = pcall(function() return GrowaRequest:InvokeServer("SellCrop", {Crop = cropName, Amount = amount}) end)
        if not ok then Notify("Sell", "❌", tostring(result):sub(1, 40), 3); return 0 end
        if Config.VerifyRemoteResults then
            task.wait(Config.RemoteVerifyDelay or 0.5)
            local after = readCropCount(cropName)
            if after == nil then task.wait(0.5); after = readCropCount(cropName) end
            if after == nil then return 0 end  -- មិនអាច verify → កុំរាយការណ៍ខុស
            local sold = math.max(0, before - after)
            if sold > 0 then S.SoldCount = S.SoldCount + sold end
            return sold
        end
        S.SoldCount = S.SoldCount + amount
        return amount
    end


    -- ★ v13.22: តាមដានការច្រូតក្នុងមួយ crop (ប្រើជាការប៉ាន់ស្មានពេលអានចំនួនមិនបាន)
    -- (hoisted) recordHarvest
    do
    local function getPlantCropName(plant)
        if not plant then return nil end
        for _, a in ipairs({"Crop", "CropName", "Type", "PlantType", "SeedType"}) do
            local v = plant:GetAttribute(a)
            if v then
                local lv = tostring(v):lower()
                for _, c in ipairs(CROPS) do if lv:find(c.name:lower(), 1, true) then return c.name end end
            end
        end
        local ln = plant.Name:lower()
        for _, c in ipairs(CROPS) do if ln:find(c.name:lower(), 1, true) then return c.name end end
        return nil
    end
    recordHarvest = function(plant)
        S.HarvestedCount = S.HarvestedCount + 1
        local crop = getPlantCropName(plant) or Config.SelectedCrop
        if crop then
            S.PendingHarvest[crop] = (S.PendingHarvest[crop] or 0) + 1
            S.PendingHarvestT[crop] = os.clock()
        end
    end
    S.ExpirePending = function()
        local now, ttl = os.clock(), Config.SellPendingTTL or 120
        for crop, ts in pairs(S.PendingHarvestT) do
            if now - ts > ttl then S.PendingHarvest[crop] = nil; S.PendingHarvestT[crop] = nil end
        end
    end
    end

    -- ═══════════════════════════════════════════════════════════════════════════
    -- BUY SEED
    -- ═══════════════════════════════════════════════════════════════════════════
    function getCropSeedPrice(cropName)
        for _, c in ipairs(CROPS) do if c.name == cropName then return c.seed end end
        return 0
    end
    function getMoney()
        for _, a in ipairs({"Money", "Coins", "Cash", "Balance", "Currency", "Gold"}) do
            local v = LocalPlayer:GetAttribute(a)
            if type(v) == "number" then return v end
        end
        local ls = LocalPlayer:FindFirstChild("leaderstats")
        if ls then
            for _, name in ipairs({"Coins", "Money", "Cash", "Currency", "Gold"}) do
                local v = ls:FindFirstChild(name)
                if v and (v:IsA("IntValue") or v:IsA("NumberValue")) then return math.floor(v.Value) end
            end
        end
        local d = LocalPlayer:FindFirstChild("PlantJobData")
        if d then
            for _, name in ipairs({"Money", "Coins", "Cash"}) do
                local v = d:FindFirstChild(name)
                if v and (v:IsA("IntValue") or v:IsA("NumberValue")) then return math.floor(v.Value) end
            end
        end
        return nil
    end

    end -- ★ v8: end scope block
    local closeShopUI, forceCloseShop, doBuySeed, findSeedShopPrompts, getSeedShopPos, doBuySeedWithWalk, calcGridPositions, calcPositions6
    do -- ★ v8: scope block (កាត់បន្ថយ local ក្រោម 200)
    function closeShopUI()
        if not Config.AutoCloseShop then return false end
        local closed = false
        pcall(function()
            local pg = LocalPlayer:FindFirstChild("PlayerGui"); if not pg then return end
            local gui = pg:FindFirstChild("GrowaPlantJob"); if not gui then return end
            local function isCloseBtn(o)
                if not (o:IsA("TextButton") or o:IsA("ImageButton")) then return false end
                if not o.Visible or o.AbsoluteSize.X <= 0 then return false end
                local n = o.Name:lower()
                local t = o:IsA("TextButton") and (o.Text or ""):lower():gsub("%s", "") or ""
                return t == "x" or t == "✕" or t == "✖" or t == "×" or t == "✗"
                    or n == "x" or n:find("close") ~= nil or n:find("exit") ~= nil
            end
            for _, o in ipairs(gui:GetDescendants()) do
                if isCloseBtn(o) then
                    if HAS_FIRESIGNAL then
                        pcall(function() firesignal(o.MouseButton1Click) end)
                        pcall(function() firesignal(o.Activated) end)
                    end
                    closed = true
                    break
                end
            end
            task.wait(0.1)
            if gui.Enabled then gui.Enabled = false end
            closed = true
        end)
        return closed
    end
    _G.MEGA_CloseShopUI = closeShopUI
    function forceCloseShop()
        local old = Config.AutoCloseShop
        Config.AutoCloseShop = true
        closeShopUI(); task.wait(0.25); closeShopUI()
        Config.AutoCloseShop = old
    end

    -- ═══════════════════════════════════════════════════════════════════════════
    -- ★ v20: AUTO ចុច X — បិទផ្ទាំងហ្គេមដែលបើកទុក (Bank, Farmer Market, ...) ស្វ័យប្រវត្តិ
    --   • រកប៊ូតុង X/×/✕/Close ក្នុង PlayerGui (ជ្រើសប៊ូតុងខាងលើបំផុត/ខាងស្តាំបំផុត = ប៊ូតុងបិទពិត)
    --   • ចាំ AutoCloseXDelay វិនាទី ទើបចុច · រំលង UI ខ្លួនឯង (MEGA/Rayfield) និង UI របស់ Roblox
    --   • មិនចុចពេល bot កំពុងទិញ (IsShopping) · ចុចម្តងទៀតបើមិនបិទ (អតិបរមា 3 ដង)
    -- ═══════════════════════════════════════════════════════════════════════════
    S.XSeen = setmetatable({}, {__mode = "k"})
    S.XTries = setmetatable({}, {__mode = "k"})
    S.XLast = setmetatable({}, {__mode = "k"})
    S.XCount = 0
    S.XSkip = {"mega", "mini", "rayfield", "velvet", "orion", "chat", "topbar", "playerlist", "backpack", "bubble",
               "touchgui", "controlgui", "hotbar", "executor", "delta", "vitals", "farminfo", "pathgui"}
    S.XText = {["x"] = true, ["✕"] = true, ["✖"] = true, ["×"] = true, ["✗"] = true, ["❌"] = true, ["❎"] = true, ["╳"] = true}

    function S.XIsClose(o, pg, vp)
        local n = o.Name:lower()
        local t = o:IsA("TextButton") and (o.Text or ""):lower():gsub("%s", "") or ""
        if not (S.XText[t] or n == "x" or n:find("close", 1, true)) then return false end
        local sz = o.AbsoluteSize
        if sz.X < 4 or sz.Y < 4 or sz.X > vp.X * 0.25 or sz.Y > vp.Y * 0.25 then return false end
        local cur = o
        while cur and cur ~= pg do
            if cur:IsA("GuiObject") and not cur.Visible then return false end
            if cur:IsA("ScreenGui") and not cur.Enabled then return false end
            cur = cur.Parent
        end
        return true
    end

    function S.XFind()
        local out = {}
        local pg = LocalPlayer:FindFirstChild("PlayerGui"); if not pg then return out end
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(1920, 1080)
        for _, sg in ipairs(pg:GetChildren()) do
            if sg:IsA("ScreenGui") and sg.Enabled then
                local nm = sg.Name:lower()
                local skip = false
                for _, w in ipairs(S.XSkip) do if nm:find(w, 1, true) then skip = true; break end end
                if not skip then
                    local cand
                    for _, o in ipairs(sg:GetDescendants()) do
                        if (o:IsA("TextButton") or o:IsA("ImageButton")) and S.XIsClose(o, pg, vp) then
                            if not cand then cand = o
                            else
                                local dy = o.AbsolutePosition.Y - cand.AbsolutePosition.Y
                                if dy < -2 or (math.abs(dy) <= 2 and o.AbsolutePosition.X > cand.AbsolutePosition.X) then cand = o end
                            end
                        end
                    end
                    if cand then out[#out + 1] = cand end
                end
            end
        end
        return out
    end

    function S.XClick(b, hard)
        local did = false
        if HAS_FIRESIGNAL then
            did = pcall(function() firesignal(b.MouseButton1Click) end) or did
            pcall(function() firesignal(b.Activated) end)
        elseif type(getconnections) == "function" then
            pcall(function()
                for _, c in ipairs(getconnections(b.MouseButton1Click)) do pcall(function() c:Fire() end); did = true end
                for _, c in ipairs(getconnections(b.Activated)) do pcall(function() c:Fire() end); did = true end
            end)
        end
        if hard or not did then -- ចុចដូចម្រាមដៃពិត (ពេល firesignal មិនបិទ)
            pcall(function()
                local vim = game:GetService("VirtualInputManager")
                local pos = b.AbsolutePosition + b.AbsoluteSize / 2
                local sg = b:FindFirstAncestorOfClass("ScreenGui")
                if sg and not sg.IgnoreGuiInset then pos = pos + game:GetService("GuiService"):GetGuiInset() end
                vim:SendMouseButtonEvent(pos.X, pos.Y, 0, true, game, 1)
                task.wait(0.05)
                vim:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 1)
            end)
        end
        S.XCount = S.XCount + 1
        return true
    end

    -- ចុច X ភ្លាមៗ (ឧ. ក្រោយដាក់លុយ Bank)
    function S.CloseXNow()
        for _, b in ipairs(S.XFind()) do S.XClick(b, false); task.wait(0.15) end
    end

    safeLoop(function()
        if not Config.AutoCloseX or S.IsShopping then return end
        local now = os.clock()
        local found = S.XFind()
        local alive = {}
        for _, b in ipairs(found) do alive[b] = true end
        for b in pairs(S.XSeen) do if not alive[b] then S.XSeen[b] = nil; S.XTries[b] = nil; S.XLast[b] = nil end end
        for _, b in ipairs(found) do
            if not S.XSeen[b] then
                S.XSeen[b] = now
            elseif now - S.XSeen[b] >= (Config.AutoCloseXDelay or 1.5) then
                local tr = S.XTries[b] or 0
                if tr < 3 and now - (S.XLast[b] or 0) >= 2.5 then
                    S.XTries[b] = tr + 1; S.XLast[b] = now
                    S.XClick(b, tr >= 1)
                end
            end
        end
    end, 1)

    local function doBuySeedRaw(cropName, amount)
        cropName = cropName or Config.BuyCrop or Config.SelectedCrop
        amount = amount or Config.BuyAmount or 1
        if not canUseCrop(cropName) then return false end
        if not GrowaRequest then Notify("Buy", "❌", "No Request remote!", 3); return false end
        local now = os.clock()
        if now - (S.LastBuyFailT or 0) < (Config.BuyFailCooldown or 8) then
            Notify("Buy", "⏳", "Cooldown (fail)", 2); return false
        end
        if now - (S.LastBuyT or 0) < (Config.BuyCooldown or 1.5) then return false end
        S.LastBuyT = now
        local price = getCropSeedPrice(cropName)
        local totalCost = price * amount
        if totalCost > (Config.BuyMaxPrice or 10000) then
            Notify("Buy", "💰", string.format("Cost %d > max %d", totalCost, Config.BuyMaxPrice), 4); return false
        end
        local money = getMoney()
        if money and totalCost > money then
            Notify("Buy", "💸", string.format("មិនគ្រប់! ត្រូវ %d, មាន %d · ពិនិត្យផ្លែឈើ ≥ %d ដើម្បីលក់", totalCost, money, Config.SellMinCount or 10), 4)
            S.LastBuyFailT = now; return false
        end
        local before = getSeedCount(cropName)
        pcall(function() selectCrop(cropName) end); task.wait(0.2)
        local ok, result = pcall(function()
            return GrowaRequest:InvokeServer("BuySeed", {Crop = cropName, Amount = amount})
        end)
        if not ok then
            Notify("Buy", "❌", tostring(result):sub(1, 40), 3)
            S.LastBuyFailT = now; return false
        end
        task.wait(0.6); refreshSeedCache()
        local after = getSeedCount(cropName)
        if after == before and before == 0 and result and result ~= false then
            Notify("Buy", "❓", "ទិញហើយ (មិនអាចអានចំនួន seed)", 4); return true, "unverified"
        end
        if after >= before + amount then
            S.BoughtCount = (S.BoughtCount or 0) + (after - before)
            Notify("Buy", "🛒", string.format("+%d %s", after - before, cropName), 3); return true
        elseif after > before then
            S.BoughtCount = (S.BoughtCount or 0) + (after - before)
            Notify("Buy", "🛒", string.format("+%d", after - before), 3); return true
        else
            Notify("Buy", "⚠️", "មិនបានទិញ", 4); S.LastBuyFailT = now; return false
        end
    end
    function doBuySeed(cropName, amount)
        local ok = doBuySeedRaw(cropName, amount)
        task.wait(0.15)
        closeShopUI()
        return ok
    end
    _G.MEGA_BuySeed = doBuySeed

    -- ★ v13.23: ទិញម្តង N (BuyAmount) ម្តងហើយម្តងទៀត រហូតដល់ BuyTarget (ឧ. 10 ម្តង → 100)
    S.BuyToTarget = function(cropName)
        cropName = cropName or Config.BuyCrop or Config.SelectedCrop
        local target = Config.BuyTarget or 100
        local batch = math.max(1, Config.BuyAmount or 10)
        local price = getCropSeedPrice(cropName)
        local maxPerTxn = Config.BuyMaxPrice or 10000
        local bought, fails, blind, lastReason = false, 0, 0, nil
        for _ = 1, math.ceil(target / batch) + 8 do
            if not Loops.Running then break end
            refreshSeedCache()
            local have = getSeedCount(cropName)
            local need = target - have - blind
            if need <= 0 then break end
            local amt = math.min(need, batch)
            local money = getMoney()
            if money and price > 0 then amt = math.min(amt, math.floor(money / price)) end
            if price > 0 then
                local maxByPrice = math.floor(maxPerTxn / price)
                if maxByPrice < 1 then lastReason = string.format("Max %d < price %d", maxPerTxn, price); break end
                amt = math.min(amt, maxByPrice)
            end
            if amt <= 0 then lastReason = "លុយមិនគ្រប់ (" .. tostring(money) .. ")"; break end
            S.LastBuyT = 0; S.LastBuyFailT = 0
            local okBuy, tag = doBuySeedRaw(cropName, amt)
            if okBuy and tag == "unverified" then
                bought = true; blind = blind + amt; fails = 0   -- អានចំនួនមិនបាន → រាប់ដោយខ្លួនឯង
            elseif okBuy then
                bought = true; fails = 0
            else
                fails = fails + 1
                if fails >= 4 then lastReason = "ទិញមិនកើន (server បដិសេធ)"; break end
                task.wait(1.6)
            end
            task.wait(0.5)
        end
        refreshSeedCache()
        local have = getSeedCount(cropName)
        Notify("Buy", have >= target and "✅" or "⚠️",
            string.format("%s seeds: %d / %d%s", cropName, have, target,
                (have < target and lastReason) and (" — " .. lastReason) or ""), 5)
        return bought, have, lastReason
    end

    -- ═══════════════════════════════════════════════════════════════════════════
    -- SEED SHOP WALKING
    -- ═══════════════════════════════════════════════════════════════════════════
    local _shopCache, _shopCacheT = nil, 0
    function findSeedShopPrompts(force)
        if not force and _shopCache and os.clock() - _shopCacheT < 30 then
            local valid = {}
            for _, e in ipairs(_shopCache) do
                if e.prompt and e.prompt.Parent and e.prompt.Enabled then table.insert(valid, e) end
            end
            return valid
        end
        local list = {}
        for _, o in ipairs(workspace:GetDescendants()) do
            if o:IsA("ProximityPrompt") then
                local a = (o.ActionText or ""):lower(); local n = (o.Name or ""):lower()
                local pn = (o.Parent and o.Parent.Name or ""):lower()
                if a:find("buy") or a:find("seed") or a:find("shop") or a:find("purchase")
                   or n:find("seed") or n:find("shop") or n:find("buy") or n:find("market")
                   or pn:find("seed") or pn:find("shop") or pn:find("market") then
                    if o.Enabled and o.Parent and o.Parent:IsA("BasePart") then
                        table.insert(list, {prompt = o, position = o.Parent.Position})
                    end
                end
            end
        end
        _shopCache, _shopCacheT = list, os.clock()
        return list
    end

    function getSeedShopPos()
        if POSITIONS.SeedShop and POSITIONS.SeedShop.Magnitude > 1 then return POSITIONS.SeedShop end
        local shops = findSeedShopPrompts()
        if #shops > 0 then
            local myPos = GetPosition()
            if myPos and #shops > 1 then
                table.sort(shops, function(a, b) return (a.position - myPos).Magnitude < (b.position - myPos).Magnitude end)
            end
            -- ★ จำទីតាំងហាង (ដើម្បីឲ្យដើរទៅបាន ទោះ Anti-Lag លុបហាងចេញពីឆ្ងាយ)
            POSITIONS.SeedShop = shops[1].position
            pcall(saveAll)
            return shops[1].position
        end
        return nil
    end

    -- ★ PathGuide: ផ្តល់ទីតាំងគោលដៅឲ្យ module ខ្សែដើរ
    _G.MEGA_Nav = {
        Farmer = function()
            local sv = S.GetFarmerSaved and S.GetFarmerSaved()
            if sv then return sv end
            local t = S.FindFarmerTarget and S.FindFarmerTarget()
            return t and t.position or nil
        end,
        JobStarted = function() return isJobStarted() end,
        Market = function() return getSeedShopPos() end,
        Job    = function()
            local saved = POSITIONS.JobStart
            if saved and saved.Magnitude > 1 then return saved end
            local ok, r = pcall(function() return S.FindJobShopPos and S.FindJobShopPos(false) end)
            if ok and typeof(r) == "Vector3" then return r end
            if ok and type(r) == "table" and typeof(r.position) == "Vector3" then return r.position end
            return nil
        end,
        Field  = function() return POSITIONS["Field" .. tostring(Config.SelectedField or 1)] or POSITIONS.Field1 end,
    }

    local function doBuySeedWithWalkRaw(cropName, amount, toTarget)
        cropName = cropName or Config.BuyCrop or Config.SelectedCrop
        amount = amount or Config.BuyAmount or 10
        if not Config.WalkToShop then if toTarget then local o = S.BuyToTarget(cropName); closeShopUI(); return o end; return doBuySeed(cropName, amount) end
        if S.IsShopping then Notify("Buy", "⏳", "កំពុងទិញ", 2); return false end
        local shopPos = getSeedShopPos()
        if not shopPos then
            Notify("Buy", "❌", "រកមិនឃើញ Seed Shop!", 5)
            if toTarget then local o = S.BuyToTarget(cropName); closeShopUI(); return o end
            return doBuySeed(cropName, amount)
        end
        S.IsShopping = true
        local wasBusy = S.IsBusy; S.IsBusy = true
        local origAction = S.CurrentAction
        local returnPos = GetPosition()
        S.ShopWalkCount = (S.ShopWalkCount or 0) + 1
        S.CurrentAction = "🚶 ដើរទៅ Shop..."
        local arrived = walkTo(shopPos, Config.BuyWalkTimeout or 60, Config.WalkSpeed)
        if not arrived then Notify("Buy", "⚠️", "ដើរមិនដល់", 4) end
        task.wait(0.3)
        local shops = findSeedShopPrompts(true)
        local myPos = GetPosition()
        if myPos and #shops > 0 then
            table.sort(shops, function(a, b) return (a.position - myPos).Magnitude < (b.position - myPos).Magnitude end)
            if (shops[1].position - myPos).Magnitude < 15 then
                triggerPrompt(shops[1].prompt); task.wait(0.4)
            end
        end
        S.CurrentAction = "🛒 ទិញ..."
        local ok
        if toTarget then ok = S.BuyToTarget(cropName); task.wait(0.15); closeShopUI() else ok = doBuySeed(cropName, amount) end
        if returnPos and Config.ReturnFromShop then
            S.CurrentAction = "🚶 ត្រឡប់..."
            walkTo(returnPos, Config.BuyWalkTimeout or 60, Config.WalkSpeed)
        end
        S.IsBusy = wasBusy; S.CurrentAction = origAction or "IDLE"; S.IsShopping = false
        S.LastTripT = os.clock()
        return ok
    end
    function doBuySeedWithWalk(cropName, amount, toTarget)
        local ok, res = pcall(doBuySeedWithWalkRaw, cropName, amount, toTarget)
        if not ok then
            warn("[MEGA] doBuySeedWithWalk error:", res)
            S.IsShopping = false; S.IsBusy = false; S.CurrentAction = "IDLE"
            return false
        end
        return res
    end
    _G.MEGA_BuySeedWithWalk = doBuySeedWithWalk

    -- ═══════════════════════════════════════════════════════════════════════════
    -- CALCULATE POSITIONS
    -- ═══════════════════════════════════════════════════════════════════════════
    function calcGridPositions(ground)
        if not ground or not ground:IsA("BasePart") then return {} end
        local rows = math.clamp(Config.GridRows or 2, 1, 10)
        local cols = math.clamp(Config.GridCols or 3, 1, 10)
        local target = math.clamp(Config.TargetPlantCount or 6, 1, rows * cols)
        local usableX = ground.Size.X * 0.7; local usableZ = ground.Size.Z * 0.7
        local spacingX = cols > 1 and (usableX / (cols - 1)) or 8
        local spacingZ = rows > 1 and (usableZ / (rows - 1)) or 8
        spacingX = math.clamp(spacingX, 4, 20); spacingZ = math.clamp(spacingZ, 4, 20)
        local raw = {}
        local totalX = (cols - 1) * spacingX; local totalZ = (rows - 1) * spacingZ
        for r = 0, rows - 1 do
            for c = 0, cols - 1 do
                local lx = -totalX / 2 + c * spacingX
                local lz = -totalZ / 2 + r * spacingZ
                local ly = ground.Size.Y / 2 + 0.1
                table.insert(raw, ground.CFrame:PointToWorldSpace(Vector3.new(lx, ly, lz)))
            end
        end
        if not Config.UseRaycastSnap then
            while #raw > target do table.remove(raw) end
            return raw
        end
        local positions = {}
        local rayParams = RaycastParams.new()
        rayParams.FilterType = Enum.RaycastFilterType.Include
        rayParams.FilterDescendantsInstances = {ground}; rayParams.IgnoreWater = true
        for _, pos in ipairs(raw) do
            if #positions >= target then break end
            local origin = pos + Vector3.new(0, 10, 0)
            local result = workspace:Raycast(origin, Vector3.new(0, -20, 0), rayParams)
            if result and result.Instance == ground then
                table.insert(positions, result.Position)
            else table.insert(positions, pos) end
        end
        while #positions > target do table.remove(positions) end
        return positions
    end

    function calcPositions6(ground)
        if Config.UseCustomPositions and #Config.CustomPositions > 0 then return Config.CustomPositions end
        return calcGridPositions(ground)
    end

    -- ═══════════════════════════════════════════════════════════════════════════
    -- ★ FREE ZONE: ដាំក្នុងតំបន់តូចជាង Field (72%) · មិនដាំទីតាំងដដែល
    --   (ទុកក្នុង S.FZ ដើម្បីកុំឲ្យលើសកំណត់ local variable របស់ Lua)
    -- ═══════════════════════════════════════════════════════════════════════════
    S.FZ = {Used = {}, Parts = {}, Rng = Random.new()}
    function S.FZ.has() return Config.FreeZoneA ~= nil and Config.FreeZoneB ~= nil end
    function S.FZ.clearVisual()
        for _, p in ipairs(S.FZ.Parts) do if p and p.Parent then p:Destroy() end end
        S.FZ.Parts = {}
    end
    function S.FZ.refreshVisual()
        S.FZ.clearVisual()
        if not Config.ShowFreeZone then return end
        -- Resolve the selected field first; refresh must never draw from stale A/B points.
        local ground = S.FZ.getGround and S.FZ.getGround() or nil
        if Config.UseFreeZone and ground then
            S.FZ.syncToSelectedField()
            ground = S.FZ.getGround()
        end
        if not ground or not ground.Parent or not ground:IsA("BasePart") then return end
        local green = Color3.fromRGB(0, 255, 45)
        local darkGreen = Color3.fromRGB(0, 85, 20)
        -- Render the exact same bounds used by the planting position generator.
        local minX,maxX,minZ,maxZ = S.FZ.getLocalBounds(ground)
        if not minX then return end
        local y = ground.Size.Y / 2 + 0.22
        local cf = ground.CFrame
        local localCorners = {Vector3.new(minX,y,minZ),Vector3.new(maxX,y,minZ),Vector3.new(maxX,y,maxZ),Vector3.new(minX,y,maxZ)}
        local corners = {}
        for i,v in ipairs(localCorners) do corners[i] = cf:PointToWorldSpace(v) end
        local function addPart(size, cframe, transparency, material, color)
            local part = Instance.new("Part")
            part.Name = "MEGA_FreeZone_Visual"; part.Size = size; part.CFrame = cframe
            part.Anchored = true; part.CanCollide = false; part.CanQuery = false; part.CanTouch = false
            part.CastShadow = false; part.Material = material or Enum.Material.Neon
            part.Color = color or green; part.Transparency = transparency or 0.05
            part.Parent = workspace; table.insert(S.FZ.Parts, part); return part
        end
        -- Transparent fill over the valid planting surface.
        addPart(Vector3.new(maxX-minX,0.10,maxZ-minZ), cf*CFrame.new((minX+maxX)/2,y-0.08,(minZ+maxZ)/2), 0.88, Enum.Material.Neon, green)
        -- Four bright perimeter rails; use a consistent local Z length axis.
        for i=1,4 do
            local a,b = corners[i],corners[(i%4)+1]
            local delta=b-a; local mid=(a+b)/2
            addPart(Vector3.new(0.58,0.42,delta.Magnitude+0.12), CFrame.lookAt(mid,b), 0.01, Enum.Material.Neon, green)
        end
        -- Corner beacons and labels.
        for i,pos in ipairs(corners) do
            local beacon=addPart(Vector3.new(0.95,2.6,0.95),CFrame.new(pos+Vector3.new(0,1.25,0)),0.01,Enum.Material.Neon,green)
            local light=Instance.new("PointLight"); light.Color=green; light.Brightness=2.5; light.Range=13; light.Parent=beacon
            local bb=Instance.new("BillboardGui"); bb.Size=UDim2.new(0,150,0,42); bb.StudsOffset=Vector3.new(0,2.2,0); bb.AlwaysOnTop=true; bb.MaxDistance=1000; bb.Parent=beacon
            local label=Instance.new("TextLabel"); label.Size=UDim2.fromScale(1,1); label.BackgroundColor3=darkGreen; label.BackgroundTransparency=0.08
            label.BorderSizePixel=0; label.Text=(i==1 and "FREE ZONE • FIELD ONLY" or ("ZONE CORNER "..i))
            label.TextColor3=Color3.new(1,1,1); label.TextStrokeTransparency=0.25; label.TextScaled=true; label.Font=Enum.Font.GothamBold; label.Parent=bb
            local cr=Instance.new("UICorner"); cr.CornerRadius=UDim.new(0,8); cr.Parent=label
        end
        -- Large title floating above the center of the field.
        local center=cf:PointToWorldSpace(Vector3.new(0,y+2.0,0))
        local anchor=addPart(Vector3.new(0.2,0.2,0.2),CFrame.new(center),1,Enum.Material.SmoothPlastic,green)
        local gui=Instance.new("BillboardGui"); gui.Size=UDim2.new(0,280,0,66); gui.AlwaysOnTop=true; gui.MaxDistance=1200; gui.StudsOffset=Vector3.new(0,0.4,0); gui.Parent=anchor
        local title=Instance.new("TextLabel"); title.Size=UDim2.fromScale(1,1); title.BackgroundColor3=darkGreen; title.BackgroundTransparency=0.05
        title.BorderSizePixel=0; title.Text="✓ FREE ZONE  |  FIELD ONLY"; title.TextColor3=Color3.new(1,1,1)
        title.TextStrokeTransparency=0.2; title.TextScaled=true; title.Font=Enum.Font.GothamBlack; title.Parent=gui
        local tc=Instance.new("UICorner"); tc.CornerRadius=UDim.new(0,10); tc.Parent=title
    end
    S.FZ.UsedT = {}
    function S.FZ.remember(pos)
        table.insert(S.FZ.Used, pos); table.insert(S.FZ.UsedT, os.clock())
        local cap = Config.FreeZoneMemory or 80
        while #S.FZ.Used > cap do table.remove(S.FZ.Used, 1); table.remove(S.FZ.UsedT, 1) end
    end
    function S.FZ.forget()
        local n = #S.FZ.Used; S.FZ.Used = {}; S.FZ.UsedT = {}; return n
    end
    -- ★ v13 FIX: ដកទីតាំងដែលបានច្រូតរួច (គ្មាន plant នៅទីនោះទៀត) ចេញពី memory
    -- ពីមុន memory នៅតែរាប់ជា "plant" → count ≥ need → មិនដាំទៀត ហើយរកទីតាំងទំនេរមិនបាន
    function S.FZ.prune(force)
        local now = os.clock()
        if not force and now - (S.FZ.LastPrune or 0) < 0.4 then return end
        S.FZ.LastPrune = now
        local folder = workspace:FindFirstChild("GrowaPlantPlants")
        if not folder then return end
        local pivots = {}
        for _, pl in ipairs(folder:GetChildren()) do
            if pl:IsA("Model") then
                local ok, pv = pcall(function() return pl:GetPivot().Position end)
                if ok and pv then pivots[#pivots+1] = pv end
            end
        end
        for i = #S.FZ.Used, 1, -1 do
            local u = S.FZ.Used[i]
            if now - (S.FZ.UsedT[i] or 0) > 8 then -- ទុកពេល plant replicate មុន
                local alive = false
                for _, pv in ipairs(pivots) do
                    if (Vector3.new(pv.X,0,pv.Z) - Vector3.new(u.X,0,u.Z)).Magnitude < 3.5 then alive = true; break end
                end
                if not alive then table.remove(S.FZ.Used, i); table.remove(S.FZ.UsedT, i) end
            end
        end
    end
    -- Check occupancy only on the selected field. Plants on neighbouring plots
    -- and remembered points from another field must not block this Free Zone.
    function S.FZ.tooClose(pos, spacing, chosen, ground)
        ground = ground or S.FZ.getGround()
        local function onThisGround(p)
            if not ground or not p then return false end
            local lp = ground.CFrame:PointToObjectSpace(p)
            return math.abs(lp.X) <= ground.Size.X/2 + 1.5
                and math.abs(lp.Z) <= ground.Size.Z/2 + 1.5
                and math.abs(lp.Y) <= 20
        end
        local function close(a, b)
            return (Vector3.new(a.X, 0, a.Z) - Vector3.new(b.X, 0, b.Z)).Magnitude < spacing
        end
        local folder = workspace:FindFirstChild("GrowaPlantPlants")
        if folder and ground then
            for _, pl in ipairs(folder:GetChildren()) do
                if pl:IsA("Model") then
                    local ok, pv = pcall(function() return pl:GetPivot().Position end)
                    if ok and pv and onThisGround(pv) and close(pv, pos) then return true end
                end
            end
        end
        for _, u in ipairs(S.FZ.Used) do
            if onThisGround(u) and close(u, pos) then return true end
        end
        for _, u in ipairs(chosen or {}) do
            if close(u, pos) then return true end
        end
        return false
    end
    -- ★ FREE ZONE BOUNDS: ចាក់សោតំបន់ទៅ Ground របស់ Field ដែលបានជ្រើសប៉ុណ្ណោះ
    -- មិនអនុញ្ញាតឱ្យ raycast ទៅដីខ្សាច់/ផ្លូវ/FakeWater ឬ Field ផ្សេងទៀតទេ។
    function S.FZ.getGround()
        local g = getFieldGround(Config.SelectedField)
        if g and g:IsA("BasePart") then return g end
        return nil
    end
    -- Shared local-space bounds: custom A/B or centered percentage. Visual and planting use exactly the same rectangle.
    function S.FZ.getLocalBounds(ground)
        ground = ground or S.FZ.getGround()
        if not ground then return nil end
        local halfX, halfZ
        if Config.FreeZoneCustom and Config.FreeZoneA and Config.FreeZoneB then
            local a = ground.CFrame:PointToObjectSpace(Config.FreeZoneA)
            local b = ground.CFrame:PointToObjectSpace(Config.FreeZoneB)
            local minX, maxX = math.min(a.X,b.X), math.max(a.X,b.X)
            local minZ, maxZ = math.min(a.Z,b.Z), math.max(a.Z,b.Z)
            local edgeX, edgeZ = ground.Size.X/2-1, ground.Size.Z/2-1
            minX, maxX = math.clamp(minX,-edgeX,edgeX), math.clamp(maxX,-edgeX,edgeX)
            minZ, maxZ = math.clamp(minZ,-edgeZ,edgeZ), math.clamp(maxZ,-edgeZ,edgeZ)
            if maxX-minX < 4 or maxZ-minZ < 4 then return nil end
            return minX,maxX,minZ,maxZ
        end
        local scale = math.clamp(tonumber(Config.FreeZoneScale) or 0.72, 0.30, 1.00)
        halfX = math.max(1, ground.Size.X*scale/2-1)
        halfZ = math.max(1, ground.Size.Z*scale/2-1)
        return -halfX,halfX,-halfZ,halfZ
    end
    -- Strictly validate every target against the exact selected Free Zone rectangle.
    function S.FZ.isInside(pos, ground, extraMargin)
        ground = ground or S.FZ.getGround()
        if not pos or not ground or not ground.Parent then return false end
        local minX,maxX,minZ,maxZ = S.FZ.getLocalBounds(ground)
        if not minX then return false end
        local lp = ground.CFrame:PointToObjectSpace(pos)
        local margin = tonumber(extraMargin) or 0.25
        return lp.X >= minX + margin and lp.X <= maxX - margin
            and lp.Z >= minZ + margin and lp.Z <= maxZ - margin
            and math.abs(lp.Y - ground.Size.Y/2) <= 3
    end
    -- Count only this selected field; plants on another field must not stop this field's planting cycle.
    end -- ★ v8: end scope block
    local getSelectedFieldPlantCount, refreshCustomSpotVisuals, addCustomPosition, removeLastCustomPosition, clearCustomPositions, copyGridToCustom, clearPlantMarkers, showPlantMarkers, refreshPlantMarkers, showItemVisual
    local hideItemVisual, useItem, checkConsume
    do -- ★ v8: scope block (កាត់បន្ថយ local ក្រោម 200)
    local function getMyPlantsInSelectedField()
        local result = {}
        local ground = S.FZ.getGround()
        if not ground then return result end
        local folder = workspace:FindFirstChild("GrowaPlantPlants")
        if not folder then return result end
        for _, plant in ipairs(getMyPlants()) do
            local ok, pos = pcall(function() return plant:GetPivot().Position end)
            if ok and pos then
                local localPos = ground.CFrame:PointToObjectSpace(pos)
                if math.abs(localPos.X) <= ground.Size.X/2 + 2
                    and math.abs(localPos.Z) <= ground.Size.Z/2 + 2
                    and math.abs(localPos.Y) <= 20 then
                    table.insert(result, plant)
                end
            end
        end
        -- Some game versions do not expose plant ownership attributes.
        -- Count positions confirmed by this script as a fallback, but only inside this Ground.
        pcall(S.FZ.prune) -- ★ v13: ដកទីតាំងដែលច្រូតរួចចេញ
        local tracked = {}
        for _, usedPos in ipairs(S.FZ.Used) do
            local lp = ground.CFrame:PointToObjectSpace(usedPos)
            if math.abs(lp.X) <= ground.Size.X * 0.36
                and math.abs(lp.Z) <= ground.Size.Z * 0.36
                and math.abs(lp.Y) <= 20 then
                local duplicate = false
                for _, existing in ipairs(result) do
                    local ok, ep = pcall(function() return existing:GetPivot().Position end)
                    if ok and ep and (ep - usedPos).Magnitude < 4 then duplicate = true; break end
                end
                if not duplicate then table.insert(tracked, usedPos) end
            end
        end
        return result, #tracked
    end
    function getSelectedFieldPlantCount()
        local actual, tracked = getMyPlantsInSelectedField()
        return #actual + (tracked or 0)
    end
    function S.FZ.syncToSelectedField()
        local g = S.FZ.getGround()
        if not g then return false end
        if not Config.FreeZoneCustom then
            local mnX,mxX,mnZ,mxZ = S.FZ.getLocalBounds(g)
            if not mnX then return false end
            Config.FreeZoneA = g.CFrame:PointToWorldSpace(Vector3.new(mnX,g.Size.Y/2,mnZ))
            Config.FreeZoneB = g.CFrame:PointToWorldSpace(Vector3.new(mxX,g.Size.Y/2,mxZ))
        end
        return true
    end
    function S.FZ.groundAtLocal(lx, lz, ground)
        if not ground or not ground.Parent then return nil end
        local margin = 2 -- ទុកចន្លោះពីគែម Field 2 studs
        local halfX = ground.Size.X/2 - margin
        local halfZ = ground.Size.Z/2 - margin
        if halfX <= 0 or halfZ <= 0 then return nil end
        if math.abs(lx) > halfX or math.abs(lz) > halfZ then return nil end
        local world = ground.CFrame:PointToWorldSpace(Vector3.new(lx, ground.Size.Y/2 + 0.15, lz))
        return world, ground
    end
    -- Generate evenly distributed points inside the exact selected Free Zone.
    -- Adaptive margins/spacing keep small plots from incorrectly returning zero spots.
    function S.FZ.generateRaw(count)
        local positions, grounds = {}, {}
        count = math.max(0, math.floor(tonumber(count) or 0))
        if count <= 0 then return positions, grounds end
        local ground = S.FZ.getGround()
        if not ground or not ground.Parent then return positions, grounds end
        S.FZ.syncToSelectedField()
        local minX,maxX,minZ,maxZ = S.FZ.getLocalBounds(ground)
        if not minX then return positions, grounds end

        local rawW, rawD = maxX-minX, maxZ-minZ
        local marginX = math.min(1.0, rawW*0.08)
        local marginZ = math.min(1.0, rawD*0.08)
        minX,maxX = minX+marginX,maxX-marginX
        minZ,maxZ = minZ+marginZ,maxZ-marginZ
        local width, depth = maxX-minX, maxZ-minZ
        if width < 1.5 or depth < 1.5 then return positions, grounds end

        local aspect = width / math.max(depth, 0.01)
        local cols = math.max(1, math.ceil(math.sqrt(count * aspect)))
        local rows = math.max(1, math.ceil(count / cols))
        local cellX, cellZ = width/cols, depth/rows
        local requestedSpacing = math.clamp(tonumber(Config.FreeZoneSpacing) or 4, 2, 20)
        local minSpacing = math.max(1.6, math.min(requestedSpacing, math.min(cellX,cellZ)*0.78))
        local candidates = {}
        -- ★ v13 FIX: ចៃដន្យពេញ Zone (មិនមែន grid តែ `count` ក្រឡាទៀត) ដើម្បីរកទីតាំងទំនេរបានជានិច្ច
        local attempts = math.max(150, count * 80)
        for _ = 1, attempts do
            local lx = S.FZ.Rng:NextNumber(minX+0.15, maxX-0.15)
            local lz = S.FZ.Rng:NextNumber(minZ+0.15, maxZ-0.15)
            local world = ground.CFrame:PointToWorldSpace(Vector3.new(lx, ground.Size.Y/2+0.18, lz))
            if S.FZ.isInside(world, ground, 0.10) then table.insert(candidates, world) end
        end
        for _, world in ipairs(candidates) do
            if #positions >= count then break end
            if not S.FZ.tooClose(world, minSpacing, positions, ground) then
                table.insert(positions, world)
                table.insert(grounds, ground)
            end
        end
        -- ★ v13: បើនៅតែគ្មាន → លុប memory ចាស់ (plant ពិតនៅតែត្រូវចៀស) ហើយសាកម្តងទៀត
        if #positions == 0 and not S.FZ._retry and #S.FZ.Used > 0 then
            S.FZ._retry = true
            S.FZ.forget()
            local p2, g2 = S.FZ.generateRaw(count)
            S.FZ._retry = nil
            return p2, g2
        end
        return positions, grounds
    end
    -- ★ v14: រកទីតាំងដាំថ្មីទុកជាមុន "មុនច្រូត" (ចៀស plant ដែលកំពុងមាន) ហើយប្រើវាពេលដាំវិញ
    S.FZ.Reserved, S.FZ.ReservedG = {}, {}
    function S.FZ.reserveNext(count)
        if not (Config.UseFreeZone and S.FZ.has()) then return 0 end
        S.FZ.Reserved, S.FZ.ReservedG = {}, {}
        count = math.max(1, tonumber(count) or 6)
        local ground = S.FZ.getGround()
        -- ★ v15: ទីតាំងចាស់ (plant ដែលនឹងច្រូត) ក្នុង Zone → អាចដាំត្រង់ចាស់វិញខ្លះ
        local old = {}
        local folder = workspace:FindFirstChild("GrowaPlantPlants")
        if folder and ground then
            for _, pl in ipairs(folder:GetChildren()) do
                if pl:IsA("Model") then
                    local ok, pv = pcall(function() return pl:GetPivot().Position end)
                    if ok and pv and S.FZ.isInside(pv, ground, 0.10) then old[#old+1] = pv end
                end
            end
        end
        for i = #old, 2, -1 do local j = S.FZ.Rng:NextInteger(1, i); old[i], old[j] = old[j], old[i] end
        local pct = math.clamp(tonumber(Config.FreeZoneNewPct) or 50, 0, 100) / 100
        local nNew = math.floor(count * pct + 0.5)
        local nOld = math.min(count - nNew, #old)
        nNew = count - nOld
        local pos, gr = {}, {}
        if nNew > 0 then pos, gr = S.FZ.generateRaw(nNew) end
        for i = 1, nOld do pos[#pos+1] = old[i]; gr[#gr+1] = ground end
        -- លាយលំដាប់ឲ្យចៃដន្យ
        for i = #pos, 2, -1 do
            local j = S.FZ.Rng:NextInteger(1, i)
            pos[i], pos[j] = pos[j], pos[i]; gr[i], gr[j] = gr[j], gr[i]
        end
        S.FZ.Reserved, S.FZ.ReservedG = pos, gr
        if #pos > 0 then Notify("Zone", "📍", ("ថ្មី %d + ចាស់ %d មុនច្រូត"):format(#pos - nOld, nOld), 3) end
        return #pos
    end
    function S.FZ.generate(count)
        local positions, grounds = {}, {}
        count = math.max(0, math.floor(tonumber(count) or 0))
        if count <= 0 then return positions, grounds end
        local ground = S.FZ.getGround()
        local R, RG = S.FZ.Reserved or {}, S.FZ.ReservedG or {}
        S.FZ.Reserved, S.FZ.ReservedG = {}, {}
        if ground then
            for i, p in ipairs(R) do
                if #positions >= count then break end
                if S.FZ.isInside(p, ground, 0.10) and not S.FZ.tooClose(p, 2.0, positions, ground) then
                    table.insert(positions, p); table.insert(grounds, RG[i] or ground)
                end
            end
        end
        if #positions < count then
            local p2, g2 = S.FZ.generateRaw(count - #positions)
            for i, p in ipairs(p2) do
                local ok = true
                for _, q in ipairs(positions) do
                    if (Vector3.new(p.X,0,p.Z) - Vector3.new(q.X,0,q.Z)).Magnitude < 2.5 then ok = false; break end
                end
                if ok then table.insert(positions, p); table.insert(grounds, g2[i]) end
            end
        end
        return positions, grounds
    end
    _G.MEGA_FZClear = S.FZ.clearVisual
    if Config.UseFreeZone and not S.FZ.has() then S.FZ.syncToSelectedField() end


    -- ═══════════════════════════════════════════════════════════════════════════
    -- CUSTOM POSITIONS
    -- ═══════════════════════════════════════════════════════════════════════════
    local function clearCustomSpotVisuals()
        for _, p in ipairs(S.CustomSpotParts) do if p and p.Parent then p:Destroy() end end
        S.CustomSpotParts = {}
    end
    _G.MEGA_ClearCustomSpotVisuals = clearCustomSpotVisuals

    function refreshCustomSpotVisuals()
        clearCustomSpotVisuals()
        if not Config.ShowCustomSpots then return end
        if #Config.CustomPositions == 0 then return end
        for i, pos in ipairs(Config.CustomPositions) do
            local isActive = Config.UseCustomPositions
            local mainColor = isActive and Color3.fromRGB(255, 200, 50) or Color3.fromRGB(150, 150, 150)
            local pole = Instance.new("Part")
            pole.Size = Vector3.new(0.4, 6, 0.4); pole.Position = pos + Vector3.new(0, 3, 0)
            pole.Anchored = true; pole.CanCollide = false; pole.CanQuery = false; pole.CanTouch = false
            pole.Material = Enum.Material.Neon; pole.Color = mainColor; pole.Transparency = 0.35
            pole.Parent = workspace; table.insert(S.CustomSpotParts, pole)
            local ring = Instance.new("Part")
            ring.Shape = Enum.PartType.Cylinder; ring.Size = Vector3.new(0.3, 4, 4)
            ring.CFrame = CFrame.new(pos + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90))
            ring.Anchored = true; ring.CanCollide = false; ring.CanQuery = false; ring.CanTouch = false
            ring.Material = Enum.Material.Neon; ring.Color = mainColor; ring.Transparency = 0.2
            ring.Parent = workspace; table.insert(S.CustomSpotParts, ring)
            local bg = Instance.new("BillboardGui")
            bg.Size = UDim2.new(0, 90, 0, 35); bg.StudsOffset = Vector3.new(0, 4, 0)
            bg.AlwaysOnTop = true; bg.Parent = pole
            local lbl = Instance.new("TextLabel")
            lbl.Size = UDim2.new(1, 0, 1, 0); lbl.BackgroundTransparency = 0.3
            lbl.BackgroundColor3 = Color3.fromRGB(0, 0, 0); lbl.TextColor3 = mainColor
            lbl.Text = string.format("📍 #%d %s", i, isActive and "" or "(off)")
            lbl.TextScaled = true; lbl.Font = Enum.Font.GothamBold; lbl.Parent = bg
            Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 6)
        end
    end
    _G.MEGA_RefreshCustomSpots = refreshCustomSpotVisuals

    function addCustomPosition()
        local pos = GetPosition()
        if not pos then Notify("Custom", "❌", "គ្មានទីតាំង", 3); return end
        local rayParams = RaycastParams.new()
        rayParams.FilterType = Enum.RaycastFilterType.Exclude
        local char = GetCharacter()
        if char then rayParams.FilterDescendantsInstances = {char} end
        rayParams.IgnoreWater = true
        local result = workspace:Raycast(pos + Vector3.new(0, 10, 0), Vector3.new(0, -30, 0), rayParams)
        local finalPos = (result and result.Position or pos)
        for _, existing in ipairs(Config.CustomPositions) do
            if (existing - finalPos).Magnitude < 3 then Notify("Custom", "⚠️", "មានរួច", 3); return end
        end
        table.insert(Config.CustomPositions, finalPos)
        saveAll(); refreshCustomSpotVisuals()
        Notify("Custom", "➕", string.format("#%d", #Config.CustomPositions), 3)
    end
    _G.MEGA_AddCustomPosition = addCustomPosition

    function removeLastCustomPosition()
        if #Config.CustomPositions == 0 then Notify("Custom", "⚠️", "គ្មាន", 2); return end
        table.remove(Config.CustomPositions)
        saveAll(); refreshCustomSpotVisuals()
        Notify("Custom", "➖", string.format("លុប #%d", #Config.CustomPositions + 1), 3)
    end
    _G.MEGA_RemoveLastCustomPosition = removeLastCustomPosition

    function clearCustomPositions()
        if #Config.CustomPositions == 0 then Notify("Custom", "⚠️", "គ្មាន", 2); return end
        local count = #Config.CustomPositions
        Config.CustomPositions = {}
        saveAll(); refreshCustomSpotVisuals()
        Notify("Custom", "🗑️", "លុប " .. count, 3)
    end
    _G.MEGA_ClearCustomPositions = clearCustomPositions

    function copyGridToCustom()
        local g = getFieldGround(Config.SelectedField)
        if not g then Notify("Custom", "❌", "Field", 3); return end
        local positions = calcGridPositions(g)
        if #positions == 0 then Notify("Custom", "⚠️", "គ្មាន", 3); return end
        Config.CustomPositions = positions; Config.UseCustomPositions = true
        saveAll(); refreshCustomSpotVisuals()
        Notify("Custom", "📋", "Copy " .. #positions, 4)
    end
    _G.MEGA_CopyGridToCustom = copyGridToCustom

    -- ═══════════════════════════════════════════════════════════════════════════
    -- PLANT MARKERS
    -- ═══════════════════════════════════════════════════════════════════════════
    function clearPlantMarkers()
        if S.PlantMarkerFolder and S.PlantMarkerFolder.Parent then S.PlantMarkerFolder:Destroy() end
        S.PlantMarkerFolder = nil; S.PlantMarkers = {}
    end
    _G.MEGA_ClearPlantMarkers = clearPlantMarkers

    function showPlantMarkers()
        clearPlantMarkers()
        local g = getFieldGround(Config.SelectedField)
        if not g and not Config.UseCustomPositions then Notify("Markers", "❌", "Field", 3); return end
        local positions = calcPositions6(g)
        if #positions == 0 then Notify("Markers", "⚠️", "គ្មាន", 3); return end
        local folder = Instance.new("Folder"); folder.Parent = workspace
        S.PlantMarkerFolder = folder
        local myPlants = getMyPlants()
        for i, pos in ipairs(positions) do
            local hasPlant = false
            for _, plant in ipairs(myPlants) do
                if (plant:GetPivot().Position - pos).Magnitude < 3 then hasPlant = true; break end
            end
            local ring = Instance.new("Part")
            ring.Shape = Enum.PartType.Cylinder; ring.Size = Vector3.new(0.3, 4, 4)
            ring.CFrame = CFrame.new(pos + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90))
            ring.Anchored = true; ring.CanCollide = false; ring.CanQuery = false; ring.CanTouch = false
            ring.Material = Enum.Material.Neon
            ring.Color = hasPlant and Color3.fromRGB(60, 255, 60) or Color3.fromRGB(255, 100, 100)
            ring.Transparency = 0.2; ring.Parent = folder
            local pole = Instance.new("Part")
            pole.Size = Vector3.new(0.3, 6, 0.3); pole.Position = pos + Vector3.new(0, 3, 0)
            pole.Anchored = true; pole.CanCollide = false; pole.CanQuery = false; pole.CanTouch = false
            pole.Material = Enum.Material.Neon; pole.Color = ring.Color; pole.Transparency = 0.5; pole.Parent = folder
            local bg = Instance.new("BillboardGui")
            bg.Size = UDim2.new(0, 80, 0, 35); bg.StudsOffset = Vector3.new(0, 6, 0)
            bg.AlwaysOnTop = true; bg.Parent = pole
            local lbl = Instance.new("TextLabel")
            lbl.Size = UDim2.new(1, 0, 1, 0); lbl.BackgroundTransparency = 0.4
            lbl.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
            lbl.TextColor3 = hasPlant and Color3.fromRGB(100, 255, 100) or Color3.fromRGB(255, 150, 150)
            lbl.Text = string.format("#%d %s", i, hasPlant and "🌱" or "⭕")
            lbl.TextScaled = true; lbl.Font = Enum.Font.GothamBold; lbl.Parent = bg
            Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 6)
            table.insert(S.PlantMarkers, {ring = ring, pole = pole, billboard = bg, index = i, hasPlant = hasPlant})
        end
        Notify("Markers", "🌱", #positions .. " spots", 4)
    end
    _G.MEGA_ShowPlantMarkers = showPlantMarkers

    function refreshPlantMarkers()
        if not S.PlantMarkerFolder or not S.PlantMarkerFolder.Parent then return end
        if #S.PlantMarkers == 0 then return end
        local myPlants = getMyPlants()
        local g = getFieldGround(Config.SelectedField)
        if not g and not Config.UseCustomPositions then return end
        local positions = calcPositions6(g)
        for _, m in ipairs(S.PlantMarkers) do
            local pos = positions[m.index]
            if pos then
                local hasPlant = false
                for _, plant in ipairs(myPlants) do
                    if (plant:GetPivot().Position - pos).Magnitude < 3 then hasPlant = true; break end
                end
                if m.hasPlant ~= hasPlant then
                    m.hasPlant = hasPlant
                    local color = hasPlant and Color3.fromRGB(60, 255, 60) or Color3.fromRGB(255, 100, 100)
                    if m.ring and m.ring.Parent then m.ring.Color = color end
                    if m.pole and m.pole.Parent then m.pole.Color = color end
                    local bgLbl = m.billboard and m.billboard:FindFirstChildOfClass("TextLabel")
                    if bgLbl then
                        bgLbl.TextColor3 = hasPlant and Color3.fromRGB(100, 255, 100) or Color3.fromRGB(255, 150, 150)
                        bgLbl.Text = string.format("#%d %s", m.index, hasPlant and "🌱" or "⭕")
                    end
                end
            end
        end
    end

    -- ═══════════════════════════════════════════════════════════════════════════
    -- FOOD & DRINK
    -- ═══════════════════════════════════════════════════════════════════════════
    function showItemVisual(itemName)
        if not itemName or not InventoryVisual then return false end
        local data = ItemVisualData[itemName]; if not data then return false end
        local success = false
        if HAS_FIRESIGNAL then
            success = pcall(function()
                firesignal(InventoryVisual.OnClientEvent, "Show", itemName, data.AssetId, data.A, data.B, data.C)
            end)
        end
        if not success then
            success = pcall(function()
                InventoryVisual:FireServer("Show", itemName, data.AssetId, data.A, data.B, data.C)
            end)
        end
        return success
    end

    function hideItemVisual(itemName)
        if not itemName or not InventoryVisual then return false end
        local success = false
        if HAS_FIRESIGNAL then
            success = pcall(function() firesignal(InventoryVisual.OnClientEvent, "Hide", itemName) end)
        end
        if not success then
            success = pcall(function() InventoryVisual:FireServer("Hide", itemName) end)
        end
        return success
    end

    function useItem(itemName)
        if not itemName then return false, "No item name" end
        if S.Consuming then return false, "Already consuming" end
        if not InventoryUse then return false, "InventoryUse not found" end
        local char = GetCharacter(); if not char then return false, "No character" end
        local hum = GetRawHumanoid()
        if not hum or hum.Health <= 0 then return false, "Dead" end
        S.Consuming = true
        local ok, err = pcall(function()
            unequipCurrent(); task.wait(0.15)
            if Config.ShowVisualOnUse and InventoryVisual then
                showItemVisual(itemName); task.wait(0.25)
            end
            InventoryUse:FireServer(itemName); task.wait(0.8)
            if Config.ShowVisualOnUse and InventoryVisual then hideItemVisual(itemName) end
            task.wait(0.2)
        end)
        S.Consuming = false
        if ok then
            S.UseItemCount = S.UseItemCount + 1; S.LastUseItem = os.clock()
        else
            warn("⚠️ useItem error:", err)
        end
        return ok, err
    end

    -- ★ អានអាហារ/ទឹក ពី Vitals HUD ពេលហ្គេមមិនមាន Attribute
    local function vitalsRead()
        if not (_G.MEGA_Vitals and _G.MEGA_Vitals.Read) then return nil, nil end
        local ok, f, w = pcall(_G.MEGA_Vitals.Read)
        if ok then return f, w end
        return nil, nil
    end

    -- ★ v20: Auto ចុច X (បិទផ្ទាំង Bank/Farmer Market ស្វ័យប្រវត្តិ)
    -- ★ v19: Save All (បន្ថែមការកំណត់ដែលបាត់ · .bak · save ពេល teleport/Stop · default តែពេលមិនទាន់មាន save)
    -- ★ v18: ញ៉ាំ/ផឹក ច្បាស់លាស់
    --   • តម្លៃ ≤ threshold (ឧ. 20%) → ញ៉ាំភ្លាម (រួមទាំង = 20%) · គ្មានការ "ចាំឡើងលើមុន" ទៀតទេ
    --   • បើញ៉ាំហើយនៅ ≤ threshold នៅឡើយ → ញ៉ាំបន្ត (ជាប់គ្នាអតិបរមា 6 ដង) រហូតលើ threshold
    --   • ចន្លោះរវាងការញ៉ាំ 6 វិនាទី (ឲ្យ server ធ្វើបច្ចុប្បន្នភាពតម្លៃ)
    --   • កំពុងរវល់ (ដាំ/ច្រូត): រង់ចាំ លើកលែងតម្លៃ ≤ 5% (ញ៉ាំបន្ទាន់)
    --   • Interval (នាទី) ប្រើតែពេលអានតម្លៃមិនបាន
    function checkConsume()
        if S.Consuming then return end
        if S.WaterHoldStart or S.SandwichHoldStart then return end
        local now = os.clock()
        local failCD = Config.ConsumeFailCooldown or 60
        local minGap = Config.ConsumeMinGap or 6
        local force = Config.ConsumeForceBelow or 5
        local chainMax = Config.ConsumeChainMax or 6
        local kinds = {
            {on = Config.AutoEat, name = "Eat", icon = "🍔", item = Config.EatItemName, thr = Config.EatThreshold or 20,
             mins = Config.EatIntervalMin, try = "LastEat", real = "LastEatReal", fail = "LastEatFail",
             cnt = "EatCount", chain = "EatChain", chainT = "EatChainT", label = "Hunger",
             val = function()
                return LocalPlayer:GetAttribute("Hunger") or LocalPlayer:GetAttribute("hunger")
                    or LocalPlayer:GetAttribute("Food") or (select(1, vitalsRead()))
             end},
            {on = Config.AutoDrink, name = "Drink", icon = "💧", item = Config.DrinkItemName, thr = Config.DrinkThreshold or 20,
             mins = Config.DrinkIntervalMin, try = "LastDrink", real = "LastDrinkReal", fail = "LastDrinkFail",
             cnt = "DrinkCount", chain = "DrinkChain", chainT = "DrinkChainT", label = "Thirst",
             val = function()
                return LocalPlayer:GetAttribute("Thirst") or LocalPlayer:GetAttribute("thirst")
                    or LocalPlayer:GetAttribute("Water") or (select(2, vitalsRead()))
             end},
        }
        for _, k in ipairs(kinds) do
            if k.on and now - (S[k.try] or 0) > minGap then
                local v = tonumber(k.val())
                local should = false
                if v then
                    if v > k.thr then S[k.chain] = 0 end
                    if (S[k.chain] or 0) >= chainMax and now - (S[k.chainT] or 0) >= 60 then S[k.chain] = 0 end
                    if v <= k.thr and (S[k.chain] or 0) < chainMax then should = true end
                else
                    if now - (S[k.real] or 0) >= (k.mins or 30) * 60 then should = true end
                end
                if should and S.IsBusy and not (v and v <= force) then should = false end
                local f = S[k.fail]
                if should and f and f > 0 and now - f < failCD then should = false end
                if should then
                    S[k.try] = now
                    if S.IsBusy then S.IsBusy = false; S.CurrentAction = "IDLE" end
                    if useItem(k.item) then
                        S[k.real] = now; S[k.cnt] = (S[k.cnt] or 0) + 1; S[k.fail] = 0
                        S[k.chain] = (S[k.chain] or 0) + 1
                        if S[k.chain] >= chainMax then S[k.chainT] = now end
                        Notify(k.name, k.icon .. " Auto " .. k.name,
                            string.format("%s %s ≤ %d%% → used %s", k.label, v and (tostring(v) .. "%") or "?", k.thr, tostring(k.item)), 3)
                    else
                        S[k.fail] = now
                        Notify(k.name .. "F", "⚠️ " .. k.name, "No " .. tostring(k.item) .. " — retry in " .. failCD .. "s", 3)
                    end
                end
            end
        end
    end

    end -- ★ v8: end scope block
    local checkEquipHold, DoJump, DoJumpMulti, StartAFKJump, StopAFKJump, DoAFKAction, StartAFKAction, StopAFKAction, sendAntiAFKInput, startAntiAFK
    local findRespawnButton, autoRespawn, lockPosition, unlockPosition, updateLockPosition, doPlant6Raw
    do -- ★ v8: scope block (កាត់បន្ថយ local ក្រោម 200)
    function checkEquipHold()
        local now = os.clock()
        local char = GetCharacter(); if not char then return end
        local hum = GetRawHumanoid()
        if not hum or hum.Health <= 0 then return end
        if S.Consuming or S.IsBusy then return end

        if S.AutoEquipWater then
            if S.WaterHoldStart then
                if now - S.WaterHoldStart >= (Config.WaterHoldDuration or 3) then
                    hideItemVisual(Config.DrinkItemName)
                    S.WaterHoldStart = nil; S.LastEquipWater = now; S.WaterHoldCount = S.WaterHoldCount + 1
                end
            else
                if now - (S.LastEquipWater or 0) >= (Config.WaterHoldInterval or 60) then
                    local canEquip = not Config.HoldOnlyWhenIdle or (not S.IsBusy)
                    if canEquip and showItemVisual(Config.DrinkItemName) then S.WaterHoldStart = now end
                end
            end
        else
            if S.WaterHoldStart then hideItemVisual(Config.DrinkItemName); S.WaterHoldStart = nil end
        end

        if S.AutoEquipSandwich then
            if S.SandwichHoldStart then
                if now - S.SandwichHoldStart >= (Config.SandwichHoldDuration or 3) then
                    hideItemVisual(Config.EatItemName)
                    S.SandwichHoldStart = nil; S.LastEquipSandwich = now; S.SandwichHoldCount = S.SandwichHoldCount + 1
                end
            else
                if now - (S.LastEquipSandwich or 0) >= (Config.SandwichHoldInterval or 60) then
                    local canEquip = not Config.HoldOnlyWhenIdle or (not S.IsBusy)
                    if canEquip and showItemVisual(Config.EatItemName) then S.SandwichHoldStart = now end
                end
            end
        else
            if S.SandwichHoldStart then hideItemVisual(Config.EatItemName); S.SandwichHoldStart = nil end
        end
    end

    -- ═══════════════════════════════════════════════════════════════════════════
    -- AFK SYSTEMS
    -- ═══════════════════════════════════════════════════════════════════════════
    function DoJump()
        local hum = GetRawHumanoid()
        if not hum or hum.Health <= 0 then return false end
        local ok = pcall(function() hum.Jump = true end)
        if ok then S.AFKJumpCount = (S.AFKJumpCount or 0) + 1; S.LastAFKJump = os.clock(); return true end
        return false
    end

    function DoJumpMulti(count)
        count = count or 1
        for i = 1, count do DoJump(); task.wait(0.35) end
    end

    function StartAFKJump()
        if S.AFKJumpRunning then return end
        S.AFKJumpRunning = true
        task.spawn(function()
            while Config.AFKJumpEnabled and S.AFKJumpRunning and Loops.Running do
                local base = math.max(5, Config.AFKJumpInterval or 15)
                local w = base
                if Config.AFKJumpRandom then w = math.max(5, base + math.random(-5, 5)) end
                task.wait(w)
                if Config.AFKJumpEnabled and not S.IsBusy and not S.Consuming and not S.IsShopping then
                    DoJump()
                end
            end
            S.AFKJumpRunning = false
        end)
    end

    function StopAFKJump() S.AFKJumpRunning = false end

    function DoAFKAction()
        local hrp = GetHRP(); local hum = GetRawHumanoid()
        if not hrp or not hum or hum.Health <= 0 then return false end
        local mode = Config.AFKActionMode or "Mouse"
        if mode == "Random" then
            local modes = {"Mouse", "Walk", "Camera"}
            mode = modes[math.random(1, #modes)]
        end
        if mode == "Mouse" then
            pcall(function()
                local vp = workspace.CurrentCamera.ViewportSize
                VirtualInputManager:SendMouseMoveEvent(math.random(50, math.max(51, vp.X - 50)), math.random(50, math.max(51, vp.Y - 50)), game)
            end)
            pcall(function()
                local vp = workspace.CurrentCamera.ViewportSize
                VirtualInputManager:SendMouseButtonEvent(vp.X/2, vp.Y/2, 2, true, game, 1)
                task.wait(0.05)
                VirtualInputManager:SendMouseButtonEvent(vp.X/2, vp.Y/2, 2, false, game, 1)
            end)
        elseif mode == "Walk" then
            local curPos = hrp.Position
            local offset = Vector3.new(math.random(-3, 3), 0, math.random(-3, 3))
            pcall(function() hum:MoveTo(curPos + offset) end)
            task.wait(0.4)
            pcall(function() hum:MoveTo(curPos) end)
            task.wait(0.4)
        elseif mode == "Camera" then
            pcall(function()
                local cam = workspace.CurrentCamera
                if cam then cam.CFrame = cam.CFrame * CFrame.Angles(0, math.rad(math.random(-15, 15)), 0) end
            end)
        end
        S.AFKActionCount = (S.AFKActionCount or 0) + 1
        S.LastAFKAction = os.clock()
        return true
    end

    function StartAFKAction()
        if S.AFKActionRunning then return end
        S.AFKActionRunning = true
        task.spawn(function()
            while Config.AFKActionEnabled and S.AFKActionRunning and Loops.Running do
                local base = math.max(5, Config.AFKActionInterval or 15)
                local w = base
                if Config.AFKActionRandom then w = math.max(5, base + math.random(-5, 5)) end
                task.wait(w)
                if Config.AFKActionEnabled and not S.IsBusy and not S.Consuming and not S.IsShopping then
                    DoAFKAction()
                end
            end
            S.AFKActionRunning = false
        end)
    end

    function StopAFKAction() S.AFKActionRunning = false end

    function sendAntiAFKInput()
        if S.BankPaused then return false end
        pcall(function()
            VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
            task.wait(0.05)
            VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
        end)
        pcall(function()
            local vp = workspace.CurrentCamera.ViewportSize
            VirtualInputManager:SendMouseMoveEvent(math.random(10, vp.X-10), math.random(10, vp.Y-10), game)
        end)
        S.AFKCount = (S.AFKCount or 0) + 1
        S.LastAFK = os.clock()
    end

    function startAntiAFK()
        if S.AFKRunning then return end
        S.AFKRunning = true
        task.spawn(function()
            while Config.AntiAFKEnabled and S.AFKRunning and Loops.Running do
                local base = math.max(20, Config.AntiAFKInterval or 60)
                local w = base
                if Config.AntiAFKRandom then w = math.max(20, base + math.random(-15, 15)) end
                task.wait(w)
                if Config.AntiAFKEnabled then sendAntiAFKInput() end
            end
            S.AFKRunning = false
        end)
    end

    pcall(function()
        conn(LocalPlayer.Idled):Connect(function()
            if Config.AntiAFKEnabled then
                sendAntiAFKInput()
                Notify("AFK", "🛡️ Anti-AFK", "Idle detected", 2)
            end
        end)
    end)

    function findRespawnButton()
        local now = os.clock()
        if S.RespawnButtonCache and now - S.RespawnCacheTime < 3 then
            if S.RespawnButtonCache.Parent then return S.RespawnButtonCache end
        end
        local pg = LocalPlayer:FindFirstChild("PlayerGui"); if not pg then return nil end
        local searchWord = string.lower(Config.RespawnButtonText or "respawn")
        for _, obj in ipairs(pg:GetDescendants()) do
            if obj:IsA("TextButton") or obj:IsA("ImageButton") then
                local txt = obj:IsA("TextButton") and string.lower(obj.Text or "") or string.lower(obj.Name or "")
                if txt:find(searchWord) or txt:find("respawn") or txt:find("spawn") or txt:find("revive") then
                    if obj.Visible and obj.AbsoluteSize.X > 0 then
                        S.RespawnButtonCache = obj; S.RespawnCacheTime = now; return obj
                    end
                end
            end
        end
        return nil
    end

    local function clickButton(btn)
        if not btn then return false end
        local ok = pcall(function() btn.MouseButton1Click:Fire() end)
        if ok then return true end
        local pos = btn.AbsolutePosition + (btn.AbsoluteSize / 2)
        pcall(function()
            VirtualInputManager:SendMouseButtonEvent(pos.X, pos.Y, 0, true, game, 1)
            task.wait(0.1)
            VirtualInputManager:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 1)
        end)
        return true
    end

    -- (hoisted) autoRespawn
    autoRespawn = function()
        if not Config.AutoRespawn then return end
        if os.clock() - S.LastRespawn < 3 then return end
        S.LastRespawn = os.clock(); S.RespawnCount = S.RespawnCount + 1
        task.spawn(function()
            task.wait(Config.RespawnDelay or 2)
            local rr = findRemote("RespawnRemote", 0)
            if rr then
                local okR = pcall(function() rr:FireServer() end)
                if okR then Notify("AR", "🔄 Auto Respawn", "RespawnRemote", 2); return end
            end
            local btn = findRespawnButton()
            if btn then clickButton(btn); Notify("AR", "🔄 Auto Respawn", "Clicked", 2)
            else
                task.wait(1); S.RespawnCacheTime = 0
                local btn2 = findRespawnButton()
                if btn2 then clickButton(btn2); Notify("AR", "🔄", "Retry OK", 2)
                else Notify("ARF", "⚠️ Respawn", "Button not found", 3) end
            end
        end)
    end

    local function hookHumanoidDied(char)
        if not char then return end
        if S.DiedConnection then pcall(function() S.DiedConnection:Disconnect() end); S.DiedConnection = nil end
        local hum = char:WaitForChild("Humanoid", 5)
        if hum then S.DiedConnection = hum.Died:Connect(function() autoRespawn() end) end
    end

    function lockPosition()
        local char = GetCharacter(); if not char then return false, "No character" end
        local hrp = char:FindFirstChild("HumanoidRootPart"); if not hrp then return false, "No HRP" end
        S.LockedCFrame = hrp.CFrame; S.LockedPosition = hrp.Position
        S.LockPosition = true; Config.LockPositionEnabled = true
        if S.LockConnection then S.LockConnection:Disconnect() end
        S.LockConnection = RunService.Heartbeat:Connect(function()
            if not S.LockPosition or not S.LockedPosition then return end
            local c = LocalPlayer.Character; if not c then return end
            local h = c:FindFirstChild("HumanoidRootPart")
            if not h or h.Anchored then return end
            if (h.Position - S.LockedPosition).Magnitude > (Config.LockPositionTolerance or 1.0) then
                pcall(function() h.CFrame = S.LockedCFrame end)
                S.LockResetCount = S.LockResetCount + 1
            end
        end)
        return true
    end

    function unlockPosition()
        S.LockPosition = false; Config.LockPositionEnabled = false
        S.LockedCFrame = nil; S.LockedPosition = nil; S.LockRetryCount = 0
        if S.LockConnection then pcall(function() S.LockConnection:Disconnect() end); S.LockConnection = nil end
        return true
    end

    function updateLockPosition()
        if not S.LockPosition then return false end
        local char = GetCharacter(); if not char then return false end
        local hrp = char:FindFirstChild("HumanoidRootPart"); if not hrp then return false end
        S.LockedCFrame = hrp.CFrame; S.LockedPosition = hrp.Position; return true
    end

    pcall(function()
        conn(Players.PlayerRemoving):Connect(function(plr)
            if plr == LocalPlayer and Config.AutoReconnect and not _G.MEGA_AutoRejoinActive then
                task.wait(2)
                pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer) end)
            end
        end)
    end)

    -- ═══════════════════════════════════════════════════════════════════════════
    -- CHARACTER HOOKS
    -- ═══════════════════════════════════════════════════════════════════════════
    conn(LocalPlayer.CharacterRemoving):Connect(function()
        if S.DiedConnection then pcall(function() S.DiedConnection:Disconnect() end); S.DiedConnection = nil end
    end)

    conn(LocalPlayer.CharacterAdded):Connect(function(char)
        task.wait(1)
        S.Consuming = false
        S.WaterHoldStart = nil; S.SandwichHoldStart = nil
        S.IsBusy = false; S.IsRefilling = false; S.IsCycleRunning = false; S.IsTending = false
        S.IsShopping = false
        S.CurrentAction = "Respawned"
        S.NC = {}
        hookHumanoidDied(char)
        task.spawn(function()
            task.wait(2)
            if S.LockPosition and S.LockedCFrame then
                local hrp = char:WaitForChild("HumanoidRootPart", 5)
                local hum = char:WaitForChild("Humanoid", 5)
                if hrp and hum and hum.Health > 0 then
                    pcall(function() hrp.CFrame = S.LockedCFrame end)
                end
            end
        end)
    end)

    if LocalPlayer.Character then hookHumanoidDied(LocalPlayer.Character) end

    -- ═══════════════════════════════════════════════════════════════════════════
    -- CORE ACTIONS
    -- ═══════════════════════════════════════════════════════════════════════════
    function doPlant6Raw(fromCycle)
        if not fromCycle and S.IsCycleRunning then return false end
        if S.IsBusy then return false end
        if not isJobStarted() then Notify("Plant", "❌", "Start job first!", 3); return false end
        if not PlantAt then Notify("Plant", "❌", "PlantAt missing!", 4); return false end
        local crop = pickCrop()
        if not canUseCrop(crop) then return false end
        if Config.AutoSelectCrop then selectCrop(crop); task.wait(0.3) end
        if Config.AutoBuySeed and getSeedCount(Config.BuyCrop) < (Config.BuyThreshold or 6) then
            if Config.WalkToShop then doBuySeedWithWalk(Config.BuyCrop, Config.BuyAmount or 10, true)
            else S.BuyToTarget(Config.BuyCrop); closeShopUI() end
            task.wait(0.5)
            crop = pickCrop()
        end
        if not hasSeeds(crop) then
            if Config.WalkToShop and Config.AutoBuySeed then
                doBuySeedWithWalk(crop, Config.BuyAmount or 10, true); task.wait(0.5)
                if not hasSeeds(crop) then Notify("Plant", "❌", "ទិញមិនបាន", 4); return false end
            else
                Notify("Plant", "🛒", "គ្រាប់ពូជអស់!", 5); return false
            end
        end
        if not isSeedToolEquipped(GetCharacter()) then
            if not equipSeed(crop) then Notify("Plant", "❌", "No " .. crop .. " seed!", 3); return false end
            task.wait(0.5)
        end
        local g = getFieldGround(Config.SelectedField)
        if Config.UseFreeZone then S.FZ.syncToSelectedField() end
        local freeZone = Config.UseFreeZone and g ~= nil and g:IsA("BasePart")
        if not g and not freeZone then Notify("Plant", "❌", "Field not found!", 3); return false end
        local need = Config.TargetPlantCount or 6
        local positions, grounds
        if freeZone then
            positions, grounds = S.FZ.generate(need - getSelectedFieldPlantCount())
        else
            positions = calcPositions6(g)
        end
        if #positions == 0 then Notify("Plant", "❌", freeZone and "Free Zone: រកទីតាំងទំនេរមិនបាន" or "No positions!", 3); return false end
        S.IsBusy = true; S.CurrentAction = "Planting..."
        local initial = getSelectedFieldPlantCount()
        if initial >= need then S.IsBusy = false; S.CurrentAction = "IDLE"; return true end
        local maxPasses = Config.MaxPlantPasses or 5
        local lastCount = initial
        for pass = 1, maxPasses do
            if not Loops.Running then break end
            if getSelectedFieldPlantCount() >= need then break end
            if freeZone and pass > 1 then
                positions, grounds = S.FZ.generate(need - getSelectedFieldPlantCount())
                if #positions == 0 then break end
            end
            for i, pos in ipairs(positions) do
                if not Loops.Running then break end
                if getSelectedFieldPlantCount() >= need then break end
                local occupied = S.FZ.tooClose(pos, 2.0, {}, (grounds and grounds[i]) or g)
                if occupied then continue end
                if Config.AnySeed and getSeedCount(crop) <= 0 then
                    local alt = pickCrop()
                    if alt ~= crop and getSeedCount(alt) > 0 then
                        crop = alt
                        Notify("Crop", "🎲", "→ " .. crop, 2)
                        unequipCurrent(); task.wait(0.3); equipSeed(crop); task.wait(0.4)
                    end
                end
                if not hasSeeds(crop) then
                    if Config.WalkToShop and Config.AutoBuySeed then
                        doBuySeedWithWalk(crop, Config.BuyAmount or 10, true)
                        if not hasSeeds(crop) then break end
                        if not isSeedToolEquipped(GetCharacter()) then equipSeed(crop); task.wait(0.4) end
                        walkTo(pos, 10); task.wait(0.3)
                    else break end
                end
                -- Never send a plant request for a point outside the selected zone.
                local targetGround = (grounds and grounds[i]) or g
                if freeZone and not S.FZ.isInside(pos, targetGround, 0.35) then
                    Log("Plant skipped: target outside Free Zone")
                    continue
                end
                -- Walk close enough for the server's planting-distance check; do not fire remotely from far away.
                local reached = walkTo(pos, 12, Config.WalkSpeed, 3.0)
                local hrpNow = GetHRP()
                if not reached and (not hrpNow or (hrpNow.Position - pos).Magnitude > 4.5) then
                    Log("Plant skipped: could not reach target")
                    continue
                end
                local success = false
                for retry = 1, Config.MaxPlantRetries do
                    local plantFolder = workspace:FindFirstChild("GrowaPlantPlants")
                    local before = {}
                    if plantFolder then
                        for _, plant in ipairs(plantFolder:GetChildren()) do before[plant] = true end
                    end
                    local ok = pcall(function() PlantAt:FireServer(targetGround, pos) end)
                    if ok then
                        -- Short polling window; verify a newly replicated plant near this exact target.
                        local deadline = os.clock() + 1.8
                        repeat
                            task.wait(0.12)
                            plantFolder = workspace:FindFirstChild("GrowaPlantPlants")
                            if plantFolder then
                                for _, plant in ipairs(plantFolder:GetChildren()) do
                                    if plant:IsA("Model") and not before[plant] then
                                        local okPos, plantPos = pcall(function() return plant:GetPivot().Position end)
                                        if okPos and plantPos and (plantPos - pos).Magnitude < 3.5 then
                                            success = true
                                            break
                                        end
                                    end
                                end
                            end
                        until success or os.clock() >= deadline
                    end
                    if success then break end
                    if retry < Config.MaxPlantRetries then task.wait(0.25) end
                end
                if success then
                    if freeZone then S.FZ.remember(pos) end
                    S.PlantedCount = S.PlantedCount + 1
                    Notify("Plant", "🌱", getSelectedFieldPlantCount() .. "/" .. need, 1)
                end
                hwait(Config.PlantDelay)
            end
            local afterPass = getSelectedFieldPlantCount()
            if afterPass <= lastCount and pass > 1 then break end
            lastCount = afterPass
            if afterPass >= need then break end
            task.wait(1)
        end
        local finalCount = getSelectedFieldPlantCount()
        S.IsBusy = false; S.CurrentAction = "IDLE"; refreshSeedCache()
        if finalCount >= need then Notify("Plant", "✅", string.format("%d/%d", finalCount, need), 4)
        else Notify("Plant", "⚠️", string.format("%d/%d", finalCount, need), 5) end
        return finalCount > 0
    end

    end -- ★ v8: end scope block
    local doPlant6, doHarvest6, refillTo100, doWater, countSellable, inventoryFull, sellReady, doSellCrop, seedsLow, doMarketTrip
    local doSellWithWalk, tendPlantsRaw
    do -- ★ v8: scope block (កាត់បន្ថយ local ក្រោម 200)
    local function doHarvest6Raw(fromCycle)
        if not fromCycle and S.IsCycleRunning then return false end
        if S.IsBusy then return false end
        S.IsBusy = true; S.CurrentAction = "Harvesting..."
        local prompts = getHarvestPrompts()
        if #prompts == 0 then S.IsBusy = false; S.CurrentAction = "IDLE"; return false end
        pcall(S.FZ.reserveNext, Config.TargetPlantCount or 6) -- ★ v14: រកកន្លែងដាំថ្មីមុនច្រូត
        local myPos = GetPosition()
        if myPos then
            table.sort(prompts, function(a, b) return (a.position - myPos).Magnitude < (b.position - myPos).Magnitude end)
        end
        local harvested = 0
        local targetCount = math.min(Config.TargetPlantCount or 6, #prompts)
        for i, e in ipairs(prompts) do
            if i > targetCount then break end
            if not Loops.Running then break end
            if e.plant and e.plant.Parent and e.prompt and e.prompt.Parent and e.prompt.Enabled then
                walkTo(e.position, 15); hwait(Config.HarvestWalkDelay)
                if e.prompt.Parent and e.prompt.Enabled then
                    if triggerPrompt(e.prompt) then
                        harvested = harvested + 1; recordHarvest(e.plant)
                        hwait(Config.HarvestDelay)
                    end
                end
            end
        end
        S.IsBusy = false; S.CurrentAction = "IDLE"
        Notify("Harvest", "✅", string.format("%d/%d", harvested, targetCount), 4)
        return harvested > 0
    end

    local function refillTo100Raw(skipReturn)
        if S.IsRefilling then return false end
        if not hasWateringcan() then Notify("Refill", "❌", "No wateringcan", 3); return false end
        if not getWateringcan() then equipWateringcan(); task.wait(0.4) end
        S.IsRefilling = true; S.CurrentAction = "Going to WateringZone..."
        local returnPos = GetPosition()
        local refills = findRefillPrompts()
        local myPos = GetPosition()
        if myPos and #refills > 1 then
            table.sort(refills, function(a, b) return (a.position - myPos).Magnitude < (b.position - myPos).Magnitude end)
        end
        local targetPos = POSITIONS.WateringZone
        local refillPrompt = nil
        if #refills > 0 then targetPos = refills[1].position; refillPrompt = refills[1].prompt end
        walkTo(targetPos, 30); task.wait(0.5)
        if refillPrompt then triggerPrompt(refillPrompt) end
        if Config.SpoofProgressBar and pbarRemote then
            pcall(function() pbarRemote:FireServer("Show", {Id = "WateringCanRefill", Duration = Config.RefillMaxWait, Title = "Refilling...", Progress = 0}) end)
        end
        local start = os.clock(); local lastPct = 0; local lastShownPct = 0
        S.CurrentAction = "Refilling..."
        while os.clock() - start < Config.RefillMaxWait do
            if not Loops.Running then break end
            task.wait(0.5)
            local pct = getWaterPercent()
            if pct >= lastPct + 10 then lastPct = pct; Notify("Refill", "🚰", pct .. "%", 1) end
            if Config.SpoofProgressBar and pbarRemote and pct >= lastShownPct + 25 then
                lastShownPct = math.floor(pct / 25) * 25
                pcall(function() pbarRemote:FireServer("Show", {Id = "WateringCanRefill", Duration = Config.ProgressBarSmoothDuration, Title = "Refilling " .. pct .. "%...", Progress = pct / 100}) end)
            end
            if pct >= Config.TargetWaterPercent then break end
        end
        if Config.SpoofProgressBar and pbarRemote then
            pcall(function() pbarRemote:FireServer("Hide", {Id = "WateringCanRefill"}) end)
        end
        local finalPct = getWaterPercent()
        S.RefillCount = S.RefillCount + 1
        if finalPct >= Config.TargetWaterPercent then
            S.FullRefillCount = S.FullRefillCount + 1
            Notify("Refill", "✅", "FULL: " .. finalPct .. "%", 3)
        else Notify("Refill", "⚠️", finalPct .. "%", 3) end
        if returnPos and Config.AutoReturn and not skipReturn then
            S.CurrentAction = "Returning..."; walkTo(returnPos, 30); S.ReturnCount = S.ReturnCount + 1
        end
        S.IsRefilling = false; S.CurrentAction = "IDLE"
        return finalPct >= Config.TargetWaterPercent
    end

    local function guarded(name, raw, flag)
        return function(...)
            local res = table.pack(pcall(raw, ...))
            if not res[1] then
                warn("[MEGA] " .. name .. " error:", res[2])
                S[flag] = false; S.CurrentAction = "IDLE"
                return false
            end
            return table.unpack(res, 2, res.n)
        end
    end
    doPlant6 = guarded("doPlant6", doPlant6Raw, "IsBusy")
    doHarvest6 = guarded("doHarvest6", doHarvest6Raw, "IsBusy")
    refillTo100 = guarded("refillTo100", refillTo100Raw, "IsRefilling")

    local function doWaterRaw(fromCycle)
        if not fromCycle and S.IsCycleRunning then return false end
        if S.IsBusy or S.IsRefilling then return false end
        if not hasWateringcan() then return false end
        if not getWateringcan() then equipWateringcan(); task.wait(0.5) end
        S.IsBusy = true; S.CurrentAction = "Watering..."
        local prompts = getWaterPrompts()
        if #prompts == 0 then S.IsBusy = false; S.CurrentAction = "IDLE"; return false end
        local watered = 0; local refilled = false
        for i, e in ipairs(prompts) do
            if not Loops.Running then break end
            if Config.AutoRefill and not refilled and getWaterPercent() < Config.MinWaterPercent then
                if not hasWateringcan() then Notify("Water", "❌", "គ្មានធុង", 2)
                else
                    refillTo100(true)
                    if not getWateringcan() then equipWateringcan(); task.wait(0.4) end
                    S.CurrentAction = "Watering..."
                end
                refilled = true
                prompts = getWaterPrompts()
                if #prompts == 0 then break end
            end
            if e.prompt and e.prompt.Parent and e.prompt.Enabled then
                walkTo(e.position, 12); task.wait(0.3)
                if triggerPrompt(e.prompt) then
                    watered = watered + 1; S.WateredCount = S.WateredCount + 1
                    hwait(Config.WaterDelay)
                end
            end
        end
        S.IsBusy = false; S.CurrentAction = "IDLE"
        if watered > 0 then Notify("Water", "✅", watered, 3) end
        return watered > 0
    end
    doWater = guarded("doWater", doWaterRaw, "IsBusy")

    local function clickMarketTab(label)
        local clicked = false
        pcall(function()
            local gui = LocalPlayer.PlayerGui:FindFirstChild("GrowaPlantJob"); if not gui then return end
            local key = label:upper()
            local nkey = key:gsub("%s", "")
            for _, o in ipairs(gui:GetDescendants()) do
                if (o:IsA("TextButton") or o:IsA("ImageButton")) and o.Visible then
                    local t = o:IsA("TextButton") and (o.Text or ""):upper() or ""
                    local n = o.Name:upper():gsub("[%s_]", "")
                    if t:find(key, 1, true) or n:find(nkey, 1, true) then
                        if HAS_FIRESIGNAL then
                            pcall(function() firesignal(o.MouseButton1Click) end)
                            pcall(function() firesignal(o.Activated) end)
                        end
                        clicked = true; break
                    end
                end
            end
        end)
        return clicked
    end

    -- ★ v13.22: return real (អានបាន), pending (ប៉ាន់ស្មាន crop ដែលអានមិនបាន), unreadable (ចំនួន crop អានមិនបាន)
    function countSellable()
        S.ExpirePending()
        local real, pending, unreadable = 0, 0, 0
        for _, c in ipairs(CROPS) do
            if Config.SellAll or Config.SellCrops[c.name] then
                local n = readCropCount(c.name)
                if n then real = real + n
                else unreadable = unreadable + 1; pending = pending + (S.PendingHarvest[c.name] or 0) end
            end
        end
        return real, pending, unreadable
    end

    -- ★ v13.19: cooldown ពេលលក់បរាជ័យ (កុំដើរទៅផ្សារម្តងហើយម្តងទៀត)

    -- អានបាន 0 ទាំងអស់ តែបានច្រូតគ្រប់ហើយ → ប្រហែលអានខុស → blind sell (ឈប់ក្រោយបរាជ័យ 2 ដង)
    local function needBlindSell(real, unreadable)
        if (S.SellBlindFails or 0) >= 2 then return false end
        if real > 0 or unreadable > 0 then return false end
        return ((S.HarvestedCount or 0) - (S.HarvestBase or 0)) >= math.max((Config.SellAll and 1 or (Config.SellMinCount or 1)), 3)
    end
    -- ★ ហ្គេមផ្ញើ "Harvest inventory full." តាម GrowaPlantRemotes.Notification → ទៅលក់ភ្លាម (មិនរង់ចាំ N)
    do
        -- ★ fix: Notification នៅ ReplicatedStorage.RemoteEvents.GrowaPlantRemotes (ផ្សេងពី folder ដែលមាន Request)
        local notif = GrowaRemotes and GrowaRemotes:FindFirstChild("Notification")
        if not (notif and notif:IsA("RemoteEvent")) then
            notif = nil
            for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
                if d.Name == "Notification" and d:IsA("RemoteEvent") and d.Parent and d.Parent.Name == "GrowaPlantRemotes" then notif = d; break end
            end
        end
        if notif and notif:IsA("RemoteEvent") then
            Log("Inventory-full listener on: " .. notif:GetFullName())
            conn(notif.OnClientEvent):Connect(function(msg)
                if type(msg) ~= "string" then return end
                local m = msg:lower()
                if m:find("inventory", 1, true) and m:find("full", 1, true) then
                    S.InventoryFull = true; S.InventoryFullT = os.clock()
                    Log("Inventory full detected → sell")
                end
            end)
        end
    end
    function inventoryFull()
        if S.InventoryFull and os.clock() - (S.InventoryFullT or 0) > 300 then S.InventoryFull = false end
        return S.InventoryFull == true
    end

    local function sellHasStock()
        if inventoryFull() then return true end
        local real, pending, unreadable = countSellable()
        if real > 0 or pending > 0 or unreadable > 0 then return true end
        return needBlindSell(real, unreadable)
    end

    -- return ready, total, mode ("real" | "estimate" | "cooldown" | "empty" | "not_enough")
    function sellReady()
        local real, pending, unreadable = countSellable()
        if inventoryFull() and Config.AutoSellCrop then return true, math.max(real + pending, 1), "full" end
        local since = ((S.HarvestedCount or 0) - (S.HarvestBase or 0))
        local est = 0
        if unreadable > 0 then est = math.max(pending, since)
        elseif needBlindSell(real, unreadable) then est = since end
        local total = real + est
        local need = (Config.SellAll and 1 or (Config.SellMinCount or 1))
        if total < need then
            return false, total, (total == 0 and unreadable == 0) and "empty" or "not_enough"
        end
        return true, total, (real > 0 and est == 0) and "real" or "estimate"
    end

    -- return ចំនួនដែលលក់បាន (number)
    function doSellCrop()
        S.CurrentAction = "Selling..."
        local total, failed = 0, {}
        local r0, _, u0 = countSellable()
        local forceBlind = needBlindSell(r0, u0)
        for _, c in ipairs(CROPS) do
            if Config.SellAll or Config.SellCrops[c.name] then
                local amt = readCropCount(c.name)
                if forceBlind then amt = nil end
                if amt == nil then
                    local blindOK = 0
                    for _ = 1, (Config.SellBlindMax or 30) do
                        local ok, res = pcall(function() return GrowaRequest:InvokeServer("SellCrop", {Crop = c.name, Amount = 1}) end)
                        if not ok or not res then break end
                        blindOK = blindOK + 1; total = total + 1; S.SoldCount = S.SoldCount + 1; task.wait(0.25)
                    end
                    if blindOK > 0 then S.PendingHarvest[c.name] = nil; S.PendingHarvestT[c.name] = nil end
                elseif amt > 0 then
                    -- ★ ហ្គេមពិតបាញ់ Amount = 100 → ចែកលក់ម្តងអតិបរមា 100
                    local sold, remaining = 0, amt
                    while remaining > 0 do
                        local got = remoteSellCrop(c.name, math.min(remaining, Config.SellBatchSize or 10))
                        if got <= 0 then break end
                        sold = sold + got; remaining = remaining - got
                    end
                    if sold <= 0 then
                        task.wait(0.8)
                        local again = readCropCount(c.name)
                        if again and again > 0 then sold = remoteSellCrop(c.name, math.min(again, Config.SellBatchSize or 10)); amt = math.min(again, Config.SellBatchSize or 10) end
                    end
                    if sold > 0 then
                        total = total + sold; task.wait(0.5)
                        if sold >= amt then S.PendingHarvest[c.name] = nil; S.PendingHarvestT[c.name] = nil end
                    else
                        table.insert(failed, c.name)
                    end
                end
            end
        end
        S.CurrentAction = "IDLE"
        if total > 0 then
            S.HarvestBase = S.HarvestedCount; S.SellBlindFails = 0; S.InventoryFull = false
            Notify("Sell", "✅", "Sold " .. total, 3)
        elseif #failed > 0 then
            Notify("Sell", "❌", "Fail: " .. table.concat(failed, ", "), 3)
        end
        return total
    end

    function seedsLow(minSeeds)
        return getSeedCount(Config.BuyCrop) < (minSeeds or Config.BuyThreshold or 6)
    end

    -- ★ លក់អស់ហើយ → ត្រឡប់មកស្រែ ដាំដំណាំវិញ (បើដើមដាំខ្វះ)
    S.ReplantAfterSell = function()
        if not Config.ReplantAfterSell or not Loops.Running or S.IsBusy then return end
        pcall(function()
            local need = Config.TargetPlantCount or 6
            if #getMyPlants() >= need then return end
            local crop = pickCrop()
            if not crop or not hasSeeds(crop) then return end
            S.CurrentAction = "🌱 ដាំវិញក្រោយលក់"
            unequipCurrent(); task.wait(0.3)
            if equipSeed(crop) then doPlant6(true) end
            task.wait(0.5); unequipCurrent(); task.wait(0.3)
            if hasWateringcan() then equipWateringcan(); task.wait(0.3) end
            S.CurrentAction = "IDLE"
        end)
    end

    function doMarketTrip(wantSell, wantBuy, buyAmount)
        if S.IsShopping then return false end
        if not wantSell and not wantBuy then return false end
        -- ★ v13.22: គ្មានផ្លែ → កុំដើរទៅផ្សារឥតប្រយោជន៍
        if wantSell and not sellHasStock() then
            Notify("Sell", "⏸️", "គ្មានផ្លែ → មិនដើរ", 3)
            wantSell = false
            if not wantBuy then return false end
        end
        buyAmount = buyAmount or Config.BuyAmount or 10
        local didSomething, didBought = false, false
        local function work()
            if wantSell then
                clickMarketTab("SELL PLANTS"); task.wait(0.4)
                S.CurrentAction = "💰 លក..."
                if doSellCrop() > 0 then
                    didSomething = true
                elseif sellHasStock() then
                    S.SellBlindFails = (S.SellBlindFails or 0) + 1
                    Notify("Sell", "⚠️", "លក់មិនចេញ", 3)
                end
                local t0 = os.clock()
                while os.clock() - t0 < 4 do
                    local real, _, unreadable = countSellable()
                    if unreadable > 0 or real <= 0 then break end
                    task.wait(0.4)
                end
                task.wait(0.3)
            end
            if wantBuy then
                clickMarketTab("BUY SEEDS"); task.wait(0.4)
                S.CurrentAction = "🛒 ទិញ..."
                local okBuy = S.BuyToTarget(Config.BuyCrop)
                if okBuy then didSomething = true; didBought = true end
            end
            task.wait(0.3)
            forceCloseShop()
        end
        -- ★ v13.19: កំណត់ IsShopping ក្នុងផ្លូវមិនដើរ ដើម្បីកុំឲ្យ trip ពីរដំណើរការជាន់គ្នា
        local function workGuarded()
            S.IsShopping = true
            local okw, errw = pcall(work)
            S.IsShopping = false; S.LastTripT = os.clock()
            if not okw then warn("[MEGA] doMarketTrip work error:", errw) end
        end
        if not Config.WalkToShop and not Config.SellWalkToShop then workGuarded(); if (wantSell or wantBuy) and didSomething then S.ReplantAfterSell() end; return didSomething end
        local shopPos = getSeedShopPos()
        if not shopPos then
            Notify("Market", "❌", "រកមិនឃើញ Market!", 5)
            workGuarded(); return didSomething
        end
        S.IsShopping = true
        local wasBusy = S.IsBusy; S.IsBusy = true
        local origAction = S.CurrentAction
        local returnPos = GetPosition()
        S.ShopWalkCount = (S.ShopWalkCount or 0) + 1
        local success, err = pcall(function()
            S.CurrentAction = "🚶 ដើរទៅ Market..."
            if not walkTo(shopPos, Config.BuyWalkTimeout or 60, Config.WalkSpeed) then Notify("Market", "⚠️", "ដើរមិនដល់", 4) end
            task.wait(0.3)
            local shops = findSeedShopPrompts(true)
            local myPos = GetPosition()
            if myPos and #shops > 0 then
                table.sort(shops, function(a, b) return (a.position - myPos).Magnitude < (b.position - myPos).Magnitude end)
                if (shops[1].position - myPos).Magnitude < 15 then triggerPrompt(shops[1].prompt); task.wait(0.5) end
            end
            work()
            if returnPos and Config.ReturnFromShop then
                S.CurrentAction = "🚶 ត្រឡប់..."
                walkTo(returnPos, Config.BuyWalkTimeout or 60, Config.WalkSpeed)
            end
        end)
        if not success then warn("[MEGA] doMarketTrip error:", err) end
        S.IsBusy = wasBusy; S.CurrentAction = origAction or "IDLE"; S.IsShopping = false
        S.LastTripT = os.clock()
        if (wantSell or wantBuy) and didSomething then S.ReplantAfterSell() end
        return didSomething
    end
    _G.MEGA_MarketTrip = doMarketTrip

    function doSellWithWalk()
        return doMarketTrip(true, Config.AutoBuySeed and seedsLow(), Config.BuyAmount)
    end
    _G.MEGA_SellWithWalk = doSellWithWalk

    function tendPlantsRaw(durationSeconds)
        durationSeconds = durationSeconds or Config.MaxHarvestWait
        local startT = os.clock(); local lastHarvestT = 0; local topUpCount = 0; local patrolIndex = 1
        S.IsTending = true
        if not getWateringcan() then unequipCurrent(); task.wait(0.3); equipWateringcan(); task.wait(0.4) end
        local need = Config.TargetPlantCount or 6
        local crop = pickCrop()
        while os.clock() - startT < durationSeconds do
            if not Loops.Running then S.IsTending = false; return false end
            if S.IsBusy then task.wait(1); continue end
            -- ★ v13.20: គ្រប់ N ពេលកំពុងថែ/រង់ចាំ → ទៅលក់ភ្លាម
            if Config.AutoSellCrop and not S.IsShopping and os.clock() - (S.LastTripT or 0) >= 20 and sellReady() then
                unequipCurrent(); task.wait(0.3)
                doMarketTrip(true, Config.AutoBuySeed and seedsLow(), Config.BuyAmount)
                task.wait(0.5)
                if hasWateringcan() then equipWateringcan(); task.wait(0.4) end
            end
            if os.clock() - lastHarvestT >= Config.TendCheckHarvest then
                lastHarvestT = os.clock()
                local hPrompts = getHarvestPrompts()
                local planted = #getMyPlants(); local ready = #hPrompts
                if planted < need and topUpCount < 3 then
                    topUpCount = topUpCount + 1
                    unequipCurrent(); task.wait(0.3)
                    if equipSeed(crop) then doPlant6(true) end
                    task.wait(0.5); unequipCurrent(); task.wait(0.3)
                    if hasWateringcan() then equipWateringcan(); task.wait(0.3) end
                end
                if ready >= need then Notify("Tend", "✅", "Ready " .. ready .. "/" .. need, 3); S.IsTending = false; return true end
            end
            local plants = getMyPlants()
            if #plants == 0 then task.wait(2) else
                table.sort(plants, function(a, b) return a.Name < b.Name end)
                if patrolIndex > #plants then patrolIndex = 1 end
                local targetPlant = plants[patrolIndex]
                if targetPlant and targetPlant.Parent then
                    walkTo(targetPlant:GetPivot().Position, 15, Config.PatrolSpeed)
                    task.wait(Config.PatrolDelay or 0.5)
                    for _, c in ipairs(targetPlant:GetDescendants()) do
                        if c:IsA("ProximityPrompt") and c.ActionText == "Water" and c.Enabled then
                            if Config.AutoRefill and getWaterPercent() < Config.MinWaterPercent then
                                if not S.IsRefilling and hasWateringcan() then
                                    S.IsTending = false; refillTo100(true); S.IsTending = true
                                    if not getWateringcan() then equipWateringcan(); task.wait(0.4) end
                                end
                            end
                            if triggerPrompt(c) then S.WateredCount = S.WateredCount + 1; S.TendCount = S.TendCount + 1; hwait(Config.WaterDelay) end
                            break
                        end
                    end
                    for _, c in ipairs(targetPlant:GetDescendants()) do
                        if c:IsA("ProximityPrompt") and c.ActionText == "Harvest" and c.Enabled then
                            if triggerPrompt(c) then recordHarvest(targetPlant); hwait(Config.HarvestDelay) end
                            break
                        end
                    end
                    S.PatrolCount = S.PatrolCount + 1
                end
                patrolIndex = patrolIndex + 1
                if patrolIndex > #plants then patrolIndex = 1 end
            end
            task.wait(1)
        end
        S.IsTending = false
        return false
    end

    end -- ★ v8: end scope block
    local tendPlants, doFullCycle6
    do -- ★ v8: scope block (កាត់បន្ថយ local ក្រោម 200)
    function tendPlants(durationSeconds)
        local ok, res = pcall(tendPlantsRaw, durationSeconds)
        if not ok then warn("[MEGA] tendPlants error:", res); S.IsTending = false; S.CurrentAction = "IDLE"; return false end
        return res
    end

    local function doFullCycle6Raw()
        if S.IsBusy or S.IsRefilling or S.IsCycleRunning then return false end
        if not isJobStarted() then Notify("Cycle", "❌", "Start job first!", 3); return false end
        local crop = pickCrop()
        local needed = Config.TargetPlantCount or 6
        S.IsCycleRunning = true; S.Cycles = S.Cycles + 1
        Notify("Cycle", "🔄", "Cycle " .. S.Cycles, 3)
        if Config.AutoSelectCrop then selectCrop(crop); task.wait(0.3) end
        if #getHarvestPrompts() > 0 then unequipCurrent(); task.wait(0.3); doHarvest6(true); task.wait(1) end
        do
            local wantSell, wantBuy = false, false
            if Config.AutoSellCrop then
                local ready, n = sellReady()
                wantSell = ready
                if not ready then S.CurrentAction = string.format("🌱 ដាំរង់ចាំលក់ %d/%d", n, Config.SellMinCount or 1) end
            end
            if Config.AutoBuySeed and seedsLow(needed) then wantBuy = true end
            if wantSell and Config.AutoBuySeed and seedsLow() then wantBuy = true end
            if wantSell or wantBuy then
                doMarketTrip(wantSell, wantBuy, math.max(needed, Config.BuyAmount or 10)); task.wait(0.5)
                crop = pickCrop()
            end
        end
        -- ★ v13.19: គ្មានគ្រាប់ពូជ → លក់ដំណាំដែលមាន ទោះមិនទាន់គ្រប់ N ដើម្បីកុំជាប់គាំង
        if not hasSeeds(crop) and Config.AutoSellCrop and not Config.SellStrict then
            local _, cnt = sellReady()
            if cnt and cnt > 0 then
                Notify("Cycle", "💰", "គ្មានគ្រាប់ពូជ → លក់ " .. cnt .. " ដើម្បីទិញ", 4)
                doMarketTrip(true, Config.AutoBuySeed, math.max(needed, Config.BuyAmount or 10)); task.wait(0.5)
                crop = pickCrop()
            end
        end
        if not hasSeeds(crop) then S.IsCycleRunning = false; return false end
        if #getMyPlants() < needed then
            unequipCurrent(); task.wait(0.3)
            equipSeed(crop); task.wait(0.5)
            doPlant6(true); task.wait(1)
        end
        unequipCurrent(); task.wait(0.4)
        if not equipWateringcan() then Notify("Cycle", "⚠️", "No wateringcan", 3)
        else task.wait(0.5); doWater(true); task.wait(1) end
        if Config.WaitForGrowth then tendPlants(Config.MaxHarvestWait) end
        unequipCurrent(); task.wait(0.3)
        doHarvest6(true)
        if Config.AutoSellCrop and sellReady() then
            doMarketTrip(true, Config.AutoBuySeed and seedsLow(), Config.BuyAmount)
            task.wait(0.5)
        end
        Notify("Cycle", "✅", "Cycle " .. S.Cycles .. " DONE", 4)
        S.IsCycleRunning = false; hwait(Config.CycleDelay); humanBreak()
        return true
    end
    function doFullCycle6()
        local ok, res = pcall(doFullCycle6Raw)
        if not ok then
            warn("[MEGA] doFullCycle6 error:", res)
            S.IsCycleRunning = false; S.IsTending = false; S.IsBusy = false; S.CurrentAction = "IDLE"
            return false
        end
        return res
    end

    local function patrolOnce()
        if S.IsBusy or S.IsRefilling or S.IsCycleRunning or S.IsTending or S.IsShopping then return end
        if not isJobStarted() then return end
        local crop = pickCrop()
        local plants = getMyPlants(); local need = Config.TargetPlantCount or 6
        if Config.PatrolTopUp and #plants < need then
            unequipCurrent(); task.wait(0.3)
            if equipSeed(crop) then doPlant6(true) end
            if hasWateringcan() then unequipCurrent(); task.wait(0.3); equipWateringcan(); task.wait(0.3) end
            return
        end
        if #plants == 0 then return end
        table.sort(plants, function(a, b) return a.Name < b.Name end)
        if S.PatrolIndex > #plants then S.PatrolIndex = 1 end
        local targetPlant = plants[S.PatrolIndex]
        if not targetPlant or not targetPlant.Parent then S.PatrolIndex = 1; return end
        if not getWateringcan() and hasWateringcan() then unequipCurrent(); task.wait(0.2); equipWateringcan(); task.wait(0.3) end
        S.CurrentAction = "Patrol " .. S.PatrolIndex .. "/" .. #plants
        walkTo(targetPlant:GetPivot().Position, 15, Config.PatrolSpeed)
        task.wait(Config.PatrolDelay or 0.5)
        if Config.PatrolWater and getWaterPercent() < Config.MinWaterPercent and hasWateringcan() then
            refillTo100(true)
            if not getWateringcan() then equipWateringcan(); task.wait(0.3) end
            task.wait(0.3)
        end
        if Config.PatrolWater then
            for _, c in ipairs(targetPlant:GetDescendants()) do
                if c:IsA("ProximityPrompt") and c.ActionText == "Water" and c.Enabled then
                    if triggerPrompt(c) then S.WateredCount = S.WateredCount + 1; S.TendCount = S.TendCount + 1; hwait(Config.WaterDelay) end
                    break
                end
            end
        end
        if Config.PatrolHarvest then
            for _, c in ipairs(targetPlant:GetDescendants()) do
                if c:IsA("ProximityPrompt") and c.ActionText == "Harvest" and c.Enabled then
                    if triggerPrompt(c) then recordHarvest(targetPlant); hwait(Config.HarvestDelay) end
                    break
                end
            end
        end
        S.PatrolCount = S.PatrolCount + 1; S.PatrolIndex = S.PatrolIndex + 1
        if S.PatrolIndex > #plants then S.PatrolIndex = 1 end
    end

    -- ═══════════════════════════════════════════════════════════════════════════
    -- AUTO LOOPS
    -- ═══════════════════════════════════════════════════════════════════════════
    safeLoop(function() pcall(saveAll) end, 3) -- ★ v19: autosave ស្វ័យប្រវត្តិ រាល់ 3 វិនាទី (សរសេរតែពេលមានការប្តូរ)
    -- ★ v21: សរសេរ RobloxAutoRetry.ahk ចូល workspace របស់ executor ដោយស្វ័យប្រវត្តិ
    --        (ចុច Retry ពេល Error 279 · ត្រូវ AutoHotkey v2 លើ PC · ចុចពីរដងលើឯកសារម្តងគត់)
    pcall(function()
        if type(writefile) ~= "function" then return end
        local FN = "RobloxAutoRetry.ahk"
        local AHK = [=[
#Requires AutoHotkey v2.0
#SingleInstance Force
Persistent
; ═══════════════════════════════════════════════════════════════════════════
;  Roblox Auto Retry  (AutoHotkey v2)
;  ចុច "Retry" ស្វ័យប្រវត្តិ ពេលឃើញផ្ទាំង "Connection Failed" (Error 279, 277 ...)
;  • ដំណើរការលើគ្រប់ផ្ទាំង Roblox (RobloxPlayerBeta.exe) ក្នុងពេលតែមួយ
;  • F8 = ផ្អាក/បន្ត      F9 = បិទស្គ្រីប
;  • ផ្ទាំង Roblox ត្រូវមើលឃើញលើអេក្រង់ (មិនត្រូវ minimize / មិនត្រូវមានអ្វីបាំង)
;    ព្រោះវាអានពណ៌ pixel ពីអេក្រង់ ហើយចុចដោយកណ្តុរ
; ═══════════════════════════════════════════════════════════════════════════

DllCall("SetThreadDpiAwarenessContext", "ptr", -3, "ptr")   ; DPI ត្រឹមត្រូវ
CoordMode "Pixel", "Screen"
CoordMode "Mouse", "Screen"
SetTitleMatchMode 2

CHECK_EVERY := 1500      ; ពិនិត្យរាល់ ៗ មីលីវិនាទី
NEED_HITS   := 2         ; ត្រូវឃើញផ្ទាំងជាប់គ្នាប៉ុន្មានដង ទើបចុច (ការពារចុចខុស)
COOLDOWN_MS := 7000      ; រង់ចាំប៉ុន្មានមីលីវិនាទី មុនចុចម្តងទៀតលើផ្ទាំងដដែល
ROBLOX_EXES := ["RobloxPlayerBeta.exe"]   ; បើប្រើ Roblox ពី Microsoft Store បន្ថែម "Windows10Universal.exe"

global enabled := true
global hits := Map()
global lastClick := Map()
global totalClicks := 0

; ចំណុចត្រួតពិនិត្យ (សមាមាត្រក្នុងផ្ទាំង): ផ្ទៃផ្ទាំងពណ៌ប្រផេះ + ប៊ូតុង Retry ពណ៌ស
GRAY_POINTS  := [[0.2556, 0.5345], [0.7444, 0.5345], [0.2667, 0.384], [0.289, 0.58], [0.667, 0.58], [0.7444, 0.384]]
WHITE_POINTS := [[0.533, 0.631], [0.70, 0.631]]
RETRY_POS    := [0.618, 0.646]

F8:: {
    global enabled
    enabled := !enabled
    ToolTip "Roblox Auto Retry: " (enabled ? "ON ✅" : "PAUSED ⏸")
    SetTimer () => ToolTip(), -1500
}
F9:: ExitApp

SetTimer Check, CHECK_EVERY
ToolTip "Roblox Auto Retry ដំណើរការ (F8 ផ្អាក · F9 បិទ)"
SetTimer () => ToolTip(), -2500

Near(c, r, g, b, tol := 16) {
    return Abs(((c >> 16) & 0xFF) - r) <= tol
        && Abs(((c >> 8) & 0xFF) - g) <= tol
        && Abs((c & 0xFF) - b) <= tol
}

IsWhite(c) {
    return ((c >> 16) & 0xFF) >= 232 && ((c >> 8) & 0xFF) >= 232 && (c & 0xFF) >= 228
}

HasDialog(hwnd, &cx, &cy) {
    WinGetClientPos(&x, &y, &w, &h, "ahk_id " hwnd)
    if (w < 220 || h < 160)
        return false
    for p in GRAY_POINTS {
        c := PixelGetColor(x + Round(w * p[1]), y + Round(h * p[2]))
        if !Near(c, 55, 59, 62)
            return false
    }
    for p in WHITE_POINTS {
        if !IsWhite(PixelGetColor(x + Round(w * p[1]), y + Round(h * p[2])))
            return false
    }
    cx := x + Round(w * RETRY_POS[1])
    cy := y + Round(h * RETRY_POS[2])
    return true
}

Check() {
    global enabled, hits, lastClick, totalClicks
    if !enabled
        return
    seen := Map()
    for exe in ROBLOX_EXES {
        for hwnd in WinGetList("ahk_exe " exe) {
            seen[hwnd] := true
            try {
                if (WinGetMinMax("ahk_id " hwnd) = -1)
                    continue
                if HasDialog(hwnd, &cx, &cy) {
                    hits[hwnd] := (hits.Has(hwnd) ? hits[hwnd] : 0) + 1
                    if (hits[hwnd] >= NEED_HITS
                        && A_TickCount - (lastClick.Has(hwnd) ? lastClick[hwnd] : 0) >= COOLDOWN_MS) {
                        ClickRetry(hwnd, cx, cy)
                        lastClick[hwnd] := A_TickCount
                        hits[hwnd] := 0
                        totalClicks += 1
                        ToolTip "Auto Retry ✅ ចុចរួច (" totalClicks " ដង)"
                        SetTimer () => ToolTip(), -1500
                    }
                } else {
                    hits[hwnd] := 0
                }
            }
        }
    }
    for hwnd in hits.Clone()
        if !seen.Has(hwnd)
            hits.Delete(hwnd)
}

ClickRetry(hwnd, cx, cy) {
    MouseGetPos &ox, &oy
    try WinActivate("ahk_id " hwnd)
    Sleep 150
    MouseMove cx, cy, 5
    Sleep 120
    Click cx, cy
    Sleep 80
    MouseMove ox, oy, 5      ; ដាក់កណ្តុរត្រឡប់កន្លែងដើម
}
]=]
        if type(isfile) == "function" and type(readfile) == "function" and isfile(FN) then
            local okR, cur = pcall(readfile, FN)
            if okR and cur == AHK then return end   -- មានរួចហើយ ដូចគ្នា
        end
        writefile(FN, AHK)
        Notify("AHK", "🔁 Auto Retry", "បានបង្កើត " .. FN .. " ក្នុង workspace · ចុចពីរដងលើវា (ត្រូវ AutoHotkey v2)", 8)
    end)
    -- ★ v19: save ភ្លាមពេល teleport / rejoin / ចាកចេញ
    pcall(function() table.insert(Conns, LocalPlayer.OnTeleport:Connect(function() pcall(saveAll) end)) end)
    pcall(function() table.insert(Conns, game:GetService("Players").PlayerRemoving:Connect(function(p) if p == LocalPlayer then pcall(saveAll) end end)) end)
    safeLoop(function() if Config.AutoPlant and not Config.FullCycle and not Config.AutoPatrol and not S.IsBusy and not S.IsCycleRunning then doPlant6() end end, 3)
    safeLoop(function() if Config.AutoHarvest and not Config.FullCycle and not Config.AutoPatrol and not S.IsBusy and not S.IsCycleRunning then doHarvest6() end end, 3)
    safeLoop(function() if Config.AutoWater and not Config.FullCycle and not Config.AutoPatrol and not S.IsBusy and not S.IsCycleRunning then doWater() end end, 5)
    safeLoop(function() if Config.FullCycle and not S.IsBusy and not S.IsRefilling and not S.IsCycleRunning then doFullCycle6() end end, 5)

    -- ★ ឆ្ងាយពីស្រែ → ដើរមកទីតាំងដាំវិញ ដោយស្វ័យប្រវត្តិ
    local _returnCool = 0
    safeLoop(function()
        if not Config.AutoReturnField then return end
        local working = Config.AutoPlant or Config.AutoHarvest or Config.AutoWater or Config.FullCycle or Config.AutoPatrol
        if not working then return end
        if S.IsBusy or S.IsCycleRunning or S.IsRefilling or S.IsShopping or S.Consuming or S.IsTending then return end
        if S.WaterHoldStart or S.SandwichHoldStart then return end
        if os.clock() < _returnCool then return end
        if Config.AutoStartJob and not isJobStarted() then return end   -- ចាប់ផ្តើមការងារមុន
        local hum = GetRawHumanoid(); if not hum or hum.Health <= 0 then return end
        local pos = GetPosition(); if not pos then return end
        local field = POSITIONS["Field" .. tostring(Config.SelectedField or 1)] or POSITIONS.WateringZone
        if not field then return end
        if (pos - field).Magnitude <= (Config.ReturnFieldDist or 50) then return end
        S.IsBusy = true
        S.CurrentAction = "🌱 ត្រឡប់មកស្រែ..."
        local ok = walkTo(field, 120)
        S.IsBusy = false
        S.ReturnCount = (S.ReturnCount or 0) + 1
        if not ok then _returnCool = os.clock() + 10 end   -- ដើរមិនដល់ → រង់ចាំបន្តិចមុនសាកល្បងម្តងទៀត
        Notify("RetField", "🌱", ok and "ត្រឡប់មកស្រែហើយ" or "ដើរមកស្រែមិនដល់", 3)
    end, 3)

    safeLoop(function()
        if Config.FullCycle then return end
        if not (Config.AutoSellCrop or Config.AutoBuySeed) then return end
        if S.IsBusy or S.IsRefilling or S.IsCycleRunning or S.IsTending or S.IsShopping or S.Consuming then return end
        if os.clock() - (S.LastTripT or 0) < 20 then return end

        local wantSell, wantBuy = false, false
        if Config.AutoSellCrop then
            wantSell = sellReady()
        end
        if Config.AutoBuySeed and seedsLow() then wantBuy = true end
        if wantSell and Config.AutoBuySeed and seedsLow() then wantBuy = true end

        if wantSell or wantBuy then doMarketTrip(wantSell, wantBuy, Config.BuyAmount or 10) end
    end, 1)

    safeLoop(function()
        if not Config.AutoPatrol then return end
        if Config.FullCycle then return end
        if S.IsBusy or S.IsRefilling or S.IsCycleRunning or S.IsTending or S.IsShopping then return end
        patrolOnce()
    end, Config.PatrolCheckInterval or 1)
    safeLoop(function()
        if not Config.FullCycle then return end
        if not isJobStarted() then return end
        if S.IsBusy or S.IsRefilling or S.IsCycleRunning or S.IsTending then return end
        local planted = #getMyPlants(); local need = Config.TargetPlantCount or 6
        if planted > 0 and planted < need then
            local crop = pickCrop()
            unequipCurrent(); task.wait(0.3)
            if equipSeed(crop) then doPlant6(true) end
        end
    end, 20)
    safeLoop(function() if Config.AutoEat or Config.AutoDrink then checkConsume() end end, Config.ConsumeCheckInterval or 1)
    safeLoop(function() checkEquipHold() end, 0.3)
    safeLoop(function()
        if not Config.AutoRespawn then return end
        local hum = GetRawHumanoid()
        if not hum or hum.Health <= 0 then autoRespawn() end
    end, 2)
    -- ★ v13.28: Auto Start Job
    safeLoop(function()
        if not Config.AutoStartJob then return end
        if isJobStarted() then return end
        if S.IsBusy or S.IsRefilling or S.IsCycleRunning or S.IsTending or S.IsShopping then return end
        S.StartJob(false)
    end, 2)
    -- ★ Watchdog: មិនរើ + មិនមានវឌ្ឍនភាព ≥ WatchdogSec ពេលកំពុង "រវល់" → កំណត់ស្ថានភាពឡើងវិញ
    Config.WatchdogSec = 120
    local function resetBusyFlags(reason)
        S.IsBusy = false; S.IsRefilling = false; S.IsCycleRunning = false; S.IsTending = false
        S.IsShopping = false; S.Consuming = false; S.StartJobBusy = false
        S.WaterHoldStart = nil; S.SandwichHoldStart = nil
        S.CurrentAction = "IDLE"
        S.WatchdogCount = (S.WatchdogCount or 0) + 1
        Log("Watchdog reset:", reason)
        Notify("WD", "🛟", "Watchdog: កំណត់ឡើងវិញ (" .. tostring(reason) .. ")", 4)
    end
    safeLoop(function()
        local working = Config.FullCycle or Config.AutoPlant or Config.AutoHarvest or Config.AutoWater
            or Config.AutoPatrol or (Config.AutoStartJob and not isJobStarted())
        local pos = GetPosition()
        if not working or not pos then S._wdT = nil; return end
        local now = os.clock()
        local sig = table.concat({tostring(S.CurrentAction), S.PlantedCount, S.HarvestedCount, S.WateredCount,
            S.SoldCount, S.BoughtCount, S.Cycles}, "|")
        if not S._wdPos or not S._wdT or (pos - S._wdPos).Magnitude > 2 or sig ~= S._wdSig then
            S._wdPos, S._wdSig, S._wdT = pos, sig, now
            return
        end
        if now - S._wdT >= (Config.WatchdogSec or 120) then
            local busyish = S.IsBusy or S.IsRefilling or S.IsCycleRunning or S.IsTending or S.IsShopping
                or S.Consuming or S.StartJobBusy
            if busyish then resetBusyFlags("ជាប់ " .. math.floor(now - S._wdT) .. "s: " .. tostring(S.CurrentAction)) end
            S._wdT = now
        end
    end, 5)

    -- ★ ព័ត៌មានសម្រាប់ផ្ទាំង Farm Info
    _G.MEGA_Farm = {
        Info = function()
            return {
                action = S.CurrentAction, job = isJobStarted(),
                planted = S.PlantedCount, harvested = S.HarvestedCount, watered = S.WateredCount,
                sold = S.SoldCount, bought = S.BoughtCount, cycles = S.Cycles,
                eat = S.EatCount, drink = S.DrinkCount, watchdog = S.WatchdogCount or 0,
                uptime = os.clock() - S.StartTime,
            }
        end,
        Reset = function() resetBusyFlags("manual") end,
        Log = function() return table.concat(LogBuf, "\n") end,
    }

    -- ★ v13.28: Auto-save toggle ទាំងអស់ ពេលមានការប្តូរ
    do
        local lastSig = nil
        safeLoop(function()
            local parts = {}
            for _, k in ipairs(Config.AutoKeys) do parts[#parts + 1] = tostring(Config[k]) end
            local sig = table.concat(parts, ",")
            if lastSig == nil then lastSig = sig; return end
            if sig ~= lastSig then lastSig = sig; saveAll() end
        end, 3)
    end
    safeLoop(function() S.Distance = getDistance() end, 0.3)
    safeLoop(function() if Config.ShowWaypointBeam and (not S.Beam or not S.Beam.Parent) then createBeam() end end, 2)
    safeLoop(function() if not Config.ShowPlantPositions then return end; refreshPlantMarkers() end, 2)

    -- ═══════════════════════════════════════════════════════════════════════════
    -- MOBILE GUI
    -- ═══════════════════════════════════════════════════════════════════════════
    -- ★ v22: Mini MEGA panel ត្រូវបានដកចេញ · function ទាំងអស់មានក្នុង Velvet UI

    -- ═══════════════════════════════════════════════════════════════════════════
    -- RAYFIELD GUI
    -- ═══════════════════════════════════════════════════════════════════════════
    end -- ★ v8: end scope block
    do -- ★ v8: scope block (កាត់បន្ថយ local ក្រោម 200)
    local function buildRayfieldUI() -- ★ ដាក់ UI ក្នុង function ដើម្បីកុំឲ្យលើសដែនកំណត់ local 200
    local Window = Rayfield:CreateWindow({
        Name = "🌱 GrowaPlant MEGA v13.28 🌱",
        LoadingTitle = "កំពុងផ្ទុក...",
        ConfigurationSaving = { Enabled = true, FileName = "MegaV12" }
    })
    _G.MEGA_RayfieldWindow = Window

    -- 📱 Mini MEGA UI visibility control inside Rayfield
    local UITab = Window:CreateTab("⚙️ UI Settings", 4483362458)
    UITab:CreateSection("💾 Save ស្វ័យប្រវត្តិ (គ្មានប៊ូតុង)")
    local saveLabel = UITab:CreateLabel("💾 Save: ...")
    safeLoop(function()
        if not (saveLabel and saveLabel.Set) then return end
        local ago = S.LastSaveAt and (os.time() - S.LastSaveAt) or nil
        saveLabel:Set(string.format("💾 Save ចុងក្រោយ: %s · សរុប %d ដង\n📁 %s%s",
            ago and (ago < 60 and (ago .. "s មុន") or (math.floor(ago / 60) .. " នាទីមុន")) or "មិនទាន់មានការប្តូរ",
            S.SaveCount or 0, SAVE_FILE, (writefile and "") or "\n⚠️ executor មិនគាំទ្រ writefile"))
    end, 2)
    UITab:CreateSection("❌ Auto ចុច X (បិទផ្ទាំង)")
    UITab:CreateToggle({Name = "❌ Auto Close X (Bank, Farmer Market, ...)", CurrentValue = Config.AutoCloseX,
        Callback = function(V) Config.AutoCloseX = V; saveAll(); Notify("Auto X", "❌", V and "ON" or "OFF", 2) end})
    UITab:CreateSlider({Name = "⏱️ ចាំមុនចុច X", Range = {0.5, 10}, Increment = 0.5, Suffix = " s",
        CurrentValue = Config.AutoCloseXDelay or 1.5, Callback = function(V) Config.AutoCloseXDelay = V; saveAll() end})
    local CycleTab = Window:CreateTab("🚀 Full Cycle", 4483362458)
    CycleTab:CreateSection("🌱 Auto Cycle")
    CycleTab:CreateToggle({Name = "🚀 Enable Full Cycle [Ctrl+F]", CurrentValue = Config.FullCycle, Callback = function(V)
        Config.FullCycle = V; Config.AutoPlant = false; Config.AutoHarvest = false; Config.AutoWater = false; Config.AutoPatrol = false
        Notify("Cycle", "🚀", V and "ON" or "OFF", 3)
    end})
    CycleTab:CreateToggle({Name = "🧑‍🌾 Auto Start Job", CurrentValue = Config.AutoStartJob, Callback = function(V)
        Config.AutoStartJob = V; Notify("Job", "🧑‍🌾", V and "Auto Start Job ON" or "OFF", 2)
    end})
    CycleTab:CreateToggle({Name = "🚶 Walk to Job Spot first", CurrentValue = Config.WalkToJobSpot, Callback = function(V)
        Config.WalkToJobSpot = V
    end})
    CycleTab:CreateButton({Name = "📍 SAVE FARMER SPOT (ឈរជិត FARMER រួចចុច)", Callback = function() S.SaveFarmerSpot() end})
    CycleTab:CreateButton({Name = "🗑 Clear FARMER Spot", Callback = function()
        POSITIONS.FarmerSpot = Vector3.new(0, 0, 0); saveAll(); Notify("FARMER", "🗑", "លុបទីតាំង FARMER ហើយ", 3)
    end})
    CycleTab:CreateButton({Name = "📍 Save Job Spot (ទីតាំងបច្ចុប្បន្ន)", Callback = function()
        local pos = GetPosition()
        if pos then POSITIONS.JobStart = pos; saveAll(); Notify("Job", "📍", formatPos(pos), 3) end
    end})
    CycleTab:CreateButton({Name = "🚶 Walk to Job Shop", Callback = function()
        task.spawn(function()
            local spot = S.GetJobSpot()
            if not spot then Notify("Job", "❌", "រកមិនឃើញ Job Shop — ប្រើ Save Job Spot", 4); return end
            S.CurrentAction = "🚶 Walk → Job Shop"
            local ok = walkTo(spot, 60)
            S.CurrentAction = "IDLE"
            Notify("Job", ok and "✅" or "❌", ok and "ដល់ Job Shop" or "ដើរមិនដល់", 3)
        end)
    end})
    CycleTab:CreateButton({Name = "▶️ Start Job Now", Callback = function() task.spawn(function() S.StartJob(true) end) end})
    CycleTab:CreateButton({Name = "▶️ Run Cycle Now [Ctrl+C]", Callback = function() task.spawn(doFullCycle6) end})

    CycleTab:CreateSection("🚶 Walking")
    CycleTab:CreateToggle({Name = "🌱 Auto Return to Field (ឆ្ងាយ → ដើរមកដាំវិញ)", CurrentValue = Config.AutoReturnField, Callback = function(V)
        Config.AutoReturnField = V
    end})
    CycleTab:CreateSlider({Name = "📏 Return distance", Range = {20, 300}, Increment = 10, Suffix = " studs", CurrentValue = Config.ReturnFieldDist,
        Callback = function(V) Config.ReturnFieldDist = V end})
    CycleTab:CreateSlider({Name = "🚶 Walk Speed", Range = {16, 60}, Increment = 1, CurrentValue = Config.WalkSpeed,
        Callback = function(V) Config.WalkSpeed = V end})

    CycleTab:CreateSection("⏱️ Timing")
    CycleTab:CreateToggle({Name = "⏳ Wait for Growth", CurrentValue = Config.WaitForGrowth, Callback = function(V) Config.WaitForGrowth = V end})
    CycleTab:CreateSlider({Name = "⏱️ Max Growth Wait", Range = {60, 900}, Increment = 30, Suffix = "s", CurrentValue = Config.MaxHarvestWait, Callback = function(V) Config.MaxHarvestWait = V end})
    CycleTab:CreateSlider({Name = "⏱️ Cycle Delay", Range = {1, 30}, Increment = 1, Suffix = "s", CurrentValue = Config.CycleDelay, Callback = function(V) Config.CycleDelay = V end})
    CycleTab:CreateToggle({Name = "💰 Auto Sell", CurrentValue = Config.AutoSellCrop, Callback = function(V) Config.AutoSellCrop = V; saveAll() end})
    CycleTab:CreateToggle({Name = "🎚️ ដាំ + ទិញតាម Level (Lv1 Tomato → Lv5 Watermelon)", CurrentValue = Config.AutoLevelCrop, Callback = function(V)
        Config.AutoLevelCrop = V
        if V then _G.MEGA_LevelSync() end
    end})
    do local levelLabel = CycleTab:CreateLabel("🎚️ Level: ?")
    safeLoop(function()
        _G.MEGA_LevelSync()
        if levelLabel and levelLabel.Set then
            levelLabel:Set(string.format("🎚️ Level: %s | ដាំ/ទិញ: %s", tostring(getPlayerLevel() or "?"), tostring(Config.SelectedCrop)))
        end
    end, 3) end
    CycleTab:CreateToggle({Name = "🎯 Auto Select Crop", CurrentValue = Config.AutoSelectCrop, Callback = function(V) Config.AutoSelectCrop = V end})

    local BuyTab = Window:CreateTab("🛒 Buy Seed", 4483362458)
    local buyCropOptions = {"🍅 Tomato", "🌽 Corn", "🍓 Strawberry", "🥕 Carrot", "🍉 Watermelon"}
    local buyCropCurrent = "🍅 Tomato"
    for _, o in ipairs(buyCropOptions) do if o:find(Config.BuyCrop) then buyCropCurrent = o; break end end
    BuyTab:CreateDropdown({
        Name = "🛒 Crop to Buy",
        Options = buyCropOptions,
        CurrentOption = buyCropCurrent,
        Callback = function(opt)
            local o = tostring(type(opt) == "table" and opt[1] or opt)
            for _, c in ipairs(CROPS) do
                if o:find(c.name) then Config.BuyCrop = c.name; break end
            end
            saveAll(); Notify("BuyCrop", "🛒", "Buy: " .. tostring(Config.BuyCrop), 2)
        end
    })
    BuyTab:CreateToggle({Name = "❌ Auto Close Shop", CurrentValue = Config.AutoCloseShop,
        Callback = function(V) Config.AutoCloseShop = V; saveAll() end})
    BuyTab:CreateButton({Name = "❌ Close Shop Now", Callback = function()
        local old = Config.AutoCloseShop; Config.AutoCloseShop = true
        closeShopUI(); Config.AutoCloseShop = old
    end})
    BuyTab:CreateButton({Name = "🛒 Buy Now (walk)", Callback = function()
        task.spawn(function() doBuySeedWithWalk(Config.BuyCrop, Config.BuyAmount or 10, true) end)
    end})
    BuyTab:CreateButton({Name = "🛒 Buy 1 (test)", Callback = function()
        task.spawn(function() doBuySeed(Config.BuyCrop, 1) end)
    end})
    BuyTab:CreateToggle({Name = "🤖 Auto Buy When Low", CurrentValue = Config.AutoBuySeed, Callback = function(V) Config.AutoBuySeed = V end})
    BuyTab:CreateSlider({Name = "📉 Buy When < N", Range = {1, 30}, Increment = 1, CurrentValue = Config.BuyThreshold, Callback = function(V) Config.BuyThreshold = V end})
    BuyTab:CreateSlider({Name = "🎯 Buy Up To", Range = {10, 200}, Increment = 5, CurrentValue = Config.BuyTarget or 100,
        Callback = function(V) Config.BuyTarget = V; saveAll() end})
    BuyTab:CreateSlider({Name = "📦 Buy batch (ទិញម្តង N)", Range = {1, 50}, Increment = 1, CurrentValue = Config.BuyAmount, Callback = function(V) Config.BuyAmount = V end})
    BuyTab:CreateSlider({Name = "💰 Max Cost (per txn)", Range = {500, 50000}, Increment = 500, CurrentValue = Config.BuyMaxPrice, Callback = function(V) Config.BuyMaxPrice = V; saveAll() end})
    BuyTab:CreateToggle({Name = "🚶 Walk to Shop", CurrentValue = Config.WalkToShop, Callback = function(V) Config.WalkToShop = V; saveAll() end})
    BuyTab:CreateToggle({Name = "🔙 Return After Buy", CurrentValue = Config.ReturnFromShop, Callback = function(V) Config.ReturnFromShop = V; saveAll() end})
    local buyStatus = BuyTab:CreateLabel("🛒 Bought: 0")
    safeLoop(function()
        if buyStatus and buyStatus.Set then
            local money = getMoney()
            local crop = Config.SelectedCrop or "Watermelon"
            buyStatus:Set(string.format("🛒 Bought: %d | 🚶 Walks: %d\n💵 Money: %s\n📦 Seeds: %d\n📍 Shop: %s",
                S.BoughtCount or 0, S.ShopWalkCount or 0, money and tostring(money) or "?",
                getSeedCount(crop), getSeedShopPos() and "set" or "❌"))
        end
    end, 1)

    -- ═══════════════════════════════════════════════════════════════════════════
    -- 🎒 MINI INVENTORY UI — បង្ហាញអ្វីៗក្នុងកាបូប (ដំណាំ / គ្រាប់ពូជ / ឧបករណ៍ / ទឹក / លុយ)
    -- ═══════════════════════════════════════════════════════════════════════════
    do
        local INV_NAME = "MegaInvMini"
        local invLoopOn = false
        local function destroyInv()
            invLoopOn = false
            local old = playerGui:FindFirstChild(INV_NAME)
            if old then pcall(function() old:Destroy() end) end
        end
        S.DestroyInvMini = destroyInv

        local function buildText()
            local L = {}
            local function add(t) L[#L + 1] = t end
            add("<b>🌾 ដំណាំ</b>")
            local anyCrop = false
            for _, c in ipairs(CROPS) do
                local ok, n = pcall(readCropCount, c.name)
                if ok and n and n > 0 then add(string.format("  %s %s: <b>%d</b>", c.icon, c.name, n)); anyCrop = true
                elseif ok and n == nil then
                    local est = S.PendingHarvest and S.PendingHarvest[c.name] or 0
                    if est > 0 then add(string.format("  %s %s: ~%d", c.icon, c.name, est)); anyCrop = true end
                end
            end
            if not anyCrop then add("  (ទទេ)") end
            add("<b>🌱 គ្រាប់ពូជ</b>")
            local anySeed = false
            for _, c in ipairs(CROPS) do
                local ok, n = pcall(getSeedCount, c.name)
                if ok and n and n > 0 then add(string.format("  %s %s: <b>%d</b>", c.icon, c.name, n)); anySeed = true end
            end
            if not anySeed then add("  (ទទេ)") end
            add("<b>🎒 Tools</b>")
            local seen, anyTool = {}, false
            local function scanTools(container, tag)
                if not container then return end
                for _, t in ipairs(container:GetChildren()) do
                    if t:IsA("Tool") then
                        local ok, cnt = pcall(toolStackCount, t)
                        add(string.format("  %s%s%s", tag, t.Name, (ok and cnt and cnt > 1) and (" ×" .. cnt) or ""))
                        anyTool = true
                    end
                end
            end
            scanTools(GetCharacter(), "✋ ")
            scanTools(LocalPlayer:FindFirstChildOfClass("Backpack"), "")
            if not anyTool then add("  (គ្មាន)") end
            local ok1, w = pcall(getWaterPercent)
            local ok2, m = pcall(getMoney)
            add(string.format("💧 %s   💰 %s", (ok1 and w) and (math.floor(w) .. "%") or "?", (ok2 and m) and tostring(m) or "?"))
            return table.concat(L, "\n")
        end

        S.SetInvMini = function(on)
            destroyInv()
            if not on then return end
            local sg = Instance.new("ScreenGui")
            sg.Name = INV_NAME; sg.ResetOnSpawn = false; sg.DisplayOrder = 98; sg.Parent = playerGui
            local frame = Instance.new("Frame")
            frame.Size = UDim2.new(0, 190, 0, 0); frame.AutomaticSize = Enum.AutomaticSize.Y
            frame.Position = UDim2.new(0, 12, 0.5, -100)
            frame.BackgroundColor3 = Color3.fromRGB(15, 20, 35); frame.BackgroundTransparency = 0.15
            frame.BorderSizePixel = 0; frame.Active = true; frame.Draggable = true; frame.Parent = sg
            Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)
            local pad = Instance.new("UIPadding", frame)
            pad.PaddingTop = UDim.new(0, 6); pad.PaddingBottom = UDim.new(0, 8)
            pad.PaddingLeft = UDim.new(0, 8); pad.PaddingRight = UDim.new(0, 8)
            local title = Instance.new("TextLabel")
            title.Size = UDim2.new(1, -24, 0, 18); title.BackgroundTransparency = 1
            title.Text = "🎒 កាបូប"; title.TextColor3 = Color3.fromRGB(120, 220, 255)
            title.Font = Enum.Font.GothamBold; title.TextSize = 14; title.TextXAlignment = Enum.TextXAlignment.Left
            title.Parent = frame
            local close = Instance.new("TextButton")
            close.Size = UDim2.new(0, 20, 0, 18); close.Position = UDim2.new(1, -20, 0, 0)
            close.BackgroundTransparency = 1; close.Text = "✕"; close.TextColor3 = Color3.fromRGB(255, 120, 120)
            close.Font = Enum.Font.GothamBold; close.TextSize = 14; close.Parent = frame
            close.MouseButton1Click:Connect(destroyInv)
            local body = Instance.new("TextLabel")
            body.Position = UDim2.new(0, 0, 0, 22); body.Size = UDim2.new(1, 0, 0, 0)
            body.AutomaticSize = Enum.AutomaticSize.Y; body.BackgroundTransparency = 1
            body.RichText = true; body.TextWrapped = true; body.TextXAlignment = Enum.TextXAlignment.Left
            body.TextYAlignment = Enum.TextYAlignment.Top; body.TextColor3 = Color3.fromRGB(235, 240, 255)
            body.Font = Enum.Font.Gotham; body.TextSize = 12; body.Text = "..."; body.Parent = frame
            invLoopOn = true
            task.spawn(function()
                while Loops.Running and invLoopOn and sg.Parent do
                    local ok, txt = pcall(buildText)
                    body.Text = ok and txt or ("⚠️ " .. tostring(txt))
                    task.wait(1)
                end
            end)
        end
    end

    -- ★ Auto Sell ALL (direct): ហៅ remote "SellCrop" ផ្ទាល់ (មិនដើរទៅផ្សារ) ដូចដែល Cobalt ចាប់បាន
    --   InvokeServer("SellCrop", {Crop=..., Amount=N}) · លក់ម្តងអតិបរមា 100 · លក់ពេលមាន ≥1 ឬពេល "Harvest inventory full."
    S.DirectSellBusy = false
    S.DirectSellAll = function()
        if S.DirectSellBusy or not GrowaRequest then return 0 end
        S.DirectSellBusy = true
        local total = 0
        local ok, err = pcall(function()
            for _, c in ipairs(CROPS) do
                local amt = readCropCount(c.name)
                if amt == nil and inventoryFull() then amt = 100 end -- អានមិនបាន តែ inventory ពេញ → សាកលក់ blind
                local guard = 0
                while amt and amt > 0 and guard < 200 do
                    guard = guard + 1
                    local chunk = math.min(amt, Config.SellBatchSize or 10)
                    local okc, res = pcall(function() return GrowaRequest:InvokeServer("SellCrop", {Crop = c.name, Amount = chunk}) end)
                    if not okc or not res then break end
                    task.wait(Config.RemoteVerifyDelay or 0.5)
                    local after = readCropCount(c.name)
                    if after == nil then total = total + chunk; amt = 0
                    else
                        local sold = math.max(0, amt - after)
                        if sold <= 0 then break end
                        total = total + sold; amt = after
                    end
                end
                if total > 0 then S.PendingHarvest[c.name] = nil; S.PendingHarvestT[c.name] = nil end
            end
        end)
        S.DirectSellBusy = false
        if not ok then warn("[MEGA] DirectSellAll:", err) end
        if total > 0 then
            S.SoldCount = S.SoldCount + total; S.HarvestBase = S.HarvestedCount; S.InventoryFull = false
            Notify("Sell", "⚡", "Sold " .. total, 3)
        end
        return total
    end
    safeLoop(function()
        if Config.AutoSellAllDirect and not S.IsShopping and not S.DirectSellBusy then S.DirectSellAll() end
    end, Config.DirectSellInterval or 3)

    local SellTab = Window:CreateTab("💰 Sell", 4483362458)
    SellTab:CreateSection("⚡ Auto Sell ALL (direct)")
    SellTab:CreateToggle({Name = "⚡ Auto Sell ALL (លក់ទាំងអស់ ភ្លាមៗ គ្មានដើរ)", CurrentValue = Config.AutoSellAllDirect == true, Callback = function(V)
        Config.AutoSellAllDirect = V; Notify("Sell", "⚡", V and "Auto Sell ALL ON" or "OFF", 2)
    end})
    SellTab:CreateButton({Name = "⚡ Sell ALL Now (direct)", Callback = function() task.spawn(S.DirectSellAll) end})
    SellTab:CreateSection("💰 Auto Sell (SELL PLANTS)")
    SellTab:CreateToggle({Name = "🤖 Auto Sell", CurrentValue = Config.AutoSellCrop, Callback = function(V)
        Config.AutoSellCrop = V; saveAll(); Notify("Sell", "💰", V and "Auto Sell ON" or "OFF", 2)
    end})
    local sellCropsOpts = {}
    for _, c in ipairs(CROPS) do if Config.SellCrops[c.name] then table.insert(sellCropsOpts, c.icon .. " " .. c.name) end end
    if #sellCropsOpts == 0 then
        for _, c in ipairs(CROPS) do table.insert(sellCropsOpts, c.icon .. " " .. c.name) end
    end
    SellTab:CreateDropdown({
        Name = "🌾 Crops to Sell",
        Options = {"🍅 Tomato", "🌽 Corn", "🍓 Strawberry", "🥕 Carrot", "🍉 Watermelon"},
        CurrentOption = sellCropsOpts,
        MultipleOptions = true,
        Callback = function(opts)
            local sel = {}
            for _, o in ipairs(type(opts) == "table" and opts or {opts}) do
                for _, c in ipairs(CROPS) do if tostring(o):find(c.name) then sel[c.name] = true end end
            end
            -- ★ v13.19: បើទទេ → Reset ទាំងអស់ (UI+Config ស៊ីគ្នា)
            if next(sel) == nil then
                for _, c in ipairs(CROPS) do sel[c.name] = true end
                Notify("Sell", "⚠️ Guard", "ជ្រើសទាំងអស់វិញ (មិនអាចទទេ)", 3)
            end
            for _, c in ipairs(CROPS) do if sel[c.name] == nil then sel[c.name] = false end end
            Config.SellCrops = sel; saveAll()
        end
    })
    SellTab:CreateSlider({Name = "📦 Auto sell when fruit count ≥ N (10–20)", Range = {10, 20}, Increment = 1, CurrentValue = Config.SellMinCount,
        Callback = function(V) Config.SellMinCount = V; saveAll() end})
    SellTab:CreateSlider({Name = "📤 Sell batch (លក់ម្តង N)", Range = {1, 100}, Increment = 1, CurrentValue = Config.SellBatchSize or 10,
        Callback = function(V) Config.SellBatchSize = V; saveAll() end})
    SellTab:CreateToggle({Name = "🧺 Sell ALL (លក់ទាំងអស់ ភ្លាមៗពេលមាន ≥1)", CurrentValue = Config.SellAll == true, Callback = function(V)
        Config.SellAll = V
        if V then
            local all = {}
            for _, c in ipairs(CROPS) do all[c.name] = true end
            Config.SellCrops = all
        end
        saveAll(); Notify("Sell", "🧺", V and "Sell ALL ON" or "OFF", 2)
    end})
    SellTab:CreateButton({Name = "🎯 Preset: ≥100 → លក់ម្តង 10 → ដាំវិញ", Callback = function()
        Config.SellMinCount = 10; Config.SellBatchSize = 10; Config.SellAll = false; Config.SellStrict = true
        Config.AutoSellCrop = true; Config.SellWalkToShop = true; Config.ReturnFromShop = true; Config.ReplantAfterSell = true
        local all = {}
        for _, c in ipairs(CROPS) do all[c.name] = true end
        Config.SellCrops = all
        saveAll(); Notify("Sell", "🎯 Preset", "N=100 · batch=10 · Replant ON (slider អាចមិនបង្ហាញតម្លៃថ្មី)", 5)
    end})
    SellTab:CreateToggle({Name = "🌱 Replant after sell (ដាំវិញក្រោយលក់)", CurrentValue = Config.ReplantAfterSell == true, Callback = function(V)
        Config.ReplantAfterSell = V
    end})
    SellTab:CreateToggle({Name = "🚶 Walk to Market", CurrentValue = Config.SellWalkToShop, Callback = function(V)
        Config.SellWalkToShop = V; saveAll()
    end})
    SellTab:CreateToggle({Name = "🎯 Strict: លក់តែពេលគ្រប់ N ប៉ុណ្ណោះ", CurrentValue = Config.SellStrict == true, Callback = function(V)
        Config.SellStrict = V; saveAll(); Notify("Sell", "🎯", V and "Strict ON" or "OFF", 2)
    end})
    SellTab:CreateButton({Name = "💰 Sell Now (walk)", Callback = function() task.spawn(doSellWithWalk) end})
    SellTab:CreateButton({Name = "💰 Sell Now (here)", Callback = function()
        task.spawn(function() doSellCrop(); forceCloseShop() end)
    end})
    local sellStatus = SellTab:CreateLabel("💰 Sold: 0")
    safeLoop(function()
        if sellStatus and sellStatus.Set then
            local ready, n, mode = sellReady()
            local real, pending, unread = countSellable()
            local icon = (mode == "full") and "📦" or (mode == "real") and "✅" or (mode == "estimate") and "📊" or (mode == "empty") and "⭕" or "🌱"
            sellStatus:Set(string.format("💰 Sold: %d\n📦 Real: %d | 📊 Pending: %d%s\n🎯 Need: %d (%s)\n%s %s",
                S.SoldCount or 0, real, pending, unread > 0 and (" | ❓ " .. unread .. " crop អានមិនបាន") or "", (Config.SellAll and 1 or (Config.SellMinCount or 1)), Config.SellAll and "SellAll" or "MinCount",
                icon, ready and (mode == "full" and "→ ផ្ទុកពេញ! ទៅលក់!" or "→ គ្រប់ហើយ ទៅលក់!") or "👀 កំពុងមើល... មិនទាន់គ្រប់"))
        end
    end, 1)

    do -- 🌱 Plant tab (scoped)
    local PlantTab = Window:CreateTab("🌱 Plant", 4483362458)
    local function optText(opt) return tostring(type(opt) == "table" and opt[1] or opt) end

    -- ═════════ 1) ដាំឥឡូវនេះ ═════════
    PlantTab:CreateSection("▶️ 1. Plant Now (ដាំភ្លាមៗ)")
    PlantTab:CreateButton({Name = "🌱 PLANT NOW  [Ctrl+P]", Callback = function() task.spawn(doPlant6, true) end})
    PlantTab:CreateButton({Name = "🎒 Equip Seeds (ចាប់ seed ដែលបានជ្រើស)", Callback = function()
        task.spawn(function() unequipCurrent(); task.wait(0.3); equipSeed(Config.SelectedCrop) end)
    end})
    local nextLabel = PlantTab:CreateLabel("🌱 Next: ...")
    local stockLabel = PlantTab:CreateLabel("🎒 Seeds: ...")
    safeLoop(function()
        if not (nextLabel and nextLabel.Set) then return end
        local parts = {}
        for _, c in ipairs(CROPS) do table.insert(parts, c.icon .. " " .. getSeedCount(c.name)) end
        nextLabel:Set("🌱 Next: " .. tostring(pickCrop()))
        if stockLabel and stockLabel.Set then stockLabel:Set("🎒 Seeds: " .. table.concat(parts, "  ")) end
    end, 2)

    -- ═════════ 2) ជ្រើស seed ═════════
    PlantTab:CreateSection("🌾 2. Seed Selection (ជ្រើស seed)")
    do
    local LVL = {Tomato = 1, Corn = 2, Strawberry = 3, Carrot = 4, Watermelon = 5}
    local function cropLabel(c)
        return string.format("%s %s · Lv%d · seed %d · sell %d", c.icon, c.name, LVL[c.name] or 1, c.seed, c.sell)
    end
    local function cropFromText(t)
        t = tostring(t)
        for _, c in ipairs(CROPS) do if t:find(c.name, 1, true) then return c end end
        return nil
    end
    local PLANT_MODES = {
        {label = "🎚️ By Level — ស្វ័យប្រវត្តិ (Lv1→Lv5)", any = false, pri = "Selected", lvl = true},
        {label = "🎯 Only selected crop",          any = false, pri = "Selected"},
        {label = "🎲 Any seed — selected first",   any = true,  pri = "Selected"},
        {label = "💰 Any seed — expensive first",  any = true,  pri = "Expensive"},
        {label = "🪙 Any seed — cheap first",      any = true,  pri = "Cheap"},
        {label = "🔀 Any seed — random",           any = true,  pri = "Random"},
    }
    local modeLabels, modeCur = {}, PLANT_MODES[3].label
    for _, m in ipairs(PLANT_MODES) do
        table.insert(modeLabels, m.label)
        if Config.AutoLevelCrop then
            if m.lvl then modeCur = m.label end
        elseif not m.lvl and m.any == Config.AnySeed and m.pri == (Config.CropPriority or "Selected") then
            modeCur = m.label
        end
    end
    PlantTab:CreateDropdown({Name = "⚙️ Plant Mode (របៀបជ្រើស)", Options = modeLabels, CurrentOption = modeCur, Callback = function(opt)
        local o = optText(opt)
        for _, m in ipairs(PLANT_MODES) do
            if m.label == o then
                Config.AutoLevelCrop = m.lvl == true
                Config.AnySeed = m.any; Config.CropPriority = m.pri
                if m.lvl then _G.MEGA_LevelSync() end
                break
            end
        end
        saveAll()
    end})
    local cropOpts, cropCur = {}, nil
    for _, c in ipairs(CROPS) do
        table.insert(cropOpts, cropLabel(c))
        if c.name == Config.SelectedCrop then cropCur = cropLabel(c) end
    end
    cropCur = cropCur or cropOpts[#cropOpts]
    PlantTab:CreateDropdown({Name = "🌾 Main Crop (seed សំខាន់) — ប្រើពេលមិនជា By Level", Options = cropOpts, CurrentOption = cropCur, Callback = function(opt)
        local c = cropFromText(optText(opt))
        if c then
            Config.SelectedCrop = c.name
            Config.BuyCrop = c.name   -- ទិញ seed ដូចគ្នា
        end
        saveAll()
    end})
    local allowedOpts, allOpts = {}, {}
    for _, c in ipairs(CROPS) do
        table.insert(allOpts, cropLabel(c))
        if Config.AllowedCrops[c.name] then table.insert(allowedOpts, cropLabel(c)) end
    end
    if #allowedOpts == 0 then allowedOpts = allOpts end
    local allowedDD = PlantTab:CreateDropdown({
        Name = "✅ Allowed Crops (Any seed ប៉ុណ្ណោះ)",
        Options = allOpts,
        CurrentOption = allowedOpts,
        MultipleOptions = true,
        Callback = function(opts)
            local allowed = {}
            for _, c in ipairs(CROPS) do allowed[c.name] = false end
            local any = false
            for _, o in ipairs(type(opts) == "table" and opts or {opts}) do
                local c = cropFromText(o)
                if c then allowed[c.name] = true; any = true end
            end
            if not any then
                for _, c in ipairs(CROPS) do allowed[c.name] = true end
                Notify("Plant", "⚠️ Guard", "Allowed = all (មិនអាចទទេ)", 3)
            end
            Config.AllowedCrops = allowed; saveAll()
        end
    })
    local function setAllowed(pred, msg)
        local allowed, sel = {}, {}
        for _, c in ipairs(CROPS) do
            local on = pred(c) and true or false
            allowed[c.name] = on
            if on then table.insert(sel, cropLabel(c)) end
        end
        if #sel == 0 then return Notify("Plant", "⚠️", "គ្មាន seed ត្រូវតាមលក្ខខណ្ឌ", 3) end
        Config.AllowedCrops = allowed; saveAll()
        if allowedDD and allowedDD.Set then pcall(function() allowedDD:Set(sel) end) end
        Notify("Plant", "✅", msg, 3)
    end
    PlantTab:CreateButton({Name = "✅ Allow ទាំងអស់", Callback = function()
        setAllowed(function() return true end, "Allowed: ទាំងអស់")
    end})
    PlantTab:CreateButton({Name = "🔓 Allow តែដែល Unlock តាម Level", Callback = function()
        local lvl = getPlayerLevel() or 1
        setAllowed(function(c) return (LVL[c.name] or 1) <= lvl end, "Allowed: ដល់ Lv" .. lvl)
    end})
    PlantTab:CreateButton({Name = "💰 Allow តែ seed ដែលមានលុយទិញ", Callback = function()
        local money = getMoney() or 0
        setAllowed(function(c) return c.seed <= money end, "Allowed: seed ≤ " .. tostring(money))
    end})
    end
    local modeSummary = PlantTab:CreateLabel("ℹ️ Mode: ...")
    safeLoop(function()
        if not (modeSummary and modeSummary.Set) then return end
        local allowed = {}
        for _, c in ipairs(CROPS) do if Config.AllowedCrops[c.name] then table.insert(allowed, c.icon) end end
        local txt
        if Config.AutoLevelCrop then
            txt = ("ℹ️ By Level | Lv%s → %s"):format(tostring(getPlayerLevel() or "?"), tostring(Config.SelectedCrop))
        elseif Config.AnySeed then
            txt = ("ℹ️ Any seed (%s) | Main: %s | Allowed: %s"):format(tostring(Config.CropPriority or "Selected"), tostring(Config.SelectedCrop), table.concat(allowed, ""))
        else
            txt = ("ℹ️ Only: %s"):format(tostring(Config.SelectedCrop))
        end
        modeSummary:Set(txt)
    end, 1)

    -- ═════════ 3) វាល + Grid ═════════
    PlantTab:CreateSection("🏞️ 3. Field & Grid (វាល និងចំនួន)")
    local fieldOpts = {"Field 1", "Field 2", "Field 3", "Field 4"}
    PlantTab:CreateDropdown({Name = "🏞️ Field (វាល)", Options = fieldOpts, CurrentOption = "Field " .. Config.SelectedField, Callback = function(opt)
        Config.SelectedField = tonumber(optText(opt):match("%d+")) or 1
        -- Custom corners belong to one field; avoid reusing old-world coordinates on another field.
        Config.FreeZoneA = nil; Config.FreeZoneB = nil; Config.FreeZoneCustom = false
        saveAll()
        if Config.ShowPlantPositions then showPlantMarkers() end
        if Config.UseFreeZone then S.FZ.syncToSelectedField() end
        S.FZ.refreshVisual()
    end})
    PlantTab:CreateSlider({Name = "↕️ Rows (ជួរដេក)", Range = {1, 5}, Increment = 1, CurrentValue = Config.GridRows, Callback = function(V) Config.GridRows = V; saveAll() end})
    PlantTab:CreateSlider({Name = "↔️ Cols (ជួរឈរ)", Range = {1, 5}, Increment = 1, CurrentValue = Config.GridCols, Callback = function(V) Config.GridCols = V; saveAll() end})
    PlantTab:CreateSlider({Name = "🎯 Target (ចំនួនដំណាំគោលដៅ)", Range = {1, 20}, Increment = 1, CurrentValue = Config.TargetPlantCount, Callback = function(V) Config.TargetPlantCount = V; saveAll() end})
    local gridLabel = PlantTab:CreateLabel("📊 Grid: ...")
    safeLoop(function()
        if not (gridLabel and gridLabel.Set) then return end
        local r, c = Config.GridRows or 1, Config.GridCols or 1
        gridLabel:Set(("📊 Grid %d×%d = %d spots | Target: %d | Field %s"):format(r, c, r * c, Config.TargetPlantCount or 0, tostring(Config.SelectedField)))
    end, 1)

    -- ═════════ 4) ចំណុចដាំផ្ទាល់ខ្លួន ═════════
    PlantTab:CreateSection("📍 4. Custom Positions (ចំណុចដាំផ្ទាល់ខ្លួន)")
    PlantTab:CreateToggle({Name = "📍 Use Custom Positions (ប្រើជំនួស Grid)", CurrentValue = Config.UseCustomPositions, Callback = function(V)
        Config.UseCustomPositions = V; saveAll(); refreshCustomSpotVisuals()
    end})
    local spotLabel = PlantTab:CreateLabel("📍 Custom Spots: " .. #Config.CustomPositions)
    safeLoop(function()
        if spotLabel and spotLabel.Set then
            spotLabel:Set(("📍 Custom Spots: %d  (%s)"):format(#Config.CustomPositions, Config.UseCustomPositions and "ON — ប្រើចំណុចទាំងនេះ" or "OFF — ប្រើ Grid"))
        end
    end, 1)
    PlantTab:CreateButton({Name = "➕ Add Current Spot  [Ctrl+G]", Callback = function() task.spawn(addCustomPosition) end})
    PlantTab:CreateButton({Name = "➖ Remove Last  [Ctrl+Shift+M]", Callback = function() task.spawn(removeLastCustomPosition) end})
    PlantTab:CreateButton({Name = "📋 Copy From Grid (ចម្លងពី Grid)", Callback = function() task.spawn(copyGridToCustom) end})
    PlantTab:CreateButton({Name = "🗑️ Clear All Spots (លុបទាំងអស់)", Callback = function() task.spawn(clearCustomPositions) end})
    PlantTab:CreateToggle({Name = "👁️ Show Custom Visuals", CurrentValue = Config.ShowCustomSpots, Callback = function(V)
        Config.ShowCustomSpots = V; saveAll(); refreshCustomSpotVisuals()
    end})

    -- ═════════ 4b) Free Zone ═════════
    PlantTab:CreateSection("🌐 4b. FREE ZONE SETTINGS")
    PlantTab:CreateToggle({Name = "🌐 Auto Plant Inside Zone", CurrentValue = Config.UseFreeZone, Callback = function(V)
        Config.UseFreeZone = V; saveAll(); S.FZ.refreshVisual()
        Notify("Free Zone", V and "✅" or "⏸️", V and "Auto Plant Inside Zone ON" or "OFF", 3)
    end})
    PlantTab:CreateToggle({Name = "👁️ Show Zone (ស៊ុម + ផ្ទៃថ្លា)", CurrentValue = Config.ShowFreeZone, Callback = function(V)
        Config.ShowFreeZone = V; saveAll(); S.FZ.refreshVisual()
    end})
    PlantTab:CreateSlider({Name = "📐 Zone Size (% នៃ Field)", Range = {30, 100}, Increment = 1,
        CurrentValue = math.floor((Config.FreeZoneScale or 0.72)*100), Suffix = "%", Callback = function(V)
            Config.FreeZoneScale = math.clamp(V/100,0.30,1.00)
            Config.FreeZoneCustom = false
            S.FZ.syncToSelectedField(); saveAll(); S.FZ.refreshVisual()
        end})
    PlantTab:CreateButton({Name = "📍 Set Corner A (ទីតាំងឈរបច្ចុប្បន្ន)", Callback = function()
        local g = S.FZ.getGround(); local p = GetPosition()
        if not g or not p then Notify("Free Zone","❌","Field/Player position not found",3); return end
        local lp = g.CFrame:PointToObjectSpace(p)
        lp = Vector3.new(math.clamp(lp.X,-g.Size.X/2+1,g.Size.X/2-1),g.Size.Y/2,math.clamp(lp.Z,-g.Size.Z/2+1,g.Size.Z/2-1))
        Config.FreeZoneA = g.CFrame:PointToWorldSpace(lp); Config.FreeZoneCustom = true
        saveAll(); S.FZ.refreshVisual(); Notify("Free Zone","📍","Corner A saved",3)
    end})
    PlantTab:CreateButton({Name = "📍 Set Corner B (ឈរនៅជ្រុងទល់មុខ)", Callback = function()
        local g = S.FZ.getGround(); local p = GetPosition()
        if not g or not p then Notify("Free Zone","❌","Field/Player position not found",3); return end
        local lp = g.CFrame:PointToObjectSpace(p)
        lp = Vector3.new(math.clamp(lp.X,-g.Size.X/2+1,g.Size.X/2-1),g.Size.Y/2,math.clamp(lp.Z,-g.Size.Z/2+1,g.Size.Z/2-1))
        Config.FreeZoneB = g.CFrame:PointToWorldSpace(lp); Config.FreeZoneCustom = true
        saveAll(); S.FZ.refreshVisual(); Notify("Free Zone","📍","Corner B saved",3)
    end})
    PlantTab:CreateButton({Name = "💾 SAVE ZONE (រក្សាទុក A/B)", Callback = function()
        if not (Config.FreeZoneA and Config.FreeZoneB) then Notify("Free Zone","⚠️","Set Corner A និង B ជាមុន",3); return end
        Config.FreeZoneCustom = true; Config.UseFreeZone = true
        local mnX,mxX,mnZ,mxZ = S.FZ.getLocalBounds(S.FZ.getGround())
        if not mnX then Notify("Free Zone","❌","Zone តូចពេក ឬក្រៅ Field",3); return end
        saveAll(); S.FZ.refreshVisual(); Notify("Free Zone","💾","Zone saved and enabled",3)
    end})
    PlantTab:CreateButton({Name = "🏞️ USE SELECTED FIELD (72%)", Callback = function()
        Config.FreeZoneScale = 0.72; Config.FreeZoneCustom = false; Config.UseFreeZone = true
        S.FZ.forget(); S.FZ.syncToSelectedField(); saveAll(); S.FZ.refreshVisual()
        Notify("Free Zone","🏞️","Selected Field zone set to 72%",3)
    end})
    PlantTab:CreateButton({Name = "🔄 RESET ZONE (លុប A/B និងកំណត់ឡើងវិញ)", Callback = function()
        Config.FreeZoneA = nil; Config.FreeZoneB = nil; Config.FreeZoneCustom = false; Config.FreeZoneScale = 0.72
        Config.UseFreeZone = true; S.FZ.forget(); S.FZ.syncToSelectedField()
        saveAll(); S.FZ.refreshVisual(); Notify("Free Zone","🔄","Zone reset to selected Field 72%",3)
    end})
    PlantTab:CreateSlider({Name = "↔️ Plant Spacing (គម្លាតដំណាំ)", Range = {3, 20}, Increment = 1, Suffix = " studs",
        CurrentValue = Config.FreeZoneSpacing or 4, Callback = function(V) Config.FreeZoneSpacing = V; saveAll() end})
    PlantTab:CreateSlider({Name = "🔀 ទីតាំងថ្មី % (ចៃដន្យ · ដែលសល់ដាំត្រង់ចាស់)", Range = {0, 100}, Increment = 10, Suffix = " %",
        CurrentValue = Config.FreeZoneNewPct or 50, Callback = function(V) Config.FreeZoneNewPct = V; saveAll() end})
    local fzLabel = PlantTab:CreateLabel("🌐 Free Zone: checking...")
    safeLoop(function()
        if not (fzLabel and fzLabel.Set) then return end
        local g = S.FZ.getGround()
        local mnX,mxX,mnZ,mxZ = S.FZ.getLocalBounds(g)
        if mnX then
            fzLabel:Set(("🌐 Zone: %.1f×%.1f studs | %s | %s | Used: %d"):format(mxX-mnX,mxZ-mnZ,
                Config.FreeZoneCustom and "CUSTOM" or (tostring(math.floor((Config.FreeZoneScale or .72)*100)).."%"),
                Config.UseFreeZone and "ON" or "OFF",#S.FZ.Used))
        else fzLabel:Set("🌐 Zone: not set — choose Field or set A/B") end
    end,1)
    task.defer(S.FZ.refreshVisual)

    -- ═════════ 5) Marker ═════════
    PlantTab:CreateSection("👁️ 5. Plant Markers (បង្ហាញចំណុចដាំ)")
    PlantTab:CreateToggle({Name = "🌱 Show Markers", CurrentValue = Config.ShowPlantPositions, Callback = function(V)
        Config.ShowPlantPositions = V; saveAll()
        if V then showPlantMarkers() else clearPlantMarkers() end
    end})
    PlantTab:CreateButton({Name = "🔄 Refresh Markers", Callback = function()
        if Config.ShowPlantPositions then showPlantMarkers() end
    end})
    PlantTab:CreateButton({Name = "🗑️ Clear Markers", Callback = function() clearPlantMarkers() end})
    end -- Plant tab

    local FoodTab = Window:CreateTab("🍔 Food & Drink", 4483362458)
    FoodTab:CreateSection("🍔 Auto Eat")
    FoodTab:CreateToggle({Name = "🍔 Auto Eat [N]", CurrentValue = Config.AutoEat, Callback = function(V)
        Config.AutoEat = V; saveAll(); Notify("Eat", "🍔", V and "ON" or "OFF", 2)
    end})
    FoodTab:CreateInput({Name = "🍔 Food Item", CurrentValue = Config.EatItemName,
        PlaceholderText = "Sandwich", RemoveTextAfterFocusLost = false,
        Callback = function(Text) if Text and Text ~= "" then Config.EatItemName = Text; saveAll() end end})
    FoodTab:CreateSlider({Name = "📉 ញ៉ាំពេល ≤ % (Eat when ≤)", Range = {5, 90}, Increment = 5,
        CurrentValue = Config.EatThreshold, Callback = function(V) Config.EatThreshold = V; saveAll() end})
    FoodTab:CreateSlider({Name = "⏱️ Eat fallback (min) — ប្រើពេលអានតម្លៃមិនបាន", Range = {1, 60}, Increment = 1, Suffix = " min",
        CurrentValue = Config.EatIntervalMin, Callback = function(V) Config.EatIntervalMin = V; saveAll() end})
    FoodTab:CreateSection("💧 Auto Drink")
    FoodTab:CreateToggle({Name = "💧 Auto Drink [M]", CurrentValue = Config.AutoDrink, Callback = function(V)
        Config.AutoDrink = V; saveAll(); Notify("Drink", "💧", V and "ON" or "OFF", 2)
    end})
    FoodTab:CreateInput({Name = "💧 Drink Item", CurrentValue = Config.DrinkItemName,
        PlaceholderText = "Water", RemoveTextAfterFocusLost = false,
        Callback = function(Text) if Text and Text ~= "" then Config.DrinkItemName = Text; saveAll() end end})
    FoodTab:CreateSlider({Name = "📉 ផឹកពេល ≤ % (Drink when ≤)", Range = {5, 90}, Increment = 5,
        CurrentValue = Config.DrinkThreshold, Callback = function(V) Config.DrinkThreshold = V; saveAll() end})
    FoodTab:CreateSlider({Name = "⏱️ Drink fallback (min) — ប្រើពេលអានតម្លៃមិនបាន", Range = {1, 60}, Increment = 1, Suffix = " min",
        CurrentValue = Config.DrinkIntervalMin, Callback = function(V) Config.DrinkIntervalMin = V; saveAll() end})
    FoodTab:CreateSection("⚡ Manual")
    FoodTab:CreateButton({Name = "📊 Check Now (មើលតម្លៃ + សម្រេចចិត្ត)", Callback = function()
        local okV, f, w = pcall(function()
            if _G.MEGA_Vitals and _G.MEGA_Vitals.Read then return _G.MEGA_Vitals.Read() end
        end)
        local food = tonumber(LocalPlayer:GetAttribute("Hunger") or LocalPlayer:GetAttribute("Food") or (okV and f) or nil)
        local water = tonumber(LocalPlayer:GetAttribute("Thirst") or LocalPlayer:GetAttribute("Water") or (okV and w) or nil)
        local function verdict(v, thr)
            if not v then return "អានមិនបាន" end
            return v <= thr and "ត្រូវញ៉ាំ/ផឹក ✅" or "នៅល្អ"
        end
        Notify("Check", "📊", string.format("🍔 %s (≤%d%%) %s | 💧 %s (≤%d%%) %s",
            food and (food .. "%") or "?", Config.EatThreshold, verdict(food, Config.EatThreshold),
            water and (water .. "%") or "?", Config.DrinkThreshold, verdict(water, Config.DrinkThreshold)), 6)
    end})
    FoodTab:CreateButton({Name = "🍔 Use Sandwich Now", Callback = function() task.spawn(function()
        if useItem(Config.EatItemName) then S.LastEatReal = os.clock(); S.EatCount = S.EatCount + 1
            Notify("Eat", "🍔", "✅ Used", 2) end end) end})
    FoodTab:CreateButton({Name = "💧 Use Water Now", Callback = function() task.spawn(function()
        if useItem(Config.DrinkItemName) then S.LastDrinkReal = os.clock(); S.DrinkCount = S.DrinkCount + 1
            Notify("Drink", "💧", "✅ Used", 2) end end) end})
    FoodTab:CreateSection("🎨 Visual")
    FoodTab:CreateToggle({Name = "🎨 Show Visual on Use", CurrentValue = Config.ShowVisualOnUse,
        Callback = function(V) Config.ShowVisualOnUse = V; saveAll() end})
    FoodTab:CreateToggle({Name = "💧 Auto Show Water [H]", CurrentValue = false,
        Callback = function(V) S.AutoEquipWater = V; if V then S.AutoEquipSandwich = false; S.LastEquipWater = 0 end end})
    FoodTab:CreateToggle({Name = "🍔 Auto Show Sandwich [J]", CurrentValue = false,
        Callback = function(V) S.AutoEquipSandwich = V; if V then S.AutoEquipWater = false; S.LastEquipSandwich = 0 end end})

    local TendTab = Window:CreateTab("🚶 Tend/Patrol", 4483362458)
    TendTab:CreateToggle({Name = "🚶 Auto Patrol [Ctrl+B]", CurrentValue = Config.AutoPatrol, Callback = function(V)
        Config.AutoPatrol = V
        if V then Config.FullCycle = false; Config.AutoPlant = false; Config.AutoHarvest = false; Config.AutoWater = false end
    end})
    TendTab:CreateToggle({Name = "🌱 Auto Top-Up", CurrentValue = Config.PatrolTopUp, Callback = function(V) Config.PatrolTopUp = V end})
    TendTab:CreateToggle({Name = "💧 Auto Water", CurrentValue = Config.PatrolWater, Callback = function(V) Config.PatrolWater = V end})
    TendTab:CreateToggle({Name = "🌾 Auto Harvest", CurrentValue = Config.PatrolHarvest, Callback = function(V) Config.PatrolHarvest = V end})
    TendTab:CreateSlider({Name = "🚶 Patrol Speed", Range = {15, 50}, Increment = 5, CurrentValue = Config.PatrolSpeed, Callback = function(V) Config.PatrolSpeed = V end})
    TendTab:CreateSlider({Name = "🚶 Patrol Delay", Range = {0, 3}, Increment = 0.5, Suffix = "s", CurrentValue = Config.PatrolDelay, Callback = function(V) Config.PatrolDelay = V end})
    TendTab:CreateButton({Name = "🌿 TEND NOW (5 min)", Callback = function() task.spawn(function() tendPlants(300) end) end})

    local HarvestTab = Window:CreateTab("🌾 Harvest", 4483362458)
    HarvestTab:CreateButton({Name = "🌾 HARVEST NOW [Ctrl+H]", Callback = function() task.spawn(doHarvest6, true) end})
    local plantCountLabel = HarvestTab:CreateLabel("🌱 Plants: 0 | 🌾 Ready: 0")
    safeLoop(function()
        if plantCountLabel and plantCountLabel.Set then
            plantCountLabel:Set(string.format("🌱 Plants: %d | 🌾 Ready: %d", #getMyPlants(), #getHarvestPrompts()))
        end
    end, 1)

    local WaterTab = Window:CreateTab("💧 Water", 4483362458)
    WaterTab:CreateButton({Name = "💧 Water Now [Ctrl+W]", Callback = function() task.spawn(doWater) end})
    WaterTab:CreateButton({Name = "🚰 Refill 100% [Ctrl+R]", Callback = function() task.spawn(refillTo100) end})
    WaterTab:CreateButton({Name = "💧 Equip Can [Ctrl+E]", Callback = function() task.spawn(equipWateringcan) end})
    WaterTab:CreateSlider({Name = "📉 Min Water %", Range = {5, 30}, Increment = 5, CurrentValue = Config.MinWaterPercent, Callback = function(V) Config.MinWaterPercent = V end})
    WaterTab:CreateSlider({Name = "🎯 Target %", Range = {50, 100}, Increment = 5, CurrentValue = Config.TargetWaterPercent, Callback = function(V) Config.TargetWaterPercent = V end})
    WaterTab:CreateToggle({Name = "🎬 Spoof ProgressBar (⚠️)", CurrentValue = Config.SpoofProgressBar, Callback = function(V)
        Config.SpoofProgressBar = V; saveAll() end})

    local ZoneTab = Window:CreateTab("📍 Zone/Shop", 4483362458)
    local zoneLabel = ZoneTab:CreateLabel("📍 Zone: " .. formatPos(POSITIONS.WateringZone))
    safeLoop(function() if zoneLabel and zoneLabel.Set then zoneLabel:Set("📍 Zone: " .. formatPos(POSITIONS.WateringZone)) end end, 0.5)
    ZoneTab:CreateButton({Name = "📍 Save WateringZone [Ctrl+Z]", Callback = function()
        local pos = GetPosition()
        if pos then POSITIONS.WateringZone = pos; saveAll(); Notify("Save", "✅", formatPos(pos), 3); updateAllVisuals() end
    end})
    ZoneTab:CreateButton({Name = "🔍 Auto-Detect Zone", Callback = function()
        local pos, name = autoDetectWateringZone()
        if pos then POSITIONS.WateringZone = pos; saveAll(); Notify("Found", "✅", name, 3); updateAllVisuals() end
    end})
    ZoneTab:CreateButton({Name = "⚡ Teleport Zone [Ctrl+T]", Callback = function() teleportTo(POSITIONS.WateringZone); Notify("TP", "⚡", "Done", 2) end})
    ZoneTab:CreateToggle({Name = "📍 Marker", CurrentValue = Config.ShowMarker, Callback = function(V) Config.ShowMarker = V; saveAll(); updateAllVisuals() end})
    ZoneTab:CreateToggle({Name = "🔵 Sphere", CurrentValue = Config.ShowZoneSphere, Callback = function(V) Config.ShowZoneSphere = V; saveAll(); updateAllVisuals() end})
    ZoneTab:CreateToggle({Name = "📡 Beam", CurrentValue = Config.ShowWaypointBeam, Callback = function(V) Config.ShowWaypointBeam = V; saveAll(); updateAllVisuals() end})
    ZoneTab:CreateSlider({Name = "📏 Radius", Range = {5, 50}, Increment = 5, CurrentValue = Config.ZoneRadius, Callback = function(V) Config.ZoneRadius = V end})
    ZoneTab:CreateSection("🛒 Seed Shop Walking")
    local shopLabel = ZoneTab:CreateLabel("📍 Shop: (not set)")
    safeLoop(function()
        if shopLabel and shopLabel.Set then
            local shopPos = getSeedShopPos()
            shopLabel:Set("📍 Shop: " .. (shopPos and formatPos(shopPos) or "❌ not set"))
        end
    end, 1)
    ZoneTab:CreateButton({Name = "📍 Save Seed Shop [Ctrl+J]", Callback = function()
        local pos = GetPosition()
        if pos then POSITIONS.SeedShop = pos; saveAll(); Notify("Save", "🛒", formatPos(pos), 3) end
    end})
    ZoneTab:CreateButton({Name = "🔍 Auto-Detect Shop", Callback = function()
        local shops = findSeedShopPrompts(true)
        if #shops > 0 then POSITIONS.SeedShop = shops[1].position; saveAll(); Notify("Shop", "✅", "Found", 4)
        else Notify("Shop", "❌", "រកមិនឃើញ", 3) end
    end})
    ZoneTab:CreateButton({Name = "⚡ Teleport to Shop", Callback = function()
        local pos = getSeedShopPos()
        if pos then teleportTo(pos); Notify("TP", "⚡", "Shop", 2) end
    end})

    local StatusTab = Window:CreateTab("📊 Status", 4483362458)
    local statusLabel = StatusTab:CreateLabel("Loading...")
    safeLoop(function()
        local pct = getWaterPercent()
        local crop = Config.SelectedCrop or "Watermelon"
        local seedCnt = getSeedCountCached(crop)
        local money = getMoney()
        if statusLabel and statusLabel.Set then
            statusLabel:Set(string.format(
                "⏳ %s\n\n🚶 Patrol: %s | 🔄 Cycle: %s\n🍔 Eat: %s | 💧 Drink: %s\n🛡️ AFK: %s | 🎬 Act: %s\n\n" ..
                "💧 %d%% | 🌱 %d/%d | 🌾 %d\n\n" ..
                "📦 Seeds: %d %s | 💵 %s\n🛒 Bought: %d | 🚶 Walks: %d\n\n" ..
                "📊 Cycles: %d | 🌱 Planted: %d\n🌾 Harvested: %d | 💧 Watered: %d\n💰 Sold: %d\n\n" ..
                "🛡️ AFK: %d | 🎬 Act: %d | 🦘 Jmp: %d\n🔄 Res: %d | 🔒 Lock: %s\n\n⚙️ v%s",
                S.CurrentAction,
                Config.AutoPatrol and "ON" or "OFF", S.IsCycleRunning and "RUN" or "IDLE",
                Config.AutoEat and "ON" or "OFF", Config.AutoDrink and "ON" or "OFF",
                Config.AntiAFKEnabled and "ON" or "OFF", Config.AFKActionEnabled and "ON" or "OFF",
                pct, #getMyPlants(), Config.TargetPlantCount or 6, #getHarvestPrompts(),
                seedCnt, seedStatusText(seedCnt), money and tostring(money) or "?",
                S.BoughtCount or 0, S.ShopWalkCount or 0,
                S.Cycles, S.PlantedCount, S.HarvestedCount, S.WateredCount, S.SoldCount,
                S.AFKCount or 0, S.AFKActionCount or 0, S.AFKJumpCount or 0,
                S.RespawnCount or 0, S.LockPosition and "ON" or "OFF",
                Config.ScriptVersion))
        end
    end, 0.5)

    local AFKTab = Window:CreateTab("💤 AFK", 4483362458)
    AFKTab:CreateSection("🛡️ Anti-AFK")
    AFKTab:CreateToggle({Name = "🛡️ Anti-AFK [P]", CurrentValue = Config.AntiAFKEnabled, Callback = function(V)
        Config.AntiAFKEnabled = V
        if V then startAntiAFK() else S.AFKRunning = false end
        Notify("AFK", "🛡️", V and "ON" or "OFF", 2)
    end})
    AFKTab:CreateSlider({Name = "⏱️ Interval", Range = {30, 300}, Increment = 10, Suffix = "s",
        CurrentValue = Config.AntiAFKInterval, Callback = function(V) Config.AntiAFKInterval = V end})
    AFKTab:CreateToggle({Name = "🎲 Randomize", CurrentValue = Config.AntiAFKRandom, Callback = function(V) Config.AntiAFKRandom = V end})
    AFKTab:CreateButton({Name = "🧪 Test Input", Callback = function()
        sendAntiAFKInput(); Notify("AFK", "🧪", "Sent", 2)
    end})

    AFKTab:CreateSection("🎬 AFK Action")
    AFKTab:CreateToggle({Name = "🎬 AFK Action [Ctrl+Alt+J]", CurrentValue = Config.AFKActionEnabled, Callback = function(V)
        Config.AFKActionEnabled = V
        if V then StartAFKAction() else StopAFKAction() end
        Notify("AFKA", "🎬", V and "ON" or "OFF", 2)
    end})
    AFKTab:CreateDropdown({Name = "🎬 Mode",
        Options = {"🖱️ Mouse Move", "🚶 Small Walk", "📷 Camera Rotate", "🎲 Random"},
        CurrentOption = "🖱️ Mouse Move",
        Callback = function(opt)
            opt = type(opt) == "table" and opt[1] or opt
            if opt == "🖱️ Mouse Move" then Config.AFKActionMode = "Mouse"
            elseif opt == "🚶 Small Walk" then Config.AFKActionMode = "Walk"
            elseif opt == "📷 Camera Rotate" then Config.AFKActionMode = "Camera"
            elseif opt == "🎲 Random" then Config.AFKActionMode = "Random" end
        end
    })
    AFKTab:CreateSlider({Name = "⏱️ Interval", Range = {5, 120}, Increment = 5, Suffix = "s",
        CurrentValue = Config.AFKActionInterval, Callback = function(V) Config.AFKActionInterval = V end})
    AFKTab:CreateToggle({Name = "🎲 Randomize", CurrentValue = Config.AFKActionRandom, Callback = function(V) Config.AFKActionRandom = V end})
    AFKTab:CreateButton({Name = "🎬 Test Action", Callback = function()
        DoAFKAction(); Notify("AFKA", "🎬", "Sent", 2)
    end})

    AFKTab:CreateSection("🦘 AFK Jump")
    AFKTab:CreateToggle({Name = "🦘 AFK Jump", CurrentValue = Config.AFKJumpEnabled, Callback = function(V)
        Config.AFKJumpEnabled = V
        if V then StartAFKJump() else StopAFKJump() end
        Notify("AFKJ", "🦘", V and "ON" or "OFF", 2)
    end})
    AFKTab:CreateSlider({Name = "⏱️ Interval", Range = {5, 120}, Increment = 5, Suffix = "s",
        CurrentValue = Config.AFKJumpInterval, Callback = function(V) Config.AFKJumpInterval = V end})
    AFKTab:CreateButton({Name = "🦘 Jump Now", Callback = function() DoJump(); Notify("Jump", "🦘", "Jumped", 1) end})

    AFKTab:CreateSection("🔄 Auto Respawn")
    AFKTab:CreateToggle({Name = "🔄 Auto Respawn [O]", CurrentValue = Config.AutoRespawn, Callback = function(V)
        Config.AutoRespawn = V; Notify("AR", "🔄", V and "ON" or "OFF", 2)
    end})
    AFKTab:CreateSlider({Name = "⏱️ Delay", Range = {0.5, 10}, Increment = 0.5, Suffix = "s",
        CurrentValue = Config.RespawnDelay, Callback = function(V) Config.RespawnDelay = V end})
    AFKTab:CreateInput({Name = "🔤 Button Text", CurrentValue = Config.RespawnButtonText,
        PlaceholderText = "respawn", RemoveTextAfterFocusLost = false,
        Callback = function(Text) Config.RespawnButtonText = Text; S.RespawnCacheTime = 0 end})
    AFKTab:CreateButton({Name = "🔍 Find Button", Callback = function()
        S.RespawnCacheTime = 0
        local btn = findRespawnButton()
        if btn then Notify("AR", "🔍", btn:GetFullName(), 3)
        else Notify("ARF", "❌", "Not found", 3) end
    end})

    AFKTab:CreateSection("🔒 Lock Position")
    AFKTab:CreateToggle({Name = "🔒 Lock Position [Ctrl+Alt+L]", CurrentValue = false, Callback = function(V)
        if V then
            local ok = lockPosition()
            if ok then Notify("Lock", "🔒", "Locked", 3) else Notify("LockF", "❌", "Failed", 3) end
        else unlockPosition(); Notify("Lock", "🔓", "Unlocked", 2) end
    end})
    AFKTab:CreateSlider({Name = "📏 Tolerance", Range = {0.1, 10}, Increment = 0.1,
        CurrentValue = Config.LockPositionTolerance, Callback = function(V) Config.LockPositionTolerance = V end})
    AFKTab:CreateButton({Name = "📍 Lock Here Now", Callback = function()
        if lockPosition() then Notify("Lock", "🔒", "Locked here", 2) end
    end})
    AFKTab:CreateButton({Name = "🔄 Update Lock", Callback = function()
        if updateLockPosition() then Notify("Lock", "🔄", "Updated", 2) end
    end})
    AFKTab:CreateButton({Name = "🔓 Unlock", Callback = function()
        unlockPosition(); Notify("Lock", "🔓", "Unlocked", 2)
    end})

    AFKTab:CreateSection("🔌 Auto Reconnect")
    AFKTab:CreateToggle({Name = "🔌 Auto Reconnect", CurrentValue = Config.AutoReconnect, Callback = function(V)
        Config.AutoReconnect = V; Notify("RC", "🔌", V and "ON" or "OFF", 2)
    end})

    AFKTab:CreateSection("📊 AFK Stats")
    local afkStatsLabel = AFKTab:CreateLabel("Loading...")
    safeLoop(function()
        if afkStatsLabel and afkStatsLabel.Set then
            afkStatsLabel:Set(string.format(
                "🛡️ Anti-AFK: %d\n🎬 Action: %d (Mode: %s)\n🦘 Jump: %d\n🔄 Respawn: %d\n🔒 Lock: %s (Resets: %d)",
                S.AFKCount or 0, S.AFKActionCount or 0, Config.AFKActionMode or "Mouse",
                S.AFKJumpCount or 0, S.RespawnCount or 0,
                S.LockPosition and "ON" or "OFF", S.LockResetCount or 0))
        end
    end, 1)

    -- ═══════════════════════════════════════════════════════════════════════════
    -- 🏦 AUTO BANK: show cash, walk to ATM, deposit, then walk back
    -- ═══════════════════════════════════════════════════════════════════════════
    local BankTab = Window:CreateTab("🏦 Bank", 4483362458)
    local BankConfig = {
        Enabled = false,
        CashTrigger = 5000, -- ចាប់ផ្តើមទៅ ATM ពេល Cash ដល់កម្រិតនេះ
        KeepCash = 0,
        Interval = 3,
        Busy = false,
    }
    _G.MEGA_Persist("Bank", BankConfig, {"Enabled","CashTrigger","KeepCash","Interval"})

    local BankRemote
    pcall(function()
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        BankRemote = remotes and remotes:FindFirstChild("BankRequest")
        if not BankRemote then
            local re = ReplicatedStorage:FindFirstChild("RemoteEvents")
            local nested = re and re:FindFirstChild("Remotes")
            BankRemote = (nested and nested:FindFirstChild("BankRequest"))
                or (re and re:FindFirstChild("BankRequest"))
        end
    end)

    local function bankGetState()
        if not BankRemote then return nil end
        local ok, success, state = pcall(function()
            return BankRemote:InvokeServer("GetState")
        end)
        if ok and success and typeof(state) == "table" then return state end
        return nil
    end

    local function bankDeposit(amount)
        if not BankRemote then return false, "BankRequest remote not found" end
        local ok, success, result = pcall(function()
            return BankRemote:InvokeServer("Deposit", {Amount = amount})
        end)
        return ok and success == true, result
    end

    local function bankFindNearestATM()
        local hrp = GetHRP()
        if not hrp then return nil end
        local bestPart, bestDistance
        for i = 1, 6 do
            local atm = workspace:FindFirstChild(string.format("ATM%02d", i), true)
            local keyboard = atm and atm:FindFirstChild("Keyboard")
            if keyboard and keyboard:IsA("BasePart") then
                local distance = (hrp.Position - keyboard.Position).Magnitude
                if not bestDistance or distance < bestDistance then
                    bestPart, bestDistance = keyboard, distance
                end
            end
        end
        return bestPart
    end

    local bankStatus = BankTab:CreateLabel("💵 Cash: checking... | 🏦 Bank: checking...")
    BankTab:CreateToggle({Name = "🏦 Auto Walk to Bank", CurrentValue = false, Callback = function(V)
        BankConfig.Enabled = V
        Notify("Auto Bank", "🏦", V and "ON — will walk to ATM" or "OFF", 2)
    end})
    BankTab:CreateInput({Name = "💰 Cash Trigger (go bank at)", CurrentValue = "5000",
        PlaceholderText = "5000", RemoveTextAfterFocusLost = false,
        Callback = function(Text)
            local n = tonumber(Text)
            if n and n >= 1 then BankConfig.CashTrigger = math.floor(n) end
        end})
    BankTab:CreateInput({Name = "💵 Keep Cash in Hand", CurrentValue = "0",
        PlaceholderText = "0", RemoveTextAfterFocusLost = false,
        Callback = function(Text)
            local n = tonumber(Text)
            if n and n >= 0 then BankConfig.KeepCash = math.floor(n) end
        end})
    BankTab:CreateSlider({Name = "⏱️ Check Interval", Range = {3, 15}, Increment = 1,
        Suffix = "s", CurrentValue = 3, Callback = function(V) BankConfig.Interval = V end})

    local function bankWalkAndDeposit()
        if BankConfig.Busy or S.IsBusy or S.IsShopping or not Loops.Running then return end
        BankConfig.Busy = true
        local previousBusy = S.IsBusy
        local previousAction = S.CurrentAction
        local originalPosition = GetPosition()
        local successWalk = false

        -- Pause MEGA automation while travelling, depositing and returning.
        S.BankPaused = true
        S.IsBusy = true
        S.CurrentAction = "🏦 Going to Bank"

        local ok, err = pcall(function()
            local keyboard = bankFindNearestATM()
            if not keyboard then
                Notify("Auto Bank", "❌", "រកមិនឃើញ ATM01–ATM06 / Keyboard", 4)
                return
            end

            Notify("Auto Bank", "⏸️", "ផ្អាក Auto ទាំងអស់ — កំពុងដើរទៅ ATM", 3)
            successWalk = walkToCore(keyboard.Position + Vector3.new(0, 0, 4), 90, nil, 0, 5)
            if not successWalk then
                Notify("Auto Bank", "⚠️", "ដើរទៅ ATM មិនដល់ទេ", 3)
                return
            end

            task.wait(0.5)
            pcall(function() BankRemote:InvokeServer("Open") end)
            task.wait(0.4)

            local state = bankGetState()
            local cash = state and tonumber(state.Cash) or 0
            local amount = math.max(0, math.floor(cash - BankConfig.KeepCash))
            if amount >= 1 then
                local depositOK, depositResult = bankDeposit(amount)
                if depositOK then
                    Notify("Auto Bank", "✅", "ដាក់លុយ $" .. tostring(amount) .. " រួចរាល់", 3)
                else
                    Notify("Auto Bank", "❌", "ដាក់លុយមិនបាន: " .. tostring(depositResult), 4)
                end
            else
                Notify("Auto Bank", "ℹ️", "មិនមានលុយគ្រប់សម្រាប់ដាក់ទេ", 3)
            end
        end)

        if successWalk then task.wait(0.3); pcall(S.CloseXNow) end   -- ★ v20: ចុច X បិទផ្ទាំង Bank ក្រោយដាក់លុយ
        -- Return to the saved position before resuming any automation.
        if originalPosition and GetHRP() and successWalk and Loops.Running then
            S.CurrentAction = "🏦 Returning from Bank"
            Notify("Auto Bank", "🚶", "កំពុងដើរត្រឡប់ — Auto នៅតែផ្អាក", 2)
            local returnOK, returnResult = pcall(function()
                return walkToCore(originalPosition, 90, nil, 0, 5)
            end)
            if not returnOK or not returnResult then
                warn("[AutoBank] Return walk failed:", tostring(returnResult))
            end
        end

        if not ok then warn("[AutoBank] Error:", tostring(err)) end

        -- Resume only after the return walk has finished (or failed).
        S.IsBusy = previousBusy
        S.CurrentAction = previousAction or "IDLE"
        S.BankPaused = false
        BankConfig.Busy = false
        Notify("Auto Bank", "▶️", "ត្រឡប់រួច — Auto ដំណើរការវិញ", 3)
    end

    BankTab:CreateButton({Name = "🚶 Walk to ATM & Deposit Now", Callback = function()
        task.spawn(bankWalkAndDeposit)
    end})

    task.spawn(function()
        while Loops.Running do
            task.wait(BankConfig.Interval)
            if not Loops.Running then break end
            local state = bankGetState()
            if state then
                local cash = tonumber(state.Cash) or 0
                local bankCash = tonumber(state.Bank) or tonumber(state.BankCash) or 0
                if bankStatus and bankStatus.Set then
                    bankStatus:Set(string.format(
                        "💵 Cash in hand: $%s\n🏦 Bank balance: $%s\n🎯 Auto Bank trigger: $%s",
                        tostring(math.floor(cash)), tostring(math.floor(bankCash)),
                        tostring(math.floor(BankConfig.CashTrigger))))
                end
                if BankConfig.Enabled and not BankConfig.Busy
                    and cash >= BankConfig.CashTrigger
                    and cash > BankConfig.KeepCash
                    and not S.IsBusy and not S.IsShopping then
                    task.spawn(bankWalkAndDeposit)
                end
            elseif bankStatus and bankStatus.Set then
                bankStatus:Set("🏦 Bank state unavailable — check BankRequest")
            end
        end
    end)

    local DebugTab = Window:CreateTab("🔧 Debug", 4483362458)
    DebugTab:CreateToggle({Name = "🔍 Debug Logs", CurrentValue = Config.Debug, Callback = function(V) Config.Debug = V end})
    DebugTab:CreateButton({Name = "📊 Check All", Callback = function()
        print("═══ MEGA v" .. Config.ScriptVersion .. " ═══")
        print("Crop:", Config.SelectedCrop, "| Plants:", #getMyPlants(), "| Ready:", #getHarvestPrompts())
        print("Water:", getWaterPercent() .. "%", "| Seeds:", getSeedCount(Config.SelectedCrop), "| Money:", getMoney())
        print("Custom:", #Config.CustomPositions, "| UseCustom:", Config.UseCustomPositions)
        print("AutoEat:", Config.AutoEat, "| AutoDrink:", Config.AutoDrink)
        print("AntiAFK:", Config.AntiAFKEnabled, "| AFKAction:", Config.AFKActionEnabled, "| AFKJump:", Config.AFKJumpEnabled)
        print("AutoRespawn:", Config.AutoRespawn, "| Lock:", S.LockPosition, "| AutoReconnect:", Config.AutoReconnect)
        print("MarketTrip cooldown:", os.clock() - (S.LastTripT or 0))
        print("HarvestBase:", S.HarvestBase)
        Notify("Debug", "📊", "See F9", 3)
    end})
    DebugTab:CreateButton({Name = "🔄 Reset Stats", Callback = function()
        S.PlantedCount = 0; S.HarvestedCount = 0; S.WateredCount = 0
        S.SoldCount = 0; S.BoughtCount = 0; S.Cycles = 0
        S.TendCount = 0; S.PatrolCount = 0; S.RefillCount = 0; S.FullRefillCount = 0
        S.EatCount = 0; S.DrinkCount = 0
        S.AFKCount = 0; S.AFKActionCount = 0; S.AFKJumpCount = 0; S.RespawnCount = 0
        S.HarvestBase = 0; S.PendingHarvest = {}; S.PendingHarvestT = {}; S.SellBlindFails = 0; S.InventoryFull = false
        Notify("Debug", "🔄", "Stats reset", 2)
    end})
    DebugTab:CreateButton({Name = "🛒 Test Buy 1", Callback = function() task.spawn(function() doBuySeed(Config.BuyCrop, 1) end) end})
    DebugTab:CreateButton({Name = "🍔 Test Eat", Callback = function()
        task.spawn(function() useItem(Config.EatItemName); S.EatCount = S.EatCount + 1 end)
    end})
    DebugTab:CreateButton({Name = "💧 Test Drink", Callback = function()
        task.spawn(function() useItem(Config.DrinkItemName); S.DrinkCount = S.DrinkCount + 1 end)
    end})
    DebugTab:CreateButton({Name = "🎬 Test AFK Action", Callback = function() DoAFKAction() end})
    DebugTab:CreateButton({Name = "🦘 Test Jump", Callback = function() DoJumpMulti(2) end})
    DebugTab:CreateButton({Name = "🛡️ Test Anti-AFK", Callback = function() sendAntiAFKInput() end})
    DebugTab:CreateButton({Name = "🌱 Show Plant Markers", Callback = function()
        showPlantMarkers(); Config.ShowPlantPositions = true; saveAll()
    end})

    -- ═══════════════════════════════════════════════════════════════════════════
    -- KEYBINDS
    -- ═══════════════════════════════════════════════════════════════════════════
    conn(UserInputService.InputBegan):Connect(function(input, gp)
        if gp then return end
        if not Loops.Running then return end
        local k = input.KeyCode
        local ctrl = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
        local shift = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
        local alt = UserInputService:IsKeyDown(Enum.KeyCode.LeftAlt) or UserInputService:IsKeyDown(Enum.KeyCode.RightAlt)

        if ctrl and k == Enum.KeyCode.M and not shift then
            if _G.MEGA_MobileFrame then
                _G.MEGA_MobileFrame.Visible = not _G.MEGA_MobileFrame.Visible
                Notify("Mobile", "📱", _G.MEGA_MobileFrame.Visible and "Shown" or "Hidden", 2)
            end
            return
        end

        if ctrl and shift and k == Enum.KeyCode.M then
            task.spawn(removeLastCustomPosition); return
        end

        if ctrl and alt and k == Enum.KeyCode.J then
            Config.AFKActionEnabled = not Config.AFKActionEnabled
            if Config.AFKActionEnabled then StartAFKAction() else StopAFKAction() end
            Notify("AFKA", "🎬", Config.AFKActionEnabled and "ON" or "OFF", 2)
            return
        elseif ctrl and alt and k == Enum.KeyCode.L then
            if S.LockPosition then unlockPosition(); Notify("Lock", "🔓", "Unlocked", 2)
            else if lockPosition() then Notify("Lock", "🔒", "Locked", 2) end end
            return
        elseif ctrl and shift and k == Enum.KeyCode.B then
            task.spawn(function() doBuySeedWithWalk(Config.BuyCrop, Config.BuyAmount or 10, true) end)
            return
        elseif ctrl and k == Enum.KeyCode.F then
            Config.FullCycle = not Config.FullCycle
            Config.AutoPlant = false; Config.AutoHarvest = false; Config.AutoWater = false; Config.AutoPatrol = false
            Notify("Cycle", "🚀", Config.FullCycle and "ON" or "OFF", 2)
            return
        elseif ctrl and k == Enum.KeyCode.B then
            Config.AutoPatrol = not Config.AutoPatrol
            if Config.AutoPatrol then Config.FullCycle = false; Config.AutoPlant = false; Config.AutoHarvest = false; Config.AutoWater = false end
            Notify("Patrol", "🚶", Config.AutoPatrol and "ON" or "OFF", 2)
            return
        elseif ctrl and k == Enum.KeyCode.G then task.spawn(addCustomPosition); return
        elseif ctrl and k == Enum.KeyCode.C then task.spawn(doFullCycle6); return
        elseif ctrl and k == Enum.KeyCode.P then task.spawn(doPlant6, true); return
        elseif ctrl and k == Enum.KeyCode.H then task.spawn(doHarvest6, true); return
        elseif ctrl and k == Enum.KeyCode.W then task.spawn(doWater); return
        elseif ctrl and k == Enum.KeyCode.R then task.spawn(refillTo100); return
        elseif ctrl and k == Enum.KeyCode.E then task.spawn(equipWateringcan); return
        elseif ctrl and k == Enum.KeyCode.D then task.spawn(function() tendPlants(300) end); return
        elseif ctrl and k == Enum.KeyCode.Z then
            local pos = GetPosition()
            if pos then POSITIONS.WateringZone = pos; saveAll(); updateAllVisuals(); Notify("Save", "📍", formatPos(pos), 3) end
            return
        elseif ctrl and k == Enum.KeyCode.T then
            teleportTo(POSITIONS.WateringZone); Notify("TP", "⚡", "Done", 2)
            return
        elseif ctrl and k == Enum.KeyCode.J then
            local pos = GetPosition()
            if pos then POSITIONS.SeedShop = pos; saveAll(); Notify("Save", "🛒", formatPos(pos), 3) end
            return
        end

        if ctrl then return end

        if k == Enum.KeyCode.N then
            Config.AutoEat = not Config.AutoEat
            Notify("Eat", "🍔", Config.AutoEat and "ON" or "OFF", 2)
        elseif k == Enum.KeyCode.M then
            Config.AutoDrink = not Config.AutoDrink
            Notify("Drink", "💧", Config.AutoDrink and "ON" or "OFF", 2)
        elseif k == Enum.KeyCode.H then
            S.AutoEquipWater = not S.AutoEquipWater
            if S.AutoEquipWater then S.AutoEquipSandwich = false; S.LastEquipWater = 0 end
            Notify("ShowWater", "💧", S.AutoEquipWater and "ON" or "OFF", 2)
        elseif k == Enum.KeyCode.J then
            S.AutoEquipSandwich = not S.AutoEquipSandwich
            if S.AutoEquipSandwich then S.AutoEquipWater = false; S.LastEquipSandwich = 0 end
            Notify("ShowSandwich", "🍔", S.AutoEquipSandwich and "ON" or "OFF", 2)
        elseif k == Enum.KeyCode.P then
            Config.AntiAFKEnabled = not Config.AntiAFKEnabled
            if Config.AntiAFKEnabled then startAntiAFK() else S.AFKRunning = false end
            Notify("AFK", "🛡️", Config.AntiAFKEnabled and "ON" or "OFF", 2)
        elseif k == Enum.KeyCode.O then
            Config.AutoRespawn = not Config.AutoRespawn
            Notify("AR", "🔄", Config.AutoRespawn and "ON" or "OFF", 2)
        end
    end)

    local function onWindowClosed()
        Loops.Running = false
        Config.FullCycle = false; Config.AutoPlant = false; Config.AutoHarvest = false; Config.AutoWater = false
        Config.AutoPatrol = false; Config.AutoBuySeed = false; Config.AutoSellCrop = false
        Config.AutoEat = false; Config.AutoDrink = false
        Config.AntiAFKEnabled = false; Config.AFKJumpEnabled = false; Config.AFKActionEnabled = false
        Config.AutoRespawn = false; Config.AutoReconnect = false; Config.AutoStartJob = false
        S.IsBusy = false; S.IsRefilling = false; S.IsCycleRunning = false; S.IsTending = false; S.IsShopping = false
        S.Consuming = false
        S.AutoEquipWater = false; S.AutoEquipSandwich = false
        S.WaterHoldStart = nil; S.SandwichHoldStart = nil
        S.AFKRunning = false; S.AFKJumpRunning = false; S.AFKActionRunning = false
        S.LockPosition = false
        if S.LockConnection then pcall(function() S.LockConnection:Disconnect() end); S.LockConnection = nil end
        if S.DiedConnection then pcall(function() S.DiedConnection:Disconnect() end); S.DiedConnection = nil end
        clearAllVisuals(); clearPlantMarkers()
        if _G.MEGA_ClearCustomSpotVisuals then pcall(_G.MEGA_ClearCustomSpotVisuals) end
        if _G.MEGA_FZClear then pcall(_G.MEGA_FZClear) end
        _G.MEGA_RayfieldWindow = nil
        S.DestroyMobileGUI()
        if _G.MEGA_GrowaPlant_Instance then _G.MEGA_GrowaPlant_Instance = nil end
    end
    pcall(function() if Window.SetClosedCallback then Window:SetClosedCallback(onWindowClosed) end end)
    end
    buildRayfieldUI()

    -- ═══════════════════════════════════════════════════════════════════════════
    -- STARTUP
    -- ═══════════════════════════════════════════════════════════════════════════
    print("╔══════════════════════════════════════════════════════════════╗")
    print("║  🌱 GrowaPlant MEGA v13.28 — Clean Edition                   ║")
    print("╠══════════════════════════════════════════════════════════════╣")
    print("║  ✅ Buy/Sell in batches · Replant after sell/buy             ║")
    print("║  ✅ remoteSellCrop partial sell, Slider Fail Cooldown        ║")
    print("║  ✅ readCropCount: Inventory/Attribute/Tool multi-source     ║")
    print("║  ✅ SellAll default = false (Sell at N works)                ║")
    print("║  ✅ ⚡ Auto Sell ALL (direct remote, no walking)             ║")
    print("║  ✅ Debug logs default OFF (toggle in 🔧 Debug tab)          ║")
    print("╚══════════════════════════════════════════════════════════════╝")

    task.spawn(function()
        task.wait(1)
        if not Loops.Running then return end
        if _G.MEGA_RefreshCustomSpots then pcall(_G.MEGA_RefreshCustomSpots) end
        if Config.ShowMarker or Config.ShowZoneSphere or Config.ShowWaypointBeam then
            updateAllVisuals()
        end
        if Config.ShowPlantPositions then showPlantMarkers() end
        if Config.AntiAFKEnabled then startAntiAFK() end
        if Config.AFKJumpEnabled then StartAFKJump() end
        if Config.AFKActionEnabled then StartAFKAction() end
    end)

    task.spawn(function()
        task.wait(2)
        if not Loops.Running then return end
        local msg = string.format(
            "✅ v13.28 Ready\n🍔 Eat: %s | 💧 Drink: %s\n🛡️ Anti-AFK: %s | 📦 Seeds: %d/%d",
            Config.AutoEat and "ON" or "OFF",
            Config.AutoDrink and "ON" or "OFF",
            Config.AntiAFKEnabled and "ON" or "OFF",
            getSeedCount(Config.SelectedCrop), Config.TargetPlantCount or 6)
        Notify("Start", "🌱 MEGA v13.28 🌱", msg, 8)
    end)
    end -- ★ v8: end scope block
end

local function RunAntiLag()
    -- ═══════════════════════════════════════════════════════════════
    -- ⚡ Roblox Ultimate Anti-Lag v1.5
    -- កាត់បន្ថយ lag: ក្រាហ្វិក, effects, textures, sounds, memory
    -- ✨ v1.5 New: Remove Cars / Players / Houses / Trees
    -- ═══════════════════════════════════════════════════════════════

    if _G.ULTIMATE_ANTILAG and _G.ULTIMATE_ANTILAG.Stop then
        pcall(_G.ULTIMATE_ANTILAG.Stop)
        task.wait(0.3)
    end

    local Players      = game:GetService("Players")
    local Lighting     = game:GetService("Lighting")
    local Workspace    = game:GetService("Workspace")
    local RunService   = game:GetService("RunService")
    local SoundService = game:GetService("SoundService")
    local Terrain      = Workspace:FindFirstChildOfClass("Terrain")
    local LocalPlayer  = Players.LocalPlayer

    -- ═════════ ការកំណត់ ═════════
    local Config = {
        -- ធម្មតា
        LowGraphics      = true,
        DisableShadows   = true,
        DisableLightFx   = true,
        SimplifyParts    = true,
        RemoveTextures   = true,
        DisableParticles = true,
        MuteSounds       = false,
        SimplifyWater    = true,
        FpsCap           = 999,
        AutoClean        = true,
        GcInterval       = 60,
        Debug            = false,

        -- ★ v1.5: ដករបស់ធំៗ
        RemoveCars       = true,   -- រថយន្ត / យានជំនិះ
        RemovePlayers    = true,   -- អ្នកលេងផ្សេង (client-side)
        RemoveHouses     = true,   -- ផ្ទះ / អគារ
        RemoveTrees      = true,   -- ដើមឈើ / ព្រៃ / រុក្ខជាតិ

        -- ★ v1.5: KeepOnly = លុបអ្វីៗទាំងអស់ក្នុង Workspace លើកលែងតែឈ្មោះក្នុងបញ្ជី (ត្រូវនឹងផ្នែកណាមួយនៃឈ្មោះ)
        KeepOnly         = true,
        KeepFlat         = true,   -- ★ រក្សា Part រាបស្មើធំៗ (ផ្លូវ Material ណាក៏បាន)
        KeepRoads        = true,   -- ★ រក្សាផ្លូវ/ចិញ្ចើមផ្លូវ (Part ដែល Material = Asphalt/Pavement/Concrete/Cobblestone/Brick ហើយរាបស្មើ)
        KeepPrompts      = true,   -- ★ merged: រក្សា ProximityPrompt (ហាង/ការងារ/ច្រូត) ឲ្យ GrowaPlant រកឃើញ
        KeepOnlyNames    = {"Farmer", "Overpass", "Flyover", "Ramp", "Stair", "Walkway", "Road", "Street", "Sidewalk", "Asphalt", "Crosswalk", "Pavement", "Highway", "Bridge", "Baseplate", "CarPaintColor", "GrowaPlant", "GrowaPlantField", "Watermelon", "Melon", "Tomato", "Corn", "Strawberry", "Carrot", "Fruit", "Crop", "Seed", "Harvest"},   -- ត្រូវនឹង GrowaPlantField1, 2, 3, 4 ... ; បន្ថែមឈ្មោះដីនៅទីនេះបើធ្លាក់

        -- ★ Safe Zone: តំបន់ជុំវិញអ្នកដែលមិនត្រូវលុប (កាំជា studs ដើរតាមអ្នក)
        SafeZone         = true,
        SafeZoneSize     = 150,   -- ប្តូរបាន៖ ប៊ូតុង - / + លើអេក្រង់ ឬ _G.ULTIMATE_ANTILAG.SetZoneSize(300)
        ZoneRefreshDist  = 25,

        -- ★ v1.6: រក្សា ATM (ATM01, ATM02, ...) ជានិច្ច មិនឲ្យ Zone/KeepOnly លុប
        KeepATM          = true,

        -- ★ Keyword list (case-insensitive)
        CarKeywords   = {"car","vehicle","truck","bus","bike","motorcycle","boat","plane",
                         "helicopter","train","cart","wagon","scooter","taxi","jeep","van"},
        HouseKeywords = {"house","home","building","apartment","mansion","hut","cabin",
                         "tower","shop","store","bank","office","hotel","restaurant"},
        TreeKeywords  = {"tree","forest","bush","plant","grass","leaf","leaves","branch",
                         "wood","log","palm","oak","pine","willow","shrub","cactus","flower"},

        -- ការពារ (មិនដក)
        SafeKeywords  = {"baseplate","spawn","terrain","character","player","camera",
                         "grasspart","field","farm","job","plant","seed","crop","tool"},
        MinSize       = 3,         -- Model ត្រូវ ≥ size នេះ (studs) ទើបដក
        MaxSize       = 500,       -- Model ធំជាងនេះ = map (មិនដក)
    }

    -- ★ Save Zone: រក្សាទុក SafeZone / SafeZoneSize តាមគណនី
    local ZONE_FILE = "AntiLag_Zone_" .. tostring(LocalPlayer.UserId) .. ".json"
    local function saveZone()
        pcall(function()
            if writefile then
                writefile(ZONE_FILE, game:GetService("HttpService"):JSONEncode({
                    SafeZone = Config.SafeZone, SafeZoneSize = Config.SafeZoneSize,
                }))
            end
        end)
    end
    pcall(function()
        if isfile and readfile and isfile(ZONE_FILE) then
            local d = game:GetService("HttpService"):JSONDecode(readfile(ZONE_FILE))
            if type(d.SafeZoneSize) == "number" then Config.SafeZoneSize = math.clamp(math.floor(d.SafeZoneSize), 25, 2000) end
            if type(d.SafeZone) == "boolean" then Config.SafeZone = d.SafeZone end
        end
    end)

    local connections = {}
    local running = true
    local processed = setmetatable({}, {__mode = "k"})
    local Snap = { Disabled = {}, Detached = {}, Lighting = {}, Terrain = {}, Graphics = nil }

    local function safe(f, ...)
        local ok, err = pcall(f, ...)
        if not ok and Config.Debug then warn("[AntiLag]", err) end
        return ok
    end

    local function snapProp(inst, prop)
        local t = Snap.Disabled[inst]; if not t then t = {}; Snap.Disabled[inst] = t end
        if t[prop] == nil then
            local ok, v = pcall(function() return inst[prop] end)
            if ok then t[prop] = v end
        end
    end

    local function snapLight(prop)
        if Snap.Lighting[prop] == nil then
            local ok, v = pcall(function() return Lighting[prop] end)
            if ok then Snap.Lighting[prop] = v end
        end
    end

    local function snapTerrain(prop)
        if Terrain and Snap.Terrain[prop] == nil then
            local ok, v = pcall(function() return Terrain[prop] end)
            if ok then Snap.Terrain[prop] = v end
        end
    end

    local function detach(inst)
        if not inst or not inst.Parent then return end
        if not Snap.Detached[inst] then Snap.Detached[inst] = inst.Parent end
        safe(function() inst.Parent = nil end)
    end

    -- ═════════ ★ v1.5: Detection ═════════
    local function nameMatches(name, list)
        if not name then return false end
        local lower = name:lower()
        for _, kw in ipairs(list) do
            if lower:find(kw, 1, true) then return true end
        end
        return false
    end

    local function isPlayerCharacter(inst)
        local current = inst
        while current and current ~= Workspace do
            if current:IsA("Model") and Players:GetPlayerFromCharacter(current) then return true end
            current = current.Parent
        end
        return false
    end

    local function modelSize(model)
        local ok, cf, size = pcall(function()
            local _, s = model:GetBoundingBox(); return s
        end)
        if ok and size then return size end
        return nil
    end

    local function isSafe(inst)
        local lower = (inst.Name or ""):lower()
        for _, kw in ipairs(Config.SafeKeywords) do
            if lower:find(kw, 1, true) then return true end
        end
        return false
    end

    local function detectCar(inst)
        if not Config.RemoveCars then return false end
        if inst:IsA("VehicleSeat") or inst:IsA("VehicleWheel") then return true end
        if inst:IsA("Model") then
            if isSafe(inst) then return false end
            if nameMatches(inst.Name, Config.CarKeywords) then
                local size = modelSize(inst)
                if size and (size.X >= Config.MinSize or size.Z >= Config.MinSize) and size.Magnitude < Config.MaxSize then
                    return true
                end
            end
            -- Check seats
            local seat = inst:FindFirstChildWhichIsA("VehicleSeat", true)
            if seat then
                local occ = seat.Occupant
                if occ and occ.Parent == LocalPlayer.Character then return false end -- ★ ឡានដែលអ្នកកំពុងបើក
                return true
            end
        end
        return false
    end

    local function detectHouse(inst)
        if not Config.RemoveHouses then return false end
        if not inst:IsA("Model") then return false end
        if isSafe(inst) then return false end
        if not nameMatches(inst.Name, Config.HouseKeywords) then return false end
        local size = modelSize(inst)
        if not size then return false end
        if size.Magnitude > Config.MaxSize then return false end
        -- ផ្ទះធម្មតា = ធំជាង 10 studs
        if size.X >= 10 and size.Y >= 8 and size.Z >= 10 then return true end
        return false
    end

    local function detectTree(inst)
        if not Config.RemoveTrees then return false end
        if not inst:IsA("Model") then return false end
        if isSafe(inst) then return false end
        if not nameMatches(inst.Name, Config.TreeKeywords) then return false end
        local size = modelSize(inst)
        if size and size.Magnitude < Config.MaxSize then return true end
        return false
    end

    local function hidePlayerCharacter(char)
        if not char or char == LocalPlayer.Character then return end
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("BasePart") then
                if d.LocalTransparencyModifier < 1 then
                    snapProp(d, "LocalTransparencyModifier")
                    safe(function() d.LocalTransparencyModifier = 1 end)
                end
            elseif d:IsA("Decal") then
                snapProp(d, "Transparency")
                safe(function() d.Transparency = 1 end)
            end
        end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            snapProp(hum, "DisplayDistanceType")
            snapProp(hum, "HealthDisplayDistance")
            snapProp(hum, "NameDisplayDistance")
            safe(function()
                hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
                hum.HealthDisplayDistance = 0
                hum.NameDisplayDistance = 0
            end)
        end
    end

    local function hideAllOtherPlayers()
        if not Config.RemovePlayers then return end
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character then hidePlayerCharacter(p.Character) end
        end
    end

    -- ═════════ ★ v1.5: KeepOnly ═════════
    -- ★ ផ្លូវឈ្មោះ "Part": រក្សាតាម Material + រាងផ្ទះរាបស្មើ (ផ្លូវ/ចិញ្ចើមផ្លូវ)
    local KeepMaterials = {
        [Enum.Material.Asphalt] = true, [Enum.Material.Pavement] = true, [Enum.Material.Concrete] = true,
        [Enum.Material.Cobblestone] = true, [Enum.Material.Brick] = true,
    }
    local npcFarmerCache = setmetatable({}, {__mode = "k"})
    local function isRoadPart(inst)
        if not Config.KeepRoads or not inst or not inst:IsA("BasePart") then return false end
        if not inst.CanCollide or inst.Transparency >= 0.95 then return false end
        local sz = inst.Size
        local footprint = sz.X * sz.Z
        local longest = math.max(sz.X, sz.Z)
        if KeepMaterials[inst.Material] then
            return sz.Y <= 5 and longest >= 6 and footprint >= 24
        end
        if not Config.KeepFlat then return false end
        -- ផ្លូវ/ចិញ្ចើមផ្លូវ ឈ្មោះ "Part"
        if inst.Name == "Part" then
            return sz.Y <= 5 and longest >= 6 and footprint >= 40
        end
        -- Part រាបស្មើធំៗ ឬ ស្ពាន/ផ្លូវឡើងក្រាស់
        local isFlat = sz.Y <= 3 and longest >= 12 and footprint >= 60
        local isBridge = sz.Y <= 8 and math.max(longest, sz.Y) >= 25 and footprint >= 100
        return isFlat or isBridge
    end

    -- ★ v1.6: ATM = Model/Part/Folder ឈ្មោះ "ATM", "ATM01", "ATM_2" ... (មិនប៉ះឈ្មោះដែលមាន "atm" នៅកណ្តាល ដូចជា Atmosphere)
    local function isATM(inst)
        if not Config.KeepATM or not inst then return false end
        if not (inst:IsA("Model") or inst:IsA("BasePart") or inst:IsA("Folder")) then return false end
        return inst.Name:lower():match("^atm[%s_%-]*%d*$") ~= nil
    end

    local function isKeepName(inst)
        if isATM(inst) then return true end -- ★ v1.6: ATM + កូនៗរបស់វា ត្រូវរក្សា
        for _, k in ipairs(Config.KeepOnlyNames) do
            if inst.Name:lower():find(k:lower(), 1, true) then return true end
        end
        -- ★ NPC FARMER: label "FARMER" លើក្បាល ឬ Model NPC ដែលមាន label នោះ
        if inst:IsA("TextLabel") then
            if (inst.Text or ""):lower():find("farmer", 1, true) then return true end
        elseif inst:IsA("Model") and inst:FindFirstChildOfClass("Humanoid") then
            local c = npcFarmerCache[inst]
            if c == nil then
                c = false
                for _, d in ipairs(inst:GetDescendants()) do
                    if d:IsA("TextLabel") and (d.Text or ""):lower():find("farmer", 1, true) then c = true; break end
                end
                npcFarmerCache[inst] = c
            end
            if c then return true end
        end
        return isRoadPart(inst)
    end

    local function isInsideKeepName(inst)
        local cur = inst
        while cur and cur ~= Workspace do
            if isKeepName(cur) then return true end
            cur = cur.Parent
        end
        return false
    end

    local function isSystemKept(inst)
        if inst:IsA("Terrain") or inst:IsA("Camera") then return true end
        return inst:IsA("Model") and Players:GetPlayerFromCharacter(inst) ~= nil
    end

    local function isInsideKept(inst)
        local cur = inst
        while cur and cur ~= Workspace do
            if isKeepName(cur) or isSystemKept(cur) then return true end
            cur = cur.Parent
        end
        return false
    end

    local function hasDetachedAncestor(inst)
        local cur = inst.Parent
        while cur do
            if Snap.Detached[cur] then return true end
            cur = cur.Parent
        end
        return false
    end

    local PromptWords = {"job","seed","shop","market","sell","buy","plant","harvest","water","start","work"}
    local function isKeepPrompt(d)
        if not Config.KeepPrompts or not d:IsA("ProximityPrompt") then return false end
        local pn = d.Parent and d.Parent.Name or ""
        local gn = (d.Parent and d.Parent.Parent) and d.Parent.Parent.Name or ""
        local t = ((d.ActionText or "") .. " " .. (d.ObjectText or "") .. " " .. d.Name .. " " .. pn .. " " .. gn):lower()
        for _, w in ipairs(PromptWords) do
            if t:find(w, 1, true) then return true end
        end
        return false
    end

    local function containsKept(inst)
        for _, d in ipairs(inst:GetDescendants()) do
            if isKeepName(d) or isKeepPrompt(d) then return true end
        end
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character and p.Character:IsDescendantOf(inst) then return true end
        end
        return inst:FindFirstChildWhichIsA("Terrain", true) ~= nil
            or inst:FindFirstChildWhichIsA("Camera", true) ~= nil
    end

    -- ★ Safe Zone: តំបន់ជុំវិញអ្នកដែលមិនត្រូវលុប
    local purgeN = 0
    local function zoneCenter()
        local c = LocalPlayer.Character
        local r = c and c:FindFirstChild("HumanoidRootPart")
        return r and r.Position or nil
    end

    -- return: (នៅក្នុងតំបន់?, ទំហំ)
    local function zoneKeeps(inst, center)
        if not Config.SafeZone then return false end
        center = center or zoneCenter()
        if not center then return false end
        local pos, diameter
        if inst:IsA("BasePart") then
            pos, diameter = inst.Position, inst.Size.Magnitude
        elseif inst:IsA("Model") then
            local ok, cf, sz = pcall(inst.GetBoundingBox, inst)
            if not ok then return false end
            pos, diameter = cf.Position, sz.Magnitude
        else
            return false
        end
        return (pos - center).Magnitude - diameter / 2 <= Config.SafeZoneSize, diameter
    end

    local function shouldPurge(inst)
        if not inst.Parent or hasDetachedAncestor(inst) then return false end
        if isATM(inst) then return false end -- ★ v1.6: ATM រក្សាជានិច្ច
        if Config.SafeZone then
            if zoneKeeps(inst) then return false end
            if inst:IsA("Folder") and #inst:GetChildren() > 0 then return false end -- ចូលទៅពិនិត្យខាងក្នុង
        end
        if isInsideKept(inst) then return false end
        return not containsKept(inst)
    end

    local function purgeChildren(parent)
        for _, child in ipairs(parent:GetChildren()) do
            if not running then return end
            purgeN += 1
            if purgeN % 150 == 0 then task.wait() end
            if shouldPurge(child) then
                detach(child)
            elseif not isInsideKept(child) then
                local keeps, diameter = zoneKeeps(child)
                if not (keeps and diameter and diameter < 400) then purgeChildren(child) end
            end
        end
    end

    -- ═════════ ក្រាហ្វិក ═════════
    local function applyGraphics()
        if Config.LowGraphics then
            if Snap.Graphics == nil then
                safe(function() Snap.Graphics = settings().Rendering.QualityLevel end)
            end
            safe(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
        end
        if Config.DisableShadows then
            snapLight("GlobalShadows")
            safe(function() Lighting.GlobalShadows = false end)
        end
        snapLight("FogEnd")
        safe(function() Lighting.FogEnd = 9e9 end)

        if Terrain and Config.SimplifyWater then
            for _, p in ipairs({"WaterWaveSize","WaterWaveSpeed","WaterReflectance","WaterTransparency","Decoration"}) do
                snapTerrain(p)
            end
            safe(function()
                Terrain.WaterWaveSize = 0
                Terrain.WaterWaveSpeed = 0
                Terrain.WaterReflectance = 0
                Terrain.WaterTransparency = 1
                Terrain.Decoration = false
            end)
        end

        if Config.FpsCap and Config.FpsCap > 0 and setfpscap then
            safe(setfpscap, Config.FpsCap)
        end
    end

    -- ═════════ សម្អាត instance ═════════
    local function clean(inst)
        if processed[inst] then return end
        processed[inst] = true
        if inst:IsDescendantOf(Workspace) and isInsideKeepName(inst) then return end -- ★ មិនប៉ះ GrowaPlantField
        local isPlayer = isPlayerCharacter(inst)

        -- ★ v1.5: Model-level checks មុនគេ
        if not Config.KeepOnly and inst:IsA("Model") and not isPlayer then
            if detectCar(inst) or detectHouse(inst) or detectTree(inst) then
                detach(inst)
                return
            end
        end

        if inst:IsA("BasePart") then
            if Config.SimplifyParts and not isPlayer then
                snapProp(inst, "Reflectance"); snapProp(inst, "CastShadow"); snapProp(inst, "Material")
                safe(function()
                    inst.Reflectance = 0
                    inst.CastShadow = false
                    if inst.Material == Enum.Material.Neon
                    or inst.Material == Enum.Material.ForceField
                    or inst.Material == Enum.Material.Glass then
                        inst.Material = Enum.Material.SmoothPlastic
                    end
                end)
            end
            return
        end

        if Config.RemoveTextures then
            if inst:IsA("Decal") or inst:IsA("Texture") then
                if not isPlayer then snapProp(inst, "Transparency"); safe(function() inst.Transparency = 1 end) end
                return
            elseif inst:IsA("SurfaceAppearance") then
                if not isPlayer then detach(inst) end
                return
            end
        end

        if Config.DisableParticles and (inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam")
            or inst:IsA("Fire") or inst:IsA("Smoke") or inst:IsA("Sparkles")) then
            snapProp(inst, "Enabled"); safe(function() inst.Enabled = false end)
            return
        end

        if Config.DisableLightFx and (inst:IsA("BloomEffect") or inst:IsA("BlurEffect") or inst:IsA("SunRaysEffect")
            or inst:IsA("ColorCorrectionEffect") or inst:IsA("DepthOfFieldEffect") or inst:IsA("Atmosphere")) then
            snapProp(inst, "Enabled"); safe(function() inst.Enabled = false end)
            if inst:IsA("Atmosphere") then snapProp(inst, "Density"); safe(function() inst.Density = 0 end) end
            return
        end

        if Config.DisableLightFx and (inst:IsA("PointLight") or inst:IsA("SpotLight") or inst:IsA("SurfaceLight")) then
            snapProp(inst, "Enabled"); safe(function() inst.Enabled = false end)
            return
        end

        if Config.DisableLightFx and inst:IsA("Highlight") then
            snapProp(inst, "Enabled"); safe(function() inst.Enabled = false end)
            return
        end

        if Config.MuteSounds and inst:IsA("Sound") then
            snapProp(inst, "Volume"); safe(function() inst.Volume = 0 end)
            return
        end

        if inst:IsA("Explosion") then
            snapProp(inst, "Visible"); safe(function() inst.Visible = false end)
        end
    end

    local function cleanAll(root)
        if not root then return end
        local ok, list = pcall(function() return root:GetDescendants() end)
        if not ok then return end
        for i, inst in ipairs(list) do
            if not running then return end
            clean(inst)
            if i % 400 == 0 then task.wait() end
        end
    end

    -- ═════════ ចាប់ផ្តើម ═════════
    applyGraphics()
    task.spawn(function()
        if Config.KeepOnly then purgeChildren(Workspace) end
        cleanAll(Workspace)
        cleanAll(Lighting)
        cleanAll(SoundService)
        hideAllOtherPlayers()
    end)

    -- Hook other players
    local function hookPlayer(p)
        if p == LocalPlayer then return end
        table.insert(connections, p.CharacterAdded:Connect(function(c)
            task.wait(1)
            if running then hidePlayerCharacter(c) end
        end))
    end
    for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end -- ★ អ្នកលេងដែលមានស្រាប់
    table.insert(connections, Players.PlayerAdded:Connect(hookPlayer))

    if Config.AutoClean then
        table.insert(connections, Workspace.DescendantAdded:Connect(function(inst)
            task.defer(function()
                if not running then return end
                if isATM(inst) then return end -- ★ v1.6: មិនប៉ះ ATM
                if Config.KeepOnly and shouldPurge(inst) then detach(inst); return end
                clean(inst)
            end)
        end))
        table.insert(connections, Lighting.DescendantAdded:Connect(function(inst)
            task.defer(function() if running then clean(inst) end end)
        end))
        table.insert(connections, SoundService.DescendantAdded:Connect(function(inst)
            task.defer(function() if running then clean(inst) end end)
        end))
    end

    -- GC
    task.spawn(function()
        while running do
            task.wait(Config.GcInterval)
            if not running then break end
            safe(collectgarbage, "collect")
            applyGraphics()
        end
    end)

    -- FPS
    local gui, label  -- ★ v22: ដក FPS/Zone mini UI · កំណត់ Zone ក្នុង Velvet tab Tools

    -- ★ Safe Zone: យកមកវិញពេលចូលតំបន់ + ប៊ូតុងកំណត់ទំហំ
    local zoneDirty = true
    local function reviveZone(c)
        -- ★ ច្រើនជុំ: បើ parent ត្រូវ detach ដែរ ជុំក្រោយនឹងយកកូនមកវិញបាន
        for _ = 1, 4 do
            local back = {}
            for inst, parent in pairs(Snap.Detached) do
                if not inst.Parent and parent:IsDescendantOf(game) and (isATM(inst) or zoneKeeps(inst, c)) then
                    back[#back + 1] = {inst, parent}
                end
            end
            if #back == 0 then break end
            for _, it in ipairs(back) do
                Snap.Detached[it[1]] = nil
                safe(function() it[1].Parent = it[2] end)
            end
        end
    end

    local function setZoneSize(n)
        n = tonumber(n); if not n then return end
        Config.SafeZoneSize = math.clamp(math.floor(n), 25, 2000)
        zoneDirty = true
        saveZone()
    end

    safe(function()
        if not gui then return end
        local function mk(cls, txt, x, w)
            local b = Instance.new(cls)
            b.Size = UDim2.fromOffset(w, 28)
            b.Position = UDim2.new(1, x, 0, 38)
            b.BackgroundColor3 = Color3.new(0, 0, 0)
            b.BackgroundTransparency = 0.4
            b.TextColor3 = Color3.fromRGB(0, 255, 120)
            b.Font = Enum.Font.Code
            b.TextSize = 15
            b.Text = txt
            b.Parent = gui
            return b
        end
        local minus = mk("TextButton", "-", -130, 34)
        local zl    = mk("TextButton", "", -94, 56)
        local plus  = mk("TextButton", "+", -36, 26)
        local function refreshText()
            zl.Text = Config.SafeZone and ("Zone:" .. Config.SafeZoneSize) or "Zone OFF"
        end
        local function step()
            local n = Config.SafeZoneSize
            return n < 200 and 25 or (n < 500 and 50 or 100)
        end
        minus.MouseButton1Click:Connect(function() setZoneSize(Config.SafeZoneSize - step()); refreshText() end)
        plus.MouseButton1Click:Connect(function() setZoneSize(Config.SafeZoneSize + step()); refreshText() end)
        zl.MouseButton1Click:Connect(function() Config.SafeZone = not Config.SafeZone; zoneDirty = true; saveZone(); refreshText() end)
        refreshText()
    end)

    task.spawn(function()
        local lastPos, lastForce = nil, 0
        while running do
            task.wait(1)
            if running and Config.KeepOnly and Config.SafeZone then
                local c = zoneCenter()
                if c and (zoneDirty or not lastPos or os.clock() - lastForce > 8 or (c - lastPos).Magnitude >= (Config.ZoneRefreshDist or 25)) then
                    zoneDirty = false
                    lastForce = os.clock()
                    lastPos = c
                    safe(reviveZone, c)
                    safe(purgeChildren, Workspace)
                end
            end
        end
    end)

    local frames, last = 0, os.clock()
    table.insert(connections, RunService.RenderStepped:Connect(function()
        frames += 1
        local now = os.clock()
        if now - last >= 1 then
            if label then label.Text = ("⚡ FPS: %d"):format(frames) end
            frames, last = 0, now
        end
    end))

    -- ═════════ RESTORE ═════════
    local function restoreAll()
        for inst, tbl in pairs(Snap.Disabled) do
            if inst and inst.Parent then
                for prop, val in pairs(tbl) do safe(function() inst[prop] = val end) end
            end
        end
        for inst, parent in pairs(Snap.Detached) do
            if inst and not inst.Parent and parent then safe(function() inst.Parent = parent end) end
        end
        for prop, val in pairs(Snap.Lighting) do safe(function() Lighting[prop] = val end) end
        if Terrain then for prop, val in pairs(Snap.Terrain) do safe(function() Terrain[prop] = val end) end end
        if Snap.Graphics then safe(function() settings().Rendering.QualityLevel = Snap.Graphics end) end
        if setfpscap then safe(setfpscap, 60) end
        Snap.Disabled = {}; Snap.Detached = {}
        Snap.Lighting = {}; Snap.Terrain = {}
        if Config.Debug then print("[AntiLag] Restored") end
    end

    _G.ULTIMATE_ANTILAG = {
        Stop = function()
            running = false
            for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
            connections = {}
            if gui then pcall(function() gui:Destroy() end) end
            restoreAll()
            print("⚡ Ultimate Anti-Lag v1.5 បានបិទ")
        end,
        Restore = restoreAll,
        SetZoneSize = function(n) setZoneSize(n) end,
        SetSafeZone = function(v) Config.SafeZone = v and true or false; zoneDirty = true; saveZone() end,
        Config = Config,
    }

    print("⚡ Ultimate Anti-Lag v1.5 ដំណើរការ")
    print("   🚗 Cars:", Config.RemoveCars, "| 👥 Players:", Config.RemovePlayers,
          "| 🏠 Houses:", Config.RemoveHouses, "| 🌳 Trees:", Config.RemoveTrees)
    print("   បិទ: _G.ULTIMATE_ANTILAG.Stop()")
end

local function RunAutoRejoin()
    -- ═══════════════════════════════════════════════════════════════════════════
    -- 🔁 Auto Rejoin v2 (★ v13.29 + v9 bootstrap queue hardening)
    --   • Re-execute the saved combined payload after teleport; UI is rebuilt on the new client.
    --   • Mini UI visibility preference remains in MiniUI_<UserId>.txt and is restored at startup.
    --   • ចាប់ Disconnect / Kick / Error (ឧ. Error Code 1025) ភ្លាមៗ (event + poll រាល់ 0.5s)
    --   • ព្យាយាមជាថ្នាក់: ① ចុចប៊ូតុង "Reconnect" ② Teleport ទៅ server ថ្មី ③ ចូល server ដដែល
    --   • រង់ចាំកើនឡើង (backoff) + jitter · មិន block ពេល load script
    --   • queue script រត់ឡើងវិញក្រោយ rejoin (ម្តងគត់ ដើម្បីកុំឲ្យរត់ជាន់គ្នា)
    -- ═══════════════════════════════════════════════════════════════════════════
    local Players = game:GetService("Players")
    local TeleportService = game:GetService("TeleportService")
    local GuiService = game:GetService("GuiService")
    local StarterGui = game:GetService("StarterGui")
    local LP = Players.LocalPlayer

    local Cfg = {
        Enabled    = true,
        Delay      = 2,     -- វិនាទី រង់ចាំមុនចាប់ផ្តើម rejoin
        BaseWait   = 12,    -- រង់ចាំ teleport ជោគជ័យ (វិនាទី) ក្នុងការព្យាយាមទី 1
        WaitStep   = 5,     -- បន្ថែមរាល់ការព្យាយាមបរាជ័យ
        MaxWait    = 40,
        RetryWait  = 3,     -- រង់ចាំខ្លីបន្ទាប់ពី TeleportInitFailed
        MaxAttempts = 0,    -- 0 = មិនកំណត់
        PollEvery  = 0.5,
        Notify     = true,
        ScriptFile = "GrowaPlant_MEGA_AntiLag_Merged.lua", -- ឈ្មោះឯកសារក្នុង workspace executor
    }
    _G.MEGA_Persist("Rejoin", Cfg, {"Enabled","Delay"})
    local conns, rejoining, alive = {}, false, true
    local attempt, tpFailed, lastReason = 0, false, ""
    _G.MEGA_AutoRejoinActive = true

    local function notify(text)
        if not Cfg.Notify then return end
        pcall(function()
            StarterGui:SetCore("SendNotification", {Title = "🔁 Auto Rejoin", Text = tostring(text), Duration = 4})
        end)
    end

    local function queueScript()
        if _G.MEGA_BOOT_QUEUED then return true end
        if type(queue_on_teleport) ~= "function" or type(readfile) ~= "function"
            or type(isfile) ~= "function" then
            warn("[AutoRejoin] មិនអាច queue script បាន: executor មិនមាន queue_on_teleport/readfile/isfile")
            return false
        end
        local exists = false
        pcall(function() exists = isfile(Cfg.ScriptFile) end)
        if not exists then
            warn("[AutoRejoin] រកមិនឃើញ script file: " .. tostring(Cfg.ScriptFile))
            return false
        end
        local ok = pcall(function()
            queue_on_teleport(('local ok, s = pcall(readfile, %q); if ok and s then local f, e = loadstring(s); if f then f() else warn(e) end end'):format(Cfg.ScriptFile))
        end)
        if ok then _G.MEGA_BOOT_QUEUED = true end
        return ok
    end

    -- ★ រកប៊ូតុង "Reconnect" ក្នុង ErrorPrompt របស់ Roblox
    local function findReconnectButton()
        local ok, btn = pcall(function()
            local pg = game:GetService("CoreGui"):FindFirstChild("RobloxPromptGui")
            local ov = pg and pg:FindFirstChild("promptOverlay")
            if not ov then return nil end
            for _, d in ipairs(ov:GetDescendants()) do
                if d:IsA("GuiButton") then
                    local t = tostring(d.Name):lower()
                    if d:IsA("TextButton") then t = t .. " " .. tostring(d.Text):lower() end
                    for _, c in ipairs(d:GetDescendants()) do
                        if c:IsA("TextLabel") then t = t .. " " .. tostring(c.Text):lower() end
                    end
                    if t:find("reconnect", 1, true) then return d end
                end
            end
            return nil
        end)
        if ok then return btn end
        return nil
    end

    local function clickButton(btn)
        if not btn then return false end
        local done = false
        pcall(function()
            if getconnections then
                for _, sig in ipairs({btn.Activated, btn.MouseButton1Click, btn.MouseButton1Up}) do
                    for _, c in ipairs(getconnections(sig)) do
                        local okc = pcall(function() c:Fire() end)
                        if okc then done = true end
                    end
                end
            end
        end)
        if not done then
            pcall(function()
                if firesignal then
                    firesignal(btn.Activated); firesignal(btn.MouseButton1Click)
                    done = true
                end
            end)
        end
        if not done then
            -- fallback: ចុចជាមួយ VirtualInputManager
            pcall(function()
                local vim = game:GetService("VirtualInputManager")
                local inset = GuiService:GetGuiInset()
                local p = btn.AbsolutePosition + btn.AbsoluteSize / 2 + inset
                vim:SendMouseButtonEvent(p.X, p.Y, 0, true, game, 0)
                task.wait(0.05)
                vim:SendMouseButtonEvent(p.X, p.Y, 0, false, game, 0)
                done = true
            end)
        end
        return done
    end

    local function errorPromptShown()
        local ok, found = pcall(function()
            local pg = game:GetService("CoreGui"):FindFirstChild("RobloxPromptGui")
            local ov = pg and pg:FindFirstChild("promptOverlay")
            return ov ~= nil and ov:FindFirstChild("ErrorPrompt") ~= nil
        end)
        return ok and found or false
    end

    local function errorInfo()
        local code, msg = "", ""
        pcall(function() code = tostring(GuiService:GetErrorCode().Value) end)
        pcall(function() msg = tostring(GuiService:GetErrorMessage()) end)
        return code, msg
    end

    -- ★ ការព្យាយាមមួយដង តាមវិធីដែលប្តូរតាមលំដាប់
    local function tryOnce(n)
        local priv = game.PrivateServerId ~= ""
        local mode = ((n - 1) % 3) + 1
        if mode == 1 then
            local btn = findReconnectButton()
            if btn and clickButton(btn) then return "click Reconnect" end
            mode = 2
        end
        if mode == 2 and not priv then
            local ok = pcall(function() TeleportService:Teleport(game.PlaceId, LP) end)
            return ok and "Teleport (server ថ្មី)" or "Teleport បរាជ័យ"
        end
        local ok = pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end)
        return ok and "ចូល server ដដែល" or "TeleportToPlaceInstance បរាជ័យ"
    end

    -- រង់ចាំ (ឈប់ភ្លាមបើ Stop/ត្រូវបិទ ឬ teleport បរាជ័យ)
    local function waitFor(sec)
        local t0 = os.clock()
        while alive and Cfg.Enabled and os.clock() - t0 < sec do
            if tpFailed then return end
            task.wait(0.25)
        end
    end

    local function doRejoin(reason)
        if not alive or not Cfg.Enabled or rejoining then return end
        rejoining = true
        attempt, tpFailed, lastReason = 0, false, tostring(reason)
        warn("[AutoRejoin] " .. lastReason .. " → rejoin ក្នុង " .. Cfg.Delay .. "s")
        notify("ដាច់ការតភ្ជាប់ → កំពុង rejoin…")
        task.spawn(function()
            task.wait(Cfg.Delay)
            queueScript()   -- ម្តងគត់ក្នុងមួយវគ្គ rejoin
            while alive and Cfg.Enabled do
                attempt = attempt + 1
                if Cfg.MaxAttempts > 0 and attempt > Cfg.MaxAttempts then
                    warn("[AutoRejoin] ដល់កំណត់ព្យាយាម → ឈប់")
                    break
                end
                tpFailed = false
                local how = tryOnce(attempt)
                warn(string.format("[AutoRejoin] #%d %s", attempt, how))
                local w = math.min(Cfg.MaxWait, Cfg.BaseWait + (attempt - 1) * Cfg.WaitStep)
                waitFor(w)
                if tpFailed then task.wait(Cfg.RetryWait + math.random() * 2) end
                -- ដល់ទីនេះ = teleport មិនទាន់កើត → សាកវិធីបន្ទាប់
            end
            rejoining = false
        end)
    end

    -- Teleport បរាជ័យ → សាកវិធីបន្ទាប់ភ្លាម
    table.insert(conns, TeleportService.TeleportInitFailed:Connect(function(_, result, msg)
        warn("[AutoRejoin] TeleportInitFailed:", tostring(result), tostring(msg))
        if rejoining then tpFailed = true; return end
        doRejoin("TeleportInitFailed " .. tostring(result))
    end))

    -- Disconnect / Kick / Error prompt របស់ Roblox
    table.insert(conns, GuiService.ErrorMessageChanged:Connect(function(msg)
        if msg and msg ~= "" then
            local code = errorInfo()
            doRejoin("ErrorMessage[" .. code .. "]: " .. tostring(msg))
        end
    end))

    -- Poll: ចាប់ ErrorPrompt ទោះ event មិនឆេះ (ឬ prompt បង្ហាញមុន script ចាប់ផ្តើម) · មិន block ការ load
    task.spawn(function()
        while alive do
            task.wait(Cfg.PollEvery)
            if Cfg.Enabled and not rejoining and errorPromptShown() then
                local code, msg = errorInfo()
                doRejoin("ErrorPrompt[" .. code .. "] " .. msg)
            end
        end
    end)

    _G.MEGA_AutoRejoin = {
        Config = Cfg,
        Rejoin = function() doRejoin("manual") end,
        Status = function() return {Rejoining = rejoining, Attempt = attempt, Reason = lastReason} end,
        Stop = function()
            alive = false
            _G.MEGA_AutoRejoinActive = false
            for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
            conns = {}
        end,
    }
    print("🔁 Auto Rejoin v2 ON | _G.MEGA_AutoRejoin.Config.Enabled = false ដើម្បីបិទ")
end

local function RunPathGuide()
    local Players = game:GetService("Players")
    local PathfindingService = game:GetService("PathfindingService")
    local LP = Players.LocalPlayer
    local Cfg = { GuideFarmer = true, AutoShow = true, Spacing = 5, MaxDots = 60, Lead = 4, Height = 0.6, Arrive = 7, Recalc = 6, Color = Color3.fromRGB(0, 230, 255) }
    if _G.MEGA_Persist then _G.MEGA_Persist("PathGuide", Cfg, {"GuideFarmer", "AutoShow"}) end  -- ★ v19
    local alive, target, label, silent, manual, farmerOn = true, nil, "", false, false, false
    local LEN_FILE = "PathGuide_Len_" .. tostring(LP.UserId) .. ".txt"
    pcall(function()
        if isfile and readfile and isfile(LEN_FILE) then
            local n = tonumber(readfile(LEN_FILE))
            if n then Cfg.MaxDots = math.clamp(math.floor(n), 4, 200) end
        end
    end)
    local pool, lastFrom, lastTarget, lastPoints = {}, nil, nil, nil

    local folder = Instance.new("Folder"); folder.Name = "MEGA_PathGuide"
    folder.Parent = workspace.CurrentCamera or workspace   -- Camera ត្រូវបានរក្សាដោយ Anti-Lag

    local function hrp()
        local c = LP.Character
        return c and c:FindFirstChild("HumanoidRootPart")
    end

    local function hide(from)
        for i = from, #pool do pool[i][1].Parent = nil; pool[i][2].Parent = nil end
    end

    -- ตัดខ្សែចាប់ពីចំណុចជិតអ្នកបំផុត → ខ្សែចាប់ផ្តើមនៅខាងមុខអ្នក ហើយរត់ទៅមុខជានិច្ច
    local function trim(points, me)
        if #points < 2 then return points end
        local bestD, bestI, bestP = math.huge, 1, points[1]
        for i = 1, #points - 1 do
            local a0, b0 = points[i], points[i + 1]
            local ab = b0 - a0
            local l2 = ab:Dot(ab)
            local t = l2 > 0 and math.clamp((me - a0):Dot(ab) / l2, 0, 1) or 0
            local pt = a0 + ab * t
            local d = (pt - me).Magnitude
            if d < bestD then bestD, bestI, bestP = d, i, pt end
        end
        local out = {bestP}
        for i = bestI + 1, #points do out[#out + 1] = points[i] end
        return out
    end

    local function makeArm()
        local p = Instance.new("Part")
        p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false
        p.CastShadow = false; p.Material = Enum.Material.Neon
        p.Color = Cfg.Color
        p.Size = Vector3.new(0.55, 0.14, 2.2)
        return p
    end

    local function render(points)
        local dots, carry = {}, Cfg.Lead
        for i = 1, #points - 1 do
            local a, b = points[i], points[i + 1]
            local seg = b - a
            local len = seg.Magnitude
            if len > 0.01 then
                local dir = (seg / len)
                local d = carry
                while d < len and #dots < Cfg.MaxDots do
                    dots[#dots + 1] = {a + dir * d, dir}
                    d += Cfg.Spacing
                end
                carry = d - len
            end
        end
        for i, dd in ipairs(dots) do
            local e = pool[i]
            if not e then e = {makeArm(), makeArm()}; pool[i] = e end
            local pos = dd[1] + Vector3.new(0, Cfg.Height, 0)
            local flat = Vector3.new(dd[2].X, 0, dd[2].Z)
            if flat.Magnitude < 0.01 then flat = Vector3.new(0, 0, -1) end
            local base = CFrame.lookAt(pos, pos + flat)
            e[1].CFrame = base * CFrame.new(-0.78, 0, 0.78) * CFrame.Angles(0, math.rad(-45), 0)
            e[2].CFrame = base * CFrame.new(0.78, 0, 0.78) * CFrame.Angles(0, math.rad(45), 0)
            local tr = 0.05 + 0.5 * ((i - 1) / math.max(Cfg.MaxDots, 1))
            e[1].Transparency = tr; e[2].Transparency = tr
            e[1].Parent = folder; e[2].Parent = folder
        end
        hide(#dots + 1)
    end

    local function compute()
        local h = hrp(); if not h or not target then return end
        local from = h.Position
        local points
        local path, ok
        -- ★ v17: ប្រើផ្លូវដូចគ្នាជាមួយអ្នកដើរ (ផ្លូវតែមួយ)
        local L = _G.MEGA_WalkLive
        if L and L.points and L.final and (L.final - target).Magnitude < 15 and os.clock() - L.t < 90 then
            points = L.points
        elseif _G.MEGA_Walk and _G.MEGA_Walk.Build then
            local okB, pts = pcall(_G.MEGA_Walk.Build, from, target)
            if okB and pts and #pts >= 2 then points = pts end
        end
        if not points then
        for _, R in ipairs({4, 3, 2.5, 2}) do  -- ★ v13.29: ដូចអ្នកដើរ (ផ្លូវនៅកណ្តាល)
            path = PathfindingService:CreatePath({AgentRadius = R, AgentHeight = 5, AgentCanJump = true, Costs = PATH_COSTS})
            ok = pcall(function() path:ComputeAsync(from, target) end)
            if ok and path.Status == Enum.PathStatus.Success then break end
        end
        end
        if points then
            -- ប្រើផ្លូវរួមរួចហើយ
        elseif ok and path.Status == Enum.PathStatus.Success then
            points = {}
            for _, wp in ipairs(path:GetWaypoints()) do points[#points + 1] = wp.Position end
        else
            -- fallback: ខ្សែត្រង់ + raycast រកដី
            points = {}
            local n = math.max(2, math.floor((target - from).Magnitude / 6))
            local params = RaycastParams.new()
            params.FilterDescendantsInstances = {LP.Character, folder}
            params.FilterType = Enum.RaycastFilterType.Exclude
            for i = 0, n do
                local pt = from:Lerp(target, i / n)
                local r = workspace:Raycast(pt + Vector3.new(0, 60, 0), Vector3.new(0, -200, 0), params)
                points[#points + 1] = r and r.Position or pt
            end
        end
        lastFrom, lastTarget, lastPoints = from, target, points
        render(trim(points, from))
    end

    local function clear()
        target, lastPoints, lastTarget = nil, nil, nil
        manual, farmerOn = false, false
        hide(1)
    end

    local function showTo(pos, name, quiet)
        silent = quiet == true
        manual = not silent
        if typeof(pos) ~= "Vector3" then
            pcall(function() game:GetService("StarterGui"):SetCore("SendNotification",
                {Title = "🧭 Path", Text = "រកមិនឃើញ " .. tostring(name), Duration = 3}) end)
            return false
        end
        target, label = pos, name or ""
        lastFrom = nil
        task.spawn(compute)
        return true
    end

    -- ធ្វើឲ្យខ្សែរត់ទៅមុខតាមអ្នកដើរ (ញឹកញាប់)
    task.spawn(function()
        while alive do
            task.wait(0.12)
            local h = hrp()
            local L = _G.MEGA_WalkLive
            if target and L and L.points and L.final and (L.final - target).Magnitude < 15 and L.points ~= lastPoints then
                lastPoints = L.points   -- ★ v17: ផ្លូវថ្មីពីអ្នកដើរ → ព្រួញប្តូរតាមភ្លាម
            end
            if target and lastPoints and h then pcall(function() render(trim(lastPoints, h.Position)) end) end
        end
    end)

    -- Loop ធ្វើបច្ចុប្បន្នភាព
    task.spawn(function()
        while alive do
            task.wait(0.8)
            local h = hrp()
            -- ★ ខ្សែទៅ FARMER ជានិច្ច ដរាបណាមិនទាន់ Start Job
            if Cfg.GuideFarmer and h then
                local nav = _G.MEGA_Nav
                if nav and nav.JobStarted and nav.Farmer then
                    local okS, started = pcall(nav.JobStarted)
                    if okS and not started then
                        if not manual then
                            local okF, fp = pcall(nav.Farmer)
                            if okF and typeof(fp) == "Vector3" then
                                local far = (Vector3.new(h.Position.X, 0, h.Position.Z) - Vector3.new(fp.X, 0, fp.Z)).Magnitude > Cfg.Arrive + 3
                                if far and (not target or (target - fp).Magnitude > 15) then
                                    farmerOn = true
                                    showTo(fp, "FARMER", true)
                                end
                            end
                        end
                    elseif okS and started and farmerOn then
                        clear()
                    end
                end
            end
            if target and h then
                local flatDist = (Vector3.new(h.Position.X, 0, h.Position.Z) - Vector3.new(target.X, 0, target.Z)).Magnitude
                if flatDist <= Cfg.Arrive then
                    clear()
                    if not silent then
                        pcall(function() game:GetService("StarterGui"):SetCore("SendNotification",
                            {Title = "🧭 Path", Text = "ដល់ហើយ ✅ " .. label, Duration = 3}) end)
                    end
                elseif not lastFrom or (h.Position - lastFrom).Magnitude >= Cfg.Recalc then
                    pcall(compute)
                end
            end
        end
    end)

    -- ★ v22: ដក Path GUI ចេញ · ប្រើ Velvet tab Tools ជំនួស
    local gui
    local function setLen(studs)
        Cfg.MaxDots = math.clamp(math.floor(studs / Cfg.Spacing + 0.5), 4, 200)
        pcall(function() if writefile then writefile(LEN_FILE, tostring(Cfg.MaxDots)) end end)
        if target and lastPoints then
            local h = hrp(); if h then pcall(function() render(trim(lastPoints, h.Position)) end) end
        end
    end

    _G.MEGA_PathGuide = {
        Config = Cfg,
        ShowTo = showTo,   -- _G.MEGA_PathGuide.ShowTo(Vector3.new(x,y,z), "ឈ្មោះ")
        Clear = clear,
        GetTarget = function() return target end,
        SetLen = setLen,
        GetLen = function() return Cfg.MaxDots * Cfg.Spacing end,
        Stop = function()
            alive = false
            _G.MEGA_WalkLive = nil
            clear()
            pcall(function() folder:Destroy() end)
            if gui then pcall(function() gui:Destroy() end) end
        end,
    }
    print("🧭 Path Guide ON | ប៊ូតុងខាងលើអេក្រង់: Market / Job / Field")
end

local function RunVitals()
    local Players = game:GetService("Players")
    local LP = Players.LocalPlayer
    local Cfg = {
        ShowHUD   = true,
        AutoRejoinAtLow = true,
        WarnValue = 10,       -- ≤ នេះ → អក្សរក្រហម (ស្មើ Eat/Drink threshold)
        LowValue  = 1,        -- សល ≤ ប៉ុន្មាន ទើប rejoin
        Mode      = "both",   -- "both" = ទឹក និង អាហារ ទាំងពីរ ≤ LowValue · "either" = មួយណាក៏បាន
        Confirm   = 20,       -- ត្រូវឃើញលក្ខខណ្ឌនេះជាប់គ្នាប៉ុន្មានដង (≈វិនាទី) — ការពារពេល HUD អានខុសមួយភ្លែត
    }
    _G.MEGA_Persist("HUD", Cfg, {"ShowHUD","AutoRejoinAtLow","WarnValue","LowValue","Mode"})
    local alive = true
    local FOOD_KEYS  = {"hunger", "food", "hungry"}
    local WATER_KEYS = {"thirst", "water", "drink"}
    local ATTR_FOOD  = {"Hunger", "hunger", "Food", "food"}
    local ATTR_WATER = {"Thirst", "thirst", "Water", "water", "Drink"}

    local function has(str, keys)
        str = str:lower()
        for _, k in ipairs(keys) do if str:find(k, 1, true) then return true end end
        return false
    end

    local function fromAttrs(inst, names)
        if not inst then return nil end
        for _, n in ipairs(names) do
            local v = tonumber(inst:GetAttribute(n))
            if v then return v end
        end
    end

    local function fromValues(keys)
        for _, root in ipairs({LP, LP.Character}) do
            if root then
                for _, d in ipairs(root:GetDescendants()) do
                    if d:IsA("ValueBase") and has(d.Name, keys) and tonumber(d.Value) then return tonumber(d.Value) end
                end
            end
        end
    end

    local guiCache, guiCacheT = {food = nil, water = nil}, 0
    local function fromGui()
        if os.clock() - guiCacheT < 2 then return guiCache.food, guiCache.water end
        guiCacheT = os.clock()
        local food, water
        local pg = LP:FindFirstChild("PlayerGui")
        if pg then
            for _, o in ipairs(pg:GetDescendants()) do
                if o:IsA("TextLabel") and o.Visible then
                    local n = tonumber((o.Text or ""):match("^%s*(%d+)%s*%%?%s*$"))
                    if n then
                        local path, cur = o.Name, o.Parent
                        for _ = 1, 4 do
                            if not cur or cur == pg then break end
                            path = path .. " " .. cur.Name; cur = cur.Parent
                        end
                        if not food and has(path, FOOD_KEYS) then food = n
                        elseif not water and has(path, WATER_KEYS) then water = n end
                    end
                end
            end
        end
        guiCache.food, guiCache.water = food, water
        return food, water
    end

    -- ★ អានពីរង្វង់លេខខាងក្រោមឆ្វេងអេក្រង់ (អាហារ = ឆ្វេង, ទឹក = ស្តាំ)
    local posCache, posCacheT = {nil, nil}, 0
    local BLOCK = {"hp", "health", "armor", "hotbar", "toolbar", "backpack", "slot", "inventory", "tool", "ammo", "weapon"}
    local function fromGuiPos()
        if os.clock() - posCacheT < 0.5 then return posCache[1], posCache[2] end
        posCacheT = os.clock()
        local pg = LP:FindFirstChild("PlayerGui")
        local cam = workspace.CurrentCamera
        if not pg or not cam then return nil, nil end
        local vp = cam.ViewportSize
        local cand = {}
        for _, o in ipairs(pg:GetDescendants()) do
            if o:IsA("TextLabel") and o.Visible and o.AbsoluteSize.X > 0 and o.AbsoluteSize.Y > 0 then
                local n = tonumber((o.Text or ""):match("^%s*(%d+)%s*%%?%s*$"))
                if n and n <= 100 then
                    local cx = o.AbsolutePosition.X + o.AbsoluteSize.X / 2
                    local cy = o.AbsolutePosition.Y + o.AbsoluteSize.Y / 2
                    if cx < vp.X * 0.32 and cy > vp.Y * 0.8 then
                        local skip, cur = false, o
                        for _ = 1, 6 do
                            if not cur or cur == pg then break end
                            local nm = cur.Name:lower()
                            for _, w in ipairs(BLOCK) do
                                if nm:find(w, 1, true) then skip = true; break end
                            end
                            if skip then break end
                            if cur:IsA("GuiObject") and not cur.Visible then skip = true; break end
                            if cur:IsA("ScreenGui") and not cur.Enabled then skip = true; break end
                            cur = cur.Parent
                        end
                        if not skip then cand[#cand + 1] = {x = cx, y = cy, v = n} end
                    end
                end
            end
        end
        table.sort(cand, function(a, b) return a.x < b.x end)
        -- គូលេខជិតគ្នា ក្នុងជួរតែមួយ (ទំហំគិតជាសមាមាត្រអេក្រង់ មិនមែន pixel ថេរ)
        local f, w
        for i = #cand - 1, 1, -1 do
            local a, b = cand[i], cand[i + 1]
            local gap, dy = b.x - a.x, math.abs(a.y - b.y)
            if gap >= vp.X * 0.01 and gap <= vp.X * 0.08 and dy <= vp.Y * 0.03 then
                f, w = a.v, b.v
                break
            end
        end
        posCache[1], posCache[2] = f, w
        return f, w
    end

    local function readVitals()
        local char = LP.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local food = fromAttrs(LP, ATTR_FOOD) or fromAttrs(char, ATTR_FOOD) or fromAttrs(hum, ATTR_FOOD)
        local water = fromAttrs(LP, ATTR_WATER) or fromAttrs(char, ATTR_WATER) or fromAttrs(hum, ATTR_WATER)
        if not food or not water then
            local pf, pw = fromGuiPos()
            food = food or pf; water = water or pw
        end
        -- ★ លែងអានពី Value ទូទៅ (ធ្លាប់ច្រលំយក "Water" របស់ទូទឹកស្រោចដើមឈើ = 0%)
        return food, water
    end

    -- ★ v22: ដក Vitals HUD ចេញ · logic (អាន food/water, auto rejoin) នៅដដែល
    local gui, label

    local lowCount = 0
    task.spawn(function()
        while alive do
            task.wait(1)
            local ok, food, water = pcall(readVitals)
            if not ok then food, water = nil, nil end
            if label then
                label.Visible = Cfg.ShowHUD
                label.Text = string.format("🍔 %s | 💧 %s", food and (tostring(food) .. "%") or "?", water and (tostring(water) .. "%") or "?")
                local low = (food and food <= Cfg.WarnValue) or (water and water <= Cfg.WarnValue)
                label.TextColor3 = low and Color3.fromRGB(255, 80, 80) or Color3.fromRGB(255, 255, 255)
            end
            if Cfg.AutoRejoinAtLow then
                local isLow = false
                if Cfg.Mode == "either" then
                    isLow = (food ~= nil and food <= Cfg.LowValue) or (water ~= nil and water <= Cfg.LowValue)
                else
                    isLow = food ~= nil and water ~= nil and food <= Cfg.LowValue and water <= Cfg.LowValue
                end
                lowCount = isLow and (lowCount + 1) or 0
                if lowCount >= Cfg.Confirm then
                    lowCount = 0
                    warn("[Vitals] ទឹក/អាហារ សល ≤ " .. Cfg.LowValue .. " → ចេញ server ហើយចូលវិញ")
                    if _G.MEGA_AutoRejoin and _G.MEGA_AutoRejoin.Rejoin then
                        _G.MEGA_AutoRejoin.Rejoin()
                    end
                end
            end
        end
    end)

    _G.MEGA_Vitals = {
        Config = Cfg,
        Read = readVitals,
        Stop = function() alive = false; if gui then pcall(function() gui:Destroy() end) end end,
    }
    print("🍔💧 Vitals HUD ON | _G.MEGA_Vitals.Config.LowValue =", Cfg.LowValue)
end

local function RunSidewalkFly()
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local LP = Players.LocalPlayer
    local Cfg = {
        GuideToField = true,      -- ឈរលើ Sidewalk → បង្ហាញខ្សែព្រួញទៅកន្លែងដាំដំណាំ
        Enabled = false,          -- បើកតាមប៊ូតុង ✈️ (បិទជាលំនាំដើម កុំឲ្យរំខានការដើរស្វ័យប្រវត្តិ)
        Floor   = "Sidewalk",     -- ឈរលើ part ឈ្មោះនេះ → ចាប់ផ្តើមហោះ
        Target  = "CarPaintColor",-- ហោះទៅរក part ឈ្មោះនេះ
        Speed   = 28,             -- studs/វិនាទី
        Lookahead = 7,            -- មើលទៅមុខតាមផ្លូវ (studs) ធំ = បត់រលូនជាង
        Smooth  = 6,              -- ធំ = ឆ្លើយតបលឿន, តូច = រលូន/យឺត
        SlowDist = 12,            -- ចាប់ផ្តើមថយល្បឿនពេលនៅជិតគោលដៅ
        Arrive  = 4,
        Height  = 3,
        MaxTime = 120,
    }
    if _G.MEGA_Persist then _G.MEGA_Persist("Sidewalk", Cfg, {"Enabled", "GuideToField", "Speed"}) end  -- ★ v19
    local alive, flying = true, false
    local flyConn, stepConn
    local saved = {}
    local cache, cacheT = nil, 0

    local function hrp()
        local c = LP.Character
        return c and c:FindFirstChild("HumanoidRootPart"), c
    end

    local function instPos(o)
        if o:IsA("BasePart") then return o.Position end
        if o:IsA("Model") then
            local ok, cf = pcall(function() return o:GetPivot() end)
            if ok and cf then return cf.Position end
        end
    end

    local function findTarget()
        local h = hrp(); if not h then return nil end
        if cache and cache.Parent and os.clock() - cacheT < 10 then return cache end
        local best, bd
        for _, o in ipairs(workspace:GetDescendants()) do
            if o.Name == Cfg.Target and (o:IsA("BasePart") or o:IsA("Model")) then
                local p = instPos(o)
                if p then
                    local d = (p - h.Position).Magnitude
                    if not bd or d < bd then best, bd = o, d end
                end
            end
        end
        cache, cacheT = best, os.clock()
        return best
    end

    local function onFloor()
        local h, c = hrp(); if not h then return false end
        local params = RaycastParams.new()
        params.FilterDescendantsInstances = {c}
        params.FilterType = Enum.RaycastFilterType.Exclude
        local r = workspace:Raycast(h.Position, Vector3.new(0, -12, 0), params)
        if not r then return false end
        local i = r.Instance
        return i.Name == Cfg.Floor or (i.Parent and i.Parent.Name == Cfg.Floor)
    end

    local function stopFly()
        flying = false
        do
            local _, ch = hrp()
            local hm = ch and ch:FindFirstChildOfClass("Humanoid")
            if hm then pcall(function() hm.PlatformStand = false end) end
        end
        if flyConn then flyConn:Disconnect(); flyConn = nil end
        if stepConn then stepConn:Disconnect(); stepConn = nil end
        for part, v in pairs(saved) do
            if part and part.Parent then pcall(function() part.CanCollide = v end) end
        end
        saved = {}
        local h = hrp()
        if h then pcall(function() h.AssemblyLinearVelocity = Vector3.zero end) end
    end

    local failUntil = 0
    local function startFly(target)
        local h, c = hrp(); if not h or flying then return end
        if os.clock() < failUntil then return end
        local tpos = instPos(target); if not tpos then return end
        -- ★ គណនាផ្លូវជៀសជញ្ជាំង (មិន noclip) រួចហោះតាមផ្លូវនោះ
        local points
        pcall(function()
            local path = game:GetService("PathfindingService"):CreatePath({
                AgentRadius = 2.5, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 5, Costs = PATH_COSTS,
            })
            path:ComputeAsync(h.Position, tpos)
            if path.Status == Enum.PathStatus.Success then points = path:GetWaypoints() end
        end)
        if not points or #points < 2 then
            failUntil = os.clock() + 8
            pcall(function() game:GetService("StarterGui"):SetCore("SendNotification",
                {Title = "✈️ Fly", Text = "រកផ្លូវទៅ " .. Cfg.Target .. " មិនឃើញ (ជញ្ជាំងបិទ)", Duration = 4}) end)
            return
        end
        flying = true
        local t0 = os.clock()
        local hum0 = c:FindFirstChildOfClass("Humanoid")
        if hum0 then pcall(function() hum0.PlatformStand = true end) end
        local v = Vector3.zero
        local k = 1                       -- segment បច្ចុប្បន្ន: points[k] → points[k+1]
        local n = #points
        flyConn = RunService.Heartbeat:Connect(function(dt)
            local hh = hrp()
            local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
            if not alive or not Cfg.Enabled or not hh or not hum or hum.Health <= 0
               or os.clock() - t0 > Cfg.MaxTime then
                stopFly(); return
            end
            local pos = hh.Position
            local lift = Vector3.new(0, Cfg.Height, 0)
            local final = points[n].Position + lift
            local finalDist = (final - pos).Magnitude
            if finalDist <= Cfg.Arrive then stopFly(); return end

            -- ចំណុចជិតបំផុតលើផ្លូវ (projection)
            local P
            while true do
                local a0, b0 = points[k].Position + lift, points[k + 1].Position + lift
                local ab = b0 - a0
                local l2 = ab:Dot(ab)
                local t = l2 > 0 and (pos - a0):Dot(ab) / l2 or 1
                if t >= 1 and k < n - 1 then
                    k = k + 1
                else
                    P = a0 + ab * math.clamp(t, 0, 1)
                    break
                end
            end
            -- មើលទៅមុខតាមផ្លូវ (pure pursuit) → បត់រលូន មិនឈប់រាល់ចំណុច
            local remaining, cur, j, goal = Cfg.Lookahead, P, k + 1, final
            while j <= n do
                local nxt = points[j].Position + lift
                local d = (nxt - cur).Magnitude
                if d >= remaining then
                    goal = cur + (nxt - cur).Unit * remaining
                    break
                end
                remaining = remaining - d
                cur = nxt
                j = j + 1
            end

            -- ល្បឿន: បន្ថយបន្តិចម្តងៗពេលជិតដល់ + បង្កើនបន្តិចម្តងៗពេលចាប់ផ្តើម
            local scale = math.clamp(finalDist / Cfg.SlowDist, 0.2, 1)
            local to = goal - pos
            local desired = to.Magnitude > 0.01 and to.Unit * Cfg.Speed * scale or Vector3.zero
            v = v:Lerp(desired, 1 - math.exp(-Cfg.Smooth * dt))
            hh.AssemblyLinearVelocity = v          -- physics ពិត: ជញ្ជាំងរារាំងធម្មតា
            hh.AssemblyAngularVelocity = Vector3.zero

            -- បែរមុខតាមទិសហោះ បន្តិចម្តងៗ
            local flat = Vector3.new(v.X, 0, v.Z)
            if flat.Magnitude > 1 then
                local want = CFrame.lookAt(pos, pos + flat)
                hh.CFrame = hh.CFrame:Lerp(want, 1 - math.exp(-8 * dt))
            end
        end)
    end

    local wasOn = false
    task.spawn(function()
        while alive do
            task.wait(0.4)
            local on = (not flying) and onFloor()
            -- ★ ឈរលើ Sidewalk → បង្ហាញខ្សែដើរទៅកន្លែងដាំដំណាំ
            if on and not wasOn and Cfg.GuideToField then
                local PG, nav = _G.MEGA_PathGuide, _G.MEGA_Nav
                local f = nav and nav.Field and nav.Field()
                if PG and PG.ShowTo and typeof(f) == "Vector3" then pcall(PG.ShowTo, f, "Field", true) end
            end
            wasOn = on
            if Cfg.Enabled and on then
                local t = findTarget()
                if t then startFly(t) end
            end
        end
    end)

    -- ★ v22: ដកប៊ូតុង ✈️ ចេញ · បើក/បិទតាម Velvet tab Tools
    local gui

    _G.MEGA_SidewalkFly = {
        Config = Cfg,
        SetEnabled = function(v) Cfg.Enabled = v and true or false; if not Cfg.Enabled then stopFly() end end,
        Stop = function()
            alive = false; stopFly()
            if gui then pcall(function() gui:Destroy() end) end
        end,
    }
    print("✈️ Sidewalk Fly ready | បើកក្នុង Velvet tab Tools")
end

local function RunFarmHUD()  -- ★ v22: ដក Farm Info HUD ចេញ
    _G.MEGA_FarmHUD = {Config = {Visible = false}, Stop = function() end}
end

local function RunMiniUI()  -- ★ v22: ដកប៊ូតុង UI ON/OFF ចេញ (គ្មាន mini UI ទៀតហើយ)
    _G.MEGA_MiniUI = {Set = function() end, Toggle = function() end, Visible = function() return false end, Stop = function() end}
end

if _G.MEGA_MiniUI and _G.MEGA_MiniUI.Stop then pcall(_G.MEGA_MiniUI.Stop) end
local okM, errM = pcall(RunMiniUI)
if not okM then warn("[COMBINED] MiniUI error:", errM) end

local okG, errG = pcall(RunGrowaPlant)
if not okG then warn("[COMBINED] GrowaPlant error:", errG) end

task.wait(1)

local okA, errA = pcall(RunAntiLag)
if not okA then warn("[COMBINED] Anti-Lag error:", errA) end

if _G.MEGA_AutoRejoin and _G.MEGA_AutoRejoin.Stop then pcall(_G.MEGA_AutoRejoin.Stop) end
if _G.MEGA_PathGuide and _G.MEGA_PathGuide.Stop then pcall(_G.MEGA_PathGuide.Stop) end
local okP, errP = pcall(RunPathGuide)
if not okP then warn("[COMBINED] PathGuide error:", errP) end

local okR, errR = pcall(RunAutoRejoin)
if not okR then warn("[COMBINED] AutoRejoin error:", errR) end

if _G.MEGA_Vitals and _G.MEGA_Vitals.Stop then pcall(_G.MEGA_Vitals.Stop) end
local okV, errV = pcall(RunVitals)
if not okV then warn("[COMBINED] Vitals error:", errV) end

if _G.MEGA_SidewalkFly and _G.MEGA_SidewalkFly.Stop then pcall(_G.MEGA_SidewalkFly.Stop) end
local okF, errF = pcall(RunSidewalkFly)
if not okF then warn("[COMBINED] SidewalkFly error:", errF) end

if _G.MEGA_FarmHUD and _G.MEGA_FarmHUD.Stop then pcall(_G.MEGA_FarmHUD.Stop) end
local okH, errH = pcall(RunFarmHUD)
if not okH then warn("[COMBINED] FarmHUD error:", errH) end

-- ★ v22: Tools tab — function ពី mini UI ចាស់ (Path Guide, Sidewalk Fly, Safe Zone, Log) ក្នុង Velvet
pcall(function()
    local W = _G.MEGA_RayfieldWindow
    for _ = 1, 50 do if W then break end; task.wait(0.1); W = _G.MEGA_RayfieldWindow end
    if not W then return end
    local function note(t, c)
        pcall(function() game:GetService("StarterGui"):SetCore("SendNotification", {Title = t, Text = c, Duration = 3}) end)
    end
    local T = W:CreateTab("🧭 Tools")
    T:CreateSection("🧭 Path Guide (ខ្សែដើរ)")
    local function nav(key, name)
        local PG, n = _G.MEGA_PathGuide, _G.MEGA_Nav
        if not (PG and PG.ShowTo) then return note("🧭 Path", "Path Guide មិនទាន់ដំណើរការ") end
        local f = n and n[key]
        PG.ShowTo(f and f(), name)
    end
    T:CreateButton({Name = "🛒 Market", Callback = function() pcall(nav, "Market", "Market") end})
    T:CreateButton({Name = "💼 Job", Callback = function() pcall(nav, "Job", "Job") end})
    T:CreateButton({Name = "🌱 Field", Callback = function() pcall(nav, "Field", "Field") end})
    T:CreateButton({Name = "✖ Clear ខ្សែ", Callback = function()
        if _G.MEGA_PathGuide and _G.MEGA_PathGuide.Clear then pcall(_G.MEGA_PathGuide.Clear) end
    end})
    T:CreateSlider({Name = "📏 ប្រវែងខ្សែ (studs)", Range = {50, 1000}, Increment = 25, Suffix = " studs",
        CurrentValue = (_G.MEGA_PathGuide and _G.MEGA_PathGuide.GetLen and _G.MEGA_PathGuide.GetLen()) or 300,
        Callback = function(V) if _G.MEGA_PathGuide and _G.MEGA_PathGuide.SetLen then pcall(_G.MEGA_PathGuide.SetLen, V) end end})

    T:CreateSection("✈️ Sidewalk Fly")
    T:CreateToggle({Name = "✈️ Sidewalk → Fly ON/OFF",
        CurrentValue = (_G.MEGA_SidewalkFly and _G.MEGA_SidewalkFly.Config and _G.MEGA_SidewalkFly.Config.Enabled) == true,
        Callback = function(V) if _G.MEGA_SidewalkFly and _G.MEGA_SidewalkFly.SetEnabled then pcall(_G.MEGA_SidewalkFly.SetEnabled, V) end end})

    T:CreateSection("⚡ Anti-Lag Safe Zone")
    local AL = _G.ULTIMATE_ANTILAG
    T:CreateToggle({Name = "🛡️ Safe Zone ON/OFF", CurrentValue = (AL and AL.Config and AL.Config.SafeZone) == true,
        Callback = function(V) if _G.ULTIMATE_ANTILAG and _G.ULTIMATE_ANTILAG.SetSafeZone then pcall(_G.ULTIMATE_ANTILAG.SetSafeZone, V) end end})
    T:CreateSlider({Name = "📐 Zone size", Range = {25, 2000}, Increment = 25,
        CurrentValue = (AL and AL.Config and AL.Config.SafeZoneSize) or 150,
        Callback = function(V) if _G.ULTIMATE_ANTILAG and _G.ULTIMATE_ANTILAG.SetZoneSize then pcall(_G.ULTIMATE_ANTILAG.SetZoneSize, V) end end})

    T:CreateSection("📋 Log")
    T:CreateButton({Name = "📋 Copy Log", Callback = function()
        local farm = _G.MEGA_Farm
        local txt = farm and farm.Log and farm.Log() or ""
        local ok = pcall(function() setclipboard(txt) end)
        note("📋 Log", ok and "ចម្លង Log ហើយ" or "executor មិនគាំទ្រ setclipboard")
    end})
    T:CreateButton({Name = "♻ Reset Stats", Callback = function()
        if _G.MEGA_Farm and _G.MEGA_Farm.Reset then pcall(_G.MEGA_Farm.Reset) end
    end})
end)

_G.MEGA_COMBINED = {
    Stop = function()
        if _G.MEGA_MiniUI and _G.MEGA_MiniUI.Stop then pcall(_G.MEGA_MiniUI.Stop) end
        if _G.MEGA_FarmHUD and _G.MEGA_FarmHUD.Stop then pcall(_G.MEGA_FarmHUD.Stop) end
        if _G.MEGA_SidewalkFly and _G.MEGA_SidewalkFly.Stop then pcall(_G.MEGA_SidewalkFly.Stop) end
        if _G.MEGA_Vitals and _G.MEGA_Vitals.Stop then pcall(_G.MEGA_Vitals.Stop) end
        if _G.MEGA_PathGuide and _G.MEGA_PathGuide.Stop then pcall(_G.MEGA_PathGuide.Stop) end
        if _G.MEGA_AutoRejoin and _G.MEGA_AutoRejoin.Stop then pcall(_G.MEGA_AutoRejoin.Stop) end
        if _G.ULTIMATE_ANTILAG and _G.ULTIMATE_ANTILAG.Stop then pcall(_G.ULTIMATE_ANTILAG.Stop) end
        if _G.MEGA_GrowaPlant_Instance and _G.MEGA_GrowaPlant_Instance.Stop then pcall(_G.MEGA_GrowaPlant_Instance.Stop) end
    end,
}
print("✅ GrowaPlant MEGA + Anti-Lag ដំណើរការរួចរាល់")

]==]

-- រក្សាទុកឯកសារមុន ហើយ queue តែពេល save បានជោគជ័យ
local bootFileSaved = false
pcall(function()
    if type(writefile) == "function" then
        writefile(FILE, SRC)
        bootFileSaved = (type(isfile) ~= "function") or isfile(FILE)
    end
end)

if bootFileSaved and type(queue_on_teleport) == "function" then
    local queued = pcall(function()
        queue_on_teleport(('local ok, s = pcall(readfile, %q); if ok and s then loadstring(s)() end'):format(FILE))
    end)
    _G.MEGA_BOOT_QUEUED = queued
end

if not game:IsLoaded() then game.Loaded:Wait() end
local fn, err = loadstring(SRC)
if not fn then warn("[BOOT] compile error:", err) return end
fn()
