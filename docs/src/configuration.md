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

### Built-in HTTP and file helpers

`meta.nims` is evaluated in NimPacker's embedded NimScript VM (via `nimscripter`), which exports HTTP client functions backed by [puppy](https://github.com/planety/puppy) along with a few related helpers. They are available directly in `meta.nims` without any `import` statement:

- `httpFetch(url: string, headers: seq[(string, string)] = @[]): string` — fetches a URL and returns the response body string (`puppy.fetch`).
- `httpGet(url: string, headers: seq[(string, string)] = @[], timeout: float32 = 60): Response`
- `httpPost(url: string, headers: seq[(string, string)] = @[], body: sink string = "", timeout: float32 = 60): Response`
- `httpPut(url: string, headers: seq[(string, string)] = @[], body: sink string = "", timeout: float32 = 60): Response`
- `httpPatch(url: string, headers: seq[(string, string)] = @[], body: sink string = "", timeout: float32 = 60): Response`
- `httpDelete(url: string, headers: seq[(string, string)] = @[], timeout: float32 = 60): Response`
- `httpHead(url: string, headers: seq[(string, string)] = @[], timeout: float32 = 60): Response`

Supporting types and helpers exported to the VM (`webby.HttpHeaders` and `puppy.Response` are both exported as types usable in type annotations):

- `Response` (`puppy.Response`) — a ref object returned by the request functions with fields `code: int` (HTTP status code), `body: string`, `headers: HttpHeaders`, and `url: string`.
- `HttpHeaders` (`webby.HttpHeaders`) — the header collection type used by `Response.headers`.
- `emptyHttpHeaders()` — returns an empty `HttpHeaders` value (from `webby`).
- `writeFile(name, content: string)` — writes raw content to a file on disk (`syncio.writeFile`), suitable for saving downloaded binary data as well as text.

Example (similar to `tests/http.nims` in the NimPacker repository):

```nim
const driverUrl = "https://storage.googleapis.com/chrome-for-testing-public/122.0.6261.57/mac-arm64/chromedriver-mac-arm64.zip"

let resp = httpGet(driverUrl, timeout = 120)
if resp.code == 200:
  writeFile("drivers/chromedriver.zip", resp.body)

# Body-only fetch and a JSON POST:
let text = httpFetch("https://example.com/version.txt")
let created = httpPost(
  "https://api.example.com/artifacts",
  headers = @[("Content-Type", "application/json")],
  body = """{"version":"1.0.0"}"""
)
```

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

`post_build.nims` is executed by the external `nim e` interpreter rather than NimPacker's embedded script VM. The built-in `httpFetch` / `httpGet` / `httpPost` / `httpPut` / `httpPatch` / `httpDelete` / `httpHead` and `emptyHttpHeaders` helpers above are also injected there with the same parameters and return an object with `code`, `body`, `headers`, and `url` fields. Standard NimScript `writeFile(name, content)` is available there too for saving binary or text response bodies (the `webby.HttpHeaders` type itself is only exported to `meta.nims`, but `headers` fields and `seq[(string, string)]` work the same).

Because `nim e`'s compile-time VM cannot call `puppy`'s native C/Objective-C backend directly, `import puppy` fails inside `post_build.nims`. Use the injected `http*` helpers instead: they forward each request to the `nimpacker` executable (`nimpacker __http`), which runs `puppy` natively and passes back status code, headers, URL, and raw response body (safe for binary downloads).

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
