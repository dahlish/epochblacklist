-- EpochBlacklist - Chat right-click menu (dedup + fallback)
local EBL = EpochBlacklist
if not EBL then return end

local injected = false
local TARGET_MENUS = { "FRIEND", "PLAYER", "PARTY", "RAID_PLAYER", "CHAT_ROSTER", "GUILD" }

local function Contains(tbl, val) for _, v in ipairs(tbl or {}) do if v == val then return true end end return false end

function EBL:InjectChatMenus()
  if injected then return end

  if UnitPopupButtons and UnitPopupMenus then
    -- Preferred: define a real menu entry (no duplicates)
    UnitPopupButtons["EBL_ADD"] = { text = "Add to EpochBlacklist", dist = 0 }
    for _, menu in ipairs(TARGET_MENUS) do
      local list = UnitPopupMenus[menu]
      if list and not Contains(list, "EBL_ADD") then table.insert(list, "EBL_ADD") end
    end
    hooksecurefunc("UnitPopup_OnClick", function(self)
      if self.value ~= "EBL_ADD" then return end
      local dd = UIDROPDOWNMENU_INIT_MENU
      local name = dd and (dd.name or (dd.unit and UnitName(dd.unit)))
      if name and name ~= "" then EBL:Add(name) end
    end)
    injected = true
    return
  end

  -- Fallback: inject per-dropdown with guard
  if type(UnitPopup_ShowMenu) == "function" then
    hooksecurefunc("UnitPopup_ShowMenu", function(dropdown, which, unit, name)
      if not dropdown or dropdown.EBLInjected then return end
      dropdown.EBLInjected = true
      local info = UIDropDownMenu_CreateInfo()
      info.text = "Add to EpochBlacklist"
      info.notCheckable = 1
      info.func = function()
        local nm = name or (dropdown.name) or (unit and UnitName(unit))
        if nm and nm ~= "" then EBL:Add(nm) end
      end
      UIDropDownMenu_AddButton(info, 1)
    end)
    injected = true
  end
end
