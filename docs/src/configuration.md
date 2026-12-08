# Project configuration

NimPacker reads the package name, version, source directory, and binaries from the project's `.nimble` file. Additional application metadata and build behavior can be defined under `nimpacker/`.

## Application metadata

Create `nimpacker/meta.nims` to override package metadata:

```nim
import os

productName = "NimPacker"

# A GUID required by Inno Setup on Windows.
appId = staticRead(getCurrentDir() / "APPID.txt")

maintainer = "Debian QA Group <packages@qa.DEBIAN.org>"
homepage = "https://nim-lang.org"
linuxCategories = @["Utility"]
```

`productName` controls the display name and macOS application bundle name. If it is empty, NimPacker uses the Nimble package name.

Metadata can also describe macOS document associations:

```nim
fileAssociations = @[
  DocumentType(
    exts: @["xlsx", "xls"],
    mimes: @[
      "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
      "application/vnd.ms-excel"
    ],
    utis: @[
      "org.openxmlformats-officedocument.spreadsheetml.sheet",
      "com.microsoft.excel.xls"
    ],
    role: DocumentTypeRole.Viewer
  )
]
```

Platform packaging also supports settings such as the macOS bundle identifier, minimum system version, usage descriptions, copyright, Windows execution level, and icon optimization. Refer to `src/nimpacker/packageinfo.nim` in the NimPacker source for the complete `MetaInfo` definition supported by your version.

## Post-build scripts

Create `nimpacker/post_build.nims` to copy resources or perform other work after compilation:

```nim
mode = ScriptMode.Verbose

import std/os

const APP_DIR {.strdefine.} = ""
const APP_FORMAT {.strdefine.} = ""

when defined(macosx):
  cpDir "data", APP_DIR / "Contents" / "Resources" / "data"
elif defined(windows):
  cpDir "data", APP_DIR / "data"
elif defined(linux):
  cpDir "data", APP_DIR / "usr" / "share" / "package_name" / "data"
```

NimPacker supplies `APP_DIR` with the target application directory. During `pack`, it also supplies `APP_FORMAT` when a package format is selected. A different script can be selected with `--post-build`.

## Debian maintainer scripts

Optional scripts in the following locations are included in Debian packages:

```text
nimpacker/DEBIAN/
├── preinst
├── postinst
├── prerm
└── postrm
```

Only create the scripts your package needs.
