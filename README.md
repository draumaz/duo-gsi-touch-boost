# Duo GSI Touch Boost

A small Magisk module for the **Microsoft Surface Duo (1st gen)** running an Android 16 GSI (tested on a
TrebleDroid-based build, BP4A.251205.006, on the 2022.902.48 vendor).

It raises the Adreno 640's minimum GPU clock and GPU memory-bandwidth floor while you're touching the screen,
then drops back to stock two seconds after your last finger (or pen) lifts.

## Why

On stock firmware, touch and scroll boosts come from Qualcomm's framework code talking to the perf HAL.
A GSI doesn't have that, and the Duo's vendor power HAL reports **no** supported boosts or modes, so Android
never asks for any. Meanwhile SurfaceFlinger composites every frame on the GPU (the display controller rejects
all layers), so during scrolling and launcher animations the GPU sits at its lowest clock (257 MHz) with a
memory-bandwidth vote of 0.

## Results

Launcher benchmark (home → app drawer → fling → recents → home, ×3), interleaved A/B, 3 runs each:

| | Janky frames | p99 frame time | Slow UI-thread frames | SurfaceFlinger GPU-missed frames |
|---|---|---|---|---|
| Stock | 24.4% | 90 ms | 107 | 127 |
| Boost values | **18.2%** | **74 ms** | **76** | **94** |

Raising CPU frequencies, `sched_boost`, or forcing work onto the big cores did **not** help in testing:
on this setup, the bottleneck is GPU and memory bandwidth.

## Install

Download `duo-gsi-touch-boost-vX.Y.Z.zip` from the
[latest release](https://github.com/draumaz/duo-gsi-touch-boost/releases/latest), copy it to the Duo, install it
from the Magisk app (**Modules → Install from storage**), then reboot.

To build the zip yourself: Magisk needs `module.prop` at the root of the zip, so GitHub's "Download ZIP"
(which wraps everything in a folder) won't install as-is. Build it from a clone instead:

```sh
git clone https://github.com/draumaz/duo-gsi-touch-boost
cd duo-gsi-touch-boost
zip -r ../duo-gsi-touch-boost.zip . -x '.git/*'
```

Then install it the same way.

## How it works

`service.sh` waits for boot, finds the `surface_touchscreen` input device and reads its multitouch
`ABS_MT_TRACKING_ID` events through `getevent | grep` (so the script only wakes on contact down/up, not on
every movement). On the first contact it writes:

- `/sys/class/kgsl/kgsl-3d0/devfreq/min_freq` → `585000000`
- `/sys/class/devfreq/soc:qcom,gpubw/min_freq` → `5161`

and restores `257000000` / `0` once all contacts have lifted and `HOLD` seconds pass with no new touch.
Values live in `config.sh`.

## Uninstall

Disable or remove the module in the Magisk app. `uninstall.sh` puts both values back to stock.

## Notes

- This module is written for the Duo 1 (SM8150). Other devices have different paths and frequency steps.
- Magisk runs module scripts with BusyBox `ash`; the script re-executes itself under `/system/bin/sh` because
  BusyBox `grep` lacks `--line-buffered`.
