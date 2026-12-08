# Platform packaging

## Windows

NimPacker compiles the package's binaries into `.exe` files. When an icon is supplied, it generates an `.ico` file and embeds it with `rcedit`. The packaging step uses Inno Setup to create a Windows installer.

```sh
nimpacker pack --target windows --icon data/logo.png --release
```

An `appId` GUID must be configured in `nimpacker/meta.nims` before creating an installer.

## macOS

NimPacker creates a `.app` bundle, generates an `.icns` icon when one is supplied, and writes the configured metadata to `Info.plist`. The packaging step uses `create-dmg` to create a DMG image.

```sh
nimpacker pack --target macos --icon data/logo.png --release
```

The application bundle is created at:

```text
build/macos/<Debug|Release>/<ProductName>.app/
└── Contents/
    ├── Info.plist
    ├── MacOS/
    │   └── package_name
    └── Resources/
        └── app.icns
```

### Universal binaries

To support both Intel and Apple Silicon Macs, select the `universal` architecture:

```sh
nimpacker build --target macos --arch universal --icon data/logo.png --release
nimpacker pack --target macos --arch universal --icon data/logo.png --release
```

NimPacker builds separate x86_64 and ARM64 executables and combines them with `lipo`. Use `--arch amd64` or `--arch arm64` to produce a single-architecture build instead.

## Linux

NimPacker can create Debian packages and AppImages.

### Debian package

```sh
nimpacker pack --target linux --format deb --icon data/logo.png --release
```

The packaging step creates the Debian directory layout, includes any configured maintainer scripts, detects shared-library dependencies, and invokes `dpkg-deb`.

### AppImage

```sh
nimpacker pack --target linux --format appimage --icon data/logo.png --release
```

AppImage packaging creates an application directory and invokes `linuxdeployqt`. Ensure its platform dependencies are installed first.

A plain Linux build only compiles and arranges the binary; use `pack` when a distributable package is required.
