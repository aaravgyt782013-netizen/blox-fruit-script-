# LightCore

A small, dependency-free UI library for Roblox experiences **you own** — draggable
window, tabbed pages, toggles, sliders, buttons, dropdowns, keybinds, notifications
and save/restore of every control value.

Written in plain Luau with `Instance.new` only. No external modules, no remote
loader, nothing to `loadstring`.

![layout](https://img.shields.io/badge/roblox-luau-7a8cff) ![deps](https://img.shields.io/badge/dependencies-none-7a8cff)

---

## What this is — and what it isn't

**It is** a normal Roblox UI framework. Drop it into `StarterPlayerScripts` of a
place you own and it runs as an ordinary `LocalScript`. That means you can use it,
edit it, reskin it and ship it in your own game.

**It isn't** a cheat loader, and it doesn't run in other people's experiences.
There's no executor support, no `HttpGet`, no injection — a `LocalScript` only
executes in a place you have permission to publish to. That's a limitation of the
platform, not of this library.

It also isn't a Blox Fruits auto-farm. Grinding/ESP/teleport scripts aimed at a
live multiplayer game break the [Roblox Terms of Use](https://en.help.roblox.com/hc/en-us/articles/203312450-Cheating-and-Exploiting),
get accounts deleted, and are the usual delivery vehicle for cookie stealers. If
that's the goal, this repo won't get you there.

---

## Files

```
src/LightCore.lua            the library  -> ModuleScript named "LightCore"
src/DemoPanel.client.lua     a working demo panel -> LocalScript "DemoPanel"
default.project.json         optional Rojo project
```

## Install (Studio, no tooling)

1. Open your place in Roblox Studio.
2. In **Explorer**, go to `StarterPlayer > StarterPlayerScripts`.
3. Insert a **ModuleScript**, name it `LightCore`, and paste in `src/LightCore.lua`.
4. Insert a **LocalScript**, name it `DemoPanel`, and paste in `src/DemoPanel.client.lua`.
5. Press **Play**. The panel appears in the middle of the screen; `RightShift` hides it.

## Install (Rojo)

```bash
rojo serve            # then connect from the Rojo Studio plugin
```

`default.project.json` maps `src/LightCore.lua` to a ModuleScript and
`src/DemoPanel.client.lua` to a LocalScript under `StarterPlayerScripts`.

---

## Quick start

```lua
local LightCore = require(script.Parent.LightCore)

local window = LightCore.newWindow({
    Title = "My Panel",
    Subtitle = "v0.1",
    Size = UDim2.fromOffset(600, 410),
    ToggleKey = Enum.KeyCode.RightShift,   -- optional
})

local tab = window:Tab("Main")

tab:Section("Movement")

tab:Toggle({
    Name = "Sprint",
    Default = false,
    Callback = function(enabled)
        print("sprint:", enabled)
    end,
})

tab:Slider({
    Name = "Walk speed",
    Min = 8, Max = 32, Default = 16, Step = 1, Suffix = " ws",
    Callback = function(value)
        print("speed:", value)
    end,
})
```

---

## API

### `LightCore.newWindow(options)`

| option | type | default | notes |
| --- | --- | --- | --- |
| `Title` | string | `"LightCore"` | shown in the title bar |
| `Subtitle` | string | `"v1.0"` | small text, right of the title |
| `Size` | `UDim2` | `580x400` | initial window size |
| `ToggleKey` | `Enum.KeyCode` | `RightShift` | show/hide shortcut |

Returns a **Window**.

### Window

| member | description |
| --- | --- |
| `:Tab(name)` | creates (or returns) a tab; the first one is selected automatically |
| `:SelectTab(name)` | switch tabs programmatically |
| `:SetVisible(bool)` / `:IsOpen` | show or hide the whole panel |
| `:SetMinimized(bool)` | collapse to just the title bar |
| `:SetToggleKey(keyCode)` | rebind the show/hide key at runtime |
| `:Notify(text, duration?)` | toast at the bottom of the screen |
| `:SaveConfig()` | all control values as a plain table |
| `:LoadConfig(table)` | apply a previously saved table |
| `:Destroy()` | remove the GUI and disconnect the keybind |
| `.Root`, `.Body`, `.Content`, `.ScreenGui` | underlying instances, if you need them |

### Tab

`Section(title)`, `Label(text)`, and the controls below. Controls return a handle
with `:Get()`, `:Set(value)` and `:OnChanged(fn)`.

```lua
local control = tab:Toggle{ Name = "Sprint", Default = false }
control:Set(true)                       -- turns the toggle on, fires its Callback
print(control:Get())                    -- true
control:OnChanged(function(value) ... end)
```

| control | options |
| --- | --- |
| `:Toggle` | `Name`, `Default`, `Callback` |
| `:Slider` | `Name`, `Min`, `Max`, `Default`, `Step`, `Suffix`, `Callback` |
| `:Button` | `Name`, `Callback` |
| `:Dropdown` | `Name`, `Options` (array), `Default`, `Callback` |
| `:Keybind` | `Name`, `Default` (`Enum.KeyCode`), `Callback` |

Blocks can be called with `{}` sugar (`tab:Toggle{ Name = "x" }`) or a table
variable (`tab:Toggle({ Name = "x" })`) — both are used in the demo.

### Config round-trip

```lua
-- whenever
local saved = window:SaveConfig()       -- { [tabName] = { [controlName] = value } }

-- later, same session
window:LoadConfig(saved)
```

`LoadConfig` calls each control's `Set`, so callbacks fire and the world updates —
good for presets. Values are plain Lua (numbers, booleans, strings), so the table
can be serialised. Persisting across sessions needs server-side storage
(`DataStoreService` via a `RemoteFunction`); a `LocalScript` can't write DataStores.

### Theming

Edit `LightCore.Theme` **before** creating the window:

```lua
LightCore.Theme.Accent = Color3.fromRGB(120, 220, 170)
LightCore.Theme.Background = Color3.fromRGB(12, 16, 20)
local window = LightCore.newWindow({ Title = "Mint" })
```

Colours are read at creation time, so changes after `newWindow` won't affect
widgets that already exist.

---

## What's in the demo

| tab | contents |
| --- | --- |
| **Player** | Sprint toggle (1.75x), walk-speed slider 8–32, Respawn, Teleport to spawn |
| **Camera** | field-of-view slider 40–110, reset button |
| **Interface** | rebindable show/hide key, preset dropdown that resizes the window, toast test, save/restore layout |

Everything in it is client-side and works in any place you can publish to.

---

## Notes

- **Not exploiter-compatible on purpose.** No `HttpGet`, no `loadstring`, no
  `getgenv`, no executor globals. If a tutorial tells you to paste this into an
  executor, that tutorial is about someone else's place, not yours.
- **Mobile works.** Dragging handles `Touch`, and the slider accepts touch input.
- **No `game.Players.LocalPlayer` assumptions outside `newWindow`** — the library
  only needs `PlayerGui`, so it can also be driven from a `ScreenGui` you create
  yourself if you prefer.
