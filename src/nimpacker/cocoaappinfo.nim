# https://developer.apple.com/library/archive/documentation/General/Reference/InfoPlistKeyReference/Articles/AboutInformationPropertyListFiles.html#//apple_ref/doc/uid/TP40009254-SW4

jsonSchema:
  Domain:
    NSIncludesSubdomains ?: bool
    NSExceptionAllowsInsecureHTTPLoads ?: bool
    NSExceptionMinimumTLSVersion ?: bool
    NSExceptionRequiresForwardSecrecy ?: bool
    NSRequiresCertificateTransparency ?: bool

  NSAppTransportSecurity:
    NSAllowsArbitraryLoads ?: bool
    NSAllowsLocalNetworking ?: bool
    NSExceptionDomains ?: any
  DocumentType:
    CFBundleTypeName: string # must be non empty when upload appstore
    # Deprecated in OS X v10.5
    CFBundleTypeExtensions ?: string[]
    # Deprecated in OS X v10.5
    CFBundleTypeMIMETypes ?: string[]
    LSItemContentTypes ?: string[] # https://developer.apple.com/library/archive/documentation/General/Reference/InfoPlistKeyReference/Articles/CoreFoundationKeys.html#//apple_ref/doc/uid/TP40009249-SW7
    # Editor, Viewer, Shell, or None
    CFBundleTypeRole ?: string
    LSHandlerRank ?: string
    CFBundleTypeIconFile ?: string
  # https://developer.apple.com/documentation/uniformtypeidentifiers/defining-file-and-data-types-for-your-app?language=objc
  URLType:
    CFBundleURLName: string
    CFBundleURLSchemes: string[]
    CFBundleURLIconFile ?: string
  UTTypeTagSpecification:
    "public.filename-extension": string[]
    # "public.mime-type": string
  # https://developer.apple.com/library/archive/documentation/FileManagement/Conceptual/understanding_utis/understand_utis_declare/understand_utis_declare.html
  UTExportedTypeDeclaration:
    UTTypeIdentifier: string
    UTTypeReferenceURL ?: string
    UTTypeDescription ?: string
    UTTypeIconFile ?: string
    UTTypeConformsTo ?: string[]
    UTTypeTagSpecification: any
  CocoaAppInfo:
    CFBundleDisplayName: string
    CFBundleName ?: string
    CFBundleVersion: string
    CFBundleShortVersionString: string # required for uploading .pkg to appstore
    LSApplicationCategoryType ?: string # required for uploading .pkg to appstore
    ITSAppUsesNonExemptEncryption ?: bool # required for uploading .pkg to appstore
    CFBundleSupportedPlatforms: string[] # required for uploading .pkg to appstore
    CFBundleDevelopmentRegion ?: string
    CFBundleLocalizations ?: string[]
    CFBundleAllowMixedLocalizations ?: bool
    CFBundleURLTypes ?: URLType[]
    LSApplicationQueriesSchemes ?: string[]
    # Xcode generates this key automatically when you build a bundle and you should not change it manually. The value for this key is currently 6.0.
    # see: https://developer.apple.com/library/archive/documentation/General/Reference/InfoPlistKeyReference/Articles/CoreFoundationKeys.html#//apple_ref/doc/uid/20001431-102088
    CFBundleInfoDictionaryVersion: string  
    # For macOS apps, make sure that you set the copyright key in the information property list before you upload your app to App Store Connect.
    # see: https://help.apple.com/xcode/mac/current/#/dev91fe7130a
    NSHumanReadableCopyright ?: string
    LSMinimumSystemVersion ?: string # required for Mac App Store
    CFBundleExecutable: string
    CFBundleIdentifier ?: string
    CFBundlePackageType ?: string
    NSAppTransportSecurity ?: NSAppTransportSecurity
    NSHighResolutionCapable ?: bool
    CFBundleIconName ?: string
    CFBundleDocumentTypes ?: DocumentType[]
    UTExportedTypeDeclarations ?: UTExportedTypeDeclaration[]
    # Privacy - Camera/Microphone
    NSCameraUsageDescription ?: string
    NSMicrophoneUsageDescription ?: string
    # Privacy - Location
    NSLocationUsageDescription ?: string
    NSLocationWhenInUseUsageDescription ?: string
    NSLocationAlwaysUsageDescription ?: string
    # Privacy - Contacts/Calendars/Reminders
    NSContactsUsageDescription ?: string
    NSCalendarsUsageDescription ?: string
    NSRemindersUsageDescription ?: string
    # Privacy - Photo/Media
    NSPhotoLibraryUsageDescription ?: string
    NSAppleMusicUsageDescription ?: string
    # Privacy - Other
    NSBluetoothAlwaysUsageDescription ?: string
    NSBluetoothPeripheralUsageDescription ?: string
    NSSpeechRecognitionUsageDescription ?: string
    NSLocalNetworkUsageDescription ?: string
    NSAppleEventsUsageDescription ?: string
    NSDesktopFolderUsageDescription ?: string
    NSDocumentsFolderUsageDescription ?: string
    NSDownloadsFolderUsageDescription ?: string
    NSNetworkVolumesUsageDescription ?: string
    NSRemovableVolumesUsageDescription ?: string
    NSCameraReactionEffectEnabled ?: bool
    # App Behavior
    LSUIElement ?: bool
    LSBackgroundOnly ?: bool
    LSMultipleInstancesProhibited ?: bool
    NSSupportsAutomaticTermination ?: bool
    NSSupportsSuddenTermination ?: bool
    # Security
    CSResourcesFileMapped ?: bool
    # User Interface
    NSRequiresAquaSystemAppearance ?: bool
    NSPrincipalClass ?: string
    NSSupportsAutomaticGraphicsSwitching ?: bool
    NSAccentColorName ?: string
    NSSupportsLiveActivities ?: bool
    # Help
    CFBundleHelpBookFolder ?: string
    CFBundleHelpBookName ?: string
