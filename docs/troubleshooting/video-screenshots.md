---
title: Video Screenshots Crash
parent: Troubleshooting
nav_order: 4
---

# Video screenshots make Zwift crash

## Symptoms

- Zwift freezes or crashes during a ride
- Crashes often occur when receiving awards or achievements
- More common on AMD/Radeon GPUs
- Memory usage keeps growing during a ride until the whole desktop freezes

## Solution

Disable video screenshots in Zwift settings:

1. Open Zwift
2. Go to **Settings** (menu icon in bottom left)
3. Disable **Video Screenshots**

Or set [`ZWIFT_NO_VIDEO_CAPTURE="1"`](../../configuration/options/#zwift_no_video_capture) to turn the setting off every time
Zwift starts.

## Related

- [GitHub issue #75](https://github.com/netbrain/zwift/issues/75)
- [GitHub issue #26](https://github.com/netbrain/zwift/issues/26)
- [GitHub issue #438](https://github.com/netbrain/zwift/issues/438)
