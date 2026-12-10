---
title: Black Window After Alt-Tab
parent: Troubleshooting
nav_order: 6
---

# Zwift stays black or minimized after Alt-Tab

## Symptoms

- Zwift minimizes when you switch to another window
- The Zwift window is black, or does not come back, when you return to it
- The Zwift log contains `FB resize: 0 x 0` followed by `resize: 1 x 1`

## Cause

In its own fullscreen mode, Zwift minimizes itself when it loses focus. Under wine the window then does not restore
correctly. The window manager cannot prevent this, because Zwift itself minimizes the window.

## Solution

Run Zwift in windowed mode, and let the window manager make the window fullscreen. Zwift then keeps its window when it loses
focus.

{: .note }
These steps are tested with Docker on KDE Plasma (Wayland session, Zwift in XWayland).

### Set Zwift to windowed mode

1. Close Zwift. Zwift overwrites its preferences file on exit.

2. Change the fullscreen setting in the preferences file. This command also makes a backup with the name `prefs.xml.bak`:

   ```bash
   docker run --rm --user 1000:1000 -v "zwift-${USER}:/data" alpine \
       sed -i.bak 's|<FULLSCREEN>1</FULLSCREEN>|<FULLSCREEN>0</FULLSCREEN>|' /data/prefs.xml
   ```

   If you use [`ZWIFT_RIDER`](../../configuration/options/#zwift_rider), replace `${USER}` with the rider name.

### Make the window fullscreen on KDE Plasma

1. Open **System Settings** and go to **Window Management** → **Window Rules**.
2. Add a new rule.
3. Set **Window class (application)** to **Substring Match** and enter `zwiftapp`.
4. Add the property **Fullscreen**, and set it to **Force** and **Yes**.
5. Apply the rule, and start Zwift.
