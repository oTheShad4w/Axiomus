-- ============================================================
-- AXIOMUS · Arcane Odyssey — consolidated feature backend (WIP)
-- One-shot install: injects every working AO feature into getgenv().
-- Wire a hub UI (toggles/sliders/buttons) to the getgenv flags below.
-- place 12604352060 · universe 1180269832 (AO is universe-routed)
-- ============================================================
local Players       = game:GetService("Players")
local RunService    = game:GetService("RunService")
local UIS           = game:GetService("UserInputService")
local LP            = Players.LocalPlayer
local cam           = workspace.CurrentCamera
local g             = getgenv()

-- ---------- flags (UI toggles/sliders write these live) ----------
g.AxiomAO_ESP_on        = (g.AxiomAO_ESP_on==nil)      and true  or g.AxiomAO_ESP_on
g.AxiomAO_ESP_players   = (g.AxiomAO_ESP_players==nil) and true  or g.AxiomAO_ESP_players
g.AxiomAO_ESP_enemies   = (g.AxiomAO_ESP_enemies==nil) and true  or g.AxiomAO_ESP_enemies
g.AxiomAO_MAXD          = g.AxiomAO_MAXD          or 4000     -- ESP range (studs)
g.AxiomAO_ESP_maxTargets= g.AxiomAO_ESP_maxTargets or 45      -- FPS guard: render nearest N only
g.AxiomAO_Chest_on      = (g.AxiomAO_Chest_on==nil)    and true  or g.AxiomAO_Chest_on
g.AxiomAO_Chest_maxd    = g.AxiomAO_Chest_maxd    or 9000
g.AxiomAO_nofall        = (g.AxiomAO_nofall==nil)      and true  or g.AxiomAO_nofall
g.AxiomAO_nostam        = (g.AxiomAO_nostam==nil)      and true  or g.AxiomAO_nostam
g.AxiomAO_FlySpeed      = g.AxiomAO_FlySpeed      or 340      -- noclip tween studs/sec
g.AxiomAO_AC_maxd       = g.AxiomAO_AC_maxd       or 100000   -- auto-collect reach
g.AxiomAO_antiafk       = (g.AxiomAO_antiafk==nil)     and true  or g.AxiomAO_antiafk
g.AxiomAO_LootCount     = g.AxiomAO_LootCount     or 0
g.AxiomAO_AC_visited    = g.AxiomAO_AC_visited    or {}
g.AxiomAO_godmode       = (g.AxiomAO_godmode==nil)     and false or g.AxiomAO_godmode
g.AxiomAO_dmgMult       = g.AxiomAO_dmgMult       or 1        -- damage multiplier (repeat-fire); 1 = off
g.AxiomAO_boat_speed    = (g.AxiomAO_boat_speed==nil)  and false or g.AxiomAO_boat_speed
g.AxiomAO_boat_speedMul = g.AxiomAO_boat_speedMul or 2
g.AxiomAO_boat_turn     = (g.AxiomAO_boat_turn==nil)   and false or g.AxiomAO_boat_turn
g.AxiomAO_boat_turnMul  = g.AxiomAO_boat_turnMul  or 3
g.AxiomAO_boatkill      = (g.AxiomAO_boatkill==nil)    and false or g.AxiomAO_boatkill
g.AxiomAO_boatkillMult  = g.AxiomAO_boatkillMult  or 15       -- boat-damage repeat count

