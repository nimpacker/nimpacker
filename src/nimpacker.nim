import std/[os, json, tables, osproc, strutils, sequtils, strformat, oids, options, distros, algorithm]
import cligen
import plists
import icon
import icon/icns
import icon/ico
import imageman/images
import imageman/colors
import zopflipng
import rcedit
include nimpacker/packageinfo_schema
include nimpacker/cocoaappinfo
import nimpacker/[packageinfo, scripter,resized_quality]
import nimpacker/[innosetup_script, linux, macos, appimage, windows]


when NimMajor >= 2:
  import checksums/md5
else:
  import std/md5

type
  IconImage = tuple[size: int, image: Image[ColorRGBAU]]

const DEBUG_OPTS = " --verbose --debug "
const RELEASE_OPTS = " -d:release " # -d:noSignalHandler --exceptions:quirky
const CACHE_DIR_NAME = ".nimpacker_cache"
const CFBundleInfoDictionaryVersion = "6.0"

proc getPkgInfo(): PackageInfo =
  let (output, exitCode) = execCmdEx("nimble dump --json --silent", workingDir = getCurrentDir())
  if exitCode != 0:
    quit("Error: Failed to get package info from nimble. Exit code: " & $exitCode & ", Output: " & output)
  let jsonNode = parseJson(output)
  result = to(jsonNode, PackageInfo)

proc getBinaryName(binPath: string): string =
  ## Extract just the binary name from a path like "subdir/tool2" -> "tool2"
  result = splitPath(binPath).tail

proc getBinaryDir(binPath: string): string =
  ## Get the directory part of a binary path like "subdir/tool2" -> "subdir"
  let (dir, _) = splitPath(binPath)
  result = dir

proc stripExeSuffix(binPath: string): string =
  ## nimble dump on Windows reports bin entries with a .exe suffix.
  if binPath.endsWith(".exe"): binPath[0 ..< ^4] else: binPath

proc moveAllBinaries(pkgInfo: PackageInfo, targetDir: string) =
  ## Move all binaries from the build to the target directory, preserving directory structure (Linux/macOS version)
  let pwd = getCurrentDir()

  for binPath in pkgInfo.bin:
    # Try the exact path first
    var srcPath = pwd / binPath

    if not fileExists(srcPath):
      # Try with .out extension
      let (srcDir, srcFile) = splitPath(srcPath)
      srcPath = srcDir / (srcFile & ".out")

    if fileExists(srcPath):
      # For Linux/macOS, preserve actual filename (including .out extension)
      let (_, srcFile) = splitPath(srcPath)
      let dstPath = targetDir / binPath

      # Create destination directory if it doesn't exist
      let dstDir = dstPath.parentDir()
      if dstDir.len > 0 and not dirExists(dstDir):
        createDir(dstDir)

      # Move the file as-is, preserving the actual filename
      let finalDstPath = dstDir / srcFile
      moveFile(srcPath, finalDstPath)
      echo "Moved binary: ", srcPath, " -> ", finalDstPath
    else:
      let (srcDir, srcFile) = splitPath(pwd / binPath)
      echo "Warning: Binary not found: ", binPath, " (tried: ", pwd / binPath, ", ", srcDir / (srcFile & ".out"), ")"

proc baseCmd(base: seq[string], release: bool, flags: seq[
    string]): seq[string] =
  result = base
  result.add flags
  let opts = if not release: DEBUG_OPTS else: RELEASE_OPTS
  result.add opts

proc getAppDir(target: string, release: bool, name = ""): string =
  let pkgInfo = getPkgInfo()
  let pwd = getCurrentDir()
  let buildDir = pwd / "build" / target
  let subDir = if release: "Release" else: "Debug"
  result = buildDir / subDir
  if target == "macos":
    let resName = if name.len > 0: name else: pkgInfo.name
    result = result / resName & ".app"

proc loadIconImage(path: string): Image[ColorRGBAU] =
  ## Load an icon PNG and report decode errors instead of returning a nil.
  let res = zopflipng.loadPNG32(string, path)
  if res.isErr:
    quit("Error: failed to load icon '" & path & "': " & res.error)
  let png = res.get()
  if png.width <= 0 or png.height <= 0 or
     png.data.len != png.width * png.height * 4:
    quit("Error: invalid icon image '" & path & "'")
  result = initImage[ColorRGBAU](png.width, png.height)
  copyMem(result.data[0].unsafeAddr, png.data[0].unsafeAddr, png.data.len)

proc resizeIconImages(img: Image[ColorRGBAU], sizes: seq[int]): seq[IconImage] =
  var sortedSizes = sizes
  sortedSizes.sort(SortOrder.Descending)
  var prevImg = img
  for size in sortedSizes:
    let resized = prevImg.resizedHighQuality(size)
    result.add((size, resized))
    prevImg = resized
  result.sort(proc (a, b: IconImage): int = cmp(a.size, b.size))

proc genImages(img: Image[ColorRGBAU], sizes: seq[int], useZopfli: bool = false): seq[ImageInfo] =
  let tempDir = getTempDir()
  let id = $genOid()

  for item in resizeIconImages(img, sizes):
    let size = item.size
    let img2 = item.image
    let tmpName = tempDir / (id & $size & ".png")
    let optName = tempDir / (id & $size & "opt.png")
    let ad = cast[ptr UnCheckedArray[byte]](img2.data[0].unsafeAddr)
    let saveRes = zopflipng.savePNG32(tmpName, toOpenArray(ad, 0,
        img2.data.len * 4 - 1), img2.width, img2.height)
    if saveRes.isErr:
      quit("Error: failed to write icon image '" & tmpName & "': " & saveRes.error)

    var filePath = tmpName
    if useZopfli:
      try:
        optimizePNG(tmpName, optName)
        if fileExists(optName):
          filePath = optName
      except CatchableError as e:
        if e.msg != "not enough input to encode":
          stderr.write(e.msg & "\n")
    result.add(ImageInfo(size: size, filePath: filePath))

proc u16le(v: int): string =
  result.add char(v and 0xFF)
  result.add char((v shr 8) and 0xFF)

proc u32le(v: int): string =
  result.add char(v and 0xFF)
  result.add char((v shr 8) and 0xFF)
  result.add char((v shr 16) and 0xFF)
  result.add char((v shr 24) and 0xFF)

