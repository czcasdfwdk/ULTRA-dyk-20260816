--ULTRAdyk
-20260816
--m

local WindUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua"))()
local cloneref = cloneref or function(obj) return obj end

local CONFIG = {
    BG_IMAGE = "https://img.remit.ee/api/file/BQACAgUAAyEGAASHRsPbAAEYcuNqcNpzx1IsMK5hKOjui4TpOy1n_wACaCMAApvPiVcPJw_0x-DN_j0E.png",
    BG_TRANSPARENCY = 0.15,
    WINDOW_WIDTH = 778,
    WINDOW_HEIGHT = 765,
}

local DEFAULT_BG_IMAGE = CONFIG.BG_IMAGE

local Players = cloneref(game:GetService("Players"))
local RunService = cloneref(game:GetService("RunService"))
local Workspace = cloneref(game:GetService("Workspace"))

local player = Players.LocalPlayer

local Config = {
    UITransparency = 0.52,
    SnowEnabled = true,
}

local window = nil
local bgInput = nil


local SelectedPlayers = {}
local SelectedNames = {}
local AuraEnabled = false
local AuraRadius = 10
local AuraSpeed = 0.05
local AuraConnection = nil
local AttackCooldown = {}
local ShowRange = false
local KillAllRunning = false
local playerDropdown = nil
local selectedDisplay = nil
local playerList = {}
local KillAllConnection = nil
local SelectedKillRunning = false
local SelectedKillConnection = nil


local CircleParts = {}
local CircleConnection = nil
local CircleEnabled = false
local CircleTime = 0


local function CreateCircle(radius, segments, thickness)
    local parts = {}
    for i = 1, segments do
        local part = Instance.new("Part")
        part.Anchored = true
        part.CanCollide = false
        part.Material = Enum.Material.Neon
        part.Size = Vector3.new(thickness, 0.15, radius * 2 * math.pi / segments)
        part.Color = Color3.fromRGB(100, 180, 255)
        part.Transparency = 0.3
        part.Parent = Workspace
        table.insert(parts, part)
    end
    return parts
end

