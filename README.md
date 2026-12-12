# Memory for the Omarchy bar

An Omarchy shell plugin (`padros.memory`) that shows how much memory is in use.

- **Left click:** a card with a meter, memory in use, available, total, and swap.
- The bar label is a memory icon and the percentage. It turns the warning color from 75% and the urgent color from 90%.

Usage is `MemTotal` minus `MemAvailable` from `/proc/meminfo`, the same figure `free` prints as used. The file is re-read every 2 seconds while the widget is on screen, and the read pauses while a fullscreen window covers the bar. Strings follow the language chosen under Setup > Region > Language (`en` and `tr` ship with the plugin).

## Install

```bash
git clone https://github.com/Padrosum/omarchy-memory.git ~/.config/omarchy/plugins/padros.memory
omarchy bar put padros.memory --section right
omarchy restart shell
```

## Test

```bash
node Meminfo.test.js
```

## License

GNU General Public License, version 3 or later. See `LICENSE`.
