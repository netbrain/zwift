---
title: Video Routes
parent: Troubleshooting
nav_order: 5
---

# Video routes show a technical error

## Symptoms

- Zwift shows a technical error when you select **Video** in the route list
- `Log.txt` contains `Video decode context not supported on this hardware`

## Cause

Zwift checks for H.264 decoding through Direct3D 11 when you log in. In the container, wine provides this using
Vulkan Video, so your GPU driver needs to support `VK_KHR_video_decode_h264`.

## Solution

1. Make sure you are using the latest image
2. Use [`ZWIFT_LOG_DIR`](../../configuration/options/#zwift_log_dir) to access `Log.txt` and search for `VideoDecoderContext`:

   | Log message                               | Meaning                                                 |
   |-------------------------------------------|---------------------------------------------------------|
   | `hardware decode supported on '...'`      | The check passed                                        |
   | `device creation failed (0x887A0004)`     | Your driver doesn't expose Vulkan H.264 decoding        |
   | `CreateDXGIFactory1 failed`               | wine didn't find a usable Vulkan driver                 |

3. If the log shows `device creation failed` for `llvmpipe` even though your GPU supports Vulkan Video, the container
   can't open your GPU's render node. Run `ls -l /dev/dri` on the host. If `renderD*` is `0660` (e.g. Debian), add your
   user to the group that owns it, usually `render`, then log out and in again:

   ```bash
   sudo usermod -aG render "$USER"
   ```

   The container user gets the same groups as your host user, with both docker and podman. On podman this needs the
   `crun` runtime, since `runc` ignores `--group-add keep-groups`. This prints the runtime podman uses:

   {% raw %}

   ```bash
   podman info --format '{{ .Host.OCIRuntime.Name }}'
   ```

   {% endraw %}

## DXVK vs Wine Direct3D

### DXVK

- Off by default, turn it on with [`WINE_DISABLE_DXVK="0"`](../../configuration/options/#wine_disable_dxvk)
- Included through Winetricks

DXVK is much quicker at passing the frames than the native wine implementation, try it if video routes stutter at 1440p
or 4K. The only caveat is that you need a GPU and driver that support Vulkan 1.4. These are the minimum driver versions
for DXVK 3, from its [driver support](https://github.com/doitsujin/dxvk/wiki/Driver-support) page:

| Driver               | Minimum version |
|----------------------|-----------------|
| NVIDIA (proprietary) | 575.51.02       |
| NVIDIA (NVK)         | Mesa 25.1       |
| AMD (RADV)           | Mesa 25.0       |
| Intel (ANV)          | Mesa 25.1       |

### Going back to wined3d

If Zwift no longer starts, or video routes stopped working after turning DXVK on, set `WINE_DISABLE_DXVK` back to `1`.

Please also report it in the [issue tracker](https://github.com/netbrain/zwift/issues), with your GPU and driver.

## Related

- [GitHub issue #425](https://github.com/netbrain/zwift/issues/425)
