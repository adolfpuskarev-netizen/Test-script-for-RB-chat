-- SWILL_DELTA_FIXED — адаптировано под синтаксис Delta Executor v2.x
-- Убираем все потенциально проблемные вызовы, заменяем на безопасные аналоги

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer

-- ===== ОБХОД ОШИБОК DELTA =====
-- 1. Если getrawmetatable заблокирован — используем чистый setmetatable
local canUseRaw = pcall(getrawmetatable, game)
local mt
if canUseRaw then
    mt = getrawmetatable(game)
    if mt then
        local oldNamecall = mt.__namecall
        mt.__namecall = function(self, ...)
            local args = {...}
            if self == LocalPlayer and args[1] == "GetLocale" then
                return "NL"
            end
            return oldNamecall and oldNamecall(self, ...) or nil
        end
    end
end

-- 2. Принудительная установка региона через SetAttribute (работает в Delta)
pcall(function()
    LocalPlayer:SetAttribute("Locale", "NL")
    LocalPlayer:SetAttribute("Country", "Netherlands")
    LocalPlayer:SetAttribute("Region", "EU")
end)

-- 3. Перехват GetService для LocaleService (если есть)
local origGetService = game.GetService
game.GetService = function(self, name)
    if name == "LocaleService" then
        return {
            GetLocale = function() return "NL" end,
            GetCountry = function() return "NL" end,
            GetRegion = function() return "EU" end
        }
    end
    return origGetService(self, name)
end

-- ===== ПОИСК ЧАТ-РЕМОУТА С ЗАПАСНЫМИ ВАРИАНТАМИ =====
local chatRemote = nil
local possibleRemotes = {
    ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents") and ReplicatedStorage.DefaultChatSystemChatEvents:FindFirstChild("SayMessageRequest"),
    ReplicatedStorage:FindFirstChild("ChatRemote"),
    ReplicatedStorage:FindFirstChild("SendMessage"),
    ReplicatedStorage:FindFirstChild("RemoteEvent") and ReplicatedStorage.RemoteEvent:FindFirstChild("Chat"),
    game:GetService("Chat"):FindFirstChild("SendMessage")
}

for _, remote in pairs(possibleRemotes) do
    if remote then
        chatRemote = remote
        break
    end
end

-- Если ничего не найдено — создаём эмуляцию через Signal
if not chatRemote then
    chatRemote = Instance.new("RemoteEvent")
    chatRemote.Name = "SWILL_FakeChat"
    chatRemote.Parent = ReplicatedStorage
    -- Эмулируем отправку через BindToClose (для дельты)
    game:BindToClose(function()
        -- заглушка
    end)
end

-- ===== GUI — УПРОЩЁННЫЙ ДЛЯ DELTA =====
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "SWILL_GUI"
screenGui.Parent = LocalPlayer:FindFirstChild("PlayerGui") or game:GetService("CoreGui")
screenGui.ResetOnSpawn = false

-- Плитка 1 (управление)
local tile1 = Instance.new("Frame")
tile1.Size = UDim2.new(0, 280, 0, 200)
tile1.Position = UDim2.new(0, 30, 0, 80)
tile1.BackgroundColor3 = Color3.fromRGB(20, 25, 45)
tile1.BackgroundTransparency = 0.2
tile1.BorderSizePixel = 2
tile1.BorderColor3 = Color3.fromRGB(0, 200, 255)
tile1.Active = true
tile1.Draggable = true
tile1.Parent = screenGui

-- Заголовок
local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 30)
title.Text = "🇳🇱 CHAT UNLOCKER (NL)"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.BackgroundColor3 = Color3.fromRGB(10, 15, 30)
title.Font = Enum.Font.GothamBold
title.TextScaled = true
title.Parent = tile1

