---
title: Configuration Options
parent: Configuration
nav_order: 1
---

# Configuration Options

## Usage

Environment variables are used as configuration options. They can either be passed on the commandline or in a config file that
is sourced by the zwift script.

### Commandline

The zwift script uses environment variables passed on the commandline.

```console
foo@bar:~$ # examples using the commandline
foo@bar:~$ DONT_UPDATE="1" zwift # prevent script and image updates
foo@bar:~$ DRYRUN="1" zwift # print the underlying container run command and exit
foo@bar:~$ DONT_UPDATE="1" DRYRUN="1" zwift # combine the previous two options
foo@bar:~$ INTERACTIVE="1" zwift # run in the foreground and set entrypoint to bash for debugging
foo@bar:~$ CONTAINER_TOOL="docker" zwift # launch zwift with docker even if podman is installed
foo@bar:~$ CONTAINER_EXTRA_ARGS="--cpus=1.5" zwift # pass --cpus=1.5 to docker/podman
foo@bar:~$ ZWIFT_RIDER="fred" zwift # perfect if your neighbor Fred wants to try zwift
foo@bar:~$ NETWORKING="host" zwift # use host networking which is needed for Wi-Fi enabled trainers
foo@bar:~$ WINE_EXPERIMENTAL_WAYLAND="1" zwift # start zwift using Wayland instead of XWayland
```

### Configuration file

You can persist configuration options by creating a file. The zwift script will automatically load environment variables from
these files, if present:

- `$HOME/.config/zwift/config`
- `$HOME/.config/zwift/$ZWIFT_RIDER-config` (`ZWIFT_RIDER` defaults to `$USER`)

```bash
# example configuration file
ZWIFT_USERNAME='user@mail.com'
ZWIFT_WORKOUT_DIR="$(xdg-user-dir DOCUMENTS)/Zwift/Workouts"
ZWIFT_LOG_DIR="$(xdg-user-dir DOCUMENTS)/Zwift/Logs"
ZWIFT_SCREENSHOTS_DIR="$(xdg-user-dir PICTURES)/Zwift"
NETWORKING="host"
ZWIFT_OVERRIDE_GRAPHICS="1"
CONTAINER_EXTRA_ARGS=(-e XCURSOR_SIZE=48 --cpus=1.5)
```

## List of Environment Variables

These environment variables can be used to alter the execution of the zwift bash script.

### Overview

