-- Code Redeemer — brainrot hub theme

local Players        = game:GetService("Players")
local UIS            = game:GetService("UserInputService")
local RS             = game:GetService("ReplicatedStorage")
local lp             = Players.LocalPlayer or Players:WaitForChild("LocalPlayer")

local getupvalues    = (debug and debug.getupvalues) or getupvalues
local getconns       = getconnections or (debug and debug.getconnections)
local setupv         = (debug and debug.setupvalue) or setupvalue

--------------------------------------------------------------------
-- Submit logic (from Sources Hub)
--------------------------------------------------------------------

local function isOurGui(inst)
    local p = inst
    for _ = 1, 10 do
        if not p then break end
        if p.Name == "BrainrotRedeemerGui" then return true end
        p = p.Parent
    end
    return false
end

local function isVisibleChain(inst)
    local cur = inst
    while cur do
        if cur:IsA("GuiObject") and not cur.Visible then return false end
        if cur:IsA("ScreenGui") then return cur.Enabled end
        cur = cur.Parent
    end
    return true
end

local function findAllTextBoxes(pg)
    local out = {}
    for _, gui in ipairs(pg:GetChildren()) do
        if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "BrainrotRedeemerGui" then
            for _, d in ipairs(gui:GetDescendants()) do
                if d:IsA("TextBox") and not isOurGui(d) then
                    out[#out+1] = d
                end
            end
        end
    end
    return out
end

local function findCodeButtons(pg)
    local out = {}
    for _, gui in ipairs(pg:GetChildren()) do
        if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "BrainrotRedeemerGui" then
            for _, d in ipairs(gui:GetDescendants()) do
                if (d:IsA("TextButton") or d:IsA("ImageButton")) and not isOurGui(d) then
                    local n  = d.Name:lower()
                    local pn = (d.Parent and d.Parent.Name or ""):lower()
                    if (n:find("code") or n:find("redeem") or pn:find("code") or pn:find("redeem"))
                        and isVisibleChain(d) then
                        out[#out+1] = d
                    end
                end
            end
        end
    end
    return out
end

local function clickButton(btn)
    if not btn then return end
    pcall(function() btn.MouseButton1Click:Fire() end)
    pcall(function() btn.Activated:Fire() end)
    if typeof(firesignal) == "function" then
        pcall(firesignal, btn.MouseButton1Click)
        pcall(firesignal, btn.Activated)
    end
    if typeof(getconns) == "function" then
        local ok, cs = pcall(getconns, btn.MouseButton1Click)
        if ok and type(cs) == "table" then
            for _, c in ipairs(cs) do pcall(function() c:Fire() end) end
        end
    end
    if typeof(fireclick) == "function" then pcall(fireclick, btn) end
end

local function writeCodeToBox(box, code)
    pcall(function() box.Text = code end)
    return box.Text == code
end

local function fireBoxFocusLost(box)
    if typeof(firesignal) == "function" then
        pcall(firesignal, box.FocusLost, true)
    end
    if typeof(getconns) == "function" then
        local ok, cs = pcall(getconns, box.FocusLost)
        if ok and type(cs) == "table" then
            for _, c in ipairs(cs) do
                local fn
                pcall(function() fn = c.Function end)
                if fn and typeof(getupvalues) == "function" and typeof(setupv) == "function" then
                    local uok, ups = pcall(getupvalues, fn)
                    if uok and type(ups) == "table" then
                        for i, v in pairs(ups) do
                            if type(v) == "boolean" and v == true then
                                pcall(setupv, fn, i, false)
                            end
                        end
                    end
                end
                pcall(function() if c.Enabled ~= false then c:Fire(true) end end)
            end
        end
    end
end

local function typeAndSubmitCode(code)
    local pg = lp:FindFirstChildOfClass("PlayerGui")
    if not pg then return end

    -- Try PlayerGui.Codes first
    local codesGui = pg:FindFirstChild("Codes")
    if codesGui then
        if codesGui:IsA("ScreenGui") then codesGui.Enabled = true end
        local codesFrame = codesGui:FindFirstChild("Codes") or codesGui
        if codesFrame then
            if codesFrame:IsA("GuiObject") then codesFrame.Visible = true end
            local cur = codesFrame
            while cur and cur ~= codesGui do
                if cur:IsA("GuiObject") then cur.Visible = true end
                cur = cur.Parent
            end
            local box, submitBtn
            for _, d in ipairs(codesFrame:GetDescendants()) do
                if d:IsA("TextBox") and not isOurGui(d) then box = d; break end
            end
            for _, d in ipairs(codesFrame:GetDescendants()) do
                if (d:IsA("TextButton") or d:IsA("ImageButton")) and not isOurGui(d) then
                    local n = d.Name:lower()
                    local txt = ""
                    pcall(function() txt = d.Text:lower() end)
                    if n:find("submit") or txt:find("submit") or n:find("redeem") or txt:find("redeem")
                        or n:find("claim") or txt:find("confirm") or n:find("enter") then
                        submitBtn = d; break
                    end
                end
            end
            if not submitBtn then
                for _, d in ipairs(codesFrame:GetDescendants()) do
                    if (d:IsA("TextButton") or d:IsA("ImageButton")) and not isOurGui(d) then
                        local n = d.Name:lower()
                        if not n:find("close") and not n:find("x") and not n:find("toggle") then
                            submitBtn = d; break
                        end
                    end
                end
            end
            if box then
                writeCodeToBox(box, code)
                task.wait(0.05)
                if submitBtn then clickButton(submitBtn) end
                fireBoxFocusLost(box)
                return
            end
        end
    end

    -- Fallback: click code/redeem panel open then find box
    local btns = findCodeButtons(pg)
    for _, b in ipairs(btns) do clickButton(b); task.wait(0.05) end
    task.wait(0.3)

    local box
    local deadline = tick() + 3
    while tick() < deadline do
        local allBoxes = findAllTextBoxes(pg)
        for _, d in ipairs(allBoxes) do
            if isVisibleChain(d) then
                local n  = d.Name:lower()
                local pn = (d.Parent and d.Parent.Name or ""):lower()
                if n:find("code") or pn:find("code") or n:find("redeem") or pn:find("redeem")
                    or n:find("input") or pn:find("input") or n:find("textbox") or n:find("enter") then
                    box = d; break
                end
            end
        end
        if not box then
            for _, d in ipairs(findAllTextBoxes(pg)) do
                if isVisibleChain(d) then box = d; break end
            end
        end
        if box then break end
        task.wait(0.1)
    end

    if not box then return end
    writeCodeToBox(box, code)
    task.wait(0.05)

    local redeemBtn
    local searchNames = {"submit","redeem","claim","confirm","enter","send","apply","ok","use","go"}
    local p = box.Parent
    for _ = 1, 8 do
        if not p then break end
        for _, d in ipairs(p:GetDescendants()) do
            if (d:IsA("TextButton") or d:IsA("ImageButton")) and not isOurGui(d) and d ~= box then
                local n = d.Name:lower()
                local txt = ""; pcall(function() txt = d.Text:lower() end)
                for _, sn in ipairs(searchNames) do
                    if (n:find(sn) or txt:find(sn)) and isVisibleChain(d) then
                        redeemBtn = d; break
                    end
                end
                if redeemBtn then break end
            end
        end
        if redeemBtn then break end
        p = p.Parent
    end

    if redeemBtn then clickButton(redeemBtn) end
    fireBoxFocusLost(box)
end

--------------------------------------------------------------------
-- Notification remote
--------------------------------------------------------------------

local function resolveNotifyRemote()
    local Net = RS:FindFirstChild("Packages") and RS.Packages:FindFirstChild("Net")
    if not Net then return nil end
    local getinfo = debug and (debug.getinfo or debug.info)
    if getgc and getinfo and getconnections then
        for _, d in ipairs(Net:GetDescendants()) do
            if d:IsA("RemoteEvent") then
                local ok, cs = pcall(getconnections, d.OnClientEvent)
                if ok then
                    for _, c in ipairs(cs) do
                        local f, fn = pcall(function() return c.Function end)
                        if f and type(fn) == "function" then
                            local i, info = pcall(getinfo, fn)
                            if i and tostring(info.short_src or info.source or ""):find("NotificationController", 1, true) then
                                return d
                            end
                        end
                    end
                end
            end
        end
    end
    return nil
end

local notifyRemote = resolveNotifyRemote()

--------------------------------------------------------------------
-- GUI
--------------------------------------------------------------------

local NAVY  = Color3.fromRGB(12, 16, 35)
local PANEL = Color3.fromRGB(20, 26, 45)
local BLUE  = Color3.fromRGB(0, 130, 255)
local WHITE = Color3.fromRGB(240, 240, 245)
local DIM   = Color3.fromRGB(150, 155, 175)
local GREEN = Color3.fromRGB(0, 180, 100)
local RED   = Color3.fromRGB(180, 50, 60)

if _G.__BrainrotRedeemerSg then pcall(function() _G.__BrainrotRedeemerSg:Destroy() end) end
local sg = Instance.new("ScreenGui")
sg.Name = "BrainrotRedeemerGui"
sg.ResetOnSpawn = false
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.DisplayOrder = 160
local ok = false
if gethui then ok = pcall(function() sg.Parent = gethui() end) end
if not ok then
    local rg = game:GetService("CoreGui"):FindFirstChild("RobloxGui")
    if rg then ok = pcall(function() sg.Parent = rg end) end
end
if not ok then ok = pcall(function() sg.Parent = game:GetService("CoreGui") end) end
if not ok then sg.Parent = lp:WaitForChild("PlayerGui") end
_G.__BrainrotRedeemerSg = sg

local card = Instance.new("Frame")
card.Size = UDim2.fromOffset(260, 170)
card.AnchorPoint = Vector2.new(1, 0)
card.Position = UDim2.new(1, -300, 0, 10)
card.BackgroundColor3 = NAVY
card.BackgroundTransparency = 0.14
card.BorderSizePixel = 0
card.Active = true
card.Parent = sg
Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)

local cardStroke = Instance.new("UIStroke")
cardStroke.Thickness = 1
cardStroke.Color = Color3.fromRGB(60, 80, 140)
cardStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
cardStroke.Parent = card

-- accent line
local accent = Instance.new("Frame")
accent.Size = UDim2.new(1, -18, 0, 2)
accent.Position = UDim2.new(0, 9, 0, 6)
accent.BackgroundColor3 = BLUE
accent.BorderSizePixel = 0
accent.Parent = card
Instance.new("UICorner", accent).CornerRadius = UDim.new(0, 2)

-- title
local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -22, 0, 16)
title.Position = UDim2.new(0, 11, 0, 11)
title.BackgroundTransparency = 1
title.Text = "●  CODE REDEEMER"
title.Font = Enum.Font.GothamBold
title.TextSize = 9
title.TextColor3 = BLUE
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = card

