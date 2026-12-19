
productName = "NimPacker"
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
