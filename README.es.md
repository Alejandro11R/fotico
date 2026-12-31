# fotico

[English](README.md)

Toma una captura y se queda en la esquina como una tarjeta pequeña. Arrástrala a un chat, al navegador o a una carpeta. Para Hyprland, Sway, niri y otros escritorios Wayland.

![La tarjeta en una esquina, con sus botones](assets/fotico.webp)

- **Arrástrala** a cualquier ventana, o hazle clic para abrirla.
- **Pasa el mouse** para editar, copiar, mandar al celular, borrar o cerrar.
- Se va sola a los 6 segundos y no sale en la siguiente captura.
- Al cerrarse, el programa termina: no gasta memoria mientras no lo usas.

## Instalar

Necesitas [Quickshell](https://quickshell.org), `grim`, `slurp` y Python 3.11 o superior. Para copiar, `wl-clipboard`.

Opcionales: `satty` o `swappy` para editar, y [LocalSend](https://localsend.org) para mandar al celular.

```bash
git clone https://github.com/Alejandro11R/fotico.git
cd fotico
./install.sh
```

Se instala en tu usuario, sin sudo. Para quitarlo: `./install.sh --remove`.

## Usar

```bash
fotico area         # eliges una zona
fotico screen       # la pantalla donde estás
fotico window       # la ventana activa (Hyprland y Sway)
fotico show ARCHIVO # solo la tarjeta, para una imagen que ya tienes
```

Ponlo en una tecla. Si el atajo no lo encuentra, escribe `~/.local/bin/fotico`.

```ini
# hyprland.conf (versiones anteriores de Hyprland)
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
// niri, dentro de binds { }
Print { spawn "fotico" "area"; }
```

¿Ya usas otro programa de capturas? Consérvalo y pásale la imagen a `fotico show ARCHIVO`. Corre `fotico hide` antes de la siguiente.

## A tu manera

Copia [`config.example.toml`](config.example.toml) a `~/.config/fotico/config.toml`: esquina, tamaño, tiempo, botones, programas y colores. Puede tomar los colores de pywal, o de cualquier JSON con `background` y `foreground`.

## Conviene saber

- Necesita un escritorio con layer shell. GNOME no lo tiene.
- Probado en Sway. El código para Hyprland y niri sigue lo que cada uno informa, pero `fotico` todavía no se ha probado en niri. Si lo pruebas, [cuéntame cómo te fue](https://github.com/Alejandro11R/fotico/issues).

Sale de [Remanso](https://github.com/Alejandro11R/remanso), un escritorio Hyprland para equipos modestos, que ya trae la suya.

Licencia: [GPL-3.0](LICENSE).
