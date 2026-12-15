; ======================================================================
; Module : MergeVideo.pb
; Version: 1.6
; Purpose: Merge multiple MP4 files (Single, Folder, or Multiple Files)
; ======================================================================

Global Dim gFiles.s(0)
Global gFileCount = 0
Global gSourceFolder.s = ""
Global gLastSavePathMerge.s = ""
Global gCancelledMerge = #False
Global gShlwapi = 0
Global gSortAscending = #True

; =====================================================================
; LEVEL 0: Shared helpers
; =====================================================================
Procedure NaturalCompare(a.s, b.s)
  Protected result
  If gShlwapi
    result = CallFunction(gShlwapi, "StrCmpLogicalW", @a, @b)
  Else
    Protected la.s = LCase(a), lb.s = LCase(b)
    If la < lb : result = -1 : ElseIf la > lb : result = 1 : Else : result = 0 : EndIf
  EndIf
  ProcedureReturn result
EndProcedure

Procedure HasNumber(fileName.s)
  Protected i
  For i = 1 To Len(fileName)
    If Mid(fileName, i, 1) >= "0" And Mid(fileName, i, 1) <= "9"
      ProcedureReturn #True
    EndIf
  Next
  ProcedureReturn #False
EndProcedure

Procedure.s FileSizeStr(bytes.q)
  If bytes >= 1073741824 : ProcedureReturn StrD(bytes / 1073741824.0, 2) + " GB"
  ElseIf bytes >= 1048576 : ProcedureReturn StrD(bytes / 1048576.0, 1) + " MB"
  ElseIf bytes >= 1024 : ProcedureReturn StrD(bytes / 1024.0, 1) + " KB"
  Else : ProcedureReturn Str(bytes) + " B" : EndIf
EndProcedure

Procedure ForceSelectItem(gadget, index)
  FluentTableSetSelected(gadget, index)
EndProcedure

Procedure IsVideoMergeSupported(fileName.s)
  Protected ext.s = LCase(GetExtensionPart(fileName))
  If ext = "mp4" Or ext = "m4v" Or ext = "mov" Or ext = "mkv"
    ProcedureReturn #True
  EndIf
  ProcedureReturn #False
EndProcedure

; =====================================================================
; LEVEL 1: Sort functions
; =====================================================================
Procedure SortFilesNatural()
  If gFileCount < 2 : ProcedureReturn : EndIf
  Protected i, j, tmp.s
  Protected aHas, bHas, doSwap, cmp
  Protected nameA.s, nameB.s
  For i = 0 To gFileCount - 2
    For j = 0 To gFileCount - 2 - i
      nameA = GetFilePart(gFiles(j))
      nameB = GetFilePart(gFiles(j + 1))
      aHas = HasNumber(nameA)
      bHas = HasNumber(nameB)
      doSwap = #False
      If aHas And bHas
        cmp = NaturalCompare(nameA, nameB)
        If cmp > 0 : doSwap = #True : EndIf
      ElseIf aHas = #False And bHas
        doSwap = #True
      ElseIf aHas = #False And bHas = #False
        cmp = NaturalCompare(nameA, nameB)
        If cmp > 0 : doSwap = #True : EndIf
      EndIf
      If doSwap
        tmp = gFiles(j) : gFiles(j) = gFiles(j + 1) : gFiles(j + 1) = tmp
      EndIf
    Next
  Next
EndProcedure

Procedure SortFilesAZ()
  If gFileCount < 2 : ProcedureReturn : EndIf
  Protected i, j, tmp.s, cmp
  For i = 0 To gFileCount - 2
    For j = 0 To gFileCount - 2 - i
      cmp = NaturalCompare(GetFilePart(gFiles(j)), GetFilePart(gFiles(j + 1)))
      If cmp > 0
        tmp = gFiles(j) : gFiles(j) = gFiles(j + 1) : gFiles(j + 1) = tmp
      EndIf
    Next
  Next
EndProcedure

Procedure ReverseFiles()
  If gFileCount < 2 : ProcedureReturn : EndIf
  Protected i, half = gFileCount / 2
  Protected tmp.s
  For i = 0 To half - 1
    tmp = gFiles(i)
    gFiles(i) = gFiles(gFileCount - 1 - i)
    gFiles(gFileCount - 1 - i) = tmp
  Next
EndProcedure

