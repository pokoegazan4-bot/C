--[[
    Touch Fling + Shoot Murderer Script
    Для Murder Mystery 2 - убивает мардера, если вы шериф с пистолетом
]]

-- НАСТРОЙКИ FLING
local FLING_POWER = 50000
local FLING_DIRECTION = Vector3.new(0, 1, 0)
local RANDOM_DIRECTION = true
local RANDOM_POWER_MIN = 30000
local RANDOM_POWER_MAX = 100000

-- Функция подбрасывания (без изменений)
local function flingTarget(target)
    local character = target
    if target:IsA("BasePart") then
        local model = target.Parent
        if model and model:FindFirstChild("Humanoid") then
            character = model
        end
    elseif target:IsA("Model") and target:FindFirstChild("Humanoid") then
        character = target
    else
        return
    end

    local humanoid = character:FindFirstChild("Humanoid")
    local rootPart = character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso")
    if not (humanoid and rootPart) then return end

    if rootPart:FindFirstChild("BodyVelocity") then rootPart.BodyVelocity:Destroy() end
    if rootPart:FindFirstChild("BodyGyro") then rootPart.BodyGyro:Destroy() end

    local power = FLING_POWER
    local direction = FLING_DIRECTION
    if RANDOM_DIRECTION then
        power = math.random(RANDOM_POWER_MIN, RANDOM_POWER_MAX)
        direction = Vector3.new(math.random(-100,100)/100, math.random(50,100)/100, math.random(-100,100)/100).Unit
    end

    local bodyVelocity = Instance.new("BodyVelocity")
    bodyVelocity.MaxForce = Vector3.new(1,1,1) * power * 100
    bodyVelocity.Velocity = direction * power
    bodyVelocity.P = power * 10
    bodyVelocity.Parent = rootPart

    local bodyGyro = Instance.new("BodyGyro")
    bodyGyro.MaxTorque = Vector3.new(1,1,1) * power * 10
    bodyGyro.CFrame = rootPart.CFrame * CFrame.Angles(math.random(), math.random(), math.random())
    bodyGyro.P = 3000
    bodyGyro.Parent = rootPart

    task.delay(0.5, function()
        if bodyVelocity then bodyVelocity:Destroy() end
        if bodyGyro then bodyGyro:Destroy() end
    end)
end

-- Подключение касаний
local function connectTouchEvents(part)
    if part:IsA("BasePart") and not part:GetAttribute("FlingConnected") then
        part:SetAttribute("FlingConnected", true)
        part.Touched:Connect(function(hit)
            if hit and hit.Parent then
                local player = game:GetService("Players"):GetPlayerFromCharacter(hit.Parent)
                if player and player ~= game:GetService("Players").LocalPlayer then
                    flingTarget(hit.Parent)
                end
            end
        end)
    end
end

for _, obj in pairs(workspace:GetDescendants()) do connectTouchEvents(obj) end
workspace.DescendantAdded:Connect(connectTouchEvents)

-- Команды
function flingPlayer(playerName)
    for _, player in pairs(game.Players:GetPlayers()) do
        if player.Name:find(playerName) and player.Character then
            flingTarget(player.Character)
            return true
        end
    end
    return false
end

function flingAllPlayers()
    for _, player in pairs(game.Players:GetPlayers()) do
        if player ~= game.Players.LocalPlayer and player.Character then
            flingTarget(player.Character)
        end
    end
end

-- ============================================
-- НОВАЯ ФУНКЦИЯ: УБИТЬ МАРДЕРА В MURDER MYSTERY 2
-- ============================================
local function shootMurderer()
    local Players = game:GetService("Players")
    local localPlayer = Players.LocalPlayer
    local character = localPlayer.Character
    if not character then
        warn("У вас нет персонажа!")
        return
    end

    -- Проверка, что мы в Murder Mystery 2
    if game.PlaceId ~= 142823291 then
        warn("Этот скрипт работает только в Murder Mystery 2!")
        return
    end

    -- Проверка роли (шериф)
    local leaderstats = localPlayer:FindFirstChild("leaderstats")
    if not leaderstats then
        warn("Не удалось найти leaderstats (возможно, игра не загружена)")
        return
    end
    local role = leaderstats:FindFirstChild("Role")
    if not role or role.Value ~= "Sheriff" then
        warn("Вы не шериф! Ваша роль: ".. (role and role.Value or "неизвестно"))
        return
    end

    -- Проверка наличия пистолета в руках или рюкзаке
    local pistol = character:FindFirstChild("Pistol") or localPlayer.Backpack:FindFirstChild("Pistol")
    if not pistol then
        -- Возможно другое имя оружия
        pistol = character:FindFirstChild("Gun") or localPlayer.Backpack:FindFirstChild("Gun")
    end
    if not pistol then
        warn("У вас нет пистолета! Возьмите его в руки.")
        return
    end

    -- Поиск убийцы
    local murderer = nil
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= localPlayer and player.Character then
            local plrStats = player:FindFirstChild("leaderstats")
            if plrStats then
                local plrRole = plrStats:FindFirstChild("Role")
                if plrRole and plrRole.Value == "Murderer" then
                    murderer = player
                    break
                end
            end
        end
    end

    if not murderer or not murderer.Character then
        warn("Убийца не найден или его персонаж не загружен!")
        return
    end

    -- "Видит ли" мардера - простейшая проверка: расстояние меньше 300
    local murdererRoot = murderer.Character:FindFirstChild("HumanoidRootPart")
    local myRoot = character:FindFirstChild("HumanoidRootPart")
    if murdererRoot and myRoot then
        local dist = (murdererRoot.Position - myRoot.Position).Magnitude
        if dist > 300 then
            warn("Убийца слишком далеко ("..math.floor(dist).." studs), подойдите ближе.")
            return
        end
    end

    -- Убиваем убийцу (обнуляем здоровье)
    local murdererHumanoid = murderer.Character:FindFirstChild("Humanoid")
    if murdererHumanoid and murdererHumanoid.Health > 0 then
        -- Убираем возможный ForceField
        local forceField = murderer.Character:FindFirstChild("ForceField")
        if forceField then forceField:Destroy() end

        murdererHumanoid.Health = 0
        print("Мардер "..murderer.Name.." убит!")
    else
        warn("Не удалось найти Humanoid убийцы или он уже мёртв.")
    end
