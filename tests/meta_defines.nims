const DlnaBridgeBackend {.strdefine.} = "WebDAV"

when DlnaBridgeBackend == "FSKit":
  productName = "Defines-FSKit"
else:
  productName = "Defines-WebDAV"
