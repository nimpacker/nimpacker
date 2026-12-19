
productName = "NimPacker"
CFBundleVersion = "7"
CFBundleShortVersionString = "1.2.3"
infoPlistTemplate = "templates/Info.plist"
extensions = @[
  ExtensionTarget(
    name: "DemoExtension",
    source: "src/extension.nim",
    bundleIdentifier: "com.example.nimpacker.extension",
    executableName: "DemoExtension",
    displayName: "Demo Extension",
    packageType: "XPC!",
    minimumSystemVersion: "14.0",
    embedPath: "Contents/Extensions/DemoExtension.appex",
    infoPlistTemplate: "templates/extension.plist",
    flags: @["--passC:-fapplication-extension"]
  )
]
helperApps = @[
  HelperAppTarget(
    name: "DemoHelper",
    source: "src/helper.nim",
    bundleIdentifier: "com.example.nimpacker.helper",
    executableName: "demo-helper",
    displayName: "Demo Helper",
    packageType: "APPL",
    minimumSystemVersion: "14.0",
    outputPath: "build/macos/Release/DemoHelper.app",
    infoPlistTemplate: "templates/helper.plist",
    flags: @["--opt:speed"]
  )
]
bundleIdentifier = "com.example.nimpacker"
CFBundleDevelopmentRegion = "en"
CFBundleLocalizations = @["en", "zh-Hans"]
NSLocalNetworkUsageDescription = "Nimpacker test local network usage."
NSAppleEventsUsageDescription = "Nimpacker test Apple events usage."
NSDesktopFolderUsageDescription = "Nimpacker test desktop folder usage."
NSDocumentsFolderUsageDescription = "Nimpacker test documents folder usage."
NSDownloadsFolderUsageDescription = "Nimpacker test downloads folder usage."
NSNetworkVolumesUsageDescription = "Nimpacker test network volumes usage."
NSRemovableVolumesUsageDescription = "Nimpacker test removable volumes usage."
CFBundleAllowMixedLocalizations = true
LSApplicationQueriesSchemes = @["http", "https"]
NSPrincipalClass = "NSApplication"
NSSupportsAutomaticGraphicsSwitching = true
urlTypes = @[
  URLType(name: "NimPacker URL", schemes: @["nimpacker"], iconFile: "app.icns")
]

fileAssociations = @[
    DocumentType(
        name: "Spreadsheet",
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
