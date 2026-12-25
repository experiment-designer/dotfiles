# Awesome

## Window audio

Focus a window and press **Mod+A** (Super/Windows+A) to mute its current
playback streams. Press again to unmute. The notification names the affected
audio and reports whether matching used the window or the application.

For Alacritty terminals, Mod+A instead toggles a remembered mute for that
window's notification sounds, including application hooks, terminal bells,
and Awesome urgency cues. This works even when no sound is playing. `blip`
checks the originating `ALACRITTY_WINDOW_ID`/`WINDOWID` (or an explicit second
argument) using `xprop` before playing. Other terminal windows stay audible.
The setting survives Awesome reloads and disappears when the window closes.
This terminal mode controls `blip` notifications, not arbitrary media players
launched inside the terminal.

Requires `python3` and `pactl` (works with this machine's PipeWire PulseAudio
server). Matching uses an explicit X11 window ID first, then the window's
process and its children, preferring matching stream/window titles.
An explicit ID for another window is never selected.

When an app shares audio processes and does not expose matching window titles,
the fallback affects that application's current streams, potentially across
multiple windows. Browser title matching identifies the active tab; background
tabs may require the browser's own tab mute control. Newly created streams are
not tracked, and a silent window with no stream cannot be pre-muted.

## Network

The network capsule in the bar shows download and upload rates on the
default-route interface, then the ping time to 1.1.1.1, with packet loss beside
it when there is any. Every 10 seconds Awesome sends 10 pings to 1.1.1.1 and 10
to the router.

| Capsule colour | Internet ping |
|----------------|---------------|
| green | fine |
| amber, "slow" | 100 ms average, 50 ms jitter, or 10% loss |
| red, "congested" | 300 ms average or 30% loss |
| red, "offline" | no reply |

The tooltip also has the router's numbers: a clean router with a lossy internet
line means the trouble is upstream of the Wi-Fi.

Thresholds are at the top of `nethealth.lua`. `lua5.3 nethealth.lua` runs its
self-check.

## Red VM sessions

`red.lua`. Awesome polls every 5 seconds for `ssh` processes with a `red-*` host
and maps each to its window by `WINDOWID`.

- A tag shows the tenant's initial in red while one of its terminals runs
  `ssh red-<tenant>`, one letter per VM. The tag's tooltip names the host beside
  that window.
- While such a terminal has focus, awesome lets go of Mod+Return, Mod+j, Mod+k,
  Mod+h and Mod+l. Herdr on the VM answers them: a new pane, the next and the
  previous pane, narrower and wider (`~/dotfiles/red/herdr.toml`). Every other
  key stays with awesome: Mod+Shift+c closes the window and the session goes on.
- Mod+i switches the hand-over off and on, for a Red terminal that shares its
  tag with other windows.