proc writeIco(images: seq[IconImage], path: string) =
  ## Write an ICO directly from resized images, without temporary PNG files.
  if images.len == 0:
    quit("Error: no icon images to write")
  var blobs: seq[string] = @[]
  for item in images:
    let img = item.image
    var dib = newString(img.width * img.height * 4)
    let rowBytes = img.width * 4
    for y in 0 ..< img.height:
      let dstRow = (img.height - 1 - y) * rowBytes
      for x in 0 ..< img.width:
        let c = img.data[y * img.width + x]
        let p = dstRow + x * 4
        dib[p] = char(c[2])
        dib[p + 1] = char(c[1])
        dib[p + 2] = char(c[0])
        dib[p + 3] = char(c[3])
    var bmp = newStringOfCap(40 + dib.len)
    bmp.add u32le(40)
    bmp.add u32le(img.width)
    bmp.add u32le(img.height * 2)
    bmp.add u16le(1)
    bmp.add u16le(32)
    bmp.add u32le(0)
    bmp.add u32le(dib.len)
    bmp.add u32le(0)
    bmp.add u32le(0)
    bmp.add u32le(0)
    bmp.add u32le(0)
    bmp.add dib
    blobs.add bmp

  var data = ""
  data.add u16le(0)
  data.add u16le(1)
  data.add u16le(images.len)
  var offset = 6 + 16 * images.len
  for i, item in images:
    let size = item.size
    data.add char(if size >= 256: 0 else: size)
    data.add char(if size >= 256: 0 else: size)
    data.add char(0)
    data.add char(0)
    data.add u16le(1)
    data.add u16le(32)
    data.add u32le(blobs[i].len)
    data.add u32le(offset)
    offset += blobs[i].len
  for b in blobs:
    data.add b
  try:
    writeFile(path, data)
  except IOError as e:
    quit("Error: failed to write icon '" & path & "': " & e.msg)

proc actualCompileMacos(release = false, file: string, flags: seq[string]): (string, int) =
  var cmd = baseCmd(@["nimble", "c", file], release, flags)
  let finalCMD = cmd.join(" ")
  debugEcho finalCMD
  result = execCmdEx(finalCMD, options = {poUsePath}, workingDir = getCurrentDir())

proc cleanMacosBuild() =
  let pwd = getCurrentDir()
  let buildDir = pwd / "build" / "macos"
  removeDir(buildDir)

proc resolveNimpackerPath(path: string): string =
  if path.len == 0: ""
  elif path.isAbsolute: path
  else: getCurrentDir() / path

proc resolveNimpackerSource(source: string, pkgInfo: PackageInfo): string =
  if source.len == 0: return ""
  if source.isAbsolute: return source
  let pwd = getCurrentDir()
  let direct = pwd / source
  if fileExists(direct): return direct
  let inSrc = pwd / pkgInfo.srcDir / source
  if fileExists(inSrc): return inSrc
  direct

proc effectiveBundleVersion(metaInfo: MetaInfo, pkgInfo: PackageInfo): string =
  if metaInfo.CFBundleVersion.len > 0: metaInfo.CFBundleVersion else: pkgInfo.version

proc effectiveBundleShortVersion(metaInfo: MetaInfo, pkgInfo: PackageInfo): string =
  if metaInfo.CFBundleShortVersionString.len > 0: metaInfo.CFBundleShortVersionString
  else: pkgInfo.version

proc compileMacosBinary(srcFile, destPath: string, release: bool, arch: string,
                        flags: seq[string]) =
  let tmpDir = getTempDir()
  let binName = extractFilename(destPath)
  let parent = parentDir(destPath)
  if parent.len > 0 and not dirExists(parent):
    createDir(parent)
  case arch
  of "universal":
    let flagsX86 = flags & @["--cpu:amd64"]
    let flagsArm64 = flags & @["--cpu:arm64"]
    let arm64Dest = tmpDir / (binName & "_arm64")
    let x86Dest = tmpDir / (binName & "_x86_64")
    block arm64:
      let (outputCompile, exitCodeCompile) = actualCompileMacos(release, srcFile, flagsArm64 & @["-o:" & quoteShell(arm64Dest)])
      if exitCodeCompile != 0:
        quit(outputCompile)
      debugEcho outputCompile
    block amd64:
      let (outputCompile, exitCodeCompile) = actualCompileMacos(release, srcFile, flagsX86 & @["-o:" & quoteShell(x86Dest)])
      if exitCodeCompile != 0:
        quit(outputCompile)
      debugEcho outputCompile
    let cmd = @["lipo", "-create", "-output", quoteShell(destPath), quoteShell(x86Dest), quoteShell(arm64Dest)].join(" ")
    let (output, exitCode) = execCmdEx(cmd)
    if exitCode != 0:
      quit(output)
    debugEcho output
  of "amd64", "x86_64":
    let flagsX86 = flags & @["--cpu:amd64"]
    let (outputCompile, exitCodeCompile) = actualCompileMacos(release, srcFile, flagsX86 & @["-o:" & quoteShell(destPath)])
    if exitCodeCompile != 0:
      quit(outputCompile)
    debugEcho outputCompile
  of "arm64":
    let flagsArm64 = flags & @["--cpu:arm64"]
    let (outputCompile, exitCodeCompile) = actualCompileMacos(release, srcFile, flagsArm64 & @["-o:" & quoteShell(destPath)])
    if exitCodeCompile != 0:
      quit(outputCompile)
    debugEcho outputCompile
  else:
    quit("Unsupported architecture: " & arch)