end

-- ============================================
-- ГРАФИЧЕСКИЙ ИНТЕРФЕЙС (ОБНОВЛЁН)
-- ============================================
local function createGui()
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "FlingGui"
    screenGui.ResetOnSpawn = false
    screenGui.Parent = game:GetService("CoreGui")

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 200, 0, 200)  -- Увеличена высота
    frame.Position = UDim2.new(0.5, -100, 0.5, -100)
    frame.BackgroundColor3 = Color3.fromRGB(30,30,30)
    frame.BorderSizePixel = 0
    frame.Parent = screenGui

    -- Заголовок
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1,0,0,30)
    title.BackgroundColor3 = Color3.fromRGB(50,50,50)
    title.TextColor3 = Color3.fromRGB(255,255,255)
    title.Text = "Touch Fling + Shoot"
    title.Font = Enum.Font.SourceSansBold
    title.TextSize = 14
    title.Parent = frame

    -- Fling All
    local flingAllBtn = Instance.new("TextButton")
    flingAllBtn.Size = UDim2.new(0.8,0,0,30)
    flingAllBtn.Position = UDim2.new(0.1,0,0,40)
    flingAllBtn.BackgroundColor3 = Color3.fromRGB(255,50,50)
    flingAllBtn.TextColor3 = Color3.fromRGB(255,255,255)
    flingAllBtn.Text = "Fling All"
    flingAllBtn.Parent = frame
    flingAllBtn.MouseButton1Click:Connect(flingAllPlayers)

    -- Random Toggle
    local randomToggle = Instance.new("TextButton")
    randomToggle.Size = UDim2.new(0.8,0,0,30)
    randomToggle.Position = UDim2.new(0.1,0,0,75)
    randomToggle.BackgroundColor3 = Color3.fromRGB(50,150,50)
    randomToggle.TextColor3 = Color3.fromRGB(255,255,255)
    randomToggle.Text = "Random: ON"
    randomToggle.Parent = frame
    randomToggle.MouseButton1Click:Connect(function()
        RANDOM_DIRECTION = not RANDOM_DIRECTION
        randomToggle.Text = RANDOM_DIRECTION and "Random: ON" or "Random: OFF"
    end)

    -- КНОПКА SHOOT MURDERER (НОВАЯ)
    local shootBtn = Instance.new("TextButton")
    shootBtn.Size = UDim2.new(0.8,0,0,30)
    shootBtn.Position = UDim2.new(0.1,0,0,110)
    shootBtn.BackgroundColor3 = Color3.fromRGB(200,150,0)
    shootBtn.TextColor3 = Color3.fromRGB(255,255,255)
    shootBtn.Text = "Shoot Murderer"
    shootBtn.Font = Enum.Font.SourceSansBold
    shootBtn.Parent = frame
    shootBtn.MouseButton1Click:Connect(shootMurderer)

    -- Close
    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0.8,0,0,25)
    closeBtn.Position = UDim2.new(0.1,0,0,155)
    closeBtn.BackgroundColor3 = Color3.fromRGB(100,100,100)
    closeBtn.TextColor3 = Color3.fromRGB(255,255,255)
    closeBtn.Text = "Close"
    closeBtn.Parent = frame
    closeBtn.MouseButton1Click:Connect(function() screenGui:Destroy() end)

    -- Перетаскивание окна
    local dragging, dragStart, startPos = false, nil, nil
    title.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = input.Position
            startPos = frame.Position
        end
    end)
    title.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end)
    game:GetService("UserInputService").InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)
end

-- Запуск
print("Touch Fling + Shoot Murderer Script Loaded!")
print("Команды: flingPlayer('name'), flingAllPlayers(), shootMurderer()")
createGui()
