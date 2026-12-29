# nimpacker  ![Build Status](https://github.com/nimpacker/nimpacker/workflows/build/badge.svg) 

Build and packaging nimble binary package for Windows, macOS and Linux.

## Documentation

Read the [NimPacker user guide](https://nimpacker.github.io/nimpacker/) for installation, command, configuration, and platform packaging documentation.

To preview the guide locally, install [mdBook](https://rust-lang.github.io/mdBook/) and run:

```sh
mdbook serve docs
```

## Usage

## Build

`nimpacker build --target <windows|linux|macos> --icon data/logo.png --release`

on Windows will generate `.ico` and embedd into `.exe` via `rcedit`.

on macOS will generate `.icns` and put into `.app` directory. Supports universal binaries for both Intel and Apple Silicon Macs with `--arch universal`.

on Linux just binary.

Produced files under `./build`

### Packaging

`nimpacker pack --target <windows|linux|macos> --icon data/logo.png --release`

Packaging nimble binary package into (`.exe`, `.dmg`, `.deb`)

on Windows will generate installer exe via `Inno Setup`.

on macOS will generate `.dmg` via `create-dmg`. Supports universal binaries with `--arch universal` flag.

on Linux will generate `.deb` via `dpkg-dev` and `.AppImage` via `linuxdeployqt`.

Produced files under `./dist`

example directory structure.

``` sh
.
├── APPID.txt (Recommend for best practice)
├── .nimpacker_cache/
├── VERSION.txt (Recommend for best practice)
├── build
│   ├── linux
│   │   └── Release
│   │       ├── DEBIAN
│   │       │   └── control
│   │       └── usr
│   │           ├── bin
│   │           │   └── package_name
│   │           └── share
│   │               ├── applications
│   │               │   └── package_name.desktop
│   │               └── icons
│   │                   └── package_name.png
│   ├── windows
│   │   └── Release
│   │       └── package_name.exe
│   └── macos
│       └── Release
│           └── package_name.app
│               └── Contents
│                   ├── Info.plist
│                   ├── MacOS
│                   │   └── package_name
│                   └── Resources
│                       └── app.icns
├── dist
├── package_name.nimble
├── nimpacker
│   ├── post_build.nims
│   ├── meta.nims
│   └── DEBIAN
│       ├── preinst
│       ├── postinst
│       ├── prerm
│       └── postrm

```

`.nimpacker_cache/` is cache direcotry for nimpacker.

### Universal Binaries (macOS)

For macOS, you can create universal binaries that work on both Intel and Apple Silicon Macs:

```bash
nimpacker build --target macos --arch universal --icon data/logo.png --release
nimpacker pack --target macos --arch universal --icon data/logo.png --release
```

This will build separate x86_64 and ARM64 binaries and combine them using `lipo` into a single universal binary.

`nimpacker/post_build.nims` is nimscript executed after build.

`nimpacker/meta.nims` is variables defined for app meta info.

`nimpacker/DEBIAN` scripts for deb package.

example `nimpacker/post_build.nims`

```nim
#!/usr/bin/env nim

mode = ScriptMode.Verbose # or .Silent

import std/[os, strformat]

const APP_DIR {.strdefine.} = ""

echo "Build directory: " & APP_DIR

let exe = "chromedriver".toExe

when defined(macosx):
  const ResourcesDir = APP_DIR / "Contents" / "Resources"
  cpDir "data", ResourcesDir / "data"
  mkDir ResourcesDir / "drivers"
  let src = "drivers" / "chromedriver-mac-arm64" / exe
  cpFile src, ResourcesDir / "drivers" / exe
elif defined(windows):
  mkDir APP_DIR / "drivers"
  cpDir "data", APP_DIR / "data"
  let src = "drivers" / "chromedriver-win64" / exe
  cpFile src, APP_DIR / "drivers" / exe
elif defined(linux):
  mkDir APP_DIR / "usr" / "share" / "package_name"
  cpDir "data", APP_DIR / "usr" / "share" / "package_name" / "data"
  let src = "drivers" / "chromedriver-linux64" / exe
  cpFile src, APP_DIR / "usr" / "bin" / exe
```

`APP_DIR` is defined via `nimpacker`

example `nimpacker/meta.nims`

```nim
import os

productName = "NimPacker" # default to package name

# a GUID required by InnoSetup
appId = staticRead(getCurrentDir() / "APPID.txt")

# file associations, used for MacOS
fileAssociations = @[
    DocumentType(
        exts: @["xlsx", "xls"],
        mimes: @[
            "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
            "application/vnd.ms-excel"
        ],
        utis: @[
            "org.openxmlformats.spreadsheetml.sheet",
            "com.microsoft.excel.xls"
            ],
        role: DocumentTypeRole.Viewer
    )
]

maintainer = "Debian QA Group <packages@qa.DEBIAN.org>" # deb Maintainer
homepage = "https://nim-lang.org" # deb and exe Homepage
linuxCategories = @["Utility"]
```

### Built-in HTTP helpers in `meta.nims`

`meta.nims` runs in NimPacker's embedded NimScript VM, which exports HTTP functions backed by [puppy](https://github.com/planety/puppy) plus a few helpers. They can be called directly without importing anything:

- `httpFetch(url, headers = @[]): string` — returns the response body string.
- `httpGet`, `httpDelete`, `httpHead` — `(url: string, headers: seq[(string, string)] = @[], timeout: float32 = 60): Response`
- `httpPost`, `httpPut`, `httpPatch` — `(url: string, headers: seq[(string, string)] = @[], body: sink string = "", timeout: float32 = 60): Response`
- `emptyHttpHeaders()` — returns an empty `HttpHeaders` value.
- `writeFile(name, content: string)` — writes text or binary content to a file.

`Response` (from `puppy`) and `HttpHeaders` (from `webby`) are also exported as types to `meta.nims`. `Response` exposes `code: int`, `body: string`, `headers`, and `url`.

```nim
let resp = httpGet("https://example.com/drivers/chromedriver.zip", timeout = 120)
if resp.code == 200:
  writeFile("chromedriver.zip", resp.body)
```

Note: `post_build.nims` is executed by the external `nim e` interpreter rather than the embedded VM. The same `httpFetch` / `httpGet` / `httpPost` / `httpPut` / `httpPatch` / `httpDelete` / `httpHead` and `emptyHttpHeaders` helpers are injected there too with the same parameters, returning an object with `code`, `body`, `headers`, and `url`. Standard `writeFile(name, content)` is also available there for saving binary or text bodies. Because `nim e`'s compile-time VM cannot call `puppy`'s native C/Objective-C backend directly (`import puppy` fails there), these helpers forward each request to the `nimpacker` binary, which performs the HTTP call natively.