proc createMacosApp(app_logo: string, release = false, metaInfo: MetaInfo = default(MetaInfo), flags: seq[string]) =
  ## create MacOS .app package
  let pwd: string = getCurrentDir()
  let pkgInfo = getPkgInfo()
  let buildDir = pwd / "build" / "macos"
  let subDir = if release: "Release" else: "Debug"
  let productName = metaInfo.productName
  let displayName = if productName.len > 0: productName else: pkgInfo.name
  let appDir = buildDir / subDir / displayName & ".app"
  createDir(appDir)
  let nSAppTransportSecurityJson = create(NSAppTransportSecurity,
    NSAllowsArbitraryLoads = some(true),
      NSAllowsLocalNetworking = some(true),
      NSExceptionDomains = some( %* @[
          {"localhost": {"NSExceptionAllowsInsecureHTTPLoads": true}.toTable}.toTable
          ])
  )
  let documentTypes = metaInfo.fileAssociations.mapIt(
    create(DocumentType,
      CFBundleTypeName = it.name,
      CFBundleTypeExtensions = some(it.exts),
      CFBundleTypeMIMETypes = some(it.mimes),
      LSItemContentTypes = some(it.utis),
      CFBundleTypeRole = some($it.role),
      LSHandlerRank = if it.rank != default(typeOf it.rank): some($it.rank) else: none(string),
      CFBundleTypeIconFile = if it.iconFile.len > 0: some(it.iconFile) else: none(string),
    )
  )
  let urlTypes = metaInfo.urlTypes.mapIt(
    create(URLType,
      CFBundleURLName = it.name,
      CFBundleURLSchemes = it.schemes,
      CFBundleURLIconFile = if it.iconFile.len > 0: some(it.iconFile) else: none(string)
    )
  )
  let exportedTypeDeclarations = metaInfo.exportedTypeDeclarations.mapIt(
    create(
      UTExportedTypeDeclaration,
      UTTypeIdentifier = it.identifier,
      UTTypeReferenceURL = if it.referenceURL.len > 0: some(it.referenceURL) else: none(string),
      UTTypeDescription = if it.description.len > 0: some(it.description) else: none(string),
      UTTypeIconFile = if it.iconFile.len > 0: some(it.iconFile) else: none(string),
      UTTypeConformsTo = if it.conformsTo.len > 0: some(it.conformsTo) else: none(seq[string]),
      # UTTypeTagSpecification = some(create(UTTypeTagSpecification,
      #   "public.filename-extension" = some(it.tagSpec.exts),
      #   "public.mime-type" = some(it.tagSpec.mime)
      # ))
      UTTypeTagSpecification = %* ({
        "public.filename-extension": it.tagSpec.exts
        # "public.mime-type": it.tagSpec.mime
        })
    )
  )


  let dt = if len(documentTypes) > 0: some(documentTypes) else: none(seq[DocumentType])
  # let sec = if len(wwwroot) > 0: some(nSAppTransportSecurityJson) else: none(NSAppTransportSecurity)
  let sec = none(NSAppTransportSecurity)
  let binDir = appDir / "Contents" / "MacOS"

  let mainExecutable = if fileExists(binDir / (pkgInfo.name & ".out")):
      pkgInfo.name & ".out" elif fileExists(binDir / pkgInfo.name):
        pkgInfo.name else: quit("main executable not found")
  debugEcho "Main executable: " & mainExecutable
  let appInfo = create(CocoaAppInfo,
    NSHighResolutionCapable = some(true),
    CFBundlePackageType = some("APPL"),
    CFBundleExecutable = mainExecutable,
    CFBundleDisplayName = displayName,
    CFBundleName = some(displayName), # affect menu bar title especially exectuable name diffrent.
    CFBundleVersion = effectiveBundleVersion(metaInfo, pkgInfo),
    CFBundleShortVersionString = effectiveBundleShortVersion(metaInfo, pkgInfo),
    LSApplicationCategoryType = if metaInfo.macosCategory.len > 0: some(metaInfo.macosCategory) else: none(string),
    CFBundleIdentifier = if metaInfo.bundleIdentifier.len > 0: some(metaInfo.bundleIdentifier) else: none(string),
    ITSAppUsesNonExemptEncryption = some(metaInfo.appUsesNonExemptEncryption),
    CFBundleSupportedPlatforms = metaInfo.supportedPlatforms,
    CFBundleDevelopmentRegion = if metaInfo.CFBundleDevelopmentRegion.len > 0: some(metaInfo.CFBundleDevelopmentRegion) else: none(string),
    CFBundleLocalizations = if metaInfo.CFBundleLocalizations.len > 0: some(metaInfo.CFBundleLocalizations) else: none(seq[string]),
    CFBundleAllowMixedLocalizations = some(metaInfo.CFBundleAllowMixedLocalizations),
    CFBundleURLTypes = if len(urlTypes) > 0: some(urlTypes) else: none(seq[URLType]),
    LSApplicationQueriesSchemes = if metaInfo.LSApplicationQueriesSchemes.len > 0: some(metaInfo.LSApplicationQueriesSchemes) else: none(seq[string]),
    LSMinimumSystemVersion = if metaInfo.minimumSystemVersion.len > 0: some(metaInfo.minimumSystemVersion) else: none(string),
    NSAppTransportSecurity = sec,
    CFBundleInfoDictionaryVersion = CFBundleInfoDictionaryVersion,
    NSHumanReadableCopyright = if metaInfo.copyright.len > 0: some(metaInfo.copyright) else: none(string),
    CFBundleIconName = none(string),
    CFBundleDocumentTypes = dt,
    UTExportedTypeDeclarations = if len(exportedTypeDeclarations) > 0:
      some(exportedTypeDeclarations) else: none(seq[UTExportedTypeDeclaration]),
    # Privacy - Camera/Microphone
    NSCameraUsageDescription = if metaInfo.NSCameraUsageDescription.len > 0: some(metaInfo.NSCameraUsageDescription) else: none(string),
    NSMicrophoneUsageDescription = if metaInfo.NSMicrophoneUsageDescription.len > 0: some(metaInfo.NSMicrophoneUsageDescription) else: none(string),
    # Privacy - Location
    NSLocationUsageDescription = if metaInfo.NSLocationUsageDescription.len > 0: some(metaInfo.NSLocationUsageDescription) else: none(string),
    NSLocationWhenInUseUsageDescription = if metaInfo.NSLocationWhenInUseUsageDescription.len > 0: some(metaInfo.NSLocationWhenInUseUsageDescription) else: none(string),
    NSLocationAlwaysUsageDescription = if metaInfo.NSLocationAlwaysUsageDescription.len > 0: some(metaInfo.NSLocationAlwaysUsageDescription) else: none(string),
    # Privacy - Contacts/Calendars/Reminders
    NSContactsUsageDescription = if metaInfo.NSContactsUsageDescription.len > 0: some(metaInfo.NSContactsUsageDescription) else: none(string),
    NSCalendarsUsageDescription = if metaInfo.NSCalendarsUsageDescription.len > 0: some(metaInfo.NSCalendarsUsageDescription) else: none(string),
    NSRemindersUsageDescription = if metaInfo.NSRemindersUsageDescription.len > 0: some(metaInfo.NSRemindersUsageDescription) else: none(string),
    # Privacy - Photo/Media
    NSPhotoLibraryUsageDescription = if metaInfo.NSPhotoLibraryUsageDescription.len > 0: some(metaInfo.NSPhotoLibraryUsageDescription) else: none(string),
    NSAppleMusicUsageDescription = if metaInfo.NSAppleMusicUsageDescription.len > 0: some(metaInfo.NSAppleMusicUsageDescription) else: none(string),
    # Privacy - Other
    NSBluetoothAlwaysUsageDescription = if metaInfo.NSBluetoothAlwaysUsageDescription.len > 0: some(metaInfo.NSBluetoothAlwaysUsageDescription) else: none(string),
    NSBluetoothPeripheralUsageDescription = if metaInfo.NSBluetoothPeripheralUsageDescription.len > 0: some(metaInfo.NSBluetoothPeripheralUsageDescription) else: none(string),
    NSSpeechRecognitionUsageDescription = if metaInfo.NSSpeechRecognitionUsageDescription.len > 0: some(metaInfo.NSSpeechRecognitionUsageDescription) else: none(string),
    NSLocalNetworkUsageDescription = if metaInfo.NSLocalNetworkUsageDescription.len > 0: some(metaInfo.NSLocalNetworkUsageDescription) else: none(string),
    NSAppleEventsUsageDescription = if metaInfo.NSAppleEventsUsageDescription.len > 0: some(metaInfo.NSAppleEventsUsageDescription) else: none(string),
    NSDesktopFolderUsageDescription = if metaInfo.NSDesktopFolderUsageDescription.len > 0: some(metaInfo.NSDesktopFolderUsageDescription) else: none(string),
    NSDocumentsFolderUsageDescription = if metaInfo.NSDocumentsFolderUsageDescription.len > 0: some(metaInfo.NSDocumentsFolderUsageDescription) else: none(string),
    NSDownloadsFolderUsageDescription = if metaInfo.NSDownloadsFolderUsageDescription.len > 0: some(metaInfo.NSDownloadsFolderUsageDescription) else: none(string),
    NSNetworkVolumesUsageDescription = if metaInfo.NSNetworkVolumesUsageDescription.len > 0: some(metaInfo.NSNetworkVolumesUsageDescription) else: none(string),
    NSRemovableVolumesUsageDescription = if metaInfo.NSRemovableVolumesUsageDescription.len > 0: some(metaInfo.NSRemovableVolumesUsageDescription) else: none(string),
    NSCameraReactionEffectEnabled = some(metaInfo.NSCameraReactionEffectEnabled),
    # App Behavior
    LSUIElement = some(metaInfo.LSUIElement),
    LSBackgroundOnly = some(metaInfo.LSBackgroundOnly),
    LSMultipleInstancesProhibited = some(metaInfo.LSMultipleInstancesProhibited),
    NSSupportsAutomaticTermination = some(metaInfo.NSSupportsAutomaticTermination),
    NSSupportsSuddenTermination = some(metaInfo.NSSupportsSuddenTermination),
    # Security
    CSResourcesFileMapped = some(metaInfo.CSResourcesFileMapped),
    # User Interface
    NSRequiresAquaSystemAppearance = some(metaInfo.NSRequiresAquaSystemAppearance),
    NSPrincipalClass = if metaInfo.NSPrincipalClass.len > 0: some(metaInfo.NSPrincipalClass) else: none(string),
    NSSupportsAutomaticGraphicsSwitching = some(metaInfo.NSSupportsAutomaticGraphicsSwitching),
    NSAccentColorName = if metaInfo.NSAccentColorName.len > 0: some(metaInfo.NSAccentColorName) else: none(string),
    NSSupportsLiveActivities = some(metaInfo.NSSupportsLiveActivities),
    # Help
    CFBundleHelpBookFolder = if metaInfo.CFBundleHelpBookFolder.len > 0: some(metaInfo.CFBundleHelpBookFolder) else: none(string),
    CFBundleHelpBookName = if metaInfo.CFBundleHelpBookName.len > 0: some(metaInfo.CFBundleHelpBookName) else: none(string)
    )
  var plist = appInfo.JsonNode
  var iconFileName = ""

  if fileExists(app_logo):
    let outDir = appDir / "Contents" / "Resources"
    if not dirExists(outDir):
      createDir(outDir)
    if not dirExists(getCurrentDir() / CACHE_DIR_NAME):
      createDir(getCurrentDir() / CACHE_DIR_NAME)
    let hash = getMD5(readFile(app_logo))
    let cachePath = getCurrentDir() / CACHE_DIR_NAME / fmt"app.{hash}.icns"
    var path: string
    if fileExists(cachePath):
      path = outDir / "app.icns"
      copyFile(cachePath, path)
    else:
      let img = loadIconImage(app_logo)
      let images = genImages(img, @(icns.REQUIRED_IMAGE_SIZES), metaInfo.useZopfli)
      path = generateICNS(images.filterIt(it != default(ImageInfo)), outDir)
      copyFile(path, cachePath)
      discard images.mapIt(tryRemoveFile(it.filePath))
    iconFileName = extractFilename(path)
    plist["CFBundleIconFile"] = newJString(iconFileName)
  if not dirExists(appDir / "Contents"):
    createDir(appDir / "Contents")
  let infoPlistPath = appDir / "Contents" / "Info.plist"
  if metaInfo.infoPlistTemplate.len > 0:
    let templatePath = resolveNimpackerPath(metaInfo.infoPlistTemplate)
    if not fileExists(templatePath):
      quit("Info.plist template not found: " & templatePath)
    copyFile(templatePath, infoPlistPath)
    if iconFileName.len > 0:
      var tplPlist = loadPlist(infoPlistPath)
      tplPlist["CFBundleIconFile"] = newJString(iconFileName)
      writePlist(tplPlist, infoPlistPath)
  else:
    writePlist(plist, infoPlistPath)
  let binOutDir = appDir / "Contents" / "MacOS"
  if not dirExists(binOutDir):
    createDir(binOutDir)