-- ============================================================
-- 1) COMBAT HOOK — No Fall · No Stamina · God Mode · Damage Mult · Boat Kill
-- AO reports combat from the client. Each Deal* remote puts attacker and
-- victim at DIFFERENT arg slots (melee/weapon: attacker #2 victim #3;
-- magic: attacker #1 victim #2), so the map is per-remote — a fixed slot
-- would multiply INCOMING magic onto you. Boat remotes need only the
-- attacker slot (the target is a boat, never you). Slots verified in
-- RS.Modules.AttackClient.
--   nofall/nostam : drop FallDamage / StaminaCost
--   godmode       : drop incoming Deal* (you are the victim)
--   dmgMult       : re-send outgoing Deal* (you are the attacker) N times
--   boatkill      : re-send outgoing boat damage N times
-- ============================================================
do
  local Combat = game:GetService("ReplicatedStorage").RS.Remotes.Combat
  local FallDamage  = Combat:FindFirstChild("FallDamage")
  local StaminaCost = Combat:FindFirstChild("StaminaCost")
  local PDMG = {   -- {attackerSlot, victimSlot}
    DealStrengthDamage={2,3}, DealWeaponDamage={2,3}, DealSWDamage={2,3}, DealAttackDamage={1,2},
  }
  local BDMG = { DealDamageBoat2=2, DealDamageBoatSW=2, DealDamageBoat=1 }  -- attackerSlot
  if not g.AxiomAO_hook_installed then
    g.AxiomAO_hook_installed = true
    local mt  = getrawmetatable(game)
    local old = mt.__namecall
    g.AxiomAO_hook_old = old
    local refiring = false
    local function repeatFire(self, args, times)
      refiring = true
      for _=2, times do
        pcall(function() self:FireServer(table.unpack(args,1,args.n)) end)
      end
      refiring = false
    end
    setreadonly(mt, false)
    mt.__namecall = newcclosure(function(self, ...)
      if not refiring and getnamecallmethod()=="FireServer" and typeof(self)=="Instance" then
        if (self==FallDamage and g.AxiomAO_nofall) or (self==StaminaCost and g.AxiomAO_nostam) then
          return
        end
        local char = LP.Character
        if char then
          local p = PDMG[self.Name]
          if p then
            local args = table.pack(...)
            local attacker, victim = args[p[1]], args[p[2]]
            if g.AxiomAO_godmode and victim==char and attacker~=char then
              return
            end
            local m = g.AxiomAO_dmgMult
            if type(m)=="number" and m>1 and attacker==char and victim~=char then
              repeatFire(self, args, math.floor(m))
            end
          else
            local slot = BDMG[self.Name]
            if slot then
              local m = 1
              if g.AxiomAO_boatkill then m = g.AxiomAO_boatkillMult or 15 end
              if type(g.AxiomAO_dmgMult)=="number" and g.AxiomAO_dmgMult>m then m = g.AxiomAO_dmgMult end
              if m>1 then
                local args = table.pack(...)
                if args[slot]==char then repeatFire(self, args, math.floor(m)) end
              end
            end
          end
        end
      end
      return old(self, ...)
    end)
    setreadonly(mt, true)
  end
  function g.AxiomAO_setDmgMult(n)
    n = tonumber(n); if not n then return g.AxiomAO_dmgMult end
    g.AxiomAO_dmgMult = math.clamp(math.floor(n+0.5), 1, 100); return g.AxiomAO_dmgMult
  end
  if not g.AxiomAO_stam_loop then
    g.AxiomAO_stam_loop = true
    task.spawn(function()
      while g.AxiomAO_stam_loop do
        if g.AxiomAO_nostam then
          pcall(function()
            local bin = LP:FindFirstChild("bin")
            if bin and bin:FindFirstChild("Stamina") and bin:FindFirstChild("MaxStamina") then
              bin.Stamina.Value = bin.MaxStamina.Value
            end
          end)
        end
        RunService.Heartbeat:Wait()
      end
    end)
  end
end

-- ============================================================
-- 2) ESP — corner-box players (cyan) + enemies (orange), capped
-- ============================================================
do
  local COL_PLR = Color3.fromRGB(0,200,255)
  local COL_ENE = Color3.fromRGB(255,140,0)
  g.AxiomAO_ESP2_gen = (g.AxiomAO_ESP2_gen or 0) + 1
  local myGen = g.AxiomAO_ESP2_gen
  local pool = {}
  local function newObj(cls,props) local o=Drawing.new(cls) for k,v in pairs(props) do o[k]=v end return o end
  local function makeSet(col)
    local s={lines={},col=col}
    for i=1,8 do s.lines[i]=newObj("Line",{Thickness=1,Color=col,Visible=false,Transparency=1}) end
    s.name=newObj("Text",{Size=13,Center=true,Outline=true,Color=col,Visible=false})
    s.dist=newObj("Text",{Size=12,Center=true,Outline=true,Color=Color3.new(1,1,1),Visible=false})
    s.hpbg=newObj("Square",{Thickness=1,Filled=true,Color=Color3.new(0,0,0),Visible=false})
    s.hp=newObj("Square",{Thickness=1,Filled=true,Color=Color3.fromRGB(0,255,0),Visible=false})
    return s
  end
  local function hideSet(s) for _,l in ipairs(s.lines) do l.Visible=false end s.name.Visible=false s.dist.Visible=false s.hpbg.Visible=false s.hp.Visible=false end
  local function destroySet(s) for _,l in ipairs(s.lines) do l:Remove() end s.name:Remove() s.dist:Remove() s.hpbg:Remove() s.hp:Remove() end
  local function clearAll() for t,s in pairs(pool) do destroySet(s) pool[t]=nil end end
  g.AxiomAO_ESP_clearAll = clearAll
  function g.AxiomAO_ESP_stop() g.AxiomAO_ESP_on=false task.wait(0.1) clearAll() end
  local function corners(s,x,y,w,h)
    local L=math.clamp(math.min(w,h)*0.28,4,16)
    local pts={{x,y,x+L,y},{x,y,x,y+L},{x+w,y,x+w-L,y},{x+w,y,x+w,y+L},{x,y+h,x+L,y+h},{x,y+h,x,y+h-L},{x+w,y+h,x+w-L,y+h},{x+w,y+h,x+w,y+h-L}}
    for i=1,8 do local l=s.lines[i] local p=pts[i] l.From=Vector2.new(p[1],p[2]) l.To=Vector2.new(p[3],p[4]) l.Visible=true end
  end
  local function getTargets()
    local list={}
    if g.AxiomAO_ESP_players then
      for _,pl in ipairs(Players:GetPlayers()) do
        if pl~=LP and pl.Character then
          local hrp=pl.Character:FindFirstChild("HumanoidRootPart")
          local hum=pl.Character:FindFirstChildOfClass("Humanoid")
          if hrp and hum and hum.Health>0 then list[#list+1]={root=hrp,hum=hum,name=pl.Name,col=COL_PLR} end
        end
      end
    end
    if g.AxiomAO_ESP_enemies then
      local ef=workspace:FindFirstChild("Enemies")
      if ef then
        for _,e in ipairs(ef:GetChildren()) do
          local hrp=e:FindFirstChild("HumanoidRootPart") or e:FindFirstChild("Torso") or e.PrimaryPart
          local att=e:FindFirstChild("Attributes")
          local hp,maxhp
          if att then local h=att:FindFirstChild("Health") local m=att:FindFirstChild("MaxHealth") hp=h and h.Value maxhp=m and m.Value end
          local hum=e:FindFirstChildOfClass("Humanoid")
          if hrp and ((hp and hp>0) or (hum and hum.Health>0)) then list[#list+1]={root=hrp,hum=hum,hp=hp,maxhp=maxhp,name=e.Name,col=COL_ENE} end
        end
      end
    end
    return list
  end
  RunService:BindToRenderStep("AxiomAO_ESP2",2000,function()
    if g.AxiomAO_ESP2_gen~=myGen then return end
    if not g.AxiomAO_ESP_on then for _,s in pairs(pool) do hideSet(s) end return end
    local char=LP.Character local myRoot=char and char:FindFirstChild("HumanoidRootPart")
    local origin=myRoot and myRoot.Position or cam.CFrame.Position
    local targets=getTargets()
    for _,t in ipairs(targets) do t.d=(t.root.Position-origin).Magnitude end
    table.sort(targets,function(a,b) return a.d<b.d end)
    local seen={} local shown=0
    for _,t in ipairs(targets) do
      if shown>=g.AxiomAO_ESP_maxTargets then break end
      if t.d<=g.AxiomAO_MAXD then
        local top,ov=cam:WorldToViewportPoint(t.root.Position+Vector3.new(0,3.2,0))
        local bot=cam:WorldToViewportPoint(t.root.Position-Vector3.new(0,3.2,0))
        if ov then
          shown=shown+1
          local s=pool[t.root] if not s then s=makeSet(t.col) pool[t.root]=s end
          seen[t.root]=true
          local h=math.abs(top.Y-bot.Y) local w=h*0.62
          local x=top.X-w/2 local y=math.min(top.Y,bot.Y)
          for _,l in ipairs(s.lines) do l.Color=t.col end
          corners(s,x,y,w,h)
          s.name.Color=t.col s.name.Text=t.name s.name.Position=Vector2.new(top.X,y-16) s.name.Visible=true
          s.dist.Text=math.floor(t.d).."m" s.dist.Position=Vector2.new(top.X,y+h+2) s.dist.Visible=true
          local frac
          if t.hp and t.maxhp and t.maxhp>0 then frac=math.clamp(t.hp/t.maxhp,0,1)
          elseif t.hum and t.hum.MaxHealth>0 then frac=math.clamp(t.hum.Health/t.hum.MaxHealth,0,1) end
          if frac then
            local bx=x-5
            s.hpbg.Size=Vector2.new(3,h) s.hpbg.Position=Vector2.new(bx,y) s.hpbg.Visible=true
            s.hp.Size=Vector2.new(3,h*frac) s.hp.Position=Vector2.new(bx,y+h*(1-frac))
            s.hp.Color=Color3.fromRGB(math.floor(255*(1-frac)),math.floor(255*frac),0) s.hp.Visible=true
          else s.hpbg.Visible=false s.hp.Visible=false end
        end
      end
    end
    for t,s in pairs(pool) do if not seen[t] then hideSet(s) if not t.Parent then destroySet(s) pool[t]=nil end end end
  end)
end

-- ============================================================
-- 3) CHEST ESP — gold highlight, per-island .Chests/.TempChests (cheap)
-- ============================================================
do
  g.AxiomAO_Chest_gen=(g.AxiomAO_Chest_gen or 0)+1
  local myGen=g.AxiomAO_Chest_gen
  if g.AxiomAO_Loot_hls then for _,h in pairs(g.AxiomAO_Loot_hls) do pcall(function() h:Destroy() end) end end
  local old=cam:FindFirstChild("AxiomAO_LootTags") if old then old:Destroy() end
  local HLS={} g.AxiomAO_Loot_hls=HLS
  local folder=Instance.new("Folder") folder.Name="AxiomAO_LootTags" folder.Parent=cam
  local COL=Color3.fromRGB(255,200,0)
  local function hlFor(inst)
    if HLS[inst] and HLS[inst].Parent then return end
    local h=Instance.new("Highlight")
    h.FillColor=COL h.FillTransparency=0.5 h.OutlineColor=COL h.OutlineTransparency=0
    h.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop h.Adornee=inst h.Parent=folder
    HLS[inst]=h
  end
  task.spawn(function()
    while g.AxiomAO_Chest_gen==myGen do
      local map=workspace:FindFirstChild("Map")
      local hrp=LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
      local found={}
      if map and g.AxiomAO_Chest_on then
        for _,island in ipairs(map:GetChildren()) do
          for _,fn in ipairs({"Chests","TempChests"}) do
            local cf=island:FindFirstChild(fn)
            if cf then
              for _,chest in ipairs(cf:GetChildren()) do
                if chest:IsA("Model") or chest:IsA("BasePart") then
                  local keep=true
                  if hrp and g.AxiomAO_Chest_maxd>0 then
                    local ok,p=pcall(function() return chest:GetPivot().Position end)
                    if ok and (p-hrp.Position).Magnitude>g.AxiomAO_Chest_maxd then keep=false end
                  end
                  if keep then found[chest]=true hlFor(chest) end
                end
              end
            end
          end
        end
      end
      for inst,h in pairs(HLS) do if not inst.Parent or not found[inst] then h:Destroy() HLS[inst]=nil end end
      task.wait(g.AxiomAO_Chest_on and 4 or 1)
    end
    for inst,h in pairs(HLS) do pcall(function() h:Destroy() end) end
    pcall(function() folder:Destroy() end)
  end)
end

-- ============================================================
-- 4) MOVEMENT — noclip tween fly + fly-to-nearest-chest + TP to quest
-- ============================================================
do
  local function parts(char) local t={} for _,p in ipairs(char:GetDescendants()) do if p:IsA("BasePart") then t[#t+1]=p end end return t end
  g.AxiomAO_Flying = g.AxiomAO_Flying or false
  function g.AxiomAO_StopFly() g.AxiomAO_Flying=false end
  function g.AxiomAO_FlyTo(targetPos, offset)
    local char=LP.Character
    local hrp=char and char:FindFirstChild("HumanoidRootPart")
    local hum=char and char:FindFirstChild("Humanoid")
    if not hrp then return "no char" end
    if g.AxiomAO_Flying then return "already flying" end
    g.AxiomAO_Flying=true
    local goal=targetPos+(offset or Vector3.new(0,6,0))
    local noclip; noclip=RunService.Stepped:Connect(function()
      if not g.AxiomAO_Flying then return end
      local c=LP.Character if not c then return end
      for _,p in ipairs(parts(c)) do p.CanCollide=false end
    end)
    if hum then pcall(function() hum.PlatformStand=true end) end
    local dur=math.max(0.1,(goal-hrp.Position).Magnitude/g.AxiomAO_FlySpeed)
    local t0=tick() local startP=hrp.Position
    while g.AxiomAO_Flying do
      local a=(tick()-t0)/dur
      if a>=1 then break end
      local cur=startP:Lerp(goal,a)
      hrp.CFrame=CFrame.new(cur)*(hrp.CFrame-hrp.CFrame.Position)
      hrp.AssemblyLinearVelocity=Vector3.new(0,0,0)
      RunService.Stepped:Wait()
    end
    if g.AxiomAO_Flying then hrp.CFrame=CFrame.new(goal)*(hrp.CFrame-hrp.CFrame.Position) end
    if hum then pcall(function() hum.PlatformStand=false end) end
    noclip:Disconnect()
    task.wait(0.1)
    local c=LP.Character if c then for _,p in ipairs(parts(c)) do pcall(function() p.CanCollide=true end) end end
    g.AxiomAO_Flying=false
    return "arrived"
  end
  function g.AxiomAO_FlyToNearestChest()
    local char=LP.Character local hrp=char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return "no char" end
    local best,bd
    for inst,_ in pairs(g.AxiomAO_Loot_hls or {}) do
      if inst.Parent then local ok,p=pcall(function() return inst:GetPivot().Position end)
        if ok then local d=(p-hrp.Position).Magnitude if not bd or d<bd then bd=d best=inst end end end
    end
    if not best then return "no chest" end
    return g.AxiomAO_FlyTo(best:GetPivot().Position)
  end
  -- segmented teleport to the active story-quest marker (StoryMarker1 in CurrentCamera)
  function g.AxiomAO_TPQuest()
    local char=LP.Character local hrp=char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return "no char" end
    if g.AxiomAO_Flying then return "busy" end
    for i=1,50 do
      local m=cam:FindFirstChild("StoryMarker1")
      if not m then return "no active quest marker" end
      local d=m.Position-hrp.Position
      if d.Magnitude<=60 then break end
      local step=math.min(150,d.Magnitude)
      hrp.CFrame=CFrame.new(hrp.Position+d.Unit*step+Vector3.new(0,6,0))
      task.wait(0.32)
    end
    return "arrived at quest"
  end
end

-- ============================================================
-- 5) AUTO-COLLECT CHESTS — fly+noclip -> open -> verify -> skip -> next
-- Open: create BoolValue "Open" in chest + Misc.OpenChest:FireServer(chest)
-- Success signal: UI.Notification containing "Treasure Collected"/money.
-- ============================================================
do
  g.AxiomAO_AutoCollect = g.AxiomAO_AutoCollect or false
  if not g.AxiomAO_LootListener then
    local notif=game.ReplicatedStorage.RS.Remotes.UI.Notification
    g.AxiomAO_LootListener = notif.OnClientEvent:Connect(function(...)
      for _,v in ipairs({...}) do
        if type(v)=="string" and (string.find(v,"Collected") or string.find(v,"Galleons") or string.find(v,"Drachma")) then
          g.AxiomAO_LootCount = g.AxiomAO_LootCount + 1 break
        end
      end
    end)
  end
  function g.AxiomAO_OpenChest(chest)
    if not chest.Parent then return "gone" end
    local before=g.AxiomAO_LootCount
    for attempt=1,2 do
      local bv=Instance.new("BoolValue") bv.Name="Open" bv.Parent=chest game.Debris:AddItem(bv,1)
      game.ReplicatedStorage.RS.Remotes.Misc.OpenChest:FireServer(chest)
      local t=0
      while t<1.0 do task.wait(0.1) t=t+0.1 if g.AxiomAO_LootCount>before then return "ok" end end
    end
    return "fail"
  end
  function g.AxiomAO_StopCollect() g.AxiomAO_AutoCollect=false end
  function g.AxiomAO_StartCollect(limit)
    if g.AxiomAO_AutoCollect then return "already running" end
    g.AxiomAO_AutoCollect=true
    task.spawn(function()
      local opened,skipped,done=0,0,0
      while g.AxiomAO_AutoCollect do
        local char=LP.Character local hrp=char and char:FindFirstChild("HumanoidRootPart") local hum=char and char:FindFirstChild("Humanoid")
        if not hrp then break end
        local best,bd
        for inst,_ in pairs(g.AxiomAO_Loot_hls or {}) do
          if inst.Parent and not g.AxiomAO_AC_visited[inst] then
            local ok,p=pcall(function() return inst:GetPivot().Position end)
            if ok then local d=(p-hrp.Position).Magnitude
              if d<=g.AxiomAO_AC_maxd and (not bd or d<bd) then bd=d best=inst end end
          end
        end
        if not best then break end
        g.AxiomAO_FlyTo(best:GetPivot().Position+Vector3.new(4,0,4), Vector3.new(0,7,0))
        if hum then for i=1,5 do task.wait(0.1) if hum.FloorMaterial~=Enum.Material.Air then break end end end
        local r=g.AxiomAO_OpenChest(best)
        g.AxiomAO_AC_visited[best]=true
        if r=="ok" then opened=opened+1 else skipped=skipped+1 end
        done=done+1
        if limit and done>=limit then break end
      end
      g.AxiomAO_AutoCollect=false
      g.AxiomAO_AC_last=string.format("opened=%d skipped=%d of %d",opened,skipped,opened+skipped)
    end)
    return "collect started"
  end
