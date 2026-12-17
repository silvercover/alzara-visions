; ======================================================================
; Module : ImageConvert.pb
; Purpose: Image format conversion (JPG, HEIC, PNG, WEBP, BMP, TIFF -> JPG/PNG/WEBP)
; Usage  : XIncludeFile "ImageConvert.pb" in main file
; Backend: ffmpeg.exe
; ======================================================================

; --- Globals for Image Convert tab ---
Global gImgInputMode = 0          ; 0=Single File, 1=Folder
Global gImgInputPath.s = ""
Global gImgFolderPath.s = ""
Global gImgLastSavePath.s = ""
Global gImgCancelled = #False
Global Dim gImgFiles.s(0)
Global gImgFileCount = 0

; Supported input extensions
#IMG_INPUT_EXTS = "jpg|jpeg|heic|heif|png|webp|bmp|tiff|tif"

; =====================================================================
; Check if file extension is a supported image input
; =====================================================================
Procedure IsImageSupported(fileName.s)
  Protected ext.s = LCase(GetExtensionPart(fileName))
  If ext = "jpg" Or ext = "jpeg" Or ext = "heic" Or ext = "heif" Or ext = "png" Or ext = "webp" Or ext = "bmp" Or ext = "tiff" Or ext = "tif"
    ProcedureReturn #True
  EndIf
  ProcedureReturn #False
EndProcedure

; =====================================================================
; Get output extension from combo selection
; =====================================================================
Procedure.s GetImgOutputExt(formatIdx)
  Select formatIdx
    Case 0 : ProcedureReturn "jpg"
    Case 1 : ProcedureReturn "png"
    Case 2 : ProcedureReturn "webp"
    Default : ProcedureReturn "jpg"
  EndSelect
EndProcedure

