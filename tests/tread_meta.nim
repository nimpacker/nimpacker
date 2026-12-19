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
doAssert metaInfo.CFBundleVersion == "7"
doAssert metaInfo.CFBundleShortVersionString == "1.2.3"
doAssert metaInfo.infoPlistTemplate == "templates/Info.plist"
doAssert metaInfo.extensions.len == 1
doAssert metaInfo.extensions[0].name == "DemoExtension"
doAssert metaInfo.extensions[0].source == "src/extension.nim"
doAssert metaInfo.extensions[0].bundleIdentifier == "com.example.nimpacker.extension"
doAssert metaInfo.extensions[0].executableName == "DemoExtension"
doAssert metaInfo.extensions[0].packageType == "XPC!"
doAssert metaInfo.extensions[0].minimumSystemVersion == "14.0"
doAssert metaInfo.extensions[0].embedPath == "Contents/Extensions/DemoExtension.appex"
doAssert metaInfo.extensions[0].infoPlistTemplate == "templates/extension.plist"
doAssert metaInfo.extensions[0].flags == @["--passC:-fapplication-extension"]
doAssert metaInfo.helperApps.len == 1
doAssert metaInfo.helperApps[0].name == "DemoHelper"
doAssert metaInfo.helperApps[0].bundleIdentifier == "com.example.nimpacker.helper"
doAssert metaInfo.helperApps[0].executableName == "demo-helper"
doAssert metaInfo.helperApps[0].outputPath == "build/macos/Release/DemoHelper.app"
doAssert metaInfo.helperApps[0].flags == @["--opt:speed"]

let variantPath = currentSourcePath.parentDir / "meta_defines.nims"
let webdavMeta = getMetaInfo(variantPath)
doAssert webdavMeta.productName == "Defines-WebDAV"
let fskitMeta = getMetaInfo(variantPath, @[("DlnaBridgeBackend", "FSKit")])
doAssert fskitMeta.productName == "Defines-FSKit"
