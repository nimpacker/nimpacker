# NimPacker

NimPacker builds and packages Nimble binary applications for Windows, macOS, and Linux. It provides one command-line workflow for compiling an application, adding platform metadata and icons, and producing an installable package.

## Quick start

Run NimPacker from the root of a Nimble package that declares at least one binary in its `bin` setting:

```sh
nimpacker build --target macos --icon data/logo.png --release
nimpacker pack --target macos --icon data/logo.png --release
```

Replace `macos` with `windows` or `linux` for the other supported targets. Build artifacts are written to `build/`, while distributable packages are written to `dist/`.

A typical project can contain:

```text
.
├── package_name.nimble
├── data/
│   └── logo.png
├── nimpacker/
│   ├── meta.nims
│   └── post_build.nims
└── src/
    └── package_name.nim
```

Both NimScript files are optional. Use `meta.nims` to describe the application and `post_build.nims` to copy additional resources or perform other post-build work.

## What the guide covers

- [Installation](./installation.md) explains NimPacker and platform prerequisites.
- [Commands](./commands.md) describes the build, run, pack, and dependency-installation commands.
- [Project configuration](./configuration.md) covers metadata and post-build scripts.
- [Platform packaging](./platforms.md) lists the outputs and platform-specific options.
