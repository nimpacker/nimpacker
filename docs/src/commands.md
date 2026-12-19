# Commands

All commands operate on the Nimble package in the current working directory.

## Build an application

```sh
nimpacker build --target <windows|linux|macos> [options]
```

The build command compiles every binary declared by the package and arranges the output for the selected platform.

Common options:

- `--icon <path>` selects the source icon. The default is `logo.png`.
- `--release` performs a release build instead of a debug build.
- `--arch <architecture>` selects `amd64` (or `x86_64`), `arm64`, or `universal` on macOS. By default, NimPacker builds for the host CPU.
- `--post-build <path>` selects a NimScript file to run after building. The default is `nimpacker/post_build.nims`.
- `--meta <path>` selects an alternate metadata file instead of `nimpacker/meta.nims`.
- Additional arguments are forwarded to the Nim compiler as flags.

Example:

```sh
nimpacker build --target macos --arch universal --icon data/logo.png --release
```

Build output is placed under `build/<target>/<Debug|Release>/`.

## Run an application

```sh
nimpacker run --target <windows|linux|macos> [--release]
```

This runs the package through Nimble for the selected host target.

## Create a distributable package

```sh
nimpacker pack --target <windows|linux|macos> [options]
```

The pack command performs a build and then creates a platform package. It accepts the same icon, release, architecture, post-build, and metadata options as `build`.

```sh
nimpacker pack --target windows --icon data/logo.png --release
nimpacker pack --target macos --arch universal --icon data/logo.png --release
nimpacker pack --target linux --format deb --icon data/logo.png --release
nimpacker pack --target linux --format appimage --icon data/logo.png --release
```

Packages are written to `dist/`.

## Install a packaging dependency

```sh
nimpacker install --pkg <create-dmg|dpkg-dev|InnoSetup|linuxdeployqt>
```

See [Installation](./installation.md) for the platform prerequisites.

## Command help

Use the built-in help for the definitive options supported by your installed version:

```sh
nimpacker --help
nimpacker build --help
nimpacker pack --help
```
