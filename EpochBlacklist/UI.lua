-- EpochBlacklist - UI (Friends button + management panel)
local EBL = EpochBlacklist
if not EBL then return end

-- =========================
-- Friends Button (Friends tab only)
-- =========================
function EBL:CreateFriendsButton()
  if self.friendsButton or not FriendsFrame then return end

  -- Parent the button to the *Friends* subframe so it hides on other tabs.
  local parent = FriendsListFrame or FriendsFrame

  local btn = CreateFrame("Button", "EBL_FriendsBlacklistButton", parent, "UIPanelButtonTemplate")
  btn:SetSize(90, 22)
  btn:SetText("Blacklist")

  if FriendsFrameFriendsScrollFrame then
    btn:SetPoint("BOTTOMRIGHT", FriendsFrameFriendsScrollFrame, "TOPRIGHT", -2, 6)
  else
    btn:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -44, -72)
  end
  btn:SetFrameLevel((parent:GetFrameLevel() or 1) + 3)

  btn:SetScript("OnClick", function()
    if not EBL.frame then EBL:CreateUI() end
    if EBL.frame:IsShown() then
      EBL.frame:Hide()
    else
      EBL.frame:Show()
      EBL:RefreshList()
    end
  end)

  btn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
    GameTooltip:AddLine("Open Epoch Blacklist", 1,1,1)
    GameTooltip:AddLine("Add/remove names without slash commands.", 0.8,0.8,0.8)
    GameTooltip:Show()
  end)
  btn:SetScript("OnLeave", function() GameTooltip:Hide() end)

  -- If the main Friends window hides, make sure our bits hide too.
  FriendsFrame:HookScript("OnHide", function()
    if EBL.frame then EBL.frame:Hide() end
    if EBL.blocker then EBL.blocker:Hide() end
  end)

  -- If the user switches tabs away from Friends, hide the EBL panel.
  local function HidePanelIfNotOnFriends()
    if EBL.frame and EBL.frame:IsShown() then
      if not (FriendsListFrame and FriendsListFrame:IsShown()) then
        EBL.frame:Hide()
      end
    end
  end
  if type(FriendsFrame_ShowSubFrame) == "function" then
    hooksecurefunc("FriendsFrame_ShowSubFrame", HidePanelIfNotOnFriends)
  end
  if type(FriendsFrame_Update) == "function" then
    hooksecurefunc("FriendsFrame_Update", HidePanelIfNotOnFriends)
  end

  self.friendsButton = btn
end

-- =========================
-- GUI Panel (modal over FriendsFrame)
-- =========================
local ROW_HEIGHT, VISIBLE_ROWS = 18, 12

