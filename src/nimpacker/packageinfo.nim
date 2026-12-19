
type PackageInfo* = ref object
  name*: string
  version*: string
  author*: string
  desc*: string
  license*: string
  srcDir*: string
  bin*: seq[string]

type DocumentTypeRole* = enum
  None = "None"
  Editor = "Editor"
  Viewer = "Viewer"
  Shell = "Shell"

type HandlerRank* = enum
  Default = "Default"
  Owner = "Owner"
  Alternate = "Alternate"
  None = "None"

type DocumentType* = ref object
  name*: string
  exts*: seq[string]
  mimes*: seq[string]
  role*: DocumentTypeRole
  rank*: HandlerRank
  utis*: seq[string]
  iconFile*: string

type TagSpec* = ref object
  # mime*: string
  exts*: seq[string]

type URLType* = ref object
  name*: string
  schemes*: seq[string]
  iconFile*: string

type ExtensionTarget* = ref object
  name*: string
  source*: string
  bundleIdentifier*: string
  executableName*: string
  displayName*: string
  packageType*: string
  minimumSystemVersion*: string
  embedPath*: string
  infoPlistTemplate*: string
  flags*: seq[string]

type HelperAppTarget* = ref object
  name*: string
  source*: string
  bundleIdentifier*: string
  executableName*: string
  displayName*: string
  packageType*: string
  minimumSystemVersion*: string
  outputPath*: string
  infoPlistTemplate*: string
  flags*: seq[string]

type ExportedTypeDeclaration* = ref object
  identifier*: string
  referenceURL*: string
  description*: string
  iconFile*: string
  conformsTo*: seq[string]
  tagSpec*: TagSpec

type PrivilegesRequired* = enum
  admin = "admin"
  lowest = "lowest"

type ExecutionLevel* = enum
  asInvoker = "asInvoker"
  requireAdministrator = "requireAdministrator"
  highestAvailable = "highestAvailable"

type MetaInfo* = ref object
  productName*: string
  appId*: string
  bundleIdentifier*: string
  fileAssociations*: seq[DocumentType]
  urlTypes*: seq[URLType]
  extensions*: seq[ExtensionTarget]
  helperApps*: seq[HelperAppTarget]
  LSApplicationQueriesSchemes*: seq[string]
  maintainer*: string # deb Maintainer
  homepage*: string # deb and exe Homepage
  linuxCategories*: seq[string]
  linuxDepends*: seq[string]
  privilegesRequired*: PrivilegesRequired
  runAsAdmin*: bool
  executionLevel*: ExecutionLevel
  exportedTypeDeclarations*: seq[ExportedTypeDeclaration]
  macosCategory*: string
  appUsesNonExemptEncryption*: bool
  supportedPlatforms*: seq[string]
  copyright*: string
  minimumSystemVersion*: string
  useZopfli*: bool
  CFBundleVersion*: string
  CFBundleShortVersionString*: string
  infoPlistTemplate*: string
  CFBundleDevelopmentRegion*: string
  CFBundleLocalizations*: seq[string]
  CFBundleAllowMixedLocalizations*: bool
  NSPrincipalClass*: string
  NSSupportsAutomaticGraphicsSwitching*: bool
  # macOS Info.plist privacy and app configuration keys
  NSCameraUsageDescription*: string
  NSMicrophoneUsageDescription*: string
  NSLocationUsageDescription*: string
  NSLocationWhenInUseUsageDescription*: string
  NSLocationAlwaysUsageDescription*: string
  NSContactsUsageDescription*: string
  NSCalendarsUsageDescription*: string
  NSRemindersUsageDescription*: string
  NSPhotoLibraryUsageDescription*: string
  NSAppleMusicUsageDescription*: string
  NSBluetoothAlwaysUsageDescription*: string
  NSBluetoothPeripheralUsageDescription*: string
  NSSpeechRecognitionUsageDescription*: string
  NSLocalNetworkUsageDescription*: string
  NSAppleEventsUsageDescription*: string
  NSDesktopFolderUsageDescription*: string
  NSDocumentsFolderUsageDescription*: string
  NSDownloadsFolderUsageDescription*: string
  NSNetworkVolumesUsageDescription*: string
  NSRemovableVolumesUsageDescription*: string
  NSCameraReactionEffectEnabled*: bool
  LSUIElement*: bool
  LSBackgroundOnly*: bool
  LSMultipleInstancesProhibited*: bool
  NSSupportsAutomaticTermination*: bool
  NSSupportsSuddenTermination*: bool
  CSResourcesFileMapped*: bool
  NSRequiresAquaSystemAppearance*: bool
  NSAccentColorName*: string
  NSSupportsLiveActivities*: bool
  CFBundleHelpBookFolder*: string
  CFBundleHelpBookName*: string