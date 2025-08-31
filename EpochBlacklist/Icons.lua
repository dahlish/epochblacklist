-- EpochBlacklist - Party/Raid icons
local EBL = EpochBlacklist
if not EBL then return end

local function EnsurePartyIcon(i)
  local f = _G["PartyMemberFrame"..i]
  if f and not f.EBLIcon then
    local tex = f:CreateTexture(nil, "OVERLAY")
    tex:SetTexture("Interface\\RaidFrame\\ReadyCheck-NotReady") -- red X
    tex:SetSize(16,16)
    tex:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -2)
    tex:Hide()
    f.EBLIcon = tex
  end
end

local function EnsureRaidIcon(i)
  local btn = _G["RaidGroupButton"..i]
  if btn and not btn.EBLIcon then
    local tex = btn:CreateTexture(nil, "OVERLAY")
    tex:SetTexture("Interface\\RaidFrame\\ReadyCheck-NotReady")
    tex:SetSize(14,14)
    tex:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -2, -2)
    tex:Hide()
    btn.EBLIcon = tex
  end
end

function EBL:EnsureIcons()
  for i=1,4  do EnsurePartyIcon(i) end
  for i=1,40 do EnsureRaidIcon(i) end
end

function EBL:UpdateIcons()
  -- Party
  for i=1,4 do
    EnsurePartyIcon(i)
    local frame = _G["PartyMemberFrame"..i]
    if frame and frame.EBLIcon then
      local name = UnitName("party"..i)
      if name and self:IsBlacklisted(name) then frame.EBLIcon:Show() else frame.EBLIcon:Hide() end
    end
  end

  -- Raid
  local num = (GetNumRaidMembers and GetNumRaidMembers()) or 0
  if num > 0 then
    for i=1,40 do
      EnsureRaidIcon(i)
      local btn = _G["RaidGroupButton"..i]
      if btn and btn.EBLIcon then
        if i <= num then
          local name = GetRaidRosterInfo(i)
          if name and self:IsBlacklisted(name) then btn.EBLIcon:Show() else btn.EBLIcon:Hide() end
        else
          btn.EBLIcon:Hide()
        end
      end
    end
  else
    for i=1,40 do local b=_G["RaidGroupButton"..i]; if b and b.EBLIcon then b.EBLIcon:Hide() end end
  end
end