function EBL:CreateUI()
  if self.frame then return end

  local anchor = FriendsFrameFriendsScrollFrame or FriendsFrame

  -- modal blocker over the Friends window
  if not self.blocker then
    local b = CreateFrame("Frame", "EBL_Blocker", FriendsFrame)
    b:SetAllPoints(FriendsFrame)
    b:SetFrameStrata("DIALOG")
    b:SetFrameLevel((FriendsFrame:GetFrameLevel() or 1) + 1)
    b:EnableMouse(true)
    b:EnableMouseWheel(true)
    b:Hide()
    self.blocker = b
  end

  -- our panel above the blocker
  local f = CreateFrame("Frame", "EBL_Frame", FriendsFrame)
  f:SetSize(280, 300)
  f:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", -18, 0)
  f:SetFrameStrata("DIALOG")
  f:SetFrameLevel(self.blocker:GetFrameLevel() + 1)
  f:EnableMouse(true)
  f:SetBackdrop({
    bgFile   = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 32,
    insets = { left = 11, right = 12, top = 12, bottom = 11 }
  })
  f:Hide()
  self.frame = f

  local title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
  title:SetPoint("TOPLEFT", 16, -16)
  title:SetText("Epoch Blacklist")

  local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", -6, -6)

  -- Edit box (no prefill)
  local edit = CreateFrame("EditBox", "EBL_AddEditBox", f, "InputBoxTemplate")
  edit:SetSize(170, 20)
  edit:SetAutoFocus(false)
  edit:SetPoint("TOPLEFT", 18, -46)
  edit:SetScript("OnShow", function(self) self:SetText("") end)
  edit:SetScript("OnEnterPressed", function(self)
    local t = self:GetText()
    if t and t ~= "" then EBL:Add(t); self:SetText("") end
  end)
  self.edit = edit

  -- Add button
  local addBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  addBtn:SetSize(60, 20)
  addBtn:SetPoint("LEFT", edit, "RIGHT", 6, 0)
  addBtn:SetText("Add")
  addBtn:SetScript("OnClick", function()
    local t = edit:GetText()
    if t and t ~= "" then EBL:Add(t); edit:SetText("") end
  end)

  -- List background
  local listBG = CreateFrame("Frame", nil, f)
  listBG:SetPoint("TOPLEFT", edit, "BOTTOMLEFT", 0, -10)
  listBG:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -18, 48)
  listBG:SetBackdrop({
    bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 12,
    insets = { left = 3, right = 3, top = 3, bottom = 3 }
  })
  listBG:SetBackdropColor(0,0,0,0.25)

  -- Scroll + rows (fixed amount)
  local scroll = CreateFrame("ScrollFrame", "EBL_ScrollFrame", listBG, "FauxScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 4, -4)
  scroll:SetPoint("BOTTOMRIGHT", -26, 4)
  self.scroll = scroll

  self.rows = {}
  for i = 1, VISIBLE_ROWS do
    local row = CreateFrame("Button", "EBL_Row"..i, listBG)
    row:SetHeight(ROW_HEIGHT)
    row:SetPoint("TOPLEFT", 6, -6 - (i-1)*ROW_HEIGHT)
    row:SetPoint("RIGHT", -30, 0)

    -- hover highlight
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    row:GetHighlightTexture():SetBlendMode("ADD")

    -- selected highlight (very visible)
    row.sel = row:CreateTexture(nil, "ARTWORK")
    row.sel:SetTexture("Interface\\Buttons\\UI-Listbox-Highlight2")
    row.sel:SetAllPoints(row)
    row.sel:SetVertexColor(1, 1, 1, 0.95)
    row.sel:Hide()

    row.text = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.text:SetPoint("LEFT", 4, 0)
    row.text:SetJustifyH("LEFT")

    row:SetScript("OnClick", function(self)
      EBL.selectedIndex = self.index
      EBL:RefreshList()
    end)
    row:SetScript("OnDoubleClick", function(self)
      local idx = self.index
      if idx and EBL.sorted and EBL.sorted[idx] then
        EBL:Remove(EBL.sorted[idx])
      end
    end)

    self.rows[i] = row
  end

  scroll:SetScript("OnVerticalScroll", function(self, offset)
    FauxScrollFrame_OnVerticalScroll(self, offset, ROW_HEIGHT, function() EBL:RefreshList() end)
  end)

  -- Bottom buttons
  local removeBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  removeBtn:SetSize(130, 22)
  removeBtn:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 16, 16)
  removeBtn:SetText("Remove Selected")
  removeBtn:SetScript("OnClick", function()
    if EBL.selectedIndex and EBL.sorted and EBL.sorted[EBL.selectedIndex] then
      EBL:Remove(EBL.sorted[EBL.selectedIndex])
    elseif PlaySound then
      PlaySound("igMainMenuOptionCheckBoxOn")
    end
  end)

  -- Modal: block clicks on FriendsFrame while open
  f:SetScript("OnShow", function()
    if EBL.blocker then EBL.blocker:Show() end
    EBL:RefreshList()
  end)
  f:SetScript("OnHide", function()
    if EBL.blocker then EBL.blocker:Hide() end
  end)
end

function EBL:RefreshList()
  if not self.scroll then return end

  self.sorted = self:GetAllKeysSorted()
  local total = #self.sorted
  FauxScrollFrame_Update(self.scroll, total, VISIBLE_ROWS, ROW_HEIGHT)

  local offset = FauxScrollFrame_GetOffset(self.scroll)
  for i = 1, VISIBLE_ROWS do
    local idx = i + offset
    local row = self.rows[i]
    if idx <= total then
      row:Show()
      row.index = idx
      local key  = self.sorted[idx]
      local disp = EpochBlacklistDB.display[key] or key
      row.text:SetText(disp)

      if self.selectedIndex == idx then
        row.sel:Show()
        row.text:SetTextColor(1, .92, .2)
      else
        row.sel:Hide()
        row.text:SetTextColor(1, 1, 1)
      end
    else
      row:Hide()
    end
  end
end