-- close button
local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.fromOffset(20, 16)
closeBtn.Position = UDim2.new(1, -28, 0, 11)
closeBtn.BackgroundColor3 = RED
closeBtn.Text = "×"
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 12
closeBtn.TextColor3 = WHITE
closeBtn.BorderSizePixel = 0
closeBtn.Parent = card
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 3)
closeBtn.Activated:Connect(function() sg:Destroy() end)

-- preview box (captured code)
local previewBox = Instance.new("TextBox")
previewBox.Size = UDim2.new(1, -22, 0, 22)
previewBox.Position = UDim2.new(0, 11, 0, 32)
previewBox.BackgroundColor3 = PANEL
previewBox.TextColor3 = WHITE
previewBox.PlaceholderText = "captured code..."
previewBox.PlaceholderColor3 = DIM
previewBox.Text = ""
previewBox.ClearTextOnFocus = false
previewBox.Font = Enum.Font.GothamBold
previewBox.TextSize = 11
previewBox.TextXAlignment = Enum.TextXAlignment.Left
previewBox.BorderSizePixel = 0
previewBox.Parent = card
Instance.new("UICorner", previewBox).CornerRadius = UDim.new(0, 4)
local previewPad = Instance.new("UIPadding")
previewPad.PaddingLeft = UDim.new(0, 6)
previewPad.Parent = previewBox

