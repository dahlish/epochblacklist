-- EpochBlacklist - Core
-- Author: Dahlish

local THIS_ADDON = ... -- actual addon folder name

EpochBlacklist = EpochBlacklist or {}
local EBL = EpochBlacklist
EBL.version = "1.3.6"

-- =========================
-- SavedVariables + Hardening
-- =========================
if not EpochBlacklistDB then
  EpochBlacklistDB = { names = {}, display = {}, warnSound = true }
end

-- Proper-case helper: capitalise first letter of player part
local function ProperName(name)
  if not name or name == "" then return name end
  local player, realm = name:match("^([^%-]+)%-(.+)$")
  local function cap(s) return s:sub(1,1):upper() .. s:sub(2):lower() end
  if player then
    return cap(player) .. "-" .. realm
  else
    return cap(name)
  end
end

local function EnsureDB()
  if type(EpochBlacklistDB) ~= "table" then EpochBlacklistDB = {} end
  EpochBlacklistDB.names   = EpochBlacklistDB.names   or {}
  EpochBlacklistDB.display = EpochBlacklistDB.display or {}
  if type(EpochBlacklistDB.warnSound) ~= "boolean" then
    EpochBlacklistDB.warnSound = true
  end
  -- backfill/normalise display names
  for k, v in pairs(EpochBlacklistDB.names) do
    if v then
      local disp = EpochBlacklistDB.display[k]
      if type(disp) ~= "string" or disp == "" then
        EpochBlacklistDB.display[k] = ProperName(k)
      else
        EpochBlacklistDB.display[k] = ProperName(disp)
      end
    end
  end
end
EnsureDB()

-- Optional migration from older DB
if SimpleBlacklistDB and SimpleBlacklistDB.names then
  for k, v in pairs(SimpleBlacklistDB.names) do
    if v then
      EpochBlacklistDB.names[k]   = true
      EpochBlacklistDB.display[k] = EpochBlacklistDB.display[k] or ProperName(k)
    end
  end
  SimpleBlacklistDB = nil
end

-- =========================
-- Helpers
-- =========================
local function Trim(s) return (s and s:match("^%s*(.-)%s*$")) or "" end
local function StripRealm(name) return name and name:gsub("%-.*$", "") or name end
local function KeyForName(name)
  name = Trim(name)
  if name == "" then return nil end
  return string.lower(StripRealm(name))
end

local function ColoredPrefix() return "|cffc41e3a[EpochBlacklist]|r" end
local function PrintMsg(msg)
  if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(ColoredPrefix().." "..(msg or "")) end
end

local function PlayWarnSound()
  if not EpochBlacklistDB.warnSound then return end
  if PlaySound then pcall(PlaySound, "RaidWarning") end
  if PlaySoundFile then pcall(PlaySoundFile, "Sound\\Interface\\RaidWarning.wav") end
end

local function Warn(name, where)
  local msg = string.format("%s is BLACKLISTED %s!", StripRealm(name or "?"), where and ("("..where..")") or "")
  if RaidWarningFrame and ChatTypeInfo then
    RaidNotice_AddMessage(RaidWarningFrame, msg, ChatTypeInfo["RAID_WARNING"])
  end
  PrintMsg(msg)
  PlayWarnSound()
end

-- =========================
-- Public API
-- =========================
function EBL:IsBlacklisted(name)
  local key = KeyForName(name)
  return key and EpochBlacklistDB.names[key]
end

function EBL:Add(name)
  EnsureDB()
  local key = KeyForName(name)
  if not key then PrintMsg("Usage: /ebl add <name>"); return end
  EpochBlacklistDB.names[key]   = true
  EpochBlacklistDB.display[key] = ProperName(name)
  PrintMsg("Added |cffff5555"..StripRealm(name).."|r to blacklist.")
  if EBL.RefreshList then EBL:RefreshList() end
  if EBL.UpdateIcons then EBL:UpdateIcons() end
end

function EBL:Remove(nameOrKey)
  EnsureDB()
  local key = KeyForName(nameOrKey) or nameOrKey
  if not key or key == "" then PrintMsg("Usage: /ebl remove <name>"); return end
  if EpochBlacklistDB.names[key] then
    EpochBlacklistDB.names[key]   = nil
    EpochBlacklistDB.display[key] = nil
    PrintMsg("Removed |cff55ff55"..StripRealm(nameOrKey).."|r from blacklist.")
    if EBL.RefreshList then EBL:RefreshList() end
    if EBL.UpdateIcons then EBL:UpdateIcons() end
  else
    PrintMsg(StripRealm(nameOrKey).." was not blacklisted.")
  end
end

function EBL:RepairDB()
  EnsureDB()
  local fixed = 0
  for k, v in pairs(EpochBlacklistDB.names) do
    if v then
      local new = ProperName(EpochBlacklistDB.display[k] or k)
      if new ~= EpochBlacklistDB.display[k] then fixed = fixed + 1 end
      EpochBlacklistDB.display[k] = new
    end
  end
  PrintMsg("DB repair complete. Proper-cased: "..fixed)
  if EBL.RefreshList then EBL:RefreshList() end
