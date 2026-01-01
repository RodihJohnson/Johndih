--[[ 
    SAB: V51 PERFECTED (GitHub Edition)
    - Fix: Removed readfile/writefile for better iOS stability
    - Feature: Smart Shuffle Hopper (Anti-Same-Server)
    - Auto-Execute: Optimized for Delta "autoexecute" folder
]]

if not game:IsLoaded() then game.Loaded:Wait() end
repeat task.wait() until game.Players.LocalPlayer
task.wait(3) -- iPhone loading buffer

local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")

-- 1. SETTINGS (Stored in Global for session persistence)
_G.SAB_Target = _G.SAB_Target or "100m/s"
_G.SAB_AutoHop = _G.SAB_AutoHop or true -- Set to true for instant AFK start

-- 2. UNIT DATABASE
local UnitNames = {
    "Noobini Pizzanini", "Lirili Larila", "Tim Cheese", "FluriFlura", "Talpa Di Fero", "Svinina Bombardino", "Raccooni Jandelini", "Pipi Kiwi", "Pipi Corni",
    "Trippi Troppi", "Tung Tung Tung Sahur", "Gangster Footera", "Bandito Bobritto", "Boneca Ambalabu", "Cacto Hipopotamo", "Ta Ta Ta Ta Sahur", "Tric Trac Baraboom", "Pipi Avocado",
    "Cappuccino Assassino", "Brr Brr Patapim", "Trulimero Trulicina", "Bambini Crostini", "Bananita Dolphinita", "Perochello Lemonchello", "Brri Brri Bicus Dicus Bombicus", "Avocadini Guffo", "Ti Ti Ti Sahur", "Salamino Penguino", "Penguino Cocosino",
    "Burbaloni Loliloli", "Chimpazini Bananini", "Ballerina Cappuccina", "Chef Crabracadabra", "Lionel Cactuseli", "Glorbo Fruttodrillo", "Blueberrini Octopusini", "Strawberelli Flamingelli", "Pandaccini Bananini",
    "Frigo Camelo", "Orangutini Ananassini", "Rhino Toasterino", "Bombardiro Crocodilo", "Bombombini Gusini", "Cavallo Virtuso", "Gorillo Watermelondrillo", "Spioniro Golubiro", "Zibra Zubra Zibralini", "Tigrilini Watermelini",
    "Coco Elefanto", "Girafa Celestre", "Gattatino Nyanino", "Matteo", "Tralalero Tralala", "Espresso Signora", "Odin Din Din Dun", "Statutino Libertino", "Trenostruzzo Turbo 3000", "Ballerino Lololo", "Trigoligre Frutonni", "Orcalero Orcala", "Los Crocodillitos", "Piccione Macchina",
    "La Vacca Staturno Saturnita", "Chimpanzini Spiderini", "Los Tralaleritos", "Las Tralaleritas", "Graipuss Medussi", "La Grande Combinasion", "Nuclearo Dinossauro", "Garama and Madundung", "Tortuginni Dragonfruitini", "Pot Hotspot", "Las Vaquitas Saturnitas", "Chicleteira Bicicleteira", "Karkerkar Kurkur", "Los Hotspotsitos", "Esok Sekolah", "Los Matteos", "Dul Dul Dul", "Blackhole Goat", "Nooo My Hotspot", "Sammyini Spyderini", "La Supreme Combinasion", "Ketupat Kepat",
    "Strawberry Elephant", "Meowl", "Skibidi Toilet"
}

-- 3. MATH ENGINE
local function clean(t) return t:gsub("<[^>]+>", ""):gsub("%s+", " "):gsub("^%s+", "") end
local function formatVal(n)
    if n >= 10^9 then return string.format("%.1fb/s", n/10^9) end
    if n >= 10^6 then return string.format("%.1fm/s", n/10^6) end
    if n >= 10^3 then return string.format("%.1fk/s", n/10^3) end
    return tostring(n).."/s"
end
local function parse(t)
    local c = clean(t):lower():gsub(",", ""):gsub(" ", "")
    local n = tonumber(c:match("[%d%.]+"))
    if not n then return 0 end
    if c:find("b") then return n * 10^9 end
    if c:find("m") then return n * 10^6 end
    if c:find("k") then return n * 10^3 end
    return n
end

-- 4. UI SETUP
local ScreenGui = Instance.new("ScreenGui", game:GetService("CoreGui"))
local Main = Instance.new("Frame", ScreenGui)
Main.Size, Main.Position = UDim2.new(0, 240, 0, 310), UDim2.new(0.5, -120, 0.2, 0)
Main.BackgroundColor3, Main.Active, Main.Draggable = Color3.fromRGB(15, 15, 15), true, true
Instance.new("UICorner", Main)