-- status label
local statusLbl = Instance.new("TextLabel")
statusLbl.Size = UDim2.new(1, -22, 0, 12)
statusLbl.Position = UDim2.new(0, 11, 0, 58)
statusLbl.BackgroundTransparency = 1
statusLbl.Text = "idle"
statusLbl.Font = Enum.Font.Gotham
statusLbl.TextSize = 9
statusLbl.TextColor3 = DIM
statusLbl.TextXAlignment = Enum.TextXAlignment.Left
statusLbl.Parent = card

-- row 1: SCAN + MODE
local scanBtn = Instance.new("TextButton")
scanBtn.Size = UDim2.fromOffset(100, 18)
scanBtn.Position = UDim2.new(0, 11, 0, 76)
scanBtn.BackgroundColor3 = PANEL
scanBtn.Text = "SCAN"
scanBtn.Font = Enum.Font.GothamBlack
scanBtn.TextSize = 9
scanBtn.TextColor3 = WHITE
scanBtn.BorderSizePixel = 0
scanBtn.Parent = card
Instance.new("UICorner", scanBtn).CornerRadius = UDim.new(0, 4)

local modeBtn = Instance.new("TextButton")
modeBtn.Size = UDim2.fromOffset(127, 18)
modeBtn.Position = UDim2.new(0, 115, 0, 76)
modeBtn.BackgroundColor3 = PANEL
modeBtn.Text = "MODE: 3 MSG" -- updated at runtime
modeBtn.Font = Enum.Font.GothamBlack
modeBtn.TextSize = 9
modeBtn.TextColor3 = DIM
modeBtn.BorderSizePixel = 0
modeBtn.Parent = card
Instance.new("UICorner", modeBtn).CornerRadius = UDim.new(0, 4)