proc buildMacos(outDir: string, release = false, arch = "universal", flags: seq[string]) =
  let pwd = getCurrentDir()
  let pkgInfo = getPkgInfo()
  for binPath in pkgInfo.bin:
    let srcFile = pwd / pkgInfo.srcDir / binPath & ".nim"
    let destPath = outDir / binPath
    compileMacosBinary(srcFile, destPath, release, arch, flags)

proc writeGeneratedBundlePlist(bundleDir, displayName, executableName,
                              bundleIdentifier, packageType, minimumSystemVersion: string,
                              metaInfo: MetaInfo, pkgInfo: PackageInfo) =
  var plist = newJObject()
  if metaInfo.CFBundleDevelopmentRegion.len > 0:
    plist["CFBundleDevelopmentRegion"] = newJString(metaInfo.CFBundleDevelopmentRegion)
  plist["CFBundleDisplayName"] = newJString(displayName)
  plist["CFBundleExecutable"] = newJString(executableName)
  plist["CFBundleIdentifier"] = newJString(bundleIdentifier)
  plist["CFBundleInfoDictionaryVersion"] = newJString(CFBundleInfoDictionaryVersion)
  if metaInfo.CFBundleLocalizations.len > 0:
    plist["CFBundleLocalizations"] = %metaInfo.CFBundleLocalizations
  plist["CFBundleName"] = newJString(displayName)
  plist["CFBundlePackageType"] = newJString(packageType)
  plist["CFBundleShortVersionString"] = newJString(effectiveBundleShortVersion(metaInfo, pkgInfo))
  plist["CFBundleSupportedPlatforms"] = %metaInfo.supportedPlatforms
  plist["CFBundleVersion"] = newJString(effectiveBundleVersion(metaInfo, pkgInfo))
  if minimumSystemVersion.len > 0:
    plist["LSMinimumSystemVersion"] = newJString(minimumSystemVersion)
  writePlist(plist, bundleDir / "Contents" / "Info.plist")

