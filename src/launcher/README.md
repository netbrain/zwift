# Zwift launcher

Zwift expects to be launched using its own launcher. But we want to bypass it unless an update is needed. If Zwift is launched
directly without launcher, instead of starting the game, it will open the launcher. Luckily the check is straight forward, Zwift
checks it is started from a parent process called ZwiftLauncher.exe. We implement a simple launcher with the same name that does
nothing more than starting the ZwiftApp and waiting for it to finish.
