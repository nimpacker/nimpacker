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

The metadata script also receives `-d:` / `--define:` compiler flags passed to the build command, so it can use `{.strdefine.}` / `when` to select different settings for build variants.

Platform packaging also supports settings such as the macOS bundle identifier, minimum system version, usage descriptions, copyright, Windows execution level, and icon optimization. Refer to `src/nimpacker/packageinfo.nim` in the NimPacker source for the complete `MetaInfo` definition supported by your version.

macOS metadata can declare version overrides, bundle templates, embedded extensions, and helper apps:

```nim
minimumSystemVersion = "27.0"
CFBundleVersion = "1"
CFBundleShortVersionString = "1.0.0"
infoPlistTemplate = "metadata/host-Info.plist"

extensions = @[
  ExtensionTarget(
    name: "DemoExtension",
    source: "src/extension.nim",
    bundleIdentifier: "com.example.demo.extension",
    executableName: "DemoExtension",
    packageType: "XPC!",
    minimumSystemVersion: "27.0",
    embedPath: "Contents/Extensions/DemoExtension.appex",
    infoPlistTemplate: "metadata/extension-Info.plist",
    flags: @[
      "--passC:-x objective-c -fapplication-extension",
      "--passL:-e _NSExtensionMain -Wl,-application_extension"
    ]
  )
]

helperApps = @[
  HelperAppTarget(
    name: "DemoHelper",
    source: "src/helper.nim",
    bundleIdentifier: "com.example.demo.helper",
    executableName: "demo-helper",
    packageType: "APPL",
    minimumSystemVersion: "27.0",
    outputPath: "build/macos/Release/DemoHelper.app",
    infoPlistTemplate: "metadata/helper-Info.plist"
  )
]
```

Embedded extensions are built with their own flags and Info.plist and copied into `embedPath` inside the host app. Helper apps are built as separate `.app` bundles. Signing and provisioning remain external to NimPacker.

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