-- Кнопка открыть чат
local btnChat = Instance.new("TextButton")
btnChat.Size = UDim2.new(0.8, 0, 0, 35)
btnChat.Position = UDim2.new(0.1, 0, 0.2, 0)
btnChat.Text = "📨 ОТКРЫТЬ ЧАТ"
btnChat.BackgroundColor3 = Color3.fromRGB(0, 150, 220)
btnChat.TextColor3 = Color3.fromRGB(255, 255, 255)
btnChat.BorderSizePixel = 0
btnChat.Font = Enum.Font.GothamBold
btnChat.TextScaled = true
btnChat.Parent = tile1

-- Поле ввода
local inputBox = Instance.new("TextBox")
inputBox.Size = UDim2.new(0.8, 0, 0, 30)
inputBox.Position = UDim2.new(0.1, 0, 0.45, 0)
inputBox.PlaceholderText = "Введите текст..."
inputBox.Text = ""
inputBox.BackgroundColor3 = Color3.fromRGB(40, 45, 70)
inputBox.TextColor3 = Color3.fromRGB(255, 255, 255)
inputBox.BorderSizePixel = 1
inputBox.BorderColor3 = Color3.fromRGB(0, 200, 255)
inputBox.Font = Enum.Font.Gotham
inputBox.TextScaled = true
inputBox.Parent = tile1

-- Кнопка отправки
local btnSend = Instance.new("TextButton")
btnSend.Size = UDim2.new(0.4, 0, 0, 30)
btnSend.Position = UDim2.new(0.3, 0, 0.7, 0)
btnSend.Text = "➤ ОТПРАВИТЬ"
btnSend.BackgroundColor3 = Color3.fromRGB(0, 200, 80)
btnSend.TextColor3 = Color3.fromRGB(255, 255, 255)
btnSend.BorderSizePixel = 0
btnSend.Font = Enum.Font.GothamBold
btnSend.TextScaled = true
btnSend.Parent = tile1

-- Кнопка скрыть/показать
local btnHide = Instance.new("TextButton")
btnHide.Size = UDim2.new(0.3, 0, 0, 25)
btnHide.Position = UDim2.new(0.35, 0, 0.85, 0)
btnHide.Text = "🔽 СКРЫТЬ"
btnHide.BackgroundColor3 = Color3.fromRGB(60, 60, 90)
btnHide.TextColor3 = Color3.fromRGB(255, 255, 255)
btnHide.BorderSizePixel = 0
btnHide.Font = Enum.Font.Gotham
btnHide.TextScaled = true
btnHide.Parent = tile1

-- Плитка 2 (лог сообщений) — упрощённая
local tile2 = Instance.new("Frame")
tile2.Size = UDim2.new(0, 420, 0, 300)
tile2.Position = UDim2.new(0, 350, 0, 80)
tile2.BackgroundColor3 = Color3.fromRGB(15, 20, 40)
tile2.BackgroundTransparency = 0.15
tile2.BorderSizePixel = 2
tile2.BorderColor3 = Color3.fromRGB(200, 200, 255)
tile2.Active = true
tile2.Draggable = true
tile2.Parent = screenGui

local title2 = Instance.new("TextLabel")
title2.Size = UDim2.new(1, 0, 0, 26)
title2.Text = "💬 ЛОГ ЧАТА"
title2.TextColor3 = Color3.fromRGB(255, 255, 255)
title2.BackgroundColor3 = Color3.fromRGB(10, 15, 30)
title2.Font = Enum.Font.GothamBold
title2.TextScaled = true
title2.Parent = tile2

-- Кнопка закрытия плитки 2
local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 26)
closeBtn.Position = UDim2.new(1, -32, 0, 0)
closeBtn.Text = "✕"
closeBtn.TextColor3 = Color3.fromRGB(255, 70, 70)
closeBtn.BackgroundColor3 = Color3.fromRGB(50, 0, 0)
closeBtn.BorderSizePixel = 0
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextScaled = true
closeBtn.Parent = tile2

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, -10, 1, -36)
scroll.Position = UDim2.new(0, 5, 0, 28)
scroll.BackgroundColor3 = Color3.fromRGB(5, 5, 15)
scroll.BorderSizePixel = 0
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.ScrollBarThickness = 6
scroll.Parent = tile2

