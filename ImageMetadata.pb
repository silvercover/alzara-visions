; ======================================================================
; Module : ImageMetadata.pb
; Purpose: Remove EXIF, GPS, XMP, IPTC, and other metadata from images
; Usage  : XIncludeFile "ImageMetadata.pb" in main file
; Backend: exiftool.exe (placed next to executable)
; ======================================================================

; --- Globals for Metadata Remover tab ---
Global gImgMetaMode = 0             ; 0=Single File, 1=Folder, 2=Multiple Files
Global gImgMetaInputPath.s = ""
Global gImgMetaFolderPath.s = ""
Global gImgMetaLastSavePath.s = ""
Global gImgMetaCancelled = #False
Global Dim gImgMetaFiles.s(0)
Global gImgMetaFileCount = 0

Structure ImgMetaTag
  tag.s
  val.s
EndStructure

; =====================================================================
; Format friendly tag name for Metadata Preview
; =====================================================================
Procedure.s FriendlyMetaTagName(rawTag.s)
  Select rawTag
    Case "Make"             : ProcedureReturn "Camera Make"
    Case "Model"            : ProcedureReturn "Camera Model"
    Case "DateTimeOriginal" : ProcedureReturn "Date Taken"
    Case "CreateDate"       : ProcedureReturn "Create Date"
    Case "GPSPosition"      : ProcedureReturn "GPS Location"
    Case "Software"         : ProcedureReturn "Software"
    Case "Artist"           : ProcedureReturn "Artist / Author"
    Case "Creator"          : ProcedureReturn "Creator"
    Case "Copyright"        : ProcedureReturn "Copyright"
    Case "ICCProfileName"   : ProcedureReturn "Color Profile (ICC)"
    Case "Orientation"      : ProcedureReturn "Orientation"
    Case "ImageSize"        : ProcedureReturn "Dimensions"
  EndSelect
  ProcedureReturn rawTag
EndProcedure

; =====================================================================
; Read important metadata tags using exiftool.exe (-s -t)
; =====================================================================
Procedure ReadImportantMetadata(filePath.s, List outTags.ImgMetaTag())
  Protected batFile.s = gTempDir + "alzara_meta_read.bat"
  Protected outFile.s = gTempDir + "alzara_meta_read.txt"
  Protected errFile.s = gTempDir + "alzara_meta_read_err.txt"
  Protected rawOut.s, lineCount, i, line.s, tabPos, key.s, val.s

  ClearList(outTags())
  If FileSize(gExifToolPath) <= 0 Or FileSize(filePath) <= 0
    ProcedureReturn #False
  EndIf

  If FileSize(outFile) >= 0 : DeleteFile(outFile) : EndIf
  If FileSize(errFile) >= 0 : DeleteFile(errFile) : EndIf

  Protected args.s = "-charset filename=UTF8 -s -t -Make -Model -DateTimeOriginal -CreateDate -GPSPosition -Software -Artist -Creator -Copyright -ICCProfileName -Orientation -ImageSize " + Chr(34) + filePath + Chr(34)
  Protected batCmd.s = Chr(34) + gExifToolPath + Chr(34) + " " + args + " >" + Chr(34) + outFile + Chr(34) + " 2>" + Chr(34) + errFile + Chr(34)

  If WriteBatFile(batFile, batCmd) = "" : ProcedureReturn #False : EndIf
  RunBatAndWait(batFile)

  Protected errText.s = Trim(ReadEntireFile(errFile))
  rawOut = ReadEntireFile(outFile)
  DeleteFile(batFile) : DeleteFile(outFile) : DeleteFile(errFile)

  If errText <> "" And rawOut = ""
    WriteLog("ImgMeta Read ERR: " + Left(errText, 300))
    ProcedureReturn #False
  EndIf

  lineCount = CountString(rawOut, Chr(10)) + 1
  For i = 1 To lineCount
    line = Trim(StringField(rawOut, i, Chr(10)), Chr(13))
    If line <> ""
      tabPos = FindString(line, Chr(9))
      If tabPos > 1
        key = Trim(Left(line, tabPos - 1))
        val = Trim(Mid(line, tabPos + 1))
        If val <> ""
          AddElement(outTags())
          outTags()\tag = FriendlyMetaTagName(key)
          outTags()\val = val
        EndIf
      EndIf
    EndIf
  Next

  ProcedureReturn #True
EndProcedure

