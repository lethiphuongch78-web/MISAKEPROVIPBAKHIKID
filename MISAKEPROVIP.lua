-- MISAKEPROVIP v1.3 | Blox Fruits
-- Chon team (tuy chon), dat TRUOC khi chay:  getgenv().Team = "Marines"   (mac dinh "Pirates")

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local VirtualUser = game:GetService("VirtualUser")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer

local G = (getgenv and getgenv()) or _G
G.MISAKEPROVIPId = (G.MISAKEPROVIPId or 0) + 1
local RUN_ID = G.MISAKEPROVIPId
local function alive() return G.MISAKEPROVIPId == RUN_ID end

if not game:IsLoaded() then game.Loaded:Wait() end
repeat task.wait() until LocalPlayer

pcall(function()
    local old = ((gethui and gethui()) or game:GetService("CoreGui")):FindFirstChild("MISAKEPROVIPUI")
    if old then old:Destroy() end
end)

-- ===== Chon team neu acc moi =====
if not LocalPlayer.Team then
    local wantTeam = (getgenv and getgenv().Team) or "Pirates"
    local t0 = os.clock()
    repeat
        task.wait(0.5)
        pcall(function()
            local b = LocalPlayer.PlayerGui["Main (minimal)"].ChooseTeam.Container[wantTeam].Frame.TextButton
            for _, c in ipairs(getconnections(b.Activated)) do c.Function() end
        end)
    until LocalPlayer.Team ~= nil or os.clock() - t0 > 30
end
repeat task.wait() until LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

-- ===== Luu cai dat =====
local SETTINGS_FILE = "MISAKEPROVIP/Settings.json"
local SAVED = {}
pcall(function()
    if isfile and readfile and isfile(SETTINGS_FILE) then
        local d = HttpService:JSONDecode(readfile(SETTINGS_FILE))
        if type(d) == "table" then SAVED = d end
    end
end)
if type(SAVED.NPC) ~= "table" then SAVED.NPC = {} end
local NPCSAVED = SAVED.NPC

local saveQueued = false
local function setopt(k, v)
    SAVED[k] = v
    if saveQueued then return end
    saveQueued = true
    task.delay(0.6, function()
        saveQueued = false
        pcall(function()
            if not (writefile and makefolder and isfolder) then return end
            if not isfolder("MISAKEPROVIP") then makefolder("MISAKEPROVIP") end
            writefile(SETTINGS_FILE, HttpService:JSONEncode(SAVED))
        end)
    end)
end
local function opt(k, d)
    if SAVED[k] == nil then return d end
    return SAVED[k]
end

local WEAPONS = { "Melee", "Sword", "Gun", "Blox Fruit" }
local CFG = {
    Enabled = false,
    WeaponTip = opt("Weapon", "Melee"),
    Height = opt("Height", 25),
    Move = opt("Move", "Lerp"),
    Speed = opt("Speed", 250),
    Buso = opt("Buso", true),
}
local FA = {
    Enabled = opt("FA", true), Delay = opt("FADelay", 0.15), Rate = opt("FARate", 70), MaxTargets = opt("FAMax2", 10), nHit = 0,
    Range = opt("FARange", 80), last = 0, pause = 0, route = "-",
}
print("MISAKEPROVIP")
pcall(function() warn("MISAKEPROVIP") end)
local BR = { Enabled = opt("BR", true), Range = opt("BRRange2", 400), Leash = opt("BRLeash4", 400), Speed = opt("BRSpeed2", 90), Smooth = opt("BRSmooth2", true), lastT = 0, Max = opt("BRMax", 12), AllNames = opt("BRAll", false), pulled = 0, notmine = 0, far = 0 }
local REST = { Enabled = opt("Rest", false), Low = opt("RestLow", 0.35) }
local RESPAWN_WAIT = 30  -- giay doi quai hoi sinh tai cho vua danh, roi moi di quet
local SCAN_DWELL = 4     -- giay o moi diem hoi sinh khi quet
local MAX_CHASE = 450    -- khong duoi quai xa hon muc nay (tinh tu diem neo)

-- ===== Sea / quest =====
local WORLD = ({
    [2753915549] = 1, [85211729168715] = 1,
    [4442272183] = 2, [79091703265657] = 2,
    [7449423635] = 3, [100117331123089] = 3,
})[game.PlaceId] or 1
local SEA_RANGE = { [1] = { 0, 699 }, [2] = { 700, 1499 }, [3] = { 1500, math.huge } }

-- Vi tri NPC quest: lay tu bang boss cua Dwac Hub (da doi chieu voi file, 22 vi tri).
-- Quest khac: doc qua GuideModule, hoac bam "Luu vi tri NPC" trong menu.
local QUEST_NPC = {
    JungleQuest = CFrame.new(-1598, 37, 153),
    BuggyQuest1 = CFrame.new(-1140, 4, 3829),
    SnowQuest = CFrame.new(1385, 87, -1298),
    MarineQuest2 = CFrame.new(-5035, 29, 4326),
    ImpelQuest = CFrame.new(5191, 4, 692),
    MagmaQuest = CFrame.new(-5319, 12, 8515),
    FishmanQuest = CFrame.new(61122, 18, 1567),
    SkyExp1Quest = CFrame.new(-7861, 5545, -381),
    SkyExp2Quest = CFrame.new(-7903, 5636, -1412),
    FountainQuest = CFrame.new(5258, 39, 4052),
    Area1Quest = CFrame.new(-427, 73, 1835),
    Area2Quest = CFrame.new(635, 73, 919),
    MarineQuest3 = CFrame.new(-2441, 73, -3219),
    IceSideQuest = CFrame.new(-6061, 16, -4904),
    FrostQuest = CFrame.new(5668, 28, -6484),
    ForgottenQuest = CFrame.new(-3056, 240, -10145),
    PiratePortQuest = CFrame.new(-449, 109, 5950),
    VenomCrewQuest = CFrame.new(5214, 1004, 761),
    MarineTreeIsland = CFrame.new(2485, 74, -6788),
    DeepForestIsland = CFrame.new(-13233, 332, -7626),
    DeepForestIsland2 = CFrame.new(-12682, 391, -9901),
    IceCreamIslandQuest = CFrame.new(-818, 66, -10964),
}

-- Diem "entrance" (teleport qua remote requestEntrance) de di xa nhanh hon tween
local PORTALS = {
    [1] = {
        Vector3.new(-4654.3046875, 872.5831909179688, -1759.1536865234375),
        Vector3.new(-7894.6181640625, 5547.14208984375, -380.2909851074219),
        Vector3.new(61163.8515625, 11.680007934570312, 1819.7840576171875),
        Vector3.new(3864.68798828125, 5.41372013092041, -1926.2139892578125),
    },
    [2] = {
        Vector3.new(-288.0594177246094, 305.90118408203125, 613.7842407226562),
        Vector3.new(2284.96533203125, 15.192192077636719, 897.8220825195312),
        Vector3.new(-6518.1787109375, 83.2271957397461, -145.9620819091797),
        Vector3.new(923.448486328125, 125.0971908569336, 32883.55859375),
    },
    [3] = {
        Vector3.new(-12550.44921875, 337.20880126953125, -7476.7158203125),
        Vector3.new(-5073.84912109375, 314.5505676269531, -3152.5322265625),
        Vector3.new(5681.67236328125, 1013.0841674804688, -313.3254699707031),
        Vector3.new(28294.119140625, 14896.5498046875, 103.02708435058594),
    },
}

local CommF = RS:WaitForChild("Remotes"):WaitForChild("CommF_")
local Quests = require(RS:WaitForChild("Quests"))
local GuideModule
pcall(function() GuideModule = require(RS:WaitForChild("GuideModule", 5)) end)

local SKIP = { BartiloQuest = true, CitizenQuest = true, MarineQuest = true }
local LIST = {}
for qName, tiers in pairs(Quests) do
    if not SKIP[qName] then
        for idx, info in pairs(tiers) do
            if type(info.Task) == "table" then
                for mob, n in pairs(info.Task) do
                    if n > 1 then
                        table.insert(LIST, { Quest = qName, Index = idx, Req = info.LevelReq, Mob = mob, Need = n })
                    end
                end
            end
        end
    end
end
table.sort(LIST, function(a, b)
    if a.Req ~= b.Req then return a.Req < b.Req end
    return a.Quest < b.Quest
end)

-- ===== Trang thai hien tren menu =====
local statusLabel
local lastMsg = ""
local function say(m)
    if m ~= lastMsg then
        lastMsg = m
        if statusLabel then statusLabel.Text = m end
    end
end

