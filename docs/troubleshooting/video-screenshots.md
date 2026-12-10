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

## Limit the memory of the container

A memory limit is a second safety net. If Zwift uses too much memory, the container stops instead of the whole desktop. Add
this line to your [configuration file](../../configuration/options/#configuration-file):

```bash
CONTAINER_EXTRA_ARGS=(--memory=6g --memory-swap=8g)
```

In our tests Zwift used about 3 GB during a ride. The `--memory-swap` value is the total of RAM and swap, so this example
allows 6 GB of RAM and 2 GB of swap.

{: .warning }
If Zwift reaches the limit, it closes immediately and you can lose the current ride.

## Related

- [GitHub issue #75](https://github.com/netbrain/zwift/issues/75)
- [GitHub issue #26](https://github.com/netbrain/zwift/issues/26)
- [GitHub issue #438](https://github.com/netbrain/zwift/issues/438)