; =====================================================================
; Populate #LIST_IMGMETA_PREVIEW for a single image
; =====================================================================
Procedure PopulateImgMetaPreview(filePath.s)
  NewList tags.ImgMetaTag()
  Protected idx = 1

  FluentTableClear(#LIST_IMGMETA_PREVIEW)
  If ReadImportantMetadata(filePath, tags())
    If ListSize(tags()) = 0
      FluentTableAddRow(#LIST_IMGMETA_PREVIEW, "1", "Status", "No important metadata found (clean)")
    Else
      ForEach tags()
        FluentTableAddRow(#LIST_IMGMETA_PREVIEW, Str(idx), tags()\tag, tags()\val)
        idx + 1
      Next
    EndIf
  Else
    FluentTableAddRow(#LIST_IMGMETA_PREVIEW, "1", "ExifTool", "Unable to read metadata (check exiftool.exe / exiftool_files)")
  EndIf
  DrawFluentTable(#LIST_IMGMETA_PREVIEW)
EndProcedure

; =====================================================================
; Inspect selected row in #LIST_IMGMETA_FILES (click=summary, dblclick=popup)
; =====================================================================
Procedure InspectSelectedMetaFile(showDialog = #False)
  Protected sel = FluentTableGetSelected(#LIST_IMGMETA_FILES)
  If sel < 0 Or sel >= gImgMetaFileCount : ProcedureReturn : EndIf

  Protected filePath.s = gImgMetaFiles(sel)
  NewList tags.ImgMetaTag()

  If Not ReadImportantMetadata(filePath, tags())
    SetFluentInfoText(#TXT_IMGMETA_INFO, GetFilePart(filePath) + "  |  Unable to read metadata (check exiftool_files)")
    ProcedureReturn
  EndIf

  If ListSize(tags()) = 0
    SetFluentInfoText(#TXT_IMGMETA_INFO, GetFilePart(filePath) + "  |  No important metadata found")
    If showDialog
      MessageRequester(#APP_TITLE + " - Metadata", GetFilePart(filePath) + #CRLF$ + #CRLF$ + "No important metadata found (file is clean).")
    EndIf
    ProcedureReturn
  EndIf

  Protected summary.s = GetFilePart(filePath)
  Protected details.s = "File: " + GetFilePart(filePath) + #CRLF$ + #CRLF$
  Protected count = 0
  ForEach tags()
    details + tags()\tag + ": " + tags()\val + #CRLF$
    If count < 3
      summary + "  |  " + tags()\tag + ": " + tags()\val
      count + 1
    EndIf
  Next
  SetFluentInfoText(#TXT_IMGMETA_INFO, summary)

  If showDialog
    MessageRequester(#APP_TITLE + " - Metadata Details", details)
  EndIf
EndProcedure

; =====================================================================
; Check if file extension is supported by ExifTool metadata removal
; =====================================================================
Procedure IsImgMetaSupported(fileName.s)
  Protected ext.s = LCase(GetExtensionPart(fileName))
  Select ext
    Case "jpg", "jpeg", "png", "webp", "heic", "heif", "tiff", "tif", "bmp", "gif", "avif", "dng", "cr2", "nef", "arw"
      ProcedureReturn #True
  EndSelect
  ProcedureReturn #False
EndProcedure

; =====================================================================
; Kill running exiftool.exe processes on cancel
; =====================================================================
Procedure KillExifTool()
  RunProgram("taskkill", "/f /im exiftool.exe", "", #PB_Program_Open | #PB_Program_Hide | #PB_Program_Wait)
  Delay(100)
EndProcedure

; =====================================================================
; Format before -> after size change string for list column
; =====================================================================
Procedure.s FormatMetaSizeChange(origSize.q, newSize.q)
  Protected diff.q = origSize - newSize
  If diff > 0
    ProcedureReturn "Cleaned (" + FormatFileSize(origSize) + " -> " + FormatFileSize(newSize) + ")"
  EndIf
  ProcedureReturn "Cleaned (" + FormatFileSize(newSize) + ")"
EndProcedure

; =====================================================================
; Populate #LIST_IMGMETA_FILES from gImgMetaFiles()
; =====================================================================
Procedure PopulateImgMetaFileList()
  Protected i, fSize.q
  FluentTableClear(#LIST_IMGMETA_FILES)
  For i = 0 To gImgMetaFileCount - 1
    fSize = FileSize(gImgMetaFiles(i))
    FluentTableAddRow(#LIST_IMGMETA_FILES, Str(i + 1), GetFilePart(gImgMetaFiles(i)), FormatFileSize(fSize))
  Next
  DrawFluentTable(#LIST_IMGMETA_FILES)
EndProcedure

; =====================================================================
; Scan folder for supported image files
; =====================================================================
Procedure ScanImgMetaFolder(folder.s)
  Protected dir, count = 0, idx = 0

  If Right(folder, 1) <> "\" And Right(folder, 1) <> "/"
    folder + "\"
  EndIf

  gImgMetaFileCount = 0
  ReDim gImgMetaFiles(0)

  dir = ExamineDirectory(#PB_Any, folder, "*.*")
  If dir
    While NextDirectoryEntry(dir)
      If DirectoryEntryType(dir) = #PB_DirectoryEntry_File
        If IsImgMetaSupported(DirectoryEntryName(dir))
          count + 1
        EndIf
      EndIf
    Wend
    FinishDirectory(dir)
  EndIf

  If count = 0 : ProcedureReturn 0 : EndIf

  ReDim gImgMetaFiles(count - 1)
  gImgMetaFileCount = count

  dir = ExamineDirectory(#PB_Any, folder, "*.*")
  If dir
    While NextDirectoryEntry(dir)
      If DirectoryEntryType(dir) = #PB_DirectoryEntry_File
        If IsImgMetaSupported(DirectoryEntryName(dir))
          gImgMetaFiles(idx) = folder + DirectoryEntryName(dir)
          idx + 1
        EndIf
      EndIf
    Wend
    FinishDirectory(dir)
  EndIf

  ProcedureReturn count
EndProcedure

; =====================================================================
; Remove metadata from a single image using exiftool.exe
; =====================================================================
Procedure StripSingleImageMetadata(inputFile.s, outputFile.s, overwriteOrig, keepICC, keepOrient, *outErr.String)
  Protected args.s, proc, ev, exitCode
  Protected batFile.s, errFile.s, errContent.s

  args = "-charset filename=UTF8 -all="
  If keepICC Or keepOrient
    args + " -tagsFromFile @"
    If keepICC : args + " -ICC_Profile" : EndIf
    If keepOrient : args + " -Orientation" : EndIf
  EndIf

  If overwriteOrig
    args + " -overwrite_original " + Chr(34) + inputFile + Chr(34)
  Else
    If FileSize(outputFile) >= 0 : DeleteFile(outputFile) : EndIf
    args + " -o " + Chr(34) + outputFile + Chr(34) + " " + Chr(34) + inputFile + Chr(34)
  EndIf

  WriteLog("ImgMeta: " + args)

  batFile = gTempDir + "alzara_imgmeta.bat"
  errFile = gTempDir + "alzara_imgmeta_err.txt"
  If FileSize(errFile) >= 0 : DeleteFile(errFile) : EndIf

  Protected batCmd.s = Chr(34) + gExifToolPath + Chr(34) + " " + args + " >nul 2>" + Chr(34) + errFile + Chr(34)
  If WriteBatFile(batFile, batCmd) = ""
    WriteLog("ImgMeta ERROR: Cannot create bat")
    ProcedureReturn #False
  EndIf

  proc = RunProgram("cmd.exe", "/c " + Chr(34) + batFile + Chr(34), gTempDir, #PB_Program_Open | #PB_Program_Hide)
  If proc = 0
    WriteLog("ImgMeta ERROR: Cannot run exiftool.exe")
    ProcedureReturn #False
  EndIf

  While ProgramRunning(proc)
    Repeat
      ev = WindowEvent()
      If ev = #PB_Event_Gadget And EventGadget() = #BTN_CANCEL_IMGMETA
        gImgMetaCancelled = #True
        KillExifTool()
        KillProgram(proc)
      EndIf
      If ev = #PB_Event_CloseWindow
        KillExifTool()
        KillProgram(proc)
        CloseProgram(proc)
        End
      EndIf
    Until ev = 0
    If gImgMetaCancelled : Break : EndIf
    Delay(20)
  Wend

  exitCode = ProgramExitCode(proc)
  CloseProgram(proc)

  errContent = Trim(ReadEntireFile(errFile))
  If Len(errContent) > 0
    WriteLog("ImgMeta stderr: " + Left(errContent, 500))
    If *outErr And *outErr\s = ""
      *outErr\s = Left(errContent, 300)
    EndIf
  EndIf
  DeleteFile(batFile) : DeleteFile(errFile)

  If gImgMetaCancelled : ProcedureReturn #False : EndIf

  If overwriteOrig
    If exitCode = 0 And FileSize(inputFile) > 0 : ProcedureReturn #True : EndIf
  Else
    If exitCode = 0 And FileSize(outputFile) > 0 : ProcedureReturn #True : EndIf
  EndIf

  WriteLog("ImgMeta FAILED (exit=" + Str(exitCode) + "): " + inputFile)
  ProcedureReturn #False
EndProcedure

; =====================================================================
; Toggle Overwrite Original vs Custom Save Location checkbox
; =====================================================================
Procedure OnImgMetaOverwriteChange()
  If GetFluentState(#CHK_IMGMETA_OVERWRITE) = #PB_Checkbox_Checked
    SetFluentState(#CHK_CUSTOM_SAVE_IMGMETA, #PB_Checkbox_Unchecked)
    SetFluentCheckDisabled(#CHK_CUSTOM_SAVE_IMGMETA, #True)
  Else
    SetFluentCheckDisabled(#CHK_CUSTOM_SAVE_IMGMETA, #False)
  EndIf
EndProcedure

; =====================================================================
; Main procedure to remove metadata with confirmation
; =====================================================================
Procedure DoRemoveMetadata()
  Protected mode = GetGadgetState(#COMBO_IMGMETA_MODE)
  Protected overwriteOrig = Bool(GetFluentState(#CHK_IMGMETA_OVERWRITE) = #PB_Checkbox_Checked)
  Protected customSave = Bool(GetFluentState(#CHK_CUSTOM_SAVE_IMGMETA) = #PB_Checkbox_Checked)
  Protected keepICC = Bool(GetFluentState(#CHK_IMGMETA_KEEP_ICC) = #PB_Checkbox_Checked)
  Protected keepOrient = Bool(GetFluentState(#CHK_IMGMETA_KEEP_ORIENT) = #PB_Checkbox_Checked)
  Protected savePath.s = "", saveFolder.s = ""
  Protected i, successCount = 0, failCount = 0
  Protected inputFile.s, outputFile.s, baseName.s, ext.s, baseFolder.s
  Protected origSize.q, newSize.q, progressPct
  Protected firstErr.String

  If FileSize(gExifToolPath) <= 0
    MessageRequester(#APP_TITLE, "exiftool.exe was not found in:" + #CRLF$ + gAppDir + #CRLF$ + #CRLF$ + "Please place exiftool.exe (and exiftool_files folder) next to the application.", #PB_MessageRequester_Error)
    ProcedureReturn
  EndIf

  ; Validate input selection
  If mode = 0
    If gImgMetaInputPath = ""
      MessageRequester(#APP_TITLE, "Please select an image file.")
      ProcedureReturn
    EndIf
  ElseIf mode = 1
    If gImgMetaFolderPath = ""
      MessageRequester(#APP_TITLE, "Please select a folder.")
      ProcedureReturn
    EndIf
    If gImgMetaFileCount = 0
      ScanImgMetaFolder(gImgMetaFolderPath)
      PopulateImgMetaFileList()
    EndIf
    If gImgMetaFileCount = 0
      MessageRequester(#APP_TITLE, "No supported image files found in folder.")
      ProcedureReturn
    EndIf
  Else
    If gImgMetaFileCount = 0
      MessageRequester(#APP_TITLE, "Please select or drag & drop image files.")
      ProcedureReturn
    EndIf
  EndIf

  Protected targetCount = 1
  If mode <> 0 : targetCount = gImgMetaFileCount : EndIf

  ; Ask for confirmation before removing metadata
  Protected confirmMsg.s = "Are you sure you want to remove metadata from " + Str(targetCount) + " image(s)?" + #CRLF$ + #CRLF$
  If overwriteOrig
    confirmMsg + "Mode: Overwrite original file(s) (cannot be undone!)" + #CRLF$
  ElseIf customSave
    confirmMsg + "Mode: Save cleaned copies to a custom folder" + #CRLF$
  Else
    confirmMsg + "Mode: Save cleaned copies with '_clean' suffix" + #CRLF$
  EndIf

  Protected keepInfo.s = ""
  If keepICC : keepInfo + "ICC Color Profile" : EndIf
  If keepOrient
    If keepInfo <> "" : keepInfo + ", " : EndIf
    keepInfo + "Orientation"
  EndIf
  If keepInfo = "" : keepInfo = "None (remove all tags)" : EndIf
  confirmMsg + "Preserve: " + keepInfo

  If MessageRequester(#APP_TITLE + " - Confirm", confirmMsg, #PB_MessageRequester_YesNo | #PB_MessageRequester_Warning) <> #PB_MessageRequester_Yes
    ProcedureReturn
  EndIf

  ; Ask destination if Custom Save is enabled
  If Not overwriteOrig And customSave
    If mode = 0
      baseName = GetFilePart(gImgMetaInputPath, #PB_FileSystem_NoExtension)
      ext = GetExtensionPart(gImgMetaInputPath)
      baseFolder = GetPathPart(gImgMetaInputPath)
      savePath = SaveFileRequester("Save Cleaned Image As...", baseFolder + baseName + "_clean." + ext, UCase(ext) + " (*." + ext + ")|*." + ext, 0)
      If savePath = "" : ProcedureReturn : EndIf
    Else
      Protected defaultDir.s = gImgMetaFolderPath
      If defaultDir = "" And gImgMetaFileCount > 0
        defaultDir = GetPathPart(gImgMetaFiles(0))
      EndIf
      saveFolder = PathRequester("Select output folder", defaultDir)
      If saveFolder = "" : ProcedureReturn : EndIf
      If Right(saveFolder, 1) <> "\" And Right(saveFolder, 1) <> "/"
        saveFolder + "\"
      EndIf
    EndIf
  EndIf

  SetGadgetColor(#TXT_STATUS_IMGMETA, #PB_Gadget_FrontColor, RGB(0, 0, 0))
  SetFluentState(#PROG_IMGMETA, 0)
  HideGadget(#BTN_OPEN_FOLDER_IMGMETA, #True)
  gImgMetaCancelled = #False
  gImgMetaLastSavePath = ""

  SetFluentButtonDisabled(#BTN_IMGMETA_REMOVE, #True)
  SetFluentButtonDisabled(#BTN_BROWSE_IMGMETA, #True)
  DisableGadget(#COMBO_IMGMETA_MODE, #True)
  HideGadget(#BTN_CANCEL_IMGMETA, #False)

  If mode = 0
    ; --- Single File Mode ---
    origSize = FileSize(gImgMetaInputPath)
    If overwriteOrig
      outputFile = gImgMetaInputPath
    ElseIf customSave
      outputFile = savePath
    Else
      baseName = GetFilePart(gImgMetaInputPath, #PB_FileSystem_NoExtension)
      ext = GetExtensionPart(gImgMetaInputPath)
      outputFile = GetPathPart(gImgMetaInputPath) + baseName + "_clean." + ext
    EndIf

    SetGadgetText(#TXT_STATUS_IMGMETA, "Removing metadata...")
    SetFluentState(#PROG_IMGMETA, 50)

    If StripSingleImageMetadata(gImgMetaInputPath, outputFile, overwriteOrig, keepICC, keepOrient, @firstErr)
      gImgMetaLastSavePath = outputFile
      newSize = FileSize(outputFile)
      SetFluentState(#PROG_IMGMETA, 100)
      SetGadgetColor(#TXT_STATUS_IMGMETA, #PB_Gadget_FrontColor, RGB(0, 160, 0))
      SetGadgetText(#TXT_STATUS_IMGMETA, "Done!  (" + FormatFileSize(origSize) + " -> " + FormatFileSize(newSize) + ")")
      HideGadget(#BTN_OPEN_FOLDER_IMGMETA, #False)
      PopulateImgMetaPreview(outputFile)
      MessageRequester(#APP_TITLE, "Metadata removed successfully!" + #CRLF$ + "File: " + outputFile)
    ElseIf gImgMetaCancelled
      SetGadgetColor(#TXT_STATUS_IMGMETA, #PB_Gadget_FrontColor, RGB(200, 0, 0))
      SetGadgetText(#TXT_STATUS_IMGMETA, "Operation Cancelled!")
      If Not overwriteOrig And FileSize(outputFile) >= 0 : DeleteFile(outputFile) : EndIf
    Else
      SetGadgetColor(#TXT_STATUS_IMGMETA, #PB_Gadget_FrontColor, RGB(200, 0, 0))
      SetGadgetText(#TXT_STATUS_IMGMETA, "Error removing metadata!")
      If firstErr\s <> ""
        MessageRequester(#APP_TITLE, "Failed to remove metadata." + #CRLF$ + #CRLF$ + firstErr\s, #PB_MessageRequester_Error)
      EndIf
    EndIf

  Else
    ; --- Folder or Multiple Files Mode ---
    SetGadgetText(#TXT_STATUS_IMGMETA, "Removing metadata 0 of " + Str(gImgMetaFileCount) + " files...")

    For i = 0 To gImgMetaFileCount - 1
      If gImgMetaCancelled : Break : EndIf

      inputFile = gImgMetaFiles(i)
      origSize = FileSize(inputFile)

      If overwriteOrig
        outputFile = inputFile
      ElseIf customSave
        outputFile = saveFolder + GetFilePart(inputFile)
      Else
        baseName = GetFilePart(inputFile, #PB_FileSystem_NoExtension)
        ext = GetExtensionPart(inputFile)
        outputFile = GetPathPart(inputFile) + baseName + "_clean." + ext
      EndIf

      FluentTableSetCell(#LIST_IMGMETA_FILES, i, 2, "Processing...")
      progressPct = Int((i + 1) * 100.0 / gImgMetaFileCount)
      SetFluentState(#PROG_IMGMETA, progressPct)
      SetGadgetText(#TXT_STATUS_IMGMETA, "Removing metadata " + Str(i + 1) + " of " + Str(gImgMetaFileCount) + "... (" + GetFilePart(inputFile) + ")")

      If StripSingleImageMetadata(inputFile, outputFile, overwriteOrig, keepICC, keepOrient, @firstErr)
        successCount + 1
        gImgMetaLastSavePath = outputFile
        newSize = FileSize(outputFile)
        FluentTableSetCell(#LIST_IMGMETA_FILES, i, 2, FormatMetaSizeChange(origSize, newSize))
      Else
        If gImgMetaCancelled
          FluentTableSetCell(#LIST_IMGMETA_FILES, i, 2, "Cancelled")
        Else
          failCount + 1
          FluentTableSetCell(#LIST_IMGMETA_FILES, i, 2, "Failed")
        EndIf
      EndIf
    Next

    If gImgMetaCancelled
      SetGadgetColor(#TXT_STATUS_IMGMETA, #PB_Gadget_FrontColor, RGB(200, 0, 0))
      SetGadgetText(#TXT_STATUS_IMGMETA, "Cancelled! Cleaned " + Str(successCount) + " of " + Str(gImgMetaFileCount) + " files.")
    Else
      SetFluentState(#PROG_IMGMETA, 100)
      If successCount > 0
        SetGadgetColor(#TXT_STATUS_IMGMETA, #PB_Gadget_FrontColor, RGB(0, 160, 0))
        HideGadget(#BTN_OPEN_FOLDER_IMGMETA, #False)
      Else
        SetGadgetColor(#TXT_STATUS_IMGMETA, #PB_Gadget_FrontColor, RGB(200, 0, 0))
      EndIf

      Protected resMsg.s = "Done! (" + Str(successCount) + " cleaned"
      If failCount > 0 : resMsg + ", " + Str(failCount) + " failed" : EndIf
      resMsg + ")"
      SetGadgetText(#TXT_STATUS_IMGMETA, resMsg)

      If successCount = 0 And firstErr\s <> ""
        MessageRequester(#APP_TITLE, "Metadata removal failed." + #CRLF$ + #CRLF$ + firstErr\s, #PB_MessageRequester_Error)
      Else
        MessageRequester(#APP_TITLE, "Batch metadata removal completed!" + #CRLF$ + "Success: " + Str(successCount) + #CRLF$ + "Failed: " + Str(failCount))
      EndIf
    EndIf
  EndIf

  SetFluentButtonDisabled(#BTN_IMGMETA_REMOVE, #False)
  SetFluentButtonDisabled(#BTN_BROWSE_IMGMETA, #False)
  DisableGadget(#COMBO_IMGMETA_MODE, #False)
  HideGadget(#BTN_CANCEL_IMGMETA, #True)
EndProcedure

; =====================================================================
; Load a single image file into Metadata Remover tab
; =====================================================================
Procedure LoadImgMetaSingleFile(path.s)
  Protected info.s
  SetGadgetState(#COMBO_IMGMETA_MODE, 0)
  HideGadget(#LIST_IMGMETA_FILES, #True)
  HideGadget(#LIST_IMGMETA_PREVIEW, #False)
  FluentTableClear(#LIST_IMGMETA_FILES)
  gImgMetaInputPath = path
  gImgMetaFolderPath = ""
  gImgMetaFileCount = 0
  ReDim gImgMetaFiles(0)
  SetGadgetText(#STR_IMGMETA_INPUT, path)
  info = GetFilePart(path) + "  |  " + FormatFileSize(FileSize(path)) + "  |  " + UCase(GetExtensionPart(path))
  SetFluentInfoText(#TXT_IMGMETA_INFO, info)
  SetFluentButtonDisabled(#BTN_IMGMETA_REMOVE, #False)
  SetGadgetColor(#TXT_STATUS_IMGMETA, #PB_Gadget_FrontColor, RGB(0, 0, 0))
  SetGadgetText(#TXT_STATUS_IMGMETA, "Reading metadata...")
  PopulateImgMetaPreview(path)
  SetGadgetText(#TXT_STATUS_IMGMETA, "Ready. Click Remove Metadata.")
  SetFluentState(#PROG_IMGMETA, 0)
  HideGadget(#BTN_OPEN_FOLDER_IMGMETA, #True)
EndProcedure

; =====================================================================
; Load a folder into Metadata Remover tab
; =====================================================================
Procedure LoadImgMetaFolderPath(path.s)
  Protected fileCount, info.s
  If Right(path, 1) <> "\" And Right(path, 1) <> "/"
    path + "\"
  EndIf
  SetGadgetState(#COMBO_IMGMETA_MODE, 1)
  HideGadget(#LIST_IMGMETA_PREVIEW, #True)
  HideGadget(#LIST_IMGMETA_FILES, #False)
  gImgMetaFolderPath = path
  gImgMetaInputPath = ""
  SetGadgetText(#STR_IMGMETA_INPUT, path)
  fileCount = ScanImgMetaFolder(path)
  PopulateImgMetaFileList()
  info = Str(fileCount) + " supported image(s) found"
  SetFluentInfoText(#TXT_IMGMETA_INFO, info)
  If fileCount > 0
    SetFluentButtonDisabled(#BTN_IMGMETA_REMOVE, #False)
    SetGadgetText(#TXT_STATUS_IMGMETA, "Ready. " + Str(fileCount) + " file(s) selected.")
  Else
    SetFluentButtonDisabled(#BTN_IMGMETA_REMOVE, #True)
    SetGadgetText(#TXT_STATUS_IMGMETA, "No supported images found.")
  EndIf
  SetGadgetColor(#TXT_STATUS_IMGMETA, #PB_Gadget_FrontColor, RGB(0, 0, 0))
  SetFluentState(#PROG_IMGMETA, 0)
  HideGadget(#BTN_OPEN_FOLDER_IMGMETA, #True)
EndProcedure

; =====================================================================
; HandleImgMetaDrop: single file, folder, or multiple files drop
; =====================================================================
Procedure HandleImgMetaDrop(dropFiles.s)
  Protected totalItems = CountString(dropFiles, #LF$) + 1
  Protected i, item.s, validCount = 0
  Protected nonEmptyCount = 0, singleItem.s = ""

  For i = 1 To totalItems
    item = Trim(StringField(dropFiles, i, #LF$), Chr(13))
    If item <> ""
      nonEmptyCount + 1
      If nonEmptyCount = 1 : singleItem = item : EndIf
    EndIf
  Next

  If nonEmptyCount = 0 : ProcedureReturn : EndIf

  If nonEmptyCount = 1
    If FileSize(singleItem) = -2
      LoadImgMetaFolderPath(singleItem)
      ProcedureReturn
    ElseIf FileSize(singleItem) >= 0
      If IsImgMetaSupported(singleItem)
        LoadImgMetaSingleFile(singleItem)
      Else
        MessageRequester(#APP_TITLE, "Unsupported image format: " + GetFilePart(singleItem))
      EndIf
      ProcedureReturn
    EndIf
  EndIf

  ReDim gImgMetaFiles(nonEmptyCount - 1)
  gImgMetaFileCount = 0
  For i = 1 To totalItems
    item = Trim(StringField(dropFiles, i, #LF$), Chr(13))
    If item <> "" And FileSize(item) >= 0 And IsImgMetaSupported(item)
      gImgMetaFiles(validCount) = item
      validCount + 1
    EndIf
  Next

  If validCount = 0
    ReDim gImgMetaFiles(0)
    MessageRequester(#APP_TITLE, "No supported image files found in dropped items.")
    ProcedureReturn
  EndIf

  gImgMetaFileCount = validCount
  ReDim gImgMetaFiles(validCount - 1)
  gImgMetaInputPath = ""
  gImgMetaFolderPath = ""

  SetGadgetState(#COMBO_IMGMETA_MODE, 2)
  HideGadget(#LIST_IMGMETA_PREVIEW, #True)
  HideGadget(#LIST_IMGMETA_FILES, #False)
  PopulateImgMetaFileList()
  SetGadgetText(#STR_IMGMETA_INPUT, Str(validCount) + " file(s) selected")
  SetFluentInfoText(#TXT_IMGMETA_INFO, Str(validCount) + " supported image(s) ready")
  SetFluentButtonDisabled(#BTN_IMGMETA_REMOVE, #False)
  SetGadgetColor(#TXT_STATUS_IMGMETA, #PB_Gadget_FrontColor, RGB(0, 0, 0))
  SetGadgetText(#TXT_STATUS_IMGMETA, "Ready. " + Str(validCount) + " file(s) selected.")
  SetFluentState(#PROG_IMGMETA, 0)
  HideGadget(#BTN_OPEN_FOLDER_IMGMETA, #True)
EndProcedure

; =====================================================================
; Browse button handler
; =====================================================================
Procedure LoadImgMetaInput()
  Protected mode = GetGadgetState(#COMBO_IMGMETA_MODE)
  Protected path.s, fileList.s = "", count = 0

  If mode = 0
    path = OpenFileRequester("Select Image File", GetTabLastDir("image_meta"), "Image Files (*.jpg;*.jpeg;*.png;*.webp;*.heic;*.tiff;*.bmp)|*.jpg;*.jpeg;*.png;*.webp;*.heic;*.heif;*.tiff;*.tif;*.bmp;*.gif;*.avif;*.dng|All Files (*.*)|*.*", 0)
    If path <> ""
      SaveTabLastDir("image_meta", path)
      LoadImgMetaSingleFile(path)
    EndIf

  ElseIf mode = 1
    path = PathRequester("Select folder containing images", GetTabLastDir("image_meta"))
    If path <> ""
      SaveTabLastDir("image_meta", path)
      LoadImgMetaFolderPath(path)
    EndIf

  Else
    path = OpenFileRequester("Select Image Files", GetTabLastDir("image_meta"), "Image Files (*.jpg;*.jpeg;*.png;*.webp;*.heic;*.tiff;*.bmp)|*.jpg;*.jpeg;*.png;*.webp;*.heic;*.heif;*.tiff;*.tif;*.bmp;*.gif;*.avif;*.dng|All Files (*.*)|*.*", 0, #PB_Requester_MultiSelection)
    If path <> ""
      SaveTabLastDir("image_meta", path)
      While path <> ""
        If IsImgMetaSupported(path)
          fileList + path + #LF$
          count + 1
        EndIf
        path = NextSelectedFileName()
      Wend

      If count = 0
        MessageRequester(#APP_TITLE, "No supported image files selected.")
        ProcedureReturn
      EndIf

      ReDim gImgMetaFiles(count - 1)
      gImgMetaFileCount = count
      Protected idx
      For idx = 0 To count - 1
        gImgMetaFiles(idx) = StringField(fileList, idx + 1, #LF$)
      Next

      gImgMetaInputPath = ""
      gImgMetaFolderPath = ""
      HideGadget(#LIST_IMGMETA_PREVIEW, #True)
      HideGadget(#LIST_IMGMETA_FILES, #False)
      PopulateImgMetaFileList()
      SetGadgetText(#STR_IMGMETA_INPUT, Str(count) + " file(s) selected")
      SetFluentInfoText(#TXT_IMGMETA_INFO, Str(count) + " supported image(s) ready")
      SetFluentButtonDisabled(#BTN_IMGMETA_REMOVE, #False)
      SetGadgetColor(#TXT_STATUS_IMGMETA, #PB_Gadget_FrontColor, RGB(0, 0, 0))
      SetGadgetText(#TXT_STATUS_IMGMETA, "Ready. " + Str(count) + " file(s) selected.")
      SetFluentState(#PROG_IMGMETA, 0)
      HideGadget(#BTN_OPEN_FOLDER_IMGMETA, #True)
    EndIf
  EndIf
EndProcedure

; =====================================================================
; Mode combo change handler
; =====================================================================
Procedure OnImgMetaModeChange()
  gImgMetaMode = GetGadgetState(#COMBO_IMGMETA_MODE)
  gImgMetaInputPath = ""
  gImgMetaFolderPath = ""
  gImgMetaFileCount = 0
  ReDim gImgMetaFiles(0)
  SetGadgetText(#STR_IMGMETA_INPUT, "")
  SetFluentInfoText(#TXT_IMGMETA_INFO, "")
  FluentTableClear(#LIST_IMGMETA_FILES)
  DrawFluentTable(#LIST_IMGMETA_FILES)
  FluentTableClear(#LIST_IMGMETA_PREVIEW)
  DrawFluentTable(#LIST_IMGMETA_PREVIEW)
  SetFluentButtonDisabled(#BTN_IMGMETA_REMOVE, #True)
  SetFluentState(#PROG_IMGMETA, 0)
  HideGadget(#BTN_OPEN_FOLDER_IMGMETA, #True)

  If gImgMetaMode = 0
    HideGadget(#LIST_IMGMETA_FILES, #True)
    HideGadget(#LIST_IMGMETA_PREVIEW, #False)
    SetGadgetText(#TXT_STATUS_IMGMETA, "Ready. Select an image and click Remove Metadata.")
  ElseIf gImgMetaMode = 1
    HideGadget(#LIST_IMGMETA_PREVIEW, #True)
    HideGadget(#LIST_IMGMETA_FILES, #False)
    SetGadgetText(#TXT_STATUS_IMGMETA, "Ready. Select a folder of images.")
  Else
    HideGadget(#LIST_IMGMETA_PREVIEW, #True)
    HideGadget(#LIST_IMGMETA_FILES, #False)
    SetGadgetText(#TXT_STATUS_IMGMETA, "Ready. Select multiple images or drag & drop them here.")
  EndIf
EndProcedure
