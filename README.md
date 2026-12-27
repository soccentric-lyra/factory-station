# factory-station

## Overview

HWVAL Factory is a PySide6 bench tool for STM32F767ZI boards. It takes a blank board to a provisioned unit with bootloader, factory firmware, system info, calibration and diagnostic map, and can run against a simulated board.

## How it fits

![How factory-station fits in](docs/diagrams/system.drawio.svg)

It flashes through the `bootloader` tools and talks to `factory-firmware` over HWLINK. Part of its protocol schema comes from `validation-firmware`.

## Getting started

See [Getting started](docs/getting-started.md).

More detail: [Overview](docs/overview.md).

## License

Dual licensed: AGPL-3.0-only (see [LICENSE](LICENSE)), or a production license for closed-source products (contact info@soccentric.com). Third-party code keeps its own license.