proc writeBundleInfoPlist(bundleDir, displayName, executableName,
                          bundleIdentifier, packageType, minimumSystemVersion: string,
                          metaInfo: MetaInfo, pkgInfo: PackageInfo,
                          templatePath: string) =
  let infoPlist = bundleDir / "Contents" / "Info.plist"
  if templatePath.len > 0:
    let resolved = resolveNimpackerPath(templatePath)
    if not fileExists(resolved):
      quit("Info.plist template not found: " & resolved)
    copyFile(resolved, infoPlist)
  else:
    writeGeneratedBundlePlist(bundleDir, displayName, executableName,
      bundleIdentifier, packageType, minimumSystemVersion, metaInfo, pkgInfo)

proc buildMacosExtension(appDir: string, target: ExtensionTarget, release: bool,
                         arch: string, metaInfo: MetaInfo, pkgInfo: PackageInfo,
                         globalFlags: seq[string]) =
  let source = resolveNimpackerSource(target.source, pkgInfo)
  if source.len == 0 or not fileExists(source):
    quit("extension source not found: " & target.source)
  if target.bundleIdentifier.len == 0:
    quit("extension " & target.name & " is missing bundleIdentifier")
  let name = if target.name.len > 0: target.name else: splitFile(source).name
  let executableName = if target.executableName.len > 0: target.executableName else: name
  let displayName = if target.displayName.len > 0: target.displayName else: name
  let packageType = if target.packageType.len > 0: target.packageType else: "XPC!"
  let minVersion = if target.minimumSystemVersion.len > 0: target.minimumSystemVersion
                   else: metaInfo.minimumSystemVersion
  let embedPath = if target.embedPath.len > 0: target.embedPath
                  else: "Contents/Extensions/" & name & ".appex"
  let bundleDir = if embedPath.isAbsolute: embedPath else: appDir / embedPath
  if dirExists(bundleDir):
    removeDir(bundleDir)
  let macosDir = bundleDir / "Contents" / "MacOS"
  createDir(macosDir)
  let exePath = macosDir / executableName
  var targetFlags = globalFlags
  for flag in target.flags:
    targetFlags.add quoteShell(flag)
  compileMacosBinary(source, exePath, release, arch, targetFlags)
  writeBundleInfoPlist(bundleDir, displayName, executableName,
    target.bundleIdentifier, packageType, minVersion, metaInfo, pkgInfo,
    target.infoPlistTemplate)
  debugEcho "Built extension bundle: " & bundleDir

proc buildMacosHelperApp(target: HelperAppTarget, release: bool, arch: string,
                         metaInfo: MetaInfo, pkgInfo: PackageInfo,
                         globalFlags: seq[string]) =
  let source = resolveNimpackerSource(target.source, pkgInfo)
  if source.len == 0 or not fileExists(source):
    quit("helper app source not found: " & target.source)
  if target.bundleIdentifier.len == 0:
    quit("helper app " & target.name & " is missing bundleIdentifier")
  let name = if target.name.len > 0: target.name else: splitFile(source).name
  let executableName = if target.executableName.len > 0: target.executableName else: name
  let displayName = if target.displayName.len > 0: target.displayName else: name
  let packageType = if target.packageType.len > 0: target.packageType else: "APPL"
  let minVersion = if target.minimumSystemVersion.len > 0: target.minimumSystemVersion
                   else: metaInfo.minimumSystemVersion
  let subDir = if release: "Release" else: "Debug"
  let bundleDir = if target.outputPath.len > 0:
      resolveNimpackerPath(target.outputPath)
    else:
      getCurrentDir() / "build" / "macos" / subDir / (name & ".app")
  if dirExists(bundleDir):
    removeDir(bundleDir)
  let macosDir = bundleDir / "Contents" / "MacOS"
  createDir(macosDir)
  let exePath = macosDir / executableName
  var targetFlags = globalFlags
  for flag in target.flags:
    targetFlags.add quoteShell(flag)
  compileMacosBinary(source, exePath, release, arch, targetFlags)
  writeBundleInfoPlist(bundleDir, displayName, executableName,
    target.bundleIdentifier, packageType, minVersion, metaInfo, pkgInfo,
    target.infoPlistTemplate)
  debugEcho "Built helper app bundle: " & bundleDir

proc runMacos(release = false, flags: seq[string]) =
  let pkgInfo = getPkgInfo()
  var cmd = baseCmd(@["nimble"], release, flags)
  let finalCMD = cmd.concat(@["run", pkgInfo.name]).join(" ")
  debugEcho finalCMD
  let (output, exitCode) = execCmdEx(finalCMD)
  if exitCode != 0:
    quit(output)
  debugEcho output

proc runWindows(release = false, flags: seq[string]) =
  let pkgInfo = getPkgInfo()
  var cmd = baseCmd(@["nimble"], release, flags)
  let finalCMD = cmd.concat(@["run", pkgInfo.name]).join(" ")
  debugEcho finalCMD
  let (output, exitCode) = execCmdEx(finalCMD)
  if exitCode != 0:
    quit(output)
  debugEcho output

proc runLinux(release = false, flags: seq[string]) =
  let pkgInfo = getPkgInfo()
  var cmd = baseCmd(@["nimble"], release, flags)
  let finalCMD = cmd.concat(@["run", pkgInfo.name]).join(" ")
  debugEcho finalCMD
  let (output, exitCode) = execCmdEx(finalCMD)
  if exitCode != 0:
    quit(output)
  debugEcho output