local ToggleBtn = Instance.new("TextButton", Main)
ToggleBtn.Position, ToggleBtn.Size = UDim2.new(0, 5, 0, 5), UDim2.new(1, -10, 0, 40)
ToggleBtn.BackgroundColor3 = _G.SAB_AutoHop and Color3.fromRGB(50, 200, 50) or Color3.fromRGB(200, 50, 50)
ToggleBtn.Text = "AUTO-HOP: " .. (_G.SAB_AutoHop and "ON" or "OFF")
ToggleBtn.TextColor3, ToggleBtn.Font = Color3.new(1,1,1), Enum.Font.GothamBold
Instance.new("UICorner", ToggleBtn)

local Input = Instance.new("TextBox", Main)
Input.Position, Input.Size = UDim2.new(0, 5, 0, 50), UDim2.new(1, -10, 0, 30)
Input.BackgroundColor3, Input.Text = Color3.fromRGB(25, 25, 25), _G.SAB_Target
Input.TextColor3 = Color3.fromRGB(0, 255, 150)
Instance.new("UICorner", Input)

local ListBox = Instance.new("TextLabel", Main)
ListBox.Position, ListBox.Size = UDim2.new(0, 5, 0, 85), UDim2.new(1, -10, 0, 220)
ListBox.BackgroundColor3, ListBox.TextColor3 = Color3.fromRGB(5, 5, 5), Color3.new(1,1,1)
ListBox.Text, ListBox.TextSize, ListBox.TextYAlignment = "AFK ACTIVE...", 12, Enum.TextYAlignment.Top
Instance.new("UICorner", ListBox)

-- 5. INTERACTION
ToggleBtn.MouseButton1Click:Connect(function()
    _G.SAB_AutoHop = not _G.SAB_AutoHop
    ToggleBtn.Text = "AUTO-HOP: " .. (_G.SAB_AutoHop and "ON" or "OFF")
    ToggleBtn.BackgroundColor3 = _G.SAB_AutoHop and Color3.fromRGB(50, 200, 50) or Color3.fromRGB(200, 50, 50)
end)

Input.FocusLost:Connect(function()
    _G.SAB_Target = Input.Text
end)

-- 6. SMART SHUFFLE HOPPER
local function ForceNewHop()
    local success, res = pcall(function()
        return game:HttpGet("https://games.roproxy.com/v1/games/"..game.PlaceId.."/servers/Public?sortOrder=Desc&limit=100")
    end)
    
    if success and res:find("id") then
        local data = HttpService:JSONDecode(res).data
        local valid = {}
        for _, s in pairs(data) do
            if s.id ~= game.JobId and s.playing < s.maxPlayers then table.insert(valid, s.id) end
        end
        if #valid > 0 then
            TeleportService:TeleportToPlaceInstance(game.PlaceId, valid[math.random(1, #valid)], game.Players.LocalPlayer)
            return
        end
    end
    TeleportService:Teleport(game.PlaceId)
end

-- 7. SCANNER
local function UpdateList()
    local found = {}
    for _, v in pairs(workspace:GetDescendants()) do
        if v:IsA("TextLabel") and v.Visible and v.Text:find("/s") then
            local val = parse(v.Text)
            if val > 0 and val < 500 * 10^9 then
                local bestName = "Unknown"
                if v.Parent:IsA("BillboardGui") then
                    for _, child in pairs(v.Parent:GetChildren()) do
                        if child:IsA("TextLabel") and child ~= v then
                            local cText = clean(child.Text)
                            for _, realName in pairs(UnitNames) do
                                if cText:find(realName) then bestName = realName break end
                            end
                        end
                    end
                end
                table.insert(found, {Name = bestName, Value = val})
            end
        end
    end
    table.sort(found, function(a, b) return a.Value > b.Value end)
    local d = "[AFK SCANNING...]\n\n"
    for i = 1, 4 do if found[i] then d = d..i..". "..found[i].Name.."\n("..formatVal(found[i].Value)..")\n\n" end end
    ListBox.Text = d
    return found[1] and found[1].Value or 0
end

-- 8. MAIN LOOP
task.spawn(function()
    while task.wait(5) do
        local currentMax = UpdateList()
        local target = parse(_G.SAB_Target)
        
        if target > 0 and currentMax >= target then
            -- FOUND TARGET
            local s = Instance.new("Sound", workspace)
            s.SoundId, s.Volume = "rbxassetid://138081509", 10
            s:Play()
            ListBox.TextColor3 = Color3.new(0, 1, 0)
            _G.SAB_AutoHop = false
            ToggleBtn.Text = "TARGET FOUND!"
            ToggleBtn.BackgroundColor3 = Color3.fromRGB(50, 200, 50)
        elseif _G.SAB_AutoHop then
            ListBox.Text = ListBox.Text .. "\nNOT FOUND... HOPPING"
            task.wait(1)
            ForceNewHop()
            break
        end
    end
end)
