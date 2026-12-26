# Blood OS

An experimental Linux desktop written in [Blood](https://github.com/anomalyco/blood). It runs on an existing Linux installation and includes a compositor, a Rex terminal client and a Wayland server.

## Try it

Install [Blood 0.0.23 and the build dependencies](GUIDE.md#build-and-verify). From the repo root in a terminal with Kitty graphics support, run the desktop without changing your login setup.

```sh
blood pkg fetch
blood build --release desktop.main -o bin/blood-os
bin/blood-os --nested --standalone
```

Press **F12** to exit.

## Contribute

Start with the [workspace](workspace.blood) and [desktop entry point](compositor/main.blood). The [desktop guide](GUIDE.md) covers native setup, controls and [how to run the tests](GUIDE.md#build-and-verify).
