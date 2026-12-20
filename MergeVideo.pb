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
Structure MVClipInfo
  durationSec.d
  thumbImg.i
  probed.b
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

Global gMVProbeProc.i = 0
Global gMVProbePath.s = ""
Global gMVProbeThumbPath.s = ""
Global gMVProbeErrFile.s = ""
Global gMVProbeRetryZero.b = #False
Global gMVProbeTimerActive.b = #False
Global gMVProbeSeq.i = 0

Declare DrawMVTimeline()
Declare QueueMVProbe()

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
  Protected trackTop = rulerH + 6
  Protected trackH = h - trackTop - scrollH - 4
  If trackH < 40 : trackH = 40 : EndIf
  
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
      AddPathBox(2, 1, w - 90, rulerH - 1)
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
          Protected isSel = Bool(i = selIdx)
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
    
    StopVectorDrawing()
  EndIf
  
  ; 2D Drawing pass for crisp text, pills, and ruler labels (consistent with FluentUI)
  If StartDrawing(CanvasOutput(#CANVAS_MV_TIMELINE))
    DrawingMode(#PB_2DDrawing_Transparent)
    DrawingFont(FontID(gFontBodySm))
    
    If gFileCount = 0
      Protected emptyTxt.s = "Add videos to arrange them visually on the timeline"
      DrawText((pw - TextWidth(emptyTxt)) / 2, DesktopScaledY(rulerH) + (ph - DesktopScaledY(rulerH) - TextHeight(emptyTxt)) / 2, emptyTxt, gColTextMuted)
    Else
      ; Ruler cumulative timestamps
      Protected cumSec.d = 0.0, lastLblX.d = -100.0
      Protected pRulerH = DesktopScaledY(rulerH)
      ClipOutput(DesktopScaledX(2), DesktopScaledY(1), DesktopScaledX(w - 92), DesktopScaledY(rulerH - 1))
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
      
      ; Total duration on top-right of ruler
      Protected totStr.s = "Total: " + FormatMVDuration(totalDur)
      If totalDur <= 0.0 : totStr = Str(gFileCount) + " clip(s)" : EndIf
      DrawText(pw - TextWidth(totStr) - DesktopScaledX(10), (pRulerH - TextHeight(totStr)) / 2, totStr, gColPrimary)
      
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
          Protected isSel2 = Bool(i = selIdx)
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

Procedure HandleMVTimelineEvent(evType)
  If Not IsGadget(#CANVAS_MV_TIMELINE) : ProcedureReturn : EndIf
  Protected w = GadgetWidth(#CANVAS_MV_TIMELINE)
  Protected h = GadgetHeight(#CANVAS_MV_TIMELINE)
  Protected mx = DesktopUnscaledX(GetGadgetAttribute(#CANVAS_MV_TIMELINE, #PB_Canvas_MouseX))
  Protected my = DesktopUnscaledY(GetGadgetAttribute(#CANVAS_MV_TIMELINE, #PB_Canvas_MouseY))
  
  Select evType
    Case #PB_EventType_MouseMove
      If gMVScrollDrag And gMVTimelineMaxScroll > 0
        Protected sbW.d = w - 16
        Protected ratio.d = (mx - 8 - gMVScrollDragOffset) / sbW
        gMVTimelineScrollX = ratio * (gMVTimelineMaxScroll + w * 0.2)
        If gMVTimelineScrollX < 0 : gMVTimelineScrollX = 0 : EndIf
        If gMVTimelineScrollX > gMVTimelineMaxScroll : gMVTimelineScrollX = gMVTimelineMaxScroll : EndIf
        DrawMVTimeline()
      ElseIf gMVDragIdx >= 0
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
        Protected hov = HitTestMVTimeline(mx)
        If my <= 22 Or my >= h - 14 : hov = -1 : EndIf
        If hov <> gMVHoverClip
          gMVHoverClip = hov
          DrawMVTimeline()
        EndIf
      EndIf
      
    Case #PB_EventType_MouseLeave
      If gMVHoverClip <> -1 And gMVDragIdx = -1
        gMVHoverClip = -1
        DrawMVTimeline()
      EndIf
      
    Case #PB_EventType_LeftButtonDown
      If gFileCount = 0 : ProcedureReturn : EndIf
      If my >= h - 14 And gMVTimelineMaxScroll > 0
        gMVScrollDrag = #True
        gMVScrollDragOffset = 10
        ProcedureReturn
      EndIf
      If my > 22
        Protected hit = HitTestMVTimeline(mx)
        If hit >= 0
          FluentTableSetSelected(#LIST_VIDEOS, hit)
          gMVDragIdx = hit
          gMVDragStartX = mx
          gMVDragActive = #False
          gMVDropSlot = hit
          DrawMVTimeline()
        EndIf
      EndIf
      
    Case #PB_EventType_LeftButtonUp
      gMVScrollDrag = #False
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
      If my > 22
        Protected dblHit = HitTestMVTimeline(mx)
        If dblHit >= 0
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

Procedure ToggleMVViewMode()
  gMVViewMode = (gMVViewMode + 1) % 3
  Select gMVViewMode
    Case 0 ; Both (List + Timeline)
      HideGadget(#LIST_VIDEOS, #False)
      HideGadget(#BTN_MOVE_UP, #False)
      HideGadget(#BTN_MOVE_DOWN, #False)
      HideGadget(#CANVAS_MV_TIMELINE, #False)
      ResizeGadget(#LIST_VIDEOS, 12, 10, 660, 188)
      ResizeGadget(#BTN_MOVE_UP, 680, 74, 28, 28)
      ResizeGadget(#BTN_MOVE_DOWN, 680, 108, 28, 28)
      ResizeGadget(#CANVAS_MV_TIMELINE, 12, 204, 696, 188)
      gFluentBtns(Str(#BTN_MV_VIEW))\text = "View: Both"
    Case 1 ; Timeline Only
      HideGadget(#LIST_VIDEOS, #True)
      HideGadget(#BTN_MOVE_UP, #True)
      HideGadget(#BTN_MOVE_DOWN, #True)
      HideGadget(#CANVAS_MV_TIMELINE, #False)
      ResizeGadget(#CANVAS_MV_TIMELINE, 12, 10, 696, 382)
      gFluentBtns(Str(#BTN_MV_VIEW))\text = "View: Timeline"
    Case 2 ; List Only
      HideGadget(#CANVAS_MV_TIMELINE, #True)
      HideGadget(#LIST_VIDEOS, #False)
      HideGadget(#BTN_MOVE_UP, #False)
      HideGadget(#BTN_MOVE_DOWN, #False)
      ResizeGadget(#LIST_VIDEOS, 12, 10, 660, 382)
      ResizeGadget(#BTN_MOVE_UP, 680, 168, 28, 28)
      ResizeGadget(#BTN_MOVE_DOWN, 680, 202, 28, 28)
      gFluentBtns(Str(#BTN_MV_VIEW))\text = "View: List"
  EndSelect
  DrawFluentButton(#BTN_MV_VIEW)
  DrawFluentTable(#LIST_VIDEOS)
  DrawMVTimeline()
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
  DrawMVTimeline()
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
  QueueMVProbe()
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
