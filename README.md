# Epoch Blacklist

Lightweight blacklist for WotLK 3.3.5a, primarily made for **Project Epoch**. Adds a **Blacklist** button to the Friends window and a small modal panel to manage names. Warns when a blacklisted player whispers you or is in your party/raid. Includes chat right‑click integration and red X icons on party/raid frames.

**Author:** Dahlish • **License:** MIT • **Version:** 1.3.7

## Features
- Modal GUI with add/remove names
- Raid warning (private) on blacklisted players (and sound toggle via `/ebl toggle`) and on whisper or group.
- “Add to EpochBlacklist” on player dropdowns.

## Install
Place the folder like this:
```
Interface/
  AddOns/
    EpochBlacklist/
      EpochBlacklist.toc
      Core.lua
      UI.lua
      Menu.lua
      Icons.lua
```

## Usage
- Friends → **Blacklist** → type a name → **Add**.
- Select a row → **Remove Selected**; **Clear All** wipes the list.
- Right‑click a player name in chat → **Add to EpochBlacklist**.

### Slash commands
```
/ebl add <name>
/ebl remove <name>
/ebl list
/ebl toggle
/ebl ui
/ebl repair
```

## Notes
- Names are matched case-insensitively; display uses proper case.
- The blacklist panel is modal and blocks clicks on the Friends list behind it.

## License
MIT. See `LICENSE`
