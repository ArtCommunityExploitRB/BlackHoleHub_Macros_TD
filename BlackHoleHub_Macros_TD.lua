
        if ok then
            notify("Position", ("Стартовая позиция «%s» сохранена (%.0f, %.0f, %.0f)"):format(name, c[1], c[2], c[3]), 4)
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
        Recorder.pendClick[b] = a
        marker(Vector2.new(p.x, p.y), Color3.fromRGB(0, 255, 80))
        if a.Kind == "Upgrade" or a.Kind == "Sell" then
            task.delay(0.5, function()
                local m = getMoney()
                if m and a.Money then a.Cost = a.Money - m end -- минус = получили деньги
            end)
        end
    else
        local a = Recorder.pendClick[b]
        if a then
            a.Hold = r3(math.max(nowSec() - a.Time, 0.04))
            Recorder.pendClick[b] = nil
        end
    end
end

-- Юниты: любой новый юнит пишем (UnitAdded), а если он появился сразу после
-- моего клика по земле — этот клик помечается как Place (название, позиция, цена)
if IN_GAME then
    task.spawn(function()
        local troops = workspace:WaitForChild("Troops", 15)
        if not troops or not State.Alive then return end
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
                added.Pos = { r3(pv.X), r3(pv.Y), r3(pv.Z) }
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
    end)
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
        if Replay.startCF and not Replay.noMove then
            local p = hrp.Position
            local unsafe = p.Y < workspace.FallenPartsDestroyHeight + 30
                or (p - Replay.startCF.Position).Magnitude > 2000
            if unsafe then hrp.CFrame = Replay.startCF end
        end
    end
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if cam and hum then pcall(function() cam.CameraSubject = hum end) end
    Replay.startCF, Replay.moveCF = nil, nil
    pcall(function() local hm = char and char:FindFirstChildOfClass("Humanoid") if hm and hrp then hm:MoveTo(hrp.Position) end end)

    hideRecOverlay()
    restoreRayfield()
    if not silent then notify("Macros", "■ Остановлено", 2) end
    setStatus("Остановлено")
end

-- Куда кликнуть на ЭТОМ экране
local function resolveClick(a)
    -- тот же размер окна: повторяем точку записи
    if Replay.sameView and a.Rx and a.Ry then return toScreen(a.Rx, a.Ry) end

    local off = Vector2.new(0, cfg.clickOffsetY or 0)

    -- 1) кнопка интерфейса (Skip / Vote / Upgrade / Target / Slot ...)
    if a.Gui then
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
    if not cam then return nil end

    -- 2) юнит: ищем заново рядом с записанной позицией
    if a.UnitPos then
        local troops = workspace:FindFirstChild("Troops")
        if troops then
            local want = Vector3.new(a.UnitPos[1], a.UnitPos[2], a.UnitPos[3])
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
                local o = a.Off and Vector3.new(a.Off[1], a.Off[2], a.Off[3]) or Vector3.zero
                local v, on = cam:WorldToViewportPoint(best + o)
                if on and v.Z > 0 then return Vector2.new(v.X, v.Y) + off end
            end
        end
    end

    -- 3) точка в мире (постановка юнита и т.п.)
    if a.Pos then
        local v, on = cam:WorldToViewportPoint(Vector3.new(a.Pos[1], a.Pos[2], a.Pos[3]))
        if on and v.Z > 0 then return Vector2.new(v.X, v.Y) + off end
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
        if k == "Move" or k == "Camera" or k == "Position" then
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

-- Нажатие кнопки интерфейса событиями (без координат): Down / Up / Click / Activated
local function fireButton(obj)
    if not firesignal then return false end
    local fired = false
    for _, sig in ipairs({ "MouseButton1Down", "MouseButton1Up", "MouseButton1Click", "Activated" }) do
        local ok = pcall(function() firesignal(obj[sig]) end)
        fired = fired or ok
    end
    return fired
end

-- мгновенно поставить персонажа (один раз в начале и при сильном отставании)
local function snapTo(cf)
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    hrp.CFrame = cf
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
end

