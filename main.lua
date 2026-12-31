-- ============================================================
-- Hub Flutuante: ESP + Teleporte para Frutas (Blox Fruits)
-- ============================================================

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

-- ============================================================
-- 1. Configurações
-- ============================================================
local DISTANCIA_MAXIMA = 5000
local COR_ESP = Color3.fromRGB(255, 215, 0) -- dourado
local COR_FUNDO = Color3.fromRGB(25, 25, 25)
local COR_BOTAO = Color3.fromRGB(45, 45, 45)
local COR_ATIVO = Color3.fromRGB(50, 200, 50)

local espAtivo = true
local frutasAtuais = {} -- { {obj=..., pos=..., dist=..., nome=...}, ... }

-- ============================================================
-- 2. Interface: Hub flutuante (arrastável)
-- ============================================================
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "HubFrutasGui"
screenGui.Parent = game.CoreGui

local hub = Instance.new("Frame")
hub.Size = UDim2.new(0, 190, 0, 180)
hub.Position = UDim2.new(0, 20, 0.5, -140)
hub.BackgroundColor3 = COR_FUNDO
hub.BackgroundTransparency = 0.15
hub.Active = true
hub.Parent = screenGui

-- Título do Hub
local titulo = Instance.new("TextLabel")
titulo.Size = UDim2.new(1, 0, 0, 30)
titulo.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
titulo.TextColor3 = Color3.fromRGB(255, 255, 255)
titulo.Text = "Hub de Frutas"
titulo.TextSize = 15
titulo.Font = Enum.Font.SourceSansBold
titulo.Parent = hub

-- Função de arrastar o Hub (funciona no celular)
local arrastando = false
local inicioToque, inicioPos

hub.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
       or input.UserInputType == Enum.UserInputType.MouseButton1 then
        arrastando = true
        inicioToque = input.Position
        inicioPos = hub.Position
    end
end)

game:GetService("UserInputService").InputChanged:Connect(function(input)
    if arrastando and (input.UserInputType == Enum.UserInputType.Touch
       or input.UserInputType == Enum.UserInputType.MouseMovement) then
        local delta = input.Position - inicioToque
        hub.Position = UDim2.new(
            inicioPos.X.Scale, inicioPos.X.Offset + delta.X,
            inicioPos.Y.Scale, inicioPos.Y.Offset + delta.Y
        )
    end
end)

game:GetService("UserInputService").InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
       or input.UserInputType == Enum.UserInputType.MouseButton1 then
        arrastando = false
    end
end)

-- ============================================================
-- 3. Botões do Hub
-- ============================================================
local function criarBotao(texto, posY, cor, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -20, 0, 36)
    btn.Position = UDim2.new(0, 10, 0, posY)
    btn.BackgroundColor3 = cor or COR_BOTAO
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Text = texto
    btn.TextSize = 13
    btn.Font = Enum.Font.SourceSansBold
    btn.Parent = hub
    if callback then
        btn.MouseButton1Click:Connect(callback)
    end
    return btn
end

local btnEsp = criarBotao("ESP: Ligado", 36, COR_ATIVO, nil)
local btnTeleporteProxima = criarBotao("Ir para Fruta + Próxima", 78, COR_BOTAO, nil)
local btnTeleporteMaisProxima = criarBotao("Ir para Mais Próxima", 120, COR_BOTAO, nil)

-- Estado do ESP
btnEsp.MouseButton1Click:Connect(function()
    espAtivo = not espAtivo
    btnEsp.Text = espAtivo and "ESP: Ligado" or "ESP: Desligado"
    btnEsp.BackgroundColor3 = espAtivo and COR_ATIVO or COR_BOTAO
end)

-- ============================================================
-- 4. Funções de frutas e teleporte
-- ============================================================
local function obterPersonagem()
    local char = LocalPlayer.Character
    if not char then return nil, nil end
    return char, char:FindFirstChild("HumanoidRootPart")
end