-- Nhat ky quyet dinh (hien o tab Info, co nut sao chep de gui khi bi loi)
local DBG = {}
local function dbg(m)
    DBG[#DBG + 1] = ("[%d] %s"):format(math.floor(os.clock() % 10000), m)
    if #DBG > 60 then table.remove(DBG, 1) end
end

-- ===== Ham phu =====
local function getRoot()
    local c = LocalPlayer.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function getLevel()
    local d = LocalPlayer:FindFirstChild("Data")
    local l = d and d:FindFirstChild("Level")
    return l and l.Value or 1
end

local function pickQuest()
    local lv = getLevel()
    local lo, hi = SEA_RANGE[WORLD][1], SEA_RANGE[WORLD][2]
    local best
    for _, q in ipairs(LIST) do
        if q.Req >= lo and q.Req <= hi and lv >= q.Req then best = q end
    end
    return best
end

-- Ten quai cua quest dang co (doc tu GuideModule), nil neu khong co
local function activeQuestMob()
    local ok, name = pcall(function()
        local qd = GuideModule and GuideModule.Data and GuideModule.Data.QuestData
        if qd and type(qd.Task) == "table" then
            for n in pairs(qd.Task) do return n end
        end
    end)
    if ok then return name end
    return nil
end

local function shown(o)
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    while o and o ~= pg do
        if o:IsA("GuiObject") and not o.Visible then return false end
        if o:IsA("ScreenGui") and not o.Enabled then return false end
        o = o.Parent
    end
    return true
end

local FARM = { kills = 0, assumedNeed = nil, skip = {}, questMob = nil, anchor = nil, lastSeen = 0, scanList = nil, scanFor = nil, scanIdx = 0 }
local qCache, qAt = false, 0
local qLabel, qScanAt, qScanRes, qwCache = nil, 0, nil, nil
local function questText()
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then return nil end
    local main = pg:FindFirstChild("Main")
    local qw = qwCache
    if not (qw and qw.Parent) then
        qw = nil
        local hr = pg:FindFirstChild("HUDRoot")
        if hr then
            for _, d in ipairs(hr:GetDescendants()) do
                if d.Name == "QuestWindow" then qw = d break end
            end
        end
        qwCache = qw
    end
    if qw then
        local t1 = qw:FindFirstChild("Title_1", true)
        if t1 and t1:IsA("TextLabel") and t1.Text ~= "" and shown(t1) then return t1.Text end
    end
    local q = main and main:FindFirstChild("Quest")
    if q and q:IsA("GuiObject") and q.Visible then
        for _, d in ipairs(q:GetDescendants()) do
            if d:IsA("TextLabel") and d.Text:find("Defeat") then return d.Text end
        end
        return "?"
    end
    if qLabel and qLabel.Parent and shown(qLabel) then
        local tx = qLabel.Text
        if tx:find("Defeat") or tx:find("%(%d+%s*/%s*%d+%)") then return tx end
    end
    qLabel = nil
    if os.clock() - qScanAt < 2.5 then return qScanRes end
    qScanAt = os.clock()
    qScanRes = nil
    for _, d in ipairs(pg:GetDescendants()) do
        if (d:IsA("TextLabel") or d:IsA("TextButton")) and (d.Text:find("Defeat") or d.Text:find("%(%d+%s*/%s*%d+%)")) and shown(d) then
            qLabel = d
            qScanRes = d.Text
            break
        end
    end
    return qScanRes
end

local function dumpQuestLabels()
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then return "khong co PlayerGui" end
    local out = {}
    for _, d in ipairs(pg:GetDescendants()) do
        if (d:IsA("TextLabel") or d:IsA("TextButton")) and #out < 6 then
            local tx = d.Text
            if tx:find("Defeat") or tx:find("%(%d+%s*/%s*%d+%)") or tx:lower():find("quest") then
                out[#out + 1] = ("%s='%s' shown=%s"):format(d:GetFullName():gsub("^.-PlayerGui%.", ""), tx:sub(1, 30), tostring(shown(d)))
            end
        end
    end
    local q = pg:FindFirstChild("Main") and pg.Main:FindFirstChild("Quest")
    out[#out + 1] = "Main.Quest=" .. (q and (q.ClassName .. " Visible=" .. tostring(q.Visible)) or "khong co")
    return table.concat(out, " ; ")
end

local QUEST_LOST = 2
local qLastTrue = 0
local function hasQuest()
    if os.clock() - qAt < 0.4 then return qCache end
    qAt = os.clock()
    if questText() then qLastTrue = os.clock() end
    qCache = (os.clock() - qLastTrue) < QUEST_LOST
    return qCache
end

local forceUntil = 0
local function questOn()
    if hasQuest() then return true end
    return os.clock() < forceUntil and FARM.kills < (FARM.assumedNeed or 0)
end
local function anyQuestShown() return questText() ~= nil end

local function guideNPC()
    local ok, cf = pcall(function()
        local d = GuideModule.Data
        local last = d.LastClosestNPC
        for k, v in pairs(d.NPCList) do
            if v["NPCName"] == last then
                local cf = k["CFrame"]
                if typeof(cf) == "CFrame" then return cf end
            end
        end
    end)
    if ok then return cf end
    return nil
end

local function npcFor(q)
    local s = NPCSAVED[q.Quest]
    if s then return CFrame.new(s[1], s[2], s[3]) end
    if QUEST_NPC[q.Quest] then return QUEST_NPC[q.Quest] end
    return guideNPC()
end

local function spawnPoint(mobName)
    local wo = workspace:FindFirstChild("_WorldOrigin")
    local sp = wo and wo:FindFirstChild("EnemySpawns")
    local root = getRoot()
    if not (sp and root) then return nil end
    local best, bd = nil, math.huge
    for _, p in ipairs(sp:GetChildren()) do
        local clean = tostring(p.Name):gsub(" %pLv%. %d+%p", ""):gsub(" %pRaid Boss%p", ""):gsub(" %pBoss%p", "")
        if p:IsA("BasePart") and clean == mobName then
            local d = (p.Position - root.Position).Magnitude
            if d < bd then best, bd = p, d end
        end
    end
    if best then return best.CFrame * CFrame.new(0, 10, 0) end
    return nil
end

local function spawnPoints(mobName, ref)
    local out, cfs = {}, {}
    local wo = workspace:FindFirstChild("_WorldOrigin")
    local sp = wo and wo:FindFirstChild("EnemySpawns")
    local root = getRoot()
    if not (sp and root) then return cfs end
    ref = ref or root.Position
    for _, p in ipairs(sp:GetChildren()) do
        local clean = tostring(p.Name):gsub(" %pLv%. %d+%p", ""):gsub(" %pRaid Boss%p", ""):gsub(" %pBoss%p", "")
        if p:IsA("BasePart") and clean == mobName then table.insert(out, p) end
    end
    if #out == 0 then
        local want = tostring(mobName):lower():gsub("[^%a]", "")
        for _, p in ipairs(sp:GetChildren()) do
            local nm = tostring(p.Name):lower():gsub("[^%a]", "")
            if p:IsA("BasePart") and nm:find(want, 1, true) then table.insert(out, p) end
        end
    end
    if #out == 0 then
        local en = workspace:FindFirstChild("Enemies")
        if en then
            for _, m in ipairs(en:GetChildren()) do
                local r = m:FindFirstChild("HumanoidRootPart")
                if m.Name == mobName and r then table.insert(out, r) end
            end
        end
    end
    table.sort(out, function(a, b) return (a.Position - ref).Magnitude < (b.Position - ref).Magnitude end)
    for i, p in ipairs(out) do cfs[i] = p.CFrame * CFrame.new(0, 10, 0) end
    return cfs
end

local function nearestMob(name, ref, maxDist)
    local root, enemies = getRoot(), workspace:FindFirstChild("Enemies")
    if not (root and enemies) then return nil end
    ref = ref or root.Position
    local best, bd = nil, maxDist or math.huge
    for _, m in ipairs(enemies:GetChildren()) do
        local h, r = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart")
        if h and r and h.Health > 0 and m.Name == name and not (FARM.skip[m] and FARM.skip[m] > os.clock()) then
            local d = (r.Position - ref).Magnitude
            if d < bd then best, bd = m, d end
        end
    end
    return best
end

-- ===== Di chuyen =====
local portalOK = true
if WORLD == 3 then
    portalOK = false
    pcall(function()
        local u = CommF:InvokeServer("GetUnlockables")
        portalOK = (u and u["DefeatedIndraTrueForm"]) and true or false
    end)
end

local function nearestPortal(pos)
    local best, bd = nil, math.huge
    for _, p in ipairs(PORTALS[WORLD] or {}) do
        local d = (p - pos).Magnitude
        if d < bd then best, bd = p, d end
    end
    return best
end

local function usePortal(vec)
    pcall(function() CommF:InvokeServer("requestEntrance", vec) end)
    local r = getRoot()
    if r then r.CFrame = r.CFrame + Vector3.new(0, 120, 0) end
    task.wait(0.1)
end

local tween
local function flyTo(cf)
    local root = getRoot()
    if not root then return end
    local dist = (root.Position - cf.Position).Magnitude
    if dist < 3 then return end
    if tween then tween:Cancel() end
    if dist <= 200 then
        root.CFrame = cf
        return
    end
    if portalOK then
        local portal = nearestPortal(cf.Position)
        if portal and (portal - cf.Position).Magnitude + 150 < dist then
            usePortal(portal)
            root = getRoot()
            if not root then return end
            dist = (root.Position - cf.Position).Magnitude
            if dist <= 200 then
                root.CFrame = cf
                return
            end
        end
    end
    if CFG.Move == "Lerp" then
        local stop = false
        tween = { Cancel = function() stop = true end }
        local start = root.Position
        local cruise = math.max(start.Y, cf.Position.Y, 120)
        local points = {}
        if dist > 800 then
            if start.Y < cruise - 5 then points[#points + 1] = Vector3.new(start.X, cruise, start.Z) end
            points[#points + 1] = Vector3.new(cf.Position.X, cruise, cf.Position.Z)
        end
        points[#points + 1] = cf.Position
        local last = os.clock()
        local char0 = LocalPlayer.Character
        for _, goal in ipairs(points) do
            while not stop and alive() do
                local r = getRoot()
                if not r then return end
                if LocalPlayer.Character ~= char0 then return end
                local now = os.clock()
                local dt = math.clamp(now - last, 0.001, 0.1)
                last = now
                local vec = goal - r.Position
                local d = vec.Magnitude
                if d <= 3 then break end
                r.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                r.CFrame = CFrame.new(r.Position + vec.Unit * math.min(d, CFG.Speed * dt))
                RunService.Heartbeat:Wait()
            end
            if stop then return end
        end
        local r = getRoot()
        if r then r.CFrame = cf end
        return
    end
    tween = TweenService:Create(root, TweenInfo.new(dist / CFG.Speed, Enum.EasingStyle.Linear), { CFrame = cf })
    tween:Play()
    tween.Completed:Wait()
end

local function setHover(on)
    local root = getRoot()
    if not root then return end
    local bv = root:FindFirstChild("HoverBV")
    if on and not bv then
        bv = Instance.new("BodyVelocity")
        bv.Name = "HoverBV"
        bv.Velocity = Vector3.new(0, 0, 0)
        bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
        bv.Parent = root
    elseif (not on) and bv then
        bv:Destroy()
        local mh = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if mh then mh.AutoRotate = true end
    end
end

local lastBuso = 0
local function ensureBuso()
    if os.clock() - lastBuso < 3 then return end
    lastBuso = os.clock()
    local c = LocalPlayer.Character
    if c and not c:GetAttribute("BusoEnabled") then
        pcall(function() CommF:InvokeServer("Buso") end)
    end
end

local function equipWeapon()
    local char = LocalPlayer.Character
    if not char then return end
    local cur = char:FindFirstChildOfClass("Tool")
    if cur and cur.ToolTip == CFG.WeaponTip then return end
    for _, t in ipairs(LocalPlayer.Backpack:GetChildren()) do
        if t:IsA("Tool") and t.ToolTip == CFG.WeaponTip then
            local h = char:FindFirstChildOfClass("Humanoid")
            if h then h:EquipTool(t) end
            return
        end
    end
end

-- ===== Fast Attack (hoc tu Dwac Hub) =====
G.GHCode = G.GHCode or {}
if hookmetamethod and newcclosure and getnamecallmethod and not G.GHHooked then
    G.GHHooked = true
    pcall(function()
        local old
        old = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
            if getnamecallmethod() == "FireServer" and not (checkcaller and checkcaller()) then
                local ok, name = pcall(function() return self.Name end)
                if ok and name == "RE/RegisterHit" then
                    local a = { ... }
                    if type(a[4]) == "string" then
                        G.GHCode.code = a[4]
                        G.GHCode.at = os.clock()
                    end
                end
            end
            return old(self, ...)
        end))
    end)
end

local Net = RS:WaitForChild("Modules"):WaitForChild("Net")
local RegAttack = Net:WaitForChild("RE/RegisterAttack", 5)
local RegHit = Net:WaitForChild("RE/RegisterHit", 5)
local ARMS = { "RightLowerArm", "RightUpperArm", "LeftLowerArm", "LeftUpperArm", "RightHand", "LeftHand" }

local combatThread = false
pcall(function()
    combatThread = require(RS:WaitForChild("Modules"):WaitForChild("Flags")).COMBAT_REMOTE_THREAD or false
end)

local sendHits
local function findSendHits()
    if not getsenv then return nil end
    local ps = LocalPlayer:FindFirstChild("PlayerScripts")
    if not ps then return nil end
    for _, s in ipairs(ps:GetChildren()) do
        if s:IsA("LocalScript") then
            local ok, env = pcall(getsenv, s)
            if ok and type(env) == "table" and env._G and env._G.SendHitsToServer then
                return env._G.SendHitsToServer
            end
        end
    end
    return nil
end

local FX = { step = 1 / 70, BODY = { "UpperTorso", "Head", "LowerTorso", "RightUpperArm", "LeftUpperArm" } }
pcall(function() FX.CU = require(RS.Modules.CombatUtil) end)
pcall(function() FX.Global = require(RS.Global) end)
function FX.vulnerable(m)
    local cu = FX.CU
    if cu and type(cu.IsVulnerable) == "function" then
        local ok, r = pcall(cu.IsVulnerable, cu, m)
        if ok then return r ~= false end
    end
    return true
end
function FX.send(primary, rest)
    if combatThread then
        local f = FX.Global and FX.Global.SendHitsToServer
        local gu = debug and debug.getupvalues or getupvalues
        if type(f) == "function" and type(gu) == "function" then
            local ok, ups = pcall(gu, f)
            if ok and type(ups) == "table" then
                for _, v in pairs(ups) do
                    if type(v) == "thread" and coroutine.status(v) == "suspended" then
                        local ok2 = coroutine.resume(v, primary, rest)
                        if ok2 then FA.route = "game coroutine (70/s)" return true end
                        break
                    end
                end
            end
        end
        sendHits = sendHits or findSendHits()
        if sendHits and pcall(sendHits, primary, rest) then FA.route = "SendHitsToServer" return true end
    end
    local gc = G.GHCode
    if gc and gc.code then
        RegHit:FireServer(primary, rest, nil, gc.code)
        FA.route = "Remote + ma hoc duoc"
    else
        RegHit:FireServer(primary, rest)
        FA.route = "Remote (70/s)"
    end
    return true
end

local function fastHit(mainMob)
    if not (RegAttack and RegHit) then return false end
    local char = LocalPlayer.Character
    local root = getRoot()
    local enemies = workspace:FindFirstChild("Enemies")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not (char and root and enemies and hum) then return false end
    local tool = char:FindFirstChildOfClass("Tool")
    if not tool or (tool.ToolTip ~= "Melee" and tool.ToolTip ~= "Sword") then return false end
    local busy = char:FindFirstChild("Busy")
    if hum.Sit or (busy and busy.Value == true) then return false end

    local step = 1 / math.clamp(FA.Rate or 70, 5, 70)
    local now = os.clock()
    FA.last = math.max(FA.last, now - 0.1)
    local n = math.min(7, math.floor((now - FA.last) / step + 1e-6))
    if n < 1 then return true end

    local cand = {}
    local function consider(e)
        local h = e:FindFirstChildOfClass("Humanoid")
        local r = e:FindFirstChild("HumanoidRootPart")
        if h and r and h.Health > 0 and FX.vulnerable(e) then
            local d = (r.Position - root.Position).Magnitude
            if d <= FA.Range + 10 + r.Size.X / 2 then cand[#cand + 1] = { e = e, d = d } end
        end
    end
    for _, e in ipairs(enemies:GetChildren()) do
        if e ~= mainMob then consider(e) end
    end
    table.sort(cand, function(a, b) return a.d < b.d end)
    local function part(e)
        for _, nm in ipairs(FX.BODY) do
            local pt = e:FindFirstChild(nm)
            if pt then return pt end
        end
        return e:FindFirstChild("HumanoidRootPart")
    end
    local primary
    local rest = {}
    if mainMob and mainMob.Parent and FX.vulnerable(mainMob) then primary = part(mainMob) end
    for _, c in ipairs(cand) do
        local pt = part(c.e)
        if pt then
            if not primary then
                primary = pt
            elseif (#rest + 1) < FA.MaxTargets then
                rest[#rest + 1] = { c.e, pt }
            end
        end
    end
    FA.nHit = (primary and 1 or 0) + #rest
    if not primary then return false end

    FA.last = FA.last + n * step
    for i = 1, n do
        if LocalPlayer.Character ~= char or tool.Parent ~= char then break end
        RegAttack:FireServer(0)
        FX.send(primary, table.clone(rest))
    end
    return true
end

-- ===== Bring Mob (hoc tu Dwac Hub) =====
local ORIGIN = setmetatable({}, { __mode = "k" })
local PULLED = setmetatable({}, { __mode = "k" })
local NCAT = setmetatable({}, { __mode = "k" })
local BORN = setmetatable({}, { __mode = "k" })
local SPAWN_GRACE = 2.5
local RELEASING = setmetatable({}, { __mode = "k" })

do
    if G.GHEnemyConn then pcall(function() G.GHEnemyConn:Disconnect() end) end
    local en = workspace:FindFirstChild("Enemies")
    if en then
        G.GHEnemyConn = en.ChildAdded:Connect(function(m) BORN[m] = os.clock() end)
    end
end

local function unlockMob(m)
    PULLED[m] = nil
    ORIGIN[m] = nil
    local r = m:FindFirstChild("HumanoidRootPart")
    local h = m:FindFirstChildOfClass("Humanoid")
    if r then
        local lock = r:FindFirstChild("GHLock")
        if lock then lock:Destroy() end
    end
    if h then
        local ws, jp = m:GetAttribute("GHWS"), m:GetAttribute("GHJP")
        if ws then h.WalkSpeed = ws m:SetAttribute("GHWS", nil) end
        if jp then h.JumpPower = jp m:SetAttribute("GHJP", nil) end
    end
end

local function releaseMob(m)
    local origin = ORIGIN[m]
    local r = m:FindFirstChild("HumanoidRootPart")
    if not (origin and r) then unlockMob(m) return end
    PULLED[m] = nil
    if RELEASING[m] then return end
    RELEASING[m] = true
    task.spawn(function()
        local last = os.clock()
        while alive() and m.Parent and r.Parent do
            local now = os.clock()
            local dt = math.clamp(now - last, 0.016, 0.2)
            last = now
            local vec = origin.Position - r.Position
            local dist = vec.Magnitude
            if dist <= 3 then break end
            local step = math.min(dist, BR.Speed * dt)
            m:PivotTo(CFrame.new(r.Position + vec.Unit * step) * r.CFrame.Rotation)
            RunService.Heartbeat:Wait()
        end
        RELEASING[m] = nil
        if m.Parent then unlockMob(m) end
    end)
end

local function releaseAll()
    for m in pairs(PULLED) do releaseMob(m) end
end

local function bringMobs(main, target)
    local mhrp = main:FindFirstChild("HumanoidRootPart")
    local enemies = workspace:FindFirstChild("Enemies")
    local root = getRoot()
    if not (mhrp and enemies and root) then return end
    pcall(function() sethiddenproperty(LocalPlayer, "SimulationRadius", math.huge) end)
    pcall(function() sethiddenproperty(LocalPlayer, "MaximumSimulationRadius", math.huge) end)

    local now = os.clock()
    local dt = math.clamp(now - (BR.lastT > 0 and BR.lastT or now - 0.03), 0.016, 0.2)
    BR.lastT = now

    target = target or mhrp.CFrame
    local n, notmine, far = 0, 0, 0
    for _, m in ipairs(enemies:GetChildren()) do
        if (m.Name == main.Name or BR.AllNames) and not RELEASING[m] and not (FARM.skip[m] and FARM.skip[m] > now) then
            local h = m:FindFirstChildOfClass("Humanoid")
            local r = m:FindFirstChild("HumanoidRootPart")
            if h and r and h.Health > 0 then
                if not ORIGIN[m] then ORIGIN[m] = r.CFrame end
                if not BORN[m] then BORN[m] = -1000 end
                local fromOrigin = (ORIGIN[m].Position - target.Position).Magnitude
                if now - BORN[m] < SPAWN_GRACE then
                elseif (r.Position - root.Position).Magnitude > BR.Range or fromOrigin > BR.Leash then
                    far = far + 1
                elseif n < BR.Max then
                    if isnetworkowner then
                        local ok, res = pcall(isnetworkowner, r)
                        if ok and not res then notmine = notmine + 1 end
                    end
                    if now - (NCAT[m] or 0) > 1 then
                        NCAT[m] = now
                        for _, p in ipairs(m:GetChildren()) do
                            if p:IsA("BasePart") then p.CanCollide = false end
                        end
                    end
                    if not r:FindFirstChild("GHLock") then
                        local bv = Instance.new("BodyVelocity")
                        bv.Name = "GHLock"
                        bv.Velocity = Vector3.new(0, 0, 0)
                        bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
                        bv.Parent = r
                    end
                    if not m:GetAttribute("GHWS") then
                        m:SetAttribute("GHWS", h.WalkSpeed)
                        m:SetAttribute("GHJP", h.JumpPower)
                    end
                    h.WalkSpeed = 0
                    h.JumpPower = 0
                    r.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    PULLED[m] = true
                    local vec = target.Position - r.Position
                    local dist = vec.Magnitude
                    pcall(function() h:MoveTo(r.Position) end)
                    if BR.Smooth then
                        if dist > 10 then
                            local step = math.min(dist, BR.Speed * dt)
                            m:PivotTo(CFrame.new(r.Position + vec.Unit * step) * r.CFrame.Rotation)
                        elseif dist > 0.4 then
                            m:PivotTo(CFrame.new(target.Position) * r.CFrame.Rotation)
                        end
                    else
                        m:PivotTo(target)
                    end
                    n = n + 1
                end
            end
        end
    end
    BR.pulled, BR.notmine, BR.far = n, notmine, far
end

-- ===== Tan cong =====
local function attack(mob)
    local hrp = mob:FindFirstChild("HumanoidRootPart")
    local hum = mob:FindFirstChildOfClass("Humanoid")
    local root = getRoot()
    if not (hrp and hum and root) then return end
    setHover(true)

    local fixed = hrp.Position
    FARM.anchor = fixed

    if (root.Position - hrp.Position).Magnitude > 60 then
        flyTo(hrp.CFrame * CFrame.new(0, CFG.Height, 0))
    end

    local t0 = os.clock()
    local lastH, lastChange = hum.Health, os.clock()
    local lastDmg = os.clock()
    local invSince
    local lastBring = 0
    local resting = false
    local driftSince = nil

    while alive() and CFG.Enabled and hum.Health > 0 and mob.Parent and os.clock() - t0 < 30 and questOn() do
        root = getRoot()
        local myHum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if not (root and myHum and hrp.Parent) then break end
        FARM.lastSeen = os.clock()

        local ratio = myHum.Health / math.max(myHum.MaxHealth, 1)
        if REST.Enabled then
            if ratio < REST.Low then resting = true
            elseif ratio > math.min(REST.Low + 0.3, 0.95) then resting = false end
        else
            resting = false
        end

        if not BR.Enabled then
            fixed = hrp.Position
            FARM.anchor = fixed
        elseif (hrp.Position - fixed).Magnitude > 40 then
            driftSince = driftSince or os.clock()
            if os.clock() - driftSince > 1.5 then
                fixed = hrp.Position
                FARM.anchor = fixed
                driftSince = nil
            end
        else
            driftSince = nil
        end

        local h = resting and (CFG.Height + 45) or CFG.Height
        local want = Vector3.new(fixed.X, fixed.Y + h, fixed.Z)
        local wantCF = CFrame.new(want)
        local gap = (root.Position - want).Magnitude
        if gap > 60 or (root.CFrame.LookVector - wantCF.LookVector).Magnitude > 0.3 then
            root.CFrame = wantCF
        elseif gap > 0.4 then
            root.CFrame = CFrame.new(root.Position:Lerp(want, 0.3))
        end
        myHum.AutoRotate = false

        if hum.Health < lastH then lastChange = os.clock() lastDmg = os.clock() end
        lastH = hum.Health

        if BR.Enabled and (not resting) and os.clock() - lastBring > 0.03 then
            lastBring = os.clock()
            bringMobs(mob, CFrame.new(fixed))
        end

        if not FX.vulnerable(mob) then
            invSince = invSince or os.clock()
            if os.clock() - invSince > 1.5 then
                FARM.skip[mob] = os.clock() + 30
                releaseMob(mob)
                say("Quai bat tu (game danh dau), bo qua con nay.")
                break
            end
        else
            invSince = nil
        end

        if os.clock() - lastDmg > 7 and hum.Health >= hum.MaxHealth * 0.98 then
            FARM.skip[mob] = os.clock() + 30
            releaseMob(mob)
            say("Quai bat tu (dang reset), bo qua con nay.")
            break
        end

        if not resting then
            equipWeapon()
            local fastOk = false
            if FA.Enabled and os.clock() > FA.pause then
                fastOk = fastHit(mob)
            end
            if not fastOk then
                local tool = LocalPlayer.Character:FindFirstChildOfClass("Tool")
                if tool then tool:Activate() end
                VirtualUser:Button1Down(Vector2.new(0, 0))
                VirtualUser:Button1Up(Vector2.new(0, 0))
            end
        end
        RunService.Heartbeat:Wait()
    end
    do
        local why = "?"
        if not CFG.Enabled then why = "tat Auto Farm"
        elseif hum.Health <= 0 then why = "quai chet"
        elseif not mob.Parent then why = "quai bien mat"
        elseif os.clock() - t0 >= 30 then why = "qua 30 giay"
        elseif not questOn() then why = "mat quest" end
        dbg(("ket thuc danh %s: %s | keo=%d xa=%d bat tu-bo-qua=%d"):format(mob.Name, why, BR.pulled, BR.far, 0))
    end
    FARM.lastSeen = os.clock()
end

local stepConn
local ncChar, ncAt, ncParts = nil, 0, {}
stepConn = RunService.Stepped:Connect(function()
    if not alive() then stepConn:Disconnect() return end
    if not CFG.Enabled then return end
    local c = LocalPlayer.Character
    if not c then return end
    if c ~= ncChar or os.clock() - ncAt > 2 then
        ncChar, ncAt, ncParts = c, os.clock(), {}
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") then ncParts[#ncParts + 1] = p end
        end
    end
    for i = 1, #ncParts do
        local p = ncParts[i]
        if p.CanCollide then p.CanCollide = false end
    end
    local r = getRoot()
    if r then r.AssemblyLinearVelocity = Vector3.new(0, 0, 0) end
end)

if G.GHIdled then pcall(function() G.GHIdled:Disconnect() end) end
G.GHIdled = LocalPlayer.Idled:Connect(function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new())
end)

-- ===== Vong lap chinh =====
local CURRENT = nil
local tries = 0

local SUB = { entrance = nil }
do
    local saved = opt("SubEntrance", nil)
    if type(saved) == "table" and saved[1] then SUB.entrance = Vector3.new(saved[1], saved[2], saved[3]) end
end

local function findEntrance()
    local found, pick = 0, nil
    for _, o in ipairs(workspace:GetDescendants()) do
        if o:IsA("BasePart") then
            local n = o.Name:lower()
            if n:find("whirl") or n:find("vortex") or n:find("submerge") or n:find("submarine") then
                if found < 8 then
                    found = found + 1
                    dbg(("Cong? %s @ %d,%d,%d"):format(o:GetFullName():sub(-50), o.Position.X, o.Position.Y, o.Position.Z))
                end
                if not pick and (n:find("whirl") or n:find("vortex")) then pick = o.Position end
            end
        end
    end
    if pick then SUB.entrance = pick end
    return pick
end

local function nearbyNPC(maxd)
    local folder = workspace:FindFirstChild("NPCs")
    local root = getRoot()
    if not (folder and root) then return nil end
    local best, bd, bname = nil, maxd, nil
    for _, m in ipairs(folder:GetChildren()) do
        local part = m:IsA("Model") and (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart"))
        if part then
            local d = (part.Position - root.Position).Magnitude
            if d < bd then best, bd, bname = part.CFrame, d, m.Name end
        end
    end
    if best then dbg(("NPC gan nhat: %s cach %dm"):format(bname, math.floor(bd))) end
    return best
end

local function enterSubmerged()
    local e = SUB.entrance
    if not e then
        dbg("Submerged: chua co diem vao")
        say("Chua biet cong vao Submerged Island. Dung ngay tren cong xoay roi bam 'Luu cong vao Submerged' (tab Travel).")
        return false
    end
    setHover(true)
    flyTo(CFrame.new(e + Vector3.new(0, 40, 0)))
    dbg(("Submerged: ha xuong cong @ %d,%d,%d"):format(e.X, e.Y, e.Z))
    local t0, prev, last = os.clock(), nil, os.clock()
    while alive() and CFG.Enabled and os.clock() - t0 < 12 do
        local r = getRoot()
        if not r then return false end
        local now = os.clock()
        local dt = math.clamp(now - last, 0.001, 0.1)
        last = now
        if prev and (r.Position - prev).Magnitude > 100 then
            dbg("Submerged: da duoc dich chuyen vao trong")
            return true
        end
        local goal = e - Vector3.new(0, 30, 0)
        local vec = goal - r.Position
        if vec.Magnitude < 2 then
            r.CFrame = CFrame.new(goal + Vector3.new(math.random(-3, 3), 0, math.random(-3, 3)))
        else
            r.CFrame = CFrame.new(r.Position + vec.Unit * math.min(vec.Magnitude, 45 * dt))
        end
        prev = r.Position
        RunService.Heartbeat:Wait()
    end
    return false
end

local HOOKED = setmetatable({}, { __mode = "k" })
local function mobStats(name)
    local alive_, skipped, nearest = 0, 0, math.huge
    local en, root = workspace:FindFirstChild("Enemies"), getRoot()
    if en then
        for _, m in ipairs(en:GetChildren()) do
            local h, r = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart")
            if m.Name == name and h and r and h.Health > 0 then
                alive_ = alive_ + 1
                if FARM.skip[m] and FARM.skip[m] > os.clock() then skipped = skipped + 1 end
                if root then nearest = math.min(nearest, (r.Position - root.Position).Magnitude) end
            end
        end
    end
    return alive_, skipped, nearest
end

local function farmStep()
    if not getRoot() then task.wait(1) return end
    if CFG.Buso then ensureBuso() end

    local q = pickQuest()
    CURRENT = q
    FARM.questMob = q and q.Mob or nil
    if not q then
        local lo = SEA_RANGE[WORLD][1]
        if getLevel() < lo then
            say(("Level %d thap cho Sea %d (can tu %d)"):format(getLevel(), WORLD, lo))
        else
            say("Khong co quest phu hop level " .. getLevel())
        end
        task.wait(2)
        return
    end

    if not questOn() then
        local npc = npcFor(q)
        if not npc then
            say("Chua biet vi tri NPC " .. q.Quest .. ". Dung canh NPC roi bam 'Luu vi tri NPC'.")
            task.wait(2)
            return
        end
        do
            local a, s, d = mobStats(q.Mob)
            dbg(("BAY VE NPC %s: chu quest=%s | mat quest %.1fs | force=%.1f | quai '%s' song=%d bo qua=%d gan=%dm"):format(
                q.Quest, tostring(questText()), os.clock() - qLastTrue, forceUntil - os.clock(),
                q.Mob, a, s, d == math.huge and -1 or math.floor(d)))
            if not questText() then dbg("UI: " .. dumpQuestLabels()) end
        end
        if q.Quest:find("^Submerged") then
            local near = nearbyNPC(600)
            if near then
                npc = near
            end
            local r1 = getRoot()
            if (not near) and r1 and (r1.Position - npc.Position).Magnitude > 500 then
                if not enterSubmerged() then
                    SUB.fails = (SUB.fails or 0) + 1
                    if SUB.fails >= 2 then
                        SUB.fails = 0
                        CFG.Enabled = false
                        say("Khong vao duoc Submerged. Da tat Auto Farm. Tu vao dao roi bat lai, hoac luu lai cong (tab Travel).")
                        return
                    end
                    task.wait(3)
                    return
                end
                SUB.fails = 0
                task.wait(1.5)
                return
            end
        end
        say("Bay toi NPC " .. q.Quest)
        flyTo(npc)
        setHover(true)
        for _ = 1, 4 do
            local r0 = getRoot()
            if r0 and (r0.Position - npc.Position).Magnitude > 6 then
                r0.CFrame = npc
                task.wait(0.2)
            else
                break
            end
        end
        task.wait(0.5)
        if anyQuestShown() then
            pcall(function() CommF:InvokeServer("AbandonQuest") end)
            task.wait(0.5)
        end
        pcall(function() CommF:InvokeServer("StartQuest", q.Quest, q.Index) end)
        task.wait(0.8)
        qAt = 0
        if hasQuest() then
            tries = 0
            if (not NPCSAVED[q.Quest]) and not QUEST_NPC[q.Quest] then
                local r = getRoot()
                if r then
                    NPCSAVED[q.Quest] = { r.Position.X, r.Position.Y, r.Position.Z }
                    setopt("NPC", NPCSAVED)
                end
            end
        else
            tries = tries + 1
            if tries >= 2 then
                tries = 0
                FARM.kills = 0
                FARM.assumedNeed = q.Need or 7
                forceUntil = os.clock() + 150
                dbg(("Khong doc duoc UI quest: tu dem quai chet toi %d con (toi da 150s)"):format(FARM.assumedNeed))
                say(("Khong doc duoc UI quest: danh %d con roi quay lai NPC."):format(FARM.assumedNeed))
            end
            return
        end
    end

    local mobName = activeQuestMob() or q.Mob
    do
        local en = workspace:FindFirstChild("Enemies")
        if en then
            for _, m in ipairs(en:GetChildren()) do
                if m.Name == mobName and not HOOKED[m] then
                    local h = m:FindFirstChildOfClass("Humanoid")
                    if h then
                        HOOKED[m] = true
                        h.Died:Connect(function() FARM.kills = FARM.kills + 1 end)
                    end
                end
            end
        end
    end

    local mob = nearestMob(mobName, FARM.anchor, MAX_CHASE)
    if mob then
        FARM.scanList = nil
        say(("Lv %d | %s #%d | %s"):format(getLevel(), q.Quest, q.Index, mobName))
        attack(mob)
        return
    end

    if FARM.anchor and os.clock() - FARM.lastSeen < RESPAWN_WAIT then
        setHover(true)
        local root = getRoot()
        local hold = CFrame.new(FARM.anchor + Vector3.new(0, CFG.Height, 0))
        if root and (root.Position - hold.Position).Magnitude > 8 then flyTo(hold) end
        say(("Doi quai hoi sinh... %ds"):format(math.max(0, math.ceil(RESPAWN_WAIT - (os.clock() - FARM.lastSeen)))))
        task.wait(0.3)
        return
    end

    if (not FARM.scanList) or FARM.scanFor ~= mobName then
        FARM.scanList = spawnPoints(mobName, FARM.anchor)
        FARM.scanFor, FARM.scanIdx = mobName, 0
    end
    local list = FARM.scanList
    if #list == 0 then
        setHover(true)
        local names, seen = {}, {}
        pcall(function()
            local rp = getRoot().Position
            for _, p in ipairs(workspace._WorldOrigin.EnemySpawns:GetChildren()) do
                if p:IsA("BasePart") and (p.Position - rp).Magnitude < 800 and not seen[p.Name] and #names < 6 then
                    seen[p.Name] = true
                    names[#names + 1] = p.Name
                end
            end
        end)
        FARM.scanList = nil
        say("Khong thay diem hoi sinh cua " .. mobName .. ". Spawn gan day: " .. table.concat(names, ", "))
        task.wait(2)
        return
    end
    do
        local a, s, d = mobStats(mobName)
        dbg(("QUET SPAWN: khong co quai '%s' quanh anchor | song=%d bo qua=%d gan nhat=%dm | %d diem spawn"):format(
            mobName, a, s, d == math.huge and -1 or math.floor(d), #list))
    end
    FARM.scanIdx = FARM.scanIdx % #list + 1
    FARM.anchor = nil
    say(("Quet diem hoi sinh %d/%d (%s)"):format(FARM.scanIdx, #list, mobName))
    flyTo(list[FARM.scanIdx])
    setHover(true)
    local t0 = os.clock()
    while alive() and CFG.Enabled and os.clock() - t0 < SCAN_DWELL do
        if nearestMob(mobName, nil, MAX_CHASE) then break end
        task.wait(0.25)
    end
end

local function cleanupFarm()
    pcall(function()
        local c = LocalPlayer.Character
        local hum = c and c:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.AutoRotate = true
            hum.PlatformStand = false
        end
        local r = getRoot()
        if r then
            local bv = r:FindFirstChild("HoverBV")
            if bv then bv:Destroy() end
            r.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
        end
        if c then
            for _, n in ipairs({ "HumanoidRootPart", "Head", "UpperTorso", "LowerTorso", "Torso" }) do
                local p = c:FindFirstChild(n)
                if p and p:IsA("BasePart") then p.CanCollide = (n ~= "Head") end
            end
        end
        releaseAll()
        local en = workspace:FindFirstChild("Enemies")
        if en then
            for _, m in ipairs(en:GetChildren()) do
                if PULLED[m] or RELEASING[m] then continue end
                local mr = m:FindFirstChild("HumanoidRootPart")
                local mh = m:FindFirstChildOfClass("Humanoid")
                if mr then
                    local lock = mr:FindFirstChild("GHLock")
                    if lock then lock:Destroy() end
                end
                if mh then
                    local ws, jp = m:GetAttribute("GHWS"), m:GetAttribute("GHJP")
                    if ws then mh.WalkSpeed = ws m:SetAttribute("GHWS", nil) end
                    if jp then mh.JumpPower = jp m:SetAttribute("GHJP", nil) end
                end
            end
        end
    end)
end

task.spawn(function()
    local wasOn = false
    while alive() do
        task.wait(0.2)
        if CFG.Enabled then
            wasOn = true
            local ok, err = pcall(farmStep)
            if not ok then say("Loi: " .. tostring(err)) end
        else
            if wasOn then
                wasOn = false
                forceUntil = 0
                qLastTrue = 0
                qAt = 0
                FARM.anchor, FARM.scanList = nil, nil
                if tween then tween:Cancel() end
                cleanupFarm()
            end
            setHover(false)
        end
    end
end)

task.spawn(function()
    while alive() do
        if FA.Enabled and not CFG.Enabled and os.clock() > FA.pause then
            pcall(fastHit, nil)
        end
        RunService.Heartbeat:Wait()
    end
end)

-- ===== THU VIEN MENU (tu viet) =====
local UI = {}
local UI_GOLD  = Color3.fromRGB(86, 176, 255)
local UI_WIN   = Color3.fromRGB(16, 27, 46)
local UI_PANEL = Color3.fromRGB(12, 20, 36)
local UI_CARD  = Color3.fromRGB(19, 32, 56)
local UI_ROW   = Color3.fromRGB(27, 44, 76)
local UI_ROWHI = Color3.fromRGB(42, 66, 110)
local UI_TEXT  = Color3.fromRGB(255, 255, 255)
local UI_DIM   = Color3.fromRGB(205, 222, 245)
local UI_SUB   = Color3.fromRGB(145, 170, 205)
local UI_LINE  = Color3.fromRGB(58, 96, 156)
local UI_DARK  = Color3.fromRGB(255, 255, 255)

local function mk(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end
local function corner(o, r) return mk("UICorner", { CornerRadius = UDim.new(0, r or 6) }, o) end
local function stroke(o, color, th, tr)
    return mk("UIStroke", {
        Color = color, Thickness = th or 1, Transparency = tr or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, o)
end
local function pad(o, l, t, r, b)
    t = t or l
    r = r or l
    b = b or t
    return mk("UIPadding", {
        PaddingLeft = UDim.new(0, l), PaddingTop = UDim.new(0, t),
        PaddingRight = UDim.new(0, r), PaddingBottom = UDim.new(0, b),
    }, o)
end
local function vlist(o, gap)
    return mk("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, gap or 0) }, o)
end
local function fmtNum(v) return tostring(math.floor(v * 1000 + 0.5) / 1000) end
local function fire(cb, ...)
    if not cb then return end
    local a = table.pack(...)
    task.spawn(function()
        local ok, err = pcall(cb, table.unpack(a, 1, a.n))
        if not ok then warn("[MISAKEPROVIP] loi callback: " .. tostring(err)) end
    end)
end

function UI.CreateMain(cfg)
    cfg = cfg or {}
    local gui = mk("ScreenGui", {
        Name = "MISAKEPROVIPUI", ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
    })
    local okp = pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
    if not okp or not gui.Parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

    local conns = {}
    local function track(c) conns[#conns + 1] = c return c end
    gui.Destroying:Connect(function()
        for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    end)

    local W, H = 580, 350
    local win = mk("Frame", {
        Name = "Window", Size = UDim2.new(0, W, 0, H),
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
        BackgroundColor3 = UI_WIN, BackgroundTransparency = 0.08, BorderSizePixel = 0,
    }, gui)
    corner(win, 12)
    stroke(win, UI_LINE, 2, 0.1)
    local scale = mk("UIScale", {}, win)
    local function fit()
        local cam = workspace.CurrentCamera
        if not cam then return end
        local v = cam.ViewportSize
        scale.Scale = math.clamp(math.min(v.X / (W + 40), v.Y / (H + 40)), 0.5, 1)
    end
    fit()
    if workspace.CurrentCamera then
        track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit))
    end

    local Main = { Gui = gui, Window = win }

    local top = mk("Frame", { Name = "Top", Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1 }, win)
    local logo = mk("TextLabel", {
        Size = UDim2.new(0, 24, 0, 24), Position = UDim2.new(0, 10, 0, 6),
        BackgroundColor3 = UI_GOLD, BorderSizePixel = 0, Text = "M", TextColor3 = UI_DARK,
        Font = Enum.Font.GothamBold, TextSize = 14,
    }, top)
    corner(logo, 12)
    mk("TextLabel", {
        Size = UDim2.new(1, -140, 1, 0), Position = UDim2.new(0, 70, 0, 0), BackgroundTransparency = 1,
        RichText = true, Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = UI_TEXT,
        Text = string.format('<font color="rgb(120,195,255)">%s</font> <font color="rgb(255,255,255)">%s</font>',
            cfg.Title or "Hub", cfg.Desc or ""),
    }, top)
    local function topBtn(text, x)
        local b = mk("TextButton", {
            Size = UDim2.new(0, 24, 0, 24), Position = UDim2.new(1, x, 0, 6), BackgroundColor3 = UI_ROW,
            BorderSizePixel = 0, Text = text, TextColor3 = UI_TEXT, Font = Enum.Font.GothamBold, TextSize = 14,
        }, top)
        corner(b, 12)
        return b
    end
    local hideBtn = topBtn("-", -62)
    local closeBtn = topBtn("X", -34)

    local side = mk("Frame", {
        Position = UDim2.new(0, 8, 0, 38), Size = UDim2.new(0, 160, 1, -46),
        BackgroundColor3 = UI_PANEL, BackgroundTransparency = 0.1, BorderSizePixel = 0,
    }, win)
    corner(side, 10)
    stroke(side, UI_LINE, 1, 0.4)

    local search = mk("Frame", {
        Position = UDim2.new(0, 8, 0, 8), Size = UDim2.new(1, -16, 0, 28),
        BackgroundColor3 = UI_ROW, BorderSizePixel = 0, ClipsDescendants = true,
    }, side)
    corner(search, 8)
    mk("TextLabel", {
        Size = UDim2.new(0, 24, 1, 0), Position = UDim2.new(0, 4, 0, 0), BackgroundTransparency = 1,
        Text = "🔍", TextSize = 13, TextColor3 = UI_SUB, Font = Enum.Font.Gotham,
    }, search)
    local box = mk("TextBox", {
        Size = UDim2.new(1, -34, 1, 0), Position = UDim2.new(0, 30, 0, 0), BackgroundTransparency = 1,
        Text = "", PlaceholderText = "Search", PlaceholderColor3 = UI_SUB,
        TextColor3 = UI_TEXT, Font = Enum.Font.GothamMedium, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false,
        TextTruncate = Enum.TextTruncate.AtEnd, ClipsDescendants = true, TextWrapped = false,
    }, search)

    local tabs = mk("ScrollingFrame", {
        Position = UDim2.new(0, 4, 0, 44), Size = UDim2.new(1, -8, 1, -50), BackgroundTransparency = 1,
        BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = UI_LINE,
        CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
    }, side)
    vlist(tabs, 3)
    pad(tabs, 4, 4, 4, 4)

    local content = mk("Frame", {
        Position = UDim2.new(0, 176, 0, 38), Size = UDim2.new(1, -184, 1, -46),
        BackgroundColor3 = UI_PANEL, BackgroundTransparency = 0.1, BorderSizePixel = 0,
    }, win)
    corner(content, 10)
    stroke(content, UI_LINE, 1, 0.4)
    local pageTitle = mk("TextLabel", {
        Position = UDim2.new(0, 12, 0, 6), Size = UDim2.new(1, -50, 0, 24), BackgroundTransparency = 1,
        Text = "", TextColor3 = UI_TEXT, Font = Enum.Font.GothamBold, TextSize = 15,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, content)
    mk("TextLabel", {
        Position = UDim2.new(1, -34, 0, 6), Size = UDim2.new(0, 24, 0, 24), BackgroundTransparency = 1,
        Text = "🔍", TextSize = 14, TextColor3 = UI_SUB, Font = Enum.Font.Gotham,
    }, content)
    local holder = mk("Frame", {
        Position = UDim2.new(0, 6, 0, 34), Size = UDim2.new(1, -12, 1, -40),
        BackgroundTransparency = 1, ClipsDescendants = true,
    }, content)

    local pages, current = {}, nil
    local function showPage(p)
        current = p
        for _, q in ipairs(pages) do
            local on = (q == p)
            q.frame.Visible = on
            q.sel.Enabled = on
            q.btn.BackgroundTransparency = on and 0.35 or 1
            q.btn.TextColor3 = on and UI_TEXT or UI_DIM
        end
        pageTitle.Text = p.title
    end

    local function applySearch()
        local q = box.Text:lower():gsub("^%s+", ""):gsub("%s+$", "")
        local firstVisible
        for _, pg in ipairs(pages) do
            local any = false
            for _, S in ipairs(pg.sections) do
                local secMatch = (q == "") or (S.title:lower():find(q, 1, true) ~= nil)
                local secAny = false
                for _, rw in ipairs(S.rows) do
                    local m = secMatch or (rw.text:find(q, 1, true) ~= nil)
                    rw.frame.Visible = m
                    if m then secAny = true end
                end
                S.card.Visible = secAny or (#S.rows == 0 and q == "")
                if S.card.Visible then any = true end
            end
            pg.btn.Visible = (q == "") or any
            if pg.btn.Visible and not firstVisible then firstVisible = pg end
        end
        if current and (not current.btn.Visible) and firstVisible then showPage(firstVisible) end
    end
    box:GetPropertyChangedSignal("Text"):Connect(applySearch)

    function Main.CreatePage(info)
        info = info or {}
        local name = info.Page_Name or "Page"
        local p = { name = name, title = info.Page_Title or name, sections = {} }

        p.btn = mk("TextButton", {
            Size = UDim2.new(1, -6, 0, 30), BackgroundTransparency = 1, Text = name,
            TextColor3 = UI_DIM, Font = Enum.Font.GothamMedium, TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false, LayoutOrder = (({ Discord = 0, Server = 1, Info = 2, Farm = 3, Combat = 4, Stats = 5, ESP = 6, Travel = 7, Event = 8, Misc = 9 })[name]) or (#pages + 1),
        }, tabs)
        pad(p.btn, 12, 0, 4, 0)
        p.btn.BackgroundColor3 = UI_ROW
        corner(p.btn, 8)
        p.sel = stroke(p.btn, UI_GOLD, 1, 0.45)
        p.sel.Enabled = false

        p.frame = mk("ScrollingFrame", {
            Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
            ScrollBarThickness = 3, ScrollBarImageColor3 = UI_LINE, CanvasSize = UDim2.new(0, 0, 0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
        }, holder)
        vlist(p.frame, 8)
        pad(p.frame, 0, 2, 6, 6)

        table.insert(pages, p)
        p.btn.MouseButton1Click:Connect(function() showPage(p) end)
        if #pages == 1 then showPage(p) end

        local Page = {}

        function Page.CreateSection(title)
            title = tostring(title or "")
            local card = mk("Frame", {
                Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = UI_CARD, BackgroundTransparency = 0.1, BorderSizePixel = 0,
                LayoutOrder = #p.sections + 1,
            }, p.frame)
            corner(card, 8)
            stroke(card, UI_LINE, 1, 0.55)
            pad(card, 6, 6, 6, 8)
            vlist(card, 5)

            local head = mk("Frame", { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, LayoutOrder = 0 }, card)
            mk("TextLabel", {
                Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = title,
                TextColor3 = UI_TEXT, Font = Enum.Font.GothamBold, TextSize = 14,
            }, head)
            local line = mk("Frame", {
                Size = UDim2.new(0.42, 0, 0, 2), Position = UDim2.new(0.29, 0, 0, 24),
                BackgroundColor3 = UI_GOLD, BorderSizePixel = 0,
            }, head)
            mk("UIGradient", {
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0),
                    NumberSequenceKeypoint.new(0.75, 0), NumberSequenceKeypoint.new(1, 1),
                }),
            }, line)

            local S = { card = card, title = title, rows = {}, order = 0 }
            table.insert(p.sections, S)

            local function nextOrder()
                S.order = S.order + 1
                return S.order
            end
            local function reg(frame, ttl, desc)
                table.insert(S.rows, { frame = frame, text = (tostring(ttl or "") .. " " .. tostring(desc or "")):lower() })
            end
            local function addRow(h, ttl, desc)
                local r = mk("Frame", {
                    Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = UI_ROW, BackgroundTransparency = 0.05,
                    BorderSizePixel = 0, LayoutOrder = nextOrder(),
                }, card)
                corner(r, 7)
                reg(r, ttl, desc)
                return r
            end
            local function rowTitle(r, text, hasDesc, rightGap)
                return mk("TextLabel", {
                    Position = UDim2.new(0, 12, 0, hasDesc and 5 or 0),
                    Size = UDim2.new(1, -(rightGap or 56), 0, hasDesc and 20 or r.Size.Y.Offset),
                    BackgroundTransparency = 1, Text = text, TextColor3 = UI_TEXT, Font = Enum.Font.GothamBold,
                    TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
                }, r)
            end

            local Sec = {}

            function Sec.CreateToggle(info2, cb)
                info2 = info2 or {}
                local hasDesc = info2.Desc ~= nil and info2.Desc ~= ""
                local r = addRow(hasDesc and 46 or 36, info2.Title, info2.Desc)
                rowTitle(r, tostring(info2.Title or ""), hasDesc)
                if hasDesc then
                    mk("TextLabel", {
                        Position = UDim2.new(0, 12, 0, 25), Size = UDim2.new(1, -56, 0, 16), BackgroundTransparency = 1,
                        Text = info2.Desc, TextColor3 = UI_SUB, Font = Enum.Font.Gotham, TextSize = 11,
                        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
                    }, r)
                end
                local boxF = mk("Frame", {
                    Size = UDim2.new(0, 22, 0, 22), Position = UDim2.new(1, -34, 0.5, -11),
                    BackgroundColor3 = UI_GOLD, BackgroundTransparency = 1, BorderSizePixel = 0,
                }, r)
                corner(boxF, 6)
                stroke(boxF, UI_GOLD, 2, 0)
                local tick = mk("TextLabel", {
                    Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "✓", TextColor3 = UI_DARK,
                    Font = Enum.Font.GothamBold, TextSize = 15, Visible = false,
                }, boxF)
                local state = info2.Default and true or false
                local function paint()
                    boxF.BackgroundTransparency = state and 0 or 1
                    tick.Visible = state
                end
                local T = {}
                function T.Get() return state end
                function T.Set(v, silent)
                    state = v and true or false
                    paint()
                    if not silent then fire(cb, state) end
                end
                local hit = mk("TextButton", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "" }, r)
                hit.MouseButton1Click:Connect(function() T.Set(not state) end)
                paint()
                return T
            end

            function Sec.CreateButton(info2, cb)
                info2 = info2 or {}
                local r = addRow(36, info2.Title, info2.Desc)
                local b = mk("TextButton", {
                    Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = tostring(info2.Title or ""),
                    TextColor3 = UI_TEXT, Font = Enum.Font.GothamBold, TextSize = 13,
                    TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                }, r)
                pad(b, 12, 0, 36, 0)
                mk("TextLabel", {
                    Size = UDim2.new(0, 24, 1, 0), Position = UDim2.new(1, -30, 0, 0), BackgroundTransparency = 1,
                    Text = "›", TextColor3 = UI_GOLD, Font = Enum.Font.GothamBold, TextSize = 22,
                }, r)
                b.MouseButton1Click:Connect(function()
                    TweenService:Create(r, TweenInfo.new(0.08), { BackgroundColor3 = UI_ROWHI }):Play()
                    task.delay(0.12, function()
                        TweenService:Create(r, TweenInfo.new(0.15), { BackgroundColor3 = UI_ROW }):Play()
                    end)
                    fire(cb)
                end)
                return { Click = function() fire(cb) end }
            end

            function Sec.CreateDropdown(info2, cb)
                info2 = info2 or {}
                local wrap = mk("Frame", {
                    Size = UDim2.new(1, 0, 0, 36), AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = nextOrder(),
                }, card)
                vlist(wrap, 3)
                reg(wrap, info2.Title, info2.Desc)

                local head2 = mk("Frame", {
                    Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = UI_ROW, BackgroundTransparency = 0.05,
                    BorderSizePixel = 0, LayoutOrder = 0,
                }, wrap)
                corner(head2, 7)
                local values = info2.Values or {}
                local cur = info2.Default or values[1]
                local lbl = mk("TextLabel", {
                    Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(1, -44, 1, 0), BackgroundTransparency = 1,
                    Text = "", TextColor3 = UI_TEXT, Font = Enum.Font.GothamBold, TextSize = 13,
                    TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
                }, head2)
                local arrow = mk("TextLabel", {
                    Size = UDim2.new(0, 24, 0, 24), Position = UDim2.new(1, -32, 0.5, -12), BackgroundTransparency = 1,
                    Text = "›", TextColor3 = UI_GOLD, Font = Enum.Font.GothamBold, TextSize = 22,
                }, head2)
                local opts = mk("Frame", {
                    Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1, Visible = false, LayoutOrder = 1,
                }, wrap)
                vlist(opts, 3)
                pad(opts, 10, 0, 0, 0)

                local D, btns = {}, {}
                local function render()
                    lbl.Text = (info2.Title and (tostring(info2.Title) .. ": ") or "") .. tostring(cur == nil and "-" or cur)
                    for v, b in pairs(btns) do
                        b.TextColor3 = (v == cur) and UI_GOLD or UI_TEXT
                    end
                end
                function D.Get() return cur end
                function D.Set(v, silent)
                    cur = v
                    render()
                    if not silent then fire(cb, v) end
                end
                function D.Close()
                    opts.Visible = false
                    arrow.Rotation = 0
                end
                local function build(list)
                    for _, ob in pairs(btns) do ob:Destroy() end
                    table.clear(btns)
                    for i, v in ipairs(list) do
                        local ob = mk("TextButton", {
                            Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = UI_CARD, BorderSizePixel = 0,
                            Text = tostring(v), TextColor3 = UI_TEXT, Font = Enum.Font.GothamMedium, TextSize = 12,
                            LayoutOrder = i,
                        }, opts)
                        corner(ob, 6)
                        btns[v] = ob
                        ob.MouseButton1Click:Connect(function()
                            D.Set(v)
                            D.Close()
                        end)
                    end
                end
                function D.Refresh(list)
                    values = list
                    if cur == nil or not table.find(list, cur) then cur = list[1] end
                    build(list)
                    render()
                end
                build(values)
                local hit = mk("TextButton", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "" }, head2)
                hit.MouseButton1Click:Connect(function()
                    opts.Visible = not opts.Visible
                    arrow.Rotation = opts.Visible and 90 or 0
                end)
                render()
                return D
            end

            function Sec.CreateSlider(info2, cb)
                info2 = info2 or {}
                local r = addRow(52, info2.Title, info2.Desc)
                local vmin, vmax, step = info2.Min or 0, info2.Max or 100, info2.Step or 1
                local val = math.clamp(info2.Default or vmin, vmin, vmax)
                rowTitle(r, tostring(info2.Title or ""), false, 110).Size = UDim2.new(1, -110, 0, 32)
                local valBox = mk("TextLabel", {
                    Size = UDim2.new(0, 72, 0, 22), Position = UDim2.new(1, -84, 0, 5),
                    BackgroundColor3 = UI_CARD, BorderSizePixel = 0, Text = "", TextColor3 = UI_TEXT,
                    Font = Enum.Font.GothamBold, TextSize = 13,
                }, r)
                corner(valBox, 6)
                local bar = mk("Frame", {
                    Position = UDim2.new(0, 12, 0, 38), Size = UDim2.new(1, -24, 0, 4),
                    BackgroundColor3 = Color3.fromRGB(44, 68, 108), BorderSizePixel = 0,
                }, r)
                corner(bar, 2)
                local fill = mk("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = UI_GOLD, BorderSizePixel = 0 }, bar)
                corner(fill, 2)
                local knob = mk("Frame", {
                    Size = UDim2.new(0, 12, 0, 12), AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.new(0, 0, 0.5, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
                }, bar)
                corner(knob, 6)

                local function paint()
                    local a = (val - vmin) / math.max(vmax - vmin, 1e-9)
                    fill.Size = UDim2.new(a, 0, 1, 0)
                    knob.Position = UDim2.new(a, 0, 0.5, 0)
                    valBox.Text = fmtNum(val)
                end
                local function setFromX(x)
                    local a = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
                    local v = vmin + a * (vmax - vmin)
                    v = math.floor(v / step + 0.5) * step
                    v = math.clamp(v, vmin, vmax)
                    v = math.floor(v * 1000 + 0.5) / 1000
                    if v ~= val then
                        val = v
                        paint()
                        fire(cb, val)
                    end
                end

                local dragging = false
                local function isPress(i)
                    return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
                end
                local area = mk("TextButton", {
                    Position = UDim2.new(0, 6, 0, 28), Size = UDim2.new(1, -12, 0, 22),
                    BackgroundTransparency = 1, Text = "",
                }, r)
                area.InputEnded:Connect(function(i)
                    if isPress(i) then dragging = false end
                end)
                area.InputBegan:Connect(function(i)
                    if isPress(i) then
                        dragging = true
                        setFromX(i.Position.X)
                    end
                end)
                track(UIS.InputChanged:Connect(function(i)
                    if dragging and i.UserInputType == Enum.UserInputType.MouseMovement
                        and not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
                        dragging = false
                    end
                    if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement
                        or i.UserInputType == Enum.UserInputType.Touch) then
                        setFromX(i.Position.X)
                    end
                end))
                track(UIS.InputEnded:Connect(function(i)
                    if isPress(i) then dragging = false end
                end))

                paint()
                local Sl = {}
                function Sl.Get() return val end
                function Sl.Set(v)
                    val = math.clamp(v, vmin, vmax)
                    paint()
                end
                return Sl
            end

            function Sec.CreateLabel(info2)
                info2 = info2 or {}
                local r = mk("Frame", {
                    Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundColor3 = UI_ROW, BackgroundTransparency = 0.05, BorderSizePixel = 0,
                    LayoutOrder = nextOrder(),
                }, card)
                corner(r, 7)
                pad(r, 12, 8, 12, 8)
                local l = mk("TextLabel", {
                    Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
                    Text = tostring(info2.Title or ""), TextColor3 = UI_DIM, Font = Enum.Font.Gotham, TextSize = 12,
                    TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
                }, r)
                reg(r, info2.Title, "")
                return { Label = l, Set = function(t) l.Text = tostring(t) end }
            end

            return Sec
        end

        return Page
    end

    local fab = mk("TextButton", {
        Size = UDim2.new(0, 30, 0, 30), Position = UDim2.new(0.5, -15, 0, 4), BackgroundColor3 = UI_GOLD, BackgroundTransparency = 0.35,
        BorderSizePixel = 0, Text = "M", TextColor3 = UI_DARK, Font = Enum.Font.GothamBold, TextSize = 15, ZIndex = 5,
    }, gui)
    corner(fab, 15)
    local function toggleWin() win.Visible = not win.Visible end
    fab.MouseButton1Click:Connect(toggleWin)
    hideBtn.MouseButton1Click:Connect(toggleWin)
    track(UIS.InputBegan:Connect(function(i, gp)
        if (not gp) and i.KeyCode == Enum.KeyCode.RightShift then toggleWin() end
    end))
    closeBtn.MouseButton1Click:Connect(function()
        if Main.OnClose then pcall(Main.OnClose) end
        gui:Destroy()
    end)

    local dragging, dragStart, startPos
    top.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, dragStart, startPos = true, i.Position, win.Position
            i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    track(UIS.InputChanged:Connect(function(i)
        if dragging and i.UserInputType == Enum.UserInputType.MouseMovement
            and not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
            dragging = false
        end
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement
            or i.UserInputType == Enum.UserInputType.Touch) then
            local d = (i.Position - dragStart) / scale.Scale
            win.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end))

    return Main
end

-- ===== DUNG MENU MISAKEPROVIP =====
local gui, win, infoLabel
local Main = UI.CreateMain({ Title = "MISAKEPROVIP", Desc = "- Blox Fruits" })
gui, win = Main.Gui, Main.Window
Main.OnClose = function()
    CFG.Enabled = false
    if tween then tween:Cancel() end
    setHover(false)
end

do
local PageFarm = Main.CreatePage({ Page_Name = "Farm", Page_Title = "Farm" })
local SecAuto = PageFarm.CreateSection("Auto Farm")
statusLabel = SecAuto.CreateLabel({ Title = "Đang tắt. Bật Auto Farm để bắt đầu." }).Label
SecAuto.CreateToggle({
    Title = "Auto Farm", Desc = "Tự nhận quest, bay tới quái và đánh", Default = CFG.Enabled,
}, function(v)
    CFG.Enabled = v
    if not v then
        if tween then tween:Cancel() end
        setHover(false)
        say("Đã tắt.")
    else
        say("Đang chạy...")
    end
end)
SecAuto.CreateDropdown({ Title = "Vũ khí", Values = WEAPONS, Default = CFG.WeaponTip }, function(v)
    CFG.WeaponTip = v
    setopt("Weapon", v)
end)

local SecMove = PageFarm.CreateSection("Di chuyển")
SecMove.CreateSlider({ Title = "Độ cao trên đầu quái", Min = 5, Max = 40, Step = 1, Default = CFG.Height }, function(v)
    CFG.Height = v
    setopt("Height", v)
end)
SecMove.CreateDropdown({ Title = "Kiểu bay", Values = { "Lerp", "TweenService" }, Default = CFG.Move }, function(v)
    CFG.Move = v
    setopt("Move", v)
end)
SecMove.CreateSlider({ Title = "Tốc độ bay", Min = 100, Max = 400, Step = 25, Default = CFG.Speed }, function(v)
    CFG.Speed = v
    setopt("Speed", v)
end)
SecMove.CreateButton({ Title = "Lưu vị trí NPC (đứng cạnh NPC rồi bấm)" }, function()
    local r = getRoot()
    if CURRENT and r then
        NPCSAVED[CURRENT.Quest] = { r.Position.X, r.Position.Y, r.Position.Z }
        setopt("NPC", NPCSAVED)
        say("Đã lưu vị trí NPC cho " .. CURRENT.Quest)
    else
        say("Chưa có quest hiện tại, bật Auto Farm một lúc rồi thử lại.")
    end
end)

end

do
local PageCombat = Main.CreatePage({ Page_Name = "Combat", Page_Title = "Combat" })
local SecFA = PageCombat.CreateSection("Fast Attack")
SecFA.CreateToggle({
    Title = "Fast Attack", Desc = "Đánh nhanh, trúng nhiều quái cùng lúc", Default = FA.Enabled,
}, function(v)
    FA.Enabled = v
    setopt("FA", v)
end)
SecFA.CreateSlider({ Title = "Số đòn mỗi giây (tối đa 70)", Min = 5, Max = 70, Step = 5, Default = FA.Rate }, function(v)
    FA.Rate = v
    setopt("FARate", v)
end)
SecFA.CreateSlider({ Title = "Tầm Fast Attack", Min = 20, Max = 200, Step = 10, Default = FA.Range }, function(v)
    FA.Range = v
    setopt("FARange", v)
end)
SecFA.CreateSlider({ Title = "Số quái mỗi đòn", Min = 1, Max = 15, Step = 1, Default = FA.MaxTargets }, function(v)
    FA.MaxTargets = v
    setopt("FAMax2", v)
end)

local SecBR = PageCombat.CreateSection("Bring Mob")
SecBR.CreateToggle({
    Title = "Bring Mob", Desc = "Kéo quái cùng loại về một điểm dưới chân", Default = BR.Enabled,
}, function(v)
    BR.Enabled = v
    setopt("BR", v)
    if not v then releaseAll() end
end)
SecBR.CreateSlider({ Title = "Tầm kéo quái", Min = 50, Max = 600, Step = 25, Default = BR.Range }, function(v)
    BR.Range = v
    setopt("BRRange2", v)
end)
SecBR.CreateToggle({
    Title = "Kéo cả quái khác loại", Desc = "Kéo mọi quái trong tầm, không chỉ quái của quest", Default = BR.AllNames,
}, function(v)
    BR.AllNames = v
    setopt("BRAll", v)
end)
SecBR.CreateSlider({ Title = "Giới hạn xa chỗ hồi sinh", Min = 30, Max = 600, Step = 10, Default = BR.Leash }, function(v)
    BR.Leash = v
    setopt("BRLeash4", v)
end)
SecBR.CreateToggle({
    Title = "Kéo mượt (trượt dần)", Desc = "Bật = quái đi/trượt về (không bị reset bất tử). Tắt = dịch chuyển tức thì", Default = BR.Smooth,
}, function(v)
    BR.Smooth = v
    setopt("BRSmooth2", v)
end)
SecBR.CreateSlider({ Title = "Tốc độ kéo (stud/giây)", Min = 30, Max = 400, Step = 10, Default = BR.Speed }, function(v)
    BR.Speed = v
    setopt("BRSpeed2", v)
end)
SecBR.CreateSlider({ Title = "Số quái kéo tối đa", Min = 1, Max = 15, Step = 1, Default = BR.Max }, function(v)
    BR.Max = v
    setopt("BRMax", v)
end)

local SecRace = PageCombat.CreateSection("Race (tộc)")
G.GHV3 = opt("V3", false)
G.GHV4 = opt("V4", false)
SecRace.CreateToggle({ Title = "Auto bật Race V3", Desc = "Tự kích hoạt V3 khi hết hiệu lực", Default = G.GHV3 }, function(v)
    G.GHV3 = v
    setopt("V3", v)
end)
SecRace.CreateToggle({ Title = "Auto bật Race V4", Desc = "Tự bấm Y khi thanh V4 đầy (cần đã thức tỉnh V4)", Default = G.GHV4 }, function(v)
    G.GHV4 = v
    setopt("V4", v)
end)
local function pressKey(code)
    pcall(function()
        local vim = game:GetService("VirtualInputManager")
        vim:SendKeyEvent(true, code, false, game)
        task.wait(0.1)
        vim:SendKeyEvent(false, code, false, game)
    end)
end
task.spawn(function()
    local lastV4 = 0
    while alive() do
        local c = LocalPlayer.Character
        if c then
            if G.GHV3 then
                local rt = c:FindFirstChild("RaceTransformed")
                if rt and rt:IsA("BoolValue") and not rt.Value then
                    pcall(function() RS.Remotes.CommE:FireServer("ActivateAbility") end)
                end
            end
            if G.GHV4 and os.clock() - lastV4 > 15 then
                local en = c:FindFirstChild("RaceEnergy")
                if en and en:IsA("ValueBase") and tonumber(en.Value) and en.Value >= 1 then
                    lastV4 = os.clock()
                    pressKey(Enum.KeyCode.Y)
                end
            end
        end
        task.wait(2)
    end
end)

local SecOther = PageCombat.CreateSection("Khác")
SecOther.CreateToggle({ Title = "Nghỉ khi máu thấp", Desc = "Bay lên cao nghỉ, ngừng đánh tới khi hồi máu (tắt = đánh liên tục)", Default = REST.Enabled }, function(v)
    REST.Enabled = v
    setopt("Rest", v)
end)
SecOther.CreateSlider({ Title = "Nghỉ khi máu dưới (%)", Min = 10, Max = 60, Step = 5, Default = math.floor(REST.Low * 100 + 0.5) }, function(v)
    REST.Low = v / 100
    setopt("RestLow", REST.Low)
end)
SecOther.CreateToggle({ Title = "Auto Buso", Desc = "Tự bật Haki vũ trang", Default = CFG.Buso }, function(v)
    CFG.Buso = v
    setopt("Buso", v)
end)

local SecKen = PageCombat.CreateSection("Haki")
SecKen.CreateToggle({ Title = "Auto Ken (Haki quan sát)", Desc = "Tự bật Ken để né đòn", Default = opt("Ken", false) }, function(v)
    G.GHKen = v
    setopt("Ken", v)
end)
G.GHKen = opt("Ken", false)
task.spawn(function()
    while alive() do
        if G.GHKen then
            pcall(function() RS.Remotes.CommE:FireServer("Ken", true) end)
        end
        task.wait(8)
    end
end)

end

do
local STATS = { "Melee", "Defense", "Sword", "Gun", "Demon Fruit" }
local PageStats = Main.CreatePage({ Page_Name = "Stats", Page_Title = "Chỉ số" })
local SecStat = PageStats.CreateSection("Auto cộng điểm")
local statPick = opt("StatPick", "Melee")
local statAmt = opt("StatAmt", 3)
G.GHStat = false
SecStat.CreateDropdown({ Title = "Chỉ số", Values = STATS, Default = statPick }, function(v)
    statPick = v
    setopt("StatPick", v)
end)
SecStat.CreateSlider({ Title = "Điểm mỗi lần", Min = 1, Max = 10, Step = 1, Default = statAmt }, function(v)
    statAmt = v
    setopt("StatAmt", v)
end)
SecStat.CreateToggle({ Title = "Auto Stats", Desc = "Tự cộng điểm khi có điểm dư", Default = false }, function(v)
    G.GHStat = v
end)
task.spawn(function()
    while alive() do
        if G.GHStat then
            pcall(function() CommF:InvokeServer("AddPoint", statPick, statAmt) end)
        end
        task.wait(2)
    end
end)

end

do
local PageMisc = Main.CreatePage({ Page_Name = "Misc", Page_Title = "Tiện ích" })
local SecMisc = PageMisc.CreateSection("Tiện ích")
G.GHFruit = false
SecMisc.CreateToggle({ Title = "Auto nhặt trái ác quỷ", Desc = "Khi tắt Auto Farm, bay tới trái rơi ngoài map", Default = false }, function(v)
    G.GHFruit = v
end)
task.spawn(function()
    while alive() do
        if G.GHFruit and not CFG.Enabled then
            pcall(function()
                local r = getRoot()
                if not r then return end
                for _, o in ipairs(workspace:GetChildren()) do
                    if o:IsA("Tool") and o.Name:find("Fruit") and o:FindFirstChild("Handle") then
                        r.CFrame = o.Handle.CFrame
                        task.wait(0.6)
                        break
                    end
                end
            end)
        end
        task.wait(3)
    end
end)
SecMisc.CreateToggle({ Title = "Auto Rejoin khi bị kick", Desc = "Tự vào lại server khi mất kết nối", Default = opt("Rejoin", false) }, function(v)
    G.GHRejoin = v
    setopt("Rejoin", v)
end)
G.GHRejoin = opt("Rejoin", false)
pcall(function()
    game:GetService("GuiService").ErrorMessageChanged:Connect(function()
        if G.GHRejoin and alive() then
            task.wait(2)
            game:GetService("TeleportService"):Teleport(game.PlaceId, LocalPlayer)
        end
    end)
end)
SecMisc.CreateButton({ Title = "Nhập tất cả code (Redeem all)" }, function()
    task.spawn(function()
        local codes = {
            "EASTEREXP", "LIGHTNINGABUSE", "KITT_RESET", "Sub2OfficialNoobie", "Axiore", "BIGNEWS", "Bluxxy",
            "CHANDLER", "Enyu_is_Pro", "FUDD10", "fudd10_v2", "JCWK", "kittgaming", "Magicbus", "Starcodeheo",
            "StrawHatMaine", "Sub2CaptainMaui", "Sub2Daigrock", "Sub2Fer999", "SUB2GAMERROBOT_EXP1",
            "SUB2GAMERROBOT_RESET1", "SUB2NOOBMASTER123", "Sub2UncleKizaru", "TantaiGaming", "THEGREATACE",
        }
        local rem = RS:FindFirstChild("Remotes")
        local red = rem and rem:FindFirstChild("Redeem")
        if not red then say("Không tìm thấy Remote Redeem.") return end
        local ok_n = 0
        for i, c in ipairs(codes) do
            say(("Nhập code %d/%d: %s"):format(i, #codes, c))
            local ok, res = pcall(function() return red:InvokeServer(c) end)
            dbg("code " .. c .. ": " .. tostring(ok and res))
            if ok and res then ok_n = ok_n + 1 end
            task.wait(0.7)
        end
        say(("Nhập xong %d code (xem Nhật ký để biết code nào dùng được)."):format(#codes))
    end)
end)
SecMisc.CreateButton({ Title = "Đặt điểm hồi sinh tại đây" }, function()
    pcall(function() CommF:InvokeServer("SetSpawnPoint") end)
    say("Đã đặt điểm hồi sinh.")
end)
SecMisc.CreateButton({ Title = "Giảm lag (FPS Boost)" }, function()
    pcall(function()
        local L = game:GetService("Lighting")
        L.GlobalShadows = false
        L.FogEnd = 9e9
        for _, o in ipairs(L:GetChildren()) do
            if o:IsA("BlurEffect") or o:IsA("SunRaysEffect") or o:IsA("BloomEffect") or o:IsA("DepthOfFieldEffect") then
                o.Enabled = false
            end
        end
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        for _, o in ipairs(workspace:GetDescendants()) do
            if o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Smoke") or o:IsA("Fire") then
                o.Enabled = false
            end
        end
    end)
    say("Đã giảm lag.")
end)

end

local espPart
do
local CollectionService = game:GetService("CollectionService")
local ESP = { chest = false, fruit = false, island = false, player = false, list = false }
local espTags, espList = {}, nil
local ESP_COLOR = {
    chest = Color3.fromRGB(255, 220, 80), fruit = Color3.fromRGB(255, 120, 200),
    island = Color3.fromRGB(90, 200, 255), player = Color3.fromRGB(255, 90, 90),
}
local ESP_NAME = { chest = "Rương", fruit = "Trái", island = "Đảo", player = "Người" }
function espPart(o)
    if o:IsA("BasePart") then return o end
    if o:IsA("Model") then
        return o:FindFirstChild("HumanoidRootPart") or o.PrimaryPart or o:FindFirstChildWhichIsA("BasePart", true)
    end
    if o:IsA("Tool") then return o:FindFirstChild("Handle") end
end
local function espClear()
    for o, b in pairs(espTags) do pcall(function() b:Destroy() end) espTags[o] = nil end
end
local function espCollect()
    local out, seen = {}, {}
    local function add(o, kind, label)
        if seen[o] or not o.Parent then return end
        local part = espPart(o)
        if part then
            seen[o] = true
            out[#out + 1] = { o = o, part = part, kind = kind, label = label or o.Name }
        end
    end
    if ESP.chest then
        for _, o in ipairs(CollectionService:GetTagged("_ChestTagged")) do add(o, "chest", "Rương") end
        local cm = workspace:FindFirstChild("ChestModels")
        if cm then for _, o in ipairs(cm:GetChildren()) do add(o, "chest", "Rương") end end
    end
    if ESP.chest or ESP.fruit then
        for _, o in ipairs(workspace:GetChildren()) do
            if ESP.fruit and o:IsA("Tool") and o.Name:find("Fruit") then
                add(o, "fruit", o.Name)
            elseif ESP.chest and (o:IsA("Model") or o:IsA("BasePart")) and o.Name:find("Chest") then
                add(o, "chest", "Rương")
            end
        end
    end
    if ESP.island then
        local wo = workspace:FindFirstChild("_WorldOrigin")
        local loc = wo and wo:FindFirstChild("Locations")
        if loc then
            for _, o in ipairs(loc:GetChildren()) do add(o, "island", o.Name) end
        end
    end
    if ESP.player then
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= LocalPlayer and pl.Character then add(pl.Character, "player", pl.Name) end
        end
    end
    return out
end
espList = mk("TextLabel", {
    Name = "ESPList", Size = UDim2.new(0, 200, 0, 170), Position = UDim2.new(0, 8, 0.5, -85),
    BackgroundColor3 = Color3.fromRGB(20, 20, 20), BackgroundTransparency = 0.45, BorderSizePixel = 0,
    Text = "", TextColor3 = Color3.fromRGB(255, 255, 255), Font = Enum.Font.GothamMedium, TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    Visible = false, RichText = true,
}, Main.Gui)
corner(espList, 8)
pad(espList, 8, 6, 8, 6)
task.spawn(function()
    local cache, collectAt, lastKey = {}, 0, ""
    while alive() do
        local any = ESP.chest or ESP.fruit or ESP.island or ESP.player
        if any then
            pcall(function()
                local r = getRoot()
                if not r then return end
                local key = tostring(ESP.chest) .. tostring(ESP.fruit) .. tostring(ESP.island) .. tostring(ESP.player)
                local t = os.clock()
                if key ~= lastKey or t - collectAt >= 1 then
                    lastKey, collectAt = key, t
                    cache = espCollect()
                end
                local items = {}
                for _, it in ipairs(cache) do
                    if it.o.Parent and it.part.Parent then items[#items + 1] = it end
                end
                local live = {}
                for _, it in ipairs(items) do
                    it.d = (it.part.Position - r.Position).Magnitude
                    live[it.o] = true
                    local b = espTags[it.o]
                    if not b then
                        b = Instance.new("BillboardGui")
                        b.Name = "GHESP"
                        b.AlwaysOnTop = true
                        b.Size = UDim2.new(0, 130, 0, 22)
                        b.StudsOffset = Vector3.new(0, 3, 0)
                        b.MaxDistance = math.huge
                        b.Adornee = it.part
                        local l = Instance.new("TextLabel")
                        l.Name = "L"
                        l.Size = UDim2.new(1, 0, 1, 0)
                        l.BackgroundTransparency = 1
                        l.Font = Enum.Font.GothamBold
                        l.TextSize = 13
                        l.TextStrokeTransparency = 0.3
                        l.Parent = b
                        b.Parent = gui
                        espTags[it.o] = b
                    end
                    local lab = b:FindFirstChild("L")
                    lab.TextColor3 = ESP_COLOR[it.kind]
                    local hp = ""
                    if it.kind == "player" then
                        local h = it.o:FindFirstChildOfClass("Humanoid")
                        if h then hp = (" %d%%"):format(math.floor(h.Health / math.max(h.MaxHealth, 1) * 100)) end
                    end
                    lab.Text = ("%s [%dm]%s"):format(it.label, math.floor(it.d), hp)
                end
                for o, b in pairs(espTags) do
                    if not live[o] then pcall(function() b:Destroy() end) espTags[o] = nil end
                end
                if ESP.list then
                    table.sort(items, function(a, b) return a.d < b.d end)
                    local lines = { '<font color="rgb(120,195,255)"><b>ESP (gần nhất)</b></font>' }
                    for i = 1, math.min(10, #items) do
                        local it = items[i]
                        lines[#lines + 1] = ("%s %s - %dm"):format(ESP_NAME[it.kind], it.kind == "chest" and "" or it.label, math.floor(it.d))
                    end
                    if #items == 0 then lines[#lines + 1] = "Không thấy gì quanh đây" end
                    espList.Text = table.concat(lines, "\n")
                end
            end)
        else
            espClear()
        end
        espList.Visible = any and ESP.list
        task.wait(0.2)
    end
end)

local PageESP = Main.CreatePage({ Page_Name = "ESP", Page_Title = "ESP" })
local SecESP = PageESP.CreateSection("Hiển thị vật phẩm")
SecESP.CreateToggle({ Title = "ESP Rương", Desc = "Chữ vàng trên đầu rương", Default = false }, function(v) ESP.chest = v end)
SecESP.CreateToggle({ Title = "ESP Trái ác quỷ", Desc = "Chữ hồng trên trái rơi ngoài map", Default = false }, function(v) ESP.fruit = v end)
SecESP.CreateToggle({ Title = "ESP Đảo", Desc = "Chữ xanh tên đảo và khoảng cách", Default = false }, function(v) ESP.island = v end)
SecESP.CreateToggle({ Title = "ESP Người chơi", Desc = "Chữ đỏ tên, khoảng cách và % máu", Default = false }, function(v) ESP.player = v end)
local SecESP2 = PageESP.CreateSection("Danh sách")
SecESP2.CreateToggle({ Title = "Danh sách bên trái màn hình", Desc = "Liệt kê 10 mục gần nhất", Default = false }, function(v) ESP.list = v end)

end

do
local function islandNames()
    local out, seen = {}, {}
    local wo = workspace:FindFirstChild("_WorldOrigin")
    local loc = wo and wo:FindFirstChild("Locations")
    if loc then
        for _, o in ipairs(loc:GetChildren()) do
            if not seen[o.Name] and espPart(o) then
                seen[o.Name] = true
                out[#out + 1] = o.Name
            end
        end
    end
    table.sort(out)
    return out
end
local function islandPos(name)
    local wo = workspace:FindFirstChild("_WorldOrigin")
    local loc = wo and wo:FindFirstChild("Locations")
    local o = loc and loc:FindFirstChild(name)
    local part = o and espPart(o)
    return part and part.Position
end
local PageTravel = Main.CreatePage({ Page_Name = "Travel", Page_Title = "Bay tới đảo" })
local SecTravel = PageTravel.CreateSection("Chọn đảo")
local islands = islandNames()
local pickIsland = islands[1]
local islandDD = SecTravel.CreateDropdown({ Title = "Đảo", Values = islands, Default = pickIsland }, function(v)
    pickIsland = v
end)
SecTravel.CreateButton({ Title = "Làm mới danh sách đảo" }, function()
    islands = islandNames()
    islandDD.Refresh(islands)
    pickIsland = islandDD.Get()
    say(("Tìm thấy %d đảo."):format(#islands))
end)
G.GHTravelling = false
SecTravel.CreateButton({ Title = "Bay tới đảo đã chọn" }, function()
    if CFG.Enabled then
        say("Hãy tắt Auto Farm trước khi bay tới đảo.")
        return
    end
    if not pickIsland then
        say("Chưa có đảo nào. Bấm 'Làm mới danh sách đảo'.")
        return
    end
    if G.GHTravelling then return end
    local pos = islandPos(pickIsland)
    if not pos then
        say("Không lấy được vị trí đảo " .. pickIsland)
        return
    end
    G.GHTravelling = true
    task.spawn(function()
        say("Đang bay tới " .. pickIsland .. "...")
        setHover(true)
        local ok, err = pcall(flyTo, CFrame.new(pos + Vector3.new(0, 60, 0)))
        setHover(false)
        G.GHTravelling = false
        say(ok and ("Đã tới " .. pickIsland .. ".") or ("Lỗi bay: " .. tostring(err)))
    end)
end)
SecTravel.CreateButton({ Title = "Dừng bay" }, function()
    if tween then tween:Cancel() end
    G.GHTravelling = false
    setHover(false)
    say("Đã dừng bay.")
end)
local SecSub = PageTravel.CreateSection("Submerged Island")
local subLabel = SecSub.CreateLabel({ Title = SUB.entrance and "Đã có điểm vào Submerged." or "Chưa có điểm vào Submerged." }).Label
SecSub.CreateButton({ Title = "Lưu cổng vào Submerged (đứng ngay trên cổng xoáy)" }, function()
    local r = getRoot()
    if not r then return end
    SUB.entrance = r.Position
    setopt("SubEntrance", { r.Position.X, r.Position.Y, r.Position.Z })
    subLabel.Text = "Đã lưu điểm vào Submerged."
    say("Đã lưu cổng vào Submerged.")
end)
SecSub.CreateButton({ Title = "Tự tìm cổng vào (ghi kết quả vào nhật ký)" }, function()
    task.spawn(function()
        local p = findEntrance()
        subLabel.Text = p and "Đã tìm thấy một cổng (xem nhật ký ở tab Info)." or "Không tìm thấy, hãy lưu thủ công."
    end)
end)
local SecTravelNote = PageTravel.CreateSection("Ghi chú")
SecTravelNote.CreateLabel({
    Title = "Danh sách đảo lấy từ dữ liệu của game nên có thể khác nhau giữa các Sea. Bay xong nhân vật rơi xuống đảo từ độ cao 60 stud.",
})

end

do
local StatsService = game:GetService("Stats")
local TeleportService = game:GetService("TeleportService")
local fpsAvg = 60
RunService.Heartbeat:Connect(function(dt)
    if dt > 0 then fpsAvg = fpsAvg * 0.95 + (1 / dt) * 0.05 end
end)
local PageServer = Main.CreatePage({ Page_Name = "Server", Page_Title = "Thông tin server" })
local SecSrv = PageServer.CreateSection("Server hiện tại")
local srvLabel = SecSrv.CreateLabel({ Title = "..." }).Label
local SecSrvTools = PageServer.CreateSection("Công cụ")
SecSrvTools.CreateButton({ Title = "Sao chép JobId" }, function()
    if setclipboard then
        setclipboard(game.JobId)
        say("Đã sao chép JobId.")
    else
        say("Executor không hỗ trợ sao chép. JobId: " .. game.JobId)
    end
end)
SecSrvTools.CreateButton({ Title = "Vào lại server này (Rejoin)" }, function()
    pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer) end)
end)
SecSrvTools.CreateButton({ Title = "Đổi server (ít người)" }, function()
    task.spawn(function()
        say("Đang tìm server...")
        local ok, res = pcall(function()
            local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100"):format(game.PlaceId)
            return HttpService:JSONDecode(game:HttpGet(url))
        end)
        if not (ok and res and res.data) then
            say("Không lấy được danh sách server.")
            return
        end
        for _, sv in ipairs(res.data) do
            if sv.id ~= game.JobId and sv.playing and sv.maxPlayers and sv.playing < sv.maxPlayers - 1 then
                say(("Chuyển sang server %d/%d người..."):format(sv.playing, sv.maxPlayers))
                pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, sv.id, LocalPlayer) end)
                return
            end
        end
        say("Không có server phù hợp.")
    end)
end)
task.spawn(function()
    while alive() do
        pcall(function()
            local ping = 0
            local item = StatsService.Network.ServerStatsItem["Data Ping"]
            if item then ping = math.floor(item:GetValue()) end
            local up = math.floor(workspace.DistributedGameTime)
            srvLabel.Text = ("Người chơi: %d/%d\nSea: %d\nPing: %d ms | FPS: %d\nThời gian server: %02d:%02d:%02d\nPlaceId: %d\nJobId: %s"):format(
                #Players:GetPlayers(), Players.MaxPlayers, WORLD, ping, math.floor(fpsAvg + 0.5),
                math.floor(up / 3600), math.floor(up % 3600 / 60), up % 60, game.PlaceId, game.JobId
            )
        end)
        task.wait(1)
    end
end)

end

local logLabel
do
local DISCORD_LINK = "https://discord.com/invite/FPgjw7r2xU"
local PageDc = Main.CreatePage({ Page_Name = "Discord", Page_Title = "Cộng đồng" })
local SecDc = PageDc.CreateSection("MISAKEPROVIP | Community")
SecDc.CreateLabel({ Title = "Tham gia Discord MISAKEPROVIP để nhận thông tin về bản cập nhật tiếp theo." })
SecDc.CreateButton({ Title = "Sao chép link Discord" }, function()
    if setclipboard then
        setclipboard(DISCORD_LINK)
        say("Đã sao chép link Discord.")
    else
        say("Executor không hỗ trợ sao chép. Link: " .. DISCORD_LINK)
    end
end)
local SecChk = PageDc.CreateSection("Kiểm tra chức năng")
local chkLabel = SecChk.CreateLabel({ Title = "..." }).Label
task.spawn(function()
    while alive() do
        local on = {}
        if CFG.Enabled then on[#on + 1] = "Auto Farm" end
        if FA.Enabled then on[#on + 1] = "Fast Attack" end
        if BR.Enabled then on[#on + 1] = "Bring Mob" end
        if REST.Enabled then on[#on + 1] = "Nghỉ khi máu thấp" end
        if #on == 0 then
            chkLabel.Text = "🔴 Hiện tại không có chức năng nào được kích hoạt."
        else
            chkLabel.Text = "🟢 Đang chạy: " .. table.concat(on, ", ")
        end
        task.wait(1)
    end
end)
end
do
local EV = { present = false, open = false, store = false, dropUntil = 0 }
local PRESENT_WINDOW = 360

local function presentLeft()
    local at = workspace:GetAttribute("ChristmasPresentsAt")
    if type(at) == "number" then return at - workspace:GetServerTimeNow() end
    return 3600 - (workspace:GetServerTimeNow() % 3600)
end
local function fmtTime(sec)
    sec = math.max(0, math.floor(sec))
    return ("%02d:%02d:%02d"):format(math.floor(sec / 3600), math.floor(sec % 3600 / 60), sec % 60)
end
local function padPos()
    local pad = workspace:FindFirstChild("PresentPad")
    if pad and pad:IsA("BasePart") then
        return pad.Position + Vector3.new(0, pad.Size.Y / 2 + 8, 0)
    end
    local ok, pos = pcall(function()
        local ps = LocalPlayer:FindFirstChildOfClass("PlayerScripts")
        local cl = ps and ps:FindFirstChild("ChristmasLocal")
        local pc = cl and cl:FindFirstChild("PresentCountdown")
        local st = pc and pc:FindFirstChild("Stage")
        if st then
            local mod = require(st)
            if mod and type(mod.center) == "function" then return mod.center() end
        end
    end)
    if ok and typeof(pos) == "Vector3" then return pos + Vector3.new(0, 8, 0) end
    local map = workspace:FindFirstChild("Map")
    local cc = map and map:FindFirstChild("CandyCane")
    local cd = cc and cc:FindFirstChild("Countdown", true)
    if cd and cd:IsA("BasePart") then return cd.Position + Vector3.new(0, 8, 0) end
    return nil
end

local function giftCands(maxDist)
    local r = getRoot()
    local out = {}
    if not r then return out end
    local function add(o)
        local box = o:FindFirstChild("Box")
        local part = (box and espPart(box)) or espPart(o)
        if part then
            local dist = (part.Position - r.Position).Magnitude
            if dist <= maxDist then out[#out + 1] = { o = o, part = part, dist = dist, key = o.Name } end
        end
    end
    local wo = workspace:FindFirstChild("_WorldOrigin")
    if wo then
        for _, v in ipairs(wo:GetChildren()) do
            if v.Name == "Present" and v:FindFirstChild("Highlight") and v:FindFirstChild("Box") then add(v) end
        end
    end
    local gp = workspace:FindFirstChild("GiantPresent")
    if gp then add(gp) end
    table.sort(out, function(a2, b2) return a2.dist < b2.dist end)
    return out
end
local function tryGift(it)
    local r = getRoot()
    if not (r and it.o.Parent) then return false end
    local char0 = LocalPlayer.Character
    r.CFrame = CFrame.new(it.part.Position + Vector3.new(0, 3, 0))
    task.wait(0.25)
    if LocalPlayer.Character ~= char0 then return false end
    local acted, prompts = false, {}
    for _, c in ipairs(it.o:GetDescendants()) do
        if c:IsA("ProximityPrompt") then
            prompts[#prompts + 1] = c
            pcall(function()
                c.HoldDuration = 0
                c.RequiresLineOfSight = false
                c.MaxActivationDistance = math.max(c.MaxActivationDistance, 40)
            end)
            if fireproximityprompt then pcall(fireproximityprompt, c) acted = true end
        elseif c:IsA("ClickDetector") and fireclickdetector then
            pcall(fireclickdetector, c)
            acted = true
        elseif c:IsA("TouchTransmitter") and firetouchinterest and c.Parent and c.Parent:IsA("BasePart") then
            pcall(function()
                firetouchinterest(r, c.Parent, 0)
                task.wait(0.05)
                firetouchinterest(r, c.Parent, 1)
            end)
            acted = true
        end
    end
    if it.o:IsA("BasePart") and firetouchinterest then
        pcall(function() firetouchinterest(r, it.o, 0) task.wait(0.05) firetouchinterest(r, it.o, 1) end)
        acted = true
    end
    task.wait(1.2)
    local changed = (not it.o.Parent)
    if not changed then
        for _, pr in ipairs(prompts) do
            if (not pr.Parent) or pr.Enabled == false then changed = true end
        end
    end
    dbg(("event: thu %s -> %s%s"):format(it.o:GetFullName(), changed and "MO DUOC" or "khong doi", acted and "" or " (khong co tuong tac)"))
    return changed
end

local function openHolidayGifts()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local bp = LocalPlayer:FindFirstChild("Backpack")
    if not (char and hum and bp) then return 0 end
    local n = 0
    for _, t in ipairs(bp:GetChildren()) do
        if t:IsA("Tool") and t.Name:find("Holiday Gift", 1, true) and not t:FindFirstChild("Ignored") then
            pcall(function() hum:EquipTool(t) end)
            local t0 = os.clock()
            while t.Parent ~= char and os.clock() - t0 < 0.7 do task.wait(0.05) end
            if t.Parent == char then
                local ce = t:FindFirstChild("ConsumeEvent", true) or char:FindFirstChild("ConsumeEvent", true)
                local t1 = os.clock()
                while not ce and os.clock() - t1 < 0.5 do
                    task.wait(0.05)
                    ce = t:FindFirstChild("ConsumeEvent", true) or char:FindFirstChild("ConsumeEvent", true)
                end
                if ce and ce:IsA("RemoteFunction") then
                    local ok = pcall(ce.InvokeServer, ce, "Use")
                    if ok then n = n + 1 end
                else
                    pcall(function() t:Activate() end)
                end
                task.wait(0.4)
            end
        end
    end
    if n > 0 then dbg(("event: da mo %d Holiday Gift"):format(n)) end
    return n
end

local storeSkip = setmetatable({}, { __mode = "k" })
local function storeHolidayGifts()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local bp = LocalPlayer:FindFirstChild("Backpack")
    if not (char and hum and bp) then return 0 end
    local n = 0
    for _, t in ipairs(bp:GetChildren()) do
        if t:IsA("Tool") and t.Name:find("Holiday Gift", 1, true) and not t:FindFirstChild("Ignored")
            and not (storeSkip[t] and storeSkip[t] > os.clock()) then
            pcall(function() hum:EquipTool(t) end)
            local t0 = os.clock()
            while t.Parent ~= char and os.clock() - t0 < 0.7 do task.wait(0.05) end
            if t.Parent == char then
                local ok, res = pcall(CommF.InvokeServer, CommF, "StoreHolidayGift")
                if ok and (res == true or not t.Parent) then
                    n = n + 1
                else
                    storeSkip[t] = os.clock() + 30
                end
                task.wait(0.3)
            end
        end
    end
    if n > 0 then dbg(("event: da cat %d Holiday Gift"):format(n)) end
    return n
end

local PageEv = Main.CreatePage({ Page_Name = "Event", Page_Title = "Event Winter" })
local SecEv = PageEv.CreateSection("Present Event")
local cdLabel = SecEv.CreateLabel({ Title = "Đếm ngược quà | --:--:--" }).Label
local stLabel = SecEv.CreateLabel({ Title = "Present Event | Tắt" }).Label
local function setSt(t) stLabel.Text = "Present Event | " .. t end
SecEv.CreateToggle({
    Title = "Auto Present Event", Desc = "Tự nhặt hộp quà khi đếm ngược < 6 phút", Default = false,
}, function(v)
    EV.present = v
    if not v and tween then tween:Cancel() end
    setSt(v and "Đang chờ (< 6 phút)" or "Tắt")
end)
SecEv.CreateToggle({
    Title = "Auto Open Box", Desc = "Tự mở hộp quà khi nhặt", Default = false,
}, function(v) EV.open = v end)
SecEv.CreateToggle({
    Title = "Auto Store Box", Desc = "Tự cất hộp quà vào kho", Default = false,
}, function(v) EV.store = v end)

task.spawn(function()
    while alive() do
        cdLabel.Text = "Đếm ngược quà | " .. fmtTime(presentLeft())
        task.wait(0.5)
    end
end)

task.spawn(function()
    local tried = setmetatable({}, { __mode = "k" })
    while alive() do
        local busy = false
        if EV.present and not CFG.Enabled then
            pcall(function()
                local r = getRoot()
                if not r then return end
                local left = presentLeft()
                local now = os.clock()
                if left <= 2 then EV.dropUntil = math.max(EV.dropUntil, now + 26) end
                if workspace:FindFirstChild("GiantPresent") then EV.dropUntil = math.max(EV.dropUntil, now + 18) end
                local active = left <= PRESENT_WINDOW or now < EV.dropUntil
                local pick
                for _, it in ipairs(giftCands(1e5)) do
                    if not (tried[it.o] and now - tried[it.o] < 8) then pick = it break end
                end
                if pick and (active or pick.dist < 400) then
                    busy = true
                    tried[pick.o] = now
                    setSt("Nhặt hộp quà")
                    if pick.dist > 120 then
                        flyTo(CFrame.new(pick.part.Position + Vector3.new(0, 3, 0)))
                    end
                    tryGift(pick)
                elseif active then
                    busy = true
                    local pad = padPos()
                    if pad and (pad - r.Position).Magnitude > 18 then
                        setSt("Đang tới điểm rơi quà")
                        flyTo(CFrame.new(pad))
                    else
                        setSt(pad and "Chờ quà rơi..." or "Chưa thấy điểm rơi quà")
                    end
                else
                    setSt("Đang chờ (< 6 phút)")
                end
            end)
        elseif EV.present and CFG.Enabled then
            setSt("Hãy tắt Auto Farm")
        end
        if EV.open then pcall(openHolidayGifts) end
        if EV.store then pcall(storeHolidayGifts) end
        task.wait(busy and 0.3 or 1)
    end
end)

local CollectionService = game:GetService("CollectionService")
local XM = { gifts = false, krampus = false, boxAt = 0, enterAt = 0, summonAt = 0, elfAt = 0, elfData = nil, skip = {}, hits = {}, active = false }
local SecXm = PageEv.CreateSection("Auto Christmas")
local xmLabel = SecXm.CreateLabel({ Title = "Christmas | Tắt" }).Label
local elfLabel = SecXm.CreateLabel({ Title = "Tree Elf | Chưa có dữ liệu" }).Label
local function xmSt(t) xmLabel.Text = "Christmas | " .. t end
SecXm.CreateToggle({
    Title = "Auto Break Gifts & Kill Christmas Mobs", Desc = "Tự đập hộp quà và diệt quái Giáng sinh", Default = false,
}, function(v) XM.gifts = v if not v and not XM.krampus then xmSt("Tắt") end end)
SecXm.CreateToggle({
    Title = "Auto Summon & Kill Krampus", Desc = "Tự triệu hồi và diệt Krampus (cần đủ vật phẩm ở Tree Elf)", Default = false,
}, function(v) XM.krampus = v if not v and not XM.gifts then xmSt("Tắt") end end)

local function xmAlive(m)
    local h = m:FindFirstChildOfClass("Humanoid")
    local r = m:FindFirstChild("HumanoidRootPart")
    if h and r and h.Health > 0 and m.Parent then return h, r end
end
local function xmHunt(m)
    local h, r = xmAlive(m)
    if not h then return false end
    local root = getRoot()
    if not root then return false end
    local want = r.Position + Vector3.new(0, CFG.Height, 0)
    if (root.Position - want).Magnitude > 60 then flyTo(CFrame.new(want)) end
    setHover(true)
    root = getRoot()
    if root then
        root.CFrame = CFrame.new(want)
        root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
    end
    equipWeapon()
    if not fastHit(m) then
        local tool = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Tool")
        if tool then pcall(function() tool:Activate() end) end
    end
    return true
end
local function xmHasMelee()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum then return false end
    local cur = char:FindFirstChildOfClass("Tool")
    if cur and cur.ToolTip == "Melee" then return true end
    for _, t in ipairs(LocalPlayer.Backpack:GetChildren()) do
        if t:IsA("Tool") and t.ToolTip == "Melee" then pcall(function() hum:EquipTool(t) end) break end
    end
    return false
end
local function xmGoto(pos, near)
    local root = getRoot()
    if not root then return false end
    local d = (root.Position - pos).Magnitude
    if d > 150 then flyTo(CFrame.new(pos)) return false end
    if d > (near or 3) then
        setHover(true)
        root.CFrame = CFrame.new(pos)
        root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
    end
    return true
end

local function xmGifts()
    local enemies = workspace:FindFirstChild("Enemies")
    local root = getRoot()
    local now = os.clock()
    local bestM, bd = nil, math.huge
    for _, m in ipairs(CollectionService:GetTagged("ChristmasGiftMob")) do
        if m.Parent == enemies and FX.vulnerable(m) then
            local h, r = xmAlive(m)
            if h then
                local d = (r.Position - root.Position).Magnitude
                if d < bd then bd, bestM = d, m end
            end
        end
    end
    if bestM then
        xmSt("Diệt " .. bestM.Name)
        xmHunt(bestM)
        return true
    end
    local boxes = workspace:FindFirstChild("ChristmasGiftBoxes")
    if not boxes then xmSt("Chờ hộp quà") return false end
    local best, bdist
    for _, b in ipairs(boxes:GetChildren()) do
        local core = b:FindFirstChild("Core")
        if core and b:GetAttribute("GiftBoxState") ~= "Broken" and not (XM.skip[b] and XM.skip[b] > now) then
            local d = (core.Position - root.Position).Magnitude
            if not bdist or d < bdist then bdist, best = d, b end
        end
    end
    if not best then xmSt("Chờ hộp quà kế tiếp") return false end
    local core = best.Core
    local hits = best:GetAttribute("GiftBoxHits") or 0
    local hr = XM.hits[best]
    if not hr or hr.n ~= hits then XM.hits[best] = { n = hits, t = now } hr = XM.hits[best] end
    if now - hr.t > 7 then XM.skip[best] = now + 20 return true end
    xmSt("Đập hộp quà | lần đánh " .. hits)
    if bdist > 7 then
        xmGoto(core.Position + Vector3.new(0, 2, 5), 1)
        return true
    end
    if xmHasMelee() and now >= XM.boxAt then
        XM.boxAt = now + 0.55
        local flat = Vector3.new(core.Position.X - root.Position.X, 0, core.Position.Z - root.Position.Z)
        if flat.Magnitude > 0.1 then root.CFrame = CFrame.lookAlong(root.Position, flat) end
        pcall(function()
            RegAttack:FireServer(0.4, 1)
            for _, nm in ipairs({ "BoxLid", "RibbonLid", "RibbonBow", "RibbonBody", "BoxBody" }) do
                local part = best:FindFirstChild(nm, true)
                if part and part:IsA("BasePart") then RegHit:FireServer(part) end
            end
        end)
    end
    return true
end

local function xmKrampus()
    local enemies = workspace:FindFirstChild("Enemies")
    local now = os.clock()
    local remotes = RS:FindFirstChild("Remotes")
    if enemies then
        for _, m in ipairs(enemies:GetChildren()) do
            if m.Name:lower():find("krampus", 1, true) and xmAlive(m) then
                xmSt("Đánh Krampus")
                xmHunt(m)
                return true
            end
        end
    end
    local st = workspace:GetAttribute("ChristmasKrampusFight")
    if st == "Open" then
        local gate
        local map = workspace:FindFirstChild("Map")
        local cc = map and map:FindFirstChild("CandyCane")
        if cc then gate = (cc:GetPivot() * CFrame.new(187.2025, -80.6957, 112.9297)).Position
        else gate = Vector3.new(-1284.2, 41.93, -14689.1) end
        xmSt("Vào cổng Krampus")
        if xmGoto(gate, 1.5) and now - XM.enterAt > 1 then
            XM.enterAt = now
            local g = remotes and remotes:FindFirstChild("ChristmasKrampusGate")
            if g then pcall(g.FireServer, g, "Enter") end
        end
        return true
    end
    if st == "Summoning" then xmSt("Krampus đang được triệu hồi") return true end
    local elf = remotes and remotes:FindFirstChild("ChristmasTreeElf")
    if not elf then return false end
    if now - XM.elfAt > 6 then
        XM.elfAt = now
        task.spawn(function()
            local ok, data = pcall(elf.InvokeServer, elf, "Status")
            if ok and type(data) == "table" then
                XM.elfData = data
                local parts = {}
                for _, it in ipairs(data.Items or {}) do
                    parts[#parts + 1] = ("%s %s/%s"):format(tostring(it.Item):gsub("^Christmas ", ""), tostring(it.Have), tostring(it.Need))
                end
                elfLabel.Text = "Tree Elf | " .. (#parts > 0 and table.concat(parts, " | ") or "không có yêu cầu")
            end
        end)
    end
    local d = XM.elfData
    local ready = false
    if d and d.Open and not d.Fight and type(d.Items) == "table" and #d.Items > 0 then
        ready = true
        for _, it in ipairs(d.Items) do
            local need = tonumber(it.Need)
            if need and (tonumber(it.Have) or 0) < need then ready = false end
        end
    end
    if not ready then xmSt("Chờ đủ vật phẩm cho Tree Elf") return false end
    if now < XM.summonAt then xmSt("Chờ Krampus xuất hiện") return true end
    local npcs = workspace:FindFirstChild("NPCs")
    local npc = npcs and npcs:FindFirstChild("Tree Elf")
    local pos = npc and npc:GetPivot().Position or Vector3.new(-1311, 32, -14694.5)
    xmSt("Tới Tree Elf")
    if xmGoto(pos + Vector3.new(0, 2, 4), 2) then
        local root = getRoot()
        if root and (root.Position - pos).Magnitude <= 12 then
            XM.summonAt = now + 15
            xmSt("Triệu hồi Krampus")
            local ok, res = pcall(elf.InvokeServer, elf, "Summon")
            if ok and res == "Summoned" then XM.summonAt = now + 45 end
            XM.elfData = nil
            XM.elfAt = 0
        end
    end
    return true
end

task.spawn(function()
    while alive() do
        local on = (XM.gifts or XM.krampus) and not CFG.Enabled
        if on then
            pcall(function()
                if not getRoot() then return end
                local did = false
                if XM.krampus then did = xmKrampus() end
                if not did and XM.gifts then did = xmGifts() end
                XM.active = true
            end)
            task.wait(0.1)
        else
            if XM.active then
                XM.active = false
                pcall(setHover, false)
            end
            if (XM.gifts or XM.krampus) and CFG.Enabled then xmSt("Hãy tắt Auto Farm") end
            task.wait(0.5)
        end
    end
end)
end
do
local PageInfo = Main.CreatePage({ Page_Name = "Info", Page_Title = "Thông tin" })
local SecInfo = PageInfo.CreateSection("Trạng thái")
infoLabel = SecInfo.CreateLabel({ Title = "..." }).Label
local SecLog = PageInfo.CreateSection("Nhật ký (gửi khi gặp lỗi)")
logLabel = SecLog.CreateLabel({ Title = "..." }).Label
SecLog.CreateButton({ Title = "Sao chép nhật ký" }, function()
    local txt = table.concat(DBG, "\n")
    if setclipboard then
        setclipboard(txt)
        say("Đã sao chép nhật ký.")
    else
        print(txt)
        say("Executor không hỗ trợ sao chép, nhật ký đã in ra console.")
    end
end)
local SecTips = PageInfo.CreateSection("Mẹo")
SecTips.CreateLabel({
    Title = "Quái không mất máu: giảm Độ cao. Bị kick: tắt Bring Mob và tăng Delay. RightShift hoặc nút M để ẩn/hiện menu.",
})

end

task.spawn(function()
    while alive() and gui and gui.Parent do
        local q = pickQuest()
        local hasCode = G.GHCode and G.GHCode.code
        do
            local from = math.max(1, #DBG - 11)
            local lines = {}
            for i = from, #DBG do lines[#lines + 1] = DBG[i] end
            logLabel.Text = #lines > 0 and table.concat(lines, "\n") or "(chưa có sự kiện)"
        end
        infoLabel.Text = ("Level: %d | Sea %d\nQuest: %s\nQuai: %s\nFast Attack: %s (%d quai/don)\nMa hoc duoc: %s\nTeam: %s\nBring: keo %d | khong so huu %d | ngoai tam %d"):format(
            getLevel(), WORLD,
            q and (q.Quest .. " #" .. q.Index) or "-",
            q and q.Mob or "-",
            FA.route, FA.nHit or 0,
            hasCode and "co" or "chua",
            LocalPlayer.Team and LocalPlayer.Team.Name or "chua chon",
            BR.pulled, BR.notmine, BR.far
        )
        task.wait(1)
    end
end)

print("=== MISAKEPROVIP v1.3 | Blox Fruits === level hien tai:", getLevel(), "| Sea", WORLD)
pcall(function()
    game:GetService("StarterGui"):SetCore("SendNotification", {
        Title = "MISAKEPROVIP",
        Text = "MISAKEPROVIP  |  Bật AUTO FARM để bắt đầu.",
        Duration = 6,
    })
end)
print("MISAKEPROVIP đã tải xong")
warn("MISAKEPROVIP")