; =====================================================================
; LEVEL 2: UI helpers
; =====================================================================
Procedure UpdateSortButton()
  If gSortAscending
    gFluentBtns(Str(#BTN_SORT_AZ))\text = "Sort A-Z"
  Else
    gFluentBtns(Str(#BTN_SORT_AZ))\text = "Sort Z-A"
  EndIf
  DrawFluentButton(#BTN_SORT_AZ)
EndProcedure

Procedure ResetSortButton()
  gSortAscending = #True
  If FindMapElement(gFluentBtns(), Str(#BTN_SORT_AZ))
    gFluentBtns()\text = "Sort A-Z"
    DrawFluentButton(#BTN_SORT_AZ)
  EndIf
EndProcedure

Procedure UpdateMVSummary()
  Protected i, totalBytes.q = 0, fSize.q
  For i = 0 To gFileCount - 1
    fSize = FileSize(gFiles(i))
    If fSize > 0 : totalBytes + fSize : EndIf
  Next
  If gFileCount = 0
    SetGadgetText(#TXT_MV_SUMMARY, "0 files")
  Else
    SetGadgetText(#TXT_MV_SUMMARY, Str(gFileCount) + " file(s) (" + FileSizeStr(totalBytes) + ")")
  EndIf
EndProcedure

Procedure RebuildList()
  Protected i, fSize.q
  FluentTableClear(#LIST_VIDEOS)
  For i = 0 To gFileCount - 1
    fSize = FileSize(gFiles(i))
    FluentTableAddRow(#LIST_VIDEOS, Str(i + 1), GetFilePart(gFiles(i)), FileSizeStr(fSize))
  Next
  DrawFluentTable(#LIST_VIDEOS)
  UpdateMVSummary()
EndProcedure

Procedure SwapListItems(idxA, idxB)
  If idxA < 0 Or idxA >= gFileCount : ProcedureReturn : EndIf
  If idxB < 0 Or idxB >= gFileCount : ProcedureReturn : EndIf
  Protected fSizeA.q = FileSize(gFiles(idxA))
  Protected fSizeB.q = FileSize(gFiles(idxB))
  FluentTableSetCell(#LIST_VIDEOS, idxA, 1, GetFilePart(gFiles(idxA)))
  FluentTableSetCell(#LIST_VIDEOS, idxA, 2, FileSizeStr(fSizeA))
  FluentTableSetCell(#LIST_VIDEOS, idxB, 1, GetFilePart(gFiles(idxB)))
  FluentTableSetCell(#LIST_VIDEOS, idxB, 2, FileSizeStr(fSizeB))
EndProcedure

; =====================================================================
; LEVEL 3: Actions
; =====================================================================
Procedure ScanFolder(folder.s)
  Protected dir, count, idx, i
  Protected unnumberedCount = 0, warnMsg.s
  Protected fileName.s, lowerName.s
  
  If Right(folder, 1) <> "\" And Right(folder, 1) <> "/"
    folder + "\"
  EndIf
  SetGadgetState(#COMBO_MV_MODE, 1)
  gSourceFolder = folder
  SetGadgetText(#STR_FOLDER, gSourceFolder)
  
  gFileCount = 0 : ReDim gFiles(0) : FluentTableClear(#LIST_VIDEOS)
  SetGadgetColor(#TXT_STATUS_MERGE, #PB_Gadget_FrontColor, gColTextMuted)
  SetFluentState(#PROG_MERGE, 0) : SetFluentButtonDisabled(#BTN_MERGE, #True)
  HideGadget(#BTN_OPEN_FOLDER_MERGE, #True) : gLastSavePathMerge = ""
  ResetSortButton()
  UpdateMVSummary()
  
  count = 0
  dir = ExamineDirectory(#PB_Any, folder, "*.mp4")
  If dir
    While NextDirectoryEntry(dir)
      If DirectoryEntryType(dir) = #PB_DirectoryEntry_File
        lowerName = LCase(DirectoryEntryName(dir))
        If lowerName <> "merged_video.mp4" And Right(lowerName, 12) <> "_reduced.mp4"
          count + 1
        EndIf
      EndIf
    Wend
    FinishDirectory(dir)
  Else : SetGadgetText(#TXT_STATUS_MERGE, "Cannot open folder.") : ProcedureReturn : EndIf
  If count = 0 : SetGadgetText(#TXT_STATUS_MERGE, "No MP4 files found.") : ProcedureReturn : EndIf
  
  ReDim gFiles(count - 1) : gFileCount = count : idx = 0
  dir = ExamineDirectory(#PB_Any, folder, "*.mp4")
  If dir
    While NextDirectoryEntry(dir)
      If DirectoryEntryType(dir) = #PB_DirectoryEntry_File
        fileName = DirectoryEntryName(dir)
        lowerName = LCase(fileName)
        If lowerName <> "merged_video.mp4" And Right(lowerName, 12) <> "_reduced.mp4"
          gFiles(idx) = folder + fileName : idx + 1
        EndIf
      EndIf
    Wend
    FinishDirectory(dir)
  EndIf
  
  SortFilesNatural()
  RebuildList()
  
  For i = 0 To gFileCount - 1
    If HasNumber(GetFilePart(gFiles(i))) = #False : unnumberedCount + 1 : EndIf
  Next
  
  SetFluentButtonDisabled(#BTN_MERGE, #False)
  
  If unnumberedCount > 0
    warnMsg = "Found " + Str(gFileCount) + " file(s). "
    warnMsg + Str(unnumberedCount) + " file(s) have no number and were placed at the end."
    SetGadgetColor(#TXT_STATUS_MERGE, #PB_Gadget_FrontColor, RGB(180, 120, 0))
    SetGadgetText(#TXT_STATUS_MERGE, warnMsg)
  Else
    SetGadgetText(#TXT_STATUS_MERGE, "Found " + Str(gFileCount) + " file(s). Check order, then Start Merge.")
  EndIf
EndProcedure

Procedure LoadMVSingleFile(path.s)
  SetGadgetState(#COMBO_MV_MODE, 0)
  gFileCount = 1
  ReDim gFiles(0)
  gFiles(0) = path
  gSourceFolder = GetPathPart(path)
  SetGadgetText(#STR_FOLDER, path)
  SetGadgetColor(#TXT_STATUS_MERGE, #PB_Gadget_FrontColor, gColTextMuted)
  SetFluentState(#PROG_MERGE, 0)
  HideGadget(#BTN_OPEN_FOLDER_MERGE, #True)
  gLastSavePathMerge = ""
  ResetSortButton()
  RebuildList()
  SetFluentButtonDisabled(#BTN_MERGE, #False)
  SetGadgetText(#TXT_STATUS_MERGE, "Loaded 1 video file. Click Start Merge.")
EndProcedure

Procedure OnMVModeChange()
  SetGadgetText(#STR_FOLDER, "")
  SetGadgetColor(#TXT_STATUS_MERGE, #PB_Gadget_FrontColor, gColTextMuted)
  SetGadgetText(#TXT_STATUS_MERGE, "Ready. Select input and click Start Merge.")
  SetFluentState(#PROG_MERGE, 0)
  SetFluentButtonDisabled(#BTN_MERGE, #True)
  HideGadget(#BTN_OPEN_FOLDER_MERGE, #True)
  FluentTableClear(#LIST_VIDEOS)
  ResetSortButton()
  gFileCount = 0 : gSourceFolder = "" : gLastSavePathMerge = ""
  ReDim gFiles(0)
  UpdateMVSummary()
EndProcedure

Procedure LoadMVInput()
  Protected mode = GetGadgetState(#COMBO_MV_MODE)
  Protected path.s, count = 0
  Protected NewList selectedFiles.s()
  Protected filter.s = "Video Files (*.mp4;*.m4v;*.mov;*.mkv)|*.mp4;*.m4v;*.mov;*.mkv|All (*.*)|*.*"
  
  If mode = 0
    path = OpenFileRequester("Select Video File", "", filter, 0)
    If path = "" : ProcedureReturn : EndIf
    If IsVideoMergeSupported(path)
      LoadMVSingleFile(path)
    Else
      MessageRequester("Alzara Vision", "Unsupported video format: " + GetFilePart(path))
    EndIf
  ElseIf mode = 1
    path = PathRequester("Select folder with MP4 parts", "")
    If path = "" : ProcedureReturn : EndIf
    ScanFolder(path)
  Else
    path = OpenFileRequester("Select Video Files", "", filter, 0, #PB_Requester_MultiSelection)
    While path <> ""
      If IsVideoMergeSupported(path)
        AddElement(selectedFiles())
        selectedFiles() = path
        count + 1
      EndIf
      path = NextSelectedFileName()
    Wend
    If count = 0 : ProcedureReturn : EndIf
    
    ReDim gFiles(count - 1)
    gFileCount = count
    Protected idx = 0
    ForEach selectedFiles()
      gFiles(idx) = selectedFiles()
      idx + 1
    Next
    gSourceFolder = GetPathPart(gFiles(0))
    SetGadgetText(#STR_FOLDER, Str(count) + " file(s) selected")
    SetGadgetColor(#TXT_STATUS_MERGE, #PB_Gadget_FrontColor, gColTextMuted)
    SetFluentState(#PROG_MERGE, 0)
    HideGadget(#BTN_OPEN_FOLDER_MERGE, #True)
    gLastSavePathMerge = ""
    ResetSortButton()
    SortFilesNatural()
    RebuildList()
    SetFluentButtonDisabled(#BTN_MERGE, #False)
    SetGadgetText(#TXT_STATUS_MERGE, "Loaded " + Str(count) + " video file(s). Check order, then Start Merge.")
  EndIf
EndProcedure

Procedure HandleMergeVideoDrop(dropFiles.s)
  Protected totalItems = CountString(dropFiles, #LF$) + 1
  Protected i, item.s
  Protected nonEmptyCount = 0, validCount = 0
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
      ScanFolder(singleItem)
      ProcedureReturn
    ElseIf FileSize(singleItem) >= 0
      If IsVideoMergeSupported(singleItem)
        LoadMVSingleFile(singleItem)
      Else
        MessageRequester("Alzara Vision", "Unsupported video format: " + GetFilePart(singleItem))
      EndIf
      ProcedureReturn
    EndIf
  EndIf
  
  ReDim gFiles(nonEmptyCount - 1)
  gFileCount = 0
  For i = 1 To totalItems
    item = Trim(StringField(dropFiles, i, #LF$), Chr(13))
    If item <> "" And FileSize(item) >= 0 And IsVideoMergeSupported(item)
      gFiles(validCount) = item
      validCount + 1
    EndIf
  Next
  
  If validCount = 0
    ReDim gFiles(0)
    MessageRequester("Alzara Vision", "Please drag and drop a folder or supported video files.")
    ProcedureReturn
  EndIf
  
  gFileCount = validCount
  ReDim gFiles(validCount - 1)
  gSourceFolder = GetPathPart(gFiles(0))
  SetGadgetState(#COMBO_MV_MODE, 2)
  SetGadgetText(#STR_FOLDER, Str(validCount) + " file(s) selected")
  SetGadgetColor(#TXT_STATUS_MERGE, #PB_Gadget_FrontColor, gColTextMuted)
  SetFluentState(#PROG_MERGE, 0)
  HideGadget(#BTN_OPEN_FOLDER_MERGE, #True)
  gLastSavePathMerge = ""
  ResetSortButton()
  SortFilesNatural()
  RebuildList()
  SetFluentButtonDisabled(#BTN_MERGE, #False)
  SetGadgetText(#TXT_STATUS_MERGE, "Loaded " + Str(validCount) + " video file(s). Check order, then Start Merge.")
EndProcedure

Procedure MoveItemUp()
  Protected sel = FluentTableGetSelected(#LIST_VIDEOS)
  If sel <= 0 Or sel >= gFileCount : ProcedureReturn : EndIf
  Protected tmp.s = gFiles(sel)
  gFiles(sel) = gFiles(sel - 1)
  gFiles(sel - 1) = tmp
  SwapListItems(sel - 1, sel)
  FluentTableSetSelected(#LIST_VIDEOS, sel - 1)
  ResetSortButton()
EndProcedure

Procedure MoveItemDown()
  Protected sel = FluentTableGetSelected(#LIST_VIDEOS)
  If sel < 0 Or sel >= gFileCount - 1 : ProcedureReturn : EndIf
  Protected tmp.s = gFiles(sel)
  gFiles(sel) = gFiles(sel + 1)
  gFiles(sel + 1) = tmp
  SwapListItems(sel, sel + 1)
  FluentTableSetSelected(#LIST_VIDEOS, sel + 1)
  ResetSortButton()
EndProcedure

Procedure RemoveSelectedItem()
  Protected sel = FluentTableGetSelected(#LIST_VIDEOS)
  If sel < 0 Or sel >= gFileCount : ProcedureReturn : EndIf
  Protected nextName.s = ""
  If sel < gFileCount - 1
    nextName = gFiles(sel + 1)
  ElseIf sel > 0
    nextName = gFiles(sel - 1)
  EndIf
  Protected i
  For i = sel To gFileCount - 2
    gFiles(i) = gFiles(i + 1)
  Next
  gFileCount - 1
  If gFileCount > 0 : ReDim gFiles(gFileCount - 1) : Else : ReDim gFiles(0) : EndIf
  RebuildList()
  If nextName <> "" And gFileCount > 0
    For i = 0 To gFileCount - 1
      If gFiles(i) = nextName
        FluentTableSetSelected(#LIST_VIDEOS, i)
        Break
      EndIf
    Next
  EndIf
  If gFileCount = 0
    SetFluentButtonDisabled(#BTN_MERGE, #True)
    SetGadgetText(#TXT_STATUS_MERGE, "List is empty.")
  Else
    SetGadgetText(#TXT_STATUS_MERGE, Str(gFileCount) + " file(s) in list.")
  EndIf
EndProcedure

Procedure ReloadFolder()
  If gSourceFolder <> "" And GetGadgetState(#COMBO_MV_MODE) = 1
    ScanFolder(gSourceFolder)
  EndIf
EndProcedure

Procedure PlaySelectedVideo()
  Protected sel = FluentTableGetSelected(#LIST_VIDEOS)
  If sel >= 0 And sel < gFileCount
    Protected filePath.s = gFiles(sel)
    If FileSize(filePath) > 0 : RunProgram(filePath, "", "") : EndIf
  EndIf
EndProcedure

Procedure DoSortToggle()
  If gFileCount < 2 : ProcedureReturn : EndIf
  
  If gSortAscending
    SortFilesAZ()
    gSortAscending = #False
    SetGadgetColor(#TXT_STATUS_MERGE, #PB_Gadget_FrontColor, gColTextMuted)
    SetGadgetText(#TXT_STATUS_MERGE, Str(gFileCount) + " file(s). Sorted A " + Chr($2192) + " Z.")
  Else
    ReverseFiles()
    gSortAscending = #True
    SetGadgetColor(#TXT_STATUS_MERGE, #PB_Gadget_FrontColor, gColTextMuted)
    SetGadgetText(#TXT_STATUS_MERGE, Str(gFileCount) + " file(s). Sorted Z " + Chr($2192) + " A.")
  EndIf
  
  RebuildList()
  UpdateSortButton()
EndProcedure

; =====================================================================
; LEVEL 4: DoMerge
; =====================================================================
Procedure DoMerge()
  Protected savePath.s, listFile.s, fid, i, safePath.s
  Protected batFile.s, errFile.s, proc, ev, line.s
  Protected timeUs.d, timeSec.d
  Protected defaultDir.s
  
  If gFileCount = 0
    MessageRequester("Alzara Vision", "Please select a folder or video files first.")
    ProcedureReturn
  EndIf
  
  defaultDir = gSourceFolder
  If defaultDir = "" : defaultDir = GetPathPart(gFiles(0)) : EndIf
  
  SetGadgetColor(#TXT_STATUS_MERGE, #PB_Gadget_FrontColor, gColTextMuted)
  SetFluentState(#PROG_MERGE, 0) : HideGadget(#BTN_OPEN_FOLDER_MERGE, #True)
  gCancelledMerge = #False : gLastSavePathMerge = ""
  listFile = gTempDir + "alzara_concat.txt"
  
  If GetFluentState(#CHK_CUSTOM_SAVE) = #PB_Checkbox_Checked
    savePath = SaveFileRequester("Save Merged Video As...", defaultDir + "Merged_Video.mp4", "MP4 (*.mp4)|*.mp4", 0)
    If savePath = "" : ProcedureReturn : EndIf
  Else : savePath = defaultDir + "Merged_Video.mp4" : EndIf
  
  fid = CreateFile(#PB_Any, listFile)
  If fid = 0 : MessageRequester("Error", "Cannot create temp file.") : ProcedureReturn : EndIf
  For i = 0 To gFileCount - 1
    safePath = ReplaceString(gFiles(i), "\", "/")
    WriteStringN(fid, "file '" + safePath + "'", #PB_UTF8)
  Next : CloseFile(fid)
  
  WriteLog("--- DoMerge ---")
  WriteLog("Concat: " + ReadEntireFile(listFile))
  
  SetFluentButtonDisabled(#BTN_MERGE, #True) : SetFluentButtonDisabled(#BTN_BROWSE, #True) : DisableGadget(#COMBO_MV_MODE, #True)
  DisableGadget(#BTN_MOVE_UP, #True) : DisableGadget(#BTN_MOVE_DOWN, #True)
  DisableGadget(#BTN_REMOVE_ITEM, #True) : DisableGadget(#BTN_RELOAD_LIST, #True)
  DisableGadget(#BTN_SORT_AZ, #True)
  HideGadget(#BTN_CANCEL_MERGE, #False) : SetGadgetText(#TXT_STATUS_MERGE, "Merging...")
  
  batFile = gTempDir + "alzara_merge.bat"
  errFile = gTempDir + "alzara_merge_err.txt"
  If FileSize(errFile) >= 0 : DeleteFile(errFile) : EndIf
  
  Protected ffArgs.s = "-y -f concat -safe 0 -i " + Chr(34) + listFile + Chr(34) + " -c copy -progress pipe:1 " + Chr(34) + savePath + Chr(34)
  Protected batCmd.s = Chr(34) + gFFmpegPath + Chr(34) + " " + ffArgs + " 2>" + Chr(34) + errFile + Chr(34)
  WriteLog("Cmd: " + batCmd)
  
  If WriteBatFile(batFile, batCmd) = ""
    MessageRequester("Error", "Cannot create bat file.")
    Goto mergeUnlock
  EndIf
  
  Protected cmdArgs.s = "/c " + Chr(34) + batFile + Chr(34)
  Protected workDir.s = gTempDir
  proc = RunProgram("cmd.exe", cmdArgs, workDir, #PB_Program_Open | #PB_Program_Read | #PB_Program_Hide)
  If proc = 0
    MessageRequester("Error", "Cannot run ffmpeg!")
    Goto mergeUnlock
  EndIf
  
  While ProgramRunning(proc)
    While AvailableProgramOutput(proc)
      line = ReadProgramString(proc)
      If Left(line, 12) = "out_time_ms="
        timeUs = ValD(Mid(line, 13)) : timeSec = timeUs / 1000000.0
        SetGadgetText(#TXT_STATUS_MERGE, "Merging... " + Str(Int(timeSec / 60)) + "m " + Str(Int(timeSec) % 60) + "s")
      EndIf
    Wend
    Repeat : ev = WindowEvent()
      If ev = #PB_Event_Gadget And EventGadget() = #BTN_CANCEL_MERGE : gCancelledMerge = #True : KillFFmpeg() : KillProgram(proc) : EndIf
      If ev = #PB_Event_CloseWindow : KillFFmpeg() : KillProgram(proc) : CloseProgram(proc) : End : EndIf
    Until ev = 0
    If gCancelledMerge : Break : EndIf : Delay(50)
  Wend
  While AvailableProgramOutput(proc) : ReadProgramString(proc) : Wend : CloseProgram(proc)
  
  Protected errContent.s = ReadEntireFile(errFile)
  If Len(errContent) > 0 : WriteLog("stderr: " + Left(errContent, 2000)) : EndIf
  
  If gCancelledMerge
    SetGadgetColor(#TXT_STATUS_MERGE, #PB_Gadget_FrontColor, RGB(200, 0, 0))
    SetGadgetText(#TXT_STATUS_MERGE, "Operation Cancelled!") : Delay(500)
    If FileSize(savePath) >= 0 : DeleteFile(savePath) : EndIf
  ElseIf FileSize(savePath) <= 0
    SetGadgetColor(#TXT_STATUS_MERGE, #PB_Gadget_FrontColor, RGB(200, 0, 0))
    SetGadgetText(#TXT_STATUS_MERGE, "Error! Check log for details.")
    WriteLog("MERGE FAILED. stderr: " + errContent)
  Else
    gLastSavePathMerge = savePath : SetFluentState(#PROG_MERGE, 100)
    SetGadgetColor(#TXT_STATUS_MERGE, #PB_Gadget_FrontColor, RGB(0, 160, 0))
    SetGadgetText(#TXT_STATUS_MERGE, "By the Great Alzara!")
    HideGadget(#BTN_OPEN_FOLDER_MERGE, #False)
    MessageRequester(#APP_TITLE, "Merge completed!" + #CRLF$ + "Saved: " + savePath)
  EndIf
  
  mergeUnlock:
  SetFluentButtonDisabled(#BTN_MERGE, #False) : SetFluentButtonDisabled(#BTN_BROWSE, #False) : DisableGadget(#COMBO_MV_MODE, #False)
  DisableGadget(#BTN_MOVE_UP, #False) : DisableGadget(#BTN_MOVE_DOWN, #False)
  DisableGadget(#BTN_REMOVE_ITEM, #False) : DisableGadget(#BTN_RELOAD_LIST, #False)
  DisableGadget(#BTN_SORT_AZ, #False)
  HideGadget(#BTN_CANCEL_MERGE, #True)
  DeleteFile(listFile) : DeleteFile(batFile) : DeleteFile(errFile)
EndProcedure