local function obterPastaFrutas()
    return workspace:FindFirstChild("Fruits")
        or workspace:FindFirstChild("Fruit")
        or workspace:FindFirstChild("Map")
end

local function ehFruta(obj)
    if not obj or not (obj:IsA("Model") or obj:IsA("Tool") or obj:IsA("Part")) then
        return false
    end
    local nome = obj.Name:lower()
    if nome:find("fruit") or nome:find("fruta") then return true end
    local nomes = {"bomb","rocket","spring","smoke","spike","flame","falcon","ice","sand","dark","ghost","magma","quake","light","rubber","barrier","door","dough","shadow","blizzard","venom","control","spirit","dragon","leopard","kitsune","portal","gravity"}
    for _, n in ipairs(nomes) do
        if nome:find(n) then return true end
    end
    return false
end

local function obterPosicao(obj)
    local root = obj:FindFirstChild("HumanoidRootPart")
    if root then return root.Position end
    local handle = obj:FindFirstChild("Handle")
    if handle then return handle.Position end
    if obj:IsA("BasePart") then return obj.Position end
    return nil
end

local function teleportarPara(pos)
    local char, root = obterPersonagem()
    if not char or not root then return end
    root.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
end

-- ============================================================
-- 5. ESP visual: Highlight nas frutas
-- ============================================================
local function atualizarEsp()
    -- Remove Highlights antigos
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("Highlight") and obj.Name == "EspFrutaHighlight" then
            obj:Destroy()
        end
    end

    if not espAtivo then return end

    local pasta = obterPastaFrutas()
    if not pasta then return end

    for _, obj in ipairs(pasta:GetDescendants()) do
        if ehFruta(obj) then
            local hl = Instance.new("Highlight")
            hl.Name = "EspFrutaHighlight"
            hl.Adornee = obj
            hl.FillColor = COR_ESP
            hl.OutlineColor = Color3.fromRGB(255, 255, 255)
            hl.FillTransparency = 0.5
            hl.OutlineTransparency = 0
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.Parent = obj
        end
    end
end

-- ============================================================
-- 6. Coleta de frutas para teleporte
-- ============================================================
local function atualizarFrutas()
    local pasta = obterPastaFrutas()
    local _, meuRoot = obterPersonagem()
    if not pasta or not meuRoot then
        frutasAtuais = {}
        return
    end

    local lista = {}
    for _, obj in ipairs(pasta:GetDescendants()) do
        if ehFruta(obj) then
            local pos = obterPosicao(obj)
            if pos then
                local dist = (pos - meuRoot.Position).Magnitude
                if dist <= DISTANCIA_MAXIMA then
                    table.insert(lista, {obj = obj, pos = pos, dist = dist, nome = obj.Name})
                end
            end
        end
    end

    table.sort(lista, function(a, b) return a.dist < b.dist end)
    frutasAtuais = lista
end

-- ============================================================
-- 7. Ações dos botões de teleporte
-- ============================================================
btnTeleporteMaisProxima.MouseButton1Click:Connect(function()
    atualizarFrutas()
    if #frutasAtuais == 0 then return end
    teleportarPara(frutasAtuais[1].pos)
end)

btnTeleporteProxima.MouseButton1Click:Connect(function()
    atualizarFrutas()
    if #frutasAtuais == 0 then return end
    local _, meuRoot = obterPersonagem()
    if not meuRoot then return end

    -- Escolhe a próxima fruta diferente da mais próxima
    local alvo = frutasAtuais[1]
    for _, fruta in ipairs(frutasAtuais) do
        if (fruta.pos - meuRoot.Position).Magnitude > 15 then
            alvo = fruta
            break
        end
    end
    teleportarPara(alvo.pos)
end)

-- ============================================================
-- 8. Loop de atualização
-- ============================================================
task.spawn(function()
    while true do
        task.wait(1)
        pcall(atualizarEsp)
        pcall(atualizarFrutas)
    end
end)

print("Hub de Frutas carregado. Arraste o painel e use os botões.")
