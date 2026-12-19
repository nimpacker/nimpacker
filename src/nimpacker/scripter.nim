import os, json
import nimscripter, nimscripter/[variables, vmops], puppy, webby
import ./packageinfo

exportTo(myImpl, DocumentTypeRole)
exportTo(myImpl, HandlerRank)
exportTo(myImpl, DocumentType)
exportTo(myImpl, URLType)
exportTo(myImpl, ExtensionTarget)
exportTo(myImpl, HelperAppTarget)
exportTo(myImpl, PrivilegesRequired)
exportTo(myImpl, ExecutionLevel)
exportTo(myImpl, TagSpec)
exportTo(myImpl, ExportedTypeDeclaration)

addVariable(myImpl, productName, string)
addVariable(myImpl, appId, string)
addVariable(myImpl, bundleIdentifier, string)
addVariable(myImpl, urlTypes, seq[URLType])
addVariable(myImpl, extensions, seq[ExtensionTarget])
addVariable(myImpl, helperApps, seq[HelperAppTarget])
addVariable(myImpl, LSApplicationQueriesSchemes, seq[string])
addVariable(myImpl, appUsesNonExemptEncryption, bool)
addVariable(myImpl, supportedPlatforms, seq[string])
addVariable(myImpl, minimumSystemVersion, string)
addVariable(myImpl, CFBundleVersion, string)
addVariable(myImpl, CFBundleShortVersionString, string)
addVariable(myImpl, infoPlistTemplate, string)
addVariable(myImpl, CFBundleDevelopmentRegion, string)
addVariable(myImpl, CFBundleLocalizations, seq[string])
addVariable(myImpl, CFBundleAllowMixedLocalizations, bool)
addVariable(myImpl, NSPrincipalClass, string)
addVariable(myImpl, NSSupportsAutomaticGraphicsSwitching, bool)
addVariable(myImpl, copyright, string)
addVariable(myImpl, useZopfli, bool)

addVariable(myImpl, fileAssociations, seq[DocumentType])
addVariable(myImpl, exportedTypeDeclarations, seq[ExportedTypeDeclaration])
addVariable(myImpl, maintainer, string)
addVariable(myImpl, homepage, string)
addVariable(myImpl, linuxCategories, seq[string])
addVariable(myImpl, macosCategory, string)
addVariable(myImpl, linuxDepends, seq[string])
addVariable(myImpl, runAsAdmin, bool)
addVariable(myImpl, privilegesRequired, PrivilegesRequired)
addVariable(myImpl, executionLevel, ExecutionLevel)

# Privacy - Camera/Microphone
addVariable(myImpl, NSCameraUsageDescription, string)
addVariable(myImpl, NSMicrophoneUsageDescription, string)
# Privacy - Location
addVariable(myImpl, NSLocationUsageDescription, string)
addVariable(myImpl, NSLocationWhenInUseUsageDescription, string)
addVariable(myImpl, NSLocationAlwaysUsageDescription, string)
# Privacy - Contacts/Calendars/Reminders
addVariable(myImpl, NSContactsUsageDescription, string)
addVariable(myImpl, NSCalendarsUsageDescription, string)
addVariable(myImpl, NSRemindersUsageDescription, string)
# Privacy - Photo/Media
addVariable(myImpl, NSPhotoLibraryUsageDescription, string)
addVariable(myImpl, NSAppleMusicUsageDescription, string)
# Privacy - Other
addVariable(myImpl, NSBluetoothAlwaysUsageDescription, string)
addVariable(myImpl, NSBluetoothPeripheralUsageDescription, string)
addVariable(myImpl, NSSpeechRecognitionUsageDescription, string)
addVariable(myImpl, NSLocalNetworkUsageDescription, string)
addVariable(myImpl, NSAppleEventsUsageDescription, string)
addVariable(myImpl, NSDesktopFolderUsageDescription, string)
addVariable(myImpl, NSDocumentsFolderUsageDescription, string)
addVariable(myImpl, NSDownloadsFolderUsageDescription, string)
addVariable(myImpl, NSNetworkVolumesUsageDescription, string)
addVariable(myImpl, NSRemovableVolumesUsageDescription, string)
addVariable(myImpl, NSCameraReactionEffectEnabled, bool)
# App Behavior
addVariable(myImpl, LSUIElement, bool)
addVariable(myImpl, LSBackgroundOnly, bool)
addVariable(myImpl, LSMultipleInstancesProhibited, bool)
addVariable(myImpl, NSSupportsAutomaticTermination, bool)
addVariable(myImpl, NSSupportsSuddenTermination, bool)
# Security
addVariable(myImpl, CSResourcesFileMapped, bool)
# User Interface
addVariable(myImpl, NSRequiresAquaSystemAppearance, bool)
addVariable(myImpl, NSAccentColorName, string)
addVariable(myImpl, NSSupportsLiveActivities, bool)
# Help
addVariable(myImpl, CFBundleHelpBookFolder, string)
addVariable(myImpl, CFBundleHelpBookName, string)
exportTo(myImpl, webby.HttpHeaders)
exportTo(myImpl, puppy.Response)