end

-- ============================================================
-- 6) ANTI-AFK
-- ============================================================
do
  if not g.AxiomAO_antiafk_installed then
    local ok,vu=pcall(function() return game:GetService("VirtualUser") end)
    if ok and vu then
      LP.Idled:Connect(function()
        if not g.AxiomAO_antiafk then return end
        pcall(function() vu:CaptureController() vu:ClickButton2(Vector2.new()) end)
      end)
      g.AxiomAO_antiafk_installed=true
    end
  end
end

-- ============================================================
-- 7) BOAT — speed + rotation (your own boat)
-- Boat: Center{SailV BodyVelocity, TurnG BodyGyro}, SteerSeat(VehicleSeat),
-- Dura/MaxDura(hull HP). VERIFIED LIVE: the driver's client owns the boat
-- assembly — a direct SailV.Velocity write moved the boat at 50 with stock
-- MaxSpeed 30 (server did not clamp), and MaxSpeed/Speed writes persisted.
-- Speed rescales the script-set SailV while moving; turn boosts TurnG.
-- ============================================================
do
  local function myBoat()
    local boats = workspace:FindFirstChild("Boats")
    if not boats then return nil end
    local direct = boats:FindFirstChild(LP.Name.."Boat")
    if direct then return direct end
    for _,b in ipairs(boats:GetChildren()) do
      local owner = b:FindFirstChild("Owner")
      if owner and owner:IsA("ObjectValue") and owner.Value==LP then return b end
    end
    return nil
  end
  g.AxiomAO_myBoat = myBoat
  if not g.AxiomAO_boat_loop then
    g.AxiomAO_boat_loop = true
    task.spawn(function()
      while g.AxiomAO_boat_loop do
        if g.AxiomAO_boat_speed or g.AxiomAO_boat_turn then
          pcall(function()
            local b = myBoat()
            if b then
              local center = b:FindFirstChild("Center")
              local seat   = b:FindFirstChild("SteerSeat")
              local sail   = center and center:FindFirstChild("SailV")
              local turn   = center and center:FindFirstChild("TurnG")
              -- Speed: the boat script drives SailV.Velocity from the player's
              -- throttle. Only when it is already moving (>8) do we rescale that
              -- vector to a fixed boosted magnitude — keeps the steer direction,
              -- never compounds, and leaves a released throttle at a dead stop.
              if g.AxiomAO_boat_speed and sail and sail:IsA("BodyVelocity") then
                sail.MaxForce = Vector3.new(1,1,1)*1e9
                local v = sail.Velocity
                if v.Magnitude > 8 then
                  sail.Velocity = v.Unit * (30 * (g.AxiomAO_boat_speedMul or 2))
                end
                if seat and seat:IsA("VehicleSeat") then seat.MaxSpeed = math.max(30, 30*(g.AxiomAO_boat_speedMul or 2)) end
              end
              -- Turn: TurnG (BodyGyro) holds the script's target heading and
              -- fights raw angular velocity, so to turn sharper we LEAD its
              -- target — point it ahead in the steer direction while steering.
              -- Off-steer we leave it so the boat tracks straight.
              if g.AxiomAO_boat_turn and turn and turn:IsA("BodyGyro") then
                turn.MaxTorque = Vector3.new(1,1,1)*1e9
                turn.P = math.max(turn.P, 9000)
                turn.D = math.max(turn.D, 500)
                local s = seat and seat.Steer
                if type(s)=="number" and s ~= 0 and center then
                  local pos = center.Position
                  local lead = CFrame.new(pos)*CFrame.Angles(0, math.rad(-s*10*(g.AxiomAO_boat_turnMul or 3)), 0)*(center.CFrame-pos)
                  turn.CFrame = CFrame.lookAt(pos, pos+lead.LookVector)
                end
              end
            end
          end)
        end
        RunService.Heartbeat:Wait()
      end
    end)
  end
end

return "AxiomAO core installed"