-- Персонаж ИДЁТ к записанной точке (Humanoid:MoveTo) — без телепорта каждый кадр.
-- Телепорт только если отстал сильно (> 14 studs).
local lastSnap = 0
local function followMove()
    local cf = Replay.moveCF
    if not cf or Replay.noMove then return end
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum or hum.Health <= 0 then return end
    local dist = (hrp.Position - cf.Position).Magnitude
    if dist > 14 then
        if os.clock() - lastSnap > 0.6 then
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
        if Replay.noMove or not a.CFrame then return end
        local cf = CFrame.new(unpack(a.CFrame))
        if cf.Position.Y < workspace.FallenPartsDestroyHeight + 30 then return end
        Replay.moveCF, Replay.moved = cf, true
        snapTo(cf) -- телепорт в записанную позицию ровно в её секунду по макросу
        print(("[BHL] Position «%s» на %.2f с → телепорт (%.0f, %.0f, %.0f)"):format(tostring(a.Name), a.Time or 0, cf.Position.X, cf.Position.Y, cf.Position.Z))
    elseif f == "Move" then
        if Replay.noMove or not a.CFrame then return end
        local cf = CFrame.new(unpack(a.CFrame))
        -- не отправляем в пустоту / под карту
        if cf.Position.Y < workspace.FallenPartsDestroyHeight + 30 then return end
        -- путь движения: персонаж идёт за ним (followMove). Телепортов отсюда нет —
        -- телепорты делают только Position-точки в свою секунду.
        Replay.moveCF = cf
    elseif f == "Camera" then
        local cam = workspace.CurrentCamera
        if cam and a.CFrame then
            if cam.CameraType ~= Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Scriptable end
            cam.CFrame = CFrame.new(unpack(a.CFrame))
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
    if Replay.playing then Replay.stop(true) end
    if Recorder.active or Recorder.armed then notify("Macros", "Идёт запись", 3) return end
    local macro = loadMacro(name)
    if not macro or type(macro.Actions) ~= "table" or #macro.Actions == 0 then
        notify("Macros", "Макрос пуст или в старом формате — запиши заново", 4) return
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

    local tl = buildTimeline(macro.Actions, remoteMode)
    if #tl == 0 then notify("Macros", "В макросе нет исполняемых действий", 3) return end

    -- движение отключаем, если макрос записан на другой карте (иначе персонаж окажется за картой / упадёт)
    local mdata = ReplicatedStorage:FindFirstChild("MatchData")
    local mapV = mdata and mdata:FindFirstChild("MapId")
    local curMap = mapV and mapV.Value
    Replay.noMove = (not IN_GAME) or (macro.Map ~= nil and curMap ~= nil and macro.Map ~= curMap)
    if Replay.noMove then
        notify("Macros", ("Движение отключено: карта макроса «%s», сейчас «%s»"):format(tostring(macro.Map), tostring(curMap)), 5)
    end
    local ch0 = LocalPlayer.Character
    local hrp0 = ch0 and ch0:FindFirstChild("HumanoidRootPart")
    Replay.startCF = hrp0 and hrp0.CFrame or nil

    Replay.moved, Replay.moveCF = false, nil
    hideRayfield()
    showOverlay("PLAY")
    Replay.playing = true
    Replay.token = Replay.token + 1
    local myToken = Replay.token
    local cam = workspace.CurrentCamera
    prevCamType = cam and cam.CameraType
    prevFov = cam and cam.FieldOfView
    notify("Macros", ("▶ «%s» — %d действий, %.0f сек (%s)"):format(name, #macro.Actions, tl[#tl].t, remoteMode and "Remote" or "клики"), 3)

    task.spawn(function()
        if not remoteMode then autoCalibrate() end
        if not Replay.playing or Replay.token ~= myToken or not State.Alive then return end

        -- стартовая позиция макроса: встаём туда сразу
        if macro.StartPosition and not Replay.noMove then
            local okc, cf = pcall(function() return CFrame.new(unpack(macro.StartPosition)) end)
            if okc and cf.Position.Y >= workspace.FallenPartsDestroyHeight + 30 then
                snapTo(cf)
                Replay.moveCF, Replay.moved = cf, true
            end
        end

        -- камера держится принудительно (игровой скрипт камеры не сможет её сдвинуть)
        pcall(function() RunService:UnbindFromRenderStep("BHL_Cam") end)
        Replay.camTarget = nil
        RunService:BindToRenderStep("BHL_Cam", Enum.RenderPriority.Camera.Value + 1, function()
            local t, c = Replay.camTarget, workspace.CurrentCamera
            if t and c and Replay.playing then
                c.CameraType = Enum.CameraType.Scriptable
                c.CFrame = t.cf
                if t.fov then c.FieldOfView = t.fov end
            end
        end)

        local i, lastStatus = 1, 0
        local startClock = os.clock()
        Replay.conn = RunService.Heartbeat:Connect(function()
            if not Replay.playing or Replay.token ~= myToken then return end
            local now = os.clock() - startClock
            followMove()
            local e = tl[i]
            while e and e.t <= now do
                local ok, err = pcall(runEntry, e)
                if not ok then warn("[BHL] action error:", err) end
                i = i + 1
                e = tl[i]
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
            Recorder.addPosition()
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
local function tryAutoPlay(reason)
    if not State.Alive or not IN_GAME or not pcfg.autoPlay then return end
    local name = pcfg.selectedMacro
    if not name or name == "" or name == NO_MACRO then return end
    if Recorder.active or Recorder.armed or Recorder.saving then return end
    if os.clock() - lastAutoStart < 15 then return end
    if Replay.playing then
        if reason ~= "new match" then return end
        Replay.stop(true) -- старый прогон ещё идёт, а матч уже новый
    end
    lastAutoStart = os.clock()
    print("[BHL] AutoPlay (" .. reason .. "): " .. name)
    Replay.start(name)
end

if IN_GAME then
    task.spawn(function()
        local t0 = os.clock()
        while State.Alive and os.clock() - t0 < 25 do
            local ch = LocalPlayer.Character
            if ch and ch:FindFirstChild("HumanoidRootPart") and ReplicatedStorage:FindFirstChild("MatchData") then break end
            task.wait(0.25)
        end
        local rest = 5 - (os.clock() - t0)
        if rest > 0 then task.wait(rest) end
        tryAutoPlay("load")

        local lastMD = ReplicatedStorage:FindFirstChild("MatchData")
        local lastWave = curWave()
        while State.Alive do
            task.wait(1)
            local md = ReplicatedStorage:FindFirstChild("MatchData")
            local w = curWave()
            if (md and md ~= lastMD) or (w == 1 and lastWave > 1) then
                task.wait(5)
                tryAutoPlay("new match")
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
    for _, c in ipairs(State.Conns) do pcall(function() c:Disconnect() end) end
    pcall(function() if Rayfield then Rayfield:Destroy() end end)
end

task.spawn(function()
    local urls = {
        "https://sirius.menu/rayfield",
        "https://raw.githubusercontent.com/SiriusSoftwareLtd/Rayfield/main/source.lua",
    }
    for _, url in ipairs(urls) do
        local ok, lib = pcall(function() return loadstring(game:HttpGet(url))() end)
        if ok and lib then Rayfield = lib break end
    end
    if not Rayfield or not State.Alive then
        warn("[BlackHoleHub_LTTD] Rayfield не загрузился (скрипт работает по F8 / F5)")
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
                        sc.Scale = pcMode() and 0.78 or 0.6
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
        Name = "BlackHoleHub_LTTD by ART1XL1S",
        LoadingTitle = "BlackHoleHub_LTTD",
        LoadingSubtitle = "by ART1XL1S",
        ConfigurationSaving = { Enabled = false },
        Discord = { Enabled = false },
        KeySystem = false,
        DisableRayfieldPrompts = true,
        DisableBuildWarnings = true,
    })
    if not State.Alive then return end

    local function optName(o)
        if type(o) == "table" then return o.Title or o.Name or o[1] end
        return o
    end

    local MacrosTab   = Window:CreateTab("Macros", "video")
    local SettingsTab = Window:CreateTab("Settings", "settings")

    ---------------------------------------------- Macros
    local newMacroName = ""
    local MacroDropdown
    local statusLabel

    setStatus = function(text)
        if statusLabel then pcall(function() statusLabel:Set(tostring(text)) end) end
    end

    local function refreshMacros(selectName)
        local list = listMacros()
        local values = #list > 0 and list or { NO_MACRO }
        if selectName then pcfg.selectedMacro = selectName end
        if not table.find(values, pcfg.selectedMacro) then
            pcfg.selectedMacro = (values[1] ~= NO_MACRO) and values[1] or ""
        end
        if MacroDropdown then
            pcall(function() MacroDropdown:Refresh(values) end)
            pcall(function() MacroDropdown:Set({ pcfg.selectedMacro ~= "" and pcfg.selectedMacro or NO_MACRO }) end)
        end
        saveAll()
    end

    MacrosTab:CreateInput({
        Name = "Macros Name", PlaceholderText = "Название макроса",
        RemoveTextAfterFocusLost = false,
        Callback = function(txt) newMacroName = txt end,
    })
    MacrosTab:CreateButton({
        Name = "Create",
        Callback = function()
            local n = createMacro(newMacroName)
            if n then refreshMacros(n) end
        end,
    })

    do
        local initial = listMacros()
        local values = #initial > 0 and initial or { NO_MACRO }
        if not table.find(values, pcfg.selectedMacro) then
            pcfg.selectedMacro = (values[1] ~= NO_MACRO) and values[1] or ""
        end
        MacroDropdown = MacrosTab:CreateDropdown({
            Name = "Select", Options = values,
            CurrentOption = { pcfg.selectedMacro ~= "" and pcfg.selectedMacro or NO_MACRO },
            MultipleOptions = false,
            Callback = function(o)
                o = optName(o)
                if o and o ~= NO_MACRO then pcfg.selectedMacro = o saveAll() end
            end,
        })
    end

    -- ПК: кнопки меню отключены (только F8 / F5), чтобы клик не включал запись. Телефон: кнопки.
    local function buttonsAllowed()
        if pcMode() then
            notify("Macros", "ПК: F8 — запись, F5 — запуск/стоп", 3)
            return false
        end
        return true
    end

    MacrosTab:CreateButton({
        Name = "Record",
        Callback = function()
            if not buttonsAllowed() then return end
            if Recorder.active or Recorder.armed then Recorder.stop(false) else task.spawn(Recorder.start) end
        end,
    })
    MacrosTab:CreateButton({
        Name = "Play",
        Callback = function()
            if not buttonsAllowed() then return end
            if Recorder.active or Recorder.armed then notify("Macros", "Идёт запись", 3) return end
            if Replay.playing then Replay.stop() else Replay.start(pcfg.selectedMacro) end
        end,
    })
    MacrosTab:CreateButton({
        Name = "Position (F6) — старт. позиция / точка",
        Callback = function() Recorder.addPosition() end,
    })
    MacrosTab:CreateDropdown({
        Name = "Click Mode (Roblox / Signal / Human / Remote)",
        Options = { "Roblox", "Signal", "Human", "Remote" }, CurrentOption = { cfg.clickMode },
        MultipleOptions = false,
        Callback = function(o)
            local m = optName(o)
            if m == "Signal" and not firesignal then
                cfg.clickMode = "Roblox"
                notify("Click", "Signal недоступен (нет firesignal) — Roblox", 4)
            elseif m == "Human" and not (HUMAN_OK and pcMode()) then
                cfg.clickMode = "Roblox"
                notify("Click", "Human недоступен (нужен ПК и mousemoveabs) — Roblox", 4)
            else
                cfg.clickMode = m
                if m == "Human" then notify("Click", "Human: Roblox в полноэкранном режиме (F11)", 4) end
                if m == "Signal" then notify("Click", "Signal: кнопки интерфейса нажимаются событиями, без координат", 4) end
                if m == "Remote" then notify("Click", "Remote: повтор вызовов сервера (макрос должен быть записан с Record Remotes)", 5) end
            end
            saveAll()
        end,
    })
    MacrosTab:CreateToggle({
        Name = "Auto Execute", CurrentValue = cfg.autoExecute,
        Callback = function(v)
            cfg.autoExecute = v
            saveAll()
            if v then task.delay(0.6, function() queueSelf(true) end) end
        end,
    })
    MacrosTab:CreateToggle({
        Name = "AutoPlay every match", CurrentValue = pcfg.autoPlay,
        Callback = function(v) pcfg.autoPlay = v saveAll() end,
    })
    statusLabel = MacrosTab:CreateLabel(pcMode() and "ПК: F8 запись | F5 запуск/стоп" or "Телефон: Record / Play")

    ---------------------------------------------- Settings
    SettingsTab:CreateToggle({
        Name = "Anti AFK", CurrentValue = cfg.antiAfk,
        Callback = function(v) cfg.antiAfk = v saveAll() end,
    })
    SettingsTab:CreateToggle({
        Name = "Record Remotes (вызовы сервера)", CurrentValue = cfg.recordRemote,
        Callback = function(v) cfg.recordRemote = v saveAll() end,
    })
    SettingsTab:CreateToggle({
        Name = "Click markers (точки кликов)", CurrentValue = cfg.showMarkers,
        Callback = function(v) cfg.showMarkers = v saveAll() end,
    })
    SettingsTab:CreateSlider({
        Name = "Калибровка Y кликов (px)", Range = { -60, 60 }, Increment = 1, Suffix = " px",
        CurrentValue = math.clamp(cfg.clickOffsetY or 0, -60, 60),
        Callback = function(v) cfg.clickOffsetY = math.floor(v) saveAll() end,
    })

    refreshMacros()
    if Replay.playing or Recorder.active then task.defer(hideRayfield) end
    notify("BlackHoleHub_LTTD", "by ART1XL1S — загружено", 2)
end)
