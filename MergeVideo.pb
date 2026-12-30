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

; --- Timeline & Clip Metadata State ---
#MV_WAVE_SAMPLES = 400

Structure MVClipInfo
  durationSec.d
  thumbImg.i
  probed.b
  hasAudio.b
EndStructure

Global NewMap gMVClips.MVClipInfo()
Global gMVViewMode = 0 ; 0 = Both, 1 = Timeline, 2 = List
Global gMVTimelineScrollX.d = 0
Global gMVTimelineMaxScroll.d = 0
Global gMVHoverClip = -1
Global gMVDragIdx = -1
Global gMVDragStartX = 0
Global gMVDragCurrentX = 0
Global gMVDragActive = #False
Global gMVDropSlot = -1
Global gMVScrollDrag = #False
Global gMVScrollDragOffset.d = 0
Global Dim gMVClipX.d(0)
Global Dim gMVClipW.d(0)

; --- Background Audio / Music Lane State (Multi-Clip Sequential) ---
Structure MVAudioClip
  id.i
  path.s
  durationSec.d
  fadeIn.d
  fadeOut.d
  loading.b
  probed.b
  waveCount.i
  wave.f[#MV_WAVE_SAMPLES]
  drawX.d
  drawW.d
  effDur.d
EndStructure

Global Dim gMVAudioClips.MVAudioClip(0)
Global gMVAudioCount = 0
Global gMVAudioNextId = 1
Global gMVAudioSelected = -1
Global gMVAudioHover = -1
Global gMVAudSelAnchor = -1
Global gMVAudSelStart = -1
Global gMVAudSelEnd = -1

Global gMVAudioProc.i = 0
Global gMVAudioProbeClipId.i = 0
Global gMVAudioRawFile.s = ""
Global gMVAudioErrFile.s = ""
Global gMVAudioTimerActive.b = #False
Global gMVAudioSeq.i = 0
Global gMVAudTrackY.d = 0
Global gMVAudTrackH.d = 0
Global gMVAudBoxX.d = 0
Global gMVAudBoxW.d = 0
Global gMVFadeDrag.i = 0       ; 0=none, 1=fade in, 2=fade out
Global gMVFadeDragClip.i = -1
Global gMVFadeHover.i = 0      ; 0=none, 1=fade in, 2=fade out
Global gMVFadeHoverClip.i = -1
Global gMVSelAnchor = -1
Global gMVSelStart = -1
Global gMVSelEnd = -1
Global gMVAudDragIdx = -1
Global gMVAudDragStartX = 0
Global gMVAudDragActive = #False
Global gMVAudDropSlot = -1
Global gMVCursorType = #PB_Cursor_Default
Global gMVGrabCursor.i = 0
Global gMVGrabCursorActive.b = #False

Global gMVUpdatingFadeInput.b = #False

Global gMVProbeProc.i = 0
Global gMVProbePath.s = ""
Global gMVProbeThumbPath.s = ""
Global gMVProbeErrFile.s = ""
Global gMVProbeRetryZero.b = #False
Global gMVProbeTimerActive.b = #False
Global gMVProbeSeq.i = 0

Declare DrawMVTimeline()
Declare QueueMVProbe()
Declare StopMVAudioProbe()
Declare StartMVAudioProbeNext()
Declare UpdateMVAudioControls()
Declare SelectMVAudioTrack()
Declare ClearMVAudioTrack()
Declare ClampMVClipFades(idx)
Declare.d GetMVTotalVideoDuration()
Declare.d GetMVTotalAudioDuration()
Declare.d GetMVAudioClipEffectiveDuration(idx)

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

Procedure.s FormatMVDuration(sec.d)
  If sec <= 0.0 : ProcedureReturn "--:--" : EndIf
  Protected totalSec = Int(Round(sec, #PB_Round_Nearest))
  If totalSec < 1 : totalSec = 1 : EndIf
  Protected hrs = totalSec / 3600
  Protected mins = (totalSec % 3600) / 60
  Protected secs = totalSec % 60
  If hrs > 0
    ProcedureReturn Str(hrs) + ":" + RSet(Str(mins), 2, "0") + ":" + RSet(Str(secs), 2, "0")
  EndIf
  ProcedureReturn RSet(Str(mins), 2, "0") + ":" + RSet(Str(secs), 2, "0")
EndProcedure

Procedure.s MVClipMetaStr(filePath.s)
  Protected fSize.q = FileSize(filePath)
  If FindMapElement(gMVClips(), filePath) And gMVClips()\durationSec > 0.0
    ProcedureReturn FormatMVDuration(gMVClips()\durationSec) + "  •  " + FileSizeStr(fSize)
  EndIf
  ProcedureReturn FileSizeStr(fSize)
EndProcedure

Procedure UpdateMVSummary()
  Protected i, totalBytes.q = 0, fSize.q
  Protected totalDur.d = 0.0, durCount = 0
  For i = 0 To gFileCount - 1
    fSize = FileSize(gFiles(i))
    If fSize > 0 : totalBytes + fSize : EndIf
    If FindMapElement(gMVClips(), gFiles(i)) And gMVClips()\durationSec > 0.0
      totalDur + gMVClips()\durationSec
      durCount + 1
    EndIf
  Next
  If gFileCount = 0
    SetGadgetText(#TXT_MV_SUMMARY, "0 files")
  ElseIf durCount > 0
    SetGadgetText(#TXT_MV_SUMMARY, Str(gFileCount) + " file(s) • " + FormatMVDuration(totalDur) + " (" + FileSizeStr(totalBytes) + ")")
  Else
    SetGadgetText(#TXT_MV_SUMMARY, Str(gFileCount) + " file(s) (" + FileSizeStr(totalBytes) + ")")
  EndIf
EndProcedure

Procedure RebuildList()
  Protected i
  FluentTableClear(#LIST_VIDEOS)
  For i = 0 To gFileCount - 1
    FluentTableAddRow(#LIST_VIDEOS, Str(i + 1), GetFilePart(gFiles(i)), MVClipMetaStr(gFiles(i)))
  Next
  DrawFluentTable(#LIST_VIDEOS)
  UpdateMVSummary()
  DrawMVTimeline()
EndProcedure

Procedure SwapListItems(idxA, idxB)
  If idxA < 0 Or idxA >= gFileCount : ProcedureReturn : EndIf
  If idxB < 0 Or idxB >= gFileCount : ProcedureReturn : EndIf
  FluentTableSetCell(#LIST_VIDEOS, idxA, 1, GetFilePart(gFiles(idxA)))
  FluentTableSetCell(#LIST_VIDEOS, idxA, 2, MVClipMetaStr(gFiles(idxA)))
  FluentTableSetCell(#LIST_VIDEOS, idxB, 1, GetFilePart(gFiles(idxB)))
  FluentTableSetCell(#LIST_VIDEOS, idxB, 2, MVClipMetaStr(gFiles(idxB)))
  DrawMVTimeline()
EndProcedure

; =====================================================================
; LEVEL 2.5: Async Clip Probing (Duration & Thumbnails) + Timeline
; =====================================================================
Procedure.d ParseFFmpegDurationText(errText.s)
  Protected pos = FindString(errText, "Duration: ")
  If pos = 0 : ProcedureReturn 0.0 : EndIf
  Protected sub.s = Mid(errText, pos + 10, 12)
  If FindString(sub, "N/A") : ProcedureReturn 0.0 : EndIf
  Protected h.d = ValD(StringField(sub, 1, ":"))
  Protected m.d = ValD(StringField(sub, 2, ":"))
  Protected s.d = ValD(StringField(sub, 3, ":"))
  ProcedureReturn h * 3600.0 + m * 60.0 + s
EndProcedure

Procedure StopMVProbe()
  If gMVProbeProc
    If ProgramRunning(gMVProbeProc) : KillProgram(gMVProbeProc) : EndIf
    CloseProgram(gMVProbeProc)
    gMVProbeProc = 0
  EndIf
  If gMVProbeThumbPath <> "" And FileSize(gMVProbeThumbPath) >= 0
    DeleteFile(gMVProbeThumbPath)
  EndIf
  If gMVProbeErrFile <> "" And FileSize(gMVProbeErrFile) >= 0
    DeleteFile(gMVProbeErrFile)
  EndIf
  gMVProbePath = ""
  gMVProbeThumbPath = ""
  gMVProbeErrFile = ""
  gMVProbeRetryZero = #False
  If gMVProbeTimerActive
    RemoveWindowTimer(#WIN_MAIN, #TIMER_MV_PROBE)
    gMVProbeTimerActive = #False
  EndIf
EndProcedure

Procedure StartMVProbeCommand(ssVal.s)
  If gMVProbeErrFile <> "" And FileSize(gMVProbeErrFile) >= 0 : DeleteFile(gMVProbeErrFile) : EndIf
  Protected ffCmd.s = Chr(34) + gFFmpegPath + Chr(34) + " -hide_banner -ss " + ssVal + " -i " + Chr(34) + gMVProbePath + Chr(34) + " -frames:v 1 -vf " + Chr(34) + "scale=160:-1" + Chr(34) + " -q:v 4 -y " + Chr(34) + gMVProbeThumbPath + Chr(34) + " 2>" + Chr(34) + gMVProbeErrFile + Chr(34)
  gMVProbeProc = RunProgram("cmd.exe", "/c " + Chr(34) + ffCmd + Chr(34), gTempDir, #PB_Program_Open | #PB_Program_Hide)
EndProcedure

Procedure StartMVProbeNext()
  If gMVProbeProc : ProcedureReturn : EndIf
  If gFFmpegPath = "" Or FileSize(gFFmpegPath) <= 0
    If gMVProbeTimerActive
      RemoveWindowTimer(#WIN_MAIN, #TIMER_MV_PROBE)
      gMVProbeTimerActive = #False
    EndIf
    ProcedureReturn
  EndIf
  
  Protected i, targetPath.s = ""
  For i = 0 To gFileCount - 1
    If FindMapElement(gMVClips(), gFiles(i)) And gMVClips()\probed = #False
      targetPath = gFiles(i)
      Break
    EndIf
  Next
  
  If targetPath = ""
    If gMVProbeTimerActive
      RemoveWindowTimer(#WIN_MAIN, #TIMER_MV_PROBE)
      gMVProbeTimerActive = #False
    EndIf
    ProcedureReturn
  EndIf
  
  gMVProbeSeq + 1
  gMVProbePath = targetPath
  gMVProbeThumbPath = gTempDir + "alzara_mv_thumb_" + Str(gMVProbeSeq) + ".jpg"
  gMVProbeErrFile = gTempDir + "alzara_mv_err_" + Str(gMVProbeSeq) + ".txt"
  gMVProbeRetryZero = #False
  If FileSize(gMVProbeThumbPath) >= 0 : DeleteFile(gMVProbeThumbPath) : EndIf
  
  StartMVProbeCommand("0.5")
  If gMVProbeProc = 0
    gMVClips(targetPath)\probed = #True
    gMVProbePath = ""
    StartMVProbeNext()
  EndIf
EndProcedure

Procedure QueueMVProbe()
  Protected i
  Protected NewMap active.b()
  For i = 0 To gFileCount - 1
    active(gFiles(i)) = #True
    If Not FindMapElement(gMVClips(), gFiles(i))
      gMVClips(gFiles(i))\durationSec = 0.0
      gMVClips(gFiles(i))\thumbImg = 0
      gMVClips(gFiles(i))\probed = #False
      gMVClips(gFiles(i))\hasAudio = #False
    EndIf
  Next
  
  ; Clean up stale cache entries
  ResetMap(gMVClips())
  While NextMapElement(gMVClips())
    Protected k.s = MapKey(gMVClips())
    If Not FindMapElement(active(), k) And k <> gMVProbePath
      If gMVClips()\thumbImg And IsImage(gMVClips()\thumbImg)
        FreeImage(gMVClips()\thumbImg)
      EndIf
      DeleteMapElement(gMVClips())
    EndIf
  Wend
  
  If gFileCount > 0 And Not gMVProbeTimerActive
    AddWindowTimer(#WIN_MAIN, #TIMER_MV_PROBE, 35)
    gMVProbeTimerActive = #True
  EndIf
  StartMVProbeNext()
EndProcedure

Procedure HandleMVProbeTimer()
  If gMVProbeProc = 0
    StartMVProbeNext()
    ProcedureReturn
  EndIf
  
  If ProgramRunning(gMVProbeProc)
    ProcedureReturn
  EndIf
  
  CloseProgram(gMVProbeProc)
  gMVProbeProc = 0
  
  Protected errText.s = ""
  If gMVProbeErrFile <> "" And FileSize(gMVProbeErrFile) >= 0
    errText = ReadEntireFile(gMVProbeErrFile)
    DeleteFile(gMVProbeErrFile)
  EndIf
  Protected dur.d = ParseFFmpegDurationText(errText)
  
  ; Fallback to ss 0 for very short clips (< 0.5s)
  If FileSize(gMVProbeThumbPath) <= 0 And Not gMVProbeRetryZero And dur > 0.0
    gMVProbeRetryZero = #True
    StartMVProbeCommand("0")
    If gMVProbeProc : ProcedureReturn : EndIf
  EndIf
  
  Protected img.i = 0
  If FileSize(gMVProbeThumbPath) > 0
    img = LoadImage(#PB_Any, gMVProbeThumbPath)
    DeleteFile(gMVProbeThumbPath)
  EndIf
  
  If FindMapElement(gMVClips(), gMVProbePath)
    gMVClips()\durationSec = dur
    If gMVClips()\thumbImg And IsImage(gMVClips()\thumbImg) : FreeImage(gMVClips()\thumbImg) : EndIf
    gMVClips()\thumbImg = img
    gMVClips()\probed = #True
    gMVClips()\hasAudio = Bool(FindString(errText, "Audio:") > 0)
  ElseIf img And IsImage(img)
    FreeImage(img)
  EndIf
  
  ; Update matching list rows
  Protected i
  For i = 0 To gFileCount - 1
    If gFiles(i) = gMVProbePath
      FluentTableSetCell(#LIST_VIDEOS, i, 2, MVClipMetaStr(gFiles(i)))
    EndIf
  Next
  UpdateMVSummary()
  DrawMVTimeline()
  
  gMVProbePath = ""
  gMVProbeThumbPath = ""
  gMVProbeErrFile = ""
  StartMVProbeNext()
EndProcedure

Procedure.s TruncateTextToWidth(text.s, maxW)
  If maxW <= 8 : ProcedureReturn "" : EndIf
  If TextWidth(text) <= maxW : ProcedureReturn text : EndIf
  Protected ell.s = "..."
  Protected ellW = TextWidth(ell)
  Protected t.s = text
  While Len(t) > 1 And TextWidth(t) + ellW > maxW
    t = Left(t, Len(t) - 1)
  Wend
  ProcedureReturn t + ell
EndProcedure

; =====================================================================
; LEVEL 2.6: Background Audio / Music Lane (Waveform + Fade In/Out)
; =====================================================================
Procedure.d GetMVTotalVideoDuration()
  Protected i, total.d = 0.0
  For i = 0 To gFileCount - 1
    If FindMapElement(gMVClips(), gFiles(i)) And gMVClips()\durationSec > 0.0
      total + gMVClips()\durationSec
    EndIf
  Next
  ProcedureReturn total
EndProcedure

Procedure.d GetMVTotalAudioDuration()
  Protected i, total.d = 0.0
  For i = 0 To gMVAudioCount - 1
    If gMVAudioClips(i)\durationSec > 0.0
      total + gMVAudioClips(i)\durationSec
    EndIf
  Next
  ProcedureReturn total
EndProcedure

Procedure.d GetMVAudioClipEffectiveDuration(idx)
  If idx < 0 Or idx >= gMVAudioCount : ProcedureReturn 0.0 : EndIf
  Protected dur.d = gMVAudioClips(idx)\durationSec
  If dur <= 0.0 : ProcedureReturn 0.0 : EndIf
  ; Only trim single clip to video duration if total video is shorter; for multiple clips each clip uses its own duration
  If gMVAudioCount = 1
    Protected vidDur.d = GetMVTotalVideoDuration()
    If vidDur > 0.0 And vidDur < dur
      ProcedureReturn vidDur
    EndIf
  EndIf
  ProcedureReturn dur
EndProcedure

Procedure.s MVFadeStr(val.d)
  If val < 0.0 : val = 0.0 : EndIf
  ProcedureReturn StrD(val, 1)
EndProcedure

Procedure.s MVFFmpegNum(val.d)
  If val < 0.0 : val = 0.0 : EndIf
  ProcedureReturn ReplaceString(StrD(val, 3), ",", ".")
EndProcedure

Procedure ClampMVClipFades(idx)
  If idx < 0 Or idx >= gMVAudioCount : ProcedureReturn : EndIf
  Protected eff.d = GetMVAudioClipEffectiveDuration(idx)
  If gMVAudioClips(idx)\fadeIn < 0.0 : gMVAudioClips(idx)\fadeIn = 0.0 : EndIf
  If gMVAudioClips(idx)\fadeOut < 0.0 : gMVAudioClips(idx)\fadeOut = 0.0 : EndIf
  If eff > 0.0
    If gMVAudioClips(idx)\fadeIn > eff : gMVAudioClips(idx)\fadeIn = eff : EndIf
    If gMVAudioClips(idx)\fadeOut > eff : gMVAudioClips(idx)\fadeOut = eff : EndIf
    If gMVAudioClips(idx)\fadeIn + gMVAudioClips(idx)\fadeOut > eff
      Protected remain.d = eff - gMVAudioClips(idx)\fadeIn
      If remain < 0.0 : remain = 0.0 : EndIf
      gMVAudioClips(idx)\fadeOut = remain
    EndIf
  EndIf
EndProcedure

Procedure FindMVAudioClipById(clipId.i)
  Protected i
  For i = 0 To gMVAudioCount - 1
    If gMVAudioClips(i)\id = clipId
      ProcedureReturn i
    EndIf
  Next
  ProcedureReturn -1
EndProcedure

Procedure UpdateMVAudioControls()
  If Not IsGadget(#TXT_MV_AUDIO_NAME) : ProcedureReturn : EndIf
  Protected hasAudio = Bool(gMVAudioCount > 0)
  Protected hasSel = Bool(gMVAudioSelected >= 0 And gMVAudioSelected < gMVAudioCount)
  Protected multiSel = Bool(gMVAudSelStart >= 0 And gMVAudSelEnd > gMVAudSelStart And gMVAudSelStart < gMVAudioCount)
  If multiSel : hasSel = #True : EndIf
  
  HideGadget(#BTN_MV_CLEAR_AUDIO, Bool(Not hasAudio))
  HideGadget(#TXT_MV_AUDIO_NAME, Bool(Not hasAudio))
  HideGadget(#TXT_MV_FADEIN_LBL, Bool(Not hasAudio))
  HideFluentInput(#STR_MV_FADEIN, Bool(Not hasAudio))
  HideGadget(#TXT_MV_FADEOUT_LBL, Bool(Not hasAudio))
  HideFluentInput(#STR_MV_FADEOUT, Bool(Not hasAudio))
  HideGadget(#TXT_MV_FADE_UNIT, Bool(Not hasAudio))
  
  SetFluentButtonDisabled(#BTN_MV_CLEAR_AUDIO, Bool(Not hasSel))
  DisableGadget(#STR_MV_FADEIN, Bool(Not hasSel Or multiSel))
  DisableGadget(#STR_MV_FADEOUT, Bool(Not hasSel Or multiSel))
  
  If gMVAudioCount = 0
    SetGadgetText(#TXT_MV_AUDIO_NAME, "No audio track")
    gMVUpdatingFadeInput = #True
    SetGadgetText(#STR_MV_FADEIN, "0.0")
    SetGadgetText(#STR_MV_FADEOUT, "0.0")
    gMVUpdatingFadeInput = #False
  ElseIf multiSel
    Protected mEnd = gMVAudSelEnd
    If mEnd >= gMVAudioCount : mEnd = gMVAudioCount - 1 : EndIf
    SetGadgetText(#TXT_MV_AUDIO_NAME, Str(mEnd - gMVAudSelStart + 1) + " audio clips selected (#" + Str(gMVAudSelStart + 1) + "-#" + Str(mEnd + 1) + ")")
    gMVUpdatingFadeInput = #True
    SetGadgetText(#STR_MV_FADEIN, "0.0")
    SetGadgetText(#STR_MV_FADEOUT, "0.0")
    gMVUpdatingFadeInput = #False
  ElseIf Not hasSel
    SetGadgetText(#TXT_MV_AUDIO_NAME, Str(gMVAudioCount) + " audio clip(s) — click to select")
    gMVUpdatingFadeInput = #True
    SetGadgetText(#STR_MV_FADEIN, "0.0")
    SetGadgetText(#STR_MV_FADEOUT, "0.0")
    gMVUpdatingFadeInput = #False
  Else
    Protected sel = gMVAudioSelected
    Protected lbl.s = ""
    If gMVAudioCount > 1 : lbl = "#" + Str(sel + 1) + " " : EndIf
    lbl + GetFilePart(gMVAudioClips(sel)\path)
    If gMVAudioClips(sel)\loading
      lbl + " (loading...)"
    ElseIf gMVAudioClips(sel)\durationSec > 0.0
      lbl + " • " + FormatMVDuration(gMVAudioClips(sel)\durationSec)
    EndIf
    If Len(lbl) > 30 : lbl = Left(lbl, 27) + "..." : EndIf
    SetGadgetText(#TXT_MV_AUDIO_NAME, lbl)
    gMVUpdatingFadeInput = #True
    SetGadgetText(#STR_MV_FADEIN, MVFadeStr(gMVAudioClips(sel)\fadeIn))
    SetGadgetText(#STR_MV_FADEOUT, MVFadeStr(gMVAudioClips(sel)\fadeOut))
    gMVUpdatingFadeInput = #False
  EndIf
EndProcedure

Procedure StopMVAudioProbe()
  If gMVAudioProc
    If ProgramRunning(gMVAudioProc) : KillProgram(gMVAudioProc) : EndIf
    CloseProgram(gMVAudioProc)
    gMVAudioProc = 0
  EndIf
  If gMVAudioRawFile <> "" And FileSize(gMVAudioRawFile) >= 0
    DeleteFile(gMVAudioRawFile)
  EndIf
  If gMVAudioErrFile <> "" And FileSize(gMVAudioErrFile) >= 0
    DeleteFile(gMVAudioErrFile)
  EndIf
  gMVAudioRawFile = ""
  gMVAudioErrFile = ""
  gMVAudioProbeClipId = 0
  If gMVAudioTimerActive
    RemoveWindowTimer(#WIN_MAIN, #TIMER_MV_AUDIO)
    gMVAudioTimerActive = #False
  EndIf
EndProcedure

Procedure StartMVAudioProbeNext()
  If gMVAudioProc : ProcedureReturn : EndIf
  If gFFmpegPath = "" Or FileSize(gFFmpegPath) <= 0
    If gMVAudioTimerActive
      RemoveWindowTimer(#WIN_MAIN, #TIMER_MV_AUDIO)
      gMVAudioTimerActive = #False
    EndIf
    ProcedureReturn
  EndIf
  
  Protected i, targetIdx = -1
  For i = 0 To gMVAudioCount - 1
    If Not gMVAudioClips(i)\probed
      targetIdx = i
      Break
    EndIf
  Next
  
  If targetIdx = -1
    If gMVAudioTimerActive
      RemoveWindowTimer(#WIN_MAIN, #TIMER_MV_AUDIO)
      gMVAudioTimerActive = #False
    EndIf
    ProcedureReturn
  EndIf
  
  gMVAudioSeq + 1
  gMVAudioProbeClipId = gMVAudioClips(targetIdx)\id
  gMVAudioRawFile = gTempDir + "alzara_mv_aud_" + Str(gMVAudioSeq) + ".pcm"
  gMVAudioErrFile = gTempDir + "alzara_mv_aud_err_" + Str(gMVAudioSeq) + ".txt"
  If FileSize(gMVAudioRawFile) >= 0 : DeleteFile(gMVAudioRawFile) : EndIf
  If FileSize(gMVAudioErrFile) >= 0 : DeleteFile(gMVAudioErrFile) : EndIf
  
  gMVAudioClips(targetIdx)\loading = #True
  gMVAudioClips(targetIdx)\waveCount = 0
  gMVAudioClips(targetIdx)\durationSec = 0.0
  UpdateMVAudioControls()
  DrawMVTimeline()
  
  Protected audioPath.s = gMVAudioClips(targetIdx)\path
  Protected ffCmd.s = Chr(34) + gFFmpegPath + Chr(34) + " -hide_banner -y -i " + Chr(34) + audioPath + Chr(34) + " -vn -ac 1 -ar 1000 -f s16le " + Chr(34) + gMVAudioRawFile + Chr(34) + " 2>" + Chr(34) + gMVAudioErrFile + Chr(34)
  gMVAudioProc = RunProgram("cmd.exe", "/c " + Chr(34) + ffCmd + Chr(34), gTempDir, #PB_Program_Open | #PB_Program_Hide)
  If gMVAudioProc
    If Not gMVAudioTimerActive
      AddWindowTimer(#WIN_MAIN, #TIMER_MV_AUDIO, 40)
      gMVAudioTimerActive = #True
    EndIf
  Else
    gMVAudioClips(targetIdx)\loading = #False
    gMVAudioClips(targetIdx)\probed = #True
    gMVAudioProbeClipId = 0
    StartMVAudioProbeNext()
  EndIf
EndProcedure

Procedure HandleMVAudioProbeTimer()
  If gMVAudioProc = 0
    StartMVAudioProbeNext()
    ProcedureReturn
  EndIf
  
  If ProgramRunning(gMVAudioProc)
    ProcedureReturn
  EndIf
  
  CloseProgram(gMVAudioProc)
  gMVAudioProc = 0
  
  Protected errText.s = ""
  If gMVAudioErrFile <> "" And FileSize(gMVAudioErrFile) >= 0
    errText = ReadEntireFile(gMVAudioErrFile)
    DeleteFile(gMVAudioErrFile)
  EndIf
  
  Protected idx = FindMVAudioClipById(gMVAudioProbeClipId)
  Protected dur.d = ParseFFmpegDurationText(errText)
  
  ; Decode s16le PCM into normalized peak waveform array
  If gMVAudioRawFile <> "" And FileSize(gMVAudioRawFile) > 0
    If idx >= 0
      Protected rawSize.q = FileSize(gMVAudioRawFile)
      Protected totalSamples.q = rawSize / 2
      If totalSamples > 0
        If dur <= 0.0
          dur = totalSamples / 1000.0
        EndIf
        Protected fid = ReadFile(#PB_Any, gMVAudioRawFile)
        If fid
          Protected *buf = AllocateMemory(rawSize)
          If *buf
            Protected bytesRead.q = ReadData(fid, *buf, rawSize)
            Protected actualSamples.q = bytesRead / 2
            Protected buckets = #MV_WAVE_SAMPLES
            If actualSamples < buckets : buckets = actualSamples : EndIf
            If buckets > 0
              Protected b, startIdx.q, endIdx.q, sIdx.q
              Protected peak.l, sampleVal.w, absVal.l
              Protected maxPeak.f = 0.001
              Protected Dim rawPeaks.f(buckets - 1)
              For b = 0 To buckets - 1
                startIdx = (b * actualSamples) / buckets
                endIdx = ((b + 1) * actualSamples) / buckets
                If endIdx <= startIdx : endIdx = startIdx + 1 : EndIf
                If endIdx > actualSamples : endIdx = actualSamples : EndIf
                peak = 0
                For sIdx = startIdx To endIdx - 1
                  sampleVal = PeekW(*buf + sIdx * 2)
                  absVal = sampleVal
                  If absVal < 0 : absVal = -absVal : EndIf
                  If absVal > peak : peak = absVal : EndIf
                Next
                rawPeaks(b) = peak / 32768.0
                If rawPeaks(b) > maxPeak : maxPeak = rawPeaks(b) : EndIf
              Next
              ; Normalize so quiet music still renders a clear waveform
              For b = 0 To buckets - 1
                gMVAudioClips(idx)\wave[b] = rawPeaks(b) / maxPeak
              Next
              gMVAudioClips(idx)\waveCount = buckets
            EndIf
            FreeMemory(*buf)
          EndIf
          CloseFile(fid)
        EndIf
      EndIf
    EndIf
    DeleteFile(gMVAudioRawFile)
  EndIf
  
  If idx >= 0
    gMVAudioClips(idx)\durationSec = dur
    gMVAudioClips(idx)\loading = #False
    gMVAudioClips(idx)\probed = #True
    ClampMVClipFades(idx)
  EndIf
  
  gMVAudioRawFile = ""
  gMVAudioErrFile = ""
  gMVAudioProbeClipId = 0
  UpdateMVAudioControls()
  DrawMVTimeline()
  StartMVAudioProbeNext()
EndProcedure

Procedure SelectMVAudioTrack()
  Protected filter.s = "Audio Files (*.mp3;*.wav;*.m4a;*.aac;*.ogg;*.flac;*.opus;*.wma)|*.mp3;*.wav;*.m4a;*.aac;*.ogg;*.flac;*.opus;*.wma|All (*.*)|*.*"
  Protected path.s = OpenFileRequester("Add Audio / Music Track(s)", GetTabLastDir("merge_video_audio"), filter, 0, #PB_Requester_MultiSelection)
  If path = "" : ProcedureReturn : EndIf
  
  Protected added = 0
  Protected firstPath.s = path
  While path <> ""
    If FileSize(path) > 0
      Protected newIdx = gMVAudioCount
      gMVAudioCount + 1
      ReDim gMVAudioClips(gMVAudioCount - 1)
      gMVAudioClips(newIdx)\id = gMVAudioNextId
      gMVAudioNextId + 1
      gMVAudioClips(newIdx)\path = path
      gMVAudioClips(newIdx)\durationSec = 0.0
      gMVAudioClips(newIdx)\fadeIn = 0.0
      gMVAudioClips(newIdx)\fadeOut = 0.0
      gMVAudioClips(newIdx)\loading = #True
      gMVAudioClips(newIdx)\probed = #False
      gMVAudioClips(newIdx)\waveCount = 0
      gMVAudioSelected = newIdx
      gMVAudSelAnchor = newIdx
      gMVAudSelStart = newIdx
      gMVAudSelEnd = newIdx
      added + 1
    EndIf
    path = NextSelectedFileName()
  Wend
  
  If added = 0
    MessageRequester("Alzara Vision", "Selected audio file(s) are empty or unreadable.")
    ProcedureReturn
  EndIf
  
  SaveTabLastDir("merge_video_audio", firstPath)
  gMVFadeDrag = 0
  gMVFadeDragClip = -1
  gMVFadeHover = 0
  gMVFadeHoverClip = -1
  UpdateMVAudioControls()
  DrawMVTimeline()
  StartMVAudioProbeNext()
EndProcedure

Procedure ClearMVAudioTrack()
  Protected rStart = -1, rEnd = -1
  If gMVAudSelStart >= 0 And gMVAudSelEnd >= gMVAudSelStart And gMVAudSelStart < gMVAudioCount
    rStart = gMVAudSelStart
    rEnd = gMVAudSelEnd
    If rEnd >= gMVAudioCount : rEnd = gMVAudioCount - 1 : EndIf
  ElseIf gMVAudioSelected >= 0 And gMVAudioSelected < gMVAudioCount
    rStart = gMVAudioSelected
    rEnd = gMVAudioSelected
  EndIf
  If rStart < 0 : ProcedureReturn : EndIf
  
  Protected i
  ; If currently probing any clip in range, cancel its probe cleanly
  For i = rStart To rEnd
    If gMVAudioProbeClipId = gMVAudioClips(i)\id
      StopMVAudioProbe()
      Break
    EndIf
  Next
  
  Protected removeCount = rEnd - rStart + 1
  For i = rStart To gMVAudioCount - 1 - removeCount
    gMVAudioClips(i) = gMVAudioClips(i + removeCount)
  Next
  gMVAudioCount - removeCount
  If gMVAudioCount > 0
    ReDim gMVAudioClips(gMVAudioCount - 1)
    Protected newSel = rStart
    If newSel >= gMVAudioCount : newSel = gMVAudioCount - 1 : EndIf
    gMVAudioSelected = newSel
    gMVAudSelAnchor = newSel
    gMVAudSelStart = newSel
    gMVAudSelEnd = newSel
  Else
    ReDim gMVAudioClips(0)
    gMVAudioSelected = -1
    gMVAudSelAnchor = -1
    gMVAudSelStart = -1
    gMVAudSelEnd = -1
  EndIf
  
  gMVFadeDrag = 0
  gMVFadeDragClip = -1
  gMVFadeHover = 0
  gMVFadeHoverClip = -1
  gMVAudioHover = -1
  UpdateMVAudioControls()
  DrawMVTimeline()
  If gMVAudioCount = 0
    SetGadgetColor(#TXT_STATUS_MERGE, #PB_Gadget_FrontColor, gColTextMuted)
    SetGadgetText(#TXT_STATUS_MERGE, "Audio track cleared.")
  ElseIf removeCount > 1
    SetGadgetColor(#TXT_STATUS_MERGE, #PB_Gadget_FrontColor, gColTextMuted)
    SetGadgetText(#TXT_STATUS_MERGE, "Removed " + Str(removeCount) + " audio clip(s). " + Str(gMVAudioCount) + " remaining.")
  EndIf
  StartMVAudioProbeNext()
EndProcedure

Procedure OnMVFadeInputChange(isFadeIn.b, normalize.b)
  If gMVUpdatingFadeInput Or gMVAudioSelected < 0 Or gMVAudioSelected >= gMVAudioCount : ProcedureReturn : EndIf
  Protected sel = gMVAudioSelected
  Protected txt.s
  If isFadeIn
    txt = Trim(GetGadgetText(#STR_MV_FADEIN))
  Else
    txt = Trim(GetGadgetText(#STR_MV_FADEOUT))
  EndIf
  txt = ReplaceString(txt, ",", ".")
  Protected v.d = ValD(txt)
  If v < 0.0 : v = 0.0 : EndIf
  If isFadeIn
    gMVAudioClips(sel)\fadeIn = v
  Else
    gMVAudioClips(sel)\fadeOut = v
  EndIf
  ClampMVClipFades(sel)
  If normalize
    gMVUpdatingFadeInput = #True
    SetGadgetText(#STR_MV_FADEIN, MVFadeStr(gMVAudioClips(sel)\fadeIn))
    SetGadgetText(#STR_MV_FADEOUT, MVFadeStr(gMVAudioClips(sel)\fadeOut))
    gMVUpdatingFadeInput = #False
  EndIf
  DrawMVTimeline()
EndProcedure

Procedure DrawMVTimeline()
  If gMVViewMode = 2 : ProcedureReturn : EndIf
  If Not IsGadget(#CANVAS_MV_TIMELINE) : ProcedureReturn : EndIf
  
  Protected w = GadgetWidth(#CANVAS_MV_TIMELINE)
  Protected h = GadgetHeight(#CANVAS_MV_TIMELINE)
  If w <= 0 Or h <= 0 : ProcedureReturn : EndIf
  
  Protected rulerH = 22
  Protected padX = 8
  Protected gap = 6
  Protected scrollH = 12
  Protected laneGap = 6
  Protected audTrackH = 56
  If gMVViewMode = 1 : audTrackH = 74 : EndIf
  Protected trackTop = rulerH + 6
  Protected trackH = h - trackTop - laneGap - audTrackH - scrollH - 4
  If trackH < 40 : trackH = 40 : EndIf
  Protected audTrackY = trackTop + trackH + laneGap
  gMVAudTrackY = audTrackY
  gMVAudTrackH = audTrackH
  gMVAudBoxX = padX
  gMVAudBoxW = w - padX * 2
  
  Protected selIdx = FluentTableGetSelected(#LIST_VIDEOS)
  Protected i
  
  ; Compute clip widths
  If gFileCount > 0
    ReDim gMVClipX.d(gFileCount - 1)
    ReDim gMVClipW.d(gFileCount - 1)
  Else
    ReDim gMVClipX.d(0)
    ReDim gMVClipW.d(0)
  EndIf
  
  Protected totalDur.d = 0.0, knownDur.d = 0.0, estTotalDur.d = 0.0
  For i = 0 To gFileCount - 1
    If FindMapElement(gMVClips(), gFiles(i)) And gMVClips()\durationSec > 0.0
      knownDur + gMVClips()\durationSec
      estTotalDur + gMVClips()\durationSec
    Else
      estTotalDur + 5.0
    EndIf
  Next
  totalDur = knownDur
  
  Protected availW.d = w - padX * 2 - (gFileCount - 1) * gap
  If availW < 100 : availW = 100 : EndIf
  Protected minClipW.d = 96.0, maxClipW.d = 230.0
  If gMVViewMode = 1 : minClipW = 124.0 : maxClipW = 280.0 : EndIf
  
  Protected curX.d = padX
  For i = 0 To gFileCount - 1
    Protected d.d = 5.0
    If FindMapElement(gMVClips(), gFiles(i)) And gMVClips()\durationSec > 0.0
      d = gMVClips()\durationSec
    EndIf
    Protected cw.d = (d / estTotalDur) * availW
    If cw < minClipW : cw = minClipW : EndIf
    If cw > maxClipW : cw = maxClipW : EndIf
    gMVClipX(i) = curX
    gMVClipW(i) = cw
    curX + cw + gap
  Next
  
  Protected totalContentW.d = curX - gap + padX
  gMVTimelineMaxScroll = totalContentW - w
  If gMVTimelineMaxScroll < 0 : gMVTimelineMaxScroll = 0 : EndIf
  If gMVTimelineScrollX < 0 : gMVTimelineScrollX = 0 : EndIf
  If gMVTimelineScrollX > gMVTimelineMaxScroll : gMVTimelineScrollX = gMVTimelineMaxScroll : EndIf
  
  Protected pw, ph
  GetCanvasPixelSize(#CANVAS_MV_TIMELINE, @pw, @ph)
  If StartVectorDrawing(CanvasVectorOutput(#CANVAS_MV_TIMELINE))
    VectorSourceColor(VCol(gColSurface))
    AddPathBox(0, 0, pw, ph)
    FillPath()
    ScaleCoordinates(pw / (w * 1.0), ph / (h * 1.0))
    ; Background
    AddRoundRectPath(0.5, 0.5, w - 1, h - 1, 6)
    VectorSourceColor(VCol(gColSurfaceSub))
    FillPath(#PB_Path_Preserve)
    VectorSourceColor(VCol(gColBorder))
    StrokePath(1)
    
    ; Ruler header bar
    AddRoundRectPath(0.5, 0.5, w - 1, rulerH, 6)
    VectorSourceColor(VCol(gColSurface))
    FillPath()
    VectorSourceColor(VCol(gColBorder))
    AddPathBox(1, rulerH, w - 2, 1)
    FillPath()
    
    If gFileCount > 0
      ; Ruler ticks
      SaveVectorState()
      AddPathBox(2, 1, w - 8, rulerH - 1)
      ClipPath()
      For i = 0 To gFileCount - 1
        Protected rx.d = gMVClipX(i) - gMVTimelineScrollX
        If rx >= -40 And rx <= w
          VectorSourceColor(VCol(gColBorder))
          AddPathBox(rx, rulerH - 5, 1, 5)
          FillPath()
        EndIf
      Next
      RestoreVectorState()
      
      ; Clip area
      SaveVectorState()
      AddPathBox(2, rulerH + 1, w - 4, h - rulerH - 2)
      ClipPath()
      
      For i = 0 To gFileCount - 1
        Protected cx.d = gMVClipX(i) - gMVTimelineScrollX
        Protected cwDraw.d = gMVClipW(i)
        If cx + cwDraw >= 0 And cx <= w
          Protected isSel = Bool((gMVSelStart >= 0 And gMVSelEnd >= gMVSelStart And i >= gMVSelStart And i <= gMVSelEnd) Or i = selIdx)
          Protected isHov = Bool(i = gMVHoverClip)
          Protected isDragged = Bool(gMVDragActive And i = gMVDragIdx)
          
          Protected cardBg = gColSurface
          If isSel : cardBg = gColSurfaceAct
          ElseIf isHov : cardBg = gColSurfaceHover : EndIf
          
          ; Card body
          AddRoundRectPath(cx, trackTop, cwDraw, trackH, 6)
          VectorSourceColor(VCol(cardBg))
          FillPath()
          
          ; Thumbnail region
          Protected footerH = 22
          Protected thumbH = trackH - footerH - 4
          Protected thumbX.d = cx + 2
          Protected thumbY.d = trackTop + 2
          Protected thumbW.d = cwDraw - 4
          
          If thumbH > 14
            SaveVectorState()
            AddRoundRectPath(thumbX, thumbY, thumbW, thumbH, 4)
            ClipPath()
            
            VectorSourceColor(RGBA(15, 23, 42, 255))
            AddPathBox(thumbX, thumbY, thumbW, thumbH)
            FillPath()
            
            Protected img.i = 0
            If FindMapElement(gMVClips(), gFiles(i)) : img = gMVClips()\thumbImg : EndIf
            If img And IsImage(img)
              Protected iw.d = ImageWidth(img)
              Protected ih.d = ImageHeight(img)
              If iw > 0 And ih > 0
                Protected scale.d = thumbW / iw
                If ih * scale < thumbH : scale = thumbH / ih : EndIf
                Protected dw.d = iw * scale
                Protected dh.d = ih * scale
                MovePathCursor(thumbX + (thumbW - dw) / 2, thumbY + (thumbH - dh) / 2)
                DrawVectorImage(ImageID(img), 255, dw, dh)
              EndIf
            EndIf
            RestoreVectorState()
          EndIf
          
          ; Card border (or dimmed overlay if dragging)
          If isDragged
            AddRoundRectPath(cx, trackTop, cwDraw, trackH, 6)
            VectorSourceColor(RGBA(37, 99, 235, 55))
            FillPath()
          EndIf
          
          AddRoundRectPath(cx + 0.5, trackTop + 0.5, cwDraw - 1, trackH - 1, 6)
          If isSel
            VectorSourceColor(VCol(gColPrimary))
            StrokePath(2)
          ElseIf isHov
            VectorSourceColor(VCol(gColPrimary))
            StrokePath(1)
          Else
            VectorSourceColor(VCol(gColBorder))
            StrokePath(1)
          EndIf
        EndIf
      Next
      
      ; Drag insertion indicator line
      If gMVDragActive And gMVDropSlot >= 0 And gMVDropSlot <= gFileCount
        Protected dropX.d = padX - gMVTimelineScrollX
        If gMVDropSlot < gFileCount
          dropX = gMVClipX(gMVDropSlot) - gMVTimelineScrollX - gap / 2.0
        ElseIf gFileCount > 0
          dropX = gMVClipX(gFileCount - 1) + gMVClipW(gFileCount - 1) - gMVTimelineScrollX + gap / 2.0
        EndIf
        VectorSourceColor(VCol(gColPrimary))
        AddPathBox(dropX - 1.5, trackTop - 3, 3, trackH + 6)
        FillPath()
        AddPathCircle(dropX, trackTop - 3, 4)
        FillPath()
      EndIf
      
      ; Horizontal scrollbar
      If gMVTimelineMaxScroll > 0
        Protected sbY = h - 10
        Protected sbW.d = w - 16
        AddRoundRectPath(8, sbY, sbW, 6, 3)
        VectorSourceColor(VCol(gColBorder))
        FillPath()
        
        Protected thumbRatio.d = w / totalContentW
        If thumbRatio > 1.0 : thumbRatio = 1.0 : EndIf
        Protected sbThumbW.d = sbW * thumbRatio
        If sbThumbW < 28 : sbThumbW = 28 : EndIf
        Protected sbThumbX.d = 8 + (gMVTimelineScrollX / gMVTimelineMaxScroll) * (sbW - sbThumbW)
        AddRoundRectPath(sbThumbX, sbY, sbThumbW, 6, 3)
        VectorSourceColor(VCol(gColTextMuted))
        FillPath()
      EndIf
      
      RestoreVectorState()
    EndIf
    
    ; --- Audio / Music Waveform Lane (Multi-Clip Sequential) ---
    Protected audBoxX.d = padX
    Protected audBoxW.d = w - padX * 2
    If audBoxW < 40 : audBoxW = 40 : EndIf
    
    If gMVAudioCount = 0
      AddRoundRectPath(audBoxX + 0.5, audTrackY + 0.5, audBoxW - 1, audTrackH - 1, 6)
      VectorSourceColor(VCol(gColSurface))
      FillPath(#PB_Path_Preserve)
      VectorSourceColor(VCol(gColBorderStrong))
      DashPath(1, 4)
    Else
      ; Background track slot
      AddRoundRectPath(audBoxX + 0.5, audTrackY + 0.5, audBoxW - 1, audTrackH - 1, 6)
      VectorSourceColor(RGBA(241, 245, 249, 255))
      FillPath(#PB_Path_Preserve)
      VectorSourceColor(VCol(gColBorder))
      StrokePath(1)
      
      ; Compute sequential layout for all audio clips
      Protected audGap.d = 4.0
      Protected totalEstAudDur.d = 0.0, knownAudDur.d = 0.0
      Protected ai
      For ai = 0 To gMVAudioCount - 1
        If gMVAudioClips(ai)\durationSec > 0.0
          knownAudDur + gMVAudioClips(ai)\durationSec
          totalEstAudDur + gMVAudioClips(ai)\durationSec
        Else
          totalEstAudDur + 5.0
        EndIf
      Next
      If totalEstAudDur <= 0.0 : totalEstAudDur = 1.0 : EndIf
      
      Protected availAudW.d = audBoxW - (gMVAudioCount - 1) * audGap
      If availAudW < 30.0 : availAudW = 30.0 : EndIf
      
      Protected usedAudW.d = availAudW
      If gMVAudioCount = 1 And totalDur > 0.0 And knownAudDur > 0.0 And knownAudDur < totalDur
        usedAudW = (knownAudDur / totalDur) * availAudW
        If usedAudW < 72.0 : usedAudW = 72.0 : EndIf
        If usedAudW > availAudW : usedAudW = availAudW : EndIf
      ElseIf gMVAudioCount > 1 And totalDur > 0.0 And knownAudDur > 0.0 And knownAudDur < totalDur
        usedAudW = (knownAudDur / totalDur) * availAudW
        Protected minTotalW.d = gMVAudioCount * 58.0
        If usedAudW < minTotalW : usedAudW = minTotalW : EndIf
        If usedAudW > availAudW : usedAudW = availAudW : EndIf
      EndIf
      
      ; First pass: compute proportional widths with minimum readable width
      Protected Dim tmpAudW.d(gMVAudioCount - 1)
      Protected sumW.d = 0.0
      For ai = 0 To gMVAudioCount - 1
        Protected clipD.d = 5.0
        If gMVAudioClips(ai)\durationSec > 0.0 : clipD = gMVAudioClips(ai)\durationSec : EndIf
        tmpAudW(ai) = (clipD / totalEstAudDur) * usedAudW
        If tmpAudW(ai) < 42.0 : tmpAudW(ai) = 42.0 : EndIf
        sumW + tmpAudW(ai)
      Next
      Protected scaleAud.d = 1.0
      If sumW > availAudW : scaleAud = availAudW / sumW : EndIf
      
      Protected curAudX.d = audBoxX
      For ai = 0 To gMVAudioCount - 1
        Protected audCW.d = tmpAudW(ai) * scaleAud
        gMVAudioClips(ai)\drawX = curAudX
        gMVAudioClips(ai)\drawW = audCW
        gMVAudioClips(ai)\effDur = GetMVAudioClipEffectiveDuration(ai)
        curAudX + audCW + audGap
      Next
      
      ; Render each audio clip
      For ai = 0 To gMVAudioCount - 1
        Protected audCX.d = gMVAudioClips(ai)\drawX
        Protected cWidth.d = gMVAudioClips(ai)\drawW
        Protected isAudSel = Bool((gMVAudSelStart >= 0 And gMVAudSelEnd >= gMVAudSelStart And ai >= gMVAudSelStart And ai <= gMVAudSelEnd) Or ai = gMVAudioSelected)
        Protected isAudHov = Bool(ai = gMVAudioHover)
        Protected isAudDragged = Bool(gMVAudDragActive And ai = gMVAudDragIdx)
        
        ; Clip body fill & border
        AddRoundRectPath(audCX + 0.5, audTrackY + 0.5, cWidth - 1, audTrackH - 1, 6)
        If isAudDragged
          VectorSourceColor(RGBA(187, 247, 208, 175))
        ElseIf isAudSel
          VectorSourceColor(RGBA(209, 250, 229, 255))
        ElseIf isAudHov
          VectorSourceColor(RGBA(220, 252, 231, 255))
        Else
          VectorSourceColor(RGBA(236, 253, 245, 255))
        EndIf
        FillPath(#PB_Path_Preserve)
        If isAudSel
          VectorSourceColor(VCol(gColPrimary))
          StrokePath(2.0)
        ElseIf isAudHov
          VectorSourceColor(RGBA(4, 120, 87, 255))
          StrokePath(1.5)
        Else
          VectorSourceColor(RGBA(16, 185, 129, 255))
          StrokePath(1.2)
        EndIf
        
        ; Waveform bars (clipped inside this clip)
        If gMVAudioClips(ai)\waveCount > 0 And Not gMVAudioClips(ai)\loading And cWidth > 12
          SaveVectorState()
          AddRoundRectPath(audCX + 2, audTrackY + 2, cWidth - 4, audTrackH - 4, 4)
          ClipPath()
          
          Protected effDurDraw.d = gMVAudioClips(ai)\effDur
          Protected clipFullDur.d = gMVAudioClips(ai)\durationSec
          Protected showRatio.d = 1.0
          If clipFullDur > 0.0 And effDurDraw > 0.0 And effDurDraw < clipFullDur
            showRatio = effDurDraw / clipFullDur
          EndIf
          Protected wCount = gMVAudioClips(ai)\waveCount
          Protected visibleBuckets = Int(wCount * showRatio)
          If visibleBuckets < 1 : visibleBuckets = 1 : EndIf
          If visibleBuckets > wCount : visibleBuckets = wCount : EndIf
          
          Protected waveMidY.d = audTrackY + audTrackH * 0.56
          Protected waveMaxH.d = audTrackH * 0.36
          Protected barStep.d = 3.0
          Protected numBars = Int((cWidth - 8) / barStep)
          If numBars < 1 : numBars = 1 : EndIf
          Protected bi, bIdx
          For bi = 0 To numBars - 1
            bIdx = Int((bi * visibleBuckets) / numBars)
            If bIdx >= wCount : bIdx = wCount - 1 : EndIf
            Protected amp.d = gMVAudioClips(ai)\wave[bIdx]
            Protected bx.d = audCX + 4 + bi * barStep
            Protected bh.d = amp * waveMaxH * 2.0
            If bh < 2.0 : bh = 2.0 : EndIf
            
            ; Envelope dimming inside fade-in / fade-out zones
            Protected env.d = 1.0
            If effDurDraw > 0.0
              Protected tBar.d = (bi / (numBars * 1.0)) * effDurDraw
              If gMVAudioClips(ai)\fadeIn > 0.0 And tBar < gMVAudioClips(ai)\fadeIn
                env = tBar / gMVAudioClips(ai)\fadeIn
              EndIf
              If gMVAudioClips(ai)\fadeOut > 0.0 And tBar > (effDurDraw - gMVAudioClips(ai)\fadeOut)
                Protected outEnv.d = (effDurDraw - tBar) / gMVAudioClips(ai)\fadeOut
                If outEnv < env : env = outEnv : EndIf
              EndIf
              If env < 0.0 : env = 0.0 : EndIf
              If env > 1.0 : env = 1.0 : EndIf
            EndIf
            Protected barAlpha = Int(90 + 165 * env)
            VectorSourceColor(RGBA(5, 150, 105, barAlpha))
            AddPathBox(bx, waveMidY - bh / 2.0, 2.0, bh)
            FillPath()
          Next
          
          ; Fade-in & Fade-out shaded triangles & envelope lines
          If effDurDraw > 0.0
            Protected fInW.d = (gMVAudioClips(ai)\fadeIn / effDurDraw) * cWidth
            Protected fOutW.d = (gMVAudioClips(ai)\fadeOut / effDurDraw) * cWidth
            If fInW > cWidth : fInW = cWidth : EndIf
            If fOutW > cWidth : fOutW = cWidth : EndIf
            
            If fInW > 1.0
              MovePathCursor(audCX, audTrackY)
              AddPathLine(audCX + fInW, audTrackY)
              AddPathLine(audCX, audTrackY + audTrackH)
              ClosePath()
              VectorSourceColor(RGBA(15, 23, 42, 48))
              FillPath()
              
              MovePathCursor(audCX, audTrackY + audTrackH - 1)
              AddPathLine(audCX + fInW, audTrackY + 2)
              VectorSourceColor(RGBA(4, 120, 87, 230))
              StrokePath(1.8)
            EndIf
            
            If fOutW > 1.0
              MovePathCursor(audCX + cWidth - fOutW, audTrackY)
              AddPathLine(audCX + cWidth, audTrackY)
              AddPathLine(audCX + cWidth, audTrackY + audTrackH)
              ClosePath()
              VectorSourceColor(RGBA(15, 23, 42, 48))
              FillPath()
              
              MovePathCursor(audCX + cWidth - fOutW, audTrackY + 2)
              AddPathLine(audCX + cWidth, audTrackY + audTrackH - 1)
              VectorSourceColor(RGBA(4, 120, 87, 230))
              StrokePath(1.8)
            EndIf
          EndIf
          
          RestoreVectorState()
          
          ; Draggable fade-in and fade-out handles (shown on selected or hovered clip)
          If effDurDraw > 0.0 And (isAudSel Or isAudHov Or gMVFadeDragClip = ai)
            Protected hInX.d = audCX + (gMVAudioClips(ai)\fadeIn / effDurDraw) * cWidth
            Protected hOutX.d = audCX + cWidth - (gMVAudioClips(ai)\fadeOut / effDurDraw) * cWidth
            If hInX < audCX + 5 : hInX = audCX + 5 : EndIf
            If hOutX > audCX + cWidth - 5 : hOutX = audCX + cWidth - 5 : EndIf
            
            ; Fade-In Handle
            Protected rIn.d = 4.8
            If (gMVFadeDrag = 1 And gMVFadeDragClip = ai) Or (gMVFadeHover = 1 And gMVFadeHoverClip = ai) : rIn = 6.2 : EndIf
            AddPathCircle(hInX, audTrackY + 7, rIn)
            VectorSourceColor(RGBA(255, 255, 255, 255))
            FillPath(#PB_Path_Preserve)
            VectorSourceColor(RGBA(4, 120, 87, 255))
            StrokePath(2)
            
            ; Fade-Out Handle
            Protected rOut.d = 4.8
            If (gMVFadeDrag = 2 And gMVFadeDragClip = ai) Or (gMVFadeHover = 2 And gMVFadeHoverClip = ai) : rOut = 6.2 : EndIf
            AddPathCircle(hOutX, audTrackY + 7, rOut)
            VectorSourceColor(RGBA(255, 255, 255, 255))
            FillPath(#PB_Path_Preserve)
            VectorSourceColor(RGBA(4, 120, 87, 255))
            StrokePath(2)
          EndIf
        EndIf
      Next
      
      ; Audio drag insertion indicator line
      If gMVAudDragActive And gMVAudDropSlot >= 0 And gMVAudDropSlot <= gMVAudioCount
        Protected audDropX.d = audBoxX
        If gMVAudDropSlot < gMVAudioCount
          audDropX = gMVAudioClips(gMVAudDropSlot)\drawX - audGap / 2.0
        ElseIf gMVAudioCount > 0
          audDropX = gMVAudioClips(gMVAudioCount - 1)\drawX + gMVAudioClips(gMVAudioCount - 1)\drawW + audGap / 2.0
        EndIf
        VectorSourceColor(VCol(gColPrimary))
        AddPathBox(audDropX - 1.5, audTrackY - 3, 3, audTrackH + 6)
        FillPath()
        AddPathCircle(audDropX, audTrackY - 3, 4)
        FillPath()
      EndIf
    EndIf
    
    StopVectorDrawing()
  EndIf
  
  ; 2D Drawing pass for crisp text, pills, and ruler labels (consistent with FluentUI)
  If StartDrawing(CanvasOutput(#CANVAS_MV_TIMELINE))
    DrawingMode(#PB_2DDrawing_Transparent)
    DrawingFont(FontID(gFontBodySm))
    
    If gFileCount = 0
      Protected emptyTxt.s = "Add videos to arrange them visually on the timeline"
      DrawText((pw - TextWidth(emptyTxt)) / 2, DesktopScaledY(trackTop) + (DesktopScaledY(trackH) - TextHeight(emptyTxt)) / 2, emptyTxt, gColTextMuted)
    Else
      ; Ruler cumulative timestamps
      Protected cumSec.d = 0.0, lastLblX.d = -100.0
      Protected pRulerH = DesktopScaledY(rulerH)
      ClipOutput(DesktopScaledX(2), DesktopScaledY(1), DesktopScaledX(w - 8), DesktopScaledY(rulerH - 1))
      For i = 0 To gFileCount - 1
        Protected rx2.d = gMVClipX(i) - gMVTimelineScrollX
        If rx2 >= -40 And rx2 <= w And rx2 - lastLblX >= 48
          Protected tLbl.s = FormatMVDuration(cumSec)
          If cumSec = 0.0 : tLbl = "00:00" : EndIf
          DrawText(DesktopScaledX(Int(rx2) + 3), (pRulerH - TextHeight(tLbl)) / 2, tLbl, gColTextMuted)
          lastLblX = rx2
        EndIf
        If FindMapElement(gMVClips(), gFiles(i)) And gMVClips()\durationSec > 0.0
          cumSec + gMVClips()\durationSec
        EndIf
      Next
      UnclipOutput()
      
      ; Clip pills & filenames
      ClipOutput(DesktopScaledX(2), DesktopScaledY(rulerH + 1), DesktopScaledX(w - 4), DesktopScaledY(h - rulerH - 2))
      For i = 0 To gFileCount - 1
        Protected cx2 = Int(gMVClipX(i) - gMVTimelineScrollX)
        Protected cw2 = Int(gMVClipW(i))
        If cx2 + cw2 >= 0 And cx2 <= w
          Protected pcx2 = DesktopScaledX(cx2)
          Protected pcw2 = DesktopScaledX(cw2)
          Protected pTrackTop = DesktopScaledY(trackTop)
          Protected pTrackH = DesktopScaledY(trackH)
          Protected isSel2 = Bool((gMVSelStart >= 0 And gMVSelEnd >= gMVSelStart And i >= gMVSelStart And i <= gMVSelEnd) Or i = selIdx)
          Protected footerH2 = 22
          Protected pFooterH2 = DesktopScaledY(footerH2)
          Protected thumbH2 = trackH - footerH2 - 4
          
          ; Placeholder "..." if thumbnail not yet loaded
          Protected hasImg = #False
          If FindMapElement(gMVClips(), gFiles(i)) And gMVClips()\thumbImg And IsImage(gMVClips()\thumbImg)
            hasImg = #True
          EndIf
          If Not hasImg And thumbH2 > 14
            Protected loadTxt.s = "..."
            DrawText(pcx2 + (pcw2 - TextWidth(loadTxt)) / 2, pTrackTop + DesktopScaledY(2) + (DesktopScaledY(thumbH2) - TextHeight(loadTxt)) / 2, loadTxt, RGB(148, 163, 184))
          EndIf
          
          ; Index pill (#1, #2...)
          Protected idxTxt.s = "#" + Str(i + 1)
          Protected idxPillW = TextWidth(idxTxt) + DesktopScaledX(10)
          Protected idxPillH = DesktopScaledY(16)
          Protected idxPillCol = RGB(30, 41, 59)
          If isSel2 : idxPillCol = gColPrimary : EndIf
          DrawingMode(#PB_2DDrawing_Default)
          RoundBox(pcx2 + DesktopScaledX(5), pTrackTop + DesktopScaledY(5), idxPillW, idxPillH, DesktopScaledX(4), DesktopScaledY(4), idxPillCol)
          DrawingMode(#PB_2DDrawing_Transparent)
          DrawText(pcx2 + DesktopScaledX(10), pTrackTop + DesktopScaledY(5) + (idxPillH - TextHeight(idxTxt)) / 2, idxTxt, RGB(255, 255, 255))
          
          ; Duration pill (top-right)
          Protected durVal.d = 0.0
          If FindMapElement(gMVClips(), gFiles(i)) : durVal = gMVClips()\durationSec : EndIf
          If durVal > 0.0
            Protected durTxt.s = FormatMVDuration(durVal)
            Protected durPillW = TextWidth(durTxt) + DesktopScaledX(10)
            If pcw2 > idxPillW + durPillW + DesktopScaledX(14)
              DrawingMode(#PB_2DDrawing_Default)
              RoundBox(pcx2 + pcw2 - durPillW - DesktopScaledX(5), pTrackTop + DesktopScaledY(5), durPillW, idxPillH, DesktopScaledX(4), DesktopScaledY(4), RGB(30, 41, 59))
              DrawingMode(#PB_2DDrawing_Transparent)
              DrawText(pcx2 + pcw2 - durPillW, pTrackTop + DesktopScaledY(5) + (idxPillH - TextHeight(durTxt)) / 2, durTxt, RGB(255, 255, 255))
            EndIf
          EndIf
          
          ; Filename footer
          Protected fName.s = TruncateTextToWidth(GetFilePart(gFiles(i)), pcw2 - DesktopScaledX(10))
          DrawText(pcx2 + DesktopScaledX(5), pTrackTop + pTrackH - pFooterH2 + (pFooterH2 - TextHeight(fName)) / 2, fName, gColText)
        EndIf
      Next
      UnclipOutput()
    EndIf
    
    ; --- Audio Lane Text Overlay (Multi-Clip Sequential) ---
    Protected pAudY = DesktopScaledY(audTrackY)
    Protected pAudH = DesktopScaledY(audTrackH)
    Protected pAudX = DesktopScaledX(padX)
    Protected pAudBoxW = DesktopScaledX(w - padX * 2)
    If gMVAudioCount = 0
      Protected audEmpty.s = "Audio Track  •  Click here or '+ Add Music' to add music (waveform + fade in/out)"
      DrawText(pAudX + (pAudBoxW - TextWidth(audEmpty)) / 2, pAudY + (pAudH - TextHeight(audEmpty)) / 2, audEmpty, gColTextMuted)
    Else
      Protected ai2
      For ai2 = 0 To gMVAudioCount - 1
        Protected pCX = DesktopScaledX(Int(gMVAudioClips(ai2)\drawX))
        Protected pCW = DesktopScaledX(Int(gMVAudioClips(ai2)\drawW))
        ClipOutput(pCX + DesktopScaledX(2), pAudY + DesktopScaledY(1), pCW - DesktopScaledX(4), pAudH - DesktopScaledY(2))
        If gMVAudioClips(ai2)\loading
          Protected audLoad.s = "Analyzing..."
          DrawText(pCX + (pCW - TextWidth(audLoad)) / 2, pAudY + (pAudH - TextHeight(audLoad)) / 2, audLoad, RGB(5, 150, 105))
        Else
          Protected audLabel.s = ""
          If gMVAudioCount > 1 : audLabel = "#" + Str(ai2 + 1) + " " : EndIf
          audLabel + GetFilePart(gMVAudioClips(ai2)\path)
          If gMVAudioClips(ai2)\durationSec > 0.0
            audLabel + " (" + FormatMVDuration(gMVAudioClips(ai2)\durationSec) + ")"
            If gMVAudioCount = 1 And totalDur > 0.0 And totalDur < gMVAudioClips(ai2)\durationSec
              audLabel + " • trimmed to " + FormatMVDuration(totalDur)
            EndIf
          EndIf
          audLabel = TruncateTextToWidth(audLabel, pCW - DesktopScaledX(24))
          DrawText(pCX + DesktopScaledX(10), pAudY + DesktopScaledY(3), audLabel, RGB(6, 95, 70))
          
          If gMVAudioClips(ai2)\fadeIn > 0.0 Or gMVAudioClips(ai2)\fadeOut > 0.0
            Protected fadeInfo.s = ""
            If gMVAudioClips(ai2)\fadeIn > 0.0 : fadeInfo + "In:" + MVFadeStr(gMVAudioClips(ai2)\fadeIn) + "s" : EndIf
            If gMVAudioClips(ai2)\fadeOut > 0.0
              If fadeInfo <> "" : fadeInfo + " " : EndIf
              fadeInfo + "Out:" + MVFadeStr(gMVAudioClips(ai2)\fadeOut) + "s"
            EndIf
            If pCW > TextWidth(fadeInfo) + DesktopScaledX(28)
              DrawText(pCX + pCW - TextWidth(fadeInfo) - DesktopScaledX(10), pAudY + pAudH - TextHeight(fadeInfo) - DesktopScaledY(3), fadeInfo, RGB(4, 120, 87))
            EndIf
          EndIf
        EndIf
        UnclipOutput()
      Next
    EndIf
    
    StopDrawing()
  EndIf
EndProcedure

Procedure HitTestMVTimeline(mx)
  Protected i
  For i = 0 To gFileCount - 1
    Protected cx.d = gMVClipX(i) - gMVTimelineScrollX
    If mx >= cx And mx <= cx + gMVClipW(i)
      ProcedureReturn i
    EndIf
  Next
  ProcedureReturn -1
EndProcedure

Procedure ComputeMVDropSlot(mx)
  If gFileCount <= 0 : ProcedureReturn 0 : EndIf
  Protected i
  For i = 0 To gFileCount - 1
    Protected midX.d = gMVClipX(i) - gMVTimelineScrollX + gMVClipW(i) / 2.0
    If mx < midX
      ProcedureReturn i
    EndIf
  Next
  ProcedureReturn gFileCount
EndProcedure

Procedure HitTestMVAudioClip(mx)
  Protected i
  For i = 0 To gMVAudioCount - 1
    If mx >= gMVAudioClips(i)\drawX And mx <= gMVAudioClips(i)\drawX + gMVAudioClips(i)\drawW
      ProcedureReturn i
    EndIf
  Next
  ProcedureReturn -1
EndProcedure

Procedure ComputeMVAudioDropSlot(mx)
  If gMVAudioCount <= 0 : ProcedureReturn 0 : EndIf
  Protected i
  For i = 0 To gMVAudioCount - 1
    Protected midX.d = gMVAudioClips(i)\drawX + gMVAudioClips(i)\drawW / 2.0
    If mx < midX
      ProcedureReturn i
    EndIf
  Next
  ProcedureReturn gMVAudioCount
EndProcedure

Procedure.i EnsureMVGrabCursor()
  If gMVGrabCursor : ProcedureReturn gMVGrabCursor : EndIf
  
  Protected sz = 28
  Protected img = CreateImage(#PB_Any, sz, sz, 32, #PB_Image_Transparent)
  If img = 0 : ProcedureReturn 0 : EndIf
  
  If StartVectorDrawing(ImageVectorOutput(img))
    ; Clear transparent background
    VectorSourceColor(RGBA(0, 0, 0, 0))
    AddPathBox(0, 0, sz, sz)
    FillPath()
    
    ; Scale normalized 24x24 grabbing gloved hand to sz x sz
    Protected s.d = sz / 26.0
    ScaleCoordinates(s, s)
    TranslateCoordinates(1.0, 1.0)
    
    ; Outer hand silhouette (curled 4 fingers + thumb on left + wrist)
    MovePathCursor(7.2, 21.6)
    ; Bottom wrist edge
    AddPathLine(10.0, 21.6)
    AddPathCurve(10.8, 21.6, 11.4, 20.6, 12.2, 20.6)
    AddPathCurve(13.0, 20.6, 13.6, 21.6, 14.5, 21.6)
    AddPathLine(17.4, 21.6)
    ; Right palm curve up to pinky
    AddPathCurve(19.6, 21.6, 21.2, 18.0, 21.5, 13.2)
    ; Pinky finger bump
    AddPathCurve(21.8, 9.6, 21.0, 7.2, 19.3, 7.2)
    AddPathCurve(18.1, 7.2, 17.5, 8.2, 17.4, 9.0)
    ; Ring finger bump
    AddPathCurve(17.4, 6.2, 16.5, 4.4, 14.8, 4.4)
    AddPathCurve(13.5, 4.4, 12.8, 5.4, 12.7, 6.6)
    ; Middle finger bump
    AddPathCurve(12.5, 4.3, 11.5, 3.0, 9.9, 3.0)
    AddPathCurve(8.3, 3.0, 7.4, 4.4, 7.3, 6.6)
    ; Index finger bump
    AddPathCurve(7.1, 5.0, 6.1, 4.2, 4.9, 4.5)
    AddPathCurve(3.4, 4.9, 2.8, 6.8, 3.2, 9.6)
    ; Down into thumb cleft
    AddPathLine(3.7, 12.4)
    ; Thumb curled on left
    AddPathCurve(2.2, 10.6, 0.7, 10.9, 0.8, 12.8)
    AddPathCurve(0.9, 15.2, 2.7, 18.4, 5.4, 20.2)
    AddPathCurve(6.1, 20.8, 6.5, 21.6, 7.2, 21.6)
    ClosePath()
    
    ; White fill + bold dark outline
    VectorSourceColor(RGBA(255, 255, 255, 255))
    FillPath(#PB_Path_Preserve)
    VectorSourceColor(RGBA(15, 23, 42, 255))
    StrokePath(1.85, #PB_Path_RoundCorner | #PB_Path_RoundEnd)
    
    ; Three vertical glove stitch lines on the back of the hand
    VectorSourceColor(RGBA(15, 23, 42, 255))
    MovePathCursor(9.2, 11.6)
    AddPathLine(9.2, 17.2)
    MovePathCursor(12.4, 11.2)
    AddPathLine(12.4, 17.4)
    MovePathCursor(15.6, 11.6)
    AddPathLine(15.6, 17.2)
    StrokePath(1.65, #PB_Path_RoundEnd)
    
    StopVectorDrawing()
  EndIf
  
  ; Convert HBITMAP to Windows HCURSOR (32-bit ARGB alpha cursor)
  Protected hbmMask.i = CreateBitmap_(sz, sz, 1, 1, 0)
  If hbmMask
    Protected ii.ICONINFO
    ii\fIcon = #False
    ii\xHotspot = sz / 2
    ii\yHotspot = sz / 2
    ii\hbmMask = hbmMask
    ii\hbmColor = ImageID(img)
    gMVGrabCursor = CreateIconIndirect_(@ii)
    DeleteObject_(hbmMask)
  EndIf
  
  FreeImage(img)
  ProcedureReturn gMVGrabCursor
EndProcedure

Procedure CleanupMVGrabCursor()
  If gMVGrabCursor
    DestroyCursor_(gMVGrabCursor)
    gMVGrabCursor = 0
  EndIf
EndProcedure

Procedure SetMVTimelineCursor(grabbing.b)
  If Not IsGadget(#CANVAS_MV_TIMELINE) : ProcedureReturn : EndIf
  If grabbing
    Protected hCur.i = EnsureMVGrabCursor()
    If hCur
      If Not gMVGrabCursorActive
        gMVGrabCursorActive = #True
        SetGadgetAttribute(#CANVAS_MV_TIMELINE, #PB_Canvas_CustomCursor, hCur)
      EndIf
      ProcedureReturn
    EndIf
  EndIf
  If gMVGrabCursorActive Or gMVCursorType <> #PB_Cursor_Default
    gMVGrabCursorActive = #False
    gMVCursorType = #PB_Cursor_Default
    SetGadgetAttribute(#CANVAS_MV_TIMELINE, #PB_Canvas_Cursor, #PB_Cursor_Default)
  EndIf
EndProcedure

Procedure HandleMVTimelineEvent(evType)
  If Not IsGadget(#CANVAS_MV_TIMELINE) : ProcedureReturn : EndIf
  Protected w = GadgetWidth(#CANVAS_MV_TIMELINE)
  Protected h = GadgetHeight(#CANVAS_MV_TIMELINE)
  Protected mx = DesktopUnscaledX(GetGadgetAttribute(#CANVAS_MV_TIMELINE, #PB_Canvas_MouseX))
  Protected my = DesktopUnscaledY(GetGadgetAttribute(#CANVAS_MV_TIMELINE, #PB_Canvas_MouseY))
  Protected mods = GetGadgetAttribute(#CANVAS_MV_TIMELINE, #PB_Canvas_Modifiers)
  
  Select evType
    Case #PB_EventType_MouseMove
      If gMVFadeDrag > 0 And gMVFadeDragClip >= 0 And gMVFadeDragClip < gMVAudioCount
        SetMVTimelineCursor(#True)
        Protected fci = gMVFadeDragClip
        Protected fEff.d = gMVAudioClips(fci)\effDur
        Protected fX.d = gMVAudioClips(fci)\drawX
        Protected fW.d = gMVAudioClips(fci)\drawW
        If fEff > 0.0 And fW > 1.0
          Protected rawFade.d
          If gMVFadeDrag = 1
            rawFade = ((mx - fX) / fW) * fEff
            rawFade = Round(rawFade * 10.0, #PB_Round_Nearest) / 10.0
            If rawFade < 0.0 : rawFade = 0.0 : EndIf
            If rawFade > fEff - gMVAudioClips(fci)\fadeOut : rawFade = fEff - gMVAudioClips(fci)\fadeOut : EndIf
            gMVAudioClips(fci)\fadeIn = rawFade
          ElseIf gMVFadeDrag = 2
            rawFade = ((fX + fW - mx) / fW) * fEff
            rawFade = Round(rawFade * 10.0, #PB_Round_Nearest) / 10.0
            If rawFade < 0.0 : rawFade = 0.0 : EndIf
            If rawFade > fEff - gMVAudioClips(fci)\fadeIn : rawFade = fEff - gMVAudioClips(fci)\fadeIn : EndIf
            gMVAudioClips(fci)\fadeOut = rawFade
          EndIf
          If fci = gMVAudioSelected
            gMVUpdatingFadeInput = #True
            SetGadgetText(#STR_MV_FADEIN, MVFadeStr(gMVAudioClips(fci)\fadeIn))
            SetGadgetText(#STR_MV_FADEOUT, MVFadeStr(gMVAudioClips(fci)\fadeOut))
            gMVUpdatingFadeInput = #False
          EndIf
          DrawMVTimeline()
        EndIf
      ElseIf gMVAudDragIdx >= 0
        SetMVTimelineCursor(#True)
        If Not gMVAudDragActive And Abs(mx - gMVAudDragStartX) > 6
          gMVAudDragActive = #True
        EndIf
        If gMVAudDragActive
          gMVAudDropSlot = ComputeMVAudioDropSlot(mx)
          DrawMVTimeline()
        EndIf
      ElseIf gMVScrollDrag And gMVTimelineMaxScroll > 0
        SetMVTimelineCursor(#False)
        Protected sbW.d = w - 16
        Protected ratio.d = (mx - 8 - gMVScrollDragOffset) / sbW
        gMVTimelineScrollX = ratio * (gMVTimelineMaxScroll + w * 0.2)
        If gMVTimelineScrollX < 0 : gMVTimelineScrollX = 0 : EndIf
        If gMVTimelineScrollX > gMVTimelineMaxScroll : gMVTimelineScrollX = gMVTimelineMaxScroll : EndIf
        DrawMVTimeline()
      ElseIf gMVDragIdx >= 0
        SetMVTimelineCursor(#True)
        If Not gMVDragActive And Abs(mx - gMVDragStartX) > 6
          gMVDragActive = #True
        EndIf
        If gMVDragActive
          If mx < 28 And gMVTimelineScrollX > 0
            gMVTimelineScrollX - 18
          ElseIf mx > w - 28 And gMVTimelineScrollX < gMVTimelineMaxScroll
            gMVTimelineScrollX + 18
          EndIf
          gMVDropSlot = ComputeMVDropSlot(mx)
          DrawMVTimeline()
        EndIf
      Else
        ; Audio clip hover & fade handle hover
        Protected newAudHov = -1
        Protected newFadeHov = 0
        Protected newFadeHovClip = -1
        If gMVAudioCount > 0 And my >= gMVAudTrackY And my <= gMVAudTrackY + gMVAudTrackH
          newAudHov = HitTestMVAudioClip(mx)
          If newAudHov >= 0 And Not gMVAudioClips(newAudHov)\loading And gMVAudioClips(newAudHov)\effDur > 0.0
            Protected hEff.d = gMVAudioClips(newAudHov)\effDur
            Protected hX.d = gMVAudioClips(newAudHov)\drawX
            Protected hW.d = gMVAudioClips(newAudHov)\drawW
            Protected chkInX.d = hX + (gMVAudioClips(newAudHov)\fadeIn / hEff) * hW
            Protected chkOutX.d = hX + hW - (gMVAudioClips(newAudHov)\fadeOut / hEff) * hW
            If chkInX < hX + 5 : chkInX = hX + 5 : EndIf
            If chkOutX > hX + hW - 5 : chkOutX = hX + hW - 5 : EndIf
            If Abs(mx - chkInX) <= 10 And Abs(my - (gMVAudTrackY + 7)) <= 12
              newFadeHov = 1 : newFadeHovClip = newAudHov
            ElseIf Abs(mx - chkOutX) <= 10 And Abs(my - (gMVAudTrackY + 7)) <= 12
              newFadeHov = 2 : newFadeHovClip = newAudHov
            EndIf
          EndIf
        EndIf
        If newAudHov <> gMVAudioHover Or newFadeHov <> gMVFadeHover Or newFadeHovClip <> gMVFadeHoverClip
          gMVAudioHover = newAudHov
          gMVFadeHover = newFadeHov
          gMVFadeHoverClip = newFadeHovClip
          DrawMVTimeline()
        EndIf
        
        Protected hov = HitTestMVTimeline(mx)
        If my <= 22 Or my >= gMVAudTrackY - 2 : hov = -1 : EndIf
        If hov <> gMVHoverClip
          gMVHoverClip = hov
          DrawMVTimeline()
        EndIf
        
        ; Normal pointer when hovering (grabbing hand appears while holding click)
        SetMVTimelineCursor(#False)
      EndIf
      
    Case #PB_EventType_MouseLeave
      SetMVTimelineCursor(#False)
      If gMVHoverClip <> -1 And gMVDragIdx = -1
        gMVHoverClip = -1
        DrawMVTimeline()
      EndIf
      If (gMVAudioHover <> -1 Or gMVFadeHover <> 0) And gMVFadeDrag = 0 And gMVAudDragIdx = -1
        gMVAudioHover = -1
        gMVFadeHover = 0
        gMVFadeHoverClip = -1
        DrawMVTimeline()
      EndIf
      
    Case #PB_EventType_LeftButtonDown
      If my >= h - 14 And gMVTimelineMaxScroll > 0
        gMVScrollDrag = #True
        gMVScrollDragOffset = 10
        ProcedureReturn
      EndIf
      ; Audio lane interaction (select clip, drag fade handles, drag-reorder, or add when empty)
      If my >= gMVAudTrackY And my <= gMVAudTrackY + gMVAudTrackH
        If gMVAudioCount = 0
          SelectMVAudioTrack()
          ProcedureReturn
        EndIf
        Protected audHit = HitTestMVAudioClip(mx)
        If audHit >= 0
          If (mods & #PB_Canvas_Shift) And gMVAudSelAnchor >= 0 And gMVAudSelAnchor < gMVAudioCount
            If audHit < gMVAudSelAnchor
              gMVAudSelStart = audHit
              gMVAudSelEnd = gMVAudSelAnchor
            Else
              gMVAudSelStart = gMVAudSelAnchor
              gMVAudSelEnd = audHit
            EndIf
            gMVAudioSelected = audHit
            UpdateMVAudioControls()
            SetGadgetColor(#TXT_STATUS_MERGE, #PB_Gadget_FrontColor, gColTextMuted)
            SetGadgetText(#TXT_STATUS_MERGE, "Selected " + Str(gMVAudSelEnd - gMVAudSelStart + 1) + " audio clip(s) (#" + Str(gMVAudSelStart + 1) + " - #" + Str(gMVAudSelEnd + 1) + ").")
            DrawMVTimeline()
            ProcedureReturn
          EndIf
          gMVAudSelAnchor = audHit
          gMVAudSelStart = audHit
          gMVAudSelEnd = audHit
          gMVAudioSelected = audHit
          UpdateMVAudioControls()
          If Not gMVAudioClips(audHit)\loading And gMVAudioClips(audHit)\effDur > 0.0 And gMVAudioClips(audHit)\drawW > 1.0
            Protected cEff.d = gMVAudioClips(audHit)\effDur
            Protected cXClick.d = gMVAudioClips(audHit)\drawX
            Protected cWClick.d = gMVAudioClips(audHit)\drawW
            Protected hInClick.d = cXClick + (gMVAudioClips(audHit)\fadeIn / cEff) * cWClick
            Protected hOutClick.d = cXClick + cWClick - (gMVAudioClips(audHit)\fadeOut / cEff) * cWClick
            If hInClick < cXClick + 5 : hInClick = cXClick + 5 : EndIf
            If hOutClick > cXClick + cWClick - 5 : hOutClick = cXClick + cWClick - 5 : EndIf
            If Abs(mx - hInClick) <= 12 And Abs(my - (gMVAudTrackY + 10)) <= 16
              gMVFadeDrag = 1
              gMVFadeDragClip = audHit
              SetMVTimelineCursor(#True)
              DrawMVTimeline()
              ProcedureReturn
            ElseIf Abs(mx - hOutClick) <= 12 And Abs(my - (gMVAudTrackY + 10)) <= 16
              gMVFadeDrag = 2
              gMVFadeDragClip = audHit
              SetMVTimelineCursor(#True)
              DrawMVTimeline()
              ProcedureReturn
            EndIf
          EndIf
          ; Start drag-reorder for audio clip
          gMVAudDragIdx = audHit
          gMVAudDragStartX = mx
          gMVAudDragActive = #False
          gMVAudDropSlot = audHit
          SetMVTimelineCursor(#True)
          DrawMVTimeline()
        EndIf
        ProcedureReturn
      EndIf
      If gFileCount = 0 : ProcedureReturn : EndIf
      If my > 22 And my < gMVAudTrackY
        Protected hit = HitTestMVTimeline(mx)
        If hit >= 0
          If (mods & #PB_Canvas_Shift) And gMVSelAnchor >= 0 And gMVSelAnchor < gFileCount
            If hit < gMVSelAnchor
              gMVSelStart = hit
              gMVSelEnd = gMVSelAnchor
            Else
              gMVSelStart = gMVSelAnchor
              gMVSelEnd = hit
            EndIf
            FluentTableSetSelected(#LIST_VIDEOS, hit)
            SetGadgetColor(#TXT_STATUS_MERGE, #PB_Gadget_FrontColor, gColTextMuted)
            SetGadgetText(#TXT_STATUS_MERGE, "Selected " + Str(gMVSelEnd - gMVSelStart + 1) + " video(s) (#" + Str(gMVSelStart + 1) + " - #" + Str(gMVSelEnd + 1) + ").")
            DrawMVTimeline()
            ProcedureReturn
          EndIf
          gMVSelAnchor = hit
          gMVSelStart = hit
          gMVSelEnd = hit
          FluentTableSetSelected(#LIST_VIDEOS, hit)
          gMVDragIdx = hit
          gMVDragStartX = mx
          gMVDragActive = #False
          gMVDropSlot = hit
          SetMVTimelineCursor(#True)
          DrawMVTimeline()
        EndIf
      EndIf
      
    Case #PB_EventType_LeftButtonUp
      gMVScrollDrag = #False
      SetMVTimelineCursor(#False)
      If gMVFadeDrag > 0
        gMVFadeDrag = 0
        gMVFadeDragClip = -1
        DrawMVTimeline()
        ProcedureReturn
      EndIf
      If gMVAudDragIdx >= 0
        If gMVAudDragActive And gMVAudDropSlot >= 0
          Protected audTarget = gMVAudDropSlot
          If audTarget > gMVAudDragIdx : audTarget - 1 : EndIf
          If audTarget >= 0 And audTarget < gMVAudioCount And audTarget <> gMVAudDragIdx
            Protected movedAud.MVAudioClip
            movedAud = gMVAudioClips(gMVAudDragIdx)
            Protected ak
            If audTarget < gMVAudDragIdx
              For ak = gMVAudDragIdx To audTarget + 1 Step -1
                gMVAudioClips(ak) = gMVAudioClips(ak - 1)
              Next
            Else
              For ak = gMVAudDragIdx To audTarget - 1
                gMVAudioClips(ak) = gMVAudioClips(ak + 1)
              Next
            EndIf
            gMVAudioClips(audTarget) = movedAud
            gMVAudioSelected = audTarget
            gMVAudSelAnchor = audTarget
            gMVAudSelStart = audTarget
            gMVAudSelEnd = audTarget
            UpdateMVAudioControls()
            SetGadgetColor(#TXT_STATUS_MERGE, #PB_Gadget_FrontColor, gColTextMuted)
            SetGadgetText(#TXT_STATUS_MERGE, "Moved audio '" + GetFilePart(movedAud\path) + "' to position #" + Str(audTarget + 1) + ".")
          EndIf
        EndIf
        gMVAudDragIdx = -1
        gMVAudDragActive = #False
        gMVAudDropSlot = -1
        DrawMVTimeline()
        ProcedureReturn
      EndIf
      If gMVDragActive And gMVDragIdx >= 0 And gMVDropSlot >= 0
        Protected targetIdx = gMVDropSlot
        If targetIdx > gMVDragIdx : targetIdx - 1 : EndIf
        If targetIdx >= 0 And targetIdx < gFileCount And targetIdx <> gMVDragIdx
          Protected movedFile.s = gFiles(gMVDragIdx)
          Protected k
          If targetIdx < gMVDragIdx
            For k = gMVDragIdx To targetIdx + 1 Step -1
              gFiles(k) = gFiles(k - 1)
            Next
          Else
            For k = gMVDragIdx To targetIdx - 1
              gFiles(k) = gFiles(k + 1)
            Next
          EndIf
          gFiles(targetIdx) = movedFile
          gMVSelAnchor = targetIdx
          gMVSelStart = targetIdx
          gMVSelEnd = targetIdx
          ResetSortButton()
          RebuildList()
          FluentTableSetSelected(#LIST_VIDEOS, targetIdx)
          SetGadgetColor(#TXT_STATUS_MERGE, #PB_Gadget_FrontColor, gColTextMuted)
          SetGadgetText(#TXT_STATUS_MERGE, "Moved '" + GetFilePart(movedFile) + "' to position #" + Str(targetIdx + 1) + ".")
        EndIf
      EndIf
      gMVDragIdx = -1
      gMVDragActive = #False
      gMVDropSlot = -1
      DrawMVTimeline()
      
    Case #PB_EventType_LeftDoubleClick
      If my >= gMVAudTrackY And my <= gMVAudTrackY + gMVAudTrackH
        If gMVAudioCount > 0
          Protected audDbl = HitTestMVAudioClip(mx)
          If audDbl >= 0
            gMVAudioSelected = audDbl
            UpdateMVAudioControls()
            DrawMVTimeline()
            If FileSize(gMVAudioClips(audDbl)\path) > 0
              RunProgram(gMVAudioClips(audDbl)\path, "", "")
            EndIf
          EndIf
        EndIf
      ElseIf my > 22 And my < gMVAudTrackY
        Protected dblHit = HitTestMVTimeline(mx)
        If dblHit >= 0
          gMVSelAnchor = dblHit
          gMVSelStart = dblHit
          gMVSelEnd = dblHit
          FluentTableSetSelected(#LIST_VIDEOS, dblHit)
          If FileSize(gFiles(dblHit)) > 0 : RunProgram(gFiles(dblHit), "", "") : EndIf
        EndIf
      EndIf
      
    Case #PB_EventType_MouseWheel
      If gMVTimelineMaxScroll > 0
        Protected delta = GetGadgetAttribute(#CANVAS_MV_TIMELINE, #PB_Canvas_WheelDelta)
        gMVTimelineScrollX - delta * 48
        If gMVTimelineScrollX < 0 : gMVTimelineScrollX = 0 : EndIf
        If gMVTimelineScrollX > gMVTimelineMaxScroll : gMVTimelineScrollX = gMVTimelineMaxScroll : EndIf
        DrawMVTimeline()
      EndIf
  EndSelect
EndProcedure

Global gMVViewHover = -1 ; -1=none, 0=List, 1=Timeline, 2=Both

Procedure DrawMVViewSwitcher()
  If Not IsGadget(#BTN_MV_VIEW) : ProcedureReturn : EndIf
  Protected w = GadgetWidth(#BTN_MV_VIEW)
  Protected h = GadgetHeight(#BTN_MV_VIEW)
  If w <= 0 Or h <= 0 : ProcedureReturn : EndIf
  
  Protected pw, ph
  GetCanvasPixelSize(#BTN_MV_VIEW, @pw, @ph)
  Protected buf = CreateImage(#PB_Any, pw, ph, 24, gColCanvas)
  If Not buf : ProcedureReturn : EndIf
  
  Protected activeSeg = 2 ; Both (mode 0)
  If gMVViewMode = 2 : activeSeg = 0 ; List
  ElseIf gMVViewMode = 1 : activeSeg = 1 : EndIf ; Timeline
  
  Protected segW.d = (w - 6) / 3.0
  Protected i
  
  If StartVectorDrawing(ImageVectorOutput(buf))
    VectorSourceColor(VCol(gColCanvas))
    AddPathBox(0, 0, pw, ph)
    FillPath()
    ScaleCoordinates(pw / (w * 1.0), ph / (h * 1.0))
    
    ; Outer track pill
    AddRoundRectPath(0.5, 0.5, w - 1, h - 1, 7)
    VectorSourceColor(VCol(gColSurfaceSub))
    FillPath(#PB_Path_Preserve)
    VectorSourceColor(VCol(gColBorder))
    StrokePath(1)
    
    ; Hover highlight
    If gMVViewHover >= 0 And gMVViewHover <> activeSeg
      AddRoundRectPath(3 + gMVViewHover * segW, 3, segW, h - 6, 5)
      VectorSourceColor(VCol(gColSurfaceHover))
      FillPath()
    EndIf
    
    ; Active segment pill
    AddRoundRectPath(3 + activeSeg * segW, 3, segW, h - 6, 5)
    VectorSourceColor(VCol(gColPrimary))
    FillPath()
    
    StopVectorDrawing()
  EndIf
  
  If StartDrawing(ImageOutput(buf))
    DrawingMode(#PB_2DDrawing_Transparent)
    DrawingFont(FontID(gFontBodySm))
    Protected labels.s = "List|Timeline|Both"
    For i = 0 To 2
      Protected lbl.s = StringField(labels, i + 1, "|")
      Protected col = gColTextMuted
      If i = activeSeg : col = #White
      ElseIf i = gMVViewHover : col = gColText : EndIf
      Protected sx = DesktopScaledX(Int(3 + i * segW))
      Protected sw = DesktopScaledX(Int(segW))
      DrawText(sx + (sw - TextWidth(lbl)) / 2, (ph - TextHeight(lbl)) / 2, lbl, col)
    Next
    StopDrawing()
  EndIf
  
  If StartDrawing(CanvasOutput(#BTN_MV_VIEW))
    DrawImage(ImageID(buf), 0, 0)
    StopDrawing()
  EndIf
  FreeImage(buf)
EndProcedure

Procedure SetMVViewMode(mode)
  If mode < 0 Or mode > 2 : ProcedureReturn : EndIf
  gMVViewMode = mode
  Protected cw = GadgetWidth(#CANVAS_MV_TIMELINE)
  If cw < 696 : cw = 696 : EndIf
  Protected listH = 136, timeH = 198, totalH = 342
  If IsGadget(gCardMVMain)
    Protected innerH = GadgetHeight(gCardMVMain)
    If innerH >= 386
      totalH = innerH - 44
      listH = Int(totalH * 0.40)
      If listH < 136 : listH = 136 : EndIf
      timeH = totalH - listH - 8
      If timeH < 198 : timeH = 198 : listH = totalH - timeH - 8 : EndIf
    EndIf
    cw = GadgetWidth(gCardMVMain) - 18
    If cw < 696 : cw = 696 : EndIf
  EndIf
  Select gMVViewMode
    Case 0 ; Both (List + Timeline)
      HideGadget(#LIST_VIDEOS, #False)
      HideGadget(#CANVAS_MV_TIMELINE, #False)
      ResizeGadget(#LIST_VIDEOS, 12, 42, cw, listH)
      ResizeGadget(#CANVAS_MV_TIMELINE, 12, 42 + listH + 8, cw, timeH)
    Case 1 ; Timeline Only
      HideGadget(#LIST_VIDEOS, #True)
      HideGadget(#CANVAS_MV_TIMELINE, #False)
      ResizeGadget(#CANVAS_MV_TIMELINE, 12, 42, cw, totalH)
    Case 2 ; List Only
      HideGadget(#CANVAS_MV_TIMELINE, #True)
      HideGadget(#LIST_VIDEOS, #False)
      ResizeGadget(#LIST_VIDEOS, 12, 42, cw, totalH)
  EndSelect
  DrawMVViewSwitcher()
  DrawFluentTable(#LIST_VIDEOS)
  DrawMVTimeline()
EndProcedure

Procedure HandleMVViewSwitcherEvent(evType)
  If Not IsGadget(#BTN_MV_VIEW) : ProcedureReturn : EndIf
  Protected w = GadgetWidth(#BTN_MV_VIEW)
  Protected mx = DesktopUnscaledX(GetGadgetAttribute(#BTN_MV_VIEW, #PB_Canvas_MouseX))
  Protected segW.d = (w - 6) / 3.0
  Protected seg = Int((mx - 3) / segW)
  If seg < 0 : seg = 0 : EndIf
  If seg > 2 : seg = 2 : EndIf
  
  Select evType
    Case #PB_EventType_MouseMove
      If gMVViewHover <> seg
        gMVViewHover = seg
        DrawMVViewSwitcher()
      EndIf
    Case #PB_EventType_MouseLeave
      If gMVViewHover <> -1
        gMVViewHover = -1
        DrawMVViewSwitcher()
      EndIf
    Case #PB_EventType_LeftButtonDown
      If seg = 0 : SetMVViewMode(2) ; List
      ElseIf seg = 1 : SetMVViewMode(1) ; Timeline
      Else : SetMVViewMode(0) : EndIf ; Both
  EndSelect
EndProcedure

Procedure ScrollMVTimelineToClip(idx)
  If gMVViewMode = 2 Or Not IsGadget(#CANVAS_MV_TIMELINE) : ProcedureReturn : EndIf
  If idx < 0 Or idx >= gFileCount : ProcedureReturn : EndIf
  If ArraySize(gMVClipX()) < idx Or ArraySize(gMVClipW()) < idx : ProcedureReturn : EndIf
  Protected w = GadgetWidth(#CANVAS_MV_TIMELINE)
  If w <= 0 : ProcedureReturn : EndIf
  Protected padX.d = 12.0
  Protected cx.d = gMVClipX(idx)
  Protected cw.d = gMVClipW(idx)
  If cx - gMVTimelineScrollX < padX
    gMVTimelineScrollX = cx - padX
  ElseIf cx + cw - gMVTimelineScrollX > w - padX
    gMVTimelineScrollX = cx + cw - w + padX
  EndIf
  If gMVTimelineScrollX < 0 : gMVTimelineScrollX = 0 : EndIf
  If gMVTimelineScrollX > gMVTimelineMaxScroll : gMVTimelineScrollX = gMVTimelineMaxScroll : EndIf
EndProcedure

Procedure ToggleMVViewMode()
  SetMVViewMode((gMVViewMode + 1) % 3)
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
  QueueMVProbe()
  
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
  QueueMVProbe()
  SetFluentButtonDisabled(#BTN_MERGE, #False)
  SetGadgetText(#TXT_STATUS_MERGE, "Loaded 1 video file. Click Start Merge.")
EndProcedure

Procedure OnMVModeChange()
  StopMVProbe()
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
  gMVTimelineScrollX = 0
  QueueMVProbe()
  UpdateMVSummary()
  DrawMVTimeline()
EndProcedure

Procedure LoadMVInput()
  Protected mode = GetGadgetState(#COMBO_MV_MODE)
  Protected path.s, count = 0
  Protected NewList selectedFiles.s()
  Protected filter.s = "Video Files (*.mp4;*.m4v;*.mov;*.mkv)|*.mp4;*.m4v;*.mov;*.mkv|All (*.*)|*.*"
  
  If mode = 0
    path = OpenFileRequester("Select Video File", GetTabLastDir("merge_video"), filter, 0)
    If path = "" : ProcedureReturn : EndIf
    If IsVideoMergeSupported(path)
      SaveTabLastDir("merge_video", path)
      LoadMVSingleFile(path)
    Else
      MessageRequester("Alzara Vision", "Unsupported video format: " + GetFilePart(path))
    EndIf
  ElseIf mode = 1
    path = PathRequester("Select folder with MP4 parts", GetTabLastDir("merge_video"))
    If path = "" : ProcedureReturn : EndIf
    SaveTabLastDir("merge_video", path)
    ScanFolder(path)
  Else
    path = OpenFileRequester("Select Video Files", GetTabLastDir("merge_video"), filter, 0, #PB_Requester_MultiSelection)
    While path <> ""
      If IsVideoMergeSupported(path)
        AddElement(selectedFiles())
        selectedFiles() = path
        count + 1
      EndIf
      path = NextSelectedFileName()
    Wend
    If count = 0 : ProcedureReturn : EndIf
    SaveTabLastDir("merge_video", selectedFiles())
    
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
    QueueMVProbe()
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
  QueueMVProbe()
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
  ScrollMVTimelineToClip(sel - 1)
  DrawMVTimeline()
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
  ScrollMVTimelineToClip(sel + 1)
  DrawMVTimeline()
  ResetSortButton()
EndProcedure

Procedure RemoveSelectedItem()
  Protected rStart = -1, rEnd = -1
  If gMVSelStart >= 0 And gMVSelEnd >= gMVSelStart And gMVSelStart < gFileCount
    rStart = gMVSelStart
    rEnd = gMVSelEnd
    If rEnd >= gFileCount : rEnd = gFileCount - 1 : EndIf
  Else
    Protected sel = FluentTableGetSelected(#LIST_VIDEOS)
    If sel >= 0 And sel < gFileCount
      rStart = sel
      rEnd = sel
    EndIf
  EndIf
  If rStart < 0 : ProcedureReturn : EndIf
  
  Protected removeCount = rEnd - rStart + 1
  Protected i
  For i = rStart To gFileCount - 1 - removeCount
    gFiles(i) = gFiles(i + removeCount)
  Next
  gFileCount - removeCount
  If gFileCount > 0 : ReDim gFiles(gFileCount - 1) : Else : ReDim gFiles(0) : EndIf
  
  If gFileCount > 0
    Protected newSel = rStart
    If newSel >= gFileCount : newSel = gFileCount - 1 : EndIf
    gMVSelAnchor = newSel
    gMVSelStart = newSel
    gMVSelEnd = newSel
  Else
    gMVSelAnchor = -1
    gMVSelStart = -1
    gMVSelEnd = -1
  EndIf
  
  RebuildList()
  QueueMVProbe()
  If gFileCount > 0
    FluentTableSetSelected(#LIST_VIDEOS, gMVSelStart)
  EndIf
  If gFileCount = 0
    SetFluentButtonDisabled(#BTN_MERGE, #True)
    SetGadgetText(#TXT_STATUS_MERGE, "List is empty.")
  ElseIf removeCount > 1
    SetGadgetText(#TXT_STATUS_MERGE, "Removed " + Str(removeCount) + " file(s). " + Str(gFileCount) + " remaining.")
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
  
  Protected ffArgs.s
  Protected muteVideo.b = Bool(GetFluentState(#CHK_MV_MUTE) = #PB_Checkbox_Checked)
  Protected validAudioCount = 0
  Protected aiM
  For aiM = 0 To gMVAudioCount - 1
    If gMVAudioClips(aiM)\path <> "" And FileSize(gMVAudioClips(aiM)\path) > 0
      validAudioCount + 1
    EndIf
  Next
  
  If validAudioCount > 0
    ; Check whether any input video clip has an audio stream
    Protected videoHasAudio.b = #False
    Protected vi
    For vi = 0 To gFileCount - 1
      If FindMapElement(gMVClips(), gFiles(vi)) And gMVClips()\hasAudio
        videoHasAudio = #True
        Break
      EndIf
    Next
    
    ffArgs = "-y -f concat -safe 0 -i " + Chr(34) + listFile + Chr(34)
    Protected fc.s = ""
    Protected concatLabels.s = ""
    Protected audInputIdx = 1
    
    For aiM = 0 To gMVAudioCount - 1
      If gMVAudioClips(aiM)\path <> "" And FileSize(gMVAudioClips(aiM)\path) > 0
        ClampMVClipFades(aiM)
        ffArgs + " -i " + Chr(34) + gMVAudioClips(aiM)\path + Chr(34)
        
        Protected effAudioDur.d = GetMVAudioClipEffectiveDuration(aiM)
        Protected fadeFilter.s = ""
        If gMVAudioClips(aiM)\fadeIn > 0.0
          fadeFilter + "afade=t=in:st=0:d=" + MVFFmpegNum(gMVAudioClips(aiM)\fadeIn)
        EndIf
        If gMVAudioClips(aiM)\fadeOut > 0.0 And effAudioDur > 0.0
          Protected fadeOutSt.d = effAudioDur - gMVAudioClips(aiM)\fadeOut
          If fadeOutSt < 0.0 : fadeOutSt = 0.0 : EndIf
          If fadeFilter <> "" : fadeFilter + "," : EndIf
          fadeFilter + "afade=t=out:st=" + MVFFmpegNum(fadeOutSt) + ":d=" + MVFFmpegNum(gMVAudioClips(aiM)\fadeOut)
        EndIf
        
        If validAudioCount > 1
          Protected lblAud.s = "[aud" + Str(audInputIdx) + "]"
          If fc <> "" : fc + ";" : EndIf
          fc + "[" + Str(audInputIdx) + ":a]aresample=44100,aformat=channel_layouts=stereo"
          If fadeFilter <> "" : fc + "," + fadeFilter : EndIf
          fc + lblAud
          concatLabels + lblAud
        Else
          If fadeFilter <> ""
            fc = "[1:a]" + fadeFilter + "[bg]"
          Else
            fc = "[1:a]anull[bg]"
          EndIf
        EndIf
        audInputIdx + 1
      EndIf
    Next
    
    If validAudioCount > 1
      fc + ";" + concatLabels + "concat=n=" + Str(validAudioCount) + ":v=0:a=1[bg]"
    EndIf
    
    If muteVideo Or Not videoHasAudio
      ; Replace original audio with sequential audio track(s)
      ffArgs + " -filter_complex " + Chr(34) + fc + Chr(34) + " -map 0:v:0 -map " + Chr(34) + "[bg]" + Chr(34) + " -c:v copy -c:a aac -b:a 192k -shortest"
    Else
      ; Mix original video audio + sequential audio track(s)
      fc + ";[0:a][bg]amix=inputs=2:duration=first:dropout_transition=0[aout]"
      ffArgs + " -filter_complex " + Chr(34) + fc + Chr(34) + " -map 0:v:0 -map " + Chr(34) + "[aout]" + Chr(34) + " -c:v copy -c:a aac -b:a 192k"
    EndIf
    ffArgs + " -progress pipe:1 " + Chr(34) + savePath + Chr(34)
  ElseIf muteVideo
    ; Silent output (no audio stream)
    ffArgs = "-y -f concat -safe 0 -i " + Chr(34) + listFile + Chr(34) + " -c:v copy -an -progress pipe:1 " + Chr(34) + savePath + Chr(34)
  Else
    ; Fast lossless merge (default)
    ffArgs = "-y -f concat -safe 0 -i " + Chr(34) + listFile + Chr(34) + " -c copy -progress pipe:1 " + Chr(34) + savePath + Chr(34)
  EndIf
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