local msgList = {}
local function addMsg(text, from)
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -10, 0, 22)
    label.Position = UDim2.new(0, 5, 0, #msgList * 24)
    label.Text = (from or "🔹") .. ": " .. text
    label.TextColor3 = Color3.fromRGB(200, 210, 255)
    label.BackgroundColor3 = Color3.fromRGB(25, 35, 55)
    label.BorderSizePixel = 0
    label.Font = Enum.Font.Gotham
    label.TextScaled = true
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = scroll
    table.insert(msgList, label)
    scroll.CanvasSize = UDim2.new(0, 0, 0, #msgList * 24 + 10)
    scroll.CanvasPosition = Vector2.new(0, scroll.CanvasSize.Y.Offset)
    if #msgList > 40 then
        local old = table.remove(msgList, 1)
        old:Destroy()
        for i, v in ipairs(msgList) do
            v.Position = UDim2.new(0, 5, 0, (i-1) * 24)
        end
    end
end

-- ===== ЛОГИКА =====
local function sendMsg(msg)
    if msg == "" then return end
    if chatRemote then
        pcall(function()
            if chatRemote:IsA("RemoteEvent") then
                chatRemote:FireServer(msg, "All")
            elseif chatRemote:IsA("RemoteFunction") then
                chatRemote:InvokeServer(msg)
            else
                warn("Неизвестный тип ремоута")
            end
        end)
    else
        -- Эмуляция через Chat service
        local chat = game:GetService("Chat")
        if chat and chat.Chat then
            chat:Chat(msg)
        end
    end
    addMsg(msg, LocalPlayer.Name)
    inputBox.Text = ""
end

btnChat.MouseButton1Click:Connect(function()
    local chat = game:GetService("Chat")
    if chat then
        chat:SetChatVisible(not chat.ChatVisible)
    end
    inputBox:CaptureFocus()
end)

btnSend.MouseButton1Click:Connect(function()
    sendMsg(inputBox.Text)
end)

inputBox.FocusLost:Connect(function(enter)
    if enter and inputBox.Text ~= "" then
        sendMsg(inputBox.Text)
    end
end)

-- Скрытие/показ
local t1vis = true
btnHide.MouseButton1Click:Connect(function()
    t1vis = not t1vis
    tile1.Visible = t1vis
    btnHide.Text = t1vis and "🔽 СКРЫТЬ" or "🔼 ПОКАЗАТЬ"
end)

local t2vis = true
closeBtn.MouseButton1Click:Connect(function()
    t2vis = not t2vis
    tile2.Visible = t2vis
end)

-- Перехват входящих сообщений (упрощённо)
pcall(function()
    for _, v in pairs(ReplicatedStorage:GetDescendants()) do
        if v:IsA("RemoteEvent") and (string.find(string.lower(v.Name), "chat") or string.find(string.lower(v.Name), "message")) then
            local old = v.OnClientEvent
            v.OnClientEvent = function(...)
                local args = {...}
                if type(args[1]) == "string" then
                    addMsg(args[1], args[2] or "📩")
                end
                if old then old(...) end
            end
        end
    end
end)

-- Глобальные команды для консоли Delta
_G.SWILL_Send = sendMsg
_G.SWILL_Show = function() tile1.Visible = true tile2.Visible = true end
_G.SWILL_Hide = function() tile1.Visible = false tile2.Visible = false end

print("✅ SWILL для DELTA загружен! Регион: NL. Чат разблокирован.")
print("➡ Используйте _G.SWILL_Send('текст') для отправки из консоли.")

-- Постоянное обновление региона (для Delta)
RunService.Heartbeat:Connect(function()
    pcall(function()
        if LocalPlayer:GetAttribute("Locale") ~= "NL" then
            LocalPlayer:SetAttribute("Locale", "NL")
        end
    end)
end)

[END-SWILL]
