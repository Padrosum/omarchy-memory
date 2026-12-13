# Memory for the Omarchy bar


[![Bir kahve ısmarla](https://img.shields.io/badge/Bir%20kahve%20%C4%B1smarla-buymeacoffee.com%2Fpadrosum-ffd400?logo=buymeacoffee&logoColor=black)](https://buymeacoffee.com/padrosum)


An Omarchy shell plugin (`io.github.padrosum.memory`) that shows how much memory is in use.

## Install

```bash
omarchy plugin add https://github.com/Padrosum/omarchy-memory.git --enable
omarchy bar put io.github.padrosum.memory --section right
omarchy restart shell
```

## Usage

The bar shows a memory icon and the percentage in use. Left click opens a card with a meter, memory in use, available memory, the total, and swap when swap is present.

The label uses the theme warning color from 75% and the urgent color from 90%. The reading is refreshed every 2 seconds while the widget is on screen, and it pauses while a fullscreen window covers the bar.

## Dependencies

None. The widget reads `/proc/meminfo` inside the running Omarchy shell. It needs Omarchy 4.5 or newer.

## Removal

Take it off the bar:

```bash
omarchy plugin disable io.github.padrosum.memory
```

Delete the installed copy:

```bash
omarchy plugin remove io.github.padrosum.memory
```

## Test

```bash
node Meminfo.test.js
```

## License

GNU General Public License, version 3 or later. See `LICENSE`.
