--[[
  CampHelper — campsite popup for WoW Forever.

  Forever does not expose a campsite object list. Nearby fires and
  profession objects are gathered from nameplates, mouseover/target,
  world tooltips (no item link), and the Camp Benefits aura tooltip.
  After a sighting the window stays while you are still near that
  world position (not a 4s hover timer). Slot caps: Basic 3,
  Journeyman 5, Expert 10.
]]

local ADDON_NAME, ns = ...

local PREFIX = "|cffffcc00CampHelper|r: "
local TICK = 0.25
local HOLD = 30 -- only if world position is unreadable
local LEAVE = 40 -- yards from last seen fire/object
local ROW_H = 36
local WIDTH = 340
local CAMP_BENEFITS = ns.CAMP_BENEFITS
local UNIT_TOKENS = { "mouseover", "target", "softinteract", "softfriend", "npc" }

CampHelperDB = CampHelperDB or {}

local frame, title, subtitle, slotsFS, hintFS, closeBtn, skin
local rows = {}
local elapsed = 0
local testing = false
local testUntil = 0
local lastTooltipName
local lookup = {}
local lookupOrder = {}
local fireLookup = {}
local locNamesReady = false

local camp = {
  fireName = nil,
  slots = nil,
  objects = {}, -- family -> { entry, itemID, seen }
  seenAt = 0,
  x = nil, y = nil, inst = nil, -- last seen world pos
}

local function Secret(v)
  return v ~= nil and issecretvalue and issecretvalue(v)
end

local function Readable(v)
  return v ~= nil and not Secret(v)
end

local function Print(msg)
  if DEFAULT_CHAT_FRAME then
    DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. msg)
  end
end

local function DB()
  local d = CampHelperDB
  if type(d) ~= "table" then
    d = {}
    CampHelperDB = d
  end
  if d.enabled == nil then d.enabled = true end
  if d.locked == nil then d.locked = false end
  return d
end

local function SafeLower(text)
  if type(text) ~= "string" then return nil end
  local ok, result = pcall(string.lower, text)
  if ok then return result end
  return nil
end

local function PlayerLevel()
  local lvl = UnitLevel("player")
  if Readable(lvl) and type(lvl) == "number" and lvl > 0 then return lvl end
  return 1
end

local function BuffValue(entry, level)
  local bv = entry and entry.buffValues
  if type(bv) ~= "table" then return nil end
  local best
  for i = 1, #bv do
    local b = bv[i]
    if type(b) == "table" and type(b.level) == "number" and type(b.value) == "number"
        and b.level <= level and (not best or b.level > best.level) then
      best = b
    end
  end
  return best and best.value
end