local function UpdateCircleColors()
    CircleTime = CircleTime + 0.02
    
    local segmentCount = #CircleParts
    if segmentCount == 0 then return end
    
    local colors = {
        Color3.fromRGB(50, 150, 255),
        Color3.fromRGB(100, 200, 255),
        Color3.fromRGB(200, 235, 255),
        Color3.fromRGB(255, 255, 255),
        Color3.fromRGB(200, 235, 255),
        Color3.fromRGB(100, 200, 255),
        Color3.fromRGB(50, 150, 255),
    }
    
    for i, part in ipairs(CircleParts) do
        local offset = (i / segmentCount) * 2 * math.pi
        local flowValue = (offset + CircleTime) % (2 * math.pi)
        local normalizedPos = flowValue / (2 * math.pi)
        
        local colorIndex = normalizedPos * (#colors - 1)
        local idx1 = math.floor(colorIndex) + 1
        local idx2 = math.min(idx1 + 1, #colors)
        local frac = colorIndex - math.floor(colorIndex)
        
        if idx2 > #colors then
            idx2 = 1
        end
        
        local c1 = colors[idx1] or colors[1]
        local c2 = colors[idx2] or colors[1]
        
        local r = c1.R + (c2.R - c1.R) * frac
        local g = c1.G + (c2.G - c1.G) * frac
        local b = c1.B + (c2.B - c1.B) * frac
        
        pcall(function()
            part.Color = Color3.new(r, g, b)
            local transparency = 0.2 + 0.3 * (1 - (r + g + b) / 3)
            part.Transparency = transparency
        end)
    end
end

local function DestroyCircle()
    if CircleConnection then
        CircleConnection:Disconnect()
        CircleConnection = nil
    end
    for _, part in ipairs(CircleParts) do
        if part and part.Parent then
            pcall(function() part:Destroy() end)
        end
    end
    CircleParts = {}
    CircleEnabled = false
    CircleTime = 0
end

local function UpdateCirclePosition()
    if not CircleEnabled or #CircleParts == 0 then return end
    
    local char = player.Character
    if not char then return end
    
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    
    local rootPos = root.Position
    local humanoid = char:FindFirstChild("Humanoid")
    local heightOffset = humanoid and humanoid.HipHeight / 2 + 0.1 or 0.9
    local pos = rootPos - Vector3.new(0, heightOffset, 0)
    
    for i, part in ipairs(CircleParts) do
        local angle = (i / #CircleParts) * 2 * math.pi
        local x = pos.X + math.cos(angle) * AuraRadius
        local z = pos.Z + math.sin(angle) * AuraRadius
        pcall(function()
            part.Position = Vector3.new(x, pos.Y, z)
            part.Orientation = Vector3.new(0, -math.deg(angle), 0)
        end)
    end
    
    UpdateCircleColors()
end

local function ToggleRangeDisplay(state)
    ShowRange = state
    
    if state then
        DestroyCircle()
        CircleParts = CreateCircle(AuraRadius, 60, 0.4)
        CircleEnabled = true
        if CircleConnection then CircleConnection:Disconnect() end
        CircleConnection = RunService.RenderStepped:Connect(function()
            UpdateCirclePosition()
        end)
        UpdateCirclePosition()
    else
        DestroyCircle()
    end
end

local function FireAttackAura(target)
    if not target then return false end
    if not target.Character then return false end
    
    local humanoid = target.Character:FindFirstChild("Humanoid")
    if not humanoid or humanoid.Health <= 0 then
        return false
    end
    
    local playerChar = player.Character
    if not playerChar then return false end
    
    local targetPart = target.Character:FindFirstChild("LeftLowerArm")
    if not targetPart then
        targetPart = target.Character:FindFirstChild("HumanoidRootPart")
    end
    if not targetPart then return false end
    
    local fixedVector = Vector3.new(-0.05148911476135254, 73.27696990966797, 87.02490997314453)
    
    local success = pcall(function()
        local cooldown = playerChar:FindFirstChild("[ABILITY COOLDOWN]")
        if not cooldown then return false end
        
        local spacium = cooldown:FindFirstChild("Spacium")
        local originPart = cooldown:FindFirstChild("OriginPart")
        local fire = originPart and originPart:FindFirstChild("Fire")
        local laserEvent = cooldown:FindFirstChild("SpeciumFireLaserEvent")
        
        if not spacium or not originPart or not fire or not laserEvent then return false end
        
        local args = {
            3.4,
            60,
            1000,
            {},
            targetPart,
            fixedVector,
            spacium,
            originPart,
            fire
        }
        
        laserEvent:FireServer(unpack(args))
        return true
    end)
    
    return success
end

-- ==================== 全图/选中击杀攻击事件 ====================
local function FireAttackKill(target)
    if not target or not target.Character then return false end
    
    local humanoid = target.Character:FindFirstChild("Humanoid")
    if not humanoid or humanoid.Health <= 0 then
        return false
    end
    
    local playerChar = player.Character
    if not playerChar then return false end
    

    local targetRoot = target.Character:FindFirstChild("HumanoidRootPart")
    if not targetRoot then
        targetRoot = target.Character:FindFirstChild("Head")
    end
    if not targetRoot then return false end
    
    local targetPos = targetRoot.Position
    
  
    local targetPart = target.Character:FindFirstChild("HumanoidRootPart")
    if not targetPart then
        targetPart = target.Character:FindFirstChild("Head")
    end
    if not targetPart then return false end
    
    local success = pcall(function()
        local cooldown = playerChar:FindFirstChild("[ABILITY COOLDOWN]")
        if not cooldown then return false end
        
        local blastEffect = cooldown:FindFirstChild("BlastEffect")
        local originPart = cooldown:FindFirstChild("OriginPart")
        local fire = originPart and originPart:FindFirstChild("Fire")
        local fireEvent = cooldown:FindFirstChild("FireAstraFlashEvent")
        
        if not blastEffect or not originPart or not fire or not fireEvent then 
            return false 
        end
        
        local args = {
            0.5,
            2,
            30,
            {},
            targetPart,
            targetPos,
            blastEffect,
            originPart,
            fire
        }
        
        fireEvent:FireServer(unpack(args))
        return true
    end)
    
    return success
end

local function StartSelectedKill()
    if SelectedKillRunning then return end
    
    if #SelectedPlayers == 0 then
        window:Notify({ Title = "提示", Content = "请先选择要击杀的玩家", Duration = 3 })
        return
    end
    
    SelectedKillRunning = true
    window:Notify({ Title = "持续击杀", Content = "正在 " .. #SelectedPlayers .. " 名玩家", Duration = 2 })
    
    if SelectedKillConnection then SelectedKillConnection:Disconnect() end
    
    local targets = {}
    for _, plr in ipairs(SelectedPlayers) do
        table.insert(targets, plr)
    end
    
    SelectedKillConnection = RunService.Heartbeat:Connect(function()
        if not SelectedKillRunning then
            SelectedKillConnection:Disconnect()
            SelectedKillConnection = nil
            return
        end
        
        for _, plr in ipairs(targets) do
            if plr and plr.Character then
                local humanoid = plr.Character:FindFirstChild("Humanoid")
                if humanoid and humanoid.Health > 0 then
                    FireAttackKill(plr)
                end
            end
        end
    end)
end

local function StopSelectedKill()
    SelectedKillRunning = false
    if SelectedKillConnection then
        SelectedKillConnection:Disconnect()
        SelectedKillConnection = nil
    end
    window:Notify({ Title = "持续击杀停止", Duration = 1.5 })
end

local function StartKillAll()
    if KillAllRunning then return end
    KillAllRunning = true
    
    local targets = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= player and plr.Character then
            local humanoid = plr.Character:FindFirstChild("Humanoid")
            if humanoid and humanoid.Health > 0 then
                table.insert(targets, plr)
            end
        end
    end
    
    if #targets == 0 then
        window:Notify({ Title = "提示", Content = "没有其他玩家在线", Duration = 2 })
        KillAllRunning = false
        return
    end
    
    window:Notify({ Title = "全图击杀", Content = "攻击 " .. #targets .. " 名玩家", Duration = 2 })
    
    if KillAllConnection then KillAllConnection:Disconnect() end
    
    KillAllConnection = RunService.Heartbeat:Connect(function()
        if not KillAllRunning then
            KillAllConnection:Disconnect()
            KillAllConnection = nil
            return
        end
        
        for _, plr in ipairs(targets) do
            if plr and plr.Character then
                local humanoid = plr.Character:FindFirstChild("Humanoid")
                if humanoid and humanoid.Health > 0 then
                    FireAttackKill(plr)
                end
            end
        end
    end)
end

local function StopKillAll()
    KillAllRunning = false
    if KillAllConnection then
        KillAllConnection:Disconnect()
        KillAllConnection = nil
    end
    window:Notify({ Title = "全图击杀已停止", Duration = 1.5 })
end

local function GetCharacterPosition(character)
    local rootPart = character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Head")
    if rootPart then return rootPart.Position end
    return nil
end


local function CleanupCooldowns()
    for plr in pairs(AttackCooldown) do
        if not plr or not plr.Parent then
            AttackCooldown[plr] = nil
        end
    end
end


local function GetNearestPlayer(centerPos, radius)
    local nearest = nil
    local nearestDist = radius or math.huge
    
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= player and plr.Character then
            local humanoid = plr.Character:FindFirstChild("Humanoid")
            if humanoid and humanoid.Health > 0 then
                local pos = GetCharacterPosition(plr.Character)
                if pos then
                    local dist = (centerPos - pos).Magnitude
                    if dist < nearestDist then
                        nearestDist = dist
                        nearest = plr
                    end
                end
            end
        end
    end
    return nearest
end


local function ToggleAura()
    AuraEnabled = not AuraEnabled
    
    if AuraEnabled then
        if AuraConnection then AuraConnection:Disconnect() end
        
        AuraConnection = RunService.Heartbeat:Connect(function()
            if not AuraEnabled then return end
            
            if math.random(1, 300) == 1 then
                CleanupCooldowns()
            end
            
            local char = player.Character
            if not char then return end
            
            local root = char:FindFirstChild("HumanoidRootPart")
            if not root then return end
            
            local centerPos = root.Position
            
            local targets = {}
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= player and plr.Character then
                    local humanoid = plr.Character:FindFirstChild("Humanoid")
                    if humanoid and humanoid.Health > 0 then
                        local pos = GetCharacterPosition(plr.Character)
                        if pos then
                            local dist = (centerPos - pos).Magnitude
                            if dist <= AuraRadius then
                                table.insert(targets, {player = plr, distance = dist})
                            end
                        end
                    end
                end
            end
            
            table.sort(targets, function(a, b) return a.distance < b.distance end)
            
            local cooldown = AuraSpeed
            if cooldown < 0.01 then cooldown = 0.01 end
            if cooldown > 5.0 then cooldown = 5.0 end
            
            for _, targetData in ipairs(targets) do
                local plr = targetData.player
                local lastAttack = AttackCooldown[plr]
                
                if not lastAttack or tick() - lastAttack > cooldown then
                    FireAttackAura(plr)
                    AttackCooldown[plr] = tick()
                    break
                end
            end
        end)
        
    else
        if AuraConnection then AuraConnection:Disconnect(); AuraConnection = nil end
    end
    
    return AuraEnabled
end


local function SelectPlayer(playerName)
    if not playerName or playerName == "" or playerName == "暂无在线玩家" then
        return
    end
    
    local alreadySelected = false
    for i, name in ipairs(SelectedNames) do
        if name == playerName then
            table.remove(SelectedNames, i)
            table.remove(SelectedPlayers, i)
            UpdateSelectedDisplay()
            alreadySelected = true
            break
        end
    end
    
    if not alreadySelected then
        for _, plr in ipairs(playerList) do
            if plr.Name == playerName then
                table.insert(SelectedNames, playerName)
                table.insert(SelectedPlayers, plr)
                UpdateSelectedDisplay()
                break
            end
        end
    end
end

-- ==================== 刷新玩家列表 ====================
local function RefreshPlayerList()
    if not playerDropdown then return end
    
    playerList = {}
    local names = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= player then
            table.insert(names, plr.Name)
            table.insert(playerList, plr)
        end
    end
    
    playerDropdown:Refresh(names)
    
    for i = #SelectedPlayers, 1, -1 do
        local found = false
        for _, plr in ipairs(playerList) do
            if plr == SelectedPlayers[i] then
                found = true
                break
            end
        end
        if not found then
            table.remove(SelectedPlayers, i)
            table.remove(SelectedNames, i)
        end
    end
    
    UpdateSelectedDisplay()
end

local function UpdateSelectedDisplay()
    if not selectedDisplay then return end
    
    if #SelectedPlayers == 0 then
        local desc = selectedDisplay.Desc or selectedDisplay:FindFirstChild("Desc")
        if desc then desc.Text = "未选择任何玩家" end
        return
    end
    
    local desc = selectedDisplay.Desc or selectedDisplay:FindFirstChild("Desc")
    if desc then desc.Text = "已选择: " .. table.concat(SelectedNames, ", ") end
end


local snowParticles = {}
local snowRunning = false
local snowContainer = nil
local snowThread = nil

local function safeDestroy(obj)
    if obj and obj.Parent then
        pcall(function() obj:Destroy() end)
    end
end

local function createSnowParticle()
    if not snowContainer then return nil end
    local frame = Instance.new("Frame")
    local size = math.random(3, 8)
    frame.Size = UDim2.new(0, size, 0, size)
    frame.Position = UDim2.new(math.random() / 1.5, 0, math.random() / 2, 0)
    frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    frame.BackgroundTransparency = math.random(30, 70) / 100
    frame.BorderSizePixel = 0
    frame.Active = false
    frame.Selectable = false
    frame.Parent = snowContainer
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = frame
    local speed = 0.3 + math.random() * 1.5
    local drift = (math.random() - 0.5) * 1.5
    local rotationSpeed = (math.random() - 0.5) * 3
    return { Frame = frame, Speed = speed, Drift = drift, RotationSpeed = rotationSpeed }
end

local function toggleSnow(enabled)
    Config.SnowEnabled = enabled
    
    snowRunning = false
    if snowThread then
        task.cancel(snowThread)
        snowThread = nil
    end
    
    for _, data in ipairs(snowParticles) do
        safeDestroy(data.Frame)
    end
    snowParticles = {}
    if snowContainer then
        safeDestroy(snowContainer)
        snowContainer = nil
    end
    
    if not enabled then
        return
    end
    
    if not window or not window.UIElements or not window.UIElements.Main then
        return
    end

    snowContainer = Instance.new("Frame")
    snowContainer.Name = "SnowContainer"
    snowContainer.Size = UDim2.new(1, 0, 1, 0)
    snowContainer.BackgroundTransparency = 1
    snowContainer.ClipsDescendants = true
    snowContainer.ZIndex = 0
    snowContainer.Active = false
    snowContainer.Selectable = false
    snowContainer.Parent = window.UIElements.Main
    
    for i = 1, 60 do
        local particle = createSnowParticle()
        if particle then
            table.insert(snowParticles, particle)
        end
    end
    
    snowRunning = true
    
    snowThread = task.spawn(function()
        while snowRunning do
            for _, data in ipairs(snowParticles) do
                if data.Frame and data.Frame.Parent then
                    local x = data.Frame.Position.X.Scale + data.Drift * 0.002
                    local y = data.Frame.Position.Y.Scale + 0.005 * data.Speed
                    if y > 1 then
                        y = 0
                        x = math.random() / 1.5
                    end
                    if x > 1 then x = 0 end
                    if x < 0 then x = 1 end
                    data.Frame.Position = UDim2.new(x, 0, y, 0)
                    data.Frame.Rotation = data.Frame.Rotation + data.RotationSpeed
                end
            end
            task.wait(0.05)
        end
    end)
end

local function CreateUI()
    window = WindUI:CreateWindow({
        Title = "dyk ultra",
        Author = "ULTRA killPlayer",
        Folder = "目前只有杀戮有效果还得让ai",
        Size = UDim2.new(0, CONFIG.WINDOW_WIDTH, 0, CONFIG.WINDOW_HEIGHT),
        Resizable = true,
        Transparent = false,
        AutoScale = true,
        Topbar = { Height = 44, ButtonsType = "Default" },
        Background = CONFIG.BG_IMAGE,
        BackgroundTransparency = CONFIG.BG_TRANSPARENCY,
        KeySystem = nil,
        IgnoreAlerts = true,
    })

    task.wait(0.1)
    if window then window:SetBackgroundImageTransparency(Config.UITransparency) end

    
    local killTab = window:Tab({ Title = "杀戮", Icon = "sword", IconThemed = true })

  
    selectedDisplay = killTab:Paragraph({
        Title = "已选玩家",
        Desc = "未选择任何玩家",
    })

    
    playerDropdown = killTab:Dropdown({
        Title = "玩家列表",
        Desc = "选择",
        Values = {},
        Value = "",
        Multi = false,
        Callback = function(selected)
            if selected and selected ~= "" and selected ~= "暂无在线玩家" then
                SelectPlayer(selected)
                task.wait(0.1)
                playerDropdown:Set("")
            end
        end,
    })

  
    killTab:Button({
        Title = "刷新列表",
        Icon = "refresh-cw",
        Callback = function()
            RefreshPlayerList()
            window:Notify({ Title = "已刷新", Content = "玩家列表已更新", Duration = 1.5 })
        end
    })

    
    killTab:Button({
        Title = "清空选择",
        Icon = "x",
        Callback = function()
            SelectedPlayers = {}
            SelectedNames = {}
            UpdateSelectedDisplay()
            window:Notify({ Title = "已清空", Content = "已清空选中的玩家", Duration = 1.5 })
        end
    })

    
    local killSection = killTab:Section({
        Title = "击杀",
        Box = true,
        BoxBorder = true,
        Opened = true,
    })

    killSection:Toggle({
        Title = "持续击杀选中玩家",
        Desc = "持续攻击选中的玩家",
        Value = false,
        Callback = function(value)
            if value then
                StartSelectedKill()
            else
                StopSelectedKill()
            end
        end
    })

    killSection:Toggle({
        Title = "全图击杀",
        Desc = "持续攻击所有",
        Value = false,
        Callback = function(value)
            if value then
                StartKillAll()
            else
                StopKillAll()
            end
        end
    })

    
    local auraSection = killTab:Section({
        Title = "杀戮光环",
        Box = true,
        BoxBorder = true,
        Opened = true,
    })

    auraSection:Toggle({
        Title = "杀戮光环",
        Desc = "必须闪耀迪迦拿着零星光束靠近人没效果的话手动打一发",
        Value = false,
        Callback = function(value) 
            ToggleAura()
            if value then
                window:Notify({ Title = "杀戮光环已启动", Content = "攻击范围: " .. AuraRadius .. " 格", Duration = 2 })
            else
                window:Notify({ Title = "杀戮光环已关闭", Duration = 1.5 })
            end
        end
    })

    auraSection:Slider({
        Title = "攻击范围",
        Value = { Min = 5, Max = 200, Default = 10 },
        Step = 1,
        IsTooltip = true,
        Callback = function(value)
            AuraRadius = value
            if ShowRange then
                ToggleRangeDisplay(true)
            end
        end
    })

    auraSection:Slider({
        Title = "攻击速度 (秒)",
        Desc = "0.01秒 ~ 5.0秒",
        Value = { Min = 1, Max = 500, Default = 5 },
        Step = 1,
        IsTooltip = true,
        Callback = function(value) 
            AuraSpeed = value / 100
        end
    })

    auraSection:Toggle({
        Title = "显示攻击范围",
        Value = false,
        Callback = function(value)
            ToggleRangeDisplay(value)
            if value then
                window:Notify({ Title = "范围显示已开启", Content = "当前范围: " .. AuraRadius, Duration = 2 })
            else
                window:Notify({ Title = "范围显示已关闭", Duration = 1.5 })
            end
        end
    })

    
    local uiTab = window:Tab({ Title = "UI美化", IconThemed = true })

    local uiSection = uiTab:Section({ Title = "UI设置", Box = true, Opened = true })

    uiSection:Slider({
        Title = "UI透明度",
        Desc = "调整UI背景透明度",
        Value = { Min = 0, Max = 0.8, Default = Config.UITransparency },
        Step = 0.01,
        IsTooltip = true,
        Callback = function(value)
            Config.UITransparency = value
            if window then
                window:SetBackgroundTransparency(value)
                window:SetBackgroundImageTransparency(value)
            end
        end,
    })

    uiSection:Slider({
        Title = "窗口宽度",
        Desc = "调整窗口宽度",
        Value = { Min = 400, Max = 1000, Default = CONFIG.WINDOW_WIDTH },
        Step = 10,
        IsTooltip = true,
        Callback = function(value)
            if window then
                local currentSize = window.UIElements.Main.Size
                window:SetSize(UDim2.new(0, value, 0, currentSize.Y.Offset))
                CONFIG.WINDOW_WIDTH = value
            end
        end,
    })

    uiSection:Slider({
        Title = "窗口高度",
        Desc = "调整窗口高度",
        Value = { Min = 300, Max = 900, Default = CONFIG.WINDOW_HEIGHT },
        Step = 10,
        IsTooltip = true,
        Callback = function(value)
            if window then
                local currentSize = window.UIElements.Main.Size
                window:SetSize(UDim2.new(0, currentSize.X.Offset, 0, value))
                CONFIG.WINDOW_HEIGHT = value
            end
        end,
    })

    uiSection:Toggle({
        Title = "雪花效果",
        Desc = "显示飘雪特效",
        Value = Config.SnowEnabled,
        Callback = function(value) toggleSnow(value) end,
    })

    local bgSection = uiTab:Section({ Title = "自定义背景", Box = true, Opened = true })

    bgInput = bgSection:Input({
        Title = "背景图链接",
        Desc = "输入新链接后点击下方按钮应用",
        Placeholder = "https://example.com/image.png",
        Value = "",
        Callback = function(value) end,
    })

    bgSection:Button({
        Title = "应用背景图",
        Desc = "使用输入框中的链接更换背景",
        Callback = function()
            local value = bgInput and bgInput.Value or ""
            if value and value ~= "" then
                if window then
                    window:SetBackgroundImage(value)
                    window:SetBackgroundImageTransparency(Config.UITransparency)
                    window:Notify({ Title = "背景已更新", Content = "已更换为用户自定义背景图", Duration = 2 })
                end
            else
                window:Notify({ Title = "错误", Content = "请输入有效的图片链接", Duration = 2 })
            end
        end,
    })

    bgSection:Button({
        Title = "恢复默认背景",
        Desc = "恢复为脚本默认背景图",
        Callback = function()
            if bgInput then bgInput:Set("") end
            if window then
                window:SetBackgroundImage(DEFAULT_BG_IMAGE)
                window:SetBackgroundImageTransparency(Config.UITransparency)
                window:Notify({ Title = "背景已恢复", Content = "已恢复默认背景图", Duration = 1.5 })
            end
        end,
    })

    bgSection:Button({
        Title = "清除背景图",
        Desc = "切换为纯色背景",
        Callback = function()
            if bgInput then bgInput:Set("") end
            if window then
                window:SetBackgroundImage("")
                window:SetBackgroundImageTransparency(Config.UITransparency)
                window:Notify({ Title = "背景已清除", Content = "已切换为纯色背景", Duration = 1.5 })
            end
        end,
    })

    
    task.spawn(function()
        task.wait(0.5)
        if Config.SnowEnabled then toggleSnow(true) end
    end)

    task.wait(0.5)
    window:SetBackgroundTransparency(Config.UITransparency)
    window:SetBackgroundImageTransparency(Config.UITransparency)

    task.wait(0.3)
    RefreshPlayerList()

    return window
end

pcall(CreateUI)
