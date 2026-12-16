; ======================================================================
; Module : ImageSize.pb
; Version: 1.3 - Added Folder (Batch) and Multiple Files support
; ======================================================================

Global gImgSzInputMode = 0          ; 0=Single File, 1=Folder, 2=Multiple Files
Global gImgSzInputPath.s = ""
Global gImgSzFolderPath.s = ""
Global gImgSzLastSavePath.s = ""
Global gImgSzCancelled = #False
Global gImgSzWidth = 0
Global gImgSzHeight = 0
Global gImgSzFileSize.q = 0
Global gImgSzIsHEIC = #False
Global Dim gImgSzFiles.s(0)
Global gImgSzFileCount = 0

Procedure IsImgSzSupported(fileName.s)
  Protected ext.s = LCase(GetExtensionPart(fileName))
  If ext = "jpg" Or ext = "jpeg" Or ext = "png" Or ext = "webp" Or ext = "bmp" Or ext = "tiff" Or ext = "tif" Or ext = "heic" Or ext = "heif"
    ProcedureReturn #True
  EndIf
  ProcedureReturn #False
EndProcedure

Procedure.s FormatImgSzChange(origSize.q, newSize.q)
  Protected pct.q
  Protected sign.s = ""
  If origSize > 0
    pct = Round((newSize - origSize) * 100.0 / origSize, #PB_Round_Nearest)
    If pct > 0 : sign = "+" : EndIf
    ProcedureReturn FormatFileSize(origSize) + " -> " + FormatFileSize(newSize) + " (" + sign + Str(pct) + "%)"
  EndIf
  ProcedureReturn FormatFileSize(origSize) + " -> " + FormatFileSize(newSize)
EndProcedure

Procedure PopulateImgSzFileList()
  Protected i, fSize.q
  FluentTableClear(#LIST_IMGSZ_FILES)
  For i = 0 To gImgSzFileCount - 1
    fSize = FileSize(gImgSzFiles(i))
    FluentTableAddRow(#LIST_IMGSZ_FILES, Str(i + 1), GetFilePart(gImgSzFiles(i)), FormatFileSize(fSize))
  Next
  DrawFluentTable(#LIST_IMGSZ_FILES)
EndProcedure

Procedure ScanImgSzFolder(folder.s)
  Protected dir, count = 0, idx = 0
  
  If Right(folder, 1) <> "\" And Right(folder, 1) <> "/"
    folder + "\"
  EndIf
  
  gImgSzFileCount = 0
  ReDim gImgSzFiles(0)
  
  dir = ExamineDirectory(#PB_Any, folder, "*.*")
  If dir
    While NextDirectoryEntry(dir)
      If DirectoryEntryType(dir) = #PB_DirectoryEntry_File
        If IsImgSzSupported(DirectoryEntryName(dir))
          count + 1
        EndIf
      EndIf
    Wend
    FinishDirectory(dir)
  EndIf
  
  If count = 0 : ProcedureReturn 0 : EndIf
  
  ReDim gImgSzFiles(count - 1)
  gImgSzFileCount = count
  
  dir = ExamineDirectory(#PB_Any, folder, "*.*")
  If dir
    While NextDirectoryEntry(dir)
      If DirectoryEntryType(dir) = #PB_DirectoryEntry_File
        If IsImgSzSupported(DirectoryEntryName(dir))
          gImgSzFiles(idx) = folder + DirectoryEntryName(dir)
          idx + 1
        EndIf
      EndIf
    Wend
    FinishDirectory(dir)
  EndIf
  
  ProcedureReturn count
EndProcedure

Procedure.s GetScaleAlgorithm(algoIdx)
  Select algoIdx
    Case 0 : ProcedureReturn "fast_bilinear"
    Case 1 : ProcedureReturn "bilinear"
    Case 2 : ProcedureReturn "bicubic"
    Case 3 : ProcedureReturn "lanczos"
    Default : ProcedureReturn "lanczos"
  EndSelect
EndProcedure

; =====================================================================
; RunImgBat: run bat file, handle cancel and close, return #True if OK
; =====================================================================
Procedure RunImgBat(batFile.s)
  Protected cmdArgs.s = "/c " + Chr(34) + batFile + Chr(34)
  Protected workDir.s = gTempDir
  Protected proc, ev
  
  proc = RunProgram("cmd.exe", cmdArgs, workDir, #PB_Program_Open | #PB_Program_Hide)
  If proc = 0 : ProcedureReturn #False : EndIf
  
  While ProgramRunning(proc)
    Repeat
      ev = WindowEvent()
      If ev = #PB_Event_Gadget And EventGadget() = #BTN_CANCEL_IMGSZ
        gImgSzCancelled = #True : KillFFmpeg() : KillProgram(proc)
      EndIf
      If ev = #PB_Event_CloseWindow : KillFFmpeg() : KillProgram(proc) : CloseProgram(proc) : End : EndIf
    Until ev = 0
    If gImgSzCancelled : Break : EndIf
    Delay(30)
  Wend
  CloseProgram(proc)
  
  If gImgSzCancelled : ProcedureReturn #False : EndIf
  ProcedureReturn #True
EndProcedure

; =====================================================================
; ProbeImageInfo: reads Tile Grid first (HEIC), then Video
; =====================================================================
Procedure ProbeImageInfo(filePath.s)
  Protected batFile.s = gTempDir + "alzara_imgprobe.bat"
  Protected outFile.s = gTempDir + "alzara_imgprobe_out.txt"
  Protected allOutput.s, pos, k
  
  gImgSzWidth = 0 : gImgSzHeight = 0 : gImgSzIsHEIC = #False
  
  Protected ext.s = LCase(GetExtensionPart(filePath))
  If ext = "heic" Or ext = "heif" : gImgSzIsHEIC = #True : EndIf
  
  If FileSize(outFile) >= 0 : DeleteFile(outFile) : EndIf
  Protected cmd.s = Chr(34) + gFFmpegPath + Chr(34) + " -i " + Chr(34) + filePath + Chr(34) + " 2>" + Chr(34) + outFile + Chr(34)
  If WriteBatFile(batFile, cmd) = "" : ProcedureReturn : EndIf
  RunBatAndWait(batFile) : Delay(100)
  allOutput = ReadEntireFile(outFile)
  WriteLog("ImgProbe output: " + Left(allOutput, 3000))
  
  If FindString(allOutput, "major_brand     : heic") > 0 Or FindString(allOutput, "Tile Grid:") > 0
    gImgSzIsHEIC = #True
  EndIf
  
  ; Priority 1: Tile Grid (HEIC main image)
  pos = FindString(allOutput, "Tile Grid:")
  If pos > 0
    Protected tgLine.s = Mid(allOutput, pos, 500)
    k = 1
    While k <= Len(tgLine) - 3
      Protected c1.s = Mid(tgLine, k, 1)
      If c1 >= "0" And c1 <= "9"
        Protected ts1 = k
        While k <= Len(tgLine) And Mid(tgLine, k, 1) >= "0" And Mid(tgLine, k, 1) <= "9" : k + 1 : Wend
        Protected tn1.s = Mid(tgLine, ts1, k - ts1)
        If k <= Len(tgLine) And Mid(tgLine, k, 1) = "x"
          k + 1
          Protected ts2 = k
          While k <= Len(tgLine) And Mid(tgLine, k, 1) >= "0" And Mid(tgLine, k, 1) <= "9" : k + 1 : Wend
          Protected tn2.s = Mid(tgLine, ts2, k - ts2)
          Protected tw = Val(tn1) : Protected th = Val(tn2)
          If tw >= 8 And tw <= 65536 And th >= 8 And th <= 65536
            Protected tnc.s = Mid(tgLine, k, 1)
            If tnc < "0" Or tnc > "9"
              gImgSzWidth = tw : gImgSzHeight = th
              WriteLog("ImgProbe (TileGrid): " + Str(tw) + "x" + Str(th))
              DeleteFile(batFile) : DeleteFile(outFile)
              ProcedureReturn
            EndIf
          EndIf
        EndIf
      Else : k + 1 : EndIf
    Wend
  EndIf
  
  ; Priority 2: Video line (regular images)
  pos = FindString(allOutput, "Video:")
  If pos > 0
    Protected vLine.s = Mid(allOutput, pos, 500)
    k = 1
    While k <= Len(vLine) - 3
      Protected c2.s = Mid(vLine, k, 1)
      If c2 >= "0" And c2 <= "9"
        Protected vs1 = k
        While k <= Len(vLine) And Mid(vLine, k, 1) >= "0" And Mid(vLine, k, 1) <= "9" : k + 1 : Wend
        Protected vn1.s = Mid(vLine, vs1, k - vs1)
        If k <= Len(vLine) And Mid(vLine, k, 1) = "x"
          k + 1
          Protected vs2 = k
          While k <= Len(vLine) And Mid(vLine, k, 1) >= "0" And Mid(vLine, k, 1) <= "9" : k + 1 : Wend
          Protected vn2.s = Mid(vLine, vs2, k - vs2)
          Protected vw = Val(vn1) : Protected vh = Val(vn2)
          If vw >= 8 And vw <= 65536 And vh >= 8 And vh <= 65536
            Protected vnc.s = Mid(vLine, k, 1)
            If vnc < "0" Or vnc > "9"
              gImgSzWidth = vw : gImgSzHeight = vh
              WriteLog("ImgProbe (Video): " + Str(vw) + "x" + Str(vh))
              Break
            EndIf
          EndIf
        EndIf
      Else : k + 1 : EndIf
    Wend
  EndIf
  
  DeleteFile(batFile) : DeleteFile(outFile)
EndProcedure

Procedure UpdateImgSzPreview()
  If gImgSzWidth > 0 And gImgSzHeight > 0
    Protected pct = GetFluentState(#TRACK_IMGSZ_SCALE)
    Protected newW = MakeEven(Round(gImgSzWidth * pct / 100.0, #PB_Round_Nearest))
    Protected newH = MakeEven(Round(gImgSzHeight * pct / 100.0, #PB_Round_Nearest))
    If newW < 2 : newW = 2 : EndIf
    If newH < 2 : newH = 2 : EndIf
    SetGadgetText(#TXT_IMGSZ_NEW, "New: " + Str(newW) + " x " + Str(newH) + " (" + Str(pct) + "%)")
    If GetFluentState(#CHK_IMGSZ_ASPECT) = #PB_Checkbox_Checked
      SetGadgetText(#STR_IMGSZ_W, Str(newW))
      SetGadgetText(#STR_IMGSZ_H, Str(newH))
    EndIf
  EndIf
EndProcedure

Procedure UpdateImgSzFromWidth()
  If gImgSzWidth > 0 And gImgSzHeight > 0
    Protected newW = Val(GetGadgetText(#STR_IMGSZ_W))
    If newW < 2 : newW = 2 : EndIf
    If GetFluentState(#CHK_IMGSZ_ASPECT) = #PB_Checkbox_Checked
      Protected ratio.d = gImgSzHeight * 1.0 / gImgSzWidth
      Protected newH = MakeEven(Round(newW * ratio, #PB_Round_Nearest))
      If newH < 2 : newH = 2 : EndIf
      SetGadgetText(#STR_IMGSZ_H, Str(newH))
    EndIf
  EndIf
EndProcedure

Procedure UpdateImgSzFromHeight()
  If gImgSzWidth > 0 And gImgSzHeight > 0
    Protected newH = Val(GetGadgetText(#STR_IMGSZ_H))
    If newH < 2 : newH = 2 : EndIf
    If GetFluentState(#CHK_IMGSZ_ASPECT) = #PB_Checkbox_Checked
      Protected ratio.d = gImgSzWidth * 1.0 / gImgSzHeight
      Protected newW = MakeEven(Round(newH * ratio, #PB_Round_Nearest))
      If newW < 2 : newW = 2 : EndIf
      SetGadgetText(#STR_IMGSZ_W, Str(newW))
    EndIf
  EndIf
EndProcedure

Procedure LoadImgSzSingleFile(path.s)
  Protected info.s
  SetGadgetState(#COMBO_IMGSZ_MODE, 0)
  HideGadget(#LIST_IMGSZ_FILES, #True)
  FluentTableClear(#LIST_IMGSZ_FILES)
  gImgSzInputPath = path
  gImgSzFolderPath = ""
  gImgSzFileCount = 0
  ReDim gImgSzFiles(0)
  SetGadgetText(#STR_IMGSZ_INPUT, path)
  SetGadgetColor(#TXT_STATUS_IMGSZ, #PB_Gadget_FrontColor, RGB(0, 0, 0))
  SetFluentState(#PROG_IMGSZ, 0)
  HideGadget(#BTN_OPEN_FOLDER_IMGSZ, #True)
  SetGadgetText(#TXT_STATUS_IMGSZ, "Analyzing...")
  SetFluentInfoText(#TXT_IMGSZ_INFO, "Analyzing...")
  Repeat : Until WindowEvent() = 0
  gImgSzFileSize = FileSize(path)
  ProbeImageInfo(path)
  info = FormatFileSize(gImgSzFileSize)
  If gImgSzWidth > 0 And gImgSzHeight > 0
    info + "  |  " + Str(gImgSzWidth) + " x " + Str(gImgSzHeight)
  Else : info + "  |  Resolution: Unknown" : EndIf
  info + "  |  " + UCase(GetExtensionPart(path))
  If gImgSzIsHEIC : info + " (HEIC)" : EndIf
  SetFluentInfoText(#TXT_IMGSZ_INFO, info)
  SetGadgetText(#TXT_IMGSZ_ORIG, "Original: " + Str(gImgSzWidth) + " x " + Str(gImgSzHeight))
  SetFluentState(#TRACK_IMGSZ_SCALE, 50)
  SetGadgetText(#STR_IMGSZ_W, Str(gImgSzWidth))
  SetGadgetText(#STR_IMGSZ_H, Str(gImgSzHeight))
  UpdateImgSzPreview()
  SetFluentButtonDisabled(#BTN_IMGSZ_RESIZE, #False)
  SetGadgetText(#TXT_STATUS_IMGSZ, "Ready. Set options and click Resize.")
EndProcedure

Procedure ApplyImgSzMultiSelection()
  HideGadget(#LIST_IMGSZ_FILES, #False)
  PopulateImgSzFileList()
  SetGadgetColor(#TXT_STATUS_IMGSZ, #PB_Gadget_FrontColor, RGB(0, 0, 0))
  SetFluentState(#PROG_IMGSZ, 0)
  HideGadget(#BTN_OPEN_FOLDER_IMGSZ, #True)
  
  If gImgSzFileCount > 0
    gImgSzFileSize = FileSize(gImgSzFiles(0))
    ProbeImageInfo(gImgSzFiles(0))
    If gImgSzWidth > 0 And gImgSzHeight > 0
      SetGadgetText(#TXT_IMGSZ_ORIG, "First: " + Str(gImgSzWidth) + " x " + Str(gImgSzHeight))
      SetGadgetText(#STR_IMGSZ_W, Str(gImgSzWidth))
      SetGadgetText(#STR_IMGSZ_H, Str(gImgSzHeight))
      UpdateImgSzPreview()
    Else
      SetGadgetText(#TXT_IMGSZ_ORIG, "Original: (per image)")
      SetGadgetText(#TXT_IMGSZ_NEW, "New: (per image)")
    EndIf
    SetFluentButtonDisabled(#BTN_IMGSZ_RESIZE, #False)
    SetGadgetText(#TXT_STATUS_IMGSZ, "Ready. " + Str(gImgSzFileCount) + " file(s) to resize.")
  Else
    SetFluentButtonDisabled(#BTN_IMGSZ_RESIZE, #True)
    SetGadgetText(#TXT_STATUS_IMGSZ, "No supported images found.")
  EndIf
EndProcedure

Procedure LoadImgSzFolderPath(path.s)
  Protected fileCount
  If Right(path, 1) <> "\" And Right(path, 1) <> "/"
    path + "\"
  EndIf
  SetGadgetState(#COMBO_IMGSZ_MODE, 1)
  gImgSzFolderPath = path
  gImgSzInputPath = ""
  SetGadgetText(#STR_IMGSZ_INPUT, path)
  fileCount = ScanImgSzFolder(path)
  SetFluentInfoText(#TXT_IMGSZ_INFO, Str(fileCount) + " supported image(s) found")
  ApplyImgSzMultiSelection()
EndProcedure

Procedure HandleImgSzDrop(dropFiles.s)
  Protected totalItems = CountString(dropFiles, #LF$) + 1
  Protected i, item.s
  Protected validCount = 0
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
      LoadImgSzFolderPath(singleItem)
      ProcedureReturn
    ElseIf FileSize(singleItem) >= 0
      If IsImgSzSupported(singleItem)
        LoadImgSzSingleFile(singleItem)
      Else
        MessageRequester("Alzara Vision", "Unsupported image format: " + GetFilePart(singleItem))
      EndIf
      ProcedureReturn
    EndIf
  EndIf
  
  ReDim gImgSzFiles(nonEmptyCount - 1)
  gImgSzFileCount = 0
  For i = 1 To totalItems
    item = Trim(StringField(dropFiles, i, #LF$), Chr(13))
    If item <> "" And FileSize(item) >= 0 And IsImgSzSupported(item)
      gImgSzFiles(validCount) = item
      validCount + 1
    EndIf
  Next
  
  If validCount = 0
    ReDim gImgSzFiles(0)
    MessageRequester("Alzara Vision", "No supported image files found in dropped items.")
    ProcedureReturn
  EndIf
  
  gImgSzFileCount = validCount
  ReDim gImgSzFiles(validCount - 1)
  gImgSzInputPath = ""
  gImgSzFolderPath = ""
  
  SetGadgetState(#COMBO_IMGSZ_MODE, 2)
  SetGadgetText(#STR_IMGSZ_INPUT, Str(validCount) + " file(s) selected")
  SetFluentInfoText(#TXT_IMGSZ_INFO, Str(validCount) + " supported image(s) ready")
  ApplyImgSzMultiSelection()
EndProcedure

Procedure OnImgSzModeChange()
  SetGadgetText(#STR_IMGSZ_INPUT, "")
  SetFluentInfoText(#TXT_IMGSZ_INFO, "")
  SetGadgetText(#TXT_IMGSZ_ORIG, "Original: - x -")
  SetGadgetText(#TXT_IMGSZ_NEW, "New: - x -")
  SetGadgetText(#STR_IMGSZ_W, "0")
  SetGadgetText(#STR_IMGSZ_H, "0")
  SetGadgetText(#TXT_STATUS_IMGSZ, "Ready. Select input and click Resize.")
  SetFluentState(#PROG_IMGSZ, 0)
  SetFluentButtonDisabled(#BTN_IMGSZ_RESIZE, #True)
  HideGadget(#BTN_OPEN_FOLDER_IMGSZ, #True)
  FluentTableClear(#LIST_IMGSZ_FILES)
  If GetGadgetState(#COMBO_IMGSZ_MODE) = 0
    HideGadget(#LIST_IMGSZ_FILES, #True)
  Else
    HideGadget(#LIST_IMGSZ_FILES, #False)
  EndIf
  gImgSzInputPath = "" : gImgSzFolderPath = "" : gImgSzFileCount = 0
  gImgSzWidth = 0 : gImgSzHeight = 0 : gImgSzFileSize = 0 : gImgSzIsHEIC = #False
  ReDim gImgSzFiles(0)
EndProcedure

Procedure LoadImgSzInput()
  Protected mode = GetGadgetState(#COMBO_IMGSZ_MODE)
  Protected path.s, count = 0
  Protected NewList selectedFiles.s()
  Protected filter.s = "Images (*.jpg;*.jpeg;*.png;*.webp;*.bmp;*.tiff;*.tif;*.heic;*.heif)|*.jpg;*.jpeg;*.png;*.webp;*.bmp;*.tiff;*.tif;*.heic;*.heif|All (*.*)|*.*"
  
  If mode = 0
    path = OpenFileRequester("Select Image", GetTabLastDir("image_size"), filter, 0)
    If path = "" : ProcedureReturn : EndIf
    SaveTabLastDir("image_size", path)
    LoadImgSzSingleFile(path)
  ElseIf mode = 1
    path = PathRequester("Select folder with images", GetTabLastDir("image_size"))
    If path = "" : ProcedureReturn : EndIf
    SaveTabLastDir("image_size", path)
    LoadImgSzFolderPath(path)
  Else
    path = OpenFileRequester("Select Images", GetTabLastDir("image_size"), filter, 0, #PB_Requester_MultiSelection)
    While path <> ""
      If IsImgSzSupported(path)
        AddElement(selectedFiles())
        selectedFiles() = path
        count + 1
      EndIf
      path = NextSelectedFileName()
    Wend
    If count = 0 : ProcedureReturn : EndIf
    SaveTabLastDir("image_size", selectedFiles())
    
    ReDim gImgSzFiles(count - 1)
    gImgSzFileCount = count
    Protected idx = 0
    ForEach selectedFiles()
      gImgSzFiles(idx) = selectedFiles()
      idx + 1
    Next
    gImgSzInputPath = "" : gImgSzFolderPath = ""
    SetGadgetText(#STR_IMGSZ_INPUT, Str(count) + " file(s) selected")
    SetFluentInfoText(#TXT_IMGSZ_INFO, Str(count) + " supported image(s) ready")
    ApplyImgSzMultiSelection()
  EndIf
EndProcedure

; =====================================================================
; ResizeSingleImage: TWO-PASS for HEIC, single pass for others
; =====================================================================
Procedure ResizeSingleImage(inputFile.s, savePath.s, newW, newH, algo.s, quality, isHEIC, showStatus)
  Protected args.s, ext.s
  Protected batFile.s, errFile.s, errContent.s, batCmd.s
  Protected tempJpg.s, inputForResize.s
  
  ext = LCase(GetExtensionPart(savePath))
  batFile = gTempDir + "alzara_imgsz.bat"
  errFile = gTempDir + "alzara_imgsz_err.txt"
  tempJpg = gTempDir + "alzara_heic_temp.jpg"
  inputForResize = inputFile
  
  ; STEP 1: If HEIC, decode to temp full-size JPG first
  If isHEIC
    WriteLog("HEIC detected - two-pass method")
    If showStatus
      SetGadgetText(#TXT_STATUS_IMGSZ, "Step 1/2: Decoding HEIC...")
      SetFluentState(#PROG_IMGSZ, 20)
    EndIf
    
    If FileSize(tempJpg) >= 0 : DeleteFile(tempJpg) : EndIf
    If FileSize(errFile) >= 0 : DeleteFile(errFile) : EndIf
    
    args = "-y -i " + Chr(34) + inputFile + Chr(34) + " -update 1 -frames:v 1 -q:v 1 " + Chr(34) + tempJpg + Chr(34)
    batCmd = Chr(34) + gFFmpegPath + Chr(34) + " " + args + " 2>" + Chr(34) + errFile + Chr(34)
    WriteLog("HEIC Step1: " + batCmd)
    
    If WriteBatFile(batFile, batCmd) = ""
      ProcedureReturn #False
    EndIf
    
    If RunImgBat(batFile) = #False
      DeleteFile(batFile) : DeleteFile(errFile)
      ProcedureReturn #False
    EndIf
    
    errContent = ReadEntireFile(errFile)
    If Len(errContent) > 0 : WriteLog("HEIC Step1 stderr: " + Left(errContent, 500)) : EndIf
    
    If FileSize(tempJpg) <= 0
      WriteLog("HEIC Step1 FAILED: " + inputFile)
      DeleteFile(batFile) : DeleteFile(errFile)
      ProcedureReturn #False
    EndIf
    
    WriteLog("HEIC Step1 OK: " + FormatFileSize(FileSize(tempJpg)))
    inputForResize = tempJpg
  EndIf
  
  ; STEP 2: Resize
  If showStatus
    If isHEIC
      SetGadgetText(#TXT_STATUS_IMGSZ, "Step 2/2: Resizing...")
    Else
      SetGadgetText(#TXT_STATUS_IMGSZ, "Resizing...")
    EndIf
    SetFluentState(#PROG_IMGSZ, 60)
  EndIf
  If FileSize(errFile) >= 0 : DeleteFile(errFile) : EndIf
  
  args = "-y -i " + Chr(34) + inputForResize + Chr(34)
  args + " -vf " + Chr(34) + "scale=" + Str(newW) + ":" + Str(newH) + ":flags=" + algo + Chr(34)
  args + " -update 1 -frames:v 1"
  
  Select ext
    Case "jpg", "jpeg"
      Protected qv = 2 + Round((100 - quality) * 29.0 / 99.0, #PB_Round_Nearest)
      If qv < 2 : qv = 2 : EndIf
      If qv > 31 : qv = 31 : EndIf
      args + " -q:v " + Str(qv)
    Case "webp"
      args + " -quality " + Str(quality)
    Case "png"
      args + " -compression_level 6"
  EndSelect
  
  args + " " + Chr(34) + savePath + Chr(34)
  batCmd = Chr(34) + gFFmpegPath + Chr(34) + " " + args + " 2>" + Chr(34) + errFile + Chr(34)
  WriteLog("Step2: " + batCmd)
  
  If WriteBatFile(batFile, batCmd) = ""
    If isHEIC And FileSize(tempJpg) >= 0 : DeleteFile(tempJpg) : EndIf
    ProcedureReturn #False
  EndIf
  
  RunImgBat(batFile)
  
  errContent = ReadEntireFile(errFile)
  If Len(errContent) > 0 : WriteLog("Step2 stderr: " + Left(errContent, 500)) : EndIf
  If isHEIC And FileSize(tempJpg) >= 0 : DeleteFile(tempJpg) : EndIf
  DeleteFile(batFile) : DeleteFile(errFile)
  
  If gImgSzCancelled
    If FileSize(savePath) >= 0 : DeleteFile(savePath) : EndIf
    ProcedureReturn #False
  EndIf
  If FileSize(savePath) > 0 : ProcedureReturn #True : EndIf
  WriteLog("Resize FAILED: " + inputFile + " | " + errContent)
  ProcedureReturn #False
EndProcedure

; =====================================================================
; DoImageResize: Single File or Batch (Folder / Multiple Files)
; =====================================================================
Procedure DoImageResize()
  Protected savePath.s, saveFolder.s
  Protected newW, newH, quality, algoIdx
  Protected algo.s, ext.s
  Protected useSlider, pct
  Protected newSize.q, origSize.q, savedInfo.s, savedPct.d
  Protected mode = GetGadgetState(#COMBO_IMGSZ_MODE)
  Protected i, successCount = 0, failCount = 0
  Protected inputFile.s, outputFile.s, baseName.s, baseFolder.s, targetDir.s
  Protected itemW, itemH, itemIsHEIC, inExt.s, progressPct
  
  quality = GetFluentState(#TRACK_IMGSZ_QUALITY)
  algoIdx = GetGadgetState(#COMBO_IMGSZ_ALGO)
  algo = GetScaleAlgorithm(algoIdx)
  useSlider = Bool(GetFluentState(#CHK_IMGSZ_SLIDER) = #PB_Checkbox_Checked)
  pct = GetFluentState(#TRACK_IMGSZ_SCALE)
  
  If mode = 0
    ; --- Single File Mode ---
    If gImgSzInputPath = ""
      MessageRequester("Alzara Vision", "Please select an input image.")
      ProcedureReturn
    EndIf
    
    If useSlider
      newW = MakeEven(Round(gImgSzWidth * pct / 100.0, #PB_Round_Nearest))
      newH = MakeEven(Round(gImgSzHeight * pct / 100.0, #PB_Round_Nearest))
    Else
      newW = Val(GetGadgetText(#STR_IMGSZ_W))
      newH = Val(GetGadgetText(#STR_IMGSZ_H))
    EndIf
    If newW < 2 : newW = 2 : EndIf
    If newH < 2 : newH = 2 : EndIf
    
    If newW = gImgSzWidth And newH = gImgSzHeight
      If MessageRequester("Alzara Vision", "Dimensions are the same as original. Continue anyway?", #PB_MessageRequester_YesNo) = #PB_MessageRequester_No
        ProcedureReturn
      EndIf
    EndIf
    
    ext = LCase(GetExtensionPart(gImgSzInputPath))
    If ext = "heic" Or ext = "heif" : ext = "jpg" : EndIf
    If ext = "tiff" Or ext = "tif" : ext = "png" : EndIf
    If ext = "bmp" : ext = "png" : EndIf
    
    baseName = GetFilePart(gImgSzInputPath, #PB_FileSystem_NoExtension)
    baseFolder = GetPathPart(gImgSzInputPath)
    
    If Bool(GetFluentState(#CHK_CUSTOM_SAVE_IMGSZ) = #PB_Checkbox_Checked)
      savePath = SaveFileRequester("Save Resized Image As...", baseFolder + baseName + "_resized." + ext, UCase(ext) + " (*." + ext + ")|*." + ext, 0)
      If savePath = "" : ProcedureReturn : EndIf
    Else
      savePath = baseFolder + baseName + "_resized." + ext
    EndIf
    
    SetGadgetColor(#TXT_STATUS_IMGSZ, #PB_Gadget_FrontColor, RGB(0, 0, 0))
    SetFluentState(#PROG_IMGSZ, 0)
    HideGadget(#BTN_OPEN_FOLDER_IMGSZ, #True)
    gImgSzCancelled = #False : gImgSzLastSavePath = ""
    
    SetFluentButtonDisabled(#BTN_IMGSZ_RESIZE, #True) : SetFluentButtonDisabled(#BTN_BROWSE_IMGSZ, #True) : DisableGadget(#COMBO_IMGSZ_MODE, #True)
    HideGadget(#BTN_CANCEL_IMGSZ, #False)
    
    If ResizeSingleImage(gImgSzInputPath, savePath, newW, newH, algo, quality, gImgSzIsHEIC, #True)
      gImgSzLastSavePath = savePath
      SetFluentState(#PROG_IMGSZ, 100)
      SetGadgetColor(#TXT_STATUS_IMGSZ, #PB_Gadget_FrontColor, RGB(0, 160, 0))
      newSize = FileSize(savePath)
      savedInfo = FormatFileSize(newSize) + "  |  " + Str(newW) + "x" + Str(newH)
      If gImgSzFileSize > 0 And newSize > 0 And newSize < gImgSzFileSize
        savedPct = (1.0 - (newSize * 1.0 / gImgSzFileSize)) * 100.0
        savedInfo + "  |  Saved " + StrD(savedPct, 1) + "%"
      EndIf
      SetGadgetText(#TXT_STATUS_IMGSZ, "By the Great Alzara!  (" + savedInfo + ")")
      HideGadget(#BTN_OPEN_FOLDER_IMGSZ, #False)
      WriteLog("Done. " + Str(gImgSzWidth) + "x" + Str(gImgSzHeight) + " -> " + Str(newW) + "x" + Str(newH))
      MessageRequester(#APP_TITLE, "Image resized!" + #CRLF$ + "Original: " + Str(gImgSzWidth) + "x" + Str(gImgSzHeight) + " (" + FormatFileSize(gImgSzFileSize) + ")" + #CRLF$ + "New: " + Str(newW) + "x" + Str(newH) + " (" + FormatFileSize(newSize) + ")" + #CRLF$ + "Saved: " + savePath)
    ElseIf gImgSzCancelled
      SetGadgetColor(#TXT_STATUS_IMGSZ, #PB_Gadget_FrontColor, RGB(200, 0, 0))
      SetGadgetText(#TXT_STATUS_IMGSZ, "Operation Cancelled!")
      SetFluentState(#PROG_IMGSZ, 0)
    Else
      SetGadgetColor(#TXT_STATUS_IMGSZ, #PB_Gadget_FrontColor, RGB(200, 0, 0))
      SetGadgetText(#TXT_STATUS_IMGSZ, "Error! Check log.")
      SetFluentState(#PROG_IMGSZ, 0)
    EndIf
    
  Else
    ; --- Folder (Batch) or Multiple Files Mode ---
    If mode = 1
      If gImgSzFolderPath = ""
        MessageRequester("Alzara Vision", "Please select a folder.")
        ProcedureReturn
      EndIf
      If gImgSzFileCount = 0
        ScanImgSzFolder(gImgSzFolderPath)
        PopulateImgSzFileList()
      EndIf
      If gImgSzFileCount = 0
        MessageRequester("Alzara Vision", "No supported image files found in folder.")
        ProcedureReturn
      EndIf
    Else
      If gImgSzFileCount = 0
        MessageRequester("Alzara Vision", "Please select or drag & drop image files.")
        ProcedureReturn
      EndIf
    EndIf
    
    If Not useSlider
      newW = Val(GetGadgetText(#STR_IMGSZ_W))
      newH = Val(GetGadgetText(#STR_IMGSZ_H))
      If newW < 2 : newW = 2 : EndIf
      If newH < 2 : newH = 2 : EndIf
    EndIf
    
    If Bool(GetFluentState(#CHK_CUSTOM_SAVE_IMGSZ) = #PB_Checkbox_Checked)
      Protected defaultSaveDir.s = gImgSzFolderPath
      If defaultSaveDir = "" And gImgSzFileCount > 0
        defaultSaveDir = GetPathPart(gImgSzFiles(0))
      EndIf
      saveFolder = PathRequester("Select output folder", defaultSaveDir)
      If saveFolder = "" : ProcedureReturn : EndIf
      If Right(saveFolder, 1) <> "\" And Right(saveFolder, 1) <> "/"
        saveFolder + "\"
      EndIf
    Else
      saveFolder = ""
    EndIf
    
    SetGadgetColor(#TXT_STATUS_IMGSZ, #PB_Gadget_FrontColor, RGB(0, 0, 0))
    SetFluentState(#PROG_IMGSZ, 0)
    HideGadget(#BTN_OPEN_FOLDER_IMGSZ, #True)
    gImgSzCancelled = #False : gImgSzLastSavePath = ""
    
    SetFluentButtonDisabled(#BTN_IMGSZ_RESIZE, #True) : SetFluentButtonDisabled(#BTN_BROWSE_IMGSZ, #True) : DisableGadget(#COMBO_IMGSZ_MODE, #True)
    HideGadget(#BTN_CANCEL_IMGSZ, #False)
    SetGadgetText(#TXT_STATUS_IMGSZ, "Resizing 0 of " + Str(gImgSzFileCount) + " files...")
    
    For i = 0 To gImgSzFileCount - 1
      If gImgSzCancelled : Break : EndIf
      
      inputFile = gImgSzFiles(i)
      origSize = FileSize(inputFile)
      baseName = GetFilePart(inputFile, #PB_FileSystem_NoExtension)
      inExt = LCase(GetExtensionPart(inputFile))
      
      ext = inExt
      If ext = "heic" Or ext = "heif" : ext = "jpg" : EndIf
      If ext = "tiff" Or ext = "tif" : ext = "png" : EndIf
      If ext = "bmp" : ext = "png" : EndIf
      
      If saveFolder <> ""
        targetDir = saveFolder
      Else
        targetDir = GetPathPart(inputFile)
      EndIf
      outputFile = targetDir + baseName + "_resized." + ext
      
      FluentTableSetCell(#LIST_IMGSZ_FILES, i, 2, FormatFileSize(origSize) + " -> Resizing...")
      progressPct = Int((i + 1) * 100.0 / gImgSzFileCount)
      SetFluentState(#PROG_IMGSZ, progressPct)
      SetGadgetText(#TXT_STATUS_IMGSZ, "Resizing " + Str(i + 1) + " of " + Str(gImgSzFileCount) + "... (" + GetFilePart(inputFile) + ")")
      
      If useSlider
        ProbeImageInfo(inputFile)
        If gImgSzWidth <= 0 Or gImgSzHeight <= 0
          failCount + 1
          FluentTableSetCell(#LIST_IMGSZ_FILES, i, 2, FormatFileSize(origSize) + " -> Failed (Probe)")
          WriteLog("ImgSzBatch FAIL probe: " + inputFile)
          Continue
        EndIf
        itemW = MakeEven(Round(gImgSzWidth * pct / 100.0, #PB_Round_Nearest))
        itemH = MakeEven(Round(gImgSzHeight * pct / 100.0, #PB_Round_Nearest))
        If itemW < 2 : itemW = 2 : EndIf
        If itemH < 2 : itemH = 2 : EndIf
        itemIsHEIC = gImgSzIsHEIC
      Else
        itemW = newW
        itemH = newH
        itemIsHEIC = Bool(inExt = "heic" Or inExt = "heif")
      EndIf
      
      If ResizeSingleImage(inputFile, outputFile, itemW, itemH, algo, quality, itemIsHEIC, #False)
        successCount + 1
        gImgSzLastSavePath = outputFile
        newSize = FileSize(outputFile)
        FluentTableSetCell(#LIST_IMGSZ_FILES, i, 2, FormatImgSzChange(origSize, newSize))
      Else
        If gImgSzCancelled
          FluentTableSetCell(#LIST_IMGSZ_FILES, i, 2, FormatFileSize(origSize) + " -> Cancelled")
        Else
          failCount + 1
          FluentTableSetCell(#LIST_IMGSZ_FILES, i, 2, FormatFileSize(origSize) + " -> Failed")
        EndIf
      EndIf
    Next
    
    If gImgSzCancelled
      SetGadgetColor(#TXT_STATUS_IMGSZ, #PB_Gadget_FrontColor, RGB(200, 0, 0))
      SetGadgetText(#TXT_STATUS_IMGSZ, "Cancelled! Resized " + Str(successCount) + " of " + Str(gImgSzFileCount) + " files.")
    Else
      SetFluentState(#PROG_IMGSZ, 100)
      SetGadgetColor(#TXT_STATUS_IMGSZ, #PB_Gadget_FrontColor, RGB(0, 160, 0))
      Protected resultMsg.s = "By the Great Alzara!  (" + Str(successCount) + " resized"
      If failCount > 0 : resultMsg + ", " + Str(failCount) + " failed" : EndIf
      resultMsg + ")"
      SetGadgetText(#TXT_STATUS_IMGSZ, resultMsg)
      If gImgSzLastSavePath <> "" : HideGadget(#BTN_OPEN_FOLDER_IMGSZ, #False) : EndIf
      Protected outSummary.s = saveFolder
      If outSummary = "" : outSummary = "Same folder as input" : EndIf
      MessageRequester(#APP_TITLE, "Batch resize completed!" + #CRLF$ + "Success: " + Str(successCount) + #CRLF$ + "Failed: " + Str(failCount) + #CRLF$ + "Output: " + outSummary)
    EndIf
  EndIf
  
  SetFluentButtonDisabled(#BTN_IMGSZ_RESIZE, #False) : SetFluentButtonDisabled(#BTN_BROWSE_IMGSZ, #False) : DisableGadget(#COMBO_IMGSZ_MODE, #False)
  HideGadget(#BTN_CANCEL_IMGSZ, #True)
EndProcedure

; IDE Options = PureBasic 6.20 (Windows - x64)
; CursorPosition = 406
; FirstLine = 354
; Folding = --
; EnableXP
; DPIAware
; Executable = Alzara Visions.exe