# MoonUI

A small Roblox UI library with a WindUI-style API.

## Load

```lua
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/YOUR_NAME/YOUR_REPO/main/MoonUI.lua"))()
```

In your own game you can instead put `MoonUI.lua` in a ModuleScript and `require` it.

## Quick start

```lua
local Window = Library:CreateWindow({ Title = "Moon HUB", Version = "v1.0.0" })
local Tab = Window:Tab({ Title = "Main", Icon = "home" })
local Section = Tab:Section({ Title = "General" })

Section:Toggle({ Title = "Enabled", Value = false, Callback = function(on) print(on) end })
```

See `example.lua` for every element.

## API

| Call | Options | Returns / methods |
|---|---|---|
| `Library:CreateWindow` | `Title, Subtitle, Version, Icon, Size, ToggleKey, Name` | Window |
| `Library:Notify` | `Title, Content, Duration, Force` | |
| `Library:AddIcons` | `{ name = {assetId, x, y} }` | |
| `Window:Tab` | `Title, Icon` | Tab |
| `Window` | | `SelectTab, Open, Hide, SetScale, SetToggleKey, SetSubtitle, Copy, OnDestroy, Destroy` |
| `Tab:Section` | `Title` | Section |

Elements work on a Tab or a Section:

| Element | Options | Methods |
|---|---|---|
| `Toggle` | `Title, Desc, Value, Callback` | `Set, Get` |
| `Button` | `Title, Desc, ButtonText, Callback` | |
| `Slider` | `Title, Desc, Step, Value = {Min, Max, Default}, Callback` | `Set, Get` |
| `Dropdown` | `Title, Desc, Values, Value, Multi, Callback` | `Select, Get, Refresh` |
| `Input` | `Title, Desc, Value, Placeholder, Callback` | `Set, Get` |
| `Keybind` | `Title, Desc, Value, Callback, Changed` | `Set, Get` |
| `Paragraph` | `Title, Desc` | |
| `Divider` | `Title` | |

All of these except `Divider` also have `SetTitle, SetDesc, Destroy`.

Home cards (Tab only): `Welcome`, `Stats`, `GameInfo`, `Status`, `Community`.

## Icons

Pass a built-in name, an asset id number, or an `rbxassetid://` string. Each entry in an icon table is `{ spritesheetAssetId, x, y }` with 48x48 cells.

## Credits

Icons: [Lucide](https://lucide.dev) (ISC), spritesheets from latte-soft/lucide-roblox (MIT).
