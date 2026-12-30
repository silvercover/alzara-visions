; ======================================================================
; Module : MergeAudio.pb
; Version: 2.0
; Purpose: Merge multiple audio files with timeline, waveform,
;          Shift+Click range selection, drag-and-drop reorder,
;          and List / Timeline / Both view modes.
; Backend: ffmpeg.exe
; ======================================================================

Global Dim gMAFiles.s(0)
Global gMAFileCount = 0
Global gMASourceFolder.s = ""
Global gMALastSavePath.s = ""
Global gMACancelled = #False
Global gMASortAscending = #True

; --- Timeline & Waveform Clip Metadata State ---
#MA_WAVE_SAMPLES = 400
#MA_SILENCE_PREFIX = "__ALZARA_SILENCE__:"

Structure MAClipInfo
  durationSec.d
  fadeIn.d
  fadeOut.d
  probed.b
  loading.b
  isSilence.b
  waveCount.i
  wave.f[#MA_WAVE_SAMPLES]
EndStructure

Global NewMap gMAClips.MAClipInfo()
Global gMAViewMode = 0 ; 0 = Both, 1 = Timeline, 2 = List
Global gMAViewHover = -1 ; -1 = none, 0 = List, 1 = Timeline, 2 = Both
Global gMATimelineScrollX.d = 0
Global gMATimelineMaxScroll.d = 0
Global gMAHoverClip = -1
Global gMADragIdx = -1
Global gMADragStartX = 0
Global gMADragActive = #False
Global gMADropSlot = -1
Global gMAScrollDrag = #False
Global gMAScrollDragOffset.d = 0
Global Dim gMAClipX.d(0)
Global Dim gMAClipW.d(0)

; --- Selection State (Shift+Click range) ---
Global gMASelAnchor = -1
Global gMASelStart = -1
Global gMASelEnd = -1

; --- Fade In/Out State ---
Global gMAFadeDrag.i = 0       ; 0=none, 1=fade in, 2=fade out
Global gMAFadeDragClip.i = -1
Global gMAFadeHover.i = 0      ; 0=none, 1=fade in, 2=fade out
Global gMAFadeHoverClip.i = -1
Global gMAUpdatingFadeInput.b = #False
Global gMATrackY.d = 0
Global gMATrackH.d = 0

; --- Silence Clip State ---
Global gMASilenceNextId = 1
Global gMASilenceResizeSide.i = 0   ; 0=none, 1=left, 2=right
Global gMASilenceResizeClip.i = -1
Global gMASilenceResizeStartX.i = 0
Global gMASilenceResizeStartDur.d = 0.0
Global gMASilenceResizePxPerSec.d = 40.0
Global gMASilenceHoverSide.i = 0
Global gMASilenceHoverClip.i = -1

; --- Cursor State ---
Global gMAGrabCursorActive.b = #False
Global gMACursorType.i = #PB_Cursor_Default

; --- Async Probe State ---
Global gMAProbeProc.i = 0
Global gMAProbePath.s = ""
Global gMAProbeRawFile.s = ""
Global gMAProbeErrFile.s = ""
Global gMAProbeTimerActive.b = #False
Global gMAProbeSeq.i = 0

Declare DrawMATimeline()
Declare QueueMAProbe()
Declare StopMAProbe()
Declare StartMAProbeNext()
Declare DrawMAViewSwitcher()
Declare SetMAViewMode(mode)
Declare ClampMAClipFades(idx)
Declare UpdateMAFadeControls()
Declare AddMASilenceClip()
Declare EditMASilenceClip(idx)
Declare.s FormatMASilenceMs(sec.d)
Declare.s MAClipDisplayName(filePath.s)
Declare ScrollMATimelineToClip(idx)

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
Procedure UpdateAudioSortButton()
  If gMASortAscending
    gFluentBtns(Str(#BTN_MA_SORT_AZ))\text = "Sort A-Z"
  Else
    gFluentBtns(Str(#BTN_MA_SORT_AZ))\text = "Sort Z-A"
  EndIf
  DrawFluentButton(#BTN_MA_SORT_AZ)
EndProcedure

Procedure ResetAudioSortButton()
  gMASortAscending = #True
  If FindMapElement(gFluentBtns(), Str(#BTN_MA_SORT_AZ))
    gFluentBtns()\text = "Sort A-Z"
    DrawFluentButton(#BTN_MA_SORT_AZ)
  EndIf
EndProcedure

Procedure IsMASilenceClip(filePath.s)
  If Left(filePath, Len(#MA_SILENCE_PREFIX)) = #MA_SILENCE_PREFIX
    ProcedureReturn #True
  EndIf
  ProcedureReturn #False
EndProcedure

Procedure.s FormatMASilenceMs(sec.d)
  Protected ms.q = Int(Round(sec * 1000.0, #PB_Round_Nearest))
  If ms < 0 : ms = 0 : EndIf
  ProcedureReturn Str(ms) + " ms"
EndProcedure

Procedure.s MAClipDisplayName(filePath.s)
  If IsMASilenceClip(filePath)
    Protected dur.d = 0.0
    If FindMapElement(gMAClips(), filePath)
      dur = gMAClips()\durationSec
    EndIf
    ProcedureReturn "Silence (" + FormatMASilenceMs(dur) + ")"
  EndIf
  ProcedureReturn GetFilePart(filePath)
EndProcedure

Procedure.s MAClipMetaStr(filePath.s)
  If IsMASilenceClip(filePath)
    Protected sDur.d = 0.0
    If FindMapElement(gMAClips(), filePath)
      sDur = gMAClips()\durationSec
    EndIf
    ProcedureReturn FormatMASilenceMs(sDur) + "  •  Silence"
  EndIf
  Protected fSize.q = FileSize(filePath)
  If FindMapElement(gMAClips(), filePath) And gMAClips()\durationSec > 0.0
    ProcedureReturn FormatMVDuration(gMAClips()\durationSec) + "  •  " + FileSizeStr(fSize)
  EndIf
  ProcedureReturn FileSizeStr(fSize)
EndProcedure

Procedure UpdateMASummary()
  If Not IsGadget(#TXT_MA_SUMMARY) : ProcedureReturn : EndIf
  Protected i, totalBytes.q = 0, fSize.q
  Protected totalDur.d = 0.0, durCount = 0
  Protected silCount = 0
  For i = 0 To gMAFileCount - 1
    If IsMASilenceClip(gMAFiles(i))
      silCount + 1
    Else
      fSize = FileSize(gMAFiles(i))
      If fSize > 0 : totalBytes + fSize : EndIf
    EndIf
    If FindMapElement(gMAClips(), gMAFiles(i)) And gMAClips()\durationSec > 0.0
      totalDur + gMAClips()\durationSec
      durCount + 1
    EndIf
  Next
  Protected label.s = Str(gMAFileCount - silCount) + " file(s)"
  If silCount > 0 : label + " + " + Str(silCount) + " silence" : EndIf
  If gMAFileCount = 0
    SetGadgetText(#TXT_MA_SUMMARY, "0 files")
  ElseIf durCount > 0
    SetGadgetText(#TXT_MA_SUMMARY, label + " • " + FormatMVDuration(totalDur) + " (" + FileSizeStr(totalBytes) + ")")
  Else
    SetGadgetText(#TXT_MA_SUMMARY, label + " (" + FileSizeStr(totalBytes) + ")")
  EndIf
EndProcedure

Procedure RebuildAudioList()
  Protected i
  FluentTableClear(#LIST_MA_FILES)
  For i = 0 To gMAFileCount - 1
    FluentTableAddRow(#LIST_MA_FILES, Str(i + 1), MAClipDisplayName(gMAFiles(i)), MAClipMetaStr(gMAFiles(i)))
  Next
  DrawFluentTable(#LIST_MA_FILES)
  UpdateMASummary()
  DrawMATimeline()
EndProcedure

Procedure SwapAudioListItems(idxA, idxB)
  If idxA < 0 Or idxA >= gMAFileCount : ProcedureReturn : EndIf
  If idxB < 0 Or idxB >= gMAFileCount : ProcedureReturn : EndIf
  FluentTableSetCell(#LIST_MA_FILES, idxA, 1, MAClipDisplayName(gMAFiles(idxA)))
  FluentTableSetCell(#LIST_MA_FILES, idxA, 2, MAClipMetaStr(gMAFiles(idxA)))
  FluentTableSetCell(#LIST_MA_FILES, idxB, 1, MAClipDisplayName(gMAFiles(idxB)))
  FluentTableSetCell(#LIST_MA_FILES, idxB, 2, MAClipMetaStr(gMAFiles(idxB)))
  DrawMATimeline()
EndProcedure

; =====================================================================
; Async Audio Probing (Duration & Peak Waveform)
; =====================================================================
Procedure StopMAProbe()
  If gMAProbeProc
    If ProgramRunning(gMAProbeProc) : KillProgram(gMAProbeProc) : EndIf
    CloseProgram(gMAProbeProc)
    gMAProbeProc = 0
  EndIf
  If gMAProbeRawFile <> "" And FileSize(gMAProbeRawFile) >= 0
    DeleteFile(gMAProbeRawFile)
  EndIf
  If gMAProbeErrFile <> "" And FileSize(gMAProbeErrFile) >= 0
    DeleteFile(gMAProbeErrFile)
  EndIf
  gMAProbePath = ""
  gMAProbeRawFile = ""
  gMAProbeErrFile = ""
  If gMAProbeTimerActive
    RemoveWindowTimer(#WIN_MAIN, #TIMER_MA_PROBE)
    gMAProbeTimerActive = #False
  EndIf
EndProcedure

Procedure StartMAProbeNext()
  If gMAProbeProc : ProcedureReturn : EndIf
  If gFFmpegPath = "" Or FileSize(gFFmpegPath) <= 0
    If gMAProbeTimerActive
      RemoveWindowTimer(#WIN_MAIN, #TIMER_MA_PROBE)
      gMAProbeTimerActive = #False
    EndIf
    ProcedureReturn
  EndIf
  
  Protected i, targetPath.s = ""
  For i = 0 To gMAFileCount - 1
    If Not IsMASilenceClip(gMAFiles(i)) And FindMapElement(gMAClips(), gMAFiles(i)) And gMAClips()\probed = #False
      targetPath = gMAFiles(i)
      Break
    EndIf
  Next
  
  If targetPath = ""
    If gMAProbeTimerActive
      RemoveWindowTimer(#WIN_MAIN, #TIMER_MA_PROBE)
      gMAProbeTimerActive = #False
    EndIf
    ProcedureReturn
  EndIf
  
  gMAProbeSeq + 1
  gMAProbePath = targetPath
  gMAProbeRawFile = gTempDir + "alzara_ma_aud_" + Str(gMAProbeSeq) + ".pcm"
  gMAProbeErrFile = gTempDir + "alzara_ma_err_" + Str(gMAProbeSeq) + ".txt"
  If FileSize(gMAProbeRawFile) >= 0 : DeleteFile(gMAProbeRawFile) : EndIf
  If FileSize(gMAProbeErrFile) >= 0 : DeleteFile(gMAProbeErrFile) : EndIf
  
  If FindMapElement(gMAClips(), targetPath)
    gMAClips()\loading = #True
    gMAClips()\waveCount = 0
  EndIf
  DrawMATimeline()
  
  Protected ffCmd.s = Chr(34) + gFFmpegPath + Chr(34) + " -hide_banner -y -i " + Chr(34) + targetPath + Chr(34) + " -vn -ac 1 -ar 1000 -f s16le " + Chr(34) + gMAProbeRawFile + Chr(34) + " 2>" + Chr(34) + gMAProbeErrFile + Chr(34)
  gMAProbeProc = RunProgram("cmd.exe", "/c " + Chr(34) + ffCmd + Chr(34), gTempDir, #PB_Program_Open | #PB_Program_Hide)
  If gMAProbeProc = 0
    If FindMapElement(gMAClips(), targetPath)
      gMAClips()\loading = #False
      gMAClips()\probed = #True
    EndIf
    gMAProbePath = ""
    StartMAProbeNext()
  EndIf
EndProcedure

Procedure ClampMAClipFades(idx)
  If idx < 0 Or idx >= gMAFileCount : ProcedureReturn : EndIf
  If Not FindMapElement(gMAClips(), gMAFiles(idx)) : ProcedureReturn : EndIf
  Protected dur.d = gMAClips()\durationSec
  If gMAClips()\fadeIn < 0.0 : gMAClips()\fadeIn = 0.0 : EndIf
  If gMAClips()\fadeOut < 0.0 : gMAClips()\fadeOut = 0.0 : EndIf
  If dur > 0.0
    If gMAClips()\fadeIn > dur : gMAClips()\fadeIn = dur : EndIf
    If gMAClips()\fadeOut > dur : gMAClips()\fadeOut = dur : EndIf
    If gMAClips()\fadeIn + gMAClips()\fadeOut > dur
      Protected remain.d = dur - gMAClips()\fadeIn
      If remain < 0.0 : remain = 0.0 : EndIf
      gMAClips()\fadeOut = remain
    EndIf
  EndIf
EndProcedure

Procedure UpdateMAFadeControls()
  If Not IsGadget(#STR_MA_FADEIN) : ProcedureReturn : EndIf
  Protected sel = FluentTableGetSelected(#LIST_MA_FILES)
  Protected multiSel = Bool(gMASelStart >= 0 And gMASelEnd > gMASelStart And gMASelStart < gMAFileCount)
  Protected isSil = Bool(sel >= 0 And sel < gMAFileCount And IsMASilenceClip(gMAFiles(sel)))
  Protected hasSel = Bool(sel >= 0 And sel < gMAFileCount And Not multiSel And Not isSil)
  
  DisableGadget(#STR_MA_FADEIN, Bool(Not hasSel))
  DisableGadget(#STR_MA_FADEOUT, Bool(Not hasSel))
  
  If hasSel And FindMapElement(gMAClips(), gMAFiles(sel))
    gMAUpdatingFadeInput = #True
    SetGadgetText(#STR_MA_FADEIN, MVFadeStr(gMAClips()\fadeIn))
    SetGadgetText(#STR_MA_FADEOUT, MVFadeStr(gMAClips()\fadeOut))
    gMAUpdatingFadeInput = #False
  Else
    gMAUpdatingFadeInput = #True
    SetGadgetText(#STR_MA_FADEIN, "0.0")
    SetGadgetText(#STR_MA_FADEOUT, "0.0")
    gMAUpdatingFadeInput = #False
  EndIf
EndProcedure

Procedure OnMAFadeInputChange(isFadeIn.b, normalize.b)
  If gMAUpdatingFadeInput : ProcedureReturn : EndIf
  Protected sel = FluentTableGetSelected(#LIST_MA_FILES)
  If sel < 0 Or sel >= gMAFileCount : ProcedureReturn : EndIf
  If Not FindMapElement(gMAClips(), gMAFiles(sel)) : ProcedureReturn : EndIf
  Protected txt.s
  If isFadeIn
    txt = Trim(GetGadgetText(#STR_MA_FADEIN))
  Else
    txt = Trim(GetGadgetText(#STR_MA_FADEOUT))
  EndIf
  txt = ReplaceString(txt, ",", ".")
  Protected v.d = ValD(txt)
  If v < 0.0 : v = 0.0 : EndIf
  If isFadeIn
    gMAClips(gMAFiles(sel))\fadeIn = v
  Else
    gMAClips(gMAFiles(sel))\fadeOut = v
  EndIf
  ClampMAClipFades(sel)
  If normalize
    gMAUpdatingFadeInput = #True
    SetGadgetText(#STR_MA_FADEIN, MVFadeStr(gMAClips(gMAFiles(sel))\fadeIn))
    SetGadgetText(#STR_MA_FADEOUT, MVFadeStr(gMAClips(gMAFiles(sel))\fadeOut))
    gMAUpdatingFadeInput = #False
  EndIf
  DrawMATimeline()
EndProcedure

Procedure QueueMAProbe()
  Protected i
  Protected NewMap active.b()
  For i = 0 To gMAFileCount - 1
    active(gMAFiles(i)) = #True
    If Not FindMapElement(gMAClips(), gMAFiles(i))
      gMAClips(gMAFiles(i))\durationSec = 0.0
      gMAClips(gMAFiles(i))\fadeIn = 0.0
      gMAClips(gMAFiles(i))\fadeOut = 0.0
      If IsMASilenceClip(gMAFiles(i))
        gMAClips(gMAFiles(i))\isSilence = #True
        gMAClips(gMAFiles(i))\probed = #True
      Else
        gMAClips(gMAFiles(i))\isSilence = #False
        gMAClips(gMAFiles(i))\probed = #False
      EndIf
      gMAClips(gMAFiles(i))\loading = #False
      gMAClips(gMAFiles(i))\waveCount = 0
    EndIf
  Next
  
  ; Clean up stale cache entries
  ResetMap(gMAClips())
  While NextMapElement(gMAClips())
    Protected k.s = MapKey(gMAClips())
    If Not FindMapElement(active(), k) And k <> gMAProbePath
      DeleteMapElement(gMAClips())
    EndIf
  Wend
  
  If gMAFileCount > 0 And Not gMAProbeTimerActive
    AddWindowTimer(#WIN_MAIN, #TIMER_MA_PROBE, 40)
    gMAProbeTimerActive = #True
  EndIf
  StartMAProbeNext()
EndProcedure

Procedure HandleMAProbeTimer()
  If gMAProbeProc = 0
    StartMAProbeNext()
    ProcedureReturn
  EndIf
  
  If ProgramRunning(gMAProbeProc)
    ProcedureReturn
  EndIf
  
  CloseProgram(gMAProbeProc)
  gMAProbeProc = 0
  
  Protected errText.s = ""
  If gMAProbeErrFile <> "" And FileSize(gMAProbeErrFile) >= 0
    errText = ReadEntireFile(gMAProbeErrFile)
    DeleteFile(gMAProbeErrFile)
  EndIf
  
  Protected dur.d = ParseFFmpegDurationText(errText)
  
  ; Decode s16le PCM into normalized peak waveform array
  If gMAProbeRawFile <> "" And FileSize(gMAProbeRawFile) > 0
    If FindMapElement(gMAClips(), gMAProbePath)
      Protected rawSize.q = FileSize(gMAProbeRawFile)
      Protected totalSamples.q = rawSize / 2
      If totalSamples > 0
        If dur <= 0.0
          dur = totalSamples / 1000.0
        EndIf
        Protected fid = ReadFile(#PB_Any, gMAProbeRawFile)
        If fid
          Protected *buf = AllocateMemory(rawSize)
          If *buf
            Protected bytesRead.q = ReadData(fid, *buf, rawSize)
            Protected actualSamples.q = bytesRead / 2
            Protected buckets = #MA_WAVE_SAMPLES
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
              For b = 0 To buckets - 1
                gMAClips(gMAProbePath)\wave[b] = rawPeaks(b) / maxPeak
              Next
              gMAClips(gMAProbePath)\waveCount = buckets
            EndIf
            FreeMemory(*buf)
          EndIf
          CloseFile(fid)
        EndIf
      EndIf
    EndIf
    DeleteFile(gMAProbeRawFile)
  EndIf
  
  If FindMapElement(gMAClips(), gMAProbePath)
    gMAClips()\durationSec = dur
    gMAClips()\loading = #False
    gMAClips()\probed = #True
  EndIf
  
  ; Update matching list rows
  Protected i
  For i = 0 To gMAFileCount - 1
    If gMAFiles(i) = gMAProbePath
      ClampMAClipFades(i)
      FluentTableSetCell(#LIST_MA_FILES, i, 2, MAClipMetaStr(gMAFiles(i)))
    EndIf
  Next
  UpdateMAFadeControls()
  UpdateMASummary()
  DrawMATimeline()
  
  gMAProbePath = ""
  gMAProbeRawFile = ""
  gMAProbeErrFile = ""
  StartMAProbeNext()
EndProcedure

; =====================================================================
; Timeline Rendering & Interaction
; =====================================================================
Procedure SetMATimelineCursor(grabbing.b, cursorType.i = #PB_Cursor_Default)
  If Not IsGadget(#CANVAS_MA_TIMELINE) : ProcedureReturn : EndIf
  If grabbing
    Protected hCur.i = EnsureMVGrabCursor()
    If hCur
      If Not gMAGrabCursorActive
        gMAGrabCursorActive = #True
        gMACursorType = -1
        SetGadgetAttribute(#CANVAS_MA_TIMELINE, #PB_Canvas_CustomCursor, hCur)
      EndIf
      ProcedureReturn
    EndIf
  EndIf
  If gMAGrabCursorActive Or gMACursorType <> cursorType
    gMAGrabCursorActive = #False
    gMACursorType = cursorType
    SetGadgetAttribute(#CANVAS_MA_TIMELINE, #PB_Canvas_Cursor, cursorType)
  EndIf
EndProcedure

Procedure DrawMATimeline()
  If gMAViewMode = 2 : ProcedureReturn : EndIf
  If Not IsGadget(#CANVAS_MA_TIMELINE) : ProcedureReturn : EndIf
  
  Protected w = GadgetWidth(#CANVAS_MA_TIMELINE)
  Protected h = GadgetHeight(#CANVAS_MA_TIMELINE)
  If w <= 0 Or h <= 0 : ProcedureReturn : EndIf
  
  Protected rulerH = 22
  Protected padX = 8
  Protected gap = 6
  Protected scrollH = 12
  Protected trackTop = rulerH + 8
  Protected trackH = h - trackTop - scrollH - 6
  If trackH < 48 : trackH = 48 : EndIf
  gMATrackY = trackTop
  gMATrackH = trackH
  
  Protected selIdx = FluentTableGetSelected(#LIST_MA_FILES)
  Protected i
  
  ; Compute clip widths
  If gMAFileCount > 0
    ReDim gMAClipX.d(gMAFileCount - 1)
    ReDim gMAClipW.d(gMAFileCount - 1)
  Else
    ReDim gMAClipX.d(0)
    ReDim gMAClipW.d(0)
  EndIf
  
  Protected estTotalDur.d = 0.0
  For i = 0 To gMAFileCount - 1
    If FindMapElement(gMAClips(), gMAFiles(i)) And gMAClips()\durationSec > 0.0
      estTotalDur + gMAClips()\durationSec
    Else
      estTotalDur + 10.0
    EndIf
  Next
  If estTotalDur <= 0.0 : estTotalDur = 1.0 : EndIf
  
  Protected availW.d = w - padX * 2 - (gMAFileCount - 1) * gap
  If availW < 100 : availW = 100 : EndIf
  Protected minClipW.d = 68.0, minSilW.d = 76.0, maxClipW.d = 1800.0
  
  ; Proportional clip widths: longer clips are visibly wider, short clips stay usable
  Protected curX.d = padX
  For i = 0 To gMAFileCount - 1
    Protected d.d = 10.0
    If FindMapElement(gMAClips(), gMAFiles(i)) And gMAClips()\durationSec > 0.0
      d = gMAClips()\durationSec
    EndIf
    Protected cw.d = (d / estTotalDur) * availW
    Protected minW.d = minClipW
    If IsMASilenceClip(gMAFiles(i)) : minW = minSilW : EndIf
    If cw < minW : cw = minW : EndIf
    If cw > maxClipW : cw = maxClipW : EndIf
    gMAClipX(i) = curX
    gMAClipW(i) = cw
    curX + cw + gap
  Next
  
  Protected totalContentW.d = curX - gap + padX
  gMATimelineMaxScroll = totalContentW - w
  If gMATimelineMaxScroll < 0 : gMATimelineMaxScroll = 0 : EndIf
  If gMATimelineScrollX < 0 : gMATimelineScrollX = 0 : EndIf
  If gMATimelineScrollX > gMATimelineMaxScroll : gMATimelineScrollX = gMATimelineMaxScroll : EndIf
  
  Protected pw, ph
  GetCanvasPixelSize(#CANVAS_MA_TIMELINE, @pw, @ph)
  If StartVectorDrawing(CanvasVectorOutput(#CANVAS_MA_TIMELINE))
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
    
    If gMAFileCount > 0
      ; Ruler ticks
      SaveVectorState()
      AddPathBox(2, 1, w - 8, rulerH - 1)
      ClipPath()
      For i = 0 To gMAFileCount - 1
        Protected rx.d = gMAClipX(i) - gMATimelineScrollX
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
      
      For i = 0 To gMAFileCount - 1
        Protected cx.d = gMAClipX(i) - gMATimelineScrollX
        Protected cwDraw.d = gMAClipW(i)
        If cx + cwDraw >= 0 And cx <= w
          Protected isSel = Bool((gMASelStart >= 0 And gMASelEnd >= gMASelStart And i >= gMASelStart And i <= gMASelEnd) Or i = selIdx)
          Protected isHov = Bool(i = gMAHoverClip)
          Protected isDragged = Bool(gMADragActive And i = gMADragIdx)
          Protected isSilClip = IsMASilenceClip(gMAFiles(i))
          
          If isSilClip
            ; Distinct warm amber/orange silence clip card
            AddRoundRectPath(cx + 0.5, trackTop + 0.5, cwDraw - 1, trackH - 1, 6)
            If isDragged
              VectorSourceColor(RGBA(253, 230, 138, 185))
            ElseIf isSel
              VectorSourceColor(RGBA(252, 211, 77, 255))
            ElseIf isHov
              VectorSourceColor(RGBA(253, 230, 138, 255))
            Else
              VectorSourceColor(RGBA(254, 243, 199, 255))
            EndIf
            FillPath()
            
            ; Subtle diagonal stripes + flat center line to visually indicate silence
            SaveVectorState()
            AddRoundRectPath(cx + 3, trackTop + 22, cwDraw - 6, trackH - 46, 3)
            ClipPath()
            Protected stripeX.d = cx - trackH
            VectorSourceColor(RGBA(217, 119, 6, 32))
            While stripeX < cx + cwDraw + trackH
              MovePathCursor(stripeX, trackTop + trackH)
              AddPathLine(stripeX + trackH, trackTop)
              StrokePath(2.0)
              stripeX + 14.0
            Wend
            ; Flat dashed quiet line across center
            MovePathCursor(cx + 12, trackTop + trackH * 0.52)
            AddPathLine(cx + cwDraw - 12, trackTop + trackH * 0.52)
            VectorSourceColor(RGBA(180, 83, 9, 130))
            DashPath(1.5, 4.0)
            RestoreVectorState()
            
            ; Silence clip border
            AddRoundRectPath(cx + 0.5, trackTop + 0.5, cwDraw - 1, trackH - 1, 6)
            If isSel
              VectorSourceColor(VCol(gColPrimary))
              StrokePath(2.0)
            ElseIf isHov
              VectorSourceColor(RGBA(180, 83, 9, 255))
              StrokePath(1.8)
            Else
              VectorSourceColor(RGBA(217, 119, 6, 255))
              StrokePath(1.5)
            EndIf
            
            ; Left & Right resize handle pills (always visible so users can drag to resize)
            Protected rhH.d = 32.0
            Protected rhW.d = 6.0
            Protected rhY.d = trackTop + (trackH - rhH) / 2.0
            Protected lActive.b = Bool((gMASilenceResizeSide = 1 And gMASilenceResizeClip = i) Or (gMASilenceHoverSide = 1 And gMASilenceHoverClip = i))
            Protected rActive.b = Bool((gMASilenceResizeSide = 2 And gMASilenceResizeClip = i) Or (gMASilenceHoverSide = 2 And gMASilenceHoverClip = i))
            
            ; Left resize handle
            Protected lW.d = rhW
            If lActive : lW = 8.0 : EndIf
            AddRoundRectPath(cx + 2, rhY, lW, rhH, 3)
            If lActive
              VectorSourceColor(VCol(gColPrimary))
            Else
              VectorSourceColor(RGBA(217, 119, 6, 235))
            EndIf
            FillPath()
            MovePathCursor(cx + 2 + lW / 2.0, rhY + 8)
            AddPathLine(cx + 2 + lW / 2.0, rhY + rhH - 8)
            VectorSourceColor(RGBA(255, 255, 255, 230))
            StrokePath(1.2)
            
            ; Right resize handle
            Protected rW.d = rhW
            If rActive : rW = 8.0 : EndIf
            AddRoundRectPath(cx + cwDraw - 2 - rW, rhY, rW, rhH, 3)
            If rActive
              VectorSourceColor(VCol(gColPrimary))
            Else
              VectorSourceColor(RGBA(217, 119, 6, 235))
            EndIf
            FillPath()
            MovePathCursor(cx + cwDraw - 2 - rW / 2.0, rhY + 8)
            AddPathLine(cx + cwDraw - 2 - rW / 2.0, rhY + rhH - 8)
            VectorSourceColor(RGBA(255, 255, 255, 230))
            StrokePath(1.2)
          Else
            ; Clip card body (emerald audio theme matching Merge Video's audio lane)
            AddRoundRectPath(cx + 0.5, trackTop + 0.5, cwDraw - 1, trackH - 1, 6)
            If isDragged
              VectorSourceColor(RGBA(187, 247, 208, 175))
            ElseIf isSel
              VectorSourceColor(RGBA(209, 250, 229, 255))
            ElseIf isHov
              VectorSourceColor(RGBA(220, 252, 231, 255))
            Else
              VectorSourceColor(RGBA(236, 253, 245, 255))
            EndIf
            FillPath()
            
            ; Footer strip inside card for clean filename readability
            Protected footerH = 24
            Protected waveTop.d = trackTop + 24
            Protected waveH.d = trackH - 24 - footerH
            If waveH < 18 : waveH = 18 : EndIf
            
            ; Waveform bars + Fade-in/Fade-out envelope & shaded triangles
            Protected clipDurDraw.d = 0.0
            Protected clipFIn.d = 0.0
            Protected clipFOut.d = 0.0
            Protected clipLoading.b = #False
            Protected wCount = 0
            If FindMapElement(gMAClips(), gMAFiles(i))
              clipDurDraw = gMAClips()\durationSec
              clipFIn = gMAClips()\fadeIn
              clipFOut = gMAClips()\fadeOut
              clipLoading = gMAClips()\loading
              wCount = gMAClips()\waveCount
            EndIf
            
            If wCount > 0 And Not clipLoading And cwDraw > 16
              SaveVectorState()
              AddRoundRectPath(cx + 3, waveTop, cwDraw - 6, waveH, 3)
              ClipPath()
              
              Protected waveMidY.d = waveTop + waveH / 2.0
              Protected waveMaxH.d = waveH * 0.44
              Protected barStep.d = 3.0
              Protected numBars = Int((cwDraw - 10) / barStep)
              If numBars < 1 : numBars = 1 : EndIf
              Protected bi, bIdx
              For bi = 0 To numBars - 1
                bIdx = Int((bi * wCount) / numBars)
                If bIdx >= wCount : bIdx = wCount - 1 : EndIf
                Protected amp.d = gMAClips(gMAFiles(i))\wave[bIdx]
                Protected bx.d = cx + 5 + bi * barStep
                Protected bh.d = amp * waveMaxH * 2.0
                If bh < 2.0 : bh = 2.0 : EndIf
                
                ; Envelope dimming inside fade-in / fade-out zones
                Protected env.d = 1.0
                If clipDurDraw > 0.0
                  Protected tBar.d = (bi / (numBars * 1.0)) * clipDurDraw
                  If clipFIn > 0.0 And tBar < clipFIn
                    env = tBar / clipFIn
                  EndIf
                  If clipFOut > 0.0 And tBar > (clipDurDraw - clipFOut)
                    Protected outEnv.d = (clipDurDraw - tBar) / clipFOut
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
              RestoreVectorState()
              
              ; Fade-in & Fade-out shaded triangles & diagonal envelope lines
              If clipDurDraw > 0.0
                SaveVectorState()
                AddRoundRectPath(cx + 1, trackTop + 1, cwDraw - 2, trackH - 2, 5)
                ClipPath()
                
                Protected fInW.d = (clipFIn / clipDurDraw) * cwDraw
                Protected fOutW.d = (clipFOut / clipDurDraw) * cwDraw
                If fInW > cwDraw : fInW = cwDraw : EndIf
                If fOutW > cwDraw : fOutW = cwDraw : EndIf
                
                If fInW > 1.0
                  MovePathCursor(cx, trackTop)
                  AddPathLine(cx + fInW, trackTop)
                  AddPathLine(cx, trackTop + trackH)
                  ClosePath()
                  VectorSourceColor(RGBA(15, 23, 42, 42))
                  FillPath()
                  
                  MovePathCursor(cx, trackTop + trackH - 1)
                  AddPathLine(cx + fInW, trackTop + 2)
                  VectorSourceColor(RGBA(4, 120, 87, 230))
                  StrokePath(1.8)
                EndIf
                
                If fOutW > 1.0
                  MovePathCursor(cx + cwDraw - fOutW, trackTop)
                  AddPathLine(cx + cwDraw, trackTop)
                  AddPathLine(cx + cwDraw, trackTop + trackH)
                  ClosePath()
                  VectorSourceColor(RGBA(15, 23, 42, 42))
                  FillPath()
                  
                  MovePathCursor(cx + cwDraw - fOutW, trackTop + 2)
                  AddPathLine(cx + cwDraw, trackTop + trackH - 1)
                  VectorSourceColor(RGBA(4, 120, 87, 230))
                  StrokePath(1.8)
                EndIf
                RestoreVectorState()
              EndIf
            EndIf
            
            ; Card border
            AddRoundRectPath(cx + 0.5, trackTop + 0.5, cwDraw - 1, trackH - 1, 6)
            If isSel
              VectorSourceColor(VCol(gColPrimary))
              StrokePath(2.0)
            ElseIf isHov
              VectorSourceColor(RGBA(4, 120, 87, 255))
              StrokePath(1.5)
            Else
              VectorSourceColor(RGBA(16, 185, 129, 255))
              StrokePath(1.2)
            EndIf
            
            ; Draggable fade-in & fade-out handles (shown on selected, hovered, or actively dragged clip)
            If clipDurDraw > 0.0 And Not clipLoading And (isSel Or isHov Or gMAFadeDragClip = i)
              Protected hInX.d = cx + (clipFIn / clipDurDraw) * cwDraw
              Protected hOutX.d = cx + cwDraw - (clipFOut / clipDurDraw) * cwDraw
              If hInX < cx + 5 : hInX = cx + 5 : EndIf
              If hOutX > cx + cwDraw - 5 : hOutX = cx + cwDraw - 5 : EndIf
              
              ; Fade-In Handle
              Protected rIn.d = 4.8
              If (gMAFadeDrag = 1 And gMAFadeDragClip = i) Or (gMAFadeHover = 1 And gMAFadeHoverClip = i) : rIn = 6.2 : EndIf
              AddPathCircle(hInX, trackTop + 7, rIn)
              VectorSourceColor(RGBA(255, 255, 255, 255))
              FillPath(#PB_Path_Preserve)
              VectorSourceColor(RGBA(4, 120, 87, 255))
              StrokePath(2)
              
              ; Fade-Out Handle
              Protected rOut.d = 4.8
              If (gMAFadeDrag = 2 And gMAFadeDragClip = i) Or (gMAFadeHover = 2 And gMAFadeHoverClip = i) : rOut = 6.2 : EndIf
              AddPathCircle(hOutX, trackTop + 7, rOut)
              VectorSourceColor(RGBA(255, 255, 255, 255))
              FillPath(#PB_Path_Preserve)
              VectorSourceColor(RGBA(4, 120, 87, 255))
              StrokePath(2)
            EndIf
          EndIf
        EndIf
      Next
      
      ; Drag insertion indicator line
      If gMADragActive And gMADropSlot >= 0 And gMADropSlot <= gMAFileCount
        Protected dropX.d = padX - gMATimelineScrollX
        If gMADropSlot < gMAFileCount
          dropX = gMAClipX(gMADropSlot) - gMATimelineScrollX - gap / 2.0
        ElseIf gMAFileCount > 0
          dropX = gMAClipX(gMAFileCount - 1) + gMAClipW(gMAFileCount - 1) - gMATimelineScrollX + gap / 2.0
        EndIf
        VectorSourceColor(VCol(gColPrimary))
        AddPathBox(dropX - 1.5, trackTop - 3, 3, trackH + 6)
        FillPath()
        AddPathCircle(dropX, trackTop - 3, 4)
        FillPath()
      EndIf
      
      ; Horizontal scrollbar
      If gMATimelineMaxScroll > 0
        Protected sbY = h - 10
        Protected sbW.d = w - 16
        AddRoundRectPath(8, sbY, sbW, 6, 3)
        VectorSourceColor(VCol(gColBorder))
        FillPath()
        
        Protected thumbRatio.d = w / totalContentW
        If thumbRatio > 1.0 : thumbRatio = 1.0 : EndIf
        Protected sbThumbW.d = sbW * thumbRatio
        If sbThumbW < 28 : sbThumbW = 28 : EndIf
        Protected sbThumbX.d = 8 + (gMATimelineScrollX / gMATimelineMaxScroll) * (sbW - sbThumbW)
        AddRoundRectPath(sbThumbX, sbY, sbThumbW, 6, 3)
        VectorSourceColor(VCol(gColTextMuted))
        FillPath()
      EndIf
      
      RestoreVectorState()
    EndIf
    
    StopVectorDrawing()
  EndIf
  
  ; 2D Drawing pass for crisp text, pills, and ruler labels
  If StartDrawing(CanvasOutput(#CANVAS_MA_TIMELINE))
    DrawingMode(#PB_2DDrawing_Transparent)
    DrawingFont(FontID(gFontBodySm))
    
    If gMAFileCount = 0
      Protected emptyTxt.s = "Add audio files to arrange them visually on the timeline"
      DrawText((pw - TextWidth(emptyTxt)) / 2, DesktopScaledY(trackTop) + (DesktopScaledY(trackH) - TextHeight(emptyTxt)) / 2, emptyTxt, gColTextMuted)
    Else
      ; Ruler cumulative timestamps
      Protected cumSec.d = 0.0, lastLblX.d = -100.0
      Protected pRulerH = DesktopScaledY(rulerH)
      ClipOutput(DesktopScaledX(2), DesktopScaledY(1), DesktopScaledX(w - 8), DesktopScaledY(rulerH - 1))
      For i = 0 To gMAFileCount - 1
        Protected rx2.d = gMAClipX(i) - gMATimelineScrollX
        If rx2 >= -40 And rx2 <= w And rx2 - lastLblX >= 48
          Protected tLbl.s = FormatMVDuration(cumSec)
          If cumSec = 0.0 : tLbl = "00:00" : EndIf
          DrawText(DesktopScaledX(Int(rx2) + 3), (pRulerH - TextHeight(tLbl)) / 2, tLbl, gColTextMuted)
          lastLblX = rx2
        EndIf
        If FindMapElement(gMAClips(), gMAFiles(i)) And gMAClips()\durationSec > 0.0
          cumSec + gMAClips()\durationSec
        EndIf
      Next
      UnclipOutput()
      
      ; Clip pills & filenames
      ClipOutput(DesktopScaledX(2), DesktopScaledY(rulerH + 1), DesktopScaledX(w - 4), DesktopScaledY(h - rulerH - 2))
      For i = 0 To gMAFileCount - 1
        Protected cx2 = Int(gMAClipX(i) - gMATimelineScrollX)
        Protected cw2 = Int(gMAClipW(i))
        If cx2 + cw2 >= 0 And cx2 <= w
          Protected pcx2 = DesktopScaledX(cx2)
          Protected pcw2 = DesktopScaledX(cw2)
          Protected pTrackTop = DesktopScaledY(trackTop)
          Protected pTrackH = DesktopScaledY(trackH)
          Protected isSel2 = Bool((gMASelStart >= 0 And gMASelEnd >= gMASelStart And i >= gMASelStart And i <= gMASelEnd) Or i = selIdx)
          Protected isSil2 = IsMASilenceClip(gMAFiles(i))
          Protected pFooterH2 = DesktopScaledY(24)
          
          If isSil2
            Protected silDur2.d = 0.0
            If FindMapElement(gMAClips(), gMAFiles(i)) : silDur2 = gMAClips()\durationSec : EndIf
            
            ; Index pill (#1, #2...)
            Protected sIdxTxt.s = "#" + Str(i + 1)
            Protected sIdxPillW = TextWidth(sIdxTxt) + DesktopScaledX(10)
            Protected sIdxPillH = DesktopScaledY(16)
            Protected sIdxPillCol = RGB(180, 83, 9)
            If isSel2 : sIdxPillCol = gColPrimary : EndIf
            DrawingMode(#PB_2DDrawing_Default)
            RoundBox(pcx2 + DesktopScaledX(6), pTrackTop + DesktopScaledY(5), sIdxPillW, sIdxPillH, DesktopScaledX(4), DesktopScaledY(4), sIdxPillCol)
            DrawingMode(#PB_2DDrawing_Transparent)
            DrawText(pcx2 + DesktopScaledX(11), pTrackTop + DesktopScaledY(5) + (sIdxPillH - TextHeight(sIdxTxt)) / 2, sIdxTxt, RGB(255, 255, 255))
            
            ; Duration pill in ms (top-right)
            Protected sDurTxt.s = FormatMASilenceMs(silDur2)
            Protected sDurPillW = TextWidth(sDurTxt) + DesktopScaledX(10)
            If pcw2 > sIdxPillW + sDurPillW + DesktopScaledX(16)
              DrawingMode(#PB_2DDrawing_Default)
              RoundBox(pcx2 + pcw2 - sDurPillW - DesktopScaledX(6), pTrackTop + DesktopScaledY(5), sDurPillW, sIdxPillH, DesktopScaledX(4), DesktopScaledY(4), RGB(180, 83, 9))
              DrawingMode(#PB_2DDrawing_Transparent)
              DrawText(pcx2 + pcw2 - sDurPillW - DesktopScaledX(1), pTrackTop + DesktopScaledY(5) + (sIdxPillH - TextHeight(sDurTxt)) / 2, sDurTxt, RGB(255, 255, 255))
            EndIf
            
            ; Centered "SILENCE" label
            Protected silLbl.s = "SILENCE"
            DrawText(pcx2 + (pcw2 - TextWidth(silLbl)) / 2, pTrackTop + (pTrackH - pFooterH2 - TextHeight(silLbl)) / 2 + DesktopScaledY(8), silLbl, RGB(146, 64, 14))
            
            ; Footer text
            Protected sFoot.s = TruncateTextToWidth("Drag edges to resize", pcw2 - DesktopScaledX(14))
            DrawText(pcx2 + DesktopScaledX(8), pTrackTop + pTrackH - pFooterH2 + (pFooterH2 - TextHeight(sFoot)) / 2, sFoot, RGB(146, 64, 14))
          Else
            ; Placeholder "Analyzing..." if waveform not yet loaded
            Protected hasWave = #False
            If FindMapElement(gMAClips(), gMAFiles(i)) And gMAClips()\waveCount > 0 And Not gMAClips()\loading
              hasWave = #True
            EndIf
            If Not hasWave
              Protected loadTxt.s = "..."
              If FindMapElement(gMAClips(), gMAFiles(i)) And gMAClips()\loading : loadTxt = "Analyzing..." : EndIf
              DrawText(pcx2 + (pcw2 - TextWidth(loadTxt)) / 2, pTrackTop + (pTrackH - TextHeight(loadTxt)) / 2, loadTxt, RGB(5, 150, 105))
            EndIf
            
            ; Index pill (#1, #2...)
            Protected idxTxt.s = "#" + Str(i + 1)
            Protected idxPillW = TextWidth(idxTxt) + DesktopScaledX(10)
            Protected idxPillH = DesktopScaledY(16)
            Protected idxPillCol = RGB(6, 95, 70)
            If isSel2 : idxPillCol = gColPrimary : EndIf
            DrawingMode(#PB_2DDrawing_Default)
            RoundBox(pcx2 + DesktopScaledX(6), pTrackTop + DesktopScaledY(5), idxPillW, idxPillH, DesktopScaledX(4), DesktopScaledY(4), idxPillCol)
            DrawingMode(#PB_2DDrawing_Transparent)
            DrawText(pcx2 + DesktopScaledX(11), pTrackTop + DesktopScaledY(5) + (idxPillH - TextHeight(idxTxt)) / 2, idxTxt, RGB(255, 255, 255))
            
            ; Duration pill (top-right)
            Protected durVal.d = 0.0
            If FindMapElement(gMAClips(), gMAFiles(i)) : durVal = gMAClips()\durationSec : EndIf
            If durVal > 0.0
              Protected durTxt.s = FormatMVDuration(durVal)
              Protected durPillW = TextWidth(durTxt) + DesktopScaledX(10)
              If pcw2 > idxPillW + durPillW + DesktopScaledX(16)
                DrawingMode(#PB_2DDrawing_Default)
                RoundBox(pcx2 + pcw2 - durPillW - DesktopScaledX(6), pTrackTop + DesktopScaledY(5), durPillW, idxPillH, DesktopScaledX(4), DesktopScaledY(4), RGB(6, 95, 70))
                DrawingMode(#PB_2DDrawing_Transparent)
                DrawText(pcx2 + pcw2 - durPillW - DesktopScaledX(1), pTrackTop + DesktopScaledY(5) + (idxPillH - TextHeight(durTxt)) / 2, durTxt, RGB(255, 255, 255))
              EndIf
            EndIf
            
            ; Filename footer + fade info badge
            Protected fName.s = TruncateTextToWidth(GetFilePart(gMAFiles(i)), pcw2 - DesktopScaledX(12))
            DrawText(pcx2 + DesktopScaledX(6), pTrackTop + pTrackH - pFooterH2 + (pFooterH2 - TextHeight(fName)) / 2, fName, RGB(6, 78, 59))
            
            If FindMapElement(gMAClips(), gMAFiles(i)) And (gMAClips()\fadeIn > 0.0 Or gMAClips()\fadeOut > 0.0)
              Protected fadeInfo.s = ""
              If gMAClips()\fadeIn > 0.0 : fadeInfo + "In:" + MVFadeStr(gMAClips()\fadeIn) + "s" : EndIf
              If gMAClips()\fadeOut > 0.0
                If fadeInfo <> "" : fadeInfo + " " : EndIf
                fadeInfo + "Out:" + MVFadeStr(gMAClips()\fadeOut) + "s"
              EndIf
              If pcw2 > TextWidth(fadeInfo) + DesktopScaledX(20)
                DrawText(pcx2 + pcw2 - TextWidth(fadeInfo) - DesktopScaledX(8), pTrackTop + pTrackH - pFooterH2 - TextHeight(fadeInfo) - DesktopScaledY(2), fadeInfo, RGB(4, 120, 87))
              EndIf
            EndIf
          EndIf
        EndIf
      Next
      UnclipOutput()
    EndIf
    
    StopDrawing()
  EndIf
EndProcedure

Procedure HitTestMATimeline(mx)
  Protected i
  For i = 0 To gMAFileCount - 1
    Protected cx.d = gMAClipX(i) - gMATimelineScrollX
    If mx >= cx And mx <= cx + gMAClipW(i)
      ProcedureReturn i
    EndIf
  Next
  ProcedureReturn -1
EndProcedure

Procedure ComputeMADropSlot(mx)
  If gMAFileCount <= 0 : ProcedureReturn 0 : EndIf
  Protected i
  For i = 0 To gMAFileCount - 1
    Protected midX.d = gMAClipX(i) - gMATimelineScrollX + gMAClipW(i) / 2.0
    If mx < midX
      ProcedureReturn i
    EndIf
  Next
  ProcedureReturn gMAFileCount
EndProcedure

Procedure ScrollMATimelineToClip(idx)
  If gMAViewMode = 2 Or Not IsGadget(#CANVAS_MA_TIMELINE) : ProcedureReturn : EndIf
  If idx < 0 Or idx >= gMAFileCount : ProcedureReturn : EndIf
  If ArraySize(gMAClipX()) < idx Or ArraySize(gMAClipW()) < idx : ProcedureReturn : EndIf
  Protected w = GadgetWidth(#CANVAS_MA_TIMELINE)
  If w <= 0 : ProcedureReturn : EndIf
  Protected padX.d = 12.0
  Protected cx.d = gMAClipX(idx)
  Protected cw.d = gMAClipW(idx)
  If cx - gMATimelineScrollX < padX
    gMATimelineScrollX = cx - padX
  ElseIf cx + cw - gMATimelineScrollX > w - padX
    gMATimelineScrollX = cx + cw - w + padX
  EndIf
  If gMATimelineScrollX < 0 : gMATimelineScrollX = 0 : EndIf
  If gMATimelineScrollX > gMATimelineMaxScroll : gMATimelineScrollX = gMATimelineMaxScroll : EndIf
EndProcedure

Procedure HandleMATimelineEvent(evType)
  If Not IsGadget(#CANVAS_MA_TIMELINE) : ProcedureReturn : EndIf
  Protected w = GadgetWidth(#CANVAS_MA_TIMELINE)
  Protected h = GadgetHeight(#CANVAS_MA_TIMELINE)
  Protected mx = DesktopUnscaledX(GetGadgetAttribute(#CANVAS_MA_TIMELINE, #PB_Canvas_MouseX))
  Protected my = DesktopUnscaledY(GetGadgetAttribute(#CANVAS_MA_TIMELINE, #PB_Canvas_MouseY))
  Protected mods = GetGadgetAttribute(#CANVAS_MA_TIMELINE, #PB_Canvas_Modifiers)
  
  Select evType
    Case #PB_EventType_MouseMove
      If gMASilenceResizeSide > 0 And gMASilenceResizeClip >= 0 And gMASilenceResizeClip < gMAFileCount
        SetMATimelineCursor(#False, #PB_Cursor_LeftRight)
        Protected rci = gMASilenceResizeClip
        If FindMapElement(gMAClips(), gMAFiles(rci))
          Protected dxPx.d = mx - gMASilenceResizeStartX
          If gMASilenceResizeSide = 1 : dxPx = -dxPx : EndIf
          Protected newDur.d = gMASilenceResizeStartDur + (dxPx / gMASilenceResizePxPerSec)
          ; Round to nearest 50 ms, clamp between 50 ms and 300000 ms (5 min)
          newDur = Round(newDur * 20.0, #PB_Round_Nearest) / 20.0
          If newDur < 0.05 : newDur = 0.05 : EndIf
          If newDur > 300.0 : newDur = 300.0 : EndIf
          gMAClips()\durationSec = newDur
          FluentTableSetCell(#LIST_MA_FILES, rci, 1, MAClipDisplayName(gMAFiles(rci)))
          FluentTableSetCell(#LIST_MA_FILES, rci, 2, MAClipMetaStr(gMAFiles(rci)))
          UpdateMASummary()
          SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, gColTextMuted)
          SetGadgetText(#TXT_STATUS_MA, "Silence #" + Str(rci + 1) + ": " + FormatMASilenceMs(newDur))
          DrawMATimeline()
        EndIf
      ElseIf gMAFadeDrag > 0 And gMAFadeDragClip >= 0 And gMAFadeDragClip < gMAFileCount
        SetMATimelineCursor(#True)
        Protected fci = gMAFadeDragClip
        If FindMapElement(gMAClips(), gMAFiles(fci))
          Protected fEff.d = gMAClips()\durationSec
          Protected fX.d = gMAClipX(fci) - gMATimelineScrollX
          Protected fW.d = gMAClipW(fci)
          If fEff > 0.0 And fW > 1.0
            Protected rawFade.d
            If gMAFadeDrag = 1
              rawFade = ((mx - fX) / fW) * fEff
              rawFade = Round(rawFade * 10.0, #PB_Round_Nearest) / 10.0
              If rawFade < 0.0 : rawFade = 0.0 : EndIf
              If rawFade > fEff - gMAClips()\fadeOut : rawFade = fEff - gMAClips()\fadeOut : EndIf
              gMAClips()\fadeIn = rawFade
            ElseIf gMAFadeDrag = 2
              rawFade = ((fX + fW - mx) / fW) * fEff
              rawFade = Round(rawFade * 10.0, #PB_Round_Nearest) / 10.0
              If rawFade < 0.0 : rawFade = 0.0 : EndIf
              If rawFade > fEff - gMAClips()\fadeIn : rawFade = fEff - gMAClips()\fadeIn : EndIf
              gMAClips()\fadeOut = rawFade
            EndIf
            If fci = FluentTableGetSelected(#LIST_MA_FILES)
              gMAUpdatingFadeInput = #True
              SetGadgetText(#STR_MA_FADEIN, MVFadeStr(gMAClips()\fadeIn))
              SetGadgetText(#STR_MA_FADEOUT, MVFadeStr(gMAClips()\fadeOut))
              gMAUpdatingFadeInput = #False
            EndIf
            DrawMATimeline()
          EndIf
        EndIf
      ElseIf gMAScrollDrag And gMATimelineMaxScroll > 0
        SetMATimelineCursor(#False)
        Protected sbW.d = w - 16
        Protected ratio.d = (mx - 8 - gMAScrollDragOffset) / sbW
        gMATimelineScrollX = ratio * (gMATimelineMaxScroll + w * 0.2)
        If gMATimelineScrollX < 0 : gMATimelineScrollX = 0 : EndIf
        If gMATimelineScrollX > gMATimelineMaxScroll : gMATimelineScrollX = gMATimelineMaxScroll : EndIf
        DrawMATimeline()
      ElseIf gMADragIdx >= 0
        SetMATimelineCursor(#True)
        If Not gMADragActive And Abs(mx - gMADragStartX) > 6
          gMADragActive = #True
        EndIf
        If gMADragActive
          If mx < 28 And gMATimelineScrollX > 0
            gMATimelineScrollX - 18
          ElseIf mx > w - 28 And gMATimelineScrollX < gMATimelineMaxScroll
            gMATimelineScrollX + 18
          EndIf
          gMADropSlot = ComputeMADropSlot(mx)
          DrawMATimeline()
        EndIf
      Else
        Protected hov = HitTestMATimeline(mx)
        If my <= 22 Or my >= h - 14 : hov = -1 : EndIf
        Protected newFadeHov = 0
        Protected newFadeHovClip = -1
        Protected newSilHovSide = 0
        Protected newSilHovClip = -1
        If hov >= 0
          If IsMASilenceClip(gMAFiles(hov))
            Protected shX.d = gMAClipX(hov) - gMATimelineScrollX
            Protected shW.d = gMAClipW(hov)
            If my >= gMATrackY + 12 And my <= gMATrackY + gMATrackH - 12
              If Abs(mx - (shX + 5)) <= 10
                newSilHovSide = 1 : newSilHovClip = hov
              ElseIf Abs(mx - (shX + shW - 5)) <= 10
                newSilHovSide = 2 : newSilHovClip = hov
              EndIf
            EndIf
          ElseIf FindMapElement(gMAClips(), gMAFiles(hov)) And Not gMAClips()\loading And gMAClips()\durationSec > 0.0
            Protected hEff.d = gMAClips()\durationSec
            Protected hX.d = gMAClipX(hov) - gMATimelineScrollX
            Protected hW.d = gMAClipW(hov)
            Protected chkInX.d = hX + (gMAClips()\fadeIn / hEff) * hW
            Protected chkOutX.d = hX + hW - (gMAClips()\fadeOut / hEff) * hW
            If chkInX < hX + 5 : chkInX = hX + 5 : EndIf
            If chkOutX > hX + hW - 5 : chkOutX = hX + hW - 5 : EndIf
            If Abs(mx - chkInX) <= 10 And Abs(my - (gMATrackY + 7)) <= 12
              newFadeHov = 1 : newFadeHovClip = hov
            ElseIf Abs(mx - chkOutX) <= 10 And Abs(my - (gMATrackY + 7)) <= 12
              newFadeHov = 2 : newFadeHovClip = hov
            EndIf
          EndIf
        EndIf
        If hov <> gMAHoverClip Or newFadeHov <> gMAFadeHover Or newFadeHovClip <> gMAFadeHoverClip Or newSilHovSide <> gMASilenceHoverSide Or newSilHovClip <> gMASilenceHoverClip
          gMAHoverClip = hov
          gMAFadeHover = newFadeHov
          gMAFadeHoverClip = newFadeHovClip
          gMASilenceHoverSide = newSilHovSide
          gMASilenceHoverClip = newSilHovClip
          DrawMATimeline()
        EndIf
        If newSilHovSide > 0
          SetMATimelineCursor(#False, #PB_Cursor_LeftRight)
        Else
          SetMATimelineCursor(#False, #PB_Cursor_Default)
        EndIf
      EndIf
      
    Case #PB_EventType_MouseLeave
      SetMATimelineCursor(#False)
      If (gMAHoverClip <> -1 Or gMAFadeHover <> 0 Or gMASilenceHoverSide <> 0) And gMADragIdx = -1 And gMAFadeDrag = 0 And gMASilenceResizeSide = 0
        gMAHoverClip = -1
        gMAFadeHover = 0
        gMAFadeHoverClip = -1
        gMASilenceHoverSide = 0
        gMASilenceHoverClip = -1
        DrawMATimeline()
      EndIf
      
    Case #PB_EventType_LeftButtonDown
      If my >= h - 14 And gMATimelineMaxScroll > 0
        gMAScrollDrag = #True
        gMAScrollDragOffset = 10
        ProcedureReturn
      EndIf
      If gMAFileCount = 0 : ProcedureReturn : EndIf
      If my > 22 And my < h - 14
        Protected hit = HitTestMATimeline(mx)
        If hit >= 0
          If (mods & #PB_Canvas_Shift) And gMASelAnchor >= 0 And gMASelAnchor < gMAFileCount
            If hit < gMASelAnchor
              gMASelStart = hit
              gMASelEnd = gMASelAnchor
            Else
              gMASelStart = gMASelAnchor
              gMASelEnd = hit
            EndIf
            FluentTableSetSelected(#LIST_MA_FILES, hit)
            UpdateMAFadeControls()
            SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, gColTextMuted)
            SetGadgetText(#TXT_STATUS_MA, "Selected " + Str(gMASelEnd - gMASelStart + 1) + " item(s) (#" + Str(gMASelStart + 1) + " - #" + Str(gMASelEnd + 1) + ").")
            DrawMATimeline()
            ProcedureReturn
          EndIf
          gMASelAnchor = hit
          gMASelStart = hit
          gMASelEnd = hit
          FluentTableSetSelected(#LIST_MA_FILES, hit)
          UpdateMAFadeControls()
          
          ; Check if clicking left/right resize handle on a silence clip
          If IsMASilenceClip(gMAFiles(hit))
            Protected sXClick.d = gMAClipX(hit) - gMATimelineScrollX
            Protected sWClick.d = gMAClipW(hit)
            If my >= gMATrackY + 12 And my <= gMATrackY + gMATrackH - 12
              Protected silHitSide = 0
              If Abs(mx - (sXClick + 5)) <= 12
                silHitSide = 1
              ElseIf Abs(mx - (sXClick + sWClick - 5)) <= 12
                silHitSide = 2
              EndIf
              If silHitSide > 0 And FindMapElement(gMAClips(), gMAFiles(hit))
                gMASilenceResizeSide = silHitSide
                gMASilenceResizeClip = hit
                gMASilenceResizeStartX = mx
                gMASilenceResizeStartDur = gMAClips()\durationSec
                If gMASilenceResizeStartDur <= 0.0 : gMASilenceResizeStartDur = 1.0 : EndIf
                ; Smooth, predictable sensitivity (~35 px per second)
                gMASilenceResizePxPerSec = 35.0
                SetMATimelineCursor(#False, #PB_Cursor_LeftRight)
                DrawMATimeline()
                ProcedureReturn
              EndIf
            EndIf
          ; Check if clicking fade-in / fade-out handle on an audio clip
          ElseIf FindMapElement(gMAClips(), gMAFiles(hit)) And Not gMAClips()\loading And gMAClips()\durationSec > 0.0 And gMAClipW(hit) > 1.0
            Protected cEff.d = gMAClips()\durationSec
            Protected cXClick.d = gMAClipX(hit) - gMATimelineScrollX
            Protected cWClick.d = gMAClipW(hit)
            Protected hInClick.d = cXClick + (gMAClips()\fadeIn / cEff) * cWClick
            Protected hOutClick.d = cXClick + cWClick - (gMAClips()\fadeOut / cEff) * cWClick
            If hInClick < cXClick + 5 : hInClick = cXClick + 5 : EndIf
            If hOutClick > cXClick + cWClick - 5 : hOutClick = cXClick + cWClick - 5 : EndIf
            If Abs(mx - hInClick) <= 12 And Abs(my - (gMATrackY + 10)) <= 16
              gMAFadeDrag = 1
              gMAFadeDragClip = hit
              SetMATimelineCursor(#True)
              DrawMATimeline()
              ProcedureReturn
            ElseIf Abs(mx - hOutClick) <= 12 And Abs(my - (gMATrackY + 10)) <= 16
              gMAFadeDrag = 2
              gMAFadeDragClip = hit
              SetMATimelineCursor(#True)
              DrawMATimeline()
              ProcedureReturn
            EndIf
          EndIf
          
          gMADragIdx = hit
          gMADragStartX = mx
          gMADragActive = #False
          gMADropSlot = hit
          SetMATimelineCursor(#True)
          DrawMATimeline()
        EndIf
      EndIf
      
    Case #PB_EventType_LeftButtonUp
      gMAScrollDrag = #False
      SetMATimelineCursor(#False)
      If gMASilenceResizeSide > 0
        If gMASilenceResizeClip >= 0 And gMASilenceResizeClip < gMAFileCount And FindMapElement(gMAClips(), gMAFiles(gMASilenceResizeClip))
          SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, gColTextMuted)
          SetGadgetText(#TXT_STATUS_MA, "Silence #" + Str(gMASilenceResizeClip + 1) + " set to " + FormatMASilenceMs(gMAClips()\durationSec) + ".")
        EndIf
        gMASilenceResizeSide = 0
        gMASilenceResizeClip = -1
        DrawMATimeline()
        ProcedureReturn
      EndIf
      If gMAFadeDrag > 0
        gMAFadeDrag = 0
        gMAFadeDragClip = -1
        DrawMATimeline()
        ProcedureReturn
      EndIf
      If gMADragActive And gMADragIdx >= 0 And gMADropSlot >= 0
        Protected targetIdx = gMADropSlot
        If targetIdx > gMADragIdx : targetIdx - 1 : EndIf
        If targetIdx >= 0 And targetIdx < gMAFileCount And targetIdx <> gMADragIdx
          Protected movedFile.s = gMAFiles(gMADragIdx)
          Protected k
          If targetIdx < gMADragIdx
            For k = gMADragIdx To targetIdx + 1 Step -1
              gMAFiles(k) = gMAFiles(k - 1)
            Next
          Else
            For k = gMADragIdx To targetIdx - 1
              gMAFiles(k) = gMAFiles(k + 1)
            Next
          EndIf
          gMAFiles(targetIdx) = movedFile
          gMASelAnchor = targetIdx
          gMASelStart = targetIdx
          gMASelEnd = targetIdx
          ResetAudioSortButton()
          RebuildAudioList()
          FluentTableSetSelected(#LIST_MA_FILES, targetIdx)
          UpdateMAFadeControls()
          SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, gColTextMuted)
          SetGadgetText(#TXT_STATUS_MA, "Moved '" + MAClipDisplayName(movedFile) + "' to position #" + Str(targetIdx + 1) + ".")
        EndIf
      EndIf
      gMADragIdx = -1
      gMADragActive = #False
      gMADropSlot = -1
      DrawMATimeline()
      
    Case #PB_EventType_LeftDoubleClick
      If my > 22 And my < h - 14
        Protected dblHit = HitTestMATimeline(mx)
        If dblHit >= 0
          gMASelAnchor = dblHit
          gMASelStart = dblHit
          gMASelEnd = dblHit
          FluentTableSetSelected(#LIST_MA_FILES, dblHit)
          If IsMASilenceClip(gMAFiles(dblHit))
            EditMASilenceClip(dblHit)
          ElseIf FileSize(gMAFiles(dblHit)) > 0
            RunProgram(gMAFiles(dblHit), "", "")
          EndIf
        EndIf
      EndIf
      
    Case #PB_EventType_MouseWheel
      If gMATimelineMaxScroll > 0
        Protected delta = GetGadgetAttribute(#CANVAS_MA_TIMELINE, #PB_Canvas_WheelDelta)
        gMATimelineScrollX - delta * 48
        If gMATimelineScrollX < 0 : gMATimelineScrollX = 0 : EndIf
        If gMATimelineScrollX > gMATimelineMaxScroll : gMATimelineScrollX = gMATimelineMaxScroll : EndIf
        DrawMATimeline()
      EndIf
  EndSelect
EndProcedure

; =====================================================================
; View Mode Switcher (List | Timeline | Both)
; =====================================================================
Procedure DrawMAViewSwitcher()
  If Not IsGadget(#BTN_MA_VIEW) : ProcedureReturn : EndIf
  Protected w = GadgetWidth(#BTN_MA_VIEW)
  Protected h = GadgetHeight(#BTN_MA_VIEW)
  If w <= 0 Or h <= 0 : ProcedureReturn : EndIf
  
  Protected pw, ph
  GetCanvasPixelSize(#BTN_MA_VIEW, @pw, @ph)
  Protected buf = CreateImage(#PB_Any, pw, ph, 24, gColCanvas)
  If Not buf : ProcedureReturn : EndIf
  
  Protected activeSeg = 2 ; Both (mode 0)
  If gMAViewMode = 2 : activeSeg = 0 ; List
  ElseIf gMAViewMode = 1 : activeSeg = 1 : EndIf ; Timeline
  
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
    If gMAViewHover >= 0 And gMAViewHover <> activeSeg
      AddRoundRectPath(3 + gMAViewHover * segW, 3, segW, h - 6, 5)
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
      ElseIf i = gMAViewHover : col = gColText : EndIf
      Protected sx = DesktopScaledX(Int(3 + i * segW))
      Protected sw = DesktopScaledX(Int(segW))
      DrawText(sx + (sw - TextWidth(lbl)) / 2, (ph - TextHeight(lbl)) / 2, lbl, col)
    Next
    StopDrawing()
  EndIf
  
  If StartDrawing(CanvasOutput(#BTN_MA_VIEW))
    DrawImage(ImageID(buf), 0, 0)
    StopDrawing()
  EndIf
  FreeImage(buf)
EndProcedure

Procedure SetMAViewMode(mode)
  If mode < 0 Or mode > 2 : ProcedureReturn : EndIf
  gMAViewMode = mode
  Protected cw = GadgetWidth(#CANVAS_MA_TIMELINE)
  If cw < 696 : cw = 696 : EndIf
  Protected listH = 176, timeH = 158, totalH = 342
  If IsGadget(gCardMAMain)
    Protected innerH = GadgetHeight(gCardMAMain)
    If innerH >= 386
      totalH = innerH - 44
      listH = Int(totalH * 0.50)
      If listH < 176 : listH = 176 : EndIf
      timeH = totalH - listH - 8
      If timeH < 158 : timeH = 158 : listH = totalH - timeH - 8 : EndIf
    EndIf
    cw = GadgetWidth(gCardMAMain) - 18
    If cw < 696 : cw = 696 : EndIf
  EndIf
  Select gMAViewMode
    Case 0 ; Both (List + Timeline)
      HideGadget(#LIST_MA_FILES, #False)
      HideGadget(#CANVAS_MA_TIMELINE, #False)
      ResizeGadget(#LIST_MA_FILES, 12, 42, cw, listH)
      ResizeGadget(#CANVAS_MA_TIMELINE, 12, 42 + listH + 8, cw, timeH)
    Case 1 ; Timeline Only
      HideGadget(#LIST_MA_FILES, #True)
      HideGadget(#CANVAS_MA_TIMELINE, #False)
      ResizeGadget(#CANVAS_MA_TIMELINE, 12, 42, cw, totalH)
    Case 2 ; List Only
      HideGadget(#CANVAS_MA_TIMELINE, #True)
      HideGadget(#LIST_MA_FILES, #False)
      ResizeGadget(#LIST_MA_FILES, 12, 42, cw, totalH)
  EndSelect
  DrawMAViewSwitcher()
  DrawFluentTable(#LIST_MA_FILES)
  DrawMATimeline()
EndProcedure

Procedure HandleMAViewSwitcherEvent(evType)
  If Not IsGadget(#BTN_MA_VIEW) : ProcedureReturn : EndIf
  Protected w = GadgetWidth(#BTN_MA_VIEW)
  Protected mx = DesktopUnscaledX(GetGadgetAttribute(#BTN_MA_VIEW, #PB_Canvas_MouseX))
  Protected segW.d = (w - 6) / 3.0
  Protected seg = Int((mx - 3) / segW)
  If seg < 0 : seg = 0 : EndIf
  If seg > 2 : seg = 2 : EndIf
  
  Select evType
    Case #PB_EventType_MouseMove
      If gMAViewHover <> seg
        gMAViewHover = seg
        DrawMAViewSwitcher()
      EndIf
    Case #PB_EventType_MouseLeave
      If gMAViewHover <> -1
        gMAViewHover = -1
        DrawMAViewSwitcher()
      EndIf
    Case #PB_EventType_LeftButtonDown
      If seg = 0 : SetMAViewMode(2) ; List
      ElseIf seg = 1 : SetMAViewMode(1) ; Timeline
      Else : SetMAViewMode(0) : EndIf ; Both
  EndSelect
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
  
  gMAFileCount = 0 : ReDim gMAFiles(0) : FluentTableClear(#LIST_MA_FILES)
  gMASelAnchor = -1 : gMASelStart = -1 : gMASelEnd = -1
  gMATimelineScrollX = 0
  gMAFadeDrag = 0 : gMAFadeDragClip = -1 : gMAFadeHover = 0 : gMAFadeHoverClip = -1
  SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, gColTextMuted)
  SetFluentState(#PROG_MA, 0) : SetFluentButtonDisabled(#BTN_MA_MERGE, #True)
  HideGadget(#BTN_OPEN_FOLDER_MA, #True) : gMALastSavePath = ""
  ResetAudioSortButton()
  UpdateMAFadeControls()
  UpdateMASummary()
  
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
    DrawMATimeline()
    ProcedureReturn
  EndIf
  
  If count = 0
    SetGadgetText(#TXT_STATUS_MA, "No supported audio files found.")
    DrawMATimeline()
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
  QueueMAProbe()
  
  For i = 0 To gMAFileCount - 1
    If HasNumber(GetFilePart(gMAFiles(i))) = #False : unnumberedCount + 1 : EndIf
  Next
  
  SetFluentButtonDisabled(#BTN_MA_MERGE, #False)
  
  If unnumberedCount > 0
    warnMsg = "Found " + Str(gMAFileCount) + " file(s). "
    warnMsg + Str(unnumberedCount) + " file(s) have no number and were placed at the end."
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
  gMASelAnchor = -1 : gMASelStart = -1 : gMASelEnd = -1
  gMATimelineScrollX = 0
  SetGadgetText(#STR_MA_FOLDER, path)
  SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, gColTextMuted)
  SetFluentState(#PROG_MA, 0)
  HideGadget(#BTN_OPEN_FOLDER_MA, #True)
  gMALastSavePath = ""
  ResetAudioSortButton()
  RebuildAudioList()
  QueueMAProbe()
  SetFluentButtonDisabled(#BTN_MA_MERGE, #False)
  SetGadgetText(#TXT_STATUS_MA, "Loaded 1 audio file. Click Start Merge.")
EndProcedure

Procedure OnMAModeChange()
  StopMAProbe()
  SetGadgetText(#STR_MA_FOLDER, "")
  SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, gColTextMuted)
  SetGadgetText(#TXT_STATUS_MA, "Ready. Select input and click Start Merge.")
  SetFluentState(#PROG_MA, 0)
  SetFluentButtonDisabled(#BTN_MA_MERGE, #True)
  HideGadget(#BTN_OPEN_FOLDER_MA, #True)
  FluentTableClear(#LIST_MA_FILES)
  ResetAudioSortButton()
  gMAFileCount = 0 : gMASourceFolder = "" : gMALastSavePath = ""
  gMASelAnchor = -1 : gMASelStart = -1 : gMASelEnd = -1
  gMATimelineScrollX = 0
  gMAFadeDrag = 0 : gMAFadeDragClip = -1 : gMAFadeHover = 0 : gMAFadeHoverClip = -1
  ReDim gMAFiles(0)
  QueueMAProbe()
  UpdateMAFadeControls()
  UpdateMASummary()
  DrawMATimeline()
EndProcedure

Procedure LoadMAInput()
  Protected mode = GetGadgetState(#COMBO_MA_MODE)
  Protected path.s, count = 0
  Protected NewList selectedFiles.s()
  Protected filter.s = "Audio Files (*.mp3;*.wav;*.m4a;*.ogg;*.flac;*.aac;*.wma;*.opus)|*.mp3;*.wav;*.m4a;*.ogg;*.flac;*.aac;*.wma;*.opus|All (*.*)|*.*"
  
  If mode = 0
    path = OpenFileRequester("Select Audio File", GetTabLastDir("merge_audio"), filter, 0)
    If path = "" : ProcedureReturn : EndIf
    If IsAudioMergeSupported(path)
      SaveTabLastDir("merge_audio", path)
      LoadMASingleFile(path)
    Else
      MessageRequester("Alzara Vision", "Unsupported audio format: " + GetFilePart(path))
    EndIf
  ElseIf mode = 1
    path = PathRequester("Select folder with audio files", GetTabLastDir("merge_audio"))
    If path = "" : ProcedureReturn : EndIf
    SaveTabLastDir("merge_audio", path)
    ScanAudioFolder(path)
  Else
    path = OpenFileRequester("Select Audio Files", GetTabLastDir("merge_audio"), filter, 0, #PB_Requester_MultiSelection)
    While path <> ""
      If IsAudioMergeSupported(path)
        AddElement(selectedFiles())
        selectedFiles() = path
        count + 1
      EndIf
      path = NextSelectedFileName()
    Wend
    If count = 0 : ProcedureReturn : EndIf
    SaveTabLastDir("merge_audio", selectedFiles())
    
    ReDim gMAFiles(count - 1)
    gMAFileCount = count
    Protected idx = 0
    ForEach selectedFiles()
      gMAFiles(idx) = selectedFiles()
      idx + 1
    Next
    gMASourceFolder = GetPathPart(gMAFiles(0))
    gMASelAnchor = -1 : gMASelStart = -1 : gMASelEnd = -1
    gMATimelineScrollX = 0
    SetGadgetText(#STR_MA_FOLDER, Str(count) + " file(s) selected")
    SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, gColTextMuted)
    SetFluentState(#PROG_MA, 0)
    HideGadget(#BTN_OPEN_FOLDER_MA, #True)
    gMALastSavePath = ""
    ResetAudioSortButton()
    SortAudioFilesNatural()
    RebuildAudioList()
    QueueMAProbe()
    SetFluentButtonDisabled(#BTN_MA_MERGE, #False)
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
  gMASelAnchor = -1 : gMASelStart = -1 : gMASelEnd = -1
  gMATimelineScrollX = 0
  SetGadgetState(#COMBO_MA_MODE, 2)
  SetGadgetText(#STR_MA_FOLDER, Str(validCount) + " file(s) selected")
  SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, gColTextMuted)
  SetFluentState(#PROG_MA, 0)
  HideGadget(#BTN_OPEN_FOLDER_MA, #True)
  gMALastSavePath = ""
  ResetAudioSortButton()
  SortAudioFilesNatural()
  RebuildAudioList()
  QueueMAProbe()
  SetFluentButtonDisabled(#BTN_MA_MERGE, #False)
  SetGadgetText(#TXT_STATUS_MA, "Loaded " + Str(validCount) + " audio file(s). Check order, then Start Merge.")
EndProcedure

Procedure MoveAudioItemUp()
  Protected sel = FluentTableGetSelected(#LIST_MA_FILES)
  If sel <= 0 Or sel >= gMAFileCount : ProcedureReturn : EndIf
  Protected tmp.s = gMAFiles(sel)
  gMAFiles(sel) = gMAFiles(sel - 1)
  gMAFiles(sel - 1) = tmp
  gMASelAnchor = sel - 1
  gMASelStart = sel - 1
  gMASelEnd = sel - 1
  SwapAudioListItems(sel - 1, sel)
  ForceSelectItem(#LIST_MA_FILES, sel - 1)
  ScrollMATimelineToClip(sel - 1)
  DrawMATimeline()
  ResetAudioSortButton()
EndProcedure

Procedure MoveAudioItemDown()
  Protected sel = FluentTableGetSelected(#LIST_MA_FILES)
  If sel < 0 Or sel >= gMAFileCount - 1 : ProcedureReturn : EndIf
  Protected tmp.s = gMAFiles(sel)
  gMAFiles(sel) = gMAFiles(sel + 1)
  gMAFiles(sel + 1) = tmp
  gMASelAnchor = sel + 1
  gMASelStart = sel + 1
  gMASelEnd = sel + 1
  SwapAudioListItems(sel, sel + 1)
  ForceSelectItem(#LIST_MA_FILES, sel + 1)
  ScrollMATimelineToClip(sel + 1)
  DrawMATimeline()
  ResetAudioSortButton()
EndProcedure

Procedure RemoveSelectedAudioItem()
  Protected rStart = -1, rEnd = -1
  If gMASelStart >= 0 And gMASelEnd >= gMASelStart And gMASelStart < gMAFileCount
    rStart = gMASelStart
    rEnd = gMASelEnd
    If rEnd >= gMAFileCount : rEnd = gMAFileCount - 1 : EndIf
  Else
    Protected sel = FluentTableGetSelected(#LIST_MA_FILES)
    If sel >= 0 And sel < gMAFileCount
      rStart = sel
      rEnd = sel
    EndIf
  EndIf
  If rStart < 0 : ProcedureReturn : EndIf
  
  Protected removeCount = rEnd - rStart + 1
  Protected i
  For i = rStart To gMAFileCount - 1 - removeCount
    gMAFiles(i) = gMAFiles(i + removeCount)
  Next
  gMAFileCount - removeCount
  If gMAFileCount > 0 : ReDim gMAFiles(gMAFileCount - 1) : Else : ReDim gMAFiles(0) : EndIf
  
  If gMAFileCount > 0
    Protected newSel = rStart
    If newSel >= gMAFileCount : newSel = gMAFileCount - 1 : EndIf
    gMASelAnchor = newSel
    gMASelStart = newSel
    gMASelEnd = newSel
  Else
    gMASelAnchor = -1
    gMASelStart = -1
    gMASelEnd = -1
  EndIf
  
  RebuildAudioList()
  QueueMAProbe()
  UpdateMAFadeControls()
  If gMAFileCount > 0
    ForceSelectItem(#LIST_MA_FILES, gMASelStart)
  EndIf
  If gMAFileCount = 0
    SetFluentButtonDisabled(#BTN_MA_MERGE, #True)
    SetGadgetText(#TXT_STATUS_MA, "List is empty.")
  ElseIf removeCount > 1
    SetGadgetText(#TXT_STATUS_MA, "Removed " + Str(removeCount) + " file(s). " + Str(gMAFileCount) + " remaining.")
  Else
    SetGadgetText(#TXT_STATUS_MA, Str(gMAFileCount) + " file(s) in list.")
  EndIf
EndProcedure

Procedure ReloadAudioFolder()
  If gMASourceFolder <> "" And GetGadgetState(#COMBO_MA_MODE) = 1
    ScanAudioFolder(gMASourceFolder)
  EndIf
EndProcedure

Procedure PlaySelectedAudio()
  Protected sel = FluentTableGetSelected(#LIST_MA_FILES)
  If sel >= 0 And sel < gMAFileCount
    If IsMASilenceClip(gMAFiles(sel))
      EditMASilenceClip(sel)
    Else
      Protected filePath.s = gMAFiles(sel)
      If FileSize(filePath) > 0 : RunProgram(filePath, "", "") : EndIf
    EndIf
  EndIf
EndProcedure

Procedure.s FormatMASecondsPreview(ms.q)
  If ms <= 0 : ProcedureReturn "0 s" : EndIf
  Protected sec.d = ms / 1000.0
  If ms % 1000 = 0
    ProcedureReturn Str(ms / 1000) + " s"
  ElseIf ms % 100 = 0
    ProcedureReturn StrD(sec, 1) + " s"
  ElseIf ms % 10 = 0
    ProcedureReturn StrD(sec, 2) + " s"
  EndIf
  ProcedureReturn StrD(sec, 3) + " s"
EndProcedure

Procedure.q ShowMASilenceModal(title.s, defaultMs.q)
  Protected result.q = -1
  If defaultMs < 50 : defaultMs = 1000 : EndIf
  
  Protected dlgW = 280, dlgH = 148
  Protected dlg = OpenWindow(#PB_Any, 0, 0, dlgW, dlgH, title, #PB_Window_SystemMenu | #PB_Window_WindowCentered, WindowID(#WIN_MAIN))
  If Not dlg : ProcedureReturn -1 : EndIf
  SetWindowColor(dlg, gColSurface)
  
  Protected lbl = TextGadget(#PB_Any, 16, 14, dlgW - 32, 18, "Duration in milliseconds (ms):")
  SetGadgetColor(lbl, #PB_Gadget_BackColor, gColSurface)
  SetGadgetColor(lbl, #PB_Gadget_FrontColor, gColText)
  SetGadgetFont(lbl, FontID(gFontLabel))
  
  Protected strMs = StringGadget(#PB_Any, 16, 38, dlgW - 32, 26, Str(defaultMs), #PB_String_Numeric)
  SetGadgetFont(strMs, FontID(gFontBody))
  
  Protected lblSec = TextGadget(#PB_Any, 16, 70, dlgW - 32, 20, "= " + FormatMASecondsPreview(defaultMs))
  SetGadgetColor(lblSec, #PB_Gadget_BackColor, gColSurface)
  SetGadgetColor(lblSec, #PB_Gadget_FrontColor, RGB(180, 83, 9))
  SetGadgetFont(lblSec, FontID(gFontLabel))
  
  Protected btnOk = ButtonGadget(#PB_Any, dlgW - 180, 102, 78, 30, "OK", #PB_Button_Default)
  Protected btnCancel = ButtonGadget(#PB_Any, dlgW - 94, 102, 78, 30, "Cancel")
  
  AddKeyboardShortcut(dlg, #PB_Shortcut_Return, 1)
  AddKeyboardShortcut(dlg, #PB_Shortcut_Escape, 2)
  SetActiveGadget(strMs)
  
  DisableWindow(#WIN_MAIN, #True)
  Protected done.b = #False
  Protected ev, evG, evT, curRaw.s, curMs.q
  
  Repeat
    ev = WaitWindowEvent()
    If EventWindow() = dlg
      Select ev
        Case #PB_Event_CloseWindow
          done = #True
        Case #PB_Event_Menu
          If EventMenu() = 1
            curMs = Val(Trim(GetGadgetText(strMs)))
            If curMs >= 50
              If curMs > 300000 : curMs = 300000 : EndIf
              result = curMs
              done = #True
            Else
              SetGadgetColor(lblSec, #PB_Gadget_FrontColor, RGB(200, 0, 0))
              SetGadgetText(lblSec, "Minimum: 50 ms (0.05 s)")
            EndIf
          ElseIf EventMenu() = 2
            done = #True
          EndIf
        Case #PB_Event_Gadget
          evG = EventGadget()
          evT = EventType()
          If evG = strMs And evT = #PB_EventType_Change
            curRaw = Trim(GetGadgetText(strMs))
            If curRaw = ""
              SetGadgetColor(lblSec, #PB_Gadget_FrontColor, gColTextMuted)
              SetGadgetText(lblSec, "Enter duration (min 50 ms)")
              DisableGadget(btnOk, #True)
            Else
              curMs = Val(curRaw)
              If curMs < 50
                SetGadgetColor(lblSec, #PB_Gadget_FrontColor, RGB(200, 0, 0))
                SetGadgetText(lblSec, "Minimum: 50 ms (0.05 s)")
                DisableGadget(btnOk, #True)
              Else
                If curMs > 300000 : curMs = 300000 : EndIf
                SetGadgetColor(lblSec, #PB_Gadget_FrontColor, RGB(180, 83, 9))
                SetGadgetText(lblSec, "= " + FormatMASecondsPreview(curMs))
                DisableGadget(btnOk, #False)
              EndIf
            EndIf
          ElseIf evG = btnOk And evT = #PB_EventType_LeftClick
            curMs = Val(Trim(GetGadgetText(strMs)))
            If curMs >= 50
              If curMs > 300000 : curMs = 300000 : EndIf
              result = curMs
              done = #True
            EndIf
          ElseIf evG = btnCancel And evT = #PB_EventType_LeftClick
            done = #True
          EndIf
      EndSelect
    EndIf
  Until done
  
  DisableWindow(#WIN_MAIN, #False)
  CloseWindow(dlg)
  ProcedureReturn result
EndProcedure

Procedure AddMASilenceClip()
  Protected ms.q = ShowMASilenceModal("Insert Silence", 1000)
  If ms < 50 : ProcedureReturn : EndIf
  
  Protected durSec.d = ms / 1000.0
  Protected key.s = #MA_SILENCE_PREFIX + Str(gMASilenceNextId)
  gMASilenceNextId + 1
  
  gMAClips(key)\durationSec = durSec
  gMAClips(key)\fadeIn = 0.0
  gMAClips(key)\fadeOut = 0.0
  gMAClips(key)\isSilence = #True
  gMAClips(key)\probed = #True
  gMAClips(key)\loading = #False
  gMAClips(key)\waveCount = 0
  
  ; Insert after currently selected clip; if none selected, insert at the beginning (0)
  Protected sel = FluentTableGetSelected(#LIST_MA_FILES)
  Protected insertPos = 0
  If sel >= 0 And sel < gMAFileCount
    insertPos = sel + 1
  EndIf
  
  gMAFileCount + 1
  ReDim gMAFiles(gMAFileCount - 1)
  Protected i
  For i = gMAFileCount - 1 To insertPos + 1 Step -1
    gMAFiles(i) = gMAFiles(i - 1)
  Next
  gMAFiles(insertPos) = key
  
  gMASelAnchor = insertPos
  gMASelStart = insertPos
  gMASelEnd = insertPos
  ResetAudioSortButton()
  RebuildAudioList()
  ForceSelectItem(#LIST_MA_FILES, insertPos)
  UpdateMAFadeControls()
  ScrollMATimelineToClip(insertPos)
  DrawMATimeline()
  SetFluentButtonDisabled(#BTN_MA_MERGE, #False)
  SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, gColTextMuted)
  SetGadgetText(#TXT_STATUS_MA, "Inserted " + FormatMASilenceMs(durSec) + " silence at position #" + Str(insertPos + 1) + ".")
EndProcedure

Procedure EditMASilenceClip(idx)
  If idx < 0 Or idx >= gMAFileCount : ProcedureReturn : EndIf
  If Not IsMASilenceClip(gMAFiles(idx)) : ProcedureReturn : EndIf
  If Not FindMapElement(gMAClips(), gMAFiles(idx)) : ProcedureReturn : EndIf
  
  Protected curMs.q = Int(Round(gMAClips()\durationSec * 1000.0, #PB_Round_Nearest))
  If curMs < 50 : curMs = 1000 : EndIf
  Protected ms.q = ShowMASilenceModal("Edit Silence", curMs)
  If ms < 50 : ProcedureReturn : EndIf
  
  gMAClips(gMAFiles(idx))\durationSec = ms / 1000.0
  FluentTableSetCell(#LIST_MA_FILES, idx, 1, MAClipDisplayName(gMAFiles(idx)))
  FluentTableSetCell(#LIST_MA_FILES, idx, 2, MAClipMetaStr(gMAFiles(idx)))
  UpdateMASummary()
  DrawMATimeline()
  SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, gColTextMuted)
  SetGadgetText(#TXT_STATUS_MA, "Silence #" + Str(idx + 1) + " updated to " + FormatMASilenceMs(gMAClips(gMAFiles(idx))\durationSec) + ".")
EndProcedure

Procedure DoAudioSortToggle()
  If gMAFileCount < 2 : ProcedureReturn : EndIf
  
  If gMASortAscending
    SortAudioFilesAZ()
    gMASortAscending = #False
    SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, gColTextMuted)
    SetGadgetText(#TXT_STATUS_MA, Str(gMAFileCount) + " file(s). Sorted A " + Chr($2192) + " Z.")
  Else
    ReverseAudioFiles()
    gMASortAscending = #True
    SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, gColTextMuted)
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
  If defaultDir = ""
    For i = 0 To gMAFileCount - 1
      If Not IsMASilenceClip(gMAFiles(i))
        defaultDir = GetPathPart(gMAFiles(i))
        Break
      EndIf
    Next
  EndIf
  If defaultDir = "" : defaultDir = GetUserDirectory(#PB_Directory_Desktop) : EndIf
  
  If GetFluentState(#CHK_CUSTOM_SAVE_MA) = #PB_Checkbox_Checked
    savePath = SaveFileRequester("Save Merged Audio As...", defaultDir + "Merged_Audio." + ext, UCase(ext) + " (*." + ext + ")|*." + ext, 0)
    If savePath = "" : ProcedureReturn : EndIf
  Else
    savePath = defaultDir + "Merged_Audio." + ext
  EndIf
  
  SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, gColTextMuted)
  SetFluentState(#PROG_MA, 0) : HideGadget(#BTN_OPEN_FOLDER_MA, #True)
  gMACancelled = #False : gMALastSavePath = ""
  
  ; Check if any silence clip is present (normalize sample rate & layout for seamless concat)
  Protected hasSilence.b = #False
  For i = 0 To gMAFileCount - 1
    If IsMASilenceClip(gMAFiles(i))
      hasSilence = #True
      Break
    EndIf
  Next
  
  ; Build ffmpeg filter_complex concat command (with optional silence & per-clip fade in/out)
  args = "-y -loglevel quiet"
  filterStr = ""
  Protected concatInputs.s = ""
  For i = 0 To gMAFileCount - 1
    If IsMASilenceClip(gMAFiles(i))
      Protected silDurM.d = 1.0
      If FindMapElement(gMAClips(), gMAFiles(i)) And gMAClips()\durationSec > 0.0
        silDurM = gMAClips()\durationSec
      EndIf
      args + " -f lavfi -t " + MVFFmpegNum(silDurM) + " -i anullsrc=r=44100:cl=stereo"
      Protected silLbl.s = "[a" + Str(i) + "]"
      If filterStr <> "" : filterStr + ";" : EndIf
      filterStr + "[" + Str(i) + ":a]aresample=44100,aformat=channel_layouts=stereo" + silLbl
      concatInputs + silLbl
    Else
      args + " -i " + Chr(34) + gMAFiles(i) + Chr(34)
      ClampMAClipFades(i)
      Protected fadeFilter.s = ""
      If FindMapElement(gMAClips(), gMAFiles(i))
        If gMAClips()\fadeIn > 0.0
          fadeFilter + "afade=t=in:st=0:d=" + MVFFmpegNum(gMAClips()\fadeIn)
        EndIf
        If gMAClips()\fadeOut > 0.0 And gMAClips()\durationSec > 0.0
          Protected fadeOutSt.d = gMAClips()\durationSec - gMAClips()\fadeOut
          If fadeOutSt < 0.0 : fadeOutSt = 0.0 : EndIf
          If fadeFilter <> "" : fadeFilter + "," : EndIf
          fadeFilter + "afade=t=out:st=" + MVFFmpegNum(fadeOutSt) + ":d=" + MVFFmpegNum(gMAClips()\fadeOut)
        EndIf
      EndIf
      If hasSilence Or fadeFilter <> ""
        Protected lblIn.s = "[a" + Str(i) + "]"
        If filterStr <> "" : filterStr + ";" : EndIf
        filterStr + "[" + Str(i) + ":a]"
        If hasSilence
          filterStr + "aresample=44100,aformat=channel_layouts=stereo"
          If fadeFilter <> "" : filterStr + "," : EndIf
        EndIf
        filterStr + fadeFilter + lblIn
        concatInputs + lblIn
      Else
        concatInputs + "[" + Str(i) + ":a]"
      EndIf
    EndIf
  Next
  If filterStr <> "" : filterStr + ";" : EndIf
  filterStr + concatInputs + "concat=n=" + Str(gMAFileCount) + ":v=0:a=1[outa]"
  
  args + " -filter_complex " + Chr(34) + filterStr + Chr(34)
  args + " -map " + Chr(34) + "[outa]" + Chr(34)
  args + " -c:a " + codec
  
  If ext <> "wav" And ext <> "flac" And brIdx > 0
    args + " -b:a " + GetGadgetItemText(#COMBO_MA_BITRATE, brIdx)
  EndIf
  
  args + " -progress pipe:1 " + Chr(34) + savePath + Chr(34)
  WriteLog("--- DoMergeAudio ---")
  WriteLog("MergeAudio Args: " + args)
  
  SetFluentButtonDisabled(#BTN_MA_MERGE, #True) : SetFluentButtonDisabled(#BTN_MA_BROWSE, #True)
  DisableGadget(#BTN_MA_MOVE_UP, #True) : DisableGadget(#BTN_MA_MOVE_DOWN, #True)
  DisableGadget(#BTN_MA_ADD_SILENCE, #True) : DisableGadget(#BTN_MA_REMOVE_ITEM, #True)
  DisableGadget(#BTN_MA_RELOAD_LIST, #True) : DisableGadget(#BTN_MA_SORT_AZ, #True)
  DisableGadget(#COMBO_MA_FORMAT, #True) : DisableGadget(#COMBO_MA_BITRATE, #True) : DisableGadget(#COMBO_MA_MODE, #True)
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
    SetFluentState(#PROG_MA, 100)
    SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, RGB(0, 160, 0))
    SetGadgetText(#TXT_STATUS_MA, "By the Great Alzara!  (" + FileSizeStr(FileSize(savePath)) + ")")
    HideGadget(#BTN_OPEN_FOLDER_MA, #False)
    MessageRequester(#APP_TITLE, "Audio merge completed!" + #CRLF$ + "Saved: " + savePath)
  EndIf
  
  mergeAudioUnlock:
  SetFluentButtonDisabled(#BTN_MA_MERGE, #False) : SetFluentButtonDisabled(#BTN_MA_BROWSE, #False)
  DisableGadget(#BTN_MA_MOVE_UP, #False) : DisableGadget(#BTN_MA_MOVE_DOWN, #False)
  DisableGadget(#BTN_MA_ADD_SILENCE, #False) : DisableGadget(#BTN_MA_REMOVE_ITEM, #False)
  DisableGadget(#BTN_MA_RELOAD_LIST, #False) : DisableGadget(#BTN_MA_SORT_AZ, #False)
  DisableGadget(#COMBO_MA_FORMAT, #False) : DisableGadget(#COMBO_MA_BITRATE, #False) : DisableGadget(#COMBO_MA_MODE, #False)
  HideGadget(#BTN_CANCEL_MA, #True)
EndProcedure

; IDE Options = PureBasic 6.20 (Windows - x64)
; EnableXP
; DPIAware