proc writeFile(name, content: string) =
  syncio.writeFile(name, content)

exportTo(myImpl, emptyHttpHeaders)
exportTo(myImpl, writeFile)

proc httpGet(url: string, headers: seq[(string, string)] = @[], timeout: float32 = 60): Response =
  get(url, headers, timeout)

proc httpFetch(url: string, headers: seq[(string, string)] = @[]): string =
  fetch(url, headers)

proc httpPost(url: string, headers: seq[(string, string)] = @[], body: sink string = "", timeout: float32 = 60): Response =
  post(url, headers, body, timeout)

proc httpPut(url: string, headers: seq[(string, string)] = @[], body: sink string = "", timeout: float32 = 60): Response =
  put(url, headers, body, timeout)

proc httpPatch(url: string, headers: seq[(string, string)] = @[], body: sink string = "", timeout: float32 = 60): Response =
  patch(url, headers, body, timeout)

proc httpDelete(url: string, headers: seq[(string, string)] = @[], timeout: float32 = 60): Response =
  delete(url, headers, timeout)

proc httpHead(url: string, headers: seq[(string, string)] = @[], timeout: float32 = 60): Response =
  head(url, headers, timeout)

exportTo(myImpl, httpFetch)
exportTo(myImpl, httpGet)
exportTo(myImpl, httpPost)
exportTo(myImpl, httpPut)
exportTo(myImpl, httpPatch)
exportTo(myImpl, httpDelete)
exportTo(myImpl, httpHead)

addVmops(myImpl)

const
  scriptProcs* = implNimScriptModule(myImpl)
  DefaultMetaPath* = "nimpacker" / "meta.nims"

