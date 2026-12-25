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

Structure MAClipInfo
  durationSec.d
  probed.b
  loading.b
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

; --- Cursor State ---
Global gMAGrabCursorActive.b = #False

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

Procedure.s MAClipMetaStr(filePath.s)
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
  For i = 0 To gMAFileCount - 1
    fSize = FileSize(gMAFiles(i))
    If fSize > 0 : totalBytes + fSize : EndIf
    If FindMapElement(gMAClips(), gMAFiles(i)) And gMAClips()\durationSec > 0.0
      totalDur + gMAClips()\durationSec
      durCount + 1
    EndIf
  Next
  If gMAFileCount = 0
    SetGadgetText(#TXT_MA_SUMMARY, "0 files")
  ElseIf durCount > 0
    SetGadgetText(#TXT_MA_SUMMARY, Str(gMAFileCount) + " file(s) • " + FormatMVDuration(totalDur) + " (" + FileSizeStr(totalBytes) + ")")
  Else
    SetGadgetText(#TXT_MA_SUMMARY, Str(gMAFileCount) + " file(s) (" + FileSizeStr(totalBytes) + ")")
  EndIf
EndProcedure

Procedure RebuildAudioList()
  Protected i
  FluentTableClear(#LIST_MA_FILES)
  For i = 0 To gMAFileCount - 1
    FluentTableAddRow(#LIST_MA_FILES, Str(i + 1), GetFilePart(gMAFiles(i)), MAClipMetaStr(gMAFiles(i)))
  Next
  DrawFluentTable(#LIST_MA_FILES)
  UpdateMASummary()
  DrawMATimeline()
EndProcedure

Procedure SwapAudioListItems(idxA, idxB)
  If idxA < 0 Or idxA >= gMAFileCount : ProcedureReturn : EndIf
  If idxB < 0 Or idxB >= gMAFileCount : ProcedureReturn : EndIf
  FluentTableSetCell(#LIST_MA_FILES, idxA, 1, GetFilePart(gMAFiles(idxA)))
  FluentTableSetCell(#LIST_MA_FILES, idxA, 2, MAClipMetaStr(gMAFiles(idxA)))
  FluentTableSetCell(#LIST_MA_FILES, idxB, 1, GetFilePart(gMAFiles(idxB)))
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
    If FindMapElement(gMAClips(), gMAFiles(i)) And gMAClips()\probed = #False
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

Procedure QueueMAProbe()
  Protected i
  Protected NewMap active.b()
  For i = 0 To gMAFileCount - 1
    active(gMAFiles(i)) = #True
    If Not FindMapElement(gMAClips(), gMAFiles(i))
      gMAClips(gMAFiles(i))\durationSec = 0.0
      gMAClips(gMAFiles(i))\probed = #False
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
      FluentTableSetCell(#LIST_MA_FILES, i, 2, MAClipMetaStr(gMAFiles(i)))
    EndIf
  Next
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
Procedure SetMATimelineCursor(grabbing.b)
  If Not IsGadget(#CANVAS_MA_TIMELINE) : ProcedureReturn : EndIf
  If grabbing
    Protected hCur.i = EnsureMVGrabCursor()
    If hCur
      If Not gMAGrabCursorActive
        gMAGrabCursorActive = #True
        SetGadgetAttribute(#CANVAS_MA_TIMELINE, #PB_Canvas_CustomCursor, hCur)
      EndIf
      ProcedureReturn
    EndIf
  EndIf
  If gMAGrabCursorActive
    gMAGrabCursorActive = #False
    SetGadgetAttribute(#CANVAS_MA_TIMELINE, #PB_Canvas_Cursor, #PB_Cursor_Default)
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
  Protected minClipW.d = 108.0, maxClipW.d = 260.0
  If gMAViewMode = 1 : minClipW = 132.0 : maxClipW = 320.0 : EndIf
  
  Protected curX.d = padX
  For i = 0 To gMAFileCount - 1
    Protected d.d = 10.0
    If FindMapElement(gMAClips(), gMAFiles(i)) And gMAClips()\durationSec > 0.0
      d = gMAClips()\durationSec
    EndIf
    Protected cw.d = (d / estTotalDur) * availW
    If cw < minClipW : cw = minClipW : EndIf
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
          
          ; Waveform bars
          If FindMapElement(gMAClips(), gMAFiles(i)) And gMAClips()\waveCount > 0 And Not gMAClips()\loading And cwDraw > 16
            SaveVectorState()
            AddRoundRectPath(cx + 3, waveTop, cwDraw - 6, waveH, 3)
            ClipPath()
            
            Protected wCount = gMAClips()\waveCount
            Protected waveMidY.d = waveTop + waveH / 2.0
            Protected waveMaxH.d = waveH * 0.44
            Protected barStep.d = 3.0
            Protected numBars = Int((cwDraw - 10) / barStep)
            If numBars < 1 : numBars = 1 : EndIf
            Protected bi, bIdx
            For bi = 0 To numBars - 1
              bIdx = Int((bi * wCount) / numBars)
              If bIdx >= wCount : bIdx = wCount - 1 : EndIf
              Protected amp.d = gMAClips()\wave[bIdx]
              Protected bx.d = cx + 5 + bi * barStep
              Protected bh.d = amp * waveMaxH * 2.0
              If bh < 2.0 : bh = 2.0 : EndIf
              VectorSourceColor(RGBA(5, 150, 105, 210))
              AddPathBox(bx, waveMidY - bh / 2.0, 2.0, bh)
              FillPath()
            Next
            RestoreVectorState()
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
          Protected pFooterH2 = DesktopScaledY(24)
          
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
          
          ; Filename footer
          Protected fName.s = TruncateTextToWidth(GetFilePart(gMAFiles(i)), pcw2 - DesktopScaledX(12))
          DrawText(pcx2 + DesktopScaledX(6), pTrackTop + pTrackH - pFooterH2 + (pFooterH2 - TextHeight(fName)) / 2, fName, RGB(6, 78, 59))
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
      If gMAScrollDrag And gMATimelineMaxScroll > 0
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
        If hov <> gMAHoverClip
          gMAHoverClip = hov
          DrawMATimeline()
        EndIf
        SetMATimelineCursor(#False)
      EndIf
      
    Case #PB_EventType_MouseLeave
      SetMATimelineCursor(#False)
      If gMAHoverClip <> -1 And gMADragIdx = -1
        gMAHoverClip = -1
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
            SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, gColTextMuted)
            SetGadgetText(#TXT_STATUS_MA, "Selected " + Str(gMASelEnd - gMASelStart + 1) + " audio file(s) (#" + Str(gMASelStart + 1) + " - #" + Str(gMASelEnd + 1) + ").")
            DrawMATimeline()
            ProcedureReturn
          EndIf
          gMASelAnchor = hit
          gMASelStart = hit
          gMASelEnd = hit
          FluentTableSetSelected(#LIST_MA_FILES, hit)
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
          SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, gColTextMuted)
          SetGadgetText(#TXT_STATUS_MA, "Moved '" + GetFilePart(movedFile) + "' to position #" + Str(targetIdx + 1) + ".")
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
          If FileSize(gMAFiles(dblHit)) > 0 : RunProgram(gMAFiles(dblHit), "", "") : EndIf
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
  Select gMAViewMode
    Case 0 ; Both (List + Timeline)
      HideGadget(#LIST_MA_FILES, #False)
      HideGadget(#CANVAS_MA_TIMELINE, #False)
      ResizeGadget(#LIST_MA_FILES, 12, 42, 696, 176)
      ResizeGadget(#CANVAS_MA_TIMELINE, 12, 226, 696, 158)
    Case 1 ; Timeline Only
      HideGadget(#LIST_MA_FILES, #True)
      HideGadget(#CANVAS_MA_TIMELINE, #False)
      ResizeGadget(#CANVAS_MA_TIMELINE, 12, 42, 696, 342)
    Case 2 ; List Only
      HideGadget(#CANVAS_MA_TIMELINE, #True)
      HideGadget(#LIST_MA_FILES, #False)
      ResizeGadget(#LIST_MA_FILES, 12, 42, 696, 342)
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
  SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, gColTextMuted)
  SetFluentState(#PROG_MA, 0) : SetFluentButtonDisabled(#BTN_MA_MERGE, #True)
  HideGadget(#BTN_OPEN_FOLDER_MA, #True) : gMALastSavePath = ""
  ResetAudioSortButton()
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
  ReDim gMAFiles(0)
  QueueMAProbe()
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
    Protected filePath.s = gMAFiles(sel)
    If FileSize(filePath) > 0 : RunProgram(filePath, "", "") : EndIf
  EndIf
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
  If defaultDir = "" : defaultDir = GetPathPart(gMAFiles(0)) : EndIf
  
  If GetFluentState(#CHK_CUSTOM_SAVE_MA) = #PB_Checkbox_Checked
    savePath = SaveFileRequester("Save Merged Audio As...", defaultDir + "Merged_Audio." + ext, UCase(ext) + " (*." + ext + ")|*." + ext, 0)
    If savePath = "" : ProcedureReturn : EndIf
  Else
    savePath = defaultDir + "Merged_Audio." + ext
  EndIf
  
  SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, gColTextMuted)
  SetFluentState(#PROG_MA, 0) : HideGadget(#BTN_OPEN_FOLDER_MA, #True)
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
  
  SetFluentButtonDisabled(#BTN_MA_MERGE, #True) : SetFluentButtonDisabled(#BTN_MA_BROWSE, #True)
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
    SetFluentState(#PROG_MA, 100)
    SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_FrontColor, RGB(0, 160, 0))
    SetGadgetText(#TXT_STATUS_MA, "By the Great Alzara!  (" + FileSizeStr(FileSize(savePath)) + ")")
    HideGadget(#BTN_OPEN_FOLDER_MA, #False)
    MessageRequester(#APP_TITLE, "Audio merge completed!" + #CRLF$ + "Saved: " + savePath)
  EndIf
  
  mergeAudioUnlock:
  SetFluentButtonDisabled(#BTN_MA_MERGE, #False) : SetFluentButtonDisabled(#BTN_MA_BROWSE, #False)
  DisableGadget(#BTN_MA_MOVE_UP, #False) : DisableGadget(#BTN_MA_MOVE_DOWN, #False)
  DisableGadget(#BTN_MA_REMOVE_ITEM, #False) : DisableGadget(#BTN_MA_RELOAD_LIST, #False)
  DisableGadget(#BTN_MA_SORT_AZ, #False) : DisableGadget(#COMBO_MA_FORMAT, #False)
  DisableGadget(#COMBO_MA_BITRATE, #False) : DisableGadget(#COMBO_MA_MODE, #False)
  HideGadget(#BTN_CANCEL_MA, #True)
EndProcedure

; IDE Options = PureBasic 6.20 (Windows - x64)
; EnableXP
; DPIAware