| Key                                                       | Default value              | Description                                         |
|:----------------------------------------------------------|:---------------------------|:----------------------------------------------------|
| [`DEBUG`](#debug)                                         | `0`                        | Enable `set -x` for all scripts                     |
| [`VERBOSITY`](#verbosity)                                 | `1`                        | Configure how much output should be shown           |
| [`ZWIFT_RIDER`](#zwift_rider)                             | `$USER`                    | Select a rider profile to avoid conflicts           |
| [`IMAGE`](#image)                                         | `docker.io/netbrain/zwift` | The image to use                                    |
| [`VERSION`](#version)                                     | `latest`                   | The image version/tag to use                        |
| [`SCRIPT_VERSION`](#script_version)                       | `master`                   | The `zwift.sh` script version to use                |
| [`DEFERRED_UPDATE`](#deferred_update)                     | `0`                        | If set to `1`, update after Zwift has launched      |
| [`DONT_UPDATE`](#dont_update)                             | `0`                        | If set to `1`, don't update script or image         |
| [`DONT_CLEAN`](#dont_clean)                               | `0`                        | If set to `1`, don't clean up previous images       |
| [`DRYRUN`](#dryrun)                                       | `0`                        | If set to `1`, only print the container run command |
| [`INTERACTIVE`](#interactive)                             | `0`                        | If set to `1`, attach to the container terminal     |
| [`CONTAINER_TOOL`](#container_tool)                       | `podman`                   | Set the container tool: `podman` or `docker`        |
| [`CONTAINER_EXTRA_ARGS`](#container_extra_args)           |                            | Extra arguments to pass to podman/docker            |
| [`ZWIFT_USERNAME`](#zwift_username)                       |                            | Zwift username. If set, login automatically         |
| [`ZWIFT_PASSWORD`](#zwift_password)                       |                            | Zwift password.                                     |
| [`ZWIFT_WORKOUT_DIR`](#zwift_workout_dir)                 |                            | Set the workouts directory location                 |
| [`ZWIFT_ACTIVITY_DIR`](#zwift_activity_dir)               |                            | Set the activities directory location               |
| [`ZWIFT_LOG_DIR`](#zwift_log_dir)                         |                            | Set the logs directory location                     |
| [`ZWIFT_SCREENSHOTS_DIR`](#zwift_screenshots_dir)         |                            | Set the screenshots directory location              |
| [`ZWIFT_OVERRIDE_GRAPHICS`](#zwift_override_graphics)     | `0`                        | If set to `1`, override the zwift graphics profiles |
| [`ZWIFT_OVERRIDE_RESOLUTION`](#zwift_override_resolution) |                            | If set, change the game resolution                  |
| [`ZWIFT_FG`](#zwift_fg)                                   | `0`                        | If set to `1`, run the container in the foreground  |
| [`ZWIFT_NO_GAMEMODE`](#zwift_no_gamemode)                 | `0`                        | If set to `1`, don't run game mode                  |
| [`ZWIFT_NO_VIDEO_CAPTURE`](#zwift_no_video_capture)       | `0`                        | If set to `1`, disable video screenshots            |
| [`WINE_EXPERIMENTAL_WAYLAND`](#wine_experimental_wayland) | `0`                        | If set to `1`, use native Wayland                   |
| [`WINE_DISABLE_EGL`](#wine_disable_egl)                   | `0`                        | If set to `1`, use GLX instead of EGL               |
| [`NETWORKING`](#networking)                               | `bridge`                   | Sets the type of container networking to use        |
| [`VGA_DEVICE_FLAG`](#vga_device_flag)                     |                            | Override container GPU/device flags                 |
| [`PRIVILEGED_CONTAINER`](#privileged_container)           | `0`                        | If set to `1`, run the container in privileged mode |
| [`DISABLE_BLUETOOTH`](#disable_bluetooth)                 | `1`                        | If set to `1`, disable bluetooth in the container   |

---

### `DEBUG`

If enabled, echo all bash commands in the terminal (enables `set -x` for all scripts).

| Item              | Description               |
|:------------------|:--------------------------|
| Allowed values    | `0` - Disable debug mode. |
|                   | `1` - Enable debug mode.  |
| Default value     | `0`                       |
| Commandline usage | `DEBUG="1" zwift`         |
| Config file usage | :x:                       |

{: .warning }
If DEBUG is enabled, your username and password will be printed in the console in plain text. Before copy-pasting the zwift
script output into for example an issue, make sure to censor your zwift username and password! If ZWIFT_FG is enabled, you
should also remove the contents of the authentication token before sharing the output.

---

### `VERBOSITY`

Set the verbosity level. The output shown by the zwift scripts depends on this setting.

| Item              | Description                                                                   |
|:------------------|:------------------------------------------------------------------------------|
| Allowed values    | `0` - Show ok, warning and error messages.                                    |
|                   | `1` - Show ok, warning, error and info messages.                              |
|                   | `2` - Show ok, warning, error and info messages. Also show timestamps.        |
|                   | `3` - Show ok, warning, error, info and debug messages. Also show timestamps. |
| Default value     | `1`                                                                           |
| Commandline usage | `VERBOSITY="3" zwift`                                                         |
| Config file usage | `VERBOSITY="3"`                                                               |

{: .note }
Questions where user input is required are always shown, regardless of the verbosity level.

---

### `ZWIFT_RIDER`

Select a rider profile to avoid configuration conflicts. Especially useful if you want to be able to use multiple zwift accounts
on a single linux user account, for example on a shared or kiosk PC.

- Used in sourcing the configuration file `$HOME/.config/zwift/$ZWIFT_RIDER-config`.
- Used in creating the zwift volume `zwift-$ZWIFT_RIDER`.
- Used in naming the container `zwift-$ZWIFT_RIDER`.
- Used in looking up the rider graphics config file `$HOME/.config/zwift/$ZWIFT_RIDER-graphics.txt`.

| Item              | Description                |
|:------------------|:---------------------------|
| Allowed values    | string                     |
| Default value     | `$USER`                    |
| Commandline usage | `ZWIFT_RIDER="fred" zwift` |
| Config file usage | :x:                        |

{: .important }
In older versions of the zwift script, the rider profile was selected by overriding the `USER` environment variable
(`USER="fred" zwift`). This no longer works with rootless podman 5.x: podman/crun resolve `$USER` to a real account on the host,
and the container fails to start if no such account exists (`setgroups: Invalid argument`). Use `ZWIFT_RIDER` instead, it keeps
`$USER` intact. `USER="fred" zwift` still selects the `fred` profile (because `ZWIFT_RIDER` defaults to `$USER`), so existing
setups keep working where the container tool allows it.

#### Example: Two Zwift users sharing a single Linux user account

- Fred and Bob both want to run Zwift on the same linux user account.

- The `$HOME/.config/zwift/config` file could look like:

  ```bash
  ZWIFT_USERNAME='bob@mail.com'
  ZWIFT_PASSWORD='the password for bob'
  NETWORKING="host"
  ZWIFT_OVERRIDE_GRAPHICS="1"
  ```

- The `$HOME/.config/zwift/fred-config` file could look like:

  ```bash
  ZWIFT_USERNAME='fred@mail.com'
  ZWIFT_PASSWORD='the password for fred'
  ```

  Running `ZWIFT_RIDER="fred" zwift` will first load the `config` file and then the `fred-config` file. The values in the
  `fred-config` file will overwrite the values in the `config` file. So the zwift script will use Fred's username and password,
  and store Fred's game data in the `zwift-fred` volume.

---

### `IMAGE`

See also [`VERSION`](#version), [`DONT_UPDATE`](#dont_update).

Specify which container image to use.

| Item              | Description                     |
|:------------------|:--------------------------------|
| Allowed values    | string                          |
| Default value     | `docker.io/netbrain/zwift`      |
| Commandline usage | `IMAGE="localhost/zwift" zwift` |
| Config file usage | `IMAGE="localhost/zwift"`       |

{: .important }
When using a local image, you should also set `DONT_UPDATE="1"` to prevent the zwift script from trying to pull the image.

---

### `VERSION`

See also [`IMAGE`](#image), [`DONT_UPDATE`](#dont_update).

Specify which container image version/tag to use. This can be useful to pin the image to a specific Zwift version.

| Item              | Description                |
|:------------------|:---------------------------|
| Allowed values    | string                     |
| Default value     | `latest`                   |
| Commandline usage | `VERSION="v1.110.2" zwift` |
| Config file usage | `VERSION="v1.110.2"`       |

{: .warning }
Pinning to a specific image version may result in Zwift failing to launch. Only use this option if you have a good reason.

---

### `SCRIPT_VERSION`

See also [`DONT_UPDATE`](#dont_update).

Pin the `zwift.sh` script to a specific version.

| Item              | Description                                |
|:------------------|:-------------------------------------------|
| Allowed values    | `master` - Use the latest version.         |
|                   | `commit hash` - Pin to a specific version. |
| Default value     | `master`                                   |
| Commandline usage | `SCRIPT_VERSION="cd50c7" zwift`            |
| Config file usage | `SCRIPT_VERSION="cd50c7"`                  |

- To find the commit hashes, look at the zwift script git history on github at:
  <https://github.com/netbrain/zwift/commits/master/src/zwift.sh>.
- When using a commit hash, it is enough to specify the first 6 characters. For example to pin to commit
  `cd50c7454268a9bfa5de0e6615eb43b9e080b9b2` it is enough to set `SCRIPT_VERSION="cd50c7"`.

{: .warning }
Pinning to a specific image version may result in Zwift failing to launch. Only use this option if you have a good reason.

---

### `DEFERRED_UPDATE`

See also [`DONT_UPDATE`](#dont_update), [`ZWIFT_FG`](#zwift_fg), [`INTERACTIVE`](#interactive).

If set to `1`, check for updated `zwift.sh` script and pull for a new image version after Zwift has launched. The update will
be performed in the background while Zwift is running.

How it works:

- In the default case, updates are done before Zwift is launched, this can take a bit of time.
- If the `DEFERRED_UPDATE` configuration option is set to 1, updates are done at script exit.
  - If Zwift is launched in the background (default, `ZWIFT_FG=0`), updates are done while Zwift is running.
  - If Zwift is launched in the foreground (`ZWIFT_FG=1` or `INTERACTIVE=1`), updates are done after Zwift has exited.

| Item              | Description                         |
|:------------------|:------------------------------------|
| Allowed values    | `0` - Update before starting Zwift. |
|                   | `1` - Update after launching Zwift. |
| Default value     | `0`                                 |
| Commandline usage | `DEFERRED_UPDATE="1" zwift`         |
| Config file usage | `DEFERRED_UPDATE="1"`               |

{: .note}
If netbrain/zwift is installed system wide, root privileges are required to update the script. The popup asking for the root
password may therefore appear while Zwift has already started if background updates are enabled.

---

### `DONT_UPDATE`

See also [`IMAGE`](#image), [`VERSION`](#version), [`SCRIPT_VERSION`](#script_version), [`DONT_CLEAN`](#dont_clean).

If set to `1`, don't check for updated `zwift.sh` script and don't pull for a new image version (implies `DONT_CLEAN=1`).

| Item              | Description                                               |
|:------------------|:----------------------------------------------------------|
| Allowed values    | `0` - Check for updated script and container image.       |
|                   | `1` - Don't check for updated script and container image. |
| Default value     | `0`                                                       |
| Commandline usage | `DONT_UPDATE="1" zwift`                                   |
| Config file usage | `DONT_UPDATE="1"`                                         |

{: .important }
Prefer pinning the zwift script to a specific version using `SCRIPT_VERSION="..."` instead of using `DONT_UPDATE="1"`.

{: .important }
Prefer pinning the container image to a specific version using `VERSION="..."` instead of using `DONT_UPDATE="1"`.

{: .warning }
Not updating the script or container image may result in Zwift failing to launch. Only use this option if you have a good
reason.

---

### `DONT_CLEAN`

See also [`DONT_UPDATE`](#dont_update).

If clean up is enabled, old tags of the netbrain/zwift image and all dangling image layers are removed after pulling for a new
image version. To skip the clean up procedure, set `DONT_CLEAN` to `1`.

| Item              | Description                                                 |
|:------------------|:------------------------------------------------------------|
| Allowed values    | `0` - Clean up previous image versions after pulling.       |
|                   | `1` - Don't clean up previous image versions after pulling. |
| Default value     | `0`                                                         |
| Commandline usage | `DONT_CLEAN="1" zwift`                                      |
| Config file usage | `DONT_CLEAN="1"`                                            |

---

### `DRYRUN`

See also [`VERBOSITY`](#verbosity).

If set to `1`, perform a dry-run instead of taking real actions:

- Check for new `zwift.sh` script version, but don't update to the new version.
- Don't pull the latest container image, instead print the pull command.
- Find old image versions, but don't remove them, instead print the cleanup command.
- Print the full container run command and exit without launching Zwift.

| Item              | Description                                                    |
|:------------------|:---------------------------------------------------------------|
| Allowed values    | `0` - Launch Zwift.                                            |
|                   | `1` - Instead of launching Zwift, print the container command. |
| Default value     | `0`                                                            |
| Commandline usage | `DRYRUN="1" zwift`                                             |
| Config file usage | `DRYRUN="1"`                                                   |

{: .note }
The container command is also printed when the verbosity level is set to at least 3.

---

### `INTERACTIVE`

If set to `1`, launch the Zwift container in interactive mode. Instead of starting Zwift, the terminal will attach to the
container bash. This option will launch the container interactively with `-it` and use `--entrypoint bash` for debugging.

| Item              | Description                                                          |
|:------------------|:---------------------------------------------------------------------|
| Allowed values    | `0` - Launch Zwift.                                                  |
|                   | `1` - Instead of launching Zwift, connect to the container terminal. |
| Default value     | `0`                                                                  |
| Commandline usage | `INTERACTIVE="1" zwift`                                              |
| Config file usage | `INTERACTIVE="1"`                                                    |

---

### `CONTAINER_TOOL`

Configure which container tool to use.

| Item              | Description                                         |
|:------------------|:----------------------------------------------------|
| Allowed values    | `podman` - Use podman as container tool.            |
|                   | `docker` - Use docker as container tool.            |
| Default value     | `podman` - If installed.                            |
|                   | `docker` - If podman is not installed.              |
| Commandline usage | `CONTAINER_TOOL="docker" zwift`                     |
| Config file usage | `CONTAINER_TOOL="docker"`                           |

---

### `CONTAINER_EXTRA_ARGS`

See also [Script Arguments](../arguments).

Provide a list of extra arguments to pass to the container tool (podman or docker).

| Item              | Description                                                                  |
|:------------------|:-----------------------------------------------------------------------------|
| Allowed values    | list                                                                         |
|                   | string                                                                       |
| Default value     |                                                                              |
| Commandline usage | `CONTAINER_EXTRA_ARGS="-e XCURSOR_SIZE=48 --cpus=1.5" zwift` - Use a string. |
| Config file usage | `CONTAINER_EXTRA_ARGS=(-e XCURSOR_SIZE=48 --cpus=1.5)` - Use a list.         |

The `CONTAINER_EXTRA_ARGS` option can also be used to pass extra environment variables to the container. To do so, use the `-e`
option. For example, to set the `XCURSOR_SIZE` environment variable to increase the Zwift cursor size, use:

```console
foo@bar:~$ # example using the commandline
foo@bar:~$ CONTAINER_EXTRA_ARGS="-e XCURSOR_SIZE=48" zwift
```

```bash
# example config file
CONTAINER_EXTRA_ARGS=(
    -e XCURSOR_SIZE=48             # set the Zwift cursor size
    -e HELLO_WORLD="Hello, world!" # pass another environment variable to the container
    --cpus=1.5                     # maybe also limit the cpu cores for the container
)
```

{: .important }
> It is not possible to pass values with spaces using the commandline. The following example will cause the zwift script to exit
> with an error!
>
> ```console
> foo@bar:~$ CONTAINER_EXTRA_ARGS="-e HELLO_WORLD='Hello, world!'" zwift
> ```
>
> It is however possible to do so in the config file using an array:
>
> ```bash
> # config file
> CONTAINER_EXTRA_ARGS=(-e HELLO_WORLD="Hello, world!")
> ```
>
> For this reason the zwift script will issue a warning if the `CONTAINER_EXTRA_ARGS` option is defined as a string instead of
> as a list.

---

### `ZWIFT_USERNAME`

See also [`ZWIFT_PASSWORD`](#zwift_password), [Authentication](../authentication).

Set your zwift username to automatically log into Zwift.

| Item              | Description                            |
|:------------------|:---------------------------------------|
| Allowed values    | string                                 |
| Default value     |                                        |
| Commandline usage | `ZWIFT_USERNAME='user@mail.com' zwift` |
| Config file usage | `ZWIFT_USERNAME='user@mail.com'`       |

---

### `ZWIFT_PASSWORD`

See also [`ZWIFT_USERNAME`](#zwift_username), [Authentication](../authentication).

Set your zwift password to automatically log into Zwift.

| Item              | Description                          |
|:------------------|:-------------------------------------|
| Allowed values    | string                               |
| Default value     |                                      |
| Commandline usage | `ZWIFT_PASSWORD='P4$w0rd\123' zwift` |
| Config file usage | `ZWIFT_PASSWORD='P4$w0rd\123'`       |

{: .important }
Use single quotes around your password instead of double quotes! When using double quotes `"` special sequences are substituted,
when using single quotes `'` all characters are treated literally.

{: .important }
> Special care needs to be taken if your password contains single quotes `'`!
>
> The solution is a bit different depending on whether the `'` appears at the start, somewhere in the middle or at the end of
> the password:
>
> - For a password with value `p'as`, set `ZWIFT_PASSWORD='p'"'"'as'` (replace `'` with `'"'"'`)
> - For a password with value `'pas`, set `ZWIFT_PASSWORD="'"'pas'` (prepend `'pas'` with `"'"`)
> - For a password with value `pas'`, set `ZWIFT_PASSWORD='pas'"'"` (append `"'"` to `'pas'`)
>
> If the password contains multiple single quotes, the above rules can be combined. For multiple consecutive quotes, use the
> same rule as for a single quote (for example to use password `p''as`, set `ZWIFT_PASSWORD='p'"''"'as'`).

{: .warning }
It is not recommended to store your password as plain text in the config file. Read the
[Authentication](../authentication) section to learn how to store your password using the Linux secret tool.

---

### `ZWIFT_WORKOUT_DIR`

See also [`ZWIFT_ACTIVITY_DIR`](#zwift_activity_dir), [`ZWIFT_LOG_DIR`](#zwift_log_dir),
[`ZWIFT_SCREENSHOTS_DIR`](#zwift_screenshots_dir).

Zwift workouts are stored inside the container, in the zwift user volume. If you need to access that directory to add or remove
custom workout files, use `ZWIFT_WORKOUT_DIR` to map it to a directory on the host.

| Item              | Description                                                          |
|:------------------|:---------------------------------------------------------------------|
| Allowed values    | string                                                               |
| Default value     |                                                                      |
| Recommended value | `$(xdg-user-dir DOCUMENTS)/Zwift/Workouts`                           |
| Commandline usage | `ZWIFT_WORKOUT_DIR="$(xdg-user-dir DOCUMENTS)/Zwift/Workouts" zwift` |
| Config file usage | `ZWIFT_WORKOUT_DIR="$(xdg-user-dir DOCUMENTS)/Zwift/Workouts"`       |

{: .note }
> The directory must exist on the host, you can create it using:
>
> ```bash
> mkdir -p "$(xdg-user-dir DOCUMENTS)/Zwift/Workouts"
> ```

---

### `ZWIFT_ACTIVITY_DIR`

See also [`ZWIFT_WORKOUT_DIR`](#zwift_workout_dir), [`ZWIFT_LOG_DIR`](#zwift_log_dir),
[`ZWIFT_SCREENSHOTS_DIR`](#zwift_screenshots_dir).

Zwift activities are stored inside the container, in the zwift user volume. If you need access to that directory to recover fit
files after Zwift crashed, use `ZWIFT_ACTIVITY_DIR` to map it to a directory on the host.

| Item              | Description                                                             |
|:------------------|:------------------------------------------------------------------------|
| Allowed values    | string                                                                  |
| Default value     |                                                                         |
| Recommended value | `$(xdg-user-dir DOCUMENTS)/Zwift/Activities`                            |
| Commandline usage | `ZWIFT_ACTIVITY_DIR="$(xdg-user-dir DOCUMENTS)/Zwift/Activities" zwift` |
| Config file usage | `ZWIFT_ACTIVITY_DIR="$(xdg-user-dir DOCUMENTS)/Zwift/Activities"`       |

{: .note }
> The directory must exist on the host, you can create it using:
>
> ```bash
> mkdir -p "$(xdg-user-dir DOCUMENTS)/Zwift/Activities"
> ```

---

### `ZWIFT_LOG_DIR`

See also [`ZWIFT_WORKOUT_DIR`](#zwift_workout_dir), [`ZWIFT_ACTIVITY_DIR`](#zwift_activity_dir),
[`ZWIFT_SCREENSHOTS_DIR`](#zwift_screenshots_dir).

Zwift game and launcher logs are stored inside the container, in the zwift user volume. If you need to access the log files,
use `ZWIFT_LOG_DIR` to map the logs directory to a directory on the host.

| Item              | Description                                                  |
|:------------------|:-------------------------------------------------------------|
| Allowed values    | string                                                       |
| Default value     |                                                              |
| Recommended value | `$(xdg-user-dir DOCUMENTS)/Zwift/Logs`                       |
| Commandline usage | `ZWIFT_LOG_DIR="$(xdg-user-dir DOCUMENTS)/Zwift/Logs" zwift` |
| Config file usage | `ZWIFT_LOG_DIR="$(xdg-user-dir DOCUMENTS)/Zwift/Logs"`       |

{: .note }
> The directory must exist on the host, you can create it using:
>
> ```bash
> mkdir -p "$(xdg-user-dir DOCUMENTS)/Zwift/Logs"
> ```

---

### `ZWIFT_SCREENSHOTS_DIR`

See also [`ZWIFT_WORKOUT_DIR`](#zwift_workout_dir), [`ZWIFT_ACTIVITY_DIR`](#zwift_activity_dir),
[`ZWIFT_LOG_DIR`](#zwift_log_dir).

Zwift (video) screenshots are stored inside the container, in the zwift user volume. To access screenshots taken in Zwift, use
`ZWIFT_SCREENSHOTS_DIR` to map the screenshots directory to a directory on the host. It is recommended to use this option to map
the screenshots directory to a Zwift subdirectory in your user pictures directory.

| Item              | Description                                                    |
|:------------------|:---------------------------------------------------------------|
| Allowed values    | string                                                         |
| Default value     |                                                                |
| Recommended value | `$(xdg-user-dir PICTURES)/Zwift`                               |
| Commandline usage | `ZWIFT_SCREENSHOTS_DIR="$(xdg-user-dir PICTURES)/Zwift" zwift` |
| Config file usage | `ZWIFT_SCREENSHOTS_DIR="$(xdg-user-dir PICTURES)/Zwift"`       |

{: .note }
> The directory must exist on the host, you can create it using:
>
> ```bash
> mkdir -p "$(xdg-user-dir PICTURES)/Zwift"
> ```

---

### `ZWIFT_OVERRIDE_GRAPHICS`

See also [`ZWIFT_OVERRIDE_RESOLUTION`](#zwift_override_resolution) and [Graphics Settings](../graphics).

If set to `1`, override the default Zwift graphics profiles. For details on how to customize the Zwift graphics settings, read
the [Graphics Settings](../graphics/#how-can-i-accessmodify-the-graphics-settings) section.

| Item              | Description                              |
|:------------------|:-----------------------------------------|
| Allowed values    | `0` - Don't overwrite graphics profiles. |
|                   | `1` - Overwrite graphics profiles.       |
| Default value     | `0`                                      |
| Commandline usage | `ZWIFT_OVERRIDE_GRAPHICS="1" zwift`      |
| Config file usage | `ZWIFT_OVERRIDE_GRAPHICS="1"`            |

---

### `ZWIFT_OVERRIDE_RESOLUTION`

See also [`ZWIFT_OVERRIDE_GRAPHICS`](#zwift_override_graphics) and [Graphics Settings](../graphics).

Set this option to a value to change the Zwift game resolution. For details on how to change the Zwift game resolution, read the
[Graphics Settings](../graphics/#how-can-i-change-the-game-resolution) section.

| Item              | Description                                   |
|:------------------|:----------------------------------------------|
| Allowed values    | string representing a display resolution      |
| Default value     |                                               |
| Commandline usage | `ZWIFT_OVERRIDE_RESOLUTION="3840x2160" zwift` |
| Config file usage | `ZWIFT_OVERRIDE_RESOLUTION="3840x2160"`       |

---

### `ZWIFT_FG`

If set to `1`, launch the container in the foreground instead of the background. Use this option if you want to see the output
of the scripts that run inside the container, if you need to wait for the container to finish to automatically perform a task,
or if you want to run Zwift with a 3rd party launcher (e.g. Steam).

| Item              | Description                                   |
|:------------------|:----------------------------------------------|
| Allowed values    | `0` - Launch the container in the background. |
|                   | `1` - Launch the container in the foreground. |
| Default value     | `0`                                           |
| Commandline usage | `ZWIFT_FG="1" zwift`                          |
| Config file usage | `ZWIFT_FG="1"`                                |

#### Example: Automatically perform a task after the container exits

```bash
#!/usr/bin/env bash
set -uo pipefail

exit_task() {
    echo "The script finished, so the container exited"
}
trap exit_task EXIT

export ZWIFT_FG=1

echo "Launching Zwift in the foregound"
zwift
echo "The Zwift container has exited"
```

---

### `ZWIFT_NO_GAMEMODE`

If set to `1`, don't use game mode.

| Item              | Description                          |
|:------------------|:-------------------------------------|
| Allowed values    | `0` - Start Zwift using game mode.   |
|                   | `1` - Start Zwift without game mode. |
| Default value     | `0`                                  |
| Commandline usage | `ZWIFT_NO_GAMEMODE="1" zwift`        |
| Config file usage | `ZWIFT_NO_GAMEMODE="1"`              |

{: .note }
Disabling game mode could result in reduced performance and screen saver issues.

---

### `ZWIFT_NO_VIDEO_CAPTURE`

See also [Video Screenshots Crash](../../troubleshooting/video-screenshots).

If set to `1`, turn off the Zwift **Video Screenshots** setting before Zwift starts. Under wine this feature can leak memory
until the system runs out of RAM and freezes.

| Item              | Description                                 |
|:------------------|:--------------------------------------------|
| Allowed values    | `0` - Don't change the setting.             |
|                   | `1` - Turn off video screenshots.           |
| Default value     | `0`                                         |
| Commandline usage | `ZWIFT_NO_VIDEO_CAPTURE="1" zwift`          |
| Config file usage | `ZWIFT_NO_VIDEO_CAPTURE="1"`                |

{: .note }
This option requires that the `prefs.xml` file exists. Launch Zwift at least once before using this option.

---

### `WINE_EXPERIMENTAL_WAYLAND`

If set to `1`, use native Wayland instead of XWayland if the display manager is Wayland.

| Item              | Description                              |
|:------------------|:-----------------------------------------|
| Allowed values    | `0` - Use XWayland window manager.       |
|                   | `1` - Use native Wayland window manager. |
| Default value     | `0`                                      |
| Commandline usage | `WINE_EXPERIMENTAL_WAYLAND="1" zwift`    |
| Config file usage | `WINE_EXPERIMENTAL_WAYLAND="1"`          |

{: .note }
Only used if the window manager is Wayland. Ignored if the window manager is X11/XOrg.

{: .warning }
This feature is experimental. Reduced performance and other sporadic issues are expected.

---

### `WINE_DISABLE_EGL`

If set to `1`, use GLX instead of EGL. Wine uses EGL for OpenGL by default since version 10.17.

| Item              | Description                  |
|:------------------|:-----------------------------|
| Allowed values    | `0` - Use EGL for OpenGL.    |
|                   | `1` - Use GLX for OpenGL.    |
| Default value     | `0`                          |
| Commandline usage | `WINE_DISABLE_EGL="1" zwift` |
| Config file usage | `WINE_DISABLE_EGL="1"`       |

---

### `NETWORKING`

See also [Connecting Devices](../../getting-started/setup).

Configure how the container connects to the Internet.

- The default value, bridge mode, is safer.
- The alternative value, host mode, is required when using direct connect for your trainer.

| Item              | Description                          |
|:------------------|:-------------------------------------|
| Allowed values    | `bridge` - Use a network bridge.     |
|                   | `host` - Use host networking.        |
| Default value     | `bridge`                             |
| Commandline usage | `NETWORKING="host" zwift`            |
| Config file usage | `NETWORKING="host"`                  |

---

### `VGA_DEVICE_FLAG`

See also [Prerequisites for NVIDIA graphics cards][nvidia-prerequisites-href].

Override the container GPU/device flags.

| Item              | Description                                          |
|:------------------|:-----------------------------------------------------|
| Allowed values    | list                                                 |
|                   | string                                               |
| Default value     | `--device="nvidia.com/gpu=all"` - nvidia + podman    |
|                   | `--runtime=nvidia --gpus="all"` - nvidia + docker    |
|                   | `--device="/dev/dri"` - not nvidia                   |
| Commandline usage | `VGA_DEVICE_FLAG="--gpus=all" zwift` - Use a string. |
| Config file usage | `VGA_DEVICE_FLAG=(--gpus=all)` - Use a list.         |

{: .important }
> It is not possible to pass values with spaces using the commandline. It is however possible to do so in the config file using
> an array.
>
> For this reason the zwift script will issue a warning if the `VGA_DEVICE_FLAG` option is defined as a string instead of as a
> list.

[nvidia-prerequisites-href]: ../../getting-started/prerequisites/#additional-dependencies-for-nvidia-graphics-cards

---

### `PRIVILEGED_CONTAINER`

If set to `1`, the container will run in privileged mode (`--privileged --security-opt label=disable`). If set to `0`, SELinux
label separation (`--security-opt label=type:container_runtime_t`) will be used if SELinux is available and active, otherwise
label separation is disabled (`--security-opt label=disable`) without privileged mode.

| Item              | Description                             |
|:------------------|:----------------------------------------|
| Allowed values    | `0` - Run container non-privileged.     |
|                   | `1` - Run container in privileged mode. |
| Default value     | `0`                                     |
| Commandline usage | `PRIVILEGED_CONTAINER="1" zwift`        |
| Config file usage | `PRIVILEGED_CONTAINER="1"`              |

{: .note }
Running the container in privileged mode is less secure. Only use this option if you have to. GPU access does not require
privileged mode: the GPU is passed to the container through CDI (`--device=nvidia.com/gpu=all`), `--gpus=all` or
`--device=/dev/dri`. Privileged mode also breaks rootless podman 5.x, which cannot populate `/dev` in a rootless user
namespace.

---

### `DISABLE_BLUETOOTH`

If set to `1`, do not allow the container access to the host bluetooth peripheral.

| Item              | Description                               |
|:------------------|:------------------------------------------|
| Allowed values    | `0` - Enable bluetooth in the container.  |
|                   | `1` - Disable bluetooth in the container. |
| Default value     | `1`                                       |
| Commandline usage | `DISABLE_BLUETOOTH="0" zwift`             |
| Config file usage | `DISABLE_BLUETOOTH="0"`                   |

{: .important }
The Wine bluetooth implementation is still incomplete. Even if `DISABLE_BLUETOOTH` is set to `0`, Zwift will not be able to
connect to your bluetooth devices without using the companion app. For now, this setting is only meant for testing bluetooth in
the container.
