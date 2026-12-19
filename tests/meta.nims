
productName = "NimPacker"
bundleIdentifier = "com.example.nimpacker"
CFBundleDevelopmentRegion = "en"
CFBundleLocalizations = @["en", "zh-Hans"]
NSLocalNetworkUsageDescription = "Nimpacker test local network usage."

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