; =====================================================================
; Build ffmpeg args for single image conversion
; =====================================================================
Procedure.s BuildImageConvertArgs(inputFile.s, outputFile.s, formatIdx, quality)
  Protected args.s = "-y -loglevel quiet -i " + Chr(34) + inputFile + Chr(34)
  Protected outExt.s = GetImgOutputExt(formatIdx)
  
  ; -update 1 is needed for single image output
  args + " -update 1"
  
  Select outExt
    Case "jpg"
      ; -q:v 2-31 for MJPEG (2=best, 31=worst)
      ; Map quality 100->2, 1->31
      Protected qv = 2 + Round((100 - quality) * 29.0 / 99.0, #PB_Round_Nearest)
      If qv < 2 : qv = 2 : EndIf
      If qv > 31 : qv = 31 : EndIf
      args + " -q:v " + Str(qv)
    Case "png"
      ; PNG is lossless, no quality setting needed
      ; -compression_level 6 is default (0-9)
      args + " -compression_level 6"
    Case "webp"
      ; -quality 0-100 for WebP
      args + " -quality " + Str(quality)
  EndSelect
  
  args + " " + Chr(34) + outputFile + Chr(34)
  ProcedureReturn args
EndProcedure

; =====================================================================
; Format before -> after size change string for list column
; =====================================================================
Procedure.s FormatSizeChange(origSize.q, newSize.q)
  Protected pct.q
  Protected sign.s = ""
  If origSize > 0
    pct = Round((newSize - origSize) * 100.0 / origSize, #PB_Round_Nearest)
    If pct > 0 : sign = "+" : EndIf
    ProcedureReturn FormatFileSize(origSize) + " -> " + FormatFileSize(newSize) + " (" + sign + Str(pct) + "%)"
  EndIf
  ProcedureReturn FormatFileSize(origSize) + " -> " + FormatFileSize(newSize)
EndProcedure

; =====================================================================
; Populate #LIST_IMG_FILES from gImgFiles()
; =====================================================================
Procedure PopulateImgFileList()
  Protected i, fSize.q
  FluentTableClear(#LIST_IMG_FILES)
  For i = 0 To gImgFileCount - 1
    fSize = FileSize(gImgFiles(i))
    FluentTableAddRow(#LIST_IMG_FILES, Str(i + 1), GetFilePart(gImgFiles(i)), FormatFileSize(fSize))
  Next
  DrawFluentTable(#LIST_IMG_FILES)
EndProcedure

; =====================================================================
; Scan folder for supported image files (stores full paths)
; =====================================================================
Procedure ScanImageFolder(folder.s)
  Protected dir, count = 0, idx = 0
  
  If Right(folder, 1) <> "\" And Right(folder, 1) <> "/"
    folder + "\"
  EndIf
  
  gImgFileCount = 0
  ReDim gImgFiles(0)
  
  ; First pass: count files
  dir = ExamineDirectory(#PB_Any, folder, "*.*")
  If dir
    While NextDirectoryEntry(dir)
      If DirectoryEntryType(dir) = #PB_DirectoryEntry_File
        If IsImageSupported(DirectoryEntryName(dir))
          count + 1
        EndIf
      EndIf
    Wend
    FinishDirectory(dir)
  EndIf
  
  If count = 0 : ProcedureReturn 0 : EndIf
  
  ReDim gImgFiles(count - 1)
  gImgFileCount = count
  
  ; Second pass: collect full file paths
  dir = ExamineDirectory(#PB_Any, folder, "*.*")
  If dir
    While NextDirectoryEntry(dir)
      If DirectoryEntryType(dir) = #PB_DirectoryEntry_File
        If IsImageSupported(DirectoryEntryName(dir))
          gImgFiles(idx) = folder + DirectoryEntryName(dir)
          idx + 1
        EndIf
      EndIf
    Wend
    FinishDirectory(dir)
  EndIf
  
  ProcedureReturn count
EndProcedure

; =====================================================================
; ConvertSingleImage: FIXED - two-pass for HEIC
; =====================================================================
Procedure ConvertSingleImage(inputFile.s, outputFile.s, formatIdx, quality)
  Protected args.s, proc, ev
  Protected batFile.s, errFile.s, errContent.s
  Protected outExt.s = GetImgOutputExt(formatIdx)
  Protected isHEIC = #False
  Protected inExt.s = LCase(GetExtensionPart(inputFile))
  
  If inExt = "heic" Or inExt = "heif" : isHEIC = #True : EndIf
  
  ; For HEIC: just decode to output format (no -vf needed)
  ; ffmpeg handles the complex filtergraph internally
  args = "-y -i " + Chr(34) + inputFile + Chr(34) + " -update 1 -frames:v 1"
  
  Select outExt
    Case "jpg"
      Protected qv = 2 + Round((100 - quality) * 29.0 / 99.0, #PB_Round_Nearest)
      If qv < 2 : qv = 2 : EndIf
      If qv > 31 : qv = 31 : EndIf
      args + " -q:v " + Str(qv)
    Case "png"
      args + " -compression_level 6"
    Case "webp"
      args + " -quality " + Str(quality)
  EndSelect
  
  args + " " + Chr(34) + outputFile + Chr(34)
  WriteLog("ImgConvert: " + args)
  
  batFile = gTempDir + "alzara_imgconv.bat"
  errFile = gTempDir + "alzara_imgconv_err.txt"
  If FileSize(errFile) >= 0 : DeleteFile(errFile) : EndIf
  
  Protected batCmd.s = Chr(34) + gFFmpegPath + Chr(34) + " " + args + " 2>" + Chr(34) + errFile + Chr(34)
  If WriteBatFile(batFile, batCmd) = ""
    WriteLog("ImgConvert ERROR: Cannot create bat")
    ProcedureReturn #False
  EndIf
  
  proc = RunProgram("cmd.exe", "/c " + Chr(34) + batFile + Chr(34), gTempDir, #PB_Program_Open | #PB_Program_Hide)
  If proc = 0
    WriteLog("ImgConvert ERROR: Cannot run ffmpeg")
    ProcedureReturn #False
  EndIf
  
  While ProgramRunning(proc)
    Repeat
      ev = WindowEvent()
      If ev = #PB_Event_Gadget And EventGadget() = #BTN_CANCEL_IMG
        gImgCancelled = #True : KillFFmpeg() : KillProgram(proc)
      EndIf
      If ev = #PB_Event_CloseWindow : KillFFmpeg() : KillProgram(proc) : CloseProgram(proc) : End : EndIf
    Until ev = 0
    If gImgCancelled : Break : EndIf
    Delay(20)
  Wend
  CloseProgram(proc)
  
  errContent = ReadEntireFile(errFile)
  If Len(errContent) > 0 : WriteLog("ImgConvert stderr: " + Left(errContent, 500)) : EndIf
  DeleteFile(batFile) : DeleteFile(errFile)
  
  If gImgCancelled : ProcedureReturn #False : EndIf
  If FileSize(outputFile) > 0 : ProcedureReturn #True : EndIf
  WriteLog("ImgConvert FAILED: " + inputFile)
  ProcedureReturn #False
EndProcedure

; =====================================================================
; DoImageConvert: main conversion procedure
; =====================================================================
Procedure DoImageConvert()
  Protected formatIdx, quality, outExt.s
  Protected savePath.s, saveFolder.s
  Protected i, successCount = 0, failCount = 0
  Protected inputFile.s, outputFile.s
  Protected baseName.s, baseFolder.s
  Protected progressPct
  
  formatIdx = GetGadgetState(#COMBO_IMG_FORMAT)
  quality = GetFluentState(#TRACK_IMG_QUALITY)
  outExt = GetImgOutputExt(formatIdx)
  
  SetGadgetColor(#TXT_STATUS_IMG, #PB_Gadget_FrontColor, RGB(0, 0, 0))
  SetFluentState(#PROG_IMG, 0)
  HideGadget(#BTN_OPEN_FOLDER_IMG, #True)
  gImgCancelled = #False : gImgLastSavePath = ""
  
  ; Determine input mode
  Protected mode = GetGadgetState(#COMBO_IMG_MODE)
  
  If mode = 0
    ; --- Single File Mode ---
    If gImgInputPath = ""
      MessageRequester("Alzara Vision", "Please select an input file.")
      ProcedureReturn
    EndIf
    
    baseName = GetFilePart(gImgInputPath, #PB_FileSystem_NoExtension)
    baseFolder = GetPathPart(gImgInputPath)
    
    If Bool(GetFluentState(#CHK_CUSTOM_SAVE_IMG) = #PB_Checkbox_Checked)
      savePath = SaveFileRequester("Save Image As...", baseFolder + baseName + "." + outExt, UCase(outExt) + " (*." + outExt + ")|*." + outExt, 0)
      If savePath = "" : ProcedureReturn : EndIf
    Else
      savePath = baseFolder + baseName + "." + outExt
      If LCase(gImgInputPath) = LCase(savePath)
        savePath = baseFolder + baseName + "_converted." + outExt
      EndIf
    EndIf
    
    SetFluentButtonDisabled(#BTN_IMG_CONVERT, #True) : SetFluentButtonDisabled(#BTN_BROWSE_IMG, #True)
    HideGadget(#BTN_CANCEL_IMG, #False)
    SetGadgetText(#TXT_STATUS_IMG, "Converting...")
    SetFluentState(#PROG_IMG, 50)
    
    If ConvertSingleImage(gImgInputPath, savePath, formatIdx, quality)
      gImgLastSavePath = savePath
      SetFluentState(#PROG_IMG, 100)
      SetGadgetColor(#TXT_STATUS_IMG, #PB_Gadget_FrontColor, RGB(0, 160, 0))
      SetGadgetText(#TXT_STATUS_IMG, "By the Great Alzara!  (" + FormatFileSize(FileSize(savePath)) + ")")
      HideGadget(#BTN_OPEN_FOLDER_IMG, #False)
      MessageRequester(#APP_TITLE, "Image converted!" + #CRLF$ + "Saved: " + savePath)
    ElseIf gImgCancelled
      SetGadgetColor(#TXT_STATUS_IMG, #PB_Gadget_FrontColor, RGB(200, 0, 0))
      SetGadgetText(#TXT_STATUS_IMG, "Operation Cancelled!")
      If FileSize(savePath) >= 0 : DeleteFile(savePath) : EndIf
    Else
      SetGadgetColor(#TXT_STATUS_IMG, #PB_Gadget_FrontColor, RGB(200, 0, 0))
      SetGadgetText(#TXT_STATUS_IMG, "Error converting image!")
    EndIf
    
  Else
    ; --- Folder (Batch) or Multiple Files Mode ---
    If mode = 1
      If gImgFolderPath = ""
        MessageRequester("Alzara Vision", "Please select a folder.")
        ProcedureReturn
      EndIf
      If gImgFileCount = 0
        ScanImageFolder(gImgFolderPath)
        PopulateImgFileList()
      EndIf
      If gImgFileCount = 0
        MessageRequester("Alzara Vision", "No supported image files found in folder.")
        ProcedureReturn
      EndIf
    Else
      If gImgFileCount = 0
        MessageRequester("Alzara Vision", "Please select or drag & drop image files.")
        ProcedureReturn
      EndIf
    EndIf
    
    Protected fileCount = gImgFileCount
    Protected origSize.q, newSize.q, targetDir.s
    
    ; Determine output folder
    If Bool(GetFluentState(#CHK_CUSTOM_SAVE_IMG) = #PB_Checkbox_Checked)
      Protected defaultSaveDir.s = gImgFolderPath
      If defaultSaveDir = "" And fileCount > 0
        defaultSaveDir = GetPathPart(gImgFiles(0))
      EndIf
      saveFolder = PathRequester("Select output folder", defaultSaveDir)
      If saveFolder = "" : ProcedureReturn : EndIf
      If Right(saveFolder, 1) <> "\" And Right(saveFolder, 1) <> "/"
        saveFolder + "\"
      EndIf
    Else
      saveFolder = ""
    EndIf
    
    SetFluentButtonDisabled(#BTN_IMG_CONVERT, #True) : SetFluentButtonDisabled(#BTN_BROWSE_IMG, #True) : DisableGadget(#COMBO_IMG_MODE, #True)
    HideGadget(#BTN_CANCEL_IMG, #False)
    SetGadgetText(#TXT_STATUS_IMG, "Converting 0 of " + Str(fileCount) + " files...")
    
    For i = 0 To gImgFileCount - 1
      If gImgCancelled : Break : EndIf
      
      inputFile = gImgFiles(i)
      origSize = FileSize(inputFile)
      baseName = GetFilePart(inputFile, #PB_FileSystem_NoExtension)
      If saveFolder <> ""
        targetDir = saveFolder
      Else
        targetDir = GetPathPart(inputFile)
      EndIf
      outputFile = targetDir + baseName + "." + outExt
      
      ; Skip if input = output
      If LCase(inputFile) = LCase(outputFile)
        outputFile = targetDir + baseName + "_converted." + outExt
      EndIf
      
      FluentTableSetCell(#LIST_IMG_FILES, i, 2, FormatFileSize(origSize) + " -> Converting...")
      progressPct = Int((i + 1) * 100.0 / fileCount)
      SetFluentState(#PROG_IMG, progressPct)
      SetGadgetText(#TXT_STATUS_IMG, "Converting " + Str(i + 1) + " of " + Str(fileCount) + "... (" + GetFilePart(inputFile) + ")")
      
      If ConvertSingleImage(inputFile, outputFile, formatIdx, quality)
        successCount + 1
        gImgLastSavePath = outputFile
        newSize = FileSize(outputFile)
        FluentTableSetCell(#LIST_IMG_FILES, i, 2, FormatSizeChange(origSize, newSize))
      Else
        If gImgCancelled
          FluentTableSetCell(#LIST_IMG_FILES, i, 2, FormatFileSize(origSize) + " -> Cancelled")
        Else
          failCount + 1
          FluentTableSetCell(#LIST_IMG_FILES, i, 2, FormatFileSize(origSize) + " -> Failed")
          WriteLog("ImgConvert FAIL: " + inputFile)
        EndIf
      EndIf
    Next
    
    If gImgCancelled
      SetGadgetColor(#TXT_STATUS_IMG, #PB_Gadget_FrontColor, RGB(200, 0, 0))
      SetGadgetText(#TXT_STATUS_IMG, "Cancelled! Converted " + Str(successCount) + " of " + Str(fileCount) + " files.")
    Else
      SetFluentState(#PROG_IMG, 100)
      SetGadgetColor(#TXT_STATUS_IMG, #PB_Gadget_FrontColor, RGB(0, 160, 0))
      Protected resultMsg.s = "By the Great Alzara!  (" + Str(successCount) + " converted"
      If failCount > 0 : resultMsg + ", " + Str(failCount) + " failed" : EndIf
      resultMsg + ")"
      SetGadgetText(#TXT_STATUS_IMG, resultMsg)
      HideGadget(#BTN_OPEN_FOLDER_IMG, #False)
      Protected outSummary.s = saveFolder
      If outSummary = "" : outSummary = "Same folder as input" : EndIf
      MessageRequester(#APP_TITLE, "Batch conversion completed!" + #CRLF$ + "Success: " + Str(successCount) + #CRLF$ + "Failed: " + Str(failCount) + #CRLF$ + "Output: " + outSummary)
    EndIf
  EndIf
  
  SetFluentButtonDisabled(#BTN_IMG_CONVERT, #False) : SetFluentButtonDisabled(#BTN_BROWSE_IMG, #False) : DisableGadget(#COMBO_IMG_MODE, #False)
  HideGadget(#BTN_CANCEL_IMG, #True)
EndProcedure

; =====================================================================
; Load a single image file into Image Convert tab
; =====================================================================
Procedure LoadImageSingleFile(path.s)
  Protected info.s
  SetGadgetState(#COMBO_IMG_MODE, 0)
  HideGadget(#LIST_IMG_FILES, #True)
  FluentTableClear(#LIST_IMG_FILES)
  gImgInputPath = path
  gImgFolderPath = ""
  gImgFileCount = 0
  ReDim gImgFiles(0)
  SetGadgetText(#STR_IMG_INPUT, path)
  info = GetFilePart(path) + "  |  " + FormatFileSize(FileSize(path)) + "  |  " + UCase(GetExtensionPart(path))
  SetFluentInfoText(#TXT_IMG_INFO, info)
  SetFluentButtonDisabled(#BTN_IMG_CONVERT, #False)
  SetGadgetColor(#TXT_STATUS_IMG, #PB_Gadget_FrontColor, RGB(0, 0, 0))
  SetGadgetText(#TXT_STATUS_IMG, "Ready. Click Convert.")
  SetFluentState(#PROG_IMG, 0)
  HideGadget(#BTN_OPEN_FOLDER_IMG, #True)
EndProcedure

; =====================================================================
; Load a folder into Image Convert tab
; =====================================================================
Procedure LoadImageFolderPath(path.s)
  Protected fileCount, info.s
  If Right(path, 1) <> "\" And Right(path, 1) <> "/"
    path + "\"
  EndIf
  SetGadgetState(#COMBO_IMG_MODE, 1)
  HideGadget(#LIST_IMG_FILES, #False)
  gImgFolderPath = path
  gImgInputPath = ""
  SetGadgetText(#STR_IMG_INPUT, path)
  fileCount = ScanImageFolder(path)
  PopulateImgFileList()
  info = Str(fileCount) + " supported image(s) found"
  SetFluentInfoText(#TXT_IMG_INFO, info)
  If fileCount > 0
    SetFluentButtonDisabled(#BTN_IMG_CONVERT, #False)
    SetGadgetText(#TXT_STATUS_IMG, "Ready. " + Str(fileCount) + " file(s) to convert.")
  Else
    SetFluentButtonDisabled(#BTN_IMG_CONVERT, #True)
    SetGadgetText(#TXT_STATUS_IMG, "No supported images found.")
  EndIf
  SetGadgetColor(#TXT_STATUS_IMG, #PB_Gadget_FrontColor, RGB(0, 0, 0))
  SetFluentState(#PROG_IMG, 0)
  HideGadget(#BTN_OPEN_FOLDER_IMG, #True)
EndProcedure

; =====================================================================
; HandleImageDrop: handles single file, folder, or multiple files drop
; =====================================================================
Procedure HandleImageDrop(dropFiles.s)
  Protected totalItems = CountString(dropFiles, #LF$) + 1
  Protected i, item.s
  Protected validCount = 0
  
  ; Count non-empty items
  Protected nonEmptyCount = 0
  Protected singleItem.s = ""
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
      LoadImageFolderPath(singleItem)
      ProcedureReturn
    ElseIf FileSize(singleItem) >= 0
      If IsImageSupported(singleItem)
        LoadImageSingleFile(singleItem)
      Else
        MessageRequester("Alzara Vision", "Unsupported image format: " + GetFilePart(singleItem))
      EndIf
      ProcedureReturn
    EndIf
  EndIf
  
  ; Multiple items dropped: collect all supported image files
  ReDim gImgFiles(nonEmptyCount - 1)
  gImgFileCount = 0
  For i = 1 To totalItems
    item = Trim(StringField(dropFiles, i, #LF$), Chr(13))
    If item <> "" And FileSize(item) >= 0 And IsImageSupported(item)
      gImgFiles(validCount) = item
      validCount + 1
    EndIf
  Next
  
  If validCount = 0
    ReDim gImgFiles(0)
    MessageRequester("Alzara Vision", "No supported image files found in dropped items.")
    ProcedureReturn
  EndIf
  
  gImgFileCount = validCount
  ReDim gImgFiles(validCount - 1)
  gImgInputPath = ""
  gImgFolderPath = ""
  
  SetGadgetState(#COMBO_IMG_MODE, 2)
  HideGadget(#LIST_IMG_FILES, #False)
  PopulateImgFileList()
  SetGadgetText(#STR_IMG_INPUT, Str(validCount) + " file(s) selected")
  SetFluentInfoText(#TXT_IMG_INFO, Str(validCount) + " supported image(s) ready")
  SetFluentButtonDisabled(#BTN_IMG_CONVERT, #False)
  SetGadgetColor(#TXT_STATUS_IMG, #PB_Gadget_FrontColor, RGB(0, 0, 0))
  SetGadgetText(#TXT_STATUS_IMG, "Ready. " + Str(validCount) + " file(s) to convert.")
  SetFluentState(#PROG_IMG, 0)
  HideGadget(#BTN_OPEN_FOLDER_IMG, #True)
EndProcedure

; =====================================================================
; LoadImageInput: called when user browses for file, folder, or files
; =====================================================================
Procedure LoadImageInput()
  Protected mode = GetGadgetState(#COMBO_IMG_MODE)
  Protected path.s, fileCount, count = 0
  Protected NewList selectedFiles.s()
  
  If mode = 0
    ; Single file
    path = OpenFileRequester("Select Image", GetTabLastDir("image_convert"), "Images (*.jpg;*.jpeg;*.heic;*.heif;*.png;*.webp;*.bmp;*.tiff;*.tif)|*.jpg;*.jpeg;*.heic;*.heif;*.png;*.webp;*.bmp;*.tiff;*.tif|All (*.*)|*.*", 0)
    If path = "" : ProcedureReturn : EndIf
    SaveTabLastDir("image_convert", path)
    LoadImageSingleFile(path)
  ElseIf mode = 1
    ; Folder
    path = PathRequester("Select folder with images", GetTabLastDir("image_convert"))
    If path = "" : ProcedureReturn : EndIf
    SaveTabLastDir("image_convert", path)
    LoadImageFolderPath(path)
  Else
    ; Multiple files
    path = OpenFileRequester("Select Images", GetTabLastDir("image_convert"), "Images (*.jpg;*.jpeg;*.heic;*.heif;*.png;*.webp;*.bmp;*.tiff;*.tif)|*.jpg;*.jpeg;*.heic;*.heif;*.png;*.webp;*.bmp;*.tiff;*.tif|All (*.*)|*.*", 0, #PB_Requester_MultiSelection)
    While path <> ""
      If IsImageSupported(path)
        AddElement(selectedFiles())
        selectedFiles() = path
        count + 1
      EndIf
      path = NextSelectedFileName()
    Wend
    If count = 0 : ProcedureReturn : EndIf
    SaveTabLastDir("image_convert", selectedFiles())
    
    ReDim gImgFiles(count - 1)
    gImgFileCount = count
    Protected idx = 0
    ForEach selectedFiles()
      gImgFiles(idx) = selectedFiles()
      idx + 1
    Next
    gImgInputPath = "" : gImgFolderPath = ""
    HideGadget(#LIST_IMG_FILES, #False)
    PopulateImgFileList()
    SetGadgetText(#STR_IMG_INPUT, Str(count) + " file(s) selected")
    SetFluentInfoText(#TXT_IMG_INFO, Str(count) + " supported image(s) ready")
    SetFluentButtonDisabled(#BTN_IMG_CONVERT, #False)
    SetGadgetColor(#TXT_STATUS_IMG, #PB_Gadget_FrontColor, RGB(0, 0, 0))
    SetGadgetText(#TXT_STATUS_IMG, "Ready. " + Str(count) + " file(s) to convert.")
    SetFluentState(#PROG_IMG, 0)
    HideGadget(#BTN_OPEN_FOLDER_IMG, #True)
  EndIf
EndProcedure

; =====================================================================
; UpdateImgQualityLabel
; =====================================================================
Procedure UpdateImgQualityLabel()
  SetGadgetText(#TXT_IMG_QUALITY_VAL, Str(GetFluentState(#TRACK_IMG_QUALITY)) + "%")
EndProcedure

; =====================================================================
; OnImgModeChange: when user switches between Single/Folder
; =====================================================================
Procedure OnImgModeChange()
  SetGadgetText(#STR_IMG_INPUT, "")
  SetFluentInfoText(#TXT_IMG_INFO, "")
  SetGadgetText(#TXT_STATUS_IMG, "Ready. Select input and click Convert.")
  SetFluentState(#PROG_IMG, 0)
  SetFluentButtonDisabled(#BTN_IMG_CONVERT, #True)
  HideGadget(#BTN_OPEN_FOLDER_IMG, #True)
  FluentTableClear(#LIST_IMG_FILES)
  If GetGadgetState(#COMBO_IMG_MODE) = 0
    HideGadget(#LIST_IMG_FILES, #True)
  Else
    HideGadget(#LIST_IMG_FILES, #False)
  EndIf
  gImgInputPath = "" : gImgFolderPath = "" : gImgFileCount = 0 : ReDim gImgFiles(0)
EndProcedure

; IDE Options = PureBasic 6.20 (Windows - x64)
; CursorPosition = 186
; FirstLine = 138
; Folding = --
; EnableXP
; DPIAware