proc buildWindows(app_logo: string, release = false, metaInfo: MetaInfo, flags: seq[string]): string {.discardable.} =
  let pwd: string = getCurrentDir()
  let pkgInfo = getPkgInfo()
  let buildDir = pwd / "build" / "windows"
  let subDir = if release: "Release" else: "Debug"
  let appDir = buildDir / subDir
  removeDir(buildDir)
  createDir(appDir)
  let logoExists = fileExists(app_logo)
  var icoPath: string
  if logoExists:
    let img = loadIconImage(app_logo)
    let images = resizeIconImages(img, @(ico.REQUIRED_IMAGE_SIZES))
    icoPath = getTempDir() / ("nimpacker_" & $genOid() & ".ico")
    writeIco(images, icoPath)
  var myflags: seq[string]
  when not defined(windows):
    myflags.add "-d:mingw"
  var cmd = baseCmd(@["nimble", "build", "--silent", "-y"], release,
      myflags.concat flags)

  let finalCMD = cmd.join(" ")
  debugEcho finalCMD
  let (o, e) = execCmdEx(finalCMD)

  if e == 0:
    debugEcho o
    # Handle multiple binaries with icon/manifest support
    let pwd = getCurrentDir()

    for binPath0 in pkgInfo.bin:
      # nimble dump on Windows reports bin WITH the .exe suffix;
      # strip it so we don't probe for "x.exe.exe"
      let binPath = stripExeSuffix(binPath0)
      let binName = getBinaryName(binPath)
      let binDir = getBinaryDir(binPath)

      # Try different possible source locations for Windows binaries
      var exePath = pwd / binName & ".exe"
      var found = false

      if fileExists(exePath):
        found = true
      elif binDir.len > 0 and fileExists(pwd / binDir / binName & ".exe"):
        # Try with subdirectory
        exePath = pwd / binDir / binName & ".exe"
        found = true

      if found:
        # Preserve directory structure in destination
        let dstPath = appDir / binPath & ".exe"
        let dstDir = appDir / binDir

        # Create destination directory if it doesn't exist and binDir is not empty
        if binDir.len > 0 and not dirExists(dstDir):
          createDir(dstDir)

        # Apply icon and manifest to the main binary (first one)
        if icoPath.len > 0 and fileExists(icoPath) and binPath == stripExeSuffix(pkgInfo.bin[0]):
          var options = {"icon": icoPath}.toTable()
          if metaInfo.runAsAdmin:
            let tempDir = getTempDir()
            let path = tempDir / binName & ".mainifest"
            let xml = createAppMainifest(metaInfo.executionLevel, false)
            writeFile(path, xmlHeader & $xml)
            options["application-manifest"] = path
          rcedit(none(string), exePath, options)
        moveFile(exePath, dstPath)
        echo "Moved Windows binary: ", exePath, " -> ", dstPath
  else:
    debugEcho o
  result = icoPath

proc buildLinux(app_logo: string, release = false, format = "deb", flags: seq[string]) =
  let pwd: string = getCurrentDir()
  let pkgInfo = getPkgInfo()
  let buildDir = pwd / "build" / "linux"
  let subDir = if release: "Release" else: "Debug"
  removeDir(buildDir)
  var appDir = buildDir / subDir
  # if format == "appimage":
  #   appDir = appDir / pkgInfo.name & ".AppDir"
  createDir(appDir)
  createLinuxTree(appDir)
  var cmd = baseCmd(@["nimble", "build", "--silent", "-y"], release, flags)
  let finalCMD = cmd.join(" ")
  debugEcho finalCMD
  let (o, e) = execCmdEx(finalCMD)
  if e == 0:
    debugEcho o
    moveAllBinaries(pkgInfo, appDir)
  else:
    quit o

proc packAppImage(release = false, app_logo: string, metaInfo: MetaInfo) =
  let pwd: string = getCurrentDir()
  let pkgInfo = getPkgInfo()
  let buildDir = pwd / "build" / "linux"
  let subDir = if release: "Release" else: "Debug"
  let appDir = buildDir / subDir / pkgInfo.name & ".AppDir"
  # removeDir(appDir)
  # createDir(appDir)
  createAppImageTree(appDir)
  moveFile(buildDir / subDir / pkgInfo.name, appDir / "usr" / "bin" / pkgInfo.name)
  let logoExists = fileExists(app_logo)
  doAssert logoExists, "Logo file not found: " & app_logo
  let iconDir = appDir / "usr" / "share" / "icons" / "hicolor" / "48x48" / "apps"
  createDir iconDir
  copyFile(app_logo, iconDir / pkgInfo.name & ".png")
  let metaInfo = getMetaInfo()
  let desktop = getDesktop(pkgInfo, metaInfo,"appimage")
  let desktopPath = appDir / "usr" / "share" / "applications" / pkgInfo.name & ".desktop"
  writeFile(desktopPath, desktop)

  # appimage-builder stuffs below
  if not fileExists(appDir / "AppRun"):
    let run = getAppRun(pkgInfo)
    writeFile(appDir / "AppRun", run)
    inclFilePermissions(appDir / "AppRun", {fpUserExec, fpGroupExec, fpOthersExec})
  # let img = loadImage[ColorRGBU](app_logo)
  # let img2 = img.resizedBicubic(256, 256)
  # img2.savePNG(appDir / ".DirIcon")
  # let tempDir = getTempDir()
  # writeBuildConfig(pkgInfo, tempDir)
  # let recipe = tempDir / AppImageBuilderConfName
  # let cmd = fmt"appimage-builder --recipe {recipe} --appdir {appDir}"
  # debugEcho cmd
  # let (output, exitCode) = execCmdEx(cmd)
  # debugEcho output
  # let (output2, exitCode2) = execCmdEx(fmt"ARCH=x86_64 appimagetool {appDir}")
  # quit(exitCode2)
  let cmd = fmt"linuxdeployqt {appDir}/usr/share/applications/initium.desktop -appimage"
  debugEcho cmd
  let (output, exitCode) = execCmdEx(cmd)
  debugEcho output

const Perm755 = {fpUserExec, fpUserWrite, fpUserRead,
                          fpGroupExec, fpGroupRead,
                          fpOthersExec, fpOthersRead}

proc convertLineEndings(filename: string, dest: string) =
  var lines: seq[string]
  var content: string
  content = readFile(filename)
  lines = content.splitLines()
  content = lines.join("\n")
  writeFile(dest, content)

