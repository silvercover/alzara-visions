; ======================================================================
; Module : MergeAudio.pb
; Version: 1.0
; Purpose: Merge multiple audio files from a folder or selection
; Backend: ffmpeg.exe
; ======================================================================

Global Dim gMAFiles.s(0)
Global gMAFileCount = 0
Global gMASourceFolder.s = ""
Global gMALastSavePath.s = ""
Global gMACancelled = #False
Global gMASortAscending = #True

; =====================================================================
; Supported audio extensions
; =====================================================================
Procedure IsAudioMergeSupported(fileName.s)
  Protected ext.s = LCase(GetExtensionPart(fileName))
  If ext = "mp3" Or ext = "wav" Or ext = "m4a" Or ext = "ogg" Or ext = "flac" Or ext = "aac" Or ext = "wma" Or ext = "opus" Or ext = "ac3" Or ext = "aiff" Or ext = "mka"
    ProcedureReturn #True
  EndIf
  ProcedureReturn #False
EndProcedure

; =====================================================================
; Sort functions (reuse NaturalCompare, HasNumber from MergeVideo.pb)
; =====================================================================
Procedure SortAudioFilesNatural()
  If gMAFileCount < 2 : ProcedureReturn : EndIf
  Protected i, j, tmp.s
  Protected aHas, bHas, doSwap, cmp
  Protected nameA.s, nameB.s
  For i = 0 To gMAFileCount - 2
    For j = 0 To gMAFileCount - 2 - i
      nameA = GetFilePart(gMAFiles(j))
      nameB = GetFilePart(gMAFiles(j + 1))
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
        tmp = gMAFiles(j) : gMAFiles(j) = gMAFiles(j + 1) : gMAFiles(j + 1) = tmp
      EndIf
    Next
  Next
EndProcedure

Procedure SortAudioFilesAZ()
  If gMAFileCount < 2 : ProcedureReturn : EndIf
  Protected i, j, tmp.s, cmp
  For i = 0 To gMAFileCount - 2
    For j = 0 To gMAFileCount - 2 - i
      cmp = NaturalCompare(GetFilePart(gMAFiles(j)), GetFilePart(gMAFiles(j + 1)))
      If cmp > 0
        tmp = gMAFiles(j) : gMAFiles(j) = gMAFiles(j + 1) : gMAFiles(j + 1) = tmp
      EndIf
    Next
  Next
EndProcedure

Procedure ReverseAudioFiles()
  If gMAFileCount < 2 : ProcedureReturn : EndIf
  Protected i, half = gMAFileCount / 2
  Protected tmp.s
  For i = 0 To half - 1
    tmp = gMAFiles(i)
    gMAFiles(i) = gMAFiles(gMAFileCount - 1 - i)
    gMAFiles(gMAFileCount - 1 - i) = tmp
  Next
EndProcedure