-- row 2: delay label + box + clear
local delayLbl = Instance.new("TextLabel")
delayLbl.Size = UDim2.fromOffset(36, 18)
delayLbl.Position = UDim2.new(0, 11, 0, 100)
delayLbl.BackgroundTransparency = 1
delayLbl.Text = "Delay:"
delayLbl.Font = Enum.Font.GothamBold
delayLbl.TextSize = 9
delayLbl.TextColor3 = DIM
delayLbl.TextXAlignment = Enum.TextXAlignment.Left
delayLbl.Parent = card

local delayBox = Instance.new("TextBox")
delayBox.Size = UDim2.fromOffset(44, 18)
delayBox.Position = UDim2.new(0, 51, 0, 100)
delayBox.BackgroundColor3 = PANEL
delayBox.TextColor3 = WHITE
delayBox.Text = "0.5"
delayBox.Font = Enum.Font.GothamBold
delayBox.TextSize = 11
delayBox.TextXAlignment = Enum.TextXAlignment.Center
delayBox.ClearTextOnFocus = false
delayBox.BorderSizePixel = 0
delayBox.Parent = card
Instance.new("UICorner", delayBox).CornerRadius = UDim.new(0, 4)

local clearBtn = Instance.new("TextButton")
clearBtn.Size = UDim2.fromOffset(46, 18)
clearBtn.Position = UDim2.new(1, -57, 0, 100)
clearBtn.BackgroundColor3 = Color3.fromRGB(60, 20, 30)
clearBtn.Text = "CLEAR"
clearBtn.Font = Enum.Font.GothamBlack
clearBtn.TextSize = 9
clearBtn.TextColor3 = WHITE
clearBtn.BorderSizePixel = 0
clearBtn.Parent = card
Instance.new("UICorner", clearBtn).CornerRadius = UDim.new(0, 4)

-- hint
local hint = Instance.new("TextLabel")
hint.Size = UDim2.new(1, -22, 0, 12)
hint.Position = UDim2.new(0, 11, 1, -20)
hint.BackgroundTransparency = 1
hint.Text = notifyRemote and "listening for announcements" or "no notify remote found"
hint.Font = Enum.Font.Gotham
hint.TextSize = 8
hint.TextColor3 = notifyRemote and DIM or RED
hint.TextXAlignment = Enum.TextXAlignment.Left
hint.Parent = card

--------------------------------------------------------------------
-- Drag
--------------------------------------------------------------------

local dragEndConn, dragMoveConn
card.InputBegan:Connect(function(inp)
    if inp.UserInputType ~= Enum.UserInputType.MouseButton1
    and inp.UserInputType ~= Enum.UserInputType.Touch then return end
    local dragStart = Vector2.new(inp.Position.X, inp.Position.Y)
    local startPos  = card.Position
    if dragEndConn  then dragEndConn:Disconnect()  end
    if dragMoveConn then dragMoveConn:Disconnect() end
    dragMoveConn = UIS.InputChanged:Connect(function(inp2)
        if inp2.UserInputType ~= Enum.UserInputType.MouseMovement
        and inp2.UserInputType ~= Enum.UserInputType.Touch then return end
        local d = Vector2.new(inp2.Position.X, inp2.Position.Y) - dragStart
        card.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
                                   startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end)
    dragEndConn = inp.Changed:Connect(function()
        if inp.UserInputState == Enum.UserInputState.End then
            if dragMoveConn then dragMoveConn:Disconnect(); dragMoveConn = nil end
            dragEndConn:Disconnect(); dragEndConn = nil
        end
    end)
end)

