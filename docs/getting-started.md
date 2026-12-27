# Getting started

## Prerequisites

- Python 3.11+ and GNU make
- For real boards: a checkout of `bootloader` next to this repository

## Build

```bash
make dev     # create the virtualenv and install dev tools
make build   # PyInstaller bundle
```

## Run

```bash
make run     # bench UI
make demo    # bench UI with a simulated board
```

## Test

```bash
make test
make lint
```

## Troubleshooting

- The Windows MSI is a separate step (`make package-windows`) and needs WiX Toolset v3.