proc getMetaInfo*(metaPath = DefaultMetaPath,
                  defines: seq[(string, string)] = @[]): MetaInfo =
  result = new MetaInfo
  if fileExists(metaPath):
    let ourScript = NimScriptFile(readFile(metaPath))
    let allDefines = @[("nimscript", "true"), ("nimconfig", "true")] & defines
    let intr = loadScript(ourScript, scriptProcs, defines = allDefines)
    let productName = intr.getGlobalVariable[:string]("productName")
    let appId = intr.getGlobalVariable[:string]("appId")
    let bundleIdentifier = intr.getGlobalVariable[:string]("bundleIdentifier")
    let urlTypes = intr.getGlobalVariable[:seq[URLType]]("urlTypes")
    let extensions = intr.getGlobalVariable[:seq[ExtensionTarget]]("extensions")
    let helperApps = intr.getGlobalVariable[:seq[HelperAppTarget]]("helperApps")
    let lsApplicationQueriesSchemes = intr.getGlobalVariable[:seq[string]]("LSApplicationQueriesSchemes")
    let fileAssociations = intr.getGlobalVariable[:seq[DocumentType]]("fileAssociations")
    let exportedTypeDeclarations = intr.getGlobalVariable[:seq[ExportedTypeDeclaration]]("exportedTypeDeclarations")
    var maintainer = intr.getGlobalVariable[:string]("maintainer")
    if maintainer.len == 0: maintainer = "YOUR NAME <EMAIL>"
    let homepage = intr.getGlobalVariable[:string]("homepage")
    let linuxCategories = intr.getGlobalVariable[:seq[string]]("linuxCategories")
    let linuxDepends = intr.getGlobalVariable[:seq[string]]("linuxDepends")
    let runAsAdmin = intr.getGlobalVariable[:bool]("runAsAdmin")
    let privilegesRequired = intr.getGlobalVariable[:PrivilegesRequired]("privilegesRequired")
    let executionLevel = intr.getGlobalVariable[:ExecutionLevel]("executionLevel")
    let macosCategory = intr.getGlobalVariable[:string]("macosCategory")
    let appUsesNonExemptEncryption = intr.getGlobalVariable[:bool]("appUsesNonExemptEncryption")
    let supportedPlatforms = intr.getGlobalVariable[:seq[string]]("supportedPlatforms")
    let minimumSystemVersion = intr.getGlobalVariable[:string]("minimumSystemVersion")
    let cfBundleVersion = intr.getGlobalVariable[:string]("CFBundleVersion")
    let cfBundleShortVersionString = intr.getGlobalVariable[:string]("CFBundleShortVersionString")
    let infoPlistTemplate = intr.getGlobalVariable[:string]("infoPlistTemplate")
    let cfBundleDevelopmentRegion = intr.getGlobalVariable[:string]("CFBundleDevelopmentRegion")
    let cfBundleLocalizations = intr.getGlobalVariable[:seq[string]]("CFBundleLocalizations")
    let cfBundleAllowMixedLocalizations = intr.getGlobalVariable[:bool]("CFBundleAllowMixedLocalizations")
    let nsPrincipalClass = intr.getGlobalVariable[:string]("NSPrincipalClass")
    let nsSupportsAutomaticGraphicsSwitching = intr.getGlobalVariable[:bool]("NSSupportsAutomaticGraphicsSwitching")
    let copyright = intr.getGlobalVariable[:string]("copyright")
    let useZopfli = intr.getGlobalVariable[:bool]("useZopfli")
    result.productName = productName
    result.appId = appId
    result.bundleIdentifier = bundleIdentifier
    result.urlTypes = urlTypes
    result.extensions = extensions
    result.helperApps = helperApps
    result.LSApplicationQueriesSchemes = lsApplicationQueriesSchemes
    result.fileAssociations = fileAssociations
    result.exportedTypeDeclarations = exportedTypeDeclarations
    result.maintainer = maintainer
    result.homepage = homepage
    result.linuxCategories = linuxCategories
    result.linuxDepends = linuxDepends
    result.runAsAdmin = runAsAdmin
    result.privilegesRequired = privilegesRequired
    result.executionLevel = executionLevel
    result.macosCategory = macosCategory
    result.appUsesNonExemptEncryption = appUsesNonExemptEncryption
    # "iPhoneOS" "MacOSX" "WatchOS" "AppleTVOS"
    result.supportedPlatforms = if supportedPlatforms.len > 0: supportedPlatforms else: @["MacOSX"]
    result.copyright = copyright
    result.minimumSystemVersion = minimumSystemVersion
    result.CFBundleVersion = cfBundleVersion
    result.CFBundleShortVersionString = cfBundleShortVersionString
    result.infoPlistTemplate = infoPlistTemplate
    result.CFBundleDevelopmentRegion = cfBundleDevelopmentRegion
    result.CFBundleLocalizations = cfBundleLocalizations
    result.CFBundleAllowMixedLocalizations = cfBundleAllowMixedLocalizations
    result.NSPrincipalClass = nsPrincipalClass
    result.NSSupportsAutomaticGraphicsSwitching = nsSupportsAutomaticGraphicsSwitching
    result.useZopfli = useZopfli
    # Privacy - Camera/Microphone
    result.NSCameraUsageDescription = intr.getGlobalVariable[:string]("NSCameraUsageDescription")
    result.NSMicrophoneUsageDescription = intr.getGlobalVariable[:string]("NSMicrophoneUsageDescription")
    # Privacy - Location
    result.NSLocationUsageDescription = intr.getGlobalVariable[:string]("NSLocationUsageDescription")
    result.NSLocationWhenInUseUsageDescription = intr.getGlobalVariable[:string]("NSLocationWhenInUseUsageDescription")
    result.NSLocationAlwaysUsageDescription = intr.getGlobalVariable[:string]("NSLocationAlwaysUsageDescription")
    # Privacy - Contacts/Calendars/Reminders
    result.NSContactsUsageDescription = intr.getGlobalVariable[:string]("NSContactsUsageDescription")
    result.NSCalendarsUsageDescription = intr.getGlobalVariable[:string]("NSCalendarsUsageDescription")
    result.NSRemindersUsageDescription = intr.getGlobalVariable[:string]("NSRemindersUsageDescription")
    # Privacy - Photo/Media
    result.NSPhotoLibraryUsageDescription = intr.getGlobalVariable[:string]("NSPhotoLibraryUsageDescription")
    result.NSAppleMusicUsageDescription = intr.getGlobalVariable[:string]("NSAppleMusicUsageDescription")
    # Privacy - Other
    result.NSBluetoothAlwaysUsageDescription = intr.getGlobalVariable[:string]("NSBluetoothAlwaysUsageDescription")
    result.NSBluetoothPeripheralUsageDescription = intr.getGlobalVariable[:string]("NSBluetoothPeripheralUsageDescription")
    result.NSSpeechRecognitionUsageDescription = intr.getGlobalVariable[:string]("NSSpeechRecognitionUsageDescription")
    result.NSLocalNetworkUsageDescription = intr.getGlobalVariable[:string]("NSLocalNetworkUsageDescription")
    result.NSAppleEventsUsageDescription = intr.getGlobalVariable[:string]("NSAppleEventsUsageDescription")
    result.NSDesktopFolderUsageDescription = intr.getGlobalVariable[:string]("NSDesktopFolderUsageDescription")
    result.NSDocumentsFolderUsageDescription = intr.getGlobalVariable[:string]("NSDocumentsFolderUsageDescription")
    result.NSDownloadsFolderUsageDescription = intr.getGlobalVariable[:string]("NSDownloadsFolderUsageDescription")
    result.NSNetworkVolumesUsageDescription = intr.getGlobalVariable[:string]("NSNetworkVolumesUsageDescription")
    result.NSRemovableVolumesUsageDescription = intr.getGlobalVariable[:string]("NSRemovableVolumesUsageDescription")
    result.NSCameraReactionEffectEnabled = intr.getGlobalVariable[:bool]("NSCameraReactionEffectEnabled")
    # App Behavior
    result.LSUIElement = intr.getGlobalVariable[:bool]("LSUIElement")
    result.LSBackgroundOnly = intr.getGlobalVariable[:bool]("LSBackgroundOnly")
    result.LSMultipleInstancesProhibited = intr.getGlobalVariable[:bool]("LSMultipleInstancesProhibited")
    result.NSSupportsAutomaticTermination = intr.getGlobalVariable[:bool]("NSSupportsAutomaticTermination")
    result.NSSupportsSuddenTermination = intr.getGlobalVariable[:bool]("NSSupportsSuddenTermination")
    # Security
    result.CSResourcesFileMapped = intr.getGlobalVariable[:bool]("CSResourcesFileMapped")
    # User Interface
    result.NSRequiresAquaSystemAppearance = intr.getGlobalVariable[:bool]("NSRequiresAquaSystemAppearance")
    result.NSAccentColorName = intr.getGlobalVariable[:string]("NSAccentColorName")
    result.NSSupportsLiveActivities = intr.getGlobalVariable[:bool]("NSSupportsLiveActivities")
    # Help
    result.CFBundleHelpBookFolder = intr.getGlobalVariable[:string]("CFBundleHelpBookFolder")
    result.CFBundleHelpBookName = intr.getGlobalVariable[:string]("CFBundleHelpBookName")

proc exec*(path: string) =
  if fileExists(path):
    let ourScript = NimScriptFile(readFile(path))
    let intr = loadScript(ourScript, scriptProcs)