; =====================================================================
; UI helpers
; =====================================================================
Procedure ApplyAudioAlternateColors()
  Protected i
  For i = 0 To CountGadgetItems(#LIST_MA_FILES) - 1
    If i % 2 = 0
      SetGadgetItemColor(#LIST_MA_FILES, i, #PB_Gadget_BackColor, RGB(255, 255, 255))
    Else
      SetGadgetItemColor(#LIST_MA_FILES, i, #PB_Gadget_BackColor, RGB(240, 240, 240))
    EndIf
  Next
EndProcedure

Procedure UpdateAudioSortButton()
  If gMASortAscending
    SetGadgetText(#BTN_MA_SORT_AZ, "A" + Chr($2193))
    SetGadgetColor(#BTN_MA_SORT_AZ, #PB_Gadget_BackColor, RGB(200, 230, 255))
  Else
    SetGadgetText(#BTN_MA_SORT_AZ, "Z" + Chr($2193))
    SetGadgetColor(#BTN_MA_SORT_AZ, #PB_Gadget_BackColor, RGB(255, 220, 200))
  EndIf
EndProcedure

Procedure ResetAudioSortButton()
  gMASortAscending = #True
  SetGadgetText(#BTN_MA_SORT_AZ, "A" + Chr($2193))
  SetGadgetColor(#BTN_MA_SORT_AZ, #PB_Gadget_BackColor, RGB(240, 240, 240))
EndProcedure

Procedure RebuildAudioList()
  Protected i
  Protected fSize.q
  ClearGadgetItems(#LIST_MA_FILES)
  For i = 0 To gMAFileCount - 1
    fSize = FileSize(gMAFiles(i))
    AddGadgetItem(#LIST_MA_FILES, -1, Str(i + 1) + Chr(10) + GetFilePart(gMAFiles(i)) + Chr(10) + FileSizeStr(fSize))
  Next
  ApplyAudioAlternateColors()
EndProcedure

Procedure SwapAudioListItems(idxA, idxB)
  If idxA < 0 Or idxA >= gMAFileCount : ProcedureReturn : EndIf
  If idxB < 0 Or idxB >= gMAFileCount : ProcedureReturn : EndIf
  Protected fSizeA.q = FileSize(gMAFiles(idxA))
  Protected fSizeB.q = FileSize(gMAFiles(idxB))
  SetGadgetItemText(#LIST_MA_FILES, idxA, Str(idxA + 1), 0)
  SetGadgetItemText(#LIST_MA_FILES, idxA, GetFilePart(gMAFiles(idxA)), 1)
  SetGadgetItemText(#LIST_MA_FILES, idxA, FileSizeStr(fSizeA), 2)
  SetGadgetItemText(#LIST_MA_FILES, idxB, Str(idxB + 1), 0)
  SetGadgetItemText(#LIST_MA_FILES, idxB, GetFilePart(gMAFiles(idxB)), 1)
  SetGadgetItemText(#LIST_MA_FILES, idxB, FileSizeStr(fSizeB), 2)
  If idxA % 2 = 0
    SetGadgetItemColor(#LIST_MA_FILES, idxA, #PB_Gadget_BackColor, RGB(255, 255, 255))
  Else
    SetGadgetItemColor(#LIST_MA_FILES, idxA, #PB_Gadget_BackColor, RGB(240, 240, 240))
  EndIf
  If idxB % 2 = 0
    SetGadgetItemColor(#LIST_MA_FILES, idxB, #PB_Gadget_BackColor, RGB(255, 255, 255))
  Else
    SetGadgetItemColor(#LIST_MA_FILES, idxB, #PB_Gadget_BackColor, RGB(240, 240, 240))
  EndIf
EndProcedure

; =====================================================================
; Actions: Scan folder, Load dropped files, Move, Remove, Reload, Sort
; =====================================================================
Procedure ScanAudioFolder(folder.s)
  Protected dir, count, idx, i
  Protected unnumberedCount = 0, warnMsg.s
  Protected fileName.s, lowerName.s
  
  If Right(folder, 1) <> "\" And Right(folder, 1) <> "/"
    folder + "\"
  EndIf
  SetGadgetState(#COMBO_MA_MODE, 1)
  gMASourceFolder = folder
  SetGadgetText(#STR_MA_FOLDER, gMASourceFolder)
  
  gMAFileCount = 0 : ReDim gMAFiles(0) : ClearGadgetItems(#LIST_MA_FILES)
  SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, RGB(0, 0, 0))
  SetGadgetState(#PROG_MA, 0) : DisableGadget(#BTN_MA_MERGE, #True)
  HideGadget(#BTN_OPEN_FOLDER_MA, #True) : gMALastSavePath = ""
  ResetAudioSortButton()
  
  count = 0
  dir = ExamineDirectory(#PB_Any, folder, "*.*")
  If dir
    While NextDirectoryEntry(dir)
      If DirectoryEntryType(dir) = #PB_DirectoryEntry_File
        fileName = DirectoryEntryName(dir)
        lowerName = LCase(fileName)
        If IsAudioMergeSupported(fileName) And Left(lowerName, 13) <> "merged_audio."
          count + 1
        EndIf
      EndIf
    Wend
    FinishDirectory(dir)
  Else
    SetGadgetText(#TXT_STATUS_MA, "Cannot open folder.")
    ProcedureReturn
  EndIf
  
  If count = 0
    SetGadgetText(#TXT_STATUS_MA, "No supported audio files found.")
    ProcedureReturn
  EndIf
  
  ReDim gMAFiles(count - 1) : gMAFileCount = count : idx = 0
  dir = ExamineDirectory(#PB_Any, folder, "*.*")
  If dir
    While NextDirectoryEntry(dir)
      If DirectoryEntryType(dir) = #PB_DirectoryEntry_File
        fileName = DirectoryEntryName(dir)
        lowerName = LCase(fileName)
        If IsAudioMergeSupported(fileName) And Left(lowerName, 13) <> "merged_audio."
          gMAFiles(idx) = folder + fileName
          idx + 1
        EndIf
      EndIf
    Wend
    FinishDirectory(dir)
  EndIf
  
  SortAudioFilesNatural()
  RebuildAudioList()
  
  For i = 0 To gMAFileCount - 1
    If HasNumber(GetFilePart(gMAFiles(i))) = #False : unnumberedCount + 1 : EndIf
  Next
  
  DisableGadget(#BTN_MA_MERGE, #False)
  
  If unnumberedCount > 0
    warnMsg = "Found " + Str(gMAFileCount) + " file(s). "
    warnMsg + Str(unnumberedCount) + " file(s) have no number and were placed at the end. "
    warnMsg + "Please verify the order."
    SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, RGB(180, 120, 0))
    SetGadgetText(#TXT_STATUS_MA, warnMsg)
  Else
    SetGadgetText(#TXT_STATUS_MA, "Found " + Str(gMAFileCount) + " audio file(s). Check order, then Start Merge.")
  EndIf
EndProcedure

Procedure LoadMASingleFile(path.s)
  SetGadgetState(#COMBO_MA_MODE, 0)
  gMAFileCount = 1
  ReDim gMAFiles(0)
  gMAFiles(0) = path
  gMASourceFolder = GetPathPart(path)
  SetGadgetText(#STR_MA_FOLDER, path)
  SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, RGB(0, 0, 0))
  SetGadgetState(#PROG_MA, 0)
  HideGadget(#BTN_OPEN_FOLDER_MA, #True)
  gMALastSavePath = ""
  ResetAudioSortButton()
  RebuildAudioList()
  DisableGadget(#BTN_MA_MERGE, #False)
  SetGadgetText(#TXT_STATUS_MA, "Loaded 1 audio file. Click Start Merge.")
EndProcedure

Procedure OnMAModeChange()
  SetGadgetText(#STR_MA_FOLDER, "")
  SetGadgetText(#TXT_STATUS_MA, "Ready. Select input and click Start Merge.")
  SetGadgetState(#PROG_MA, 0)
  DisableGadget(#BTN_MA_MERGE, #True)
  HideGadget(#BTN_OPEN_FOLDER_MA, #True)
  ClearGadgetItems(#LIST_MA_FILES)
  ResetAudioSortButton()
  gMAFileCount = 0 : gMASourceFolder = "" : gMALastSavePath = ""
  ReDim gMAFiles(0)
EndProcedure

Procedure LoadMAInput()
  Protected mode = GetGadgetState(#COMBO_MA_MODE)
  Protected path.s, count = 0
  Protected NewList selectedFiles.s()
  Protected filter.s = "Audio Files (*.mp3;*.wav;*.m4a;*.ogg;*.flac;*.aac;*.wma;*.opus)|*.mp3;*.wav;*.m4a;*.ogg;*.flac;*.aac;*.wma;*.opus|All (*.*)|*.*"
  
  If mode = 0
    path = OpenFileRequester("Select Audio File", "", filter, 0)
    If path = "" : ProcedureReturn : EndIf
    If IsAudioMergeSupported(path)
      LoadMASingleFile(path)
    Else
      MessageRequester("Alzara Vision", "Unsupported audio format: " + GetFilePart(path))
    EndIf
  ElseIf mode = 1
    path = PathRequester("Select folder with audio files", "")
    If path = "" : ProcedureReturn : EndIf
    ScanAudioFolder(path)
  Else
    path = OpenFileRequester("Select Audio Files", "", filter, 0, #PB_Requester_MultiSelection)
    While path <> ""
      If IsAudioMergeSupported(path)
        AddElement(selectedFiles())
        selectedFiles() = path
        count + 1
      EndIf
      path = NextSelectedFileName()
    Wend
    If count = 0 : ProcedureReturn : EndIf
    
    ReDim gMAFiles(count - 1)
    gMAFileCount = count
    Protected idx = 0
    ForEach selectedFiles()
      gMAFiles(idx) = selectedFiles()
      idx + 1
    Next
    gMASourceFolder = GetPathPart(gMAFiles(0))
    SetGadgetText(#STR_MA_FOLDER, Str(count) + " file(s) selected")
    SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, RGB(0, 0, 0))
    SetGadgetState(#PROG_MA, 0)
    HideGadget(#BTN_OPEN_FOLDER_MA, #True)
    gMALastSavePath = ""
    ResetAudioSortButton()
    SortAudioFilesNatural()
    RebuildAudioList()
    DisableGadget(#BTN_MA_MERGE, #False)
    SetGadgetText(#TXT_STATUS_MA, "Loaded " + Str(count) + " audio file(s). Check order, then Start Merge.")
  EndIf
EndProcedure

Procedure HandleMergeAudioDrop(dropFiles.s)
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
      ScanAudioFolder(singleItem)
      ProcedureReturn
    ElseIf FileSize(singleItem) >= 0
      If IsAudioMergeSupported(singleItem)
        LoadMASingleFile(singleItem)
      Else
        MessageRequester("Alzara Vision", "Unsupported audio format: " + GetFilePart(singleItem))
      EndIf
      ProcedureReturn
    EndIf
  EndIf
  
  ; Multiple audio files dropped
  ReDim gMAFiles(nonEmptyCount - 1)
  gMAFileCount = 0
  For i = 1 To totalItems
    item = Trim(StringField(dropFiles, i, #LF$), Chr(13))
    If item <> "" And FileSize(item) >= 0 And IsAudioMergeSupported(item)
      gMAFiles(validCount) = item
      validCount + 1
    EndIf
  Next
  
  If validCount = 0
    ReDim gMAFiles(0)
    MessageRequester("Alzara Vision", "Please drag and drop a folder or supported audio files.")
    ProcedureReturn
  EndIf
  
  gMAFileCount = validCount
  ReDim gMAFiles(validCount - 1)
  gMASourceFolder = GetPathPart(gMAFiles(0))
  SetGadgetState(#COMBO_MA_MODE, 2)
  SetGadgetText(#STR_MA_FOLDER, Str(validCount) + " file(s) selected")
  SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, RGB(0, 0, 0))
  SetGadgetState(#PROG_MA, 0)
  HideGadget(#BTN_OPEN_FOLDER_MA, #True)
  gMALastSavePath = ""
  ResetAudioSortButton()
  SortAudioFilesNatural()
  RebuildAudioList()
  DisableGadget(#BTN_MA_MERGE, #False)
  SetGadgetText(#TXT_STATUS_MA, "Loaded " + Str(validCount) + " audio file(s). Check order, then Start Merge.")
EndProcedure

Procedure MoveAudioItemUp()
  Protected sel = GetGadgetState(#LIST_MA_FILES)
  If sel <= 0 Or sel >= gMAFileCount : ProcedureReturn : EndIf
  Protected tmp.s = gMAFiles(sel)
  gMAFiles(sel) = gMAFiles(sel - 1)
  gMAFiles(sel - 1) = tmp
  SwapAudioListItems(sel - 1, sel)
  ForceSelectItem(#LIST_MA_FILES, sel - 1)
  ResetAudioSortButton()
EndProcedure

Procedure MoveAudioItemDown()
  Protected sel = GetGadgetState(#LIST_MA_FILES)
  If sel < 0 Or sel >= gMAFileCount - 1 : ProcedureReturn : EndIf
  Protected tmp.s = gMAFiles(sel)
  gMAFiles(sel) = gMAFiles(sel + 1)
  gMAFiles(sel + 1) = tmp
  SwapAudioListItems(sel, sel + 1)
  ForceSelectItem(#LIST_MA_FILES, sel + 1)
  ResetAudioSortButton()
EndProcedure

Procedure RemoveSelectedAudioItem()
  Protected sel = GetGadgetState(#LIST_MA_FILES)
  If sel < 0 Or sel >= gMAFileCount : ProcedureReturn : EndIf
  Protected nextName.s = ""
  If sel < gMAFileCount - 1
    nextName = gMAFiles(sel + 1)
  ElseIf sel > 0
    nextName = gMAFiles(sel - 1)
  EndIf
  Protected i
  For i = sel To gMAFileCount - 2
    gMAFiles(i) = gMAFiles(i + 1)
  Next
  gMAFileCount - 1
  If gMAFileCount > 0 : ReDim gMAFiles(gMAFileCount - 1) : Else : ReDim gMAFiles(0) : EndIf
  RebuildAudioList()
  If nextName <> "" And gMAFileCount > 0
    For i = 0 To gMAFileCount - 1
      If gMAFiles(i) = nextName
        ForceSelectItem(#LIST_MA_FILES, i)
        Break
      EndIf
    Next
  EndIf
  If gMAFileCount = 0
    DisableGadget(#BTN_MA_MERGE, #True)
    SetGadgetText(#TXT_STATUS_MA, "List is empty.")
  Else
    SetGadgetText(#TXT_STATUS_MA, Str(gMAFileCount) + " file(s) in list.")
  EndIf
EndProcedure

Procedure ReloadAudioFolder()
  If gMASourceFolder <> "" : ScanAudioFolder(gMASourceFolder) : EndIf
EndProcedure

Procedure PlaySelectedAudio()
  Protected sel = GetGadgetState(#LIST_MA_FILES)
  If sel >= 0 And sel < gMAFileCount
    Protected filePath.s = gMAFiles(sel)
    If FileSize(filePath) > 0 : RunProgram(filePath, "", "") : EndIf
  EndIf
EndProcedure

Procedure DoAudioSortToggle()
  If gMAFileCount < 2 : ProcedureReturn : EndIf
  
  If gMASortAscending
    SortAudioFilesAZ()
    gMASortAscending = #False
    SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, RGB(0, 0, 0))
    SetGadgetText(#TXT_STATUS_MA, Str(gMAFileCount) + " file(s). Sorted A " + Chr($2192) + " Z.")
  Else
    ReverseAudioFiles()
    gMASortAscending = #True
    SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, RGB(0, 0, 0))
    SetGadgetText(#TXT_STATUS_MA, Str(gMAFileCount) + " file(s). Sorted Z " + Chr($2192) + " A.")
  EndIf
  
  RebuildAudioList()
  UpdateAudioSortButton()
EndProcedure

; =====================================================================
; DoMergeAudio: Merge audio files using filter_complex concat
; =====================================================================
Procedure DoMergeAudio()
  Protected savePath.s, i, args.s, filterStr.s
  Protected proc, ev, line.s
  Protected timeUs.d, timeSec.d
  Protected defaultDir.s
  
  If gMAFileCount = 0
    MessageRequester("Alzara Vision", "Please select a folder or drop audio files first.")
    ProcedureReturn
  EndIf
  
  Protected fmtIdx = GetGadgetState(#COMBO_MA_FORMAT)
  Protected brIdx  = GetGadgetState(#COMBO_MA_BITRATE)
  Protected ext.s, codec.s
  
  Select fmtIdx
    Case 0 : ext = "mp3"  : codec = "libmp3lame"
    Case 1 : ext = "ogg"  : codec = "libvorbis"
    Case 2 : ext = "m4a"  : codec = "aac"
    Case 3 : ext = "wav"  : codec = "pcm_s16le"
    Case 4 : ext = "flac" : codec = "flac"
    Case 5 : ext = "opus" : codec = "libopus"
    Case 6 : ext = "aac"  : codec = "aac"
    Case 7 : ext = "wma"  : codec = "wmav2"
    Default : ext = "mp3" : codec = "libmp3lame"
  EndSelect
  
  defaultDir = gMASourceFolder
  If defaultDir = "" : defaultDir = GetPathPart(gMAFiles(0)) : EndIf
  
  If GetGadgetState(#CHK_CUSTOM_SAVE_MA) = #PB_Checkbox_Checked
    savePath = SaveFileRequester("Save Merged Audio As...", defaultDir + "Merged_Audio." + ext, UCase(ext) + " (*." + ext + ")|*." + ext, 0)
    If savePath = "" : ProcedureReturn : EndIf
  Else
    savePath = defaultDir + "Merged_Audio." + ext
  EndIf
  
  SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, RGB(0, 0, 0))
  SetGadgetState(#PROG_MA, 0) : HideGadget(#BTN_OPEN_FOLDER_MA, #True)
  gMACancelled = #False : gMALastSavePath = ""
  
  ; Build ffmpeg filter_complex concat command
  args = "-y -loglevel quiet"
  filterStr = ""
  For i = 0 To gMAFileCount - 1
    args + " -i " + Chr(34) + gMAFiles(i) + Chr(34)
    filterStr + "[" + Str(i) + ":a]"
  Next
  filterStr + "concat=n=" + Str(gMAFileCount) + ":v=0:a=1[outa]"
  
  args + " -filter_complex " + Chr(34) + filterStr + Chr(34)
  args + " -map " + Chr(34) + "[outa]" + Chr(34)
  args + " -c:a " + codec
  
  If ext <> "wav" And ext <> "flac" And brIdx > 0
    args + " -b:a " + GetGadgetItemText(#COMBO_MA_BITRATE, brIdx)
  EndIf
  
  args + " -progress pipe:1 " + Chr(34) + savePath + Chr(34)
  WriteLog("--- DoMergeAudio ---")
  WriteLog("MergeAudio Args: " + args)
  
  DisableGadget(#BTN_MA_MERGE, #True) : DisableGadget(#BTN_MA_BROWSE, #True)
  DisableGadget(#BTN_MA_MOVE_UP, #True) : DisableGadget(#BTN_MA_MOVE_DOWN, #True)
  DisableGadget(#BTN_MA_REMOVE_ITEM, #True) : DisableGadget(#BTN_MA_RELOAD_LIST, #True)
  DisableGadget(#BTN_MA_SORT_AZ, #True) : DisableGadget(#COMBO_MA_FORMAT, #True)
  DisableGadget(#COMBO_MA_BITRATE, #True) : DisableGadget(#COMBO_MA_MODE, #True)
  HideGadget(#BTN_CANCEL_MA, #False)
  SetGadgetText(#TXT_STATUS_MA, "Merging audio...")
  
  proc = RunProgram(gFFmpegPath, args, "", #PB_Program_Open | #PB_Program_Read | #PB_Program_Hide)
  If proc = 0
    MessageRequester("Error", "Cannot run ffmpeg!")
    Goto mergeAudioUnlock
  EndIf
  
  While ProgramRunning(proc)
    While AvailableProgramOutput(proc)
      line = ReadProgramString(proc)
      If Left(line, 12) = "out_time_ms="
        timeUs = ValD(Mid(line, 13)) : timeSec = timeUs / 1000000.0
        SetGadgetText(#TXT_STATUS_MA, "Merging... " + Str(Int(timeSec / 60)) + "m " + Str(Int(timeSec) % 60) + "s")
      EndIf
    Wend
    Repeat
      ev = WindowEvent()
      If ev = #PB_Event_Gadget And EventGadget() = #BTN_CANCEL_MA
        gMACancelled = #True : KillFFmpeg() : KillProgram(proc)
      EndIf
      If ev = #PB_Event_CloseWindow
        KillFFmpeg() : KillProgram(proc) : CloseProgram(proc) : End
      EndIf
    Until ev = 0
    If gMACancelled : Break : EndIf
    Delay(50)
  Wend
  While AvailableProgramOutput(proc) : ReadProgramString(proc) : Wend
  CloseProgram(proc)
  
  If gMACancelled
    SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, RGB(200, 0, 0))
    SetGadgetText(#TXT_STATUS_MA, "Operation Cancelled!") : Delay(300)
    If FileSize(savePath) >= 0 : DeleteFile(savePath) : EndIf
  ElseIf FileSize(savePath) <= 0
    SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, RGB(200, 0, 0))
    SetGadgetText(#TXT_STATUS_MA, "Error! Check log for details.")
    WriteLog("MERGE AUDIO FAILED.")
  Else
    gMALastSavePath = savePath
    SetGadgetState(#PROG_MA, 100)
    SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, RGB(0, 160, 0))
    SetGadgetText(#TXT_STATUS_MA, "By the Great Alzara!  (" + FileSizeStr(FileSize(savePath)) + ")")
    HideGadget(#BTN_OPEN_FOLDER_MA, #False)
    MessageRequester(#APP_TITLE, "Audio merge completed!" + #CRLF$ + "Saved: " + savePath)
  EndIf
  
  mergeAudioUnlock:
  DisableGadget(#BTN_MA_MERGE, #False) : DisableGadget(#BTN_MA_BROWSE, #False)
  DisableGadget(#BTN_MA_MOVE_UP, #False) : DisableGadget(#BTN_MA_MOVE_DOWN, #False)
  DisableGadget(#BTN_MA_REMOVE_ITEM, #False) : DisableGadget(#BTN_MA_RELOAD_LIST, #False)
  DisableGadget(#BTN_MA_SORT_AZ, #False) : DisableGadget(#COMBO_MA_FORMAT, #False)
  DisableGadget(#COMBO_MA_BITRATE, #False) : DisableGadget(#COMBO_MA_MODE, #False)
  HideGadget(#BTN_CANCEL_MA, #True)
EndProcedure

; IDE Options = PureBasic 6.20 (Windows - x64)
; EnableXP
; DPIAware
