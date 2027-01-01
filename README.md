# factory-station

HWVAL Factory, a desktop bench tool that provisions STM32F767ZI boards.

It takes a blank board to a provisioned unit: bootloader, factory firmware, system information, calibration data and diagnostic map, followed by validation. It can also run against a simulated board, so you can try the whole process without hardware.

## Features

- Eight bench steps, run one at a time or in sequence: detect, load bootloader, load factory firmware, device information, SYS, CAL, DIAG and validate
- `.sys`, `.cal` and `.diag` files generated from CSV, with the problems shown per row
- Unit registry with states from planned to shipped, and states for returned and scrapped units
- File inspector
- Debug terminal for the firmware log
- Data kept in a Git checkout; the tool pulls, commits and pushes only when you ask
- Simulated board for every step
- Command line for the data files

## Status

The test suite passes on Linux without a display or a board; tests that need sibling checkouts or Git LFS are skipped when those are missing. No provisioning run on a real board is recorded in this repository.

Known gap:

- **The default address of the data repository does not work.** It names the old `soccentric-stm32` organization. Set `FACTORY_DATA_ARTIFACTS_URL`, or use an existing checkout through `FACTORY_DATA_ARTIFACTS`.

## Requirements

- Python 3.11 or newer, and GNU Make
- For real boards: a NUCLEO-F767ZI, OpenOCD, a checkout of [bootloader](https://github.com/soccentric-lyra/bootloader) next to this repository, and built bootloader and [factory-firmware](https://github.com/soccentric-lyra/factory-firmware) images
- Git LFS to work with the data repository

## Quick start

```bash
git clone https://github.com/soccentric-lyra/factory-station.git
cd factory-station
make demo    # create .venv, install and start with a simulated board
```

For real boards:

```bash
make run
```

On Linux, install the udev rule in `packaging/udev/99-stlink.rules` to use the ST-LINK without root. [packaging/README.md](packaging/README.md) has the commands.

## Usage

`make run` keeps its working files in `station-data/`. Choose another folder with `DATA_DIR=/path`. After `make install` you can also start the tool directly:

```bash
.venv/bin/hwval-factory --data-dir station-data
.venv/bin/hwval-factory --simulate
```

Images must be signed with the key that the bootloader trusts. The bootloader's development key is public, so use your own key for production.

### Data files from the command line

```bash
.venv/bin/hwval-factory-data check sys examples/sys.csv
.venv/bin/hwval-factory-data generate sys examples/sys.csv --out out
.venv/bin/hwval-factory-data verify out
```

Other commands are `inspect`, `capi`, `units` and `new-batch`. Add `--help` for their options.

### Environment variables

| Variable | Default | Purpose |
|---|---|---|
| `HWVAL_BOOTLOADER` | nearest `bootloader` checkout | Bootloader repository with `tools/bootctl.py` |
| `FACTORY_DATA_ARTIFACTS` | `workspace/artifacts` | Checkout that holds CSV and generated files |
| `FACTORY_DATA_ARTIFACTS_URL` | old address, see Status | Repository to clone when there is no checkout |

## Commands

| Command | Purpose |
|---|---|
| `make run` | Start the tool |
| `make demo` | Start with a simulated board |
| `make smoke` | Print the version and run the window tests without a display |
| `make test` | Run all tests |
| `make lint` | Run ruff |
| `make typecheck` | Run mypy in strict mode |
| `make check` | Lint and type-check |
| `make build` | Build a bundle in `dist/hwval-factory/` |
| `make package-linux` | Build the `.deb` and AppImage; also `package-macos` and `package-windows` |
| `make hostkit` | Update the copied protocol files |
| `make docker-test` | Run the tests in a container; also `docker-build` and `docker-lint` |
| `make clean-data` | **Delete** the working files in `DATA_DIR` |
| `make help` | List every target |

`make hostkit` expects the grouped folders of the internal `stm32` workspace. In a flat layout, pass a bundle to `scripts/update_hostkit.py --bundle`. Do not edit the files in `src/hostcore/vendor/` or `src/hostcore/protocol/generated/` by hand.

## Testing

```bash
make test
make check
```

The tests cover file formats, CSV rules, the protocol, the simulated board and the main window.

## Repository layout

| Path | Contents |
|---|---|
| `src/hwval_factory/bench/` | Bench steps, flashing and the factory protocol client |
| `src/hwval_factory/core/` | File formats, CSV generators, units and batches |
| `src/hwval_factory/ui/` | PySide6 interface |
| `src/hostcore/` | Serial protocol, simulator and shared interface code |
| `examples/` | Sample CSV files |
| `packaging/` | Packages for Linux, macOS and Windows, and the udev rule |
| `tests/` | Python and C tests |

## How it fits

![How factory-station fits in](docs/diagrams/system.drawio.svg)

It flashes through the `bootloader` tools and talks to `factory-firmware` over HWLINK. Part of its protocol schema comes from `validation-firmware`.

## Documentation

- [Getting started](docs/getting-started.md)
- [Overview](docs/overview.md)
- [Packaging](packaging/README.md)
- [Changelog](CHANGELOG.md)

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Report security problems as described in [SECURITY.md](SECURITY.md), not in a public issue.

## License

Dual licensed: AGPL-3.0-only ([LICENSE](LICENSE)) or a [proprietary license](LICENSE-PROPRIETARY.md). Third-party code keeps its own license.