end

function EBL:GetAllKeysSorted()
  local t = {}
  for k in pairs(EpochBlacklistDB.names) do t[#t+1] = k end
  table.sort(t)
  return t
end

function EBL:GetSuggestedName()
  -- kept for potential future use; UI no longer pre-fills
  if GetSelectedFriend and GetFriendInfo then
    local idx = GetSelectedFriend()
    if idx and idx > 0 then
      local name = GetFriendInfo(idx)
      if name and name ~= "" then return name end
    end
  end
  if UnitExists("target") and UnitIsPlayer("target") then
    local nm, realm = UnitName("target")
    if realm and realm ~= "" then nm = nm.."-"..realm end
    return nm
  end
  return ""
end

-- =========================
-- Group & whisper detection
-- =========================
function EBL:ScanGroup()
  local found = {}
  local getPartyCount = GetNumPartyMembers or GetNumSubgroupMembers
  local getRaidCount  = GetNumRaidMembers  or GetNumGroupMembers

  local pCount = (getPartyCount and getPartyCount()) or 0
  for i = 1, pCount do
    local name = UnitName("party"..i)
    if name and self:IsBlacklisted(name) and not found[name] then
      found[name] = true
      Warn(name, "in your party")
    end
  end

  local rCount = (getRaidCount and getRaidCount()) or 0
  for i = 1, rCount do
    local name = GetRaidRosterInfo(i)
    if name and self:IsBlacklisted(name) and not found[name] then
      found[name] = true
      Warn(name, "in your raid")
    end
  end

  if EBL.UpdateIcons then EBL:UpdateIcons() end
end

-- =========================
-- Events / Init
-- =========================
local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("CHAT_MSG_WHISPER")
f:RegisterEvent("PARTY_MEMBERS_CHANGED")
f:RegisterEvent("RAID_ROSTER_UPDATE")

f:SetScript("OnEvent", function(self, event, ...)
  if event == "ADDON_LOADED" then
    local addonName = ...
    if addonName == THIS_ADDON then
      EnsureDB()
      if EBL.CreateFriendsButton then EBL:CreateFriendsButton() end
      if EBL.InjectChatMenus   then EBL:InjectChatMenus()   end
      if EBL.EnsureIcons       then EBL:EnsureIcons()       end
      PrintMsg(string.format("Loaded v%s. Click 'Blacklist' in Friends.", EBL.version))
    elseif addonName == "Blizzard_RaidUI" then
      if EBL.EnsureIcons then EBL:EnsureIcons() end
      if EBL.UpdateIcons then EBL:UpdateIcons() end
    end

  elseif event == "PLAYER_LOGIN" then
    EBL:ScanGroup()

  elseif event == "CHAT_MSG_WHISPER" then
    local _, author = ...
    if author and EBL:IsBlacklisted(author) then
      Warn(author, "whispered you")
    end

  elseif event == "PARTY_MEMBERS_CHANGED" or event == "RAID_ROSTER_UPDATE" then
    EBL:ScanGroup()
  end
end)

-- =========================
-- Slash commands
-- =========================
local function SlashHandler(msg)
  msg = Trim(msg or "")
  local cmd, rest = msg:match("^(%S*)%s*(.-)$")
  cmd = string.lower(cmd or "")

  if cmd == "add" then
    if rest == "" then PrintMsg("Usage: /ebl add <name>") else EBL:Add(rest) end

  elseif cmd == "remove" or cmd == "del" or cmd == "rm" then
    if rest == "" then PrintMsg("Usage: /ebl remove <name>") else EBL:Remove(rest) end

  elseif cmd == "list" or cmd == "" then
    EnsureDB()
    local out = {}
    for k in pairs(EpochBlacklistDB.names) do out[#out+1] = EpochBlacklistDB.display[k] or k end
    table.sort(out)
    if #out == 0 then PrintMsg("Blacklist is empty.") else PrintMsg("Blacklisted: "..table.concat(out, ", ")) end

  elseif cmd == "toggle" then
    EpochBlacklistDB.warnSound = not EpochBlacklistDB.warnSound
    PrintMsg("Warn sound: "..(EpochBlacklistDB.warnSound and "ON" or "OFF"))

  elseif cmd == "ui" then
    if not EBL.frame then EBL:CreateUI() end
    if EBL.frame:IsShown() then EBL.frame:Hide() else EBL.frame:Show(); EBL:RefreshList() end

  elseif cmd == "repair" then
    EBL:RepairDB()

  else
    PrintMsg("Commands: /ebl add <name>, /ebl remove <name>, /ebl list, /ebl toggle, /ebl ui, /ebl repair")
  end
end

SLASH_EBL1 = "/epochblacklist"
SLASH_EBL2 = "/ebl"
SLASH_EBL3 = "/blacklist"
SLASH_EBL4 = "/bl"
SlashCmdList["EBL"] = SlashHandler
