-- one-time Discord code gate (file flag, no HWID)
-- robust for lobby or mid-game execute

local discord_invite = "https://discord.gg/CGv6VFze9t"
local EXPECTED_CODE  = "9289"
local FLAG_FILE      = "nyx_verified.flag"

local function safe(fn, tag)
    local ok, err = pcall(fn)
    if not ok then warn("[gate:" .. (tag or "") .. "] " .. tostring(err)) end
    return ok
end

-- wait for game
safe(function()
    if not game:IsLoaded() then
        game.Loaded:Wait()
    end
end, "loaded")

local already = false
safe(function()
    if readfile and isfile and isfile(FLAG_FILE) then
        local content = readfile(FLAG_FILE)
        if type(content) == "string" and content:find("ok") then
            already = true
        end
    end
end, "flag-read")

if already then
    -- already verified this machine; skip gate
else
    safe(function()
        local Players = game:GetService("Players")
        local StarterGui = game:GetService("StarterGui")
        local LP = Players.LocalPlayer
        if not LP then
            LP = Players.PlayerAdded:Wait()
        end

        -- clipboard
        pcall(function()
            if setclipboard then setclipboard(discord_invite)
            elseif toclipboard then toclipboard(discord_invite) end
        end)

        pcall(function()
            StarterGui:SetCore("SendNotification", {
                Title = "NYX / cc hub",
                Text = "Enter Discord code once. Link copied.",
                Duration = 18
            })
        end)

        local playerGui
        safe(function()
            playerGui = LP:WaitForChild("PlayerGui", 12)
        end, "playergui")
        if not playerGui then
            playerGui = LP:FindFirstChildOfClass("PlayerGui")
        end
        if not playerGui then
            warn("[gate] no PlayerGui — skipping prompt")
            return
        end

        local screen = Instance.new("ScreenGui")
        screen.Name = "DiscordGate"
        screen.ResetOnSpawn = false
        screen.IgnoreGuiInset = true
        screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        screen.DisplayOrder = 100000
        screen.Parent = playerGui

        local frame = Instance.new("Frame")
        frame.Size = UDim2.new(0, 400, 0, 210)
        frame.Position = UDim2.new(0.5, -200, 0.5, -105)
        frame.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
        frame.BorderSizePixel = 0
        frame.Parent = screen
        Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

        local title = Instance.new("TextLabel")
        title.Size = UDim2.new(1, -16, 0, 30)
        title.Position = UDim2.new(0, 8, 0, 6)
        title.BackgroundTransparency = 1
        title.Text = "Discord Verify (once)"
        title.TextColor3 = Color3.new(1,1,1)
        title.Font = Enum.Font.GothamBold
        title.TextSize = 17
        title.Parent = frame

        local link = Instance.new("TextLabel")
        link.Size = UDim2.new(1, -16, 0, 20)
        link.Position = UDim2.new(0, 8, 0, 38)
        link.BackgroundTransparency = 1
        link.Text = discord_invite
        link.TextColor3 = Color3.fromRGB(114, 137, 218)
        link.Font = Enum.Font.Gotham
        link.TextSize = 12
        link.Parent = frame

        local box = Instance.new("TextBox")
        box.Size = UDim2.new(0.9, 0, 0, 32)
        box.Position = UDim2.new(0.05, 0, 0, 68)
        box.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
        box.TextColor3 = Color3.new(1,1,1)
        box.PlaceholderText = "code"
        box.Font = Enum.Font.Gotham
        box.TextSize = 16
        box.ClearTextOnFocus = false
        box.Parent = frame
        Instance.new("UICorner", box).CornerRadius = UDim.new(0, 5)

        local status = Instance.new("TextLabel")
        status.Size = UDim2.new(1, -16, 0, 18)
        status.Position = UDim2.new(0, 8, 0, 104)
        status.BackgroundTransparency = 1
        status.Text = ""
        status.TextColor3 = Color3.fromRGB(255, 70, 70)
        status.Font = Enum.Font.Gotham
        status.TextSize = 12
        status.Parent = frame

        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0.9, 0, 0, 34)
        btn.Position = UDim2.new(0.05, 0, 1, -44)
        btn.BackgroundColor3 = Color3.fromRGB(35, 120, 55)
        btn.Text = "Continue"
        btn.TextColor3 = Color3.new(1,1,1)
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 14
        btn.Parent = frame
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)

        local unlocked = false
        local function try()
            local entered = (box.Text or ""):gsub("%s+", "")
            if entered == EXPECTED_CODE then
                pcall(function()
                    if writefile then writefile(FLAG_FILE, "ok") end
                end)
                unlocked = true
                status.Text = "verified"
                status.TextColor3 = Color3.fromRGB(70, 210, 110)
                task.wait(0.2)
                screen:Destroy()
            else
                status.Text = "wrong"
                box.Text = ""
            end
        end
        btn.MouseButton1Click:Connect(try)
        box.FocusLost:Connect(function(enter) if enter then try() end end)

        local start = tick()
        while not unlocked and (tick() - start) < 90 do
            task.wait(0.05)
        end
        if not unlocked then
            pcall(function() screen:Destroy() end)
            warn("[gate] timeout — continuing")
        end
    end, "gui")
end

warn("[gate] done — loading hub")
-- fall through to original script
-- NYX AC bypass + cc hub (full combined)
-- bypass arms first, then hub executes

local function run(src)
    local fn, err = loadstring(src)
    if not fn then warn("[loader] compile: " .. tostring(err)) return end
    local ok, res = pcall(fn)
    if not ok then warn("[loader] runtime: " .. tostring(res)) end
    return res
end

-- ===== BYPASS CORE =====
local BYPASS = [=[
local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace  = game:GetService("Workspace")
local RepStorage = game:GetService("ReplicatedStorage")
local UserInput  = game:GetService("UserInputService")
local HttpService= game:GetService("HttpService")

local LP  = Players.LocalPlayer
local Cam = Workspace.CurrentCamera

local CFG = {
    fake_remote_name     = "ClientAlert",
    grace_seconds        = 12,
    heartbeat_interval   = 2.0,
    heartbeat_jitter     = 0.45,
    heartbeat_scan_roots = { LP, RepStorage, game },
    heartbeat_hints      = { "heart","beat","hb","ping","alert","check","verify","sync","tick" },
    ratelimit_window     = 1.0,
    ratelimit_max_calls  = 3,
    weapon_remote_name   = nil,
    adaptive             = true,
    adapt_step           = 0.08,
    canary_interval      = 25,
    canary_enabled       = true,
    persist_key          = "nyx_ac_core_state",
}

local RNG = Random.new(os.clock() * 1e6 + math.floor(tick() * 1e3))

local function now_ms() return tick() * 1000 end
local function safe_call(f, ...)
    local ok, a, b = pcall(f, ...)
    if ok then return a, b end
end
local function log(msg) pcall(function() print("[NYX-AC] " .. msg) end) end

local S = {
    phase         = "boot",
    spoofed       = false,
    armed         = false,
    grace_until   = 0,
    session_start = now_ms(),
    kicked_guard  = true,
    weapon_remote = nil,
    heartbeat     = nil,
    blocked       = { ratelimit=0, kick=0, fake=0 },
    remote_calls  = {},
    remote_names  = {},
    suspicious    = {},
    kick_events   = {},
    adapt_scale   = { cadence = 1.0, reaction = 1.0, hs = 1.0 },
    canary_sent   = 0,
}

do
    local ok, data = pcall(function()
        return HttpService:JSONDecode(readfile and readfile(CFG.persist_key) or "{}")
    end)
    if ok and type(data) == "table" then
        if type(data.adapt_scale) == "table" then
            for k, v in pairs(data.adapt_scale) do
                if type(v) == "number" then S.adapt_scale[k] = v end
            end
        end
        if type(data.kick_count) == "number" and data.kick_count > 0 then
            S.prior_kicks = data.kick_count
            S.adapt_scale.cadence  = S.adapt_scale.cadence  * (1 + 0.05 * data.kick_count)
            S.adapt_scale.reaction = S.adapt_scale.reaction * (1 + 0.08 * data.kick_count)
            S.adapt_scale.hs       = math.max(0.2, math.min(0.6, S.adapt_scale.hs * (1 - 0.04 * data.kick_count)))
        end
    end
end

local function persist_state()
    if not writefile then return end
    pcall(function()
        writefile(CFG.persist_key, HttpService:JSONEncode({
            adapt_scale = S.adapt_scale,
            kick_count  = (S.prior_kicks or 0) + #S.kick_events,
        }))
    end)
end

local function is_remote(inst)
    return inst:IsA("RemoteEvent") or inst:IsA("RemoteFunction")
end

local function scan_remote_by_hint()
    for _, root in ipairs(CFG.heartbeat_scan_roots) do
        if root then
            for _, d in ipairs(root:GetDescendants()) do
                if is_remote(d) then
                    local lower = d.Name:lower()
                    for _, h in ipairs(CFG.heartbeat_hints) do
                        if lower:find(h) then return d end
                    end
                end
            end
        end
    end
end

local function find_weapon_remote()
    if CFG.weapon_remote_name then
        local a = LP:FindFirstChild(CFG.weapon_remote_name, true)
        if a and is_remote(a) then return a end
        local b = RepStorage:FindFirstChild(CFG.weapon_remote_name, true)
        if b and is_remote(b) then return b end
    end
    local names = { "FireWeapon","WeaponFire","Fire","Shoot","ShootWeapon",
                    "Attack","GunFire","UseWeapon","FireServer","FireGun" }
    for _, n in ipairs(names) do
        local a = LP:FindFirstChild(n, true)
        if a and is_remote(a) then return a end
        local b = RepStorage:FindFirstChild(n, true)
        if b and is_remote(b) then return b end
    end
    for _, d in ipairs(LP:GetDescendants()) do
        if d:IsA("RemoteEvent") then
            local l = d.Name:lower()
            if l:find("fire") or l:find("shoot") or l:find("attack") or l:find("gun") then
                return d
            end
        end
    end
end

local fake_alert = Instance.new("RemoteEvent")
fake_alert.Name = CFG.fake_remote_name
fake_alert.Parent = nil

do
    local mt = getrawmetatable(fake_alert)
    setreadonly(mt, false)
    mt.__index = function(self, key)
        local raw = rawget(fake_alert, key)
        if raw ~= nil then return raw end
        if key == "FireServer" or key == "InvokeServer" then
            return function() S.blocked.fake = S.blocked.fake + 1 end
        end
        if key == "OnClientEvent" or key == "OnServerEvent" then
            return { Connect = function() return { Disconnect = function() end } end }
        end
        if key == "Name" then return CFG.fake_remote_name end
        if key == "ClassName" then return "RemoteEvent" end
        if key == "Parent" then return nil end
        return nil
    end
    setreadonly(mt, true)
end

local function check_ratelimit(remote_name)
    local t = now_ms() / 1000
    local w = S.remote_calls[remote_name]
    if not w or (t - w.start) > CFG.ratelimit_window then
        S.remote_calls[remote_name] = { start = t, count = 1 }
        return true
    end
    w.count = w.count + 1
    if w.count > CFG.ratelimit_max_calls then
        S.blocked.ratelimit = S.blocked.ratelimit + 1
        S.suspicious[remote_name] = (S.suspicious[remote_name] or 0) + 1
        return false
    end
    return true
end

local function build_payload(char, hum, root)
    local vel    = root.AssemblyLinearVelocity
    local jitter = Vector3.new(
        RNG:NextNumber(-0.01, 0.01),
        RNG:NextNumber(-0.01, 0.01),
        RNG:NextNumber(-0.01, 0.01)
    )
    return {
        health = hum.Health, maxHealth = hum.MaxHealth,
        pos = root.Position + jitter, vel = vel, speed = vel.Magnitude,
        state = hum:GetState(), grounded = hum.FloorMaterial ~= Enum.Material.Air,
        ping = math.floor(RNG:NextNumber(28, 62)),
        fps  = math.floor(RNG:NextNumber(58, 61)),
        timestamp = os.time(), tick = tick(),
    }
end

local function start_heartbeat()
    local remote = scan_remote_by_hint()
    if not remote then
        for _ = 1, 50 do
            task.wait(0.1)
            remote = scan_remote_by_hint()
            if remote then break end
        end
    end
    if not remote then
        S.suspicious["heartbeat_missing"] = 1
        log("heartbeat remote not found")
        return
    end
    S.heartbeat = remote
    S.remote_names[remote.Name] = true

    local char = LP.Character or LP.CharacterAdded:Wait()
    local hum  = char:WaitForChild("Humanoid", 10)
    local root = char:WaitForChild("HumanoidRootPart", 10)
    LP.CharacterAdded:Connect(function(c)
        char = c
        hum  = c:WaitForChild("Humanoid", 10)
        root = c:WaitForChild("HumanoidRootPart", 10)
    end)

    local orig_fire = remote.FireServer
    task.spawn(function()
        while true do
            local wait_time = CFG.heartbeat_interval
                + RNG:NextNumber(-CFG.heartbeat_jitter, CFG.heartbeat_jitter)
            task.wait(math.max(0.5, wait_time))
            if hum and root and hum.Health > 0 then
                local payload = build_payload(char, hum, root)
                safe_call(function() return orig_fire(remote, payload) end)
            end
        end
    end)
end

local function start_canary()
    if not CFG.canary_enabled then return end
    task.spawn(function()
        while true do
            task.wait(CFG.canary_interval + RNG:NextNumber(-4, 4))
            if not S.armed then continue end
            local hr = S.heartbeat
            if hr then
                local char = LP.Character
                local hum  = char and char:FindFirstChildOfClass("Humanoid")
                local root = char and char:FindFirstChild("HumanoidRootPart")
                if hum and root and hum.Health > 0 then
                    local payload = build_payload(char, hum, root)
                    safe_call(function() hr:FireServer(payload) end)
                    S.canary_sent = S.canary_sent + 1
                end
            end
        end
    end)
end

local mt = getrawmetatable(game)
local old_index    = mt.__index
local old_namecall = mt.__namecall
setreadonly(mt, false)

mt.__index = function(self, key)
    if key == "WaitForChild" then
        return function(inst, name, timeout)
            if name == CFG.fake_remote_name then
                if not S.spoofed then
                    S.spoofed = true
                    S.grace_until = now_ms() / 1000 + CFG.grace_seconds
                end
                return fake_alert
            end
            return old_index(self, key)(inst, name, timeout)
        end
    end
    return old_index(self, key)
end

mt.__namecall = function(self, ...)
    local method = getnamecallmethod()

    if method == "Kick" and self == LP and S.kicked_guard then
        S.blocked.kick = S.blocked.kick + 1
        table.insert(S.kick_events, { t = now_ms(), reason = select(1, ...) })
        if CFG.adaptive then
            S.adapt_scale.cadence  = math.min(2.0, S.adapt_scale.cadence  + 0.15)
            S.adapt_scale.reaction = math.min(2.5, S.adapt_scale.reaction + 0.20)
            S.adapt_scale.hs       = math.max(0.2, S.adapt_scale.hs       - 0.08)
            persist_state()
        end
        return
    end

    if method == "FireServer" or method == "InvokeServer" then
        local rname = tostring(self.Name)
        S.remote_names[rname] = true

        if self == fake_alert then
            S.blocked.fake = S.blocked.fake + 1
            return
        end
        if not check_ratelimit(rname) then return end

        if _G.NYX_AC_WEAPON_HOOK and _G.NYX_AC_WEAPON_HOOK(self, method, ...) then
            return
        end
    end
    return old_namecall(self, ...)
end
setreadonly(mt, true)

local function start()
    if S.phase ~= "boot" then return end
    S.phase = "spoofing"

    task.spawn(start_heartbeat)
    if CFG.canary_enabled then start_canary() end

    task.delay(CFG.grace_seconds, function()
        S.kicked_guard  = false
        S.weapon_remote = find_weapon_remote()
        S.armed = true
        S.phase = "armed"
        log("core armed (weapon=" .. tostring(S.weapon_remote and S.weapon_remote.Name) .. ")")
    end)

    task.spawn(function()
        while true do
            task.wait(60)
            persist_state()
        end
    end)
end

local API = {
    cfg    = CFG,
    state  = S,
    start  = start,
    refind = function() S.weapon_remote = find_weapon_remote() return S.weapon_remote end,
    stats  = function()
        return {
            phase = S.phase, armed = S.armed,
            blocked = S.blocked, adapt_scale = S.adapt_scale,
            suspicious = S.suspicious, kicks = #S.kick_events,
            canaries = S.canary_sent,
            weapon = S.weapon_remote and S.weapon_remote.Name,
        }
    end,
}

_G.NYX_AC = API
start()
return API
-- 1. core
loadstring(game:HttpGet("<host>/nyx_ac_core.lua"))()

-- 2. wait for core to arm (12s grace)
repeat task.wait(0.2) until _G.NYX_AC and _G.NYX_AC.state.phase == "armed"

-- 3. legit layer
loadstring(game:HttpGet("<host>/nyx_ac_legit.lua"))()]=]

run(BYPASS)

local start = tick()
repeat
    task.wait(0.2)
until (_G.NYX_AC and _G.NYX_AC.state and _G.NYX_AC.state.phase == "armed") or (tick() - start > 20)

if not (_G.NYX_AC and _G.NYX_AC.state.phase == "armed") then
    warn("[loader] bypass did not arm in time")
end

_G.NYX_AC_WEAPON_HOOK = _G.NYX_AC_WEAPON_HOOK or function(remote, method, ...)
    return false
end

-- ===== HUB =====
local HUB = [=[
local _rylxhztgg3csa = {};
_rylxhztgg3csa[1] = {};
do
    local _r680oksehkn8v = {};
    _r680oksehkn8v[1] = {};
    (_rylxhztgg3csa[1])["executorShims"] = _r680oksehkn8v[1];
    _r680oksehkn8v[2] = function()
        local _rhwjfh19ubs2g, _ryifyzs78voha = (pcall)(
            function()
                return (getfenv)((36668 + -36668))
            end
        );
        if (_rhwjfh19ubs2g and ((type)(_ryifyzs78voha) == "table")) then
            return _ryifyzs78voha
        end;
        return _G
    end;
    _r680oksehkn8v[3] = function(_ruil726s6gvwb)
        local _rl5qy1t46bfid, _r4inelwpek0fs = (pcall)(
            function()
                return ((getfenv)((17484 - 17484)))[_ruil726s6gvwb]
            end
        );
        if (_rl5qy1t46bfid and ((type)(_r4inelwpek0fs) == "function")) then
            return true
        end;
        _rl5qy1t46bfid, _r4inelwpek0fs = (pcall)(
            function()
                return (_G)[_ruil726s6gvwb]
            end
        );
        return (_rl5qy1t46bfid and ((type)(_r4inelwpek0fs) == "function"))
    end;
    _r680oksehkn8v[4] = function(_rovcdz3pe8vi, _r5xxzll4yj60u)
        (_r680oksehkn8v[1])[_rovcdz3pe8vi] = _r5xxzll4yj60u;
        local _r3kd0z6gzff74 = (pcall)(
            function()
                ((getfenv)((3195 + -3195)))[_rovcdz3pe8vi] = _r5xxzll4yj60u
            end
        );
        if (not _r3kd0z6gzff74) then
            (pcall)(
                function()
                    (rawset)(_G, _rovcdz3pe8vi, _r5xxzll4yj60u)
                end
            )
        end
    end;
    _r680oksehkn8v[5] = function(_rbw5694iut6vh)
        return function()
            return _rbw5694iut6vh
        end
    end;
    if (not (_r680oksehkn8v[3])("getgenv")) then
        (_r680oksehkn8v[4])("getgenv", _r680oksehkn8v[2])
    end;
    if (not (_r680oksehkn8v[3])("cloneref")) then
        (_r680oksehkn8v[4])(
            "cloneref",
            function(_rdb2qj21p1sjk)
                return _rdb2qj21p1sjk
            end
        )
    end;
    if (not (_r680oksehkn8v[3])("gethui")) then
        (_r680oksehkn8v[4])(
            "gethui",
            function()
                local _r4sp8o7ac2plj, _rg7rs22gao6ag = (pcall)(
                    function()
                        local _resrm6dnwttem = ((game):GetService("Players"))["LocalPlayer"];
                        if (not _resrm6dnwttem) then
                            return nil
                        end;
                        return (_resrm6dnwttem):FindFirstChildOfClass("PlayerGui")
                    end
                );
                if (_r4sp8o7ac2plj and _rg7rs22gao6ag) then
                    return _rg7rs22gao6ag
                end;
                local _rx039g7992vkg, _rwdl0wv7duhp4 = (pcall)(
                    function()
                        return (game):GetService("CoreGui")
                    end
                );
                return ((_rx039g7992vkg and _rwdl0wv7duhp4) or nil)
            end
        )
    end;
    if (not (_r680oksehkn8v[3])("isfolder")) then
        (_r680oksehkn8v[4])("isfolder", (_r680oksehkn8v[5])(false))
    end;
    if (not (_r680oksehkn8v[3])("isfile")) then
        (_r680oksehkn8v[4])("isfile", (_r680oksehkn8v[5])(false))
    end;
    if (not (_r680oksehkn8v[3])("readfile")) then
        (_r680oksehkn8v[4])("readfile", (_r680oksehkn8v[5])(nil))
    end;
    if (not (_r680oksehkn8v[3])("listfiles")) then
        (_r680oksehkn8v[4])("listfiles", (_r680oksehkn8v[5])({}))
    end;
    if (not (_r680oksehkn8v[3])("delfile")) then
        (_r680oksehkn8v[4])("delfile", (_r680oksehkn8v[5])(true))
    end;
    if (not (_r680oksehkn8v[3])("makefolder")) then
        (_r680oksehkn8v[4])("makefolder", (_r680oksehkn8v[5])(true))
    end;
    if (not (_r680oksehkn8v[3])("writefile")) then
        (_r680oksehkn8v[4])("writefile", (_r680oksehkn8v[5])(true))
    end;
    if (not (_r680oksehkn8v[3])("getcustomasset")) then
        (_r680oksehkn8v[4])("getcustomasset", (_r680oksehkn8v[5])(""))
    end;
    if (not (_r680oksehkn8v[3])("setclipboard")) then
        (_r680oksehkn8v[4])("setclipboard", function() end)
    end;
    if (not (_r680oksehkn8v[3])("toclipboard")) then
        (_r680oksehkn8v[4])("toclipboard", function() end)
    end;
    if (not (_r680oksehkn8v[3])("setfpscap")) then
        (_r680oksehkn8v[4])("setfpscap", function() end)
    end
end;
_rylxhztgg3csa[2] = (game):GetService("Players");
_rylxhztgg3csa[3] = ((_rylxhztgg3csa[2])["LocalPlayer"] or ((_rylxhztgg3csa[2])["PlayerAdded"]):Wait(
));
_rylxhztgg3csa[4] = function(_r4ejjxygsoez0)
    local _rq5992qkdrrs8 = (_r4ejjxygsoez0 and (_r4ejjxygsoez0):FindFirstChildOfClass("Humanoid"));
    local _rtv1w4nvh76uj = (_r4ejjxygsoez0 and (_r4ejjxygsoez0):FindFirstChild("HumanoidRootPart"));
    return ((_rq5992qkdrrs8 and _rtv1w4nvh76uj) and ((_rq5992qkdrrs8)["Health"] > (11380 + -11380)))
end;
repeat
    local _rnw14iiyw2gak = {};
    ((task)["wait"])();
    _rylxhztgg3csa[3] = ((_rylxhztgg3csa[2])["LocalPlayer"] or _rylxhztgg3csa[3]);
    _rnw14iiyw2gak[1] = (_rylxhztgg3csa[3] and (_rylxhztgg3csa[3])["Character"]);
    if ((not _rnw14iiyw2gak[1]) and _rylxhztgg3csa[3]) then
        (pcall)(
            function()
                ((_rylxhztgg3csa[3])["CharacterAdded"]):Wait()
            end
        )
    end
until (_rylxhztgg3csa[4])((_rylxhztgg3csa[3] and (_rylxhztgg3csa[3])["Character"]));
if (not (game):IsLoaded()) then
    (pcall)(
        function()
            ((game)["Loaded"]):Wait()
        end
    )
end;
do
    local _r7nhtmq44f1h5 = {};
    _r7nhtmq44f1h5[1] = ((os)["clock"])();
    while true do
        local _rcswbi76zveba = {};
        ((task)["wait"])();
        _rcswbi76zveba[1] = ((game):GetService("Lighting")):FindFirstChild("LoadingScreen", true);
        _rcswbi76zveba[2] = false;
        if _rcswbi76zveba[1] then
            if (_rcswbi76zveba[1]):IsA("ScreenGui") then
                _rcswbi76zveba[2] = ((_rcswbi76zveba[1])["Enabled"] == true)
            elseif (_rcswbi76zveba[1]):IsA("GuiObject") then
                _rcswbi76zveba[2] = ((_rcswbi76zveba[1])["Visible"] == true)
            end
        end;
        if (not _rcswbi76zveba[2]) then
            break
        end;
        if (((((os)["clock"])() - _r7nhtmq44f1h5[1])) > (37254 + -37239)) then
            break
        end
    end
end;
((task)["wait"])((64007 - 64004));
repeat
    local _rhjavl71lehz6 = {};
    ((task)["wait"])();
    _rylxhztgg3csa[3] = ((_rylxhztgg3csa[2])["LocalPlayer"] or _rylxhztgg3csa[3]);
    _rhjavl71lehz6[1] = (_rylxhztgg3csa[3] and (_rylxhztgg3csa[3])["Character"]);
    if ((not _rhjavl71lehz6[1]) and _rylxhztgg3csa[3]) then
        (pcall)(
            function()
                ((_rylxhztgg3csa[3])["CharacterAdded"]):Wait()
            end
        )
    end
until (_rylxhztgg3csa[4])((_rylxhztgg3csa[3] and (_rylxhztgg3csa[3])["Character"]));
((task)["wait"])((60733 + -60730));
(print)("loading cc hub");
(pcall)(
    function()
        ((game):GetService("StarterGui")):SetCore(
            "SendNotification",
            {
                ["Title"] = "cc hub", ["Text"] = "script started, loading... | discord: https://discord.gg/HKBsq9XdfA",
                ["Duration"] = (21997 + -21989)
            }
        )
    end
);
(pcall)(
    function()
        (_rylxhztgg3csa[3]):WaitForChild("PlayerGui", (7348 + -7338))
    end
);
_rylxhztgg3csa[5] = ((function()
    local _rcklz7mbjst9a, _rnng7f2zan0x2 = (pcall)(
        function()
            return (getgenv and (getgenv)())
        end
    );
    if (_rcklz7mbjst9a and ((type)(_rnng7f2zan0x2) == "table")) then
        return _rnng7f2zan0x2
    end;
    return _G
end))();
(_rylxhztgg3csa[1])["RunService"] = (game):GetService("RunService");
(_rylxhztgg3csa[1])["ReplicatedStorage"] = (game):GetService("ReplicatedStorage");
(_rylxhztgg3csa[1])["PathfindingService"] = (game):GetService("PathfindingService");
(_rylxhztgg3csa[1])["httpGet"] = function(_r80u7ds1dadwt)
    local _r9mmg2godjocb, _rdoxdyyylrjau = (pcall)(
        function()
            return (game):HttpGet(_r80u7ds1dadwt)
        end
    );
    if ((_r9mmg2godjocb and ((type)(_rdoxdyyylrjau) == "string")) and ((#_rdoxdyyylrjau) > (15364 + -15364))) then
        return _rdoxdyyylrjau
    end;
    local _rcufsq7bj277l, _rrd9tzbfl8a5h = (pcall)(
        function()
            return (game):HttpGetAsync(_r80u7ds1dadwt)
        end
    );
    if ((_rcufsq7bj277l and ((type)(_rrd9tzbfl8a5h) == "string")) and ((#_rrd9tzbfl8a5h) > (12549 - 12549))) then
        return _rrd9tzbfl8a5h
    end;
    local _r40qr7wnbys5h, _rh92xkkrspnfe = (pcall)(
        function()
            return ((game):GetService("HttpService")):GetAsync(_r80u7ds1dadwt)
        end
    );
    if ((_r40qr7wnbys5h and ((type)(_rh92xkkrspnfe) == "string")) and ((#_rh92xkkrspnfe) > (43725 + -43725))) then
        return _rh92xkkrspnfe
    end;
    local _rr2zfbnhkwub4 = {};
    local function _rz6r0vh9whncc(_r1m5ai1tks8sk)
        if ((type)(_r1m5ai1tks8sk) == "function") then
            ((table)["insert"])(_rr2zfbnhkwub4, _r1m5ai1tks8sk)
        end
    end;
    (_rz6r0vh9whncc)((syn and (syn)["request"]));
    (_rz6r0vh9whncc)((http and (http)["request"]));
    (_rz6r0vh9whncc)((http and (http)["get"]));
    (_rz6r0vh9whncc)(http_request);
    (_rz6r0vh9whncc)(request);
    (_rz6r0vh9whncc)((fluxus and (fluxus)["request"]));
    (_rz6r0vh9whncc)((ls and (ls)["request"]));
    (_rz6r0vh9whncc)(original_http_request);
    for _rpbcjg080fvmv, _rbrrg7enkhbj2 in (ipairs)(_rr2zfbnhkwub4) do
        local _r9ev20x6cuioe, _r1lqf1ipialmk = (pcall)(
            _rbrrg7enkhbj2, {["Url"] = _r80u7ds1dadwt, ["Method"] = "GET"}
        );
        if (_r9ev20x6cuioe and ((type)(_r1lqf1ipialmk) == "table")) then
            local _rp7jqllso6xoa = ((_r1lqf1ipialmk)["Body"] or (_r1lqf1ipialmk)["body"]);
            if (((type)(_rp7jqllso6xoa) == "string") and ((#_rp7jqllso6xoa) > (11610 - 11610))) then
                return _rp7jqllso6xoa
            end
        elseif ((_r9ev20x6cuioe and ((type)(_r1lqf1ipialmk) == "string")) and ((#_r1lqf1ipialmk) > (23572 + -23572))) then
            return _r1lqf1ipialmk
        end
    end;
    local _r1ra7axbk1gm2 = {};
    local function _ro0jdrw9i1exs(_rxsj3mvillfu6)
        if ((type)(_rxsj3mvillfu6) == "function") then
            ((table)["insert"])(_r1ra7axbk1gm2, _rxsj3mvillfu6)
        end
    end;
    (_ro0jdrw9i1exs)(httpGet);
    (_ro0jdrw9i1exs)(HttpGet);
    (_ro0jdrw9i1exs)(HttpGetAsync);
    for _rkhncjksk4vja, _rv1hgz6cbski in (ipairs)(_r1ra7axbk1gm2) do
        local _rpkwp759cmmne, _rwj4e2yi5n5m6 = (pcall)(_rv1hgz6cbski, _r80u7ds1dadwt);
        if ((_rpkwp759cmmne and ((type)(_rwj4e2yi5n5m6) == "string")) and ((#_rwj4e2yi5n5m6) > (64112 - 64112))) then
            return _rwj4e2yi5n5m6
        end
    end;
    return nil
end;
_rylxhztgg3csa[6] = _rylxhztgg3csa[3];
(_rylxhztgg3csa[1])["CAN_SWITCH_IDENTITY"] = (((type)(setthreadidentity) == "function") and ((type)(
    getthreadidentity
) == "function"));
if (_rylxhztgg3csa[1])["CAN_SWITCH_IDENTITY"] then
    _rylxhztgg3csa[7] = function(_r3z2t2cjdnlr6, ...)
        local _ru3kzg58kyt0o = (getthreadidentity)();
        if (_ru3kzg58kyt0o ~= (22214 - 22212)) then
            (pcall)(setthreadidentity, (40174 + -40172))
        end;
        local _r6ahhxldor87, _rwk7xvm5g3ql7, _rlwtaxndfn4ac, _rvd1iim1zc70 = (pcall)(
            _r3z2t2cjdnlr6, ...
        );
        if (_ru3kzg58kyt0o ~= (57013 - 57011)) then
            (pcall)(setthreadidentity, _ru3kzg58kyt0o)
        end;
        return _r6ahhxldor87, _rwk7xvm5g3ql7, _rlwtaxndfn4ac, _rvd1iim1zc70
    end
else
    local _r4il9pl96n3oe = {};
    _r4il9pl96n3oe[1] = (setidentity or set_thread_identity);
    _r4il9pl96n3oe[2] = (getidentity or getthreadidentity);
    if (((type)(_r4il9pl96n3oe[1]) == "function") and ((type)(_r4il9pl96n3oe[2]) == "function")) then
        _rylxhztgg3csa[7] = function(_rc3nwkeosqk3a, ...)
            local _r1k7peoniru1u = (_r4il9pl96n3oe[2])();
            if (_r1k7peoniru1u ~= (6663 + -6661)) then
                (pcall)(_r4il9pl96n3oe[1], (45310 + -45308))
            end;
            local _rpuogpjcw723i, _rgbc13o8xxo52, _rilbyiw1u1yik, _rhh9v9vuhqlxa = (pcall)(
                _rc3nwkeosqk3a, ...
            );
            if (_r1k7peoniru1u ~= (16940 - 16938)) then
                (pcall)(_r4il9pl96n3oe[1], _r1k7peoniru1u)
            end;
            return _rpuogpjcw723i, _rgbc13o8xxo52, _rilbyiw1u1yik, _rhh9v9vuhqlxa
        end
    else
        _rylxhztgg3csa[7] = function(_rcdxu4u2s2gm2, ...)
            return (pcall)(_rcdxu4u2s2gm2, ...)
        end
    end
end;
_rylxhztgg3csa[8] = (_rylxhztgg3csa[6]):WaitForChild("PlayerScripts");
_rylxhztgg3csa[9] = (_rylxhztgg3csa[8]):WaitForChild("Controllers");
_rylxhztgg3csa[10] = ((_rylxhztgg3csa[1])["ReplicatedStorage"]):WaitForChild("Modules");
_rylxhztgg3csa[11] = (require)((_rylxhztgg3csa[9]):WaitForChild("MechanicsController"));
_rylxhztgg3csa[12] = (require)((_rylxhztgg3csa[9]):WaitForChild("FighterController"));
_rylxhztgg3csa[13] = (require)((_rylxhztgg3csa[9]):WaitForChild("CameraController"));
_rylxhztgg3csa[14] = (require)((_rylxhztgg3csa[10]):WaitForChild("GameplayUtility"));
_rylxhztgg3csa[15] = (require)((_rylxhztgg3csa[9]):WaitForChild("DuelController"));
(_rylxhztgg3csa[1])["MatchmakingController"] = nil;
(pcall)(
    function()
        (_rylxhztgg3csa[1])["MatchmakingController"] = (require)(
            (_rylxhztgg3csa[9]):WaitForChild("MatchmakingController")
        )
    end
);
(pcall)(
    function()
        _rylxhztgg3csa[16] = (require)((_rylxhztgg3csa[9]):WaitForChild("EmoteController"))
    end
);
(pcall)(
    function()
        _rylxhztgg3csa[17] = (require)((_rylxhztgg3csa[9]):WaitForChild("SpectateController"))
    end
);
(pcall)(
    function()
        _rylxhztgg3csa[18] = (require)((_rylxhztgg3csa[9]):WaitForChild("SettingsController"));
        _rylxhztgg3csa[19] = (require)((_rylxhztgg3csa[9]):WaitForChild("PlayerDataController"))
    end
);
(_rylxhztgg3csa[1])["QUICK_ATTACK_SETTINGS"] = {"Keep Quick Attack Enabled", "Easy Quick Attack"};
_rylxhztgg3csa[20] = function()
    if ((not _rylxhztgg3csa[18]) or (not _rylxhztgg3csa[19])) then
        return
    end;
    for _rhc7r4buy1p6j, _rbz592s2r5i24 in (ipairs)((_rylxhztgg3csa[1])["QUICK_ATTACK_SETTINGS"]) do
        local _rr0x4uwk06yl9, _r2vix1mgj6e06 = (pcall)(
            function()
                return (_rylxhztgg3csa[19]):GetSetting(_rbz592s2r5i24)
            end
        );
        if (_rr0x4uwk06yl9 and (_r2vix1mgj6e06 == true)) then
            (pcall)(
                function()
                    (_rylxhztgg3csa[18]):ChangeSetting(_rbz592s2r5i24, false)
                end
            );
            (pcall)(
                function()
                    (_rylxhztgg3csa[18]):ChangeSetting(_rbz592s2r5i24, false, true)
                end
            )
        end
    end
end;
(pcall)(_rylxhztgg3csa[20]);
((task)["delay"])(
    (2355 - 2353),
    function()
        (pcall)(_rylxhztgg3csa[20])
    end
);
(_rylxhztgg3csa[1])["VIM"] = nil;
(pcall)(
    function()
        local _reakgbaxn5yf1 = (game):GetService("VirtualInputManager");
        if (_reakgbaxn5yf1 and ((type)((_reakgbaxn5yf1)["SendMouseButtonEvent"]) == "function")) then
            (_rylxhztgg3csa[1])["VIM"] = _reakgbaxn5yf1
        end
    end
);
_rylxhztgg3csa[21] = (_rylxhztgg3csa[8]):WaitForChild("PlayerModule");
_rylxhztgg3csa[22] = (require)((_rylxhztgg3csa[21]):WaitForChild("ControlModule"));
(_rylxhztgg3csa[1])["KeyboardModule"] = nil;
(pcall)(
    function()
        local _rrlzgug23tkg9 = (_rylxhztgg3csa[21]):WaitForChild("ControlModule", (52502 + -52497));
        local _rlpuqecqnf9f0 = (_rrlzgug23tkg9 and (_rrlzgug23tkg9):WaitForChild(
            "Keyboard", (54310 - 54307)
        ));
        if _rlpuqecqnf9f0 then
            (_rylxhztgg3csa[1])["KeyboardModule"] = (require)(_rlpuqecqnf9f0)
        end
    end
);
(_rylxhztgg3csa[1])["IL_OK"], (_rylxhztgg3csa[1])["ItemLibrary"] = (pcall)(
    function()
        return (require)((_rylxhztgg3csa[10]):WaitForChild("ItemLibrary"))
    end
);
_rylxhztgg3csa[23] = function(_rfbd78v8y8lz3, _rpgynwrwviku7)
    if (not (_rylxhztgg3csa[1])["IL_OK"]) then
        return nil
    end;
    local _rmrrewzmlh88p = ((_rylxhztgg3csa[1])["ItemLibrary"])["Items"];
    local _rbmufmdeft322 = (_rmrrewzmlh88p and (_rmrrewzmlh88p)[_rfbd78v8y8lz3]);
    if ((type)(_rbmufmdeft322) == "table") then
        local _rnbe4b87ez7qi = (_rbmufmdeft322)[_rpgynwrwviku7];
        if ((type)(_rnbe4b87ez7qi) == "number") then
            return _rnbe4b87ez7qi
        end
    end;
    return nil
end;
(_rylxhztgg3csa[5])["UNREVENGED_TOKEN"] = ((((_rylxhztgg3csa[5])["UNREVENGED_TOKEN"] or (14715 + -14715))) + (19258 - 19257));
_rylxhztgg3csa[24] = (_rylxhztgg3csa[5])["UNREVENGED_TOKEN"];
(_rylxhztgg3csa[5])["UNREVENGED_STOP"] = false;
_rylxhztgg3csa[25] = {
    ["state"] = "starting", ["target"] = "-", ["shots"] = (41783 + -41783), ["kills"] = "-",
    ["weapon"] = "-", ["mode"] = "primary", ["visible"] = "-", ["hazards"] = (57301 - 57301),
    ["lowhp"] = "-", ["dome"] = "none", ["action"] = "starting", ["tactic"] = "none", ["log"] = {}
};
(_rylxhztgg3csa[5])["UNREVENGED_STATUS"] = _rylxhztgg3csa[25];
_rylxhztgg3csa[26] = function(_rr7akbp4r2voa, _rianu5j89qx0b)
    if (_rr7akbp4r2voa and ((_rylxhztgg3csa[25])["tactic"] ~= _rr7akbp4r2voa)) then
        (_rylxhztgg3csa[25])["tactic"] = _rr7akbp4r2voa
    end;
    if (_rianu5j89qx0b and ((_rylxhztgg3csa[25])["action"] ~= _rianu5j89qx0b)) then
        (_rylxhztgg3csa[25])["action"] = _rianu5j89qx0b;
        (_rylxhztgg3csa[5])["UNREVENGED_ACTION"] = _rianu5j89qx0b;
        local _rdftbhxtekjal = (_rylxhztgg3csa[25])["log"];
        ((table)["insert"])(_rdftbhxtekjal, (60514 - 60513), _rianu5j89qx0b);
        while ((#_rdftbhxtekjal) > (33193 + -33185)) do
            ((table)["remove"])(_rdftbhxtekjal)
        end
    end
end;
(_rylxhztgg3csa[26])("idle", "starting");
_rylxhztgg3csa[27] = function()
    return (((_rylxhztgg3csa[5])["UNREVENGED_TOKEN"] == _rylxhztgg3csa[24]) and (not (_rylxhztgg3csa[5])["UNREVENGED_STOP"]))
end;
_rylxhztgg3csa[28] = {
    ["AIM_SPEED"] = 12.5, ["AIM_CONE_AUTO"] = 0.2, ["AIM_CONE_AUTO_OFF"] = 0.35,
    ["AIM_CONE_SEMI"] = 0.15, ["SHOOT_INTERVAL"] = 0.05, ["SCAN_INTERVAL"] = 0.3,
    ["SWITCH_MARGIN"] = 0.6, ["LOSE_TARGET_TIME"] = (56225 + -56219),
    ["BLACKLIST_TIME"] = (21104 + -21094), ["WALL_DIST"] = (18464 - 18458),
    ["CLEARANCE_PROBE"] = (53477 + -53463), ["STRAFE_MIN"] = 1.2, ["STRAFE_MAX"] = 2.8,
    ["SLIDE_HOP_DELAY"] = 0.36, ["SLIDE_COOLDOWN"] = 0.60, ["BHOP_WINDOW"] = 0.55,
    ["STUCK_RADIUS"] = 1.2, ["STUCK_PERIOD"] = 0.6, ["MAX_ENGAGE"] = (14309 - 12309),
    ["THROW_COOLDOWN_MIN"] = (12267 - 12242), ["THROW_COOLDOWN_MAX"] = (43521 - 43481),
    ["THROW_MIN_RANGE"] = (18508 - 18490), ["THROW_MAX_RANGE"] = (39083 + -39008),
    ["CALM_TIME_FOR_THROW"] = (52763 + -52759), ["QUICK_MELEE_DIST"] = (40579 - 40570),
    ["HAZARD_SCAN"] = 0.4, ["LOW_HP_FRAC"] = 0.75, ["THROWER_KEEP_RANGE"] = (5176 + -5150),
    ["DOME_SCAN"] = 0.25, ["DOME_MELEE_DIST"] = (6472 - 6456), ["DOME_MELEE_CD_MIN"] = 0.75,
    ["DOME_MELEE_CD_MAX"] = 1.6, ["RELOAD_CALM_FRAC"] = 0.55, ["RELOAD_HOT_FRAC"] = 0.30,
    ["RELOAD_RETRY"] = 0.55, ["RELOAD_CANCEL_DIST"] = (1788 + -1754),
    ["SLIDE_CORRIDOR"] = (16459 - 16451), ["SLIDE_WALL_PAD"] = 4.5, ["COMEBACK_RAMP"] = 0.085,
    ["COMEBACK_DECAY"] = 0.06
};
(_rylxhztgg3csa[1])["WEAPONS"] = {
    ["Assault Rifle"] = {["min"] = (31763 - 31755), ["max"] = (60099 - 60051), ["aimBoost"] = 1.4},
    ["Handgun"] = {["min"] = (42335 - 42329), ["max"] = (28828 - 28790)},
    ["Revolver"] = {["min"] = (31637 + -31627), ["max"] = (62324 - 62279)},
    ["Minigun"] = {["min"] = (37641 + -37626), ["max"] = (2573 + -2513)},
    ["Flamethrower"] = {["min"] = (49059 + -49056), ["max"] = (30318 - 30302), ["hold"] = true},
    ["Shotgun"] = {["min"] = (52086 - 52084), ["max"] = (56059 + -56043)},
    ["Paintball Gun"] = {["min"] = (15753 + -15743), ["max"] = (46747 + -46707)},
    ["Sniper"] = {
        ["min"] = (38100 + -38055), ["max"] = (29738 - 29518), ["alwaysAim"] = true,
        ["scopeTime"] = 1.75
    }, ["Wildcat"] = {["min"] = (13421 - 13411), ["max"] = (63177 + -63127), ["mostlyAim"] = true},
    ["Spray"] = {["min"] = (494 + -486), ["max"] = (43129 + -43089), ["penetrates"] = true},
    ["Bow"] = {["min"] = (26762 + -26737), ["max"] = (32081 + -31941), ["lead"] = 2.2},
    ["Energy Pistols"] = {["min"] = (62448 + -62440), ["max"] = (46697 - 46659)},
    ["Energy Rifle"] = {["min"] = (3254 - 3240), ["max"] = (15857 + -15802)},
    ["Exogun"] = {
        ["min"] = (13514 - 13496), ["max"] = (55232 + -55162), ["lead"] = 1.5, ["penetrates"] = true
    },
    ["Grenade Launcher"] = {
        ["min"] = (35490 + -35475), ["max"] = (34357 - 34297), ["lead"] = (15233 + -15231)
    }, ["Freeze Ray"] = {["min"] = (56992 + -56982), ["max"] = (20409 - 20369)},
    ["Gunblade"] = {["min"] = (20395 - 20389), ["max"] = (12081 + -12046)},
    ["Scepter"] = {["min"] = (41607 - 41597), ["max"] = (12466 + -12426)},
    ["Permafrost"] = {["min"] = (50612 - 50602), ["max"] = (42020 - 41980)},
    ["Distortion"] = {["min"] = (42006 + -41994), ["max"] = (53803 - 53758)},
    ["Glass Cannon"] = {["min"] = (44647 - 44635), ["max"] = (29666 + -29621)},
    ["Grenade"] = {["throwable"] = "arc"}, ["Molotov"] = {["throwable"] = "arc"},
    ["Flashbang"] = {["throwable"] = "pop"}, ["Subspace Tripmine"] = {["throwable"] = nil},
    ["Satchel"] = {["throwable"] = nil}, ["War Horn"] = {}, ["Jump Pad"] = {},
    ["Riot Shield"] = {
        ["melee"] = true, ["min"] = (21621 + -21620), ["max"] = (1012 + -1009),
        ["meleeRange"] = (43062 + -43055)
    }, ["Medkit"] = {},
    ["Trowel"] = {
        ["melee"] = true, ["min"] = (35966 - 35965), ["max"] = (37974 - 37970),
        ["meleeRange"] = (27385 - 27376)
    }, ["Grappler"] = {["min"] = (32409 - 32394), ["max"] = (38546 + -38486)},
    ["Warper"] = {["min"] = (43797 + -43785), ["max"] = (19240 + -19195)},
    ["RNG Dice"] = {["min"] = (60756 - 60744), ["max"] = (64665 + -64620)},
    ["Glast Shard"] = {["min"] = (65145 - 65135), ["max"] = (24248 + -24208)},
    ["Knife"] = {
        ["melee"] = true, ["min"] = (41001 - 41000), ["max"] = (1625 + -1621),
        ["meleeRange"] = (56740 + -56731)
    },
    ["Maul"] = {
        ["melee"] = true, ["min"] = (24916 + -24915), ["max"] = (42226 - 42222),
        ["meleeRange"] = (25615 - 25605)
    },
    ["Chainsaw"] = {
        ["melee"] = true, ["min"] = (24668 + -24667), ["max"] = (55286 - 55281),
        ["meleeRange"] = (56425 - 56416)
    },
    ["Fists"] = {
        ["melee"] = true, ["min"] = (14273 + -14272), ["max"] = (11619 + -11615),
        ["meleeRange"] = (41493 + -41486)
    },
    ["Katana"] = {
        ["melee"] = true, ["min"] = (43960 - 43959), ["max"] = (49342 + -49337),
        ["meleeRange"] = (18830 - 18819)
    },
    ["Scythe"] = {
        ["melee"] = true, ["min"] = (43751 - 43750), ["max"] = (56382 + -56377),
        ["meleeRange"] = (239 - 228)
    },
    ["Spear"] = {
        ["melee"] = true, ["min"] = (57170 - 57169), ["max"] = (45836 - 45830),
        ["meleeRange"] = (14265 + -14253)
    },
    ["Battle Axe"] = {
        ["melee"] = true, ["min"] = (12538 + -12537), ["max"] = (17025 + -17021),
        ["meleeRange"] = (3802 - 3792)
    },
    ["Daggers"] = {
        ["melee"] = true, ["min"] = (46900 - 46899), ["max"] = (49268 - 49264),
        ["meleeRange"] = (37651 + -37643)
    }
};
_rylxhztgg3csa[29] = function(_rij1tlpuptl32)
    if ((not _rij1tlpuptl32) or (not (_rij1tlpuptl32)["Info"])) then
        return {}
    end;
    local _row52aaejs3we = ((_rylxhztgg3csa[1])["WEAPONS"])[(_rij1tlpuptl32)["Name"]];
    if (not _row52aaejs3we) then
        _row52aaejs3we = {};
        local _r7boigrvoizpc = (_rij1tlpuptl32)["Info"];
        if (_r7boigrvoizpc)["ThrowMaxChargeTime"] then
            (_row52aaejs3we)["throwable"] = ((((_rij1tlpuptl32)["Name"] == "Flashbang") and "pop") or "arc")
        elseif (_r7boigrvoizpc)["MaxAmmo"] then
            (_row52aaejs3we)["min"], (_row52aaejs3we)["max"] = (34070 - 34062), (41932 + -41887)
        elseif ((_r7boigrvoizpc)["AttackCooldown"] or (_r7boigrvoizpc)["DashCooldown"]) then
            (_row52aaejs3we)["melee"] = true;
            (_row52aaejs3we)["min"], (_row52aaejs3we)["max"] = (54201 - 54200), (42400 - 42396);
            (_row52aaejs3we)["meleeRange"] = (11428 + -11419)
        end
    end;
    return _row52aaejs3we
end;
_rylxhztgg3csa[30] = function(_ry88okiyy0or7)
    if ((not _ry88okiyy0or7) or (not (_ry88okiyy0or7)["Info"])) then
        return "none"
    end;
    local _r188tcclpjylv = (_rylxhztgg3csa[29])(_ry88okiyy0or7);
    if (_r188tcclpjylv)["throwable"] then
        return "throw"
    end;
    local _rsb3ggd43vhhd = ((_ry88okiyy0or7)["Info"])["InputSpammingEnabled"];
    if ((_r188tcclpjylv)["hold"] or ((_rsb3ggd43vhhd and (_rsb3ggd43vhhd)["StartShooting"]))) then
        return "auto"
    end;
    return "semi"
end;
_rylxhztgg3csa[31] = function(_r59sggw51qfj6)
    local _rshbqepaehtdi = (_rylxhztgg3csa[29])(_r59sggw51qfj6);
    if (_rshbqepaehtdi)["min"] then
        return (_rshbqepaehtdi)["min"], (_rshbqepaehtdi)["max"]
    end;
    if (_rshbqepaehtdi)["throwable"] then
        return (_rylxhztgg3csa[28])["THROW_MIN_RANGE"], (_rylxhztgg3csa[28])["THROW_MAX_RANGE"]
    end;
    return (8470 + -8458), (33417 - 33372)
end;
(_rylxhztgg3csa[1])["aimPointFor"] = function(_rkp5hil6dp5yb, _rb7wo3h80gykv)
    return (((_rb7wo3h80gykv)["root"])["Position"] + ((Vector3)["new"])(
        (22757 - 22757), 1.1, (22117 - 22117)
    ))
end;
_rylxhztgg3csa[32] = (game):GetService("UserInputService");
(_rylxhztgg3csa[1])["GuiService"] = (game):GetService("GuiService");
_rylxhztgg3csa[33] = nil;
_rylxhztgg3csa[34] = function()
    if (_rylxhztgg3csa[33] and ((type)(_rylxhztgg3csa[33]) == "table")) then
        return _rylxhztgg3csa[33]
    end;
    local _rrj08ewgc4w9b = (_rylxhztgg3csa[22] and (_rylxhztgg3csa[22])["activeController"]);
    if (_rrj08ewgc4w9b and ((((_rrj08ewgc4w9b)["forwardValue"] ~= nil) or ((_rrj08ewgc4w9b)["moveVector"] ~= nil)))) then
        _rylxhztgg3csa[33] = _rrj08ewgc4w9b;
        return _rylxhztgg3csa[33]
    end;
    for _rrkn5e39tu91k, _rns9d9g8bpsfd in (pairs)(
        (((_rylxhztgg3csa[22] and (_rylxhztgg3csa[22])["controllers"])) or {})
    ) do
        if (_rrkn5e39tu91k == (_rylxhztgg3csa[1])["KeyboardModule"]) then
            _rylxhztgg3csa[33] = _rns9d9g8bpsfd;
            return _rns9d9g8bpsfd
        end
    end;
    for _rge55evxc3d7g, _rg1pjbx8ybszk in (pairs)(
        (((_rylxhztgg3csa[22] and (_rylxhztgg3csa[22])["controllers"])) or {})
    ) do
        if (((type)(_rg1pjbx8ybszk) == "table") and ((((_rg1pjbx8ybszk)["forwardValue"] ~= nil) or ((_rg1pjbx8ybszk)["moveVector"] ~= nil)))) then
            _rylxhztgg3csa[33] = _rg1pjbx8ybszk;
            return _rg1pjbx8ybszk
        end
    end
end;
_rylxhztgg3csa[35] = {
    ["dirX"] = (35471 - 35471), ["dirZ"] = (50742 - 50742), ["fwdSign"] = (59877 - 59877),
    ["fwdFlipAt"] = (-(42522 - 42512))
};
_rylxhztgg3csa[36] = 0.065;
_rylxhztgg3csa[37] = 0.5;
_rylxhztgg3csa[38] = 0.22;
_rylxhztgg3csa[39] = function()
    return ((_rylxhztgg3csa[32])["TouchEnabled"] and (not (_rylxhztgg3csa[32])["KeyboardEnabled"]))
end;
(_rylxhztgg3csa[1])["releaseKeys"] = function()
    local _rrr3holez0l1w = (_rylxhztgg3csa[34])();
    (_rylxhztgg3csa[35])["dirX"], (_rylxhztgg3csa[35])["dirZ"], (_rylxhztgg3csa[35])["fwdSign"] =
        (37802 - 37802), (63090 - 63090), (54509 - 54509);
    (_rylxhztgg3csa[1])["_touchDrivingAt"] = (50972 + -50972);
    if _rrr3holez0l1w then
        (_rrr3holez0l1w)["forwardValue"], (_rrr3holez0l1w)["backwardValue"], (_rrr3holez0l1w)["leftValue"], (_rrr3holez0l1w)["rightValue"] =
            (50360 + -50360), (59982 + -59982), (51307 - 51307), (24928 - 24928);
        (pcall)(
            function()
                (_rrr3holez0l1w)["moveVector"] = (Vector3)["zero"]
            end
        );
        (pcall)(
            function()
                (_rrr3holez0l1w):UpdateMovement(((Enum)["UserInputState"])["End"])
            end
        );
        (pcall)(
            function()
                (_rrr3holez0l1w):UpdateMovement(((Enum)["UserInputState"])["Cancel"])
            end
        )
    end;
    if (_rylxhztgg3csa[39])() then
        (pcall)(
            function()
                local _rygvvwnl6nkgu = (_rylxhztgg3csa[6])["Character"];
                local _r7t36pqf42lij = (_rygvvwnl6nkgu and (_rygvvwnl6nkgu):FindFirstChildOfClass(
                    "Humanoid"
                ));
                if _r7t36pqf42lij then
                    (_r7t36pqf42lij):Move((Vector3)["zero"], false)
                end
            end
        )
    end
end;
_rylxhztgg3csa[40] = function()
    local _r66znray0f8z = (_rylxhztgg3csa[34])();
    if (not _r66znray0f8z) then
        return
    end;
    (_rylxhztgg3csa[35])["dirX"], (_rylxhztgg3csa[35])["dirZ"], (_rylxhztgg3csa[35])["fwdSign"] =
        (2436 + -2436), (50425 + -50425), (35183 + -35183);
    local _rayvtmm67mkc6 = (_rylxhztgg3csa[32]):IsKeyDown(((Enum)["KeyCode"])["W"]);
    local _rkqniotjguan1 = (_rylxhztgg3csa[32]):IsKeyDown(((Enum)["KeyCode"])["S"]);
    local _rccl84l24w6ri = (_rylxhztgg3csa[32]):IsKeyDown(((Enum)["KeyCode"])["A"]);
    local _rp5y9znxl1kgn = (_rylxhztgg3csa[32]):IsKeyDown(((Enum)["KeyCode"])["D"]);
    (_r66znray0f8z)["forwardValue"] = ((_rayvtmm67mkc6 and (24780 - 24779)) or (7240 + -7240));
    (_r66znray0f8z)["backwardValue"] = ((_rkqniotjguan1 and (11941 + -11940)) or (43345 - 43345));
    (_r66znray0f8z)["leftValue"] = ((_rccl84l24w6ri and (62553 - 62552)) or (9249 - 9249));
    (_r66znray0f8z)["rightValue"] = ((_rp5y9znxl1kgn and (29100 - 29099)) or (36772 + -36772));
    (pcall)(
        function()
            (_r66znray0f8z):UpdateMovement(((Enum)["UserInputState"])["Begin"])
        end
    )
end;
(_rylxhztgg3csa[1])["applyMove"] = function(_r5qml2bszmibd)
    local _rkb2836t7tilr = (_rylxhztgg3csa[34])();
    local _rzc4lvugicraz = (_rylxhztgg3csa[39])();
    if ((not _rkb2836t7tilr) and (not _rzc4lvugicraz)) then
        return
    end;
    local _r7cxjoab56cgb = ((os)["clock"])();
    local _rx892dmgup9us = ((((workspace)["CurrentCamera"])["CFrame"])["LookVector"] * ((Vector3)["new"])(
        (17971 - 17970), (39416 + -39416), (62460 + -62459)
    ));
    _rx892dmgup9us = ((((_rx892dmgup9us)["Magnitude"] > 0.01) and (_rx892dmgup9us)["Unit"]) or (Vector3)["zAxis"]);
    local _raayuvnzc4qdn = (_rx892dmgup9us):Cross((Vector3)["yAxis"]);
    (_rylxhztgg3csa[35])["dirX"] += ((((_r5qml2bszmibd)["X"] - (_rylxhztgg3csa[35])["dirX"])) * _rylxhztgg3csa[37]);
    (_rylxhztgg3csa[35])["dirZ"] += ((((_r5qml2bszmibd)["Z"] - (_rylxhztgg3csa[35])["dirZ"])) * _rylxhztgg3csa[37]);
    local _r77g5y1hez9cj = ((Vector3)["new"])(
        (_rylxhztgg3csa[35])["dirX"], (65438 + -65438), (_rylxhztgg3csa[35])["dirZ"]
    );
    if ((_r77g5y1hez9cj)["Magnitude"] < 0.06) then
        _r77g5y1hez9cj = (Vector3)["zero"]
    end;
    local _rz2llxxn2b1ed = (_r77g5y1hez9cj):Dot(_rx892dmgup9us);
    local _rhn244ycu45al = (_r77g5y1hez9cj):Dot(_raayuvnzc4qdn);
    if (((math)["abs"])(_rz2llxxn2b1ed) < _rylxhztgg3csa[36]) then
        _rz2llxxn2b1ed = (46994 - 46994)
    end;
    if (((math)["abs"])(_rhn244ycu45al) < _rylxhztgg3csa[36]) then
        _rhn244ycu45al = (39957 + -39957)
    end;
    local _rgc8smop7ggy7 = (((_rz2llxxn2b1ed > (1676 - 1676)) and (58401 + -58400)) or ((((_rz2llxxn2b1ed < (59026 + -59026)) and (-(1275 - 1274))) or (41886 + -41886))));
    if (_rgc8smop7ggy7 ~= (9891 + -9891)) then
        if ((_rylxhztgg3csa[35])["fwdSign"] == (46453 - 46453)) then
            (_rylxhztgg3csa[35])["fwdSign"] = _rgc8smop7ggy7
        elseif (_rgc8smop7ggy7 ~= (_rylxhztgg3csa[35])["fwdSign"]) then
            if ((_r7cxjoab56cgb - (_rylxhztgg3csa[35])["fwdFlipAt"]) < _rylxhztgg3csa[38]) then
                _rz2llxxn2b1ed = (32454 + -32454)
            else
                (_rylxhztgg3csa[35])["fwdSign"] = _rgc8smop7ggy7;
                (_rylxhztgg3csa[35])["fwdFlipAt"] = _r7cxjoab56cgb
            end
        end
    end;
    if _rkb2836t7tilr then
        (_rkb2836t7tilr)["forwardValue"] = (((_rz2llxxn2b1ed > (52966 + -52966)) and (-_rz2llxxn2b1ed)) or (18948 - 18948));
        (_rkb2836t7tilr)["backwardValue"] = (((_rz2llxxn2b1ed < (28589 - 28589)) and (-_rz2llxxn2b1ed)) or (32613 - 32613));
        (_rkb2836t7tilr)["rightValue"] = (((_rhn244ycu45al > (43299 - 43299)) and _rhn244ycu45al) or (43307 - 43307));
        (_rkb2836t7tilr)["leftValue"] = (((_rhn244ycu45al < (55774 - 55774)) and _rhn244ycu45al) or (60775 - 60775));
        (pcall)(
            (_rkb2836t7tilr)["UpdateMovement"], _rkb2836t7tilr, ((Enum)["UserInputState"])["Begin"]
        )
    end;
    if _rzc4lvugicraz then
        if _rkb2836t7tilr then
            (pcall)(
                function()
                    (_rkb2836t7tilr)["moveVector"] = _r77g5y1hez9cj
                end
            )
        end;
        (_rylxhztgg3csa[1])["_touchDrivingAt"] = _r7cxjoab56cgb;
        (pcall)(
            function()
                local _ryhmhl8w5bjin = (_rylxhztgg3csa[6])["Character"];
                local _rbdnauj65unzl = (_ryhmhl8w5bjin and (_ryhmhl8w5bjin):FindFirstChildOfClass(
                    "Humanoid"
                ));
                if _rbdnauj65unzl then
                    (_rbdnauj65unzl):Move(_r77g5y1hez9cj, false)
                end
            end
        )
    end
end;
(_rylxhztgg3csa[1])["userHoldingMove"] = function()
    if (((((_rylxhztgg3csa[32]):IsKeyDown(((Enum)["KeyCode"])["W"]) or (_rylxhztgg3csa[32]):IsKeyDown(
        ((Enum)["KeyCode"])["A"]
    )) or (_rylxhztgg3csa[32]):IsKeyDown(((Enum)["KeyCode"])["S"])) or (_rylxhztgg3csa[32]):IsKeyDown(
        ((Enum)["KeyCode"])["D"]
    )) or (_rylxhztgg3csa[32]):IsKeyDown(((Enum)["KeyCode"])["Space"])) then
        return true
    end;
    local _rjsh257b91r0j = (_rylxhztgg3csa[34])();
    local _r2dfl8wu64yc5 = ((_rylxhztgg3csa[1])["_touchDrivingAt"] and (((((os)["clock"])() - (_rylxhztgg3csa[1])["_touchDrivingAt"])) < 0.25));
    if ((_rjsh257b91r0j and (_rjsh257b91r0j)["moveVector"]) and (not (((_rylxhztgg3csa[39])() and _r2dfl8wu64yc5)))) then
        local _rox7rfbn4i9l9 = (_rjsh257b91r0j)["moveVector"];
        if (((typeof)(_rox7rfbn4i9l9) == "Vector3") and ((((Vector3)["new"])(
            (_rox7rfbn4i9l9)["X"], (7568 - 7568), (_rox7rfbn4i9l9)["Z"]
        ))["Magnitude"] > 0.15)) then
            local _rma4b9m73wlpd = ((_rjsh257b91r0j)["forwardValue"] or (31856 + -31856));
            local _r9ihsq9mu0q6u = ((_rjsh257b91r0j)["backwardValue"] or (19691 + -19691));
            local _rcm25g3ri5dq2 = ((_rjsh257b91r0j)["leftValue"] or (25236 - 25236));
            local _rrw90f68u08xp = ((_rjsh257b91r0j)["rightValue"] or (48695 - 48695));
            if ((((_rma4b9m73wlpd == (23345 + -23345)) and (_r9ihsq9mu0q6u == (54865 + -54865))) and (_rcm25g3ri5dq2 == (46903 + -46903))) and (_rrw90f68u08xp == (28213 - 28213))) then
                return true
            end
        end
    end;
    local _rqx4qfgimj1fa = (_rylxhztgg3csa[32])["TouchEnabled"];
    local _rngnf282prdxz = (_rylxhztgg3csa[32])["KeyboardEnabled"];
    if (_rqx4qfgimj1fa and (not _rngnf282prdxz)) then
        return false
    end;
    return false
end;
_rylxhztgg3csa[41] = ((Vector3)["new"])((12951 - 12950), (1060 + -1060), (7186 + -7185));
_rylxhztgg3csa[42] = function(_rcdaxj9y8alvd)
    return ((((_rcdaxj9y8alvd + (math)["pi"])) % (((30305 + -30303) * (math)["pi"]))) - (math)["pi"])
end;
_rylxhztgg3csa[43] = function(_rczxaneucxhoo)
    local _rwiftyllwhuo3 = (_rczxaneucxhoo and (_rczxaneucxhoo)["Entity"]);
    local _r3zi2qrz068jk = (_rwiftyllwhuo3 and (_rwiftyllwhuo3)["Model"]);
    if (not ((_r3zi2qrz068jk and (_r3zi2qrz068jk)["Parent"]))) then
        return nil, nil
    end;
    return
        (((_r3zi2qrz068jk):FindFirstChild("HumanoidRootPart") or (_r3zi2qrz068jk)["PrimaryPart"]) or (_r3zi2qrz068jk):FindFirstChildWhichIsA(
            "BasePart"
        )), _r3zi2qrz068jk
end;
_rylxhztgg3csa[44] = ((OverlapParams)["new"])();
(_rylxhztgg3csa[44])["FilterType"] = ((Enum)["RaycastFilterType"])["Exclude"];
_rylxhztgg3csa[45] = function(_rmo39x2wj1h8y)
    local _r7q19uc62394e, _rd4wfmwpyevew = (_rylxhztgg3csa[43])(_rmo39x2wj1h8y);
    if (not _r7q19uc62394e) then
        return true
    end;
    local _rmjfi8xyt8ywd = {};
    if (_rylxhztgg3csa[6])["Character"] then
        ((table)["insert"])(_rmjfi8xyt8ywd, (_rylxhztgg3csa[6])["Character"])
    end;
    local _rdi02um7wtdzv = (workspace):FindFirstChild("ViewModels");
    if _rdi02um7wtdzv then
        ((table)["insert"])(_rmjfi8xyt8ywd, _rdi02um7wtdzv)
    end;
    (_rylxhztgg3csa[44])["FilterDescendantsInstances"] = _rmjfi8xyt8ywd;
    local _rt9jiulfi35fj = (workspace):GetPartBoundsInBox(
        ((CFrame)["new"])((_r7q19uc62394e)["Position"]), ((Vector3)["new"])(0.7, 1.1, 0.7),
        _rylxhztgg3csa[44]
    );
    for _rsze1jl35r371, _rythf5vagev4w in (ipairs)(_rt9jiulfi35fj) do
        if (((((_rythf5vagev4w):IsA("BasePart") and (_rythf5vagev4w)["CanCollide"]) and ((_rythf5vagev4w)["Transparency"] < (49680 - 49679))) and (not ((_rd4wfmwpyevew and (_rythf5vagev4w):IsDescendantOf(
            _rd4wfmwpyevew
        ))))) and (not (((_rylxhztgg3csa[6])["Character"] and (_rythf5vagev4w):IsDescendantOf(
            (_rylxhztgg3csa[6])["Character"]
        ))))) then
            return true
        end
    end;
    return false
end;
_rylxhztgg3csa[46] = function()
    if (not _rylxhztgg3csa[17]) then
        return false
    end;
    local _r7av61v8szl0i, _r8x01efj561m = (pcall)(
        function()
            return (_rylxhztgg3csa[17])["CurrentSubject"]
        end
    );
    if ((not _r7av61v8szl0i) or ((type)(_r8x01efj561m) ~= "table")) then
        return false
    end;
    local _r5v87au7ovj0m = ((_r8x01efj561m)["Player"] or (((_r8x01efj561m)["Entity"] and ((_r8x01efj561m)["Entity"])["Player"])));
    if ((_r5v87au7ovj0m == nil) or (_r5v87au7ovj0m == _rylxhztgg3csa[6])) then
        return false
    end;
    local _rlt94lco07v9m, _ruiamm8sm72fa = (pcall)(
        function()
            return (_rylxhztgg3csa[17]):IsThereValidSubject()
        end
    );
    return (_rlt94lco07v9m and (_ruiamm8sm72fa == true))
end;
_rylxhztgg3csa[47] = {
    ["at"] = (16724 - 16724), ["active"] = false, ["untilAt"] = (53636 + -53636), ["myKey"] = nil,
    ["inMatch"] = false
};
_rylxhztgg3csa[48] = (65784 - 65284);
_rylxhztgg3csa[49] = function(_rubr4ebqscd70)
    local _r5l5zc8y0vj03 = (_rubr4ebqscd70 and (((_rubr4ebqscd70)["Player"] or (((_rubr4ebqscd70)["Entity"] and ((_rubr4ebqscd70)["Entity"])["Player"])))));
    if (((typeof)(_r5l5zc8y0vj03) == "Instance") and (_r5l5zc8y0vj03):IsA("Player")) then
        return _r5l5zc8y0vj03
    end;
    local _r1gv35z3fbxbn = ((_rubr4ebqscd70 and (_rubr4ebqscd70)["Entity"]) and ((_rubr4ebqscd70)["Entity"])["Model"]);
    if _r1gv35z3fbxbn then
        local _r2ygfs9bwer25, _rve3e6r7625vu = (pcall)(
            (_rylxhztgg3csa[2])["GetPlayerFromCharacter"], _rylxhztgg3csa[2], _r1gv35z3fbxbn
        );
        if (_r2ygfs9bwer25 and _rve3e6r7625vu) then
            return _rve3e6r7625vu
        end
    end;
    return nil
end;
(_rylxhztgg3csa[1])["composeTeamKey"] = function(_ryp5aako1h7ld, _rn6i9oxxad2qw)
    if ((_ryp5aako1h7ld == nil) or (_rn6i9oxxad2qw == nil)) then
        return nil
    end;
    return ((tostring)(_ryp5aako1h7ld) .. (" " .. (tostring)(_rn6i9oxxad2qw)))
end;
_rylxhztgg3csa[50] = function(_rji64dgvjkb5f)
    local _rncmitt4mfr1f = (_rji64dgvjkb5f)["Data"];
    if ((((type)(_rncmitt4mfr1f) == "table") and ((_rncmitt4mfr1f)["EnvironmentID"] ~= nil)) and ((_rncmitt4mfr1f)["TeamID"] ~= nil)) then
        return (_rncmitt4mfr1f)["EnvironmentID"], (_rncmitt4mfr1f)["TeamID"]
    end;
    local _r7gve3r8zer8d = (_rji64dgvjkb5f)["Entity"];
    local _r3n6tdee63cp1 = (_r7gve3r8zer8d and (_r7gve3r8zer8d)["Data"]);
    if ((((type)(_r3n6tdee63cp1) == "table") and ((_r3n6tdee63cp1)["EnvironmentID"] ~= nil)) and ((_r3n6tdee63cp1)["TeamID"] ~= nil)) then
        return (_r3n6tdee63cp1)["EnvironmentID"], (_r3n6tdee63cp1)["TeamID"]
    end;
    local _roq0xpq4dib60 = (_rylxhztgg3csa[49])(_rji64dgvjkb5f);
    if _roq0xpq4dib60 then
        local _rrbpca3m5zcaa, _ritdpctc9tokr =
            (_roq0xpq4dib60):GetAttribute("EnvironmentID"), (_roq0xpq4dib60):GetAttribute("TeamID");
        if ((_rrbpca3m5zcaa ~= nil) and (_ritdpctc9tokr ~= nil)) then
            return _rrbpca3m5zcaa, _ritdpctc9tokr
        end
    end;
    return nil, nil
end;
(_rylxhztgg3csa[1])["fallbackTeamKey"] = function(_rldu08kso4mw9)
    for _rfggctktliynj, _rli6j363356i6 in (ipairs)({"TeamId", "TeamIndex", "TeamName", "Team"}) do
        local _rw2s2urfzzdk7, _r2xkg5brtjopq = (pcall)(
            function()
                return (_rldu08kso4mw9)[_rli6j363356i6]
            end
        );
        if ((_rw2s2urfzzdk7 and (_r2xkg5brtjopq ~= nil)) and ((type)(_r2xkg5brtjopq) ~= "function")) then
            return ("f:" .. (tostring)(_r2xkg5brtjopq))
        end
    end;
    local _rs62c2zvzs7vh = (_rldu08kso4mw9)["GetTeam"];
    if ((type)(_rs62c2zvzs7vh) == "function") then
        local _rn2ddxc3onafk, _rswkrwm2xqcf = (pcall)(_rs62c2zvzs7vh, _rldu08kso4mw9);
        if (_rn2ddxc3onafk and (_rswkrwm2xqcf ~= nil)) then
            return ("fg:" .. (tostring)(_rswkrwm2xqcf))
        end
    end;
    if ((type)((_rldu08kso4mw9)["Get"]) == "function") then
        for _rdn8rpyngcla7, _rurrm34h374ig in (ipairs)(
            {"TeamId", "TeamID", "TeamIndex", "TeamName", "Team"}
        ) do
            local _rl178lr61whwd, _ryaaokmgmuudv = (pcall)(
                (_rldu08kso4mw9)["Get"], _rldu08kso4mw9, _rurrm34h374ig
            );
            if (_rl178lr61whwd and (_ryaaokmgmuudv ~= nil)) then
                return ("fget:" .. (tostring)(_ryaaokmgmuudv))
            end
        end
    end;
    local _repeg1xmjvcul = (_rldu08kso4mw9)["Entity"];
    if _repeg1xmjvcul then
        for _r355f5fpx7cf0, _ru2vs5hcgaxnr in (ipairs)(
            {"TeamId", "TeamID", "TeamIndex", "TeamName", "Team"}
        ) do
            local _rm2k8f7baj5k9, _riwehkr5pqu6h = (pcall)(
                function()
                    return (_repeg1xmjvcul)[_ru2vs5hcgaxnr]
                end
            );
            if ((_rm2k8f7baj5k9 and (_riwehkr5pqu6h ~= nil)) and ((type)(_riwehkr5pqu6h) ~= "function")) then
                return ("e:" .. (tostring)(_riwehkr5pqu6h))
            end
        end;
        local _riqlhfkuwm7a1 = (_repeg1xmjvcul)["Get"];
        if ((type)(_riqlhfkuwm7a1) == "function") then
            for _r2o88v61rdc6j, _rqvh69uppl7xy in (ipairs)(
                {"TeamId", "TeamID", "TeamIndex", "TeamName", "Team"}
            ) do
                local _rtl3vdn1eey7r, _rl2245341i9yl = (pcall)(
                    _riqlhfkuwm7a1, _repeg1xmjvcul, _rqvh69uppl7xy
                );
                if (_rtl3vdn1eey7r and (_rl2245341i9yl ~= nil)) then
                    return ("eget:" .. (tostring)(_rl2245341i9yl))
                end
            end
        end
    end;
    local _ras5hd7oh6yar = (_rylxhztgg3csa[49])(_rldu08kso4mw9);
    if _ras5hd7oh6yar then
        if (_ras5hd7oh6yar)["Team"] then
            return ("t:" .. ((_ras5hd7oh6yar)["Team"])["Name"])
        end;
        for _rjv7incicry77, _rwh74scyz5bnn in (ipairs)(
            {"TeamId", "TeamID", "TeamIndex", "TeamName", "Team"}
        ) do
            local _rn0rsb4td6r4c, _rx47jtyqtmotf = (pcall)(
                function()
                    return (_ras5hd7oh6yar):GetAttribute(_rwh74scyz5bnn)
                end
            );
            if (_rn0rsb4td6r4c and (_rx47jtyqtmotf ~= nil)) then
                return ("a:" .. (tostring)(_rx47jtyqtmotf))
            end
        end
    end;
    return nil
end;
_rylxhztgg3csa[51] = function(_r3yxwnrjow30r)
    local _rsao9bzyy964p, _rmef8z5up8yrn = (_rylxhztgg3csa[50])(_r3yxwnrjow30r);
    if ((_rsao9bzyy964p ~= nil) and (_rmef8z5up8yrn ~= nil)) then
        return
            ((_rylxhztgg3csa[1])["composeTeamKey"])(_rsao9bzyy964p, _rmef8z5up8yrn), _rsao9bzyy964p,
            _rmef8z5up8yrn
    end;
    return ((_rylxhztgg3csa[1])["fallbackTeamKey"])(_r3yxwnrjow30r), nil, nil
end;
(_rylxhztgg3csa[1])["rawTeamKey"] = function(_rb6uozuv5jonx)
    return ((_rylxhztgg3csa[51])(_rb6uozuv5jonx))
end;
_rylxhztgg3csa[52] = function(_rbq3j2jzf2vrb)
    if ((_rbq3j2jzf2vrb - (_rylxhztgg3csa[47])["at"]) < 0.5) then
        return
    end;
    (_rylxhztgg3csa[47])["at"] = _rbq3j2jzf2vrb;
    local _r9jzhrbrte6xm = (_rylxhztgg3csa[11])["LocalFighter"];
    local _rlq1kgbjt4y5a, _r3m1sqqmmh350, _rzan2ydzc77an = nil, nil, nil;
    local _r8hb6iyy60kl8, _rrusp0ijpg57n = nil, false;
    if _r9jzhrbrte6xm then
        _rlq1kgbjt4y5a, _r3m1sqqmmh350, _rzan2ydzc77an = (_rylxhztgg3csa[51])(_r9jzhrbrte6xm);
        local _rjtj22zavlo5 = (_r9jzhrbrte6xm)["Data"];
        _r8hb6iyy60kl8 = (_rjtj22zavlo5 and (_rjtj22zavlo5)["TeamkillEnabled"]);
        if (_rylxhztgg3csa[46])() then
            _rrusp0ijpg57n = false
        elseif (((type)(_rjtj22zavlo5) == "table") and ((_rjtj22zavlo5)["IsInDuel"] == true)) then
            _rrusp0ijpg57n = true
        elseif (((type)(_rjtj22zavlo5) == "table") and ((_rjtj22zavlo5)["IsSpectating"] == true)) then
            _rrusp0ijpg57n = false
        elseif (((type)(_rjtj22zavlo5) == "table") and ((_rjtj22zavlo5)["EnvironmentID"] ~= nil)) then
            _rrusp0ijpg57n = true
        else
            local _rydxdhn9paq0b, _r2ajoyc2izs6l = (pcall)(
                function()
                    return (_rylxhztgg3csa[15]):GetDuel(_rylxhztgg3csa[6])
                end
            );
            _rrusp0ijpg57n = (_rydxdhn9paq0b and (_r2ajoyc2izs6l ~= nil))
        end
    end;
    (_rylxhztgg3csa[47])["inMatch"] = _rrusp0ijpg57n;
    if (((_r3m1sqqmmh350 ~= nil) and ((_rylxhztgg3csa[47])["myEnv"] ~= nil)) and (_r3m1sqqmmh350 ~= (_rylxhztgg3csa[47])["myEnv"])) then
        (_rylxhztgg3csa[47])["active"] = false
    end;
    if (not _rrusp0ijpg57n) then
        (_rylxhztgg3csa[47])["active"] = false
    end;
    (_rylxhztgg3csa[47])["myKey"], (_rylxhztgg3csa[47])["myEnv"], (_rylxhztgg3csa[47])["myTeam"] =
        _rlq1kgbjt4y5a, _r3m1sqqmmh350, _rzan2ydzc77an;
    local _r7ewp36r67vew, _rqwiepjxptdur = {}, (13388 + -13388);
    local _r9uflvbdprpq0, _r2iqwwp314vd4 = false, false;
    for _rkjgbrz4h4lb5, _rj7aoc6qawdk3 in (pairs)((_rylxhztgg3csa[12])["Objects"]) do
        if (((_rj7aoc6qawdk3 ~= _r9jzhrbrte6xm) and (not (_rj7aoc6qawdk3)["IsLocalPlayer"])) and (_rj7aoc6qawdk3):IsAlive(
        )) then
            local _romrevvc0kkn3, _rxrd2i178fdoa, _rvb5mim7verjj = (_rylxhztgg3csa[51])(
                _rj7aoc6qawdk3
            );
            if _romrevvc0kkn3 then
                if (not (_r7ewp36r67vew)[_romrevvc0kkn3]) then
                    _rqwiepjxptdur = (_rqwiepjxptdur + (8025 - 8024))
                end;
                (_r7ewp36r67vew)[_romrevvc0kkn3] = ((((_r7ewp36r67vew)[_romrevvc0kkn3] or (14334 - 14334))) + (50988 - 50987));
                if (_romrevvc0kkn3 == _rlq1kgbjt4y5a) then
                    _r9uflvbdprpq0 = true
                end;
                if (((_r3m1sqqmmh350 ~= nil) and (_rxrd2i178fdoa == _r3m1sqqmmh350)) and (_rvb5mim7verjj ~= _rzan2ydzc77an)) then
                    _r2iqwwp314vd4 = true
                end
            end
        end
    end;
    local _rgw6i6hr98kra;
    if (_r3m1sqqmmh350 ~= nil) then
        _rgw6i6hr98kra = (_r9uflvbdprpq0 and ((_r2iqwwp314vd4 or (_r8hb6iyy60kl8 ~= true))))
    else
        _rgw6i6hr98kra = (_r9uflvbdprpq0 and (_rqwiepjxptdur >= (40965 - 40963)))
    end;
    if _rgw6i6hr98kra then
        (_rylxhztgg3csa[47])["active"] = true;
        (_rylxhztgg3csa[47])["untilAt"] = (_rbq3j2jzf2vrb + (38796 - 38496))
    elseif ((_rylxhztgg3csa[47])["active"] and (_rbq3j2jzf2vrb > (_rylxhztgg3csa[47])["untilAt"])) then
        (_rylxhztgg3csa[47])["active"] = false
    end;
    (_rylxhztgg3csa[5])["UNREVENGED_DEBUG"] = {
        ["inMatch"] = _rrusp0ijpg57n, ["active"] = (_rylxhztgg3csa[47])["active"],
        ["myKey"] = ((_rlq1kgbjt4y5a and (tostring)(_rlq1kgbjt4y5a)) or nil),
        ["myEnv"] = ((_r3m1sqqmmh350 and (tostring)(_r3m1sqqmmh350)) or nil),
        ["shared"] = _r9uflvbdprpq0, ["envEnemy"] = _r2iqwwp314vd4, ["distinct"] = _rqwiepjxptdur
    }
end;
_rylxhztgg3csa[53] = function(_rbmlzc6z09up8)
    if ((not (_rylxhztgg3csa[47])["active"]) or (_rbmlzc6z09up8 == nil)) then
        return false
    end;
    local _reshyiua960 = ((_rylxhztgg3csa[1])["rawTeamKey"])(_rbmlzc6z09up8);
    return ((_reshyiua960 ~= nil) and (_reshyiua960 == (_rylxhztgg3csa[47])["myKey"]))
end;
_rylxhztgg3csa[54] = function(_r1nkjkwb4o6j4)
    local _rk69ujjn421et = (_rylxhztgg3csa[47])["myEnv"];
    if (not _rk69ujjn421et) then
        return true
    end;
    local _r7r64pt7hbu1j = (_rylxhztgg3csa[50])(_r1nkjkwb4o6j4);
    return (_r7r64pt7hbu1j == _rk69ujjn421et)
end;
_rylxhztgg3csa[55] = ((RaycastParams)["new"])();
(_rylxhztgg3csa[55])["FilterType"] = ((Enum)["RaycastFilterType"])["Exclude"];
(_rylxhztgg3csa[55])["IgnoreWater"] = true;
_rylxhztgg3csa[56] = {};
_rylxhztgg3csa[57] = function(_rnqtnczvy99vb)
    local _r8stws37uxd20 = {(_rylxhztgg3csa[6])["Character"]};
    local _rx75wbe7axjrk = (workspace):FindFirstChild("ViewModels");
    if _rx75wbe7axjrk then
        ((table)["insert"])(_r8stws37uxd20, _rx75wbe7axjrk)
    end;
    if _rnqtnczvy99vb then
        if ((typeof)(_rnqtnczvy99vb) == "Instance") then
            ((table)["insert"])(_r8stws37uxd20, _rnqtnczvy99vb)
        else
            for _rrl46zbn7v2op, _rp58hv3exgvch in (pairs)(_rnqtnczvy99vb) do
                ((table)["insert"])(_r8stws37uxd20, _rp58hv3exgvch)
            end
        end
    end;
    for _rvhq9tf5yupsp, _r9pl4opxob6ji in (ipairs)(_rylxhztgg3csa[56]) do
        ((table)["insert"])(_r8stws37uxd20, _r9pl4opxob6ji)
    end;
    (_rylxhztgg3csa[55])["FilterDescendantsInstances"] = _r8stws37uxd20
end;
_rylxhztgg3csa[58] = function(_r7axc7jxyf949, _rrjyamaeprw6j, _rp3l5ec2qzxm0)
    (_rylxhztgg3csa[57])(_rrjyamaeprw6j);
    local _rljlams2mxntm = {
        ((_rp3l5ec2qzxm0)["Position"] + ((Vector3)["new"])((49024 - 49024), 1.2, (21411 - 21411))),
        ((_rp3l5ec2qzxm0)["Position"] + ((Vector3)["new"])((6773 - 6773), 0.6, (63480 - 63480))),
        ((_rp3l5ec2qzxm0)["Position"] - ((Vector3)["new"])((64666 + -64666), 0.8, (40509 - 40509))),
        ((_rp3l5ec2qzxm0)["Position"] + ((Vector3)["new"])((43357 - 43357), 1.9, (60599 + -60599)))
    };
    for _rrf85ywqa0auy, _rsiy49mzf5rat in _rljlams2mxntm do
        local _ry1al0dqjzxil = (_rsiy49mzf5rat - _r7axc7jxyf949);
        local _rcaipfvpgky2u = (workspace):Raycast(
            _r7axc7jxyf949, _ry1al0dqjzxil, _rylxhztgg3csa[55]
        );
        if (((not _rcaipfvpgky2u)) or ((((((_rcaipfvpgky2u)["Position"] - _rsiy49mzf5rat)))["Magnitude"] < 3.5))) then
            if ((_rylxhztgg3csa[14])["GetSmokeCloudBetweenPoints"] and (_rylxhztgg3csa[14]):GetSmokeCloudBetweenPoints(
                _r7axc7jxyf949, _rsiy49mzf5rat
            )) then
                continue
            end;
            return true, _rsiy49mzf5rat
        end
    end;
    local _r6ocr9ymppb7u = (workspace):Raycast(
        _r7axc7jxyf949, ((_rp3l5ec2qzxm0)["Position"] - _r7axc7jxyf949), _rylxhztgg3csa[55]
    );
    if _r6ocr9ymppb7u then
        if ((_rylxhztgg3csa[14])["GetSmokeCloudBetweenPoints"] and (_rylxhztgg3csa[14]):GetSmokeCloudBetweenPoints(
            _r7axc7jxyf949, (_rp3l5ec2qzxm0)["Position"]
        )) then
            return false, (_r6ocr9ymppb7u)["Position"]
        end
    end;
    return false, ((_r6ocr9ymppb7u and (_r6ocr9ymppb7u)["Position"]) or (_rp3l5ec2qzxm0)["Position"])
end;
_rylxhztgg3csa[59] = {
    ["heat"] = (2920 + -2920), ["losingFor"] = (56040 - 56040), ["lead"] = (55877 - 55877),
    ["source"] = "none", ["inMatch"] = false, ["resetAt"] = nil, ["matchStart"] = (20295 - 20295),
    ["deaths"] = (53472 - 53472), ["lastElims"] = nil, ["lastKillAt"] = (23744 + -23744),
    ["nextProbe"] = (41258 + -41258), ["myScore"] = (11827 - 11827),
    ["enemyScore"] = (28903 + -28903), ["peak"] = (12969 + -12969), ["target"] = (6757 + -6757)
};
(_rylxhztgg3csa[1])["heat"] = function()
    return (_rylxhztgg3csa[59])["heat"]
end;
_rylxhztgg3csa[60] = function(_rg4art1kcuhx, _rne2j1upg58r9)
    if (_rg4art1kcuhx == nil) then
        return nil
    end;
    for _r9e08ajabjv2, _rxpei0i3ezt78 in (ipairs)(_rne2j1upg58r9) do
        local _rheu01b1jhiq6, _r4zr2z1g6bt9k = (pcall)(
            function()
                return (_rg4art1kcuhx)[_rxpei0i3ezt78]
            end
        );
        if (_rheu01b1jhiq6 and ((type)(_r4zr2z1g6bt9k) == "number")) then
            return _r4zr2z1g6bt9k
        end;
        local _ry534xxu5i9kq, _r82vsnl3lfh67 = (pcall)(
            function()
                return (_rg4art1kcuhx):Get(_rxpei0i3ezt78)
            end
        );
        if (_ry534xxu5i9kq and ((type)(_r82vsnl3lfh67) == "number")) then
            return _r82vsnl3lfh67
        end
    end;
    return nil
end;
_rylxhztgg3csa[61] = function(_rec63w8bneydk)
    if (_rec63w8bneydk == nil) then
        return nil, nil
    end;
    local _rvsu6hu3thq48;
    (pcall)(
        function()
            _rvsu6hu3thq48 = (_rec63w8bneydk)["Scores"]
        end
    );
    if ((type)(_rvsu6hu3thq48) ~= "table") then
        (pcall)(
            function()
                _rvsu6hu3thq48 = (_rec63w8bneydk):Get("Scores")
            end
        )
    end;
    if ((type)(_rvsu6hu3thq48) == "table") then
        local _rvozr58lko6m0, _rtb09ss6bwogq =
            (tonumber)((_rvsu6hu3thq48)[(43801 - 43800)]),
            (tonumber)((_rvsu6hu3thq48)[(19329 - 19327)]);
        if (_rvozr58lko6m0 and _rtb09ss6bwogq) then
            return _rvozr58lko6m0, _rtb09ss6bwogq
        end
    end;
    return nil, nil
end;
_rylxhztgg3csa[62] = function(_rcxzuweidwbhc, _r3vtxgremhho1)
    local _r4nfmecv3z3gd = (_rcxzuweidwbhc and (_rcxzuweidwbhc)["Data"]);
    local _ruoi2kkxqc76k = (_rylxhztgg3csa[60])(
        _r4nfmecv3z3gd, {"Eliminations", "Kills", "Score", "Points", "RoundsWon"}
    );
    local _r4fgy8lq543l4 = (_rylxhztgg3csa[60])(
        _r4nfmecv3z3gd,
        {"EnemyEliminations", "EnemyKills", "EnemyScore", "OpponentScore", "EnemyRoundsWon", "EnemyWins"}
    );
    if (_ruoi2kkxqc76k and _r4fgy8lq543l4) then
        return _ruoi2kkxqc76k, _r4fgy8lq543l4, "duel"
    end;
    local _r5kqamlvoch0m, _rrhdz93vb25gr, _rrjfalm6wrilz, _rqvdmr1we1p2k =
        (26724 + -26724), (50509 - 50509), (13848 - 13848), (48668 - 48668);
    local _r48545nqrnuhz = (rawget)(_rylxhztgg3csa[12], "Objects");
    if ((type)(_r48545nqrnuhz) == "table") then
        for _ri7yvso68jlm2, _rxoe29967m59l in (pairs)(_r48545nqrnuhz) do
            if ((_rxoe29967m59l ~= (_rylxhztgg3csa[11])["LocalFighter"]) and (not (_rxoe29967m59l)["IsLocalPlayer"])) then
                local _rknynu6gxgp5 = ((_rxoe29967m59l)["Data"] or (((_rxoe29967m59l)["Entity"] and ((_rxoe29967m59l)["Entity"])["Data"])));
                local _r751tlqutkxd5 = (_rylxhztgg3csa[60])(
                    _rknynu6gxgp5, {"Eliminations", "Kills", "Score", "Points"}
                );
                if _r751tlqutkxd5 then
                    if (_rylxhztgg3csa[53])(_rxoe29967m59l) then
                        _r5kqamlvoch0m += _r751tlqutkxd5;
                        _rrjfalm6wrilz += (50420 + -50419)
                    else
                        _rrhdz93vb25gr += _r751tlqutkxd5;
                        _rqvdmr1we1p2k += (2870 + -2869)
                    end
                end
            end
        end
    end;
    if (((_rrjfalm6wrilz > (51116 - 51116)) and (_rqvdmr1we1p2k > (57379 - 57379))) and (((_r5kqamlvoch0m > (10274 - 10274)) or (_rrhdz93vb25gr > (64137 - 64137))))) then
        if _ruoi2kkxqc76k then
            _r5kqamlvoch0m += _ruoi2kkxqc76k
        end;
        return _r5kqamlvoch0m, _rrhdz93vb25gr, "teams"
    end;
    local _r44si22dge0, _rne4vhhler6rr = (_rylxhztgg3csa[61])(_r3vtxgremhho1);
    if (_r44si22dge0 and _rne4vhhler6rr) then
        return _r44si22dge0, _rne4vhhler6rr, "scores"
    end;
    if _r3vtxgremhho1 then
        local _rukws6oswzk9 = (_rylxhztgg3csa[60])(
            _r3vtxgremhho1, {"LocalScore", "MyScore", "PlayerScore", "Score"}
        );
        local _rnt96nzuqknr6 = (_rylxhztgg3csa[60])(
            _r3vtxgremhho1, {"EnemyScore", "OpponentScore", "OtherScore"}
        );
        if (_rukws6oswzk9 and _rnt96nzuqknr6) then
            return _rukws6oswzk9, _rnt96nzuqknr6, "match"
        end
    end;
    return nil, nil, "none"
end;
(_rylxhztgg3csa[1])["momentumDeath"] = function(_rwicnrh8vy9ri)
    local _r3w3ppe548lri = _rylxhztgg3csa[59];
    if (not (_r3w3ppe548lri)["inMatch"]) then
        return
    end;
    (_r3w3ppe548lri)["deaths"] += (18165 + -18164);
    (_r3w3ppe548lri)["enemyScore"] = ((math)["max"])(
        (_r3w3ppe548lri)["enemyScore"], (_r3w3ppe548lri)["deaths"]
    );
    (_r3w3ppe548lri)["lead"] = ((_r3w3ppe548lri)["myScore"] - (_r3w3ppe548lri)["enemyScore"]);
    (_r3w3ppe548lri)["lastKillAt"] = ((math)["min"])(
        (_r3w3ppe548lri)["lastKillAt"], (_rwicnrh8vy9ri - (32429 + -32423))
    )
end;
(_rylxhztgg3csa[1])["updateMomentum"] = function(
    _rudasnfpfllqt, _r7q9yig541p2h, _rb5ltky613yed, _robyv6wlp79qu, _r3a8z5ggfm9cy
)
    local _rxcs4aw5tnt6a = _rylxhztgg3csa[59];
    if (not _r3a8z5ggfm9cy) then
        if (_rxcs4aw5tnt6a)["inMatch"] then
            (_rxcs4aw5tnt6a)["inMatch"] = false;
            (_rxcs4aw5tnt6a)["resetAt"] = (_rudasnfpfllqt + 1.5);
            if (_rylxhztgg3csa[1])["sniperDuel"] then
                (((_rylxhztgg3csa[1])["sniperDuel"])["reset"])()
            end
        elseif ((_rxcs4aw5tnt6a)["resetAt"] and (_rudasnfpfllqt >= (_rxcs4aw5tnt6a)["resetAt"])) then
            (_rxcs4aw5tnt6a)["heat"], (_rxcs4aw5tnt6a)["losingFor"], (_rxcs4aw5tnt6a)["lead"], (_rxcs4aw5tnt6a)["deaths"], (_rxcs4aw5tnt6a)["lastElims"] =
                (56014 + -56014), (14630 + -14630), (20368 - 20368), (25313 - 25313), nil;
            (_rxcs4aw5tnt6a)["myScore"], (_rxcs4aw5tnt6a)["enemyScore"], (_rxcs4aw5tnt6a)["peak"], (_rxcs4aw5tnt6a)["target"] =
                (53531 + -53531), (56713 - 56713), (25873 - 25873), (31171 + -31171);
            (_rxcs4aw5tnt6a)["source"], (_rxcs4aw5tnt6a)["resetAt"] = "none", nil;
            if (_rylxhztgg3csa[1])["sniperDuel"] then
                (((_rylxhztgg3csa[1])["sniperDuel"])["reset"])()
            end
        end;
        return
    end;
    if (not (_rxcs4aw5tnt6a)["inMatch"]) then
        (_rxcs4aw5tnt6a)["inMatch"] = true;
        (_rxcs4aw5tnt6a)["matchStart"] = _rudasnfpfllqt;
        (_rxcs4aw5tnt6a)["lastKillAt"] = _rudasnfpfllqt;
        (_rxcs4aw5tnt6a)["nextProbe"] = (51695 + -51695);
        (_rxcs4aw5tnt6a)["deaths"], (_rxcs4aw5tnt6a)["lastElims"], (_rxcs4aw5tnt6a)["heat"], (_rxcs4aw5tnt6a)["losingFor"], (_rxcs4aw5tnt6a)["lead"] =
            (57689 + -57689), nil, (23512 - 23512), (49142 - 49142), (53957 + -53957);
        (_rxcs4aw5tnt6a)["myScore"], (_rxcs4aw5tnt6a)["enemyScore"], (_rxcs4aw5tnt6a)["peak"], (_rxcs4aw5tnt6a)["target"] =
            (56383 - 56383), (13791 - 13791), (7770 + -7770), (33179 - 33179)
    end;
    local _rywojcj45r4z4 = ((_robyv6wlp79qu and (_robyv6wlp79qu)["Data"]) and ((_robyv6wlp79qu)["Data"])["Eliminations"]);
    if ((type)(_rywojcj45r4z4) == "number") then
        if ((_rxcs4aw5tnt6a)["lastElims"] == nil) then
            (_rxcs4aw5tnt6a)["myScore"] = ((math)["max"])(
                (_rxcs4aw5tnt6a)["myScore"], _rywojcj45r4z4
            );
            (_rxcs4aw5tnt6a)["lastKillAt"] = _rudasnfpfllqt
        elseif (_rywojcj45r4z4 > (_rxcs4aw5tnt6a)["lastElims"]) then
            (_rxcs4aw5tnt6a)["myScore"] += ((_rywojcj45r4z4 - (_rxcs4aw5tnt6a)["lastElims"]));
            (_rxcs4aw5tnt6a)["lastKillAt"] = _rudasnfpfllqt
        elseif (_rywojcj45r4z4 < (_rxcs4aw5tnt6a)["lastElims"]) then
            (_rxcs4aw5tnt6a)["myScore"] += _rywojcj45r4z4;
            (_rxcs4aw5tnt6a)["lastKillAt"] = ((math)["min"])(
                (_rxcs4aw5tnt6a)["lastKillAt"], (_rudasnfpfllqt - (28281 - 28277))
            )
        end;
        (_rxcs4aw5tnt6a)["lastElims"] = _rywojcj45r4z4
    end;
    if ((_rxcs4aw5tnt6a)["myScore"] > (_rxcs4aw5tnt6a)["enemyScore"]) then
        (_rxcs4aw5tnt6a)["lead"] = ((_rxcs4aw5tnt6a)["myScore"] - (_rxcs4aw5tnt6a)["enemyScore"])
    end;
    if (_rudasnfpfllqt >= (_rxcs4aw5tnt6a)["nextProbe"]) then
        (_rxcs4aw5tnt6a)["nextProbe"] = (_rudasnfpfllqt + 0.35);
        local _r7n7311eoh9ng, _rq5qppnkl8xt3, _r2j6no2rh5hyx = (_rylxhztgg3csa[62])(
            _robyv6wlp79qu, _rb5ltky613yed
        );
        if (_r7n7311eoh9ng and _rq5qppnkl8xt3) then
            (_rxcs4aw5tnt6a)["myScore"] = ((math)["max"])(
                (_rxcs4aw5tnt6a)["myScore"], ((math)["floor"])((_r7n7311eoh9ng + 0.5))
            );
            (_rxcs4aw5tnt6a)["enemyScore"] = ((math)["max"])(
                (_rxcs4aw5tnt6a)["enemyScore"], ((math)["floor"])((_rq5qppnkl8xt3 + 0.5))
            );
            (_rxcs4aw5tnt6a)["source"] = _r2j6no2rh5hyx
        else
            if ((type)(_rywojcj45r4z4) == "number") then
                (_rxcs4aw5tnt6a)["myScore"] = ((math)["max"])(
                    (_rxcs4aw5tnt6a)["myScore"], _rywojcj45r4z4
                )
            end;
            (_rxcs4aw5tnt6a)["enemyScore"] = ((math)["max"])(
                (_rxcs4aw5tnt6a)["enemyScore"], (_rxcs4aw5tnt6a)["deaths"]
            );
            (_rxcs4aw5tnt6a)["source"] = "kd"
        end;
        (_rxcs4aw5tnt6a)["lead"] = ((_rxcs4aw5tnt6a)["myScore"] - (_rxcs4aw5tnt6a)["enemyScore"])
    end;
    local _rhps9zooatmcs = ((math)["max"])(
        (37022 - 37022), (_rudasnfpfllqt - (_rxcs4aw5tnt6a)["matchStart"])
    );
    local _rmrqyiwpypogm = ((math)["max"])(
        (50799 + -50799), ((_rxcs4aw5tnt6a)["enemyScore"] - (_rxcs4aw5tnt6a)["myScore"])
    );
    if (_rmrqyiwpypogm > (47484 + -47484)) then
        (_rxcs4aw5tnt6a)["losingFor"] += _r7q9yig541p2h
    else
        (_rxcs4aw5tnt6a)["losingFor"] = ((math)["max"])(
            (34290 - 34290), ((_rxcs4aw5tnt6a)["losingFor"] - (_r7q9yig541p2h * 0.5))
        )
    end;
    local _rys5dja596b3c;
    local _rw895s6m55pl4 = ((_rylxhztgg3csa[1])["sniperDuel"] and ((_rylxhztgg3csa[1])["sniperDuel"])["active"]);
    if _rw895s6m55pl4 then
        _rys5dja596b3c = (46137 - 46136);
        (_rxcs4aw5tnt6a)["peak"] = (19130 + -19129)
    elseif (_rmrqyiwpypogm > (49357 - 49357)) then
        _rys5dja596b3c = ((0.30 + (_rmrqyiwpypogm * 0.26)) + (((math)["min"])(
            (_rxcs4aw5tnt6a)["losingFor"], (5118 - 5098)
        ) * 0.006))
    elseif ((_rxcs4aw5tnt6a)["lead"] > (39138 - 39138)) then
        _rys5dja596b3c = (0.24 + ((math)["min"])(0.10, ((_rxcs4aw5tnt6a)["lead"] * 0.025)))
    else
        _rys5dja596b3c = 0.28
    end;
    _rys5dja596b3c = ((math)["max"])(
        _rys5dja596b3c, ((math)["min"])(0.45, (_rhps9zooatmcs * 0.004))
    );
    _rys5dja596b3c = ((math)["max"])(_rys5dja596b3c, ((_rxcs4aw5tnt6a)["peak"] * 0.40));
    if (_rys5dja596b3c > (15639 + -15638)) then
        _rys5dja596b3c = (39666 + -39665)
    end;
    (_rxcs4aw5tnt6a)["target"] = _rys5dja596b3c;
    (_rxcs4aw5tnt6a)["peak"] = ((math)["max"])((_rxcs4aw5tnt6a)["peak"], (_rxcs4aw5tnt6a)["heat"]);
    if ((_rxcs4aw5tnt6a)["heat"] < _rys5dja596b3c) then
        local _rrf80k0tzpxzt = (0.26 + (_rmrqyiwpypogm * 0.10));
        if _rw895s6m55pl4 then
            _rrf80k0tzpxzt = (10380 - 10376)
        end;
        (_rxcs4aw5tnt6a)["heat"] = ((math)["min"])(
            _rys5dja596b3c, ((_rxcs4aw5tnt6a)["heat"] + (_r7q9yig541p2h * _rrf80k0tzpxzt))
        )
    elseif ((_rxcs4aw5tnt6a)["heat"] > _rys5dja596b3c) then
        (_rxcs4aw5tnt6a)["heat"] = ((math)["max"])(
            _rys5dja596b3c, ((_rxcs4aw5tnt6a)["heat"] - (_r7q9yig541p2h * 0.045))
        )
    end;
    if (_rylxhztgg3csa[5])["UNREVENGED_DEBUG"] then
        ((_rylxhztgg3csa[5])["UNREVENGED_DEBUG"])["heat"] = (_rxcs4aw5tnt6a)["heat"];
        ((_rylxhztgg3csa[5])["UNREVENGED_DEBUG"])["heatTarget"] = (_rxcs4aw5tnt6a)["target"];
        ((_rylxhztgg3csa[5])["UNREVENGED_DEBUG"])["lead"] = (_rxcs4aw5tnt6a)["lead"];
        ((_rylxhztgg3csa[5])["UNREVENGED_DEBUG"])["myScore"] = (_rxcs4aw5tnt6a)["myScore"];
        ((_rylxhztgg3csa[5])["UNREVENGED_DEBUG"])["enemyScore"] = (_rxcs4aw5tnt6a)["enemyScore"];
        ((_rylxhztgg3csa[5])["UNREVENGED_DEBUG"])["scoreSource"] = (_rxcs4aw5tnt6a)["source"]
    end
end;
_rylxhztgg3csa[63] = function()
    local _r4rw2je93duq4 = (_rylxhztgg3csa[59])["heat"];
    return (((((_rylxhztgg3csa[28])["REACT_BASE"] + (((math)["random"])() * (_rylxhztgg3csa[28])["REACT_RAND"]))) * (((56021 - 56020) - (0.97 * _r4rw2je93duq4)))) + ((0.012 * ((math)["random"])(
    )) * (((31301 - 31300) - _r4rw2je93duq4))))
end;
_rylxhztgg3csa[64] = {
    ["skill"] = (0.9 + (((math)["random"])() * 0.25)),
    ["wobbleAmp"] = (0.003 + (((math)["random"])() * 0.003)),
    ["p1"] = (((math)["random"])() * 6.28), ["p2"] = (((math)["random"])() * 6.28),
    ["f1"] = (0.9 + (((math)["random"])() * 0.8)), ["f2"] = (1.3 + (((math)["random"])() * 0.9)),
    ["reactUntil"] = (32109 - 32109)
};
_rylxhztgg3csa[65] = (55517 + -55517);
_rylxhztgg3csa[66] = {};
for _rqvqv684jf1u6, _rliw94hlbkgxn in (pairs)(_rylxhztgg3csa[28]) do
    if ((type)(_rliw94hlbkgxn) == "number") then
        (_rylxhztgg3csa[66])[_rqvqv684jf1u6] = _rliw94hlbkgxn
    end
end;
(_rylxhztgg3csa[1])["PERSONA_WOBBLE_BASE"] = (_rylxhztgg3csa[64])["wobbleAmp"];
_rylxhztgg3csa[67] = {"Low", "Normal", "Advanced", "Aggressive"};
_rylxhztgg3csa[68] = {
    ["Low"] = {
        ["tech"] = (60518 - 60518), ["smooth"] = 0.22, ["aimSpeed"] = 0.70, ["cone"] = 1.55,
        ["scan"] = 1.55, ["switch"] = 1.45, ["skill"] = 0.72, ["wobble"] = 2.6,
        ["reactBase"] = 0.22, ["reactRand"] = 0.15, ["slideChance"] = 0.30,
        ["slideCooldown"] = 1.25, ["lose"] = 1.25
    },
    ["Normal"] = {
        ["tech"] = 0.75, ["smooth"] = 0.16, ["aimSpeed"] = 1.00, ["cone"] = 1.00, ["scan"] = 1.00,
        ["switch"] = 1.00, ["skill"] = 1.00, ["wobble"] = 1.0, ["reactBase"] = 0.03,
        ["reactRand"] = 0.07, ["slideChance"] = 1.00, ["slideCooldown"] = 1.00, ["lose"] = 1.00
    },
    ["Advanced"] = {
        ["tech"] = 0.9, ["smooth"] = 0.12, ["aimSpeed"] = 1.55, ["cone"] = 0.62, ["scan"] = 0.62,
        ["switch"] = 0.70, ["skill"] = 1.25, ["wobble"] = 0.35, ["reactBase"] = 0.02,
        ["reactRand"] = 0.04, ["slideChance"] = 1.00, ["slideCooldown"] = 0.70, ["lose"] = 0.85
    },
    ["Aggressive"] = {
        ["tech"] = (47306 + -47305), ["smooth"] = 0.09, ["aimSpeed"] = 2.40, ["cone"] = 0.32,
        ["scan"] = 0.40, ["switch"] = 0.45, ["skill"] = 1.50, ["wobble"] = 0.00,
        ["reactBase"] = 0.00, ["reactRand"] = 0.01, ["slideChance"] = 1.00,
        ["slideCooldown"] = 0.55, ["lose"] = 0.70
    }
};
(_rylxhztgg3csa[5])["UNREVENGED_STYLE_GUIDE"] = ("Low = slower reactions and more mistakes\n" .. ("Normal = standard balanced gameplay\n" .. ("Advanced = faster thinking, stronger aim, stronger pushes\n" .. ("Aggressive = fastest smooth lock, relentless pressure\n" .. "Random = rotates one of the four every 60s"))));
_rylxhztgg3csa[69] = (_rylxhztgg3csa[68])["Normal"];
_rylxhztgg3csa[70] = (17513 + -17513);
_rylxhztgg3csa[71] = function(_rr9r4btvamrvj)
    local _rv0jlpdrdwxze = ((_rylxhztgg3csa[68])[_rr9r4btvamrvj] or (_rylxhztgg3csa[68])["Normal"]);
    (_rylxhztgg3csa[28])["AIM_SPEED"] = ((_rylxhztgg3csa[66])["AIM_SPEED"] * (_rv0jlpdrdwxze)["aimSpeed"]);
    (_rylxhztgg3csa[28])["AIM_CONE_AUTO"] = ((_rylxhztgg3csa[66])["AIM_CONE_AUTO"] * (_rv0jlpdrdwxze)["cone"]);
    (_rylxhztgg3csa[28])["AIM_CONE_AUTO_OFF"] = ((_rylxhztgg3csa[66])["AIM_CONE_AUTO_OFF"] * (_rv0jlpdrdwxze)["cone"]);
    (_rylxhztgg3csa[28])["AIM_CONE_SEMI"] = ((_rylxhztgg3csa[66])["AIM_CONE_SEMI"] * (_rv0jlpdrdwxze)["cone"]);
    (_rylxhztgg3csa[28])["SCAN_INTERVAL"] = ((_rylxhztgg3csa[66])["SCAN_INTERVAL"] * (_rv0jlpdrdwxze)["scan"]);
    (_rylxhztgg3csa[28])["SWITCH_MARGIN"] = ((_rylxhztgg3csa[66])["SWITCH_MARGIN"] * (_rv0jlpdrdwxze)["switch"]);
    (_rylxhztgg3csa[28])["LOSE_TARGET_TIME"] = ((_rylxhztgg3csa[66])["LOSE_TARGET_TIME"] * (_rv0jlpdrdwxze)["lose"]);
    (_rylxhztgg3csa[28])["SLIDE_COOLDOWN"] = ((_rylxhztgg3csa[66])["SLIDE_COOLDOWN"] * (_rv0jlpdrdwxze)["slideCooldown"]);
    (_rylxhztgg3csa[28])["AIM_SMOOTH"] = (_rv0jlpdrdwxze)["smooth"];
    (_rylxhztgg3csa[28])["REACT_BASE"] = (_rv0jlpdrdwxze)["reactBase"];
    (_rylxhztgg3csa[28])["REACT_RAND"] = (_rv0jlpdrdwxze)["reactRand"];
    (_rylxhztgg3csa[64])["skill"] = ((_rv0jlpdrdwxze)["skill"] * ((0.97 + (((math)["random"])() * 0.06))));
    (_rylxhztgg3csa[64])["wobbleAmp"] = ((_rylxhztgg3csa[1])["PERSONA_WOBBLE_BASE"] * (_rv0jlpdrdwxze)["wobble"]);
    _rylxhztgg3csa[69] = _rv0jlpdrdwxze;
    (_rylxhztgg3csa[5])["UNREVENGED_PROFILE"] = _rr9r4btvamrvj;
    _rylxhztgg3csa[65] = (33003 + -33003)
end;
_rylxhztgg3csa[72] = function()
    return (_rylxhztgg3csa[67])[((math)["random"])((22219 - 22218), (#_rylxhztgg3csa[67]))]
end;
_rylxhztgg3csa[73] = function(_rfqotm1x58qom)
    _rfqotm1x58qom = (tostring)((_rfqotm1x58qom or ""));
    if ((_rfqotm1x58qom ~= "Random") and (not (_rylxhztgg3csa[68])[_rfqotm1x58qom])) then
        return false, "unknown style"
    end;
    (_rylxhztgg3csa[5])["UNREVENGED_MODE"] = _rfqotm1x58qom;
    if (_rfqotm1x58qom == "Random") then
        (_rylxhztgg3csa[71])((_rylxhztgg3csa[72])());
        _rylxhztgg3csa[70] = ((tick)() + (31794 + -31734))
    else
        (_rylxhztgg3csa[71])(_rfqotm1x58qom)
    end;
    return true
end;
(_rylxhztgg3csa[5])["UNREVENGED_SET_MODE"] = _rylxhztgg3csa[73];
(_rylxhztgg3csa[5])["UNREVENGED_GET_MODE"] = function()
    return
        ((_rylxhztgg3csa[5])["UNREVENGED_MODE"] or "Normal"),
        ((_rylxhztgg3csa[5])["UNREVENGED_PROFILE"] or "Normal")
end;
if (not (_rylxhztgg3csa[73])(((_rylxhztgg3csa[5])["UNREVENGED_MODE"] or "Normal"))) then
    (_rylxhztgg3csa[5])["UNREVENGED_MODE"] = "Normal";
    (_rylxhztgg3csa[73])("Normal")
end;
_rylxhztgg3csa[74] = nil;
_rylxhztgg3csa[75] = nil;
_rylxhztgg3csa[76] = (28258 - 28258);
_rylxhztgg3csa[77] = (14733 + -14733);
_rylxhztgg3csa[78] = {};
_rylxhztgg3csa[79] = function(_rafbpcio2m7sa)
    if _rafbpcio2m7sa then
        (_rylxhztgg3csa[78])[_rafbpcio2m7sa] = ((tick)() + (_rylxhztgg3csa[28])["BLACKLIST_TIME"])
    end;
    _rylxhztgg3csa[74] = nil;
    (_rylxhztgg3csa[1])["rangeBiasSmooth"] = (7054 - 7054)
end;
_rylxhztgg3csa[80] = function(_rhp76aojj4vy3, _rcuyhj2o04uxb, _roskc6376e5o7)
    local _rmevmx21v4ms6, _r3v9v24cfvimj = (pcall)((_rhp76aojj4vy3)["GetHealth"], _rhp76aojj4vy3);
    _r3v9v24cfvimj = ((_rmevmx21v4ms6 and _r3v9v24cfvimj) or (37184 - 37084));
    local _rfqmkcfwnuotz = (0.55 + (0.45 * ((math)["clamp"])(
        (_r3v9v24cfvimj / (25271 - 25171)), (25847 + -25847), (64972 - 64971)
    )));
    local _rl7p1afdfq4bt;
    if _roskc6376e5o7 then
        _rl7p1afdfq4bt = (_rcuyhj2o04uxb * 0.7);
        if (((tick)() < _rylxhztgg3csa[76]) and (_rcuyhj2o04uxb < (50075 - 50025))) then
            _rl7p1afdfq4bt = (_rcuyhj2o04uxb * 0.25)
        end
    else
        _rl7p1afdfq4bt = (_rcuyhj2o04uxb * 2.5)
    end;
    _rl7p1afdfq4bt = (_rl7p1afdfq4bt * _rfqmkcfwnuotz);
    local _ranm2nr7wvl93 = (_rylxhztgg3csa[1])["sniperDuel"];
    if (_ranm2nr7wvl93 and (_ranm2nr7wvl93)["active"]) then
        local _rd4o49isf05xz = (_rhp76aojj4vy3)["EquippedItem"];
        if ((_ranm2nr7wvl93)["isSniperItem"])(_rd4o49isf05xz) then
            _rl7p1afdfq4bt = (_rl7p1afdfq4bt * 0.35)
        end;
        local _rg2u3rarsxae5 = ((_ranm2nr7wvl93)["perEnemy"])[_rhp76aojj4vy3];
        if ((_rg2u3rarsxae5 and (_rg2u3rarsxae5)["last"]) and (((tick)() - (_rg2u3rarsxae5)["last"]) < (19953 - 19943))) then
            _rl7p1afdfq4bt = (_rl7p1afdfq4bt * 0.75)
        end
    end;
    return _rl7p1afdfq4bt
end;
(_rylxhztgg3csa[1])["scanTargets"] = function()
    local _rtpq09x4nk2ds = (_rylxhztgg3csa[11])["LocalFighter"];
    local _r4f58tpq4x5d2 = (((workspace)["CurrentCamera"])["CFrame"])["Position"];
    local _r4r7dbktxdfdn, _rde873b7t5gx2;
    local _r2izqh6rf4de6 = (tick)();
    local _rfy5rp64vt36k = (_r2izqh6rf4de6 >= _rylxhztgg3csa[76]);
    (_rylxhztgg3csa[52])(_r2izqh6rf4de6);
    if (not (_rylxhztgg3csa[47])["inMatch"]) then
        return nil
    end;
    for _rtti4x22n13s4, _r1elt7o8yz0n9 in (pairs)((_rylxhztgg3csa[12])["Objects"]) do
        if (((((_r1elt7o8yz0n9 ~= _rtpq09x4nk2ds) and (not (_r1elt7o8yz0n9)["IsLocalPlayer"])) and (_r1elt7o8yz0n9):IsAlive(
        )) and (not (_rylxhztgg3csa[53])(_r1elt7o8yz0n9))) and (_rylxhztgg3csa[54])(_r1elt7o8yz0n9)) then
            local _r23eqn67ezt9k, _ra55u3mrw5m2l = (_rylxhztgg3csa[43])(_r1elt7o8yz0n9);
            if (_r23eqn67ezt9k and (not (_rylxhztgg3csa[45])(_r1elt7o8yz0n9))) then
                local _rf88lmefnoev2 = false;
                if ((_r1elt7o8yz0n9)["Entity"] and ((_r1elt7o8yz0n9)["Entity"])["Get"]) then
                    local _rcv1s2qzgvnw7, _rvfiddqtz5db0 = (pcall)(
                        ((_r1elt7o8yz0n9)["Entity"])["Get"], (_r1elt7o8yz0n9)["Entity"],
                        "IsInvincible"
                    );
                    _rf88lmefnoev2 = (_rcv1s2qzgvnw7 and (_rvfiddqtz5db0 == true))
                end;
                local _ruc3mpqy7vw0t = false;
                if ((_r1elt7o8yz0n9)["Entity"] and ((_r1elt7o8yz0n9)["Entity"])["Humanoid"]) then
                    _ruc3mpqy7vw0t = ((((_r1elt7o8yz0n9)["Entity"])["Humanoid"])["Health"] <= (17590 - 17590))
                end;
                if (not _ruc3mpqy7vw0t) then
                    local _r3941rr6rptj, _rdhxjcrutur4c = (pcall)(
                        (_r1elt7o8yz0n9)["GetHealth"], _r1elt7o8yz0n9
                    );
                    _ruc3mpqy7vw0t = ((_r3941rr6rptj and (_rdhxjcrutur4c ~= nil)) and (_rdhxjcrutur4c <= (8287 + -8287)))
                end;
                if ((not _rf88lmefnoev2) and (not _ruc3mpqy7vw0t)) then
                    local _ru4lgbzbrmnu6 = ((((_r23eqn67ezt9k)["Position"] - _r4f58tpq4x5d2)))["Magnitude"];
                    if (_ru4lgbzbrmnu6 <= _rylxhztgg3csa[48]) then
                        local _rof5wq9hwym44, _rkb0lq602l3g = (_rylxhztgg3csa[58])(
                            _r4f58tpq4x5d2, _ra55u3mrw5m2l, _r23eqn67ezt9k
                        );
                        local _r6y8aa2ffcr6q = ((_rfy5rp64vt36k and (_rylxhztgg3csa[78])[_r1elt7o8yz0n9]) and (_r2izqh6rf4de6 < (_rylxhztgg3csa[78])[_r1elt7o8yz0n9]));
                        if (not ((_r6y8aa2ffcr6q and (not _rof5wq9hwym44)))) then
                            local _r29qfvwqnmo3g = (_rylxhztgg3csa[80])(
                                _r1elt7o8yz0n9, _ru4lgbzbrmnu6, _rof5wq9hwym44
                            );
                            if ((not _rde873b7t5gx2) or (_r29qfvwqnmo3g < _rde873b7t5gx2)) then
                                _r4r7dbktxdfdn = {
                                    ["fighter"] = _r1elt7o8yz0n9, ["root"] = _r23eqn67ezt9k,
                                    ["model"] = _ra55u3mrw5m2l, ["dist"] = _ru4lgbzbrmnu6,
                                    ["visible"] = _rof5wq9hwym44, ["aimPt"] = _rkb0lq602l3g,
                                    ["adsRoll"] = (((math)["random"])() < ((0.45 + (0.45 * (_rylxhztgg3csa[59])["heat"])))),
                                    ["lastSeen"] = ((_rof5wq9hwym44 and (tick)()) or (40422 + -40422)),
                                    ["lastKnown"] = (_r23eqn67ezt9k)["Position"]
                                };
                                _rde873b7t5gx2 = _r29qfvwqnmo3g
                            end
                        end
                    end
                end
            end
        end
    end;
    if (_rylxhztgg3csa[5])["UNREVENGED_DEBUG"] then
        ((_rylxhztgg3csa[5])["UNREVENGED_DEBUG"])["scanAt"] = _r2izqh6rf4de6;
        ((_rylxhztgg3csa[5])["UNREVENGED_DEBUG"])["best"] = ((_r4r7dbktxdfdn and ((_r4r7dbktxdfdn)["model"])["Name"]) or nil)
    end;
    return _r4r7dbktxdfdn
end;
(_rylxhztgg3csa[1])["updateTarget"] = function()
    local _rg1x3mdwa3cvp = (tick)();
    if ((_rylxhztgg3csa[1])["rage"] and ((_rylxhztgg3csa[1])["rage"])["active"]) then
        _rylxhztgg3csa[74] = (((_rylxhztgg3csa[1])["rage"])["selectTarget"])(
            _rg1x3mdwa3cvp, _rylxhztgg3csa[74]
        );
        return
    end;
    (_rylxhztgg3csa[52])(_rg1x3mdwa3cvp);
    if (not (_rylxhztgg3csa[47])["inMatch"]) then
        _rylxhztgg3csa[74] = nil;
        if (_rylxhztgg3csa[5])["UNREVENGED_DEBUG"] then
            ((_rylxhztgg3csa[5])["UNREVENGED_DEBUG"])["early"] = "notInMatch"
        end;
        return
    end;
    if (_rylxhztgg3csa[74] and ((((_rylxhztgg3csa[53])((_rylxhztgg3csa[74])["fighter"]) or (not (_rylxhztgg3csa[54])(
        (_rylxhztgg3csa[74])["fighter"]
    ))) or (_rylxhztgg3csa[45])((_rylxhztgg3csa[74])["fighter"])))) then
        (_rylxhztgg3csa[79])((_rylxhztgg3csa[74])["fighter"])
    end;
    if _rylxhztgg3csa[74] then
        local _ral083o39llx1 = _rylxhztgg3csa[74];
        local _rg7soq7btp8tf = false;
        local _rwx5myv3vqb7i, _r3ax1qnkp37as = (pcall)(
            ((_ral083o39llx1)["fighter"])["GetHealth"], (_ral083o39llx1)["fighter"]
        );
        _rg7soq7btp8tf = (((((not ((_ral083o39llx1)["fighter"]):IsAlive())) or ((not ((_ral083o39llx1)["root"])["Parent"]))) or (((_rwx5myv3vqb7i and (_r3ax1qnkp37as ~= nil)) and (_r3ax1qnkp37as <= (58214 - 58214))))) or (((((_ral083o39llx1)["fighter"])["Entity"] and (((_ral083o39llx1)["fighter"])["Entity"])["Humanoid"]) and (((((_ral083o39llx1)["fighter"])["Entity"])["Humanoid"])["Health"] <= (32842 + -32842)))));
        if _rg7soq7btp8tf then
            _rylxhztgg3csa[74] = nil;
            _rylxhztgg3csa[77] = (64690 - 64690)
        else
            local _radhz32pz0e02 = (((workspace)["CurrentCamera"])["CFrame"])["Position"];
            (_ral083o39llx1)["dist"] = (((((_ral083o39llx1)["root"])["Position"] - _radhz32pz0e02)))["Magnitude"];
            if ((_ral083o39llx1)["dist"] > _rylxhztgg3csa[48]) then
                _rylxhztgg3csa[74] = nil;
                _rylxhztgg3csa[77] = (64841 + -64841)
            else
                local _rxlkyvbhqg5nk = (_ral083o39llx1)["visible"];
                local _rnws85vfefeer, _r1247gh1mgd1y = (_rylxhztgg3csa[58])(
                    _radhz32pz0e02, (_ral083o39llx1)["model"], (_ral083o39llx1)["root"]
                );
                (_ral083o39llx1)["visible"] = _rnws85vfefeer;
                (_ral083o39llx1)["aimPt"] = _r1247gh1mgd1y;
                if (_ral083o39llx1)["visible"] then
                    if (not _rxlkyvbhqg5nk) then
                        (_rylxhztgg3csa[64])["reactUntil"] = (_rg1x3mdwa3cvp + (_rylxhztgg3csa[63])(
                        ))
                    end;
                    (_ral083o39llx1)["lastSeen"] = _rg1x3mdwa3cvp;
                    (_ral083o39llx1)["lastKnown"] = ((_ral083o39llx1)["root"])["Position"]
                end;
                if ((_rg1x3mdwa3cvp - (_ral083o39llx1)["lastSeen"]) > (_rylxhztgg3csa[28])["LOSE_TARGET_TIME"]) then
                    (_rylxhztgg3csa[79])((_ral083o39llx1)["fighter"])
                end
            end
        end
    end;
    if (_rg1x3mdwa3cvp < _rylxhztgg3csa[77]) then
        return
    end;
    local _runcxjiplehno = (_rylxhztgg3csa[1])["sniperDuel"];
    _rylxhztgg3csa[77] = (_rg1x3mdwa3cvp + (((((_runcxjiplehno and (_runcxjiplehno)["active"])) and ((math)["min"])(
        (_rylxhztgg3csa[28])["SCAN_INTERVAL"], 0.08
    )) or (_rylxhztgg3csa[28])["SCAN_INTERVAL"])));
    local _req8h3kl05iis = ((_rylxhztgg3csa[1])["scanTargets"])();
    if (not _req8h3kl05iis) then
        _rylxhztgg3csa[74] = nil;
        return
    end;
    if (not _rylxhztgg3csa[74]) then
        _rylxhztgg3csa[74] = _req8h3kl05iis;
        if (_req8h3kl05iis)["visible"] then
            (_rylxhztgg3csa[64])["reactUntil"] = (_rg1x3mdwa3cvp + (_rylxhztgg3csa[63])())
        end;
        return
    end;
    local _rmhn8t5xy0l67 = (_rylxhztgg3csa[80])(
        (_rylxhztgg3csa[74])["fighter"], (_rylxhztgg3csa[74])["dist"],
        (_rylxhztgg3csa[74])["visible"]
    );
    local _r64or46alrb29 = (_rylxhztgg3csa[80])(
        (_req8h3kl05iis)["fighter"], (_req8h3kl05iis)["dist"], (_req8h3kl05iis)["visible"]
    );
    if ((((_req8h3kl05iis)["visible"] and (not (_rylxhztgg3csa[74])["visible"]))) or (_r64or46alrb29 < (_rmhn8t5xy0l67 * (_rylxhztgg3csa[28])["SWITCH_MARGIN"]))) then
        _rylxhztgg3csa[74] = _req8h3kl05iis;
        if (_rylxhztgg3csa[74])["visible"] then
            (_rylxhztgg3csa[64])["reactUntil"] = (_rg1x3mdwa3cvp + (_rylxhztgg3csa[63])())
        end
    end
end;
(_rylxhztgg3csa[1])["noteDamage"] = function(
    _roj0oly9e8jnj, _r5upsp5wl93op, _rryvpaigcd1pn, _rjv3pdlbb14xs, _rsan1dji2pyxh
)
    if (not _rjv3pdlbb14xs) then
        return
    end;
    local _rzib65qekct48 = (_rjv3pdlbb14xs)["Health"];
    local _r3nxhb0z4ktrk = ((_rylxhztgg3csa[75] and ((_rylxhztgg3csa[75] - _rzib65qekct48))) or (50633 + -50633));
    if (_r3nxhb0z4ktrk > (60691 + -60690)) then
        _rylxhztgg3csa[76] = (_roj0oly9e8jnj + 2.5);
        _rylxhztgg3csa[77] = (56575 - 56575);
        ((_rylxhztgg3csa[1])["pro"])["hurtAt"] = _roj0oly9e8jnj;
        if ((_rylxhztgg3csa[1])["sniperDuel"] and ((_rylxhztgg3csa[1])["sniperDuel"])["onDamage"]) then
            local _rrsg63v4i027d, _rp6vwhqmkwmy4 = (pcall)(
                (_r5upsp5wl93op)["GetMaxHealth"], _r5upsp5wl93op
            );
            (pcall)(
                ((_rylxhztgg3csa[1])["sniperDuel"])["onDamage"], _roj0oly9e8jnj, _r3nxhb0z4ktrk,
                _rylxhztgg3csa[75], _rzib65qekct48,
                ((_rrsg63v4i027d and _rp6vwhqmkwmy4) or (8460 + -8360)), _rryvpaigcd1pn,
                _r5upsp5wl93op
            )
        end
    end;
    if _rsan1dji2pyxh then
        _rylxhztgg3csa[75] = _rzib65qekct48
    elseif (_r5upsp5wl93op and (not (_r5upsp5wl93op):IsAlive())) then
        _rylxhztgg3csa[75] = nil
    end
end;
do
    local _rvie5ddbwfppa = {nil, nil, (33233 + -33233)};
    _rylxhztgg3csa[81] = _rvie5ddbwfppa[1];
    _rylxhztgg3csa[82] = _rvie5ddbwfppa[2];
    _rylxhztgg3csa[83] = _rvie5ddbwfppa[3]
end;
(_rylxhztgg3csa[1])["updateHotZone"] = function(_r13xic7hfbw5a, _rz4rqc7fzukkp)
    if (_r13xic7hfbw5a < _rylxhztgg3csa[83]) then
        return
    end;
    _rylxhztgg3csa[83] = (_r13xic7hfbw5a + (21781 - 21779));
    local _r78pd6k9eaukj = {};
    _rylxhztgg3csa[82] = nil;
    (_rylxhztgg3csa[52])(_r13xic7hfbw5a);
    if (not (_rylxhztgg3csa[47])["inMatch"]) then
        _rylxhztgg3csa[81] = nil;
        return
    end;
    for _rtxittq13fbdh, _rh2c2nsb2suhq in (pairs)((_rylxhztgg3csa[12])["Objects"]) do
        if ((((not (_rh2c2nsb2suhq)["IsLocalPlayer"]) and (_rh2c2nsb2suhq):IsAlive()) and (not (_rylxhztgg3csa[53])(
            _rh2c2nsb2suhq
        ))) and (_rylxhztgg3csa[54])(_rh2c2nsb2suhq)) then
            local _ru1jbegp4vugj = (_rylxhztgg3csa[43])(_rh2c2nsb2suhq);
            if (_ru1jbegp4vugj and (not (_rylxhztgg3csa[45])(_rh2c2nsb2suhq))) then
                local _r5ou0ewdxt3mx = ((((_ru1jbegp4vugj)["Position"] - _rz4rqc7fzukkp)))["Magnitude"];
                if (_r5ou0ewdxt3mx <= _rylxhztgg3csa[48]) then
                    ((table)["insert"])(_r78pd6k9eaukj, (_ru1jbegp4vugj)["Position"]);
                    if ((not _rylxhztgg3csa[82]) or (_r5ou0ewdxt3mx < (_rylxhztgg3csa[82])["dist"])) then
                        _rylxhztgg3csa[82] = {
                            ["pos"] = (_ru1jbegp4vugj)["Position"], ["dist"] = _r5ou0ewdxt3mx
                        }
                    end
                end
            end
        end
    end;
    local _rserybun9skrv, _r74uiu88ibijb = nil, (54319 + -54319);
    for _rud9j39rfsxbk, _rit7j9zhoe83k in _r78pd6k9eaukj do
        local _rjwj3c37kfs63 = (37272 - 37272);
        for _r3ev8oeo2lbn1, _rqzgrggcrvtov in _r78pd6k9eaukj do
            if ((((_rit7j9zhoe83k - _rqzgrggcrvtov)))["Magnitude"] < (15543 + -15483)) then
                _rjwj3c37kfs63 += (61155 - 61154)
            end
        end;
        if (_rjwj3c37kfs63 > _r74uiu88ibijb) then
            _rserybun9skrv, _r74uiu88ibijb = _rit7j9zhoe83k, _rjwj3c37kfs63
        end
    end;
    _rylxhztgg3csa[81] = ((((_r74uiu88ibijb >= (13903 - 13900))) and _rserybun9skrv) or nil)
end;
do
    local _rzbl9tfc1efio = {{}, (14133 + -14133)};
    _rylxhztgg3csa[84] = _rzbl9tfc1efio[1];
    _rylxhztgg3csa[85] = _rzbl9tfc1efio[2]
end;
(_rylxhztgg3csa[1])["updatePickups"] = function(_rlm0m02nvkvc5)
    if (_rlm0m02nvkvc5 < _rylxhztgg3csa[85]) then
        return
    end;
    _rylxhztgg3csa[85] = (_rlm0m02nvkvc5 + (22629 - 22628));
    _rylxhztgg3csa[84] = {};
    for _rahxtsgqp7iks, _rj3rckb04t6o in (workspace):GetChildren() do
        if ((((_rj3rckb04t6o)["Name"] == "_drop") and (_rj3rckb04t6o):IsA("BasePart")) and (_rj3rckb04t6o)["Parent"]) then
            local _rm4fof5y23j1w;
            for _r97lfyp3erusg, _r2konidb76j25 in (_rj3rckb04t6o):GetChildren() do
                if (_r2konidb76j25):IsA("Model") then
                    if (((_r2konidb76j25)["Name"]):sub((64598 - 64597), (57767 + -57761)) == "Health") then
                        _rm4fof5y23j1w = "health"
                    elseif (((_r2konidb76j25)["Name"]):sub((31539 - 31538), (13094 + -13090)) == "Ammo") then
                        _rm4fof5y23j1w = "ammo"
                    end
                end
            end;
            if _rm4fof5y23j1w then
                ((table)["insert"])(
                    _rylxhztgg3csa[84], {["part"] = _rj3rckb04t6o, ["kind"] = _rm4fof5y23j1w}
                )
            end
        end
    end
end;
_rylxhztgg3csa[86] = {};
_rylxhztgg3csa[87] = {};
_rylxhztgg3csa[88] = {};
_rylxhztgg3csa[89] = {};
_rylxhztgg3csa[90] = {};
_rylxhztgg3csa[91] = (38928 + -38928);
_rylxhztgg3csa[92] = (52871 + -52871);
_rylxhztgg3csa[93] = "";
_rylxhztgg3csa[94] = (15603 + -15463);
_rylxhztgg3csa[95] = (49700 - 49676);
(_rylxhztgg3csa[1])["FIRE_RADIUS"] = ((_rylxhztgg3csa[23])("Molotov", "FireRadius") or (57170 - 57154));
_rylxhztgg3csa[96] = {
    ["mine"] = {
        ["severity"] = "high", ["margin"] = (31584 - 31571),
        ["stat"] = {"Subspace Tripmine", "ExplosionRadius"}, ["fallback"] = (42538 + -42526)
    },
    ["satchel"] = {
        ["severity"] = "high", ["margin"] = (52693 + -52680),
        ["stat"] = {"Satchel", "ExplosionRadius"}, ["fallback"] = (7067 - 7055)
    },
    ["vortex"] = {
        ["severity"] = "high", ["margin"] = (47624 + -47612),
        ["stat"] = {"Distortion", "VortexRadius"}, ["fallback"] = (11448 + -11436)
    },
    ["grenade"] = {
        ["severity"] = "high", ["margin"] = (15576 + -15570),
        ["stat"] = {"Grenade", "ExplosionRadius"}, ["fallback"] = (665 - 649)
    },
    ["molotovProj"] = {
        ["severity"] = "high", ["margin"] = (61181 - 61175), ["stat"] = {"Molotov", "FireRadius"},
        ["fallback"] = (60647 + -60631)
    },
    ["rocket"] = {
        ["severity"] = "high", ["margin"] = (26571 + -26565), ["stat"] = {"RPG", "ExplosionRadius"},
        ["fallback"] = (56155 + -56141)
    },
    ["elixir"] = {
        ["severity"] = "high", ["margin"] = (16708 - 16702), ["stat"] = {"Elixir", "SplashRadius"},
        ["fallback"] = (62900 + -62884)
    },
    ["flash"] = {["severity"] = "high", ["margin"] = (49451 - 49446), ["fallback"] = (43822 - 43808)},
    ["fire"] = {["severity"] = "low", ["margin"] = (3535 - 3531), ["fallback"] = (23419 + -23403)},
    ["generic"] = {
        ["severity"] = "high", ["margin"] = (42406 - 42400), ["fallback"] = (27367 + -27355)
    }
};
for _r5qh9y576adzj, _rveiosjxs38ss in (pairs)(_rylxhztgg3csa[96]) do
    if (_rveiosjxs38ss)["stat"] then
        local _rdyvuub5khdlh = {};
        _rdyvuub5khdlh[1] = (_rylxhztgg3csa[23])(
            ((_rveiosjxs38ss)["stat"])[(883 - 882)], ((_rveiosjxs38ss)["stat"])[(18009 + -18007)]
        );
        (_rveiosjxs38ss)["radius"] = (((((type)(_rdyvuub5khdlh[1]) == "number")) and _rdyvuub5khdlh[1]) or (_rveiosjxs38ss)["fallback"])
    else
        (_rveiosjxs38ss)["radius"] = (_rveiosjxs38ss)["fallback"]
    end
end;
_rylxhztgg3csa[97] = ((RaycastParams)["new"])();
(_rylxhztgg3csa[97])["FilterType"] = ((Enum)["RaycastFilterType"])["Exclude"];
(_rylxhztgg3csa[97])["IgnoreWater"] = true;
(_rylxhztgg3csa[1])["hazardAllowed"] = function(_rdkk4hvqr4rr0)
    local _r51c3c34kbfuy = (_rdkk4hvqr4rr0)["Parent"];
    while (_r51c3c34kbfuy and (_r51c3c34kbfuy ~= workspace)) do
        if ((_r51c3c34kbfuy):IsA("Model") and (_r51c3c34kbfuy):FindFirstChildOfClass("Humanoid")) then
            return false
        end;
        local _rodlefs9w5q5x = (_r51c3c34kbfuy)["Name"];
        if ((((_rodlefs9w5q5x == "ViewModels") or (_rodlefs9w5q5x == "Camera")) or (_rodlefs9w5q5x == "HurtEffect")) or (_rodlefs9w5q5x == "LooseWeaponDisplay")) then
            return false
        end;
        _r51c3c34kbfuy = (_r51c3c34kbfuy)["Parent"]
    end;
    return true
end;
(_rylxhztgg3csa[1])["THROWN_SKIP"] = {
    ["Jump Pad"] = true, ["Trowel"] = true, ["War Horn"] = true, ["Medkit"] = true
};
(_rylxhztgg3csa[1])["classifyTop"] = function(_rkwrea6tegqzy)
    if (not (((_rkwrea6tegqzy):IsA("BasePart") or (_rkwrea6tegqzy):IsA("Model")))) then
        return nil
    end;
    local _ragf31gc7azaz = (_rkwrea6tegqzy)["Name"];
    local _rwgo2ncbqr4l1 = (_ragf31gc7azaz):lower();
    if (_rwgo2ncbqr4l1):find("molotovanchor") then
        return "firezone"
    end;
    if (_rwgo2ncbqr4l1):find("tripmine") then
        return "mine"
    end;
    if (_rwgo2ncbqr4l1):find("satchel") then
        return "satchel"
    end;
    if (_rwgo2ncbqr4l1):find("vortex") then
        return "vortex"
    end;
    if ((_ragf31gc7azaz):sub((38354 - 38353), (8381 - 8370)) == "Throwable -") then
        local _r6vz2jjherm5w = (_ragf31gc7azaz):sub((26909 + -26896));
        if ((_rylxhztgg3csa[1])["THROWN_SKIP"])[_r6vz2jjherm5w] then
            return nil
        end;
        if (_r6vz2jjherm5w == "Grenade") then
            return "grenade"
        end;
        if (_r6vz2jjherm5w == "Molotov") then
            return "molotovProj"
        end;
        if (_r6vz2jjherm5w == "Elixir") then
            return "elixir"
        end;
        if (_r6vz2jjherm5w == "Flashbang") then
            return "flash"
        end;
        if (_r6vz2jjherm5w == "Smoke Grenade") then
            return "smoke"
        end;
        return "generic"
    end;
    if ((((_ragf31gc7azaz == "RPG") or (_rwgo2ncbqr4l1):find("rocket")) or (_rwgo2ncbqr4l1):find(
        "distort"
    )) or (_rwgo2ncbqr4l1):find("projectile")) then
        return "rocket"
    end;
    return nil
end;
(_rylxhztgg3csa[1])["classifyNested"] = function(_r1bwdqnpntbrn)
    if (not (((_r1bwdqnpntbrn):IsA("BasePart") or (_r1bwdqnpntbrn):IsA("Model")))) then
        return nil
    end;
    local _rmmkmiqcb8o4 = ((_r1bwdqnpntbrn)["Name"]):lower();
    if (_rmmkmiqcb8o4):find("molotovhitbox") then
        return nil
    end;
    if ((((_rmmkmiqcb8o4):find("molotov") or (_rmmkmiqcb8o4):find("fire")) or (_rmmkmiqcb8o4):find(
        "flame"
    )) or (_rmmkmiqcb8o4):find("burn")) then
        return "firezone"
    end;
    if (_rmmkmiqcb8o4):find("tripmine") then
        return "mine"
    end;
    if (_rmmkmiqcb8o4):find("satchel") then
        return "satchel"
    end;
    if (_rmmkmiqcb8o4):find("vortex") then
        return "vortex"
    end;
    return nil
end;
_rylxhztgg3csa[98] = function(_r52gvhqnyaame)
    if (_r52gvhqnyaame):IsA("BasePart") then
        return (_r52gvhqnyaame)["Position"]
    end;
    local _rbrecuvfh5ugb, _r8io7i2d3t3c2 = (pcall)(
        (_r52gvhqnyaame)["GetBoundingBox"], _r52gvhqnyaame
    );
    if (_rbrecuvfh5ugb and _r8io7i2d3t3c2) then
        return (_r8io7i2d3t3c2)["Position"]
    end;
    local _ri7bxx649s2on = ((_r52gvhqnyaame)["PrimaryPart"] or (_r52gvhqnyaame):FindFirstChildWhichIsA(
        "BasePart", true
    ));
    return ((_ri7bxx649s2on and (_ri7bxx649s2on)["Position"]) or nil)
end;
(_rylxhztgg3csa[1])["predictLanding"] = function(_ranz4398kafm4, _rmu6u6z3v1gas, _rinqvhwwdq67e)
    if (_rinqvhwwdq67e <= (3587 + -3587)) then
        _rinqvhwwdq67e = (38320 - 38319)
    end;
    local _rev6cwpe3ay2x = (workspace):Raycast(
        _ranz4398kafm4, ((Vector3)["new"])((49481 - 49481), (-(9650 - 9430)), (18307 - 18307)),
        _rylxhztgg3csa[97]
    );
    if (not _rev6cwpe3ay2x) then
        return nil
    end;
    local _rcpsx6jdxni4u = ((_rev6cwpe3ay2x)["Position"])["Y"];
    local _r9xx4aiwlp0wn = ((math)["max"])(((_ranz4398kafm4)["Y"] - _rcpsx6jdxni4u), (9876 + -9876));
    local _rjxb386q5m8g = (_rmu6u6z3v1gas)["Y"];
    local _rnyr6h8j9e90p = ((_rjxb386q5m8g * _rjxb386q5m8g) + (((43637 - 43635) * _rinqvhwwdq67e) * _r9xx4aiwlp0wn));
    local _ra9n4g655lbbi;
    if (_rnyr6h8j9e90p > (56418 + -56418)) then
        _ra9n4g655lbbi = (((_rjxb386q5m8g + ((math)["sqrt"])(_rnyr6h8j9e90p))) / _rinqvhwwdq67e)
    else
        _ra9n4g655lbbi = 0.1
    end;
    _ra9n4g655lbbi = ((math)["clamp"])(_ra9n4g655lbbi, (12474 - 12474), (18817 - 18812));
    local _r1aibmuatxp1a = (_rmu6u6z3v1gas * _rylxhztgg3csa[41]);
    local _rtiwzp3gdt1yv = ((Vector3)["new"])(
        ((_ranz4398kafm4)["X"] + ((_r1aibmuatxp1a)["X"] * _ra9n4g655lbbi)), _rcpsx6jdxni4u,
        ((_ranz4398kafm4)["Z"] + ((_r1aibmuatxp1a)["Z"] * _ra9n4g655lbbi))
    );
    local _r99xfm7uu3vw7 = (workspace):Raycast(
        (_rtiwzp3gdt1yv + ((Vector3)["new"])((49220 - 49220), (44257 + -44217), (20170 - 20170))),
        ((Vector3)["new"])((34630 - 34630), (-(57755 - 57495)), (56931 - 56931)), _rylxhztgg3csa[97]
    );
    if _r99xfm7uu3vw7 then
        _rtiwzp3gdt1yv = ((Vector3)["new"])(
            (_rtiwzp3gdt1yv)["X"], ((_r99xfm7uu3vw7)["Position"])["Y"], (_rtiwzp3gdt1yv)["Z"]
        )
    end;
    return _rtiwzp3gdt1yv
end;
(_rylxhztgg3csa[1])["makeHazard"] = function(_ry02uzdxluq2z, _r9ywqy1myiex4, _r8pew51122qdu)
    local _ruz81bzpz51m8 = ((_rylxhztgg3csa[96])[_r9ywqy1myiex4] or (_rylxhztgg3csa[96])["generic"]);
    local _rcvckdoea2wz7 = {
        ["kind"] = _r9ywqy1myiex4, ["inst"] = _ry02uzdxluq2z, ["firstSeen"] = _r8pew51122qdu
    };
    if (_ry02uzdxluq2z):IsA("BasePart") then
        (_rcvckdoea2wz7)["_part"] = _ry02uzdxluq2z
    else
        (_rcvckdoea2wz7)["_part"] = ((_ry02uzdxluq2z)["PrimaryPart"] or (_ry02uzdxluq2z):FindFirstChildWhichIsA(
            "BasePart", true
        ));
        local _rakx6ltt7qb4b, _r55dl899hirvp = (pcall)(
            (_ry02uzdxluq2z)["GetBoundingBox"], _ry02uzdxluq2z
        );
        if (_rakx6ltt7qb4b and _r55dl899hirvp) then
            (_rcvckdoea2wz7)["pos"] = (_r55dl899hirvp)["Position"]
        end
    end;
    if ((_rcvckdoea2wz7)["_part"] and (not (_rcvckdoea2wz7)["pos"])) then
        (_rcvckdoea2wz7)["pos"] = ((_rcvckdoea2wz7)["_part"])["Position"]
    end;
    if (not (_rcvckdoea2wz7)["pos"]) then
        return nil
    end;
    local _r4it7d39nhq2 = (_ry02uzdxluq2z)["Name"];
    local _rhx566dwt606f;
    if ((_r4it7d39nhq2):sub((5973 - 5972), (47105 + -47094)) == "Throwable -") then
        _rhx566dwt606f = (_r4it7d39nhq2):sub((37221 + -37208))
    end;
    if _rhx566dwt606f then
        (_rcvckdoea2wz7)["radius"] = (((((_rylxhztgg3csa[23])(_rhx566dwt606f, "ExplosionRadius") or (_rylxhztgg3csa[23])(
            _rhx566dwt606f, "FireRadius"
        )) or (_rylxhztgg3csa[23])(_rhx566dwt606f, "SplashRadius")) or (_rylxhztgg3csa[23])(
            _rhx566dwt606f, "SmokeRadius"
        )) or (_ruz81bzpz51m8)["radius"]);
        (_rcvckdoea2wz7)["throwGrav"] = ((_rylxhztgg3csa[23])(_rhx566dwt606f, "ThrowGravity") or 0.375)
    else
        (_rcvckdoea2wz7)["radius"] = (_ruz81bzpz51m8)["radius"]
    end;
    if (_r9ywqy1myiex4 == "rocket") then
        (_rcvckdoea2wz7)["projGrav"] = (((_rhx566dwt606f and (_rylxhztgg3csa[23])(
            _rhx566dwt606f, "ProjectileGravity"
        ))) or 0.4)
    end;
    local _r1txq19hphoy = ((((((_r9ywqy1myiex4 == "grenade") or (_r9ywqy1myiex4 == "molotovProj")) or (_r9ywqy1myiex4 == "rocket")) or (_r9ywqy1myiex4 == "elixir")) or (_r9ywqy1myiex4 == "flash")) or (_r9ywqy1myiex4 == "generic"));
    if _r1txq19hphoy then
        (_rcvckdoea2wz7)["proj"] = true;
        (_rcvckdoea2wz7)["firstSeen"] = ((_rylxhztgg3csa[89])[_ry02uzdxluq2z] or _r8pew51122qdu);
        (_rylxhztgg3csa[89])[_ry02uzdxluq2z] = (_rcvckdoea2wz7)["firstSeen"];
        (_rcvckdoea2wz7)["lastPos"] = (((_rcvckdoea2wz7)["_part"] and ((_rcvckdoea2wz7)["_part"])["Position"]) or nil)
    end;
    if (_r9ywqy1myiex4 == "smoke") then
        (_rcvckdoea2wz7)["expiresAt"] = ((_r8pew51122qdu + (((_rylxhztgg3csa[23])(
            "Smoke Grenade", "SmokeDuration"
        ) or (35621 - 35606)))) + (34887 + -34886))
    elseif (_r9ywqy1myiex4 == "vortex") then
        (_rcvckdoea2wz7)["expiresAt"] = ((_r8pew51122qdu + (((_rylxhztgg3csa[23])(
            "Distortion", "VortexLifetime"
        ) or (49488 + -49484)))) + 0.75)
    end;
    return _rcvckdoea2wz7
end;
_rylxhztgg3csa[99] = function(_r82a2g37a953k, _ryqm9w7bfrv57)
    for _rmetorlfmbuvf, _rhgbye3pxndnf in (ipairs)(_rylxhztgg3csa[86]) do
        if ((_rhgbye3pxndnf)["zone"] and (((((((_rhgbye3pxndnf)["pos"] - _r82a2g37a953k)) * _rylxhztgg3csa[41])))["Magnitude"] < (50560 - 50546))) then
            (_rhgbye3pxndnf)["pos"] = ((_rhgbye3pxndnf)["pos"] + (((_r82a2g37a953k - (_rhgbye3pxndnf)["pos"])) * 0.15));
            (_rhgbye3pxndnf)["expiresAt"] = (_ryqm9w7bfrv57 + (60213 - 60210));
            return
        end
    end;
    if ((#_rylxhztgg3csa[86]) >= _rylxhztgg3csa[95]) then
        return
    end;
    ((table)["insert"])(
        _rylxhztgg3csa[86],
        {
            ["zone"] = true, ["kind"] = "fire", ["pos"] = _r82a2g37a953k,
            ["radius"] = (_rylxhztgg3csa[1])["FIRE_RADIUS"], ["spread"] = (29810 - 29810),
            ["expiresAt"] = (_ryqm9w7bfrv57 + (29946 + -29943))
        }
    )
end;
_rylxhztgg3csa[100] = function(_r81tb01p6drx, _rptkukzfxcmje, _r536rufln2mlm, _r49vxgajvmvn3)
    if (_rylxhztgg3csa[87])[_r81tb01p6drx] then
        return
    end;
    if (not ((_rylxhztgg3csa[1])["hazardAllowed"])(_r81tb01p6drx)) then
        return
    end;
    local _r96e2p01tg4l3 = ((_rylxhztgg3csa[1])["makeHazard"])(
        _r81tb01p6drx, _rptkukzfxcmje, _r536rufln2mlm
    );
    if ((not _r96e2p01tg4l3) or (not (_r96e2p01tg4l3)["pos"])) then
        return
    end;
    if (((((_r96e2p01tg4l3)["pos"] - _r49vxgajvmvn3)))["Magnitude"] > _rylxhztgg3csa[94]) then
        return
    end;
    for _r3v9dmv560m9o, _rxo89v8t12556 in (ipairs)(_rylxhztgg3csa[86]) do
        if ((((_rxo89v8t12556)["kind"] == _rptkukzfxcmje) and (_rxo89v8t12556)["pos"]) and (((((((_rxo89v8t12556)["pos"] - (_r96e2p01tg4l3)["pos"])) * _rylxhztgg3csa[41])))["Magnitude"] < (33210 - 33202))) then
            return
        end
    end;
    if (_rptkukzfxcmje == "rocket") then
        (_r96e2p01tg4l3)["expiresAt"] = (_r536rufln2mlm + (14675 + -14669))
    end;
    (_rylxhztgg3csa[87])[_r81tb01p6drx] = _r96e2p01tg4l3;
    ((table)["insert"])(_rylxhztgg3csa[86], _r96e2p01tg4l3)
end;
(_rylxhztgg3csa[1])["scanHazards"] = function(_r3i21o4rptapi, _r3fcphdwk1l94)
    for _rpe531h7uucif in (pairs)(_rylxhztgg3csa[89]) do
        if (not (_rpe531h7uucif)["Parent"]) then
            (_rylxhztgg3csa[89])[_rpe531h7uucif] = nil
        end
    end;
    for _resx83cni0yev = (#_rylxhztgg3csa[86]), (65483 + -65482), (-(10215 - 10214)) do
        local _rrrz9493ziyr = (_rylxhztgg3csa[86])[_resx83cni0yev];
        local _r7bjtr4ay8aii = false;
        if (_rrrz9493ziyr)["carcass"] then
            _r7bjtr4ay8aii = true
        elseif ((_rrrz9493ziyr)["expiresAt"] and (_r3i21o4rptapi > (_rrrz9493ziyr)["expiresAt"])) then
            _r7bjtr4ay8aii = true
        elseif (_rrrz9493ziyr)["inst"] then
            _r7bjtr4ay8aii = ((((not ((_rrrz9493ziyr)["inst"])["Parent"])) or ((not (_rrrz9493ziyr)["pos"]))) or ((((((_rrrz9493ziyr)["pos"] - _r3fcphdwk1l94)))["Magnitude"] > _rylxhztgg3csa[94])))
        else
            _r7bjtr4ay8aii = ((not (_rrrz9493ziyr)["pos"]))
        end;
        if _r7bjtr4ay8aii then
            if (_rrrz9493ziyr)["inst"] then
                (_rylxhztgg3csa[87])[(_rrrz9493ziyr)["inst"]] = nil
            end;
            ((table)["remove"])(_rylxhztgg3csa[86], _resx83cni0yev)
        end
    end;
    for _r3jihlraw8h0l, _rk6d2c462xeno in (ipairs)((workspace):GetChildren()) do
        local _r2ojj9owm2jf8 = ((_rylxhztgg3csa[1])["classifyTop"])(_rk6d2c462xeno);
        if _r2ojj9owm2jf8 then
            if (_r2ojj9owm2jf8 == "firezone") then
                local _ruwryq8q9ld7z = (_rylxhztgg3csa[98])(_rk6d2c462xeno);
                if (_ruwryq8q9ld7z and ((((_ruwryq8q9ld7z - _r3fcphdwk1l94)))["Magnitude"] < _rylxhztgg3csa[94])) then
                    (_rylxhztgg3csa[99])(_ruwryq8q9ld7z, _r3i21o4rptapi)
                end
            else
                (_rylxhztgg3csa[100])(
                    _rk6d2c462xeno, _r2ojj9owm2jf8, _r3i21o4rptapi, _r3fcphdwk1l94
                )
            end
        end
    end;
    local _rkunzciz42hih = (38044 + -38044);
    for _rsg1weldvmit0 = (#_rylxhztgg3csa[90]), (11523 + -11522), (-(62225 + -62224)) do
        local _r5cjw4y3unzpo = ((table)["remove"])(_rylxhztgg3csa[90], _rsg1weldvmit0);
        local _rp09n04fi166u = (_r5cjw4y3unzpo)["inst"];
        if (_rp09n04fi166u and (_rp09n04fi166u)["Parent"]) then
            local _rls5w7qdn6ndr = (_rylxhztgg3csa[98])(_rp09n04fi166u);
            if (_rls5w7qdn6ndr and ((((_rls5w7qdn6ndr - _r3fcphdwk1l94)))["Magnitude"] < _rylxhztgg3csa[94])) then
                if ((_r5cjw4y3unzpo)["kind"] == "firezone") then
                    _rkunzciz42hih += (42494 + -42493);
                    if ((_rkunzciz42hih <= (18828 + -18812)) and (_r3i21o4rptapi >= _rylxhztgg3csa[92])) then
                        (_rylxhztgg3csa[99])(_rls5w7qdn6ndr, _r3i21o4rptapi)
                    end
                else
                    (_rylxhztgg3csa[100])(
                        _rp09n04fi166u, (_r5cjw4y3unzpo)["kind"], _r3i21o4rptapi, _r3fcphdwk1l94
                    )
                end
            end
        end
    end;
    if (_rkunzciz42hih > (12236 + -12220)) then
        _rylxhztgg3csa[92] = (_r3i21o4rptapi + (31529 - 31526))
    end;
    for _rx7uey8f41y5e, _r5987qsf915yj in (ipairs)(_rylxhztgg3csa[88]) do
        ((table)["insert"])(_rylxhztgg3csa[86], _r5987qsf915yj)
    end;
    while ((#_rylxhztgg3csa[86]) > _rylxhztgg3csa[95]) do
        local _ra6l04grn5h47, _rlaa6wjl3e6s7 = nil, (-(21634 + -21633));
        for _ros7ca9qgncoa, _r6s3vaww3dpnj in (ipairs)(_rylxhztgg3csa[86]) do
            if ((_r6s3vaww3dpnj)["pos"] and (not (_r6s3vaww3dpnj)["proj"])) then
                local _rpuk6gaftmbec = ((((_r6s3vaww3dpnj)["pos"] - _r3fcphdwk1l94)))["Magnitude"];
                if (_rpuk6gaftmbec > _rlaa6wjl3e6s7) then
                    _ra6l04grn5h47, _rlaa6wjl3e6s7 = _ros7ca9qgncoa, _rpuk6gaftmbec
                end
            end
        end;
        if (not _ra6l04grn5h47) then
            break
        end;
        local _ro8yautu2hxa6 = ((table)["remove"])(_rylxhztgg3csa[86], _ra6l04grn5h47);
        if (_ro8yautu2hxa6)["inst"] then
            (_rylxhztgg3csa[87])[(_ro8yautu2hxa6)["inst"]] = nil
        end
    end
end;
(_rylxhztgg3csa[1])["updateHazards"] = function(_rgmesamxv28re, _r12xjzx15n3i3)
    if (_rgmesamxv28re < _rylxhztgg3csa[91]) then
        return
    end;
    _rylxhztgg3csa[91] = (_rgmesamxv28re + (_rylxhztgg3csa[28])["HAZARD_SCAN"]);
    ((_rylxhztgg3csa[1])["scanHazards"])(_rgmesamxv28re, _r12xjzx15n3i3)
end;
(_rylxhztgg3csa[1])["pruneCarcasses"] = function(_rmojgwo1q4lv0)
    for _r6b8perorw741 = (#_rylxhztgg3csa[88]), (32270 + -32269), (-(48964 + -48963)) do
        if (_rmojgwo1q4lv0 > ((((_rylxhztgg3csa[88])[_r6b8perorw741])["expiresAt"] or (40012 - 40012)))) then
            ((table)["remove"])(_rylxhztgg3csa[88], _r6b8perorw741)
        end
    end
end;
(_rylxhztgg3csa[1])["updateProjectileHazards"] = function(_rxko5eabzz0aw, _rrrf9tiob5ybs)
    local _ro4gssxvei7yd = false;
    for _rbjom5ae4wxh1, _rx31a6vg64hm8 in (ipairs)(_rylxhztgg3csa[86]) do
        if (((_rx31a6vg64hm8)["proj"] and (_rx31a6vg64hm8)["inst"]) and ((_rx31a6vg64hm8)["inst"])["Parent"]) then
            if ((not (_rx31a6vg64hm8)["_part"]) or (not ((_rx31a6vg64hm8)["_part"])["Parent"])) then
                (_rx31a6vg64hm8)["_part"] = (((((_rx31a6vg64hm8)["inst"]):IsA("BasePart") and (_rx31a6vg64hm8)["inst"]) or ((_rx31a6vg64hm8)["inst"])["PrimaryPart"]) or ((_rx31a6vg64hm8)["inst"]):FindFirstChildWhichIsA(
                    "BasePart", true
                ))
            end;
            if (_rx31a6vg64hm8)["_part"] then
                _ro4gssxvei7yd = true
            end
        else
            if (((_rx31a6vg64hm8)["proj"] and (not (_rx31a6vg64hm8)["carcassDone"])) and (_rx31a6vg64hm8)["pos"]) then
                (_rx31a6vg64hm8)["carcassDone"] = true;
                ((table)["insert"])(
                    _rylxhztgg3csa[88],
                    {
                        ["kind"] = (_rx31a6vg64hm8)["kind"], ["pos"] = (_rx31a6vg64hm8)["pos"],
                        ["radius"] = (_rx31a6vg64hm8)["radius"], ["spread"] = (5992 + -5992),
                        ["expiresAt"] = (_rxko5eabzz0aw + 1.0)
                    }
                )
            end
        end
    end;
    if (not _ro4gssxvei7yd) then
        return
    end;
    local _rr8pnimwon0uf = {};
    for _r51w6d1384rxs, _rl7yu6ctf4nrz in (ipairs)(_rylxhztgg3csa[86]) do
        if ((((_rl7yu6ctf4nrz)["proj"] and (_rl7yu6ctf4nrz)["inst"]) and ((_rl7yu6ctf4nrz)["inst"])["Parent"]) and (_rl7yu6ctf4nrz)["_part"]) then
            (_rr8pnimwon0uf)[((#_rr8pnimwon0uf) + (35470 - 35469))] = ((_rl7yu6ctf4nrz)["_part"])["Name"]
        end
    end;
    ((table)["insert"])(_rr8pnimwon0uf, "#");
    local _rt87n1m17ccxm = ((table)["concat"])(_rr8pnimwon0uf, "|");
    if (_rt87n1m17ccxm ~= _rylxhztgg3csa[93]) then
        local _r6yi4vzq2mo3t = {(_rylxhztgg3csa[6])["Character"]};
        local _rooch127sn6dl = (workspace):FindFirstChild("ViewModels");
        if _rooch127sn6dl then
            ((table)["insert"])(_r6yi4vzq2mo3t, _rooch127sn6dl)
        end;
        for _rj1dkx5nyq8b, _rcy1fadjbq81j in (ipairs)(_rylxhztgg3csa[86]) do
            if ((((_rcy1fadjbq81j)["proj"] and (_rcy1fadjbq81j)["inst"]) and ((_rcy1fadjbq81j)["inst"])["Parent"]) and (_rcy1fadjbq81j)["_part"]) then
                ((table)["insert"])(_r6yi4vzq2mo3t, (_rcy1fadjbq81j)["_part"])
            end
        end;
        (_rylxhztgg3csa[97])["FilterDescendantsInstances"] = _r6yi4vzq2mo3t;
        _rylxhztgg3csa[93] = _rt87n1m17ccxm
    end;
    for _rt8trrtgwjm09, _rgiz64y9br2t2 in (ipairs)(_rylxhztgg3csa[86]) do
        if ((((_rgiz64y9br2t2)["proj"] and (_rgiz64y9br2t2)["inst"]) and ((_rgiz64y9br2t2)["inst"])["Parent"]) and (_rgiz64y9br2t2)["_part"]) then
            local _royorgwtqucz1 = (_rgiz64y9br2t2)["_part"];
            local _r4bs1uvya3xru = (_royorgwtqucz1)["AssemblyLinearVelocity"];
            if ((((_r4bs1uvya3xru)["Magnitude"] < (8090 + -8085)) and (_rgiz64y9br2t2)["lastPos"]) and (_rrrf9tiob5ybs > (21117 - 21117))) then
                _r4bs1uvya3xru = ((((_royorgwtqucz1)["Position"] - (_rgiz64y9br2t2)["lastPos"])) / _rrrf9tiob5ybs)
            end;
            (_rgiz64y9br2t2)["lastPos"] = (_royorgwtqucz1)["Position"];
            (_rgiz64y9br2t2)["age"] = (_rxko5eabzz0aw - (((_rgiz64y9br2t2)["firstSeen"] or _rxko5eabzz0aw)));
            if (((_rgiz64y9br2t2)["kind"] == "grenade") and ((_rgiz64y9br2t2)["age"] > 1.4)) then
                (_rgiz64y9br2t2)["pos"] = (_royorgwtqucz1)["Position"]
            else
                local _r5pnugiad6ry9 = (((workspace)["Gravity"] * 0.5) * (((_rgiz64y9br2t2)["throwGrav"] or 0.375)));
                if ((_rgiz64y9br2t2)["kind"] == "rocket") then
                    _r5pnugiad6ry9 = ((workspace)["Gravity"] * (((_rgiz64y9br2t2)["projGrav"] or 0.4)))
                end;
                local _rxvxcvgf6dtbj = ((_rylxhztgg3csa[1])["predictLanding"])(
                    (_royorgwtqucz1)["Position"], _r4bs1uvya3xru, _r5pnugiad6ry9
                );
                if _rxvxcvgf6dtbj then
                    (_rgiz64y9br2t2)["pos"] = _rxvxcvgf6dtbj
                end
            end
        end
    end
end;
_rylxhztgg3csa[101] = function(_rgff2ikz9nkvc, _rp588w12bbb7i)
    for _rb6ym1jvrhbt, _r3bdqrmpi6080 in (ipairs)(_rylxhztgg3csa[86]) do
        if ((_r3bdqrmpi6080)["pos"] and (((((((_r3bdqrmpi6080)["pos"] - _rgff2ikz9nkvc)) * _rylxhztgg3csa[41])))["Magnitude"] < _rp588w12bbb7i)) then
            return true
        end
    end;
    return false
end;
(_rylxhztgg3csa[1])["hazardEscapeDir"] = function(_rj6rfri9r2xly)
    local _r3i3be5f8v5v1 = (math)["huge"];
    local _r6tizllvuftqq = nil;
    for _rvv5s5k94y6e5, _rt6to61dh14j7 in (ipairs)(_rylxhztgg3csa[86]) do
        if (_rt6to61dh14j7)["pos"] then
            local _r7cyiacqoqbhd = ((_rylxhztgg3csa[96])[(_rt6to61dh14j7)["kind"]] or (_rylxhztgg3csa[96])["generic"]);
            local _rrdsosjm9yw0g = ((((_rt6to61dh14j7)["radius"] or (_r7cyiacqoqbhd)["radius"])) + (((_rt6to61dh14j7)["spread"] or (60514 - 60514))));
            local _r53xx7bd6x6p8 = (((_rj6rfri9r2xly - (_rt6to61dh14j7)["pos"])) * _rylxhztgg3csa[41]);
            local _rz9i53ppm2sb6 = (_r53xx7bd6x6p8)["Magnitude"];
            local _r9g6zeuthwc;
            if ((_r7cyiacqoqbhd)["severity"] == "high") then
                _r9g6zeuthwc = (_rz9i53ppm2sb6 < (_rrdsosjm9yw0g + 2.5))
            else
                _r9g6zeuthwc = (_rz9i53ppm2sb6 < (_rrdsosjm9yw0g * 0.55))
            end;
            if (_r9g6zeuthwc and (_rz9i53ppm2sb6 < _r3i3be5f8v5v1)) then
                _r3i3be5f8v5v1 = _rz9i53ppm2sb6;
                _r6tizllvuftqq = (((_rz9i53ppm2sb6 > 0.05) and (_r53xx7bd6x6p8)["Unit"]) or ((Vector3)["new"])(
                    (21470 - 21470), (62835 - 62835), (47545 - 47544)
                ))
            end
        end
    end;
    return _r6tizllvuftqq
end;
(_rylxhztgg3csa[1])["connHaz"] = ((workspace)["DescendantAdded"]):Connect(
    function(_rj68wozxbeg22)
        local _rf46chp9zplgq = (_rj68wozxbeg22)["ClassName"];
        if ((((_rf46chp9zplgq ~= "Part") and (_rf46chp9zplgq ~= "MeshPart")) and (_rf46chp9zplgq ~= "UnionOperation")) and (_rf46chp9zplgq ~= "Model")) then
            return
        end;
        local _rvhpi2fvurb46 = ((_rylxhztgg3csa[1])["classifyNested"])(_rj68wozxbeg22);
        if _rvhpi2fvurb46 then
            if ((#_rylxhztgg3csa[90]) > (61440 + -61240)) then
                ((table)["clear"])(_rylxhztgg3csa[90])
            end;
            ((table)["insert"])(
                _rylxhztgg3csa[90], {["inst"] = _rj68wozxbeg22, ["kind"] = _rvhpi2fvurb46}
            )
        end
    end
);
(_rylxhztgg3csa[1])["connOob"] = ((workspace)["DescendantAdded"]):Connect(
    function(_rj4qce6y4bpep)
        if ((_rj4qce6y4bpep):IsA("BasePart") and (((isOobHazardPart)(_rj4qce6y4bpep) or (isOobSafePart)(
            _rj4qce6y4bpep
        )))) then
            (trackOobPart)(_rj4qce6y4bpep)
        end
    end
);
_rylxhztgg3csa[102] = {};
_rylxhztgg3csa[103] = {};
_rylxhztgg3csa[104] = (9926 + -9926);
(_rylxhztgg3csa[1])["HOLO_RADIUS"] = ((_rylxhztgg3csa[23])("Holodome", "HolodomeRadius") or (6588 - 6572));
(_rylxhztgg3csa[1])["MAX_DOMES"] = (4320 - 4312);
_rylxhztgg3csa[105] = false;
_rylxhztgg3csa[106] = false;
_rylxhztgg3csa[107] = (4393 + -4393);
_rylxhztgg3csa[108] = function(_rosiroqoialrz)
    local _rq1v5os65h1ty = {};
    if (_rosiroqoialrz):IsA("BasePart") then
        (_rq1v5os65h1ty)[_rosiroqoialrz] = true
    else
        for _rt430nkbexlbr, _r6et1fv3x4iaw in (ipairs)((_rosiroqoialrz):GetDescendants()) do
            if (_r6et1fv3x4iaw):IsA("BasePart") then
                (_rq1v5os65h1ty)[_r6et1fv3x4iaw] = true
            end
        end
    end;
    return _rq1v5os65h1ty
end;
(_rylxhztgg3csa[1])["domeGeometry"] = function(_rtlay4ayxtav0)
    local _ruofe90tr0khn, _ra21fxvodx1wr;
    local _r9hm2zcmfq67r = (((_rtlay4ayxtav0):IsA("Model") and (_rtlay4ayxtav0):FindFirstChild(
        "Holodome", true
    )) or (((((_rtlay4ayxtav0):IsA("BasePart") and (((_rtlay4ayxtav0)["Name"]):lower() == "holodome")) and _rtlay4ayxtav0) or nil)));
    if (_r9hm2zcmfq67r and (_r9hm2zcmfq67r):IsA("BasePart")) then
        _ruofe90tr0khn = (_r9hm2zcmfq67r)["Position"];
        _ra21fxvodx1wr = ((_r9hm2zcmfq67r)["Size"])["X"]
    end;
    if (not _ruofe90tr0khn) then
        local _rkyxtpvvkn3wo = (((_rtlay4ayxtav0):IsA("BasePart") and _rtlay4ayxtav0) or ((_rtlay4ayxtav0):IsA(
            "Model"
        ) and (((_rtlay4ayxtav0)["PrimaryPart"] or (_rtlay4ayxtav0):FindFirstChildWhichIsA(
            "BasePart", true
        )))));
        if _rkyxtpvvkn3wo then
            _ruofe90tr0khn = (_rkyxtpvvkn3wo)["Position"];
            _ra21fxvodx1wr = (((_rkyxtpvvkn3wo):IsA("BasePart") and ((_rkyxtpvvkn3wo)["Size"])["X"]) or nil)
        end
    end;
    if (not _ruofe90tr0khn) then
        local _r7hrfdtol0171, _r8476tva1m7y5 = (pcall)(
            function()
                return (_rtlay4ayxtav0):GetPivot()
            end
        );
        if (_r7hrfdtol0171 and _r8476tva1m7y5) then
            _ruofe90tr0khn = (_r8476tva1m7y5)["Position"]
        end
    end;
    if (((type)(_ra21fxvodx1wr) ~= "number") or (_ra21fxvodx1wr < (15142 - 15140))) then
        _ra21fxvodx1wr = (_rylxhztgg3csa[1])["HOLO_RADIUS"]
    end;
    return _ruofe90tr0khn, _ra21fxvodx1wr
end;
_rylxhztgg3csa[109] = function(_rla3sl7jt3ylc)
    local _rvigsu45pt8zr = (_rla3sl7jt3ylc):lower();
    return ((_rvigsu45pt8zr):find("holodome") ~= nil)
end;
(_rylxhztgg3csa[1])["isDomeInstance"] = function(_rzcanxsq7nmtj)
    if (not (((_rzcanxsq7nmtj):IsA("Model") or (_rzcanxsq7nmtj):IsA("BasePart")))) then
        return false
    end;
    if (not (_rylxhztgg3csa[109])((_rzcanxsq7nmtj)["Name"])) then
        return false
    end;
    local _rnwveb3bhsq7e = (_rzcanxsq7nmtj)["Parent"];
    while (_rnwveb3bhsq7e and (_rnwveb3bhsq7e ~= workspace)) do
        local _rt4cmihrgugig = (_rnwveb3bhsq7e)["Name"];
        if ((((_rt4cmihrgugig == "Lobby") or (_rt4cmihrgugig == "ViewModels")) or (_rt4cmihrgugig == "Assets")) or (_rt4cmihrgugig == "LooseWeaponDisplay")) then
            return false
        end;
        _rnwveb3bhsq7e = (_rnwveb3bhsq7e)["Parent"]
    end;
    return true
end;
(_rylxhztgg3csa[1])["connDome"] = ((workspace)["DescendantAdded"]):Connect(
    function(_rgwpap13x1o11)
        if ((((_rgwpap13x1o11):IsA("Model") or (_rgwpap13x1o11):IsA("BasePart"))) and (_rylxhztgg3csa[109])(
            (_rgwpap13x1o11)["Name"]
        )) then
            if ((#_rylxhztgg3csa[103]) > (9198 - 9148)) then
                ((table)["clear"])(_rylxhztgg3csa[103])
            end;
            ((table)["insert"])(_rylxhztgg3csa[103], _rgwpap13x1o11)
        end
    end
);
(_rylxhztgg3csa[1])["rebuildDomeExclude"] = function()
    ((table)["clear"])(_rylxhztgg3csa[56]);
    for _rgvi9v64t7niy, _r6eg0ssp3wsiu in (ipairs)(_rylxhztgg3csa[102]) do
        for _revkn0pcro1o4 in (pairs)((_r6eg0ssp3wsiu)["parts"]) do
            if (_revkn0pcro1o4)["Parent"] then
                ((table)["insert"])(_rylxhztgg3csa[56], _revkn0pcro1o4)
            end
        end
    end
end;
(_rylxhztgg3csa[1])["scanDomes"] = function(_r7i0lx0i7iioe, _rwgpbos290u4u)
    for _r1tes4ipcjx = (#_rylxhztgg3csa[102]), (51391 - 51390), (-(43123 - 43122)) do
        local _r5pq2lisdtbi2 = (_rylxhztgg3csa[102])[_r1tes4ipcjx];
        if ((not (_r5pq2lisdtbi2)["inst"]) or (not ((_r5pq2lisdtbi2)["inst"])["Parent"])) then
            ((table)["remove"])(_rylxhztgg3csa[102], _r1tes4ipcjx)
        end
    end;
    local _rcsgli6lvdys2 = {};
    for _rquug3bfjis56, _r8055o27fyl1 in (ipairs)((workspace):GetChildren()) do
        (_rcsgli6lvdys2)[((#_rcsgli6lvdys2) + (11295 - 11294))] = _r8055o27fyl1
    end;
    for _rf2q6p1t2z3y = (#_rylxhztgg3csa[103]), (17459 + -17458), (-(42419 + -42418)) do
        local _r2b7ayd4v4f2r = ((table)["remove"])(_rylxhztgg3csa[103], _rf2q6p1t2z3y);
        if (_r2b7ayd4v4f2r and (_r2b7ayd4v4f2r)["Parent"]) then
            (_rcsgli6lvdys2)[((#_rcsgli6lvdys2) + (27688 + -27687))] = _r2b7ayd4v4f2r
        end
    end;
    local _rwvjyp344ndh7 = {};
    for _r7hd1lzjd32ax, _rebxmuf2rd0sf in (ipairs)(_rcsgli6lvdys2) do
        if (((not (_rwvjyp344ndh7)[_rebxmuf2rd0sf]) and ((_rylxhztgg3csa[1])["isDomeInstance"])(
            _rebxmuf2rd0sf
        )) and ((#_rylxhztgg3csa[102]) < (_rylxhztgg3csa[1])["MAX_DOMES"])) then
            (_rwvjyp344ndh7)[_rebxmuf2rd0sf] = true;
            local _riju4stecpx1d, _rl4tseq7tv84h = ((_rylxhztgg3csa[1])["domeGeometry"])(
                _rebxmuf2rd0sf
            );
            if (_riju4stecpx1d and ((((_riju4stecpx1d - _rwgpbos290u4u)))["Magnitude"] < (35134 + -34734))) then
                local _r6w5mtmz9g622 = false;
                for _rrnz81ppogrrj, _rxa6ubvj217tg in (ipairs)(_rylxhztgg3csa[102]) do
                    if ((_rxa6ubvj217tg)["center"] and (((((((_rxa6ubvj217tg)["center"] - _riju4stecpx1d)) * _rylxhztgg3csa[41])))["Magnitude"] < _rl4tseq7tv84h)) then
                        if ((_rxa6ubvj217tg)["inst"] ~= _rebxmuf2rd0sf) then
                            for _rozsz0fexdsxj in (pairs)((_rylxhztgg3csa[108])(_rebxmuf2rd0sf)) do
                                ((_rxa6ubvj217tg)["parts"])[_rozsz0fexdsxj] = true
                            end
                        end;
                        if ((_rxa6ubvj217tg)["radius"] < _rl4tseq7tv84h) then
                            (_rxa6ubvj217tg)["radius"] = _rl4tseq7tv84h
                        end;
                        _r6w5mtmz9g622 = true;
                        break
                    end
                end;
                if (not _r6w5mtmz9g622) then
                    ((table)["insert"])(
                        _rylxhztgg3csa[102],
                        {
                            ["inst"] = _rebxmuf2rd0sf, ["center"] = _riju4stecpx1d,
                            ["radius"] = _rl4tseq7tv84h,
                            ["parts"] = (_rylxhztgg3csa[108])(_rebxmuf2rd0sf)
                        }
                    )
                end
            end
        end
    end;
    for _rwj480zmjs3g7 = (#_rylxhztgg3csa[102]), (8179 + -8178), (-(7939 - 7938)) do
        local _r7i2g04sts2hc = (_rylxhztgg3csa[102])[_rwj480zmjs3g7];
        if (not ((_r7i2g04sts2hc)["inst"])["Parent"]) then
            ((table)["remove"])(_rylxhztgg3csa[102], _rwj480zmjs3g7)
        end
    end;
    ((_rylxhztgg3csa[1])["rebuildDomeExclude"])()
end;
_rylxhztgg3csa[110] = function(_rzg0l3humj3uq, _rru3ese1ix9n3)
    if (not (_rzg0l3humj3uq)["center"]) then
        return false
    end;
    local _rhwx358p4najl = (((_rru3ese1ix9n3 - (_rzg0l3humj3uq)["center"])) * _rylxhztgg3csa[41]);
    if ((_rhwx358p4najl)["Magnitude"] > ((_rzg0l3humj3uq)["radius"] * 0.95)) then
        return false
    end;
    return (((math)["abs"])(((_rru3ese1ix9n3)["Y"] - ((_rzg0l3humj3uq)["center"])["Y"])) < ((_rzg0l3humj3uq)["radius"] * 1.6))
end;
(_rylxhztgg3csa[1])["updateDomes"] = function(_rowdomthuimgy, _ru29wmneepy5u)
    if (_rowdomthuimgy < _rylxhztgg3csa[104]) then
        return
    end;
    _rylxhztgg3csa[104] = (_rowdomthuimgy + (_rylxhztgg3csa[28])["DOME_SCAN"]);
    ((_rylxhztgg3csa[1])["scanDomes"])(_rowdomthuimgy, _ru29wmneepy5u)
end;
(_rylxhztgg3csa[1])["domeFor"] = function(_rjii01xpxxdd)
    local _r7p6igmgimw77, _r743vjhcebvxf = nil, (math)["huge"];
    for _r13tsa9qy1r0h, _r7cbz98kw9luc in (ipairs)(_rylxhztgg3csa[102]) do
        if (_rylxhztgg3csa[110])(_r7cbz98kw9luc, _rjii01xpxxdd) then
            local _rrq9nr5c453 = ((((_r7cbz98kw9luc)["center"] - _rjii01xpxxdd)))["Magnitude"];
            if (_rrq9nr5c453 < _r743vjhcebvxf) then
                _r7p6igmgimw77, _r743vjhcebvxf = _r7cbz98kw9luc, _rrq9nr5c453
            end
        end
    end;
    return _r7p6igmgimw77
end;
_rylxhztgg3csa[111] = (((((math)["random"])() < 0.5) and (49268 + -49267)) or (-(32056 + -32055)));
_rylxhztgg3csa[112] = false;
_rylxhztgg3csa[113] = (5459 + -5459);
_rylxhztgg3csa[114] = (((((math)["random"])() < 0.5) and (16755 + -16754)) or (-(9182 - 9181)));
_rylxhztgg3csa[115] = (51452 + -51452);
do
    local _rye35d3c6h6j3 = {(4819 - 4819), (63671 - 63671)};
    _rylxhztgg3csa[116] = _rye35d3c6h6j3[1];
    _rylxhztgg3csa[117] = _rye35d3c6h6j3[2]
end;
do
    local _ryvn7ne58rzbb = {false, false};
    _rylxhztgg3csa[118] = _ryvn7ne58rzbb[1];
    _rylxhztgg3csa[119] = _ryvn7ne58rzbb[2]
end;
do
    local _r6yqddyevdqe4 = {(42227 + -42227), (16146 - 16146), (6289 - 6289)};
    _rylxhztgg3csa[120] = _r6yqddyevdqe4[1];
    _rylxhztgg3csa[121] = _r6yqddyevdqe4[2];
    _rylxhztgg3csa[122] = _r6yqddyevdqe4[3]
end;
_rylxhztgg3csa[123] = nil;
do
    local _r8p219wl3enfm = {nil, (32644 + -32644)};
    _rylxhztgg3csa[124] = _r8p219wl3enfm[1];
    _rylxhztgg3csa[125] = _r8p219wl3enfm[2]
end;
do
    local _rf3h1lsgqw27e = {(35101 + -35101), nil};
    _rylxhztgg3csa[126] = _rf3h1lsgqw27e[1];
    _rylxhztgg3csa[127] = _rf3h1lsgqw27e[2]
end;
do
    local _rfr4ri8srnmf2 = {false, nil};
    _rylxhztgg3csa[128] = _rfr4ri8srnmf2[1];
    _rylxhztgg3csa[129] = _rfr4ri8srnmf2[2]
end;
(_rylxhztgg3csa[1])["lastGrounded"] = true;
do
    local _r5e014jevmu6a = {nil, (16584 - 16584)};
    _rylxhztgg3csa[130] = _r5e014jevmu6a[1];
    _rylxhztgg3csa[131] = _r5e014jevmu6a[2]
end;
do
    local _rwodmzq1xu0yd = {nil, (5261 - 5261)};
    _rylxhztgg3csa[132] = _rwodmzq1xu0yd[1];
    _rylxhztgg3csa[133] = _rwodmzq1xu0yd[2]
end;
_rylxhztgg3csa[134] = (25625 - 25625);
(_rylxhztgg3csa[1])["DEEP_FLOOR_PROBE"] = (13397 + -12877);
_rylxhztgg3csa[135] = {
    "lava", "magma", "acid", "void", "kill", "death", "deadly", "damage", "hazard", "toxic",
    "poison", "suffocat"
};
_rylxhztgg3csa[136] = function(_ri3zais2kwyrz)
    if ((type)(_ri3zais2kwyrz) ~= "string") then
        return false
    end;
    local _raw6jnman1nlt = (_ri3zais2kwyrz):lower();
    for _r8e1kftgmvd1q, _ru0aibw76oq5 in (ipairs)(_rylxhztgg3csa[135]) do
        if (_raw6jnman1nlt):find(_ru0aibw76oq5, (43316 + -43315), true) then
            return true
        end
    end;
    return false
end;
_rylxhztgg3csa[137] = function(_rtcla05b96yh)
    local _rckxbu9vf2jak, _radhoplbpo597 = (pcall)(
        function()
            local _ro8vxbnlk6vo2 = ((Enum)["Material"]):FindFirstChild("Lava");
            local _r9svrt8vue8cp = ((Enum)["Material"]):FindFirstChild("CrackedLava");
            return ((((_ro8vxbnlk6vo2 and (_rtcla05b96yh == _ro8vxbnlk6vo2))) or ((_r9svrt8vue8cp and (_rtcla05b96yh == _r9svrt8vue8cp)))) or false)
        end
    );
    if (_rckxbu9vf2jak and _radhoplbpo597) then
        return true
    end;
    local _r6zzns9kqvp4n, _rvw4wnda6zy6a = (pcall)(
        function()
            return (tostring)(((_rtcla05b96yh)["Name"] or _rtcla05b96yh))
        end
    );
    if _r6zzns9kqvp4n then
        local _rr3qd99hnny76 = ((string)["lower"])(_rvw4wnda6zy6a);
        if ((_rr3qd99hnny76):find("lava", (37075 - 37074), true) or (_rr3qd99hnny76):find(
            "crackedlava", (52882 - 52881), true
        )) then
            return true
        end
    end;
    return false
end;
do
    local _riv8hi8dt9goz = {{}, {}};
    _rylxhztgg3csa[138] = _riv8hi8dt9goz[1];
    _rylxhztgg3csa[139] = _riv8hi8dt9goz[2]
end;
_rylxhztgg3csa[140] = (30665 - 30665);
_rylxhztgg3csa[141] = 1.25;
_rylxhztgg3csa[142] = function(_rgn6smeigpopi, _r5944va8qsw96)
    if (not _rgn6smeigpopi) then
        return false
    end;
    local _rivqosewt1acy, _rid2jm8tx8a3d = (pcall)(
        function()
            return (_rgn6smeigpopi):HasTag(_r5944va8qsw96)
        end
    );
    return (_rivqosewt1acy and (_rid2jm8tx8a3d == true))
end;
_rylxhztgg3csa[143] = function(_r4zv09erwqakt)
    if (not ((_r4zv09erwqakt and (_r4zv09erwqakt):IsA("BasePart")))) then
        return false
    end;
    if (_rylxhztgg3csa[142])(_r4zv09erwqakt, "OutOfBoundsSafePart") then
        return false
    end;
    if ((_rylxhztgg3csa[142])(_r4zv09erwqakt, "OutOfBoundsPart") or (_rylxhztgg3csa[142])(
        _r4zv09erwqakt, "KillBrick"
    )) then
        return true
    end;
    if ((_r4zv09erwqakt)["Name"] == "Barriers") then
        return true
    end;
    local _rqa58stihxae4 = ((string)["lower"])(((_r4zv09erwqakt)["Name"] or ""));
    if (((_rqa58stihxae4):find("outofbounds", (7246 - 7245), true) or (_rqa58stihxae4):find(
        "out of bounds", (31951 - 31950), true
    )) or (_rqa58stihxae4):find("killbrick", (26705 - 26704), true)) then
        return true
    end;
    local _r74ws9ovvu95e, _rz8kdalfqfzjp = (pcall)(
        function()
            return (_r4zv09erwqakt):GetAttribute("KillDelay")
        end
    );
    if ((_r74ws9ovvu95e and (_rz8kdalfqfzjp ~= nil)) and (_rz8kdalfqfzjp ~= false)) then
        return true
    end;
    return false
end;
_rylxhztgg3csa[144] = function(_rtdhfwip9xivv)
    if (not ((_rtdhfwip9xivv and (_rtdhfwip9xivv):IsA("BasePart")))) then
        return false
    end;
    return (_rylxhztgg3csa[142])(_rtdhfwip9xivv, "OutOfBoundsSafePart")
end;
_rylxhztgg3csa[145] = function(_rergqohyh41g)
    if (not ((_rergqohyh41g and (_rergqohyh41g):IsA("BasePart")))) then
        return
    end;
    if (_rylxhztgg3csa[144])(_rergqohyh41g) then
        (_rylxhztgg3csa[139])[_rergqohyh41g] = true;
        (_rylxhztgg3csa[138])[_rergqohyh41g] = nil
    elseif (_rylxhztgg3csa[143])(_rergqohyh41g) then
        (_rylxhztgg3csa[138])[_rergqohyh41g] = true;
        (_rylxhztgg3csa[139])[_rergqohyh41g] = nil
    end
end;
_rylxhztgg3csa[146] = function()
    for _ra8gsjhl07z9b in (pairs)(_rylxhztgg3csa[138]) do
        if (not (_ra8gsjhl07z9b)["Parent"]) then
            (_rylxhztgg3csa[138])[_ra8gsjhl07z9b] = nil
        end
    end;
    for _rp8id01fdoaiz in (pairs)(_rylxhztgg3csa[139]) do
        if (not (_rp8id01fdoaiz)["Parent"]) then
            (_rylxhztgg3csa[139])[_rp8id01fdoaiz] = nil
        end
    end;
    local _rofv3zkc37zpz, _rxxcd5iicyntb = (pcall)(
        function()
            return (game):GetService("CollectionService")
        end
    );
    if (_rofv3zkc37zpz and _rxxcd5iicyntb) then
        for _rkkyg5kwsi1d6, _rbomld3h9vxyc in (ipairs)(
            {"OutOfBoundsPart", "OutOfBoundsSafePart", "KillBrick"}
        ) do
            local _rdp2acnquq7ch, _rq72wou3mdl1j = (pcall)(
                function()
                    return (_rxxcd5iicyntb):GetTagged(_rbomld3h9vxyc)
                end
            );
            if (_rdp2acnquq7ch and ((type)(_rq72wou3mdl1j) == "table")) then
                for _r97svdob2tw92, _r2qs53xir01w8 in (ipairs)(_rq72wou3mdl1j) do
                    (_rylxhztgg3csa[145])(_r2qs53xir01w8)
                end
            end
        end
    end;
    for _r83bxds68padk, _rfnsbw3jw54w3 in (ipairs)((workspace):GetChildren()) do
        if (_rfnsbw3jw54w3):IsA("BasePart") then
            (_rylxhztgg3csa[145])(_rfnsbw3jw54w3)
        end
    end
end;
(_rylxhztgg3csa[1])["oobZoneHit"] = function(_ryw2qzsjdwip9, _rab9em5v4hx66)
    _rab9em5v4hx66 = (_rab9em5v4hx66 or (73 + -73));
    for _rxdawib1g55f0 in (pairs)(_rylxhztgg3csa[139]) do
        if (_rxdawib1g55f0)["Parent"] then
            local _rcq8ph1i4zwt8, _rd9acvtsmt3zp = (pcall)(
                function()
                    return (_rxdawib1g55f0):GetClosestPointOnSurface(_ryw2qzsjdwip9)
                end
            );
            if ((_rcq8ph1i4zwt8 and _rd9acvtsmt3zp) and ((((_rd9acvtsmt3zp - _ryw2qzsjdwip9)))["Magnitude"] <= _rab9em5v4hx66)) then
                return false
            end
        end
    end;
    for _rudnkgmdcxi in (pairs)(_rylxhztgg3csa[138]) do
        if (_rudnkgmdcxi)["Parent"] then
            local _rcakjd9zef3sb, _ryg7j4rsh05f8 = (pcall)(
                function()
                    return (_rudnkgmdcxi):GetClosestPointOnSurface(_ryw2qzsjdwip9)
                end
            );
            if ((_rcakjd9zef3sb and _ryg7j4rsh05f8) and ((((_ryg7j4rsh05f8 - _ryw2qzsjdwip9)))["Magnitude"] <= _rab9em5v4hx66)) then
                return true
            end
        end
    end;
    return false
end;
(_rylxhztgg3csa[1])["updateOobZones"] = function(_rqwnltswjw6jc)
    if (_rqwnltswjw6jc < _rylxhztgg3csa[140]) then
        return
    end;
    _rylxhztgg3csa[140] = (_rqwnltswjw6jc + _rylxhztgg3csa[141]);
    (_rylxhztgg3csa[146])()
end;
_rylxhztgg3csa[147] = function(_rreh9om7h7xm4)
    if (not _rreh9om7h7xm4) then
        return true
    end;
    if (_rylxhztgg3csa[142])(_rreh9om7h7xm4, "OutOfBoundsSafePart") then
        return false
    end;
    if ((_rylxhztgg3csa[142])(_rreh9om7h7xm4, "OutOfBoundsPart") or (_rylxhztgg3csa[142])(
        _rreh9om7h7xm4, "KillBrick"
    )) then
        return true
    end;
    if ((_rreh9om7h7xm4)["Name"] == "Barriers") then
        return true
    end;
    local _r9qiz8p3u453h, _rcn41rm82gh6x = (pcall)(
        function()
            return (_rreh9om7h7xm4)["Material"]
        end
    );
    if (_r9qiz8p3u453h and (_rylxhztgg3csa[137])(_rcn41rm82gh6x)) then
        return true
    end;
    if (_rylxhztgg3csa[136])((_rreh9om7h7xm4)["Name"]) then
        return true
    end;
    local _r5ai8qj7mopd2 = (_rreh9om7h7xm4)["Parent"];
    for _rojvp9x87ipjo = (17648 + -17647), (16752 + -16749) do
        if ((not _r5ai8qj7mopd2) or (_r5ai8qj7mopd2 == workspace)) then
            break
        end;
        if (_rylxhztgg3csa[136])((_r5ai8qj7mopd2)["Name"]) then
            return true
        end;
        _r5ai8qj7mopd2 = (_r5ai8qj7mopd2)["Parent"]
    end;
    for _r67t7h4ttvaqq, _rm974lfsbujnb in (ipairs)(
        {"KillDelay", "Damage", "Kills", "Kill", "KillBrick", "InstantKill", "Deadly", "Hazard"}
    ) do
        local _rz5x5sxr80t4s, _r4omsxt7orm5q = (pcall)(
            function()
                return (_rreh9om7h7xm4):GetAttribute(_rm974lfsbujnb)
            end
        );
        if (((_rz5x5sxr80t4s and (_r4omsxt7orm5q ~= nil)) and (_r4omsxt7orm5q ~= false)) and (_r4omsxt7orm5q ~= (38634 + -38634))) then
            return true
        end
    end;
    return false
end;
_rylxhztgg3csa[148] = function(_rupq3b8wwfgd8, _r5vxetmhecegk)
    (_rylxhztgg3csa[57])(nil);
    local _r7ofva6cmv8uq = ((_rupq3b8wwfgd8 + _r5vxetmhecegk) + ((Vector3)["new"])(
        (25462 - 25462), 0.5, (22371 + -22371)
    ));
    local _rjdzn1qq0tofv = (workspace):Raycast(
        _r7ofva6cmv8uq,
        ((Vector3)["new"])(
            (59460 + -59460), (-(_rylxhztgg3csa[1])["DEEP_FLOOR_PROBE"]), (7172 - 7172)
        ), _rylxhztgg3csa[55]
    );
    if (not _rjdzn1qq0tofv) then
        return false
    end;
    if (_rylxhztgg3csa[147])((_rjdzn1qq0tofv)["Instance"]) then
        return false
    end;
    if ((_rylxhztgg3csa[1])["oobZoneHit"])((_rjdzn1qq0tofv)["Position"], (9682 - 9680)) then
        return false
    end;
    if (_rylxhztgg3csa[101])((_rjdzn1qq0tofv)["Position"], (27629 - 27623)) then
        return false
    end;
    return true
end;
_rylxhztgg3csa[149] = function(_r8gfk2jate32x, _rh8ik3z8bmm36)
    local _ryqwfk4tfzfra, _rvy0gkv6agiet =
        ((math)["cos"])(_rh8ik3z8bmm36), ((math)["sin"])(_rh8ik3z8bmm36);
    return ((Vector3)["new"])(
        (((_r8gfk2jate32x)["X"] * _ryqwfk4tfzfra) - ((_r8gfk2jate32x)["Z"] * _rvy0gkv6agiet)),
        (6546 - 6546),
        (((_r8gfk2jate32x)["X"] * _rvy0gkv6agiet) + ((_r8gfk2jate32x)["Z"] * _ryqwfk4tfzfra))
    )
end;
_rylxhztgg3csa[150] = 0.55;
_rylxhztgg3csa[151] = ((math)["rad"])((51543 - 51529));
_rylxhztgg3csa[152] = function(_rf9t5p9k8qi6o, _rhyjbhtkk07m2, _r31nzn8wn7jz9)
    local _rog7wygqyjew3 = (_rhyjbhtkk07m2 * _r31nzn8wn7jz9);
    local _r6pqkz0r6tgum = _r31nzn8wn7jz9;
    for _rvqex87pfle1h, _rr6dtnm63m8gl in (ipairs)({0.45, 1.15, 1.85}) do
        local _rcebkz7dc3ac6 = (workspace):Raycast(
            (_rf9t5p9k8qi6o + ((Vector3)["new"])((13076 - 13076), _rr6dtnm63m8gl, (8425 + -8425))),
            _rog7wygqyjew3, _rylxhztgg3csa[55]
        );
        if (_rcebkz7dc3ac6 and (((_rcebkz7dc3ac6)["Normal"])["Y"] < _rylxhztgg3csa[150])) then
            local _rh5nhmgd9o0t6 = ((_rcebkz7dc3ac6)["Distance"] - 0.35);
            if (_rh5nhmgd9o0t6 < _r6pqkz0r6tgum) then
                _r6pqkz0r6tgum = _rh5nhmgd9o0t6
            end
        end
    end;
    local _r4y93cl6btoj7 = (_rf9t5p9k8qi6o + ((Vector3)["new"])(
        (17248 + -17248), 1.15, (31395 + -31395)
    ));
    local _rrspmrq4yi2t0 = ((math)["cos"])(_rylxhztgg3csa[151]);
    for _rcw911ax7wkpg, _r9ymzy3813xs7 in (ipairs)({_rylxhztgg3csa[151], (-_rylxhztgg3csa[151])}) do
        local _rl55qexm1hzq5 = (workspace):Raycast(
            _r4y93cl6btoj7,
            ((_rylxhztgg3csa[149])(_rhyjbhtkk07m2, _r9ymzy3813xs7) * _r31nzn8wn7jz9),
            _rylxhztgg3csa[55]
        );
        if (_rl55qexm1hzq5 and (((_rl55qexm1hzq5)["Normal"])["Y"] < _rylxhztgg3csa[150])) then
            local _rgcqshhd0g6zl = (((_rl55qexm1hzq5)["Distance"] * _rrspmrq4yi2t0) - 0.25);
            if (_rgcqshhd0g6zl < _r6pqkz0r6tgum) then
                _r6pqkz0r6tgum = _rgcqshhd0g6zl
            end
        end
    end;
    if (_r6pqkz0r6tgum < (48044 - 48044)) then
        _r6pqkz0r6tgum = (50139 - 50139)
    end;
    return _r6pqkz0r6tgum
end;
_rylxhztgg3csa[153] = function(_rkyefkwvyhvsi, _r27rwmckn9m87, _rlagbtuklne8)
    (_rylxhztgg3csa[57])(nil);
    local _rsft977eghgn0 = 2.25;
    local _ruw04bojwurhr = ((math)["max"])(
        (55683 + -55681), ((math)["ceil"])((_rlagbtuklne8 / _rsft977eghgn0))
    );
    for _rvm47sk6fl68k = (2619 - 2618), _ruw04bojwurhr do
        local _ry2wbt97ayoer = ((math)["min"])(_rlagbtuklne8, (_rvm47sk6fl68k * _rsft977eghgn0));
        local _r3c81m04zx3ek = (_rkyefkwvyhvsi + (_r27rwmckn9m87 * _ry2wbt97ayoer));
        if ((_rylxhztgg3csa[1])["oobZoneHit"])(_r3c81m04zx3ek, 1.5) then
            return false
        end;
        local _rxzncilupekl3 = (workspace):Raycast(
            (_r3c81m04zx3ek + ((Vector3)["new"])((46714 - 46714), 2.2, (322 + -322))),
            ((Vector3)["new"])((27531 - 27531), (-(10388 - 10360)), (63809 - 63809)),
            _rylxhztgg3csa[55]
        );
        if (not _rxzncilupekl3) then
            if (not (_rylxhztgg3csa[148])(_rkyefkwvyhvsi, (_r27rwmckn9m87 * _ry2wbt97ayoer))) then
                return false
            end
        elseif (_rylxhztgg3csa[147])((_rxzncilupekl3)["Instance"]) then
            return false
        end
    end;
    return true
end;
_rylxhztgg3csa[154] = function(_re5b1w09jcsi6, _rqw2qpfktqa8)
    (_rylxhztgg3csa[57])(nil);
    for _ro6a9sueh6o5c, _r1e7g56a87li4 in (ipairs)(
        {(5852 - 5850), 4.5, (14186 - 14179), (18364 - 18355), (34525 - 34513)}
    ) do
        local _rs1h4wmyivmtj = (_re5b1w09jcsi6 + (_rqw2qpfktqa8 * _r1e7g56a87li4));
        if ((_rylxhztgg3csa[1])["oobZoneHit"])(_rs1h4wmyivmtj, 1.5) then
            return false
        end;
        local _rlumsljp4o40m = (workspace):Raycast(
            _rs1h4wmyivmtj,
            ((Vector3)["new"])((18433 + -18433), (-(38773 + -38749)), (55677 + -55677)),
            _rylxhztgg3csa[55]
        );
        if (_rlumsljp4o40m and (_rylxhztgg3csa[147])((_rlumsljp4o40m)["Instance"])) then
            return false
        end;
        if ((not _rlumsljp4o40m) and (not (_rylxhztgg3csa[148])(
            _re5b1w09jcsi6, (_rqw2qpfktqa8 * _r1e7g56a87li4)
        ))) then
            return false
        end
    end;
    return true
end;
_rylxhztgg3csa[155] = function(_rg7deagnfkp7q, _r2nj567n3ue4t, _ra9otkyj83wet)
    if ((_r2nj567n3ue4t)["Magnitude"] < 0.05) then
        return (Vector3)["zero"]
    end;
    local _raqmll496bpka = (_r2nj567n3ue4t * _rylxhztgg3csa[41]);
    if ((_raqmll496bpka)["Magnitude"] < 0.05) then
        return (Vector3)["zero"]
    end;
    _raqmll496bpka = (_raqmll496bpka)["Unit"];
    _ra9otkyj83wet = (_ra9otkyj83wet or (23973 - 23965));
    if (_rylxhztgg3csa[153])(_rg7deagnfkp7q, _raqmll496bpka, _ra9otkyj83wet) then
        return _raqmll496bpka
    end;
    local _roxvtf9q8ew9e = (_rylxhztgg3csa[111] or (32268 + -32267));
    for _rlwej1s2zdmmn, _r2ppstubgjpkf in (ipairs)(
        {
            (29485 + -29465), (17096 - 17056), (1386 - 1326), (64257 - 64177), (52920 + -52820),
            (36404 + -36284), (15275 + -15135), (10073 + -9913), (5708 + -5528)
        }
    ) do
        local _rce81mfymjhn7 = ((math)["rad"])(_r2ppstubgjpkf);
        local _rm2mnhni9zrev = (_rylxhztgg3csa[149])(
            _raqmll496bpka, (_rce81mfymjhn7 * _roxvtf9q8ew9e)
        );
        if (_rylxhztgg3csa[153])(_rg7deagnfkp7q, _rm2mnhni9zrev, _ra9otkyj83wet) then
            return _rm2mnhni9zrev
        end;
        if (_r2ppstubgjpkf < (37805 + -37625)) then
            local _r1hvmxgrt2r6n = (_rylxhztgg3csa[149])(
                _raqmll496bpka, ((-_rce81mfymjhn7) * _roxvtf9q8ew9e)
            );
            if (_rylxhztgg3csa[153])(_rg7deagnfkp7q, _r1hvmxgrt2r6n, _ra9otkyj83wet) then
                return _r1hvmxgrt2r6n
            end
        end
    end;
    return (Vector3)["zero"]
end;
do
    local _rhd49k1gbuelw = {nil, (22684 - 22684)};
    _rylxhztgg3csa[156] = _rhd49k1gbuelw[1];
    _rylxhztgg3csa[157] = _rhd49k1gbuelw[2]
end;
_rylxhztgg3csa[158] = {
    ["SECTORS"] = (16278 - 16262), ["HORIZON"] = (_rylxhztgg3csa[28])["CLEARANCE_PROBE"],
    ["dirs"] = {},
    ["cache"] = {
        ["at"] = (-(114 + -113)), ["pos"] = (Vector3)["zero"], ["horizon"] = (55796 + -55796),
        ["clear"] = {}, ["floorOk"] = {}, ["oob"] = {}
    },
    ["state"] = {
        ["dir"] = nil, ["at"] = (59723 + -59723), ["side"] = (48308 + -48307),
        ["lastDirect"] = true, ["bestGoalDist"] = nil, ["bestAt"] = (20082 - 20082),
        ["flipAt"] = (10142 - 10142)
    }, ["roamGoal"] = nil, ["nextRoamGoalAt"] = (64630 + -64630),
    ["roamPauseUntil"] = (17062 + -17062), ["roamPauseAt"] = (61065 + -61065)
};
do
    local _ru4wp0yrqsquw = {};
    _ru4wp0yrqsquw[1] = ((((math)["pi"] * (6793 + -6791))) / (_rylxhztgg3csa[158])["SECTORS"]);
    for _r76jwa3c0msns = (41405 - 41405), ((_rylxhztgg3csa[158])["SECTORS"] - (39160 - 39159)) do
        ((_rylxhztgg3csa[158])["dirs"])[(_r76jwa3c0msns + (2763 + -2762))] = ((Vector3)["new"])(
            ((math)["cos"])((_r76jwa3c0msns * _ru4wp0yrqsquw[1])), (60969 + -60969),
            ((math)["sin"])((_r76jwa3c0msns * _ru4wp0yrqsquw[1]))
        )
    end
end;
(_rylxhztgg3csa[158])["rebuild"] = function(_rpapvadmm3z3c, _r21yc828q27se)
    local _rd6chb37aq77x = (_rylxhztgg3csa[158])["cache"];
    (_rd6chb37aq77x)["at"] = (tick)();
    (_rd6chb37aq77x)["pos"] = _rpapvadmm3z3c;
    (_rd6chb37aq77x)["horizon"] = _r21yc828q27se;
    (_rylxhztgg3csa[57])(nil);
    for _rg1j45vbypbzn = (31124 + -31123), (_rylxhztgg3csa[158])["SECTORS"] do
        local _rs1nkdy7uaosi = ((_rylxhztgg3csa[158])["dirs"])[_rg1j45vbypbzn];
        local _ry57vfglq3rga = (_rylxhztgg3csa[152])(_rpapvadmm3z3c, _rs1nkdy7uaosi, _r21yc828q27se);
        ((_rd6chb37aq77x)["clear"])[_rg1j45vbypbzn] = _ry57vfglq3rga;
        if (_ry57vfglq3rga >= 1.5) then
            ((_rd6chb37aq77x)["floorOk"])[_rg1j45vbypbzn] = (_rylxhztgg3csa[153])(
                _rpapvadmm3z3c, _rs1nkdy7uaosi,
                ((math)["min"])(4.5, ((math)["max"])(2.25, _ry57vfglq3rga))
            );
            ((_rd6chb37aq77x)["oob"])[_rg1j45vbypbzn] = ((_rylxhztgg3csa[1])["oobZoneHit"])(
                (_rpapvadmm3z3c + (_rs1nkdy7uaosi * ((math)["min"])(
                    4.5, ((math)["max"])((5781 - 5779), _ry57vfglq3rga)
                ))), 2.5
            )
        else
            ((_rd6chb37aq77x)["floorOk"])[_rg1j45vbypbzn] = false;
            ((_rd6chb37aq77x)["oob"])[_rg1j45vbypbzn] = false
        end
    end;
    return _rd6chb37aq77x
end;
(_rylxhztgg3csa[158])["get"] = function(_rfmf2nk71aogk, _rm5ax1xmp7uqc)
    _rm5ax1xmp7uqc = (_rm5ax1xmp7uqc or (_rylxhztgg3csa[158])["HORIZON"]);
    local _rlbt8n6qkfz2p = (_rylxhztgg3csa[158])["cache"];
    local _rttb6mwxgmrzk = (tick)();
    if (((((_rlbt8n6qkfz2p)["at"] < (12763 + -12763)) or ((_rlbt8n6qkfz2p)["horizon"] ~= _rm5ax1xmp7uqc)) or (((_rttb6mwxgmrzk - (_rlbt8n6qkfz2p)["at"])) >= 0.11)) or ((((((_rfmf2nk71aogk - (_rlbt8n6qkfz2p)["pos"])) * _rylxhztgg3csa[41])))["Magnitude"] >= 2.0)) then
        return ((_rylxhztgg3csa[158])["rebuild"])(_rfmf2nk71aogk, _rm5ax1xmp7uqc)
    end;
    return _rlbt8n6qkfz2p
end;
_rylxhztgg3csa[159] = function(
    _ral0r2gf5kz4g, _rm48fwxhemk99, _r6dmm0b5yhtzh, _rscnwwktdii5n, _r7npvcku4duz5
)
    _r7npvcku4duz5 = (_r7npvcku4duz5 or (_rylxhztgg3csa[158])["HORIZON"]);
    local _rp0yl14w0xc3d = (tick)();
    local _rwxdcg8w2k5ar = ((_rylxhztgg3csa[158])["get"])(_ral0r2gf5kz4g, _r7npvcku4duz5);
    local _rhjmqivoth4ld = (_rylxhztgg3csa[158])["state"];
    (_rylxhztgg3csa[57])(nil);
    local _r5ndpao2pdjdu = (_rylxhztgg3csa[152])(_ral0r2gf5kz4g, _rm48fwxhemk99, _r7npvcku4duz5);
    local _roo7h6437st6z = (((((_rhjmqivoth4ld)["dir"] and (((_rp0yl14w0xc3d - (_rhjmqivoth4ld)["at"])) < 0.45))) and (_rhjmqivoth4ld)["dir"]) or nil);
    local _r40nsi0y7rz6z = ((Vector3)["new"])(
        (-(_r6dmm0b5yhtzh)["Z"]), (58424 + -58424), (_r6dmm0b5yhtzh)["X"]
    );
    local _ru82ow8o0qeex = ((_rhjmqivoth4ld)["side"] or (45963 - 45962));
    local _rnucyybt8omm2, _rdrvwf4bynj2d, _rf7a4pos9s7ru =
        _rm48fwxhemk99, (-(math)["huge"]), _r5ndpao2pdjdu;
    local _r51dyyif12lg8 = (10317 + -10218);
    for _r78x4xwglc3ep = (47042 - 47042), (_rylxhztgg3csa[158])["SECTORS"] do
        local _r69uwnz2vn62x, _r2vwzl4vzk1ll, _rodecltlrho4m, _r2hkmooi2g4yh;
        if (_r78x4xwglc3ep == (58510 + -58510)) then
            _r69uwnz2vn62x = _rm48fwxhemk99;
            _r2vwzl4vzk1ll = _r5ndpao2pdjdu;
            _rodecltlrho4m = ((_r2vwzl4vzk1ll < 1.5) or (_rylxhztgg3csa[153])(
                _ral0r2gf5kz4g, _r69uwnz2vn62x,
                ((math)["min"])(4.5, ((math)["max"])(2.25, _r2vwzl4vzk1ll))
            ));
            _r2hkmooi2g4yh = ((_rylxhztgg3csa[1])["oobZoneHit"])(
                (_ral0r2gf5kz4g + (_r69uwnz2vn62x * ((math)["min"])(
                    4.5, ((math)["max"])((48546 + -48544), _r2vwzl4vzk1ll)
                ))), 2.5
            )
        else
            _r69uwnz2vn62x = ((_rylxhztgg3csa[158])["dirs"])[_r78x4xwglc3ep];
            _r2vwzl4vzk1ll, _rodecltlrho4m, _r2hkmooi2g4yh =
                ((_rwxdcg8w2k5ar)["clear"])[_r78x4xwglc3ep],
                ((_rwxdcg8w2k5ar)["floorOk"])[_r78x4xwglc3ep],
                ((_rwxdcg8w2k5ar)["oob"])[_r78x4xwglc3ep]
        end;
        if (_r2vwzl4vzk1ll < _r51dyyif12lg8) then
            _r51dyyif12lg8 = _r2vwzl4vzk1ll
        end;
        local _rd22x1me10jcl = (((math)["min"])(_r2vwzl4vzk1ll, 4.2) * 0.9);
        if (_r2vwzl4vzk1ll < 4.2) then
            _rd22x1me10jcl -= ((((4.2 - _r2vwzl4vzk1ll)) * ((4.2 - _r2vwzl4vzk1ll))) * 0.9)
        end;
        if (_r2vwzl4vzk1ll < 2.2) then
            _rd22x1me10jcl -= (16299 + -16279)
        end;
        local _ra0cd41yp97xg = (((_rd22x1me10jcl + ((_r69uwnz2vn62x):Dot(_rm48fwxhemk99) * 4.5)) + ((_r69uwnz2vn62x):Dot(
            _r6dmm0b5yhtzh
        ) * 2.2)) + (((_r69uwnz2vn62x):Dot(_r40nsi0y7rz6z) * _ru82ow8o0qeex) * 0.9));
        if _roo7h6437st6z then
            _ra0cd41yp97xg += ((_r69uwnz2vn62x):Dot(_roo7h6437st6z) * 2.8)
        end;
        if (not _rodecltlrho4m) then
            _ra0cd41yp97xg -= (36421 - 36395)
        end;
        if _r2hkmooi2g4yh then
            _ra0cd41yp97xg -= (45639 - 45603)
        end;
        if (_ra0cd41yp97xg > _rdrvwf4bynj2d) then
            _rnucyybt8omm2, _rdrvwf4bynj2d, _rf7a4pos9s7ru =
                _r69uwnz2vn62x, _ra0cd41yp97xg, _r2vwzl4vzk1ll
        end
    end;
    local _r49tirmvcqj73 = (((_rnucyybt8omm2):Dot(_rm48fwxhemk99) > 0.92) and (_rf7a4pos9s7ru >= 3.4));
    if (not _r49tirmvcqj73) then
        if (_rhjmqivoth4ld)["lastDirect"] then
            local _rliq7xzybj5uz = (_rylxhztgg3csa[149])(
                _rm48fwxhemk99, ((math)["rad"])((46138 - 46083))
            );
            local _r7gpxi5l9vby5 = (_rylxhztgg3csa[149])(
                _rm48fwxhemk99, ((math)["rad"])((-(10085 + -10030)))
            );
            local _r3v6l26zdv167 = (_rylxhztgg3csa[152])(
                _ral0r2gf5kz4g, _rliq7xzybj5uz, (12887 + -12877)
            );
            local _rgpz9xr5vz1i = (_rylxhztgg3csa[152])(
                _ral0r2gf5kz4g, _r7gpxi5l9vby5, (28582 + -28572)
            );
            if ((((math)["abs"])((_r3v6l26zdv167 - _rgpz9xr5vz1i)) > 1.0) and (((math)["max"])(
                _r3v6l26zdv167, _rgpz9xr5vz1i
            ) > 3.0)) then
                local _rx06oqcrnt9vv = (((_r3v6l26zdv167 > _rgpz9xr5vz1i) and _rliq7xzybj5uz) or _r7gpxi5l9vby5);
                (_rhjmqivoth4ld)["side"] = ((((_rx06oqcrnt9vv):Dot(_r40nsi0y7rz6z) >= (27320 - 27320)) and (12465 - 12464)) or (-(57007 - 57006)))
            end;
            (_rhjmqivoth4ld)["bestGoalDist"] = _rscnwwktdii5n;
            (_rhjmqivoth4ld)["bestAt"] = _rp0yl14w0xc3d
        end;
        if _rscnwwktdii5n then
            if ((not (_rhjmqivoth4ld)["bestGoalDist"]) or (_rscnwwktdii5n < ((_rhjmqivoth4ld)["bestGoalDist"] - 1.5))) then
                (_rhjmqivoth4ld)["bestGoalDist"] = _rscnwwktdii5n;
                (_rhjmqivoth4ld)["bestAt"] = _rp0yl14w0xc3d
            end
        else
            (_rhjmqivoth4ld)["bestAt"] = _rp0yl14w0xc3d
        end;
        if (((_rp0yl14w0xc3d - (((_rhjmqivoth4ld)["bestAt"] or _rp0yl14w0xc3d))) > 3.0) and (_rp0yl14w0xc3d >= (((_rhjmqivoth4ld)["flipAt"] or (9706 + -9706))))) then
            (_rhjmqivoth4ld)["side"] = (-(((_rhjmqivoth4ld)["side"] or (34075 + -34074))));
            (_rhjmqivoth4ld)["flipAt"] = (_rp0yl14w0xc3d + 3.5);
            (_rhjmqivoth4ld)["bestAt"] = _rp0yl14w0xc3d;
            (_rhjmqivoth4ld)["dir"] = nil
        end
    else
        (_rhjmqivoth4ld)["bestGoalDist"] = _rscnwwktdii5n;
        (_rhjmqivoth4ld)["bestAt"] = _rp0yl14w0xc3d;
        if (not (_rhjmqivoth4ld)["lastDirect"]) then
            (_rhjmqivoth4ld)["dir"] = nil
        end
    end;
    (_rhjmqivoth4ld)["lastDirect"] = _r49tirmvcqj73;
    (_rhjmqivoth4ld)["dir"], (_rhjmqivoth4ld)["at"] = _rnucyybt8omm2, _rp0yl14w0xc3d;
    _rylxhztgg3csa[156], _rylxhztgg3csa[157] = _rnucyybt8omm2, _rp0yl14w0xc3d;
    return _rnucyybt8omm2, _r5ndpao2pdjdu, _rf7a4pos9s7ru, _r51dyyif12lg8
end;
_rylxhztgg3csa[160] = function(_rmhscxgofl0c, _rsp76xtkf1h38)
    _rsp76xtkf1h38 = (_rsp76xtkf1h38 or (47444 + -47430));
    local _rgcyeyf6ui5xt = (_rmhscxgofl0c)["Position"];
    local _ryy8rqe9scrog = ((_rylxhztgg3csa[158])["get"])(_rgcyeyf6ui5xt);
    local _rkebfnvd8dt9k, _rt2zkeavrpqy3 = nil, (-(math)["huge"]);
    local _rj6xl3lh917ty = (tick)();
    for _rgnzyqwpm7myp = (62530 - 62529), (_rylxhztgg3csa[158])["SECTORS"] do
        local _rnpi281h3aa7p, _r4r6uglphx4ku =
            ((_rylxhztgg3csa[158])["dirs"])[_rgnzyqwpm7myp],
            ((_ryy8rqe9scrog)["clear"])[_rgnzyqwpm7myp];
        local _rgn9qid2aa4zo = ((math)["min"])(_r4r6uglphx4ku, _rsp76xtkf1h38);
        if (not ((_ryy8rqe9scrog)["floorOk"])[_rgnzyqwpm7myp]) then
            _rgn9qid2aa4zo = (_rgn9qid2aa4zo - (1084 - 1070))
        end;
        if ((_ryy8rqe9scrog)["oob"])[_rgnzyqwpm7myp] then
            _rgn9qid2aa4zo = (_rgn9qid2aa4zo - (31412 + -31392))
        end;
        if (_rylxhztgg3csa[156] and ((_rj6xl3lh917ty - _rylxhztgg3csa[157]) < 0.6)) then
            _rgn9qid2aa4zo = (_rgn9qid2aa4zo + ((_rnpi281h3aa7p):Dot(_rylxhztgg3csa[156]) * 2.0))
        end;
        if (_rgn9qid2aa4zo > _rt2zkeavrpqy3) then
            _rkebfnvd8dt9k, _rt2zkeavrpqy3 = _rnpi281h3aa7p, _rgn9qid2aa4zo
        end
    end;
    return _rkebfnvd8dt9k
end;
_rylxhztgg3csa[161] = function(
    _raqnv9ws1r8rd, _rfc98dtzmwwz, _rn20p31vjo5vl, _rg1rdqnjupxeh, _rkq8im2b64nzu, _ruoun77c7zv2n
)
    local _rxtwhdfa7926y = (((_rfc98dtzmwwz - (_raqnv9ws1r8rd)["Position"])) * _rylxhztgg3csa[41]);
    local _r8l7ihb4r3r3 = (_rxtwhdfa7926y)["Magnitude"];
    local _ryw0s1jfg8nfr = (((_r8l7ihb4r3r3 > 0.05) and (_rxtwhdfa7926y)["Unit"]) or (Vector3)["zero"]);
    local _rulw328wzhkwu = (((Vector3)["new"])(
        (-(_ryw0s1jfg8nfr)["Z"]), (18318 + -18318), (_ryw0s1jfg8nfr)["X"]
    ) * _rylxhztgg3csa[114]);
    local _rjnlcnn6rgmux = ((Vector3)["new"])(
        (-(_ryw0s1jfg8nfr)["Z"]), (19822 - 19822), (_ryw0s1jfg8nfr)["X"]
    );
    local _ruao6zqjd171h = (tick)();
    local _rherqjf45xsyd = (_rylxhztgg3csa[59])["heat"];
    local _rqsetijs1tlhp, _ra392riok9v3j =
        (0.85 + (0.10 * _rherqjf45xsyd)), (0.5 - (0.15 * _rherqjf45xsyd));
    if _rkq8im2b64nzu then
        _rqsetijs1tlhp, _ra392riok9v3j =
            (0.5 + (0.30 * _rherqjf45xsyd)), (0.8 - (0.25 * _rherqjf45xsyd))
    end;
    local _r5ym9salhuske = (_rylxhztgg3csa[1])["moveBand"];
    if ((not _r5ym9salhuske) or (((((_r5ym9salhuske)["target"] - _rfc98dtzmwwz)))["Magnitude"] > (40383 + -40371))) then
        _r5ym9salhuske = {["target"] = _rfc98dtzmwwz, ["mode"] = "hold"};
        (_rylxhztgg3csa[1])["moveBand"] = _r5ym9salhuske
    end;
    if (_r8l7ihb4r3r3 > _rg1rdqnjupxeh) then
        (_r5ym9salhuske)["mode"] = "push"
    elseif (((_r5ym9salhuske)["mode"] == "push") and (_r8l7ihb4r3r3 < (_rg1rdqnjupxeh * 0.9))) then
        (_r5ym9salhuske)["mode"] = "hold"
    end;
    if (_r8l7ihb4r3r3 < _rn20p31vjo5vl) then
        (_r5ym9salhuske)["mode"] = "back"
    elseif (((_r5ym9salhuske)["mode"] == "back") and (_r8l7ihb4r3r3 > (_rn20p31vjo5vl * 1.15))) then
        (_r5ym9salhuske)["mode"] = "hold"
    end;
    if (((_r5ym9salhuske)["mode"] == "back") and (_r8l7ihb4r3r3 > (_rg1rdqnjupxeh * 1.05))) then
        (_r5ym9salhuske)["mode"] = "hold"
    end;
    local _rm4zwljknusza;
    if _ruoun77c7zv2n then
        _rm4zwljknusza = _ryw0s1jfg8nfr
    elseif ((_r5ym9salhuske)["mode"] == "push") then
        _rm4zwljknusza = ((_ryw0s1jfg8nfr * _rqsetijs1tlhp) + (_rulw328wzhkwu * _ra392riok9v3j))
    elseif ((_r5ym9salhuske)["mode"] == "back") then
        _rm4zwljknusza = (((-_ryw0s1jfg8nfr) * 0.55) + (_rulw328wzhkwu * 0.7))
    else
        _rm4zwljknusza = (_rulw328wzhkwu + (_ryw0s1jfg8nfr * (((_rylxhztgg3csa[1])["rangeBias"] or 0.1))))
    end;
    _rm4zwljknusza = ((((_rm4zwljknusza)["Magnitude"] > 0.05) and (_rm4zwljknusza)["Unit"]) or _ryw0s1jfg8nfr);
    (_rylxhztgg3csa[57])(nil);
    local _ryt91tsowya3n = (_raqnv9ws1r8rd)["Position"];
    _rm4zwljknusza = (_rylxhztgg3csa[155])(
        (_raqnv9ws1r8rd)["Position"], _rm4zwljknusza, (60335 - 60328)
    );
    if ((_rylxhztgg3csa[1])["oobZoneHit"])(
        ((_raqnv9ws1r8rd)["Position"] + (_rm4zwljknusza * 4.5)), (27738 + -27735)
    ) then
        local _rwi2fk9bf26ya, _rg4za5zddgkje = nil, (-(math)["huge"]);
        for _rji6noufbknnl = (48598 + -48598), (21082 + -21067) do
            local _rqshednmtps1x = ((_rji6noufbknnl * (math)["pi"]) / (22217 + -22209));
            local _rutervrmv7t9w = ((Vector3)["new"])(
                ((math)["cos"])(_rqshednmtps1x), (15547 - 15547), ((math)["sin"])(_rqshednmtps1x)
            );
            if ((not ((_rylxhztgg3csa[1])["oobZoneHit"])(
                ((_raqnv9ws1r8rd)["Position"] + (_rutervrmv7t9w * 4.5)), (61292 + -61289)
            )) and (_rylxhztgg3csa[154])((_raqnv9ws1r8rd)["Position"], _rutervrmv7t9w)) then
                local _rv7hit2328tay = (((_rutervrmv7t9w):Dot(_rm4zwljknusza) * (10542 - 10540)) + (_rutervrmv7t9w):Dot(
                    _ryw0s1jfg8nfr
                ));
                if (_rv7hit2328tay > _rg4za5zddgkje) then
                    _rwi2fk9bf26ya, _rg4za5zddgkje = _rutervrmv7t9w, _rv7hit2328tay
                end
            end
        end;
        if _rwi2fk9bf26ya then
            _rm4zwljknusza = _rwi2fk9bf26ya
        end
    end;
    if (((#_rylxhztgg3csa[86]) > (31740 - 31740)) and ((_ryw0s1jfg8nfr)["Magnitude"] > 0.05)) then
        local _rokvp2oorpab6, _rl4wicrh4w728 = (Vector3)["zero"], (16417 - 16417);
        local _r5nin9gatnyq7 = false;
        for _rd06h0iu2880v, _re53zon3t6p7y in (ipairs)(_rylxhztgg3csa[86]) do
            if (_re53zon3t6p7y)["pos"] then
                local _r502ynm6amqke = ((_rylxhztgg3csa[96])[(_re53zon3t6p7y)["kind"]] or (_rylxhztgg3csa[96])["generic"]);
                local _re8bl32z2ykvg = ((((((_re53zon3t6p7y)["radius"] or (_r502ynm6amqke)["radius"])) + (((_re53zon3t6p7y)["spread"] or (51379 + -51379)))) + (_r502ynm6amqke)["margin"]) + (((_rkq8im2b64nzu and 2.5) or (29759 + -29759))));
                local _rdk1xianmwdh9 = ((((_raqnv9ws1r8rd)["Position"] - (_re53zon3t6p7y)["pos"])) * _rylxhztgg3csa[41]);
                local _rh76shosgdyai = (_rdk1xianmwdh9)["Magnitude"];
                if (_rh76shosgdyai < _re8bl32z2ykvg) then
                    local _ryll6dh8kn2uu = (((_rh76shosgdyai > 0.05) and (_rdk1xianmwdh9)["Unit"]) or (((Vector3)["new"])(
                        (-(_ryw0s1jfg8nfr)["Z"]), (60969 - 60969), (_ryw0s1jfg8nfr)["X"]
                    ) * _rylxhztgg3csa[111]));
                    local _rb3lmsffqz9ah = (((63873 + -63872) - (_rh76shosgdyai / _re8bl32z2ykvg)));
                    _rb3lmsffqz9ah = ((_rb3lmsffqz9ah * _rb3lmsffqz9ah) + 0.2);
                    if ((_r502ynm6amqke)["severity"] == "high") then
                        _rb3lmsffqz9ah = (_rb3lmsffqz9ah * 2.2)
                    end;
                    _rokvp2oorpab6 += (_ryll6dh8kn2uu * _rb3lmsffqz9ah);
                    _rl4wicrh4w728 = ((math)["max"])(_rl4wicrh4w728, _rb3lmsffqz9ah)
                elseif ((_ruao6zqjd171h >= _rylxhztgg3csa[113]) and (_rh76shosgdyai < (_re8bl32z2ykvg + (46253 - 46223)))) then
                    local _r2315xlxkpncz = ((((_re53zon3t6p7y)["pos"] - (_raqnv9ws1r8rd)["Position"])) * _rylxhztgg3csa[41]);
                    local _rnix1nt4n54f4 = (_r2315xlxkpncz)["Magnitude"];
                    if (_rnix1nt4n54f4 > 0.05) then
                        local _rcck4k5nown8t = (_r2315xlxkpncz)["Unit"];
                        local _rf5g50wy61zs1 = (_rcck4k5nown8t):Dot(_ryw0s1jfg8nfr);
                        local _r5r5o97y2lbxi = (_rnix1nt4n54f4 * ((math)["abs"])(
                            (((_rcck4k5nown8t)["X"] * (_ryw0s1jfg8nfr)["Z"]) - ((_rcck4k5nown8t)["Z"] * (_ryw0s1jfg8nfr)["X"]))
                        ));
                        if ((_rf5g50wy61zs1 > 0.55) and (_r5r5o97y2lbxi < _re8bl32z2ykvg)) then
                            _r5nin9gatnyq7 = true;
                            local _rphf5fijpwe8o = ((((_r502ynm6amqke)["severity"] == "high") and 1.4) or 0.55);
                            local _ra3dxqhfzhia3 = (((Vector3)["new"])(
                                (-(_ryw0s1jfg8nfr)["Z"]), (50621 - 50621), (_ryw0s1jfg8nfr)["X"]
                            ) * _rylxhztgg3csa[111]);
                            local _rw3ygfnph1gdf = (_ryw0s1jfg8nfr + (_ra3dxqhfzhia3 * _rphf5fijpwe8o));
                            if ((_rw3ygfnph1gdf)["Magnitude"] > 0.05) then
                                _rm4zwljknusza = (_rw3ygfnph1gdf)["Unit"]
                            end;
                            break
                        end
                    end
                end
            end
        end;
        if _r5nin9gatnyq7 then
            _rylxhztgg3csa[113] = (_ruao6zqjd171h + (57707 + -57705));
            _rylxhztgg3csa[114] = _rylxhztgg3csa[111]
        end;
        if (_rl4wicrh4w728 > (28055 - 28055)) then
            local _rylhqtyi9j6v7 = (_rm4zwljknusza + ((_rokvp2oorpab6)["Unit"] * ((math)["min"])(
                (_rl4wicrh4w728 * 1.5), (33011 - 33008)
            )));
            if ((_rylhqtyi9j6v7)["Magnitude"] > 0.05) then
                _rm4zwljknusza = (_rylhqtyi9j6v7)["Unit"]
            end
        end
    end;
    local _rr0s2pqsu3gwc, _rb0wi0j291jwn, _r316abrvisrxb;
    _rm4zwljknusza, _rr0s2pqsu3gwc, _rb0wi0j291jwn, _r316abrvisrxb = (_rylxhztgg3csa[159])(
        _ryt91tsowya3n, _rm4zwljknusza, _ryw0s1jfg8nfr, _r8l7ihb4r3r3
    );
    _rylxhztgg3csa[112] = (_rr0s2pqsu3gwc < (_rylxhztgg3csa[28])["WALL_DIST"]);
    if (_rb0wi0j291jwn < 3.0) then
        _rylxhztgg3csa[116] = ((math)["max"])(_rylxhztgg3csa[116], (_ruao6zqjd171h + 0.12))
    end;
    if (not _rylxhztgg3csa[112]) then
        local _rxjwgwaswg2a = (workspace):Raycast(
            (_ryt91tsowya3n - ((Vector3)["new"])((18587 - 18587), 1.4, (57638 - 57638))),
            (_rm4zwljknusza * (_rylxhztgg3csa[28])["WALL_DIST"]), _rylxhztgg3csa[55]
        );
        if (_rxjwgwaswg2a and (((_rxjwgwaswg2a)["Normal"])["Y"] < _rylxhztgg3csa[150])) then
            (_rylxhztgg3csa[7])((_rylxhztgg3csa[11])["Jump"], _rylxhztgg3csa[11])
        end
    end;
    return _rm4zwljknusza
end;
_rylxhztgg3csa[162] = false;
_rylxhztgg3csa[163] = false;
_rylxhztgg3csa[164] = (32562 - 32562);
_rylxhztgg3csa[165] = (7100 + -7100);
_rylxhztgg3csa[166] = "primary";
_rylxhztgg3csa[167] = nil;
_rylxhztgg3csa[168] = (34166 - 34166);
_rylxhztgg3csa[169] = (11535 - 11535);
_rylxhztgg3csa[170] = ((tick)() + (50849 - 50829));
_rylxhztgg3csa[171] = nil;
_rylxhztgg3csa[172] = nil;
_rylxhztgg3csa[173] = (16164 - 16164);
_rylxhztgg3csa[174] = function(_ria6cze1lai78)
    if (_ria6cze1lai78 == _rylxhztgg3csa[162]) then
        return
    end;
    _rylxhztgg3csa[162] = _ria6cze1lai78;
    if _ria6cze1lai78 then
        _rylxhztgg3csa[173] = (tick)()
    end;
    (_rylxhztgg3csa[7])(
        (_rylxhztgg3csa[11])["EquippedItemInput"], _rylxhztgg3csa[11],
        ((_ria6cze1lai78 and "StartAiming") or "FinishAiming")
    )
end;
_rylxhztgg3csa[175] = function()
    if _rylxhztgg3csa[163] then
        _rylxhztgg3csa[163] = false;
        (_rylxhztgg3csa[7])(
            (_rylxhztgg3csa[11])["EquippedItemInput"], _rylxhztgg3csa[11], "FinishShooting"
        )
    end
end;
_rylxhztgg3csa[176] = (38742 + -38742);
_rylxhztgg3csa[177] = (32552 - 32552);
_rylxhztgg3csa[178] = (8483 + -8483);
_rylxhztgg3csa[179] = nil;
_rylxhztgg3csa[180] = nil;
_rylxhztgg3csa[181] = nil;
_rylxhztgg3csa[182] = function(_rvohkvua5n72m)
    local _rxfmjpbodp1oc = (tick)();
    if (_rxfmjpbodp1oc < _rylxhztgg3csa[176]) then
        return false
    end;
    _rylxhztgg3csa[176] = (_rxfmjpbodp1oc + 1.2);
    (_rylxhztgg3csa[175])();
    (_rylxhztgg3csa[174])(false);
    (_rylxhztgg3csa[7])(
        ((_rylxhztgg3csa[11])["LocalFighter"])["EquipItem"], (_rylxhztgg3csa[11])["LocalFighter"],
        _rvohkvua5n72m
    );
    return true
end;
_rylxhztgg3csa[183] = function(_rbgjlujs1x5o, _ry7orgy1qiocl)
    local _rmvhmwcwl44no = (_rbgjlujs1x5o)["Info"];
    local _r2ezyia7xsym6 = ((_rmvhmwcwl44no)["ThrowForceMin"] or (29455 - 29425));
    local _rj2ashkleqzx9 = ((_rmvhmwcwl44no)["ThrowForceMax"] or (56408 - 56288));
    local _r7xu1lr5v28j8 = ((_rmvhmwcwl44no)["ThrowMaxChargeTime"] or (34452 - 34451));
    local _rgn2qzd3qvzbj = (((workspace)["Gravity"] * 0.5) * (((_rmvhmwcwl44no)["ThrowGravity"] or (49610 - 49609))));
    local _rqx6moeoyo0ju = (((_ry7orgy1qiocl < (39159 + -39124)) and ((math)["rad"])(
        (50797 + -50765)
    )) or ((math)["rad"])((17654 - 17609)));
    local _rxe5l1oh9kpby = ((math)["sqrt"])(
        ((math)["max"])(
            ((_ry7orgy1qiocl * _rgn2qzd3qvzbj) / ((math)["sin"])(((49087 - 49085) * _rqx6moeoyo0ju))),
            (15366 + -15365)
        )
    );
    if (_rxe5l1oh9kpby > (_rj2ashkleqzx9 * 1.05)) then
        return nil, _rqx6moeoyo0ju
    end;
    local _rvdtl7t6cezt7 = ((math)["clamp"])(
        (((_rxe5l1oh9kpby - _r2ezyia7xsym6)) / ((math)["max"])(
            (_rj2ashkleqzx9 - _r2ezyia7xsym6), (31133 - 31132)
        )), 0.06, (54078 - 54077)
    );
    local _rnwtg5pw825fj = (_rvdtl7t6cezt7 * _r7xu1lr5v28j8);
    if ((_rmvhmwcwl44no)["CanCook"] and (_rmvhmwcwl44no)["DetonateDelay"]) then
        _rnwtg5pw825fj = ((math)["min"])(_rnwtg5pw825fj, ((_rmvhmwcwl44no)["DetonateDelay"] - 0.25))
    end;
    return ((math)["max"])(_rnwtg5pw825fj, 0.08), _rqx6moeoyo0ju
end;
_rylxhztgg3csa[184] = function(_rk4nyd159v8y, _r2zcezlz3rr43)
    local _rtmvzvof163ez, _r8m8ss3k1njfh;
    if (((_rylxhztgg3csa[29])(_rk4nyd159v8y))["throwable"] == "pop") then
        _rtmvzvof163ez, _r8m8ss3k1njfh = 0.15, ((math)["rad"])((22130 + -22060))
    else
        _rtmvzvof163ez, _r8m8ss3k1njfh = (_rylxhztgg3csa[183])(
            _rk4nyd159v8y, (_r2zcezlz3rr43)["dist"]
        );
        if (not _rtmvzvof163ez) then
            return false
        end
    end;
    _rylxhztgg3csa[172] = {
        ["phase"] = "equip", ["until_"] = ((tick)() + 0.45), ["startedAt"] = (tick)(),
        ["charge"] = _rtmvzvof163ez, ["theta"] = _r8m8ss3k1njfh, ["item"] = _rk4nyd159v8y
    };
    (_rylxhztgg3csa[25])["mode"] = "utility";
    _rylxhztgg3csa[176] = (30424 + -30424);
    (_rylxhztgg3csa[182])((63223 - 63219));
    return true
end;
_rylxhztgg3csa[185] = function(_r33nafmp57cqt, _r12ufqq1y3xl4, _re6e6ilslr79m)
    local _rrp5req5dj8t5 = _rylxhztgg3csa[172];
    if (not _rrp5req5dj8t5) then
        return
    end;
    if ((_rrp5req5dj8t5)["phase"] ~= "recover") then
        local _r6vv6nrvi9oe = (((tick)() < _rylxhztgg3csa[76]) or (((_r33nafmp57cqt and (_r33nafmp57cqt)["visible"]) and ((_r33nafmp57cqt)["dist"] < (57473 + -57443)))));
        if ((((not _r33nafmp57cqt) or (not ((_r33nafmp57cqt)["root"])["Parent"]))) or _r6vv6nrvi9oe) then
            if ((_rrp5req5dj8t5)["phase"] == "charge") then
                _rylxhztgg3csa[163] = false;
                (_rylxhztgg3csa[7])(
                    (_rylxhztgg3csa[11])["EquippedItemInput"], _rylxhztgg3csa[11], "FinishShooting"
                )
            end;
            _rylxhztgg3csa[172] = nil;
            (_rylxhztgg3csa[25])["mode"] = _rylxhztgg3csa[166];
            _rylxhztgg3csa[176] = (25517 - 25517);
            (_rylxhztgg3csa[182])(
                (((_rylxhztgg3csa[166] == "primary") and (1136 + -1135)) or (42266 - 42264))
            );
            return
        end
    end;
    if ((_rrp5req5dj8t5)["phase"] == "equip") then
        if (_r12ufqq1y3xl4 >= (_rrp5req5dj8t5)["until_"]) then
            local _rn8xyqqonzi4l = (_rylxhztgg3csa[11])["LocalFighter"];
            if (_rn8xyqqonzi4l and ((_rn8xyqqonzi4l)["EquippedItem"] == (_rrp5req5dj8t5)["item"])) then
                if ((_rrp5req5dj8t5)["item"])["_is_throwing"] then
                    (_rrp5req5dj8t5)["phase"] = "charge";
                    (_rrp5req5dj8t5)["until_"] = ((tick)() + (_rrp5req5dj8t5)["charge"]);
                    _rylxhztgg3csa[163] = true
                elseif (_r12ufqq1y3xl4 > ((_rrp5req5dj8t5)["startedAt"] + 2.5)) then
                    _rylxhztgg3csa[172] = nil;
                    (_rylxhztgg3csa[25])["mode"] = _rylxhztgg3csa[166];
                    _rylxhztgg3csa[176] = (30517 - 30517);
                    (_rylxhztgg3csa[182])(
                        (((_rylxhztgg3csa[166] == "primary") and (21223 - 21222)) or (56221 + -56219))
                    )
                else
                    (_rylxhztgg3csa[7])(
                        (_rylxhztgg3csa[11])["EquippedItemInput"], _rylxhztgg3csa[11],
                        "StartShooting"
                    )
                end
            else
                _rylxhztgg3csa[172] = nil;
                (_rylxhztgg3csa[25])["mode"] = _rylxhztgg3csa[166];
                (_rylxhztgg3csa[182])(
                    (((_rylxhztgg3csa[166] == "primary") and (22854 + -22853)) or (8327 - 8325))
                )
            end
        end
    elseif ((_rrp5req5dj8t5)["phase"] == "charge") then
        if (_r33nafmp57cqt and ((_r33nafmp57cqt)["root"])["Parent"]) then
            local _r4066vnsq281 = (((workspace)["CurrentCamera"])["CFrame"])["Position"];
            local _rpv7dbufplfg0 = ((((_r33nafmp57cqt)["lastKnown"] - _r4066vnsq281)) * ((Vector3)["new"])(
                (24498 + -24497), (62873 + -62873), (38785 - 38784)
            ));
            local _rj7zhjnfd3rd3 = ((((_rpv7dbufplfg0)["Magnitude"] > 0.05) and ((math)["atan2"])(
                (-((_rpv7dbufplfg0)["Unit"])["X"]), (-((_rpv7dbufplfg0)["Unit"])["Z"])
            )) or ((_rylxhztgg3csa[13])["Rotation"])["Y"]);
            local _rvk7kx1xyesd = (_rylxhztgg3csa[13])["Rotation"];
            local _rlznq4dl5t0b = ((math)["clamp"])(
                (_re6e6ilslr79m * (15075 + -15065)), (50560 + -50560), (34905 + -34904)
            );
            (_rylxhztgg3csa[13]):SetRotation(
                ((Vector2)["new"])(
                    ((_rvk7kx1xyesd)["X"] + ((((_rrp5req5dj8t5)["theta"] - (_rvk7kx1xyesd)["X"])) * _rlznq4dl5t0b)),
                    ((_rvk7kx1xyesd)["Y"] + ((_rylxhztgg3csa[42])(
                        (_rj7zhjnfd3rd3 - (_rvk7kx1xyesd)["Y"])
                    ) * _rlznq4dl5t0b))
                )
            )
        end;
        if (not ((_rrp5req5dj8t5)["item"])["_is_throwing"]) then
            (_rrp5req5dj8t5)["until_"] = ((tick)() + (_rrp5req5dj8t5)["charge"]);
            (_rylxhztgg3csa[7])(
                (_rylxhztgg3csa[11])["EquippedItemInput"], _rylxhztgg3csa[11], "StartShooting"
            )
        elseif (_r12ufqq1y3xl4 >= (_rrp5req5dj8t5)["until_"]) then
            _rylxhztgg3csa[163] = false;
            (_rylxhztgg3csa[7])(
                (_rylxhztgg3csa[11])["EquippedItemInput"], _rylxhztgg3csa[11], "FinishShooting"
            );
            (_rrp5req5dj8t5)["phase"] = "recover";
            (_rrp5req5dj8t5)["until_"] = (_r12ufqq1y3xl4 + 0.35)
        end
    elseif ((_rrp5req5dj8t5)["phase"] == "recover") then
        if (_r12ufqq1y3xl4 >= (_rrp5req5dj8t5)["until_"]) then
            _rylxhztgg3csa[172] = nil;
            (_rylxhztgg3csa[25])["mode"] = _rylxhztgg3csa[166];
            _rylxhztgg3csa[176] = (65378 - 65378);
            (_rylxhztgg3csa[182])(
                (((_rylxhztgg3csa[166] == "primary") and (2832 - 2831)) or (60746 - 60744))
            );
            _rylxhztgg3csa[170] = (((tick)() + (_rylxhztgg3csa[28])["THROW_COOLDOWN_MIN"]) + (((math)["random"])(
            ) * (((_rylxhztgg3csa[28])["THROW_COOLDOWN_MAX"] - (_rylxhztgg3csa[28])["THROW_COOLDOWN_MIN"]))))
        end
    end
end;
(_rylxhztgg3csa[1])["aim"] = {["key"] = nil};
_rylxhztgg3csa[186] = {
    ["slowP"] = (13805 - 13805), ["slowY"] = (5039 - 5039), ["tgtP"] = (40029 + -40029),
    ["tgtY"] = (22668 - 22668), ["tremP"] = (53202 - 53202), ["tremY"] = (23021 + -23021),
    ["tgtTremP"] = (42365 - 42365), ["tgtTremY"] = (7708 - 7708), ["driftP"] = (65069 - 65069),
    ["driftY"] = (44745 - 44745), ["holdP"] = (46781 - 46781), ["holdY"] = (58258 - 58258),
    ["nextPollAt"] = (2982 + -2982), ["nextSlowAt"] = (9961 - 9961),
    ["nextTremAt"] = (18325 + -18325), ["prevGoalP"] = nil, ["prevGoalY"] = nil
};
_rylxhztgg3csa[187] = function()
    return (((((((math)["random"])() + ((math)["random"])()) + ((math)["random"])())) / 1.5) - (58064 - 58063))
end;
_rylxhztgg3csa[188] = function(_rs5xgyn7m8w6o, _rpwkbinsnsz6w, _r2cw0bgul8y79, _rq4pypkrwtpu)
    local _r8zs5xsferi2w = _rylxhztgg3csa[186];
    if (_rs5xgyn7m8w6o >= (_r8zs5xsferi2w)["nextSlowAt"]) then
        (_r8zs5xsferi2w)["nextSlowAt"] = ((_rs5xgyn7m8w6o + 0.55) + (((math)["random"])() * 1.35));
        (_r8zs5xsferi2w)["tgtY"] = ((_rylxhztgg3csa[187])() * 0.0036);
        (_r8zs5xsferi2w)["tgtP"] = ((_rylxhztgg3csa[187])() * 0.0022)
    end;
    local _rxu1mn5szhmif = ((43742 - 43741) - ((math)["exp"])(((-_rpwkbinsnsz6w) / 0.3)));
    (_r8zs5xsferi2w)["slowY"] += ((((_r8zs5xsferi2w)["tgtY"] - (_r8zs5xsferi2w)["slowY"])) * _rxu1mn5szhmif);
    (_r8zs5xsferi2w)["slowP"] += ((((_r8zs5xsferi2w)["tgtP"] - (_r8zs5xsferi2w)["slowP"])) * _rxu1mn5szhmif);
    if (_rs5xgyn7m8w6o >= (_r8zs5xsferi2w)["nextTremAt"]) then
        (_r8zs5xsferi2w)["nextTremAt"] = ((_rs5xgyn7m8w6o + 0.04) + (((math)["random"])() * 0.07));
        (_r8zs5xsferi2w)["tgtTremY"] = ((_rylxhztgg3csa[187])() * 0.001);
        (_r8zs5xsferi2w)["tgtTremP"] = ((_rylxhztgg3csa[187])() * 0.001)
    end;
    local _rbnake8mwnwbh = ((28161 - 28160) - ((math)["exp"])(((-_rpwkbinsnsz6w) / 0.035)));
    (_r8zs5xsferi2w)["tremY"] += ((((_r8zs5xsferi2w)["tgtTremY"] - (_r8zs5xsferi2w)["tremY"])) * _rbnake8mwnwbh);
    (_r8zs5xsferi2w)["tremP"] += ((((_r8zs5xsferi2w)["tgtTremP"] - (_r8zs5xsferi2w)["tremP"])) * _rbnake8mwnwbh);
    if ((_r8zs5xsferi2w)["prevGoalY"] and (_r8zs5xsferi2w)["prevGoalP"]) then
        local _rsig39k94x5gy = (_rylxhztgg3csa[42])((_rq4pypkrwtpu - (_r8zs5xsferi2w)["prevGoalY"]));
        local _rxllqdc6kreta = (_rylxhztgg3csa[42])(
            (_r2cw0bgul8y79 - (_r8zs5xsferi2w)["prevGoalP"])
        );
        if ((((math)["abs"])(_rsig39k94x5gy) > 0.25) or (((math)["abs"])(_rxllqdc6kreta) > 0.25)) then
            (_r8zs5xsferi2w)["driftY"] += ((math)["clamp"])(
                (_rsig39k94x5gy * 0.025), (-0.005), 0.005
            );
            (_r8zs5xsferi2w)["driftP"] += ((math)["clamp"])(
                (_rxllqdc6kreta * 0.025), (-0.005), 0.005
            )
        end
    end;
    (_r8zs5xsferi2w)["prevGoalY"], (_r8zs5xsferi2w)["prevGoalP"] = _rq4pypkrwtpu, _r2cw0bgul8y79;
    local _r659cx2j4nwni = ((math)["exp"])(((-_rpwkbinsnsz6w) / 0.1));
    (_r8zs5xsferi2w)["driftY"] *= _r659cx2j4nwni;
    (_r8zs5xsferi2w)["driftP"] *= _r659cx2j4nwni;
    if (_rs5xgyn7m8w6o >= (_r8zs5xsferi2w)["nextPollAt"]) then
        (_r8zs5xsferi2w)["nextPollAt"] = (_rs5xgyn7m8w6o + ((26093 + -26092) / (((43167 - 43082) + (((math)["random"])(
        ) * (56347 + -56292))))));
        (_r8zs5xsferi2w)["holdP"] = (((_r8zs5xsferi2w)["slowP"] + (_r8zs5xsferi2w)["tremP"]) + (_r8zs5xsferi2w)["driftP"]);
        (_r8zs5xsferi2w)["holdY"] = (((_r8zs5xsferi2w)["slowY"] + (_r8zs5xsferi2w)["tremY"]) + (_r8zs5xsferi2w)["driftY"])
    end;
    return
        ((math)["clamp"])((_r8zs5xsferi2w)["holdP"], (-0.018), 0.018),
        ((math)["clamp"])((_r8zs5xsferi2w)["holdY"], (-0.018), 0.018)
end;
(_rylxhztgg3csa[1])["smoothAim"] = function(
    _r53arw79m3kmd, _rd4nfp74pm63r, _r4l8sjgn1b4wi, _rjxf1b0fkqwkl, _rmm4yclahd98a
)
    local _rutcxvzsojzqd = (_rylxhztgg3csa[1])["aim"];
    local _r1xv925pko867 = (_rylxhztgg3csa[13])["Rotation"];
    local _ro1cmpnptvpri = ((os)["clock"])();
    _rjxf1b0fkqwkl = ((math)["clamp"])(
        _rjxf1b0fkqwkl, ((58391 + -58390) / (17349 + -17109)), ((15207 + -15206) / (33715 + -33695))
    );
    if ((((_rutcxvzsojzqd)["key"] ~= _r53arw79m3kmd) or ((_rutcxvzsojzqd)["time"] == nil)) or ((_ro1cmpnptvpri - (_rutcxvzsojzqd)["time"]) > 0.15)) then
        (_rutcxvzsojzqd)["key"] = _r53arw79m3kmd;
        (_rutcxvzsojzqd)["pitch"], (_rutcxvzsojzqd)["yaw"] =
            (_r1xv925pko867)["X"], (_r1xv925pko867)["Y"];
        (_rutcxvzsojzqd)["pitchRate"], (_rutcxvzsojzqd)["yawRate"] = (21975 - 21975), (11620 - 11620);
        (_rutcxvzsojzqd)["pitchOff"], (_rutcxvzsojzqd)["yawOff"] = (36962 + -36962), (65020 + -65020);
        (_rutcxvzsojzqd)["outPitch"], (_rutcxvzsojzqd)["outYaw"] =
            (_r1xv925pko867)["X"], (_r1xv925pko867)["Y"];
        (_rutcxvzsojzqd)["lastGoalP"], (_rutcxvzsojzqd)["lastGoalY"] = _rd4nfp74pm63r, _r4l8sjgn1b4wi;
        (_rutcxvzsojzqd)["goalSpeed"] = (24106 + -24106)
    end;
    (_rutcxvzsojzqd)["time"] = _ro1cmpnptvpri;
    (_rutcxvzsojzqd)["pitchOff"] += (_rylxhztgg3csa[42])(
        ((_r1xv925pko867)["X"] - (_rutcxvzsojzqd)["outPitch"])
    );
    (_rutcxvzsojzqd)["yawOff"] += (_rylxhztgg3csa[42])(
        ((_r1xv925pko867)["Y"] - (_rutcxvzsojzqd)["outYaw"])
    );
    local _ra4qmfkzwztq = (_rylxhztgg3csa[42])((_r4l8sjgn1b4wi - (_rutcxvzsojzqd)["lastGoalY"]));
    local _r383g1bcsgib0 = (_rylxhztgg3csa[42])((_rd4nfp74pm63r - (_rutcxvzsojzqd)["lastGoalP"]));
    (_rutcxvzsojzqd)["lastGoalY"], (_rutcxvzsojzqd)["lastGoalP"] = _r4l8sjgn1b4wi, _rd4nfp74pm63r;
    local _rjaaaa584jkja = ((math)["sqrt"])(
        ((_ra4qmfkzwztq * _ra4qmfkzwztq) + (_r383g1bcsgib0 * _r383g1bcsgib0))
    );
    (_rutcxvzsojzqd)["goalSpeed"] += ((((_rjaaaa584jkja / _rjxf1b0fkqwkl) - (_rutcxvzsojzqd)["goalSpeed"])) * ((math)["clamp"])(
        (_rjxf1b0fkqwkl * (40788 - 40780)), (8344 + -8344), (45303 - 45302)
    ));
    local _ro4c707p78a3i = ((0.94 + (0.12 * ((math)["sin"])(
        ((_ro1cmpnptvpri * 0.47) + (_rylxhztgg3csa[64])["p2"])
    ))) + ((_rylxhztgg3csa[187])() * 0.06));
    _rmm4yclahd98a = ((math)["max"])(0.04, (_rmm4yclahd98a * _ro4c707p78a3i));
    if ((_rutcxvzsojzqd)["goalSpeed"] > 0.8) then
        _rmm4yclahd98a *= 0.84
    end;
    local _rsea0u89lh5rp = ((math)["clamp"])(
        (0.9 / ((math)["max"])(_rmm4yclahd98a, 0.04)), 4.5, (31839 + -31817)
    );
    local function _rlyciccwbm4zx(_r6vgk0mo6kynh, _ryo8gra5kczei, _r6dbior1vp3j2)
        local _rdg7ftsxt846a = (_rutcxvzsojzqd)[_r6vgk0mo6kynh];
        local _roc6k2dc1iuih = (_rutcxvzsojzqd)[(_r6vgk0mo6kynh .. "Rate")];
        local _rwqjjqqt2ixlh = (_rylxhztgg3csa[42])((_ryo8gra5kczei - _rdg7ftsxt846a));
        local _r780c3wjakvhc = ((math)["abs"])(_rwqjjqqt2ixlh);
        local _rv950umiemmos = ((math)["clamp"])(
            (_r6dbior1vp3j2 / _rjxf1b0fkqwkl), (-_rsea0u89lh5rp), _rsea0u89lh5rp
        );
        local _r7v13f1hmtshf;
        if (_r780c3wjakvhc > ((math)["rad"])((15460 + -15453))) then
            _r7v13f1hmtshf = ((math)["clamp"])(
                (_rv950umiemmos + (_rwqjjqqt2ixlh / ((math)["max"])((_rmm4yclahd98a * 0.85), 0.045))),
                (-_rsea0u89lh5rp), _rsea0u89lh5rp
            );
            _roc6k2dc1iuih += (((_r7v13f1hmtshf - _roc6k2dc1iuih)) * ((math)["clamp"])(
                (_rjxf1b0fkqwkl * (44487 + -44470)), (45566 + -45566), (32044 + -32043)
            ))
        else
            _r7v13f1hmtshf = ((math)["clamp"])(
                (_rv950umiemmos + (_rwqjjqqt2ixlh / ((math)["max"])((_rmm4yclahd98a * 1.5), 0.08))),
                ((-_rsea0u89lh5rp) * 0.6), (_rsea0u89lh5rp * 0.6)
            );
            _roc6k2dc1iuih += (((_r7v13f1hmtshf - _roc6k2dc1iuih)) * ((math)["clamp"])(
                (_rjxf1b0fkqwkl * (8382 - 8373)), (59799 + -59799), (56999 + -56998)
            ))
        end;
        _rdg7ftsxt846a += (_roc6k2dc1iuih * _rjxf1b0fkqwkl);
        local _rd3ykvu4ekh7h = (_rylxhztgg3csa[42])((_ryo8gra5kczei - _rdg7ftsxt846a));
        if ((_r780c3wjakvhc > 1e-4) and ((_rd3ykvu4ekh7h * _rwqjjqqt2ixlh) < (8504 + -8504))) then
            _roc6k2dc1iuih *= 0.45
        end;
        (_rutcxvzsojzqd)[_r6vgk0mo6kynh] = _rdg7ftsxt846a;
        (_rutcxvzsojzqd)[(_r6vgk0mo6kynh .. "Rate")] = _roc6k2dc1iuih;
        return (_rdg7ftsxt846a + (((_rutcxvzsojzqd)[(_r6vgk0mo6kynh .. "Off")] or (60473 - 60473))))
    end;
    local _r59pfyr44f1as = (_rlyciccwbm4zx)("pitch", _rd4nfp74pm63r, _r383g1bcsgib0);
    local _rlwr0yv16kr8v = (_rlyciccwbm4zx)("yaw", _r4l8sjgn1b4wi, _ra4qmfkzwztq);
    local _r3xgxacoh17mo, _rhbngpws97d40 = (_rylxhztgg3csa[188])(
        _ro1cmpnptvpri, _rjxf1b0fkqwkl, _rd4nfp74pm63r, _r4l8sjgn1b4wi
    );
    (_rutcxvzsojzqd)["outPitch"] = (_r59pfyr44f1as + _r3xgxacoh17mo);
    (_rutcxvzsojzqd)["outYaw"] = (_rlwr0yv16kr8v + _rhbngpws97d40);
    (_rylxhztgg3csa[13]):SetRotation(
        ((Vector2)["new"])((_rutcxvzsojzqd)["outPitch"], (_rutcxvzsojzqd)["outYaw"])
    )
end;
_rylxhztgg3csa[189] = function(_rdq2kimwdwdjo, _rdtwv08sly7k5, _rt6uu6hkel2tb)
    local _rluvdbxdsdsp = (_rylxhztgg3csa[11])["LocalFighter"];
    if (not _rluvdbxdsdsp) then
        return
    end;
    local _rhhalofxhj25e = (_rluvdbxdsdsp)["EquippedItem"];
    local _rbgjl8u59s3n6, _r3k2wr1zady0q = (pcall)(
        function()
            return (_rylxhztgg3csa[15]):GetDuel(_rylxhztgg3csa[6])
        end
    );
    local _rtxcepc49lscx = ((_rbgjl8u59s3n6 and _r3k2wr1zady0q) and (_r3k2wr1zady0q)["LocalDueler"]);
    local _r27gngsta8158 = (((_rtxcepc49lscx and (_rtxcepc49lscx)["Data"]) and ((_rtxcepc49lscx)["Data"])["Eliminations"]) or nil);
    if _r27gngsta8158 then
        (_rylxhztgg3csa[25])["kills"] = _r27gngsta8158;
        if ((_rylxhztgg3csa[167] and (_r27gngsta8158 > _rylxhztgg3csa[167])) and (_rylxhztgg3csa[166] ~= "primary")) then
            _rylxhztgg3csa[166] = "primary";
            (_rylxhztgg3csa[182])((2206 - 2205))
        end;
        _rylxhztgg3csa[167] = _r27gngsta8158
    end;
    ((_rylxhztgg3csa[1])["updateMomentum"])(
        _rdtwv08sly7k5, _rdq2kimwdwdjo, _r3k2wr1zady0q, _rtxcepc49lscx,
        (_rylxhztgg3csa[47])["inMatch"]
    );
    if (((_rylxhztgg3csa[1])["rage"] and ((_rylxhztgg3csa[1])["rage"])["active"]) and (_rylxhztgg3csa[47])["inMatch"]) then
        _rylxhztgg3csa[172] = nil;
        (((_rylxhztgg3csa[1])["rage"])["step"])(_rdq2kimwdwdjo, _rdtwv08sly7k5, _rt6uu6hkel2tb);
        return
    end;
    if (((_rylxhztgg3csa[1])["sniperDuel"] and ((_rylxhztgg3csa[1])["sniperDuel"])["active"]) and (_rylxhztgg3csa[47])["inMatch"]) then
        if (((_rylxhztgg3csa[1])["sniperDuel"])["step"])(
            _rdq2kimwdwdjo, _rdtwv08sly7k5, _rt6uu6hkel2tb
        ) then
            _rylxhztgg3csa[172] = nil;
            return
        end
    end;
    if (_rdtwv08sly7k5 >= _rylxhztgg3csa[65]) then
        _rylxhztgg3csa[65] = ((_rdtwv08sly7k5 + (28576 + -28568)) + (((math)["random"])() * (64789 - 64783)));
        (_rylxhztgg3csa[64])["skill"] = ((_rylxhztgg3csa[69])["skill"] * ((0.97 + (((math)["random"])(
        ) * 0.06))))
    end;
    if _rylxhztgg3csa[172] then
        (_rylxhztgg3csa[185])(_rylxhztgg3csa[74], _rdtwv08sly7k5, _rdq2kimwdwdjo);
        return
    end;
    if (not _rhhalofxhj25e) then
        (_rluvdbxdsdsp):EquipItem((35328 + -35327));
        return
    end;
    if (((_rylxhztgg3csa[166] ~= "utility") and ((_rylxhztgg3csa[30])(_rhhalofxhj25e) == "throw")) and (not _rylxhztgg3csa[172])) then
        _rylxhztgg3csa[176] = (13125 - 13125);
        (_rylxhztgg3csa[182])(
            (((_rylxhztgg3csa[166] == "primary") and (43870 - 43869)) or (10505 + -10503))
        );
        return
    end;
    local _rotq4dv8rsp7d = (_rylxhztgg3csa[30])(_rhhalofxhj25e);
    (_rylxhztgg3csa[25])["weapon"] = ((_rhhalofxhj25e)["Name"] .. (" (" .. (_rotq4dv8rsp7d .. ")")));
    local _rf6l16h44333u, _rcigq0tih8yzm = (_rylxhztgg3csa[31])(_rhhalofxhj25e);
    local _rhye6y7g6wjq, _rgrm7wpw8ixnu = (pcall)((_rhhalofxhj25e)["Get"], _rhhalofxhj25e, "Ammo");
    _rgrm7wpw8ixnu = ((_rhye6y7g6wjq and _rgrm7wpw8ixnu) or nil);
    local _r8gt1dnjbgzxz, _rxkkmsp8xcwsg = (pcall)(
        function()
            return ((_rhhalofxhj25e)["Info"] and ((_rhhalofxhj25e)["Info"])["MaxAmmo"])
        end
    );
    _rxkkmsp8xcwsg = (((((_r8gt1dnjbgzxz and ((type)(_rxkkmsp8xcwsg) == "number")) and (_rxkkmsp8xcwsg > (46053 - 46053)))) and _rxkkmsp8xcwsg) or nil);
    local _r87giojagfn8y = ((((_rgrm7wpw8ixnu and _rxkkmsp8xcwsg)) and ((_rgrm7wpw8ixnu / _rxkkmsp8xcwsg))) or nil);
    local function _r5lfzytpbm46k(_rd0sa4v9vgyaa)
        return (((_rd0sa4v9vgyaa ~= nil) and ((type)((_rd0sa4v9vgyaa)["_reload_cooldown"]) == "number")) and ((_rd0sa4v9vgyaa)["_reload_cooldown"] > _rdtwv08sly7k5))
    end;
    local _rbi0i7bcg8c7k = (_rluvdbxdsdsp)["EquippedItem"];
    if ((_r5lfzytpbm46k)(_rbi0i7bcg8c7k) and (not _rylxhztgg3csa[179])) then
        _rylxhztgg3csa[179] = {["item"] = _rbi0i7bcg8c7k, ["startedAt"] = _rdtwv08sly7k5}
    end;
    if _rylxhztgg3csa[179] then
        if ((_rluvdbxdsdsp)["EquippedItem"] ~= (_rylxhztgg3csa[179])["item"]) then
            _rylxhztgg3csa[179] = nil
        else
            local _rsu730evbvy90, _rfz6vl8x7ta40 = (pcall)(
                ((_rylxhztgg3csa[179])["item"])["Get"], (_rylxhztgg3csa[179])["item"], "Ammo"
            );
            local _rj8aerjlfzalj, _r7sqyilr1xikb = (pcall)(
                function()
                    return (((_rylxhztgg3csa[179])["item"])["Info"])["MaxAmmo"]
                end
            );
            local _r1dzcmr8lqxka = ((_rj8aerjlfzalj and ((_rylxhztgg3csa[179])["item"])["Info"]) and ((((_rylxhztgg3csa[179])["item"])["Info"])["ReloadType"] == "Segmented"));
            local _r1dczupk9qwf8 = ((_rsu730evbvy90 and _rfz6vl8x7ta40) and (((((not _r1dzcmr8lqxka) and (_rfz6vl8x7ta40 > (63396 - 63396)))) or (((_r1dzcmr8lqxka and _rj8aerjlfzalj) and (_rfz6vl8x7ta40 >= ((_r7sqyilr1xikb or (60484 + -60483)))))))));
            if _r1dczupk9qwf8 then
                _rylxhztgg3csa[179] = nil;
                local _rdt0312sexsk9 = ((((_rylxhztgg3csa[166] == "primary")) and (3410 - 3409)) or (48693 - 48691));
                _rylxhztgg3csa[176] = (53999 - 53999);
                (pcall)((_rluvdbxdsdsp)["EquipItem"], _rluvdbxdsdsp, (3241 - 3238));
                ((task)["delay"])(
                    0.06,
                    function()
                        if (_rylxhztgg3csa[27])() then
                            local _rjduvq433jbt9 = (_rylxhztgg3csa[11])["LocalFighter"];
                            if _rjduvq433jbt9 then
                                (pcall)(
                                    (_rjduvq433jbt9)["EquipItem"], _rjduvq433jbt9, _rdt0312sexsk9
                                )
                            end
                        end
                    end
                )
            elseif ((_rdtwv08sly7k5 - (_rylxhztgg3csa[179])["startedAt"]) > (64912 - 64907)) then
                _rylxhztgg3csa[179] = nil
            end
        end
    end;
    local _rd9yxtj4nwdjm = (_r5lfzytpbm46k)(_rhhalofxhj25e);
    local _r7kljismyazwk = ((_rylxhztgg3csa[179] ~= nil) or _rd9yxtj4nwdjm);
    local _r5wmggnlohlpo = ((_rylxhztgg3csa[179] ~= nil) or ((_rd9yxtj4nwdjm and (((_rgrm7wpw8ixnu == (13035 - 13035)) or (_rgrm7wpw8ixnu == nil))))));
    local _rnwl4ryotxwd9 = ((_rylxhztgg3csa[74] and (_rylxhztgg3csa[74])["visible"]) and ((_rylxhztgg3csa[74])["fighter"])["EquippedItem"]);
    local _rdugbonf4rji4 = (_rnwl4ryotxwd9 and ((_rnwl4ryotxwd9)["Name"] == "Riot Shield"));
    local _rh630q2bk3k1v = ((_rnwl4ryotxwd9 and (_rnwl4ryotxwd9)["Info"]) and (((_rnwl4ryotxwd9)["Info"])["DeflectDuration"] ~= nil));
    local _rjiro9mm75d7t = ((_rluvdbxdsdsp)["Items"] and ((_rluvdbxdsdsp)["Items"])[(48179 + -48177)]);
    local _rwbnc1p1c3ek7 = (_rjiro9mm75d7t ~= nil);
    local _r83yyig22rizp = (((_rdugbonf4rji4 or _rh630q2bk3k1v)) and _rwbnc1p1c3ek7);
    if (((_r83yyig22rizp and (_rylxhztgg3csa[166] ~= "counter")) and (_rdtwv08sly7k5 >= _rylxhztgg3csa[178])) and (not _rylxhztgg3csa[172])) then
        _rylxhztgg3csa[176] = (48019 + -48019);
        if (_rylxhztgg3csa[182])((8226 + -8224)) then
            _rylxhztgg3csa[166] = "counter";
            _rylxhztgg3csa[180] = ((_rdugbonf4rji4 and "shield") or "katana");
            _rylxhztgg3csa[181] = ((_rh630q2bk3k1v and ((_rdtwv08sly7k5 + 1.5))) or nil);
            _rylxhztgg3csa[177] = _rdtwv08sly7k5
        end
    elseif (_rylxhztgg3csa[166] == "counter") then
        local _r9jzr992wcto4 = (((_rgrm7wpw8ixnu == (36792 + -36792)) or (not _rylxhztgg3csa[74])) or (((not (_rylxhztgg3csa[74])["visible"]) and ((_rdtwv08sly7k5 - _rylxhztgg3csa[177]) > (53825 + -53823)))));
        if (((_rylxhztgg3csa[180] == "katana") and _rylxhztgg3csa[181]) and (_rdtwv08sly7k5 >= _rylxhztgg3csa[181])) then
            _r9jzr992wcto4 = true
        end;
        if ((_rylxhztgg3csa[180] == "shield") and (not _rdugbonf4rji4)) then
            _r9jzr992wcto4 = true
        end;
        if _r9jzr992wcto4 then
            _rylxhztgg3csa[176] = (16534 - 16534);
            if (_rylxhztgg3csa[182])((12456 - 12455)) then
                _rylxhztgg3csa[166] = "primary";
                _rylxhztgg3csa[178] = (_rdtwv08sly7k5 + 1.5);
                _rylxhztgg3csa[165] = (49722 - 49722)
            end;
            return
        end
    end;
    if ((((((((_rylxhztgg3csa[166] == "primary") and _r5wmggnlohlpo) and _rjiro9mm75d7t) and (_rdtwv08sly7k5 >= _rylxhztgg3csa[178])) and _rylxhztgg3csa[74]) and (_rylxhztgg3csa[74])["visible"]) and ((_rylxhztgg3csa[74])["root"])["Parent"]) and ((_rylxhztgg3csa[74])["dist"] <= (_rylxhztgg3csa[28])["RELOAD_CANCEL_DIST"])) then
        local _rji0ktorh8xqw, _r4ql9ajr8la50 = (pcall)(
            (_rjiro9mm75d7t)["Get"], _rjiro9mm75d7t, "Ammo"
        );
        if (((not _rji0ktorh8xqw)) or ((((_r4ql9ajr8la50 or (42776 - 42776))) > (54339 - 54339)))) then
            _rylxhztgg3csa[176] = (13611 - 13611);
            if (_rylxhztgg3csa[182])((29865 - 29863)) then
                _rylxhztgg3csa[166] = "secondary";
                _rylxhztgg3csa[177] = _rdtwv08sly7k5;
                _rylxhztgg3csa[179] = nil;
                _rylxhztgg3csa[165] = (25984 + -25984);
                return
            end
        end
    end;
    if (_rylxhztgg3csa[166] == "primary") then
        local _r3q8bu01gyp4d = ((_rylxhztgg3csa[74] and (_rylxhztgg3csa[74])["visible"]) and (((_rylxhztgg3csa[74])["root"])["Parent"] ~= nil));
        local _rplp8ocl7htgu = (_r3q8bu01gyp4d and ((_rylxhztgg3csa[74])["dist"] <= (_rcigq0tih8yzm * 1.15)));
        local _rjx664fn0xsru = (((_rdtwv08sly7k5 >= _rylxhztgg3csa[76]) and (not _rplp8ocl7htgu)) and (((not _rylxhztgg3csa[74]) or ((_rdtwv08sly7k5 - (_rylxhztgg3csa[74])["lastSeen"]) > 1.0))));
        local _rek1z4v6dgbp = false;
        if _rjiro9mm75d7t then
            local _r8esmn1huh5z4, _rfy1ixllrs8kj = (pcall)(
                (_rjiro9mm75d7t)["Get"], _rjiro9mm75d7t, "Ammo"
            );
            _rek1z4v6dgbp = (((not _r8esmn1huh5z4)) or ((((_rfy1ixllrs8kj or (62563 + -62563))) > (8557 + -8557))))
        end;
        local _rl1iu50abjt8e = (_rdtwv08sly7k5 - _rylxhztgg3csa[165]);
        if (_rgrm7wpw8ixnu == (33027 + -33027)) then
            if ((_rek1z4v6dgbp and (_rdtwv08sly7k5 >= _rylxhztgg3csa[178])) and _r3q8bu01gyp4d) then
                _rylxhztgg3csa[176] = (23182 - 23182);
                if (_rylxhztgg3csa[182])((43789 + -43787)) then
                    _rylxhztgg3csa[166] = "secondary";
                    _rylxhztgg3csa[177] = _rdtwv08sly7k5;
                    _rylxhztgg3csa[165] = (26821 + -26821)
                end;
                return
            end;
            if ((not _r7kljismyazwk) and (_rl1iu50abjt8e >= 0.3)) then
                _rylxhztgg3csa[165] = _rdtwv08sly7k5;
                (_rylxhztgg3csa[7])(
                    (_rylxhztgg3csa[11])["EquippedItemInput"], _rylxhztgg3csa[11], "StartReloading"
                )
            end
        elseif (((_r87giojagfn8y ~= nil) and (not _r7kljismyazwk)) and (_rl1iu50abjt8e >= (_rylxhztgg3csa[28])["RELOAD_RETRY"])) then
            local _r3j3kumptytrm = false;
            if ((_r87giojagfn8y <= (_rylxhztgg3csa[28])["RELOAD_CALM_FRAC"]) and _rjx664fn0xsru) then
                _r3j3kumptytrm = true
            elseif ((_r87giojagfn8y <= (_rylxhztgg3csa[28])["RELOAD_HOT_FRAC"]) and (not _rplp8ocl7htgu)) then
                _r3j3kumptytrm = true
            end;
            if _r3j3kumptytrm then
                _rylxhztgg3csa[165] = _rdtwv08sly7k5;
                (_rylxhztgg3csa[7])(
                    (_rylxhztgg3csa[11])["EquippedItemInput"], _rylxhztgg3csa[11], "StartReloading"
                )
            end
        end
    elseif (_rylxhztgg3csa[166] == "secondary") then
        local _rx3jkomr7ki71 = (_rgrm7wpw8ixnu == (48669 - 48669));
        local _rql85pbeowfhy = ((((not _rylxhztgg3csa[74]) or (not (_rylxhztgg3csa[74])["visible"]))) and ((_rdtwv08sly7k5 - (((_rylxhztgg3csa[74] and (_rylxhztgg3csa[74])["lastSeen"]) or (21842 - 21842)))) > 1.0));
        local _rvowetas2xe7r = ((_rdtwv08sly7k5 - _rylxhztgg3csa[177]) > 1.8);
        if ((_rx3jkomr7ki71 or ((_rql85pbeowfhy and _rvowetas2xe7r))) or (((_rluvdbxdsdsp)["Items"] and (not ((_rluvdbxdsdsp)["Items"])[(45158 + -45156)])))) then
            _rylxhztgg3csa[176] = (58877 + -58877);
            if (_rylxhztgg3csa[182])((3546 + -3545)) then
                _rylxhztgg3csa[166] = "primary";
                _rylxhztgg3csa[178] = (_rdtwv08sly7k5 + (16813 + -16811));
                _rylxhztgg3csa[165] = (22778 + -22778)
            end;
            return
        end
    end;
    local _rab08mo5mt1rt = _rylxhztgg3csa[74];
    if ((not _rab08mo5mt1rt) or (not ((_rab08mo5mt1rt)["root"])["Parent"])) then
        (_rylxhztgg3csa[175])();
        (_rylxhztgg3csa[174])((((_rylxhztgg3csa[29])(_rhhalofxhj25e))["alwaysAim"] == true));
        return
    end;
    local _r968ibhxyc6de = ((_rluvdbxdsdsp)["Items"] and ((_rluvdbxdsdsp)["Items"])[(20002 + -19998)]);
    if (((_r968ibhxyc6de and (_r968ibhxyc6de)["Info"]) and (not ((_r968ibhxyc6de)["Info"])["ThrowMaxChargeTime"])) and (_rdtwv08sly7k5 >= _rylxhztgg3csa[169])) then
        local _rydgnhbjul9sn, _re6v3wlt9uzhr = (pcall)((_rluvdbxdsdsp)["GetHealth"], _rluvdbxdsdsp);
        local _r71yiot2t986s, _r73krq3ipjs85 = (pcall)(
            (_rluvdbxdsdsp)["GetMaxHealth"], _rluvdbxdsdsp
        );
        if ((((_rydgnhbjul9sn and _r71yiot2t986s) and _re6v3wlt9uzhr) and _r73krq3ipjs85) and (_re6v3wlt9uzhr < (_r73krq3ipjs85 - (26769 - 26764)))) then
            _rylxhztgg3csa[169] = (_rdtwv08sly7k5 + (49480 + -49478));
            (pcall)((_rluvdbxdsdsp)["QuickAttackDown"], _rluvdbxdsdsp, "Melee");
            ((task)["delay"])(
                0.15,
                function()
                    if (_rylxhztgg3csa[27])() then
                        local _rwbmqo2b1ilag = (_rylxhztgg3csa[11])["LocalFighter"];
                        if _rwbmqo2b1ilag then
                            (pcall)((_rwbmqo2b1ilag)["QuickAttackUp"], _rwbmqo2b1ilag, "Melee")
                        end
                    end
                end
            )
        end
    end;
    local _rmbg4avg9s27u = ((workspace)["CurrentCamera"])["CFrame"];
    local _rk59ksl8qmxan = (_rmbg4avg9s27u)["Position"];
    local _rboe581j9zi = (((tick)() >= _rylxhztgg3csa[76]) and (not (((_rab08mo5mt1rt)["visible"] and ((_rab08mo5mt1rt)["dist"] <= (_rcigq0tih8yzm + (56311 + -56286)))))));
    if _rboe581j9zi then
        if (not _rylxhztgg3csa[171]) then
            _rylxhztgg3csa[171] = _rdtwv08sly7k5
        end
    else
        _rylxhztgg3csa[171] = nil
    end;
    if ((((_rotq4dv8rsp7d ~= "throw") and (_rdtwv08sly7k5 >= _rylxhztgg3csa[170])) and _rylxhztgg3csa[171]) and ((_rdtwv08sly7k5 - _rylxhztgg3csa[171]) >= (_rylxhztgg3csa[28])["CALM_TIME_FOR_THROW"])) then
        local _rxuykbh67sqw1 = ((_rluvdbxdsdsp)["Items"] and ((_rluvdbxdsdsp)["Items"])[(48436 + -48432)]);
        if (_rxuykbh67sqw1 and ((_rylxhztgg3csa[29])(_rxuykbh67sqw1))["throwable"]) then
            local _rwelfz3qw0c3v, _r5f3vqy7j7ecx = (pcall)(
                (_rxuykbh67sqw1)["Get"], _rxuykbh67sqw1, "Ammo"
            );
            if ((((not _rwelfz3qw0c3v)) or ((_r5f3vqy7j7ecx == nil))) or (_r5f3vqy7j7ecx > (65170 + -65170))) then
                if (_rylxhztgg3csa[184])(_rxuykbh67sqw1, _rab08mo5mt1rt) then
                    return
                end
            end
        end;
        _rylxhztgg3csa[170] = (_rdtwv08sly7k5 + (3034 + -3028))
    end;
    if (_rab08mo5mt1rt)["visible"] then
        local _r4m74qmwzv5ue = (_rylxhztgg3csa[29])(_rhhalofxhj25e);
        local _rni466ytdpn2y = (((_rylxhztgg3csa[166] == "secondary") or (_rylxhztgg3csa[166] == "counter")));
        local _r4k73y2nvbukt = (_rylxhztgg3csa[59])["heat"];
        local _rqg8cbj4zc8xp = ((_r4m74qmwzv5ue)["lead"] or ((((((_rhhalofxhj25e)["Info"])["IsRaycast"] == false) and (23704 - 23702)) or (52885 + -52884))));
        local _rqmtclnftfgvf = ((_rab08mo5mt1rt)["aimPt"] or ((_rylxhztgg3csa[1])["aimPointFor"])(
            _rhhalofxhj25e, _rab08mo5mt1rt
        ));
        local _rc5vxx9s9cvbv = (_rylxhztgg3csa[1])["aimTrack"];
        if (((not _rc5vxx9s9cvbv) or ((_rc5vxx9s9cvbv)["target"] ~= _rab08mo5mt1rt)) or ((_rdtwv08sly7k5 - (_rc5vxx9s9cvbv)["at"]) > 0.5)) then
            _rc5vxx9s9cvbv = {
                ["target"] = _rab08mo5mt1rt, ["at"] = _rdtwv08sly7k5, ["pt"] = _rqmtclnftfgvf
            };
            (_rylxhztgg3csa[1])["aimTrack"] = _rc5vxx9s9cvbv
        else
            (_rc5vxx9s9cvbv)["at"] = _rdtwv08sly7k5;
            local _rn71by7lg040v = ((42128 + -42127) - ((math)["exp"])(((-_rdq2kimwdwdjo) / 0.06)));
            (_rc5vxx9s9cvbv)["pt"] = ((_rc5vxx9s9cvbv)["pt"] + (((_rqmtclnftfgvf - (_rc5vxx9s9cvbv)["pt"])) * _rn71by7lg040v))
        end;
        _rqmtclnftfgvf = (_rc5vxx9s9cvbv)["pt"];
        if (_r4k73y2nvbukt > 0.01) then
            local _r1vfrtpryu93l = ((math)["clamp"])(
                (0.15 + (1.0 * _r4k73y2nvbukt)), (38543 + -38543), 0.95
            );
            _rqmtclnftfgvf = (_rqmtclnftfgvf):Lerp(
                (((_rab08mo5mt1rt)["root"])["Position"] + ((Vector3)["new"])(
                    (64239 - 64239), 1.75, (50769 + -50769)
                )), _r1vfrtpryu93l
            )
        end;
        local _r5zt3qpv3no8t = (_rqmtclnftfgvf + (((((_rab08mo5mt1rt)["root"])["AssemblyLinearVelocity"] * ((Vector3)["new"])(
            (34999 - 34998), (29493 + -29493), (13906 - 13905)
        ))) * ((math)["clamp"])(
            (((_rab08mo5mt1rt)["dist"] / (58050 - 57150)) * _rqg8cbj4zc8xp), (63045 + -63045), 0.6
        )));
        local _r73v220k28d8t = (_r5zt3qpv3no8t - _rk59ksl8qmxan);
        local _r3fkahin4hfe5 = ((((_rylxhztgg3csa[64])["skill"] * (((_rni466ytdpn2y and 1.4) or (1760 + -1759)))) * (((_r4m74qmwzv5ue)["aimBoost"] or (14965 - 14964)))) * (((18225 - 18224) + (1.0 * _r4k73y2nvbukt))));
        local _r6rbk45bzr94a = ((math)["clamp"])(
            (0.5 + (((_rdtwv08sly7k5 - (_rylxhztgg3csa[64])["reactUntil"])) / 0.35)), 0.5,
            (47072 - 47071)
        );
        local _rckmabpet0w0e = ((_rylxhztgg3csa[13])["Rotation"])["Y"];
        local _rc5f4tsg4jrlz = ((_rylxhztgg3csa[13])["Rotation"])["X"];
        if ((_r73v220k28d8t)["Magnitude"] > 0.05) then
            _r73v220k28d8t = (_r73v220k28d8t)["Unit"];
            _rckmabpet0w0e = ((math)["atan2"])((-(_r73v220k28d8t)["X"]), (-(_r73v220k28d8t)["Z"]));
            _rc5f4tsg4jrlz = ((math)["asin"])(
                ((math)["clamp"])((_r73v220k28d8t)["Y"], (-(48940 + -48939)), (39527 + -39526))
            )
        end;
        local _relnm4jla6nyi = ((math)["clamp"])(
            ((((math)["sqrt"])(_r3fkahin4hfe5) * _r6rbk45bzr94a) * (((23006 + -23005) + (0.7 * _r4k73y2nvbukt)))),
            0.5, 2.6
        );
        local _rt8luzjlax7z = (((((_rylxhztgg3csa[28])["AIM_SMOOTH"] or 0.16)) * (((26433 - 26432) - (0.62 * _r4k73y2nvbukt)))) / _relnm4jla6nyi);
        ((_rylxhztgg3csa[1])["smoothAim"])(
            _rab08mo5mt1rt, _rc5f4tsg4jrlz, _rckmabpet0w0e, _rdq2kimwdwdjo, _rt8luzjlax7z
        );
        local _rydknq0y8qsgf = ((12449 + -12448) - (0.62 * _r4k73y2nvbukt));
        local _raxrrjxvjpz52 = _r4m74qmwzv5ue;
        local _rs8v5mk4cqo2e;
        if (_raxrrjxvjpz52)["alwaysAim"] then
            _rs8v5mk4cqo2e = true
        elseif (_raxrrjxvjpz52)["mostlyAim"] then
            _rs8v5mk4cqo2e = ((_rab08mo5mt1rt)["dist"] >= (24532 - 24520))
        else
            _rs8v5mk4cqo2e = ((((_rab08mo5mt1rt)["dist"] >= (41214 + -41186)) and ((_rab08mo5mt1rt)["dist"] <= (_rcigq0tih8yzm * 1.1))) and (((_rab08mo5mt1rt)["adsRoll"] ~= false)))
        end;
        (_rylxhztgg3csa[174])(_rs8v5mk4cqo2e);
        if (_rylxhztgg3csa[105] and (not _rylxhztgg3csa[106])) then
            (_rylxhztgg3csa[175])();
            return
        end;
        local _r1qrmnwi6lqib = ((_r5zt3qpv3no8t - _rk59ksl8qmxan));
        local _rtciz24onrx81 = ((((_r1qrmnwi6lqib)["Magnitude"] > 0.05) and ((math)["acos"])(
            ((math)["clamp"])(
                ((_rmbg4avg9s27u)["LookVector"]):Dot((_r1qrmnwi6lqib)["Unit"]), (-(54016 + -54015)),
                (21029 + -21028)
            )
        )) or (60628 + -60628));
        local _rahlbdqhlzmkm = ((_rab08mo5mt1rt)["dist"] <= (_rylxhztgg3csa[28])["MAX_ENGAGE"]);
        local _rh6vj2vx5lr8e = (_rdtwv08sly7k5 >= (_rylxhztgg3csa[64])["reactUntil"]);
        local _rl8mjbtspqbg8 = ((_rab08mo5mt1rt)["fighter"])["EquippedItem"];
        local _r5nlu8oo5f1d5 = ((_rl8mjbtspqbg8 and (_rl8mjbtspqbg8)["Info"]) and (((_rl8mjbtspqbg8)["Info"])["DeflectDuration"] ~= nil));
        local _r19n4ul9n50yu = ((((_rhhalofxhj25e)["Name"] == "Spray")) or (((_r4m74qmwzv5ue)["penetrates"] == true)));
        if (_r5nlu8oo5f1d5 and (not _r19n4ul9n50yu)) then
            local _roxhnwqvbm6u6, _r2w0cex825ekw = (pcall)(
                (_rl8mjbtspqbg8)["Get"], _rl8mjbtspqbg8, "FOVOffset"
            );
            if (_roxhnwqvbm6u6 and (_r2w0cex825ekw == (42887 + -42882))) then
                (_rab08mo5mt1rt)["katanaShootUntil"] = nil;
                (_rylxhztgg3csa[175])();
                return
            end;
            if (not (_rab08mo5mt1rt)["katanaShootUntil"]) then
                (_rab08mo5mt1rt)["katanaHoldUntil"] = (_rdtwv08sly7k5 + 2.5);
                (_rab08mo5mt1rt)["katanaShootUntil"] = ((_rab08mo5mt1rt)["katanaHoldUntil"] + (48461 + -48457))
            end;
            if (_rdtwv08sly7k5 < (_rab08mo5mt1rt)["katanaHoldUntil"]) then
                (_rylxhztgg3csa[175])();
                return
            end
        else
            (_rab08mo5mt1rt)["katanaShootUntil"] = nil
        end;
        if ((_r4m74qmwzv5ue)["scopeTime"] and (((not _rylxhztgg3csa[162]) or ((_rdtwv08sly7k5 - _rylxhztgg3csa[173]) < (_r4m74qmwzv5ue)["scopeTime"])))) then
            (_rylxhztgg3csa[175])();
            return
        end;
        (_rylxhztgg3csa[57])((_rab08mo5mt1rt)["model"]);
        local _rsaeybxsii2b5 = (workspace):Raycast(
            _rk59ksl8qmxan, (_r5zt3qpv3no8t - _rk59ksl8qmxan), _rylxhztgg3csa[55]
        );
        local _rgx6cv2i990oh = (((not _rsaeybxsii2b5)) or (((((_r5zt3qpv3no8t - (_rsaeybxsii2b5)["Position"])))["Magnitude"] < 1.5)));
        if (not _rgx6cv2i990oh) then
            (_rylxhztgg3csa[175])();
            return
        end;
        local _rc32ykpp6e8zq = (_rylxhztgg3csa[105] and _rylxhztgg3csa[106]);
        if ((((_rotq4dv8rsp7d ~= "throw") and (_rdtwv08sly7k5 >= _rylxhztgg3csa[168])) and ((((_rab08mo5mt1rt)["dist"] < (65285 - 65271)) or ((_rc32ykpp6e8zq and ((_rab08mo5mt1rt)["dist"] < (_rylxhztgg3csa[28])["DOME_MELEE_DIST"])))))) and ((((not _rt6uu6hkel2tb) or (((math)["random"])(
        ) < 0.4)) or _rc32ykpp6e8zq))) then
            _rylxhztgg3csa[168] = ((_rc32ykpp6e8zq and ((_rdtwv08sly7k5 + (_rylxhztgg3csa[28])["DOME_MELEE_CD_MIN"]) + (((math)["random"])(
            ) * (((_rylxhztgg3csa[28])["DOME_MELEE_CD_MAX"] - (_rylxhztgg3csa[28])["DOME_MELEE_CD_MIN"]))))) or ((_rdtwv08sly7k5 + (49443 + -49437)) + (((math)["random"])(
            ) * (35554 + -35548))));
            (pcall)((_rluvdbxdsdsp)["QuickAttackDown"], _rluvdbxdsdsp, "Melee");
            ((task)["delay"])(
                0.12,
                function()
                    if (_rylxhztgg3csa[27])() then
                        local _rpaiyvhnqvk4a = (_rylxhztgg3csa[11])["LocalFighter"];
                        if _rpaiyvhnqvk4a then
                            (pcall)((_rpaiyvhnqvk4a)["QuickAttackUp"], _rpaiyvhnqvk4a, "Melee")
                        end
                    end
                end
            )
        end;
        if _r5wmggnlohlpo then
            (_rylxhztgg3csa[175])()
        elseif (_rotq4dv8rsp7d == "auto") then
            if ((_rahlbdqhlzmkm and _rh6vj2vx5lr8e) and (_rtciz24onrx81 < ((_rylxhztgg3csa[28])["AIM_CONE_AUTO"] * _rydknq0y8qsgf))) then
                if (not _rylxhztgg3csa[163]) then
                    _rylxhztgg3csa[163] = true;
                    (_rylxhztgg3csa[25])["shots"] += (19320 - 19319)
                end;
                if (_rdtwv08sly7k5 >= (_rylxhztgg3csa[164] + (_rylxhztgg3csa[28])["SHOOT_INTERVAL"])) then
                    _rylxhztgg3csa[164] = _rdtwv08sly7k5;
                    (_rylxhztgg3csa[7])(
                        (_rylxhztgg3csa[11])["EquippedItemInput"], _rylxhztgg3csa[11],
                        "StartShooting"
                    )
                end
            elseif (((not _rahlbdqhlzmkm)) or (_rtciz24onrx81 > ((_rylxhztgg3csa[28])["AIM_CONE_AUTO_OFF"] * _rydknq0y8qsgf))) then
                (_rylxhztgg3csa[175])()
            end
        elseif (_rotq4dv8rsp7d == "semi") then
            local _runl1tkt3kftw = ((((_rni466ytdpn2y and 0.07) or (_rylxhztgg3csa[28])["AIM_CONE_SEMI"])) * _rydknq0y8qsgf);
            if (((_rahlbdqhlzmkm and _rh6vj2vx5lr8e) and (_rtciz24onrx81 < _runl1tkt3kftw)) and (_rdtwv08sly7k5 >= (_rylxhztgg3csa[164] + 0.06))) then
                _rylxhztgg3csa[164] = _rdtwv08sly7k5;
                (_rylxhztgg3csa[25])["shots"] += (47624 + -47623);
                (_rylxhztgg3csa[7])(
                    (_rylxhztgg3csa[11])["EquippedItemInput"], _rylxhztgg3csa[11], "StartShooting"
                );
                ((task)["delay"])(
                    0.03,
                    function()
                        if (_rylxhztgg3csa[27])() then
                            local _r185y6acjn6ft = ((_rylxhztgg3csa[11])["LocalFighter"] and ((_rylxhztgg3csa[11])["LocalFighter"])["EquippedItem"]);
                            if (_r185y6acjn6ft == _rhhalofxhj25e) then
                                (_rylxhztgg3csa[7])(
                                    (_rylxhztgg3csa[11])["EquippedItemInput"], _rylxhztgg3csa[11],
                                    "FinishShooting"
                                )
                            end
                        end
                    end
                )
            end
        end
    else
        (_rylxhztgg3csa[175])();
        (_rylxhztgg3csa[174])((((_rylxhztgg3csa[29])(_rhhalofxhj25e))["alwaysAim"] == true));
        (_rylxhztgg3csa[57])((_rab08mo5mt1rt)["model"]);
        local _ry50hgatud63x = ((_rab08mo5mt1rt)["lastKnown"] - _rk59ksl8qmxan);
        local _rmen6ukpzkwo5 = (workspace):Raycast(
            _rk59ksl8qmxan, _ry50hgatud63x, _rylxhztgg3csa[55]
        );
        local _ryp86b37odkk;
        if _rmen6ukpzkwo5 then
            local _rr7bowdcpqchf = ((_rab08mo5mt1rt)["lastKnown"] - (_rmen6ukpzkwo5)["Position"]);
            local _rnjja58tmfefx = ((((_rr7bowdcpqchf)["Magnitude"] > 0.05) and (_rr7bowdcpqchf)["Unit"]) or ((-(_ry50hgatud63x)["Unit"])));
            _ryp86b37odkk = ((_rmen6ukpzkwo5)["Position"] + (_rnjja58tmfefx * 1.0))
        else
            _ryp86b37odkk = (_rab08mo5mt1rt)["lastKnown"]
        end;
        local _rm383018qkt5d = (_ryp86b37odkk - _rk59ksl8qmxan);
        if ((_rm383018qkt5d)["Magnitude"] > 0.05) then
            _rm383018qkt5d = (_rm383018qkt5d)["Unit"];
            ((_rylxhztgg3csa[1])["smoothAim"])(
                _rab08mo5mt1rt,
                ((math)["asin"])(
                    ((math)["clamp"])((_rm383018qkt5d)["Y"], (-(33956 - 33955)), (44980 + -44979))
                ), ((math)["atan2"])((-(_rm383018qkt5d)["X"]), (-(_rm383018qkt5d)["Z"])),
                _rdq2kimwdwdjo,
                ((((_rylxhztgg3csa[28])["AIM_SMOOTH"] or 0.16)) * ((1.6 - (0.7 * (_rylxhztgg3csa[59])["heat"]))))
            )
        end
    end
end;
(_rylxhztgg3csa[1])["rage"] = {
    ["active"] = false, ["source"] = nil, ["activatedAt"] = (16063 + -16063),
    ["cfg"] = {
        ["targetPriority"] = "Lowest Health", ["targetSwitchMargin"] = 0.15, ["stability"] = 0.0,
        ["shootFrames"] = (22536 - 22535), ["prioritizeHackers"] = true, ["finishLowHealth"] = true,
        ["finishHealthPercent"] = (22171 + -22131), ["punishReload"] = true,
        ["counterDeflect"] = true, ["counterShield"] = true, ["useHeld"] = false,
        ["onEmpty"] = "SwapOrReload", ["preferHeldClose"] = (34950 + -34938),
        ["preferGunBeyond"] = (30840 - 30820), ["knifeBackstab"] = true, ["evasion"] = true,
        ["evasionInterval"] = 0.22, ["autoLoadout"] = true, ["mods"] = true, ["noSpread"] = true,
        ["recoilPct"] = (33884 + -33884), ["fireCooldownPct"] = (65074 - 65074),
        ["aimCooldownPct"] = (59338 + -59337), ["aimSpeedPct"] = (64557 - 64057),
        ["meleeCooldownPct"] = (57946 - 57946), ["dashCooldownPct"] = (34334 - 34334),
        ["automaticWeapon"] = true, ["infiniteDoubleJumps"] = true, ["extendMelee"] = true,
        ["extendMeleeRange"] = (61335 + -61315), ["alwaysBackstab"] = true
    }
};
_rylxhztgg3csa[190] = (setmetatable)({}, {["__mode"] = "k"});
_rylxhztgg3csa[191] = {
    "targetPriority", "targetSwitchMargin", "stability", "shootFrames", "prioritizeHackers",
    "finishLowHealth", "finishHealthPercent", "punishReload", "counterDeflect", "counterShield",
    "useHeld", "onEmpty", "preferHeldClose", "preferGunBeyond", "knifeBackstab", "evasion",
    "evasionInterval", "autoLoadout", "mods", "noSpread", "recoilPct", "fireCooldownPct",
    "aimCooldownPct", "aimSpeedPct", "meleeCooldownPct", "dashCooldownPct", "automaticWeapon",
    "infiniteDoubleJumps", "extendMelee", "extendMeleeRange", "alwaysBackstab"
};
((_rylxhztgg3csa[1])["rage"])["KEYS"] = _rylxhztgg3csa[191];
((_rylxhztgg3csa[1])["rage"])["exportConfig"] = function()
    local _r17eu5tp2t66y = {};
    for _rnulr0pnztjvm, _rhu389u76mjlc in (ipairs)(_rylxhztgg3csa[191]) do
        (_r17eu5tp2t66y)[_rhu389u76mjlc] = (((_rylxhztgg3csa[1])["rage"])["cfg"])[_rhu389u76mjlc]
    end;
    return _r17eu5tp2t66y
end;
((_rylxhztgg3csa[1])["rage"])["importConfig"] = function(_rjd1gykwgmac7)
    if ((type)(_rjd1gykwgmac7) ~= "table") then
        return
    end;
    local _rdl3los5r50ml = ((_rylxhztgg3csa[1])["rage"])["cfg"];
    for _rf4gi8k1p4egc, _rmacomm75pdhp in (ipairs)(_rylxhztgg3csa[191]) do
        local _rd42zfancentj = (_rjd1gykwgmac7)[_rmacomm75pdhp];
        if ((_rd42zfancentj ~= nil) and ((type)(_rd42zfancentj) == (type)(
            (_rdl3los5r50ml)[_rmacomm75pdhp]
        ))) then
            (_rdl3los5r50ml)[_rmacomm75pdhp] = _rd42zfancentj
        end
    end;
    if ((type)((_rdl3los5r50ml)["targetSwitchMargin"]) == "number") then
        (_rdl3los5r50ml)["targetSwitchMargin"] = ((math)["clamp"])(
            (_rdl3los5r50ml)["targetSwitchMargin"], (22220 - 22220), 0.9
        )
    end;
    if ((type)((_rdl3los5r50ml)["stability"]) == "number") then
        (_rdl3los5r50ml)["stability"] = ((math)["clamp"])(
            (_rdl3los5r50ml)["stability"], (19656 + -19656), 0.3
        )
    end;
    (((_rylxhztgg3csa[1])["rage"])["restoreMods"])();
    ((_rylxhztgg3csa[1])["rage"])["modsAt"] = (16698 - 16698)
end;
((_rylxhztgg3csa[1])["rage"])["restoreMods"] = function()
    for _rgo6xxi1bo4ju, _rgz2rl4ryocgu in (pairs)(_rylxhztgg3csa[190]) do
        local _rwrrixqmooucg = (_rgz2rl4ryocgu)["info"];
        if ((type)(_rwrrixqmooucg) == "table") then
            for _rfj718zie2mwx, _rynl1wfngad8v in (pairs)((_rgz2rl4ryocgu)["vals"]) do
                (pcall)(
                    function()
                        (_rwrrixqmooucg)[_rfj718zie2mwx] = _rynl1wfngad8v
                    end
                )
            end
        end;
        (_rylxhztgg3csa[190])[_rgo6xxi1bo4ju] = nil
    end
end;
((_rylxhztgg3csa[1])["rage"])["applyMods"] = function(_rwruq0vimmhz, _ra2760f8it325)
    local _r8ke6b7y9gbwf = ((_rylxhztgg3csa[1])["rage"])["cfg"];
    local _rn2ivi9cl2u2p = (_rwruq0vimmhz and (_rwruq0vimmhz)["Items"]);
    if ((type)(_rn2ivi9cl2u2p) ~= "table") then
        return
    end;
    for _rm3en3ifxr6gm = (23900 - 23899), (3345 - 3341) do
        local _rdvb8seyxwqju = (_rn2ivi9cl2u2p)[_rm3en3ifxr6gm];
        local _rc5u4gt11vrdo = (_rdvb8seyxwqju and (_rdvb8seyxwqju)["Info"]);
        if (((typeof)(_rc5u4gt11vrdo) == "table") or ((type)(_rc5u4gt11vrdo) == "table")) then
            local _rvcefmgsn2z2e = (_rylxhztgg3csa[190])[_rdvb8seyxwqju];
            if (not _rvcefmgsn2z2e) then
                _rvcefmgsn2z2e = {
                    ["info"] = _rc5u4gt11vrdo, ["vals"] = {}, ["spreadKeys"] = {}, ["allKeys"] = {}
                };
                (_rylxhztgg3csa[190])[_rdvb8seyxwqju] = _rvcefmgsn2z2e;
                (pcall)(
                    function()
                        for _rela6efaopfk2, _r77j9r7u7p7nv in (pairs)(_rc5u4gt11vrdo) do
                            ((_rvcefmgsn2z2e)["allKeys"])[_rela6efaopfk2] = _r77j9r7u7p7nv;
                            if (((type)(_rela6efaopfk2) == "string") and (_rela6efaopfk2):find(
                                "Spread"
                            )) then
                                if (((type)(_r77j9r7u7p7nv) == "number") or ((typeof)(
                                    _r77j9r7u7p7nv
                                ) == "Vector2")) then
                                    ((table)["insert"])(
                                        (_rvcefmgsn2z2e)["spreadKeys"], _rela6efaopfk2
                                    )
                                end
                            end
                        end
                    end
                )
            end;
            local _rf1xq35xoowv4 = (_rvcefmgsn2z2e)["vals"];
            local function _rp9am3ev35h47(_rghesggumik60)
                if ((_rf1xq35xoowv4)[_rghesggumik60] == nil) then
                    (_rf1xq35xoowv4)[_rghesggumik60] = ((_rvcefmgsn2z2e)["allKeys"])[_rghesggumik60]
                end;
                return (tonumber)((_rf1xq35xoowv4)[_rghesggumik60])
            end;
            local function _rp6j45dghthcz(_r6ko3fzosflmn, _rz4gkk9guowvq)
                (pcall)(
                    function()
                        (_rc5u4gt11vrdo)[_r6ko3fzosflmn] = _rz4gkk9guowvq
                    end
                )
            end;
            if (_r8ke6b7y9gbwf)["mods"] then
                if (_r8ke6b7y9gbwf)["infiniteDoubleJumps"] then
                    local _rbyy8iqabexnu = (_rp9am3ev35h47)("MaxDoubleJumps");
                    if _rbyy8iqabexnu then
                        (_rp6j45dghthcz)("MaxDoubleJumps", (1529 + 675238))
                    end
                end;
                if ((_r8ke6b7y9gbwf)["meleeCooldownPct"] ~= nil) then
                    local _rq7zx3em9stqz = (_rp9am3ev35h47)("AttackCooldown");
                    if _rq7zx3em9stqz then
                        local _r37ut46ajy5cf = ((math)["clamp"])(
                            ((tonumber)((_r8ke6b7y9gbwf)["meleeCooldownPct"]) or (31148 - 31048)),
                            (46229 - 46229), (10213 - 10113)
                        );
                        (_rp6j45dghthcz)(
                            "AttackCooldown",
                            (((_r37ut46ajy5cf <= (23116 - 23116)) and (11603 + -11603)) or ((_rq7zx3em9stqz * _r37ut46ajy5cf) / (37178 + -37078)))
                        )
                    end
                end;
                if ((_r8ke6b7y9gbwf)["dashCooldownPct"] ~= nil) then
                    local _rfqnlcm2wql4y = (_rp9am3ev35h47)("DashCooldown");
                    if _rfqnlcm2wql4y then
                        local _r95zis6f0k9uv = ((math)["clamp"])(
                            ((tonumber)((_r8ke6b7y9gbwf)["dashCooldownPct"]) or (22802 + -22702)),
                            (5749 + -5749), (9419 - 9319)
                        );
                        (_rp6j45dghthcz)(
                            "DashCooldown",
                            (((_r95zis6f0k9uv <= (23355 + -23355)) and (10408 - 10408)) or ((_rfqnlcm2wql4y * _r95zis6f0k9uv) / (13057 - 12957)))
                        )
                    end
                end;
                if ((_r8ke6b7y9gbwf)["aimSpeedPct"] ~= nil) then
                    local _r7k8p51djfdoz = (_rp9am3ev35h47)("AimSpeed");
                    if _r7k8p51djfdoz then
                        local _ranf8mex241ni = ((math)["clamp"])(
                            ((tonumber)((_r8ke6b7y9gbwf)["aimSpeedPct"]) or (44506 - 44406)),
                            (43720 - 43670), (31117 + -30617)
                        );
                        (_rp6j45dghthcz)(
                            "AimSpeed", ((_r7k8p51djfdoz * _ranf8mex241ni) / (52904 - 52804))
                        )
                    end
                end;
                if ((_r8ke6b7y9gbwf)["fireCooldownPct"] ~= nil) then
                    local _rfq27p17i1nuo = (_rp9am3ev35h47)("ShootCooldown");
                    if _rfq27p17i1nuo then
                        local _roorbyjcxx91j = ((math)["clamp"])(
                            ((tonumber)((_r8ke6b7y9gbwf)["fireCooldownPct"]) or (11916 + -11816)),
                            (48226 + -48226), (4376 - 4276)
                        );
                        (_rp6j45dghthcz)(
                            "ShootCooldown",
                            (((_roorbyjcxx91j <= (796 - 796)) and (34055 + -34055)) or ((_rfq27p17i1nuo * _roorbyjcxx91j) / (44626 + -44526)))
                        )
                    end
                end;
                if ((_r8ke6b7y9gbwf)["recoilPct"] ~= nil) then
                    local _rsy7fater5yxo = (_rp9am3ev35h47)("ShootRecoil");
                    if _rsy7fater5yxo then
                        local _rcpb7q0xg0lmd = ((math)["clamp"])(
                            ((tonumber)((_r8ke6b7y9gbwf)["recoilPct"]) or (2287 - 2287)),
                            (29900 - 29900), (28119 - 28019)
                        );
                        (_rp6j45dghthcz)(
                            "ShootRecoil",
                            (((_rcpb7q0xg0lmd <= (38261 + -38261)) and (49157 - 49157)) or ((_rsy7fater5yxo * _rcpb7q0xg0lmd) / (62200 + -62100)))
                        )
                    end
                end;
                if ((_r8ke6b7y9gbwf)["aimCooldownPct"] ~= nil) then
                    local _rayf5fjokunzx = (_rp9am3ev35h47)("AimCooldown");
                    if _rayf5fjokunzx then
                        local _ruy28d5x6qwwl = ((math)["clamp"])(
                            ((tonumber)((_r8ke6b7y9gbwf)["aimCooldownPct"]) or (38522 - 38422)),
                            (43984 + -43983), (25616 + -25516)
                        );
                        (_rp6j45dghthcz)(
                            "AimCooldown", ((_rayf5fjokunzx * _ruy28d5x6qwwl) / (51895 - 51795))
                        )
                    end
                end;
                local _rew6w94av3h4p = (_rf1xq35xoowv4)["InputSpammingEnabled"];
                if (_rew6w94av3h4p == nil) then
                    _rew6w94av3h4p = ((_rvcefmgsn2z2e)["allKeys"])["InputSpammingEnabled"];
                    (_rf1xq35xoowv4)["InputSpammingEnabled"] = _rew6w94av3h4p
                end;
                if ((type)(_rew6w94av3h4p) == "table") then
                    if (_r8ke6b7y9gbwf)["automaticWeapon"] then
                        (pcall)(
                            function()
                                local _r3zr2qmvwikvn = ((table)["clone"])(_rew6w94av3h4p);
                                (_r3zr2qmvwikvn)["StartShooting"] = (45058 + -45058);
                                (_r3zr2qmvwikvn)["StartReloading"] = (31627 + -31627);
                                (_rc5u4gt11vrdo)["InputSpammingEnabled"] = _r3zr2qmvwikvn
                            end
                        )
                    else
                        (_rp6j45dghthcz)("InputSpammingEnabled", _rew6w94av3h4p)
                    end
                end;
                for _r1ajoyze50783, _rtoscr7a81lzi in (ipairs)((_rvcefmgsn2z2e)["spreadKeys"]) do
                    local _rxqnzsz427s8w = ((_rvcefmgsn2z2e)["allKeys"])[_rtoscr7a81lzi];
                    if (_r8ke6b7y9gbwf)["noSpread"] then
                        if (((type)(_rxqnzsz427s8w) == "number") and (_rxqnzsz427s8w ~= (39970 + -39970))) then
                            (_rp6j45dghthcz)(_rtoscr7a81lzi, (27578 - 27578))
                        elseif (((typeof)(_rxqnzsz427s8w) == "Vector2") and ((((_rxqnzsz427s8w)["X"] ~= (61554 + -61554)) or ((_rxqnzsz427s8w)["Y"] ~= (35212 + -35212))))) then
                            (_rp6j45dghthcz)(_rtoscr7a81lzi, (Vector2)["zero"])
                        end
                    else
                        (_rp6j45dghthcz)(_rtoscr7a81lzi, _rxqnzsz427s8w)
                    end
                end
            else
                for _rll5vvudivyts, _rb25p2f29op6 in (pairs)((_rvcefmgsn2z2e)["vals"]) do
                    (pcall)(
                        function()
                            (_rc5u4gt11vrdo)[_rll5vvudivyts] = _rb25p2f29op6
                        end
                    )
                end
            end
        end
    end
end;
_rylxhztgg3csa[192] = function(_r791syh4cu7bg, _r3nu42o6y1ajs)
    for _rt70xup89tfui, _rx3bmapbz3gre in (ipairs)({"HitboxHead", "HitboxHeadSmall"}) do
        local _rfat8a75pj0az = (_r791syh4cu7bg):FindFirstChild(_rx3bmapbz3gre, true);
        if (_rfat8a75pj0az and (_rfat8a75pj0az):IsA("BasePart")) then
            return _rfat8a75pj0az
        end
    end;
    return
        nil,
        ((_r3nu42o6y1ajs)["Position"] + ((Vector3)["new"])((26146 + -26146), 1.5, (2023 + -2023)))
end;
_rylxhztgg3csa[193] = function(_r6rcv6t8vyfwv)
    local _rwhejgrh2lyc5 = (_r6rcv6t8vyfwv and (_r6rcv6t8vyfwv)["EquippedItem"]);
    if (not _rwhejgrh2lyc5) then
        return false
    end;
    if (((type)((_rwhejgrh2lyc5)["_reload_cooldown"]) == "number") and ((_rwhejgrh2lyc5)["_reload_cooldown"] > (tick)(
    ))) then
        return true
    end;
    if ((_rwhejgrh2lyc5)["Info"] and ((_rwhejgrh2lyc5)["Info"])["MaxAmmo"]) then
        local _r4ya13fep6sof, _rf4212gcxqiyu = (pcall)(
            (_rwhejgrh2lyc5)["Get"], _rwhejgrh2lyc5, "Ammo"
        );
        if ((_r4ya13fep6sof and ((type)(_rf4212gcxqiyu) == "number")) and (_rf4212gcxqiyu <= (17486 + -17486))) then
            return true
        end
    end;
    return false
end;
_rylxhztgg3csa[194] = function(
    _rjl5t8lw78c4s, _rkr239e3d8vpt, _rteuo7batpbx7, _r7ysx9wbt44wk, _r26va75olaka, _r2muaj02ra86o,
    _rk0n7iiwphpay, _r4ytgp3j361f3, _rw42g828z9tw4, _ry28zft8czupj, _rr7w4il8uqsjx
)
    local _ro6ufem4uqys9 = (38434 + -38434);
    local _rrxzlf66zvw72 = (_rk0n7iiwphpay)["targetPriority"];
    local _rt0oh506ncu13 = (2611 - 2611);
    local _rbxmcon65f4r0 = false;
    if ((_rk0n7iiwphpay)["prioritizeHackers"] and (_rylxhztgg3csa[5])["UNREVENGED_IS_HACKER"]) then
        local _rwmqve8a437rt, _r7btl24xwwzq1 = (pcall)(
            (_rylxhztgg3csa[5])["UNREVENGED_IS_HACKER"], _rjl5t8lw78c4s
        );
        _rbxmcon65f4r0 = (_rwmqve8a437rt and (_r7btl24xwwzq1 == true))
    end;
    if _rbxmcon65f4r0 then
        _ro6ufem4uqys9 += (53838 + -53830)
    end;
    local _rdn87dlxt4bg8 = ((((_rkr239e3d8vpt)["Position"] - (_ry28zft8czupj)["Position"])) * _rylxhztgg3csa[41]);
    local _rt3r79pwth73w = false;
    if ((((_rdn87dlxt4bg8)["Magnitude"] > 0.05) and _rr7w4il8uqsjx) and ((_rr7w4il8uqsjx)["Magnitude"] > 0.05)) then
        _rt3r79pwth73w = (((_rr7w4il8uqsjx)["Unit"]):Dot((_rdn87dlxt4bg8)["Unit"]) > 0.88)
    end;
    if ((_rt3r79pwth73w or (_rteuo7batpbx7 < (1161 - 1151))) or (((_r2muaj02ra86o < (_rylxhztgg3csa[76] + 0.5)) and (_rteuo7batpbx7 < (54079 - 54009))))) then
        _ro6ufem4uqys9 += (23361 - 23359)
    end;
    if ((_rk0n7iiwphpay)["finishLowHealth"] and (_r7ysx9wbt44wk <= ((((tonumber)(
        (_rk0n7iiwphpay)["finishHealthPercent"]
    ) or (4029 - 3989))) / (2997 + -2897)))) then
        _ro6ufem4uqys9 += (38484 + -38480)
    end;
    if ((_rk0n7iiwphpay)["punishReload"] and (_rylxhztgg3csa[193])(_rjl5t8lw78c4s)) then
        _ro6ufem4uqys9 += (14705 + -14702)
    end;
    if (_rrxzlf66zvw72 == "Lowest Health") then
        _rt0oh506ncu13 = ((_r7ysx9wbt44wk * (21229 + -21129)) + (_rteuo7batpbx7 * 0.05))
    elseif (_rrxzlf66zvw72 == "Closest") then
        _rt0oh506ncu13 = _rteuo7batpbx7
    elseif (_rrxzlf66zvw72 == "Nearest To Crosshair") then
        local _r954s647ymzwq = (((_rkr239e3d8vpt)["Position"] + ((Vector3)["new"])(
            (27213 + -27213), 1.2, (3208 + -3208)
        )) - _rw42g828z9tw4);
        if ((_r954s647ymzwq)["Magnitude"] > 0.05) then
            _rt0oh506ncu13 = ((((math)["acos"])(
                ((math)["clamp"])(
                    ((_r4ytgp3j361f3)["LookVector"]):Dot((_r954s647ymzwq)["Unit"]),
                    (-(43556 - 43555)), (32410 - 32409)
                )
            ) * (24317 - 24217)) + (_rteuo7batpbx7 * 0.02))
        else
            _rt0oh506ncu13 = _rteuo7batpbx7
        end
    else
        _rt0oh506ncu13 = (_rteuo7batpbx7 * 0.01)
    end;
    if (not _r26va75olaka) then
        _rt0oh506ncu13 += (5005 + -4945)
    end;
    return _rt0oh506ncu13, _ro6ufem4uqys9
end;
((_rylxhztgg3csa[1])["rage"])["selectTarget"] = function(_r3auev8b3zb5e, _rthvrdtyokv7p)
    (_rylxhztgg3csa[52])(_r3auev8b3zb5e);
    if (not (_rylxhztgg3csa[47])["inMatch"]) then
        return nil
    end;
    local _r24ghpo64vykl = (_rylxhztgg3csa[11])["LocalFighter"];
    local _rvfj3njulsizk = (_r24ghpo64vykl and (_rylxhztgg3csa[43])(_r24ghpo64vykl));
    if (not _rvfj3njulsizk) then
        return nil
    end;
    local _r92w8wjb9pbz7 = ((workspace)["CurrentCamera"])["CFrame"];
    local _rh7cvlhhz6pyb = (_r92w8wjb9pbz7)["Position"];
    local _riu48iefkfqhf = ((_rylxhztgg3csa[1])["rage"])["cfg"];
    local _r7l6bc7hwmfvi = ((math)["clamp"])(
        ((tonumber)((_riu48iefkfqhf)["targetSwitchMargin"]) or 0.15), (16645 + -16645), 0.9
    );
    local _rbhdd9hbfcag6, _rqlszhjaoa881, _rxhpe6zqkz97g, _ryyw6kipc0j0z;
    local _rhz2eq8axmvfe = false;
    for _rj6cwwytzynag, _rojsjh8nmbmj in (pairs)((_rylxhztgg3csa[12])["Objects"]) do
        if ((((((_rojsjh8nmbmj ~= _r24ghpo64vykl) and (not (_rojsjh8nmbmj)["IsLocalPlayer"])) and (_rojsjh8nmbmj):IsAlive(
        )) and (not (_rylxhztgg3csa[53])(_rojsjh8nmbmj))) and (_rylxhztgg3csa[54])(_rojsjh8nmbmj)) and (not (_rylxhztgg3csa[45])(
            _rojsjh8nmbmj
        ))) then
            local _ryahxcema7wac, _rmofuauaaq7tp = (_rylxhztgg3csa[43])(_rojsjh8nmbmj);
            if ((_ryahxcema7wac and (_ryahxcema7wac)["Parent"]) and _rmofuauaaq7tp) then
                local _rqoan7hs3gbq3 = false;
                if ((_rojsjh8nmbmj)["Entity"] and ((_rojsjh8nmbmj)["Entity"])["Get"]) then
                    local _rz8xym3rnxin4, _rk73gco8w2b7j = (pcall)(
                        ((_rojsjh8nmbmj)["Entity"])["Get"], (_rojsjh8nmbmj)["Entity"],
                        "IsInvincible"
                    );
                    _rqoan7hs3gbq3 = (_rz8xym3rnxin4 and (_rk73gco8w2b7j == true))
                end;
                local _rjgd8ejvwmygv = false;
                if ((_rojsjh8nmbmj)["Entity"] and ((_rojsjh8nmbmj)["Entity"])["Humanoid"]) then
                    _rjgd8ejvwmygv = ((((_rojsjh8nmbmj)["Entity"])["Humanoid"])["Health"] <= (41587 + -41587))
                end;
                if (not _rjgd8ejvwmygv) then
                    local _re8ssg9dju7kk, _rvamvpuburpyx = (pcall)(
                        (_rojsjh8nmbmj)["GetHealth"], _rojsjh8nmbmj
                    );
                    _rjgd8ejvwmygv = ((_re8ssg9dju7kk and (_rvamvpuburpyx ~= nil)) and (_rvamvpuburpyx <= (41992 + -41992)))
                end;
                if ((not _rqoan7hs3gbq3) and (not _rjgd8ejvwmygv)) then
                    local _rlnr23hpwi8dx = ((((_ryahxcema7wac)["Position"] - _rh7cvlhhz6pyb)))["Magnitude"];
                    if (_rlnr23hpwi8dx <= _rylxhztgg3csa[48]) then
                        local _rnt9zio1d2poc, _rw8ts3wwmg7s5 = (pcall)(
                            (_rojsjh8nmbmj)["GetHealth"], _rojsjh8nmbmj
                        );
                        local _ryh0x84wpk1ux, _riv7720u3608x = (pcall)(
                            (_rojsjh8nmbmj)["GetMaxHealth"], _rojsjh8nmbmj
                        );
                        local _rtx1s6psyic0p = (62121 + -62120);
                        if ((((_rnt9zio1d2poc and _ryh0x84wpk1ux) and (tonumber)(_rw8ts3wwmg7s5)) and (tonumber)(
                            _riv7720u3608x
                        )) and ((tonumber)(_riv7720u3608x) > (42651 - 42651))) then
                            _rtx1s6psyic0p = ((math)["clamp"])(
                                ((tonumber)(_rw8ts3wwmg7s5) / (tonumber)(_riv7720u3608x)),
                                (23978 + -23978), (10715 - 10714)
                            )
                        end;
                        local _r6adyt020gd0c = (_rylxhztgg3csa[58])(
                            _rh7cvlhhz6pyb, _rmofuauaaq7tp, _ryahxcema7wac
                        );
                        local _raa6mgh5qq66j = nil;
                        (pcall)(
                            function()
                                _raa6mgh5qq66j = (((_ryahxcema7wac)["CFrame"])["LookVector"] * _rylxhztgg3csa[41])
                            end
                        );
                        local _r5tbiv0grk9ie, _r4imjsttxrjwt = (_rylxhztgg3csa[194])(
                            _rojsjh8nmbmj, _ryahxcema7wac, _rlnr23hpwi8dx, _rtx1s6psyic0p,
                            _r6adyt020gd0c, _r3auev8b3zb5e, _riu48iefkfqhf, _r92w8wjb9pbz7,
                            _rh7cvlhhz6pyb, _rvfj3njulsizk, _raa6mgh5qq66j
                        );
                        local _r8ehn4rsww7g4 = {
                            ["fighter"] = _rojsjh8nmbmj, ["root"] = _ryahxcema7wac,
                            ["model"] = _rmofuauaaq7tp, ["dist"] = _rlnr23hpwi8dx,
                            ["visible"] = _r6adyt020gd0c, ["aimPt"] = (_ryahxcema7wac)["Position"],
                            ["rageAim"] = (_ryahxcema7wac)["Position"], ["adsRoll"] = true,
                            ["lastSeen"] = ((_r6adyt020gd0c and _r3auev8b3zb5e) or (24967 - 24967)),
                            ["lastKnown"] = (_ryahxcema7wac)["Position"],
                            ["rageTier"] = _r4imjsttxrjwt, ["rageRank"] = _r5tbiv0grk9ie,
                            ["rageHp"] = _rtx1s6psyic0p
                        };
                        if (_rthvrdtyokv7p and ((_rthvrdtyokv7p)["fighter"] == _rojsjh8nmbmj)) then
                            _rhz2eq8axmvfe = true;
                            _rqlszhjaoa881, _rxhpe6zqkz97g, _ryyw6kipc0j0z =
                                _r8ehn4rsww7g4, _r4imjsttxrjwt, _r5tbiv0grk9ie;
                            if ((not _r6adyt020gd0c) and (_rthvrdtyokv7p)["lastSeen"]) then
                                (_r8ehn4rsww7g4)["lastSeen"] = (_rthvrdtyokv7p)["lastSeen"];
                                (_r8ehn4rsww7g4)["lastKnown"] = ((_rthvrdtyokv7p)["lastKnown"] or (_ryahxcema7wac)["Position"])
                            end
                        end;
                        if (((not _rbhdd9hbfcag6) or (_r4imjsttxrjwt > (_rbhdd9hbfcag6)["rageTier"])) or (((_r4imjsttxrjwt == (_rbhdd9hbfcag6)["rageTier"]) and (_r5tbiv0grk9ie < (_rbhdd9hbfcag6)["rageRank"])))) then
                            _rbhdd9hbfcag6 = _r8ehn4rsww7g4
                        end
                    end
                end
            end
        end
    end;
    if (not _rbhdd9hbfcag6) then
        return nil
    end;
    if (_rhz2eq8axmvfe and _rqlszhjaoa881) then
        local _r97lclidyle0u = false;
        if (_rxhpe6zqkz97g > (_rbhdd9hbfcag6)["rageTier"]) then
            _r97lclidyle0u = true
        elseif (_rxhpe6zqkz97g == (_rbhdd9hbfcag6)["rageTier"]) then
            _r97lclidyle0u = (not (((_rbhdd9hbfcag6)["rageRank"] < (_ryyw6kipc0j0z - ((math)["max"])(
                (_ryyw6kipc0j0z * _r7l6bc7hwmfvi), 0.5
            )))));
            if ((_rbhdd9hbfcag6)["visible"] and (not (_rqlszhjaoa881)["visible"])) then
                _r97lclidyle0u = false
            end
        end;
        if _r97lclidyle0u then
            _rbhdd9hbfcag6 = _rqlszhjaoa881
        end
    end;
    local _r7dwvj1vqhkxh, _rctr69ige884g = (_rylxhztgg3csa[192])(
        (_rbhdd9hbfcag6)["model"], (_rbhdd9hbfcag6)["root"]
    );
    local _r71bjt2q20ir8 = ((_r7dwvj1vqhkxh and (_r7dwvj1vqhkxh)["Position"]) or _rctr69ige884g);
    local _rss5jlekdofx3 = (_r24ghpo64vykl)["EquippedItem"];
    local _rubat51ecdgyc = (_rylxhztgg3csa[29])(_rss5jlekdofx3);
    if ((_rubat51ecdgyc)["melee"] and ((((_riu48iefkfqhf)["alwaysBackstab"] ~= false) or ((_riu48iefkfqhf)["knifeBackstab"] ~= false)))) then
        local _rlh7wmkeqyzr0 = (((_rbhdd9hbfcag6)["root"])["CFrame"])["LookVector"];
        local _rhjyuh03lkc2j = ((((_rbhdd9hbfcag6)["root"])["Position"] - (_rlh7wmkeqyzr0 * 0.9)) + ((Vector3)["new"])(
            (19538 - 19538), 1.2, (52369 - 52369)
        ));
        _r71bjt2q20ir8 = (_r71bjt2q20ir8):Lerp(_rhjyuh03lkc2j, 0.6)
    end;
    (_rbhdd9hbfcag6)["aimPt"] = _r71bjt2q20ir8;
    (_rbhdd9hbfcag6)["rageAim"] = _r71bjt2q20ir8;
    return _rbhdd9hbfcag6
end;
_rylxhztgg3csa[195] = function(_rczees1orwqxo, _rlcjkr812pkb5)
    local _rzhmymoawm8yz = (workspace)["CurrentCamera"];
    local _r5bexvchrlo80 = (_rczees1orwqxo - ((_rzhmymoawm8yz)["CFrame"])["Position"]);
    if ((_r5bexvchrlo80)["Magnitude"] < 0.05) then
        return (math)["pi"]
    end;
    _r5bexvchrlo80 = (_r5bexvchrlo80)["Unit"];
    local _r1rx455feuigp = ((math)["atan2"])((-(_r5bexvchrlo80)["X"]), (-(_r5bexvchrlo80)["Z"]));
    local _rndpwycdimcgx = ((math)["asin"])(
        ((math)["clamp"])((_r5bexvchrlo80)["Y"], (-(63589 - 63588)), (5414 - 5413))
    );
    local _rreei2zrjzitk = ((tonumber)((((_rylxhztgg3csa[1])["rage"])["cfg"])["stability"]) or (59721 + -59721));
    local _r6hocntxz40ee, _r2cih1aya6hx1 = _rndpwycdimcgx, _r1rx455feuigp;
    if (_rreei2zrjzitk > 0.001) then
        local _rlapt7028fud2, _rwc2ocm698flr = (pcall)(
            function()
                return (_rylxhztgg3csa[13])["Rotation"]
            end
        );
        if (_rlapt7028fud2 and ((typeof)(_rwc2ocm698flr) == "Vector2")) then
            local _rn10usg8tv3uu = ((math)["clamp"])(
                ((45175 + -45174) - ((math)["exp"])(((-_rlcjkr812pkb5) / _rreei2zrjzitk))),
                (56716 + -56716), (54496 + -54495)
            );
            _r6hocntxz40ee = ((_rwc2ocm698flr)["X"] + (((_rndpwycdimcgx - (_rwc2ocm698flr)["X"])) * _rn10usg8tv3uu));
            _r2cih1aya6hx1 = ((_rwc2ocm698flr)["Y"] + ((_rylxhztgg3csa[42])(
                (_r1rx455feuigp - (_rwc2ocm698flr)["Y"])
            ) * _rn10usg8tv3uu))
        end
    end;
    (_rylxhztgg3csa[13]):SetRotation(((Vector2)["new"])(_r6hocntxz40ee, _r2cih1aya6hx1));
    local _rv5ge6j1rr80f = ((math)["cos"])(_r6hocntxz40ee);
    local _r7xyduwf1j0le = ((-((math)["sin"])(_r2cih1aya6hx1)) * _rv5ge6j1rr80f);
    local _r4leod2a5v7h0 = ((math)["sin"])(_r6hocntxz40ee);
    local _rmfp8v1rfbidw = ((-((math)["cos"])(_r2cih1aya6hx1)) * _rv5ge6j1rr80f);
    return ((math)["acos"])(
        ((math)["clamp"])(
            (((Vector3)["new"])(_r7xyduwf1j0le, _r4leod2a5v7h0, _rmfp8v1rfbidw)):Dot(_r5bexvchrlo80),
            (-(61991 - 61990)), (41509 - 41508)
        )
    )
end;
((_rylxhztgg3csa[1])["rage"])["step"] = function(_rjmjhopynw5tf, _r4tvy5z3beuv4, _rrkph2ob4gycz)
    local _rjlxcs83yi1l6 = ((_rylxhztgg3csa[1])["rage"])["cfg"];
    local _r8of73lmg2tfo = (_rylxhztgg3csa[11])["LocalFighter"];
    if (not _r8of73lmg2tfo) then
        return
    end;
    local _rf34k5jhzyxjw = (_r8of73lmg2tfo)["EquippedItem"];
    if (not _rf34k5jhzyxjw) then
        (pcall)((_r8of73lmg2tfo)["EquipItem"], _r8of73lmg2tfo, (3695 + -3694));
        return
    end;
    if (_r4tvy5z3beuv4 >= ((((_rylxhztgg3csa[1])["rage"])["modsAt"] or (28519 + -28519)))) then
        ((_rylxhztgg3csa[1])["rage"])["modsAt"] = (_r4tvy5z3beuv4 + 0.25);
        (pcall)(((_rylxhztgg3csa[1])["rage"])["applyMods"], _r8of73lmg2tfo, _r4tvy5z3beuv4)
    end;
    local _rice9tku0d8xu = ((_r8of73lmg2tfo)["Items"] or {});
    local _ry4ynxz4i3cls, _rnje87a3qd9f7, _rkzug9uzadtrh, _rtqo4v3l0smzv =
        (_rice9tku0d8xu)[(64925 + -64924)], (_rice9tku0d8xu)[(64626 + -64624)],
        (_rice9tku0d8xu)[(50409 - 50406)], (_rice9tku0d8xu)[(25510 - 25506)];
    local _r26b323alopy5 = _rylxhztgg3csa[74];
    local function _r3hdhktsoizsk(_rdfnb91fm72h1)
        if (not _rdfnb91fm72h1) then
            return nil, nil
        end;
        local _ryavc6m84rupa, _ry8errvi0tx7 = (pcall)(
            (_rdfnb91fm72h1)["Get"], _rdfnb91fm72h1, "Ammo"
        );
        local _r97x5ridaxnp6, _rhttu5pcii9ao = (pcall)(
            function()
                return ((_rdfnb91fm72h1)["Info"] and ((_rdfnb91fm72h1)["Info"])["MaxAmmo"])
            end
        );
        return
            ((((_ryavc6m84rupa and ((type)(_ry8errvi0tx7) == "number"))) and _ry8errvi0tx7) or nil),
            (((((_r97x5ridaxnp6 and ((type)(_rhttu5pcii9ao) == "number")) and (_rhttu5pcii9ao > (38913 + -38913)))) and _rhttu5pcii9ao) or nil)
    end;
    local function _r9wvi2oj9aja2(_rb1l4cgvniaqd)
        if (not _rb1l4cgvniaqd) then
            return false
        end;
        return (((_rylxhztgg3csa[29])(_rb1l4cgvniaqd))["melee"] == true)
    end;
    local function _r32b1egdgus63(_rmw9dqevfyxjr)
        if (not _rmw9dqevfyxjr) then
            return false
        end;
        if (((_rmw9dqevfyxjr)["Name"] == "Spray") or ((_rmw9dqevfyxjr)["Name"] == "Exogun")) then
            return true
        end;
        return (((_rylxhztgg3csa[29])(_rmw9dqevfyxjr))["penetrates"] == true)
    end;
    local function _reqk2rtotfprv(_rzdgxp5fnd3en)
        if (not _rzdgxp5fnd3en) then
            return false
        end;
        if (_r9wvi2oj9aja2)(_rzdgxp5fnd3en) then
            return true
        end;
        local _rrd2de0ad9t1u, _rmyolt9st4blw = (_r3hdhktsoizsk)(_rzdgxp5fnd3en);
        if (_rmyolt9st4blw == nil) then
            return true
        end;
        return ((_rrd2de0ad9t1u ~= nil) and (_rrd2de0ad9t1u > (21428 + -21428)))
    end;
    local function _rhqz9l3b8xkrg(_rey3lf6tqwzma)
        if (_rey3lf6tqwzma == nil) then
            return (62657 - 62657)
        end;
        if (_rey3lf6tqwzma == _ry4ynxz4i3cls) then
            return (43322 + -43321)
        end;
        if (_rey3lf6tqwzma == _rnje87a3qd9f7) then
            return (4302 + -4300)
        end;
        if (_rey3lf6tqwzma == _rkzug9uzadtrh) then
            return (54939 + -54936)
        end;
        if (_rey3lf6tqwzma == _rtqo4v3l0smzv) then
            return (53533 + -53529)
        end;
        return (56889 + -56889)
    end;
    local _r84euypqwivcz = (_rhqz9l3b8xkrg)(_rf34k5jhzyxjw);
    local function _ral5wvl4zlpep(_ri9p7va85ise6, _rxdx5r1dk071f)
        if (_ri9p7va85ise6 == _r84euypqwivcz) then
            return true
        end;
        if (_r4tvy5z3beuv4 < ((((_rylxhztgg3csa[1])["rage"])["equipBusyUntil"] or (6310 + -6310)))) then
            return false
        end;
        if (not (_rice9tku0d8xu)[_ri9p7va85ise6]) then
            return false
        end;
        ((_rylxhztgg3csa[1])["rage"])["equipBusyUntil"] = (_r4tvy5z3beuv4 + 0.32);
        (_rylxhztgg3csa[175])();
        (_rylxhztgg3csa[174])(false);
        _rylxhztgg3csa[179] = nil;
        (pcall)(
            _rylxhztgg3csa[7], ((_rylxhztgg3csa[11])["LocalFighter"])["EquipItem"],
            (_rylxhztgg3csa[11])["LocalFighter"], _ri9p7va85ise6
        );
        if (_ri9p7va85ise6 == (24605 - 24603)) then
            ((_rylxhztgg3csa[1])["rage"])["swappedAt"] = _r4tvy5z3beuv4
        end;
        (_rylxhztgg3csa[26])("rage", ("swap " .. (tostring)((_rxdx5r1dk071f or _ri9p7va85ise6))));
        return true
    end;
    local _rpkwhr58tm8s1 = ((_r26b323alopy5 and (_r26b323alopy5)["fighter"]) and ((_r26b323alopy5)["fighter"])["EquippedItem"]);
    local _rpnvo35gv0nwu = (((_rpkwhr58tm8s1 ~= nil) and ((_rpkwhr58tm8s1)["Info"] ~= nil)) and (((_rpkwhr58tm8s1)["Info"])["DeflectDuration"] ~= nil));
    local _rvm6vfy2094qy = _rpnvo35gv0nwu;
    local _rerxy0v9mpjz8 = ((_rpkwhr58tm8s1 ~= nil) and ((_rpkwhr58tm8s1)["Name"] == "Riot Shield"));
    local _r7c0atefbly5v = (_r9wvi2oj9aja2)(_rf34k5jhzyxjw);
    local _r846tqx93mr5r = (_r32b1egdgus63)(_rf34k5jhzyxjw);
    local _r72l5iu2tvavc = (((_r84euypqwivcz == (9402 - 9400)) and "secondary") or ((((_r84euypqwivcz == (55009 - 55006)) and "melee") or ((((_r84euypqwivcz == (62911 - 62907)) and "utility") or "primary")))));
    _rylxhztgg3csa[166] = _r72l5iu2tvavc;
    local function _rrl50xwewmou6(_r33kz671t42ch)
        local _rjxyyyefisph7 = (_rylxhztgg3csa[29])(_r33kz671t42ch);
        if (_rjxyyyefisph7)["melee"] then
            local _rb8mfbo4xpzp = ((((_rjlxcs83yi1l6)["extendMelee"] and (tonumber)(
                (_rjlxcs83yi1l6)["extendMeleeRange"]
            ))) or (59087 - 59087));
            return ((((_rjxyyyefisph7)["meleeRange"] or (7477 - 7468))) + _rb8mfbo4xpzp)
        end;
        local _rneepfq5s3ns5, _rsjppadrrh45o = (_rylxhztgg3csa[31])(_r33kz671t42ch);
        return _rsjppadrrh45o
    end;
    local _r25dzd810ufip = nil;
    if ((_r26b323alopy5 and (_r26b323alopy5)["root"]) and ((_r26b323alopy5)["root"])["Parent"]) then
        local _rkmar383l8xtb = (_r26b323alopy5)["dist"];
        local _rrq5je4ibeghk = (((_rvm6vfy2094qy and (_rjlxcs83yi1l6)["counterDeflect"])) or ((_rerxy0v9mpjz8 and (_rjlxcs83yi1l6)["counterShield"])));
        if (_rrq5je4ibeghk and (not _r846tqx93mr5r)) then
            if (((not _r7c0atefbly5v) and _rkzug9uzadtrh) and (_rkmar383l8xtb < (42084 - 42054))) then
                _r25dzd810ufip = (16153 - 16150)
            end
        elseif _r7c0atefbly5v then
            if (_rkmar383l8xtb > ((_rrl50xwewmou6)(_rf34k5jhzyxjw) + (34569 + -34566))) then
                if (_reqk2rtotfprv)(_ry4ynxz4i3cls) then
                    _r25dzd810ufip = (39296 + -39295)
                elseif (_reqk2rtotfprv)(_rnje87a3qd9f7) then
                    _r25dzd810ufip = (43700 - 43698)
                end
            end
        elseif ((_r84euypqwivcz == (12508 - 12504)) or (_r84euypqwivcz == (64982 + -64982))) then
            if (_reqk2rtotfprv)(_ry4ynxz4i3cls) then
                _r25dzd810ufip = (64286 + -64285)
            elseif (_reqk2rtotfprv)(_rnje87a3qd9f7) then
                _r25dzd810ufip = (50601 - 50599)
            elseif _rkzug9uzadtrh then
                _r25dzd810ufip = (51523 - 51520)
            end
        end;
        if ((not _r25dzd810ufip) and (not (_rjlxcs83yi1l6)["useHeld"])) then
            if (_r72l5iu2tvavc == "secondary") then
                local _r2r4uyf3dpv6t = ((tonumber)((_rjlxcs83yi1l6)["preferGunBeyond"]) or (45283 + -45263));
                if ((_reqk2rtotfprv)(_ry4ynxz4i3cls) and (((not (_reqk2rtotfprv)(_rnje87a3qd9f7)) or ((((_r4tvy5z3beuv4 - ((((_rylxhztgg3csa[1])["rage"])["swappedAt"] or (54256 - 54256)))) > 2.0) and (((not (_r26b323alopy5)["visible"]) or (_rkmar383l8xtb > _r2r4uyf3dpv6t)))))))) then
                    _r25dzd810ufip = (56681 + -56680)
                elseif ((((not (_reqk2rtotfprv)(_rnje87a3qd9f7)) and (not (_reqk2rtotfprv)(
                    _ry4ynxz4i3cls
                ))) and _rkzug9uzadtrh) and (_rkmar383l8xtb < (21031 - 21021))) then
                    _r25dzd810ufip = (38758 + -38755)
                end
            elseif (_r72l5iu2tvavc == "primary") then
                local _ryzdrh3a7v2z2 = ((tonumber)((_rjlxcs83yi1l6)["preferHeldClose"]) or (49064 + -49052));
                local _rl5vs0o69lo9n = (((_ry4ynxz4i3cls ~= nil) and ((type)(
                    (_ry4ynxz4i3cls)["_reload_cooldown"]
                ) == "number")) and ((_ry4ynxz4i3cls)["_reload_cooldown"] > _r4tvy5z3beuv4));
                if (not (_reqk2rtotfprv)(_ry4ynxz4i3cls)) then
                    local _rkz6uajp49n93 = ((_rjlxcs83yi1l6)["onEmpty"] or "SwapOrReload");
                    if (((_rkz6uajp49n93 ~= "Reload") and (_reqk2rtotfprv)(_rnje87a3qd9f7)) and (((_rkz6uajp49n93 == "Swap") or (((_r26b323alopy5)["visible"] and (_rkmar383l8xtb <= (64059 - 63969))))))) then
                        _r25dzd810ufip = (24060 + -24058)
                    elseif (_rkzug9uzadtrh and (_rkmar383l8xtb < (15932 + -15920))) then
                        _r25dzd810ufip = (20794 - 20791)
                    end
                elseif ((_rl5vs0o69lo9n and (_rkmar383l8xtb < _ryzdrh3a7v2z2)) and (_reqk2rtotfprv)(
                    _rnje87a3qd9f7
                )) then
                    _r25dzd810ufip = (7033 - 7031)
                end
            end
        end
    else
        if ((_r84euypqwivcz == (59419 + -59415)) or (_r84euypqwivcz == (43266 + -43266))) then
            if (_reqk2rtotfprv)(_ry4ynxz4i3cls) then
                _r25dzd810ufip = (56591 - 56590)
            elseif (_reqk2rtotfprv)(_rnje87a3qd9f7) then
                _r25dzd810ufip = (57894 - 57892)
            elseif _rkzug9uzadtrh then
                _r25dzd810ufip = (5469 - 5466)
            end
        elseif (_r7c0atefbly5v and (((_reqk2rtotfprv)(_ry4ynxz4i3cls) or (_reqk2rtotfprv)(
            _rnje87a3qd9f7
        )))) then
            _r25dzd810ufip = (((_reqk2rtotfprv)(_ry4ynxz4i3cls) and (36544 + -36543)) or (32319 - 32317))
        end
    end;
    if (_r25dzd810ufip and (_r25dzd810ufip ~= _r84euypqwivcz)) then
        if (_ral5wvl4zlpep)(_r25dzd810ufip, "policy") then
            return
        end
    end;
    _rf34k5jhzyxjw = (_r8of73lmg2tfo)["EquippedItem"];
    if (not _rf34k5jhzyxjw) then
        return
    end;
    local _rsu0wrljovda1 = (_rylxhztgg3csa[30])(_rf34k5jhzyxjw);
    local _ru4cz5d22ng9p = (_rylxhztgg3csa[29])(_rf34k5jhzyxjw);
    _r7c0atefbly5v = ((_ru4cz5d22ng9p)["melee"] == true);
    _rylxhztgg3csa[166] = ((((((_rf34k5jhzyxjw == _rnje87a3qd9f7) and "secondary")) or (((_rf34k5jhzyxjw == _rkzug9uzadtrh) and "melee"))) or (((_rf34k5jhzyxjw == _rtqo4v3l0smzv) and "utility"))) or "primary");
    (_rylxhztgg3csa[25])["weapon"] = ((_rf34k5jhzyxjw)["Name"] .. " (rage)");
    if ((_ru4cz5d22ng9p)["alwaysAim"] or (((((_rsu0wrljovda1 == "auto") and _r26b323alopy5) and (_r26b323alopy5)["visible"]) and ((_r26b323alopy5)["dist"] > (56313 - 56293))))) then
        (_rylxhztgg3csa[174])(true)
    elseif _rylxhztgg3csa[162] then
        (_rylxhztgg3csa[174])(false)
    end;
    if (((not _r26b323alopy5) or (not (_r26b323alopy5)["root"])) or (not ((_r26b323alopy5)["root"])["Parent"])) then
        (_rylxhztgg3csa[175])();
        return
    end;
    if (_rsu0wrljovda1 == "throw") then
        return
    end;
    local _rsgu6uma7f1a8 = (((workspace)["CurrentCamera"])["CFrame"])["Position"];
    local _rmz0ne1oz8lip = (((_r26b323alopy5)["rageAim"] or (_r26b323alopy5)["aimPt"]) or ((((_r26b323alopy5)["root"])["Position"] + ((Vector3)["new"])(
        (9520 + -9520), 1.5, (15277 - 15277)
    ))));
    local _rlb8lccobwcbc = ((_r7c0atefbly5v and (_rrl50xwewmou6)(_rf34k5jhzyxjw)) or ((((select)(
        (43855 - 43853), (_rylxhztgg3csa[31])(_rf34k5jhzyxjw)
    ) * 1.15) + (26548 + -26546))));
    local _roolb5hbpjexr = (_rylxhztgg3csa[195])(_rmz0ne1oz8lip, _rjmjhopynw5tf);
    local _reuiuwjx4c2ci = (((type)((_rf34k5jhzyxjw)["_reload_cooldown"]) == "number") and ((_rf34k5jhzyxjw)["_reload_cooldown"] > _r4tvy5z3beuv4));
    local _rm3vakhzh1z10, _ra4z6polajf9j = (_r3hdhktsoizsk)(_rf34k5jhzyxjw);
    local _rt4p89v69pdfq = ((((not _r7c0atefbly5v)) and (_ra4z6polajf9j ~= nil)) and (((_rm3vakhzh1z10 == nil) or (_rm3vakhzh1z10 <= (59075 + -59075)))));
    if (_rt4p89v69pdfq or _reuiuwjx4c2ci) then
        (_rylxhztgg3csa[175])();
        if ((_rt4p89v69pdfq and (not _reuiuwjx4c2ci)) and ((_r4tvy5z3beuv4 - ((((_rylxhztgg3csa[1])["rage"])["lastReloadAt"] or (45097 + -45097)))) >= 0.3)) then
            ((_rylxhztgg3csa[1])["rage"])["lastReloadAt"] = _r4tvy5z3beuv4;
            (_rylxhztgg3csa[7])(
                (_rylxhztgg3csa[11])["EquippedItemInput"], _rylxhztgg3csa[11], "StartReloading"
            )
        end;
        return
    end;
    if (((_rvm6vfy2094qy and (_rjlxcs83yi1l6)["counterDeflect"]) and (not _r846tqx93mr5r)) and (not _r7c0atefbly5v)) then
        (_rylxhztgg3csa[175])();
        return
    end;
    if ((((not _r7c0atefbly5v) and (_r26b323alopy5)["visible"]) and ((_r26b323alopy5)["dist"] < (40468 - 40459))) and (_r4tvy5z3beuv4 >= ((((_rylxhztgg3csa[1])["rage"])["nextQuickMelee"] or (49432 - 49432))))) then
        ((_rylxhztgg3csa[1])["rage"])["nextQuickMelee"] = (_r4tvy5z3beuv4 + 0.9);
        (pcall)((_r8of73lmg2tfo)["QuickAttackDown"], _r8of73lmg2tfo, "Melee");
        ((task)["delay"])(
            0.1,
            function()
                if (_rylxhztgg3csa[27])() then
                    local _rallw0hvy78ad = (_rylxhztgg3csa[11])["LocalFighter"];
                    if _rallw0hvy78ad then
                        (pcall)((_rallw0hvy78ad)["QuickAttackUp"], _rallw0hvy78ad, "Melee")
                    end
                end
            end
        )
    end;
    if (not (_r26b323alopy5)["visible"]) then
        (_rylxhztgg3csa[175])();
        return
    end;
    if ((_r26b323alopy5)["dist"] > _rlb8lccobwcbc) then
        (_rylxhztgg3csa[175])();
        return
    end;
    local _rr0h7n6ffeidm;
    if _r7c0atefbly5v then
        _rr0h7n6ffeidm = (_roolb5hbpjexr < 0.9)
    else
        _rr0h7n6ffeidm = (_roolb5hbpjexr < ((math)["rad"])((2505 + -2502)));
        if _rr0h7n6ffeidm then
            (_rylxhztgg3csa[57])((_r26b323alopy5)["model"]);
            local _r5ukkomblfm2 = (workspace):Raycast(
                _rsgu6uma7f1a8, (_rmz0ne1oz8lip - _rsgu6uma7f1a8), _rylxhztgg3csa[55]
            );
            _rr0h7n6ffeidm = (((not _r5ukkomblfm2)) or (((((_rmz0ne1oz8lip - (_r5ukkomblfm2)["Position"])))["Magnitude"] < 2.2)))
        end
    end;
    if ((_ru4cz5d22ng9p)["scopeTime"] and (((not _rylxhztgg3csa[162]) or ((_r4tvy5z3beuv4 - _rylxhztgg3csa[173]) < (_ru4cz5d22ng9p)["scopeTime"])))) then
        (_rylxhztgg3csa[175])();
        return
    end;
    if (not _rr0h7n6ffeidm) then
        (_rylxhztgg3csa[175])();
        return
    end;
    if (_rsu0wrljovda1 == "auto") then
        if (_r4tvy5z3beuv4 >= (_rylxhztgg3csa[164] + 0.03)) then
            _rylxhztgg3csa[164] = _r4tvy5z3beuv4;
            if (not _rylxhztgg3csa[163]) then
                _rylxhztgg3csa[163] = true;
                (_rylxhztgg3csa[25])["shots"] += (44986 - 44985)
            end;
            (_rylxhztgg3csa[7])(
                (_rylxhztgg3csa[11])["EquippedItemInput"], _rylxhztgg3csa[11], "StartShooting"
            )
        end
    else
        local _rxn71cw3a2sc5 = ((_r7c0atefbly5v and 0.085) or 0.045);
        if (_r4tvy5z3beuv4 >= (_rylxhztgg3csa[164] + _rxn71cw3a2sc5)) then
            _rylxhztgg3csa[164] = _r4tvy5z3beuv4;
            (_rylxhztgg3csa[25])["shots"] += (20146 - 20145);
            (_rylxhztgg3csa[7])(
                (_rylxhztgg3csa[11])["EquippedItemInput"], _rylxhztgg3csa[11], "StartShooting"
            );
            local _r21rcja3h7vvd = _rf34k5jhzyxjw;
            local _rp65zhxopok03 = ((math)["clamp"])(
                (0.025 * (((tonumber)((_rjlxcs83yi1l6)["shootFrames"]) or (30463 - 30462)))), 0.02,
                0.12
            );
            ((task)["delay"])(
                _rp65zhxopok03,
                function()
                    if (_rylxhztgg3csa[27])() then
                        local _r9lhmuuw715cp = (_rylxhztgg3csa[11])["LocalFighter"];
                        if (_r9lhmuuw715cp and ((_r9lhmuuw715cp)["EquippedItem"] == _r21rcja3h7vvd)) then
                            (_rylxhztgg3csa[7])(
                                (_rylxhztgg3csa[11])["EquippedItemInput"], _rylxhztgg3csa[11],
                                "FinishShooting"
                            )
                        end
                    end
                end
            )
        end
    end
end;
((_rylxhztgg3csa[1])["rage"])["activate"] = function(_rabuu3s4xsqm)
    ((_rylxhztgg3csa[1])["rage"])["active"] = true;
    ((_rylxhztgg3csa[1])["rage"])["source"] = (tostring)((_rabuu3s4xsqm or "manual"));
    ((_rylxhztgg3csa[1])["rage"])["activatedAt"] = (tick)();
    ((_rylxhztgg3csa[1])["rage"])["swappedAt"] = (26076 - 26076);
    ((_rylxhztgg3csa[1])["rage"])["lastReloadAt"] = (14860 + -14860);
    ((_rylxhztgg3csa[1])["rage"])["nextQuickMelee"] = (11363 + -11363);
    ((_rylxhztgg3csa[1])["rage"])["equipBusyUntil"] = (46543 + -46543);
    ((_rylxhztgg3csa[1])["rage"])["modsAt"] = (48486 - 48486);
    _rylxhztgg3csa[176] = (25435 - 25435);
    (_rylxhztgg3csa[175])();
    (_rylxhztgg3csa[174])(false);
    (_rylxhztgg3csa[26])(
        "rage", ("ragebot on (" .. (((_rylxhztgg3csa[1])["rage"])["source"] .. ")"))
    );
    if (_rylxhztgg3csa[5])["UNREVENGED_RAGE_LOADOUT"] then
        (pcall)((_rylxhztgg3csa[5])["UNREVENGED_RAGE_LOADOUT"])
    end;
    if (_rylxhztgg3csa[5])["UNREVENGED_RAGE_UI_SYNC"] then
        (pcall)((_rylxhztgg3csa[5])["UNREVENGED_RAGE_UI_SYNC"])
    end
end;
((_rylxhztgg3csa[1])["rage"])["deactivate"] = function()
    ((_rylxhztgg3csa[1])["rage"])["active"] = false;
    ((_rylxhztgg3csa[1])["rage"])["source"] = nil;
    (((_rylxhztgg3csa[1])["rage"])["restoreMods"])();
    (_rylxhztgg3csa[175])();
    (_rylxhztgg3csa[174])(false);
    _rylxhztgg3csa[166] = "primary";
    _rylxhztgg3csa[176] = (19406 - 19406);
    if (_rylxhztgg3csa[5])["UNREVENGED_RAGE_UI_SYNC"] then
        (pcall)((_rylxhztgg3csa[5])["UNREVENGED_RAGE_UI_SYNC"])
    end
end;
(_rylxhztgg3csa[1])["sniperDuel"] = {
    ["active"] = false, ["enabled"] = true, ["perEnemy"] = (setmetatable)({}, {["__mode"] = "k"}),
    ["activatedAt"] = (12724 - 12724), ["lastEnemySniperAt"] = (40183 + -40183),
    ["lastCause"] = nil, ["swapLockAt"] = (13995 - 13995), ["nextSniperAt"] = (2048 - 2048),
    ["reloadTryAt"] = (18794 - 18794), ["scanAt"] = (50818 - 50818)
};
((_rylxhztgg3csa[1])["sniperDuel"])["isSniperItem"] = function(_rpnshq2ic7p3h)
    if (not _rpnshq2ic7p3h) then
        return false
    end;
    if ((_rpnshq2ic7p3h)["Name"] == "Sniper") then
        return true
    end;
    local _ruxh8r0tw310r = (_rylxhztgg3csa[29])(_rpnshq2ic7p3h);
    return (((_ruxh8r0tw310r)["alwaysAim"] == true) and ((_ruxh8r0tw310r)["scopeTime"] ~= nil))
end;
((_rylxhztgg3csa[1])["sniperDuel"])["reset"] = function()
    local _rhyw3q8ee7in = (_rylxhztgg3csa[1])["sniperDuel"];
    (_rhyw3q8ee7in)["active"] = false;
    (_rhyw3q8ee7in)["perEnemy"] = (setmetatable)({}, {["__mode"] = "k"});
    (_rhyw3q8ee7in)["activatedAt"] = (10622 - 10622);
    (_rhyw3q8ee7in)["lastEnemySniperAt"] = (40997 - 40997);
    (_rhyw3q8ee7in)["lastCause"] = nil;
    (_rhyw3q8ee7in)["swapLockAt"] = (16329 + -16329);
    (_rhyw3q8ee7in)["nextSniperAt"] = (16530 - 16530);
    (_rhyw3q8ee7in)["reloadTryAt"] = (57417 + -57417);
    (_rhyw3q8ee7in)["scanAt"] = (60977 - 60977);
    if (_rylxhztgg3csa[5])["UNREVENGED_SNIPER_UI_SYNC"] then
        (pcall)((_rylxhztgg3csa[5])["UNREVENGED_SNIPER_UI_SYNC"])
    end
end;
((_rylxhztgg3csa[1])["sniperDuel"])["activate"] = function(_rdxc4uat7v5dv, _rz1im6a700307)
    local _r1ljk8n5hsaja = (_rylxhztgg3csa[1])["sniperDuel"];
    if (not (_r1ljk8n5hsaja)["enabled"]) then
        return
    end;
    if (_r1ljk8n5hsaja)["active"] then
        return
    end;
    (_r1ljk8n5hsaja)["active"] = true;
    (_r1ljk8n5hsaja)["activatedAt"] = _rdxc4uat7v5dv;
    (_r1ljk8n5hsaja)["lastEnemySniperAt"] = _rdxc4uat7v5dv;
    (_r1ljk8n5hsaja)["lastCause"] = _rz1im6a700307;
    (_r1ljk8n5hsaja)["scanAt"] = (7839 + -7839);
    (_r1ljk8n5hsaja)["swapLockAt"] = (61417 + -61417);
    (_r1ljk8n5hsaja)["nextSniperAt"] = (2977 - 2977);
    (_r1ljk8n5hsaja)["reloadTryAt"] = (3695 + -3695);
    (_rylxhztgg3csa[59])["heat"] = (15626 + -15625);
    (_rylxhztgg3csa[59])["peak"] = (14093 + -14092);
    (_rylxhztgg3csa[59])["target"] = (55599 + -55598);
    _rylxhztgg3csa[77] = (56330 + -56330);
    _rylxhztgg3csa[76] = (_rdxc4uat7v5dv + (35039 + -35036));
    (_rylxhztgg3csa[26])("duel", ("sniper duel: " .. (tostring)(_rz1im6a700307)));
    if (_rylxhztgg3csa[5])["UNREVENGED_DEBUG"] then
        ((_rylxhztgg3csa[5])["UNREVENGED_DEBUG"])["sniperDuel"] = true;
        ((_rylxhztgg3csa[5])["UNREVENGED_DEBUG"])["sniperDuelWhy"] = (tostring)(_rz1im6a700307)
    end;
    if (_rylxhztgg3csa[5])["UNREVENGED_SNIPER_LOADOUT"] then
        (pcall)((_rylxhztgg3csa[5])["UNREVENGED_SNIPER_LOADOUT"])
    end;
    if (_rylxhztgg3csa[5])["UNREVENGED_SNIPER_UI_SYNC"] then
        (pcall)((_rylxhztgg3csa[5])["UNREVENGED_SNIPER_UI_SYNC"])
    end
end;
((_rylxhztgg3csa[1])["sniperDuel"])["deactivate"] = function(_rleqgqd263c1)
    local _rr0ffggrnc5dn = (_rylxhztgg3csa[1])["sniperDuel"];
    if (not (_rr0ffggrnc5dn)["active"]) then
        return
    end;
    (_rr0ffggrnc5dn)["active"] = false;
    if (_rylxhztgg3csa[5])["UNREVENGED_DEBUG"] then
        ((_rylxhztgg3csa[5])["UNREVENGED_DEBUG"])["sniperDuel"] = false
    end;
    (_rylxhztgg3csa[26])(
        "duel",
        ("sniper duel off" .. (((_rleqgqd263c1 and ((" (" .. ((tostring)(_rleqgqd263c1) .. ")")))) or "")))
    );
    if (_rylxhztgg3csa[5])["UNREVENGED_SNIPER_UI_SYNC"] then
        (pcall)((_rylxhztgg3csa[5])["UNREVENGED_SNIPER_UI_SYNC"])
    end
end;
((_rylxhztgg3csa[1])["sniperDuel"])["onDamage"] = function(
    _r2gnzf91d1esl, _r58bpb5ipzf5b, _rs2hlxm38dwh5, _rmxw0eru0xuqv, _rjawwlx64endl, _rvx6sgeuafocw,
    _ry5wxapz9pcce
)
    local _rv63afun5ifwe = (_rylxhztgg3csa[1])["sniperDuel"];
    if (not (_rv63afun5ifwe)["enabled"]) then
        return
    end;
    if (not (_rylxhztgg3csa[59])["inMatch"]) then
        return
    end;
    if ((not _rvx6sgeuafocw) or (not (_rvx6sgeuafocw)["Parent"])) then
        return
    end;
    _rjawwlx64endl = ((tonumber)(_rjawwlx64endl) or (19708 - 19608));
    if (_rjawwlx64endl <= (44202 - 44202)) then
        _rjawwlx64endl = (37757 - 37657)
    end;
    local _r9kp9sics65a5 = (workspace)["CurrentCamera"];
    if (not _r9kp9sics65a5) then
        return
    end;
    local _r20jtn2pnhx87 = ((_r9kp9sics65a5)["CFrame"])["Position"];
    local _rjtsn9bpdwwtv, _rbk3554gqexsx;
    for _rqkvb5gh93y8l, _r1sivhysyauw6 in (pairs)((_rylxhztgg3csa[12])["Objects"]) do
        if ((((((_r1sivhysyauw6 ~= _ry5wxapz9pcce) and (not (_r1sivhysyauw6)["IsLocalPlayer"])) and (_r1sivhysyauw6):IsAlive(
        )) and (not (_rylxhztgg3csa[53])(_r1sivhysyauw6))) and (_rylxhztgg3csa[54])(_r1sivhysyauw6)) and (not (_rylxhztgg3csa[45])(
            _r1sivhysyauw6
        ))) then
            local _r1sp6phbt6e6e = (_r1sivhysyauw6)["EquippedItem"];
            if ((_rv63afun5ifwe)["isSniperItem"])(_r1sp6phbt6e6e) then
                local _r530j4mwtftpz, _rsxr2hav0uhd6 = (_rylxhztgg3csa[43])(_r1sivhysyauw6);
                if (_r530j4mwtftpz and (_r530j4mwtftpz)["Parent"]) then
                    local _r474i7gtdl7w4 = (((_rvx6sgeuafocw)["Position"] - (_r530j4mwtftpz)["Position"]));
                    local _rfqkwvl2jgo3j = (_r474i7gtdl7w4)["Magnitude"];
                    local _rik0i562uv4a7 = (36897 - 36897);
                    local _rhk66pb4q4fzk = ((_r530j4mwtftpz)["CFrame"])["LookVector"];
                    if ((_rfqkwvl2jgo3j > 0.1) and ((_rhk66pb4q4fzk):Dot((_r474i7gtdl7w4)["Unit"]) > 0.72)) then
                        _rik0i562uv4a7 += (26960 + -26956)
                    end;
                    if (_rsxr2hav0uhd6 and (_rylxhztgg3csa[58])(
                        _r20jtn2pnhx87, _rsxr2hav0uhd6, _r530j4mwtftpz
                    )) then
                        _rik0i562uv4a7 += (20741 - 20738)
                    end;
                    _rik0i562uv4a7 -= (_rfqkwvl2jgo3j * 0.01);
                    if ((not _rjtsn9bpdwwtv) or (_rik0i562uv4a7 > _rbk3554gqexsx)) then
                        _rjtsn9bpdwwtv, _rbk3554gqexsx = _r1sivhysyauw6, _rik0i562uv4a7
                    end
                end
            end
        end
    end;
    if (not _rjtsn9bpdwwtv) then
        return
    end;
    local _rlsx9yqimbooj = ((_rv63afun5ifwe)["perEnemy"])[_rjtsn9bpdwwtv];
    if (not _rlsx9yqimbooj) then
        _rlsx9yqimbooj = {
            ["count"] = (34207 - 34207), ["headTimes"] = {}, ["last"] = (33997 - 33997)
        };
        ((_rv63afun5ifwe)["perEnemy"])[_rjtsn9bpdwwtv] = _rlsx9yqimbooj
    end;
    (_rlsx9yqimbooj)["last"] = _r2gnzf91d1esl;
    (_rlsx9yqimbooj)["count"] = ((((_rlsx9yqimbooj)["count"] or (14611 - 14611))) + (36493 - 36492));
    local _rd98jnjxy9pck = (((_rmxw0eru0xuqv <= (17725 - 17725))) or ((_r58bpb5ipzf5b >= (_rs2hlxm38dwh5 - 0.5))));
    local _rgiv7l4kirgb0 = (_r58bpb5ipzf5b >= (_rjawwlx64endl * 0.40));
    local _rhb546gr8ctn4 = (_rd98jnjxy9pck or _rgiv7l4kirgb0);
    if _rhb546gr8ctn4 then
        local _r71cbadaoj9w7 = (_rlsx9yqimbooj)["headTimes"];
        ((table)["insert"])(_r71cbadaoj9w7, _r2gnzf91d1esl);
        for _r6bpvloyhj374 = (#_r71cbadaoj9w7), (40133 - 40132), (-(44112 + -44111)) do
            if ((_r2gnzf91d1esl - (_r71cbadaoj9w7)[_r6bpvloyhj374]) > (13203 + -13195)) then
                ((table)["remove"])(_r71cbadaoj9w7, _r6bpvloyhj374)
            end
        end
    end;
    local _rtgc76wrfuyqs = (22264 + -22264);
    local _rmfwjjckzx2fy = (_r2gnzf91d1esl - (24506 - 24496));
    for _rceuq5j14o7h8, _rp6brqo8theyy in (pairs)((_rv63afun5ifwe)["perEnemy"]) do
        for _rt44bh4fajc8g, _rajhj7vhsqetl in (ipairs)(((_rp6brqo8theyy)["headTimes"] or {})) do
            if (_rajhj7vhsqetl >= _rmfwjjckzx2fy) then
                _rtgc76wrfuyqs += (35376 - 35375)
            end
        end
    end;
    if ((#(_rlsx9yqimbooj)["headTimes"]) >= (35953 - 35951)) then
        ((_rv63afun5ifwe)["activate"])(
            _r2gnzf91d1esl,
            ("enemy sniper headshotting " .. (tostring)(((_rjtsn9bpdwwtv)["Name"] or "us")))
        )
    elseif (_rtgc76wrfuyqs >= (51192 + -51189)) then
        ((_rv63afun5ifwe)["activate"])(_r2gnzf91d1esl, "enemy team headshotting with snipers")
    end
end;
((_rylxhztgg3csa[1])["sniperDuel"])["step"] = function(
    _ry8u3jcsf052o, _re7fl8bkehedo, _r5ezxh3d2u2oa
)
    local _rtmwv1dmkdoxf = (_rylxhztgg3csa[1])["sniperDuel"];
    local _rzap76b8zbp8 = (_rylxhztgg3csa[11])["LocalFighter"];
    if (not _rzap76b8zbp8) then
        return false
    end;
    local _rtlxttxqv31k7 = (_rzap76b8zbp8)["EquippedItem"];
    if (not _rtlxttxqv31k7) then
        (pcall)((_rzap76b8zbp8)["EquipItem"], _rzap76b8zbp8, (49565 - 49564));
        return true
    end;
    local _r4kslbxtcayqc = ((_rzap76b8zbp8)["Items"] or {});
    local _rh3wxb22str5f, _rh6axzp6oglh5, _rye4a1vq5rrg2, _rgx1tgronba5a =
        (_r4kslbxtcayqc)[(39472 - 39471)], (_r4kslbxtcayqc)[(17250 - 17248)],
        (_r4kslbxtcayqc)[(11747 - 11744)], (_r4kslbxtcayqc)[(1380 + -1376)];
    local _rqa6i4d70mwef, _rdugdgo73gh9c;
    if ((_rtmwv1dmkdoxf)["isSniperItem"])(_rh3wxb22str5f) then
        _rqa6i4d70mwef, _rdugdgo73gh9c = (9996 - 9995), _rh3wxb22str5f
    elseif ((_rtmwv1dmkdoxf)["isSniperItem"])(_rh6axzp6oglh5) then
        _rqa6i4d70mwef, _rdugdgo73gh9c = (17720 + -17718), _rh6axzp6oglh5
    end;
    if (not _rqa6i4d70mwef) then
        return false
    end;
    local function _ry55j42udj73i(_r9sgi8lk6xy1p)
        if (not _r9sgi8lk6xy1p) then
            return nil, nil
        end;
        local _r9e48hke0wqdw, _rq432kz1lkg8o = (pcall)(
            (_r9sgi8lk6xy1p)["Get"], _r9sgi8lk6xy1p, "Ammo"
        );
        local _rfrgb1t370814, _rxq73lkdmsty = (pcall)(
            function()
                return ((_r9sgi8lk6xy1p)["Info"] and ((_r9sgi8lk6xy1p)["Info"])["MaxAmmo"])
            end
        );
        return
            ((((_r9e48hke0wqdw and ((type)(_rq432kz1lkg8o) == "number"))) and _rq432kz1lkg8o) or nil),
            (((((_rfrgb1t370814 and ((type)(_rxq73lkdmsty) == "number")) and (_rxq73lkdmsty > (50407 - 50407)))) and _rxq73lkdmsty) or nil)
    end;
    local function _r4gcmhwsyzszu(_rk3arpu7mov0x)
        if (not _rk3arpu7mov0x) then
            return false
        end;
        local _rlrid0l85kd6s, _rqrme2geaakaj = (_ry55j42udj73i)(_rk3arpu7mov0x);
        if (_rqrme2geaakaj == nil) then
            return true
        end;
        return ((_rlrid0l85kd6s ~= nil) and (_rlrid0l85kd6s > (15730 - 15730)))
    end;
    local function _r1xbmnus20j5i(_rh3e5lft5frb3)
        if (_rh3e5lft5frb3 == nil) then
            return (11861 - 11861)
        end;
        if (_rh3e5lft5frb3 == _rh3wxb22str5f) then
            return (2745 + -2744)
        end;
        if (_rh3e5lft5frb3 == _rh6axzp6oglh5) then
            return (40991 - 40989)
        end;
        if (_rh3e5lft5frb3 == _rye4a1vq5rrg2) then
            return (49350 + -49347)
        end;
        if (_rh3e5lft5frb3 == _rgx1tgronba5a) then
            return (46936 - 46932)
        end;
        return (60094 - 60094)
    end;
    local function _rkcasxxlfnwl6(_rt0vusqva7zm7)
        if (not _rt0vusqva7zm7) then
            return false
        end;
        local _rec636nsyd6ue = (_rylxhztgg3csa[29])(_rt0vusqva7zm7);
        if ((_rec636nsyd6ue)["throwable"] or (_rec636nsyd6ue)["melee"]) then
            return false
        end;
        local _rr59mtcjg74ma, _r3zber4m61jvf = (_ry55j42udj73i)(_rt0vusqva7zm7);
        return (_r3zber4m61jvf ~= nil)
    end;
    local _rvf10kbf0sfxr = (_r1xbmnus20j5i)(_rtlxttxqv31k7);
    if (_re7fl8bkehedo >= (((_rtmwv1dmkdoxf)["scanAt"] or (35305 - 35305)))) then
        (_rtmwv1dmkdoxf)["scanAt"] = (_re7fl8bkehedo + 0.35);
        local _r266en54ocq4f = false;
        for _rppofnah15hux, _rpmlt1fh9uvz7 in (pairs)((_rylxhztgg3csa[12])["Objects"]) do
            if ((((((_rpmlt1fh9uvz7 ~= _rzap76b8zbp8) and (not (_rpmlt1fh9uvz7)["IsLocalPlayer"])) and (_rpmlt1fh9uvz7):IsAlive(
            )) and (not (_rylxhztgg3csa[53])(_rpmlt1fh9uvz7))) and (_rylxhztgg3csa[54])(
                _rpmlt1fh9uvz7
            )) and (not (_rylxhztgg3csa[45])(_rpmlt1fh9uvz7))) then
                local _rmopeh3gup170 = (_rpmlt1fh9uvz7)["EquippedItem"];
                if (_rmopeh3gup170 and ((_rtmwv1dmkdoxf)["isSniperItem"])(_rmopeh3gup170)) then
                    _r266en54ocq4f = true;
                    break
                end
            end
        end;
        if _r266en54ocq4f then
            (_rtmwv1dmkdoxf)["lastEnemySniperAt"] = _re7fl8bkehedo
        end;
        if (((not _r266en54ocq4f) and ((_re7fl8bkehedo - (((_rtmwv1dmkdoxf)["activatedAt"] or (51429 + -51429)))) > (35443 + -35437))) and ((_re7fl8bkehedo - (((_rtmwv1dmkdoxf)["lastEnemySniperAt"] or (40054 - 40054)))) > (31189 - 31184))) then
            ((_rtmwv1dmkdoxf)["deactivate"])("no enemy sniper left");
            return false
        end
    end;
    local function _rgntu5mrrs9c(_rhwnblsdnb2by)
        if (_rhwnblsdnb2by == _rvf10kbf0sfxr) then
            return true
        end;
        if (_re7fl8bkehedo < (((_rtmwv1dmkdoxf)["swapLockAt"] or (23464 + -23464)))) then
            return false
        end;
        if (not (_r4kslbxtcayqc)[_rhwnblsdnb2by]) then
            return false
        end;
        (_rtmwv1dmkdoxf)["swapLockAt"] = (_re7fl8bkehedo + 0.22);
        (_rylxhztgg3csa[175])();
        (_rylxhztgg3csa[174])(false);
        _rylxhztgg3csa[179] = nil;
        (pcall)(_rylxhztgg3csa[7], (_rzap76b8zbp8)["EquipItem"], _rzap76b8zbp8, _rhwnblsdnb2by);
        return true
    end;
    local function _rz53qp2k7min(_rfuht3ws7zfpy)
        local _r1bsbyis31af7 = (workspace)["CurrentCamera"];
        local _rrg9tushykzfh = (_rfuht3ws7zfpy - ((_r1bsbyis31af7)["CFrame"])["Position"]);
        if ((_rrg9tushykzfh)["Magnitude"] < 0.05) then
            return (math)["pi"]
        end;
        _rrg9tushykzfh = (_rrg9tushykzfh)["Unit"];
        local _rxu6hnau9jl8t = ((math)["atan2"])((-(_rrg9tushykzfh)["X"]), (-(_rrg9tushykzfh)["Z"]));
        local _r8u3z99t9g9kq = ((math)["asin"])(
            ((math)["clamp"])((_rrg9tushykzfh)["Y"], (-(63312 - 63311)), (43978 - 43977))
        );
        (_rylxhztgg3csa[13]):SetRotation(((Vector2)["new"])(_r8u3z99t9g9kq, _rxu6hnau9jl8t));
        local _ruf1m0ha2jzj7 = ((math)["cos"])(_r8u3z99t9g9kq);
        local _r3037kala5xg9 = ((Vector3)["new"])(
            ((-((math)["sin"])(_rxu6hnau9jl8t)) * _ruf1m0ha2jzj7), ((math)["sin"])(_r8u3z99t9g9kq),
            ((-((math)["cos"])(_rxu6hnau9jl8t)) * _ruf1m0ha2jzj7)
        );
        return ((math)["acos"])(
            ((math)["clamp"])(
                (_r3037kala5xg9):Dot(_rrg9tushykzfh), (-(2656 + -2655)), (48102 + -48101)
            )
        )
    end;
    local function _rj1uio5idl8xa(_rbc18myn47ce)
        if (not _rbc18myn47ce) then
            return nil
        end;
        if ((_rbc18myn47ce)["root"] and ((_rbc18myn47ce)["root"])["Parent"]) then
            local _rkwbo4cal4eh4 = (_rbc18myn47ce)["model"];
            if _rkwbo4cal4eh4 then
                for _rpuljfja3oksw, _rlt04eaisaudm in (ipairs)({"HitboxHead", "HitboxHeadSmall"}) do
                    local _rauxek5pr8gnk = (_rkwbo4cal4eh4):FindFirstChild(_rlt04eaisaudm, true);
                    if (_rauxek5pr8gnk and (_rauxek5pr8gnk):IsA("BasePart")) then
                        return (_rauxek5pr8gnk)["Position"]
                    end
                end
            end;
            return (((_rbc18myn47ce)["root"])["Position"] + ((Vector3)["new"])(
                (62415 + -62415), 1.55, (24784 + -24784)
            ))
        end;
        return nil
    end;
    local _rzecxqjoff4oa = _rylxhztgg3csa[74];
    local _rg26nvadiembn = (((_rzecxqjoff4oa ~= nil) and ((_rzecxqjoff4oa)["root"] ~= nil)) and (((_rzecxqjoff4oa)["root"])["Parent"] ~= nil));
    local _rsuthuyc0oyb1 = false;
    if _rg26nvadiembn then
        local _r3g6foyuehdg2 = (_rzecxqjoff4oa)["fighter"];
        if _r3g6foyuehdg2 then
            _rsuthuyc0oyb1 = ((_r3g6foyuehdg2):IsAlive() ~= false);
            if ((_rsuthuyc0oyb1 and (_r3g6foyuehdg2)["Entity"]) and ((_r3g6foyuehdg2)["Entity"])["Humanoid"]) then
                _rsuthuyc0oyb1 = ((((_r3g6foyuehdg2)["Entity"])["Humanoid"])["Health"] > (65147 - 65147))
            end
        end
    end;
    local _rdalir9e6tbr5, _rxaqfcc3how9u = (_ry55j42udj73i)(_rdugdgo73gh9c);
    local _rvimek557wo5b = (((type)((_rdugdgo73gh9c)["_reload_cooldown"]) == "number") and ((_rdugdgo73gh9c)["_reload_cooldown"] > _re7fl8bkehedo));
    local _r9yognu9wnud0 = (((_rxaqfcc3how9u ~= nil)) and (((_rdalir9e6tbr5 == nil) or (_rdalir9e6tbr5 <= (62644 + -62644)))));
    local _rwn109lxilovv = ((((not _rvimek557wo5b)) and ((not _r9yognu9wnud0))) and (_re7fl8bkehedo >= (((_rtmwv1dmkdoxf)["nextSniperAt"] or (60570 + -60570)))));
    if ((not _rg26nvadiembn) or (not _rsuthuyc0oyb1)) then
        (_rylxhztgg3csa[175])();
        if (_rvf10kbf0sfxr ~= _rqa6i4d70mwef) then
            if (_rgntu5mrrs9c)(_rqa6i4d70mwef) then
                return true
            end
        elseif (((not _rvimek557wo5b) and _r9yognu9wnud0) and (_re7fl8bkehedo >= (((_rtmwv1dmkdoxf)["reloadTryAt"] or (53329 - 53329))))) then
            (_rtmwv1dmkdoxf)["reloadTryAt"] = (_re7fl8bkehedo + 0.3);
            (_rylxhztgg3csa[7])(
                (_rylxhztgg3csa[11])["EquippedItemInput"], _rylxhztgg3csa[11], "StartReloading"
            )
        end;
        if ((_rvf10kbf0sfxr == _rqa6i4d70mwef) and ((_rylxhztgg3csa[29])(_rdugdgo73gh9c))["alwaysAim"]) then
            (_rylxhztgg3csa[174])(true)
        end;
        (_rylxhztgg3csa[25])["weapon"] = ((_rdugdgo73gh9c)["Name"] .. " (hardlock)");
        (_rylxhztgg3csa[25])["mode"] = _rylxhztgg3csa[166];
        return true
    end;
    if (not _rwn109lxilovv) then
        if ((((((_rkcasxxlfnwl6)(_rh6axzp6oglh5) and (_rh6axzp6oglh5 ~= _rdugdgo73gh9c)) and (_r4gcmhwsyzszu)(
            _rh6axzp6oglh5
        )) and (_rzecxqjoff4oa)["visible"]) and ((_rzecxqjoff4oa)["dist"] <= (31873 - 31825))) and (_rvf10kbf0sfxr ~= (42516 - 42514))) then
            (_rgntu5mrrs9c)((14765 - 14763))
        end;
        if _rvimek557wo5b then
            local _roky444c1nero = ((((_rdugdgo73gh9c)["_reload_cooldown"] or _re7fl8bkehedo)) + 0.03);
            if (_roky444c1nero > (((_rtmwv1dmkdoxf)["nextSniperAt"] or (62401 + -62401)))) then
                (_rtmwv1dmkdoxf)["nextSniperAt"] = _roky444c1nero
            end;
            if (((_rvf10kbf0sfxr == (58535 - 58533)) and (_rzecxqjoff4oa)["visible"]) and (_re7fl8bkehedo >= (((_rtmwv1dmkdoxf)["swapLockAt"] or (56636 + -56636))))) then
                local _rtr69l8r0if0h, _rq2shsnoi4nkm = (_ry55j42udj73i)(_rh6axzp6oglh5);
                local _r3mg6255cfgkt = ((_rq2shsnoi4nkm ~= nil) and (not (_r4gcmhwsyzszu)(
                    _rh6axzp6oglh5
                )));
                if (not _r3mg6255cfgkt) then
                    (_rgntu5mrrs9c)(_rqa6i4d70mwef)
                end
            end
        elseif _r9yognu9wnud0 then
            if (_rvf10kbf0sfxr ~= _rqa6i4d70mwef) then
                if (_re7fl8bkehedo >= (((_rtmwv1dmkdoxf)["swapLockAt"] or (5574 + -5574)))) then
                    (_rgntu5mrrs9c)(_rqa6i4d70mwef);
                    if ((_rzap76b8zbp8)["EquippedItem"] == _rdugdgo73gh9c) then
                        (_rylxhztgg3csa[7])(
                            (_rylxhztgg3csa[11])["EquippedItemInput"], _rylxhztgg3csa[11],
                            "StartReloading"
                        );
                        (_rtmwv1dmkdoxf)["nextSniperAt"] = (_re7fl8bkehedo + 0.45)
                    end
                end
            elseif (_re7fl8bkehedo >= (((_rtmwv1dmkdoxf)["reloadTryAt"] or (26044 + -26044)))) then
                (_rtmwv1dmkdoxf)["reloadTryAt"] = (_re7fl8bkehedo + 0.3);
                (_rylxhztgg3csa[7])(
                    (_rylxhztgg3csa[11])["EquippedItemInput"], _rylxhztgg3csa[11], "StartReloading"
                );
                (_rtmwv1dmkdoxf)["nextSniperAt"] = (_re7fl8bkehedo + 0.45)
            end
        end;
        _rtlxttxqv31k7 = (_rzap76b8zbp8)["EquippedItem"];
        if (_rtlxttxqv31k7 and (_rtlxttxqv31k7 ~= _rdugdgo73gh9c)) then
            local _rrutwjr5utdfv, _r13lahv2ojfw5 = (_ry55j42udj73i)(_rtlxttxqv31k7);
            local _rydckngqh59lh = (_rylxhztgg3csa[30])(_rtlxttxqv31k7);
            (_rylxhztgg3csa[25])["weapon"] = ((_rtlxttxqv31k7)["Name"] .. " (quickswap)");
            if ((_rrutwjr5utdfv ~= nil) and (((_rrutwjr5utdfv <= (39657 - 39657)) or (((type)(
                (_rtlxttxqv31k7)["_reload_cooldown"]
            ) == "number") and ((_rtlxttxqv31k7)["_reload_cooldown"] > _re7fl8bkehedo))))) then
                (_rylxhztgg3csa[175])();
                return true
            end;
            if (_rzecxqjoff4oa)["visible"] then
                (_rylxhztgg3csa[174])(true);
                (_rylxhztgg3csa[57])((_rzecxqjoff4oa)["model"]);
                local _ri3vdll2wy4b3 = (_rj1uio5idl8xa)(_rzecxqjoff4oa);
                local _rq7ptp1cysx8c = ((_ri3vdll2wy4b3 and (_rz53qp2k7min)(_ri3vdll2wy4b3)) or (math)["pi"]);
                if (_rq7ptp1cysx8c < ((math)["rad"])(2.5)) then
                    if (_rydckngqh59lh == "auto") then
                        if (_re7fl8bkehedo >= (_rylxhztgg3csa[164] + 0.025)) then
                            _rylxhztgg3csa[164] = _re7fl8bkehedo;
                            if (not _rylxhztgg3csa[163]) then
                                _rylxhztgg3csa[163] = true;
                                (_rylxhztgg3csa[25])["shots"] += (25519 - 25518)
                            end;
                            (_rylxhztgg3csa[7])(
                                (_rylxhztgg3csa[11])["EquippedItemInput"], _rylxhztgg3csa[11],
                                "StartShooting"
                            )
                        end
                    elseif (_re7fl8bkehedo >= (_rylxhztgg3csa[164] + 0.04)) then
                        _rylxhztgg3csa[164] = _re7fl8bkehedo;
                        (_rylxhztgg3csa[25])["shots"] += (25034 - 25033);
                        (_rylxhztgg3csa[7])(
                            (_rylxhztgg3csa[11])["EquippedItemInput"], _rylxhztgg3csa[11],
                            "StartShooting"
                        );
                        local _rgf9xk9rlt6g0 = _rtlxttxqv31k7;
                        ((task)["delay"])(
                            0.03,
                            function()
                                if (_rylxhztgg3csa[27])() then
                                    local _r8wul9wfevu6h = (_rylxhztgg3csa[11])["LocalFighter"];
                                    if (_r8wul9wfevu6h and ((_r8wul9wfevu6h)["EquippedItem"] == _rgf9xk9rlt6g0)) then
                                        (_rylxhztgg3csa[7])(
                                            (_rylxhztgg3csa[11])["EquippedItemInput"],
                                            _rylxhztgg3csa[11], "FinishShooting"
                                        )
                                    end
                                end
                            end
                        )
                    end
                else
                    (_rylxhztgg3csa[175])()
                end
            else
                (_rylxhztgg3csa[175])()
            end
        elseif (_rtlxttxqv31k7 == _rdugdgo73gh9c) then
            (_rylxhztgg3csa[175])();
            (_rylxhztgg3csa[174])(true)
        end;
        return true
    end;
    if (_rvf10kbf0sfxr ~= _rqa6i4d70mwef) then
        (_rylxhztgg3csa[175])();
        (_rgntu5mrrs9c)(_rqa6i4d70mwef);
        return true
    end;
    _rtlxttxqv31k7 = _rdugdgo73gh9c;
    (_rylxhztgg3csa[25])["weapon"] = ((_rtlxttxqv31k7)["Name"] .. " (hardlock)");
    (_rylxhztgg3csa[25])["mode"] = "primary";
    _rylxhztgg3csa[166] = "primary";
    local _rfkj8zxgtavh6 = (_rylxhztgg3csa[29])(_rtlxttxqv31k7);
    (_rylxhztgg3csa[174])(true);
    local _r7dze4mnoh5u7 = ((_rfkj8zxgtavh6)["scopeTime"] or (20002 + -20002));
    local _r3q4jjlg8dxax = (_rylxhztgg3csa[162] and (((_re7fl8bkehedo - _rylxhztgg3csa[173]) >= _r7dze4mnoh5u7)));
    (_rylxhztgg3csa[175])();
    if (not _r3q4jjlg8dxax) then
        return true
    end;
    if (not (_rzecxqjoff4oa)["visible"]) then
        local _r74tgnc3k6so3 = (_rzecxqjoff4oa)["lastKnown"];
        if _r74tgnc3k6so3 then
            (_rz53qp2k7min)(_r74tgnc3k6so3)
        end;
        return true
    end;
    local _ru3vl741gfu5u = (_rj1uio5idl8xa)(_rzecxqjoff4oa);
    if (not _ru3vl741gfu5u) then
        return true
    end;
    (_rylxhztgg3csa[57])((_rzecxqjoff4oa)["model"]);
    local _rrnhrn419rezz = (_rz53qp2k7min)(_ru3vl741gfu5u);
    if (_rrnhrn419rezz > ((math)["rad"])(2.0)) then
        return true
    end;
    local _r67e97tsl6nfl = (((workspace)["CurrentCamera"])["CFrame"])["Position"];
    local _rudepttsfap3f = (_ru3vl741gfu5u - _r67e97tsl6nfl);
    local _rf5ikud7sdh2z = (workspace):Raycast(_r67e97tsl6nfl, _rudepttsfap3f, _rylxhztgg3csa[55]);
    if _rf5ikud7sdh2z then
        local _rytn1k9w1dcnu = ((string)["lower"])(((_rf5ikud7sdh2z)["Instance"])["Name"]);
        local _r3dvwlel4supi = ((_rzecxqjoff4oa)["model"] and ((_rf5ikud7sdh2z)["Instance"]):IsDescendantOf(
            (_rzecxqjoff4oa)["model"]
        ));
        if ((not _r3dvwlel4supi) and (not ((string)["find"])(
            _rytn1k9w1dcnu, "hitbox", (39615 + -39614), true
        ))) then
            if ((((_ru3vl741gfu5u - (_rf5ikud7sdh2z)["Position"])))["Magnitude"] > 1.2) then
                return true
            end
        end
    end;
    if (_re7fl8bkehedo >= (_rylxhztgg3csa[164] + 0.02)) then
        _rylxhztgg3csa[164] = _re7fl8bkehedo;
        (_rylxhztgg3csa[25])["shots"] += (47605 + -47604);
        (_rylxhztgg3csa[7])(
            (_rylxhztgg3csa[11])["EquippedItemInput"], _rylxhztgg3csa[11], "StartShooting"
        );
        local _r6x91g3uaxzip = _rtlxttxqv31k7;
        ((task)["delay"])(
            0.03,
            function()
                if (_rylxhztgg3csa[27])() then
                    local _rfa9kwzdzg60t = (_rylxhztgg3csa[11])["LocalFighter"];
                    if (_rfa9kwzdzg60t and ((_rfa9kwzdzg60t)["EquippedItem"] == _r6x91g3uaxzip)) then
                        (_rylxhztgg3csa[7])(
                            (_rylxhztgg3csa[11])["EquippedItemInput"], _rylxhztgg3csa[11],
                            "FinishShooting"
                        )
                    end
                end
            end
        )
    end;
    return true
end;
(_rylxhztgg3csa[25])["state"] = "running";
_rylxhztgg3csa[196] = false;
_rylxhztgg3csa[197] = (31550 + -31550);
_rylxhztgg3csa[198] = (58291 - 58291);
_rylxhztgg3csa[199] = false;
do
    local _rcqw6hioa6vu4 = {nil, (64227 - 64227), (3071 + -3071)};
    _rylxhztgg3csa[200] = _rcqw6hioa6vu4[1];
    _rylxhztgg3csa[201] = _rcqw6hioa6vu4[2];
    _rylxhztgg3csa[202] = _rcqw6hioa6vu4[3]
end;
do
    local _rnghfmst2hmfi = {nil, (8062 + -8061)};
    _rylxhztgg3csa[203] = _rnghfmst2hmfi[1];
    _rylxhztgg3csa[204] = _rnghfmst2hmfi[2]
end;
do
    local _re9cm9y3n129y = {(_rylxhztgg3csa[25])["shots"], (25292 + -25292)};
    _rylxhztgg3csa[205] = _re9cm9y3n129y[1];
    _rylxhztgg3csa[206] = _re9cm9y3n129y[2]
end;
do
    local _rmfx0xq6ahhsr = {nil, (12258 - 12258)};
    _rylxhztgg3csa[207] = _rmfx0xq6ahhsr[1];
    _rylxhztgg3csa[208] = _rmfx0xq6ahhsr[2]
end;
(_rylxhztgg3csa[1])["pro"] = {
    ["hurtAt"] = (46813 + -46813), ["flipAt"] = (21012 - 21012), ["jumpAt"] = (23759 - 23759),
    ["airDelay"] = 0.28, ["airFlipped"] = false, ["threat"] = false, ["cover"] = nil,
    ["coverUntil"] = (24213 - 24213), ["coverReadyAt"] = (10160 - 10160)
};
(_rylxhztgg3csa[1])["tech"] = function()
    if ((_rylxhztgg3csa[1])["rage"] and ((_rylxhztgg3csa[1])["rage"])["active"]) then
        return (33102 - 33101)
    end;
    local _rei1t2ukp5p8s = ((_rylxhztgg3csa[69])["tech"] or (56048 + -56048));
    if ((_rylxhztgg3csa[59])["heat"] > _rei1t2ukp5p8s) then
        _rei1t2ukp5p8s = (_rylxhztgg3csa[59])["heat"]
    end;
    return _rei1t2ukp5p8s
end;
(_rylxhztgg3csa[1])["isThreatened"] = function(_rxvnw4mzc2cox, _rb4nnl2pl08zb)
    if ((_rb4nnl2pl08zb - ((_rylxhztgg3csa[1])["pro"])["hurtAt"]) < 0.9) then
        return true
    end;
    local _rvvhjqrlo9on2 = _rylxhztgg3csa[74];
    if (not (((_rvvhjqrlo9on2 and (_rvvhjqrlo9on2)["visible"]) and ((_rvvhjqrlo9on2)["root"])["Parent"]))) then
        return false
    end;
    local _ra9siu2tgpahb = ((((_rxvnw4mzc2cox)["Position"] - ((_rvvhjqrlo9on2)["root"])["Position"])) * _rylxhztgg3csa[41]);
    local _rbr1jtavtguxn = ((((_rvvhjqrlo9on2)["root"])["CFrame"])["LookVector"] * _rylxhztgg3csa[41]);
    if (((_ra9siu2tgpahb)["Magnitude"] < 0.1) or ((_rbr1jtavtguxn)["Magnitude"] < 0.1)) then
        return false
    end;
    return (((_rbr1jtavtguxn)["Unit"]):Dot((_ra9siu2tgpahb)["Unit"]) > 0.97)
end;
(_rylxhztgg3csa[1])["sideBlocked"] = function(_r882oim3v09ne, _r9e0oin1jkkso)
    local _r7n4yu9ggnek9 = _rylxhztgg3csa[74];
    if (not ((_r7n4yu9ggnek9 and ((_r7n4yu9ggnek9)["root"])["Parent"]))) then
        return false
    end;
    local _rdiatfho7z3a8 = (((((_r7n4yu9ggnek9)["root"])["Position"] - (_r882oim3v09ne)["Position"])) * _rylxhztgg3csa[41]);
    if ((_rdiatfho7z3a8)["Magnitude"] < 0.1) then
        return false
    end;
    local _rsom01h4g0wo5 = (_rdiatfho7z3a8)["Unit"];
    local _rhnyjg3k8g20w = (((Vector3)["new"])(
        (-(_rsom01h4g0wo5)["Z"]), (28000 - 28000), (_rsom01h4g0wo5)["X"]
    ) * _r9e0oin1jkkso);
    (_rylxhztgg3csa[57])(nil);
    if ((_rylxhztgg3csa[152])((_r882oim3v09ne)["Position"], _rhnyjg3k8g20w, 4.2) < 2.6) then
        return true
    end;
    return (not (_rylxhztgg3csa[153])((_r882oim3v09ne)["Position"], _rhnyjg3k8g20w, (4162 - 4157)))
end;
(_rylxhztgg3csa[1])["updateStrafe"] = function(_rapite9irmgiw, _r6k5q0xirk301, _rg9d23weysvtd)
    local _rs6pc2n7fu51l = (_rylxhztgg3csa[1])["pro"];
    if ((((_rylxhztgg3csa[1])["rage"] and ((_rylxhztgg3csa[1])["rage"])["active"]) and ((_rylxhztgg3csa[1])["rage"])["cfg"]) and ((((_rylxhztgg3csa[1])["rage"])["cfg"])["evasion"] ~= false)) then
        if ((_rylxhztgg3csa[1])["sideBlocked"])(_rapite9irmgiw, _rylxhztgg3csa[114]) then
            if (not ((_rylxhztgg3csa[1])["sideBlocked"])(_rapite9irmgiw, (-_rylxhztgg3csa[114]))) then
                _rylxhztgg3csa[114] = (-_rylxhztgg3csa[114]);
                (_rs6pc2n7fu51l)["flipAt"] = _r6k5q0xirk301;
                _rylxhztgg3csa[115] = (_r6k5q0xirk301 + 0.12)
            end;
            return
        end;
        if (_r6k5q0xirk301 >= _rylxhztgg3csa[115]) then
            local _rjp0uhqx7t33d = ((math)["clamp"])(
                ((tonumber)((((_rylxhztgg3csa[1])["rage"])["cfg"])["evasionInterval"]) or 0.22),
                0.08, 0.8
            );
            _rylxhztgg3csa[114] = (-_rylxhztgg3csa[114]);
            (_rs6pc2n7fu51l)["flipAt"] = _r6k5q0xirk301;
            _rylxhztgg3csa[115] = (_r6k5q0xirk301 + (_rjp0uhqx7t33d * ((0.65 + (((math)["random"])() * 0.7)))));
            if ((((math)["random"])() < 0.18) and (not _rylxhztgg3csa[112])) then
                _rylxhztgg3csa[111] = (((((math)["random"])() < 0.5) and (52954 - 52953)) or (-(50369 + -50368)))
            end
        end;
        return
    end;
    if ((_rylxhztgg3csa[1])["sideBlocked"])(_rapite9irmgiw, _rylxhztgg3csa[114]) then
        if (not ((_rylxhztgg3csa[1])["sideBlocked"])(_rapite9irmgiw, (-_rylxhztgg3csa[114]))) then
            _rylxhztgg3csa[114] = (-_rylxhztgg3csa[114]);
            (_rs6pc2n7fu51l)["flipAt"] = _r6k5q0xirk301;
            _rylxhztgg3csa[115] = ((_r6k5q0xirk301 + 0.34) + (((math)["random"])() * 0.3))
        end;
        return
    end;
    local _r5qpdsseslis6 = (((_rs6pc2n7fu51l)["hurtAt"] > (_rs6pc2n7fu51l)["flipAt"]) and ((_r6k5q0xirk301 - (_rs6pc2n7fu51l)["flipAt"]) > 0.14));
    if ((not _r5qpdsseslis6) and (_r6k5q0xirk301 < _rylxhztgg3csa[115])) then
        return
    end;
    local _rcpn0brlinx4n = (_rylxhztgg3csa[59])["heat"];
    local _rxqd2jnyz1olk = (_r6k5q0xirk301 - (((_rs6pc2n7fu51l)["flipAt"] or (1636 + -1636))));
    if (_r5qpdsseslis6 or (((_rxqd2jnyz1olk > ((0.34 - (0.12 * _rcpn0brlinx4n)))) and (((math)["random"])(
    ) < ((0.66 - (0.14 * _rcpn0brlinx4n))))))) then
        _rylxhztgg3csa[114] = (-_rylxhztgg3csa[114]);
        (_rs6pc2n7fu51l)["flipAt"] = _r6k5q0xirk301
    end;
    local _rj8fxvapkdosq = (((math)["random"])() * ((math)["random"])());
    local _r1ntkmpw0n1ry;
    if (_rs6pc2n7fu51l)["threat"] then
        _r1ntkmpw0n1ry = (0.26 + (_rj8fxvapkdosq * 1.1))
    else
        _r1ntkmpw0n1ry = (0.42 + (_rj8fxvapkdosq * 1.5))
    end;
    if _rg9d23weysvtd then
        _r1ntkmpw0n1ry = (_r1ntkmpw0n1ry * 0.8)
    end;
    _r1ntkmpw0n1ry = (_r1ntkmpw0n1ry * (((15525 - 15524) - (0.38 * _rcpn0brlinx4n))));
    _rylxhztgg3csa[115] = (_r6k5q0xirk301 + _r1ntkmpw0n1ry);
    if ((((math)["random"])() < 0.10) and (not _rylxhztgg3csa[112])) then
        _rylxhztgg3csa[111] = (((((math)["random"])() < 0.5) and (39664 + -39663)) or (-(13549 - 13548)))
    end;
    local _r15dn6q54woq9 = _rylxhztgg3csa[74];
    if (((((_rcpn0brlinx4n > 0.45) and _r15dn6q54woq9) and (_r15dn6q54woq9)["visible"]) and (_r6k5q0xirk301 >= (((_rs6pc2n7fu51l)["peekAt"] or (7695 - 7695))))) and (not ((_rylxhztgg3csa[1])["sideBlocked"])(
        _rapite9irmgiw, (-_rylxhztgg3csa[114])
    ))) then
        (_rs6pc2n7fu51l)["peekAt"] = ((_r6k5q0xirk301 + 1.5) + (((math)["random"])() * 1.9));
        _rylxhztgg3csa[114] = (-_rylxhztgg3csa[114]);
        (_rs6pc2n7fu51l)["flipAt"] = _r6k5q0xirk301;
        _rylxhztgg3csa[115] = ((_r6k5q0xirk301 + 0.10) + (((math)["random"])() * 0.09))
    end
end;
(_rylxhztgg3csa[1])["fightRange"] = function(_rd6d00udzeb7o, _rtrmi7gemu2uf, _rw5ne3llib9nj)
    local _rxczmuk2kfes6 = _rylxhztgg3csa[74];
    local _r43g9r064f2cn = (_rd6d00udzeb7o + (((_rtrmi7gemu2uf - _rd6d00udzeb7o)) * 0.45));
    local _ro876ungqgrgj, _rx2sztie99k7a = (pcall)(
        ((_rxczmuk2kfes6)["fighter"])["GetHealth"], (_rxczmuk2kfes6)["fighter"]
    );
    if ((_ro876ungqgrgj and _rx2sztie99k7a) and (_rx2sztie99k7a < (25190 - 25150))) then
        _r43g9r064f2cn = (_rd6d00udzeb7o + (14361 + -14359))
    elseif _rw5ne3llib9nj then
        _r43g9r064f2cn = (_rd6d00udzeb7o + (((_rtrmi7gemu2uf - _rd6d00udzeb7o)) * 0.85))
    end;
    local _rrknfkntc7cj9 = ((math)["clamp"])(
        ((((_rxczmuk2kfes6)["dist"] - _r43g9r064f2cn)) / (51861 + -51843)), (-0.45), 0.65
    );
    if (((math)["abs"])(_rrknfkntc7cj9) < 0.14) then
        _rrknfkntc7cj9 = (30803 - 30803)
    end;
    local _ra2zlnw3emc1h = ((_rylxhztgg3csa[1])["rangeBiasSmooth"] or (65523 - 65523));
    local _rblb75wvme9jr = (_ra2zlnw3emc1h + (((_rrknfkntc7cj9 - _ra2zlnw3emc1h)) * 0.24));
    if (((math)["abs"])(_rblb75wvme9jr) < 0.07) then
        _rblb75wvme9jr = (50197 - 50197)
    end;
    (_rylxhztgg3csa[1])["rangeBiasSmooth"] = _rblb75wvme9jr;
    return _rblb75wvme9jr
end;
(_rylxhztgg3csa[1])["findCover"] = function(_rwfuecg9omhvh)
    local _rwfcpe5usol43 = _rylxhztgg3csa[74];
    if (not ((_rwfcpe5usol43 and ((_rwfcpe5usol43)["root"])["Parent"]))) then
        return nil
    end;
    local _rdb6je9ilxbn2 = (((_rwfcpe5usol43)["root"])["Position"] + ((Vector3)["new"])(
        (19463 - 19463), 1.5, (28160 - 28160)
    ));
    local _rhubaqneew641 = ((((_rwfuecg9omhvh)["Position"] - ((_rwfcpe5usol43)["root"])["Position"])) * _rylxhztgg3csa[41]);
    _rhubaqneew641 = ((((_rhubaqneew641)["Magnitude"] > 0.1) and (_rhubaqneew641)["Unit"]) or (Vector3)["zero"]);
    local _rsktw5rspypuv = (_rwfuecg9omhvh)["Position"];
    local _rx3qek1cwdqt3, _rt1toganwv19n;
    (_rylxhztgg3csa[57])(nil);
    for _rx908q83sfcb4 = (42751 - 42751), (23006 - 22991) do
        local _r40gw4lnos510 = ((_rx908q83sfcb4 * (math)["pi"]) / (58651 - 58643));
        local _rureig9rhyfut = ((Vector3)["new"])(
            ((math)["cos"])(_r40gw4lnos510), (49070 + -49070), ((math)["sin"])(_r40gw4lnos510)
        );
        local _rk7d18t8ia78z = (_rylxhztgg3csa[152])(
            _rsktw5rspypuv, _rureig9rhyfut, (30336 - 30316)
        );
        if ((_rk7d18t8ia78z >= (11913 + -11907)) and (_rylxhztgg3csa[153])(
            _rsktw5rspypuv, _rureig9rhyfut, ((math)["min"])(_rk7d18t8ia78z, (12009 - 11997))
        )) then
            for _rg6xk9guxog8r, _rukrxnz8rk8i7 in (ipairs)(
                {(34088 + -34081), (1825 + -1812), (9093 + -9073)}
            ) do
                if (_rukrxnz8rk8i7 > _rk7d18t8ia78z) then
                    break
                end;
                local _ri0i0022mq9lj = (_rsktw5rspypuv + (_rureig9rhyfut * _rukrxnz8rk8i7));
                (_rylxhztgg3csa[57])((_rwfcpe5usol43)["model"]);
                local _rxp1t19yolooq = (workspace):Raycast(
                    (_ri0i0022mq9lj + ((Vector3)["new"])((19404 - 19404), 1.5, (63119 + -63119))),
                    ((Vector3)["new"])((28709 + -28709), (-(23520 + -23508)), (52176 - 52176)),
                    _rylxhztgg3csa[55]
                );
                local _rnemr8czaqb2y = ((_rxp1t19yolooq and (workspace):Raycast(
                    _rdb6je9ilxbn2, (_ri0i0022mq9lj - _rdb6je9ilxbn2), _rylxhztgg3csa[55]
                )) and (workspace):Raycast(
                    _rdb6je9ilxbn2,
                    ((_ri0i0022mq9lj + ((Vector3)["new"])((1251 + -1251), 1.8, (975 - 975))) - _rdb6je9ilxbn2),
                    _rylxhztgg3csa[55]
                ));
                if (((_rnemr8czaqb2y and (not (_rylxhztgg3csa[147])((_rxp1t19yolooq)["Instance"]))) and (not (_rylxhztgg3csa[101])(
                    _ri0i0022mq9lj, (36929 - 36922)
                ))) and (not ((_rylxhztgg3csa[1])["oobZoneHit"])(_ri0i0022mq9lj, 2.5))) then
                    local _r97cyehh5of9b = (((_rhubaqneew641):Dot(_rureig9rhyfut) * (2321 - 2313)) - _rukrxnz8rk8i7);
                    if ((not _rt1toganwv19n) or (_r97cyehh5of9b > _rt1toganwv19n)) then
                        _rx3qek1cwdqt3, _rt1toganwv19n = _ri0i0022mq9lj, _r97cyehh5of9b
                    end;
                    break
                end
            end
        end
    end;
    (_rylxhztgg3csa[57])(nil);
    return _rx3qek1cwdqt3
end;
(_rylxhztgg3csa[1])["coverMove"] = function(_r4uvpymdo2c8u, _r6dyhms8h6uc5, _rs3ym0kz7kzqo)
    local _r51378yz5w0a0 = (_rylxhztgg3csa[1])["pro"];
    local _r8t4d1zp7hywp = _rylxhztgg3csa[74];
    local _rft09lg1d6w9y = (_rylxhztgg3csa[11])["LocalFighter"];
    local _rtustffkg031z = (_rft09lg1d6w9y and (_rft09lg1d6w9y)["EquippedItem"]);
    local _rlv4vqi6fscla = ((_rylxhztgg3csa[179] ~= nil) or ((((_rtustffkg031z ~= nil) and ((type)(
        (_rtustffkg031z)["_reload_cooldown"]
    ) == "number")) and ((_rtustffkg031z)["_reload_cooldown"] > _r6dyhms8h6uc5))));
    local _r55xjqd3sww3f = (_rs3ym0kz7kzqo < 0.35);
    local _rd23i72a6yvq3 = ((((_r8t4d1zp7hywp ~= nil) and (((_r8t4d1zp7hywp)["root"])["Parent"] ~= nil)) and (not _rylxhztgg3csa[105])) and ((_rlv4vqi6fscla or _r55xjqd3sww3f)));
    if (not _rd23i72a6yvq3) then
        (_r51378yz5w0a0)["cover"], (_r51378yz5w0a0)["coverUntil"] = nil, (46942 - 46942);
        return nil
    end;
    if (_r6dyhms8h6uc5 >= (_r51378yz5w0a0)["coverUntil"]) then
        (_r51378yz5w0a0)["cover"] = nil;
        if ((_r6dyhms8h6uc5 < (_r51378yz5w0a0)["coverReadyAt"]) or (not (((_r8t4d1zp7hywp)["visible"] or ((_r6dyhms8h6uc5 - (_r51378yz5w0a0)["hurtAt"]) < (60751 - 60750)))))) then
            return nil
        end;
        local _r7g58hjnl2evs = ((_rylxhztgg3csa[1])["findCover"])(_r4uvpymdo2c8u);
        if (not _r7g58hjnl2evs) then
            (_r51378yz5w0a0)["coverReadyAt"] = (_r6dyhms8h6uc5 + (3905 + -3904));
            return nil
        end;
        (_r51378yz5w0a0)["cover"], (_r51378yz5w0a0)["coverUntil"], (_r51378yz5w0a0)["coverReadyAt"] =
            _r7g58hjnl2evs, (_r6dyhms8h6uc5 + 2.2), (_r6dyhms8h6uc5 + (19194 + -19189))
    end;
    if (not (_r51378yz5w0a0)["cover"]) then
        return nil
    end;
    local _rfoknm7ypuax5 = ((((_r51378yz5w0a0)["cover"] - (_r4uvpymdo2c8u)["Position"])) * _rylxhztgg3csa[41]);
    if ((_rfoknm7ypuax5)["Magnitude"] < (6424 + -6422)) then
        return (Vector3)["zero"]
    end;
    return (_rfoknm7ypuax5)["Unit"]
end;
(_rylxhztgg3csa[1])["airStep"] = function(_rawswdwlflqi6, _reyuytg7p2vq1, _rccvuxx6xigt5)
    local _rgm1hj9jsytmi = (_rylxhztgg3csa[1])["pro"];
    local _rngcuk8rqglms = (_reyuytg7p2vq1 - _rylxhztgg3csa[129]);
    local _rmdvtaope0n12 = ((_rylxhztgg3csa[1])["tech"])();
    if (((_rylxhztgg3csa[1])["rage"] and ((_rylxhztgg3csa[1])["rage"])["active"]) and (((_rylxhztgg3csa[1])["rage"])["cfg"])["infiniteDoubleJumps"]) then
        if ((_rngcuk8rqglms > 0.06) and (((not (_rgm1hj9jsytmi)["rageAirAge"]) or ((_rngcuk8rqglms - (_rgm1hj9jsytmi)["rageAirAge"]) >= 0.18)))) then
            (_rgm1hj9jsytmi)["rageAirAge"] = _rngcuk8rqglms;
            _rylxhztgg3csa[128] = true;
            (_rylxhztgg3csa[7])((_rylxhztgg3csa[11])["DoubleJumpRequest"], _rylxhztgg3csa[11])
        end;
        return
    end;
    local _r85xn5ucudq7t, _rphfaxxgge7zr = false, false;
    if (_rmdvtaope0n12 > (46095 - 46095)) then
        (_rylxhztgg3csa[57])(nil);
        _r85xn5ucudq7t = (((_rngcuk8rqglms > 0.2) and ((_rccvuxx6xigt5)["Magnitude"] > 0.5)) and (not (workspace):Raycast(
            ((_rawswdwlflqi6)["Position"] + (_rccvuxx6xigt5 * (55252 - 55248))),
            ((Vector3)["new"])((9691 + -9691), (-(48138 - 48108)), (38250 - 38250)),
            _rylxhztgg3csa[55]
        )));
        _rphfaxxgge7zr = (((_rgm1hj9jsytmi)["hurtAt"] > _rylxhztgg3csa[129]) and (_rngcuk8rqglms > 0.08))
    end;
    if (not ((((_rngcuk8rqglms > (_rgm1hj9jsytmi)["airDelay"]) or _r85xn5ucudq7t) or _rphfaxxgge7zr))) then
        return
    end;
    if (((((_rmdvtaope0n12 > (20060 - 20060)) and (not _r85xn5ucudq7t)) and (not (_rgm1hj9jsytmi)["airFlipped"])) and _rylxhztgg3csa[74]) and (_rylxhztgg3csa[74])["visible"]) then
        (_rgm1hj9jsytmi)["airFlipped"] = true;
        if (((math)["random"])() < 0.45) then
            _rylxhztgg3csa[114] = (-_rylxhztgg3csa[114]);
            return
        end
    end;
    _rylxhztgg3csa[128] = true;
    (_rylxhztgg3csa[7])((_rylxhztgg3csa[11])["DoubleJumpRequest"], _rylxhztgg3csa[11])
end;
(_rylxhztgg3csa[1])["fightJump"] = function(_rr4oypnwt8ux9, _rc6jarwwdyiec)
    local _rll7v1tptay55 = (_rylxhztgg3csa[1])["pro"];
    local _r25adr786gnml = _rylxhztgg3csa[74];
    if ((_rylxhztgg3csa[1])["rage"] and ((_rylxhztgg3csa[1])["rage"])["active"]) then
        if (((((((not _rc6jarwwdyiec) and (((_rylxhztgg3csa[117] == (32858 + -32858)) or ((_rylxhztgg3csa[117] - _rr4oypnwt8ux9) > 0.12)))) and (not (_rylxhztgg3csa[11])["IsSliding"])) and (_rr4oypnwt8ux9 >= (_rll7v1tptay55)["jumpAt"])) and _r25adr786gnml) and (_r25adr786gnml)["visible"]) and ((_r25adr786gnml)["dist"] < (44166 - 44121))) then
            (_rll7v1tptay55)["jumpAt"] = ((_rr4oypnwt8ux9 + 0.35) + (((math)["random"])() * 0.4));
            (_rylxhztgg3csa[7])((_rylxhztgg3csa[11])["Jump"], _rylxhztgg3csa[11]);
            (_rylxhztgg3csa[26])("rage", "jump shot")
        end;
        return
    end;
    if (not (((((_rll7v1tptay55)["threat"] and _r25adr786gnml) and (_r25adr786gnml)["visible"]) and ((_r25adr786gnml)["dist"] < (77 + -27))))) then
        return
    end;
    if (((_rc6jarwwdyiec or (((_rylxhztgg3csa[117] > (47730 - 47730)) and ((_rylxhztgg3csa[117] - _rr4oypnwt8ux9) < 0.14)))) or (_rr4oypnwt8ux9 < (_rll7v1tptay55)["jumpAt"])) or (_rylxhztgg3csa[11])["IsSliding"]) then
        return
    end;
    (_rll7v1tptay55)["jumpAt"] = ((_rr4oypnwt8ux9 + 0.7) + (((math)["random"])() * 0.8));
    if (((math)["random"])() < (0.6 * ((_rylxhztgg3csa[1])["tech"])())) then
        (_rylxhztgg3csa[7])((_rylxhztgg3csa[11])["Jump"], _rylxhztgg3csa[11]);
        (_rylxhztgg3csa[26])("mobility", "jump shot")
    end
end;
_rylxhztgg3csa[209] = function(_rvdcxwtglsm6u, _rsto6h4m49250, _rn84kyy1jb8ka)
    (_rylxhztgg3csa[57])(nil);
    local _r6ju5nvaq3li0 = (_rsto6h4m49250 * _rylxhztgg3csa[41]);
    if ((_r6ju5nvaq3li0)["Magnitude"] < 0.05) then
        return (3332 - 3332), false
    end;
    _r6ju5nvaq3li0 = (_r6ju5nvaq3li0)["Unit"];
    local _rqkam298r0mwu = (_rvdcxwtglsm6u)["Position"];
    local _r6feb6ydogrcz = (_rn84kyy1jb8ka + (59159 + -59151));
    local _rtuvio271661v = ((math)["rad"])((11168 - 11159));
    local function _rd5niehl4dnoc(_r7d9shyhyoj07)
        for _r85hd5ud80b6k, _rki2vm9gqq0ua in (ipairs)({0.35, 1.05, 1.75}) do
            local _rvzxw61jma3qp = (workspace):Raycast(
                (_rqkam298r0mwu + ((Vector3)["new"])(
                    (58858 - 58858), _rki2vm9gqq0ua, (62225 - 62225)
                )), (_r7d9shyhyoj07 * _rn84kyy1jb8ka), _rylxhztgg3csa[55]
            );
            if (_rvzxw61jma3qp and (((_rvzxw61jma3qp)["Normal"])["Y"] < _rylxhztgg3csa[150])) then
                _r6feb6ydogrcz = ((math)["min"])(_r6feb6ydogrcz, (_rvzxw61jma3qp)["Distance"])
            end
        end
    end;
    (_rd5niehl4dnoc)(_r6ju5nvaq3li0);
    (_rd5niehl4dnoc)((_rylxhztgg3csa[149])(_r6ju5nvaq3li0, _rtuvio271661v));
    (_rd5niehl4dnoc)((_rylxhztgg3csa[149])(_r6ju5nvaq3li0, (-_rtuvio271661v)));
    local _ryberfe7zi2rx = ((math)["max"])((42898 + -42896), (_rn84kyy1jb8ka / (24344 - 24340)));
    local _rt4782attlr3s = ((Vector3)["new"])(
        (-(_r6ju5nvaq3li0)["Z"]), (6535 + -6535), (_r6ju5nvaq3li0)["X"]
    );
    for _r4ndvpha9nhl9 = (42432 + -42431), ((math)["ceil"])((_rn84kyy1jb8ka / _ryberfe7zi2rx)) do
        local _rwbtbwu6yvskz = ((math)["min"])(_rn84kyy1jb8ka, (_r4ndvpha9nhl9 * _ryberfe7zi2rx));
        local _rlazz0mxatf8m = (_rqkam298r0mwu + (_r6ju5nvaq3li0 * _rwbtbwu6yvskz));
        if ((_rylxhztgg3csa[1])["oobZoneHit"])(
            (_rlazz0mxatf8m + ((Vector3)["new"])((14753 - 14753), 1.5, (49679 + -49679))), 1.6
        ) then
            return _r6feb6ydogrcz, false
        end;
        local _rdnsbawkqtk14 = (workspace):Raycast(
            (_rlazz0mxatf8m + ((Vector3)["new"])((52421 + -52421), 1.5, (9768 - 9768))),
            ((Vector3)["new"])((37396 - 37396), (-(13140 + -13116)), (35559 + -35559)),
            _rylxhztgg3csa[55]
        );
        if (((not _rdnsbawkqtk14)) or (_rylxhztgg3csa[147])((_rdnsbawkqtk14)["Instance"])) then
            return _r6feb6ydogrcz, false
        end;
        if (_r4ndvpha9nhl9 == ((math)["ceil"])((_rn84kyy1jb8ka / _ryberfe7zi2rx))) then
            for _rnsbomp1b96zc, _rlspyiqg1uwmw in (ipairs)({(3302 + -3301), (-(27873 - 27872))}) do
                local _rkf1l73uvn857 = (_rlazz0mxatf8m + (_rt4782attlr3s * ((0.9 * _rlspyiqg1uwmw))));
                local _ryy2x3wsthp5y = (workspace):Raycast(
                    (_rkf1l73uvn857 + ((Vector3)["new"])((14173 - 14173), 1.5, (51540 - 51540))),
                    ((Vector3)["new"])((57996 - 57996), (-(22468 - 22444)), (407 - 407)),
                    _rylxhztgg3csa[55]
                );
                if (((not _ryy2x3wsthp5y)) or (_rylxhztgg3csa[147])((_ryy2x3wsthp5y)["Instance"])) then
                    return _r6feb6ydogrcz, false
                end
            end
        end
    end;
    return _r6feb6ydogrcz, true
end;
_rylxhztgg3csa[210] = (((_rylxhztgg3csa[1])["RunService"])["RenderStepped"]):Connect(
    function(_rhxhd538vsce)
        if ((_rylxhztgg3csa[5])["UNREVENGED_TOKEN"] ~= _rylxhztgg3csa[24]) then
            (_rylxhztgg3csa[210]):Disconnect();
            ((_rylxhztgg3csa[1])["connHaz"]):Disconnect();
            ((_rylxhztgg3csa[1])["connDome"]):Disconnect();
            if _rylxhztgg3csa[199] then
                (_rylxhztgg3csa[40])()
            end;
            (_rylxhztgg3csa[175])();
            (_rylxhztgg3csa[174])(false);
            (_rylxhztgg3csa[25])["state"] = "stopped";
            (_rylxhztgg3csa[26])("idle", "shut down");
            return
        end;
        if (_rylxhztgg3csa[5])["UNREVENGED_STOP"] then
            if _rylxhztgg3csa[199] then
                (_rylxhztgg3csa[40])();
                _rylxhztgg3csa[199] = false
            end;
            (_rylxhztgg3csa[175])();
            (_rylxhztgg3csa[174])(false);
            (_rylxhztgg3csa[25])["state"] = "paused";
            (_rylxhztgg3csa[26])("idle", "paused");
            return
        end;
        local _rngsypfrh7qqt = (_rylxhztgg3csa[11])["LocalFighter"];
        local _ru1przzht8to6 = (_rngsypfrh7qqt and (_rylxhztgg3csa[43])(_rngsypfrh7qqt));
        local _rw41qog3m15oz = (tick)();
        if (((_rylxhztgg3csa[5])["UNREVENGED_MODE"] == "Random") and (_rw41qog3m15oz >= _rylxhztgg3csa[70])) then
            (_rylxhztgg3csa[71])((_rylxhztgg3csa[72])());
            _rylxhztgg3csa[70] = (_rw41qog3m15oz + (25377 - 25317))
        end;
        local _rbyw4pphnle9g = ((_ru1przzht8to6 and (_ru1przzht8to6)["Parent"]) and ((_ru1przzht8to6)["Parent"]):FindFirstChildOfClass(
            "Humanoid"
        ));
        local _rgram3w5jdx1m = (_rylxhztgg3csa[46])();
        local _ri7rf29mc2r26 = (((((_rngsypfrh7qqt and _ru1przzht8to6) and (_rngsypfrh7qqt):IsAlive(
        )) and _rbyw4pphnle9g) and ((_rbyw4pphnle9g)["Health"] > (26990 + -26990))) and (not _rgram3w5jdx1m));
        ((_rylxhztgg3csa[1])["noteDamage"])(
            _rw41qog3m15oz, _rngsypfrh7qqt, _ru1przzht8to6, _rbyw4pphnle9g, _ri7rf29mc2r26
        );
        if (not _ri7rf29mc2r26) then
            if _rylxhztgg3csa[196] then
                _rylxhztgg3csa[196] = false;
                ((_rylxhztgg3csa[1])["momentumDeath"])(_rw41qog3m15oz);
                if _rylxhztgg3csa[199] then
                    (_rylxhztgg3csa[40])();
                    _rylxhztgg3csa[199] = false
                end;
                (_rylxhztgg3csa[175])();
                (_rylxhztgg3csa[174])(false);
                _rylxhztgg3csa[172] = nil;
                _rylxhztgg3csa[166] = "primary";
                _rylxhztgg3csa[180], _rylxhztgg3csa[181] = nil, nil;
                _rylxhztgg3csa[179] = nil;
                _rylxhztgg3csa[105], _rylxhztgg3csa[106] = false, false;
                _rylxhztgg3csa[130], _rylxhztgg3csa[131] = nil, (58660 + -58660)
            end;
            if (_rw41qog3m15oz >= _rylxhztgg3csa[197]) then
                _rylxhztgg3csa[197] = (_rw41qog3m15oz + 0.5);
                local _rl9v8zpivb6gs, _rkdgddr1nccd8 = (pcall)(
                    function()
                        return (_rylxhztgg3csa[15]):GetDuel(_rylxhztgg3csa[6])
                    end
                );
                local _r2ufh28su0tdx = (((_rl9v8zpivb6gs and _rkdgddr1nccd8) and (_rkdgddr1nccd8)["DuelInterface"]) and ((_rkdgddr1nccd8)["DuelInterface"])["Buttons"]);
                if ((_r2ufh28su0tdx and (_r2ufh28su0tdx)["IsRespawnNowVisible"]) and (_r2ufh28su0tdx):IsRespawnNowVisible(
                )) then
                    (_r2ufh28su0tdx):RespawnNowRequest();
                    (_rylxhztgg3csa[25])["state"] = "respawning"
                else
                    (_rylxhztgg3csa[25])["state"] = "waiting to spawn"
                end
            end;
            (_rylxhztgg3csa[25])["target"] = "-";
            (_rylxhztgg3csa[25])["visible"] = "-";
            _rylxhztgg3csa[74] = nil;
            return
        end;
        _rylxhztgg3csa[196] = true;
        ((_rylxhztgg3csa[1])["updateTarget"])();
        ((_rylxhztgg3csa[1])["updateHotZone"])(_rw41qog3m15oz, (_ru1przzht8to6)["Position"]);
        ((_rylxhztgg3csa[1])["updatePickups"])(_rw41qog3m15oz);
        ((_rylxhztgg3csa[1])["updateHazards"])(_rw41qog3m15oz, (_ru1przzht8to6)["Position"]);
        ((_rylxhztgg3csa[1])["pruneCarcasses"])(_rw41qog3m15oz);
        ((_rylxhztgg3csa[1])["updateProjectileHazards"])(_rw41qog3m15oz, _rhxhd538vsce);
        ((_rylxhztgg3csa[1])["updateDomes"])(_rw41qog3m15oz, (_ru1przzht8to6)["Position"]);
        (_rylxhztgg3csa[25])["target"] = ((_rylxhztgg3csa[74] and ((_rylxhztgg3csa[74])["model"])["Name"]) or "-");
        (_rylxhztgg3csa[25])["visible"] = ((_rylxhztgg3csa[74] and (tostring)(
            (_rylxhztgg3csa[74])["visible"]
        )) or "-");
        (_rylxhztgg3csa[25])["hazards"] = (#_rylxhztgg3csa[86]);
        (_rylxhztgg3csa[25])["heat"] = (_rylxhztgg3csa[59])["heat"];
        local _r97zix1kfwyw1, _r5mu7p2mc269d = (pcall)(
            (_rngsypfrh7qqt)["GetMaxHealth"], _rngsypfrh7qqt
        );
        local _rgz7hhxa5ymrs = false;
        if ((_r97zix1kfwyw1 and _r5mu7p2mc269d) and (_r5mu7p2mc269d > (42293 - 42293))) then
            _rgz7hhxa5ymrs = ((((_rbyw4pphnle9g)["Health"] / _r5mu7p2mc269d)) < (_rylxhztgg3csa[28])["LOW_HP_FRAC"])
        end;
        (_rylxhztgg3csa[25])["lowhp"] = ((_rgz7hhxa5ymrs and "yes") or "-");
        local _rkp3p30kp1h4h = (_rngsypfrh7qqt)["EquippedItem"];
        local _ryyb4oxgyp4gm, _razj0chwmajdg = (_rylxhztgg3csa[31])(_rkp3p30kp1h4h);
        local _rmew9cah59l15 = nil;
        local _rn0blt9c3usgw = false;
        if _rylxhztgg3csa[74] then
            _rmew9cah59l15 = (((_rylxhztgg3csa[74])["visible"] and ((_rylxhztgg3csa[74])["root"])["Position"]) or (_rylxhztgg3csa[74])["lastKnown"]);
            local _rsh9ra81rp00j = ((not (_rylxhztgg3csa[74])["visible"]) and (((((_ru1przzht8to6)["Position"] - (_rylxhztgg3csa[74])["lastKnown"])))["Magnitude"] < (24063 + -24057)));
            local _rack7y768zrme = ((_rylxhztgg3csa[74])["fighter"])["EquippedItem"];
            _rn0blt9c3usgw = (((_rylxhztgg3csa[74])["visible"] and (_rack7y768zrme ~= nil)) and ((_rack7y768zrme)["_is_throwing"] ~= nil));
            if _rsh9ra81rp00j then
                (_rylxhztgg3csa[79])((_rylxhztgg3csa[74])["fighter"])
            end
        end;
        local _rvk13uzep7n6s, _rhcmpr4ydzbl8 = nil, nil;
        local _rzeflrjyl8nuj = ((_rkp3p30kp1h4h and (_rkp3p30kp1h4h)["Info"]) and (((_rkp3p30kp1h4h)["Info"])["MaxAmmo"] ~= nil));
        local _rdcb9kbmtm81h, _ruknlsx1s4054 = false, nil;
        if _rkp3p30kp1h4h then
            _rdcb9kbmtm81h, _ruknlsx1s4054 = (pcall)(
                (_rkp3p30kp1h4h)["Get"], _rkp3p30kp1h4h, "Ammo"
            )
        end;
        _rzeflrjyl8nuj = (((_rzeflrjyl8nuj and _rdcb9kbmtm81h) and (_ruknlsx1s4054 ~= nil)) and (_ruknlsx1s4054 <= (18879 + -18877)));
        local _r9hdue2o88839 = ((_rbyw4pphnle9g)["Health"] <= (((_rgz7hhxa5ymrs and (4362 + -4292)) or (40106 + -40066))));
        if ((((_rzeflrjyl8nuj or _r9hdue2o88839)) and (not _rylxhztgg3csa[105])) and ((((not _rylxhztgg3csa[74]) or (not (_rylxhztgg3csa[74])["visible"])) or ((_rylxhztgg3csa[74])["dist"] > (((_rgz7hhxa5ymrs and (45643 + -45603)) or (16410 - 16380))))))) then
            local _r7dsj5pn955hz = ((_rzeflrjyl8nuj and "ammo") or "health");
            local _rm45j2waspxii, _raok9hxuh4mll =
                nil, (((_rgz7hhxa5ymrs and (54640 - 54585)) or (30551 - 30506)));
            for _rwzc2gxq8xcbf, _r72lnfvigd969 in _rylxhztgg3csa[84] do
                if (((_r72lnfvigd969)["part"])["Parent"] and ((_r72lnfvigd969)["kind"] == _r7dsj5pn955hz)) then
                    local _ri398xo941qy8 = (((((_r72lnfvigd969)["part"])["Position"] - (_ru1przzht8to6)["Position"])))["Magnitude"];
                    if (_ri398xo941qy8 < _raok9hxuh4mll) then
                        _rm45j2waspxii, _raok9hxuh4mll = _r72lnfvigd969, _ri398xo941qy8
                    end
                end
            end;
            if _rm45j2waspxii then
                _rvk13uzep7n6s = ((_rm45j2waspxii)["part"])["Position"];
                _rhcmpr4ydzbl8 = _r7dsj5pn955hz
            end
        end;
        local _rthud1yyx0ok2, _rqtt3j3wdtuej = _ryyb4oxgyp4gm, _razj0chwmajdg;
        if _rn0blt9c3usgw then
            _rthud1yyx0ok2 = ((math)["max"])(
                _rthud1yyx0ok2, (_rylxhztgg3csa[28])["THROWER_KEEP_RANGE"]
            );
            _rqtt3j3wdtuej = ((math)["max"])(_rqtt3j3wdtuej, (_rthud1yyx0ok2 + (43709 + -43701)))
        end;
        _rylxhztgg3csa[105] = false;
        _rylxhztgg3csa[106] = false;
        if (_rylxhztgg3csa[74] and ((_rylxhztgg3csa[74])["root"])["Parent"]) then
            local _r9lwda5630ft3 = ((_rylxhztgg3csa[1])["domeFor"])(
                ((_rylxhztgg3csa[74])["root"])["Position"]
            );
            if _r9lwda5630ft3 then
                _rylxhztgg3csa[105] = true;
                _rylxhztgg3csa[106] = (_rylxhztgg3csa[110])(
                    _r9lwda5630ft3, (_ru1przzht8to6)["Position"]
                );
                _rmew9cah59l15 = ((_rylxhztgg3csa[74])["root"])["Position"];
                _rthud1yyx0ok2, _rqtt3j3wdtuej =
                    1.5, (((_rylxhztgg3csa[106] and (9599 - 9589)) or (24965 + -24961)));
                if ((_rw41qog3m15oz - _rylxhztgg3csa[107]) > (49160 - 49158)) then
                    _rylxhztgg3csa[107] = _rw41qog3m15oz
                end
            end
        end;
        (_rylxhztgg3csa[25])["dome"] = ((_rylxhztgg3csa[105] and (((_rylxhztgg3csa[106] and "inside") or "outside"))) or "none");
        local _rdd7hmgh9295u = (_rylxhztgg3csa[47])["inMatch"];
        local _rky8jn6fini0e = (_rdd7hmgh9295u or _ri7rf29mc2r26);
        local _ra0bm9fhe8l5h = false;
        local _rf04ku0cpi7qn = (Vector3)["zero"];
        if (not _rky8jn6fini0e) then
            if _rylxhztgg3csa[199] then
                (_rylxhztgg3csa[40])();
                _rylxhztgg3csa[199] = false
            end
        elseif (not _rdd7hmgh9295u) then
            if ((_rylxhztgg3csa[1])["userHoldingMove"])() then
                _ra0bm9fhe8l5h = true;
                if _rylxhztgg3csa[199] then
                    (_rylxhztgg3csa[40])();
                    _rylxhztgg3csa[199] = false
                end;
                _rylxhztgg3csa[200] = nil;
                _rylxhztgg3csa[203] = nil;
                _rylxhztgg3csa[204] = (50447 + -50446);
                _rylxhztgg3csa[201] = ((math)["max"])(_rylxhztgg3csa[201], (_rw41qog3m15oz + 1.2));
                _rf04ku0cpi7qn = (Vector3)["zero"]
            else
                (_rylxhztgg3csa[57])(nil);
                local _rcj5zvhyqolpn = (_ru1przzht8to6)["Position"];
                local _rw6s21j6gkm61 = ((_rf04ku0cpi7qn * _rylxhztgg3csa[41]));
                _rw6s21j6gkm61 = ((((_rw6s21j6gkm61)["Magnitude"] > 0.1) and (_rw6s21j6gkm61)["Unit"]) or ((((_ru1przzht8to6)["CFrame"])["LookVector"] * _rylxhztgg3csa[41])));
                _rw6s21j6gkm61 = ((((_rw6s21j6gkm61)["Magnitude"] > 0.1) and (_rw6s21j6gkm61)["Unit"]) or ((Vector3)["new"])(
                    (46968 + -46967), (47727 - 47727), (24526 + -24526)
                ));
                local _r3wykxd3b8lfg = ((_rylxhztgg3csa[158])["rebuild"])(
                    _rcj5zvhyqolpn, (_rylxhztgg3csa[158])["HORIZON"]
                );
                local _rx3vnvwwrysp = (63717 + -63618);
                for _rsy5zae6zmhsq = (34195 - 34194), (_rylxhztgg3csa[158])["SECTORS"] do
                    local _rdver31rcz6z1 = ((_r3wykxd3b8lfg)["clear"])[_rsy5zae6zmhsq];
                    if (_rdver31rcz6z1 < _rx3vnvwwrysp) then
                        _rx3vnvwwrysp = _rdver31rcz6z1
                    end
                end;
                if (_rx3vnvwwrysp < 2.4) then
                    local _ru7dbfo427wz, _r1yn06wdkm7ej = (30525 + -30524), (-(math)["huge"]);
                    for _rro5encm8a2e5 = (60346 + -60345), (_rylxhztgg3csa[158])["SECTORS"] do
                        local _r5730vpf7u2na = ((_rylxhztgg3csa[158])["dirs"])[_rro5encm8a2e5];
                        local _rkhztzgjijppl = ((((_r3wykxd3b8lfg)["clear"])[_rro5encm8a2e5] * 1.2) + ((_r5730vpf7u2na):Dot(
                            _rw6s21j6gkm61
                        ) * 1.4));
                        if _rylxhztgg3csa[156] then
                            _rkhztzgjijppl = (_rkhztzgjijppl + ((_r5730vpf7u2na):Dot(
                                _rylxhztgg3csa[156]
                            ) * 2.0))
                        end;
                        if (not ((_r3wykxd3b8lfg)["floorOk"])[_rro5encm8a2e5]) then
                            _rkhztzgjijppl = (_rkhztzgjijppl - (23253 - 23239))
                        end;
                        if ((_r3wykxd3b8lfg)["oob"])[_rro5encm8a2e5] then
                            _rkhztzgjijppl = (_rkhztzgjijppl - (42570 + -42550))
                        end;
                        if (_rkhztzgjijppl > _r1yn06wdkm7ej) then
                            _r1yn06wdkm7ej = _rkhztzgjijppl;
                            _ru7dbfo427wz = _rro5encm8a2e5
                        end
                    end;
                    local _rnswnazeygu63 = ((_rylxhztgg3csa[158])["dirs"])[_ru7dbfo427wz];
                    _rylxhztgg3csa[156], _rylxhztgg3csa[157] = _rnswnazeygu63, _rw41qog3m15oz;
                    ((_rylxhztgg3csa[158])["state"])["dir"], ((_rylxhztgg3csa[158])["state"])["at"] =
                        _rnswnazeygu63, _rw41qog3m15oz;
                    ((_rylxhztgg3csa[158])["state"])["lastDirect"] = true;
                    _rf04ku0cpi7qn = _rnswnazeygu63;
                    _rylxhztgg3csa[200] = (_rcj5zvhyqolpn + (_rnswnazeygu63 * ((math)["clamp"])(
                        (((_r3wykxd3b8lfg)["clear"])[_ru7dbfo427wz] - (59227 + -59225)),
                        (59973 - 59968), (31637 - 31625)
                    )));
                    _rylxhztgg3csa[201] = (_rw41qog3m15oz + 0.45);
                    ((_rylxhztgg3csa[5])["UNREVENGED_DEBUG"])["wallEscape"] = true
                else
                    ((_rylxhztgg3csa[5])["UNREVENGED_DEBUG"])["wallEscape"] = false;
                    local _ra2wycpj6zol0 = (((not _rylxhztgg3csa[200])) or (_rw41qog3m15oz >= _rylxhztgg3csa[201]));
                    if _rylxhztgg3csa[200] then
                        local _rvqt5esgvdwew = (((_rylxhztgg3csa[200] - _rcj5zvhyqolpn)) * _rylxhztgg3csa[41]);
                        local _r6orv93bwerb3 = (_rvqt5esgvdwew)["Magnitude"];
                        if (_r6orv93bwerb3 < 3.0) then
                            _ra2wycpj6zol0 = true
                        else
                            local _rxdh88e7mkmdi = (_rvqt5esgvdwew)["Unit"];
                            if ((_rylxhztgg3csa[152])(
                                _rcj5zvhyqolpn, _rxdh88e7mkmdi,
                                ((math)["min"])(_r6orv93bwerb3, (57059 - 57045))
                            ) < ((math)["min"])((_r6orv93bwerb3 - 0.5), 4.2)) then
                                _ra2wycpj6zol0 = true
                            elseif (not (_rylxhztgg3csa[153])(
                                _rcj5zvhyqolpn, _rxdh88e7mkmdi, ((math)["min"])(_r6orv93bwerb3, 5.5)
                            )) then
                                _ra2wycpj6zol0 = true
                            end
                        end
                    end;
                    if _ra2wycpj6zol0 then
                        _rylxhztgg3csa[201] = ((_rw41qog3m15oz + 1.3) + (((math)["random"])() * 1.3));
                        local _rkldsmukyyi3g, _r1oozeu4eqw30 = nil, (-(math)["huge"]);
                        local _rkv7s2evqacsx, _rep6q929k9z0w = nil, (-(math)["huge"]);
                        for _rg8c9rnlwju7i = (364 - 363), (_rylxhztgg3csa[158])["SECTORS"] do
                            local _ryr65nq9ag5dm = ((_rylxhztgg3csa[158])["dirs"])[_rg8c9rnlwju7i];
                            local _rdri08wygmm8a = ((_r3wykxd3b8lfg)["clear"])[_rg8c9rnlwju7i];
                            local _rxyi8raqh0vj8 = ((_r3wykxd3b8lfg)["floorOk"])[_rg8c9rnlwju7i];
                            local _regjemvxpq9ab = ((_r3wykxd3b8lfg)["oob"])[_rg8c9rnlwju7i];
                            local _rf97ppl8zfrfr = ((((math)["min"])(
                                _rdri08wygmm8a, (65071 - 65059)
                            ) * 1.0) + ((_ryr65nq9ag5dm):Dot(_rw6s21j6gkm61) * 2.0));
                            if _rylxhztgg3csa[156] then
                                _rf97ppl8zfrfr = (_rf97ppl8zfrfr + ((_ryr65nq9ag5dm):Dot(
                                    _rylxhztgg3csa[156]
                                ) * 1.6))
                            end;
                            if ((_ryr65nq9ag5dm):Dot(_rw6s21j6gkm61) < (-0.8)) then
                                _rf97ppl8zfrfr = (_rf97ppl8zfrfr - 4.5)
                            end;
                            if (not _rxyi8raqh0vj8) then
                                _rf97ppl8zfrfr = (_rf97ppl8zfrfr - (59811 - 59795))
                            end;
                            if _regjemvxpq9ab then
                                _rf97ppl8zfrfr = (_rf97ppl8zfrfr - (7509 - 7487))
                            end;
                            if (_rf97ppl8zfrfr > _rep6q929k9z0w) then
                                _rep6q929k9z0w = _rf97ppl8zfrfr;
                                _rkv7s2evqacsx = _ryr65nq9ag5dm
                            end;
                            if (((_rdri08wygmm8a > 5.5) and _rxyi8raqh0vj8) and (not _regjemvxpq9ab)) then
                                local _raz563l9181o2 = ((_rf97ppl8zfrfr + (((math)["min"])(
                                    _rdri08wygmm8a, (27568 - 27554)
                                ) * 0.8)) + (((math)["random"])() * 1.5));
                                if (_raz563l9181o2 > _r1oozeu4eqw30) then
                                    _r1oozeu4eqw30 = _raz563l9181o2;
                                    _rkldsmukyyi3g = _ryr65nq9ag5dm
                                end
                            end
                        end;
                        _rkldsmukyyi3g = (_rkldsmukyyi3g or _rkv7s2evqacsx);
                        if _rkldsmukyyi3g then
                            local _r1iemp5a8ejov = (_rylxhztgg3csa[152])(
                                _rcj5zvhyqolpn, _rkldsmukyyi3g, (48043 - 48029)
                            );
                            _rylxhztgg3csa[156], _rylxhztgg3csa[157] = _rkldsmukyyi3g, _rw41qog3m15oz;
                            ((_rylxhztgg3csa[158])["state"])["dir"], ((_rylxhztgg3csa[158])["state"])["at"] =
                                _rkldsmukyyi3g, _rw41qog3m15oz;
                            ((_rylxhztgg3csa[158])["state"])["lastDirect"] = true;
                            _rylxhztgg3csa[200] = (_rcj5zvhyqolpn + (_rkldsmukyyi3g * ((math)["clamp"])(
                                (_r1iemp5a8ejov - 2.5), 4.5, (53663 - 53651)
                            )))
                        else
                            _rylxhztgg3csa[200] = nil
                        end
                    end;
                    if _rylxhztgg3csa[200] then
                        local _rhw152x1bf23u = (((_rylxhztgg3csa[200] - _rcj5zvhyqolpn)) * _rylxhztgg3csa[41]);
                        if ((_rhw152x1bf23u)["Magnitude"] > 0.8) then
                            local _rt2dfx4k6k9z0 = (_rhw152x1bf23u)["Unit"];
                            if ((_rylxhztgg3csa[152])(
                                _rcj5zvhyqolpn, _rt2dfx4k6k9z0, (28971 - 28964)
                            ) < 5.2) then
                                _rf04ku0cpi7qn = (_rylxhztgg3csa[159])(
                                    _rcj5zvhyqolpn, _rt2dfx4k6k9z0, _rt2dfx4k6k9z0,
                                    (_rhw152x1bf23u)["Magnitude"]
                                )
                            else
                                _rf04ku0cpi7qn = _rt2dfx4k6k9z0;
                                _rylxhztgg3csa[156], _rylxhztgg3csa[157] =
                                    _rt2dfx4k6k9z0, _rw41qog3m15oz;
                                ((_rylxhztgg3csa[158])["state"])["dir"], ((_rylxhztgg3csa[158])["state"])["at"] =
                                    _rt2dfx4k6k9z0, _rw41qog3m15oz
                            end
                        else
                            _rylxhztgg3csa[200] = nil;
                            _rylxhztgg3csa[201] = (62644 + -62644);
                            _rf04ku0cpi7qn = (Vector3)["zero"]
                        end
                    else
                        _rf04ku0cpi7qn = (Vector3)["zero"]
                    end
                end
            end;
            ((_rylxhztgg3csa[5])["UNREVENGED_DEBUG"])["lobbyGoal"] = ((_rylxhztgg3csa[200] and {
                (_rylxhztgg3csa[200])["X"], (_rylxhztgg3csa[200])["Y"], (_rylxhztgg3csa[200])["Z"]
            }) or nil);
            ((_rylxhztgg3csa[5])["UNREVENGED_DEBUG"])["worldMoveDir"] = {
                (_rf04ku0cpi7qn)["X"], (_rf04ku0cpi7qn)["Y"], (_rf04ku0cpi7qn)["Z"]
            }
        elseif _rvk13uzep7n6s then
            _rf04ku0cpi7qn = (_rylxhztgg3csa[161])(
                _ru1przzht8to6, _rvk13uzep7n6s, (34748 - 34748), (53314 + -53313), _rgz7hhxa5ymrs
            )
        elseif _rylxhztgg3csa[74] then
            if ((_rylxhztgg3csa[74])["visible"] and (not _rylxhztgg3csa[105])) then
                (_rylxhztgg3csa[1])["rangeBias"] = ((_rylxhztgg3csa[1])["fightRange"])(
                    _rthud1yyx0ok2, _rqtt3j3wdtuej, _rgz7hhxa5ymrs
                )
            end;
            _rf04ku0cpi7qn = (_rylxhztgg3csa[161])(
                _ru1przzht8to6, _rmew9cah59l15, _rthud1yyx0ok2, _rqtt3j3wdtuej, _rgz7hhxa5ymrs
            );
            (_rylxhztgg3csa[1])["rangeBias"] = nil
        elseif _rylxhztgg3csa[81] then
            _rf04ku0cpi7qn = (_rylxhztgg3csa[161])(
                _ru1przzht8to6, _rylxhztgg3csa[81], (51517 + -51517), (59101 - 59100),
                _rgz7hhxa5ymrs
            )
        elseif _rylxhztgg3csa[82] then
            _rf04ku0cpi7qn = (_rylxhztgg3csa[161])(
                _ru1przzht8to6, (_rylxhztgg3csa[82])["pos"], (25147 - 25147), (45186 - 45185),
                _rgz7hhxa5ymrs
            )
        else
            local _r9t24zdlzzm4e = (_ru1przzht8to6)["Position"];
            if (_rw41qog3m15oz < (_rylxhztgg3csa[158])["roamPauseUntil"]) then
                _rf04ku0cpi7qn = (Vector3)["zero"]
            else
                local _rabmxz66x2icz = (((_rylxhztgg3csa[158])["roamGoal"] and (((((_rylxhztgg3csa[158])["roamGoal"] - _r9t24zdlzzm4e)) * _rylxhztgg3csa[41]))) or nil);
                if ((((not _rabmxz66x2icz)) or ((_rabmxz66x2icz)["Magnitude"] < (52975 - 52972))) or (_rw41qog3m15oz >= (_rylxhztgg3csa[158])["nextRoamGoalAt"])) then
                    local _rynbch2y37pw1 = ((_rylxhztgg3csa[158])["get"])(
                        _r9t24zdlzzm4e, (_rylxhztgg3csa[158])["HORIZON"]
                    );
                    local _r479llkunu1vl = ((((workspace)["CurrentCamera"])["CFrame"])["LookVector"] * _rylxhztgg3csa[41]);
                    local _rtwo13qdib6es = ((((_r479llkunu1vl)["Magnitude"] > 0.1) and (_r479llkunu1vl)["Unit"]) or ((Vector3)["new"])(
                        (21551 + -21550), (43488 + -43488), (25344 + -25344)
                    ));
                    local _r6wmu4fea5ijc, _r8ur0bg6vslvc = nil, (-(math)["huge"]);
                    local _rqupqtln3fpd2, _rmvzbtg1gka9w = nil, (-(math)["huge"]);
                    for _ryptq0avcccdj = (46274 + -46273), (_rylxhztgg3csa[158])["SECTORS"] do
                        local _rhql66z5zgemg = ((_rylxhztgg3csa[158])["dirs"])[_ryptq0avcccdj];
                        local _rm7q35f9zhaf4 = ((_rynbch2y37pw1)["clear"])[_ryptq0avcccdj];
                        local _r9vr5qq3842i2 = ((_rynbch2y37pw1)["floorOk"])[_ryptq0avcccdj];
                        local _rlujqernd9ris = ((_rynbch2y37pw1)["oob"])[_ryptq0avcccdj];
                        local _rjyw13oj6o8n0 = (((math)["min"])(_rm7q35f9zhaf4, (2433 + -2421)) + ((_rhql66z5zgemg):Dot(
                            _rtwo13qdib6es
                        ) * 1.2));
                        if _rylxhztgg3csa[156] then
                            _rjyw13oj6o8n0 = (_rjyw13oj6o8n0 + ((_rhql66z5zgemg):Dot(
                                _rylxhztgg3csa[156]
                            ) * 1.0))
                        end;
                        if (not _r9vr5qq3842i2) then
                            _rjyw13oj6o8n0 = (_rjyw13oj6o8n0 - (21977 - 21961))
                        end;
                        if _rlujqernd9ris then
                            _rjyw13oj6o8n0 = (_rjyw13oj6o8n0 - (13089 + -13065))
                        end;
                        if (_rjyw13oj6o8n0 > _rmvzbtg1gka9w) then
                            _rmvzbtg1gka9w = _rjyw13oj6o8n0;
                            _rqupqtln3fpd2 = _rhql66z5zgemg
                        end;
                        if (((_rm7q35f9zhaf4 > 4.5) and _r9vr5qq3842i2) and (not _rlujqernd9ris)) then
                            local _rac5v35kbfvio = (_rjyw13oj6o8n0 + (((math)["random"])() * 0.8));
                            if (_rac5v35kbfvio > _r8ur0bg6vslvc) then
                                _r8ur0bg6vslvc = _rac5v35kbfvio;
                                _r6wmu4fea5ijc = _rhql66z5zgemg
                            end
                        end
                    end;
                    _r6wmu4fea5ijc = (_r6wmu4fea5ijc or _rqupqtln3fpd2);
                    if _r6wmu4fea5ijc then
                        local _r7jf79h8qk8lg = (_rylxhztgg3csa[152])(
                            _r9t24zdlzzm4e, _r6wmu4fea5ijc, (39024 + -39010)
                        );
                        (_rylxhztgg3csa[158])["roamGoal"] = (_r9t24zdlzzm4e + (_r6wmu4fea5ijc * ((math)["clamp"])(
                            (_r7jf79h8qk8lg - 2.5), 4.5, (57090 - 57079)
                        )));
                        (_rylxhztgg3csa[158])["nextRoamGoalAt"] = ((_rw41qog3m15oz + 0.9) + (((math)["random"])(
                        ) * 0.9));
                        _rylxhztgg3csa[156], _rylxhztgg3csa[157] = _r6wmu4fea5ijc, _rw41qog3m15oz;
                        ((_rylxhztgg3csa[158])["state"])["dir"], ((_rylxhztgg3csa[158])["state"])["at"] =
                            _r6wmu4fea5ijc, _rw41qog3m15oz;
                        ((_rylxhztgg3csa[158])["state"])["lastDirect"] = true
                    else
                        (_rylxhztgg3csa[158])["roamGoal"] = nil
                    end
                end;
                _rabmxz66x2icz = (((_rylxhztgg3csa[158])["roamGoal"] and (((((_rylxhztgg3csa[158])["roamGoal"] - _r9t24zdlzzm4e)) * _rylxhztgg3csa[41]))) or nil);
                if (_rabmxz66x2icz and ((_rabmxz66x2icz)["Magnitude"] > 0.8)) then
                    local _rs45yuaqk6rdd = (_rabmxz66x2icz)["Unit"];
                    _rf04ku0cpi7qn = (_rylxhztgg3csa[159])(
                        _r9t24zdlzzm4e, _rs45yuaqk6rdd, _rs45yuaqk6rdd,
                        (_rabmxz66x2icz)["Magnitude"]
                    );
                    if (_rw41qog3m15oz >= (((_rylxhztgg3csa[158])["roamPauseAt"] or (24358 + -24358)))) then
                        (_rylxhztgg3csa[158])["roamPauseAt"] = ((_rw41qog3m15oz + (29471 + -29464)) + (((math)["random"])(
                        ) * (44176 + -44170)));
                        (_rylxhztgg3csa[158])["roamPauseUntil"] = ((_rw41qog3m15oz + 0.7) + (((math)["random"])(
                        ) * 1.2))
                    end
                else
                    _rf04ku0cpi7qn = (Vector3)["zero"]
                end
            end
        end;
        ((_rylxhztgg3csa[1])["pro"])["threat"] = ((_rdd7hmgh9295u and ((_rylxhztgg3csa[1])["isThreatened"])(
            _ru1przzht8to6, _rw41qog3m15oz
        )) or false);
        if ((_rdd7hmgh9295u and (((_rylxhztgg3csa[1])["tech"])() > (58163 + -58163))) and (not (((_rylxhztgg3csa[1])["rage"] and ((_rylxhztgg3csa[1])["rage"])["active"])))) then
            local _rlbd7zrl4vfu2 = (((((_r97zix1kfwyw1 and _r5mu7p2mc269d) and (_r5mu7p2mc269d > (9484 + -9484)))) and ((_rbyw4pphnle9g)["Health"] / _r5mu7p2mc269d)) or (20016 + -20015));
            local _rwwx2ikyfdede = ((_rylxhztgg3csa[1])["coverMove"])(
                _ru1przzht8to6, _rw41qog3m15oz, _rlbd7zrl4vfu2
            );
            if (_rwwx2ikyfdede and ((_rwwx2ikyfdede)["Magnitude"] > 0.1)) then
                _rf04ku0cpi7qn = (_rylxhztgg3csa[161])(
                    _ru1przzht8to6,
                    ((_ru1przzht8to6)["Position"] + (_rwwx2ikyfdede * (17579 + -17569))),
                    (51489 - 51489), (58423 + -58422), false, true
                )
            end
        end;
        if ((_rw41qog3m15oz < _rylxhztgg3csa[133]) and _rylxhztgg3csa[132]) then
            _rf04ku0cpi7qn = _rylxhztgg3csa[132]
        elseif ((_rw41qog3m15oz < _rylxhztgg3csa[131]) and _rylxhztgg3csa[130]) then
            _rf04ku0cpi7qn = _rylxhztgg3csa[130]
        end;
        if _rdd7hmgh9295u then
            local _rsm3mbs9pe6wu = ((_rylxhztgg3csa[1])["hazardEscapeDir"])(
                (_ru1przzht8to6)["Position"]
            );
            if _rsm3mbs9pe6wu then
                _rf04ku0cpi7qn = _rsm3mbs9pe6wu;
                _rylxhztgg3csa[117] = (26209 + -26209);
                (_rylxhztgg3csa[26])("evade", "escaping hazard")
            end
        end;
        if ((_rky8jn6fini0e and (not _rdd7hmgh9295u)) and (not _ra0bm9fhe8l5h)) then
            local _r7lrvnxmje2zb = (tick)();
            local _r89yfn99o520 = (_ru1przzht8to6)["Position"];
            local _rputmskqznp4i = ((_rylxhztgg3csa[207] and (((((_r89yfn99o520 - _rylxhztgg3csa[207])) * _rylxhztgg3csa[41])))["Magnitude"]) or (50163 - 50064));
            if ((_rputmskqznp4i < 1.2) and ((_r7lrvnxmje2zb - _rylxhztgg3csa[208]) > 1.1)) then
                local _rrxfj5cnr86gu = ((_rylxhztgg3csa[160])(_ru1przzht8to6, (42580 + -42562)) or ((Vector3)["new"])(
                    (22709 - 22708), (5646 - 5646), (24020 + -24020)
                ));
                local _rc51mycy3ew23 = (_rylxhztgg3csa[152])(
                    _r89yfn99o520, _rrxfj5cnr86gu, (14699 - 14681)
                );
                _rylxhztgg3csa[156], _rylxhztgg3csa[157] = _rrxfj5cnr86gu, _r7lrvnxmje2zb;
                _rf04ku0cpi7qn = _rrxfj5cnr86gu;
                _rylxhztgg3csa[200] = (_r89yfn99o520 + (_rrxfj5cnr86gu * ((math)["clamp"])(
                    (_rc51mycy3ew23 - 2.5), (25607 + -25602), (42897 - 42883)
                )));
                _rylxhztgg3csa[201] = (_r7lrvnxmje2zb + 0.3);
                ((_rylxhztgg3csa[5])["UNREVENGED_DEBUG"])["unstick"] = true
            else
                ((_rylxhztgg3csa[5])["UNREVENGED_DEBUG"])["unstick"] = false
            end;
            if (_rputmskqznp4i >= 1.2) then
                _rylxhztgg3csa[207] = _r89yfn99o520;
                _rylxhztgg3csa[208] = _r7lrvnxmje2zb
            end
        end;
        if (_rky8jn6fini0e and (not _ra0bm9fhe8l5h)) then
            _rf04ku0cpi7qn = (_rylxhztgg3csa[155])(
                (_ru1przzht8to6)["Position"], _rf04ku0cpi7qn, (37681 - 37673)
            );
            ((_rylxhztgg3csa[1])["applyMove"])(_rf04ku0cpi7qn);
            _rylxhztgg3csa[199] = true
        else
            if _rylxhztgg3csa[199] then
                if _rdd7hmgh9295u then
                    (_rylxhztgg3csa[40])()
                else
                    ((_rylxhztgg3csa[1])["releaseKeys"])()
                end;
                _rylxhztgg3csa[199] = false
            end;
            (pcall)(
                function()
                    local _rhqlujy5v9x3n = ((_ru1przzht8to6 and (_ru1przzht8to6)["Parent"]) and ((_ru1przzht8to6)["Parent"]):FindFirstChildOfClass(
                        "Humanoid"
                    ));
                    if (_rhqlujy5v9x3n and (not _rdd7hmgh9295u)) then
                        (_rhqlujy5v9x3n):Move((Vector3)["zero"], false)
                    end
                end
            )
        end;
        if ((((_rky8jn6fini0e and (not _ra0bm9fhe8l5h)) and ((_rf04ku0cpi7qn)["Magnitude"] > 0.5)) and (not (_rylxhztgg3csa[11])["IsSliding"])) and (not (_rylxhztgg3csa[11])["IsSprinting"])) then
            (_rylxhztgg3csa[7])((_rylxhztgg3csa[11])["SetSprinting"], _rylxhztgg3csa[11], true)
        end;
        if (((not _rylxhztgg3csa[74]) and (not _rylxhztgg3csa[172])) and ((_rf04ku0cpi7qn)["Magnitude"] > 0.3)) then
            local _rg3v0zqls2e9q = ((((math)["sin"])(
                ((_rw41qog3m15oz * 0.7) + (_rylxhztgg3csa[64])["p1"])
            ) * 0.035) + (((math)["sin"])(((_rw41qog3m15oz * 1.9) + (_rylxhztgg3csa[64])["p2"])) * 0.012));
            local _rm6m06o5r7sp1 = (((math)["atan2"])(
                (-(_rf04ku0cpi7qn)["X"]), (-(_rf04ku0cpi7qn)["Z"])
            ) + _rg3v0zqls2e9q);
            local _rfffmkcwi7arc = (_rylxhztgg3csa[13])["Rotation"];
            local _rvtklso6820m1 = ((math)["clamp"])(
                (_rhxhd538vsce * (55457 - 55454)), (9658 - 9658), (7114 - 7113)
            );
            (_rylxhztgg3csa[13]):SetRotation(
                ((Vector2)["new"])(
                    ((_rfffmkcwi7arc)["X"] + ((((((math)["rad"])((-(3529 - 3523))) + (((math)["sin"])(
                        ((_rw41qog3m15oz * 1.1) + (_rylxhztgg3csa[64])["p1"])
                    ) * 0.02)) - (_rfffmkcwi7arc)["X"])) * _rvtklso6820m1)),
                    ((_rfffmkcwi7arc)["Y"] + ((_rylxhztgg3csa[42])(
                        (_rm6m06o5r7sp1 - (_rfffmkcwi7arc)["Y"])
                    ) * _rvtklso6820m1))
                )
            )
        end;
        local _re65srarj1yip = (((_rbyw4pphnle9g and ((_rbyw4pphnle9g)["FloorMaterial"] ~= ((Enum)["Material"])["Air"]))) or false);
        local _r2fc0s59raob5 = ((((((_re65srarj1yip and (not (_rylxhztgg3csa[11])["IsSliding"])) and (not _rylxhztgg3csa[74])) and (not _rvk13uzep7n6s)) and (not _rylxhztgg3csa[81])) and (not _rylxhztgg3csa[82])) and ((_rdd7hmgh9295u or (((_rbyw4pphnle9g and (((_rbyw4pphnle9g)["MoveDirection"])["Magnitude"] < 0.1)) and (_rw41qog3m15oz >= _rylxhztgg3csa[202]))))));
        if (_r2fc0s59raob5 and (_rw41qog3m15oz >= _rylxhztgg3csa[198])) then
            _rylxhztgg3csa[198] = ((_rw41qog3m15oz + (15209 - 15202)) + (((math)["random"])() * (14266 - 14261)));
            local _rmofkgxxmozol = ((math)["random"])((33803 - 33802), (11589 + -11586));
            if ((_rmofkgxxmozol == (38382 - 38381)) and _rylxhztgg3csa[16]) then
                local _rq7znfhcdcv4s = {"Flex", "Take The L", "ROFL", "Facepalm", "Agree", "Think"};
                local _rbzhqcfnn1jsm = (_rq7znfhcdcv4s)[((math)["random"])(
                    (46674 - 46673), (#_rq7znfhcdcv4s)
                )];
                (_rylxhztgg3csa[7])(
                    (_rylxhztgg3csa[16])["UseEmoteByName"], _rylxhztgg3csa[16], _rbzhqcfnn1jsm
                );
                (_rylxhztgg3csa[26])("idle", ("emote " .. _rbzhqcfnn1jsm))
            elseif (_rmofkgxxmozol == (51758 + -51756)) then
                local _rlc44zq9ve5r0 = (_rngsypfrh7qqt)["EquippedItem"];
                local _ra4sp3l7wdbvg, _rqxlg9mb3ajz6;
                if _rlc44zq9ve5r0 then
                    if (_rlc44zq9ve5r0)["Info"] then
                        _rqxlg9mb3ajz6 = ((_rlc44zq9ve5r0)["Info"])["MaxAmmo"]
                    end;
                    local _rkmdat2t7ut5b, _rcnz09g9ewkke = (pcall)(
                        (_rlc44zq9ve5r0)["Get"], _rlc44zq9ve5r0, "Ammo"
                    );
                    if _rkmdat2t7ut5b then
                        _ra4sp3l7wdbvg = _rcnz09g9ewkke
                    end
                end;
                if (((_rdd7hmgh9295u and _rlc44zq9ve5r0) and _rqxlg9mb3ajz6) and (((_ra4sp3l7wdbvg == nil) or (_ra4sp3l7wdbvg < _rqxlg9mb3ajz6)))) then
                    (_rylxhztgg3csa[7])(
                        (_rylxhztgg3csa[11])["EquippedItemInput"], _rylxhztgg3csa[11],
                        "StartReloading"
                    );
                    (_rylxhztgg3csa[26])("idle", "reload")
                elseif _rdd7hmgh9295u then
                    (_rylxhztgg3csa[7])((_rylxhztgg3csa[11])["Jump"], _rylxhztgg3csa[11]);
                    (_rylxhztgg3csa[26])("idle", "jump")
                end
            elseif _rdd7hmgh9295u then
                (_rylxhztgg3csa[7])((_rylxhztgg3csa[11])["Jump"], _rylxhztgg3csa[11]);
                (_rylxhztgg3csa[26])("idle", "jump")
            end
        end;
        local _rikmi127vxc9 = (((_rylxhztgg3csa[1])["sniperDuel"] and ((_rylxhztgg3csa[1])["sniperDuel"])["active"]) and (((_rylxhztgg3csa[1])["sniperDuel"])["enabled"] ~= false));
        local _ri4nse3g0rjcz = (_rikmi127vxc9 or (((((not (((_rylxhztgg3csa[1])["rage"] and ((_rylxhztgg3csa[1])["rage"])["active"]))) and _rylxhztgg3csa[162]) and (_rkp3p30kp1h4h ~= nil)) and (((_rylxhztgg3csa[29])(
            _rkp3p30kp1h4h
        ))["scopeTime"] ~= nil))));
        local _rwfmdpqi79ulw = ((_rylxhztgg3csa[1])["tech"])();
        local _r2fkhvm3nr8sx = ((((_ru1przzht8to6)["AssemblyLinearVelocity"] * _rylxhztgg3csa[41])))["Magnitude"];
        if ((_rylxhztgg3csa[120] > (37097 + -37097)) and (((_rw41qog3m15oz > _rylxhztgg3csa[121]) or ((_re65srarj1yip and ((_rf04ku0cpi7qn)["Magnitude"] < 0.6)))))) then
            _rylxhztgg3csa[120] = (64143 + -64143)
        end;
        if (((((_rdd7hmgh9295u and _re65srarj1yip) and (not (_rylxhztgg3csa[1])["lastGrounded"])) and (_rylxhztgg3csa[120] > (20665 + -20665))) and ((_rf04ku0cpi7qn)["Magnitude"] > 0.9)) and (not _ri4nse3g0rjcz)) then
            _rylxhztgg3csa[116] = ((math)["min"])(
                _rylxhztgg3csa[116], ((_rw41qog3m15oz + 0.02) + (((math)["random"])() * 0.05))
            )
        end;
        if (((((((_rdd7hmgh9295u or ((not _ra0bm9fhe8l5h)))) and _re65srarj1yip) and ((_rf04ku0cpi7qn)["Magnitude"] > 0.9)) and (not _ri4nse3g0rjcz)) and (not (_rylxhztgg3csa[11])["IsSliding"])) and (_rw41qog3m15oz >= _rylxhztgg3csa[116])) then
            local _rdhm3bikcjsew = (_rylxhztgg3csa[69])["slideChance"];
            if _rdd7hmgh9295u then
                _rdhm3bikcjsew = ((math)["max"])(_rdhm3bikcjsew, (_rylxhztgg3csa[59])["heat"])
            end;
            local _rvbt5cwmjb4fe;
            if _rdd7hmgh9295u then
                local _r1hfr8scggtnb = ((_r2fkhvm3nr8sx >= (64238 + -64220)) or (_rylxhztgg3csa[120] > (19247 + -19247)));
                local _rprihl8nlq6yj = (((_rwfmdpqi79ulw > (35390 - 35390)) and (((_r1hfr8scggtnb and 0.92) or 0.55))) or 0.28);
                _rvbt5cwmjb4fe = ((_rdhm3bikcjsew >= (36821 + -36820)) or (((math)["random"])() < ((math)["max"])(
                    _rprihl8nlq6yj, _rdhm3bikcjsew
                )));
                if ((_rylxhztgg3csa[1])["rage"] and ((_rylxhztgg3csa[1])["rage"])["active"]) then
                    _rvbt5cwmjb4fe = true
                end
            else
                _rvbt5cwmjb4fe = (((math)["random"])() < 0.75)
            end;
            if (not _rvbt5cwmjb4fe) then
                _rylxhztgg3csa[116] = (_rw41qog3m15oz + 0.4)
            else
                local _ran5kqcv8k6o3 = ((_rylxhztgg3csa[28])["SLIDE_HOP_DELAY"] * ((0.94 + (((math)["random"])(
                ) * 0.10))));
                local _rhypbdve64bda = (((math)["max"])(_r2fkhvm3nr8sx, (48368 - 48348)) * _ran5kqcv8k6o3);
                local _r4vouap93fj9p = ((math)["max"])(
                    (_rhypbdve64bda + (_rylxhztgg3csa[28])["SLIDE_WALL_PAD"]),
                    (_rylxhztgg3csa[28])["SLIDE_CORRIDOR"], (27457 + -27447)
                );
                if (_r4vouap93fj9p > (16090 - 16066)) then
                    _r4vouap93fj9p = (15230 + -15206)
                end;
                local _r827bmwcrbv12, _r5bwrrd4tqc8o = (_rylxhztgg3csa[209])(
                    _ru1przzht8to6, _rf04ku0cpi7qn, _r4vouap93fj9p
                );
                local _rbb8p78v5xkdk = (_r827bmwcrbv12 < (_rhypbdve64bda + (_rylxhztgg3csa[28])["SLIDE_WALL_PAD"]));
                local _rhyupre8yuz5n = ((_ru1przzht8to6)["Position"] + ((_rf04ku0cpi7qn)["Unit"] * ((math)["min"])(
                    _rhypbdve64bda, (9649 - 9635)
                )));
                if (((_r5bwrrd4tqc8o and (not _rbb8p78v5xkdk)) and (not (_rylxhztgg3csa[101])(
                    _rhyupre8yuz5n, (4633 - 4624)
                ))) and (not ((_rylxhztgg3csa[1])["oobZoneHit"])(_rhyupre8yuz5n, (19639 + -19636)))) then
                    (_rylxhztgg3csa[7])((_rylxhztgg3csa[11])["Slide"], _rylxhztgg3csa[11]);
                    _rylxhztgg3csa[117] = (_rw41qog3m15oz + _ran5kqcv8k6o3);
                    _rylxhztgg3csa[116] = (_rw41qog3m15oz + (((_rdd7hmgh9295u and (_rylxhztgg3csa[28])["SLIDE_COOLDOWN"]) or 0.55)))
                else
                    _rylxhztgg3csa[116] = (_rw41qog3m15oz + 0.4)
                end
            end
        end;
        if ((_rylxhztgg3csa[117] > (30742 + -30742)) and (_rw41qog3m15oz >= _rylxhztgg3csa[117])) then
            _rylxhztgg3csa[117] = (3769 + -3769);
            if (_rylxhztgg3csa[11])["IsSliding"] then
                (_rylxhztgg3csa[7])((_rylxhztgg3csa[11])["StopSliding"], _rylxhztgg3csa[11], true);
                (_rylxhztgg3csa[7])(
                    (_rylxhztgg3csa[11])["Jump"], _rylxhztgg3csa[11], nil, 1.25, true
                )
            elseif _re65srarj1yip then
                (_rylxhztgg3csa[7])((_rylxhztgg3csa[11])["Jump"], _rylxhztgg3csa[11])
            end;
            _rylxhztgg3csa[120] += (59716 - 59715);
            _rylxhztgg3csa[121] = ((_rw41qog3m15oz + (_rylxhztgg3csa[28])["BHOP_WINDOW"]) + 0.9);
            (_rylxhztgg3csa[26])(
                "mobility",
                ("slide-jump" .. ((((_rylxhztgg3csa[120] > (64001 - 64000)) and ((" x" .. (tostring)(
                    _rylxhztgg3csa[120]
                )))) or "")))
            )
        end;
        if (_rylxhztgg3csa[11])["IsSliding"] then
            local _rrff3cvmf9vk0 = ((_ru1przzht8to6)["AssemblyLinearVelocity"] * _rylxhztgg3csa[41]);
            local _ryyvpwknh0kz = ((((_rrff3cvmf9vk0)["Magnitude"] > (13299 + -13296)) and (_rrff3cvmf9vk0)["Unit"]) or ((((_ru1przzht8to6)["CFrame"])["LookVector"] * _rylxhztgg3csa[41])));
            if ((_ryyvpwknh0kz)["Magnitude"] < 0.05) then
                _ryyvpwknh0kz = ((Vector3)["new"])(
                    (51183 - 51182), (52089 + -52089), (22027 + -22027)
                )
            end;
            _ryyvpwknh0kz = (_ryyvpwknh0kz)["Unit"];
            local _rbfa012ys120k, _r68cpgelzeluw = (_rylxhztgg3csa[209])(
                _ru1przzht8to6, _ryyvpwknh0kz, (30482 - 30475)
            );
            local _rpkiqeg2vowvr = (_rylxhztgg3csa[101])(
                ((_ru1przzht8to6)["Position"] + (_ryyvpwknh0kz * 5.5)), (13938 + -13931)
            );
            if (((_rbfa012ys120k < 4.8) or ((not _r68cpgelzeluw))) or _rpkiqeg2vowvr) then
                (_rylxhztgg3csa[7])((_rylxhztgg3csa[11])["StopSliding"], _rylxhztgg3csa[11], true);
                (_rylxhztgg3csa[7])(
                    (_rylxhztgg3csa[11])["Jump"], _rylxhztgg3csa[11], nil, 1.25, true
                );
                _rylxhztgg3csa[117] = (22468 + -22468);
                _rylxhztgg3csa[120] = (38375 - 38375);
                (_rylxhztgg3csa[26])("mobility", "slide bail")
            end
        end;
        if _re65srarj1yip then
            _rylxhztgg3csa[128] = false;
            _rylxhztgg3csa[129] = nil;
            ((_rylxhztgg3csa[1])["pro"])["airFlipped"] = false;
            ((_rylxhztgg3csa[1])["pro"])["rageAirAge"] = nil
        elseif (not _rylxhztgg3csa[129]) then
            _rylxhztgg3csa[129] = _rw41qog3m15oz;
            ((_rylxhztgg3csa[1])["pro"])["airDelay"] = (((((_rylxhztgg3csa[1])["tech"])() > (31978 + -31978)) and (0.16 + (((math)["random"])(
            ) * 0.3))) or 0.28)
        end;
        local _ruw2c2gsc57p3 = (((_rylxhztgg3csa[1])["rage"] and ((_rylxhztgg3csa[1])["rage"])["active"]) and (((_rylxhztgg3csa[1])["rage"])["cfg"])["infiniteDoubleJumps"]);
        if ((((_rky8jn6fini0e and (not _ra0bm9fhe8l5h)) and (not _re65srarj1yip)) and _rylxhztgg3csa[129]) and (((not _rylxhztgg3csa[128]) or _ruw2c2gsc57p3))) then
            ((_rylxhztgg3csa[1])["airStep"])(_ru1przzht8to6, _rw41qog3m15oz, _rf04ku0cpi7qn)
        end;
        if ((_rdd7hmgh9295u and _re65srarj1yip) and (((_rylxhztgg3csa[1])["tech"])() > (42625 + -42625))) then
            ((_rylxhztgg3csa[1])["fightJump"])(_rw41qog3m15oz, _ri4nse3g0rjcz)
        end;
        (_rylxhztgg3csa[1])["lastGrounded"] = _re65srarj1yip;
        if ((_rylxhztgg3csa[127] and _re65srarj1yip) and ((_rf04ku0cpi7qn)["Magnitude"] > 0.9)) then
            _rylxhztgg3csa[126] = (_rylxhztgg3csa[126] + ((((((_ru1przzht8to6)["Position"] - _rylxhztgg3csa[127])) * _rylxhztgg3csa[41])))["Magnitude"])
        end;
        _rylxhztgg3csa[127] = (_ru1przzht8to6)["Position"];
        if (_rw41qog3m15oz >= _rylxhztgg3csa[125]) then
            if (((_rylxhztgg3csa[124] and _re65srarj1yip) and ((_rf04ku0cpi7qn)["Magnitude"] > 0.9)) and (_rylxhztgg3csa[126] < (_rylxhztgg3csa[28])["STUCK_RADIUS"])) then
                _rylxhztgg3csa[134] += (2848 + -2847);
                _rylxhztgg3csa[114] = (-_rylxhztgg3csa[114]);
                _rylxhztgg3csa[111] = (((((math)["random"])() < 0.5) and (38233 - 38232)) or (-(52843 - 52842)));
                _rylxhztgg3csa[116] = (59887 - 59887);
                _rylxhztgg3csa[120] = (42901 - 42901);
                _rylxhztgg3csa[117] = (39762 - 39762);
                _rylxhztgg3csa[112] = false;
                _rylxhztgg3csa[156] = nil;
                ((_rylxhztgg3csa[158])["state"])["dir"] = nil;
                ((_rylxhztgg3csa[158])["state"])["lastDirect"] = true;
                ((_rylxhztgg3csa[158])["state"])["side"] = (-((((_rylxhztgg3csa[158])["state"])["side"] or (55659 + -55658))));
                ((_rylxhztgg3csa[158])["state"])["bestAt"] = _rw41qog3m15oz;
                ((_rylxhztgg3csa[158])["state"])["flipAt"] = (_rw41qog3m15oz + (56914 - 56911));
                if (not _rdd7hmgh9295u) then
                    _rylxhztgg3csa[200] = nil;
                    _rylxhztgg3csa[203] = nil;
                    _rylxhztgg3csa[204] = (49855 - 49854);
                    _rylxhztgg3csa[201] = (39751 + -39751);
                    _rylxhztgg3csa[202] = (_rw41qog3m15oz + 0.25);
                    _rylxhztgg3csa[130] = nil;
                    _rylxhztgg3csa[131] = (10992 + -10992);
                    _rylxhztgg3csa[132] = nil;
                    _rylxhztgg3csa[133] = (45020 + -45020);
                    (_rylxhztgg3csa[26])("unstuck", "repicking lobby path")
                else
                    (_rylxhztgg3csa[7])((_rylxhztgg3csa[11])["Jump"], _rylxhztgg3csa[11]);
                    (_rylxhztgg3csa[26])("unstuck", "unsticking wall");
                    local _rdtmvl6ao3bn4 = (_rylxhztgg3csa[160])(_ru1przzht8to6, (19945 - 19931));
                    if _rdtmvl6ao3bn4 then
                        if ((_rf04ku0cpi7qn)["Magnitude"] > 0.1) then
                            local _rfq5uhxhu21fr = (_rylxhztgg3csa[149])(
                                (_rf04ku0cpi7qn)["Unit"], ((math)["pi"] * 0.5)
                            );
                            _rylxhztgg3csa[111] = ((((_rdtmvl6ao3bn4):Dot(_rfq5uhxhu21fr) >= (15933 - 15933)) and (43380 + -43379)) or (-(42462 + -42461)))
                        end;
                        _rylxhztgg3csa[130] = _rdtmvl6ao3bn4;
                        _rylxhztgg3csa[131] = (_rw41qog3m15oz + ((((_rylxhztgg3csa[134] >= (56931 - 56929)) and 0.9) or 0.5)))
                    else
                        _rylxhztgg3csa[130] = (-_rf04ku0cpi7qn);
                        _rylxhztgg3csa[131] = (_rw41qog3m15oz + 0.45)
                    end;
                    if (_rylxhztgg3csa[134] >= (57685 - 57683)) then
                        _rylxhztgg3csa[134] = (29369 + -29369);
                        _rylxhztgg3csa[132] = nil;
                        _rylxhztgg3csa[133] = (22359 + -22359);
                        if (_rylxhztgg3csa[74] and (not (_rylxhztgg3csa[74])["visible"])) then
                            (_rylxhztgg3csa[79])((_rylxhztgg3csa[74])["fighter"])
                        end
                    end
                end
            else
                _rylxhztgg3csa[134] = (51447 - 51447)
            end;
            _rylxhztgg3csa[124] = (_ru1przzht8to6)["Position"];
            _rylxhztgg3csa[126] = (41655 + -41655);
            _rylxhztgg3csa[125] = (_rw41qog3m15oz + (_rylxhztgg3csa[28])["STUCK_PERIOD"])
        end;
        if (((((_rylxhztgg3csa[1])["tech"])() > (48649 + -48649)) and _rylxhztgg3csa[74]) and (_rylxhztgg3csa[74])["visible"]) then
            ((_rylxhztgg3csa[1])["updateStrafe"])(_ru1przzht8to6, _rw41qog3m15oz, _rgz7hhxa5ymrs)
        elseif (_rw41qog3m15oz >= _rylxhztgg3csa[115]) then
            local _rvmrbpgmsd575 = (((math)["random"])() * ((math)["random"])());
            local _rvv541lvu1eqq = ((((_rylxhztgg3csa[28])["STRAFE_MIN"] * 1.25)) + ((_rvmrbpgmsd575 * (((_rylxhztgg3csa[28])["STRAFE_MAX"] - (_rylxhztgg3csa[28])["STRAFE_MIN"]))) * 1.5));
            if _rgz7hhxa5ymrs then
                _rvv541lvu1eqq = (_rvv541lvu1eqq * 0.65)
            end;
            _rylxhztgg3csa[115] = (_rw41qog3m15oz + (_rvv541lvu1eqq * (((10040 + -10039) - (0.2 * (_rylxhztgg3csa[59])["heat"])))));
            if (((math)["random"])() < 0.58) then
                _rylxhztgg3csa[114] = (-_rylxhztgg3csa[114])
            end;
            if ((((math)["random"])() < 0.15) and (not _rylxhztgg3csa[112])) then
                _rylxhztgg3csa[111] = (((((math)["random"])() < 0.5) and (61009 + -61008)) or (-(15449 - 15448)))
            end
        end;
        (_rylxhztgg3csa[189])(_rhxhd538vsce, _rw41qog3m15oz, _rgz7hhxa5ymrs);
        local _rabelq1a4lgea = false;
        do
            local _rx9mc9zja5udd = (_rngsypfrh7qqt)["EquippedItem"];
            if (_rylxhztgg3csa[179] or (((_rx9mc9zja5udd and ((type)(
                (_rx9mc9zja5udd)["_reload_cooldown"]
            ) == "number")) and ((_rx9mc9zja5udd)["_reload_cooldown"] > _rw41qog3m15oz)))) then
                _rabelq1a4lgea = true
            end
        end;
        if ((_rylxhztgg3csa[25])["shots"] ~= _rylxhztgg3csa[205]) then
            _rylxhztgg3csa[205] = (_rylxhztgg3csa[25])["shots"];
            _rylxhztgg3csa[206] = _rw41qog3m15oz
        end;
        if ((_rw41qog3m15oz - _rylxhztgg3csa[206]) < 0.35) then
            (_rylxhztgg3csa[26])(
                (((_rylxhztgg3csa[166] == "counter") and "counter") or "engage"), "shooting"
            )
        elseif _rabelq1a4lgea then
            (_rylxhztgg3csa[26])("reload", "reloading")
        elseif _rylxhztgg3csa[172] then
            (_rylxhztgg3csa[26])("utility", "throwing utility")
        elseif hazEsc then
            (_rylxhztgg3csa[26])("evade", "escaping hazard")
        elseif ((_rw41qog3m15oz < _rylxhztgg3csa[133]) or (_rw41qog3m15oz < _rylxhztgg3csa[131])) then
            (_rylxhztgg3csa[26])("unstuck", "unsticking wall")
        elseif (_rylxhztgg3csa[105] and (not _rylxhztgg3csa[106])) then
            (_rylxhztgg3csa[26])("dome", "storming dome")
        elseif (_rylxhztgg3csa[105] and _rylxhztgg3csa[106]) then
            (_rylxhztgg3csa[26])("dome", "dome brawl")
        elseif _rvk13uzep7n6s then
            (_rylxhztgg3csa[26])("loot", ("grabbing " .. (tostring)((_rhcmpr4ydzbl8 or "drop"))))
        elseif (_rylxhztgg3csa[11])["IsSliding"] then
            (_rylxhztgg3csa[26])("mobility", "sliding")
        elseif (_rylxhztgg3csa[74] and (_rylxhztgg3csa[74])["visible"]) then
            (_rylxhztgg3csa[26])(
                (((_rylxhztgg3csa[166] == "counter") and "counter") or "engage"),
                ((_rylxhztgg3csa[162] and "aiming") or "tracking target")
            )
        elseif _rylxhztgg3csa[74] then
            (_rylxhztgg3csa[26])("chase", "pushing last known")
        elseif _rgz7hhxa5ymrs then
            (_rylxhztgg3csa[26])("survive", "backing off")
        else
            (_rylxhztgg3csa[26])("roam", "roaming")
        end;
        (_rylxhztgg3csa[25])["state"] = ((((((_rylxhztgg3csa[172] and "throwing") or ((_rylxhztgg3csa[105] and (((_rylxhztgg3csa[106] and "dome brawl") or "storming dome"))))) or ((_rvk13uzep7n6s and ("grabbing " .. _rhcmpr4ydzbl8)))) or (((_rylxhztgg3csa[11])["IsSliding"] and "sliding"))) or ((((not _rdd7hmgh9295u)) and (((_ra0bm9fhe8l5h and "lobby (manual)") or (((((_rf04ku0cpi7qn)["Magnitude"] > 0.3) and "lobby roaming") or "lobby idle"))))))) or (((_re65srarj1yip and "fighting") or "airborne")));
        (_rylxhztgg3csa[25])["mode"] = ((_rylxhztgg3csa[172] and "utility") or _rylxhztgg3csa[166])
    end
);
_rylxhztgg3csa[211] = function()
    local _rneymk9m4wxbk = {};
    _rneymk9m4wxbk[1] = {};
    (_rneymk9m4wxbk[1])["LIBRARY_URL"] = "https://raw.githubusercontent.com/14273l/Vergil-poopy/refs/heads/main/Library";
    do
        local _ra9szevwgsscu = {
            (pcall)(
                function()
                    local _rveznxv4ajn9b = ((_rylxhztgg3csa[1])["httpGet"])(
                        (_rneymk9m4wxbk[1])["LIBRARY_URL"]
                    );
                    if (((type)(_rveznxv4ajn9b) == "string") and ((#_rveznxv4ajn9b) > (52619 + -52519))) then
                    else
                        _rveznxv4ajn9b = nil
                    end;
                    if (not _rveznxv4ajn9b) then
                        return nil
                    end;
                    local _rbuulkh2h7uwg = "local getgenv = getgenv or function() return _G end\nlocal cloneref = cloneref or function(o) return o end\nlocal gethui = gethui or function()\n	local ok, pg = pcall(function()\n		local plr = game:GetService(\"Players\").LocalPlayer\n		return plr and plr:FindFirstChildOfClass(\"PlayerGui\")\n	end)\n	if ok and pg then return pg end\n	local ok2, cg = pcall(function() return game:GetService(\"CoreGui\") end)\n	return ok2 and cg or nil\nend\nlocal isfolder = isfolder or function() return false end\nlocal isfile = isfile or function() return false end\nlocal readfile = readfile or function() return nil end\nlocal listfiles = listfiles or function() return {} end\nlocal delfile = delfile or function() return true end\nlocal makefolder = makefolder or function() return true end\nlocal writefile = writefile or function() return true end\nlocal getcustomasset = getcustomasset or function() return \"\" end\n";
                    local _r6kplefffiobx = (_rbuulkh2h7uwg .. ("\n" .. _rveznxv4ajn9b));
                    local _r67ww8bgdihxg = {};
                    local function _rps366nmvjfld(_rbe9o87mk4lyn)
                        if ((type)(_rbe9o87mk4lyn) == "function") then
                            ((table)["insert"])(_r67ww8bgdihxg, _rbe9o87mk4lyn)
                        end
                    end;
                    (_rps366nmvjfld)(loadstring);
                    (_rps366nmvjfld)((rawget)(_rylxhztgg3csa[5], "loadstring"));
                    (_rps366nmvjfld)(load);
                    (_rps366nmvjfld)((rawget)(_rylxhztgg3csa[5], "load"));
                    for _r2ewq15c9g1lc, _r5glz23do4bsi in (ipairs)(_r67ww8bgdihxg) do
                        local _ralnyfqcuhdpj, _roc6l4860080d = (pcall)(
                            _r5glz23do4bsi, _r6kplefffiobx, "VergilLibrary"
                        );
                        if (_ralnyfqcuhdpj and ((type)(_roc6l4860080d) == "function")) then
                            return (_roc6l4860080d)()
                        end
                    end;
                    return nil
                end
            )
        };
        _rneymk9m4wxbk[2] = _ra9szevwgsscu[1];
        _rneymk9m4wxbk[3] = _ra9szevwgsscu[2]
    end;
    if ((not _rneymk9m4wxbk[2]) or ((type)(_rneymk9m4wxbk[3]) ~= "table")) then
        (error)(("UI library did not load: " .. (tostring)(_rneymk9m4wxbk[3])), (54701 - 54701))
    end;
    _rneymk9m4wxbk[4] = (game):GetService("Players");
    _rneymk9m4wxbk[5] = (game):GetService("ReplicatedStorage");
    _rneymk9m4wxbk[6] = nil;
    (pcall)(
        function()
            local _rs7235wyrvxpk = (game):GetService("VirtualInputManager");
            if (_rs7235wyrvxpk and ((type)((_rs7235wyrvxpk)["SendMouseButtonEvent"]) == "function")) then
                _rneymk9m4wxbk[6] = _rs7235wyrvxpk
            end
        end
    );
    _rneymk9m4wxbk[7] = function(_rwowh4uz85i3c, _r7fiohnxclzes)
        if (not _rneymk9m4wxbk[6]) then
            return false
        end;
        local _rw3simek8a1ai = (pcall)(
            function()
                (_rneymk9m4wxbk[6]):SendMouseButtonEvent(
                    _rwowh4uz85i3c, _r7fiohnxclzes, (45254 + -45254), true, game, (11012 + -11011)
                )
            end
        );
        local _ryn9nhmsg4mmd = (pcall)(
            function()
                (_rneymk9m4wxbk[6]):SendMouseButtonEvent(
                    _rwowh4uz85i3c, _r7fiohnxclzes, (44412 + -44412), false, game, (45765 - 45764)
                )
            end
        );
        return (_rw3simek8a1ai and _ryn9nhmsg4mmd)
    end;
    _rneymk9m4wxbk[8] = function(_rff0zuqm2gabs, _rkc5h8icuz7a1)
        if (not _rff0zuqm2gabs) then
            return false
        end;
        local _rbpyzbczbaafm = {"MouseButton1Click", "Activated", "MouseButton1Up"};
        local _r23mwr98l73kd = {};
        for _rf3ce5rqxq5wu, _r2hdtj61l609j in (ipairs)(_rbpyzbczbaafm) do
            local _riqr9jlwn8e0h, _r2zw4dnoyaks7 = (pcall)(
                function()
                    return (_rff0zuqm2gabs)[_r2hdtj61l609j]
                end
            );
            if (_riqr9jlwn8e0h and (_r2zw4dnoyaks7 ~= nil)) then
                ((table)["insert"])(_r23mwr98l73kd, _r2zw4dnoyaks7)
            end
        end;
        if ((#_r23mwr98l73kd) == (2431 - 2431)) then
            return false
        end;
        if ((_rkc5h8icuz7a1 ~= false) and ((type)(getconnections) == "function")) then
            for _rxvqip7qiuwnn, _r8guklb8m5if1 in (ipairs)(_r23mwr98l73kd) do
                local _r7ldbeu74x6or, _rwnntrtd1u7ox = (pcall)(getconnections, _r8guklb8m5if1);
                if ((_r7ldbeu74x6or and ((type)(_rwnntrtd1u7ox) == "table")) and ((#_rwnntrtd1u7ox) > (59580 + -59580))) then
                    local _rtu69d67fov30 = (pcall)(
                        function()
                            if ((type)(((_rwnntrtd1u7ox)[(43507 - 43506)])["Fire"]) == "function") then
                                ((_rwnntrtd1u7ox)[(42249 + -42248)]):Fire()
                            elseif ((type)(firesignal) == "function") then
                                (firesignal)(_r8guklb8m5if1)
                            else
                                (error)("no fire method")
                            end
                        end
                    );
                    if _rtu69d67fov30 then
                        return true
                    end
                end
            end
        end;
        if ((type)(firesignal) == "function") then
            for _r7q63e7ab7mb6, _rgxuevc8nq76v in (ipairs)(_r23mwr98l73kd) do
                local _rvxuz9egwn03q = (pcall)(firesignal, _rgxuevc8nq76v);
                if _rvxuz9egwn03q then
                    return true
                end
            end
        end;
        return false
    end;
    _rneymk9m4wxbk[9] = (game):GetService("UserInputService");
    _rneymk9m4wxbk[10] = (game):GetService("RunService");
    _rneymk9m4wxbk[11] = (_rneymk9m4wxbk[4])["LocalPlayer"];
    _rneymk9m4wxbk[12] = (game):GetService("HttpService");
    _rneymk9m4wxbk[13] = "cc hub";
    _rneymk9m4wxbk[14] = (_rneymk9m4wxbk[13] .. "/config.json");
    _rneymk9m4wxbk[15] = (_rneymk9m4wxbk[13] .. "/autoload.json");
    _rneymk9m4wxbk[16] = "cc hub.json";
    _rneymk9m4wxbk[17] = function(_ryl5cupweq3oy)
        local _rpp0zqf7eomhh = (({
            ["writefile"] = writefile, ["readfile"] = readfile, ["isfile"] = isfile,
            ["makefolder"] = makefolder
        }))[_ryl5cupweq3oy];
        if (((type)(_rpp0zqf7eomhh) == "function") and (not (((_rylxhztgg3csa[1])["executorShims"] and (((_rylxhztgg3csa[1])["executorShims"])[_ryl5cupweq3oy] == _rpp0zqf7eomhh))))) then
            return _rpp0zqf7eomhh
        end;
        local _rnj72u5vhq4yk;
        local _rbirsg5ezr433, _rqo37v4gxjuyz = (pcall)(
            function()
                return (_rylxhztgg3csa[5])[_ryl5cupweq3oy]
            end
        );
        if (_rbirsg5ezr433 and ((type)(_rqo37v4gxjuyz) == "function")) then
            _rnj72u5vhq4yk = _rqo37v4gxjuyz
        end;
        if (not _rnj72u5vhq4yk) then
            local _rgp0hw7ezrig9, _rcg0nn5520cfe = (pcall)(
                function()
                    return (getfenv)((56216 + -56216))
                end
            );
            if ((_rgp0hw7ezrig9 and ((type)(_rcg0nn5520cfe) == "table")) and ((type)(
                (_rcg0nn5520cfe)[_ryl5cupweq3oy]
            ) == "function")) then
                _rnj72u5vhq4yk = (_rcg0nn5520cfe)[_ryl5cupweq3oy]
            end
        end;
        if ((_rnj72u5vhq4yk and (_rylxhztgg3csa[1])["executorShims"]) and (((_rylxhztgg3csa[1])["executorShims"])[_ryl5cupweq3oy] == _rnj72u5vhq4yk)) then
            return nil
        end;
        return _rnj72u5vhq4yk
    end;
    _rneymk9m4wxbk[18] = (_rneymk9m4wxbk[17])("isfile");
    _rneymk9m4wxbk[19] = (_rneymk9m4wxbk[17])("writefile");
    _rneymk9m4wxbk[20] = (_rneymk9m4wxbk[17])("readfile");
    (_rneymk9m4wxbk[1])["makefolder"] = (_rneymk9m4wxbk[17])("makefolder");
    (_rneymk9m4wxbk[1])["configFileApi"] = (((type)(_rneymk9m4wxbk[20]) == "function") or ((type)(
        _rneymk9m4wxbk[19]
    ) == "function"));
    _rneymk9m4wxbk[21] = function(_rh2cb6v3qv6vf)
        if ((type)(_rneymk9m4wxbk[20]) ~= "function") then
            return nil
        end;
        local _r3868ax4jkcky, _r5qz9xoh3a18l = (pcall)(_rneymk9m4wxbk[20], _rh2cb6v3qv6vf);
        if (((not _r3868ax4jkcky) or ((type)(_r5qz9xoh3a18l) ~= "string")) or (_r5qz9xoh3a18l == "")) then
            return nil
        end;
        local _rv12bxv35m149, _ru3rauwflw3zl = (pcall)(
            function()
                return (_rneymk9m4wxbk[12]):JSONDecode(_r5qz9xoh3a18l)
            end
        );
        if (_rv12bxv35m149 and ((type)(_ru3rauwflw3zl) == "table")) then
            return _ru3rauwflw3zl
        end;
        return nil
    end;
    _rneymk9m4wxbk[22] = function(_rjlzzlf5pcryh, _rhqebcco95e60)
        if ((type)(_rneymk9m4wxbk[19]) ~= "function") then
            return false
        end;
        local _rllar6hooph6f, _rtz055i1qaw1f = (pcall)(
            function()
                return (_rneymk9m4wxbk[12]):JSONEncode(_rhqebcco95e60)
            end
        );
        if (not _rllar6hooph6f) then
            return false
        end;
        if ((type)((_rneymk9m4wxbk[1])["makefolder"]) == "function") then
            (pcall)((_rneymk9m4wxbk[1])["makefolder"], _rneymk9m4wxbk[13])
        end;
        local _rlj4hy1gpd8xu = (pcall)(_rneymk9m4wxbk[19], _rjlzzlf5pcryh, _rtz055i1qaw1f);
        return _rlj4hy1gpd8xu
    end;
    _rneymk9m4wxbk[23] = {};
    _rneymk9m4wxbk[24] = {["autoLoad"] = true, ["silentLoad"] = false};
    (_rneymk9m4wxbk[1])["loadedConfig"] = (_rneymk9m4wxbk[21])(_rneymk9m4wxbk[14]);
    if ((type)((_rneymk9m4wxbk[1])["loadedConfig"]) == "table") then
        _rneymk9m4wxbk[23] = (_rneymk9m4wxbk[1])["loadedConfig"]
    end;
    (_rneymk9m4wxbk[1])["loadedAuto"] = (_rneymk9m4wxbk[21])(_rneymk9m4wxbk[15]);
    if ((type)((_rneymk9m4wxbk[1])["loadedAuto"]) == "table") then
        _rneymk9m4wxbk[24] = (_rneymk9m4wxbk[1])["loadedAuto"]
    end;
    if ((next)(_rneymk9m4wxbk[23]) == nil) then
        local _ryo9mmd8wcver = {};
        _ryo9mmd8wcver[1] = (_rneymk9m4wxbk[21])(_rneymk9m4wxbk[16]);
        if ((type)(_ryo9mmd8wcver[1]) == "table") then
            if ((type)((_ryo9mmd8wcver[1])["config"]) == "table") then
                _rneymk9m4wxbk[23] = (_ryo9mmd8wcver[1])["config"]
            else
                _rneymk9m4wxbk[23] = _ryo9mmd8wcver[1]
            end;
            if ((type)((_ryo9mmd8wcver[1])["autoload"]) == "table") then
                _rneymk9m4wxbk[24] = (_ryo9mmd8wcver[1])["autoload"]
            end
        end
    end;
    if ((_rneymk9m4wxbk[24])["autoLoad"] == nil) then
        (_rneymk9m4wxbk[24])["autoLoad"] = true
    end;
    if ((_rneymk9m4wxbk[24])["silentLoad"] == nil) then
        (_rneymk9m4wxbk[24])["silentLoad"] = false
    end;
    _rneymk9m4wxbk[25] = ((_rneymk9m4wxbk[24])["autoLoad"] ~= false);
    _rneymk9m4wxbk[26] = ((_rneymk9m4wxbk[24])["silentLoad"] == true);
    _rneymk9m4wxbk[27] = _rneymk9m4wxbk[25];
    _rneymk9m4wxbk[28] = function(_rgkgy6sfif8a9)
        if (not _rneymk9m4wxbk[27]) then
            return nil
        end;
        return (_rneymk9m4wxbk[23])[_rgkgy6sfif8a9]
    end;
    _rneymk9m4wxbk[31] = {};
    do
        local _rq25g67c9s1z9 = {};
        _rq25g67c9s1z9[1] = {"off", "computer", "mobile", "controller", "vr"};
        (_rneymk9m4wxbk[31])["options"] = _rq25g67c9s1z9[1];
        _rq25g67c9s1z9[2] = "off";
        _rq25g67c9s1z9[3] = (_rneymk9m4wxbk[28])("deviceSpoof");
        if ((type)(_rq25g67c9s1z9[3]) == "string") then
            local _r3xbxf6eu2qea = {};
            _r3xbxf6eu2qea[1] = ((string)["lower"])(_rq25g67c9s1z9[3]);
            for _r75tt874940he, _riy5bdr90x641 in (ipairs)(_rq25g67c9s1z9[1]) do
                if (_riy5bdr90x641 == _r3xbxf6eu2qea[1]) then
                    _rq25g67c9s1z9[2] = _r3xbxf6eu2qea[1];
                    break
                end
            end
        end;
        (_rneymk9m4wxbk[31])["mode"] = _rq25g67c9s1z9[2];
        _rq25g67c9s1z9[4] = (_rylxhztgg3csa[5])["UNREVENGED_DEVICE_STATE"];
        if (((type)(_rq25g67c9s1z9[4]) ~= "table") or ((_rq25g67c9s1z9[4])["version"] ~= (11921 + -11920))) then
            _rq25g67c9s1z9[4] = {
                ["version"] = (63120 - 63119), ["mode"] = "off", ["installed"] = false,
                ["attempted"] = false, ["note"] = ""
            };
            (_rylxhztgg3csa[5])["UNREVENGED_DEVICE_STATE"] = _rq25g67c9s1z9[4]
        end;
        (_rneymk9m4wxbk[31])["state"] = _rq25g67c9s1z9[4];
        _rq25g67c9s1z9[5] = function()
            if (_rq25g67c9s1z9[4])["attempted"] then
                return
            end;
            (_rq25g67c9s1z9[4])["attempted"] = true;
            local _rop2bo1q1c6ji = getrawmetatable;
            local _rmqdz7c57p50c = (getnamecallmethod or get_namecall_method);
            if ((type)(_rop2bo1q1c6ji) ~= "function") then
                (_rq25g67c9s1z9[4])["note"] = "getrawmetatable unavailable";
                return
            end;
            local _rs4vwkgipqx20, _rqenpqd6vkfqb = (pcall)(_rop2bo1q1c6ji, game);
            if ((not _rs4vwkgipqx20) or ((type)(_rqenpqd6vkfqb) ~= "table")) then
                (_rq25g67c9s1z9[4])["note"] = "game metatable unavailable";
                return
            end;
            local _rz5381jwwp0ft = (rawget)(_rqenpqd6vkfqb, "__index");
            local _r4x7o00xhf0qh = (rawget)(_rqenpqd6vkfqb, "__namecall");
            if ((type)(_rz5381jwwp0ft) ~= "function") then
                (_rq25g67c9s1z9[4])["note"] = "__index hook unavailable";
                return
            end;
            local function _rbolz2iibs4l1(_r56otw4xxi8ej)
                if ((type)(newcclosure) == "function") then
                    local _rozt9bleoynv8, _r7t5l5tl3ehkx = (pcall)(newcclosure, _r56otw4xxi8ej);
                    if (_rozt9bleoynv8 and ((type)(_r7t5l5tl3ehkx) == "function")) then
                        return _r7t5l5tl3ehkx
                    end
                end;
                return _r56otw4xxi8ej
            end;
            local function _r6wtsjbp854h6()
                local _rcf8z6pru6dmf = (_rq25g67c9s1z9[4])["mode"];
                return ((_rcf8z6pru6dmf ~= "off") and (not (_rq25g67c9s1z9[4])["suspend"]))
            end;
            local function _rhnj4ioi4pwjq(_rqkrzrwt1gy9n, _rlvt117oj4nu)
                if ((_r6wtsjbp854h6)() and (_rqkrzrwt1gy9n == _rneymk9m4wxbk[9])) then
                    local _r9v7z6metjf80 = (_rq25g67c9s1z9[4])["mode"];
                    if (_r9v7z6metjf80 == "computer") then
                        if ((((_rlvt117oj4nu == "TouchEnabled") or (_rlvt117oj4nu == "TouchscreenEnabled")) or (_rlvt117oj4nu == "GamepadEnabled")) or (_rlvt117oj4nu == "VREnabled")) then
                            return false
                        end;
                        if ((_rlvt117oj4nu == "KeyboardEnabled") or (_rlvt117oj4nu == "MouseEnabled")) then
                            return true
                        end
                    elseif (_r9v7z6metjf80 == "mobile") then
                        if ((((_rlvt117oj4nu == "TouchEnabled") or (_rlvt117oj4nu == "TouchscreenEnabled")) or (_rlvt117oj4nu == "AccelerometerEnabled")) or (_rlvt117oj4nu == "GyroEnabled")) then
                            return true
                        end;
                        if ((((_rlvt117oj4nu == "KeyboardEnabled") or (_rlvt117oj4nu == "MouseEnabled")) or (_rlvt117oj4nu == "GamepadEnabled")) or (_rlvt117oj4nu == "VREnabled")) then
                            return false
                        end
                    elseif (_r9v7z6metjf80 == "controller") then
                        if (_rlvt117oj4nu == "GamepadEnabled") then
                            return true
                        end;
                        if (((_rlvt117oj4nu == "TouchEnabled") or (_rlvt117oj4nu == "TouchscreenEnabled")) or (_rlvt117oj4nu == "VREnabled")) then
                            return false
                        end
                    elseif (_r9v7z6metjf80 == "vr") then
                        if ((_rlvt117oj4nu == "VREnabled") or (_rlvt117oj4nu == "GamepadEnabled")) then
                            return true
                        end;
                        if ((_rlvt117oj4nu == "TouchEnabled") or (_rlvt117oj4nu == "TouchscreenEnabled")) then
                            return false
                        end
                    end
                end;
                return (_rz5381jwwp0ft)(_rqkrzrwt1gy9n, _rlvt117oj4nu)
            end;
            local _r3cikszx9irls = (game):GetService("GuiService");
            local function _ro3sq9zib9zes(_rejwxpf126xyp, ...)
                if (_r6wtsjbp854h6)() then
                    local _rdfvtu3rs0fzy = (_rq25g67c9s1z9[4])["mode"];
                    local _ro7qlbauxxcdt = nil;
                    if ((type)(_rmqdz7c57p50c) == "function") then
                        local _rok0qogrc5jhg, _r5f3z52pv8vqi = (pcall)(_rmqdz7c57p50c);
                        if _rok0qogrc5jhg then
                            _ro7qlbauxxcdt = _r5f3z52pv8vqi
                        end
                    end;
                    if ((_rejwxpf126xyp == _rneymk9m4wxbk[9]) and (_ro7qlbauxxcdt == "GetLastInputType")) then
                        if (_rdfvtu3rs0fzy == "mobile") then
                            return ((Enum)["UserInputType"])["Touch"]
                        end;
                        if ((_rdfvtu3rs0fzy == "controller") or (_rdfvtu3rs0fzy == "vr")) then
                            return ((Enum)["UserInputType"])["Gamepad1"]
                        end;
                        if (_rdfvtu3rs0fzy == "computer") then
                            return ((Enum)["UserInputType"])["MouseMovement"]
                        end
                    elseif (((_rejwxpf126xyp == _rneymk9m4wxbk[9]) and (_ro7qlbauxxcdt == "GetKeysPressed")) and (_rdfvtu3rs0fzy == "mobile")) then
                        return {}
                    elseif (((_rejwxpf126xyp == _r3cikszx9irls) and (_ro7qlbauxxcdt == "IsTenFootInterface")) and (_rdfvtu3rs0fzy == "controller")) then
                        return true
                    end
                end;
                if ((type)(_r4x7o00xhf0qh) ~= "function") then
                    return nil
                end;
                return (_r4x7o00xhf0qh)(_rejwxpf126xyp, ...)
            end;
            if ((type)(setreadonly) == "function") then
                (pcall)(setreadonly, _rqenpqd6vkfqb, false)
            end;
            local _rarc5ynpei10f = (pcall)(
                function()
                    (_rqenpqd6vkfqb)["__index"] = (_rbolz2iibs4l1)(_rhnj4ioi4pwjq)
                end
            );
            local _rpczl59vzpyiq = true;
            if ((type)(_r4x7o00xhf0qh) == "function") then
                _rpczl59vzpyiq = (pcall)(
                    function()
                        (_rqenpqd6vkfqb)["__namecall"] = (_rbolz2iibs4l1)(_ro3sq9zib9zes)
                    end
                )
            end;
            if ((type)(setreadonly) == "function") then
                (pcall)(setreadonly, _rqenpqd6vkfqb, true)
            end;
            (_rq25g67c9s1z9[4])["installed"] = (_rarc5ynpei10f and _rpczl59vzpyiq);
            if (not (_rq25g67c9s1z9[4])["installed"]) then
                (_rq25g67c9s1z9[4])["note"] = "hook rejected by executor"
            end
        end;
        (_rneymk9m4wxbk[31])["installHook"] = _rq25g67c9s1z9[5];
        _rq25g67c9s1z9[6] = {
            ["computer"] = "Desktop", ["mobile"] = "Mobile", ["controller"] = "Console",
            ["vr"] = "VR"
        };
        _rq25g67c9s1z9[7] = {
            ["computer"] = "MouseKeyboard", ["mobile"] = "Touch", ["controller"] = "Gamepad",
            ["vr"] = "VR"
        };
        _rq25g67c9s1z9[8] = (_rq25g67c9s1z9[4])["originalDevice"];
        _rq25g67c9s1z9[9] = (_rq25g67c9s1z9[4])["originalControls"];
        _rq25g67c9s1z9[10] = (_rq25g67c9s1z9[4])["originalSetControls"];
        _rq25g67c9s1z9[12] = function()
            local _rof2090eax2qh, _r7u6obphfwqkt = (pcall)(
                function()
                    local _rwhuzgfou9pip = (_rneymk9m4wxbk[5]):FindFirstChild("Modules");
                    return (_rwhuzgfou9pip and (require)(
                        (_rwhuzgfou9pip):FindFirstChild("CONSTANTS")
                    ))
                end
            );
            if (_rof2090eax2qh and ((type)(_r7u6obphfwqkt) == "table")) then
                return _r7u6obphfwqkt
            end;
            return nil
        end;
        _rq25g67c9s1z9[13] = function()
            if _rq25g67c9s1z9[11] then
                return _rq25g67c9s1z9[11]
            end;
            local _rutwhrrp9e7q6, _rwzrvo2cz8in = (pcall)(
                function()
                    local _r59toc0q377id = ((_rneymk9m4wxbk[11])["PlayerScripts"]):FindFirstChild(
                        "Controllers"
                    );
                    return (_r59toc0q377id and (require)(
                        (_r59toc0q377id):FindFirstChild("ControlsController")
                    ))
                end
            );
            if (_rutwhrrp9e7q6 and ((type)(_rwzrvo2cz8in) == "table")) then
                _rq25g67c9s1z9[11] = _rwzrvo2cz8in;
                if (not _rq25g67c9s1z9[9]) then
                    _rq25g67c9s1z9[9] = (_rwzrvo2cz8in)["CurrentControls"];
                    (_rq25g67c9s1z9[4])["originalControls"] = _rq25g67c9s1z9[9]
                end;
                if ((type)((_rwzrvo2cz8in)["SetControls"]) == "function") then
                    if ((not _rq25g67c9s1z9[10]) or ((_rwzrvo2cz8in)["SetControls"] ~= (_rq25g67c9s1z9[4])["wrapper"])) then
                        _rq25g67c9s1z9[10] = (_rwzrvo2cz8in)["SetControls"];
                        (_rq25g67c9s1z9[4])["originalSetControls"] = _rq25g67c9s1z9[10]
                    end;
                    local _rmop61tu2r8mm = function(_rkhope3g7ppw6, _rm9mc9dfjstr3)
                        if ((_rq25g67c9s1z9[4])["mode"] ~= "off") then
                            local _ran1hq6s62tu = (_rq25g67c9s1z9[7])[(_rq25g67c9s1z9[4])["mode"]];
                            if _ran1hq6s62tu then
                                if ((_rkhope3g7ppw6)["CurrentControls"] ~= _ran1hq6s62tu) then
                                    (_rkhope3g7ppw6)["CurrentControls"] = _ran1hq6s62tu;
                                    local _rh3zk4kyw5el7 = (pcall)(
                                        function()
                                            ((_rkhope3g7ppw6)["ControlsChanged"]):Fire()
                                        end
                                    );
                                    if (not _rh3zk4kyw5el7) then
                                        (pcall)(
                                            function()
                                                (((_rkhope3g7ppw6)["ControlsChanged"])["Fire"])(
                                                    (_rkhope3g7ppw6)["ControlsChanged"]
                                                )
                                            end
                                        )
                                    end
                                end;
                                return
                            end
                        end;
                        return (_rq25g67c9s1z9[10])(_rkhope3g7ppw6, _rm9mc9dfjstr3)
                    end;
                    (_rq25g67c9s1z9[4])["wrapper"] = _rmop61tu2r8mm;
                    (_rwzrvo2cz8in)["SetControls"] = _rmop61tu2r8mm
                end
            end;
            return _rq25g67c9s1z9[11]
        end;
        _rq25g67c9s1z9[14] = function()
            local _ruhsbhiz7hf4g = (_rq25g67c9s1z9[4])["suspend"];
            (_rq25g67c9s1z9[4])["suspend"] = true;
            local _raqbuvh2x3y6r, _r2uhxm6ynav1p, _rtvx087p1vkxf, _ro0ji5hqg4ki =
                false, false, false, false;
            (pcall)(
                function()
                    _raqbuvh2x3y6r = (_rneymk9m4wxbk[9])["TouchEnabled"]
                end
            );
            (pcall)(
                function()
                    _r2uhxm6ynav1p = (_rneymk9m4wxbk[9])["KeyboardEnabled"]
                end
            );
            (pcall)(
                function()
                    _rtvx087p1vkxf = (_rneymk9m4wxbk[9])["GamepadEnabled"]
                end
            );
            (pcall)(
                function()
                    _ro0ji5hqg4ki = (_rneymk9m4wxbk[9])["VREnabled"]
                end
            );
            (_rq25g67c9s1z9[4])["suspend"] = _ruhsbhiz7hf4g;
            if _ro0ji5hqg4ki then
                return "VR", "VR"
            end;
            if (_raqbuvh2x3y6r and (not _r2uhxm6ynav1p)) then
                return "Touch", "Mobile"
            end;
            if ((_rtvx087p1vkxf and (not _r2uhxm6ynav1p)) and (not _raqbuvh2x3y6r)) then
                return "Gamepad", "Console"
            end;
            return "MouseKeyboard", "Desktop"
        end;
        (_rneymk9m4wxbk[31])["detectRealDevice"] = _rq25g67c9s1z9[14];
        _rq25g67c9s1z9[15] = {
            ["Mouse & Keyboard"] = "MouseKeyboard", ["Touch Buttons"] = "Touch",
            ["Controller"] = "Gamepad"
        };
        _rq25g67c9s1z9[17] = (_rq25g67c9s1z9[4])["originalFighterControls"];
        _rq25g67c9s1z9[18] = (_rq25g67c9s1z9[4])["originalFighterSet"];
        _rq25g67c9s1z9[19] = function()
            if (not _rq25g67c9s1z9[16]) then
                (pcall)(
                    function()
                        local _rb3g57xe8j9ye = ((_rneymk9m4wxbk[11])["PlayerScripts"]):FindFirstChild(
                            "Controllers"
                        );
                        _rq25g67c9s1z9[16] = (_rb3g57xe8j9ye and (require)(
                            (_rb3g57xe8j9ye):FindFirstChild("FighterController")
                        ))
                    end
                )
            end;
            if (_rq25g67c9s1z9[16] and ((type)((_rq25g67c9s1z9[16])["GetFighter"]) == "function")) then
                local _rm7m8bkpnwrh0, _r4vb06wh7c3bo = (pcall)(
                    function()
                        return (_rq25g67c9s1z9[16]):GetFighter(_rneymk9m4wxbk[11])
                    end
                );
                if _rm7m8bkpnwrh0 then
                    return _r4vb06wh7c3bo
                end
            end;
            return nil
        end;
        _rq25g67c9s1z9[20] = function(_riiwi3gj05jb0)
            local _rh0lxn9rv0hjn, _rk4q8qi341n59 = (pcall)(
                function()
                    local _ryq8x5dgrd8ih = (_rneymk9m4wxbk[5]):FindFirstChild("Remotes");
                    _ryq8x5dgrd8ih = (_ryq8x5dgrd8ih and (_ryq8x5dgrd8ih):FindFirstChild(
                        "Replication"
                    ));
                    _ryq8x5dgrd8ih = (_ryq8x5dgrd8ih and (_ryq8x5dgrd8ih):FindFirstChild("Fighter"));
                    return (_ryq8x5dgrd8ih and (_ryq8x5dgrd8ih):FindFirstChild("SetControls"))
                end
            );
            if (((_rh0lxn9rv0hjn and _rk4q8qi341n59) and (_rk4q8qi341n59):IsA("RemoteEvent")) and ((type)(
                _riiwi3gj05jb0
            ) == "string")) then
                (pcall)(
                    function()
                        (_rk4q8qi341n59):FireServer(_riiwi3gj05jb0)
                    end
                )
            end
        end;
        _rq25g67c9s1z9[21] = function(_r16gy96bzjwru, _rxa3k86i9fyh1)
            local _rk5oj50jjuqc = (_rq25g67c9s1z9[19])();
            if (((not _rk5oj50jjuqc) or ((type)((_rk5oj50jjuqc)["Get"]) ~= "function")) or ((type)(
                (_rk5oj50jjuqc)["Set"]
            ) ~= "function")) then
                return
            end;
            if (not _rq25g67c9s1z9[17]) then
                local _rud3jgkev5lo, _rxsxkx192svuo = (pcall)(
                    function()
                        return (_rk5oj50jjuqc):Get("Controls")
                    end
                );
                if (_rud3jgkev5lo and ((type)(_rxsxkx192svuo) == "string")) then
                    _rq25g67c9s1z9[17] = _rxsxkx192svuo;
                    (_rq25g67c9s1z9[4])["originalFighterControls"] = _rxsxkx192svuo
                end
            end;
            if (((type)((_rk5oj50jjuqc)["Set"]) == "function") and (((not _rq25g67c9s1z9[18]) or ((_rk5oj50jjuqc)["Set"] ~= (_rq25g67c9s1z9[4])["fighterSetWrapper"])))) then
                if (not _rq25g67c9s1z9[18]) then
                    _rq25g67c9s1z9[18] = (_rk5oj50jjuqc)["Set"];
                    (_rq25g67c9s1z9[4])["originalFighterSet"] = _rq25g67c9s1z9[18]
                end;
                local _rn79dulvrfbpd = function(_rao5khxhtkrei, _rxng7vv29rvto, _rq3meeimmfcfc, ...)
                    local _r1pc6rg27pft4 = (_rq25g67c9s1z9[4])["iconMode"];
                    if (((_r1pc6rg27pft4 ~= nil) and (_r1pc6rg27pft4 ~= "off")) and (_rxng7vv29rvto == "Controls")) then
                        local _r4fxoerbzo44j = (_rq25g67c9s1z9[7])[_r1pc6rg27pft4];
                        if _r4fxoerbzo44j then
                            _rq3meeimmfcfc = _r4fxoerbzo44j
                        end
                    end;
                    return (_rq25g67c9s1z9[18])(_rao5khxhtkrei, _rxng7vv29rvto, _rq3meeimmfcfc, ...)
                end;
                (_rq25g67c9s1z9[4])["fighterSetWrapper"] = _rn79dulvrfbpd;
                (_rk5oj50jjuqc)["Set"] = _rn79dulvrfbpd
            end;
            local _rhdcvoiqt6kzg = _r16gy96bzjwru;
            if _rxa3k86i9fyh1 then
                _rhdcvoiqt6kzg = (_rq25g67c9s1z9[17] or _r16gy96bzjwru)
            end;
            if _rhdcvoiqt6kzg then
                (pcall)(
                    function()
                        (_rk5oj50jjuqc):Set("Controls", _rhdcvoiqt6kzg)
                    end
                );
                (_rq25g67c9s1z9[20])(_rhdcvoiqt6kzg)
            end
        end;
        _rq25g67c9s1z9[22] = function(_r5wwj8hfh4xl)
            if (_r5wwj8hfh4xl == "off") then
                (_rq25g67c9s1z9[21])(nil, true);
                return
            end;
            local _r9htcizgaocb6 = (_rq25g67c9s1z9[7])[_r5wwj8hfh4xl];
            if _r9htcizgaocb6 then
                (_rq25g67c9s1z9[21])(_r9htcizgaocb6, false)
            end
        end;
        (_rneymk9m4wxbk[31])["applyDeviceVisuals"] = _rq25g67c9s1z9[22];
        (_rneymk9m4wxbk[31])["catalog"] = function(_rqyrsxvc8ygcm, _r6o0iz2a9xxzg)
            local _rmeihmjy5f4uh, _rkgn60ri86669 = {}, {};
            local _rprx5l37ptshm, _rpfk94pnohwly = (pcall)(
                function()
                    local _r7phvj824jf4k = (_rneymk9m4wxbk[5]):FindFirstChild("Modules");
                    return (_r7phvj824jf4k and (require)(
                        (_r7phvj824jf4k):FindFirstChild("ItemLibrary")
                    ))
                end
            );
            if ((_rprx5l37ptshm and ((type)(_rpfk94pnohwly) == "table")) and ((type)(
                (_rpfk94pnohwly)["Items"]
            ) == "table")) then
                for _rpvbwae7ylnes in (pairs)((_rpfk94pnohwly)["Items"]) do
                    if (((type)(_rpvbwae7ylnes) == "string") and (_rpvbwae7ylnes ~= "MISSING_WEAPON")) then
                        (_rmeihmjy5f4uh)[((#_rmeihmjy5f4uh) + (47350 - 47349))] = _rpvbwae7ylnes
                    end
                end
            end;
            ((table)["sort"])(_rmeihmjy5f4uh);
            local _rnr24ayr1mt2, _rnq1gsawt9hyy = (pcall)(
                function()
                    local _rje2siurft9mu = (_rneymk9m4wxbk[5]):FindFirstChild("Modules");
                    return (_rje2siurft9mu and (require)(
                        (_rje2siurft9mu):FindFirstChild("DuelLibrary")
                    ))
                end
            );
            if (_rnr24ayr1mt2 and ((type)(_rnq1gsawt9hyy) == "table")) then
                local _rwi9muahydvp8 = (_rnq1gsawt9hyy)["Maps"];
                local _rptzw06g8fiyz = {};
                if ((type)((_rnq1gsawt9hyy)["MapOrder"]) == "table") then
                    for _ry84ivf4d8y1w, _r7owwyj11bp9n in (ipairs)((_rnq1gsawt9hyy)["MapOrder"]) do
                        if ((((type)(_r7owwyj11bp9n) == "string") and ((((type)(_rwi9muahydvp8) ~= "table") or (_rwi9muahydvp8)[_r7owwyj11bp9n]))) and (not (_rptzw06g8fiyz)[_r7owwyj11bp9n])) then
                            (_rptzw06g8fiyz)[_r7owwyj11bp9n] = true;
                            (_rkgn60ri86669)[((#_rkgn60ri86669) + (57440 + -57439))] = _r7owwyj11bp9n
                        end
                    end
                end;
                if ((type)(_rwi9muahydvp8) == "table") then
                    local _r6gzlyw3e6am = {};
                    for _rhh9pdju6s4ot in (pairs)(_rwi9muahydvp8) do
                        if (((type)(_rhh9pdju6s4ot) == "string") and (not (_rptzw06g8fiyz)[_rhh9pdju6s4ot])) then
                            (_r6gzlyw3e6am)[((#_r6gzlyw3e6am) + (64946 + -64945))] = _rhh9pdju6s4ot
                        end
                    end;
                    ((table)["sort"])(_r6gzlyw3e6am);
                    for _r34gdrudrgq7y, _rcj24uluy4dma in (ipairs)(_r6gzlyw3e6am) do
                        (_rkgn60ri86669)[((#_rkgn60ri86669) + (37602 - 37601))] = _rcj24uluy4dma
                    end
                end
            end;
            if ((#_rkgn60ri86669) == (26029 + -26029)) then
                local _rdd24p4uw35l0 = (_rq25g67c9s1z9[12])();
                if (_rdd24p4uw35l0 and ((type)((_rdd24p4uw35l0)["DEFAULT_MAPS"]) == "table")) then
                    for _rkyrvvd3psj3e, _rrk4ews9abjlu in (ipairs)((_rdd24p4uw35l0)["DEFAULT_MAPS"]) do
                        (_rkgn60ri86669)[((#_rkgn60ri86669) + (33906 - 33905))] = _rrk4ews9abjlu
                    end
                end
            end;
            if ((#_rmeihmjy5f4uh) == (29123 + -29123)) then
                _rmeihmjy5f4uh = {"Assault Rifle", "Handgun", "Sniper", "Shotgun", "Distortion"}
            end;
            local function _rclo6wohe2z70(_rca6gkbq6cjxx, _rwb257dh97eqx)
                local _r3frsc7bf0cyf = {};
                for _rdiv917sms80, _rcc4aaifuykh4 in (ipairs)(_rca6gkbq6cjxx) do
                    (_r3frsc7bf0cyf)[_rcc4aaifuykh4] = true
                end;
                for _r8wrk1gwil04n, _rw0syaydn2jn0 in (ipairs)((_rwb257dh97eqx or {})) do
                    if ((((type)(_rw0syaydn2jn0) == "string") and (_rw0syaydn2jn0 ~= "")) and (not (_r3frsc7bf0cyf)[_rw0syaydn2jn0])) then
                        (_rca6gkbq6cjxx)[((#_rca6gkbq6cjxx) + (18556 - 18555))] = _rw0syaydn2jn0;
                        (_r3frsc7bf0cyf)[_rw0syaydn2jn0] = true
                    end
                end
            end;
            (_rclo6wohe2z70)(_rmeihmjy5f4uh, _rqyrsxvc8ygcm);
            (_rclo6wohe2z70)(_rkgn60ri86669, _r6o0iz2a9xxzg);
            return _rmeihmjy5f4uh, _rkgn60ri86669
        end;
        _rq25g67c9s1z9[23] = function()
            (_rq25g67c9s1z9[4])["mode"] = "off";
            (_rq25g67c9s1z9[4])["suspend"] = true;
            local _r5n8j35yp46s5, _r53809avzcpwe = (_rq25g67c9s1z9[14])();
            local _rzbzreczcpser = (_rq25g67c9s1z9[12])();
            if _rzbzreczcpser then
                local _rrppzhdtkaumj = ((_rq25g67c9s1z9[8] or (_rq25g67c9s1z9[4])["originalDevice"]) or _r53809avzcpwe);
                if _rrppzhdtkaumj then
                    (_rzbzreczcpser)["DEVICE"] = _rrppzhdtkaumj
                end
            end;
            local _rv853g3b7fbr1 = (_rq25g67c9s1z9[13])();
            if _rv853g3b7fbr1 then
                local _rp06f5usiqczi = ((_rq25g67c9s1z9[9] or (_rq25g67c9s1z9[4])["originalControls"]) or _r5n8j35yp46s5);
                if ((_rv853g3b7fbr1)["_control_scheme_setting"] and (_rq25g67c9s1z9[15])[(_rv853g3b7fbr1)["_control_scheme_setting"]]) then
                    _rp06f5usiqczi = (_rq25g67c9s1z9[15])[(_rv853g3b7fbr1)["_control_scheme_setting"]]
                end;
                if (_rp06f5usiqczi and ((_rv853g3b7fbr1)["CurrentControls"] ~= _rp06f5usiqczi)) then
                    (pcall)(
                        function()
                            (_rv853g3b7fbr1)["CurrentControls"] = _rp06f5usiqczi;
                            ((_rv853g3b7fbr1)["ControlsChanged"]):Fire()
                        end
                    )
                end
            end
        end;
        (_rneymk9m4wxbk[31])["setMode"] = function(_r8mem7bky2k4j)
            local _rgjnqzst3v8de = "off";
            if ((type)(_r8mem7bky2k4j) == "string") then
                local _rwjurc6ptfgtf = ((string)["lower"])(_r8mem7bky2k4j);
                for _rms55f8he4isg, _rywgwb5u2w6wi in (ipairs)(_rq25g67c9s1z9[1]) do
                    if (_rywgwb5u2w6wi == _rwjurc6ptfgtf) then
                        _rgjnqzst3v8de = _rwjurc6ptfgtf;
                        break
                    end
                end
            end;
            (_rneymk9m4wxbk[31])["mode"] = _rgjnqzst3v8de;
            (_rq25g67c9s1z9[4])["iconMode"] = _rgjnqzst3v8de;
            (_rq25g67c9s1z9[4])["mode"] = "off";
            (_rq25g67c9s1z9[4])["suspend"] = true;
            (_rylxhztgg3csa[5])["UNREVENGED_DEVICE_MODE"] = _rgjnqzst3v8de;
            (pcall)(_rq25g67c9s1z9[23]);
            (pcall)(_rq25g67c9s1z9[22], _rgjnqzst3v8de);
            if (_rgjnqzst3v8de == "off") then
                (_rylxhztgg3csa[5])["UNREVENGED_DEVICE_STATUS"] = "icon spoof off (controls untouched)"
            else
                local _r3j6a89be7xo = (tostring)(
                    ((_rq25g67c9s1z9[7])[_rgjnqzst3v8de] or _rgjnqzst3v8de)
                );
                (_rylxhztgg3csa[5])["UNREVENGED_DEVICE_STATUS"] = ("icon only: " .. (_rgjnqzst3v8de .. (" (" .. (_r3j6a89be7xo .. ") [controls untouched]"))))
            end;
            return _rgjnqzst3v8de
        end;
        (pcall)(_rq25g67c9s1z9[23])
    end;
    (_rylxhztgg3csa[5])["UNREVENGED_UI_TOKEN"] = ((((_rylxhztgg3csa[5])["UNREVENGED_UI_TOKEN"] or (5815 + -5815))) + (21346 - 21345));
    (_rylxhztgg3csa[5])["UNREVENGED_EXTRAS"] = _rneymk9m4wxbk[31];
    (_rylxhztgg3csa[5])["UNREVENGED_DEVICE_SET"] = (_rneymk9m4wxbk[31])["setMode"];
    _rneymk9m4wxbk[32] = function(_r95cj97dt0pj0)
        if (not _r95cj97dt0pj0) then
            return
        end;
        for _rjz005sht7m6x, _r8m4809m25snc in (ipairs)((_r95cj97dt0pj0):GetChildren()) do
            if (_r8m4809m25snc):IsA("ScreenGui") then
                local _r6l1t14htfi6m = ((((_r8m4809m25snc == (_rylxhztgg3csa[5])["UNREVENGED_UI_GUI"]) or ((_r8m4809m25snc)["Name"] == "Vergil")) or ((_r8m4809m25snc)["Name"] == "cc hub")) or ((_r8m4809m25snc):GetAttribute(
                    "cc hub"
                ) == true));
                if (not _r6l1t14htfi6m) then
                    local _rgzwula9bdwgw, _r28dnp19gc84o = (pcall)(
                        function()
                            return ((_r8m4809m25snc):FindFirstChild("cc hub", true) ~= nil)
                        end
                    );
                    _r6l1t14htfi6m = (_rgzwula9bdwgw and _r28dnp19gc84o)
                end;
                if _r6l1t14htfi6m then
                    (pcall)(
                        function()
                            (_r8m4809m25snc):Destroy()
                        end
                    )
                end
            end
        end
    end;
    (pcall)(
        function()
            if (_rylxhztgg3csa[5])["UNREVENGED_UI_GUI"] then
                ((_rylxhztgg3csa[5])["UNREVENGED_UI_GUI"]):Destroy()
            end
        end
    );
    (pcall)(
        function()
            (_rneymk9m4wxbk[32])((game):GetService("CoreGui"))
        end
    );
    (pcall)(
        function()
            (_rneymk9m4wxbk[32])((_rneymk9m4wxbk[11]):FindFirstChildOfClass("PlayerGui"))
        end
    );
    (pcall)(
        function()
            (_rneymk9m4wxbk[32])((((gethui and (gethui)())) or nil))
        end
    );
    (pcall)(
        function()
            local _rpb2neo6q8950 = (game):FindFirstChildOfClass("HiddenUI");
            if _rpb2neo6q8950 then
                (_rneymk9m4wxbk[32])(_rpb2neo6q8950)
            end
        end
    );
    _rneymk9m4wxbk[33] = "UNREVENGED_CursorFree";
    _rneymk9m4wxbk[35] = false;
    _rneymk9m4wxbk[36] = false;
    _rneymk9m4wxbk[37] = function()
        if (_rneymk9m4wxbk[34] ~= nil) then
            (pcall)(
                function()
                    (_rneymk9m4wxbk[9])["MouseIconEnabled"] = _rneymk9m4wxbk[34]
                end
            )
        end
    end;
    (_rneymk9m4wxbk[1])["baseExit"] = (_rneymk9m4wxbk[3])["Exit"];
    (_rneymk9m4wxbk[3])["Exit"] = function(_rf5bdq9t985l)
        if ((type)(_rneymk9m4wxbk[29]) == "function") then
            (pcall)(_rneymk9m4wxbk[29])
        end;
        (_rylxhztgg3csa[5])["UNREVENGED_UI_TOKEN"] = ((((_rylxhztgg3csa[5])["UNREVENGED_UI_TOKEN"] or (9200 - 9200))) + (45235 + -45234));
        (pcall)(
            function()
                if _rneymk9m4wxbk[35] then
                    (_rneymk9m4wxbk[10]):UnbindFromRenderStep(_rneymk9m4wxbk[33]);
                    _rneymk9m4wxbk[35] = false
                end
            end
        );
        (_rneymk9m4wxbk[37])();
        return ((_rneymk9m4wxbk[1])["baseExit"])(_rf5bdq9t985l)
    end;
    (_rneymk9m4wxbk[1])["UI_TOKEN"] = (_rylxhztgg3csa[5])["UNREVENGED_UI_TOKEN"];
    _rneymk9m4wxbk[38] = function()
        return (((_rylxhztgg3csa[5])["UNREVENGED_UI_TOKEN"] == (_rneymk9m4wxbk[1])["UI_TOKEN"]) and (not (_rneymk9m4wxbk[3])["Unloaded"]))
    end;
    (_rneymk9m4wxbk[1])["setMode"] = function(_rcq6xo8ojdmtl)
        local _r1nqsy6k1jtc5 = (_rylxhztgg3csa[5])["UNREVENGED_SET_MODE"];
        if ((type)(_r1nqsy6k1jtc5) ~= "function") then
            return false, "game not ready"
        end;
        local _r99d7d0j9j0wr, _rrcauzsrbset = (pcall)(_r1nqsy6k1jtc5, _rcq6xo8ojdmtl);
        return _r99d7d0j9j0wr, _rrcauzsrbset
    end;
    _rneymk9m4wxbk[39] = function()
        local _rgykhhi4bzrtb = (_rylxhztgg3csa[5])["UNREVENGED_GET_MODE"];
        if ((type)(_rgykhhi4bzrtb) ~= "function") then
            return nil, nil, "game not ready"
        end;
        local _r5t835ohcoptb, _rt3j8wr9zbu0r, _r2fx8g8jko9af = (pcall)(_rgykhhi4bzrtb);
        if (not _r5t835ohcoptb) then
            return nil, nil, (tostring)(_rt3j8wr9zbu0r)
        end;
        return (_rt3j8wr9zbu0r or "Normal"), ((_r2fx8g8jko9af or _rt3j8wr9zbu0r) or "Normal")
    end;
    _rneymk9m4wxbk[40] = function()
        return (((type)((_rylxhztgg3csa[5])["UNREVENGED_SET_MODE"]) == "function") and ((type)(
            (_rylxhztgg3csa[5])["UNREVENGED_GET_MODE"]
        ) == "function"))
    end;
    (_rneymk9m4wxbk[1])["Remotes"] = (_rneymk9m4wxbk[5]):FindFirstChild("Remotes");
    (pcall)(
        function()
            local _r5ckjvjrz44pi = (require)(
                ((_rneymk9m4wxbk[5]):WaitForChild("Modules")):WaitForChild("ItemLibrary")
            );
            _rneymk9m4wxbk[41] = (_r5ckjvjrz44pi)["Items"];
            _rneymk9m4wxbk[42] = (_r5ckjvjrz44pi)["SlotToClass"]
        end
    );
    _rneymk9m4wxbk[41] = (_rneymk9m4wxbk[41] or {});
    _rneymk9m4wxbk[42] = (_rneymk9m4wxbk[42] or {});
    _rneymk9m4wxbk[43] = function(_rx985ty39l3bj)
        return (((string)["gsub"])(((string)["lower"])((tostring)(_rx985ty39l3bj)), "[^%w]", ""))
    end;
    do
        local _rcm1yd3d7bnhm = {{}, {}};
        _rneymk9m4wxbk[44] = _rcm1yd3d7bnhm[1];
        _rneymk9m4wxbk[45] = _rcm1yd3d7bnhm[2]
    end;
    for _ruoascr29m4hh, _rt6nmzk2kf504 in (pairs)(_rneymk9m4wxbk[41]) do
        if (((type)(_rt6nmzk2kf504) == "table") and ((type)((_rt6nmzk2kf504)["Class"]) == "string")) then
            (_rneymk9m4wxbk[44])[(_rt6nmzk2kf504)["Class"]] = ((_rneymk9m4wxbk[44])[(_rt6nmzk2kf504)["Class"]] or {
            });
            ((table)["insert"])(
                (_rneymk9m4wxbk[44])[(_rt6nmzk2kf504)["Class"]],
                {["name"] = _ruoascr29m4hh, ["norm"] = (_rneymk9m4wxbk[43])(_ruoascr29m4hh)}
            )
        end
    end;
    _rneymk9m4wxbk[46] = function(_rp1ycuj2if5sw)
        local _r7i735beu4jh = (_rneymk9m4wxbk[42])[_rp1ycuj2if5sw];
        if ((type)(_r7i735beu4jh) == "table") then
            return (_r7i735beu4jh)["Name"]
        end;
        if ((type)(_r7i735beu4jh) == "string") then
            return _r7i735beu4jh
        end;
        return nil
    end;
    for _rx69nucsyf49k = (24400 + -24399), (41752 - 41748) do
        local _ryuytv0k9yhvk = {};
        _ryuytv0k9yhvk[1] = (_rneymk9m4wxbk[46])(_rx69nucsyf49k);
        (_rneymk9m4wxbk[45])[_rx69nucsyf49k] = {};
        for _r8eyccrz6jhe7, _r5i7jk0trng2j in (ipairs)(
            ((_rneymk9m4wxbk[44])[_ryuytv0k9yhvk[1]] or {})
        ) do
            ((table)["insert"])((_rneymk9m4wxbk[45])[_rx69nucsyf49k], (_r5i7jk0trng2j)["name"])
        end;
        ((table)["sort"])((_rneymk9m4wxbk[45])[_rx69nucsyf49k])
    end;
    _rneymk9m4wxbk[47] = function(_r86j4yn6amv5c, _rkhww5922q012)
        if (((type)(_r86j4yn6amv5c) ~= "string") or (_r86j4yn6amv5c == "")) then
            return nil
        end;
        local _re3j42f55vfz = (_rneymk9m4wxbk[43])(_r86j4yn6amv5c);
        if (_re3j42f55vfz == "") then
            return nil
        end;
        local _r665ttzmpgrmm = (_rneymk9m4wxbk[44])[_rkhww5922q012];
        if (not _r665ttzmpgrmm) then
            return nil
        end;
        for _rxi2xuyim3mzb, _rz4i2gsosl196 in (ipairs)(_r665ttzmpgrmm) do
            if ((_rz4i2gsosl196)["norm"] == _re3j42f55vfz) then
                return (_rz4i2gsosl196)["name"]
            end
        end;
        local _rauot8tkliig, _ralytq556uamx;
        for _ruybzsva2iggq, _r9b51qkay08h3 in (ipairs)(_r665ttzmpgrmm) do
            local _ro2x8hblacei = ((((string)["sub"])(
                (_r9b51qkay08h3)["norm"], (13515 + -13514), (#_re3j42f55vfz)
            ) == _re3j42f55vfz) or (((string)["sub"])(
                _re3j42f55vfz, (43484 - 43483), (#(_r9b51qkay08h3)["norm"])
            ) == (_r9b51qkay08h3)["norm"]));
            if (_ro2x8hblacei and (((not _ralytq556uamx) or ((#(_r9b51qkay08h3)["norm"]) < _ralytq556uamx)))) then
                _rauot8tkliig, _ralytq556uamx = (_r9b51qkay08h3)["name"], (#(_r9b51qkay08h3)["norm"])
            end
        end;
        if _rauot8tkliig then
            return _rauot8tkliig
        end;
        for _rbiel9tiy8ttp, _r6bb1xkwd687q in (ipairs)(_r665ttzmpgrmm) do
            local _rgajw2t1imse = ((((string)["find"])(
                (_r6bb1xkwd687q)["norm"], _re3j42f55vfz, (34108 + -34107), true
            ) ~= nil) or (((string)["find"])(
                _re3j42f55vfz, (_r6bb1xkwd687q)["norm"], (46643 + -46642), true
            ) ~= nil));
            if (_rgajw2t1imse and (((not _ralytq556uamx) or ((#(_r6bb1xkwd687q)["norm"]) < _ralytq556uamx)))) then
                _rauot8tkliig, _ralytq556uamx = (_r6bb1xkwd687q)["name"], (#(_r6bb1xkwd687q)["norm"])
            end
        end;
        return _rauot8tkliig
    end;
    (_rneymk9m4wxbk[1])["defaultForClass"] = function(_r7e7d6g4aihyq)
        for _rq43b4vv24cgm, _rnrhn6gp9k0dz in (ipairs)(((_rneymk9m4wxbk[44])[_r7e7d6g4aihyq] or {})) do
            return (_rnrhn6gp9k0dz)["name"]
        end;
        return nil
    end;
    _rneymk9m4wxbk[49] = true;
    (_rneymk9m4wxbk[1])["SMART_TIERS"] = {
        [(375 + -374)] = {
            "Permafrost", "Assault Rifle", "Sniper", "Burst Rifle", "Wildcat", "Energy Rifle",
            "Crossbow", "Shotgun", "Paintball Gun", "Minigun", "Gunblade", "Grenade Launcher",
            "Distortion", "Flamethrower", "Bow", "RPG"
        },
        [(60341 - 60339)] = {
            "Exogun", "Uzi", "Revolver", "Spray", "Daggers", "Energy Pistols", "Handgun", "Shorty",
            "Slingshot", "Flare Gun", "Warper"
        },
        [(37822 - 37819)] = {
            "Katana", "Scythe", "Knife", "Riot Shield", "Spear", "Chainsaw", "Trowel", "Battle Axe",
            "Maul", "Fists"
        },
        [(14025 + -14021)] = {
            "Molotov", "Grenade", "Flashbang", "Freeze Ray", "Medkit", "Holodome", "Satchel",
            "Subspace Tripmine", "Grappler", "Smoke Grenade", "Jump Pad", "War Horn", "Warpstone"
        }
    };
    (_rneymk9m4wxbk[1])["SMART_STARTERS"] = {"Assault Rifle", "Handgun", "Fists", "Grenade"};
    (_rneymk9m4wxbk[1])["smartOwnedSet"] = function()
        local _rvaquuoz452xt, _rhe3jt1su6f2w = {}, false;
        local function _ry8lyi6nwksvv(_rkhae7efryift)
            if ((type)(_rkhae7efryift) ~= "table") then
                return
            end;
            for _rly22i0wgwlas, _r1ktoameezu2 in (pairs)(_rkhae7efryift) do
                if ((type)(_r1ktoameezu2) == "table") then
                    local _rfp3bcopywwcx = (((_r1ktoameezu2)["Name"] or (_r1ktoameezu2)["WeaponName"]) or (_r1ktoameezu2)["ItemName"]);
                    if (((type)(_rfp3bcopywwcx) == "string") and (_rfp3bcopywwcx ~= "")) then
                        (_rvaquuoz452xt)[(_rneymk9m4wxbk[43])(_rfp3bcopywwcx)] = true;
                        _rhe3jt1su6f2w = true
                    end
                elseif (((type)(_r1ktoameezu2) == "string") and (_r1ktoameezu2 ~= "")) then
                    if ((type)(_rly22i0wgwlas) == "number") then
                        (_rvaquuoz452xt)[(_rneymk9m4wxbk[43])(_r1ktoameezu2)] = true;
                        _rhe3jt1su6f2w = true
                    else
                        (_rvaquuoz452xt)[(_rneymk9m4wxbk[43])(_rly22i0wgwlas)] = true;
                        _rhe3jt1su6f2w = true
                    end
                elseif ((_r1ktoameezu2 == true) and ((type)(_rly22i0wgwlas) == "string")) then
                    (_rvaquuoz452xt)[(_rneymk9m4wxbk[43])(_rly22i0wgwlas)] = true;
                    _rhe3jt1su6f2w = true
                end
            end
        end;
        (pcall)(
            function()
                if _rylxhztgg3csa[19] then
                    local _rh8hl562mba7l = (_rylxhztgg3csa[19])["CurrentData"];
                    if _rh8hl562mba7l then
                        (pcall)(
                            function()
                                (_ry8lyi6nwksvv)((_rh8hl562mba7l):Get("WeaponInventory"))
                            end
                        );
                        (pcall)(
                            function()
                                (_ry8lyi6nwksvv)(
                                    ((_rh8hl562mba7l)["Data"] and ((_rh8hl562mba7l)["Data"])["WeaponInventory"])
                                )
                            end
                        )
                    end;
                    (pcall)(
                        function()
                            (_ry8lyi6nwksvv)((_rylxhztgg3csa[19]):Get("WeaponInventory"))
                        end
                    )
                end
            end
        );
        if (not _rhe3jt1su6f2w) then
            return nil
        end;
        for _rpugdc0ug9ifc, _ryr6709m1aj37 in (ipairs)((_rneymk9m4wxbk[1])["SMART_STARTERS"]) do
            (_rvaquuoz452xt)[(_rneymk9m4wxbk[43])(_ryr6709m1aj37)] = true
        end;
        return _rvaquuoz452xt
    end;
    (_rneymk9m4wxbk[1])["smartPick"] = function(_r8rckwcy0fpd0)
        local _rwjfvczcgw231 = (_rneymk9m4wxbk[46])(_r8rckwcy0fpd0);
        local _rwem26hjytvlj = ((_rneymk9m4wxbk[1])["SMART_TIERS"])[_r8rckwcy0fpd0];
        if (not ((_rwjfvczcgw231 and _rwem26hjytvlj))) then
            return nil
        end;
        local _rdr7298xpn62s = ((_rneymk9m4wxbk[1])["smartOwnedSet"])();
        if (not _rdr7298xpn62s) then
            return nil
        end;
        local _rftc8qznispci = {};
        if _rneymk9m4wxbk[48] then
            local _rx9eqpv2xa36b, _rh3p4a412lhzd = (pcall)(_rneymk9m4wxbk[48]);
            if (_rx9eqpv2xa36b and ((type)(_rh3p4a412lhzd) == "table")) then
                for _rut8jftf2f1dj, _rrm9anrgcq3z4 in (pairs)(_rh3p4a412lhzd) do
                    if _rrm9anrgcq3z4 then
                        (_rftc8qznispci)[_rut8jftf2f1dj] = true
                    end
                end
            end
        end;
        local _rqeojrtb65c8l;
        for _r7xaud7uhruus, _rcs50bs5gl0ho in (ipairs)(_rwem26hjytvlj) do
            local _rlxso9tcovjkf = (_rneymk9m4wxbk[47])(_rcs50bs5gl0ho, _rwjfvczcgw231);
            if (_rlxso9tcovjkf and (_rdr7298xpn62s)[(_rneymk9m4wxbk[43])(_rlxso9tcovjkf)]) then
                if ((not (_rftc8qznispci)[(_rneymk9m4wxbk[43])(_rlxso9tcovjkf)]) and (not (_rftc8qznispci)[(_rneymk9m4wxbk[43])(
                    _rcs50bs5gl0ho
                )])) then
                    return _rlxso9tcovjkf
                end;
                _rqeojrtb65c8l = (_rqeojrtb65c8l or _rlxso9tcovjkf)
            end
        end;
        return _rqeojrtb65c8l
    end;
    (_rneymk9m4wxbk[1])["RAGE_TIERS"] = {
        [(7600 - 7599)] = {
            "Shotgun", "Wildcat", "Sniper", "Permafrost", "Assault Rifle", "Burst Rifle",
            "Energy Rifle", "Crossbow", "Minigun", "Paintball Gun", "Grenade Launcher",
            "Distortion", "Flamethrower", "Bow", "RPG"
        },
        [(6514 + -6512)] = {
            "Shorty", "Revolver", "Exogun", "Uzi", "Spray", "Energy Pistols", "Handgun", "Daggers",
            "Slingshot", "Flare Gun", "Warper"
        },
        [(26900 + -26897)] = {
            "Knife", "Maul", "Trowel", "Chainsaw", "Fists", "Katana", "Scythe", "Spear",
            "Battle Axe", "Daggers", "Riot Shield"
        },
        [(10474 + -10470)] = {
            "Medkit", "Grenade", "Molotov", "Flashbang", "Freeze Ray", "Holodome", "Satchel",
            "Subspace Tripmine", "Grappler", "Smoke Grenade", "Jump Pad", "War Horn", "Warpstone"
        }
    };
    (_rneymk9m4wxbk[1])["ragePick"] = function(_rwpa90yu7gumm)
        local _r90yqrxqj90qo = (_rneymk9m4wxbk[46])(_rwpa90yu7gumm);
        local _rv76oycb4ahdj = ((_rneymk9m4wxbk[1])["RAGE_TIERS"])[_rwpa90yu7gumm];
        if (not ((_r90yqrxqj90qo and _rv76oycb4ahdj))) then
            return nil
        end;
        local _rkb07jd6cpx8d = ((_rneymk9m4wxbk[1])["smartOwnedSet"])();
        if (not _rkb07jd6cpx8d) then
            return nil
        end;
        local _raxlbasrnfzls = {};
        if _rneymk9m4wxbk[48] then
            local _r5k7vvupmehe5, _rj8u11tcvqp5u = (pcall)(_rneymk9m4wxbk[48]);
            if (_r5k7vvupmehe5 and ((type)(_rj8u11tcvqp5u) == "table")) then
                for _r9kdattsyhdlo, _raw8j1veml4zx in (pairs)(_rj8u11tcvqp5u) do
                    if _raw8j1veml4zx then
                        (_raxlbasrnfzls)[_r9kdattsyhdlo] = true
                    end
                end
            end
        end;
        for _rma0scnviamb7, _rdp9jsodfex8t in (ipairs)(_rv76oycb4ahdj) do
            local _r4p4awa5h1gzo = (_rneymk9m4wxbk[47])(_rdp9jsodfex8t, _r90yqrxqj90qo);
            if (((_r4p4awa5h1gzo and (_rkb07jd6cpx8d)[(_rneymk9m4wxbk[43])(_r4p4awa5h1gzo)]) and (not (_raxlbasrnfzls)[(_rneymk9m4wxbk[43])(
                _r4p4awa5h1gzo
            )])) and (not (_raxlbasrnfzls)[(_rneymk9m4wxbk[43])(_rdp9jsodfex8t)])) then
                return _r4p4awa5h1gzo
            end
        end;
        return nil
    end;
    (_rneymk9m4wxbk[1])["SNIPER_TIERS"] = {
        [(36816 - 36815)] = {
            "Sniper", "Assault Rifle", "Permafrost", "Wildcat", "Burst Rifle", "Energy Rifle",
            "Shotgun", "Crossbow", "Minigun", "Paintball Gun", "Grenade Launcher", "Distortion",
            "Flamethrower", "Bow", "RPG"
        },
        [(56515 - 56513)] = {
            "Revolver", "Handgun", "Shorty", "Exogun", "Uzi", "Spray", "Energy Pistols", "Daggers",
            "Slingshot", "Flare Gun", "Warper"
        },
        [(27754 - 27751)] = {
            "Knife", "Fists", "Maul", "Trowel", "Chainsaw", "Katana", "Scythe", "Spear",
            "Battle Axe", "Riot Shield"
        },
        [(52942 - 52938)] = {
            "Grenade", "Medkit", "Flashbang", "Molotov", "Smoke Grenade", "Freeze Ray", "Holodome",
            "Satchel", "Subspace Tripmine", "Grappler", "Jump Pad", "War Horn", "Warpstone"
        }
    };
    (_rneymk9m4wxbk[1])["sniperPick"] = function(_r6gg7ku2sffqv)
        local _rrtexww6q0cve = (_rneymk9m4wxbk[46])(_r6gg7ku2sffqv);
        local _ryhkxyg26zpf5 = ((_rneymk9m4wxbk[1])["SNIPER_TIERS"])[_r6gg7ku2sffqv];
        if (not ((_rrtexww6q0cve and _ryhkxyg26zpf5))) then
            return nil
        end;
        local _rajpryc5hv0lo = ((_rneymk9m4wxbk[1])["smartOwnedSet"])();
        if (not _rajpryc5hv0lo) then
            return nil
        end;
        local _rvz9kiegevmlp = {};
        if _rneymk9m4wxbk[48] then
            local _ruawimh7bwusi, _rz3of1ceiq3hj = (pcall)(_rneymk9m4wxbk[48]);
            if (_ruawimh7bwusi and ((type)(_rz3of1ceiq3hj) == "table")) then
                for _rq2skoikf1tx0, _rv8ysdqyhhtzx in (pairs)(_rz3of1ceiq3hj) do
                    if _rv8ysdqyhhtzx then
                        (_rvz9kiegevmlp)[_rq2skoikf1tx0] = true
                    end
                end
            end
        end;
        for _rgxfje0vsq44d, _rp0yb3yp6tini in (ipairs)(_ryhkxyg26zpf5) do
            local _rgo5p70vzg7t1 = (_rneymk9m4wxbk[47])(_rp0yb3yp6tini, _rrtexww6q0cve);
            if (((_rgo5p70vzg7t1 and (_rajpryc5hv0lo)[(_rneymk9m4wxbk[43])(_rgo5p70vzg7t1)]) and (not (_rvz9kiegevmlp)[(_rneymk9m4wxbk[43])(
                _rgo5p70vzg7t1
            )])) and (not (_rvz9kiegevmlp)[(_rneymk9m4wxbk[43])(_rp0yb3yp6tini)])) then
                return _rgo5p70vzg7t1
            end
        end;
        return nil
    end;
    (_rneymk9m4wxbk[1])["defaults"] = {"assault rifle", "spray", "spear", "grenade"};
    _rneymk9m4wxbk[50] = {};
    for _rjkd15mgc8paf = (589 + -588), (45483 - 45479) do
        local _rielv3n939fwm = {};
        _rielv3n939fwm[1] = (_rneymk9m4wxbk[46])(_rjkd15mgc8paf);
        (_rneymk9m4wxbk[50])[_rjkd15mgc8paf] = ((_rneymk9m4wxbk[47])(
            ((_rneymk9m4wxbk[1])["defaults"])[_rjkd15mgc8paf], _rielv3n939fwm[1]
        ) or ((_rneymk9m4wxbk[1])["defaultForClass"])(_rielv3n939fwm[1]))
    end;
    (_rneymk9m4wxbk[1])["findRemote"] = function(...)
        local _r44lgypqxr9w2 = (_rneymk9m4wxbk[1])["Remotes"];
        for _r8qpw1m8rj7z3, _rkglsamk8swyh in (ipairs)({...}) do
            _r44lgypqxr9w2 = (_r44lgypqxr9w2 and (_r44lgypqxr9w2):FindFirstChild(_rkglsamk8swyh))
        end;
        return _r44lgypqxr9w2
    end;
    (_rneymk9m4wxbk[1])["pickWeapons"] = ((_rneymk9m4wxbk[1])["findRemote"])(
        "Replication", "Fighter", "PickWeapons"
    );
    _rneymk9m4wxbk[51] = ((_rneymk9m4wxbk[1])["findRemote"])("Duels", "PickWeaponsAheadOfTime");
    (pcall)(
        function()
            _rneymk9m4wxbk[52] = (require)(
                (((_rneymk9m4wxbk[11])["PlayerScripts"])["Controllers"])["DuelController"]
            )
        end
    );
    (pcall)(
        function()
            _rneymk9m4wxbk[53] = (require)(
                (((_rneymk9m4wxbk[11])["PlayerScripts"])["Controllers"])["FighterController"]
            )
        end
    );
    (pcall)(
        function()
            _rneymk9m4wxbk[54] = (require)(
                (((_rneymk9m4wxbk[11])["PlayerScripts"])["Controllers"])["MatchmakingController"]
            )
        end
    );
    _rneymk9m4wxbk[55] = function()
        local _rf0voawt1fb0g = (_rneymk9m4wxbk[53] and (_rneymk9m4wxbk[53])["LocalFighter"]);
        return ((((type)(_rf0voawt1fb0g) == "table") and (_rf0voawt1fb0g)["Data"]) or nil)
    end;
    (_rneymk9m4wxbk[1])["canPickNow"] = function()
        local _rpwlyeax0j7ah = (_rneymk9m4wxbk[55])();
        if (((type)(_rpwlyeax0j7ah) == "table") and ((_rpwlyeax0j7ah)["CanPickWeapons"] == false)) then
            return false
        end;
        return true
    end;
    (_rneymk9m4wxbk[1])["serverLoadout"] = function()
        local _rynygoqcqgpny = (_rneymk9m4wxbk[55])();
        local _r51h6x89wk43p = ((((type)(_rynygoqcqgpny) == "table") and (_rynygoqcqgpny)["LastPickedWeapons"]) or nil);
        if ((type)(_r51h6x89wk43p) ~= "table") then
            return nil
        end;
        local _r36usg0hgj9iv = {};
        for _r3um2t01prklr = (25951 - 25950), (7599 - 7595) do
            (_r36usg0hgj9iv)[_r3um2t01prklr] = (tostring)(((_r51h6x89wk43p)[_r3um2t01prklr] or ""))
        end;
        return ((table)["concat"])(_r36usg0hgj9iv, "|")
    end;
    do
        local _rpbc81jjzboie = {"Normal", "Normal"};
        _rneymk9m4wxbk[59] = _rpbc81jjzboie[1];
        _rneymk9m4wxbk[60] = _rpbc81jjzboie[2]
    end;
    _rneymk9m4wxbk[61] = (_rneymk9m4wxbk[28])("style");
    if ((type)(_rneymk9m4wxbk[61]) == "string") then
        _rneymk9m4wxbk[59], _rneymk9m4wxbk[60] = _rneymk9m4wxbk[61], _rneymk9m4wxbk[61]
    end;
    do
        local _rjxqeedqsjb6l = {};
        do
            local _r8n8ptxrq726c = {(_rneymk9m4wxbk[39])()};
            _rjxqeedqsjb6l[1] = _r8n8ptxrq726c[1];
            _rjxqeedqsjb6l[2] = _r8n8ptxrq726c[2]
        end;
        if (_rjxqeedqsjb6l[1] and ((type)(_rneymk9m4wxbk[61]) ~= "string")) then
            _rneymk9m4wxbk[59], _rneymk9m4wxbk[60] = _rjxqeedqsjb6l[1], _rjxqeedqsjb6l[2]
        end
    end;
    if ((type)(_rneymk9m4wxbk[61]) == "string") then
        _rneymk9m4wxbk[62] = _rneymk9m4wxbk[61]
    end;
    _rneymk9m4wxbk[63] = (_rneymk9m4wxbk[3]):Window(
        {
            ["Name"] = "cc hub", ["Rank"] = "user",
            ["Size"] = ((UDim2)["fromOffset"])((30821 - 30211), (7810 + -7190))
        }
    );
    (_rylxhztgg3csa[5])["UNREVENGED_UI_GUI"] = (_rneymk9m4wxbk[3])["Holder"];
    (_rylxhztgg3csa[5])["UNREVENGED_UI_LIBRARY"] = _rneymk9m4wxbk[3];
    (_rylxhztgg3csa[5])["UNREVENGED_UI_WINDOW"] = _rneymk9m4wxbk[63];
    _rneymk9m4wxbk[34] = (_rneymk9m4wxbk[9])["MouseIconEnabled"];
    _rneymk9m4wxbk[64] = false;
    _rneymk9m4wxbk[65] = function()
        if _rneymk9m4wxbk[64] then
            return
        end;
        _rneymk9m4wxbk[64] = true;
        (pcall)(
            function()
                if ((_rneymk9m4wxbk[9])["MouseBehavior"] ~= ((Enum)["MouseBehavior"])["Default"]) then
                    (_rneymk9m4wxbk[9])["MouseBehavior"] = ((Enum)["MouseBehavior"])["Default"]
                end;
                if (not (_rneymk9m4wxbk[9])["MouseIconEnabled"]) then
                    (_rneymk9m4wxbk[9])["MouseIconEnabled"] = true
                end
            end
        );
        _rneymk9m4wxbk[64] = false
    end;
    (_rneymk9m4wxbk[1])["mouseShouldBeFree"] = function()
        return ((_rneymk9m4wxbk[38])() and ((_rneymk9m4wxbk[63])["IsOpen"] == true))
    end;
    (pcall)(
        function()
            ((_rneymk9m4wxbk[9]):GetPropertyChangedSignal("MouseBehavior")):Connect(
                function()
                    if ((_rneymk9m4wxbk[1])["mouseShouldBeFree"])() then
                        (_rneymk9m4wxbk[65])()
                    end
                end
            );
            ((_rneymk9m4wxbk[9]):GetPropertyChangedSignal("MouseIconEnabled")):Connect(
                function()
                    if ((_rneymk9m4wxbk[1])["mouseShouldBeFree"])() then
                        (_rneymk9m4wxbk[65])()
                    end
                end
            )
        end
    );
    (_rneymk9m4wxbk[1])["baseSetOpen"] = (_rneymk9m4wxbk[63])["SetOpen"];
    (_rneymk9m4wxbk[63])["SetOpen"] = function(_rlz4a89jz8kmi, _rrd86j6qp6ytq)
        _rrd86j6qp6ytq = ((_rrd86j6qp6ytq and true) or false);
        if (_rrd86j6qp6ytq == (_rneymk9m4wxbk[63])["IsOpen"]) then
            return
        end;
        if _rrd86j6qp6ytq then
            _rneymk9m4wxbk[34] = (_rneymk9m4wxbk[9])["MouseIconEnabled"]
        end;
        local _r9yjks11gr61j = ((_rneymk9m4wxbk[1])["baseSetOpen"])(_rlz4a89jz8kmi, _rrd86j6qp6ytq);
        if _rrd86j6qp6ytq then
            (_rneymk9m4wxbk[65])()
        else
            (_rneymk9m4wxbk[37])()
        end;
        return _r9yjks11gr61j
    end;
    (_rneymk9m4wxbk[65])();
    (pcall)(
        function()
            (_rneymk9m4wxbk[10]):UnbindFromRenderStep(_rneymk9m4wxbk[33])
        end
    );
    (_rneymk9m4wxbk[10]):BindToRenderStep(
        _rneymk9m4wxbk[33], (((Enum)["RenderPriority"])["Last"])["Value"],
        function()
            if (not (_rneymk9m4wxbk[38])()) then
                if _rneymk9m4wxbk[36] then
                    _rneymk9m4wxbk[36] = false;
                    (_rneymk9m4wxbk[37])()
                end;
                return
            end;
            local _r3efh2ot5qn8 = (_rneymk9m4wxbk[63])["IsOpen"];
            if _r3efh2ot5qn8 then
                (_rneymk9m4wxbk[65])()
            elseif _rneymk9m4wxbk[36] then
                (_rneymk9m4wxbk[37])()
            end;
            _rneymk9m4wxbk[36] = _r3efh2ot5qn8
        end
    );
    _rneymk9m4wxbk[35] = true;
    (_rneymk9m4wxbk[63]):Watermark(
        {["Name"] = "cc hub", ["SubName"] = "cc hub"}
    );
    (_rneymk9m4wxbk[63]):KeybindList({["Name"] = "cc hub"});
    _rneymk9m4wxbk[66] = (_rneymk9m4wxbk[63]):Page({["Name"] = "game"});
    (_rneymk9m4wxbk[1])["loadoutPage"] = (_rneymk9m4wxbk[63]):Page({["Name"] = "loadout"});
    (_rneymk9m4wxbk[1])["queuePage"] = (_rneymk9m4wxbk[63]):Page({["Name"] = "queue"});
    _rneymk9m4wxbk[67] = (_rneymk9m4wxbk[63]):Page({["Name"] = "picker"});
    (_rneymk9m4wxbk[1])["controlSec"] = (_rneymk9m4wxbk[66]):Section(
        {["Name"] = "control", ["Side"] = (31117 - 31116)}
    );
    (_rneymk9m4wxbk[1])["guideSec"] = (_rneymk9m4wxbk[66]):Section(
        {["Name"] = "style guide", ["Side"] = (13029 - 13028)}
    );
    _rneymk9m4wxbk[68] = (_rneymk9m4wxbk[66]):Section(
        {["Name"] = "live action feed", ["Side"] = (23835 - 23833)}
    );
    (_rneymk9m4wxbk[1])["STYLES"] = {"Low", "Normal", "Advanced", "Aggressive", "Random"};
    (_rneymk9m4wxbk[1])["STYLE_GUIDE"] = ((_rylxhztgg3csa[5])["UNREVENGED_STYLE_GUIDE"] or ("Low = slower reactions and more mistakes\n" .. ("Normal = standard balanced gameplay\n" .. ("Advanced = faster thinking, stronger aim, stronger pushes\n" .. ("Aggressive = fastest smooth lock, relentless pressure\n" .. "Random = rotates one of the four every 60s")))));
    (_rneymk9m4wxbk[1])["gameDefault"] = (not (_rylxhztgg3csa[5])["UNREVENGED_STOP"]);
    (_rneymk9m4wxbk[1])["savedGameEnabled"] = ((_rneymk9m4wxbk[28])("gameEnabled") or (_rneymk9m4wxbk[28])(
        "aiEnabled"
    ));
    if ((_rneymk9m4wxbk[1])["savedGameEnabled"] ~= nil) then
        (_rneymk9m4wxbk[1])["gameDefault"] = ((_rneymk9m4wxbk[1])["savedGameEnabled"] == true)
    end;
    _rneymk9m4wxbk[69] = ((_rneymk9m4wxbk[1])["controlSec"]):Toggle(
        {
            ["Name"] = "game enabled", ["Flag"] = "cc hub_enabled",
            ["Default"] = (_rneymk9m4wxbk[1])["gameDefault"],
            ["Callback"] = function(_rnlnvj5dnvwbl)
                (_rylxhztgg3csa[5])["UNREVENGED_STOP"] = (not _rnlnvj5dnvwbl);
                if (not (_rneymk9m4wxbk[40])()) then
                    (_rneymk9m4wxbk[3]):Notification(
                        {["Name"] = "game not ready yet", ["Time"] = (42035 + -42033)}
                    )
                end
            end
        }
    );
    _rneymk9m4wxbk[70] = ((_rneymk9m4wxbk[1])["controlSec"]):Dropdown(
        {
            ["Name"] = "play style", ["Flag"] = "cc hub_style",
            ["Items"] = (_rneymk9m4wxbk[1])["STYLES"], ["Default"] = _rneymk9m4wxbk[59],
            ["Callback"] = function(_rctwszzcjqz1y)
                local _rouzxyh61foif, _req5e0u6yfiao = ((_rneymk9m4wxbk[1])["setMode"])(
                    _rctwszzcjqz1y
                );
                if (not _rouzxyh61foif) then
                    (_rneymk9m4wxbk[3]):Notification(
                        {["Name"] = (tostring)((_req5e0u6yfiao or "game not ready")), ["Time"] = (21198 - 21195)}
                    )
                end
            end
        }
    );
    _rneymk9m4wxbk[71] = ((_rneymk9m4wxbk[1])["guideSec"]):Label(
        {["Name"] = ("selected: " .. _rneymk9m4wxbk[59])}
    );
    (((_rneymk9m4wxbk[1])["guideSec"]):Label({["Name"] = "style guide"})):SetText(
        (_rneymk9m4wxbk[1])["STYLE_GUIDE"]
    );
    (_rneymk9m4wxbk[1])["actionLabel"] = (_rneymk9m4wxbk[68]):Label({["Name"] = "DOING: -"});
    (_rneymk9m4wxbk[1])["recentLabel"] = (_rneymk9m4wxbk[68]):Label({["Name"] = "RECENT: -"});
    (_rneymk9m4wxbk[1])["stateLabel"] = (_rneymk9m4wxbk[68]):Label({["Name"] = "STATE: -"});
    _rneymk9m4wxbk[72] = ((_rneymk9m4wxbk[1])["loadoutPage"]):Section(
        {["Name"] = "auto loadout", ["Side"] = (27835 - 27834)}
    );
    (_rneymk9m4wxbk[1])["infoSec"] = ((_rneymk9m4wxbk[1])["loadoutPage"]):Section(
        {["Name"] = "loadout state", ["Side"] = (63426 - 63424)}
    );
    (_rneymk9m4wxbk[1])["slotNames"] = {"primary", "secondary", "melee", "utility"};
    (_rneymk9m4wxbk[1])["savedLoadout"] = (_rneymk9m4wxbk[28])("loadout");
    if ((type)((_rneymk9m4wxbk[1])["savedLoadout"]) == "table") then
        for _r4erc4b4aeav0 = (16378 + -16377), (13501 + -13497) do
            local _rrgzxtc2znb14 = {};
            _rrgzxtc2znb14[1] = ((_rneymk9m4wxbk[1])["savedLoadout"])[_r4erc4b4aeav0];
            if ((type)(_rrgzxtc2znb14[1]) == "string") then
                local _rrj7320l6sdvh = {};
                _rrj7320l6sdvh[1] = (_rneymk9m4wxbk[47])(
                    _rrgzxtc2znb14[1], (_rneymk9m4wxbk[46])(_r4erc4b4aeav0)
                );
                if _rrj7320l6sdvh[1] then
                    (_rneymk9m4wxbk[50])[_r4erc4b4aeav0] = _rrj7320l6sdvh[1]
                end
            end
        end
    end;
    _rneymk9m4wxbk[73] = {};
    for _rui3thkq5q4ry = (28777 - 28776), (6793 + -6789) do
        local _rj1h5vbxz3xsq = {};
        _rj1h5vbxz3xsq[1] = (_rneymk9m4wxbk[46])(_rui3thkq5q4ry);
        _rj1h5vbxz3xsq[2] = (_rneymk9m4wxbk[45])[_rui3thkq5q4ry];
        _rj1h5vbxz3xsq[3] = ((((#_rj1h5vbxz3xsq[2]) > (52931 + -52931)) and _rj1h5vbxz3xsq[2]) or {
            "none"
        });
        (_rneymk9m4wxbk[73])[_rui3thkq5q4ry] = (_rneymk9m4wxbk[72]):Dropdown(
            {
                ["Name"] = ((_rneymk9m4wxbk[1])["slotNames"])[_rui3thkq5q4ry],
                ["Flag"] = ("cc hub_loadout_" .. _rui3thkq5q4ry), ["Items"] = _rj1h5vbxz3xsq[3],
                ["Default"] = ((_rneymk9m4wxbk[50])[_rui3thkq5q4ry] or (_rj1h5vbxz3xsq[3])[(10366 - 10365)]),
                ["Callback"] = function(_r9p66symuw42t)
                    (_rneymk9m4wxbk[50])[_rui3thkq5q4ry] = _r9p66symuw42t
                end
            }
        )
    end;
    _rneymk9m4wxbk[74] = true;
    (_rneymk9m4wxbk[1])["savedAutoLoadout"] = (_rneymk9m4wxbk[28])("autoLoadout");
    if ((_rneymk9m4wxbk[1])["savedAutoLoadout"] ~= nil) then
        _rneymk9m4wxbk[74] = ((_rneymk9m4wxbk[1])["savedAutoLoadout"] == true)
    end;
    _rneymk9m4wxbk[75] = (_rneymk9m4wxbk[72]):Toggle(
        {
            ["Name"] = "auto apply", ["Flag"] = "cc hub_loadout_auto",
            ["Default"] = _rneymk9m4wxbk[74],
            ["Callback"] = function(_rvhaia4ww1r7m)
                _rneymk9m4wxbk[74] = _rvhaia4ww1r7m
            end
        }
    );
    _rneymk9m4wxbk[76] = (_rneymk9m4wxbk[28])("smartWeapons");
    if (_rneymk9m4wxbk[76] ~= nil) then
        _rneymk9m4wxbk[49] = (_rneymk9m4wxbk[76] == true)
    end;
    _rneymk9m4wxbk[77] = (_rneymk9m4wxbk[72]):Toggle(
        {
            ["Name"] = "smart weapons", ["Flag"] = "cc hub_smart_weapons",
            ["Default"] = _rneymk9m4wxbk[49],
            ["Callback"] = function(_rgw241gtlru4l)
                _rneymk9m4wxbk[49] = _rgw241gtlru4l;
                if _rneymk9m4wxbk[56] then
                    ((task)["spawn"])(
                        function()
                            ((task)["wait"])(0.05);
                            if (_rneymk9m4wxbk[38])() then
                                (_rneymk9m4wxbk[56])("manual")
                            end
                        end
                    )
                end
            end
        }
    );
    (_rneymk9m4wxbk[72]):Label(
        {
            ["Name"] = "smart weapons: picks the best unlocked weapon per slot (sniper, permafrost, burst rifle, exogun...) and skips ranked bans. overrides the dropdowns."
        }
    );
    (_rneymk9m4wxbk[72]):Button(
        {
            ["Name"] = "apply loadout",
            ["Callback"] = function()
                (_rneymk9m4wxbk[56])("manual")
            end
        }
    );
    _rneymk9m4wxbk[78] = "loadout: idle";
    _rneymk9m4wxbk[79] = "chosen: -";
    (_rneymk9m4wxbk[1])["loStatus"] = (_rneymk9m4wxbk[72]):Label({["Name"] = _rneymk9m4wxbk[78]});
    (_rneymk9m4wxbk[1])["loSummary"] = ((_rneymk9m4wxbk[1])["infoSec"]):Label(
        {["Name"] = _rneymk9m4wxbk[79]}
    );
    _rneymk9m4wxbk[80] = ((_rneymk9m4wxbk[1])["queuePage"]):Section(
        {["Name"] = "auto queue", ["Side"] = (14423 + -14422)}
    );
    (_rneymk9m4wxbk[1])["queueInfoSec"] = ((_rneymk9m4wxbk[1])["queuePage"]):Section(
        {["Name"] = "queue state", ["Side"] = (23719 + -23717)}
    );
    _rneymk9m4wxbk[81] = {
        "1v1", "2v2", "3v3", "4v4", "5v5", "ranked_1v1", "ranked_2v2", "ranked_3v3", "2v2_beginner"
    };
    _rneymk9m4wxbk[82] = function(_rcihe9xy8slzf)
        if (((type)(_rcihe9xy8slzf) ~= "string") or (_rcihe9xy8slzf == "")) then
            return false
        end;
        for _r37lnh54q9qbk, _rtig4prywk0tg in (ipairs)(_rneymk9m4wxbk[81]) do
            if (_rtig4prywk0tg == _rcihe9xy8slzf) then
                return false
            end
        end;
        ((table)["insert"])(_rneymk9m4wxbk[81], _rcihe9xy8slzf);
        return true
    end;
    (_rneymk9m4wxbk[1])["savedQueueModes"] = (_rneymk9m4wxbk[28])("queueModes");
    if ((type)((_rneymk9m4wxbk[1])["savedQueueModes"]) == "table") then
        for _rqalivsj6z21k, _rceq300m1nona in (ipairs)((_rneymk9m4wxbk[1])["savedQueueModes"]) do
            (_rneymk9m4wxbk[82])(_rceq300m1nona)
        end
    end;
    _rneymk9m4wxbk[83] = (_rneymk9m4wxbk[81])[(33299 - 33298)];
    _rneymk9m4wxbk[84] = (_rneymk9m4wxbk[28])("queueMode");
    if (((type)(_rneymk9m4wxbk[84]) == "string") and (_rneymk9m4wxbk[84] ~= "")) then
        (_rneymk9m4wxbk[82])(_rneymk9m4wxbk[84]);
        _rneymk9m4wxbk[83] = _rneymk9m4wxbk[84]
    end;
    _rneymk9m4wxbk[85] = (_rneymk9m4wxbk[80]):Dropdown(
        {
            ["Name"] = "queue mode", ["Flag"] = "cc hub_queue_mode",
            ["Items"] = _rneymk9m4wxbk[81], ["Default"] = _rneymk9m4wxbk[83],
            ["Callback"] = function(_rs1ai9dxxgtmt)
                _rneymk9m4wxbk[83] = _rs1ai9dxxgtmt
            end
        }
    );
    _rneymk9m4wxbk[86] = false;
    (_rneymk9m4wxbk[1])["savedAutoQueue"] = (_rneymk9m4wxbk[28])("autoQueue");
    if ((_rneymk9m4wxbk[1])["savedAutoQueue"] ~= nil) then
        _rneymk9m4wxbk[86] = ((_rneymk9m4wxbk[1])["savedAutoQueue"] == true)
    end;
    (_rneymk9m4wxbk[1])["autoQueueToggle"] = (_rneymk9m4wxbk[80]):Toggle(
        {
            ["Name"] = "auto queue", ["Flag"] = "cc hub_queue_auto",
            ["Default"] = _rneymk9m4wxbk[86],
            ["Callback"] = function(_roj02645t6l5)
                _rneymk9m4wxbk[86] = _roj02645t6l5
            end
        }
    );
    _rneymk9m4wxbk[87] = (_rneymk9m4wxbk[80]):Textbox(
        {
            ["Name"] = "custom queue name", ["Flag"] = "cc hub_queue_custom",
            ["Placeholder"] = "e.g. 2v2_beginner", ["Finished"] = true
        }
    );
    (_rneymk9m4wxbk[80]):Button(
        {
            ["Name"] = "add custom mode",
            ["Callback"] = function()
                local _r18q9bmsh1drl = (tostring)(((_rneymk9m4wxbk[87])["Value"] or ""));
                _r18q9bmsh1drl = ((_r18q9bmsh1drl):match("^%s*(.-)%s*$") or "");
                if (_r18q9bmsh1drl == "") then
                    (_rneymk9m4wxbk[3]):Notification(
                        {["Name"] = "enter a queue name first", ["Time"] = (7916 - 7914)}
                    );
                    return
                end;
                local _rlotzbcjhey8f = false;
                for _rx6xkvwi22zup, _ro90k2lokma1a in (ipairs)(_rneymk9m4wxbk[81]) do
                    if (_ro90k2lokma1a == _r18q9bmsh1drl) then
                        _rlotzbcjhey8f = true;
                        break
                    end
                end;
                if (not _rlotzbcjhey8f) then
                    ((table)["insert"])(_rneymk9m4wxbk[81], _r18q9bmsh1drl)
                end;
                (_rneymk9m4wxbk[85]):Refresh(_rneymk9m4wxbk[81]);
                (_rneymk9m4wxbk[85]):Set(_r18q9bmsh1drl);
                _rneymk9m4wxbk[83] = _r18q9bmsh1drl;
                (_rneymk9m4wxbk[87]):Set("");
                (_rneymk9m4wxbk[3]):Notification(
                    {["Name"] = ("queue mode added: " .. _r18q9bmsh1drl), ["Time"] = (31449 + -31447)}
                )
            end
        }
    );
    (_rneymk9m4wxbk[1])["qStatus"] = ((_rneymk9m4wxbk[1])["queueInfoSec"]):Label(
        {["Name"] = ("queue: " .. _rneymk9m4wxbk[83])}
    );
    ((_rneymk9m4wxbk[1])["queueInfoSec"]):Label(
        {["Name"] = "Only queues in lobby or after results. Active matches are skipped."}
    );
    _rneymk9m4wxbk[88] = (_rneymk9m4wxbk[67]):Section(
        {["Name"] = "round-end picker", ["Side"] = (50584 - 50583)}
    );
    (_rneymk9m4wxbk[1])["pickInfoSec"] = (_rneymk9m4wxbk[67]):Section(
        {["Name"] = "behavior", ["Side"] = (8593 - 8591)}
    );
    _rneymk9m4wxbk[89] = false;
    (_rneymk9m4wxbk[1])["savedPickerEnabled"] = (_rneymk9m4wxbk[28])("pickerEnabled");
    if ((_rneymk9m4wxbk[1])["savedPickerEnabled"] ~= nil) then
        _rneymk9m4wxbk[89] = ((_rneymk9m4wxbk[1])["savedPickerEnabled"] == true)
    end;
    _rneymk9m4wxbk[90] = (_rneymk9m4wxbk[63]):Page({["Name"] = "detector"});
    _rneymk9m4wxbk[91] = (_rneymk9m4wxbk[90]):Section(
        {["Name"] = "moderator detector", ["Side"] = (29189 + -29188)}
    );
    _rneymk9m4wxbk[92] = (_rneymk9m4wxbk[90]):Section(
        {["Name"] = "stats detector", ["Side"] = (20778 + -20776)}
    );
    _rneymk9m4wxbk[93] = (_rneymk9m4wxbk[90]):Section(
        {["Name"] = "hacker detector", ["Side"] = (11616 - 11614)}
    );
    _rneymk9m4wxbk[94] = (game):GetService("TeleportService");
    (_rneymk9m4wxbk[1])["GroupService"] = (game):GetService("GroupService");
    _rneymk9m4wxbk[95] = (game):GetService("HttpService");
    _rneymk9m4wxbk[96] = function(_ryhaqadbtq8s0)
        local _rv0yzeg4towl2 = (tonumber)(_ryhaqadbtq8s0);
        if _rv0yzeg4towl2 then
            return _rv0yzeg4towl2
        end;
        local _rq6dyjqtxkbah = (tostring)((_ryhaqadbtq8s0 or ""));
        local _radoqi6dnhyz7 = ((string)["gsub"])(_rq6dyjqtxkbah, "[^%d%-]", "");
        return ((tonumber)(_radoqi6dnhyz7) or (51244 + -51244))
    end;
    (_rneymk9m4wxbk[1])["httpGetJson"] = function(_r3ll6kuir6zmr)
        local function _rhcc9z3812b8g(_ryfg5d0qbph0o)
            if (((type)(_ryfg5d0qbph0o) ~= "string") or (_ryfg5d0qbph0o == "")) then
                return nil
            end;
            local _rag67zg55rlvc, _ri86xznevow00 = (pcall)(
                function()
                    return (_rneymk9m4wxbk[95]):JSONDecode(_ryfg5d0qbph0o)
                end
            );
            if _rag67zg55rlvc then
                return _ri86xznevow00
            end;
            return nil
        end;
        local _r1wzoiby3t6ow, _rymeypzup5yix = (pcall)(
            function()
                return ((_rylxhztgg3csa[1])["httpGet"])(_r3ll6kuir6zmr)
            end
        );
        if (((not _r1wzoiby3t6ow) or ((type)(_rymeypzup5yix) ~= "string")) or (_rymeypzup5yix == "")) then
            return nil
        end;
        return (_rhcc9z3812b8g)(_rymeypzup5yix)
    end;
    (_rneymk9m4wxbk[1])["getPlayerStats"] = function(_r44ljla5k8rgs)
        local _rprsh239glrnt = {
            ["Level"] = (32461 - 32461), ["Elo"] = (9008 + -9008), ["Winstreak"] = (18343 - 18343),
            ["Wins"] = (42557 - 42557),
            ["Name"] = ((_r44ljla5k8rgs and (_r44ljla5k8rgs)["Name"]) or "?")
        };
        if (not _r44ljla5k8rgs) then
            return _rprsh239glrnt
        end;
        local function _r86fhsqdfogf2(_rid5jtn4rkd38, _rhyq83kycol8z)
            if ((not _rid5jtn4rkd38) or (_rhyq83kycol8z > (32946 - 32943))) then
                return
            end;
            for _rtsa44rpbtj1r, _rs9lsbpstou22 in (ipairs)((_rid5jtn4rkd38):GetChildren()) do
                if (((_rs9lsbpstou22):IsA("NumberValue") or (_rs9lsbpstou22):IsA("IntValue")) or (_rs9lsbpstou22):IsA(
                    "StringValue"
                )) then
                    local _rea3jz4z1hogx = ((string)["lower"])(((_rs9lsbpstou22)["Name"] or ""));
                    local _rx4uf2o9b7ypt = (_rneymk9m4wxbk[96])((_rs9lsbpstou22)["Value"]);
                    if (_rea3jz4z1hogx):find("level", (51745 - 51744), true) then
                        (_rprsh239glrnt)["Level"] = ((math)["max"])(
                            (_rprsh239glrnt)["Level"], _rx4uf2o9b7ypt
                        )
                    end;
                    if (((_rea3jz4z1hogx):find("elo", (38750 + -38749), true) or (_rea3jz4z1hogx):find(
                        "rank", (10782 + -10781), true
                    )) or (_rea3jz4z1hogx):find("rating", (29512 - 29511), true)) then
                        (_rprsh239glrnt)["Elo"] = ((math)["max"])(
                            (_rprsh239glrnt)["Elo"], _rx4uf2o9b7ypt
                        )
                    end;
                    if ((_rea3jz4z1hogx):find("winstreak", (1305 - 1304), true) or (((_rea3jz4z1hogx):find(
                        "win", (5110 - 5109), true
                    ) and (_rea3jz4z1hogx):find("streak", (24975 + -24974), true)))) then
                        (_rprsh239glrnt)["Winstreak"] = ((math)["max"])(
                            (_rprsh239glrnt)["Winstreak"], _rx4uf2o9b7ypt
                        )
                    end;
                    if ((_rea3jz4z1hogx == "wins") or (((_rea3jz4z1hogx):find(
                        "win", (64330 - 64329), true
                    ) and (not (_rea3jz4z1hogx):find("streak", (5845 + -5844), true))))) then
                        (_rprsh239glrnt)["Wins"] = ((math)["max"])(
                            (_rprsh239glrnt)["Wins"], _rx4uf2o9b7ypt
                        )
                    end
                end;
                if (((_rs9lsbpstou22):IsA("Folder") or (_rs9lsbpstou22):IsA("Configuration")) or (_rs9lsbpstou22):IsA(
                    "Model"
                )) then
                    (_r86fhsqdfogf2)(_rs9lsbpstou22, (_rhyq83kycol8z + (19763 + -19762)))
                end
            end
        end;
        (_r86fhsqdfogf2)(_r44ljla5k8rgs, (12904 + -12904));
        local _rk2gxhc279uy5 = ((_r44ljla5k8rgs):FindFirstChild("PlayerData") or (_r44ljla5k8rgs):FindFirstChild(
            "Data"
        ));
        if _rk2gxhc279uy5 then
            (_r86fhsqdfogf2)(_rk2gxhc279uy5, (4329 + -4329))
        end;
        local _r32bw92t0myv1 = (_r44ljla5k8rgs):FindFirstChild("leaderstats");
        if _r32bw92t0myv1 then
            (_r86fhsqdfogf2)(_r32bw92t0myv1, (26243 - 26243))
        end;
        return _rprsh239glrnt
    end;
    (_rneymk9m4wxbk[1])["leaveToHub"] = function()
        local _rh8djr5kgpjcp = (_rneymk9m4wxbk[5]):FindFirstChild("Remotes");
        local function _rklfh6bijkylg(_run98k64a15ox)
            if (not _run98k64a15ox) then
                return false
            end;
            if (_run98k64a15ox):IsA("RemoteEvent") then
                return (pcall)(
                    function()
                        (_run98k64a15ox):FireServer()
                    end
                )
            end;
            if (_run98k64a15ox):IsA("RemoteFunction") then
                local _rh5xip5msmszr = (pcall)(
                    function()
                        (_run98k64a15ox):InvokeServer()
                    end
                );
                return _rh5xip5msmszr
            end;
            return false
        end;
        local _rvff08wm2p55j = {};
        local function _rpud9hk5u6io(_r2v1cbho92oy7)
            if _r2v1cbho92oy7 then
                (_rvff08wm2p55j)[((#_rvff08wm2p55j) + (426 + -425))] = _r2v1cbho92oy7
            end
        end;
        if _rh8djr5kgpjcp then
            local _r1n74h5p9po1a = (_rh8djr5kgpjcp):FindFirstChild("Matchmaking");
            (_rpud9hk5u6io)((_r1n74h5p9po1a and (_r1n74h5p9po1a):FindFirstChild("BackToHub")));
            (_rpud9hk5u6io)((_r1n74h5p9po1a and (_r1n74h5p9po1a):FindFirstChild("Leave")));
            (_rpud9hk5u6io)((_rh8djr5kgpjcp):FindFirstChild("BackToHub"));
            for _rse85d07aic0o, _rlkrhcu29e2fy in (ipairs)((_rh8djr5kgpjcp):GetDescendants()) do
                if ((_rlkrhcu29e2fy)["Name"] == "BackToHub") then
                    (_rpud9hk5u6io)(_rlkrhcu29e2fy)
                end
            end
        end;
        for _rggglpgrupxky, _ru8hj06it6ndb in (ipairs)(_rvff08wm2p55j) do
            if (_rklfh6bijkylg)(_ru8hj06it6ndb) then
                return "left to hub/lobby"
            end
        end;
        local _rt78x5ib93c6a, _rhs5ox4w18rkx = (pcall)(
            function()
                return (require)(
                    (((_rneymk9m4wxbk[11])["PlayerScripts"])["Controllers"])["DuelController"]
                )
            end
        );
        if (_rt78x5ib93c6a and ((type)(_rhs5ox4w18rkx) == "table")) then
            local _rq3yxs11q5k8x, _rnfifaglc4tdx = (pcall)(
                function()
                    return (_rhs5ox4w18rkx):GetDuel(_rneymk9m4wxbk[11])
                end
            );
            if ((_rq3yxs11q5k8x and _rnfifaglc4tdx) and (_rnfifaglc4tdx)["LocalDueler"]) then
                for _rn8oaju6zhynk, _ram5dthyw9m12 in (ipairs)({"Leave", "LeaveDuel", "Quit"}) do
                    local _r5h8cjggo59q8 = ((_rnfifaglc4tdx)["LocalDueler"])[_ram5dthyw9m12];
                    if ((type)(_r5h8cjggo59q8) == "function") then
                        local _r4hg9uw8blh38 = (pcall)(
                            _r5h8cjggo59q8, (_rnfifaglc4tdx)["LocalDueler"]
                        );
                        if _r4hg9uw8blh38 then
                            return "left duel to hub/lobby"
                        end
                    end
                end
            end
        end;
        local _rtfo2i02yoxd2 = (pcall)(
            function()
                (_rneymk9m4wxbk[94]):Teleport((game)["PlaceId"], _rneymk9m4wxbk[11])
            end
        );
        if _rtfo2i02yoxd2 then
            return "teleporting to place hub"
        end;
        return "no hub action available"
    end;
    (_rneymk9m4wxbk[1])["serverHopSamePlace"] = function(_ra40t586drzl7)
        local _rnpkx7hwas860 = (game)["PlaceId"];
        local _rsnoft7ktxkwz = (game)["JobId"];
        local _rhjwgsfd8w3xo = "";
        for _r1pny7xdxd3ci = (28526 + -28525), (60606 + -60601) do
            local _rg0c6lh12r7qb = ((string)["format"])(
                "https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100&cursor=%s",
                _rnpkx7hwas860, (_rneymk9m4wxbk[95]):UrlEncode(_rhjwgsfd8w3xo)
            );
            local _r4a49ep5oprcm = nil;
            local _rccyhza1byis8, _r2egrga141dap = (pcall)(
                function()
                    return ((_rylxhztgg3csa[1])["httpGet"])(_rg0c6lh12r7qb)
                end
            );
            if ((_rccyhza1byis8 and ((type)(_r2egrga141dap) == "string")) and (_r2egrga141dap ~= "")) then
                local _rpetovbfsuray, _r9eulnip4n7sn = (pcall)(
                    function()
                        return (_rneymk9m4wxbk[95]):JSONDecode(_r2egrga141dap)
                    end
                );
                if _rpetovbfsuray then
                    _r4a49ep5oprcm = _r9eulnip4n7sn
                end
            end;
            if (((type)(_r4a49ep5oprcm) == "table") and ((type)((_r4a49ep5oprcm)["data"]) == "table")) then
                local _r1jdx1ttbnuee = {};
                for _rrjnyq854svw6, _rs4conzh6i0bj in (ipairs)((_r4a49ep5oprcm)["data"]) do
                    local _rad9rwodpg8sr = (_rs4conzh6i0bj and (((_rs4conzh6i0bj)["id"] or (_rs4conzh6i0bj)["serverId"])));
                    local _rnyqmv97mrzpo = ((tonumber)(
                        (((_rs4conzh6i0bj)["playing"] or (_rs4conzh6i0bj)["playerCount"]) or (50617 + -50617))
                    ) or (64326 - 64326));
                    local _rd8s55t5dxk8i = ((tonumber)(
                        ((_rs4conzh6i0bj)["maxPlayers"] or (57365 - 57365))
                    ) or (17124 + -17124));
                    if (((((type)(_rad9rwodpg8sr) == "string") and (_rad9rwodpg8sr ~= "")) and (_rad9rwodpg8sr ~= _rsnoft7ktxkwz)) and (((_rd8s55t5dxk8i == (47385 - 47385)) or (_rnyqmv97mrzpo < _rd8s55t5dxk8i)))) then
                        (_r1jdx1ttbnuee)[((#_r1jdx1ttbnuee) + (33082 + -33081))] = {
                            ["id"] = _rad9rwodpg8sr, ["playing"] = _rnyqmv97mrzpo
                        }
                    end
                end;
                ((table)["sort"])(
                    _r1jdx1ttbnuee,
                    function(_rwnb3j1iuttxh, _ryd61m9d3q4tg)
                        return ((_rwnb3j1iuttxh)["playing"] < (_ryd61m9d3q4tg)["playing"])
                    end
                );
                local _r5l2w0iwtrpmp = (_r1jdx1ttbnuee)[(53638 + -53637)];
                if _r5l2w0iwtrpmp then
                    local _ra78bjzvbaakx = (pcall)(
                        function()
                            (_rneymk9m4wxbk[94]):TeleportToPlaceInstance(
                                _rnpkx7hwas860, (_r5l2w0iwtrpmp)["id"], _rneymk9m4wxbk[11]
                            )
                        end
                    );
                    if _ra78bjzvbaakx then
                        return "serverhopping (same place)..."
                    end
                end;
                if ((_r4a49ep5oprcm)["nextPageCursor"] and ((_r4a49ep5oprcm)["nextPageCursor"] ~= "")) then
                    _rhjwgsfd8w3xo = (tostring)((_r4a49ep5oprcm)["nextPageCursor"])
                else
                    break
                end
            else
                break
            end
        end;
        local _rspw5dton8bek = (pcall)(
            function()
                (_rneymk9m4wxbk[94]):Teleport(_rnpkx7hwas860, _rneymk9m4wxbk[11])
            end
        );
        if _rspw5dton8bek then
            return "teleport fallback (same place)"
        end;
        return "serverhop failed"
    end;
    _rneymk9m4wxbk[97] = "";
    _rneymk9m4wxbk[98] = function()
        local _rf3xzacq4uuty = (tostring)((_rneymk9m4wxbk[97] or ""));
        if (not (_rf3xzacq4uuty):match("%S")) then
            (_rneymk9m4wxbk[3]):Notification(
                {["Name"] = "[detector] script box is empty", ["Time"] = (60721 + -60718)}
            );
            return
        end;
        ((task)["spawn"])(
            function()
                local _rp517w0lhzlvw = ((((((type)(loadstring) == "function") and loadstring)) or ((((type)(
                    load
                ) == "function") and load))) or nil);
                if (not _rp517w0lhzlvw) then
                    (_rneymk9m4wxbk[3]):Notification(
                        {["Name"] = "[detector] script error: no loadstring available", ["Time"] = (11892 + -11888)}
                    );
                    return
                end;
                local _r6y0330vjkkol, _r81y3nb1wya0c = (_rp517w0lhzlvw)(
                    _rf3xzacq4uuty, "hackerDetectScript"
                );
                if (not _r6y0330vjkkol) then
                    (_rneymk9m4wxbk[3]):Notification(
                        {
                            ["Name"] = ("[detector] script error: " .. (tostring)(_r81y3nb1wya0c)),
                            ["Time"] = (36678 + -36674)
                        }
                    );
                    return
                end;
                local _roxaemrgus356, _ru1tfjffoafw2 = (pcall)(_r6y0330vjkkol);
                if (not _roxaemrgus356) then
                    (_rneymk9m4wxbk[3]):Notification(
                        {["Name"] = ("[detector] script error: " .. (tostring)(_ru1tfjffoafw2)), ["Time"] = (15133 - 15129)}
                    )
                end
            end
        )
    end;
    _rneymk9m4wxbk[99] = function(_rgz6nd5puqmvh, _r81pmj4w9tgu9)
        local _rha1myenky7m7 = ("[detector] " .. (tostring)(_r81pmj4w9tgu9));
        if (_rgz6nd5puqmvh == "notify") then
            (_rneymk9m4wxbk[3]):Notification(
                {["Name"] = _rha1myenky7m7, ["Time"] = (58359 - 58355)}
            )
        elseif (_rgz6nd5puqmvh == "kick") then
            (_rneymk9m4wxbk[3]):Notification(
                {["Name"] = (_rha1myenky7m7 .. " (kicking)"), ["Time"] = (63306 - 63303)}
            );
            ((task)["delay"])(
                0.4,
                function()
                    (pcall)(
                        function()
                            (_rneymk9m4wxbk[11]):Kick(("Detector: " .. (tostring)(_r81pmj4w9tgu9)))
                        end
                    )
                end
            )
        elseif (_rgz6nd5puqmvh == "load script") then
            (_rneymk9m4wxbk[3]):Notification(
                {["Name"] = (_rha1myenky7m7 .. " (running script)"), ["Time"] = (20034 - 20031)}
            );
            (_rneymk9m4wxbk[98])()
        elseif (_rgz6nd5puqmvh == "rage") then
            (_rneymk9m4wxbk[3]):Notification(
                {["Name"] = (_rha1myenky7m7 .. " (RAGEBOT ON)"), ["Time"] = (36857 - 36852)}
            );
            if ((_rylxhztgg3csa[1])["rage"] and ((_rylxhztgg3csa[1])["rage"])["activate"]) then
                (pcall)(
                    ((_rylxhztgg3csa[1])["rage"])["activate"],
                    ("detector: " .. (tostring)(_r81pmj4w9tgu9))
                )
            end
        elseif (_rgz6nd5puqmvh == "serverhop") then
            (_rneymk9m4wxbk[3]):Notification(
                {["Name"] = (_rha1myenky7m7 .. " (serverhop)"), ["Time"] = (3921 + -3918)}
            );
            ((task)["spawn"])(
                function()
                    local _r5gpts7p44y1c = ((_rneymk9m4wxbk[1])["serverHopSamePlace"])(
                        _r81pmj4w9tgu9
                    );
                    (_rneymk9m4wxbk[3]):Notification(
                        {["Name"] = (tostring)(_r5gpts7p44y1c), ["Time"] = (1051 + -1048)}
                    )
                end
            )
        elseif (_rgz6nd5puqmvh == "go to hub") then
            (_rneymk9m4wxbk[3]):Notification(
                {["Name"] = (_rha1myenky7m7 .. " (hub)"), ["Time"] = (13695 - 13692)}
            );
            ((task)["spawn"])(
                function()
                    local _rl60bm08f0esj = ((_rneymk9m4wxbk[1])["leaveToHub"])();
                    (_rneymk9m4wxbk[3]):Notification(
                        {["Name"] = (tostring)(_rl60bm08f0esj), ["Time"] = (37925 + -37922)}
                    )
                end
            )
        end
    end;
    _rneymk9m4wxbk[100] = (3476507 - 15054);
    _rneymk9m4wxbk[101] = false;
    _rneymk9m4wxbk[102] = "notify";
    _rneymk9m4wxbk[103] = {"Team", "Developer", "Owner", "Contributor"};
    (_rneymk9m4wxbk[1])["modHandled"] = {};
    _rneymk9m4wxbk[104] = false;
    (_rneymk9m4wxbk[1])["friendHandled"] = {};
    _rneymk9m4wxbk[105] = {};
    (_rneymk9m4wxbk[1])["staffFetchDone"] = false;
    (_rneymk9m4wxbk[1])["savedModEnabled"] = (_rneymk9m4wxbk[28])("modDetectorEnabled");
    if ((_rneymk9m4wxbk[1])["savedModEnabled"] ~= nil) then
        _rneymk9m4wxbk[101] = ((_rneymk9m4wxbk[1])["savedModEnabled"] == true)
    end;
    _rneymk9m4wxbk[106] = (_rneymk9m4wxbk[28])("modDetectorAction");
    if (((type)(_rneymk9m4wxbk[106]) == "string") and (((((_rneymk9m4wxbk[106] == "notify") or (_rneymk9m4wxbk[106] == "kick")) or (_rneymk9m4wxbk[106] == "serverhop")) or (_rneymk9m4wxbk[106] == "go to hub")))) then
        _rneymk9m4wxbk[102] = _rneymk9m4wxbk[106]
    end;
    _rneymk9m4wxbk[107] = (_rneymk9m4wxbk[28])("modDetectorRoles");
    if (((type)(_rneymk9m4wxbk[107]) == "table") and ((#_rneymk9m4wxbk[107]) > (48852 + -48852))) then
        _rneymk9m4wxbk[103] = _rneymk9m4wxbk[107]
    end;
    _rneymk9m4wxbk[108] = (_rneymk9m4wxbk[28])("modDetectorGroupId");
    if (((type)(_rneymk9m4wxbk[108]) == "number") and (_rneymk9m4wxbk[108] > (22381 - 22381))) then
        _rneymk9m4wxbk[100] = _rneymk9m4wxbk[108]
    end;
    (_rneymk9m4wxbk[1])["savedFriendEnabled"] = (_rneymk9m4wxbk[28])("modFriendDetectorEnabled");
    if ((_rneymk9m4wxbk[1])["savedFriendEnabled"] ~= nil) then
        _rneymk9m4wxbk[104] = ((_rneymk9m4wxbk[1])["savedFriendEnabled"] == true)
    end;
    (_rneymk9m4wxbk[1])["MOD_ROLE_OPTIONS"] = {
        "Team", "Developer", "Owner", "Contributor", "Super Fan", "Ultra Fan", "Mega Fan"
    };
    (_rneymk9m4wxbk[1])["roleSelected"] = function(_rcqj0g46jvroe)
        for _rr72i9vhkyjbh, _rj53n0otybdmm in (ipairs)(_rneymk9m4wxbk[103]) do
            if (_rj53n0otybdmm == _rcqj0g46jvroe) then
                return true
            end
        end;
        return false
    end;
    (_rneymk9m4wxbk[91]):Label({["Name"] = "group: Nosniy Games (3461453)"});
    (_rneymk9m4wxbk[91]):Label(
        {["Name"] = "checks players for selected group roles and can also detect their friends in-server."}
    );
    (_rneymk9m4wxbk[1])["modEnabledToggle"] = (_rneymk9m4wxbk[91]):Toggle(
        {
            ["Name"] = "moderator detector", ["Flag"] = "cc hub_mod_detector",
            ["Default"] = _rneymk9m4wxbk[101],
            ["Callback"] = function(_rvvubdzscd4d5)
                _rneymk9m4wxbk[101] = _rvvubdzscd4d5
            end
        }
    );
    (_rneymk9m4wxbk[1])["modActionDrop"] = (_rneymk9m4wxbk[91]):Dropdown(
        {
            ["Name"] = "action", ["Flag"] = "cc hub_mod_action",
            ["Items"] = {"notify", "kick", "serverhop", "go to hub"},
            ["Default"] = _rneymk9m4wxbk[102],
            ["Callback"] = function(_r2yt9mmlxm08d)
                _rneymk9m4wxbk[102] = _r2yt9mmlxm08d
            end
        }
    );
    (_rneymk9m4wxbk[1])["modRolesDrop"] = (_rneymk9m4wxbk[91]):Dropdown(
        {
            ["Name"] = "roles to detect", ["Flag"] = "cc hub_mod_roles",
            ["Items"] = (_rneymk9m4wxbk[1])["MOD_ROLE_OPTIONS"], ["Multi"] = true,
            ["Default"] = _rneymk9m4wxbk[103],
            ["Callback"] = function(_rhkbwhmnbqz7q)
                if ((type)(_rhkbwhmnbqz7q) == "table") then
                    _rneymk9m4wxbk[103] = _rhkbwhmnbqz7q
                end
            end
        }
    );
    (_rneymk9m4wxbk[1])["modFriendToggle"] = (_rneymk9m4wxbk[91]):Toggle(
        {
            ["Name"] = "detect moderator friends", ["Flag"] = "cc hub_mod_friend_detector",
            ["Default"] = _rneymk9m4wxbk[104],
            ["Callback"] = function(_r6c4ny1381wsq)
                _rneymk9m4wxbk[104] = _r6c4ny1381wsq
            end
        }
    );
    (_rneymk9m4wxbk[1])["modStatus"] = (_rneymk9m4wxbk[91]):Label({["Name"] = "status: idle"});
    _rneymk9m4wxbk[109] = (_rneymk9m4wxbk[91]):Label({["Name"] = "friends: waiting for staff list"});
    (_rneymk9m4wxbk[1])["isWatchedRole"] = function(_riiw6pvmysr4p)
        if ((type)(_rneymk9m4wxbk[103]) ~= "table") then
            return false
        end;
        for _r1kulqgb6f4fv, _rsat1u1guligi in (ipairs)(_rneymk9m4wxbk[103]) do
            if ((tostring)(_rsat1u1guligi) == (tostring)(_riiw6pvmysr4p)) then
                return true
            end
        end;
        return false
    end;
    (_rneymk9m4wxbk[1])["isStaffRoleName"] = function(_rvpxpjo61s3xl)
        local _rskmetkcdtprg = ((string)["lower"])((tostring)((_rvpxpjo61s3xl or "")));
        if (_rskmetkcdtprg == "") then
            return false
        end;
        return ((((((((_rskmetkcdtprg):find("team", (37008 + -37007), true) ~= nil) or ((_rskmetkcdtprg):find(
            "staff", (54203 - 54202), true
        ) ~= nil)) or ((_rskmetkcdtprg):find("mod", (18964 - 18963), true) ~= nil)) or ((_rskmetkcdtprg):find(
            "admin", (11852 - 11851), true
        ) ~= nil)) or ((_rskmetkcdtprg):find("developer", (45965 - 45964), true) ~= nil)) or ((_rskmetkcdtprg):find(
            "owner", (7087 + -7086), true
        ) ~= nil)) or ((_rskmetkcdtprg):find("contributor", (12999 - 12998), true) ~= nil))
    end;
    (_rneymk9m4wxbk[1])["normalizeRoleName"] = function(_rij4yc3mbflf2)
        return ((string)["lower"])((tostring)((_rij4yc3mbflf2 or "")))
    end;
    (_rneymk9m4wxbk[1])["addStaffUserId"] = function(_ryio8hahpf9l3)
        local _rgz6tz0yp3c2x = (tonumber)(_ryio8hahpf9l3);
        if (_rgz6tz0yp3c2x and (_rgz6tz0yp3c2x > (46385 + -46385))) then
            (_rneymk9m4wxbk[105])[_rgz6tz0yp3c2x] = true
        end
    end;
    (_rneymk9m4wxbk[1])["loadCachedStaffIds"] = function()
        local _rtv1mw514tkis = (_rneymk9m4wxbk[13] .. ("/staff_" .. ((tostring)(_rneymk9m4wxbk[100]) .. ".json")));
        if ((((type)(_rneymk9m4wxbk[18]) ~= "function") or ((type)(_rneymk9m4wxbk[20]) ~= "function")) or (not (_rneymk9m4wxbk[18])(
            _rtv1mw514tkis
        ))) then
            return (47501 + -47501)
        end;
        local _rhepdhk8qz6jg, _rkznb5h9w6pyi = (pcall)(
            function()
                return (_rneymk9m4wxbk[95]):JSONDecode((_rneymk9m4wxbk[20])(_rtv1mw514tkis))
            end
        );
        if ((not _rhepdhk8qz6jg) or ((type)(_rkznb5h9w6pyi) ~= "table")) then
            return (38752 + -38752)
        end;
        local _r3n67kbbfzc1z = (57353 - 57353);
        for _rn52bz877eark, _r5rcj4yjvv4y2 in (ipairs)(_rkznb5h9w6pyi) do
            local _rbvwagcs1t2u6 = (tonumber)(_r5rcj4yjvv4y2);
            if (_rbvwagcs1t2u6 and (not (_rneymk9m4wxbk[105])[_rbvwagcs1t2u6])) then
                (_rneymk9m4wxbk[105])[_rbvwagcs1t2u6] = true;
                _r3n67kbbfzc1z += (6814 + -6813)
            end
        end;
        return _r3n67kbbfzc1z
    end;
    (_rneymk9m4wxbk[1])["saveCachedStaffIds"] = function()
        local _r3hy6jy6n2udd = (_rneymk9m4wxbk[13] .. ("/staff_" .. ((tostring)(_rneymk9m4wxbk[100]) .. ".json")));
        if ((type)(_rneymk9m4wxbk[19]) ~= "function") then
            return false
        end;
        local _r13eqjhh2uxo5 = {};
        for _rs4vxfzjfehrx, _rnlyvaa15ghka in (pairs)(_rneymk9m4wxbk[105]) do
            (_r13eqjhh2uxo5)[((#_r13eqjhh2uxo5) + (13491 + -13490))] = _rs4vxfzjfehrx
        end;
        ((table)["sort"])(_r13eqjhh2uxo5);
        local _rdsm7lkmgblf6 = (pcall)(
            function()
                (_rneymk9m4wxbk[19])(
                    _r3hy6jy6n2udd, (_rneymk9m4wxbk[95]):JSONEncode(_r13eqjhh2uxo5)
                )
            end
        );
        return _rdsm7lkmgblf6
    end;
    (_rneymk9m4wxbk[1])["fetchUsersInRole"] = function(_rgxrr5s3pl4ke, _r81njsskq17tg)
        local _repr1i7jfd13l = "";
        local _rwjn4q2ddk7m7 = (45948 - 45948);
        while true do
            local _rdobnu0lowrzs = ((string)["format"])(
                "https://groups.roproxy.com/v1/groups/%d/roles/%d/users?limit=100&cursor=%s",
                _rgxrr5s3pl4ke, _r81njsskq17tg, (_rneymk9m4wxbk[95]):UrlEncode(_repr1i7jfd13l)
            );
            local _rig91dwy8jqf = ((_rneymk9m4wxbk[1])["httpGetJson"])(_rdobnu0lowrzs);
            if ((type)(_rig91dwy8jqf) ~= "table") then
                break
            end;
            if ((type)((_rig91dwy8jqf)["data"]) == "table") then
                for _ro3erz4xrx50u, _rv88vs689wvhp in (ipairs)((_rig91dwy8jqf)["data"]) do
                    if (_rv88vs689wvhp and (_rv88vs689wvhp)["userId"]) then
                        ((_rneymk9m4wxbk[1])["addStaffUserId"])((_rv88vs689wvhp)["userId"]);
                        _rwjn4q2ddk7m7 += (28341 - 28340)
                    end
                end
            end;
            if ((not (_rig91dwy8jqf)["nextPageCursor"]) or ((_rig91dwy8jqf)["nextPageCursor"] == "")) then
                break
            end;
            _repr1i7jfd13l = (tostring)((_rig91dwy8jqf)["nextPageCursor"])
        end;
        return _rwjn4q2ddk7m7
    end;
    (_rneymk9m4wxbk[1])["refreshStaffIdsFromGroup"] = function()
        local _r9gu44owpd0bt = ((_rneymk9m4wxbk[1])["httpGetJson"])(
            ((string)["format"])(
                "https://groups.roblox.com/v1/groups/%d/roles", _rneymk9m4wxbk[100]
            )
        );
        if (((type)(_r9gu44owpd0bt) ~= "table") or ((type)((_r9gu44owpd0bt)["roles"]) ~= "table")) then
            if _rneymk9m4wxbk[109] then
                (_rneymk9m4wxbk[109]):SetText("friends: failed to fetch group roles")
            end;
            return false
        end;
        local _rqyq89ydhp9nl = {};
        for _rmcsl8m4mrd81, _remduwt3iwv0i in (ipairs)((_r9gu44owpd0bt)["roles"]) do
            local _rad65clgpgq9c = (tostring)(((_remduwt3iwv0i)["name"] or ""));
            local _rwn2xsx3g3g1h = ((_rneymk9m4wxbk[1])["normalizeRoleName"])(_rad65clgpgq9c);
            local _r5k8c8jzd7kaz = ((_rneymk9m4wxbk[1])["isStaffRoleName"])(_rad65clgpgq9c);
            for _rrtuuquc1tnjr, _rnjl7e3efhhr2 in (ipairs)((_rneymk9m4wxbk[103] or {})) do
                if (((_rneymk9m4wxbk[1])["normalizeRoleName"])(_rnjl7e3efhhr2) == _rwn2xsx3g3g1h) then
                    _r5k8c8jzd7kaz = true;
                    break
                end
            end;
            if (_r5k8c8jzd7kaz and (tonumber)((_remduwt3iwv0i)["id"])) then
                (_rqyq89ydhp9nl)[((#_rqyq89ydhp9nl) + (37811 - 37810))] = (tonumber)(
                    (_remduwt3iwv0i)["id"]
                )
            end
        end;
        if ((#_rqyq89ydhp9nl) == (38599 + -38599)) then
            if _rneymk9m4wxbk[109] then
                (_rneymk9m4wxbk[109]):SetText("friends: no watched roles found in group")
            end;
            return false
        end;
        local _rpc7s96fqpbyr = (36239 + -36239);
        for _rx1z709bhlj9, _r9mg3k3txs775 in (ipairs)(_rqyq89ydhp9nl) do
            _rpc7s96fqpbyr += ((_rneymk9m4wxbk[1])["fetchUsersInRole"])(
                _rneymk9m4wxbk[100], _r9mg3k3txs775
            )
        end;
        (_rneymk9m4wxbk[1])["staffFetchDone"] = true;
        ((_rneymk9m4wxbk[1])["saveCachedStaffIds"])();
        local _ron3teqsivwid = (33089 - 33089);
        for _rjgsskshvg8vl in (pairs)(_rneymk9m4wxbk[105]) do
            _ron3teqsivwid += (17608 + -17607)
        end;
        if _rneymk9m4wxbk[109] then
            (_rneymk9m4wxbk[109]):SetText(
                ("friends: staff cache " .. ((tostring)(_ron3teqsivwid) .. " ids"))
            )
        end;
        return true
    end;
    (_rneymk9m4wxbk[1])["checkPlayerForMod"] = function(_rzdg2vys8f7sp)
        if (((not _rneymk9m4wxbk[101]) or (not _rzdg2vys8f7sp)) or (_rzdg2vys8f7sp == _rneymk9m4wxbk[11])) then
            return
        end;
        local _rgr7ktxybd8a = ((tostring)((_rzdg2vys8f7sp)["UserId"]) .. (":" .. (tostring)(
            _rneymk9m4wxbk[102]
        )));
        if ((_rneymk9m4wxbk[1])["modHandled"])[_rgr7ktxybd8a] then
            return
        end;
        local _roh66y1f1k7pw, _r67asshgm3bus = (pcall)(
            function()
                return ((_rneymk9m4wxbk[1])["GroupService"]):GetGroupsAsync(
                    (_rzdg2vys8f7sp)["UserId"]
                )
            end
        );
        if ((not _roh66y1f1k7pw) or ((type)(_r67asshgm3bus) ~= "table")) then
            return
        end;
        for _r2gtr4dx9damp, _rhqizxwea0nnz in (ipairs)(_r67asshgm3bus) do
            if ((tonumber)((_rhqizxwea0nnz)["Id"]) == (tonumber)(_rneymk9m4wxbk[100])) then
                if ((_rneymk9m4wxbk[1])["isStaffRoleName"])((_rhqizxwea0nnz)["Role"]) then
                    ((_rneymk9m4wxbk[1])["addStaffUserId"])((_rzdg2vys8f7sp)["UserId"])
                end;
                if ((_rneymk9m4wxbk[1])["isWatchedRole"])((_rhqizxwea0nnz)["Role"]) then
                    ((_rneymk9m4wxbk[1])["modHandled"])[_rgr7ktxybd8a] = true;
                    if (_rneymk9m4wxbk[1])["modStatus"] then
                        ((_rneymk9m4wxbk[1])["modStatus"]):SetText(
                            ("detected: " .. ((_rzdg2vys8f7sp)["Name"] .. (" (" .. ((tostring)(
                                (_rhqizxwea0nnz)["Role"]
                            ) .. ")"))))
                        )
                    end;
                    (_rneymk9m4wxbk[99])(
                        _rneymk9m4wxbk[102],
                        ("group role " .. ((tostring)((_rhqizxwea0nnz)["Role"]) .. (": " .. (_rzdg2vys8f7sp)["Name"])))
                    );
                    return
                end
            end
        end
    end;
    (_rneymk9m4wxbk[1])["checkPlayerForStaffFriends"] = function(_rbq4vuq2qzb1b)
        if (((not _rneymk9m4wxbk[104]) or (not _rbq4vuq2qzb1b)) or (_rbq4vuq2qzb1b == _rneymk9m4wxbk[11])) then
            return
        end;
        if (not (_rneymk9m4wxbk[1])["staffFetchDone"]) then
            local _rdcfhzgyknp4z = ((next)(_rneymk9m4wxbk[105]) ~= nil);
            if (not _rdcfhzgyknp4z) then
                return
            end
        end;
        local _rfx4qggyew0d4 = ((tostring)((_rbq4vuq2qzb1b)["UserId"]) .. (":" .. (tostring)(
            _rneymk9m4wxbk[102]
        )));
        if ((_rneymk9m4wxbk[1])["friendHandled"])[_rfx4qggyew0d4] then
            return
        end;
        local _r27fu47ty6jjc, _r665nu2ewiv38 = (pcall)(
            function()
                return (_rneymk9m4wxbk[4]):GetFriendsAsync((_rbq4vuq2qzb1b)["UserId"])
            end
        );
        if ((not _r27fu47ty6jjc) or (not _r665nu2ewiv38)) then
            return
        end;
        local _rblzqeshf4e1w = {};
        local _rmtp0r4fvccf = (44466 - 44466);
        while true do
            _rmtp0r4fvccf += (45928 + -45927);
            local _ro9f2m7v5qfrp, _rltkjicflabnu = (pcall)(
                function()
                    return (_r665nu2ewiv38):GetCurrentPage()
                end
            );
            if (_ro9f2m7v5qfrp and ((type)(_rltkjicflabnu) == "table")) then
                for _rvkd7o3a0g5tb, _ru3ofavh6cb33 in (ipairs)(_rltkjicflabnu) do
                    local _r727p5d1waywn = (tonumber)(
                        (((_ru3ofavh6cb33)["Id"] or (_ru3ofavh6cb33)["id"]) or (_ru3ofavh6cb33)["UserId"])
                    );
                    if (_r727p5d1waywn and (_rneymk9m4wxbk[105])[_r727p5d1waywn]) then
                        (_rblzqeshf4e1w)[((#_rblzqeshf4e1w) + (39479 - 39478))] = (tostring)(
                            (((_ru3ofavh6cb33)["Username"] or (_ru3ofavh6cb33)["Name"]) or _r727p5d1waywn)
                        );
                        if ((#_rblzqeshf4e1w) >= (18260 - 18256)) then
                            break
                        end
                    end
                end
            end;
            if ((#_rblzqeshf4e1w) > (36147 - 36147)) then
                break
            end;
            local _roj3u52fby0fg = false;
            (pcall)(
                function()
                    _roj3u52fby0fg = (_r665nu2ewiv38)["IsFinished"]
                end
            );
            if (_roj3u52fby0fg or (_rmtp0r4fvccf >= (56091 - 56081))) then
                break
            end;
            local _rnevdbg3fjhwv = (pcall)(
                function()
                    (_r665nu2ewiv38):AdvanceToNextPageAsync()
                end
            );
            if (not _rnevdbg3fjhwv) then
                break
            end
        end;
        if ((#_rblzqeshf4e1w) > (37344 - 37344)) then
            ((_rneymk9m4wxbk[1])["friendHandled"])[_rfx4qggyew0d4] = true;
            local _rmda7iexmmo90 = ((table)["concat"])(_rblzqeshf4e1w, ", ");
            if _rneymk9m4wxbk[109] then
                (_rneymk9m4wxbk[109]):SetText(
                    ("friend-staff: " .. ((_rbq4vuq2qzb1b)["Name"] .. (" -> " .. _rmda7iexmmo90)))
                )
            end;
            (_rneymk9m4wxbk[99])(
                _rneymk9m4wxbk[102],
                ("staff friend in server: " .. ((_rbq4vuq2qzb1b)["Name"] .. (" (friends: " .. (_rmda7iexmmo90 .. ")"))))
            )
        end
    end;
    _rneymk9m4wxbk[110] = false;
    _rneymk9m4wxbk[111] = "notify";
    _rneymk9m4wxbk[112] = (50745 - 50745);
    _rneymk9m4wxbk[113] = (38921 - 38921);
    _rneymk9m4wxbk[114] = (47710 - 47710);
    _rneymk9m4wxbk[115] = (5213 + -5213);
    _rneymk9m4wxbk[116] = {};
    _rneymk9m4wxbk[117] = false;
    _rneymk9m4wxbk[118] = "notify";
    _rneymk9m4wxbk[119] = (23551 - 23351);
    _rneymk9m4wxbk[120] = 0.25;
    (_rneymk9m4wxbk[1])["hackerPitchLimit"] = ((math)["tau"] or (((math)["pi"] * (45 + -43))));
    _rneymk9m4wxbk[121] = {};
    _rneymk9m4wxbk[122] = {};
    (_rneymk9m4wxbk[1])["hackerTagged"] = {};
    _rneymk9m4wxbk[123] = function(_rbdzdw7w5pd2d, _rxzh9pzierndl)
        local _rdv006erqxfhx = (_rneymk9m4wxbk[28])(_rbdzdw7w5pd2d);
        local _r1vpv8hoz4djx = (tonumber)(_rdv006erqxfhx);
        if (_r1vpv8hoz4djx == nil) then
            return _rxzh9pzierndl
        end;
        return _r1vpv8hoz4djx
    end;
    _rneymk9m4wxbk[124] = (_rneymk9m4wxbk[28])("statsDetectorEnabled");
    if (_rneymk9m4wxbk[124] ~= nil) then
        _rneymk9m4wxbk[110] = (_rneymk9m4wxbk[124] == true)
    end;
    _rneymk9m4wxbk[125] = (_rneymk9m4wxbk[28])("statsDetectorAction");
    if (((type)(_rneymk9m4wxbk[125]) == "string") and (((((_rneymk9m4wxbk[125] == "notify") or (_rneymk9m4wxbk[125] == "kick")) or (_rneymk9m4wxbk[125] == "serverhop")) or (_rneymk9m4wxbk[125] == "go to hub")))) then
        _rneymk9m4wxbk[111] = _rneymk9m4wxbk[125]
    end;
    _rneymk9m4wxbk[112] = (_rneymk9m4wxbk[123])("statsMinLevel", (2702 - 2702));
    _rneymk9m4wxbk[113] = (_rneymk9m4wxbk[123])("statsMinElo", (24717 - 24717));
    _rneymk9m4wxbk[114] = (_rneymk9m4wxbk[123])("statsMinWinstreak", (50900 + -50900));
    _rneymk9m4wxbk[115] = (_rneymk9m4wxbk[123])("statsMinWins", (3555 - 3555));
    _rneymk9m4wxbk[126] = function(_ru5gp70i6ql6y, _rshpeb5rdmwud, _rwttv7hxm3t4t, _rtjn102tx24n1)
        return (_rneymk9m4wxbk[92]):Textbox(
            {
                ["Name"] = _ru5gp70i6ql6y, ["Flag"] = _rshpeb5rdmwud,
                ["Default"] = (tostring)(_rwttv7hxm3t4t), ["Placeholder"] = "0 = off",
                ["Finished"] = true,
                ["Callback"] = function(_rf8doqqiy5irh)
                    local _rdez1mi6mxos = ((math)["max"])(
                        (32263 - 32263), ((math)["floor"])((_rneymk9m4wxbk[96])(_rf8doqqiy5irh))
                    );
                    (_rtjn102tx24n1)(_rdez1mi6mxos)
                end
            }
        )
    end;
    (_rneymk9m4wxbk[1])["statsEnabledToggle"] = (_rneymk9m4wxbk[92]):Toggle(
        {
            ["Name"] = "stats detector", ["Flag"] = "cc hub_stats_detector",
            ["Default"] = _rneymk9m4wxbk[110],
            ["Callback"] = function(_rdxuisgphlfql)
                _rneymk9m4wxbk[110] = _rdxuisgphlfql
            end
        }
    );
    (_rneymk9m4wxbk[1])["statsActionDrop"] = (_rneymk9m4wxbk[92]):Dropdown(
        {
            ["Name"] = "action", ["Flag"] = "cc hub_stats_action",
            ["Items"] = {"notify", "kick", "serverhop", "go to hub"},
            ["Default"] = _rneymk9m4wxbk[111],
            ["Callback"] = function(_rvof84kd6zm6t)
                _rneymk9m4wxbk[111] = _rvof84kd6zm6t
            end
        }
    );
    (_rneymk9m4wxbk[1])["minLevelBox"] = (_rneymk9m4wxbk[126])(
        "min level", "cc hub_stats_level", _rneymk9m4wxbk[112],
        function(_rw4egdmtfmz5n)
            _rneymk9m4wxbk[112] = _rw4egdmtfmz5n
        end
    );
    (_rneymk9m4wxbk[1])["minEloBox"] = (_rneymk9m4wxbk[126])(
        "min elo/rank", "cc hub_stats_elo", _rneymk9m4wxbk[113],
        function(_rigan0uhd7yax)
            _rneymk9m4wxbk[113] = _rigan0uhd7yax
        end
    );
    (_rneymk9m4wxbk[1])["minStreakBox"] = (_rneymk9m4wxbk[126])(
        "min winstreak", "cc hub_stats_streak", _rneymk9m4wxbk[114],
        function(_rthmryn6ee1ad)
            _rneymk9m4wxbk[114] = _rthmryn6ee1ad
        end
    );
    (_rneymk9m4wxbk[1])["minWinsBox"] = (_rneymk9m4wxbk[126])(
        "min wins", "cc hub_stats_wins", _rneymk9m4wxbk[115],
        function(_r9v8b2vkudbz7)
            _rneymk9m4wxbk[115] = _r9v8b2vkudbz7
        end
    );
    _rneymk9m4wxbk[127] = (_rneymk9m4wxbk[92]):Label({["Name"] = "status: idle"});
    (_rneymk9m4wxbk[92]):Label(
        {["Name"] = "0 means ignore that stat. Triggers when any enabled threshold is met or exceeded."}
    );
    _rneymk9m4wxbk[128] = (_rneymk9m4wxbk[28])("hackerDetectorEnabled");
    if (_rneymk9m4wxbk[128] ~= nil) then
        _rneymk9m4wxbk[117] = (_rneymk9m4wxbk[128] == true)
    end;
    _rneymk9m4wxbk[129] = (_rneymk9m4wxbk[28])("hackerDetectorAction");
    if (((type)(_rneymk9m4wxbk[129]) == "string") and (((((((_rneymk9m4wxbk[129] == "notify") or (_rneymk9m4wxbk[129] == "kick")) or (_rneymk9m4wxbk[129] == "serverhop")) or (_rneymk9m4wxbk[129] == "go to hub")) or (_rneymk9m4wxbk[129] == "load script")) or (_rneymk9m4wxbk[129] == "rage")))) then
        _rneymk9m4wxbk[118] = _rneymk9m4wxbk[129]
    end;
    _rneymk9m4wxbk[130] = (_rneymk9m4wxbk[28])("hackerLoadScriptCode");
    if ((type)(_rneymk9m4wxbk[130]) == "string") then
        _rneymk9m4wxbk[97] = _rneymk9m4wxbk[130]
    end;
    _rneymk9m4wxbk[131] = (_rneymk9m4wxbk[28])("hackerSpeedThreshold");
    if (tonumber)(_rneymk9m4wxbk[131]) then
        _rneymk9m4wxbk[119] = ((math)["max"])(
            (8399 - 8398), ((math)["floor"])((tonumber)(_rneymk9m4wxbk[131]))
        )
    end;
    _rneymk9m4wxbk[132] = (_rneymk9m4wxbk[28])("hackerSpeedDuration");
    if (tonumber)(_rneymk9m4wxbk[132]) then
        _rneymk9m4wxbk[120] = ((math)["max"])(0.05, (tonumber)(_rneymk9m4wxbk[132]))
    end;
    (_rneymk9m4wxbk[1])["hackerEnabledToggle"] = (_rneymk9m4wxbk[93]):Toggle(
        {
            ["Name"] = "hacker detector", ["Flag"] = "cc hub_hacker_detector",
            ["Default"] = _rneymk9m4wxbk[117],
            ["Callback"] = function(_rad31c3yvv5p1)
                _rneymk9m4wxbk[117] = _rad31c3yvv5p1
            end
        }
    );
    (_rneymk9m4wxbk[1])["hackerActionDrop"] = (_rneymk9m4wxbk[93]):Dropdown(
        {
            ["Name"] = "action", ["Flag"] = "cc hub_hacker_action",
            ["Items"] = {"notify", "kick", "serverhop", "go to hub", "load script", "rage"},
            ["Default"] = _rneymk9m4wxbk[118],
            ["Callback"] = function(_r5gd5ukiumf1)
                _rneymk9m4wxbk[118] = _r5gd5ukiumf1;
                if (_rneymk9m4wxbk[1])["hackerScriptBox"] then
                    ((_rneymk9m4wxbk[1])["hackerScriptBox"]):SetVisibility(
                        (_r5gd5ukiumf1 == "load script")
                    )
                end
            end
        }
    );
    (_rneymk9m4wxbk[1])["hackerScriptBox"] = (_rneymk9m4wxbk[93]):Textbox(
        {
            ["Name"] = "script to run on detect (loadstring / code)",
            ["Flag"] = "cc hub_hacker_script", ["Default"] = _rneymk9m4wxbk[97],
            ["Placeholder"] = "loadstring(game:HttpGet('https://...'))()", ["Finished"] = false,
            ["Callback"] = function(_ribbmml5kg4z)
                _rneymk9m4wxbk[97] = (tostring)((_ribbmml5kg4z or ""))
            end
        }
    );
    do
        local _rh89egpj2dc4l = {};
        _rh89egpj2dc4l[1] = (((_rneymk9m4wxbk[1])["hackerScriptBox"])["Items"] and (((_rneymk9m4wxbk[1])["hackerScriptBox"])["Items"])["Input"]);
        _rh89egpj2dc4l[2] = (_rh89egpj2dc4l[1] and (_rh89egpj2dc4l[1])["Instance"]);
        _rh89egpj2dc4l[3] = (_rh89egpj2dc4l[2] and (_rh89egpj2dc4l[2])["Parent"]);
        if (_rh89egpj2dc4l[2] and _rh89egpj2dc4l[3]) then
            local _rmixxq4zcp0pn = {};
            (_rh89egpj2dc4l[3])["Size"] = ((UDim2)["new"])(
                (38281 - 38280), (28850 - 28850), (22779 - 22779), (51371 - 51259)
            );
            (_rh89egpj2dc4l[3])["ClipsDescendants"] = true;
            (_rh89egpj2dc4l[2])["MultiLine"] = true;
            (_rh89egpj2dc4l[2])["TextWrapped"] = true;
            (_rh89egpj2dc4l[2])["TextYAlignment"] = ((Enum)["TextYAlignment"])["Top"];
            (_rh89egpj2dc4l[2])["TextXAlignment"] = ((Enum)["TextXAlignment"])["Left"];
            (_rh89egpj2dc4l[2])["ClearTextOnFocus"] = false;
            (_rh89egpj2dc4l[2])["Font"] = ((Enum)["Font"])["Code"];
            (_rh89egpj2dc4l[2])["TextSize"] = (4169 - 4155);
            (_rh89egpj2dc4l[2])["ClipsDescendants"] = false;
            (_rh89egpj2dc4l[2])["AutomaticSize"] = ((Enum)["AutomaticSize"])["Y"];
            (_rh89egpj2dc4l[2])["Size"] = ((UDim2)["new"])(
                (31523 + -31522), (-(46923 + -46907)), (61561 + -61561), (31238 + -31182)
            );
            (_rh89egpj2dc4l[2])["Position"] = ((UDim2)["fromOffset"])(
                (15907 + -15899), (49800 + -49792)
            );
            _rmixxq4zcp0pn[1] = ((Instance)["new"])("ScrollingFrame");
            (_rmixxq4zcp0pn[1])["Name"] = "CodeScroll";
            (_rmixxq4zcp0pn[1])["BackgroundTransparency"] = (60612 - 60611);
            (_rmixxq4zcp0pn[1])["BorderSizePixel"] = (25296 - 25296);
            (_rmixxq4zcp0pn[1])["Position"] = ((UDim2)["fromScale"])(
                (55496 + -55496), (10617 + -10617)
            );
            (_rmixxq4zcp0pn[1])["Size"] = ((UDim2)["fromScale"])((45566 + -45565), (30548 - 30547));
            (_rmixxq4zcp0pn[1])["ScrollBarThickness"] = (11076 - 11072);
            (_rmixxq4zcp0pn[1])["ScrollBarImageColor3"] = ((Color3)["fromRGB"])(
                (36248 + -36118), (36835 + -36705), (1293 + -1153)
            );
            (_rmixxq4zcp0pn[1])["CanvasSize"] = ((UDim2)["new"])(
                (23216 - 23216), (33230 + -33230), (11448 + -11448), (36519 + -36519)
            );
            (_rmixxq4zcp0pn[1])["AutomaticCanvasSize"] = ((Enum)["AutomaticSize"])["Y"];
            (_rmixxq4zcp0pn[1])["ScrollingDirection"] = ((Enum)["ScrollingDirection"])["Y"];
            (_rmixxq4zcp0pn[1])["ScrollingEnabled"] = true;
            (_rmixxq4zcp0pn[1])["ElasticBehavior"] = ((Enum)["ElasticBehavior"])["WhenScrollable"];
            (_rmixxq4zcp0pn[1])["Parent"] = _rh89egpj2dc4l[3];
            (_rh89egpj2dc4l[2])["Parent"] = _rmixxq4zcp0pn[1]
        end
    end;
    ((_rneymk9m4wxbk[1])["hackerScriptBox"]):SetVisibility((_rneymk9m4wxbk[118] == "load script"));
    (_rneymk9m4wxbk[1])["hackerSpeedBox"] = (_rneymk9m4wxbk[93]):Textbox(
        {
            ["Name"] = "speed threshold", ["Flag"] = "cc hub_hacker_speed",
            ["Default"] = (tostring)(_rneymk9m4wxbk[119]), ["Placeholder"] = "200",
            ["Finished"] = true,
            ["Callback"] = function(_rnne4q9sep2mx)
                local _r5x0bvishytd2 = ((math)["floor"])((_rneymk9m4wxbk[96])(_rnne4q9sep2mx));
                if (_r5x0bvishytd2 < (25776 - 25775)) then
                    _r5x0bvishytd2 = (59805 + -59804)
                end;
                _rneymk9m4wxbk[119] = _r5x0bvishytd2
            end
        }
    );
    (_rneymk9m4wxbk[1])["hackerDurationBox"] = (_rneymk9m4wxbk[93]):Textbox(
        {
            ["Name"] = "speed duration (s)", ["Flag"] = "cc hub_hacker_duration",
            ["Default"] = (tostring)(_rneymk9m4wxbk[120]), ["Placeholder"] = "0.25",
            ["Finished"] = true,
            ["Callback"] = function(_rhh8jmwjr1lwn)
                local _rx8n24sizd8h1 = (tonumber)(_rhh8jmwjr1lwn);
                if ((not _rx8n24sizd8h1) or (_rx8n24sizd8h1 < 0.05)) then
                    _rx8n24sizd8h1 = 0.05
                end;
                _rneymk9m4wxbk[120] = _rx8n24sizd8h1
            end
        }
    );
    _rneymk9m4wxbk[133] = (_rneymk9m4wxbk[93]):Label({["Name"] = "status: idle"});
    (_rneymk9m4wxbk[93]):Label(
        {
            ["Name"] = "Flags abnormal speed and impossible camera pitch. Can go to hub on detect. The script box only shows for 'load script' and runs once per detected player. 'rage' turns on the ragebot when a hacker is detected (configure it on the ragebot tab)."
        }
    );
    (_rylxhztgg3csa[5])["UNREVENGED_IS_HACKER"] = function(_r4qmt4upiss4y)
        local _rj7eojymozgvj = (_r4qmt4upiss4y and (_rylxhztgg3csa[49])(_r4qmt4upiss4y));
        return ((_rj7eojymozgvj ~= nil) and (((_rneymk9m4wxbk[1])["hackerTagged"])[(_rj7eojymozgvj)["UserId"]] == true))
    end;
    do
        local _rxxhgb93otfst = {};
        _rxxhgb93otfst[1] = (_rneymk9m4wxbk[63]):Page({["Name"] = "ragebot"});
        _rxxhgb93otfst[2] = (_rxxhgb93otfst[1]):Section(
            {["Name"] = "ragebot", ["Side"] = (27276 + -27275)}
        );
        _rxxhgb93otfst[3] = (_rxxhgb93otfst[1]):Section(
            {["Name"] = "item mods (weapon handling)", ["Side"] = (4602 - 4600)}
        );
        _rxxhgb93otfst[4] = (_rxxhgb93otfst[1]):Section(
            {["Name"] = "weapons + loadout", ["Side"] = (1028 + -1026)}
        );
        _rxxhgb93otfst[5] = ((_rylxhztgg3csa[1])["rage"])["cfg"];
        _rxxhgb93otfst[6] = function()
            (((_rylxhztgg3csa[1])["rage"])["restoreMods"])();
            ((_rylxhztgg3csa[1])["rage"])["modsAt"] = (64589 + -64589)
        end;
        _rxxhgb93otfst[7] = (_rxxhgb93otfst[2]):Label({["Name"] = "ragebot: inactive"});
        _rxxhgb93otfst[8] = (_rxxhgb93otfst[2]):Toggle(
            {
                ["Name"] = "enable ragebot now", ["Flag"] = "cc hub_rage_enabled",
                ["Default"] = ((_rylxhztgg3csa[1])["rage"])["active"],
                ["Callback"] = function(_rihprprmmiihx)
                    if (_rihprprmmiihx and (not ((_rylxhztgg3csa[1])["rage"])["active"])) then
                        (((_rylxhztgg3csa[1])["rage"])["activate"])("menu")
                    elseif (((not _rihprprmmiihx)) and ((_rylxhztgg3csa[1])["rage"])["active"]) then
                        (((_rylxhztgg3csa[1])["rage"])["deactivate"])()
                    end
                end
            }
        );
        _rxxhgb93otfst[9] = function()
            (pcall)(
                function()
                    (_rxxhgb93otfst[7]):SetText(
                        ("ragebot: " .. (((((_rylxhztgg3csa[1])["rage"])["active"] and (("ACTIVE (" .. ((tostring)(
                            ((_rylxhztgg3csa[1])["rage"])["source"]
                        ) .. ")")))) or "inactive")))
                    )
                end
            );
            (pcall)(
                function()
                    if (_rxxhgb93otfst[8] and ((_rxxhgb93otfst[8])["Value"] ~= ((_rylxhztgg3csa[1])["rage"])["active"])) then
                        (_rxxhgb93otfst[8]):Set(((_rylxhztgg3csa[1])["rage"])["active"])
                    end
                end
            )
        end;
        (_rylxhztgg3csa[5])["UNREVENGED_RAGE_UI_SYNC"] = _rxxhgb93otfst[9];
        _rxxhgb93otfst[10] = (_rxxhgb93otfst[2]):Label({["Name"] = "sniper duel: armed"});
        _rxxhgb93otfst[11] = (_rxxhgb93otfst[2]):Toggle(
            {
                ["Name"] = "sniper duel hardlock (enemy sniper headshotting)",
                ["Flag"] = "cc hub_sniper_duel",
                ["Default"] = ((_rylxhztgg3csa[1])["sniperDuel"])["enabled"],
                ["Callback"] = function(_rewb6d2sdv37i)
                    ((_rylxhztgg3csa[1])["sniperDuel"])["enabled"] = ((_rewb6d2sdv37i and true) or false);
                    if (not ((_rylxhztgg3csa[1])["sniperDuel"])["enabled"]) then
                        (((_rylxhztgg3csa[1])["sniperDuel"])["deactivate"])("turned off")
                    end
                end
            }
        );
        _rxxhgb93otfst[12] = function()
            (pcall)(
                function()
                    (_rxxhgb93otfst[10]):SetText(
                        ("sniper duel: " .. (((((_rylxhztgg3csa[1])["sniperDuel"])["active"] and (("ACTIVE (" .. ((tostring)(
                            ((_rylxhztgg3csa[1])["sniperDuel"])["lastCause"]
                        ) .. ")")))) or (((((_rylxhztgg3csa[1])["sniperDuel"])["enabled"] and "armed") or "off")))))
                    )
                end
            );
            (pcall)(
                function()
                    if (_rxxhgb93otfst[11] and ((_rxxhgb93otfst[11])["Value"] ~= ((_rylxhztgg3csa[1])["sniperDuel"])["enabled"])) then
                        (_rxxhgb93otfst[11]):Set(((_rylxhztgg3csa[1])["sniperDuel"])["enabled"])
                    end
                end
            )
        end;
        (_rylxhztgg3csa[5])["UNREVENGED_SNIPER_UI_SYNC"] = _rxxhgb93otfst[12];
        (_rxxhgb93otfst[12])();
        (_rxxhgb93otfst[2]):Label(
            {
                ["Name"] = "Sniper duel trigger: if an enemy sniper lands 2 quick headshots on you (or snipers land 3 across their team), the bot switches to Sniper, maxes out the escalation dial and hardlocks: zero-smoothing head snap every frame, instant fire when the scope finishes, strafing only while scoped, quickswap secondary while the bolt cycles. Stays 100% blatant for the rest of the match. Client inputs only (camera + shoot/aim/equip) - no memory or item changes."
            }
        );
        (_rxxhgb93otfst[2]):Dropdown(
            {
                ["Name"] = "target priority", ["Flag"] = "cc hub_rage_priority",
                ["Items"] = {"Lowest Health", "Closest", "Nearest To Crosshair", "Reference"},
                ["Default"] = (_rxxhgb93otfst[5])["targetPriority"],
                ["Callback"] = function(_rd42fmpk50ruk)
                    (_rxxhgb93otfst[5])["targetPriority"] = _rd42fmpk50ruk
                end
            }
        );
        (_rxxhgb93otfst[2]):Slider(
            {
                ["Name"] = "aim stability (s)", ["Flag"] = "cc hub_rage_stability",
                ["Default"] = (_rxxhgb93otfst[5])["stability"], ["Min"] = (1918 - 1918),
                ["Max"] = 0.3, ["Decimals"] = (7819 + -7817), ["Suffix"] = "s",
                ["Callback"] = function(_r4ol9qu4x9xxc)
                    (_rxxhgb93otfst[5])["stability"] = _r4ol9qu4x9xxc
                end
            }
        );
        (_rxxhgb93otfst[2]):Slider(
            {
                ["Name"] = "shoot hold (frames)", ["Flag"] = "cc hub_rage_shootframes",
                ["Default"] = (_rxxhgb93otfst[5])["shootFrames"], ["Min"] = (47827 - 47826),
                ["Max"] = (48998 + -48993), ["Decimals"] = (7491 - 7491),
                ["Callback"] = function(_rrvb36li90p2h)
                    (_rxxhgb93otfst[5])["shootFrames"] = _rrvb36li90p2h
                end
            }
        );
        (_rxxhgb93otfst[2]):Toggle(
            {
                ["Name"] = "prioritize detected hackers", ["Flag"] = "cc hub_rage_prio_hackers",
                ["Default"] = (_rxxhgb93otfst[5])["prioritizeHackers"],
                ["Callback"] = function(_r5089hrpbowaa)
                    (_rxxhgb93otfst[5])["prioritizeHackers"] = _r5089hrpbowaa
                end
            }
        );
        (_rxxhgb93otfst[2]):Toggle(
            {
                ["Name"] = "finish low health", ["Flag"] = "cc hub_rage_finish",
                ["Default"] = (_rxxhgb93otfst[5])["finishLowHealth"],
                ["Callback"] = function(_r916l86vnbf5)
                    (_rxxhgb93otfst[5])["finishLowHealth"] = _r916l86vnbf5
                end
            }
        );
        (_rxxhgb93otfst[2]):Slider(
            {
                ["Name"] = "finish health %", ["Flag"] = "cc hub_rage_finish_pct",
                ["Default"] = (_rxxhgb93otfst[5])["finishHealthPercent"],
                ["Min"] = (48403 + -48393), ["Max"] = (33419 - 33319),
                ["Decimals"] = (7179 + -7179), ["Suffix"] = "%",
                ["Callback"] = function(_ry3s9wpvus1co)
                    (_rxxhgb93otfst[5])["finishHealthPercent"] = _ry3s9wpvus1co
                end
            }
        );
        (_rxxhgb93otfst[2]):Toggle(
            {
                ["Name"] = "punish reloads", ["Flag"] = "cc hub_rage_punish_reload",
                ["Default"] = (_rxxhgb93otfst[5])["punishReload"],
                ["Callback"] = function(_r2hdv4mph0fw6)
                    (_rxxhgb93otfst[5])["punishReload"] = _r2hdv4mph0fw6
                end
            }
        );
        (_rxxhgb93otfst[2]):Toggle(
            {
                ["Name"] = "counter deflect (katana)", ["Flag"] = "cc hub_rage_counter_deflect",
                ["Default"] = (_rxxhgb93otfst[5])["counterDeflect"],
                ["Callback"] = function(_r578h1dyj1y08)
                    (_rxxhgb93otfst[5])["counterDeflect"] = _r578h1dyj1y08
                end
            }
        );
        (_rxxhgb93otfst[2]):Toggle(
            {
                ["Name"] = "counter shield", ["Flag"] = "cc hub_rage_counter_shield",
                ["Default"] = (_rxxhgb93otfst[5])["counterShield"],
                ["Callback"] = function(_r2ajgeqc4wn1y)
                    (_rxxhgb93otfst[5])["counterShield"] = _r2ajgeqc4wn1y
                end
            }
        );
        (_rxxhgb93otfst[2]):Toggle(
            {
                ["Name"] = "evasive strafing", ["Flag"] = "cc hub_rage_evasion",
                ["Default"] = (_rxxhgb93otfst[5])["evasion"],
                ["Callback"] = function(_rghs9yphdjkh3)
                    (_rxxhgb93otfst[5])["evasion"] = _rghs9yphdjkh3
                end
            }
        );
        (_rxxhgb93otfst[2]):Slider(
            {
                ["Name"] = "evasion interval (s)", ["Flag"] = "cc hub_rage_evasion_iv",
                ["Default"] = (_rxxhgb93otfst[5])["evasionInterval"], ["Min"] = 0.08, ["Max"] = 0.8,
                ["Decimals"] = (37229 + -37227), ["Suffix"] = "s",
                ["Callback"] = function(_radhl1fn1jfwq)
                    (_rxxhgb93otfst[5])["evasionInterval"] = _radhl1fn1jfwq
                end
            }
        );
        (_rxxhgb93otfst[2]):Toggle(
            {
                ["Name"] = "auto ragebot loadout", ["Flag"] = "cc hub_rage_autoloadout",
                ["Default"] = (_rxxhgb93otfst[5])["autoLoadout"],
                ["Callback"] = function(_rdi6betbaeuyk)
                    (_rxxhgb93otfst[5])["autoLoadout"] = _rdi6betbaeuyk
                end
            }
        );
        (_rxxhgb93otfst[2]):Label(
            {
                ["Name"] = "Ragebot snaps to the head hitbox, spams semi/auto fire, quick-melees at point blank, slide-jumps non-stop, chain double-jumps and applies the item mods on every weapon. Turn it on manually here or set hacker detector action to 'rage'."
            }
        );
        (_rxxhgb93otfst[4]):Toggle(
            {
                ["Name"] = "use held weapon only", ["Flag"] = "cc hub_rage_useheld",
                ["Default"] = (_rxxhgb93otfst[5])["useHeld"],
                ["Callback"] = function(_rvyyij8ae8vny)
                    (_rxxhgb93otfst[5])["useHeld"] = _rvyyij8ae8vny
                end
            }
        );
        (_rxxhgb93otfst[4]):Dropdown(
            {
                ["Name"] = "on empty gun", ["Flag"] = "cc hub_rage_onempty",
                ["Items"] = {"SwapOrReload", "Swap", "Reload"},
                ["Default"] = (_rxxhgb93otfst[5])["onEmpty"],
                ["Callback"] = function(_rbj22wv2u8vox)
                    (_rxxhgb93otfst[5])["onEmpty"] = _rbj22wv2u8vox
                end
            }
        );
        (_rxxhgb93otfst[4]):Slider(
            {
                ["Name"] = "keep secondary inside", ["Flag"] = "cc hub_rage_keep_close",
                ["Default"] = (_rxxhgb93otfst[5])["preferHeldClose"], ["Min"] = (64861 + -64857),
                ["Max"] = (42526 + -42496), ["Decimals"] = (48737 + -48737), ["Suffix"] = " studs",
                ["Callback"] = function(_rg79uq612t8xl)
                    (_rxxhgb93otfst[5])["preferHeldClose"] = _rg79uq612t8xl
                end
            }
        );
        (_rxxhgb93otfst[4]):Slider(
            {
                ["Name"] = "swap to primary beyond", ["Flag"] = "cc hub_rage_swap_far",
                ["Default"] = (_rxxhgb93otfst[5])["preferGunBeyond"], ["Min"] = (54131 - 54123),
                ["Max"] = (61595 + -61535), ["Decimals"] = (59768 - 59768), ["Suffix"] = " studs",
                ["Callback"] = function(_r7fjchjl38hjs)
                    (_rxxhgb93otfst[5])["preferGunBeyond"] = _r7fjchjl38hjs
                end
            }
        );
        (_rxxhgb93otfst[4]):Toggle(
            {
                ["Name"] = "backstab aim (melee)", ["Flag"] = "cc hub_rage_backstab",
                ["Default"] = (_rxxhgb93otfst[5])["alwaysBackstab"],
                ["Callback"] = function(_rwc6eawybq07)
                    (_rxxhgb93otfst[5])["alwaysBackstab"] = _rwc6eawybq07
                end
            }
        );
        (_rxxhgb93otfst[4]):Button(
            {
                ["Name"] = "apply ragebot loadout now",
                ["Callback"] = function()
                    if ((type)(_rneymk9m4wxbk[56]) == "function") then
                        (_rneymk9m4wxbk[56])("manual")
                    end
                end
            }
        );
        (_rxxhgb93otfst[4]):Label(
            {
                ["Name"] = "rage loadout (owned + not banned): primary Shotgun / Wildcat / Sniper ... secondary Shorty / Revolver / Exogun ... melee Knife / Maul / Trowel / Chainsaw / Fists ... utility Medkit / Grenade."
            }
        );
        (_rxxhgb93otfst[3]):Toggle(
            {
                ["Name"] = "item mods master", ["Flag"] = "cc hub_rage_mods",
                ["Default"] = (_rxxhgb93otfst[5])["mods"],
                ["Callback"] = function(_r90hc2s1wpocp)
                    (_rxxhgb93otfst[5])["mods"] = _r90hc2s1wpocp;
                    (_rxxhgb93otfst[6])()
                end
            }
        );
        (_rxxhgb93otfst[3]):Toggle(
            {
                ["Name"] = "no spread", ["Flag"] = "cc hub_rage_nospread",
                ["Default"] = (_rxxhgb93otfst[5])["noSpread"],
                ["Callback"] = function(_riu7pbo5cwa4l)
                    (_rxxhgb93otfst[5])["noSpread"] = _riu7pbo5cwa4l;
                    (_rxxhgb93otfst[6])()
                end
            }
        );
        (_rxxhgb93otfst[3]):Toggle(
            {
                ["Name"] = "automatic fire", ["Flag"] = "cc hub_rage_auto",
                ["Default"] = (_rxxhgb93otfst[5])["automaticWeapon"],
                ["Callback"] = function(_rctf0h8h0ywat)
                    (_rxxhgb93otfst[5])["automaticWeapon"] = _rctf0h8h0ywat;
                    (_rxxhgb93otfst[6])()
                end
            }
        );
        (_rxxhgb93otfst[3]):Toggle(
            {
                ["Name"] = "unlimited double jumps", ["Flag"] = "cc hub_rage_inf_jumps",
                ["Default"] = (_rxxhgb93otfst[5])["infiniteDoubleJumps"],
                ["Callback"] = function(_rt3ix5tu5cu2i)
                    (_rxxhgb93otfst[5])["infiniteDoubleJumps"] = _rt3ix5tu5cu2i;
                    (_rxxhgb93otfst[6])()
                end
            }
        );
        (_rxxhgb93otfst[3]):Slider(
            {
                ["Name"] = "recoil %", ["Flag"] = "cc hub_rage_recoil",
                ["Default"] = (_rxxhgb93otfst[5])["recoilPct"], ["Min"] = (48335 + -48335),
                ["Max"] = (44823 - 44723), ["Decimals"] = (30751 - 30751), ["Suffix"] = "%",
                ["Callback"] = function(_rjuin4u89pv9c)
                    (_rxxhgb93otfst[5])["recoilPct"] = _rjuin4u89pv9c;
                    (_rxxhgb93otfst[6])()
                end
            }
        );
        (_rxxhgb93otfst[3]):Slider(
            {
                ["Name"] = "fire cooldown %", ["Flag"] = "cc hub_rage_firecd",
                ["Default"] = (_rxxhgb93otfst[5])["fireCooldownPct"], ["Min"] = (24691 + -24691),
                ["Max"] = (11196 + -11096), ["Decimals"] = (32101 + -32101), ["Suffix"] = "%",
                ["Callback"] = function(_rlxnbfakjawvy)
                    (_rxxhgb93otfst[5])["fireCooldownPct"] = _rlxnbfakjawvy;
                    (_rxxhgb93otfst[6])()
                end
            }
        );
        (_rxxhgb93otfst[3]):Slider(
            {
                ["Name"] = "aim speed %", ["Flag"] = "cc hub_rage_aimspeed",
                ["Default"] = (_rxxhgb93otfst[5])["aimSpeedPct"], ["Min"] = (37588 - 37488),
                ["Max"] = (33260 - 32760), ["Decimals"] = (41508 + -41508), ["Suffix"] = "%",
                ["Callback"] = function(_r8edezdkkak88)
                    (_rxxhgb93otfst[5])["aimSpeedPct"] = _r8edezdkkak88;
                    (_rxxhgb93otfst[6])()
                end
            }
        );
        (_rxxhgb93otfst[3]):Slider(
            {
                ["Name"] = "aim cooldown %", ["Flag"] = "cc hub_rage_aimcd",
                ["Default"] = (_rxxhgb93otfst[5])["aimCooldownPct"], ["Min"] = (46794 + -46793),
                ["Max"] = (25830 - 25730), ["Decimals"] = (29558 - 29558), ["Suffix"] = "%",
                ["Callback"] = function(_rjfmec7mgd70a)
                    (_rxxhgb93otfst[5])["aimCooldownPct"] = _rjfmec7mgd70a;
                    (_rxxhgb93otfst[6])()
                end
            }
        );
        (_rxxhgb93otfst[3]):Slider(
            {
                ["Name"] = "melee cooldown %", ["Flag"] = "cc hub_rage_meleecd",
                ["Default"] = (_rxxhgb93otfst[5])["meleeCooldownPct"], ["Min"] = (25895 - 25895),
                ["Max"] = (39077 + -38977), ["Decimals"] = (50330 - 50330), ["Suffix"] = "%",
                ["Callback"] = function(_rikpr9kui67mb)
                    (_rxxhgb93otfst[5])["meleeCooldownPct"] = _rikpr9kui67mb;
                    (_rxxhgb93otfst[6])()
                end
            }
        );
        (_rxxhgb93otfst[3]):Slider(
            {
                ["Name"] = "dash cooldown %", ["Flag"] = "cc hub_rage_dashcd",
                ["Default"] = (_rxxhgb93otfst[5])["dashCooldownPct"], ["Min"] = (61390 - 61390),
                ["Max"] = (58201 - 58101), ["Decimals"] = (36148 + -36148), ["Suffix"] = "%",
                ["Callback"] = function(_rqnnzp7a1qvcf)
                    (_rxxhgb93otfst[5])["dashCooldownPct"] = _rqnnzp7a1qvcf;
                    (_rxxhgb93otfst[6])()
                end
            }
        );
        (_rxxhgb93otfst[3]):Toggle(
            {
                ["Name"] = "extend melee range", ["Flag"] = "cc hub_rage_extend_melee",
                ["Default"] = (_rxxhgb93otfst[5])["extendMelee"],
                ["Callback"] = function(_rq5oi39j1zkka)
                    (_rxxhgb93otfst[5])["extendMelee"] = _rq5oi39j1zkka
                end
            }
        );
        (_rxxhgb93otfst[3]):Slider(
            {
                ["Name"] = "melee range +", ["Flag"] = "cc hub_rage_extend_range",
                ["Default"] = (_rxxhgb93otfst[5])["extendMeleeRange"], ["Min"] = (38701 + -38701),
                ["Max"] = (16975 + -16945), ["Decimals"] = (22690 - 22690), ["Suffix"] = " studs",
                ["Callback"] = function(_rtd1dhcuiwhd2)
                    (_rxxhgb93otfst[5])["extendMeleeRange"] = _rtd1dhcuiwhd2
                end
            }
        );
        (_rxxhgb93otfst[3]):Label(
            {
                ["Name"] = "Item mods are applied to your equipped items every 0.25s while the ragebot is active and restored when it turns off. 0% cooldown / recoil = completely removed; aim speed 500% = instant ADS."
            }
        )
    end;
    (_rneymk9m4wxbk[1])["getHackerState"] = function(_rd6v8al8kgsqd)
        local _rmvr3k3a2pg79 = (_rneymk9m4wxbk[122])[_rd6v8al8kgsqd];
        if (not _rmvr3k3a2pg79) then
            _rmvr3k3a2pg79 = {
                ["Player"] = _rd6v8al8kgsqd, ["LastPos"] = nil, ["SpeedTime"] = (22944 + -22944),
                ["LastCheck"] = (11523 - 11523)
            };
            (_rneymk9m4wxbk[122])[_rd6v8al8kgsqd] = _rmvr3k3a2pg79
        end;
        return _rmvr3k3a2pg79
    end;
    (_rneymk9m4wxbk[1])["getPitchFromFighter"] = function(_r84cx33rf0j6x)
        local _ra8x49g1f8lv2, _r2wkw2yx7px77 = (pcall)(
            function()
                local _rtvso7mewnigz = (rawget)(_r84cx33rf0j6x, "Data");
                return (_rtvso7mewnigz and (rawget)(_rtvso7mewnigz, "CameraRotation"))
            end
        );
        if (_ra8x49g1f8lv2 and ((typeof)(_r2wkw2yx7px77) == "Vector2")) then
            return (_r2wkw2yx7px77)["X"]
        end;
        return nil
    end;
    (_rneymk9m4wxbk[1])["findFighterForPlayer"] = function(_rrlw1mekoj76m)
        local _rxqk1312qxje7 = _rneymk9m4wxbk[53];
        if ((type)(_rxqk1312qxje7) ~= "table") then
            return nil
        end;
        local function _rzamt63dimdbu(_r6vcvnpj4uhry)
            local _rbvull77rc30x = (rawget)(_r6vcvnpj4uhry, "Player");
            if _rbvull77rc30x then
                return _rbvull77rc30x
            end;
            local _rxd05cagi490s = (rawget)(_r6vcvnpj4uhry, "Entity");
            local _rrfenhp26i8st = (_rxd05cagi490s and (rawget)(_rxd05cagi490s, "Model"));
            return ((_rrfenhp26i8st and (_rneymk9m4wxbk[4]):GetPlayerFromCharacter(_rrfenhp26i8st)) or nil)
        end;
        local _raygbpr6jbl1i = (rawget)(_rxqk1312qxje7, "_player_to_fighter");
        if ((type)(_raygbpr6jbl1i) == "table") then
            for _r987j1khvfz83, _rxs3sbg9qz07f in (pairs)(_raygbpr6jbl1i) do
                if ((_rzamt63dimdbu)(_rxs3sbg9qz07f) == _rrlw1mekoj76m) then
                    return _rxs3sbg9qz07f
                end
            end
        end;
        local _rqh144davrof1 = (rawget)(_rxqk1312qxje7, "Objects");
        if ((type)(_rqh144davrof1) == "table") then
            for _rp72nqt4ucszc, _r76r341237lj5 in (pairs)(_rqh144davrof1) do
                if ((_rzamt63dimdbu)(_r76r341237lj5) == _rrlw1mekoj76m) then
                    return _r76r341237lj5
                end
            end
        end;
        return nil
    end;
    _rneymk9m4wxbk[134] = (29724 - 29724);
    (_rneymk9m4wxbk[1])["isInMatchNow"] = function()
        if _rneymk9m4wxbk[52] then
            local _rpa9w1zp7m0at, _r9odw5cmht82s = (pcall)(
                function()
                    return (_rneymk9m4wxbk[52]):GetDuel(_rneymk9m4wxbk[11])
                end
            );
            if (_rpa9w1zp7m0at and _r9odw5cmht82s) then
                local _rtazzzklmw3ww, _rglojiz4wd81d = (pcall)(
                    function()
                        return (_r9odw5cmht82s):Get("Status")
                    end
                );
                if (not ((_rtazzzklmw3ww and (_rglojiz4wd81d == "GameOver")))) then
                    return true
                end
            end;
            local _rc9ri0rq0zkzw = (rawget)(_rneymk9m4wxbk[52], "Objects");
            if ((type)(_rc9ri0rq0zkzw) == "table") then
                for _ryxtg7swdc2al, _r4dhux3bupcc5 in (pairs)(_rc9ri0rq0zkzw) do
                    if ((rawget)(_r4dhux3bupcc5, "LocalDueler") or (rawget)(
                        _r4dhux3bupcc5, "LocalFighter"
                    )) then
                        local _re4tb2a4ut639, _roivbok192nj1 = (pcall)(
                            function()
                                return (_r4dhux3bupcc5):Get("Status")
                            end
                        );
                        if (not ((_re4tb2a4ut639 and (_roivbok192nj1 == "GameOver")))) then
                            return true
                        end
                    end
                end
            end
        end;
        return false
    end;
    (_rneymk9m4wxbk[1])["inMatchStable"] = function()
        if (not ((_rneymk9m4wxbk[1])["isInMatchNow"])()) then
            _rneymk9m4wxbk[134] = (4312 + -4312);
            return false
        end;
        local _rq7kkdd8ow7q3 = ((os)["clock"])();
        if (_rneymk9m4wxbk[134] == (63005 + -63005)) then
            _rneymk9m4wxbk[134] = _rq7kkdd8ow7q3
        end;
        return (((_rq7kkdd8ow7q3 - _rneymk9m4wxbk[134])) >= (10852 - 10847))
    end;
    _rneymk9m4wxbk[135] = function(_rlev78nr45uct, _rpuhvpp46wv3)
        if ((not _rlev78nr45uct) or (_rlev78nr45uct == _rneymk9m4wxbk[11])) then
            return
        end;
        local _rd34t2y6nqgwx = ((tostring)((_rlev78nr45uct)["UserId"]) .. (":" .. (tostring)(
            _rneymk9m4wxbk[118]
        )));
        if (_rneymk9m4wxbk[121])[_rd34t2y6nqgwx] then
            return
        end;
        (_rneymk9m4wxbk[121])[_rd34t2y6nqgwx] = true;
        ((_rneymk9m4wxbk[1])["hackerTagged"])[(_rlev78nr45uct)["UserId"]] = true;
        if _rneymk9m4wxbk[133] then
            (_rneymk9m4wxbk[133]):SetText(
                ("detected: " .. ((_rlev78nr45uct)["Name"] .. (" (" .. (_rpuhvpp46wv3 .. ")"))))
            )
        end;
        (_rneymk9m4wxbk[99])(
            _rneymk9m4wxbk[118],
            ("hacker " .. ((_rlev78nr45uct)["Name"] .. (" (" .. (_rpuhvpp46wv3 .. ")"))))
        )
    end;
    (_rneymk9m4wxbk[1])["checkPlayerHacker"] = function(_rt6ddijaed0eg, _ras8rhlw7pzq0)
        if (((not _rneymk9m4wxbk[117]) or (not _rt6ddijaed0eg)) or (_rt6ddijaed0eg == _rneymk9m4wxbk[11])) then
            return
        end;
        local _rf4gwt0jiv9au = ((_rneymk9m4wxbk[1])["getHackerState"])(_rt6ddijaed0eg);
        if (not ((_rneymk9m4wxbk[1])["inMatchStable"])()) then
            (_rf4gwt0jiv9au)["LastPos"] = nil;
            (_rf4gwt0jiv9au)["SpeedTime"] = (32822 - 32822);
            (_rf4gwt0jiv9au)["LastCheck"] = ((os)["clock"])();
            return
        end;
        (_rf4gwt0jiv9au)["LastCheck"] = ((os)["clock"])();
        local _r35onhkls5n3h = ((_rneymk9m4wxbk[1])["findFighterForPlayer"])(_rt6ddijaed0eg);
        if _r35onhkls5n3h then
            local _rbbkww3swc24g = ((_rneymk9m4wxbk[1])["getPitchFromFighter"])(_r35onhkls5n3h);
            if (((typeof)(_rbbkww3swc24g) == "number") and (((math)["abs"])(_rbbkww3swc24g) > (_rneymk9m4wxbk[1])["hackerPitchLimit"])) then
                (_rneymk9m4wxbk[135])(_rt6ddijaed0eg, "invalid camera pitch");
                return
            end
        end;
        local _rtwg37qxc74zm = (_rt6ddijaed0eg)["Character"];
        local _rcr96vbac3a4 = (_rtwg37qxc74zm and (_rtwg37qxc74zm):FindFirstChild(
            "HumanoidRootPart"
        ));
        local _re0fj7jxhg9du = (_rtwg37qxc74zm and (_rtwg37qxc74zm):FindFirstChildOfClass(
            "Humanoid"
        ));
        if (((not _rcr96vbac3a4) or (not _re0fj7jxhg9du)) or ((_re0fj7jxhg9du)["Health"] <= (31528 - 31528))) then
            (_rf4gwt0jiv9au)["LastPos"] = nil;
            (_rf4gwt0jiv9au)["SpeedTime"] = (46697 - 46697);
            return
        end;
        local _r4t2ct0teusr3 = (_rcr96vbac3a4)["Position"];
        if ((_rf4gwt0jiv9au)["LastPos"] and (_ras8rhlw7pzq0 > (42492 + -42492))) then
            local _r9v8nspzxux7 = (_r4t2ct0teusr3 - (_rf4gwt0jiv9au)["LastPos"]);
            local _r7ctwo75m9t4e = (((Vector3)["new"])(
                (_r9v8nspzxux7)["X"], (45436 + -45436), (_r9v8nspzxux7)["Z"]
            ))["Magnitude"];
            if (_r7ctwo75m9t4e > (32282 + -32242)) then
                (_rf4gwt0jiv9au)["LastPos"] = _r4t2ct0teusr3;
                (_rf4gwt0jiv9au)["SpeedTime"] = (59047 + -59047);
                return
            end;
            local _rsbbqe49r0w4s = (_r7ctwo75m9t4e / _ras8rhlw7pzq0);
            local _r4fjb6lbul5s8 = ((_re0fj7jxhg9du)["WalkSpeed"] or (49377 - 49361));
            local _rkqg21s6y6gn8 = ((math)["max"])(
                _rneymk9m4wxbk[119], (_r4fjb6lbul5s8 * (21545 - 21537)), (22042 + -21822)
            );
            if ((_rsbbqe49r0w4s > _rkqg21s6y6gn8) and (_r7ctwo75m9t4e > (48225 + -48223))) then
                (_rf4gwt0jiv9au)["SpeedTime"] += _ras8rhlw7pzq0;
                if ((_rf4gwt0jiv9au)["SpeedTime"] >= ((math)["max"])(_rneymk9m4wxbk[120], 0.75)) then
                    (_rneymk9m4wxbk[135])(
                        _rt6ddijaed0eg, ("speed " .. (tostring)(((math)["floor"])(_rsbbqe49r0w4s)))
                    );
                    (_rf4gwt0jiv9au)["SpeedTime"] = (59348 - 59348)
                end
            else
                (_rf4gwt0jiv9au)["SpeedTime"] = (7124 - 7124)
            end
        end;
        (_rf4gwt0jiv9au)["LastPos"] = _r4t2ct0teusr3
    end;
    _rneymk9m4wxbk[136] = function(_rg2t0zib5k5vx)
        if (((not _rneymk9m4wxbk[110]) or (not _rg2t0zib5k5vx)) or (_rg2t0zib5k5vx == _rneymk9m4wxbk[11])) then
            return
        end;
        local _ra3jsletau27n = ((_rneymk9m4wxbk[1])["getPlayerStats"])(_rg2t0zib5k5vx);
        local _rpn34v0x27bhn = {};
        if ((_rneymk9m4wxbk[112] > (9856 - 9856)) and ((_ra3jsletau27n)["Level"] >= _rneymk9m4wxbk[112])) then
            (_rpn34v0x27bhn)[((#_rpn34v0x27bhn) + (15098 - 15097))] = ("level " .. (_ra3jsletau27n)["Level"])
        end;
        if ((_rneymk9m4wxbk[113] > (51037 + -51037)) and ((_ra3jsletau27n)["Elo"] >= _rneymk9m4wxbk[113])) then
            (_rpn34v0x27bhn)[((#_rpn34v0x27bhn) + (32106 - 32105))] = ("elo " .. (_ra3jsletau27n)["Elo"])
        end;
        if ((_rneymk9m4wxbk[114] > (42069 + -42069)) and ((_ra3jsletau27n)["Winstreak"] >= _rneymk9m4wxbk[114])) then
            (_rpn34v0x27bhn)[((#_rpn34v0x27bhn) + (2913 + -2912))] = ("streak " .. (_ra3jsletau27n)["Winstreak"])
        end;
        if ((_rneymk9m4wxbk[115] > (38524 + -38524)) and ((_ra3jsletau27n)["Wins"] >= _rneymk9m4wxbk[115])) then
            (_rpn34v0x27bhn)[((#_rpn34v0x27bhn) + (41769 + -41768))] = ("wins " .. (_ra3jsletau27n)["Wins"])
        end;
        if ((#_rpn34v0x27bhn) == (2794 - 2794)) then
            return
        end;
        local _rpqv7v39fi958 = ((table)["concat"])(_rpn34v0x27bhn, ",");
        local _r3atla8hx9oeq = ((tostring)((_rg2t0zib5k5vx)["UserId"]) .. (":" .. (_rpqv7v39fi958 .. (":" .. (tostring)(
            _rneymk9m4wxbk[111]
        )))));
        if (_rneymk9m4wxbk[116])[_r3atla8hx9oeq] then
            return
        end;
        (_rneymk9m4wxbk[116])[_r3atla8hx9oeq] = true;
        local _ry1hlu6w6sthb = ((_rg2t0zib5k5vx)["Name"] .. (" matched " .. _rpqv7v39fi958));
        if _rneymk9m4wxbk[127] then
            (_rneymk9m4wxbk[127]):SetText(("matched: " .. _ry1hlu6w6sthb))
        end;
        (_rneymk9m4wxbk[99])(_rneymk9m4wxbk[111], _ry1hlu6w6sthb)
    end;
    _rneymk9m4wxbk[137] = {"skip", "leave"};
    _rneymk9m4wxbk[138] = (_rneymk9m4wxbk[28])("pickerWords");
    if ((type)(_rneymk9m4wxbk[138]) == "table") then
        local _rvy2sltmebgue = {};
        _rvy2sltmebgue[1] = {};
        for _r34svptkqnczx, _r8rupww8jqgp0 in (ipairs)(_rneymk9m4wxbk[138]) do
            local _rla9tmq850dfj = {};
            _rla9tmq850dfj[1] = (_rneymk9m4wxbk[43])(_r8rupww8jqgp0);
            if (_rla9tmq850dfj[1] ~= "") then
                (_rvy2sltmebgue[1])[((#_rvy2sltmebgue[1]) + (27500 + -27499))] = _rla9tmq850dfj[1]
            end
        end;
        if ((#_rvy2sltmebgue[1]) > (11875 - 11875)) then
            _rneymk9m4wxbk[137] = _rvy2sltmebgue[1]
        end
    end;
    (_rneymk9m4wxbk[1])["pickerDefaultText"] = ((table)["concat"])(_rneymk9m4wxbk[137], ", ");
    _rneymk9m4wxbk[58] = function(_rgq0oq39cz2ve)
        local _rccbc6p7g3u7j = {};
        for _ru31izfj4sjqc in ((string)["gmatch"])((tostring)((_rgq0oq39cz2ve or "")), "[^,]+") do
            _ru31izfj4sjqc = (_ru31izfj4sjqc):match("^%s*(.-)%s*$");
            _ru31izfj4sjqc = (_rneymk9m4wxbk[43])(_ru31izfj4sjqc);
            if (_ru31izfj4sjqc ~= "") then
                ((table)["insert"])(_rccbc6p7g3u7j, _ru31izfj4sjqc)
            end
        end;
        _rneymk9m4wxbk[137] = _rccbc6p7g3u7j;
        if _rneymk9m4wxbk[139] then
            (_rneymk9m4wxbk[139]):SetText(
                ("Tracking " .. ((#_rccbc6p7g3u7j) .. (" word(s): " .. ((table)["concat"])(
                    _rccbc6p7g3u7j, ", "
                ))))
            )
        end;
        return (#_rccbc6p7g3u7j)
    end;
    _rneymk9m4wxbk[140] = (_rneymk9m4wxbk[88]):Textbox(
        {
            ["Name"] = "words", ["Flag"] = "cc hub_picker_words",
            ["Default"] = (_rneymk9m4wxbk[1])["pickerDefaultText"],
            ["Placeholder"] = "skip, leave, continue", ["Finished"] = true,
            ["Callback"] = function(_rojf83bohdckz)
                (_rneymk9m4wxbk[58])(_rojf83bohdckz)
            end
        }
    );
    _rneymk9m4wxbk[141] = (_rneymk9m4wxbk[88]):Toggle(
        {
            ["Name"] = "picker enabled", ["Flag"] = "cc hub_picker_enabled",
            ["Default"] = _rneymk9m4wxbk[89],
            ["Callback"] = function(_riyilva8kiypp)
                _rneymk9m4wxbk[89] = _riyilva8kiypp
            end
        }
    );
    (_rneymk9m4wxbk[88]):Button(
        {
            ["Name"] = "apply words",
            ["Callback"] = function()
                local _rvjg2tml2fpm1 = (_rneymk9m4wxbk[58])((_rneymk9m4wxbk[140])["Value"]);
                (_rneymk9m4wxbk[3]):Notification(
                    {["Name"] = ("tracking " .. (_rvjg2tml2fpm1 .. " word(s)")), ["Time"] = (47991 + -47989)}
                )
            end
        }
    );
    _rneymk9m4wxbk[139] = (_rneymk9m4wxbk[88]):Label(
        {
            ["Name"] = ("tracking " .. ((#_rneymk9m4wxbk[137]) .. (" word(s): " .. ((table)["concat"])(
                _rneymk9m4wxbk[137], ", "
            ))))
        }
    );
    ((_rneymk9m4wxbk[1])["pickInfoSec"]):Label(
        {["Name"] = "Clicks visible result buttons whose text matches any tracked word."}
    );
    ((_rneymk9m4wxbk[1])["pickInfoSec"]):Label(
        {["Name"] = "Lower-listed words win when several buttons are visible."}
    );
    _rneymk9m4wxbk[142] = (_rneymk9m4wxbk[67]):Section(
        {["Name"] = "auto map picker", ["Side"] = (39931 + -39929)}
    );
    (_rneymk9m4wxbk[1])["safeRequire"] = function(_rp2fuu8rfneyr)
        if ((typeof)(_rp2fuu8rfneyr) ~= "Instance") then
            return nil
        end;
        local _rdihb1z2kge, _rfzm2lvyi9lva = false, nil;
        if (((type)(setthreadidentity) == "function") and ((type)(getthreadidentity) == "function")) then
            local _ryj3svxx9ihhg, _rj4orp12lzq3s = (pcall)(getthreadidentity);
            if _ryj3svxx9ihhg then
                _rdihb1z2kge = true;
                _rfzm2lvyi9lva = _rj4orp12lzq3s;
                (pcall)(setthreadidentity, (37494 - 37492))
            end
        end;
        local _rqbq5p8hh92bt, _rj0fmjfsy75kk = (pcall)(require, _rp2fuu8rfneyr);
        if _rdihb1z2kge then
            (pcall)(setthreadidentity, _rfzm2lvyi9lva)
        end;
        if _rqbq5p8hh92bt then
            return _rj0fmjfsy75kk
        end;
        return nil
    end;
    (_rneymk9m4wxbk[1])["FALLBACK_MAPS"] = {
        "Arena", "Backrooms", "Big Backrooms", "Battleground", "Bridge", "Clash", "Construction",
        "Delta", "Docks", "Iceberg", "Legacy Docks", "Onyx", "Big Onyx", "Splash", "Studio",
        "Village", "Westown"
    };
    do
        local _r6n7u8tt2n15a = {{}, {}};
        _rneymk9m4wxbk[143] = _r6n7u8tt2n15a[1];
        _rneymk9m4wxbk[144] = _r6n7u8tt2n15a[2]
    end;
    _rneymk9m4wxbk[146] = function(_r5h2fylbshdm)
        _r5h2fylbshdm = (tostring)((_r5h2fylbshdm or ""));
        if ((_r5h2fylbshdm == "") or (_rneymk9m4wxbk[144])[_r5h2fylbshdm]) then
            return false
        end;
        (_rneymk9m4wxbk[144])[_r5h2fylbshdm] = true;
        (_rneymk9m4wxbk[143])[((#_rneymk9m4wxbk[143]) + (50868 - 50867))] = _r5h2fylbshdm;
        return true
    end;
    _rneymk9m4wxbk[147] = function()
        local _ranfmysuom29o = (18520 - 18520);
        local _rreq9p5ch3kvs = (_rneymk9m4wxbk[5]):FindFirstChild("Modules");
        local _r2z9qthtqtpz3 = (_rreq9p5ch3kvs and (_rreq9p5ch3kvs):FindFirstChild("DuelLibrary"));
        local _r6w9g3hb66zfj = ((_rneymk9m4wxbk[1])["safeRequire"])(_r2z9qthtqtpz3);
        if ((type)(_r6w9g3hb66zfj) == "table") then
            local _rems884babgqh = (_r6w9g3hb66zfj)["MapOrder"];
            if (((type)(_rems884babgqh) ~= "table") and ((type)(
                (_r6w9g3hb66zfj)["GetReleasedMapOrder"]
            ) == "function")) then
                local _rwiymszq80otd, _r52kjfltjnf7j = (pcall)(
                    (_r6w9g3hb66zfj)["GetReleasedMapOrder"]
                );
                if _rwiymszq80otd then
                    _rems884babgqh = _r52kjfltjnf7j
                end
            end;
            if ((type)(_rems884babgqh) == "table") then
                for _rs133ymtniyoj, _rbzjw4eswe71 in (ipairs)(_rems884babgqh) do
                    if (_rneymk9m4wxbk[146])(_rbzjw4eswe71) then
                        _ranfmysuom29o += (44684 + -44683)
                    end
                end
            end;
            if ((type)((_r6w9g3hb66zfj)["Maps"]) == "table") then
                local _rk6rvguiszwqc = {};
                for _rz0kyz0jijyw5 in (pairs)((_r6w9g3hb66zfj)["Maps"]) do
                    (_rk6rvguiszwqc)[((#_rk6rvguiszwqc) + (50999 - 50998))] = (tostring)(
                        _rz0kyz0jijyw5
                    )
                end;
                ((table)["sort"])(_rk6rvguiszwqc);
                for _rhftp1iu7ju9k, _rh890uedvl3dr in (ipairs)(_rk6rvguiszwqc) do
                    if (_rneymk9m4wxbk[146])(_rh890uedvl3dr) then
                        _ranfmysuom29o += (58123 + -58122)
                    end
                end
            end
        end;
        if ((#_rneymk9m4wxbk[143]) == (53946 - 53946)) then
            for _rcmf0jf11jn03, _rxc6g989sd9zb in (ipairs)((_rneymk9m4wxbk[1])["FALLBACK_MAPS"]) do
                (_rneymk9m4wxbk[146])(_rxc6g989sd9zb)
            end
        end;
        return _ranfmysuom29o
    end;
    (_rneymk9m4wxbk[147])();
    _rneymk9m4wxbk[148] = (_rneymk9m4wxbk[28])("customMaps");
    if ((type)(_rneymk9m4wxbk[148]) == "table") then
        for _rqq42c3bm7wca, _r8h7pb9mi5mxd in (ipairs)(_rneymk9m4wxbk[148]) do
            (_rneymk9m4wxbk[146])(_r8h7pb9mi5mxd)
        end
    end;
    _rneymk9m4wxbk[150] = (_rneymk9m4wxbk[28])("map");
    if (((type)(_rneymk9m4wxbk[150]) == "string") and (_rneymk9m4wxbk[144])[_rneymk9m4wxbk[150]]) then
        _rneymk9m4wxbk[149] = _rneymk9m4wxbk[150]
    elseif (_rneymk9m4wxbk[144])["Arena"] then
        _rneymk9m4wxbk[149] = "Arena"
    else
        _rneymk9m4wxbk[149] = (_rneymk9m4wxbk[143])[(4369 + -4368)]
    end;
    _rneymk9m4wxbk[151] = false;
    _rneymk9m4wxbk[152] = (_rneymk9m4wxbk[28])("autoMap");
    if (_rneymk9m4wxbk[152] ~= nil) then
        _rneymk9m4wxbk[151] = (_rneymk9m4wxbk[152] == true)
    end;
    _rneymk9m4wxbk[145] = (_rneymk9m4wxbk[142]):Dropdown(
        {
            ["Name"] = "map", ["Flag"] = "cc hub_map_choice", ["Items"] = _rneymk9m4wxbk[143],
            ["Default"] = _rneymk9m4wxbk[149],
            ["Callback"] = function(_rszwjk6aav3w)
                _rneymk9m4wxbk[149] = _rszwjk6aav3w;
                if _rneymk9m4wxbk[153] then
                    (_rneymk9m4wxbk[153]):SetText(("map: " .. (tostring)(_rszwjk6aav3w)))
                end
            end
        }
    );
    (_rneymk9m4wxbk[1])["mapToggle"] = (_rneymk9m4wxbk[142]):Toggle(
        {
            ["Name"] = "auto pick map", ["Flag"] = "cc hub_map_auto",
            ["Default"] = _rneymk9m4wxbk[151],
            ["Callback"] = function(_rhwe5ajlsffj2)
                _rneymk9m4wxbk[151] = _rhwe5ajlsffj2;
                if (_rhwe5ajlsffj2 and _rneymk9m4wxbk[153]) then
                    (_rneymk9m4wxbk[153]):SetText(("map: " .. (tostring)(_rneymk9m4wxbk[149])))
                end
            end
        }
    );
    _rneymk9m4wxbk[154] = (_rneymk9m4wxbk[142]):Textbox(
        {
            ["Name"] = "custom map name", ["Flag"] = "cc hub_map_custom",
            ["Placeholder"] = "e.g. Arena", ["Finished"] = true
        }
    );
    (_rneymk9m4wxbk[142]):Button(
        {
            ["Name"] = "add custom map",
            ["Callback"] = function()
                local _r23c9ycffr1c = (((tostring)(((_rneymk9m4wxbk[154])["Value"] or ""))):match(
                    "^%s*(.-)%s*$"
                ) or "");
                if (_r23c9ycffr1c == "") then
                    (_rneymk9m4wxbk[3]):Notification(
                        {["Name"] = "enter a map name first", ["Time"] = (11752 - 11750)}
                    );
                    return
                end;
                local _rdkplbk5eh647 = false;
                for _r39e5cabae2mw, _rbt0kf12tcmb6 in (ipairs)(_rneymk9m4wxbk[143]) do
                    if ((_rneymk9m4wxbk[43])(_rbt0kf12tcmb6) == (_rneymk9m4wxbk[43])(_r23c9ycffr1c)) then
                        _rdkplbk5eh647 = true;
                        _r23c9ycffr1c = _rbt0kf12tcmb6;
                        break
                    end
                end;
                if (not _rdkplbk5eh647) then
                    (_rneymk9m4wxbk[146])(_r23c9ycffr1c)
                end;
                (_rneymk9m4wxbk[145]):Refresh(_rneymk9m4wxbk[143]);
                (_rneymk9m4wxbk[145]):Set(_r23c9ycffr1c);
                _rneymk9m4wxbk[149] = _r23c9ycffr1c;
                (_rneymk9m4wxbk[154]):Set("");
                if _rneymk9m4wxbk[153] then
                    (_rneymk9m4wxbk[153]):SetText(("map: " .. _r23c9ycffr1c))
                end;
                (_rneymk9m4wxbk[3]):Notification(
                    {["Name"] = ("map added: " .. _r23c9ycffr1c), ["Time"] = (62469 + -62467)}
                )
            end
        }
    );
    _rneymk9m4wxbk[153] = (_rneymk9m4wxbk[142]):Label(
        {
            ["Name"] = ("map: " .. (_rneymk9m4wxbk[149] .. (" (" .. ((#_rneymk9m4wxbk[143]) .. " available)"))))
        }
    );
    (_rneymk9m4wxbk[142]):Label(
        {["Name"] = "Reads the game's map list, so newly released maps appear here automatically."}
    );
    (_rneymk9m4wxbk[142]):Label(
        {["Name"] = "When the map vote opens, this clicks the map you chose."}
    );
    ((task)["spawn"])(
        function()
            while (_rneymk9m4wxbk[38])() do
                ((task)["wait"])((31521 + -31501));
                if (_rneymk9m4wxbk[38])() then
                    local _rqb9cxugpfwoe = (_rneymk9m4wxbk[147])();
                    if ((_rqb9cxugpfwoe > (62358 + -62358)) and _rneymk9m4wxbk[145]) then
                        (_rneymk9m4wxbk[145]):Refresh(_rneymk9m4wxbk[143]);
                        if (_rneymk9m4wxbk[144])[_rneymk9m4wxbk[149]] then
                            (_rneymk9m4wxbk[145]):Set(_rneymk9m4wxbk[149])
                        end;
                        (_rneymk9m4wxbk[153]):SetText(
                            ("map: " .. ((tostring)(_rneymk9m4wxbk[149]) .. (" (" .. ((#_rneymk9m4wxbk[143]) .. " available)"))))
                        );
                        (_rneymk9m4wxbk[3]):Notification(
                            {["Name"] = (_rqb9cxugpfwoe .. " new map(s) added to picker"), ["Time"] = (34754 - 34751)}
                        )
                    end
                end
            end
        end
    );
    do
        local _rv1t94md82z0v = {};
        _rv1t94md82z0v[1] = function()
            local _rdqv6qgsfwa9k = (_rneymk9m4wxbk[63]):Page({["Name"] = "extras"});
            local _r9n1zwsy9ot19 = (_rdqv6qgsfwa9k):Section(
                {["Name"] = "device spoofer", ["Side"] = (18693 - 18692)}
            );
            local _rm2eqjipjxyv3 = (_rdqv6qgsfwa9k):Section(
                {["Name"] = "auto join", ["Side"] = (42474 - 42473)}
            );
            local _rd5cpxbtq9kvi = (_rdqv6qgsfwa9k):Section(
                {["Name"] = "ranked auto ban", ["Side"] = (64410 - 64408)}
            );
            local function _rm11m5ewgbgo(_rpd8y12c3u15b)
                if (((type)(_rpd8y12c3u15b) ~= "table") or ((#_rpd8y12c3u15b) == (48489 - 48489))) then
                    return "none"
                end;
                local _ryw68bceehzj8 = {};
                for _rp60fywe751pc = (25628 + -25627), ((math)["min"])(
                    (#_rpd8y12c3u15b), (2340 + -2332)
                ) do
                    (_ryw68bceehzj8)[_rp60fywe751pc] = (_rpd8y12c3u15b)[_rp60fywe751pc]
                end;
                local _rcnfdok2prv67 = ((table)["concat"])(_ryw68bceehzj8, " > ");
                if ((#_rpd8y12c3u15b) > (65122 - 65114)) then
                    _rcnfdok2prv67 = (_rcnfdok2prv67 .. (" > ... (+" .. ((((#_rpd8y12c3u15b) - (5608 - 5600))) .. " more)")))
                end;
                return _rcnfdok2prv67
            end;
            (_rneymk9m4wxbk[31])["priorityText"] = _rm11m5ewgbgo;
            local _rw19oq252sa8w = (_r9n1zwsy9ot19):Label(
                {["Name"] = ((_rylxhztgg3csa[5])["UNREVENGED_DEVICE_STATUS"] or "spoofer off")}
            );
            local _r25pw0q32lyb1 = (_r9n1zwsy9ot19):Dropdown(
                {
                    ["Name"] = "spoof device", ["Flag"] = "cc hub_device_spoof",
                    ["Items"] = (_rneymk9m4wxbk[31])["options"],
                    ["Default"] = (_rneymk9m4wxbk[31])["mode"],
                    ["Callback"] = function(_r56ckf24vb9lc)
                        ((_rneymk9m4wxbk[31])["setMode"])(_r56ckf24vb9lc);
                        if _rw19oq252sa8w then
                            (_rw19oq252sa8w):SetText(
                                ((_rylxhztgg3csa[5])["UNREVENGED_DEVICE_STATUS"] or "spoofer off")
                            )
                        end
                    end
                }
            );
            (_rneymk9m4wxbk[31])["deviceStatus"] = _rw19oq252sa8w;
            (_rneymk9m4wxbk[31])["deviceDrop"] = _r25pw0q32lyb1;
            (_r9n1zwsy9ot19):Button(
                {
                    ["Name"] = "apply spoof",
                    ["Callback"] = function()
                        ((_rneymk9m4wxbk[31])["setMode"])(((_r25pw0q32lyb1)["Value"] or "off"));
                        if _rw19oq252sa8w then
                            (_rw19oq252sa8w):SetText(
                                ((_rylxhztgg3csa[5])["UNREVENGED_DEVICE_STATUS"] or "icon spoof off")
                            )
                        end
                    end
                }
            );
            (_r9n1zwsy9ot19):Button(
                {
                    ["Name"] = "restore device",
                    ["Callback"] = function()
                        ((_rneymk9m4wxbk[31])["setMode"])("off");
                        (_r25pw0q32lyb1):Set("off");
                        if _rw19oq252sa8w then
                            (_rw19oq252sa8w):SetText(
                                ((_rylxhztgg3csa[5])["UNREVENGED_DEVICE_STATUS"] or "icon spoof off")
                            )
                        end
                    end
                }
            );
            (_r9n1zwsy9ot19):Label(
                {
                    ["Name"] = "changes only the player-list device icon (your Controls value). does NOT change real controls/input."
                }
            );
            (_rneymk9m4wxbk[31])["autoJoin"] = ((_rneymk9m4wxbk[28])("autoJoinMatch") == true);
            local _r6qennd6ces2y = (_rneymk9m4wxbk[5]):FindFirstChild("Remotes");
            local _rwl47dm5b2mte = (_r6qennd6ces2y and (_r6qennd6ces2y):FindFirstChild("Arcade"));
            local _req24xmcd4rxj = (_rwl47dm5b2mte and (_rwl47dm5b2mte):FindFirstChild("Join"));
            local _rk01fwikzschf;
            (pcall)(
                function()
                    local _r8w5r7iii1bbc = (_rneymk9m4wxbk[5]):FindFirstChild("Modules");
                    local _rem44jm70nzsg = (_r8w5r7iii1bbc and (_r8w5r7iii1bbc):FindFirstChild(
                        "CONSTANTS"
                    ));
                    if _rem44jm70nzsg then
                        _rk01fwikzschf = (require)(_rem44jm70nzsg)
                    end
                end
            );
            local function _rko6smj4hvpep()
                return (((type)(_rk01fwikzschf) == "table") and ((_rk01fwikzschf)["IS_ARCADE_SERVER"] == true))
            end;
            local function _ri7kf1shwt3eg()
                local function _r823yvw4egou4(_ruoh1cl577j21)
                    if (not _ruoh1cl577j21) then
                        return false
                    end;
                    local _rdg0h81audmbx, _r7rhpq8q8e145 = (pcall)(
                        function()
                            return (_ruoh1cl577j21):Get("Status")
                        end
                    );
                    return (not ((_rdg0h81audmbx and (_r7rhpq8q8e145 == "GameOver"))))
                end;
                if _rneymk9m4wxbk[52] then
                    local _rn3kurq9un8cm, _r3e82dpee65kl = (pcall)(
                        function()
                            return (_rneymk9m4wxbk[52]):GetDuel(_rneymk9m4wxbk[11])
                        end
                    );
                    if (_rn3kurq9un8cm and (_r823yvw4egou4)(_r3e82dpee65kl)) then
                        return true
                    end;
                    local _rr8wg4e8kc1ij = (rawget)(_rneymk9m4wxbk[52], "Objects");
                    if ((type)(_rr8wg4e8kc1ij) == "table") then
                        for _rpht5gcjdwe6k, _ri6cflygf5pvl in (pairs)(_rr8wg4e8kc1ij) do
                            if ((((rawget)(_ri6cflygf5pvl, "LocalDueler") or (rawget)(
                                _ri6cflygf5pvl, "LocalFighter"
                            ))) and (_r823yvw4egou4)(_ri6cflygf5pvl)) then
                                return true
                            end
                        end
                    end
                end;
                return false
            end;
            local function _rpd7kefxvpwam()
                if (not ((_req24xmcd4rxj and (_req24xmcd4rxj):IsA("RemoteEvent")))) then
                    return false, "arcade join unavailable"
                end;
                local _rsqmnx3auaw8 = (pcall)(
                    function()
                        (_req24xmcd4rxj):FireServer()
                    end
                );
                return _rsqmnx3auaw8, ((_rsqmnx3auaw8 and "join sent") or "join failed")
            end;
            (_rneymk9m4wxbk[31])["isArcade"] = _rko6smj4hvpep;
            (_rneymk9m4wxbk[31])["inDuel"] = _ri7kf1shwt3eg;
            (_rneymk9m4wxbk[31])["fireJoin"] = _rpd7kefxvpwam;
            local _rp74a49b8melo = (_rm2eqjipjxyv3):Label({["Name"] = "autojoin: idle"});
            local _r8qbrcqvhmsae = (_rm2eqjipjxyv3):Toggle(
                {
                    ["Name"] = "auto join", ["Flag"] = "cc hub_auto_join",
                    ["Default"] = (_rneymk9m4wxbk[31])["autoJoin"],
                    ["Callback"] = function(_ratrrwnvsf4u5)
                        (_rneymk9m4wxbk[31])["autoJoin"] = _ratrrwnvsf4u5
                    end
                }
            );
            (_rneymk9m4wxbk[31])["joinStatus"] = _rp74a49b8melo;
            (_rneymk9m4wxbk[31])["joinToggle"] = _r8qbrcqvhmsae;
            (_rm2eqjipjxyv3):Button(
                {
                    ["Name"] = "join now",
                    ["Callback"] = function()
                        local _rfb8vstmki9bq, _rb84sml2p3jxy = (_rpd7kefxvpwam)();
                        if _rp74a49b8melo then
                            (_rp74a49b8melo):SetText(("autojoin: " .. (tostring)(_rb84sml2p3jxy)))
                        end;
                        (_rneymk9m4wxbk[3]):Notification(
                            {["Name"] = (tostring)(_rb84sml2p3jxy), ["Time"] = (15213 - 15211)}
                        )
                    end
                }
            );
            (_rm2eqjipjxyv3):Label(
                {["Name"] = "fires Remotes.Arcade.Join and rejoins when the current match ends."}
            );
            (_rneymk9m4wxbk[31])["rankedOn"] = ((_rneymk9m4wxbk[28])("rankedAutoBan") == true);
            local _r7kmyg7q3t0wh = {};
            local _rgtpdalrkbnos = (_rneymk9m4wxbk[28])("rankedBanWeapons");
            if ((type)(_rgtpdalrkbnos) == "table") then
                for _rbh3knccfa90n, _rsdec5d2jccg in (ipairs)(_rgtpdalrkbnos) do
                    if (((type)(_rsdec5d2jccg) == "string") and (_rsdec5d2jccg ~= "")) then
                        (_r7kmyg7q3t0wh)[((#_r7kmyg7q3t0wh) + (31096 + -31095))] = _rsdec5d2jccg
                    end
                end
            end;
            if ((#_r7kmyg7q3t0wh) == (2280 + -2280)) then
                _r7kmyg7q3t0wh = {
                    "Sniper", "Grenade Launcher", "Minigun", "RPG", "Exogun", "Crossbow",
                    "Distortion", "Katana"
                }
            end;
            (_rneymk9m4wxbk[31])["banWeapons"] = _r7kmyg7q3t0wh;
            local _ruyinm1f4gur7 = {};
            local _rqzserms5i9e0 = (_rneymk9m4wxbk[28])("rankedBanMaps");
            if ((type)(_rqzserms5i9e0) == "table") then
                for _rivhvrhwjr60x, _re3wc42i3uesx in (ipairs)(_rqzserms5i9e0) do
                    if (((type)(_re3wc42i3uesx) == "string") and (_re3wc42i3uesx ~= "")) then
                        (_ruyinm1f4gur7)[((#_ruyinm1f4gur7) + (43627 - 43626))] = _re3wc42i3uesx
                    end
                end
            end;
            if ((#_ruyinm1f4gur7) == (18662 + -18662)) then
                _ruyinm1f4gur7 = {
                    "Dimension", "Onyx", "Bridge", "Crossroads", "Splash", "Village", "Station",
                    "Playground"
                }
            end;
            (_rneymk9m4wxbk[31])["banMaps"] = _ruyinm1f4gur7;
            local _rul0fz5m2gbav, _r61rfthtnepb0 = ((_rneymk9m4wxbk[31])["catalog"])(
                _r7kmyg7q3t0wh, _ruyinm1f4gur7
            );
            (_rneymk9m4wxbk[31])["weaponCatalog"] = _rul0fz5m2gbav;
            (_rneymk9m4wxbk[31])["mapCatalog"] = _r61rfthtnepb0;
            local _rdr46a474q607 = (_rd5cpxbtq9kvi):Label({["Name"] = "ranked auto ban: idle"});
            local _rb5wypsbf8x32 = (_rd5cpxbtq9kvi):Toggle(
                {
                    ["Name"] = "ranked auto ban", ["Flag"] = "cc hub_ranked_autoban",
                    ["Default"] = (_rneymk9m4wxbk[31])["rankedOn"],
                    ["Callback"] = function(_r5ql4405w6qyn)
                        (_rneymk9m4wxbk[31])["rankedOn"] = _r5ql4405w6qyn
                    end
                }
            );
            (_rneymk9m4wxbk[31])["rankedStatus"] = _rdr46a474q607;
            (_rneymk9m4wxbk[31])["rankedToggle"] = _rb5wypsbf8x32;
            local _r1z94uztno8ao = (_rd5cpxbtq9kvi):Label(
                {["Name"] = ("weapon priority: " .. (_rm11m5ewgbgo)(_r7kmyg7q3t0wh))}
            );
            local _r61ti9pf7y2t = (_rd5cpxbtq9kvi):Dropdown(
                {
                    ["Name"] = "weapons to ban (click in priority order)",
                    ["Flag"] = "cc hub_ranked_weapons", ["Multi"] = true,
                    ["Items"] = _rul0fz5m2gbav, ["Default"] = _r7kmyg7q3t0wh,
                    ["Callback"] = function(_rcbxaz6sey7e9)
                        _rcbxaz6sey7e9 = ((((type)(_rcbxaz6sey7e9) == "table") and _rcbxaz6sey7e9) or {
                        });
                        (_rneymk9m4wxbk[31])["banWeapons"] = _rcbxaz6sey7e9;
                        if _r1z94uztno8ao then
                            (_r1z94uztno8ao):SetText(
                                ("weapon priority: " .. (_rm11m5ewgbgo)(_rcbxaz6sey7e9))
                            )
                        end
                    end
                }
            );
            (_rneymk9m4wxbk[31])["weaponBox"] = _r61ti9pf7y2t;
            (_rneymk9m4wxbk[31])["weaponDrop"] = _r61ti9pf7y2t;
            (_rd5cpxbtq9kvi):Button(
                {
                    ["Name"] = "clear weapon bans",
                    ["Callback"] = function()
                        (_r61ti9pf7y2t):Set({});
                        (_rneymk9m4wxbk[3]):Notification(
                            {["Name"] = "weapon bans cleared", ["Time"] = (49405 + -49403)}
                        )
                    end
                }
            );
            local _rh2g8e4m2mhzc = (_rd5cpxbtq9kvi):Label(
                {["Name"] = ("map priority: " .. (_rm11m5ewgbgo)(_ruyinm1f4gur7))}
            );
            local _rbw534m5ecq78 = (_rd5cpxbtq9kvi):Dropdown(
                {
                    ["Name"] = "maps to ban (click in priority order)",
                    ["Flag"] = "cc hub_ranked_maps", ["Multi"] = true,
                    ["Items"] = _r61rfthtnepb0, ["Default"] = _ruyinm1f4gur7,
                    ["Callback"] = function(_rd13v222a97jo)
                        _rd13v222a97jo = ((((type)(_rd13v222a97jo) == "table") and _rd13v222a97jo) or {
                        });
                        (_rneymk9m4wxbk[31])["banMaps"] = _rd13v222a97jo;
                        if _rh2g8e4m2mhzc then
                            (_rh2g8e4m2mhzc):SetText(
                                ("map priority: " .. (_rm11m5ewgbgo)(_rd13v222a97jo))
                            )
                        end
                    end
                }
            );
            (_rneymk9m4wxbk[31])["mapBox"] = _rbw534m5ecq78;
            (_rneymk9m4wxbk[31])["mapDrop"] = _rbw534m5ecq78;
            (_rd5cpxbtq9kvi):Button(
                {
                    ["Name"] = "clear map bans",
                    ["Callback"] = function()
                        (_rbw534m5ecq78):Set({});
                        (_rneymk9m4wxbk[3]):Notification(
                            {["Name"] = "map bans cleared", ["Time"] = (6937 - 6935)}
                        )
                    end
                }
            );
            (_rd5cpxbtq9kvi):Label(
                {
                    ["Name"] = "picks every weapon/map from the game data. click the maps in the order you want them banned: the first one is banned first when several maps show up."
                }
            );
            ((task)["spawn"])(
                function()
                    while (_rneymk9m4wxbk[38])() do
                        ((task)["wait"])((63260 - 63259));
                        if ((_rneymk9m4wxbk[38])() and (_rneymk9m4wxbk[31])["deviceStatus"]) then
                            ((_rneymk9m4wxbk[31])["deviceStatus"]):SetText(
                                ((_rylxhztgg3csa[5])["UNREVENGED_DEVICE_STATUS"] or "spoofer off")
                            )
                        end
                    end
                end
            )
        end;
        (_rv1t94md82z0v[1])()
    end;
    _rneymk9m4wxbk[155] = nil;
    _rneymk9m4wxbk[156] = nil;
    _rneymk9m4wxbk[160] = function()
        local _rq1mujnf0ooi = {};
        for _rhtu2qdjvehe7 = (35318 + -35317), (12809 + -12805) do
            (_rq1mujnf0ooi)[_rhtu2qdjvehe7] = (_rneymk9m4wxbk[50])[_rhtu2qdjvehe7]
        end;
        return {
            ["version"] = (10707 - 10706), ["style"] = (_rneymk9m4wxbk[70])["Value"],
            ["gameEnabled"] = (not (_rylxhztgg3csa[5])["UNREVENGED_STOP"]),
            ["autoLoadout"] = _rneymk9m4wxbk[74], ["smartWeapons"] = _rneymk9m4wxbk[49],
            ["loadout"] = _rq1mujnf0ooi, ["customMaps"] = _rneymk9m4wxbk[143],
            ["map"] = _rneymk9m4wxbk[149], ["autoMap"] = _rneymk9m4wxbk[151],
            ["queueMode"] = _rneymk9m4wxbk[83], ["queueModes"] = _rneymk9m4wxbk[81],
            ["autoQueue"] = _rneymk9m4wxbk[86], ["pickerEnabled"] = _rneymk9m4wxbk[89],
            ["pickerWords"] = _rneymk9m4wxbk[137], ["modDetectorEnabled"] = _rneymk9m4wxbk[101],
            ["modDetectorAction"] = _rneymk9m4wxbk[102], ["modDetectorRoles"] = _rneymk9m4wxbk[103],
            ["modDetectorGroupId"] = _rneymk9m4wxbk[100],
            ["modFriendDetectorEnabled"] = _rneymk9m4wxbk[104],
            ["statsDetectorEnabled"] = _rneymk9m4wxbk[110],
            ["statsDetectorAction"] = _rneymk9m4wxbk[111], ["statsMinLevel"] = _rneymk9m4wxbk[112],
            ["statsMinElo"] = _rneymk9m4wxbk[113], ["statsMinWinstreak"] = _rneymk9m4wxbk[114],
            ["statsMinWins"] = _rneymk9m4wxbk[115], ["hackerDetectorEnabled"] = _rneymk9m4wxbk[117],
            ["hackerDetectorAction"] = _rneymk9m4wxbk[118],
            ["hackerLoadScriptCode"] = _rneymk9m4wxbk[97],
            ["hackerSpeedThreshold"] = _rneymk9m4wxbk[119],
            ["hackerSpeedDuration"] = _rneymk9m4wxbk[120],
            ["deviceSpoof"] = (_rneymk9m4wxbk[31])["mode"],
            ["autoJoinMatch"] = (_rneymk9m4wxbk[31])["autoJoin"],
            ["rankedAutoBan"] = (_rneymk9m4wxbk[31])["rankedOn"],
            ["rankedBanWeapons"] = (_rneymk9m4wxbk[31])["banWeapons"],
            ["rankedBanMaps"] = (_rneymk9m4wxbk[31])["banMaps"],
            ["ragebot"] = (((_rylxhztgg3csa[1])["rage"])["exportConfig"])(),
            ["ragebotActive"] = ((_rylxhztgg3csa[1])["rage"])["active"],
            ["sniperDuel"] = (((_rylxhztgg3csa[1])["sniperDuel"])["enabled"] ~= false)
        }
    end;
    _rneymk9m4wxbk[161] = function()
        return {
            ["autoLoad"] = _rneymk9m4wxbk[25], ["silentLoad"] = _rneymk9m4wxbk[26],
            ["version"] = (43844 - 43843), ["savedAt"] = ((os)["time"])()
        }
    end;
    (_rneymk9m4wxbk[1])["configSignature"] = function(_rrmgbudlm1474)
        local function _rj8s0d7i15vk3(_roaday61ykavq)
            return ((((type)(_roaday61ykavq) == "table") and ((table)["concat"])(
                _roaday61ykavq, "u0001"
            )) or "")
        end;
        local _rlljj10aqmjqj = "";
        if ((type)((_rrmgbudlm1474)["ragebot"]) == "table") then
            local _r68ku96ulijh7 = {};
            for _r1nar5dnfk8la, _r20kflqn9lgd6 in (ipairs)(((_rylxhztgg3csa[1])["rage"])["KEYS"]) do
                (_r68ku96ulijh7)[((#_r68ku96ulijh7) + (39660 + -39659))] = (_r20kflqn9lgd6 .. ("=" .. (tostring)(
                    ((_rrmgbudlm1474)["ragebot"])[_r20kflqn9lgd6]
                )))
            end;
            _rlljj10aqmjqj = ((table)["concat"])(_r68ku96ulijh7, ",")
        end;
        return ((table)["concat"])(
            {
                (tostring)((_rrmgbudlm1474)["style"]),
                (tostring)(
                    ((((_rrmgbudlm1474)["gameEnabled"] ~= nil) and (_rrmgbudlm1474)["gameEnabled"]) or (_rrmgbudlm1474)["aiEnabled"])
                ), (tostring)((_rrmgbudlm1474)["autoLoadout"]),
                (tostring)((_rrmgbudlm1474)["smartWeapons"]),
                (_rj8s0d7i15vk3)((_rrmgbudlm1474)["loadout"]),
                (_rj8s0d7i15vk3)((_rrmgbudlm1474)["customMaps"]),
                (tostring)((_rrmgbudlm1474)["map"]), (tostring)((_rrmgbudlm1474)["autoMap"]),
                (tostring)((_rrmgbudlm1474)["queueMode"]),
                (_rj8s0d7i15vk3)((_rrmgbudlm1474)["queueModes"]),
                (tostring)((_rrmgbudlm1474)["autoQueue"]),
                (tostring)((_rrmgbudlm1474)["pickerEnabled"]),
                (_rj8s0d7i15vk3)((_rrmgbudlm1474)["pickerWords"]),
                (tostring)((_rrmgbudlm1474)["modDetectorEnabled"]),
                (tostring)((_rrmgbudlm1474)["modDetectorAction"]),
                (_rj8s0d7i15vk3)((_rrmgbudlm1474)["modDetectorRoles"]),
                (tostring)((_rrmgbudlm1474)["modDetectorGroupId"]),
                (tostring)((_rrmgbudlm1474)["modFriendDetectorEnabled"]),
                (tostring)((_rrmgbudlm1474)["statsDetectorEnabled"]),
                (tostring)((_rrmgbudlm1474)["statsDetectorAction"]),
                (tostring)((_rrmgbudlm1474)["statsMinLevel"]),
                (tostring)((_rrmgbudlm1474)["statsMinElo"]),
                (tostring)((_rrmgbudlm1474)["statsMinWinstreak"]),
                (tostring)((_rrmgbudlm1474)["statsMinWins"]),
                (tostring)((_rrmgbudlm1474)["hackerDetectorEnabled"]),
                (tostring)((_rrmgbudlm1474)["hackerDetectorAction"]),
                (tostring)((_rrmgbudlm1474)["hackerLoadScriptCode"]),
                (tostring)((_rrmgbudlm1474)["hackerSpeedThreshold"]),
                (tostring)((_rrmgbudlm1474)["hackerSpeedDuration"]),
                (tostring)((_rrmgbudlm1474)["deviceSpoof"]),
                (tostring)((_rrmgbudlm1474)["autoJoinMatch"]),
                (tostring)((_rrmgbudlm1474)["rankedAutoBan"]),
                (_rj8s0d7i15vk3)((_rrmgbudlm1474)["rankedBanWeapons"]),
                (_rj8s0d7i15vk3)((_rrmgbudlm1474)["rankedBanMaps"]), _rlljj10aqmjqj,
                (tostring)((_rrmgbudlm1474)["ragebotActive"]),
                (tostring)((_rrmgbudlm1474)["sniperDuel"])
            }, "u0002"
        )
    end;
    _rneymk9m4wxbk[29] = function()
        if ((type)(_rneymk9m4wxbk[19]) ~= "function") then
            if _rneymk9m4wxbk[157] then
                (_rneymk9m4wxbk[157]):SetText("file API unavailable")
            end;
            return false
        end;
        local _ri66i0t85j3kw = (_rneymk9m4wxbk[160])();
        local _rbedcp8if7eiu = (_rneymk9m4wxbk[161])();
        local _rejp8ouyj8o1b = (_rneymk9m4wxbk[22])(_rneymk9m4wxbk[14], _ri66i0t85j3kw);
        local _r8yf2upsb4zu = (_rneymk9m4wxbk[22])(_rneymk9m4wxbk[15], _rbedcp8if7eiu);
        if (not ((_rejp8ouyj8o1b and _r8yf2upsb4zu))) then
            local _rnx5otn8hx6b7 = (_rneymk9m4wxbk[22])(
                _rneymk9m4wxbk[16], {["config"] = _ri66i0t85j3kw, ["autoload"] = _rbedcp8if7eiu}
            );
            _rejp8ouyj8o1b = (_rejp8ouyj8o1b or _rnx5otn8hx6b7);
            _r8yf2upsb4zu = (_r8yf2upsb4zu or _rnx5otn8hx6b7)
        end;
        if _rneymk9m4wxbk[157] then
            (_rneymk9m4wxbk[157]):SetText(
                (((((_rejp8ouyj8o1b and _r8yf2upsb4zu) and "saved ") or "save failed ")) .. (((os)["date"])(
                    "%H:%M:%S"
                ) .. ("\n" .. _rneymk9m4wxbk[13])))
            )
        end;
        return (_rejp8ouyj8o1b and _r8yf2upsb4zu)
    end;
    _rneymk9m4wxbk[30] = function(_r64q3wn1u2ds6)
        local _ra2oil7gb3s1i = (_rneymk9m4wxbk[21])(_rneymk9m4wxbk[14]);
        local _r1o0ryfv8prx6 = (_rneymk9m4wxbk[21])(_rneymk9m4wxbk[15]);
        if ((type)(_ra2oil7gb3s1i) ~= "table") then
            local _r4vlyvykpo6t0 = (_rneymk9m4wxbk[21])(_rneymk9m4wxbk[16]);
            if ((type)(_r4vlyvykpo6t0) == "table") then
                _ra2oil7gb3s1i = ((((type)((_r4vlyvykpo6t0)["config"]) == "table") and (_r4vlyvykpo6t0)["config"]) or _r4vlyvykpo6t0);
                if ((type)((_r4vlyvykpo6t0)["autoload"]) == "table") then
                    _r1o0ryfv8prx6 = (_r4vlyvykpo6t0)["autoload"]
                end
            end
        end;
        if ((type)(_r1o0ryfv8prx6) == "table") then
            _rneymk9m4wxbk[25] = ((_r1o0ryfv8prx6)["autoLoad"] ~= false);
            _rneymk9m4wxbk[26] = ((_r1o0ryfv8prx6)["silentLoad"] == true);
            if _rneymk9m4wxbk[158] then
                (_rneymk9m4wxbk[158]):Set(_rneymk9m4wxbk[25])
            end;
            if _rneymk9m4wxbk[159] then
                (_rneymk9m4wxbk[159]):Set(_rneymk9m4wxbk[26])
            end
        end;
        if ((type)(_ra2oil7gb3s1i) ~= "table") then
            if _r64q3wn1u2ds6 then
                (_rneymk9m4wxbk[3]):Notification(
                    {["Name"] = "no saved config found", ["Time"] = (29748 - 29746)}
                )
            end;
            return false
        end;
        if ((type)((_ra2oil7gb3s1i)["style"]) == "string") then
            (_rneymk9m4wxbk[70]):Set((_ra2oil7gb3s1i)["style"])
        end;
        local _rr2v1ualu5vfi = (_ra2oil7gb3s1i)["gameEnabled"];
        if (_rr2v1ualu5vfi == nil) then
            _rr2v1ualu5vfi = (_ra2oil7gb3s1i)["aiEnabled"]
        end;
        if (_rr2v1ualu5vfi ~= nil) then
            (_rneymk9m4wxbk[69]):Set((_rr2v1ualu5vfi == true))
        end;
        if ((_ra2oil7gb3s1i)["autoLoadout"] ~= nil) then
            (_rneymk9m4wxbk[75]):Set(((_ra2oil7gb3s1i)["autoLoadout"] == true))
        end;
        if (((_ra2oil7gb3s1i)["smartWeapons"] ~= nil) and _rneymk9m4wxbk[77]) then
            (_rneymk9m4wxbk[77]):Set(((_ra2oil7gb3s1i)["smartWeapons"] == true))
        end;
        if ((type)((_ra2oil7gb3s1i)["loadout"]) == "table") then
            for _rd8zhv4trwbg6 = (42095 + -42094), (57827 - 57823) do
                local _r6nwx7465ork8 = ((_ra2oil7gb3s1i)["loadout"])[_rd8zhv4trwbg6];
                if ((type)(_r6nwx7465ork8) == "string") then
                    ((_rneymk9m4wxbk[73])[_rd8zhv4trwbg6]):Set(_r6nwx7465ork8)
                end
            end
        end;
        if ((type)((_ra2oil7gb3s1i)["customMaps"]) == "table") then
            for _ra3t2n8f36sjd, _rlmzrhyb671wb in (ipairs)((_ra2oil7gb3s1i)["customMaps"]) do
                (_rneymk9m4wxbk[146])(_rlmzrhyb671wb)
            end;
            (_rneymk9m4wxbk[145]):Refresh(_rneymk9m4wxbk[143])
        end;
        if (((type)((_ra2oil7gb3s1i)["map"]) == "string") and (_rneymk9m4wxbk[144])[(_ra2oil7gb3s1i)["map"]]) then
            (_rneymk9m4wxbk[145]):Set((_ra2oil7gb3s1i)["map"])
        end;
        if ((_ra2oil7gb3s1i)["autoMap"] ~= nil) then
            ((_rneymk9m4wxbk[1])["mapToggle"]):Set(((_ra2oil7gb3s1i)["autoMap"] == true))
        end;
        if ((type)((_ra2oil7gb3s1i)["queueModes"]) == "table") then
            for _rev1po4y63j9d, _rq1k18lsuf4oo in (ipairs)((_ra2oil7gb3s1i)["queueModes"]) do
                (_rneymk9m4wxbk[82])(_rq1k18lsuf4oo)
            end;
            (_rneymk9m4wxbk[85]):Refresh(_rneymk9m4wxbk[81])
        end;
        if (((type)((_ra2oil7gb3s1i)["queueMode"]) == "string") and ((_ra2oil7gb3s1i)["queueMode"] ~= "")) then
            (_rneymk9m4wxbk[82])((_ra2oil7gb3s1i)["queueMode"]);
            (_rneymk9m4wxbk[85]):Refresh(_rneymk9m4wxbk[81]);
            (_rneymk9m4wxbk[85]):Set((_ra2oil7gb3s1i)["queueMode"])
        end;
        if ((_ra2oil7gb3s1i)["autoQueue"] ~= nil) then
            ((_rneymk9m4wxbk[1])["autoQueueToggle"]):Set(((_ra2oil7gb3s1i)["autoQueue"] == true))
        end;
        if ((type)((_ra2oil7gb3s1i)["pickerWords"]) == "table") then
            local _rlmde4epj75xk = {};
            for _rg0quat3rhmc4, _rz8d4dn1dkrwz in (ipairs)((_ra2oil7gb3s1i)["pickerWords"]) do
                local _rvznuy437yhr5 = (_rneymk9m4wxbk[43])(_rz8d4dn1dkrwz);
                if (_rvznuy437yhr5 ~= "") then
                    (_rlmde4epj75xk)[((#_rlmde4epj75xk) + (22952 + -22951))] = _rvznuy437yhr5
                end
            end;
            if ((#_rlmde4epj75xk) > (34146 + -34146)) then
                (_rneymk9m4wxbk[140]):Set(((table)["concat"])(_rlmde4epj75xk, ", "))
            end
        end;
        if ((_ra2oil7gb3s1i)["pickerEnabled"] ~= nil) then
            (_rneymk9m4wxbk[141]):Set(((_ra2oil7gb3s1i)["pickerEnabled"] == true))
        end;
        if ((_ra2oil7gb3s1i)["modDetectorEnabled"] ~= nil) then
            ((_rneymk9m4wxbk[1])["modEnabledToggle"]):Set(
                ((_ra2oil7gb3s1i)["modDetectorEnabled"] == true)
            )
        end;
        if ((type)((_ra2oil7gb3s1i)["modDetectorAction"]) == "string") then
            ((_rneymk9m4wxbk[1])["modActionDrop"]):Set((_ra2oil7gb3s1i)["modDetectorAction"])
        end;
        if ((type)((_ra2oil7gb3s1i)["modDetectorRoles"]) == "table") then
            ((_rneymk9m4wxbk[1])["modRolesDrop"]):Set((_ra2oil7gb3s1i)["modDetectorRoles"])
        end;
        if (((type)((_ra2oil7gb3s1i)["modDetectorGroupId"]) == "number") and ((_ra2oil7gb3s1i)["modDetectorGroupId"] > (56762 - 56762))) then
            _rneymk9m4wxbk[100] = (_ra2oil7gb3s1i)["modDetectorGroupId"]
        end;
        if ((_ra2oil7gb3s1i)["modFriendDetectorEnabled"] ~= nil) then
            ((_rneymk9m4wxbk[1])["modFriendToggle"]):Set(
                ((_ra2oil7gb3s1i)["modFriendDetectorEnabled"] == true)
            )
        end;
        if ((_ra2oil7gb3s1i)["statsDetectorEnabled"] ~= nil) then
            ((_rneymk9m4wxbk[1])["statsEnabledToggle"]):Set(
                ((_ra2oil7gb3s1i)["statsDetectorEnabled"] == true)
            )
        end;
        if ((type)((_ra2oil7gb3s1i)["statsDetectorAction"]) == "string") then
            ((_rneymk9m4wxbk[1])["statsActionDrop"]):Set((_ra2oil7gb3s1i)["statsDetectorAction"])
        end;
        if ((type)((_ra2oil7gb3s1i)["statsMinLevel"]) == "number") then
            ((_rneymk9m4wxbk[1])["minLevelBox"]):Set(
                (tostring)(((math)["floor"])((_ra2oil7gb3s1i)["statsMinLevel"]))
            )
        end;
        if ((type)((_ra2oil7gb3s1i)["statsMinElo"]) == "number") then
            ((_rneymk9m4wxbk[1])["minEloBox"]):Set(
                (tostring)(((math)["floor"])((_ra2oil7gb3s1i)["statsMinElo"]))
            )
        end;
        if ((type)((_ra2oil7gb3s1i)["statsMinWinstreak"]) == "number") then
            ((_rneymk9m4wxbk[1])["minStreakBox"]):Set(
                (tostring)(((math)["floor"])((_ra2oil7gb3s1i)["statsMinWinstreak"]))
            )
        end;
        if ((type)((_ra2oil7gb3s1i)["statsMinWins"]) == "number") then
            ((_rneymk9m4wxbk[1])["minWinsBox"]):Set(
                (tostring)(((math)["floor"])((_ra2oil7gb3s1i)["statsMinWins"]))
            )
        end;
        if ((_ra2oil7gb3s1i)["hackerDetectorEnabled"] ~= nil) then
            ((_rneymk9m4wxbk[1])["hackerEnabledToggle"]):Set(
                ((_ra2oil7gb3s1i)["hackerDetectorEnabled"] == true)
            )
        end;
        if (((type)((_ra2oil7gb3s1i)["hackerDetectorAction"]) == "string") and ((((((((_ra2oil7gb3s1i)["hackerDetectorAction"] == "notify") or ((_ra2oil7gb3s1i)["hackerDetectorAction"] == "kick")) or ((_ra2oil7gb3s1i)["hackerDetectorAction"] == "serverhop")) or ((_ra2oil7gb3s1i)["hackerDetectorAction"] == "go to hub")) or ((_ra2oil7gb3s1i)["hackerDetectorAction"] == "load script")) or ((_ra2oil7gb3s1i)["hackerDetectorAction"] == "rage")))) then
            ((_rneymk9m4wxbk[1])["hackerActionDrop"]):Set((_ra2oil7gb3s1i)["hackerDetectorAction"])
        end;
        if ((type)((_ra2oil7gb3s1i)["hackerLoadScriptCode"]) == "string") then
            ((_rneymk9m4wxbk[1])["hackerScriptBox"]):Set((_ra2oil7gb3s1i)["hackerLoadScriptCode"])
        end;
        if ((type)((_ra2oil7gb3s1i)["ragebot"]) == "table") then
            (((_rylxhztgg3csa[1])["rage"])["importConfig"])((_ra2oil7gb3s1i)["ragebot"]);
            if (_rylxhztgg3csa[5])["UNREVENGED_RAGE_UI_SYNC"] then
                (pcall)((_rylxhztgg3csa[5])["UNREVENGED_RAGE_UI_SYNC"])
            end
        end;
        if ((((_ra2oil7gb3s1i)["ragebotActive"] ~= nil) and (_rylxhztgg3csa[1])["rage"]) and (((_rylxhztgg3csa[1])["rage"])["active"] ~= (((_ra2oil7gb3s1i)["ragebotActive"] == true)))) then
            if ((_ra2oil7gb3s1i)["ragebotActive"] == true) then
                (pcall)(((_rylxhztgg3csa[1])["rage"])["activate"], "config")
            else
                (pcall)(((_rylxhztgg3csa[1])["rage"])["deactivate"])
            end
        end;
        if (((_ra2oil7gb3s1i)["sniperDuel"] ~= nil) and (_rylxhztgg3csa[1])["sniperDuel"]) then
            ((_rylxhztgg3csa[1])["sniperDuel"])["enabled"] = ((_ra2oil7gb3s1i)["sniperDuel"] == true);
            if (not ((_rylxhztgg3csa[1])["sniperDuel"])["enabled"]) then
                (((_rylxhztgg3csa[1])["sniperDuel"])["deactivate"])("config")
            end;
            if (_rylxhztgg3csa[5])["UNREVENGED_SNIPER_UI_SYNC"] then
                (pcall)((_rylxhztgg3csa[5])["UNREVENGED_SNIPER_UI_SYNC"])
            end
        end;
        if ((type)((_ra2oil7gb3s1i)["hackerSpeedThreshold"]) == "number") then
            ((_rneymk9m4wxbk[1])["hackerSpeedBox"]):Set(
                (tostring)(((math)["floor"])((_ra2oil7gb3s1i)["hackerSpeedThreshold"]))
            )
        end;
        if ((type)((_ra2oil7gb3s1i)["hackerSpeedDuration"]) == "number") then
            ((_rneymk9m4wxbk[1])["hackerDurationBox"]):Set(
                (tostring)((_ra2oil7gb3s1i)["hackerSpeedDuration"])
            )
        end;
        if ((type)((_ra2oil7gb3s1i)["deviceSpoof"]) == "string") then
            ((_rneymk9m4wxbk[31])["deviceDrop"]):Set((_ra2oil7gb3s1i)["deviceSpoof"]);
            ((_rneymk9m4wxbk[31])["setMode"])((_ra2oil7gb3s1i)["deviceSpoof"])
        end;
        if ((_ra2oil7gb3s1i)["autoJoinMatch"] ~= nil) then
            ((_rneymk9m4wxbk[31])["joinToggle"]):Set(((_ra2oil7gb3s1i)["autoJoinMatch"] == true))
        end;
        if ((_ra2oil7gb3s1i)["rankedAutoBan"] ~= nil) then
            ((_rneymk9m4wxbk[31])["rankedToggle"]):Set(((_ra2oil7gb3s1i)["rankedAutoBan"] == true))
        end;
        if ((type)((_ra2oil7gb3s1i)["rankedBanWeapons"]) == "table") then
            ((_rneymk9m4wxbk[31])["weaponDrop"]):Set((_ra2oil7gb3s1i)["rankedBanWeapons"])
        end;
        if ((type)((_ra2oil7gb3s1i)["rankedBanMaps"]) == "table") then
            ((_rneymk9m4wxbk[31])["mapDrop"]):Set((_ra2oil7gb3s1i)["rankedBanMaps"])
        end;
        if _r64q3wn1u2ds6 then
            (_rneymk9m4wxbk[3]):Notification(
                {["Name"] = "config loaded", ["Time"] = (59199 + -59197)}
            )
        end;
        return true
    end;
    _rneymk9m4wxbk[162] = function()
        ((_rneymk9m4wxbk[156]):Label({["Name"] = "workspace folder"})):SetText(
            ("workspace: " .. _rneymk9m4wxbk[13])
        );
        (_rneymk9m4wxbk[156]):Label(
            {
                ["Name"] = "config.json stores style, loadout, auto loadout, map + auto map, queue + auto queue, picker words, detector settings."
            }
        );
        (_rneymk9m4wxbk[156]):Label(
            {["Name"] = "autoload.json stores auto load config + silent load."}
        );
        (_rneymk9m4wxbk[156]):Button(
            {
                ["Name"] = "save config now",
                ["Callback"] = function()
                    local _rw38q3cjv4tqp = (_rneymk9m4wxbk[29])();
                    (_rneymk9m4wxbk[3]):Notification(
                        {
                            ["Name"] = ((_rw38q3cjv4tqp and "config saved") or "config save failed"),
                            ["Time"] = (43466 + -43464)
                        }
                    )
                end
            }
        );
        (_rneymk9m4wxbk[156]):Button(
            {
                ["Name"] = "load config now",
                ["Callback"] = function()
                    (_rneymk9m4wxbk[30])(true)
                end
            }
        );
        _rneymk9m4wxbk[157] = (_rneymk9m4wxbk[156]):Label(
            {
                ["Name"] = (((_rneymk9m4wxbk[1])["configFileApi"] and "file API ready") or "file API unavailable - settings will not persist")
            }
        );
        _rneymk9m4wxbk[158] = (_rneymk9m4wxbk[156]):Toggle(
            {
                ["Name"] = "auto load config", ["Flag"] = "cc hub_autoload_config",
                ["Default"] = _rneymk9m4wxbk[25],
                ["Callback"] = function(_r4bgchzz1vra5)
                    _rneymk9m4wxbk[25] = _r4bgchzz1vra5;
                    _rneymk9m4wxbk[27] = _r4bgchzz1vra5
                end
            }
        );
        _rneymk9m4wxbk[159] = (_rneymk9m4wxbk[156]):Toggle(
            {
                ["Name"] = "silent load", ["Flag"] = "cc hub_silent_load",
                ["Default"] = _rneymk9m4wxbk[26],
                ["Callback"] = function(_rxvn3kvtu519f)
                    _rneymk9m4wxbk[26] = _rxvn3kvtu519f
                end
            }
        );
        (_rneymk9m4wxbk[156]):Label(
            {["Name"] = "auto load config applies the saved file when the script starts."}
        );
        (_rneymk9m4wxbk[156]):Label(
            {["Name"] = "silent load keeps the menu closed on start; RightShift or the open button opens it."}
        );
        (_rneymk9m4wxbk[156]):Label(
            {["Name"] = "changes auto-save to the workspace folder; save config now writes instantly."}
        )
    end;
    ((task)["spawn"])(
        function()
            local _r2oibbmrzt63g;
            while (_rneymk9m4wxbk[38])() do
                ((task)["wait"])(1.5);
                if (_rneymk9m4wxbk[38])() then
                    local _rkflflmipdeqf = (_rneymk9m4wxbk[160])();
                    local _rgnsje6bn4qg0 = ((_rneymk9m4wxbk[1])["configSignature"])(_rkflflmipdeqf);
                    if (_rgnsje6bn4qg0 ~= _r2oibbmrzt63g) then
                        _r2oibbmrzt63g = _rgnsje6bn4qg0;
                        if ((type)(_rneymk9m4wxbk[19]) == "function") then
                            local _rb4zz5t8pwi03 = (_rneymk9m4wxbk[22])(
                                _rneymk9m4wxbk[14], _rkflflmipdeqf
                            );
                            local _rfm9mwwlq7jd3 = (_rneymk9m4wxbk[22])(
                                _rneymk9m4wxbk[15], (_rneymk9m4wxbk[161])()
                            );
                            if (not ((_rb4zz5t8pwi03 and _rfm9mwwlq7jd3))) then
                                (_rneymk9m4wxbk[22])(
                                    _rneymk9m4wxbk[16],
                                    {["config"] = _rkflflmipdeqf, ["autoload"] = (_rneymk9m4wxbk[161])(
                                    )}
                                )
                            end
                        end
                    end
                end
            end
        end
    );
    _rneymk9m4wxbk[163] = (34118 + -34118);
    _rneymk9m4wxbk[164] = false;
    _rneymk9m4wxbk[165] = (7061 + -7061);
    _rneymk9m4wxbk[166] = function()
        local _r1wgbqgpupq3q = {};
        local _rm3yjpgr6kwd5, _r1at7j6l28jmo = {}, false;
        local _r2k9si1k0rycv = (((_rylxhztgg3csa[1])["rage"] and ((_rylxhztgg3csa[1])["rage"])["active"]) and ((((_rylxhztgg3csa[1])["rage"])["cfg"])["autoLoadout"] == true));
        local _rt1fth5vhlzvv = (((_rylxhztgg3csa[1])["sniperDuel"] and ((_rylxhztgg3csa[1])["sniperDuel"])["active"]) and (((_rylxhztgg3csa[1])["sniperDuel"])["enabled"] ~= false));
        for _rkci2fttcfr7j = (22795 - 22794), (32310 + -32306) do
            local _rgs0cz88k6cxq = (_rneymk9m4wxbk[46])(_rkci2fttcfr7j);
            local _rwrewdnu1ikbx;
            if _r2k9si1k0rycv then
                _rwrewdnu1ikbx = ((((_rneymk9m4wxbk[1])["ragePick"])(_rkci2fttcfr7j) or ((_rneymk9m4wxbk[49] and ((_rneymk9m4wxbk[1])["smartPick"])(
                    _rkci2fttcfr7j
                )))) or nil)
            elseif _rt1fth5vhlzvv then
                _rwrewdnu1ikbx = ((((_rneymk9m4wxbk[1])["sniperPick"])(_rkci2fttcfr7j) or ((_rneymk9m4wxbk[49] and ((_rneymk9m4wxbk[1])["smartPick"])(
                    _rkci2fttcfr7j
                )))) or nil)
            elseif _rneymk9m4wxbk[49] then
                _rwrewdnu1ikbx = ((_rneymk9m4wxbk[1])["smartPick"])(_rkci2fttcfr7j)
            end;
            if _rwrewdnu1ikbx then
                (_rm3yjpgr6kwd5)[_rkci2fttcfr7j] = _rwrewdnu1ikbx;
                if (((not _r2k9si1k0rycv) and (not _rt1fth5vhlzvv)) and ((_rneymk9m4wxbk[50])[_rkci2fttcfr7j] ~= _rwrewdnu1ikbx)) then
                    (_rneymk9m4wxbk[50])[_rkci2fttcfr7j] = _rwrewdnu1ikbx;
                    _r1at7j6l28jmo = true;
                    local _ry4li97t5jckh = (_rneymk9m4wxbk[73])[_rkci2fttcfr7j];
                    if _ry4li97t5jckh then
                        (pcall)(
                            function()
                                (_ry4li97t5jckh):Set(_rwrewdnu1ikbx)
                            end
                        )
                    end
                end;
                (_r1wgbqgpupq3q)[_rkci2fttcfr7j] = _rwrewdnu1ikbx
            else
                (_r1wgbqgpupq3q)[_rkci2fttcfr7j] = ((_rneymk9m4wxbk[47])(
                    (_rneymk9m4wxbk[50])[_rkci2fttcfr7j], _rgs0cz88k6cxq
                ) or ((_rneymk9m4wxbk[1])["defaultForClass"])(_rgs0cz88k6cxq))
            end
        end;
        if ((((_rneymk9m4wxbk[49] or _r2k9si1k0rycv) or _rt1fth5vhlzvv)) and (_rneymk9m4wxbk[1])["loSummary"]) then
            local _ryde1g1q9zvj3 = ("chosen: " .. ((table)["concat"])(_r1wgbqgpupq3q, " | "));
            if ((next)(_rm3yjpgr6kwd5) ~= nil) then
                local _rx963zz5118sn = {};
                for _rn4fkjovbx7zg = (19771 + -19770), (20487 + -20483) do
                    (_rx963zz5118sn)[_rn4fkjovbx7zg] = ((_rm3yjpgr6kwd5)[_rn4fkjovbx7zg] or (_r1wgbqgpupq3q)[_rn4fkjovbx7zg])
                end;
                _ryde1g1q9zvj3 = ((((_r2k9si1k0rycv and "rage: ") or (((_rt1fth5vhlzvv and "sniper duel: ") or "smart: ")))) .. ((table)["concat"])(
                    _rx963zz5118sn, " | "
                ))
            end;
            if ((_ryde1g1q9zvj3 ~= _rneymk9m4wxbk[79]) or _r1at7j6l28jmo) then
                _rneymk9m4wxbk[79] = _ryde1g1q9zvj3;
                (pcall)(
                    function()
                        ((_rneymk9m4wxbk[1])["loSummary"]):SetText(_ryde1g1q9zvj3)
                    end
                )
            end
        end;
        return _r1wgbqgpupq3q
    end;
    (_rneymk9m4wxbk[1])["aheadOfTime"] = function()
        if (not ((_rneymk9m4wxbk[52] and _rneymk9m4wxbk[51]))) then
            return false
        end;
        local _rgjw4v7lnoqiy, _rtme3j7ske4si = (pcall)(
            function()
                return (_rneymk9m4wxbk[52]):GetDuel(_rneymk9m4wxbk[11])
            end
        );
        if (not (((_rgjw4v7lnoqiy and _rtme3j7ske4si) and (_rtme3j7ske4si)["LocalDueler"]))) then
            return false
        end;
        local _ra7oyyvfko81j, _r5pfsqc9oie2c = (pcall)(
            function()
                return ((_rtme3j7ske4si)["LocalDueler"]):GetStaggeredSpawnsTurn()
            end
        );
        return (_ra7oyyvfko81j and (_r5pfsqc9oie2c == true))
    end;
    _rneymk9m4wxbk[56] = function(_r9yjly8l9png3, _rpi1o4467s6j4)
        local _rrtdr5okrwx1j = (((_r9yjly8l9png3 == "manual") or (_r9yjly8l9png3 == "rage")) or (_r9yjly8l9png3 == "sniper"));
        if (((not _rrtdr5okrwx1j) and (not _rpi1o4467s6j4)) and (not _rneymk9m4wxbk[74])) then
            return
        end;
        if (not (_rneymk9m4wxbk[38])()) then
            return
        end;
        if ((((os)["clock"])() - _rneymk9m4wxbk[163]) < 0.35) then
            return
        end;
        local _rm0gnwbvp0chv = (_rneymk9m4wxbk[55])();
        local _roxn833rmq6x8 = (((type)(_rm0gnwbvp0chv) == "table") and ((_rm0gnwbvp0chv)["CanPickWeapons"] == true));
        local _r8hfyz9abpjna = ((_rneymk9m4wxbk[1])["aheadOfTime"])();
        if ((((not _rrtdr5okrwx1j) and (not _rpi1o4467s6j4)) and (not _roxn833rmq6x8)) and (not _r8hfyz9abpjna)) then
            return
        end;
        if ((not (_rneymk9m4wxbk[1])["pickWeapons"]) and (not _rneymk9m4wxbk[51])) then
            return
        end;
        local _ro26gbrsx32ua = (_rneymk9m4wxbk[166])();
        local _r64z6xpqfr7c5 = ((table)["concat"])(_ro26gbrsx32ua, "|");
        if (((not _rrtdr5okrwx1j) and _roxn833rmq6x8) and (_r64z6xpqfr7c5 == ((_rneymk9m4wxbk[1])["serverLoadout"])(
        ))) then
            return
        end;
        local _r9rvsznabhore = (_rneymk9m4wxbk[1])["pickWeapons"];
        if ((_r8hfyz9abpjna and (not _roxn833rmq6x8)) and _rneymk9m4wxbk[51]) then
            _r9rvsznabhore = _rneymk9m4wxbk[51]
        end;
        if (not _r9rvsznabhore) then
            return
        end;
        _rneymk9m4wxbk[163] = ((os)["clock"])();
        local _rjlc01rwq3t71 = (pcall)(
            function()
                (_r9rvsznabhore):FireServer(_ro26gbrsx32ua)
            end
        );
        local _rmk9g2v39aeci = ((table)["concat"])(_ro26gbrsx32ua, " | ");
        _rneymk9m4wxbk[78] = ((((_rjlc01rwq3t71 and "Applied ") or "Failed ")) .. ((tostring)(
            _r9yjly8l9png3
        ) .. ("\n" .. _rmk9g2v39aeci)));
        if (not _rneymk9m4wxbk[49]) then
            _rneymk9m4wxbk[79] = ("chosen: " .. _rmk9g2v39aeci)
        end;
        if (_rrtdr5okrwx1j and (_rneymk9m4wxbk[38])()) then
            (_rneymk9m4wxbk[3]):Notification(
                {["Name"] = ((_rjlc01rwq3t71 and "loadout applied") or "loadout failed"), ["Time"] = (2743 + -2741)}
            )
        end
    end;
    ((task)["spawn"])(
        function()
            while (_rneymk9m4wxbk[38])() do
                local _rytbfqr82gqrm = (((_rylxhztgg3csa[1])["rage"] and ((_rylxhztgg3csa[1])["rage"])["active"]) and ((((_rylxhztgg3csa[1])["rage"])["cfg"])["autoLoadout"] == true));
                local _rf89tbqpwefwa = (((_rylxhztgg3csa[1])["sniperDuel"] and ((_rylxhztgg3csa[1])["sniperDuel"])["active"]) and (((_rylxhztgg3csa[1])["sniperDuel"])["enabled"] ~= false));
                if ((_rneymk9m4wxbk[74] or _rytbfqr82gqrm) or _rf89tbqpwefwa) then
                    local _re3mkjjops8q4 = (_rneymk9m4wxbk[55])();
                    local _ren26fwwo9gdg = (((type)(_re3mkjjops8q4) == "table") and ((_re3mkjjops8q4)["CanPickWeapons"] == true));
                    if (_ren26fwwo9gdg and (not _rneymk9m4wxbk[164])) then
                        _rneymk9m4wxbk[165] = (27984 + -27984)
                    end;
                    if _ren26fwwo9gdg then
                        local _r6pdzcjqrbqri = ((table)["concat"])((_rneymk9m4wxbk[166])(), "|");
                        if ((_rneymk9m4wxbk[165] < (((((_rytbfqr82gqrm or _rf89tbqpwefwa)) and (737 - 729)) or (62100 + -62096)))) and (((_rneymk9m4wxbk[1])["serverLoadout"])(
                        ) ~= _r6pdzcjqrbqri)) then
                            _rneymk9m4wxbk[165] += (53663 + -53662);
                            (_rneymk9m4wxbk[56])("auto", true)
                        end
                    end;
                    _rneymk9m4wxbk[164] = _ren26fwwo9gdg
                else
                    _rneymk9m4wxbk[164] = false
                end;
                ((task)["wait"])(0.4)
            end
        end
    );
    (_rneymk9m4wxbk[75]):Set(_rneymk9m4wxbk[74]);
    _rneymk9m4wxbk[167] = (setmetatable)({}, {["__mode"] = "k"});
    _rneymk9m4wxbk[168] = function(_r5n2tx5ryi6ro)
        if (((type)(_r5n2tx5ryi6ro) ~= "table") or ((type)((_r5n2tx5ryi6ro)["Get"]) ~= "function")) then
            return
        end;
        if (_rneymk9m4wxbk[167])[_r5n2tx5ryi6ro] then
            return
        end;
        (_rneymk9m4wxbk[167])[_r5n2tx5ryi6ro] = true;
        (pcall)(
            function()
                ((_r5n2tx5ryi6ro):GetDataChangedSignal("CanPickWeapons")):Connect(
                    function(_rmc96px73qt5)
                        if (_rmc96px73qt5 and (_rneymk9m4wxbk[38])()) then
                            ((task)["delay"])(
                                0.1,
                                function()
                                    if (_rneymk9m4wxbk[38])() then
                                        (_rneymk9m4wxbk[56])("pick window")
                                    end
                                end
                            )
                        end
                    end
                )
            end
        );
        local _rbcww0rzbvve5, _rb43ay6eie3ny = (pcall)(
            function()
                return (_r5n2tx5ryi6ro):Get("CanPickWeapons")
            end
        );
        if (_rbcww0rzbvve5 and _rb43ay6eie3ny) then
            (_rneymk9m4wxbk[56])("fighter ready")
        end
    end;
    if (_rneymk9m4wxbk[53] and (_rneymk9m4wxbk[53])["ObjectAdded"]) then
        ((_rneymk9m4wxbk[53])["ObjectAdded"]):Connect(
            function(...)
                if (not (_rneymk9m4wxbk[38])()) then
                    return
                end;
                for _rm19psclgn1zg, _ramz4ybfg7flo in (ipairs)(((table)["pack"])(...)) do
                    (_rneymk9m4wxbk[168])(_ramz4ybfg7flo)
                end
            end
        )
    end;
    ((_rneymk9m4wxbk[11])["CharacterAdded"]):Connect(
        function()
            if (not (_rneymk9m4wxbk[38])()) then
                return
            end;
            ((task)["delay"])(
                0.5,
                function()
                    if (not (_rneymk9m4wxbk[38])()) then
                        return
                    end;
                    local _roc3zrb6afyrz = (_rneymk9m4wxbk[53] and (_rneymk9m4wxbk[53])["LocalFighter"]);
                    if _roc3zrb6afyrz then
                        (_rneymk9m4wxbk[168])(_roc3zrb6afyrz)
                    else
                        (_rneymk9m4wxbk[56])("respawn")
                    end
                end
            )
        end
    );
    if (_rneymk9m4wxbk[52] and (_rneymk9m4wxbk[52])["LocalPlayerJoinedDuel"]) then
        ((_rneymk9m4wxbk[52])["LocalPlayerJoinedDuel"]):Connect(
            function()
                if (not (_rneymk9m4wxbk[38])()) then
                    return
                end;
                ((task)["delay"])(
                    0.5,
                    function()
                        if (not (_rneymk9m4wxbk[38])()) then
                            return
                        end;
                        local _r448l8ebb2gji = (_rneymk9m4wxbk[53] and (_rneymk9m4wxbk[53])["LocalFighter"]);
                        if _r448l8ebb2gji then
                            (_rneymk9m4wxbk[168])(_r448l8ebb2gji)
                        else
                            (_rneymk9m4wxbk[56])("joined duel")
                        end
                    end
                )
            end
        )
    end;
    ((task)["delay"])(
        (34207 + -34206),
        function()
            if (not (_rneymk9m4wxbk[38])()) then
                return
            end;
            local _r7blwinzhg1vn = (_rneymk9m4wxbk[53] and (_rneymk9m4wxbk[53])["LocalFighter"]);
            if _r7blwinzhg1vn then
                (_rneymk9m4wxbk[168])(_r7blwinzhg1vn)
            else
                (_rneymk9m4wxbk[56])("startup")
            end
        end
    );
    do
        local _rqky9d0a2gn5h = {
            (setmetatable)({}, {["__mode"] = "k"}), (setmetatable)({}, {["__mode"] = "k"})
        };
        _rneymk9m4wxbk[169] = _rqky9d0a2gn5h[1];
        _rneymk9m4wxbk[170] = _rqky9d0a2gn5h[2]
    end;
    _rneymk9m4wxbk[171] = nil;
    (_rneymk9m4wxbk[1])["camera"] = (workspace)["CurrentCamera"];
    _rneymk9m4wxbk[172] = function(_rfpt9ozp37kst)
        if (not ((((_rfpt9ozp37kst and (_rfpt9ozp37kst):IsDescendantOf(game)) and (_rfpt9ozp37kst)["Visible"]) and ((_rfpt9ozp37kst)["TextTransparency"] < (2149 - 2148))))) then
            return false
        end;
        local _r2tmkix59hgja, _rzh6uz852t45d =
            (_rfpt9ozp37kst)["AbsolutePosition"], (_rfpt9ozp37kst)["AbsoluteSize"];
        local _rqi33xr4v9taq = ((_rneymk9m4wxbk[1])["camera"])["ViewportSize"];
        if (((_rzh6uz852t45d)["X"] <= (47646 - 47636)) or ((_rzh6uz852t45d)["Y"] <= (59904 + -59894))) then
            return false
        end;
        if (((((_r2tmkix59hgja)["X"] < (9578 + -9578)) or ((_r2tmkix59hgja)["Y"] < (33489 - 33489))) or (((_r2tmkix59hgja)["X"] + (_rzh6uz852t45d)["X"]) > (_rqi33xr4v9taq)["X"])) or (((_r2tmkix59hgja)["Y"] + (_rzh6uz852t45d)["Y"]) > (_rqi33xr4v9taq)["Y"])) then
            return false
        end;
        local _rskj9r0n9me79 = (_rfpt9ozp37kst)["Parent"];
        while (_rskj9r0n9me79 and (_rskj9r0n9me79):IsA("GuiObject")) do
            if (not (_rskj9r0n9me79)["Visible"]) then
                return false
            end;
            _rskj9r0n9me79 = (_rskj9r0n9me79)["Parent"]
        end;
        return true
    end;
    _rneymk9m4wxbk[173] = function(_r9s40q1yw81y9)
        local _rgba5zfb0sexn = (_rneymk9m4wxbk[43])((_r9s40q1yw81y9)["Text"]);
        for _r2haz7xpb5o57, _rukzaxfetl1dv in (ipairs)(_rneymk9m4wxbk[137]) do
            if (_rgba5zfb0sexn == _rukzaxfetl1dv) then
                return _r2haz7xpb5o57
            end
        end;
        return nil
    end;
    (_rneymk9m4wxbk[1])["spamClick"] = function(_rejeumrwg79iq)
        while ((((_rneymk9m4wxbk[38])() and _rneymk9m4wxbk[89]) and (_rneymk9m4wxbk[172])(
            _rejeumrwg79iq
        )) and (_rneymk9m4wxbk[171] == _rejeumrwg79iq)) do
            local _rbllt3r83f1i3, _rxhlb82i87el6 =
                (_rejeumrwg79iq)["AbsolutePosition"], (_rejeumrwg79iq)["AbsoluteSize"];
            local _rmty5mrq2hfbq, _rwy578d9j4vyk =
                ((_rbllt3r83f1i3)["X"] + ((_rxhlb82i87el6)["X"] / (65043 - 65041))),
                (((_rbllt3r83f1i3)["Y"] + ((_rxhlb82i87el6)["Y"] / (19947 - 19945))) + (40903 - 40867));
            if (not (_rneymk9m4wxbk[7])(_rmty5mrq2hfbq, _rwy578d9j4vyk)) then
                if (not (_rneymk9m4wxbk[8])(_rejeumrwg79iq)) then
                    break
                end
            end;
            ((task)["wait"])(0.05)
        end;
        if (_rneymk9m4wxbk[171] == _rejeumrwg79iq) then
            _rneymk9m4wxbk[171] = nil
        end
    end;
    _rneymk9m4wxbk[174] = function()
        if (not (_rneymk9m4wxbk[38])()) then
            return
        end;
        local _r2nyi5xedfjzd, _rudzcxzxktwm4 = nil, (16590 - 16491);
        for _rggqe2sow4525, _rfhho9z1dxgcj in (pairs)(_rneymk9m4wxbk[169]) do
            if (_rneymk9m4wxbk[172])(_rggqe2sow4525) then
                local _rj59hysf5by5z = (_rneymk9m4wxbk[173])(_rggqe2sow4525);
                if (_rj59hysf5by5z and (_rj59hysf5by5z < _rudzcxzxktwm4)) then
                    _r2nyi5xedfjzd, _rudzcxzxktwm4 = _rggqe2sow4525, _rj59hysf5by5z
                end
            end
        end;
        if (_r2nyi5xedfjzd and (_rneymk9m4wxbk[171] ~= _r2nyi5xedfjzd)) then
            _rneymk9m4wxbk[171] = _r2nyi5xedfjzd;
            ((task)["spawn"])((_rneymk9m4wxbk[1])["spamClick"], _r2nyi5xedfjzd)
        elseif ((not _r2nyi5xedfjzd) and _rneymk9m4wxbk[171]) then
            _rneymk9m4wxbk[171] = nil
        end
    end;
    _rneymk9m4wxbk[175] = function(_rs8ht0wo2b8kw)
        if ((not (((_rs8ht0wo2b8kw):IsA("TextLabel") or (_rs8ht0wo2b8kw):IsA("TextButton")))) or (_rneymk9m4wxbk[170])[_rs8ht0wo2b8kw]) then
            return
        end;
        (_rneymk9m4wxbk[170])[_rs8ht0wo2b8kw] = true;
        local function _rv200rbnq0tee()
            if (not (_rneymk9m4wxbk[38])()) then
                return
            end;
            if (_rneymk9m4wxbk[173])(_rs8ht0wo2b8kw) then
                (_rneymk9m4wxbk[169])[_rs8ht0wo2b8kw] = true
            else
                (_rneymk9m4wxbk[169])[_rs8ht0wo2b8kw] = nil
            end;
            (_rneymk9m4wxbk[174])()
        end;
        ((_rs8ht0wo2b8kw):GetPropertyChangedSignal("Text")):Connect(_rv200rbnq0tee);
        ((_rs8ht0wo2b8kw):GetPropertyChangedSignal("Visible")):Connect(_rneymk9m4wxbk[174]);
        ((_rs8ht0wo2b8kw):GetPropertyChangedSignal("AbsolutePosition")):Connect(_rneymk9m4wxbk[174]);
        (_rv200rbnq0tee)()
    end;
    for _ruwluq5z65ac5, _rp0f2mo7akz5s in (ipairs)(
        ((_rneymk9m4wxbk[11])["PlayerGui"]):GetDescendants()
    ) do
        (_rneymk9m4wxbk[175])(_rp0f2mo7akz5s)
    end;
    (((_rneymk9m4wxbk[11])["PlayerGui"])["DescendantAdded"]):Connect(
        function(_r85pbsiri1v9x)
            ((task)["defer"])(
                function()
                    if (_rneymk9m4wxbk[38])() then
                        (_rneymk9m4wxbk[175])(_r85pbsiri1v9x)
                    end
                end
            )
        end
    );
    (_rneymk9m4wxbk[58])((_rneymk9m4wxbk[140])["Value"]);
    _rneymk9m4wxbk[176] = function(_rmtgqv5elax2q)
        if (not _rmtgqv5elax2q) then
            return
        end;
        local _r9r3jiv2eic66 = _rmtgqv5elax2q;
        while (_r9r3jiv2eic66 and (not (_r9r3jiv2eic66):IsA("GuiButton"))) do
            _r9r3jiv2eic66 = (_r9r3jiv2eic66)["Parent"]
        end;
        if (_r9r3jiv2eic66 and (_rneymk9m4wxbk[8])(_r9r3jiv2eic66)) then
            return
        end;
        local _rq1i4avlwl8c = (_r9r3jiv2eic66 or _rmtgqv5elax2q);
        local _r9ucc9m2wfpsa, _r9vwjyqrc1lje =
            (_rq1i4avlwl8c)["AbsolutePosition"], (_rq1i4avlwl8c)["AbsoluteSize"];
        if (((_r9vwjyqrc1lje)["X"] > (14881 + -14879)) and ((_r9vwjyqrc1lje)["Y"] > (20147 - 20145))) then
            local _r2k8f3oc0puoi, _ryfr9n1tq2b3z =
                ((_r9ucc9m2wfpsa)["X"] + ((_r9vwjyqrc1lje)["X"] / (59691 - 59689))),
                ((_r9ucc9m2wfpsa)["Y"] + ((_r9vwjyqrc1lje)["Y"] / (53195 + -53193)));
            (_rneymk9m4wxbk[7])(_r2k8f3oc0puoi, _ryfr9n1tq2b3z)
        end
    end;
    (_rneymk9m4wxbk[1])["mapVoteScope"] = function()
        local _rh0dqzyw5d5s;
        for _r5ujmio83y7pd, _r3m5vy0ks3yt8 in (ipairs)(
            ((_rneymk9m4wxbk[11])["PlayerGui"]):GetDescendants()
        ) do
            if ((_r3m5vy0ks3yt8)["Name"] == "Voting") then
                _rh0dqzyw5d5s = _r3m5vy0ks3yt8;
                break
            end
        end;
        if (not _rh0dqzyw5d5s) then
            return nil
        end;
        local _r9x1swrnhw3sv = (_rh0dqzyw5d5s):FindFirstChild("Maps");
        if (not _r9x1swrnhw3sv) then
            return nil
        end;
        local _r23ningi8a990 = (_r9x1swrnhw3sv):FindFirstChild("MapsList");
        local _romuzstxue4bv = (_r9x1swrnhw3sv):FindFirstChild("MapsCenter");
        if (((_r23ningi8a990 and (_r23ningi8a990)["Visible"])) or ((_romuzstxue4bv and (_romuzstxue4bv)["Visible"]))) then
            return _r9x1swrnhw3sv
        end;
        return nil
    end;
    (_rneymk9m4wxbk[1])["clickMapIn"] = function(_rs8bm7wlbajvk, _roxq6v3ionrk5)
        local _rtv2d9z4pcusi;
        for _rgx2zmnu0wl97, _r7627fhfbid9 in (ipairs)((_rs8bm7wlbajvk):GetDescendants()) do
            if ((((_r7627fhfbid9):IsA("TextLabel") or (_r7627fhfbid9):IsA("TextButton"))) and (_rneymk9m4wxbk[172])(
                _r7627fhfbid9
            )) then
                local _r77cokliwm8pt, _ruqt9gbj1l2tz = (pcall)(
                    function()
                        return (_r7627fhfbid9)["Text"]
                    end
                );
                if (_r77cokliwm8pt and ((type)(_ruqt9gbj1l2tz) == "string")) then
                    local _rqp4c2dp23rxx = (_rneymk9m4wxbk[43])(_ruqt9gbj1l2tz);
                    if (_rqp4c2dp23rxx == _roxq6v3ionrk5) then
                        (_rneymk9m4wxbk[176])(_r7627fhfbid9);
                        return true
                    elseif ((not _rtv2d9z4pcusi) and (_rqp4c2dp23rxx == ("map" .. _roxq6v3ionrk5))) then
                        _rtv2d9z4pcusi = _r7627fhfbid9
                    end
                end
            end
        end;
        if _rtv2d9z4pcusi then
            (_rneymk9m4wxbk[176])(_rtv2d9z4pcusi);
            return true
        end;
        return false
    end;
    ((task)["spawn"])(
        function()
            local _rrdmac477trxs = (18381 - 18381);
            while (_rneymk9m4wxbk[38])() do
                if _rneymk9m4wxbk[151] then
                    local _r57e17w16lxlt = ((os)["clock"])();
                    local _rndgxbtemvo93 = ((_rneymk9m4wxbk[1])["mapVoteScope"])();
                    if (_rndgxbtemvo93 and ((_r57e17w16lxlt - _rrdmac477trxs) > 0.75)) then
                        local _r90ytm8ygvlho = (_rneymk9m4wxbk[43])(_rneymk9m4wxbk[149]);
                        if ((_r90ytm8ygvlho ~= "") and ((_rneymk9m4wxbk[1])["clickMapIn"])(
                            _rndgxbtemvo93, _r90ytm8ygvlho
                        )) then
                            _rrdmac477trxs = _r57e17w16lxlt;
                            if _rneymk9m4wxbk[153] then
                                (_rneymk9m4wxbk[153]):SetText(
                                    ("voted: " .. (tostring)(_rneymk9m4wxbk[149]))
                                )
                            end
                        end
                    end
                end;
                ((task)["wait"])(0.35)
            end
        end
    );
    do
        local _rkeoy3p8gvbas = {};
        _rkeoy3p8gvbas[1] = function()
            local function _rjc9cehc0pcwb(_rjw7mvtmuogtf)
                if (not (((_rjw7mvtmuogtf and (_rjw7mvtmuogtf):IsA("GuiObject")) and (_rjw7mvtmuogtf)["Visible"]))) then
                    return false
                end;
                local _r2qsu5hfb35xa = (_rjw7mvtmuogtf)["Parent"];
                while (_r2qsu5hfb35xa and (_r2qsu5hfb35xa ~= (_rneymk9m4wxbk[11])["PlayerGui"])) do
                    if ((_r2qsu5hfb35xa):IsA("GuiObject") and (not (_r2qsu5hfb35xa)["Visible"])) then
                        return false
                    end;
                    _r2qsu5hfb35xa = (_r2qsu5hfb35xa)["Parent"]
                end;
                return true
            end;
            local function _ri314mfu3il4o()
                local _r3tlsb19y4eg9 = nil;
                for _rcgzsiixt5bkx, _roip85rwirya4 in (ipairs)(
                    ((_rneymk9m4wxbk[11])["PlayerGui"]):GetDescendants()
                ) do
                    if ((_roip85rwirya4):IsA("GuiObject") and (_rjc9cehc0pcwb)(_roip85rwirya4)) then
                        if ((_roip85rwirya4)["Name"] == "Voting") then
                            return _roip85rwirya4
                        elseif (not _r3tlsb19y4eg9) then
                            local _r55enshgnph7o = ((string)["lower"])((_roip85rwirya4)["Name"]);
                            if (((string)["find"])(_r55enshgnph7o, "voting", (49003 - 49002), true) ~= nil) then
                                _r3tlsb19y4eg9 = _roip85rwirya4
                            end
                        end
                    end
                end;
                return _r3tlsb19y4eg9
            end;
            local function _rbhs4438e55sb(_r19d18qjk3ckd)
                local _rkgx2ifmpnt88 = (((_r19d18qjk3ckd == "weapon") and (_rneymk9m4wxbk[31])["weaponCatalog"]) or (_rneymk9m4wxbk[31])["mapCatalog"]);
                if (((type)(_rkgx2ifmpnt88) == "table") and ((#_rkgx2ifmpnt88) > (61510 - 61510))) then
                    return _rkgx2ifmpnt88
                end;
                return nil
            end;
            local function _rl0ufkdo9y7rh(_rlalzl22t16ux)
                local _r2r8alzi649bp = {};
                if ((_rlalzl22t16ux)["Name"] and ((_rlalzl22t16ux)["Name"] ~= "")) then
                    (_r2r8alzi649bp)[((#_r2r8alzi649bp) + (46724 - 46723))] = (_rlalzl22t16ux)["Name"]
                end;
                for _rw8jc643fbnxp, _r7dkmtw4utowm in (ipairs)((_rlalzl22t16ux):GetDescendants()) do
                    if ((_r7dkmtw4utowm):IsA("TextLabel") or (_r7dkmtw4utowm):IsA("TextButton")) then
                        local _rfjl2p4guml1b, _r5rzdwhqycvgp = (pcall)(
                            function()
                                return (_r7dkmtw4utowm)["Text"]
                            end
                        );
                        if ((_rfjl2p4guml1b and ((type)(_r5rzdwhqycvgp) == "string")) and (_r5rzdwhqycvgp ~= "")) then
                            (_r2r8alzi649bp)[((#_r2r8alzi649bp) + (52321 - 52320))] = _r5rzdwhqycvgp
                        end
                    end;
                    local _rtmqvn3rxac2f, _rde2kv41do3pj = (pcall)(
                        function()
                            return (_r7dkmtw4utowm):GetAttributes()
                        end
                    );
                    if (_rtmqvn3rxac2f and ((type)(_rde2kv41do3pj) == "table")) then
                        for _r1eeaqbz3oved, _r2lbgpqjmkjxq in (pairs)(_rde2kv41do3pj) do
                            if (((type)(_r2lbgpqjmkjxq) == "string") and (_r2lbgpqjmkjxq ~= "")) then
                                (_r2r8alzi649bp)[((#_r2r8alzi649bp) + (37091 + -37090))] = _r2lbgpqjmkjxq
                            end
                        end
                    end
                end;
                return _r2r8alzi649bp
            end;
            local function _r2z083bp5uy80(_rgjtpulvve08s, _rup0rtx3lijvj)
                local _rdf4iyqapha81 = (_rl0ufkdo9y7rh)(_rgjtpulvve08s);
                if (not _rup0rtx3lijvj) then
                    for _rg0qhjni8j9hx, _ri2vgdmoma2yf in (ipairs)(_rdf4iyqapha81) do
                        local _rq1lx8v5lzvsd = ((string)["lower"])(_ri2vgdmoma2yf);
                        if ((((_rq1lx8v5lzvsd ~= "chance") and (not ((string)["match"])(
                            _ri2vgdmoma2yf, "^%d+%%$"
                        ))) and (_rq1lx8v5lzvsd ~= "banned")) and (_rq1lx8v5lzvsd ~= "ban")) then
                            return _ri2vgdmoma2yf, (9025 + -9025)
                        end
                    end;
                    return (_rgjtpulvve08s)["Name"], (25954 - 25954)
                end;
                local _r9k21ptxzxtu3, _r6qxdl0f6p8ij, _rlz99427c0u0o =
                    nil, (34088 - 34088), (math)["huge"];
                for _rqrf17ekp8ky6, _r7cdp5pmnrtbi in (ipairs)(_rdf4iyqapha81) do
                    local _ru7d0wcfhub0g = (_rneymk9m4wxbk[43])(_r7cdp5pmnrtbi);
                    if ((_ru7d0wcfhub0g ~= "") and (not ((string)["match"])(
                        _r7cdp5pmnrtbi, "^%d+%%$"
                    ))) then
                        for _rawpn5m7mw217, _rgp5i3q3w2tpo in (ipairs)(_rup0rtx3lijvj) do
                            local _rbe5p14vntkpd = (_rneymk9m4wxbk[43])(_rgp5i3q3w2tpo);
                            if (_rbe5p14vntkpd ~= "") then
                                local _r6m2169r760o8 = (13748 - 13748);
                                if (_ru7d0wcfhub0g == _rbe5p14vntkpd) then
                                    _r6m2169r760o8 = (48012 + -48009)
                                elseif (((string)["find"])(
                                    _ru7d0wcfhub0g, _rbe5p14vntkpd, (27609 + -27608), true
                                ) ~= nil) then
                                    _r6m2169r760o8 = (8058 + -8056)
                                elseif (((#_ru7d0wcfhub0g) >= (7268 + -7264)) and (((string)["find"])(
                                    _rbe5p14vntkpd, _ru7d0wcfhub0g, (25713 - 25712), true
                                ) ~= nil)) then
                                    _r6m2169r760o8 = (26204 + -26203)
                                end;
                                if ((_r6m2169r760o8 > (64389 + -64389)) and (((_r6m2169r760o8 > _r6qxdl0f6p8ij) or (((_r6m2169r760o8 == _r6qxdl0f6p8ij) and ((#_ru7d0wcfhub0g) < _rlz99427c0u0o)))))) then
                                    _r9k21ptxzxtu3, _r6qxdl0f6p8ij, _rlz99427c0u0o =
                                        _rgp5i3q3w2tpo, _r6m2169r760o8, (#_ru7d0wcfhub0g)
                                end
                            end
                        end
                    end
                end;
                if _r9k21ptxzxtu3 then
                    return _r9k21ptxzxtu3, _r6qxdl0f6p8ij
                end;
                for _rabwkywwvil2y, _reb15jr49zbyj in (ipairs)(_rdf4iyqapha81) do
                    local _rf5fj6k8hdeum = ((string)["lower"])(_reb15jr49zbyj);
                    if ((((_rf5fj6k8hdeum ~= "chance") and (_rf5fj6k8hdeum ~= "banned")) and (_rf5fj6k8hdeum ~= "ban")) and (not ((string)["match"])(
                        _reb15jr49zbyj, "^%d+%%$"
                    ))) then
                        return _reb15jr49zbyj, (61312 + -61312)
                    end
                end;
                return (_rgjtpulvve08s)["Name"], (31658 + -31658)
            end;
            local function _rafocvf9fge5q(_rl2tuqtgatif3, _r5sqoogjztvck)
                local _riln6itugtl6b = (_rneymk9m4wxbk[43])(_rl2tuqtgatif3);
                if (_riln6itugtl6b == "") then
                    return false
                end;
                for _rt8hfi8gwyzqf, _r7uj1ixb24z3r in (ipairs)(_r5sqoogjztvck) do
                    local _r5xbn0zhfksia = (_rneymk9m4wxbk[43])(_r7uj1ixb24z3r);
                    if ((_r5xbn0zhfksia ~= "") and (((string)["find"])(
                        _riln6itugtl6b, _r5xbn0zhfksia, (21803 + -21802), true
                    ) ~= nil)) then
                        return true
                    end
                end;
                return false
            end;
            local function _r9jmp10w88d8t(_r5o3u9l5dbxs8)
                if (((not _r5o3u9l5dbxs8) or (not (_r5o3u9l5dbxs8)["Parent"])) or (not (_rjc9cehc0pcwb)(
                    _r5o3u9l5dbxs8
                ))) then
                    return true
                end;
                local function _rbg3583ao7xk(_rvieehqi3k707)
                    if (not ((((_rvieehqi3k707)["Name"] == "Banned") or ((_rvieehqi3k707)["Name"] == "BanIcon")))) then
                        return false
                    end;
                    if (not (_rvieehqi3k707):IsA("GuiObject")) then
                        return false
                    end;
                    if ((_rvieehqi3k707)["Visible"] and (_rjc9cehc0pcwb)(_rvieehqi3k707)) then
                        return true
                    end;
                    for _rmwk6ppeqky3x, _r2wxdzyk3ubbk in (ipairs)(
                        (_rvieehqi3k707):GetDescendants()
                    ) do
                        if (((_r2wxdzyk3ubbk):IsA("GuiObject") and (_r2wxdzyk3ubbk)["Visible"]) and (_rjc9cehc0pcwb)(
                            _r2wxdzyk3ubbk
                        )) then
                            return true
                        end
                    end;
                    return false
                end;
                if (_rbg3583ao7xk)(_r5o3u9l5dbxs8) then
                    return true
                end;
                for _rqzznebi6vnlk, _rdix7z8wjsn91 in (ipairs)((_r5o3u9l5dbxs8):GetDescendants()) do
                    if (_rbg3583ao7xk)(_rdix7z8wjsn91) then
                        return true
                    end;
                    if ((_rdix7z8wjsn91):IsA("TextLabel") or (_rdix7z8wjsn91):IsA("TextButton")) then
                        local _rahjyy46b5bo5, _r1jcyxb8myq60 = (pcall)(
                            function()
                                return (_rdix7z8wjsn91)["Text"]
                            end
                        );
                        local _rndy6u3k4q4y9, _rbj50vtsevi9f = (pcall)(
                            function()
                                return (_rdix7z8wjsn91)["TextTransparency"]
                            end
                        );
                        if ((((_rahjyy46b5bo5 and ((type)(_r1jcyxb8myq60) == "string")) and (_rjc9cehc0pcwb)(
                            _rdix7z8wjsn91
                        )) and ((((not _rndy6u3k4q4y9) or ((type)(_rbj50vtsevi9f) ~= "number")) or (_rbj50vtsevi9f < 0.95)))) and (((string)["find"])(
                            ((string)["lower"])(_r1jcyxb8myq60), "banned", (42921 - 42920), true
                        ) ~= nil)) then
                            return true
                        end
                    end;
                    local _r5uuqk5duezd6, _rvrx8p5bjnhgz = (pcall)(
                        function()
                            return (_rdix7z8wjsn91):GetAttributes()
                        end
                    );
                    if (_r5uuqk5duezd6 and ((type)(_rvrx8p5bjnhgz) == "table")) then
                        for _rzb5anku8gj3y, _rrn5fg8meszih in (pairs)(_rvrx8p5bjnhgz) do
                            if ((type)(_rzb5anku8gj3y) == "string") then
                                local _rymj4inf1skts = ((string)["lower"])(_rzb5anku8gj3y);
                                if (((((((string)["find"])(
                                    _rymj4inf1skts, "banned", (48771 + -48770), true
                                ) ~= nil) or (_rymj4inf1skts == "voted")) or (_rymj4inf1skts == "selected"))) and (((((_rrn5fg8meszih == true) or (_rrn5fg8meszih == (34010 + -34009))) or (_rrn5fg8meszih == "1")) or (_rrn5fg8meszih == "true")))) then
                                    return true
                                end
                            end
                        end
                    end
                end;
                return false
            end;
            local function _rw7quxn4mep66(_rmhmp58rlrj74)
                local _r7w5l90ao7ydc = ((_rmhmp58rlrj74):FindFirstChild("RemainingBans") or (_rmhmp58rlrj74):FindFirstChild(
                    "RemainingBans", true
                ));
                local _rfrx3reccm7k6 = (_r7w5l90ao7ydc and (((_r7w5l90ao7ydc):FindFirstChild(
                    "Container"
                ) or _r7w5l90ao7ydc)));
                if (not _rfrx3reccm7k6) then
                    return nil
                end;
                local _r5rlrinsbvk3g = (24628 + -24628);
                for _rl062nl81p2s, _ree0qqfkgkxad in (ipairs)((_rfrx3reccm7k6):GetChildren()) do
                    if ((_ree0qqfkgkxad):IsA("GuiObject") and (_ree0qqfkgkxad)["Visible"]) then
                        _r5rlrinsbvk3g += (26151 - 26150)
                    end
                end;
                return _r5rlrinsbvk3g
            end;
            local function _r30dgpzywf2sr(_rkv4xyfrlb6sc)
                local _rsmr2jb6nsn7t = (_rkv4xyfrlb6sc):FindFirstChild("Weapons");
                if (not _rsmr2jb6nsn7t) then
                    local _rz5tv4inzoxpa, _ro5tjwbmx4hpt = (pcall)(
                        function()
                            return (_rkv4xyfrlb6sc):FindFirstChild("Weapons", true)
                        end
                    );
                    _rsmr2jb6nsn7t = ((_rz5tv4inzoxpa and _ro5tjwbmx4hpt) or nil)
                end;
                if (not (((_rsmr2jb6nsn7t and (_rsmr2jb6nsn7t):IsA("GuiObject")) and (_rsmr2jb6nsn7t)["Visible"]))) then
                    return {}
                end;
                local _r123llhsyjel7 = (_rbhs4438e55sb)("weapon");
                local function _rwm1sczg9360r(_r9b0qgjcrj633)
                    local _rkm0fvwc51u05 = {};
                    if (not _r9b0qgjcrj633) then
                        return _rkm0fvwc51u05
                    end;
                    for _rxaq7dln69ad, _rrqx68kbd0dha in (ipairs)((_r9b0qgjcrj633):GetChildren()) do
                        if ((_rrqx68kbd0dha):IsA("GuiObject") and (_rjc9cehc0pcwb)(_rrqx68kbd0dha)) then
                            (_rkm0fvwc51u05)[((#_rkm0fvwc51u05) + (10070 + -10069))] = _rrqx68kbd0dha
                        end
                    end;
                    return _rkm0fvwc51u05
                end;
                local function _rwb5ug4qtqc40(_renhr53ez5zn3)
                    if (not _r123llhsyjel7) then
                        return (#_renhr53ez5zn3)
                    end;
                    local _rg1ws658wsnsr = (5655 - 5655);
                    for _rxn2xj6ouno6u, _rv50hj18tjbxu in (ipairs)(_renhr53ez5zn3) do
                        local _r7ahhhz5ouul3, _rr7qwenyje2y1 = (_r2z083bp5uy80)(
                            _rv50hj18tjbxu, _r123llhsyjel7
                        );
                        if (_rr7qwenyje2y1 >= (37657 - 37655)) then
                            _rg1ws658wsnsr += (14701 + -14700)
                        end
                    end;
                    return _rg1ws658wsnsr
                end;
                local _rc9vf158dgp0 = ((_rsmr2jb6nsn7t):FindFirstChild("Container") or _rsmr2jb6nsn7t);
                local _rvt19um5znjez = ((_rc9vf158dgp0):FindFirstChild("List") or _rc9vf158dgp0);
                local _rz1e040ufl3lu = ((_rvt19um5znjez):FindFirstChild("Container") or _rvt19um5znjez);
                local _rjbdsyhi8ftgb = (_rwm1sczg9360r)(_rz1e040ufl3lu);
                if (((#_rjbdsyhi8ftgb) > (24933 - 24933)) and ((_rwb5ug4qtqc40)(_rjbdsyhi8ftgb) > (17052 + -17052))) then
                    return _rjbdsyhi8ftgb
                end;
                local _r2305j6iiva9x, _rbom6fhw2xjt = {}, {};
                for _ryi91s4rtvzwb, _rivd6wk2jsxhy in (ipairs)((_rsmr2jb6nsn7t):GetDescendants()) do
                    if (((_rivd6wk2jsxhy):IsA("GuiObject") and (_rjc9cehc0pcwb)(_rivd6wk2jsxhy)) and (_rivd6wk2jsxhy ~= _rsmr2jb6nsn7t)) then
                        local _rj8kdmn48l5pz, _rx71ctn4u7buu = (_r2z083bp5uy80)(
                            _rivd6wk2jsxhy, _r123llhsyjel7
                        );
                        if (_rx71ctn4u7buu >= (61359 + -61357)) then
                            local _rj950lb8tpgzg = (_rivd6wk2jsxhy)["Parent"];
                            if _rj950lb8tpgzg then
                                local _raptq1o5dbzyh = (_r2305j6iiva9x)[_rj950lb8tpgzg];
                                if (not _raptq1o5dbzyh) then
                                    _raptq1o5dbzyh = {};
                                    (_r2305j6iiva9x)[_rj950lb8tpgzg] = _raptq1o5dbzyh;
                                    (_rbom6fhw2xjt)[((#_rbom6fhw2xjt) + (21075 + -21074))] = _rj950lb8tpgzg
                                end;
                                (_raptq1o5dbzyh)[((#_raptq1o5dbzyh) + (10056 - 10055))] = _rivd6wk2jsxhy
                            end
                        end
                    end
                end;
                local _r209vgaww8t2m, _rev2tjlb7k847 = nil, (34260 - 34260);
                for _rne4cfn78gt2m, _rwthrd1szb7qg in (ipairs)(_rbom6fhw2xjt) do
                    local _rz4oybhrhdhta = (_r2305j6iiva9x)[_rwthrd1szb7qg];
                    if ((#_rz4oybhrhdhta) > _rev2tjlb7k847) then
                        _r209vgaww8t2m, _rev2tjlb7k847 = _rz4oybhrhdhta, (#_rz4oybhrhdhta)
                    end
                end;
                if _r209vgaww8t2m then
                    return _r209vgaww8t2m
                end;
                return _rjbdsyhi8ftgb
            end;
            local function _r1rj7edgfymyy(_ra5vgedduk7p2)
                local _r97hae9x7bg0t = (_ra5vgedduk7p2):FindFirstChild("Maps");
                if (not _r97hae9x7bg0t) then
                    local _ruf3a2wk2lw1a, _rniz4bzjq0c5n = (pcall)(
                        function()
                            return (_ra5vgedduk7p2):FindFirstChild("Maps", true)
                        end
                    );
                    _r97hae9x7bg0t = ((_ruf3a2wk2lw1a and _rniz4bzjq0c5n) or nil)
                end;
                if (not (((_r97hae9x7bg0t and (_r97hae9x7bg0t):IsA("GuiObject")) and (_rjc9cehc0pcwb)(
                    _r97hae9x7bg0t
                )))) then
                    return {}
                end;
                local _r2ff0clhk6ylh = (_rbhs4438e55sb)("map");
                if _r2ff0clhk6ylh then
                    local _ryblm5qz8ycdq, _rd9t8juvmxi7d = {}, {};
                    for _rggnakgi622ol, _r5q3119l5kdc in (ipairs)((_r97hae9x7bg0t):GetDescendants()) do
                        if (((_r5q3119l5kdc):IsA("GuiObject") and (_r5q3119l5kdc ~= _r97hae9x7bg0t)) and (_rjc9cehc0pcwb)(
                            _r5q3119l5kdc
                        )) then
                            local _r58r3jzwwthiz, _rozp8l32g5sl2 = (_r2z083bp5uy80)(
                                _r5q3119l5kdc, _r2ff0clhk6ylh
                            );
                            if (_rozp8l32g5sl2 >= (14260 - 14258)) then
                                local _rew2anfvjsg58 = (_r5q3119l5kdc)["Parent"];
                                if _rew2anfvjsg58 then
                                    local _r12k2bpxl93n4 = (_ryblm5qz8ycdq)[_rew2anfvjsg58];
                                    if (not _r12k2bpxl93n4) then
                                        _r12k2bpxl93n4 = {};
                                        (_ryblm5qz8ycdq)[_rew2anfvjsg58] = _r12k2bpxl93n4;
                                        (_rd9t8juvmxi7d)[((#_rd9t8juvmxi7d) + (32650 + -32649))] = _rew2anfvjsg58
                                    end;
                                    (_r12k2bpxl93n4)[((#_r12k2bpxl93n4) + (219 + -218))] = _r5q3119l5kdc
                                end
                            end
                        end
                    end;
                    local _rgt8jqhbztnp8, _reybhgxo2n3df = nil, (13509 + -13509);
                    for _rvzk4vqdgfxu7, _rzd5o8moegnkw in (ipairs)(_rd9t8juvmxi7d) do
                        local _rhc96l7emybpi = (_ryblm5qz8ycdq)[_rzd5o8moegnkw];
                        if ((#_rhc96l7emybpi) > _reybhgxo2n3df) then
                            _rgt8jqhbztnp8, _reybhgxo2n3df = _rhc96l7emybpi, (#_rhc96l7emybpi)
                        end
                    end;
                    if _rgt8jqhbztnp8 then
                        return _rgt8jqhbztnp8
                    end
                end;
                local _r37th5du18jm6 = (_r97hae9x7bg0t):FindFirstChild("MapsList");
                local _rjksvdeeu5xdi = (_r37th5du18jm6 and (((_r37th5du18jm6):FindFirstChild(
                    "Container"
                ) or _r37th5du18jm6)));
                local _rhqv8ab2yjebp = {};
                local function _rbkbtomwgdncg(_ro2ws2laafjos)
                    if (not ((_ro2ws2laafjos and (_ro2ws2laafjos):IsA("GuiObject")))) then
                        return false
                    end;
                    local _rlno7tqybnjz1 = false;
                    for _rw74pzvhau6ei, _rpcj5he9cx0s in (ipairs)((_ro2ws2laafjos):GetChildren()) do
                        if ((_rpcj5he9cx0s):IsA("GuiObject") and (_rjc9cehc0pcwb)(_rpcj5he9cx0s)) then
                            (_rhqv8ab2yjebp)[((#_rhqv8ab2yjebp) + (18025 + -18024))] = _rpcj5he9cx0s;
                            _rlno7tqybnjz1 = true
                        end
                    end;
                    return _rlno7tqybnjz1
                end;
                if _rjksvdeeu5xdi then
                    for _r1k3xnh208xx7, _rulgg1zn7mwrs in (ipairs)(
                        {"Maximized", "Minimized", "Centerer", "MapsCenter"}
                    ) do
                        local _rfdzxef64s6qe = ((_rjksvdeeu5xdi):FindFirstChild(_rulgg1zn7mwrs) or (_r97hae9x7bg0t):FindFirstChild(
                            _rulgg1zn7mwrs
                        ));
                        if (_rbkbtomwgdncg)(_rfdzxef64s6qe) then
                            return _rhqv8ab2yjebp
                        end
                    end;
                    if (_rbkbtomwgdncg)(_rjksvdeeu5xdi) then
                        return _rhqv8ab2yjebp
                    end
                end;
                (_rbkbtomwgdncg)((_r97hae9x7bg0t):FindFirstChild("MapsCenter"));
                return _rhqv8ab2yjebp
            end;
            local function _rch9cy34mflos(_rrt9z0fny3whf)
                for _rvcrgb9g4d575, _rr4nytf7ooobs in (ipairs)(_rrt9z0fny3whf) do
                    for _ryrtozx40wisf, _rk1wh4csogio0 in (ipairs)(
                        (_rr4nytf7ooobs):GetDescendants()
                    ) do
                        if ((_rk1wh4csogio0):IsA("TextLabel") and ((string)["match"])(
                            (_rk1wh4csogio0)["Text"], "%d+%%"
                        )) then
                            return true
                        end
                    end
                end;
                return false
            end;
            local function _rc54t2yuhokg5(_rebrjfawa71rp)
                if (_rebrjfawa71rp):IsA("GuiButton") then
                    return _rebrjfawa71rp
                end;
                for _r7v16kr6uvpgx, _rpa95zezew7vc in (ipairs)((_rebrjfawa71rp):GetDescendants()) do
                    if ((_rpa95zezew7vc):IsA("GuiButton") and (_rpa95zezew7vc)["Visible"]) then
                        return _rpa95zezew7vc
                    end
                end;
                local _rtb78bwreozwu = (_rebrjfawa71rp)["Parent"];
                while (_rtb78bwreozwu and (not (_rtb78bwreozwu):IsA("GuiButton"))) do
                    _rtb78bwreozwu = (_rtb78bwreozwu)["Parent"]
                end;
                if _rtb78bwreozwu then
                    return _rtb78bwreozwu
                end;
                for _ros1ayd3y0c5h, _ry8yg6jefsfig in (ipairs)((_rebrjfawa71rp):GetDescendants()) do
                    if (_ry8yg6jefsfig):IsA("GuiButton") then
                        return _ry8yg6jefsfig
                    end
                end;
                return _rebrjfawa71rp
            end;
            local function _r6dplznuzyzzj(_rftt8skxxthft)
                local _ri3k963hba8im = {};
                for _rj2c1ak9wjysr, _rto2u52ro8pmq in (ipairs)(
                    {"Activated", "MouseButton1Click", "MouseButton1Up"}
                ) do
                    local _rrwvvr6kkenl1, _r2i5bfz3fzzpc = (pcall)(
                        function()
                            return (_rftt8skxxthft)[_rto2u52ro8pmq]
                        end
                    );
                    if (_rrwvvr6kkenl1 and _r2i5bfz3fzzpc) then
                        (_ri3k963hba8im)[((#_ri3k963hba8im) + (36108 + -36107))] = _r2i5bfz3fzzpc
                    end
                end;
                return _ri3k963hba8im
            end;
            local function _rkjfro333dzf(_ro2p3ys3xd8o6, _ru3ewpps792jq)
                local _r8cg38rrq2jzq = (_rc54t2yuhokg5)(_ro2p3ys3xd8o6);
                if (_ru3ewpps792jq == "mouse") then
                    local _rw4idit8df1a7, _r4xp7nn9tq7ff = (pcall)(
                        function()
                            return (_r8cg38rrq2jzq)["AbsolutePosition"]
                        end
                    );
                    local _rer97u1ipa4m5, _rh1excdvggj6d = (pcall)(
                        function()
                            return (_r8cg38rrq2jzq)["AbsoluteSize"]
                        end
                    );
                    if (((((_rw4idit8df1a7 and _rer97u1ipa4m5) and _r4xp7nn9tq7ff) and _rh1excdvggj6d) and ((_rh1excdvggj6d)["X"] > (12695 + -12693))) and ((_rh1excdvggj6d)["Y"] > (54230 - 54228))) then
                        local _rhgxcsv41kdej, _r88yz5tw2bteb =
                            ((_r4xp7nn9tq7ff)["X"] + ((_rh1excdvggj6d)["X"] * 0.5)),
                            ((_r4xp7nn9tq7ff)["Y"] + ((_rh1excdvggj6d)["Y"] * 0.5));
                        if (_rneymk9m4wxbk[7])(_rhgxcsv41kdej, _r88yz5tw2bteb) then
                            return true
                        end
                    end;
                    return false
                end;
                if ((_ru3ewpps792jq == "fire") or (_ru3ewpps792jq == "signal")) then
                    if ((type)(firesignal) == "function") then
                        for _r4ajdmd4yq1bf, _r8c820pe93vdq in (ipairs)(
                            (_r6dplznuzyzzj)(_r8cg38rrq2jzq)
                        ) do
                            local _rygk6w5jaacua = (pcall)(firesignal, _r8c820pe93vdq);
                            if _rygk6w5jaacua then
                                return true
                            end
                        end
                    end;
                    if (_ru3ewpps792jq == "fire") then
                        return (_rneymk9m4wxbk[8])(_r8cg38rrq2jzq, true)
                    end;
                    return false
                end;
                if ((type)(getconnections) == "function") then
                    for _rx88mc19omy7o, _rfbiat1o6fsx2 in (ipairs)((_r6dplznuzyzzj)(_r8cg38rrq2jzq)) do
                        local _ri1dl30u9f8q3, _ro7finqgo5ec6 = (pcall)(
                            getconnections, _rfbiat1o6fsx2
                        );
                        if ((_ri1dl30u9f8q3 and ((type)(_ro7finqgo5ec6) == "table")) and ((#_ro7finqgo5ec6) > (28837 + -28837))) then
                            local _ripdt22vfkhd4 = (pcall)(
                                function()
                                    ((_ro7finqgo5ec6)[(11095 - 11094)]):Fire()
                                end
                            );
                            if _ripdt22vfkhd4 then
                                return true
                            end
                        end
                    end
                end;
                return false
            end;
            local function _rhstlq3xnghw7(_ragusllc49ky8, _rcv2dax4cdfon)
                if (((type)(_ragusllc49ky8) ~= "table") or ((#_ragusllc49ky8) == (59950 - 59950))) then
                    return (57290 + -57289)
                end;
                local _rio1u7d9zn3l4 = (_rneymk9m4wxbk[43])(_rcv2dax4cdfon);
                if (_rio1u7d9zn3l4 == "") then
                    return ((#_ragusllc49ky8) + (49507 - 49506))
                end;
                for _r7qb9ynk4dc5e, _r4893pqtbj3av in (ipairs)(_ragusllc49ky8) do
                    if ((_rneymk9m4wxbk[43])(_r4893pqtbj3av) == _rio1u7d9zn3l4) then
                        return _r7qb9ynk4dc5e
                    end
                end;
                for _rl2r2xrr4n7mg, _ro1mmunjjgpb3 in (ipairs)(_ragusllc49ky8) do
                    local _rd7m3ttj194cv = (_rneymk9m4wxbk[43])(_ro1mmunjjgpb3);
                    if ((_rd7m3ttj194cv ~= "") and (((string)["find"])(
                        _rio1u7d9zn3l4, _rd7m3ttj194cv, (59298 - 59297), true
                    ) ~= nil)) then
                        return _rl2r2xrr4n7mg
                    end
                end;
                return ((#_ragusllc49ky8) + (6290 - 6289))
            end;
            (_rneymk9m4wxbk[31])["rankPriority"] = _rhstlq3xnghw7;
            (_rneymk9m4wxbk[31])["rankMatch"] = _rafocvf9fge5q;
            local _rh02n07bgcm76 = {};
            local function _r4d9osag0o1y4(_r3ouiq7e03ipq, _ra9xmce1403za)
                local _r1cbbxb5haq29 = (_rw7quxn4mep66)(_r3ouiq7e03ipq);
                local function _rzhdhcjrbtabs()
                    if (_r9jmp10w88d8t)(_ra9xmce1403za) then
                        return true
                    end;
                    if (_r1cbbxb5haq29 ~= nil) then
                        local _rlobd074hqhvi = (_rw7quxn4mep66)(_r3ouiq7e03ipq);
                        if ((_rlobd074hqhvi ~= nil) and (_rlobd074hqhvi < _r1cbbxb5haq29)) then
                            return true
                        end
                    end;
                    return false
                end;
                (_rkjfro333dzf)(_ra9xmce1403za, "mouse");
                ((task)["wait"])(0.18);
                if (_rzhdhcjrbtabs)() then
                    return true
                end;
                (_rkjfro333dzf)(_ra9xmce1403za, "signal");
                ((task)["wait"])(0.16);
                if (_rzhdhcjrbtabs)() then
                    return true
                end;
                (_rkjfro333dzf)(_ra9xmce1403za, "fire");
                ((task)["wait"])(0.16);
                if (_rzhdhcjrbtabs)() then
                    return true
                end;
                ((task)["wait"])(0.14);
                return (_rzhdhcjrbtabs)()
            end;
            local function _rn96t723hp8qo(_r41bzw8f2ip1c)
                local _r1cckp5nrhppa, _riykuj4khtxy5 = (pcall)(
                    function()
                        return (_rneymk9m4wxbk[52]):GetDuel(_rneymk9m4wxbk[11])
                    end
                );
                if (not ((_r1cckp5nrhppa and _riykuj4khtxy5))) then
                    return nil
                end;
                local _rgo929ezgk9qx = (_riykuj4khtxy5)["LocalDueler"];
                if (not _rgo929ezgk9qx) then
                    return nil
                end;
                local function _ramz5mygxl777(_rnrnhv5liz2w8, ...)
                    local _rft5a1bzmts1, _r5n08vnx5m8dm = (pcall)(
                        function()
                            return (_rgo929ezgk9qx)[_rnrnhv5liz2w8]
                        end
                    );
                    if (not ((_rft5a1bzmts1 and ((type)(_r5n08vnx5m8dm) == "function")))) then
                        return nil
                    end;
                    local _ruley4i2i87co, _r2guzqnhf78i4 = (pcall)(
                        _r5n08vnx5m8dm, _rgo929ezgk9qx, ...
                    );
                    if _ruley4i2i87co then
                        return _r2guzqnhf78i4
                    end;
                    return nil
                end;
                local function _rz2pvnwmb7nww(_rqucj5hpgpcul)
                    local _rp5zhnbym27ge, _re0dtf2y00m9b = (pcall)(
                        function()
                            return (_riykuj4khtxy5):Get(_rqucj5hpgpcul)
                        end
                    );
                    if _rp5zhnbym27ge then
                        return _re0dtf2y00m9b
                    end;
                    return nil
                end;
                local _rt7w3rk7sfxs3 = (((_r41bzw8f2ip1c == "weapon") and "weapons") or "maps");
                local _ryvkg3rf8jvp0 = (_ramz5mygxl777)("VoteOptionsType");
                if (_ryvkg3rf8jvp0 == nil) then
                    _ryvkg3rf8jvp0 = (_rz2pvnwmb7nww)("VoteOptionsType")
                end;
                if (((type)(_ryvkg3rf8jvp0) ~= "string") or (((string)["lower"])(_ryvkg3rf8jvp0) ~= _rt7w3rk7sfxs3)) then
                    return nil
                end;
                local _rerssvwnht36m = (_ramz5mygxl777)("BansRemaining");
                if ((type)(_rerssvwnht36m) ~= "number") then
                    local _ru8ognhdvjgxc = (((_r41bzw8f2ip1c == "weapon") and "MaxWeaponBansPerTeam") or "MaxMapBansPerTeam");
                    local _rd2qx4tnx5ddk = (_rz2pvnwmb7nww)(_ru8ognhdvjgxc);
                    if ((type)(_rd2qx4tnx5ddk) == "number") then
                        local _rqyuxgyfni0pi = (_ramz5mygxl777)("GetTeamId");
                        local _rq49czlcam3zm = (_rz2pvnwmb7nww)("VoteBansRemaining");
                        local _rmldebddk0ey4 = (51062 - 51062);
                        if (((type)(_rq49czlcam3zm) == "table") and (_rqyuxgyfni0pi ~= nil)) then
                            _rmldebddk0ey4 = ((tonumber)(
                                ((_rq49czlcam3zm)[_rqyuxgyfni0pi] or (_rq49czlcam3zm)[(tostring)(
                                    _rqyuxgyfni0pi
                                )])
                            ) or (42176 - 42176))
                        end;
                        _rerssvwnht36m = (_rd2qx4tnx5ddk - _rmldebddk0ey4)
                    end
                end;
                if ((type)(_rerssvwnht36m) ~= "number") then
                    return nil
                end;
                local _ry5dnxgwkqssi = (_ramz5mygxl777)("VoteOptions");
                if (((type)(_ry5dnxgwkqssi) ~= "table") and ((type)(_ry5dnxgwkqssi) ~= "userdata")) then
                    _ry5dnxgwkqssi = (_rz2pvnwmb7nww)("VoteOptions")
                end;
                if (_ry5dnxgwkqssi == nil) then
                    return nil
                end;
                local _rqgohk6mkszjw, _r9th6g750t2da = {}, {};
                local function _r9wiv8l7uxzc1(_r9ft947iwmbjd, _rj9wsstjx0bgi)
                    if (((type)(_r9ft947iwmbjd) ~= "string") or (_r9ft947iwmbjd == "")) then
                        return
                    end;
                    local _rkmn3wpjeprrp = (_rj9wsstjx0bgi == true);
                    local _ruwwcfip5ni4e = (_ramz5mygxl777)("IsOptionBanned", _r9ft947iwmbjd);
                    if (_ruwwcfip5ni4e == true) then
                        _rkmn3wpjeprrp = true
                    end;
                    (_rqgohk6mkszjw)[((#_rqgohk6mkszjw) + (7274 + -7273))] = {
                        ["name"] = _r9ft947iwmbjd, ["banned"] = _rkmn3wpjeprrp
                    };
                    if _rkmn3wpjeprrp then
                        (_r9th6g750t2da)[(_rneymk9m4wxbk[43])(_r9ft947iwmbjd)] = true
                    end
                end;
                local _r90hkugng4eu = (pcall)(
                    function()
                        for _rk1bxssa25un4, _ry04ngbk6kyiw in (ipairs)(_ry5dnxgwkqssi) do
                            if (((type)(_ry04ngbk6kyiw) == "table") or ((type)(_ry04ngbk6kyiw) == "userdata")) then
                                local _r2e2at442173e, _rp0bm8uk24kbw = (pcall)(
                                    function()
                                        return (_ry04ngbk6kyiw)["Name"]
                                    end
                                );
                                if (_r2e2at442173e and ((type)(_rp0bm8uk24kbw) == "string")) then
                                    local _ronjuh9izooqf, _rq1ijj3ev0zw2 = (pcall)(
                                        function()
                                            return (_ry04ngbk6kyiw)["IsBanned"]
                                        end
                                    );
                                    (_r9wiv8l7uxzc1)(
                                        _rp0bm8uk24kbw,
                                        (((_ronjuh9izooqf and (_rq1ijj3ev0zw2 ~= nil)) and (_rq1ijj3ev0zw2 ~= false)) or false)
                                    )
                                end
                            elseif ((type)(_ry04ngbk6kyiw) == "string") then
                                (_r9wiv8l7uxzc1)(_ry04ngbk6kyiw, false)
                            end
                        end
                    end
                );
                if ((not _r90hkugng4eu) or ((#_rqgohk6mkszjw) == (35746 + -35746))) then
                    (pcall)(
                        function()
                            for _rqt9m93nqaisd, _rkq7ouda996yp in (pairs)(_ry5dnxgwkqssi) do
                                if ((type)(_rqt9m93nqaisd) == "string") then
                                    local _rmqooekx3vte2 = false;
                                    if (((type)(_rkq7ouda996yp) == "table") or ((type)(
                                        _rkq7ouda996yp
                                    ) == "userdata")) then
                                        local _rktyb9inrucfk, _r8rkusnmcsnh5 = (pcall)(
                                            function()
                                                return (_rkq7ouda996yp)["IsBanned"]
                                            end
                                        );
                                        _rmqooekx3vte2 = (((_rktyb9inrucfk and (_r8rkusnmcsnh5 ~= nil)) and (_r8rkusnmcsnh5 ~= false)) or false)
                                    elseif ((type)(_rkq7ouda996yp) == "boolean") then
                                        _rmqooekx3vte2 = _rkq7ouda996yp
                                    end;
                                    (_r9wiv8l7uxzc1)(_rqt9m93nqaisd, _rmqooekx3vte2)
                                end
                            end
                        end
                    )
                end;
                if ((#_rqgohk6mkszjw) == (47745 - 47745)) then
                    return nil
                end;
                return {
                    ["remaining"] = _rerssvwnht36m, ["options"] = _rqgohk6mkszjw,
                    ["banned"] = _r9th6g750t2da
                }
            end;
            local function _rq9c8zlr848mh(_rcore1nybdgdb)
                local _rqdtr3xumfkwk = (_rn96t723hp8qo)(_rcore1nybdgdb);
                return ((_rqdtr3xumfkwk and (_rqdtr3xumfkwk)["remaining"]) or nil)
            end;
            local function _rprgpdewv5m6r()
                local _r9qcgt541ydla, _rkagpvo40dl8w = (pcall)(
                    function()
                        return (_rneymk9m4wxbk[52]):GetDuel(_rneymk9m4wxbk[11])
                    end
                );
                if (not ((_r9qcgt541ydla and _rkagpvo40dl8w))) then
                    return nil
                end;
                local _rxfswwp397efw = (_rkagpvo40dl8w)["LocalDueler"];
                if (not _rxfswwp397efw) then
                    return nil
                end;
                local _r7uokna9ytt5w = nil;
                (pcall)(
                    function()
                        if ((type)((_rxfswwp397efw)["VoteOptionsType"]) == "function") then
                            _r7uokna9ytt5w = (_rxfswwp397efw):VoteOptionsType()
                        end
                    end
                );
                if ((type)(_r7uokna9ytt5w) ~= "string") then
                    (pcall)(
                        function()
                            _r7uokna9ytt5w = (_rkagpvo40dl8w):Get("VoteOptionsType")
                        end
                    )
                end;
                if ((type)(_r7uokna9ytt5w) ~= "string") then
                    return nil
                end;
                local _rsmduzyd2xq2a = ((string)["lower"])(_r7uokna9ytt5w);
                if ((_rsmduzyd2xq2a ~= "weapons") and (_rsmduzyd2xq2a ~= "maps")) then
                    return nil
                end;
                local _rggu2kmse6t55 = nil;
                (pcall)(
                    function()
                        if ((type)((_rxfswwp397efw)["BansRemaining"]) == "function") then
                            _rggu2kmse6t55 = (_rxfswwp397efw):BansRemaining()
                        end
                    end
                );
                if (((type)(_rggu2kmse6t55) == "number") and (_rggu2kmse6t55 <= (36434 + -36434))) then
                    return nil
                end;
                local _rq3z6198r6ryg = false;
                (pcall)(
                    function()
                        if ((type)((_rxfswwp397efw)["VoteOptions"]) == "function") then
                            local _r2k9vkuqyh7yn = (_rxfswwp397efw):VoteOptions();
                            if (_r2k9vkuqyh7yn ~= nil) then
                                local _r332zcbvedcu1, _roog32ftw837z = (pcall)(
                                    function()
                                        return (#_r2k9vkuqyh7yn)
                                    end
                                );
                                if (_r332zcbvedcu1 and (_roog32ftw837z > (15631 + -15631))) then
                                    _rq3z6198r6ryg = true
                                end;
                                if (not _rq3z6198r6ryg) then
                                    for _r1lckqoslk0g6 in (pairs)(_r2k9vkuqyh7yn) do
                                        _rq3z6198r6ryg = true;
                                        break
                                    end
                                end
                            end
                        end
                    end
                );
                if (not _rq3z6198r6ryg) then
                    return nil
                end;
                return _rsmduzyd2xq2a
            end;
            local function _rluzzvc16qx1m(_ra288f53f8wwp, _rpfzfnvvvlu2g)
                if (((type)(_rpfzfnvvvlu2g) ~= "string") or (_rpfzfnvvvlu2g == "")) then
                    return false
                end;
                local _rzaxhk1hnr0rj, _rs7wscbbcfpy3 = (pcall)(
                    function()
                        return ((_rneymk9m4wxbk[1])["findRemote"])("Duels", "Vote")
                    end
                );
                if (not ((_rzaxhk1hnr0rj and _rs7wscbbcfpy3))) then
                    return false
                end;
                local _r8kqve4qo7p2m, _ro55acqixy0xb = (pcall)(
                    function()
                        return (_rs7wscbbcfpy3)["FireServer"]
                    end
                );
                if (not ((_r8kqve4qo7p2m and ((type)(_ro55acqixy0xb) == "function")))) then
                    return false
                end;
                local _rwylub1604jm0 = (_rylxhztgg3csa[7])(
                    _ro55acqixy0xb, _rs7wscbbcfpy3, _rpfzfnvvvlu2g
                );
                return (_rwylub1604jm0 == true)
            end;
            local _rqg910hpnw92 = {["weapon"] = {}, ["map"] = {}};
            local function _rtix83e3ltlpq(_r45l9aldq9r2l, _r3morxuz4p91k)
                local _rv9eijo6zv532 = (_rqg910hpnw92)[_r45l9aldq9r2l];
                if (not _rv9eijo6zv532) then
                    return false
                end;
                local _rmo0wmwxmf6si = (_rv9eijo6zv532)[((string)["lower"])(_r3morxuz4p91k)];
                return ((_rmo0wmwxmf6si ~= nil) and (((((os)["clock"])() - _rmo0wmwxmf6si)) < 1.0))
            end;
            local function _r971ernatdqqh(_rkfkq8b21qgfb, _rz9m100no51c4)
                ((_rqg910hpnw92)[_rkfkq8b21qgfb])[((string)["lower"])(_rz9m100no51c4)] = ((os)["clock"])(
                )
            end;
            local _rrx182rixv8i5 = {["duel"] = nil, ["weapons"] = {}};
            _rneymk9m4wxbk[48] = function()
                local _ribj1pa12fcqm = {};
                local _ru74oep14ivfr, _ryv5r5ulvrgu0 = (pcall)(
                    function()
                        return (_rneymk9m4wxbk[52]):GetDuel(_rneymk9m4wxbk[11])
                    end
                );
                if ((_ru74oep14ivfr and _ryv5r5ulvrgu0) and ((_rrx182rixv8i5)["duel"] ~= _ryv5r5ulvrgu0)) then
                    (_rrx182rixv8i5)["duel"] = _ryv5r5ulvrgu0;
                    (_rrx182rixv8i5)["weapons"] = {}
                end;
                (pcall)(
                    function()
                        if ((_rprgpdewv5m6r)() == "weapons") then
                            local _r3w3dnbclt10n = (_rn96t723hp8qo)("weapon");
                            if (_r3w3dnbclt10n and ((type)((_r3w3dnbclt10n)["banned"]) == "table")) then
                                for _rtin4vk4dsi37, _r103o7ax62x2s in (pairs)(
                                    (_r3w3dnbclt10n)["banned"]
                                ) do
                                    if _r103o7ax62x2s then
                                        ((_rrx182rixv8i5)["weapons"])[_rtin4vk4dsi37] = true
                                    end
                                end
                            end
                        end
                    end
                );
                for _r2nw9urn4c3zq, _rnlo72yvegpgc in (pairs)((_rrx182rixv8i5)["weapons"]) do
                    if _rnlo72yvegpgc then
                        (_ribj1pa12fcqm)[_r2nw9urn4c3zq] = true
                    end
                end;
                for _r6mfeb5tpylc7 in (pairs)((_rqg910hpnw92)["weapon"]) do
                    (_ribj1pa12fcqm)[(_rneymk9m4wxbk[43])(_r6mfeb5tpylc7)] = true
                end;
                return _ribj1pa12fcqm
            end;
            local function _rr2344jawbdw0(
                _rjqpjx285pv1r, _r1vop14z2fgyf, _rljm6d031mtn8, _rbwi2bzd9eh06
            )
                if (((type)(_rljm6d031mtn8) ~= "table") or ((#_rljm6d031mtn8) == (11873 + -11873))) then
                    return (23766 - 23766)
                end;
                if ((_rbwi2bzd9eh06 == "weapon") and _rneymk9m4wxbk[49]) then
                    local _r8q3o1jslqxqm = {};
                    local _rat95m12r8p3f, _r44eywl19b3y0 = (pcall)(_rneymk9m4wxbk[166]);
                    if (_rat95m12r8p3f and ((type)(_r44eywl19b3y0) == "table")) then
                        for _r5havh8q3cpjh, _rqilkf1kqhlyy in (ipairs)(_r44eywl19b3y0) do
                            if ((type)(_rqilkf1kqhlyy) == "string") then
                                (_r8q3o1jslqxqm)[(_rneymk9m4wxbk[43])(_rqilkf1kqhlyy)] = true
                            end
                        end
                    end;
                    local _remymkp9exfq8 = {};
                    for _rv0bz3wscdc3l, _ryl2pmmhx3z83 in (ipairs)(_rljm6d031mtn8) do
                        if (not (_r8q3o1jslqxqm)[(_rneymk9m4wxbk[43])(_ryl2pmmhx3z83)]) then
                            (_remymkp9exfq8)[((#_remymkp9exfq8) + (57847 - 57846))] = _ryl2pmmhx3z83
                        end
                    end;
                    if ((#_remymkp9exfq8) > (2235 + -2235)) then
                        _rljm6d031mtn8 = _remymkp9exfq8
                    end
                end;
                local _rcxuqyjljijo6 = (_rbhs4438e55sb)(_rbwi2bzd9eh06);
                local _rklkpe743y6yk = (_rn96t723hp8qo)(_rbwi2bzd9eh06);
                if _rklkpe743y6yk then
                    if ((_rklkpe743y6yk)["remaining"] <= (46244 + -46244)) then
                        return (35045 - 35045)
                    end;
                    local _r59f7l6d19v30 = ((_rklkpe743y6yk)["options"] or {});
                    local _rt4zbkm9dfqt1, _rmw47fyfj9wnv = {}, false;
                    for _rrwvpe2wbnap7, _r6wgjgq27r47h in (ipairs)(_rljm6d031mtn8) do
                        local _rs39cnks77w3p = (_rneymk9m4wxbk[43])(_r6wgjgq27r47h);
                        if (_rs39cnks77w3p ~= "") then
                            local _rj78hyebbwxet, _reos2u8blfc3q = nil, false;
                            for _rhwqoarq12rxg, _reib69rkapqyo in (ipairs)(_r59f7l6d19v30) do
                                local _ro8wmc6gqittk = (_rneymk9m4wxbk[43])(
                                    (_reib69rkapqyo)["name"]
                                );
                                if (((_ro8wmc6gqittk == _rs39cnks77w3p) or (((_ro8wmc6gqittk ~= "") and (((string)["find"])(
                                    _rs39cnks77w3p, _ro8wmc6gqittk, (18425 - 18424), true
                                ) ~= nil)))) or (((string)["find"])(
                                    _ro8wmc6gqittk, _rs39cnks77w3p, (13184 - 13183), true
                                ) ~= nil)) then
                                    _rj78hyebbwxet = (_reib69rkapqyo)["name"];
                                    _reos2u8blfc3q = ((_reib69rkapqyo)["banned"] == true);
                                    if (not _reos2u8blfc3q) then
                                        break
                                    end
                                end
                            end;
                            if _rj78hyebbwxet then
                                _rmw47fyfj9wnv = true;
                                if ((not _reos2u8blfc3q) and (not (_rtix83e3ltlpq)(
                                    _rbwi2bzd9eh06, _rj78hyebbwxet
                                ))) then
                                    (_rt4zbkm9dfqt1)[((#_rt4zbkm9dfqt1) + (44915 + -44914))] = _rj78hyebbwxet
                                end
                            end
                        end
                    end;
                    if (_rmw47fyfj9wnv and ((#_rt4zbkm9dfqt1) == (3979 + -3979))) then
                        return (7853 - 7853)
                    end;
                    if ((#_rt4zbkm9dfqt1) > (54936 + -54936)) then
                        local _rgc3f3lszt96n = (57265 - 57265);
                        for _rt906sjcdbuql, _rcboxygv2b19y in (ipairs)(_rt4zbkm9dfqt1) do
                            local _rhehoal38vyq = (_rq9c8zlr848mh)(_rbwi2bzd9eh06);
                            if ((_rhehoal38vyq ~= nil) and (_rhehoal38vyq <= (10377 + -10377))) then
                                break
                            end;
                            if (_rluzzvc16qx1m)(_rbwi2bzd9eh06, _rcboxygv2b19y) then
                                (_r971ernatdqqh)(_rbwi2bzd9eh06, _rcboxygv2b19y);
                                _rgc3f3lszt96n = (_rgc3f3lszt96n + (27514 + -27513));
                                if (_rneymk9m4wxbk[31])["rankedStatus"] then
                                    ((_rneymk9m4wxbk[31])["rankedStatus"]):SetText(
                                        ("banned " .. (_rbwi2bzd9eh06 .. (": " .. (tostring)(
                                            _rcboxygv2b19y
                                        ))))
                                    )
                                end;
                                ((task)["wait"])(0.22)
                            else
                                ((task)["wait"])(0.1)
                            end
                        end;
                        if (_rgc3f3lszt96n > (23977 - 23977)) then
                            return _rgc3f3lszt96n
                        end
                    end
                end;
                if ((#_r1vop14z2fgyf) == (56210 - 56210)) then
                    return (3440 - 3440)
                end;
                local _rba40kduo06qk = (_rw7quxn4mep66)(_rjqpjx285pv1r);
                if (_rba40kduo06qk == (38533 - 38533)) then
                    return (39574 + -39574)
                end;
                local _rvyjpyiq741e = {};
                for _rvibg09ktid8c, _rd9k0y3tu1ear in (ipairs)(_r1vop14z2fgyf) do
                    if (not (_r9jmp10w88d8t)(_rd9k0y3tu1ear)) then
                        local _r4kkd6wv2jmw9, _rpuy4duk4m3bl = (_r2z083bp5uy80)(
                            _rd9k0y3tu1ear, _rcxuqyjljijo6
                        );
                        local _rvxxbp3f6eo5s = (_rhstlq3xnghw7)(_rljm6d031mtn8, _r4kkd6wv2jmw9);
                        if ((_rvxxbp3f6eo5s <= (#_rljm6d031mtn8)) or (((_rpuy4duk4m3bl == (54654 - 54654)) and (_rafocvf9fge5q)(
                            _r4kkd6wv2jmw9, _rljm6d031mtn8
                        )))) then
                            (_rvyjpyiq741e)[((#_rvyjpyiq741e) + (18604 + -18603))] = {
                                ["slot"] = _rd9k0y3tu1ear, ["caption"] = _r4kkd6wv2jmw9,
                                ["priority"] = _rvxxbp3f6eo5s
                            }
                        end
                    else
                        (_rh02n07bgcm76)[_rd9k0y3tu1ear] = (52090 + -52090)
                    end
                end;
                ((table)["sort"])(
                    _rvyjpyiq741e,
                    function(_rbvpdwra6rz6y, _rhuftjvgw0lmi)
                        if ((_rbvpdwra6rz6y)["priority"] ~= (_rhuftjvgw0lmi)["priority"]) then
                            return ((_rbvpdwra6rz6y)["priority"] < (_rhuftjvgw0lmi)["priority"])
                        end;
                        return ((_rbvpdwra6rz6y)["caption"] < (_rhuftjvgw0lmi)["caption"])
                    end
                );
                local _roig3z55xnwk4 = (35401 - 35401);
                for _rud67t4y1jhzv, _r2txlp52d91gv in (ipairs)(_rvyjpyiq741e) do
                    local _rm17kjpvd3il6 = (_rw7quxn4mep66)(_rjqpjx285pv1r);
                    if (_rm17kjpvd3il6 == (57430 + -57430)) then
                        break
                    end;
                    if (not (_r9jmp10w88d8t)((_r2txlp52d91gv)["slot"])) then
                        local _rgtqdsxymw7pl = ((_rh02n07bgcm76)[(_r2txlp52d91gv)["slot"]] or (17400 - 17400));
                        if (_rgtqdsxymw7pl < (21986 - 21983)) then
                            (_rh02n07bgcm76)[(_r2txlp52d91gv)["slot"]] = (_rgtqdsxymw7pl + (61938 + -61937));
                            if (_r4d9osag0o1y4)(_rjqpjx285pv1r, (_r2txlp52d91gv)["slot"]) then
                                (_rh02n07bgcm76)[(_r2txlp52d91gv)["slot"]] = (10760 + -10760);
                                _roig3z55xnwk4 += (21828 + -21827);
                                if (_rneymk9m4wxbk[31])["rankedStatus"] then
                                    ((_rneymk9m4wxbk[31])["rankedStatus"]):SetText(
                                        ("banned " .. (_rbwi2bzd9eh06 .. (": " .. (tostring)(
                                            (_r2txlp52d91gv)["caption"]
                                        ))))
                                    )
                                end;
                                ((task)["wait"])(0.25)
                            else
                                ((task)["wait"])(0.15)
                            end
                        end
                    else
                        (_rh02n07bgcm76)[(_r2txlp52d91gv)["slot"]] = (61995 + -61995)
                    end
                end;
                return _roig3z55xnwk4
            end;
            ((task)["spawn"])(
                function()
                    local _rtpp27t2csw59 = nil;
                    local _rvujb2sue12ae = nil;
                    while (_rneymk9m4wxbk[38])() do
                        ((task)["wait"])(0.3);
                        if (_rneymk9m4wxbk[38])() then
                            local _ratcxlxewoi2q = false;
                            if (_rneymk9m4wxbk[31])["rankedOn"] then
                                local _r418zuvr0lzxa = (_rprgpdewv5m6r)();
                                if (_r418zuvr0lzxa == "weapons") then
                                    _ratcxlxewoi2q = true;
                                    if (_rvujb2sue12ae ~= "weapons") then
                                        _rvujb2sue12ae = "weapons";
                                        _rh02n07bgcm76 = {}
                                    end;
                                    (_rr2344jawbdw0)(
                                        nil, {}, (_rneymk9m4wxbk[31])["banWeapons"], "weapon"
                                    )
                                elseif (_r418zuvr0lzxa == "maps") then
                                    _ratcxlxewoi2q = true;
                                    if (_rvujb2sue12ae ~= "maps") then
                                        _rvujb2sue12ae = "maps";
                                        _rh02n07bgcm76 = {}
                                    end;
                                    (_rr2344jawbdw0)(
                                        nil, {}, (_rneymk9m4wxbk[31])["banMaps"], "map"
                                    )
                                else
                                    _rvujb2sue12ae = nil
                                end
                            end;
                            local _rs0nmfskszvo = (_ri314mfu3il4o)();
                            if (((not _ratcxlxewoi2q) and (_rneymk9m4wxbk[31])["rankedOn"]) and _rs0nmfskszvo) then
                                if (_rtpp27t2csw59 ~= _rs0nmfskszvo) then
                                    _rtpp27t2csw59 = _rs0nmfskszvo;
                                    _rh02n07bgcm76 = {}
                                end;
                                local _r5i6jg024pjr7 = (_r30dgpzywf2sr)(_rs0nmfskszvo);
                                if ((#_r5i6jg024pjr7) > (43034 - 43034)) then
                                    (_rr2344jawbdw0)(
                                        _rs0nmfskszvo, _r5i6jg024pjr7,
                                        (_rneymk9m4wxbk[31])["banWeapons"], "weapon"
                                    )
                                else
                                    local _reo2pxfnf9auq = (_r1rj7edgfymyy)(_rs0nmfskszvo);
                                    if ((#_reo2pxfnf9auq) > (6475 + -6475)) then
                                        (_rr2344jawbdw0)(
                                            _rs0nmfskszvo, _reo2pxfnf9auq,
                                            (_rneymk9m4wxbk[31])["banMaps"], "map"
                                        )
                                    end
                                end
                            elseif (_rtpp27t2csw59 and (not _rs0nmfskszvo)) then
                                _rtpp27t2csw59 = nil;
                                _rh02n07bgcm76 = {};
                                if ((_rneymk9m4wxbk[31])["rankedStatus"] and (not _ratcxlxewoi2q)) then
                                    ((_rneymk9m4wxbk[31])["rankedStatus"]):SetText(
                                        "ranked auto ban: waiting for voting"
                                    )
                                end
                            end
                        end
                    end
                end
            );
            ((task)["spawn"])(
                function()
                    local _rxmthox2lybm0 = (15477 + -15477);
                    while (_rneymk9m4wxbk[38])() do
                        ((task)["wait"])(0.5);
                        if (_rneymk9m4wxbk[38])() then
                            if ((_rneymk9m4wxbk[31])["autoJoin"] and ((_rneymk9m4wxbk[31])["isArcade"])(
                            )) then
                                if ((_rneymk9m4wxbk[31])["inDuel"])() then
                                    if (_rneymk9m4wxbk[31])["joinStatus"] then
                                        ((_rneymk9m4wxbk[31])["joinStatus"]):SetText(
                                            "autojoin: in match"
                                        )
                                    end
                                elseif ((((os)["clock"])() - _rxmthox2lybm0) >= (28321 - 28318)) then
                                    _rxmthox2lybm0 = ((os)["clock"])();
                                    local _r4cbbwy1ux3h, _rz58l8g47bo0v = ((_rneymk9m4wxbk[31])["fireJoin"])(
                                    );
                                    if (_rneymk9m4wxbk[31])["joinStatus"] then
                                        ((_rneymk9m4wxbk[31])["joinStatus"]):SetText(
                                            ("autojoin: " .. (tostring)(_rz58l8g47bo0v))
                                        )
                                    end
                                end
                            elseif (_rneymk9m4wxbk[31])["joinStatus"] then
                                ((_rneymk9m4wxbk[31])["joinStatus"]):SetText(
                                    (((_rneymk9m4wxbk[31])["autoJoin"] and "autojoin: waiting for arcade server") or "autojoin: off")
                                )
                            end
                        end
                    end
                end
            )
        end;
        (_rkeoy3p8gvbas[1])()
    end;
    (_rneymk9m4wxbk[1])["resultsVisible"] = function()
        for _r22oyku48eyp6, _rc90mbwropqm4 in (pairs)(_rneymk9m4wxbk[169]) do
            if (_rneymk9m4wxbk[172])(_r22oyku48eyp6) then
                return true
            end
        end;
        return false
    end;
    (_rneymk9m4wxbk[1])["inLobby"] = function()
        if (not ((_rneymk9m4wxbk[1])["canPickNow"])()) then
            return false
        end;
        if ((_rneymk9m4wxbk[1])["resultsVisible"])() then
            return false
        end;
        if _rneymk9m4wxbk[52] then
            local _rg85sjlar2rgk, _rachnuydfqmmd = (pcall)(
                function()
                    return (_rneymk9m4wxbk[52]):GetDuel(_rneymk9m4wxbk[11])
                end
            );
            if ((_rg85sjlar2rgk and _rachnuydfqmmd) and (_rachnuydfqmmd)["LocalDueler"]) then
                return false
            end
        end;
        return true
    end;
    _rneymk9m4wxbk[57] = function()
        if (not _rneymk9m4wxbk[54]) then
            return false
        end;
        local _rs57lxop3ozi0 = (pcall)(
            function()
                (_rneymk9m4wxbk[54]):QueueInto(_rneymk9m4wxbk[83])
            end
        );
        return _rs57lxop3ozi0
    end;
    ((task)["spawn"])(
        function()
            while (_rneymk9m4wxbk[38])() do
                if _rneymk9m4wxbk[86] then
                    (pcall)(_rneymk9m4wxbk[57])
                end;
                ((task)["wait"])((60894 + -60891))
            end
        end
    );
    ((task)["spawn"])(
        function()
            while (_rneymk9m4wxbk[38])() do
                ((task)["wait"])((64444 + -64439));
                if ((_rneymk9m4wxbk[38])() and _rneymk9m4wxbk[101]) then
                    for _rv3t6gpv7zk98, _repf7en5jw9bs in (ipairs)((_rneymk9m4wxbk[4]):GetPlayers()) do
                        ((_rneymk9m4wxbk[1])["checkPlayerForMod"])(_repf7en5jw9bs)
                    end
                end
            end
        end
    );
    ((_rneymk9m4wxbk[4])["PlayerAdded"]):Connect(
        function(_rfmo9mi7k5b71)
            ((task)["delay"])(
                (8894 + -8892),
                function()
                    if (_rneymk9m4wxbk[38])() then
                        ((_rneymk9m4wxbk[1])["checkPlayerForMod"])(_rfmo9mi7k5b71)
                    end
                end
            )
        end
    );
    ((task)["spawn"])(
        function()
            local _rtwrpnnjx3gbi = ((_rneymk9m4wxbk[1])["loadCachedStaffIds"])();
            if ((_rtwrpnnjx3gbi > (36299 - 36299)) and _rneymk9m4wxbk[109]) then
                (_rneymk9m4wxbk[109]):SetText(
                    ("friends: loaded cached staff ids " .. (tostring)(_rtwrpnnjx3gbi))
                )
            end;
            ((_rneymk9m4wxbk[1])["refreshStaffIdsFromGroup"])()
        end
    );
    ((task)["spawn"])(
        function()
            local _rk3xe8cugtubf = ((os)["clock"])();
            while (_rneymk9m4wxbk[38])() do
                local _ry5jkrke7ck1 = ((os)["clock"])();
                local _rmr3pk8wchg2e = ((math)["clamp"])(
                    (_ry5jkrke7ck1 - _rk3xe8cugtubf), 0.05, (25533 - 25532)
                );
                _rk3xe8cugtubf = _ry5jkrke7ck1;
                if ((_rneymk9m4wxbk[38])() and _rneymk9m4wxbk[117]) then
                    for _rtr9m121hz2c9, _rmxyms4juewmi in (ipairs)((_rneymk9m4wxbk[4]):GetPlayers()) do
                        ((_rneymk9m4wxbk[1])["checkPlayerHacker"])(_rmxyms4juewmi, _rmr3pk8wchg2e)
                    end
                end;
                ((task)["wait"])(0.35)
            end
        end
    );
    ((_rneymk9m4wxbk[4])["PlayerRemoving"]):Connect(
        function(_r8rp4icyf0zq7)
            (_rneymk9m4wxbk[122])[_r8rp4icyf0zq7] = nil
        end
    );
    ((task)["spawn"])(
        function()
            while (_rneymk9m4wxbk[38])() do
                ((task)["wait"])((62893 + -62885));
                if ((_rneymk9m4wxbk[38])() and _rneymk9m4wxbk[104]) then
                    for _r2pvm9a3zxe3s, _rk2g447pgahen in (ipairs)((_rneymk9m4wxbk[4]):GetPlayers()) do
                        ((task)["spawn"])(
                            (_rneymk9m4wxbk[1])["checkPlayerForStaffFriends"], _rk2g447pgahen
                        );
                        ((task)["wait"])(0.2)
                    end
                end
            end
        end
    );
    ((_rneymk9m4wxbk[4])["PlayerAdded"]):Connect(
        function(_r6gmpwsu5mf7)
            ((task)["delay"])(
                (35262 + -35258),
                function()
                    if (_rneymk9m4wxbk[38])() then
                        ((_rneymk9m4wxbk[1])["checkPlayerForStaffFriends"])(_r6gmpwsu5mf7)
                    end
                end
            )
        end
    );
    ((task)["spawn"])(
        function()
            while (_rneymk9m4wxbk[38])() do
                ((task)["wait"])((4885 + -4881));
                if ((_rneymk9m4wxbk[38])() and _rneymk9m4wxbk[110]) then
                    for _rl3od27xpthep, _ru3jf9zya38se in (ipairs)((_rneymk9m4wxbk[4]):GetPlayers()) do
                        (_rneymk9m4wxbk[136])(_ru3jf9zya38se)
                    end
                end
            end
        end
    );
    ((_rneymk9m4wxbk[4])["PlayerAdded"]):Connect(
        function(_rg8lblbdzoihb)
            ((task)["delay"])(
                (40911 + -40908),
                function()
                    if (_rneymk9m4wxbk[38])() then
                        (_rneymk9m4wxbk[136])(_rg8lblbdzoihb)
                    end
                end
            )
        end
    );
    (pcall)(
        function()
            (_rneymk9m4wxbk[63]):InitWindow()
        end
    );
    ((_rneymk9m4wxbk[31])["setMode"])((_rneymk9m4wxbk[31])["mode"]);
    (pcall)(
        function()
            local _rierqj1l5i4ti = (((_rneymk9m4wxbk[63] and (_rneymk9m4wxbk[63])["Pages"])) or {});
            local _rtzhi633gkc1g = {};
            for _ro7hfio7ah8m3, _rwyzlz968gb9p in (ipairs)(_rierqj1l5i4ti) do
                if (_rwyzlz968gb9p and (((tostring)((_rwyzlz968gb9p)["Name"])):lower() == "settings")) then
                    (_rtzhi633gkc1g)[((#_rtzhi633gkc1g) + (19370 + -19369))] = _rwyzlz968gb9p
                end
            end;
            local _rjwahb37nm6yn = (_rtzhi633gkc1g)[(63288 + -63287)];
            for _rttf566yjc9f2, _rvxfbbutejbq3 in (ipairs)(_rtzhi633gkc1g) do
                local _ry2q627mqy8aw = false;
                (pcall)(
                    function()
                        local _r48cqliwz1nzh = (((_rvxfbbutejbq3)["Page"] or (_rvxfbbutejbq3)["Container"]) or (_rvxfbbutejbq3)["Holder"]);
                        if (_r48cqliwz1nzh and ((typeof)(_r48cqliwz1nzh) == "Instance")) then
                            for _rwvrp4at9rglx, _rr350ka1oo2om in (ipairs)(
                                (_r48cqliwz1nzh):GetDescendants()
                            ) do
                                if (((_rr350ka1oo2om):IsA("TextLabel") or (_rr350ka1oo2om):IsA(
                                    "TextButton"
                                ))) then
                                    local _rjnt8ypolt0b4 = ((string)["lower"])(
                                        (tostring)(((_rr350ka1oo2om)["Text"] or ""))
                                    );
                                    if ((((_rjnt8ypolt0b4 == "menu") or (_rjnt8ypolt0b4 == "effects")) or (_rjnt8ypolt0b4 == "theme")) or (_rjnt8ypolt0b4 == "watermarks")) then
                                        _ry2q627mqy8aw = true;
                                        break
                                    end
                                end
                            end
                        end
                    end
                );
                if _ry2q627mqy8aw then
                    _rjwahb37nm6yn = _rvxfbbutejbq3;
                    break
                end
            end;
            _rneymk9m4wxbk[155] = _rjwahb37nm6yn;
            for _r9qvdbtija5r5, _rqezt5vzpxiz in (ipairs)(_rtzhi633gkc1g) do
                if (_rqezt5vzpxiz ~= _rjwahb37nm6yn) then
                    for _rm3d5pkjxbr3o, _r6lm929db47k2 in (ipairs)(
                        {"Tab", "Container", "Page", "Holder", "Button", "Frame", "ScrollingFrame", "Left", "Right"}
                    ) do
                        (pcall)(
                            function()
                                local _rqg3dki4rfkmb = (_rqezt5vzpxiz)[_r6lm929db47k2];
                                if (_rqg3dki4rfkmb and ((typeof)(_rqg3dki4rfkmb) == "Instance")) then
                                    (_rqg3dki4rfkmb):Destroy()
                                end
                            end
                        )
                    end
                end
            end;
            local _rvx4zeas57sl = {};
            local _rqmwof8vw5nct = false;
            for _r82xo0ous84cl, _reyzye8if5m24 in (ipairs)(_rierqj1l5i4ti) do
                if (_reyzye8if5m24 and (((tostring)((_reyzye8if5m24)["Name"])):lower() == "settings")) then
                    if (((not _rqmwof8vw5nct)) and (_reyzye8if5m24 == _rjwahb37nm6yn)) then
                        (_rvx4zeas57sl)[((#_rvx4zeas57sl) + (1357 - 1356))] = _reyzye8if5m24;
                        _rqmwof8vw5nct = true
                    end
                else
                    (_rvx4zeas57sl)[((#_rvx4zeas57sl) + (40390 + -40389))] = _reyzye8if5m24
                end
            end;
            (_rneymk9m4wxbk[63])["Pages"] = _rvx4zeas57sl
        end
    );
    if _rneymk9m4wxbk[155] then
        local _rkjnc1j1ar78t = {};
        _rkjnc1j1ar78t[1] = false;
        (pcall)(
            function()
                if ((type)((_rneymk9m4wxbk[155])["Sections"]) == "table") then
                    for _r837fsjxpmol7, _rfpe6azm7y26e in (ipairs)(
                        (_rneymk9m4wxbk[155])["Sections"]
                    ) do
                        if (((tostring)(
                            (((_rfpe6azm7y26e)["Name"] or (_rfpe6azm7y26e)["Title"]) or "")
                        )):lower() == "config") then
                            _rkjnc1j1ar78t[1] = true;
                            break
                        end
                    end
                end
            end
        );
        if (not _rkjnc1j1ar78t[1]) then
            _rneymk9m4wxbk[156] = (_rneymk9m4wxbk[155]):Section(
                {["Name"] = "config", ["Side"] = (37096 - 37095)}
            );
            (pcall)(_rneymk9m4wxbk[162])
        end
    else
        _rneymk9m4wxbk[155] = (_rneymk9m4wxbk[63]):Page({["Name"] = "settings"});
        _rneymk9m4wxbk[156] = (_rneymk9m4wxbk[155]):Section(
            {["Name"] = "config", ["Side"] = (45789 - 45788)}
        );
        (pcall)(_rneymk9m4wxbk[162])
    end;
    do
        local _rr3o7rsknluvk = {};
        _rr3o7rsknluvk[1] = (_rneymk9m4wxbk[155]):Section(
            {["Name"] = "credits", ["Side"] = (9559 - 9557)}
        );
        (_rr3o7rsknluvk[1]):Label({["Name"] = "cc hub"});
        (_rr3o7rsknluvk[1]):Label(
            {["Name"] = "base credit: cc hub - original autoplay script + bot base."}
        );
        (_rr3o7rsknluvk[1]):Label(
            {["Name"] = "cc hub | https://discord.gg/HKBsq9XdfA"}
        )
    end;
    if _rneymk9m4wxbk[62] then
        ((task)["spawn"])(
            function()
                for _rz95rozijg8wl = (24196 + -24195), (31683 + -31563) do
                    if (not (_rneymk9m4wxbk[38])()) then
                        return
                    end;
                    if (_rneymk9m4wxbk[40])() then
                        local _rqlfr88sriuis = (_rneymk9m4wxbk[39])();
                        if (_rqlfr88sriuis ~= _rneymk9m4wxbk[62]) then
                            ((_rneymk9m4wxbk[1])["setMode"])(_rneymk9m4wxbk[62])
                        end;
                        return
                    end;
                    ((task)["wait"])(0.5)
                end
            end
        )
    end;
    if _rneymk9m4wxbk[26] then
        (pcall)(
            function()
                (_rneymk9m4wxbk[63]):SetOpen(false)
            end
        )
    end;
    _rneymk9m4wxbk[177] = function()
        local _r7b9zop10h2x2 = (_rneymk9m4wxbk[3])["Holder"];
        if ((typeof)(_r7b9zop10h2x2) ~= "Instance") then
            return
        end;
        local _riks38ox8m2yr = (_rneymk9m4wxbk[31])["state"];
        local _rj2cq0icaf6l = (_riks38ox8m2yr)["suspend"];
        (_riks38ox8m2yr)["suspend"] = true;
        local _rtllv1ce0qxdc = (_rneymk9m4wxbk[9])["TouchEnabled"];
        (_riks38ox8m2yr)["suspend"] = _rj2cq0icaf6l;
        if (not _rtllv1ce0qxdc) then
            return
        end;
        local function _rg2svh9l5pnzh(_ry39g7smukufg, _rarxdga1r8fey)
            return ((((math)["abs"])((_ry39g7smukufg - (7403 - 6793))) <= (45000 - 44970)) and (((math)["abs"])(
                (_rarxdga1r8fey - (46569 - 45949))
            ) <= (57963 - 57933)))
        end;
        local function _rs24d7ez3x7pi()
            for _r7pa17a93uo3e, _rjomwgjnq59oj in (ipairs)((_r7b9zop10h2x2):GetDescendants()) do
                if ((_rjomwgjnq59oj):IsA("GuiObject") and (((_rg2svh9l5pnzh)(
                    (((_rjomwgjnq59oj)["Size"])["X"])["Offset"],
                    (((_rjomwgjnq59oj)["Size"])["Y"])["Offset"]
                ) or (_rg2svh9l5pnzh)(
                    ((_rjomwgjnq59oj)["AbsoluteSize"])["X"], ((_rjomwgjnq59oj)["AbsoluteSize"])["Y"]
                )))) then
                    return _rjomwgjnq59oj
                end
            end;
            return nil
        end;
        local function _r6u6rr16ns55m(_r9nhk76gxls7t)
            local _ru96g2q2j68rn = (_r9nhk76gxls7t):FindFirstChildOfClass("UIScale");
            if (not _ru96g2q2j68rn) then
                _ru96g2q2j68rn = ((Instance)["new"])("UIScale");
                (_ru96g2q2j68rn)["Parent"] = _r9nhk76gxls7t
            end;
            return _ru96g2q2j68rn
        end;
        local function _rbzrae6hfv0ak(_rvyiux7edt0sa, _rlwm1o12qadwk)
            for _rz7lgb2ekndv0, _r1mz5dkep3is in (ipairs)((_r7b9zop10h2x2):GetDescendants()) do
                if (((((_r1mz5dkep3is):IsA("TextLabel") or (_r1mz5dkep3is):IsA("TextButton"))) and (not (_r1mz5dkep3is):IsDescendantOf(
                    _rvyiux7edt0sa
                ))) and ((string)["find"])(
                    (_r1mz5dkep3is)["Text"], "cc hub", (48535 + -48534), true
                )) then
                    local _r3biqh8q915iv = _r1mz5dkep3is;
                    while ((((_r3biqh8q915iv)["Parent"] ~= _r7b9zop10h2x2) and ((_r3biqh8q915iv)["Parent"]):IsA(
                        "GuiObject"
                    )) and ((((_r3biqh8q915iv)["Parent"])["AbsoluteSize"])["Y"] <= (40152 - 40092))) do
                        _r3biqh8q915iv = (_r3biqh8q915iv)["Parent"]
                    end;
                    ((_r6u6rr16ns55m)(_r3biqh8q915iv))["Scale"] = _rlwm1o12qadwk
                end
            end
        end;
        local _r5shjggcxesz4 = 1.3;
        ((task)["spawn"])(
            function()
                local _rt1bipqsuf7s7, _rw8bbhnfneku3, _r5naqebk3px2x, _rvzmpggg0qv1z;
                local _rjwjkpu74rz4y = (43086 + -43086);
                while (_rneymk9m4wxbk[38])() do
                    local _r5ozhnq313wb9 = (workspace)["CurrentCamera"];
                    if ((not _rt1bipqsuf7s7) or (not (_rt1bipqsuf7s7)["Parent"])) then
                        _rt1bipqsuf7s7, _rw8bbhnfneku3 = (_rs24d7ez3x7pi)(), nil;
                        _r5naqebk3px2x = (_rt1bipqsuf7s7 and (_rt1bipqsuf7s7)["Size"]);
                        if (not _rt1bipqsuf7s7) then
                            _rjwjkpu74rz4y += (4003 - 4002);
                            if (_rjwjkpu74rz4y == (39999 - 39979)) then
                                (warn)("[cc hub] menu frame not found, size left unchanged");
                                (_rneymk9m4wxbk[3]):Notification(
                                    {["Name"] = "could not resize the menu", ["Time"] = (49051 - 49047)}
                                )
                            end
                        end
                    end;
                    if (_rt1bipqsuf7s7 and _r5ozhnq313wb9) then
                        local _rxxelu64w98nd = (_r5ozhnq313wb9)["ViewportSize"];
                        if (((_rxxelu64w98nd ~= _rw8bbhnfneku3) and ((_rxxelu64w98nd)["X"] > (36103 + -36003))) and ((_rxxelu64w98nd)["Y"] > (10535 + -10435))) then
                            _rw8bbhnfneku3 = _rxxelu64w98nd;
                            local _ranj8ogm76rkc = ((math)["min"])(
                                (41331 + -41330),
                                (((_rxxelu64w98nd)["X"] * 0.95) / (27243 + -26633)),
                                (((_rxxelu64w98nd)["Y"] * 0.9) / (3613 - 2993))
                            );
                            local _rwdns7hqdxh25 = ((math)["min"])(
                                (_ranj8ogm76rkc * _r5shjggcxesz4),
                                (((_rxxelu64w98nd)["X"] * 0.98) / (60641 - 60031))
                            );
                            _rvzmpggg0qv1z = ((math)["floor"])(
                                ((math)["min"])(
                                    (17272 + -16652),
                                    (((_rxxelu64w98nd)["Y"] * 0.96) / _rwdns7hqdxh25)
                                )
                            );
                            if ((((_r5naqebk3px2x)["Y"])["Scale"] == (56254 - 56254)) and (((_r5naqebk3px2x)["Y"])["Offset"] > (7956 - 7856))) then
                                (_rt1bipqsuf7s7)["Size"] = ((UDim2)["new"])(
                                    ((_r5naqebk3px2x)["X"])["Scale"],
                                    ((_r5naqebk3px2x)["X"])["Offset"], (64963 - 64963),
                                    _rvzmpggg0qv1z
                                )
                            end;
                            local _r56ykhdnm0lzd = ((((_rt1bipqsuf7s7)["Parent"]):IsA("GuiBase2d") and ((_rt1bipqsuf7s7)["Parent"])["AbsolutePosition"]) or (Vector2)["zero"]);
                            ((_r6u6rr16ns55m)(_rt1bipqsuf7s7))["Scale"] = _rwdns7hqdxh25;
                            (_rt1bipqsuf7s7)["AnchorPoint"] = ((Vector2)["new"])(0.5, 0.5);
                            (_rt1bipqsuf7s7)["Position"] = ((UDim2)["fromOffset"])(
                                (((_rxxelu64w98nd)["X"] / (41700 + -41698)) - (_r56ykhdnm0lzd)["X"]),
                                (((_rxxelu64w98nd)["Y"] / (53615 + -53613)) - (_r56ykhdnm0lzd)["Y"])
                            );
                            (_rbzrae6hfv0ak)(_rt1bipqsuf7s7, ((math)["max"])(_rwdns7hqdxh25, 0.7))
                        end;
                        if ((_rvzmpggg0qv1z and ((((_rt1bipqsuf7s7)["Size"])["Y"])["Scale"] == (7417 - 7417))) and ((((_rt1bipqsuf7s7)["Size"])["Y"])["Offset"] > _rvzmpggg0qv1z)) then
                            (_rt1bipqsuf7s7)["Size"] = ((UDim2)["new"])(
                                (((_rt1bipqsuf7s7)["Size"])["X"])["Scale"],
                                (((_rt1bipqsuf7s7)["Size"])["X"])["Offset"], (21314 + -21314),
                                _rvzmpggg0qv1z
                            )
                        end
                    end;
                    ((task)["wait"])(0.5)
                end
            end
        )
    end;
    do
        local _rdgk608ufc8vl = {(pcall)(_rneymk9m4wxbk[177])};
        _rneymk9m4wxbk[178] = _rdgk608ufc8vl[1];
        _rneymk9m4wxbk[179] = _rdgk608ufc8vl[2]
    end;
    if (not _rneymk9m4wxbk[178]) then
        (warn)(("[cc hub] menu resize failed: " .. (tostring)(_rneymk9m4wxbk[179])))
    end;
    _rneymk9m4wxbk[180] = function()
        local _rjkvfamrsl1t = (_rneymk9m4wxbk[3])["Holder"];
        if ((typeof)(_rjkvfamrsl1t) ~= "Instance") then
            return
        end;
        local _rd8sxa4qiqm28 = (_rneymk9m4wxbk[31])["state"];
        local _rf7qczs4ott56 = (_rd8sxa4qiqm28)["suspend"];
        (_rd8sxa4qiqm28)["suspend"] = true;
        local _r2mruaept3y09 = (_rneymk9m4wxbk[9])["TouchEnabled"];
        (_rd8sxa4qiqm28)["suspend"] = _rf7qczs4ott56;
        if (not _r2mruaept3y09) then
            return
        end;
        local _rx6pyk8giv5xu = ((Instance)["new"])("ScreenGui");
        (_rx6pyk8giv5xu)["Name"] = "cc hub";
        (_rx6pyk8giv5xu)["ResetOnSpawn"] = false;
        (_rx6pyk8giv5xu)["DisplayOrder"] = (1005118 - 5119);
        local _rb5xxn3pqphkx = ((((_rjkvfamrsl1t):IsA("ScreenGui") and (_rjkvfamrsl1t)["Parent"]) or ((gethui and (gethui)(
        )))) or (_rneymk9m4wxbk[11]):FindFirstChildOfClass("PlayerGui"));
        (_rx6pyk8giv5xu)["Parent"] = _rb5xxn3pqphkx;
        local _rbzgaj3d3guy9 = ((Instance)["new"])("TextButton");
        (_rbzgaj3d3guy9)["Size"] = ((UDim2)["fromOffset"])((47202 + -47144), (5896 - 5852));
        (_rbzgaj3d3guy9)["Position"] = ((UDim2)["new"])(
            (45230 - 45230), (16292 - 16280), 0.3, (53413 + -53413)
        );
        (_rbzgaj3d3guy9)["AutoButtonColor"] = false;
        (_rbzgaj3d3guy9)["BorderSizePixel"] = (6241 + -6241);
        (_rbzgaj3d3guy9)["Text"] = "open";
        (_rbzgaj3d3guy9)["TextSize"] = (16862 + -16847);
        (_rbzgaj3d3guy9)["Parent"] = _rx6pyk8giv5xu;
        local _r4ejqdbwslmkt = ((Instance)["new"])("UICorner");
        (_r4ejqdbwslmkt)["Parent"] = _rbzgaj3d3guy9;
        local _rr2ulpa9da88g = ((Instance)["new"])("UIStroke");
        (_rr2ulpa9da88g)["ApplyStrokeMode"] = ((Enum)["ApplyStrokeMode"])["Border"];
        (_rr2ulpa9da88g)["Thickness"] = 1.5;
        (_rr2ulpa9da88g)["Parent"] = _rbzgaj3d3guy9;
        local function _rgiqxd8z5jnvv()
            local _rui0i2e1v2a0o, _rjmp2grqjj89u =
                ((Color3)["fromRGB"])((45381 - 45363), (24278 - 24260), (5643 - 5621)),
                (28771 - 28771);
            local _riowhtrncy5od, _rolkzm3iaj43f =
                ((Color3)["fromRGB"])((2923 + -2688), (41916 + -41681), (65181 - 64941)),
                (44645 + -44645);
            local _rdonlntylizgi, _r7ozlwon2nz2j =
                nil, ((UDim)["new"])((34911 - 34911), (48999 - 48991));
            local _rwzflgqymawib = {};
            local function _ru5g51afut7d8(_rsmbfgttvwbfb)
                local _rxgr0jsggme3z, _r8pb4bgh8n5ml, _rdhtto2hbmjeg = (_rsmbfgttvwbfb):ToHSV();
                if ((_r8pb4bgh8n5ml < 0.15) or (_rdhtto2hbmjeg < 0.4)) then
                    return
                end;
                local _rjbcorwslaysp = (_rsmbfgttvwbfb):ToHex();
                (_rwzflgqymawib)[_rjbcorwslaysp] = ((((_rwzflgqymawib)[_rjbcorwslaysp] or (36280 + -36280))) + (31921 + -31920));
                if ((_rwzflgqymawib)[_rjbcorwslaysp] > _rolkzm3iaj43f) then
                    _riowhtrncy5od, _rolkzm3iaj43f = _rsmbfgttvwbfb, (_rwzflgqymawib)[_rjbcorwslaysp]
                end
            end;
            for _ridn1213rq3n7, _rgxu52sweawfl in (ipairs)((_rjkvfamrsl1t):GetDescendants()) do
                if (_rgxu52sweawfl):IsA("GuiObject") then
                    if ((_rgxu52sweawfl)["BackgroundTransparency"] < 0.5) then
                        (_ru5g51afut7d8)((_rgxu52sweawfl)["BackgroundColor3"]);
                        local _rg6vic9m6pwok = (((_rgxu52sweawfl)["AbsoluteSize"])["X"] * ((_rgxu52sweawfl)["AbsoluteSize"])["Y"]);
                        if (((_rgxu52sweawfl):IsA("Frame") and (_rg6vic9m6pwok > _rjmp2grqjj89u)) and (not (_rgxu52sweawfl):FindFirstChildOfClass(
                            "UIGradient"
                        ))) then
                            _rui0i2e1v2a0o, _rjmp2grqjj89u =
                                (_rgxu52sweawfl)["BackgroundColor3"], _rg6vic9m6pwok
                        end
                    end;
                    if ((_rgxu52sweawfl):IsA("TextLabel") or (_rgxu52sweawfl):IsA("TextButton")) then
                        (_ru5g51afut7d8)((_rgxu52sweawfl)["TextColor3"]);
                        _rdonlntylizgi = (_rdonlntylizgi or (_rgxu52sweawfl)["FontFace"])
                    end
                elseif (_rgxu52sweawfl):IsA("UIStroke") then
                    (_ru5g51afut7d8)((_rgxu52sweawfl)["Color"])
                elseif (_rgxu52sweawfl):IsA("UIGradient") then
                    (_ru5g51afut7d8)(
                        ((((_rgxu52sweawfl)["Color"])["Keypoints"])[(16747 - 16746)])["Value"]
                    )
                elseif ((((_rgxu52sweawfl):IsA("UICorner") and (((_rgxu52sweawfl)["CornerRadius"])["Scale"] == (28359 + -28359))) and (((_rgxu52sweawfl)["CornerRadius"])["Offset"] > (33031 - 33031))) and (((_rgxu52sweawfl)["CornerRadius"])["Offset"] <= (20510 - 20498))) then
                    _r7ozlwon2nz2j = (_rgxu52sweawfl)["CornerRadius"]
                end
            end;
            (_rbzgaj3d3guy9)["BackgroundColor3"] = _rui0i2e1v2a0o;
            (_rbzgaj3d3guy9)["TextColor3"] = _riowhtrncy5od;
            (_rr2ulpa9da88g)["Color"] = _riowhtrncy5od;
            (_r4ejqdbwslmkt)["CornerRadius"] = _r7ozlwon2nz2j;
            if _rdonlntylizgi then
                (_rbzgaj3d3guy9)["FontFace"] = _rdonlntylizgi
            end
        end;
        local _rgs49og2hshoy, _r1yh2s8c64n4d, _rqz4rwdygo2ww;
        local _rn3d6gtadu8u4 = false;
        local _ryvb7thsfy2q1 = {};
        (_ryvb7thsfy2q1)[(20398 + -20397)] = ((_rbzgaj3d3guy9)["InputBegan"]):Connect(
            function(_rvffjo1qz0s0o)
                if (((_rvffjo1qz0s0o)["UserInputType"] == ((Enum)["UserInputType"])["Touch"]) or ((_rvffjo1qz0s0o)["UserInputType"] == ((Enum)["UserInputType"])["MouseButton1"])) then
                    _rgs49og2hshoy, _r1yh2s8c64n4d, _rqz4rwdygo2ww =
                        _rvffjo1qz0s0o, (_rvffjo1qz0s0o)["Position"], (_rbzgaj3d3guy9)["Position"];
                    _rn3d6gtadu8u4 = false
                end
            end
        );
        (_ryvb7thsfy2q1)[(5696 + -5694)] = ((_rneymk9m4wxbk[9])["InputChanged"]):Connect(
            function(_rtdmbko1f4emi)
                if (not _rgs49og2hshoy) then
                    return
                end;
                local _rqv30tb3sdiq4 = (((_rgs49og2hshoy)["UserInputType"] == ((Enum)["UserInputType"])["MouseButton1"]) and ((_rtdmbko1f4emi)["UserInputType"] == ((Enum)["UserInputType"])["MouseMovement"]));
                if ((_rtdmbko1f4emi ~= _rgs49og2hshoy) and (not _rqv30tb3sdiq4)) then
                    return
                end;
                local _rz16yqcmzf05t = ((_rtdmbko1f4emi)["Position"] - _r1yh2s8c64n4d);
                if ((((math)["abs"])((_rz16yqcmzf05t)["X"]) + ((math)["abs"])((_rz16yqcmzf05t)["Y"])) > (12813 - 12805)) then
                    _rn3d6gtadu8u4 = true
                end;
                if _rn3d6gtadu8u4 then
                    (_rbzgaj3d3guy9)["Position"] = ((UDim2)["new"])(
                        ((_rqz4rwdygo2ww)["X"])["Scale"],
                        (((_rqz4rwdygo2ww)["X"])["Offset"] + (_rz16yqcmzf05t)["X"]),
                        ((_rqz4rwdygo2ww)["Y"])["Scale"],
                        (((_rqz4rwdygo2ww)["Y"])["Offset"] + (_rz16yqcmzf05t)["Y"])
                    )
                end
            end
        );
        (_ryvb7thsfy2q1)[(21059 - 21056)] = ((_rneymk9m4wxbk[9])["InputEnded"]):Connect(
            function(_rav1afejomfv8)
                if (_rav1afejomfv8 == _rgs49og2hshoy) then
                    _rgs49og2hshoy = nil
                end
            end
        );
        (_ryvb7thsfy2q1)[(24483 + -24479)] = ((_rbzgaj3d3guy9)["Activated"]):Connect(
            function()
                if (not _rn3d6gtadu8u4) then
                    (_rneymk9m4wxbk[63]):SetOpen((not (_rneymk9m4wxbk[63])["IsOpen"]))
                end
            end
        );
        ((task)["spawn"])(
            function()
                local _rvrpgkdv1sf3o = (32406 - 32406);
                while ((_rneymk9m4wxbk[38])() and (_rx6pyk8giv5xu)["Parent"]) do
                    if (((os)["clock"])() >= _rvrpgkdv1sf3o) then
                        _rvrpgkdv1sf3o = (((os)["clock"])() + (24953 + -24951));
                        (pcall)(_rgiqxd8z5jnvv)
                    end;
                    (_rbzgaj3d3guy9)["Text"] = (((_rneymk9m4wxbk[63])["IsOpen"] and "close") or "open");
                    ((task)["wait"])(0.2)
                end;
                for _rfexwdejpme5p, _roeqsr218lval in (ipairs)(_ryvb7thsfy2q1) do
                    (_roeqsr218lval):Disconnect()
                end;
                (_rx6pyk8giv5xu):Destroy()
            end
        )
    end;
    do
        local _r9dnk80q5zqei = {(pcall)(_rneymk9m4wxbk[180])};
        _rneymk9m4wxbk[181] = _r9dnk80q5zqei[1];
        _rneymk9m4wxbk[182] = _r9dnk80q5zqei[2]
    end;
    if (not _rneymk9m4wxbk[181]) then
        (warn)(("[cc hub] open button failed: " .. (tostring)(_rneymk9m4wxbk[182])))
    end;
    if (_rneymk9m4wxbk[157] and (_rneymk9m4wxbk[1])["configFileApi"]) then
        (_rneymk9m4wxbk[157]):SetText(
            ((((_rneymk9m4wxbk[27] and "loaded saved config") or "config load disabled")) .. ("\n" .. _rneymk9m4wxbk[13]))
        )
    end;
    (_rylxhztgg3csa[5])["UNREVENGED_UI_ELEMENTS"] = {
        ["Window"] = _rneymk9m4wxbk[63], ["Enabled"] = _rneymk9m4wxbk[69],
        ["Style"] = _rneymk9m4wxbk[70], ["Action"] = (_rneymk9m4wxbk[1])["actionLabel"],
        ["Recent"] = (_rneymk9m4wxbk[1])["recentLabel"],
        ["State"] = (_rneymk9m4wxbk[1])["stateLabel"], ["StyleInfo"] = _rneymk9m4wxbk[71],
        ["LoadoutAuto"] = _rneymk9m4wxbk[75], ["LoadoutSlots"] = _rneymk9m4wxbk[73],
        ["LoadoutStatus"] = (_rneymk9m4wxbk[1])["loStatus"], ["QueueMode"] = _rneymk9m4wxbk[85],
        ["QueueCustom"] = _rneymk9m4wxbk[87], ["QueueStatus"] = (_rneymk9m4wxbk[1])["qStatus"],
        ["PickerWords"] = _rneymk9m4wxbk[140], ["PickerEnabled"] = _rneymk9m4wxbk[141],
        ["PickerStatus"] = _rneymk9m4wxbk[139], ["MapChoice"] = _rneymk9m4wxbk[145],
        ["MapStatus"] = _rneymk9m4wxbk[153], ["Device"] = (_rneymk9m4wxbk[31])["deviceDrop"],
        ["AutoJoinMatch"] = (_rneymk9m4wxbk[31])["joinToggle"],
        ["RankedAutoBan"] = (_rneymk9m4wxbk[31])["rankedToggle"],
        ["RankedWeapons"] = (_rneymk9m4wxbk[31])["weaponBox"],
        ["RankedMaps"] = (_rneymk9m4wxbk[31])["mapBox"]
    };
    (_rylxhztgg3csa[5])["UNREVENGED_SAVE_CONFIG"] = function()
        return (_rneymk9m4wxbk[29])()
    end;
    (_rylxhztgg3csa[5])["UNREVENGED_RELOAD_CONFIG"] = function(_r799so9uwwc8a)
        return (_rneymk9m4wxbk[30])(_r799so9uwwc8a)
    end;
    (_rylxhztgg3csa[5])["UNREVENGED_RAGE_LOADOUT"] = function()
        if (not (((_rylxhztgg3csa[1])["rage"] and ((_rylxhztgg3csa[1])["rage"])["active"]))) then
            return
        end;
        if (not ((((_rylxhztgg3csa[1])["rage"])["cfg"] and (((_rylxhztgg3csa[1])["rage"])["cfg"])["autoLoadout"]))) then
            return
        end;
        if ((type)(_rneymk9m4wxbk[56]) == "function") then
            (pcall)(_rneymk9m4wxbk[56], "rage", true)
        end
    end;
    (_rylxhztgg3csa[5])["UNREVENGED_SNIPER_LOADOUT"] = function()
        if (not (((_rylxhztgg3csa[1])["sniperDuel"] and ((_rylxhztgg3csa[1])["sniperDuel"])["active"]))) then
            return
        end;
        if ((type)(_rneymk9m4wxbk[56]) == "function") then
            (pcall)(_rneymk9m4wxbk[56], "sniper", true)
        end
    end;
    ((task)["spawn"])(
        function()
            while (_rneymk9m4wxbk[38])() do
                local _rpqg4n3n4wz8t = (_rneymk9m4wxbk[40])();
                local _rbf85oo5c9t4r, _rsartr0g6kud2 =
                    ((_rneymk9m4wxbk[70])["Value"] or "Normal"), "Normal";
                if _rpqg4n3n4wz8t then
                    local _ryptcojy86qf4, _r86etn3xcb7cj = (_rneymk9m4wxbk[39])();
                    if _ryptcojy86qf4 then
                        _rbf85oo5c9t4r, _rsartr0g6kud2 = _ryptcojy86qf4, _r86etn3xcb7cj;
                        if ((_rneymk9m4wxbk[70])["Value"] ~= _rbf85oo5c9t4r) then
                            (_rneymk9m4wxbk[70]):Set(_rbf85oo5c9t4r)
                        end
                    end
                end;
                if _rpqg4n3n4wz8t then
                    (_rneymk9m4wxbk[71]):SetText(
                        ("Selected: " .. ((tostring)(_rbf85oo5c9t4r) .. ((((_rbf85oo5c9t4r == "Random") and (("\nActive now: " .. (tostring)(
                            _rsartr0g6kud2
                        )))) or ""))))
                    )
                else
                    (_rneymk9m4wxbk[71]):SetText(
                        ("Selected: " .. ((tostring)(_rbf85oo5c9t4r) .. "\nMain game not ready"))
                    )
                end;
                local _r4ykb8rpiopqp = (not (_rylxhztgg3csa[5])["UNREVENGED_STOP"]);
                if ((_rneymk9m4wxbk[69])["Value"] ~= _r4ykb8rpiopqp) then
                    (_rneymk9m4wxbk[69]):Set(_r4ykb8rpiopqp)
                end;
                ((_rneymk9m4wxbk[1])["loStatus"]):SetText(_rneymk9m4wxbk[78]);
                ((_rneymk9m4wxbk[1])["loSummary"]):SetText(_rneymk9m4wxbk[79]);
                ((_rneymk9m4wxbk[1])["qStatus"]):SetText(
                    ("Queue: " .. ((tostring)(_rneymk9m4wxbk[83]) .. ("\n" .. (((_rneymk9m4wxbk[86] and "Auto queue on (firing every 3s)") or "Auto queue off")))))
                );
                local _rrdct46fefw1e = (_rylxhztgg3csa[5])["UNREVENGED_STATUS"];
                local _r91oy0lbft7l3 = ((_rrdct46fefw1e and (_rrdct46fefw1e)["action"]) or "-");
                local _r98e1euv3lol6 = ((_rrdct46fefw1e and (_rrdct46fefw1e)["log"]) or nil);
                ((_rneymk9m4wxbk[1])["actionLabel"]):SetText(
                    ("DOING: " .. (tostring)(_r91oy0lbft7l3))
                );
                ((_rneymk9m4wxbk[1])["recentLabel"]):SetText(
                    ("RECENT: " .. ((((_r98e1euv3lol6 and ((#_r98e1euv3lol6) > (18972 - 18972))) and ((table)["concat"])(
                        _r98e1euv3lol6, " > "
                    )) or "-")))
                );
                ((_rneymk9m4wxbk[1])["stateLabel"]):SetText(
                    ("STATE: " .. ((tostring)(
                        ((_rrdct46fefw1e and (_rrdct46fefw1e)["state"]) or "-")
                    ) .. ("  |  " .. ((tostring)(
                        ((_rrdct46fefw1e and (_rrdct46fefw1e)["tactic"]) or "none")
                    ) .. ("  |  heat " .. (((string)["format"])(
                        "%.2f",
                        ((tonumber)((_rrdct46fefw1e and (_rrdct46fefw1e)["heat"])) or (22991 + -22991))
                    ) .. ("  |  token " .. (tostring)((_rylxhztgg3csa[5])["UNREVENGED_TOKEN"]))))))))
                );
                ((task)["wait"])(0.3)
            end
        end
    )
end;
do
    local _rmy9sziis4phx = {(pcall)(_rylxhztgg3csa[211])};
    _rylxhztgg3csa[212] = _rmy9sziis4phx[1];
    _rylxhztgg3csa[213] = _rmy9sziis4phx[2]
end;
if (not _rylxhztgg3csa[212]) then
    (warn)(("[cc hub] menu failed: " .. (tostring)(_rylxhztgg3csa[213])));
    (pcall)(
        function()
            ((game):GetService("StarterGui")):SetCore(
                "SendNotification",
                {
                    ["Title"] = "cc hub: menu failed",
                    ["Text"] = ((string)["sub"])(
                        (tostring)(_rylxhztgg3csa[213]), (49781 - 49780), (51459 + -51279)
                    ), ["Duration"] = (34434 + -34404)
                }
            )
        end
    )
end


-- autoload fix: delayed re-apply after UI is fully built (Delta file timing)
task.spawn(function()
    task.wait(2.5)
    local env = (getgenv and getgenv()) or _G
    local reload = env and env.UNREVENGED_RELOAD_CONFIG
    if type(reload) == "function" then
        local ok, err = pcall(reload, true)
        if ok then
            print("[cc hub] autoload re-applied")
        else
            warn("[cc hub] autoload re-apply failed: " .. tostring(err))
        end
    else
        warn("[cc hub] reload function missing")
    end
end)
]=]
run(HUB)
-- unlock tail missing