--------------------------------------------------------------------
-- State
--------------------------------------------------------------------

local scanning    = false
local msgBuffer   = {}
local modes       = {"2 MSG", "3 MSG", "ANY"}
local modeIdx     = 2  -- default: 3 MSG
local triggered   = false

local function setStatus(txt, color)
    statusLbl.Text       = txt
    statusLbl.TextColor3 = color or DIM
end

local function updatePreview()
    if #msgBuffer == 0 then previewBox.Text = ""; return end
    previewBox.Text = table.concat(msgBuffer, "", 1, #msgBuffer)
end

local function redeem(combined)
    setStatus("redeeming: " .. combined, GREEN)
    typeAndSubmitCode(combined)
end

local function processBuffer()
    if not scanning then return end
    local m = modes[modeIdx]
    if m == "ANY" then
        if #msgBuffer == 2 then
            -- try 2-combo immediately, keep buffer for 3rd
            task.spawn(function() redeem(table.concat(msgBuffer, "", 1, 2)) end)
        elseif #msgBuffer >= 3 then
            -- try 3-combo, then reset
            redeem(table.concat(msgBuffer, "", 1, 3))
            msgBuffer = {}
            triggered = false
            updatePreview()
            if scanning then setStatus("waiting for trigger...", BLUE) end
        end
    else
        local count = m == "2 MSG" and 2 or 3
        if #msgBuffer >= count then
            local combined = table.concat(msgBuffer, "", 1, count)
            msgBuffer  = {}
            triggered  = false
            updatePreview()
            redeem(combined)
            if scanning then setStatus("waiting for trigger...", BLUE) end
        end
    end
end

local function isTrigger(msg)
    local low = msg:lower()
    return low:find("the code is") or low:find("code is") or low:find("code:")
end

local function onAnnouncement(txt)
    if not scanning or not txt or txt == "" then return end
    local msg = txt:match("^%s*(.-)%s*$")
    if not msg or #msg == 0 then return end

    if isTrigger(msg) then
        -- reset and start collecting the next N messages
        triggered  = true
        msgBuffer  = {}
        updatePreview()
        setStatus("triggered! waiting for msgs (" .. modes[modeIdx] .. ")...", BLUE)
        return
    end

    if not triggered then return end

    -- only accept non-empty, reasonably code-like segments (no long sentences)
    if #msg > 40 or msg:find("%s%s") then return end

    table.insert(msgBuffer, msg)
    updatePreview()
    setStatus("captured " .. #msgBuffer .. ": " .. msg, DIM)
    local m = modes[modeIdx]
    local threshold = m == "2 MSG" and 2 or (m == "3 MSG" and 3 or 2)
    if #msgBuffer >= threshold then task.spawn(processBuffer) end
end

-- SCAN toggle
scanBtn.Activated:Connect(function()
    scanning = not scanning
    if scanning then
        scanBtn.BackgroundColor3 = GREEN
        scanBtn.Text = "SCANNING ●"
        msgBuffer = {}
        updatePreview()
        setStatus("waiting for trigger...", BLUE)
    else
        scanBtn.BackgroundColor3 = PANEL
        scanBtn.Text = "SCAN"
        setStatus("idle", DIM)
    end
end)

-- MODE cycle
modeBtn.Text = "MODE: " .. modes[modeIdx]
modeBtn.Activated:Connect(function()
    modeIdx = (modeIdx % #modes) + 1
    modeBtn.Text = "MODE: " .. modes[modeIdx]
    updatePreview()
end)

-- CLEAR
clearBtn.Activated:Connect(function()
    msgBuffer = {}
    updatePreview()
    setStatus(scanning and "scanning..." or "idle", scanning and BLUE or DIM)
end)

-- delay box
delayBox.FocusLost:Connect(function()
    local v = tonumber(delayBox.Text)
    if v and v >= 0.05 then delay = v
    else delayBox.Text = tostring(delay) end
end)

-- hook remote
if notifyRemote then
    notifyRemote.OnClientEvent:Connect(function(txt)
        onAnnouncement(txt)
    end)
end

print("[Redeemer] loaded" .. (notifyRemote and " — remote hooked" or " — no remote"))
