import os
import nimpacker/scripter


let path =  currentSourcePath.parentDir / "meta.nims"
let metaInfo = getMetaInfo(path)

doAssert metaInfo.productName == "NimPacker"
doAssert metaInfo.fileAssociations.len > 0
doAssert metaInfo.homepage == "https://nim-lang.org"
doAssert metaInfo.bundleIdentifier == "com.example.nimpacker"
doAssert metaInfo.CFBundleDevelopmentRegion == "en"
doAssert metaInfo.CFBundleLocalizations == @["en", "zh-Hans"]
doAssert metaInfo.NSLocalNetworkUsageDescription == "Nimpacker test local network usage."
doAssert metaInfo.NSAppleEventsUsageDescription == "Nimpacker test Apple events usage."
doAssert metaInfo.NSDesktopFolderUsageDescription == "Nimpacker test desktop folder usage."
doAssert metaInfo.NSDocumentsFolderUsageDescription == "Nimpacker test documents folder usage."
doAssert metaInfo.NSDownloadsFolderUsageDescription == "Nimpacker test downloads folder usage."
doAssert metaInfo.NSNetworkVolumesUsageDescription == "Nimpacker test network volumes usage."
doAssert metaInfo.NSRemovableVolumesUsageDescription == "Nimpacker test removable volumes usage."
doAssert metaInfo.CFBundleAllowMixedLocalizations
doAssert metaInfo.LSApplicationQueriesSchemes == @["http", "https"]
doAssert metaInfo.NSPrincipalClass == "NSApplication"
doAssert metaInfo.NSSupportsAutomaticGraphicsSwitching
doAssert metaInfo.urlTypes.len == 1
doAssert metaInfo.urlTypes[0].name == "NimPacker URL"
doAssert metaInfo.urlTypes[0].schemes == @["nimpacker"]
doAssert metaInfo.urlTypes[0].iconFile == "app.icns"