proc packLinux(release:bool, icon: string) =
  let pkgInfo = getPkgInfo()
  let appDir = getAppDir("linux", release)
  createDebianTree(appDir)
  # Move all binaries to usr/bin, preserving directory structure
  for binPath in pkgInfo.bin:
    let binDir = getBinaryDir(binPath)
    let srcPath = appDir / binPath
    let dstPath = appDir / "usr" / "bin" / binPath

    # Create destination directory if it doesn't exist and binDir is not empty
    if binDir.len > 0:
      let dstDir = appDir / "usr" / "bin" / binDir
      if not dirExists(dstDir):
        createDir(dstDir)

    if fileExists(srcPath):
      moveFile(srcPath, dstPath)
      echo "Moved binary to usr/bin: ", srcPath, " -> ", dstPath
  copyFile(icon, appDir / "usr" / "share" / "icons" / pkgInfo.name & ".png")
  let metaInfo = getMetaInfo()
  let desktop = getDesktop(pkgInfo, metaInfo)
  let desktopPath = appDir / "usr" / "share" / "applications" / pkgInfo.name & ".desktop"
  writeFile(desktopPath, desktop)
  let exes = findExes(appDir)
  for exe in exes:
    inclFilePermissions(exe, {fpUserExec, fpGroupExec, fpOthersExec})
  const DebScripts = ["preinst", "postinst", "prerm", "postrm"]
  for script in DebScripts:
    if fileExists("nimpacker" / "DEBIAN" / script):
      convertLineEndings("nimpacker" / "DEBIAN" / script, appDir / "DEBIAN" / script)
      setFilePermissions(appDir / "DEBIAN" / script, Perm755)

  let baseControl = getControlBasic(pkgInfo, metaInfo)
  writeFile(appDir / "DEBIAN" / "control", baseControl)
  setFilePermissions(appDir / "DEBIAN" / "control", Perm755)
  let oldPWD = getCurrentDir()
  setCurrentDir(appDir)
  let deps = collectDeps(exes)
  setCurrentDir(oldPWD)
  let size = getDirectorySize(appDir)
  let sizeInKb = size div 1024
  let controlContent = getControl(pkgInfo, metaInfo, deps, sizeInKb)
  writeFile(appDir / "DEBIAN" / "control", controlContent)
  setFilePermissions(appDir / "DEBIAN" / "control", Perm755)
  let cmd = fmt"dpkg-deb --build {appDir} dist"
  let (output, exitCode) = execCmdEx(cmd)
  debugEcho output
  quit(exitCode)

proc postScript(post_build: string, target: string, release: bool, flags:seq[string], appDir:string, format = "") =
  if post_build.len > 0 and fileExists(post_build):
    let cacheDir = getCurrentDir() / CACHE_DIR_NAME
    if not dirExists(cacheDir):
      createDir cacheDir
    let bridgeDir = cacheDir / "http_bridge"
    if dirExists(bridgeDir):
      removeDir(bridgeDir)
    let wrapperPath = post_build.absolutePath.parentDir / "nimpackerPostBuildWrapper" & $getCurrentProcessId() & ".nims"
    let absPostBuild = post_build.absolutePath.replace("\\", "/").replace("\"", "\\\"")
    writeFile(wrapperPath, postScriptPrelude & "\ninclude \"" & absPostBuild & "\"\n")
    let nimpackerExe = getAppFilename().replace("\\", "/").replace("\"", "\\\"")
    var pre = fmt"""nim e --hints:off -d:APP_DIR="{appDir}" -d:NIMPACKER_HTTP_EXE="{nimpackerExe}" -d:NIMPACKER_HTTP_DIR="{bridgeDir}" {flags.join(" ")} """
    if format.len > 0:
      pre.add fmt""" -d:APP_FORMAT="{format}" """
    let cmd = pre & quoteShell(wrapperPath)
    debugEcho cmd
    let (output, exitCode) = execCmdEx(cmd, options = {poUsePath, poStdErrToStdOut})
    if fileExists(wrapperPath):
      removeFile(wrapperPath)
    debugEcho output
    if dirExists(bridgeDir):
      removeDir(bridgeDir)
    if exitCode != 0:
      quit("post-build script failed (exit code " & $exitCode & "):\n" & output)

proc collectMetaDefines(flags: seq[string]): seq[(string, string)] =
  for raw in flags:
    var item = raw
    if item.startsWith("-d:"):
      item = item[3 .. ^1]
    elif item.startsWith("--define:"):
      item = item[9 .. ^1]
    else:
      continue
    let eq = item.find('=')
    if eq >= 0:
      result.add((item[0 ..< eq], item[eq + 1 .. ^1]))
    else:
      result.add((item, "true"))

proc build(target: string, icon = "logo.png",
    post_build = "nimpacker" / "post_build.nims",
    release = false, format = "", arch = "", flags: seq[string]): int =
  ## Build the application for the specified target platform.
  ## --target: Target platform. Options: macos (builds .app bundle), windows (builds .exe), linux (builds .deb)
  ## --format: (linux only) Package format to build. Options: deb (default)
  let metaInfo = getMetaInfo(DefaultMetaPath, collectMetaDefines(flags))
  let pkgInfo = getPkgInfo()
  let productName = metaInfo.productName
  let name = if productName.len > 0: productName else: pkgInfo.name
  let appDir = getAppDir(target, release, name)
  let pwd = getCurrentDir()
  case target:
    of "macos":
      let binOutDir = appDir / "Contents" / "MacOS"
      cleanMacosBuild()
      createDir(binOutDir)
      let buildArch = if arch.len > 0: arch else: hostCPU
      buildMacos(binOutDir, release, buildArch, flags)
      createMacosApp(icon, release, metaInfo, flags)
      for target in metaInfo.extensions:
        buildMacosExtension(appDir, target, release, buildArch, metaInfo, pkgInfo, flags)
      for target in metaInfo.helperApps:
        buildMacosHelperApp(target, release, buildArch, metaInfo, pkgInfo, flags)
    of "windows":
      buildWindows(icon, release, metaInfo, flags)
    of "linux":
      buildLinux(icon, release, "deb", flags)
    else:
      discard
  postScript(post_build, target, release, flags, appDir)

proc run(target: string, release = false, flags: seq[string]): int =
  ## Run the application for the specified target platform.
  ## --target: Target platform. Options: macos, windows, linux
  case target:
    of "macos":
      runMacos(release, flags)
    of "windows":
      runWindows(release, flags)
    of "linux":
      runLinux(release, flags)
    else:
      discard

