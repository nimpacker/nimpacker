# Installation

## NimPacker

Install Nim 1.4.4 or newer and Nimble, then install NimPacker:

```sh
nimble install nimpacker
```

To install from a source checkout instead:

```sh
git clone https://github.com/nimpacker/nimpacker.git
cd nimpacker
nimble install -y
```

Confirm that the command is available:

```sh
nimpacker --help
```

## Platform prerequisites

NimPacker uses platform tools for the final packaging step.

### Windows

Install [Inno Setup](https://jrsoftware.org/isinfo.php) and make `ISCC.exe` available on `PATH`. Building a Windows executable from a non-Windows host also requires a MinGW cross-compilation toolchain.

### macOS

Install `create-dmg` to produce DMG images:

```sh
brew install create-dmg
```

Universal binaries use Apple's `lipo`, which is included with the macOS developer tools. Building for both Intel and Apple Silicon requires the corresponding Nim cross-compilation toolchains.

### Linux

Debian packages require `dpkg-deb`, usually provided by `dpkg-dev`:

```sh
sudo apt install dpkg-dev
```

AppImage packaging additionally requires `linuxdeployqt` and its runtime prerequisites, including FUSE and desktop file utilities on distributions that need them.

NimPacker can also attempt to install supported packaging tools:

```sh
nimpacker install --pkg create-dmg
nimpacker install --pkg dpkg-dev
nimpacker install --pkg InnoSetup
nimpacker install --pkg linuxdeployqt
```

Review the command's platform requirements before running it; installation may invoke the system package manager or require administrator privileges.
