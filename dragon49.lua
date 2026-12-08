--// DRAGON - OUTFIT ONLY
--// เก็บเฉพาะระบบ UI ชุดแต่งตัวและฟังก์ชันที่เกี่ยวข้องจากไฟล์ต้นฉบับ

local Players = game:GetService("Players")
local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

local Window = WindUI:CreateWindow({
    Title = "DRAGON HUB",
    Icon = "",
    IconSize = 40,
    Folder = "MyTestHub",
    Size = UDim2.fromOffset(500, 400),
    Theme = "Dark",
    Transparent = true,
})

local OutfitTab = Window:Tab({ Title = "ชุดแต่งตัว", Icon = "shirt" })
pcall(function() Window:SelectTab(1) end)

    do
        local InsertService      = game:GetService("InsertService")
        local AssetService       = game:GetService("AssetService")
        local MarketplaceService = game:GetService("MarketplaceService")
        local idText = ""
        local busy = false

        local BODY_PROPS = {
            [17] = "Head", [79] = "Head", [27] = "Torso", [28] = "RightArm",
            [29] = "LeftArm", [30] = "LeftLeg", [31] = "RightLeg",
            [11] = "Shirt", [12] = "Pants", [2] = "GraphicTShirt", [18] = "Face",
        }
        local CLASSIC = { [11] = "Shirt", [12] = "Pants", [2] = "ShirtGraphic" }

        -- ปิดการแจ้งเตือนของแท็บชุดแต่งตัวทั้งหมด (ฟังก์ชันว่าง)
        local function outfitNotify(text)
        end

        local function getHumanoid()
            local char = Players.LocalPlayer.Character
            return char and char:FindFirstChildOfClass("Humanoid")
        end

        -- โหลดโมเดลจากไอดี: LoadAsset ก่อน ถ้าไม่ได้ใช้ GetObjects
        local function loadModel(id)
            local ok, model = pcall(function() return InsertService:LoadAsset(id) end)
            if ok and model then return model end
            local ok2, objs = pcall(function() return game:GetObjects("rbxassetid://" .. id) end)
            if ok2 and objs and objs[1] then
                local holder = Instance.new("Model")
                for _, o in ipairs(objs) do o.Parent = holder end
                return holder
            end
            return nil
        end

        -- ใส่ไอเท็ม 1 ชิ้น คืนค่า true หรือ false + เหตุผล
        local function wearAsset(id)
            local hum = getHumanoid()
            if not hum then return false, "ไม่พบตัวละคร" end

            local okInfo, info = pcall(function()
                return MarketplaceService:GetProductInfo(id, Enum.InfoType.Asset)
            end)
            local typeId = okInfo and info and info.AssetTypeId

            -- ส่วนร่างกาย / เสื้อ / กางเกง / หน้า
            local prop = typeId and BODY_PROPS[typeId]
            if prop then
                local okD, desc = pcall(function() return hum:GetAppliedDescription() end)
                if okD and desc then
                    desc[prop] = id
                    if pcall(function() hum:ApplyDescription(desc) end) then return true, nil, "body" end
                end
                local cls = CLASSIC[typeId]
                if cls then
                    local m = loadModel(id)
                    local item = m and m:FindFirstChildWhichIsA(cls, true)
                    local char = Players.LocalPlayer.Character
                    if item and char then
                        for _, old in ipairs(char:GetChildren()) do
                            if old:IsA(cls) then old:Destroy() end
                        end
                        item.Parent = char
                        pcall(function() m:Destroy() end)
                        return true, item
                    end
                    if m then pcall(function() m:Destroy() end) end
                end
                return false, "ประเภท " .. tostring(typeId) .. " เกมไม่ให้เปลี่ยน"
            end

            -- แอ็กเซสซอรี่ / เสื้อผ้าเลเยอร์
            local model = loadModel(id)
            local acc = model and model:FindFirstChildWhichIsA("Accessory", true)
            if acc then
                acc.Parent = nil
                local char = Players.LocalPlayer.Character
                local okAdd = pcall(function() hum:AddAccessory(acc) end)
                pcall(function() model:Destroy() end)
                if not okAdd then
                    pcall(function() acc.Parent = char end)
                end
                -- เช็กว่าติดตัวจริงไหม ถ้าไม่ติด (ไม่มี weld) ให้ติดเองด้วยมือ
                task.wait(0.15)
                local handle = acc:FindFirstChild("Handle")
                if not (char and acc:IsDescendantOf(char) and handle) then
                    return false, "ไอเท็มหลุดออกจากตัว (เกมลบทิ้ง)"
                end
                local welded = handle:FindFirstChildWhichIsA("Weld", true)
                    or handle:FindFirstChildWhichIsA("WeldConstraint", true)
                if not welded then
                    local att = handle:FindFirstChildOfClass("Attachment")
                    local target
                    if att then
                        for _, d in ipairs(char:GetDescendants()) do
                            if d:IsA("Attachment") and d.Name == att.Name and d.Parent ~= handle then
                                target = d
                                break
                            end
                        end
                    end
                    if att and target then
                        pcall(function()
                            handle.Anchored = false
                            local w = Instance.new("Weld")
                            w.Name = "AccessoryWeld"
                            w.Part0 = target.Parent
                            w.Part1 = handle
                            w.C0 = target.CFrame
                            w.C1 = att.CFrame
                            w.Parent = handle
                        end)
                    else
                        return false, "ไม่มีจุดติดบนตัว (อาจเป็นเสื้อผ้าเลเยอร์ที่ตัวละครนี้ไม่รองรับ)"
                    end
                end
                pcall(function() handle.Transparency = 0 end)
                return true, acc
            end
            if model then pcall(function() model:Destroy() end) end

            -- ลองเป็นบันเดิล
            local okB, details = pcall(function() return AssetService:GetBundleDetailsAsync(id) end)
            if okB and details then
                for _, item in ipairs(details.Items or {}) do
                    if item.Type == "UserOutfit" then
                        local okO, d = pcall(function()
                            return Players:GetHumanoidDescriptionFromOutfitId(item.Id)
                        end)
                        if okO and d and pcall(function() hum:ApplyDescription(d) end) then
                            return true, nil, "body"
                        end
                    end
                end
                return false, "ใส่บันเดิลไม่ได้"
            end
            return false, "ไม่พบไอดีนี้"
        end

        -- จำชุดที่ใส่สำเร็จไว้ เพื่อใส่ซ้ำเมื่อตาย/เกิดใหม่/ของหลุด
        local wornIds, wornObjs, wornKind = {}, {}, {}
        local keepOn = true

        local function remember(id, obj, kind)
            if not table.find(wornIds, id) then table.insert(wornIds, id) end
            wornObjs[id] = obj
            wornKind[id] = kind
        end

        local function wearAll(textOverride)
            if busy then return end
            local ids = {}
            local source = type(textOverride) == "string" and textOverride or idText
            for num in tostring(source):gmatch("%d+") do
                table.insert(ids, tonumber(num))
            end
            if #ids == 0 then
                outfitNotify("กรุณาใส่ไอดีก่อน")
                return
            end
            busy = true
            local okCount, fails = 0, {}
            local okRun, errRun = pcall(function()
                for _, id in ipairs(ids) do
                    local good, why, kind = wearAsset(id)
                    if good then
                        okCount += 1
                        remember(id, typeof(why) == "Instance" and why or nil, kind)
                    else
                        table.insert(fails, id .. " (" .. tostring(why) .. ")")
                    end
                    task.wait(0.2)
                end
            end)
            busy = false
            if not okRun then
                table.insert(fails, "error: " .. tostring(errRun))
            end
            if #fails == 0 then
                outfitNotify("ใส่แล้ว " .. okCount .. " ชิ้น")
            else
                outfitNotify("ใส่ได้ " .. okCount .. " ชิ้น ไม่ได้: " .. table.concat(fails, ", "))
            end
        end

        -- ใส่ชุดที่จำไว้กลับมา
        --   onlyMissing = false : ใส่ใหม่ทั้งหมด (ใช้ตอนเกิดใหม่)
        --   onlyMissing = true  : ใส่เฉพาะชิ้นที่หลุดออกจากตัว
        local restoring = false
        local function restoreWorn(onlyMissing)
            if restoring or busy or not keepOn or #wornIds == 0 then return nil end
            local char = Players.LocalPlayer.Character
            local hum = getHumanoid()
            if not char or not hum or hum.Health <= 0 then return nil end
            local okN, tryN = 0, 0
            restoring = true
            pcall(function()
            -- ส่วนร่างกาย/บันเดิลต้องมาก่อน ไม่งั้น ApplyDescription จะล้างแอ็กเซสซอรี่ที่เพิ่มไว้
            for pass = 1, 2 do
                for _, id in ipairs(wornIds) do
                    local isBody = wornKind[id] == "body"
                    if (pass == 1) == isBody then
                        local obj = wornObjs[id]
                        local missing = (not obj) or (not obj.Parent) or (not obj:IsDescendantOf(char))
                        if (not onlyMissing and true) or (onlyMissing and obj ~= nil and missing) then
                            tryN += 1
                            local good, ret = wearAsset(id)
                            if good then
                                okN += 1
                                wornObjs[id] = typeof(ret) == "Instance" and ret or nil
                            end
                            task.wait(0.15)
                        end
                    end
                end
            end
            end)
            restoring = false
            return okN, tryN
        end

        -- เกิดใหม่หลังตาย: รอเกมโหลดหน้าตาตัวละครเสร็จ แล้วใส่ชุดกลับให้ + เช็กซ้ำหลายรอบ
        Players.LocalPlayer.CharacterAdded:Connect(function(char)
            if not keepOn or #wornIds == 0 then return end
            task.spawn(function()
                local lp = Players.LocalPlayer
                char:WaitForChild("Humanoid", 10)
                char:WaitForChild("HumanoidRootPart", 10)
                local loaded = false
                local conn = lp.CharacterAppearanceLoaded:Connect(function() loaded = true end)
                local waited = 0
                while not loaded and waited < 3 do
                    task.wait(0.2)
                    waited += 0.2
                end
                conn:Disconnect()
                task.wait(0.3)
                if lp.Character ~= char then return end
                local okN, tryN = restoreWorn(false)
                if okN then
                    outfitNotify("ใส่ชุดกลับแล้ว " .. okN .. "/" .. tryN .. " ชิ้น")
                else
                    outfitNotify("ใส่ชุดกลับไม่ได้ (ระบบกำลังทำงานอยู่ หรือตัวละครยังไม่พร้อม)")
                end
                -- เผื่อเกมใส่ชุดทับ/ลบของทีหลัง ลองเช็กของที่หายอีก 3 รอบ
                for _, delay in ipairs({ 1.5, 2, 3 }) do
                    task.wait(delay)
                    if lp.Character ~= char then return end
                    restoreWorn(true)
                end
            end)
        end)

        -- ตัวเฝ้า: ถ้าของหลุดจากตัวระหว่างเล่น ใส่กลับให้ทุก 2 วินาที
        task.spawn(function()
            while true do
                task.wait(2)
                pcall(restoreWorn, true)
            end
        end)

        OutfitTab:Section({ Title = "ใส่ไอเท็มด้วยไอดี" })

        OutfitTab:Input({
            Title = "ไอดี",
            Desc = "ใส่ไอดีแล้วกด Enter ใส่ทันที (หลายไอดีคั่นด้วยเว้นวรรค)",
            Placeholder = "ID",
            Callback = function(text)
                text = tostring(text or "")
                if text == idText then return end   -- กันใส่ซ้ำเมื่อข้อความไม่เปลี่ยน
                idText = text
                if idText:find("%d") then
                    task.spawn(wearAll)
                end
            end,
        })

        OutfitTab:Button({
            Title = "ใส่เลย",
            Desc = "ใส่ไอดีที่กรอกไว้อีกครั้ง",
            Callback = function()
                task.spawn(wearAll)
            end,
        })

        OutfitTab:Section({ Title = "กันชุดหาย" })

        OutfitTab:Toggle({
            Title = "ใส่ชุดซ้ำอัตโนมัติ",
            Desc = "ตายหรือเกิดใหม่แล้วใส่ชุดกลับให้ และใส่ใหม่ถ้าของหลุดจากตัว",
            Default = true,
            Callback = function(state)
                keepOn = state
            end,
        })

        OutfitTab:Button({
            Title = "ล้างชุดที่จำไว้",
            Desc = "ลืมชุดที่ใส่ไว้ จะไม่ใส่ซ้ำให้อีก (ของที่ติดตัวอยู่ไม่ถูกถอด)",
            Callback = function()
                wornIds, wornObjs, wornKind = {}, {}, {}
                outfitNotify("ล้างชุดที่จำไว้แล้ว")
            end,
        })

        --------------------------------------------------
        -- ระบบบันทึกชุด: ตั้งชื่อ + เก็บไอดีไว้ในไฟล์ DRAGON_outfits.json
        --------------------------------------------------
        local HttpService = game:GetService("HttpService")
        local SAVE_FILE = "DRAGON_outfits.json"
        local savedOutfits = {}     -- [ชื่อ] = "ไอดี ไอดี ไอดี"
        local nameText = ""
        local selectedName = nil

        pcall(function()
            if isfile and isfile(SAVE_FILE) then
                local data = HttpService:JSONDecode(readfile(SAVE_FILE))
                if type(data) == "table" then savedOutfits = data end
            end
        end)

        local function persistOutfits()
            local ok = pcall(function()
                writefile(SAVE_FILE, HttpService:JSONEncode(savedOutfits))
            end)
            return ok
        end

        local function outfitNames()
            local names = {}
            for name in pairs(savedOutfits) do table.insert(names, name) end
            table.sort(names)
            return names
        end

        local EMPTY_LABEL = "(ยังไม่มีชุดที่บันทึก)"
        local function dropdownValues()
            local names = outfitNames()
            if #names == 0 then names = { EMPTY_LABEL } end
            return names
        end

        OutfitTab:Section({ Title = "บันทึกชุด" })

        OutfitTab:Input({
            Title = "ชื่อชุด",
            Desc = "ตั้งชื่อให้ชุดที่จะบันทึก (ชื่อซ้ำจะทับของเดิม)",
            Placeholder = "เช่น เจ้าหญิงไดโน",
            Callback = function(text)
                nameText = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
            end,
        })

        local savedDropdown

        local function refreshDropdown(selectName)
            local values = dropdownValues()
            selectedName = selectName or values[1]
            if selectedName == EMPTY_LABEL then selectedName = nil end
            pcall(function() savedDropdown:Refresh(values) end)
            pcall(function() savedDropdown:Select(selectedName or values[1]) end)
        end

        OutfitTab:Button({
            Title = "บันทึกชุด",
            Desc = "เก็บไอดีที่กรอกไว้ในช่อง \"ไอดี\" ด้านบน ไว้ใต้ชื่อนี้",
            Callback = function()
                local ids = {}
                for num in tostring(idText):gmatch("%d+") do table.insert(ids, num) end
                if #ids == 0 then
                    outfitNotify("ยังไม่มีไอดีให้บันทึก ใส่ไอดีในช่อง ไอดี ก่อน")
                    return
                end
                local name = nameText
                if name == "" then
                    local n = #outfitNames() + 1
                    name = "ชุด " .. n
                    while savedOutfits[name] do n += 1; name = "ชุด " .. n end
                end
                local existed = savedOutfits[name] ~= nil
                savedOutfits[name] = table.concat(ids, " ")
                local okSave = persistOutfits()
                refreshDropdown(name)
                outfitNotify((existed and "อัปเดตชุด " or "บันทึกชุด ") .. name
                    .. " (" .. #ids .. " ไอดี)"
                    .. (okSave and "" or " | เก็บในไฟล์ไม่ได้ จะหายเมื่อปิดสคริปต์"))
            end,
        })

        OutfitTab:Section({ Title = "ชุดที่บันทึกไว้" })

        local initial = dropdownValues()
        selectedName = (initial[1] ~= EMPTY_LABEL) and initial[1] or nil
        savedDropdown = OutfitTab:Dropdown({
            Title = "เลือกชุด",
            Desc = "เลือกชุดที่เคยบันทึกไว้",
            Values = initial,
            Value = initial[1],
            Callback = function(option)
                if type(option) == "table" then option = option.Title or option[1] end
                if option == EMPTY_LABEL then option = nil end
                selectedName = option
            end,
        })

        OutfitTab:Button({
            Title = "ใส่ชุดที่เลือก",
            Desc = "ใส่ไอดีทั้งหมดของชุดที่เลือกไว้",
            Callback = function()
                local ids = selectedName and savedOutfits[selectedName]
                if not ids then
                    outfitNotify("ยังไม่ได้เลือกชุด")
                    return
                end
                task.spawn(wearAll, ids)
            end,
        })

        OutfitTab:Button({
            Title = "ลบชุดที่เลือก",
            Desc = "ลบชุดที่เลือกออกจากรายการที่บันทึกไว้",
            Callback = function()
                if not (selectedName and savedOutfits[selectedName]) then
                    outfitNotify("ยังไม่ได้เลือกชุด")
                    return
                end
                local gone = selectedName
                savedOutfits[gone] = nil
                persistOutfits()
                refreshDropdown(nil)
                outfitNotify("ลบชุด " .. gone .. " แล้ว")
            end,
        })

        --------------------------------------------------
        -- ขากุดแบบปลายเรียวสีดำ (ตกแต่งเฉพาะฝั่งขวาของตัวละครของตัวละคร)
        --------------------------------------------------
        local stumpEnabled = false
        local stumpPart = nil
        local hiddenLegParts = {}

        local function clearStump(char)
            if stumpPart then
                pcall(function() stumpPart:Destroy() end)
                stumpPart = nil
            end
            for part, oldValue in pairs(hiddenLegParts) do
                if part and part.Parent then
                    pcall(function() part.LocalTransparencyModifier = oldValue end)
                end
            end
            table.clear(hiddenLegParts)
        end

        local function applyStump(char)
            if not stumpEnabled or not char then return end
            clearStump(char)

            local upper = char:FindFirstChild("RightUpperLeg")
            local lower = char:FindFirstChild("RightLowerLeg")
            local foot = char:FindFirstChild("RightFoot")
            local r6Leg = char:FindFirstChild("Right Leg")
            local torso = char:FindFirstChild("LowerTorso") or char:FindFirstChild("Torso")

            local anchorPart = upper or torso
            if not anchorPart then return end

            -- ซ่อนเฉพาะส่วนขาขวาด้านล่าง เพื่อให้ดูเหมือนขากุด
            local function hidePart(part)
                if part and part:IsA("BasePart") then
                    hiddenLegParts[part] = part.LocalTransparencyModifier
                    part.LocalTransparencyModifier = 1
                end
            end

            if upper then
                hidePart(lower)
                hidePart(foot)
            else
                hidePart(r6Leg)
            end

            local stump = Instance.new("Part")
            stump.Name = "DragonLegStump"
            -- ทำให้ปลายกุดยาวและเรียวกว่าเดิม ไม่เป็นกรวยตันสั้น ๆ
            stump.Size = Vector3.new(0.20, 1.05, 0.20)
            stump.Color = Color3.fromRGB(8, 8, 8)
            stump.Material = Enum.Material.SmoothPlastic
            stump.CanCollide = false
            stump.CanTouch = false
            stump.CanQuery = false
            stump.Massless = true
            stump.Anchored = false

            local mesh = Instance.new("SpecialMesh")
            mesh.MeshType = Enum.MeshType.Cone
            mesh.Scale = Vector3.new(0.82, 1.35, 0.82)
            mesh.Parent = stump

            -- วางใต้ต้นขาขวาและเอียงปลายออกด้านข้างตามภาพอ้างอิง
            local yOffset = upper and (-upper.Size.Y / 2 - 0.30)
                or (-anchorPart.Size.Y / 2 - 0.55)
            stump.CFrame = anchorPart.CFrame
                * CFrame.new(0.06, yOffset, 0)
                * CFrame.Angles(math.rad(180), 0, math.rad(22))
            stump.Parent = char

            local weld = Instance.new("WeldConstraint")
            weld.Part0 = anchorPart
            weld.Part1 = stump
            weld.Parent = stump
            stumpPart = stump
        end

        OutfitTab:Section({ Title = "ปรับแต่งร่างกาย" })

        OutfitTab:Toggle({
            Title = "ขากุดสีดำ",
            Desc = "ทำขาขวาให้สั้นเป็นปลายเรียวสีดำตามภาพ",
            Default = false,
            Callback = function(state)
                stumpEnabled = state
                local char = Players.LocalPlayer.Character
                if state then
                    task.defer(function()
                        if char then applyStump(char) end
                    end)
                elseif char then
                    clearStump(char)
                end
            end,
        })

        Players.LocalPlayer.CharacterAdded:Connect(function(char)
            task.wait(1)
            if stumpEnabled then
                applyStump(char)
            end
        end)
    end

