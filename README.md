# fotico

[Español](README.es.md)

Take a screenshot and it stays in the corner as a small card. Drag it to a chat, the browser or a folder. For Hyprland, Sway, niri and other Wayland desktops.

![The card in a corner, with its buttons](assets/fotico.webp)

- **Drag it** to any window, or click it to open it.
- **Hover it** to edit, copy, send to your phone, delete or close it.
- It leaves on its own after 6 seconds, and does not show up in the next screenshot.
- When it closes, the program ends: it uses no memory while you are not using it.

## Install

You need [Quickshell](https://quickshell.org), `grim`, `slurp` and Python 3.11 or newer. `wl-clipboard` is needed to copy.

Optional: `satty` or `swappy` to edit, and [LocalSend](https://localsend.org) to send to your phone.

```bash
git clone https://github.com/Alejandro11R/fotico.git
cd fotico
./install.sh
```

It installs to your user, without sudo. To remove it: `./install.sh --remove`.

## Use

```bash
fotico area         # pick an area
fotico screen       # the screen you are on
fotico window       # the active window (Hyprland and Sway)
fotico show FILE    # only the card, for a picture you already have
```

Put it on a key. If the shortcut does not find it, write `~/.local/bin/fotico`.

```ini
# hyprland.conf (older versions of Hyprland)
bind = , Print, exec, fotico area
```

```lua
-- Hyprland, Lua
hl.bind("Print", hl.dsp.exec_cmd("fotico area"))
```

```
# Sway
bindsym Print exec fotico area
```

```
// niri, inside binds { }
Print { spawn "fotico" "area"; }
```

Do you already use another screenshot program? Keep it, and give the picture to `fotico show FILE`. Run `fotico hide` before the next one.

## Make it yours

Copy [`config.example.toml`](config.example.toml) to `~/.config/fotico/config.toml`: corner, size, time, buttons, programs and colours. It can take the colours from pywal, or from any JSON with `background` and `foreground`.

## Good to know

- It needs a desktop with layer shell. GNOME does not have it.
- Tested in Sway. The code for Hyprland and niri follows what each one reports, but `fotico` has not been tried on niri yet. If you do, [tell me how it went](https://github.com/Alejandro11R/fotico/issues).

It comes from [Remanso](https://github.com/Alejandro11R/remanso), a Hyprland desktop for modest computers, which already has its own.

License: [GPL-3.0](LICENSE).