local function BuffText(entry)
  if not entry then return "" end
  local parts = {}
  if entry.buff then
    local v = BuffValue(entry, PlayerLevel())
    if v then
      local label = entry.buffValueLabel or ""
      if label ~= "" then
        parts[#parts + 1] = string.format("%s (+%d %s)", entry.buff, v, label)
      else
        parts[#parts + 1] = string.format("%s (+%d)", entry.buff, v)
      end
    else
      parts[#parts + 1] = entry.buff
    end
  end
  if entry.utility then
    parts[#parts + 1] = entry.utility
  end
  return table.concat(parts, " · ")
end

local function RebuildLookup()
  wipe(lookup)
  wipe(lookupOrder)
  wipe(fireLookup)
  local function addName(key, payload)
    if type(key) ~= "string" then return end
    local lower = SafeLower(key)
    if not lower or lookup[lower] then return end
    lookup[lower] = payload
    lookupOrder[#lookupOrder + 1] = lower
  end
  for id, entry in pairs(ns.ITEMS) do
    entry.itemID = id
    addName(entry.name, entry)
    if entry.aliases then
      for i = 1, #entry.aliases do
        addName(entry.aliases[i], entry)
      end
    end
    if locNamesReady and C_Item and C_Item.GetItemNameByID then
      local ok, name = pcall(C_Item.GetItemNameByID, id)
      if ok and type(name) == "string" then addName(name, entry) end
    end
  end
  table.sort(lookupOrder, function(a, b) return #a > #b end)
  for i = 1, #ns.FIRES do
    local fire = ns.FIRES[i]
    fireLookup[SafeLower(fire.name)] = fire
    if fire.aliases then
      for a = 1, #fire.aliases do
        fireLookup[SafeLower(fire.aliases[a])] = fire
      end
    end
  end
end

local function MatchFire(text)
  local lower = SafeLower(text)
  if not lower then return nil end
  if lower:find("expert campfire", 1, true) then return ns.FIRES[3] end
  if lower:find("journeyman campfire", 1, true) then return ns.FIRES[2] end
  if lower:find("basic campfire", 1, true) then return ns.FIRES[1] end
  return fireLookup[lower]
end

local function MatchItem(text, allowAmbiguous)
  local lower = SafeLower(text)
  if not lower then return nil end
  local exact = lookup[lower]
  if exact then
    if exact.ambiguous and not allowAmbiguous then return nil end
    return exact
  end
  for i = 1, #lookupOrder do
    local key = lookupOrder[i]
    if #key >= 8 and lower:find(key, 1, true) then
      local entry = lookup[key]
      if entry and not entry.ambiguous then return entry end
    end
  end
  return nil
end

local function PlayerYards()
  if UnitPosition then
    local ok, a, b, _, inst = pcall(UnitPosition, "player")
    if ok and Readable(a) and Readable(b) and type(a) == "number" and type(b) == "number" then
      if Secret(inst) or type(inst) ~= "number" then inst = 0 end
      return a, b, inst
    end
  end
  if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition
      and C_Map.GetWorldPosFromMapPos) then
    return nil
  end
  local okm, mapID = pcall(C_Map.GetBestMapForUnit, "player")
  if not okm or Secret(mapID) or type(mapID) ~= "number" then return nil end
  local okp, pos = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
  if not okp or not pos or Secret(pos) then return nil end
  local okw, continentID, worldPos = pcall(C_Map.GetWorldPosFromMapPos, mapID, pos)
  if not okw or not worldPos or Secret(worldPos) then return nil end
  local x, y = worldPos.x, worldPos.y
  if Secret(x) or Secret(y) or type(x) ~= "number" or type(y) ~= "number" then return nil end
  local inst = continentID
  if Secret(inst) or type(inst) ~= "number" then inst = mapID end
  return x, y, inst
end

local function TouchCamp()
  camp.seenAt = GetTime()
  local x, y, inst = PlayerYards()
  if x then
    camp.x, camp.y, camp.inst = x, y, inst
  end
end

local function NoteFire(fire)
  if not fire then return end
  camp.fireName = fire.name
  camp.slots = fire.slots
  TouchCamp()
end

local function NoteItem(entry)
  if not entry or not entry.family then return end
  local cur = camp.objects[entry.family]
  if not cur or (entry.tier or 0) >= (cur.entry.tier or 0) then
    camp.objects[entry.family] = { entry = entry, itemID = entry.itemID, seen = GetTime() }
  end
  TouchCamp()
end

local function StillHere()
  if camp.x == nil then return nil end
  local x, y, inst = PlayerYards()
  if x == nil then return nil end
  if inst ~= camp.inst then return false end
  local dx, dy = x - camp.x, y - camp.y
  return (dx * dx + dy * dy) < (LEAVE * LEAVE)
end

local function CampActive()
  if testing and GetTime() < testUntil then return true end
  if camp.seenAt == 0 then return false end
  local here = StillHere()
  if here == true then return true end
  if here == false then return false end
  return (GetTime() - camp.seenAt) < HOLD
end

local function WipeCamp()
  camp.fireName = nil
  camp.slots = nil
  wipe(camp.objects)
  camp.seenAt = 0
  camp.x, camp.y, camp.inst = nil, nil, nil
end

local function CountUsed()
  local n = 0
  for _ in pairs(camp.objects) do
    n = n + 1
  end
  return n
end

local function ObjectList()
  local list = {}
  for family, rec in pairs(camp.objects) do
    list[#list + 1] = rec
    rec._family = family
  end
  table.sort(list, function(a, b)
    local an = a.entry.name or ""
    local bn = b.entry.name or ""
    return an < bn
  end)
  return list
end

local function BagCount(id)
  if not (C_Item and C_Item.GetItemCount) then return 0 end
  local ok, n = pcall(C_Item.GetItemCount, id)
  if not ok or Secret(n) or type(n) ~= "number" then return 0 end
  return n
end

local function Placeable()
  if not camp.slots then return {} end
  local used = CountUsed()
  local room = camp.slots - used
  if room <= 0 then return {} end
  local out = {}
  local seenFamily = {}
  for id, entry in pairs(ns.ITEMS) do
    if not camp.objects[entry.family] and not seenFamily[entry.family] then
      local n = BagCount(id)
      if n > 0 then
        seenFamily[entry.family] = true
        out[#out + 1] = { entry = entry, itemID = id, count = n }
      end
    end
  end
  table.sort(out, function(a, b)
    return (a.entry.name or "") < (b.entry.name or "")
  end)
  return out
end

local function IconFor(id)
  if not id then return "Interface\\Icons\\INV_Misc_QuestionMark" end
  if C_Item and C_Item.GetItemIconByID then
    local ok, icon = pcall(C_Item.GetItemIconByID, id)
    if ok and type(icon) == "number" then
      return icon
    elseif ok and type(icon) == "string" then
      return icon
    end
  end
  return "Interface\\Icons\\INV_Misc_QuestionMark"
end

local function SavePoint()
  if not frame then return end
  local point, _, rel, x, y = frame:GetPoint(1)
  x = Readable(x) and x or nil
  y = Readable(y) and y or nil
  if type(point) ~= "string" or x == nil or y == nil then return end
  if type(rel) ~= "string" then rel = point end
  local d = DB()
  d.point, d.relPoint, d.x, d.y = point, rel, x, y
  d.posKind = "point"
end

local function RestorePoint()
  if not frame then return false end
  local d = DB()
  if d.posKind == "point" and type(d.point) == "string"
      and type(d.x) == "number" and type(d.y) == "number" then
    local rel = d.relPoint
    if type(rel) ~= "string" then rel = d.point end
    frame:ClearAllPoints()
    frame:SetPoint(d.point, UIParent, rel, d.x, d.y)
    return true
  end
  return false
end

local function EnsureRow(i)
  local row = rows[i]
  if row then return row end
  row = CreateFrame("Frame", nil, frame)
  row:SetHeight(ROW_H)
  local icon = row:CreateTexture(nil, "ARTWORK")
  icon:SetSize(28, 28)
  icon:SetPoint("LEFT", 10, 0)
  local nameFS = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  nameFS:SetPoint("TOPLEFT", icon, "TOPRIGHT", 8, 2)
  nameFS:SetPoint("RIGHT", -10, 0)
  nameFS:SetJustifyH("LEFT")
  local buffFS = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  buffFS:SetPoint("TOPLEFT", nameFS, "BOTTOMLEFT", 0, -2)
  buffFS:SetPoint("RIGHT", -10, 0)
  buffFS:SetJustifyH("LEFT")
  buffFS:SetWordWrap(true)
  row.icon, row.nameFS, row.buffFS = icon, nameFS, buffFS
  rows[i] = row
  return row
end

local function LayoutRows(n)
  local y = -58
  for i = 1, n do
    local row = EnsureRow(i)
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", 0, y)
    row:SetPoint("RIGHT", 0, 0)
    row:Show()
    y = y - ROW_H
  end
  for i = n + 1, #rows do
    rows[i]:Hide()
  end
  local h = 70 + n * ROW_H
  if h < 110 then h = 110 end
  if h > 520 then h = 520 end
  frame:SetHeight(h)
end

local function Paint()
  if not frame then return end
  local d = DB()
  local show = d.enabled and CampActive()
  if show then
    if not frame:IsShown() then frame:Show() end
  else
    if frame:IsShown() then frame:Hide() end
    return
  end

  local used = CountUsed()
  local list = ObjectList()
  local fireName = camp.fireName or "Campsite"
  title:SetText(fireName)
  if camp.slots then
    local room = camp.slots - used
    if room < 0 then room = 0 end
    subtitle:SetText(string.format("%d / %d slots used", used, camp.slots))
    if room > 0 then
      slotsFS:SetText(string.format("Room for %d more object%s", room, room == 1 and "" or "s"))
      slotsFS:SetTextColor(0.45, 0.85, 0.45)
    else
      slotsFS:SetText("No free slots")
      slotsFS:SetTextColor(0.95, 0.55, 0.35)
    end
  else
    subtitle:SetText(string.format("%d object%s found", used, used == 1 and "" or "s"))
    slotsFS:SetText("Hover the campfire to see how many slots it has")
    slotsFS:SetTextColor(0.85, 0.75, 0.4)
  end

  local place = Placeable()
  local n = #list
  local extra = 0
  if #place > 0 then extra = 1 + math.min(4, #place) end
  LayoutRows(n + extra)

  for i = 1, n do
    local rec = list[i]
    local row = EnsureRow(i)
    local e = rec.entry
    row.icon:SetTexture(IconFor(rec.itemID))
    local tag = ""
    if e.profession and e.tier then
      tag = string.format("  |cff999999%s T%d|r", e.profession, e.tier)
    end
    row.nameFS:SetText((e.name or "?") .. tag)
    local buff = BuffText(e)
    if e.exclusiveWith then
      buff = buff .. "  |cffcc6666vs " .. e.exclusiveWith .. "|r"
    end
    row.buffFS:SetText(buff)
    row:Show()
  end

  if extra > 0 then
    local header = EnsureRow(n + 1)
    header.icon:SetTexture("Interface\\Icons\\INV_Misc_Bag_08")
    header.nameFS:SetText("In your bags — can place")
    header.buffFS:SetText("One object per player. Shared 1-hour camp cooldown.")
    header:Show()
    local cap = math.min(4, #place)
    for i = 1, cap do
      local rec = place[i]
      local row = EnsureRow(n + 1 + i)
      row.icon:SetTexture(IconFor(rec.itemID))
      row.nameFS:SetText(string.format("%s  |cff999999x%d|r", rec.entry.name, rec.count))
      row.buffFS:SetText(BuffText(rec.entry))
      row:Show()
    end
  end

  if n == 0 then
    hintFS:SetText("Sit or mouse over objects to log them. Bots and chairs often show on nameplates.")
    hintFS:Show()
  else
    hintFS:Hide()
  end
end

local function BuildFrame()
  if frame then return end
  frame = CreateFrame("Frame", "CampHelperFrame", UIParent, "BackdropTemplate")
  frame:SetSize(WIDTH, 160)
  frame:SetFrameStrata("MEDIUM")
  frame:SetClampedToScreen(true)
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:SetBackdrop({
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
  })
  frame:SetBackdropColor(0, 0, 0, 0.85)
  frame:Hide()
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", function(self)
    if not DB().locked then self:StartMoving() end
  end)
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    SavePoint()
  end)

  closeBtn = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
  closeBtn:SetPoint("TOPRIGHT", 2, 2)
  closeBtn:SetScript("OnClick", function()
    DB().enabled = false
    frame:Hide()
    Print("hidden. /ch on to show it again.")
  end)

  title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", 14, -12)
  title:SetPoint("RIGHT", closeBtn, "LEFT", -4, 0)
  title:SetJustifyH("LEFT")
  title:SetText("Campsite")

  subtitle = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
  subtitle:SetJustifyH("LEFT")

  slotsFS = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  slotsFS:SetPoint("TOPLEFT", subtitle, "BOTTOMLEFT", 0, -2)
  slotsFS:SetJustifyH("LEFT")

  hintFS = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  hintFS:SetPoint("BOTTOMLEFT", 14, 10)
  hintFS:SetPoint("BOTTOMRIGHT", -14, 10)
  hintFS:SetJustifyH("LEFT")
  hintFS:Hide()

  if not RestorePoint() then
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 180)
  end
end

local function SkinWithEUI()
  if not (EllesmereUI and EllesmereUI.RegisterSkin) then return end
  EllesmereUI.RegisterSkin("CampHelper", function(S)
    skin = S
    if not frame then return end
    if S.Panel then
      S.Panel(frame)
    elseif S.Shell then
      S.Shell(frame)
    end
    if S.CloseButton and closeBtn then S.CloseButton(closeBtn) end
    if S.Font then
      if title then S.Font(title) end
      if subtitle then S.Font(subtitle) end
      if slotsFS then S.Font(slotsFS) end
    end
    if S.OnLooksChanged then
      S.OnLooksChanged(function()
        if not frame then return end
        if S.Font then
          if title then S.Font(title) end
          if subtitle then S.Font(subtitle) end
          if slotsFS then S.Font(slotsFS) end
        end
      end)
    end
  end)
end

local function ReadUnitName(unit)
  if not unit or not UnitExists(unit) then return nil end
  local ok, name = pcall(UnitName, unit)
  if not ok or Secret(name) or type(name) ~= "string" or name == "" then return nil end
  return name
end

local function ConsiderName(name, nearCamp)
  if not name then return end
  local fire = MatchFire(name)
  if fire then
    NoteFire(fire)
    return
  end
  local entry = MatchItem(name, nearCamp or camp.fireName ~= nil or CountUsed() > 0)
  if entry then NoteItem(entry) end
end

local function ScanUnits()
  local near = camp.fireName ~= nil or CountUsed() > 0
  for i = 1, #UNIT_TOKENS do
    ConsiderName(ReadUnitName(UNIT_TOKENS[i]), near)
  end
  if C_NamePlate and C_NamePlate.GetNamePlates then
    local plates = C_NamePlate.GetNamePlates()
    if type(plates) == "table" then
      for i = 1, #plates do
        local plate = plates[i]
        local unit = plate and plate.namePlateUnitToken
        ConsiderName(ReadUnitName(unit), near)
      end
    end
  end
end

-- Camp Benefits lasts ~1 hour after you leave. It is not "you are at a camp".
-- Only fill object names from it while a fire/object is already nearby.
local function ScanCampBenefits()
  if camp.fireName == nil and CountUsed() == 0 then return end
  if not C_UnitAuras or not C_UnitAuras.GetUnitAuraBySpellID then return end
  local ok, aura = pcall(C_UnitAuras.GetUnitAuraBySpellID, "player", CAMP_BENEFITS)
  if not ok or Secret(aura) or not aura then return end
  local id = aura.auraInstanceID
  if Secret(id) or not id or not C_TooltipInfo or not C_TooltipInfo.GetUnitAuraByAuraInstanceID then
    return
  end
  local tok, tooltip = pcall(C_TooltipInfo.GetUnitAuraByAuraInstanceID, "player", id)
  if not tok or Secret(tooltip) or not tooltip then return end
  local lines = tooltip.lines
  if Secret(lines) or type(lines) ~= "table" then return end
  for i = 1, #lines do
    local line = lines[i]
    if not Secret(line) and line then
      local text = line.leftText
      if not Secret(text) and type(text) == "string" then
        ConsiderName(text, true)
      end
    end
  end
end

local function TooltipFirstLine(tooltip)
  if not tooltip or not tooltip.GetName then return nil end
  local n = tooltip:GetName()
  if not n then return nil end
  local fs = _G[n .. "TextLeft1"]
  if not fs or not fs.GetText then return nil end
  local ok, text = pcall(fs.GetText, fs)
  if not ok or Secret(text) or type(text) ~= "string" then return nil end
  return text
end

local function TooltipIsItem(tooltip)
  if tooltip and tooltip.GetItem then
    local ok, _, link = pcall(tooltip.GetItem, tooltip)
    if ok and type(link) == "string" then return true end
  end
  return false
end

local function TooltipIsPlayer(tooltip)
  if not (tooltip and tooltip.GetUnit) then return false end
  local ok, _, unit = pcall(tooltip.GetUnit, tooltip)
  if not ok or not unit then return false end
  local pok, isPlayer = pcall(UnitIsPlayer, unit)
  return pok and isPlayer == true
end

local function ScanTooltip(tooltip)
  if TooltipIsItem(tooltip) or TooltipIsPlayer(tooltip) then return end
  local text = TooltipFirstLine(tooltip)
  if not text then return end
  lastTooltipName = text
  local atCamp = camp.fireName ~= nil or CountUsed() > 0
  ConsiderName(text, atCamp or MatchFire(text) ~= nil)
end

local function HookTooltip()
  if not GameTooltip or not GameTooltip.HookScript then return end
  GameTooltip:HookScript("OnShow", function(tip) ScanTooltip(tip) end)
  GameTooltip:HookScript("OnUpdate", function(tip)
    ScanTooltip(tip)
  end)
  GameTooltip:HookScript("OnHide", function()
    lastTooltipName = nil
  end)
end

local function FillTestCamp()
  WipeCamp()
  testing = true
  testUntil = GetTime() + 60
  NoteFire(ns.FIRES[1])
  NoteItem(ns.ITEMS[279967])
  NoteItem(ns.ITEMS[279979])
  Paint()
  Print("test camp: Basic Campfire, Fish Bowl, Camp Chair, room for 1. Lasts 60s or /ch test off.")
end

local function Tick(self, dt)
  elapsed = elapsed + (dt or 0)
  if elapsed < TICK then return end
  elapsed = 0
  if not locNamesReady then
    locNamesReady = true
    RebuildLookup()
  end
  if testing and GetTime() >= testUntil then
    testing = false
    WipeCamp()
  end
  local d = DB()
  if not d.enabled then
    if frame and frame:IsShown() then frame:Hide() end
    return
  end
  if UnitAffectingCombat("player") then
    Paint()
    return
  end
  if not testing then
    ScanUnits()
    ScanCampBenefits()
    if camp.seenAt > 0 and not CampActive() then
      WipeCamp()
    end
  end
  Paint()
end

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:RegisterEvent("PLAYER_ENTERING_WORLD")
boot:RegisterEvent("ZONE_CHANGED_NEW_AREA")
boot:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
boot:RegisterEvent("PLAYER_TARGET_CHANGED")
boot:RegisterEvent("NAME_PLATE_UNIT_ADDED")
boot:RegisterEvent("PLAYER_REGEN_ENABLED")
boot:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LOGIN" then
    DB()
    RebuildLookup()
    BuildFrame()
    SkinWithEUI()
    HookTooltip()
    boot:SetScript("OnUpdate", Tick)
    return
  end
  if event == "ZONE_CHANGED_NEW_AREA" or event == "PLAYER_ENTERING_WORLD" then
    if not testing then WipeCamp() end
    Paint()
    return
  end
  if UnitAffectingCombat("player") then return end
  if event == "UPDATE_MOUSEOVER_UNIT" then
    ConsiderName(ReadUnitName("mouseover"), camp.fireName ~= nil or CountUsed() > 0)
    Paint()
  elseif event == "PLAYER_TARGET_CHANGED" then
    ConsiderName(ReadUnitName("target"), camp.fireName ~= nil or CountUsed() > 0)
    Paint()
  elseif event == "NAME_PLATE_UNIT_ADDED" then
    ScanUnits()
    Paint()
  elseif event == "PLAYER_REGEN_ENABLED" then
    ScanUnits()
    ScanCampBenefits()
    Paint()
  end
end)

SLASH_CAMPHELPER1 = "/ch"
SLASH_CAMPHELPER2 = "/camphelper"
SlashCmdList.CAMPHELPER = function(msg)
  local d = DB()
  msg = strtrim(msg or "")
  local cmd, rest = msg:match("^(%S+)%s*(.*)$")
  cmd = cmd and cmd:lower() or ""
  if cmd == "off" then
    d.enabled = false
    if frame then frame:Hide() end
    Print("off.")
  elseif cmd == "on" then
    d.enabled = true
    Print("on. Walk up to a campfire.")
    Paint()
  elseif cmd == "lock" then
    d.locked = not d.locked
    Print(d.locked and "locked." or "unlocked. Drag the window.")
  elseif cmd == "unlock" then
    d.locked = not d.locked
    Print(d.locked and "locked." or "unlocked. Drag the window.")
  elseif cmd == "reset" then
    d.point, d.relPoint, d.x, d.y, d.posKind = nil, nil, nil, nil, nil
    d.enabled = true
    d.locked = false
    if frame then
      frame:ClearAllPoints()
      frame:SetPoint("CENTER", UIParent, "CENTER", 0, 180)
    end
    Print("reset.")
  elseif cmd == "test" then
    rest = (rest or ""):lower()
    if rest == "off" then
      testing = false
      WipeCamp()
      Paint()
      Print("test off.")
    else
      FillTestCamp()
    end
  elseif cmd == "dump" then
    local used = CountUsed()
    local dist = "?"
    if camp.x then
      local x, y, inst = PlayerYards()
      if x and inst == camp.inst then
        local dx, dy = x - camp.x, y - camp.y
        dist = string.format("%.1f", math.sqrt(dx * dx + dy * dy))
      elseif x then
        dist = "instance-change"
      end
    end
    Print(string.format("fire=%s slots=%s used=%d active=%s yards=%s",
      tostring(camp.fireName), tostring(camp.slots), used, tostring(CampActive()), dist))
    for family, rec in pairs(camp.objects) do
      Print("  " .. family .. ": " .. (rec.entry.name or "?"))
    end
  else
    Print((d.enabled and "on" or "off") .. (d.locked and ", locked" or ", unlocked"))
    Print("/ch on|off  /ch lock  /ch test  /ch dump  /ch reset")
  end
end