proc packWindows(release:bool, icoPath: string, metaInfo: MetaInfo) =
  let pkgInfo = getPkgInfo()
  let appDir = getAppDir("windows", release)
  let appId = metaInfo.appId
  if appId.len == 0:
    quit(fmt"Variable `appId` in {DefaultMetaPath} SHOULD NOT be empty, The `appId` is a GUID used in Inno Setup to uniquely identify an application during the installation process.")
  let script = getInnoSetupScript(pkgInfo, appDir, icoPath, metaInfo)
  let tempDir = getTempDir()
  let issPath = tempDir / pkgInfo.name & ".iss"
  writeFile(issPath, script)
  let isccPath = findExe("ISCC")
  let (installCmd, sudo) = foreignDepInstallCmd("InnoSetup")
  if isccPath.len == 0:
    quit("ISCC.exe not found, please ensure it's in `Path` environment variable or install it via `" & installCmd & "`")
  let cmd = "ISCC.exe /V1 " & issPath
  let (output, exitCode) = execCmdEx(cmd, options = {poUsePath, poStdErrToStdOut})
  if exitCode != 0:
    quit(output)
  var found = false
  for line in output.splitLines():
    if not found and line.startsWith("Compiler engine version"):
      found = true
    if found == true and not line.startsWith("Parsing"):
      debugEcho line
  if not found:
    debugEcho output

proc packMacos(release:bool, metaInfo: MetaInfo, suffix: string) =
  let pkgInfo = getPkgInfo()
  let productName = metaInfo.productName
  let name = if productName.len > 0: productName else: pkgInfo.name
  let appDir = getAppDir("macos", release,name)
  let cmd = getCreateDmg(pkgInfo, metaInfo, appDir, suffix)
  debugEcho cmd
  let (output, exitCode) = execCmdEx(cmd, options = {poUsePath, poStdErrToStdOut})
  if exitCode != 0:
    quit(output)
  debugEcho output

proc pack(target: string, icon = "logo.png",
    post_build =  "nimpacker" / "post_build.nims",
    release = false, format = "", arch = "", flags: seq[string]): int =
  ## Pack the application for the specified target platform.
  ## --target: Target platform. Options: macos (packages .dmg), windows (packages InnoSetup installer), linux (packages .deb or .AppImage)
  ## --format: (linux only) Package format to pack. Options: deb (default), appimage
  let metaInfo = getMetaInfo(DefaultMetaPath, collectMetaDefines(flags))
  let pkgInfo = getPkgInfo()
  let productName = metaInfo.productName
  let name = if productName.len > 0: productName else: pkgInfo.name
  let appDir = getAppDir(target, release,name)
  let pwd = getCurrentDir()
  case target:
    of "macos":
      let binOutDir = appDir / "Contents" / "MacOS"
      cleanMacosBuild()
      createDir(binOutDir)
      let buildArch = if arch.len > 0: arch else: hostCPU
      buildMacos(binOutDir, release, buildArch, flags)
      createMacosApp(icon, release, metaInfo, flags)
      for extensionTarget in metaInfo.extensions:
        buildMacosExtension(appDir, extensionTarget, release, buildArch, metaInfo, pkgInfo, flags)
      for helperTarget in metaInfo.helperApps:
        buildMacosHelperApp(helperTarget, release, buildArch, metaInfo, pkgInfo, flags)
      postScript(post_build, target, release, flags, appDir)
      packMacos(release, metaInfo, buildArch)
    of "windows":
      let icoPath = buildWindows(icon, release, metaInfo, flags)
      postScript(post_build, target, release, flags, appDir)
      packWindows(release, icoPath, metaInfo)
    of "linux":
      if format == "" or format == "deb":
        let appDir = getAppDir("linux", release)
        removeDir(appDir)
        buildLinux(icon, release, "deb", flags)
        createDebianTree(appDir)
        postScript(post_build, target, release, flags, appDir, format = "deb")
        packLinux(release, icon)
      elif format == "appimage":
        let baseDir = getAppDir("linux", release)
        let pkgInfo = getPkgInfo()
        let appDir = baseDir / pkgInfo.name & ".AppDir"
        removeDir(appDir)
        buildLinux(icon, release, format, flags)
        createAppImageTree(appDir)
        postScript(post_build, target, release, flags, appDir, format= format)
        packAppImage(release, icon, metaInfo)
    else:
      discard

proc installLinuxdeployqt() =
  block download:
    const url = "https://github.com/probonopd/linuxdeployqt/releases/download/continuous/linuxdeployqt-continuous-x86_64.AppImage"
    let (output, exitCode) = execCmdEx("curl -L -o linuxdeployqt-continuous-x86_64.AppImage " & url)
    if exitCode != 0:
      quit(output)
    debugEcho output
  block cp:
    let (output, exitCode) = execCmdEx("sudo cp linuxdeployqt-continuous-x86_64.AppImage /usr/local/bin/linuxdeployqt")
    if exitCode != 0:
      quit(output)
    debugEcho output
  block chmod:
    let (output, exitCode) = execCmdEx("chmod +x /usr/local/bin/linuxdeployqt")
    if exitCode != 0:
      quit(output)
    debugEcho output

proc install(pkg: string) =
  ## install `create-dmg`,`dpkg-dev`, `linuxdeployqt` or `InnoSetup`
  if pkg == "linuxdeployqt":
    installLinuxdeployqt()
    return
  var pkg1: string
  for item in ["create-dmg", "dpkg-dev", "InnoSetup"]:
    if cmpIgnoreCase(pkg, item) == 0:
      pkg1 = "create-dmg"
  if pkg1.len == 0:
    quit("unknown package")
  let (cmd, sudo) = foreignDepInstallCmd($pkg)

  when defined(windows):
    let cmd1 = fmt"powershell.exe Start-Process -FilePath 'powershell' -Verb runAs -ArgumentList 'choco','install', '{$pkg}'"
    let (output, exitCode) = execCmdEx(cmd1, options = {poEchoCmd, poUsePath, poEvalCommand}, input="Y")
    debugEcho output
    quit(exitCode)
  else:
    let sudoCmd = if sudo:
      fmt"sudo {cmd}"
    else:
      cmd
    let (output, exitCode) = execCmdEx(sudoCmd, options = {poEchoCmd, poUsePath})
    debugEcho output
    quit(exitCode)

let cliParams = commandLineParams()
if cliParams.len > 0 and cliParams[0] == "__http":
  if cliParams.len < 2:
    quit("missing HTTP bridge directory")
  runHttpBridge(cliParams[1])
else:
  dispatchMulti([build], [run], [pack], [install])
