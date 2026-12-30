# ROG Ally Z1E - CachyOS Handheld - Frame Rate Limit Workaround for Game Mode

**Problem:** In game mode the frame rate limit set by the user was not
respected, the screen stayed at 120 Hz, draining the battery fast.

**Fix:** Game mode is now capped at 60 Hz. With this workaround active, 60
cannot be exceeded: the screen stays at 60 Hz and gamescope can no longer
switch it back to 120 Hz. All changes live in your home folder, no system
files touched, and system updates won't remove them.

The fix can be applied in two ways: **automated** (a script sets everything
up for you) or **manual** (create the four files yourself). Both result in
the same setup.

## Automated

The file `rog-ally-60hz-workaround.sh` applies the fix for you.
In a terminal, go to the folder where you saved it and run:

```
chmod +x rog-ally-60hz-workaround.sh
./rog-ally-60hz-workaround.sh
```

Then pick **Install** or **Remove** from the menu. Picking Remove undoes the
fix completely.

## Manual

**All four files below must be created, no existing file is edited or
replaced.** (The stock game-mode script `/usr/lib/steamos/gamescope-session`
is left untouched.)

### 1. Create file: `~/.config/systemd/user/gamescope-session.service.d/override.conf`

Makes game mode start through the wrapper below instead of the stock script.

```ini
[Service]
ExecStart=
ExecStart=%h/.local/lib/gamescope-session-60hz
```

### 2. Create file: `~/.local/lib/gamescope-session-60hz` (make executable: `chmod +x`)

Wrapper that puts the shim directory first on PATH, so the session's
`exec gamescope` finds the shim instead of the real binary.

```bash
#!/bin/bash
export PATH="$HOME/.local/lib/gamescope-shim:$PATH"
exec /usr/lib/steamos/gamescope-session "$@"
```

### 3. Create file: `~/.local/lib/gamescope-shim/gamescope` (make executable: `chmod +x`)

The shim: runs the real gamescope with `-r 60`, which pins the panel to
1920x1080@60Hz at startup.

```bash
#!/bin/bash
exec /usr/bin/gamescope -r 60 "$@"
```

### 4. Create file: `~/.config/gamescope/scripts/no-dynamic-refresh.lua`

Stops gamescope's "dynamic refresh" logic from force-switching the panel back
to 120 Hz a few seconds after startup.

```lua
local kd = gamescope.config.known_displays
if kd and kd.rogally_lcd then
    kd.rogally_lcd.dynamic_refresh_rates = nil
end
```

## Check it works

Game mode should now run capped at 60 Hz.

```
journalctl --user -u gamescope-session.service | grep "selecting mode"
```

Should show only `1920x1080@60Hz`, never 120 Hz. In-game, fps will never
exceed 60.

## Undo (manual method)

```
rm -rf ~/.config/systemd/user/gamescope-session.service.d \
       ~/.local/lib/gamescope-session-60hz \
       ~/.local/lib/gamescope-shim \
       ~/.config/gamescope/scripts/no-dynamic-refresh.lua
systemctl --user daemon-reload
```

Then restart game mode. (If you used the script, run it again and pick
Remove instead.)
