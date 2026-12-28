import os, std/distros

# Package

version       = "0.2.10"
author        = "bung87"
description   = "Build and packaging nimble binary package for Windows, macOS and Linux"
license       = "MIT"
srcDir        = "src"
bin           = @["nimpacker"]


# Dependencies

requires "nim >= 1.4.4"
requires "plists"
requires "cligen >= 1.6"
requires "imageman"
requires "zopflipng >= 0.1.10"
requires "rcedit"
requires "icon >= 0.2.0"
requires "jsonschema"
requires "parseini"
requires "https://github.com/bung87/nimscripter#7f2fe07f969245e0e6cb78e746a32a097a653caf"
requires "puppy"
requires "yaml"

when NimMajor >= 2:
  requires "checksums >= 0.2.1"

if detectOs(Windows):
  foreignDep "InnoSetup"
elif detectOs(Debian) or detectOs(Ubuntu) or
  detectOs(Kali) or detectOs(Elementary) or detectOs(Zorin) or
  detectOs(MXLinux) or detectOs(Deepin) or detectOs(Parrot) or
  detectOs(Trisquel):
  foreignDep "dpkg-dev"

  # appimage
  foreignDep "fuse3"
  foreignDep "desktop-file-utils"
elif detectOs(MacOSX):
  foreignDep "create-dmg"
