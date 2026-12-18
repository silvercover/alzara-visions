; ======================================================================
; Module : CutVideo.pb
; Purpose: Cut / Trim Video (keep a range or remove multiple segments
;          from the middle like Freemake) with thumbnail strip timeline,
;          instant FFmpeg frame preview, and Fast (lossless) / Accurate modes
; Usage  : XIncludeFile "CutVideo.pb" in main file
; ======================================================================

#CUT_THUMB_COUNT = 10

Structure CutSegment
  startSec.d
  endSec.d
EndStructure

Global gCutInputPath.s = ""
Global gCutLastSavePath.s = ""
Global gCutCancelled = #False
Global gCutDuration.d = 0.0
Global gCutFileSize.q = 0
Global gCutWidth = 0
Global gCutHeight = 0
Global gCutCodec.s = ""
Global gCutBitrate = 0
Global gCutFPS.s = ""
Global gCutHasAudio.b = #False

; Timeline & Selection State
Global gCutPlayhead.d = 0.0
Global gCutSelStart.d = 0.0
Global gCutSelEnd.d = 0.0
Global NewList gCutRemoved.CutSegment()

; Mouse interaction state on timeline
; 0=none, 1=scrub playhead, 2=drag selStart, 3=drag selEnd
Global gCutDragMode = 0
Global gCutHoverCutIdx = -1

; Preview & Thumbnail Strip Async State
Global gCutPreviewImg.i = 0
Global Dim gCutStripImgs.i(#CUT_THUMB_COUNT - 1)
Global Dim gCutStripDone.b(#CUT_THUMB_COUNT - 1)
Global gCutPreviewDirty.b = #False
Global gCutPreviewReqMs.q = 0
Global gCutPreviewLoading.b = #False
Global gCutWorkerProc.i = 0
Global gCutWorkerMode.i = 0 ; 0=idle, 1=preview frame, 2=strip thumb
Global gCutWorkerThumbIdx.i = -1
Global gCutWorkerOutFile.s = ""
Global gCutWorkerSeq.i = 0
Global gCutTimerActive.b = #False

Declare DrawCutPreview()
Declare DrawCutTimeline()
Declare UpdateCutReadouts()
Declare RequestCutPreview(immediate.b = #False)

; =====================================================================
; Time Formatting Helpers
; =====================================================================
Procedure.s CutFormatTime(sec.d, showTenths.b = #True)
  If sec < 0.0 : sec = 0.0 : EndIf
  Protected totalTenths.q = Round(sec * 10.0, #PB_Round_Nearest)
  Protected tenths = totalTenths % 10
  Protected totalSec.q = totalTenths / 10
  Protected h = totalSec / 3600
  Protected m = (totalSec % 3600) / 60
  Protected s = totalSec % 60
  Protected res.s = RSet(Str(h), 2, "0") + ":" + RSet(Str(m), 2, "0") + ":" + RSet(Str(s), 2, "0")
  If showTenths
    res + "." + Str(tenths)
  EndIf
  ProcedureReturn res
EndProcedure

Procedure.s CutFormatShortTime(sec.d)
  If sec < 0.0 : sec = 0.0 : EndIf
  Protected totalSec.q = Int(sec + 0.5)
  Protected h = totalSec / 3600
  Protected m = (totalSec % 3600) / 60
  Protected s = totalSec % 60
  If h > 0
    ProcedureReturn Str(h) + ":" + RSet(Str(m), 2, "0") + ":" + RSet(Str(s), 2, "0")
  EndIf
  ProcedureReturn RSet(Str(m), 2, "0") + ":" + RSet(Str(s), 2, "0")
EndProcedure

Procedure.d ClampCutTime(t.d)
  If t < 0.0 : ProcedureReturn 0.0 : EndIf
  If gCutDuration > 0.0 And t > gCutDuration : ProcedureReturn gCutDuration : EndIf
  ProcedureReturn t
EndProcedure

; =====================================================================
; Compute Kept Segments (from Trim or Cut-out Mode)
; =====================================================================
Procedure ComputeKeptSegments(List outKeep.CutSegment())
  ClearList(outKeep())
  If gCutDuration <= 0.05 : ProcedureReturn : EndIf
  
  Protected mode = GetGadgetState(#COMBO_CUT_MODE) ; 0=Cut out marked segments, 1=Keep selected range
  
  If mode = 1
    ; Trim mode: keep only [gCutSelStart .. gCutSelEnd]
    Protected s.d = ClampCutTime(gCutSelStart)
    Protected e.d = ClampCutTime(gCutSelEnd)
    If e > s + 0.05
      AddElement(outKeep())
      outKeep()\startSec = s
      outKeep()\endSec = e
    EndIf
    ProcedureReturn
  EndIf
  
  ; Mode 0: Cut out marked segments (Freemake style)
  If ListSize(gCutRemoved()) = 0
    ; If user didn't mark red segments, check if they narrowed the selection handles
    If gCutSelStart > 0.05 Or gCutSelEnd < gCutDuration - 0.05
      If gCutSelEnd > gCutSelStart + 0.05
        AddElement(outKeep())
        outKeep()\startSec = ClampCutTime(gCutSelStart)
        outKeep()\endSec = ClampCutTime(gCutSelEnd)
      EndIf
    Else
      AddElement(outKeep())
      outKeep()\startSec = 0.0
      outKeep()\endSec = gCutDuration
    EndIf
    ProcedureReturn
  EndIf
  
  ; Sort & merge overlapping cut segments
  Protected NewList sorted.CutSegment()
  ForEach gCutRemoved()
    AddElement(sorted())
    sorted()\startSec = ClampCutTime(gCutRemoved()\startSec)
    sorted()\endSec   = ClampCutTime(gCutRemoved()\endSec)
  Next
  SortStructuredList(sorted(), #PB_Sort_Ascending, OffsetOf(CutSegment\startSec), TypeOf(CutSegment\startSec))
  
  Protected NewList merged.CutSegment()
  ForEach sorted()
    If sorted()\endSec <= sorted()\startSec + 0.02 : Continue : EndIf
    If ListSize(merged()) = 0
      AddElement(merged())
      merged()\startSec = sorted()\startSec
      merged()\endSec   = sorted()\endSec
    Else
      LastElement(merged())
      If sorted()\startSec <= merged()\endSec + 0.02
        If sorted()\endSec > merged()\endSec
          merged()\endSec = sorted()\endSec
        EndIf
      Else
        AddElement(merged())
        merged()\startSec = sorted()\startSec
        merged()\endSec   = sorted()\endSec
      EndIf
    EndIf
  Next
  
  ; Invert merged cut segments against [0 .. gCutDuration]
  Protected cursor.d = 0.0
  ForEach merged()
    If merged()\startSec > cursor + 0.05
      AddElement(outKeep())
      outKeep()\startSec = cursor
      outKeep()\endSec   = merged()\startSec
    EndIf
    If merged()\endSec > cursor
      cursor = merged()\endSec
    EndIf
  Next
  If gCutDuration > cursor + 0.05
    AddElement(outKeep())
    outKeep()\startSec = cursor
    outKeep()\endSec   = gCutDuration
  EndIf
EndProcedure

Procedure.d GetTotalKeptDuration()
  Protected NewList kept.CutSegment()
  ComputeKeptSegments(kept())
  Protected total.d = 0.0
  ForEach kept()
    total + (kept()\endSec - kept()\startSec)
  Next
  ProcedureReturn total
EndProcedure

; =====================================================================
; Async Worker: Instant Frame Preview & Thumbnail Strip
; =====================================================================
Procedure StopCutPreviewWorker()
  If gCutWorkerProc
    If ProgramRunning(gCutWorkerProc)
      KillProgram(gCutWorkerProc)
    EndIf
    CloseProgram(gCutWorkerProc)
    gCutWorkerProc = 0
  EndIf
  If gCutWorkerOutFile <> "" And FileSize(gCutWorkerOutFile) >= 0
    DeleteFile(gCutWorkerOutFile)
  EndIf
  gCutWorkerOutFile = ""
  gCutWorkerMode = 0
  gCutWorkerThumbIdx = -1
  gCutPreviewLoading = #False
  If gCutTimerActive
    RemoveWindowTimer(#WIN_MAIN, #TIMER_CUT_PREVIEW)
    gCutTimerActive = #False
  EndIf
EndProcedure

Procedure ClearCutImages()
  If gCutPreviewImg And IsImage(gCutPreviewImg)
    FreeImage(gCutPreviewImg)
  EndIf
  gCutPreviewImg = 0
  Protected i
  For i = 0 To #CUT_THUMB_COUNT - 1
    If gCutStripImgs(i) And IsImage(gCutStripImgs(i))
      FreeImage(gCutStripImgs(i))
    EndIf
    gCutStripImgs(i) = 0
    gCutStripDone(i) = #False
  Next
EndProcedure

Procedure EnsureCutTimer()
  If Not gCutTimerActive
    AddWindowTimer(#WIN_MAIN, #TIMER_CUT_PREVIEW, 40)
    gCutTimerActive = #True
  EndIf
EndProcedure

Procedure StartCutFrameExtract(timeSec.d, scaleW, mode, thumbIdx)
  If gCutInputPath = "" Or gFFmpegPath = "" Or FileSize(gFFmpegPath) <= 0 : ProcedureReturn : EndIf
  
  gCutWorkerSeq + 1
  gCutWorkerOutFile = gTempDir + "alzara_cut_frm_" + Str(gCutWorkerSeq) + ".jpg"
  If FileSize(gCutWorkerOutFile) >= 0 : DeleteFile(gCutWorkerOutFile) : EndIf
  
  Protected safeTime.d = ClampCutTime(timeSec)
  If gCutDuration > 0.2 And safeTime > gCutDuration - 0.1
    safeTime = gCutDuration - 0.1
  EndIf
  If safeTime < 0.0 : safeTime = 0.0 : EndIf
  
  Protected args.s = "-hide_banner -loglevel error -ss " + StrD(safeTime, 3) + " -i " + Chr(34) + gCutInputPath + Chr(34) + " -frames:v 1 -vf " + Chr(34) + "scale=" + Str(scaleW) + ":-2" + Chr(34) + " -q:v 4 -y " + Chr(34) + gCutWorkerOutFile + Chr(34)
  gCutWorkerProc = RunProgram(gFFmpegPath, args, "", #PB_Program_Open | #PB_Program_Hide)
  If gCutWorkerProc
    gCutWorkerMode = mode
    gCutWorkerThumbIdx = thumbIdx
    If mode = 1 : gCutPreviewLoading = #True : EndIf
    EnsureCutTimer()
  Else
    gCutWorkerMode = 0
    gCutWorkerOutFile = ""
  EndIf
EndProcedure

Procedure RequestCutPreview(immediate.b = #False)
  If gCutInputPath = "" Or gCutDuration <= 0.0 : ProcedureReturn : EndIf
  gCutPreviewDirty = #True
  If immediate
    gCutPreviewReqMs = ElapsedMilliseconds() - 200
  Else
    gCutPreviewReqMs = ElapsedMilliseconds()
  EndIf
  EnsureCutTimer()
EndProcedure

Procedure HandleCutPreviewTimer()
  ; 1. Check active FFmpeg worker
  If gCutWorkerProc
    If ProgramRunning(gCutWorkerProc)
      ProcedureReturn
    EndIf
    CloseProgram(gCutWorkerProc)
    gCutWorkerProc = 0
    
    Protected img.i = 0
    If gCutWorkerOutFile <> "" And FileSize(gCutWorkerOutFile) > 0
      img = LoadImage(#PB_Any, gCutWorkerOutFile)
      DeleteFile(gCutWorkerOutFile)
    EndIf
    gCutWorkerOutFile = ""
    
    If gCutWorkerMode = 1
      gCutPreviewLoading = #False
      If img And IsImage(img)
        If gCutPreviewImg And IsImage(gCutPreviewImg) : FreeImage(gCutPreviewImg) : EndIf
        gCutPreviewImg = img
      EndIf
      DrawCutPreview()
    ElseIf gCutWorkerMode = 2 And gCutWorkerThumbIdx >= 0 And gCutWorkerThumbIdx < #CUT_THUMB_COUNT
      gCutStripDone(gCutWorkerThumbIdx) = #True
      If img And IsImage(img)
        If gCutStripImgs(gCutWorkerThumbIdx) And IsImage(gCutStripImgs(gCutWorkerThumbIdx))
          FreeImage(gCutStripImgs(gCutWorkerThumbIdx))
        EndIf
        gCutStripImgs(gCutWorkerThumbIdx) = img
      EndIf
      DrawCutTimeline()
    ElseIf img And IsImage(img)
      FreeImage(img)
    EndIf
    
    gCutWorkerMode = 0
    gCutWorkerThumbIdx = -1
  EndIf
  
  ; 2. Priority: debounced instant preview frame
  If gCutPreviewDirty And gCutInputPath <> "" And gCutDuration > 0.0
    Protected elapsed.q = ElapsedMilliseconds() - gCutPreviewReqMs
    If gCutDragMode = 0 Or elapsed >= 90
      gCutPreviewDirty = #False
      StartCutFrameExtract(gCutPlayhead, 320, 1, -1)
      DrawCutPreview()
      ProcedureReturn
    Else
      ProcedureReturn ; wait for debounce window
    EndIf
  EndIf
  
  ; 3. Next pending thumbnail strip frame
  If gCutInputPath <> "" And gCutDuration > 0.0
    Protected i
    For i = 0 To #CUT_THUMB_COUNT - 1
      If Not gCutStripDone(i)
        Protected tSec.d = (i + 0.5) * gCutDuration / #CUT_THUMB_COUNT
        StartCutFrameExtract(tSec, 120, 2, i)
        If gCutWorkerProc = 0
          gCutStripDone(i) = #True
        EndIf
        ProcedureReturn
      EndIf
    Next
  EndIf
  
  ; 4. All work complete -> stop timer
  If gCutTimerActive
    RemoveWindowTimer(#WIN_MAIN, #TIMER_CUT_PREVIEW)
    gCutTimerActive = #False
  EndIf
EndProcedure

; =====================================================================
; Drawing: Preview Viewport & Interactive Timeline
; =====================================================================
Procedure DrawCutPreview()
  If Not IsGadget(#CANVAS_CUT_PREVIEW) : ProcedureReturn : EndIf
  Protected w = GadgetWidth(#CANVAS_CUT_PREVIEW)
  Protected h = GadgetHeight(#CANVAS_CUT_PREVIEW)
  If w <= 0 Or h <= 0 : ProcedureReturn : EndIf
  
  Protected buf = CreateImage(#PB_Any, w, h, 24)
  If Not buf : ProcedureReturn : EndIf
  
  If StartVectorDrawing(ImageVectorOutput(buf))
    ; Background behind rounded viewport
    VectorSourceColor(VCol(gColSurface))
    AddPathBox(0, 0, w, h)
    FillPath()
    
    ; Dark video canvas
    AddRoundRectPath(0.5, 0.5, w - 1, h - 1, 6)
    VectorSourceColor(RGBA($0F, $17, $2A, 255))
    FillPath()
    
    ; Draw preview frame with preserved aspect ratio
    If gCutPreviewImg And IsImage(gCutPreviewImg)
      Protected iw.d = ImageWidth(gCutPreviewImg)
      Protected ih.d = ImageHeight(gCutPreviewImg)
      If iw > 0 And ih > 0
        Protected scaleX.d = (w - 4) / iw
        Protected scaleY.d = (h - 4) / ih
        Protected sc.d = scaleX
        If scaleY < sc : sc = scaleY : EndIf
        Protected dw.d = iw * sc
        Protected dh.d = ih * sc
        Protected dx.d = (w - dw) / 2.0
        Protected dy.d = (h - dh) / 2.0
        MovePathCursor(dx, dy)
        DrawVectorImage(ImageID(gCutPreviewImg), 255, dw, dh)
      EndIf
    EndIf
    
    ; Subtle time badge pill at bottom-right
    If gCutInputPath <> "" And gCutDuration > 0.0
      AddRoundRectPath(w - 92, h - 24, 86, 18, 4)
      VectorSourceColor(RGBA(15, 23, 42, 195))
      FillPath()
    EndIf
    
    ; Border
    AddRoundRectPath(0.5, 0.5, w - 1, h - 1, 6)
    VectorSourceColor(VCol(gColBorderStrong))
    StrokePath(1.0)
    StopVectorDrawing()
  EndIf
  
  If StartDrawing(ImageOutput(buf))
    DrawingMode(#PB_2DDrawing_Transparent)
    If gCutInputPath = ""
      DrawingFont(FontID(gFontBodySm))
      Protected msg.s = "Select or drop a video file"
      DrawText((w - TextWidth(msg)) / 2, (h - TextHeight(msg)) / 2, msg, RGB($94, $A3, $B8))
    ElseIf gCutPreviewImg = 0
      DrawingFont(FontID(gFontBodySm))
      Protected loadMsg.s = "Loading frame preview..."
      DrawText((w - TextWidth(loadMsg)) / 2, (h - TextHeight(loadMsg)) / 2, loadMsg, RGB($CB, $D5, $E1))
    EndIf
    
    If gCutInputPath <> "" And gCutDuration > 0.0
      DrawingFont(FontID(gFontMono))
      Protected tStr.s = CutFormatTime(gCutPlayhead, #True)
      DrawText(w - 88, h - 22, tStr, RGB($FF, $FF, $FF))
    EndIf
    StopDrawing()
  EndIf
  
  If StartDrawing(CanvasOutput(#CANVAS_CUT_PREVIEW))
    DrawImage(ImageID(buf), 0, 0)
    StopDrawing()
  EndIf
  FreeImage(buf)
EndProcedure

Procedure.d CutTimeToX(t.d, trackX.d, trackW.d)
  If gCutDuration <= 0.0 : ProcedureReturn trackX : EndIf
  Protected ratio.d = ClampCutTime(t) / gCutDuration
  ProcedureReturn trackX + ratio * trackW
EndProcedure

Procedure.d CutXToTime(mx.d, trackX.d, trackW.d)
  If gCutDuration <= 0.0 Or trackW <= 0.0 : ProcedureReturn 0.0 : EndIf
  Protected ratio.d = (mx - trackX) / trackW
  If ratio < 0.0 : ratio = 0.0 : EndIf
  If ratio > 1.0 : ratio = 1.0 : EndIf
  ProcedureReturn ratio * gCutDuration
EndProcedure

Procedure DrawCutTimeline()
  If Not IsGadget(#CANVAS_CUT_TIMELINE) : ProcedureReturn : EndIf
  Protected w = GadgetWidth(#CANVAS_CUT_TIMELINE)
  Protected h = GadgetHeight(#CANVAS_CUT_TIMELINE)
  If w <= 0 Or h <= 0 : ProcedureReturn : EndIf
  
  Protected trackX.d = 10.0
  Protected trackW.d = w - 20.0
  Protected rulerH.d = 18.0
  Protected trackY.d = 20.0
  Protected trackH.d = h - 26.0
  Protected i
  
  Protected buf = CreateImage(#PB_Any, w, h, 24)
  If Not buf : ProcedureReturn : EndIf
  
  If StartVectorDrawing(ImageVectorOutput(buf))
    ; Card background
    VectorSourceColor(VCol(gColSurface))
    AddPathBox(0, 0, w, h)
    FillPath()
    
    ; Track container background
    AddRoundRectPath(trackX, trackY, trackW, trackH, 5)
    VectorSourceColor(VCol(gColSurfaceSub))
    FillPath()
    
    ; Ruler ticks
    If gCutDuration > 0.0
      VectorSourceColor(VCol(gColBorderStrong))
      For i = 0 To 10
        Protected tx.d = trackX + (trackW * i / 10.0)
        AddPathBox(tx, rulerH - 5, 1, 5)
        FillPath()
      Next
      
      ; Thumbnail strip inside track
      Protected cellW.d = trackW / #CUT_THUMB_COUNT
      For i = 0 To #CUT_THUMB_COUNT - 1
        Protected cx.d = trackX + i * cellW
        If gCutStripImgs(i) And IsImage(gCutStripImgs(i))
          MovePathCursor(cx, trackY)
          DrawVectorImage(ImageID(gCutStripImgs(i)), 255, cellW + 0.5, trackH)
        Else
          VectorSourceColor(RGBA($E2, $E8, $F0, 255))
          AddPathBox(cx + 0.5, trackY + 1, cellW - 1, trackH - 2)
          FillPath()
        EndIf
      Next
      
      ; Dim outside selection when in Trim mode (Mode 1)
      Protected selX1.d = CutTimeToX(gCutSelStart, trackX, trackW)
      Protected selX2.d = CutTimeToX(gCutSelEnd, trackX, trackW)
      Protected mode = GetGadgetState(#COMBO_CUT_MODE)
      If mode = 1
        VectorSourceColor(RGBA(15, 23, 42, 135))
        If selX1 > trackX
          AddPathBox(trackX, trackY, selX1 - trackX, trackH)
          FillPath()
        EndIf
        If selX2 < trackX + trackW
          AddPathBox(selX2, trackY, (trackX + trackW) - selX2, trackH)
          FillPath()
        EndIf
      EndIf
      
      ; Highlight active selection range (blue tint)
      If selX2 > selX1
        VectorSourceColor(RGBA($25, $63, $EB, 48))
        AddPathBox(selX1, trackY, selX2 - selX1, trackH)
        FillPath()
        VectorSourceColor(VCol(gColPrimary))
        AddPathBox(selX1, trackY, selX2 - selX1, 2.5)
        FillPath()
        AddPathBox(selX1, trackY + trackH - 2.5, selX2 - selX1, 2.5)
        FillPath()
      EndIf
      
      ; Draw removed (cut) segments in red (Freemake style)
      Protected cutIdx = 0
      ForEach gCutRemoved()
        Protected rx1.d = CutTimeToX(gCutRemoved()\startSec, trackX, trackW)
        Protected rx2.d = CutTimeToX(gCutRemoved()\endSec, trackX, trackW)
        If rx2 > rx1
          If cutIdx = gCutHoverCutIdx
            VectorSourceColor(RGBA($DC, $26, $26, 175))
          Else
            VectorSourceColor(RGBA($DC, $26, $26, 130))
          EndIf
          AddPathBox(rx1, trackY, rx2 - rx1, trackH)
          FillPath()
          
          ; Red top & bottom border + X diagonal
          VectorSourceColor(RGBA($B9, $1C, $1C, 240))
          AddPathBox(rx1, trackY, rx2 - rx1, 2.5)
          FillPath()
          AddPathBox(rx1, trackY + trackH - 2.5, rx2 - rx1, 2.5)
          FillPath()
          
          If rx2 - rx1 >= 14
            MovePathCursor(rx1 + 3, trackY + 4)
            AddPathLine(rx2 - 3, trackY + trackH - 4)
            MovePathCursor(rx2 - 3, trackY + 4)
            AddPathLine(rx1 + 3, trackY + trackH - 4)
            VectorSourceColor(RGBA(255, 255, 255, 165))
            StrokePath(1.3)
          EndIf
        EndIf
        cutIdx + 1
      Next
      
      ; Selection handles [ and ]
      AddRoundRectPath(selX1 - 4, trackY - 2, 8, trackH + 4, 3)
      VectorSourceColor(VCol(gColPrimary))
      FillPath()
      AddRoundRectPath(selX2 - 4, trackY - 2, 8, trackH + 4, 3)
      VectorSourceColor(VCol(gColPrimary))
      FillPath()
      ; White grip lines on handles
      VectorSourceColor(RGBA(255, 255, 255, 220))
      AddPathBox(selX1 - 0.75, trackY + 12, 1.5, trackH - 24)
      FillPath()
      AddPathBox(selX2 - 0.75, trackY + 12, 1.5, trackH - 24)
      FillPath()
      
      ; Playhead line + top triangle
      Protected px.d = CutTimeToX(gCutPlayhead, trackX, trackW)
      VectorSourceColor(RGBA($F5, $9E, $0B, 255)) ; vivid amber playhead
      AddPathBox(px - 1, rulerH - 4, 2, trackH + 10)
      FillPath()
      MovePathCursor(px - 6, rulerH - 8)
      AddPathLine(px + 6, rulerH - 8)
      AddPathLine(px, rulerH)
      ClosePath()
      FillPath()
    EndIf
    
    ; Outer track border
    AddRoundRectPath(trackX, trackY, trackW, trackH, 5)
    VectorSourceColor(VCol(gColBorderStrong))
    StrokePath(1.0)
    
    StopVectorDrawing()
  EndIf
  
  If StartDrawing(ImageOutput(buf))
    DrawingMode(#PB_2DDrawing_Transparent)
    DrawingFont(FontID(gFontBodySm))
    If gCutDuration > 0.0
      ; Draw 5 evenly spaced time labels on ruler
      For i = 0 To 4
        Protected lTime.d = gCutDuration * i / 4.0
        Protected lStr.s = CutFormatShortTime(lTime)
        Protected lx = Int(trackX + (trackW * i / 4.0))
        Protected lw = TextWidth(lStr)
        If i = 0
          DrawText(lx, 1, lStr, gColTextMuted)
        ElseIf i = 4
          DrawText(lx - lw, 1, lStr, gColTextMuted)
        Else
          DrawText(lx - lw / 2, 1, lStr, gColTextMuted)
        EndIf
      Next
    Else
      Protected hint.s = "Timeline preview will appear here after loading a video"
      DrawText((w - TextWidth(hint)) / 2, Int(trackY + (trackH - TextHeight(hint)) / 2), hint, gColTextMuted)
    EndIf
    StopDrawing()
  EndIf
  
  If StartDrawing(CanvasOutput(#CANVAS_CUT_TIMELINE))
    DrawImage(ImageID(buf), 0, 0)
    StopDrawing()
  EndIf
  FreeImage(buf)
EndProcedure

; =====================================================================
; Update Labels & Hints
; =====================================================================
Procedure UpdateCutReadouts()
  If gCutDuration > 0.0
    SetGadgetText(#TXT_CUT_TIME, CutFormatTime(gCutPlayhead) + "  /  " + CutFormatTime(gCutDuration))
    Protected selDur.d = gCutSelEnd - gCutSelStart
    If selDur < 0.0 : selDur = 0.0 : EndIf
    SetGadgetText(#TXT_CUT_SEL, "Range: " + CutFormatTime(gCutSelStart) + " -> " + CutFormatTime(gCutSelEnd) + " (" + StrD(selDur, 1) + "s)")
    
    Protected keptDur.d = GetTotalKeptDuration()
    Protected nCuts = ListSize(gCutRemoved())
    SetGadgetText(#TXT_CUT_SUMMARY, "Output: " + CutFormatTime(keptDur) + "  |  " + Str(nCuts) + " cut(s)")
    
    If GetGadgetState(#COMBO_CUT_MODE) = 0
      If nCuts > 0
        SetGadgetText(#TXT_CUT_SEG_INFO, Str(nCuts) + " red segment(s) will be removed. Right-click to delete.")
      Else
        SetGadgetText(#TXT_CUT_SEG_INFO, "Select a range & click 'Cut Segment', or drag handles.")
      EndIf
    Else
      SetGadgetText(#TXT_CUT_SEG_INFO, "Only the blue range [Start .. End] will be kept.")
    EndIf
  Else
    SetGadgetText(#TXT_CUT_TIME, "00:00:00.0  /  00:00:00.0")
    SetGadgetText(#TXT_CUT_SEL, "Range: 00:00:00.0 -> 00:00:00.0 (0.0s)")
    SetGadgetText(#TXT_CUT_SUMMARY, "Output: 00:00:00.0  |  0 cut(s)")
    SetGadgetText(#TXT_CUT_SEG_INFO, "Load a video to start cutting.")
  EndIf
  
  If GetFluentState(#CHK_CUT_FAST) = #PB_Checkbox_Checked
    SetGadgetText(#TXT_CUT_MODE_HINT, "Instant, cuts at nearest keyframe")
  Else
    SetGadgetText(#TXT_CUT_MODE_HINT, "Frame-accurate (re-encodes H.264)")
  EndIf
EndProcedure

; =====================================================================
; Probe Cut Video Info
; =====================================================================
Procedure ProbeCutVideoInfo(filePath.s)
  Protected batFile.s = gTempDir + "alzara_cutprobe.bat"
  Protected outFile.s = gTempDir + "alzara_cutprobe_out.txt"
  Protected allOutput.s, pos, k
  
  gCutWidth = 0 : gCutHeight = 0 : gCutDuration = 0.0
  gCutCodec = "" : gCutBitrate = 0 : gCutFPS = "" : gCutHasAudio = #False
  
  If FileSize(outFile) >= 0 : DeleteFile(outFile) : EndIf
  Protected cmd.s = Chr(34) + gFFmpegPath + Chr(34) + " -i " + Chr(34) + filePath + Chr(34) + " 2>" + Chr(34) + outFile + Chr(34)
  If WriteBatFile(batFile, cmd) = "" : ProcedureReturn : EndIf
  RunBatAndWait(batFile) : Delay(80)
  allOutput = ReadEntireFile(outFile)
  
  pos = FindString(allOutput, "Duration:")
  If pos > 0
    Protected durStr.s = Mid(allOutput, pos + 10, 11)
    gCutDuration = ValD(Mid(durStr, 1, 2)) * 3600.0 + ValD(Mid(durStr, 4, 2)) * 60.0 + ValD(Mid(durStr, 7, 5))
  EndIf
  
  pos = FindString(allOutput, "Video:")
  If pos > 0
    Protected videoLine.s = Mid(allOutput, pos, 400)
    Protected codecStart = 7, codecEnd = FindString(videoLine, " ", codecStart)
    If codecEnd > codecStart
      gCutCodec = ReplaceString(Trim(Left(Mid(videoLine, codecStart, codecEnd - codecStart), 20)), ",", "")
    EndIf
    Protected brPos = FindString(videoLine, "kb/s")
    If brPos > 0
      Protected numEnd = brPos - 2, numStart = numEnd
      While numStart > 0 And Mid(videoLine, numStart, 1) >= "0" And Mid(videoLine, numStart, 1) <= "9" : numStart - 1 : Wend
      numStart + 1
      If numEnd >= numStart : gCutBitrate = Val(Mid(videoLine, numStart, numEnd - numStart + 1)) : EndIf
    EndIf
    Protected fpsPos = FindString(videoLine, " fps")
    If fpsPos > 0
      Protected fpsEnd = fpsPos - 1, fpsStart = fpsEnd
      While fpsStart > 0 And ((Mid(videoLine, fpsStart, 1) >= "0" And Mid(videoLine, fpsStart, 1) <= "9") Or Mid(videoLine, fpsStart, 1) = ".")
        fpsStart - 1
      Wend
      fpsStart + 1
      If fpsEnd >= fpsStart : gCutFPS = Mid(videoLine, fpsStart, fpsEnd - fpsStart + 1) : EndIf
    EndIf
    k = 1
    While k <= Len(videoLine) - 3
      Protected c.s = Mid(videoLine, k, 1)
      If c >= "0" And c <= "9"
        Protected s1 = k
        While k <= Len(videoLine) And Mid(videoLine, k, 1) >= "0" And Mid(videoLine, k, 1) <= "9" : k + 1 : Wend
        Protected n1.s = Mid(videoLine, s1, k - s1)
        If k <= Len(videoLine) And Mid(videoLine, k, 1) = "x"
          k + 1
          Protected s2 = k
          While k <= Len(videoLine) And Mid(videoLine, k, 1) >= "0" And Mid(videoLine, k, 1) <= "9" : k + 1 : Wend
          Protected n2.s = Mid(videoLine, s2, k - s2)
          Protected w = Val(n1) : Protected h = Val(n2)
          If w >= 64 And w <= 15360 And h >= 64 And h <= 8640
            Protected nc.s = Mid(videoLine, k, 1)
            If nc < "0" Or nc > "9" : gCutWidth = w : gCutHeight = h : Break : EndIf
          EndIf
        EndIf
      Else
        k + 1
      EndIf
    Wend
  EndIf
  
  If FindString(allOutput, "Audio:") > 0
    gCutHasAudio = #True
  EndIf
  
  DeleteFile(batFile) : DeleteFile(outFile)
EndProcedure

; =====================================================================
; Load Video File into Cut Video Tab
; =====================================================================
Procedure LoadCutVideoFile(filePath.s)
  If filePath = "" Or FileSize(filePath) < 0 : ProcedureReturn : EndIf
  SaveTabLastDir("cut_video", filePath)
  
  StopCutPreviewWorker()
  ClearCutImages()
  ClearList(gCutRemoved())
  gCutHoverCutIdx = -1
  gCutDragMode = 0
  
  gCutInputPath = filePath
  SetGadgetText(#STR_CUT_INPUT, filePath)
  SetGadgetColor(#TXT_STATUS_CUT, #PB_Gadget_FrontColor, gColTextMuted)
  SetFluentState(#PROG_CUT, 0)
  HideGadget(#BTN_OPEN_FOLDER_CUT, #True)
  HideGadget(#BTN_PLAY_CUT, #True)
  SetGadgetText(#TXT_STATUS_CUT, "Analyzing video...")
  SetFluentInfoText(#TXT_CUT_INFO, "Analyzing...")
  DrawCutPreview()
  DrawCutTimeline()
  Repeat : Until WindowEvent() = 0
  
  gCutFileSize = FileSize(filePath)
  ProbeCutVideoInfo(filePath)
  
  Protected info.s = FormatFileSize(gCutFileSize)
  If gCutCodec <> "" : info + "  |  " + UCase(gCutCodec) : EndIf
  If gCutWidth > 0 And gCutHeight > 0 : info + "  |  " + Str(gCutWidth) + "x" + Str(gCutHeight) : EndIf
  If gCutFPS <> "" : info + " @ " + gCutFPS + " fps" : EndIf
  If gCutDuration > 0.0 : info + "  |  " + CutFormatTime(gCutDuration, #False) : EndIf
  SetFluentInfoText(#TXT_CUT_INFO, info)
  
  gCutPlayhead = 0.0
  gCutSelStart = 0.0
  gCutSelEnd = gCutDuration
  
  If gCutDuration > 0.0
    SetFluentButtonDisabled(#BTN_CUT_START, #False)
    SetGadgetText(#TXT_STATUS_CUT, "Ready. Scrub timeline, mark range or cut segments, then click Cut Video.")
    UpdateCutReadouts()
    DrawCutTimeline()
    RequestCutPreview(#True)
  Else
    SetFluentButtonDisabled(#BTN_CUT_START, #True)
    SetGadgetText(#TXT_STATUS_CUT, "Could not read video duration. Please check the file.")
    UpdateCutReadouts()
    DrawCutPreview()
    DrawCutTimeline()
  EndIf
EndProcedure

Procedure BrowseCutVideoInput()
  Protected filter.s = "Video Files (*.mp4;*.mkv;*.mov;*.avi;*.webm;*.wmv;*.flv;*.m4v;*.ts)|*.mp4;*.mkv;*.mov;*.avi;*.webm;*.wmv;*.flv;*.m4v;*.ts|All Files (*.*)|*.*"
  Protected filePath.s = OpenFileRequester("Select Video File to Cut", GetTabLastDir("cut_video"), filter, 0)
  If filePath <> ""
    LoadCutVideoFile(filePath)
  EndIf
EndProcedure

; =====================================================================
; Timeline Interaction & Marker Actions
; =====================================================================
Procedure CutStepPlayhead(deltaSec.d)
  If gCutDuration <= 0.0 : ProcedureReturn : EndIf
  gCutPlayhead = ClampCutTime(gCutPlayhead + deltaSec)
  UpdateCutReadouts()
  DrawCutTimeline()
  RequestCutPreview(#True)
EndProcedure

Procedure CutSetStartAtPlayhead()
  If gCutDuration <= 0.0 : ProcedureReturn : EndIf
  gCutSelStart = gCutPlayhead
  If gCutSelEnd < gCutSelStart
    gCutSelEnd = gCutDuration
  EndIf
  UpdateCutReadouts()
  DrawCutTimeline()
EndProcedure

Procedure CutSetEndAtPlayhead()
  If gCutDuration <= 0.0 : ProcedureReturn : EndIf
  gCutSelEnd = gCutPlayhead
  If gCutSelStart > gCutSelEnd
    gCutSelStart = 0.0
  EndIf
  UpdateCutReadouts()
  DrawCutTimeline()
EndProcedure

Procedure CutAddRemoveSegment()
  If gCutDuration <= 0.0 : ProcedureReturn : EndIf
  If gCutSelEnd <= gCutSelStart + 0.05
    SetGadgetColor(#TXT_STATUS_CUT, #PB_Gadget_FrontColor, RGB(180, 120, 0))
    SetGadgetText(#TXT_STATUS_CUT, "Select a valid range (Start < End) before marking a segment to cut.")
    ProcedureReturn
  EndIf
  
  ; Switch mode automatically to "Cut out marked segments" if user clicked Cut Segment
  If GetGadgetState(#COMBO_CUT_MODE) <> 0
    SetGadgetState(#COMBO_CUT_MODE, 0)
  EndIf
  
  AddElement(gCutRemoved())
  gCutRemoved()\startSec = gCutSelStart
  gCutRemoved()\endSec   = gCutSelEnd
  
  ; Advance selection start to end of cut for convenient chaining
  gCutSelStart = gCutSelEnd
  If gCutSelEnd < gCutDuration
    gCutSelEnd = gCutDuration
  EndIf
  
  SetGadgetColor(#TXT_STATUS_CUT, #PB_Gadget_FrontColor, gColTextMuted)
  SetGadgetText(#TXT_STATUS_CUT, "Marked segment for removal. You can mark more or click Cut Video.")
  UpdateCutReadouts()
  DrawCutTimeline()
EndProcedure

Procedure CutClearSegments()
  ClearList(gCutRemoved())
  gCutHoverCutIdx = -1
  If gCutDuration > 0.0
    gCutSelStart = 0.0
    gCutSelEnd = gCutDuration
  EndIf
  UpdateCutReadouts()
  DrawCutTimeline()
  SetGadgetColor(#TXT_STATUS_CUT, #PB_Gadget_FrontColor, gColTextMuted)
  SetGadgetText(#TXT_STATUS_CUT, "Cleared all cut segments and reset selection.")
EndProcedure

Procedure HitTestCutSegment(mx.d, trackX.d, trackW.d)
  Protected idx = 0
  ForEach gCutRemoved()
    Protected rx1.d = CutTimeToX(gCutRemoved()\startSec, trackX, trackW)
    Protected rx2.d = CutTimeToX(gCutRemoved()\endSec, trackX, trackW)
    If mx >= rx1 And mx <= rx2
      ProcedureReturn idx
    EndIf
    idx + 1
  Next
  ProcedureReturn -1
EndProcedure

Procedure HandleCutTimelineEvent(evType)
  If Not IsGadget(#CANVAS_CUT_TIMELINE) Or gCutDuration <= 0.0 : ProcedureReturn : EndIf
  Protected w = GadgetWidth(#CANVAS_CUT_TIMELINE)
  Protected mx.d = GetGadgetAttribute(#CANVAS_CUT_TIMELINE, #PB_Canvas_MouseX)
  Protected my.d = GetGadgetAttribute(#CANVAS_CUT_TIMELINE, #PB_Canvas_MouseY)
  Protected trackX.d = 10.0
  Protected trackW.d = w - 20.0
  Protected selX1.d = CutTimeToX(gCutSelStart, trackX, trackW)
  Protected selX2.d = CutTimeToX(gCutSelEnd, trackX, trackW)
  
  Select evType
    Case #PB_EventType_LeftButtonDown
      ; Check selection handles first (within 8px)
      If my >= 18 And Abs(mx - selX1) <= 8
        gCutDragMode = 2
        gCutPlayhead = gCutSelStart
      ElseIf my >= 18 And Abs(mx - selX2) <= 8
        gCutDragMode = 3
        gCutPlayhead = gCutSelEnd
      Else
        gCutDragMode = 1
        gCutPlayhead = CutXToTime(mx, trackX, trackW)
      EndIf
      UpdateCutReadouts()
      DrawCutTimeline()
      RequestCutPreview(#False)
      
    Case #PB_EventType_MouseMove
      If gCutDragMode = 1
        gCutPlayhead = CutXToTime(mx, trackX, trackW)
        UpdateCutReadouts()
        DrawCutTimeline()
        RequestCutPreview(#False)
      ElseIf gCutDragMode = 2
        Protected newS.d = CutXToTime(mx, trackX, trackW)
        If newS > gCutSelEnd - 0.1 : newS = gCutSelEnd - 0.1 : EndIf
        If newS < 0.0 : newS = 0.0 : EndIf
        gCutSelStart = newS
        gCutPlayhead = newS
        UpdateCutReadouts()
        DrawCutTimeline()
        RequestCutPreview(#False)
      ElseIf gCutDragMode = 3
        Protected newE.d = CutXToTime(mx, trackX, trackW)
        If newE < gCutSelStart + 0.1 : newE = gCutSelStart + 0.1 : EndIf
        If newE > gCutDuration : newE = gCutDuration : EndIf
        gCutSelEnd = newE
        gCutPlayhead = newE
        UpdateCutReadouts()
        DrawCutTimeline()
        RequestCutPreview(#False)
      Else
        ; Hover cursor & highlight over red cut segments
        Protected newHov = -1
        If my >= 20
          newHov = HitTestCutSegment(mx, trackX, trackW)
        EndIf
        If newHov <> gCutHoverCutIdx
          gCutHoverCutIdx = newHov
          DrawCutTimeline()
        EndIf
      EndIf
      
    Case #PB_EventType_LeftButtonUp
      If gCutDragMode <> 0
        gCutDragMode = 0
        RequestCutPreview(#True)
      EndIf
      
    Case #PB_EventType_RightClick
      Protected hitCut = HitTestCutSegment(mx, trackX, trackW)
      If hitCut >= 0
        SelectElement(gCutRemoved(), hitCut)
        DeleteElement(gCutRemoved())
        gCutHoverCutIdx = -1
        UpdateCutReadouts()
        DrawCutTimeline()
        SetGadgetColor(#TXT_STATUS_CUT, #PB_Gadget_FrontColor, gColTextMuted)
        SetGadgetText(#TXT_STATUS_CUT, "Removed marked cut segment.")
      EndIf
      
    Case #PB_EventType_MouseLeave
      If gCutHoverCutIdx <> -1 And gCutDragMode = 0
        gCutHoverCutIdx = -1
        DrawCutTimeline()
      EndIf
  EndSelect
EndProcedure

; =====================================================================
; Execute Cut Video (FFmpeg)
; =====================================================================
Procedure DoCutVideo()
  If gCutInputPath = "" Or FileSize(gCutInputPath) < 0 : ProcedureReturn : EndIf
  If FileSize(gFFmpegPath) <= 0
    MessageRequester("Error", "ffmpeg.exe not found next to the program!")
    ProcedureReturn
  EndIf
  
  Protected NewList kept.CutSegment()
  ComputeKeptSegments(kept())
  
  If ListSize(kept()) = 0
    MessageRequester(#APP_TITLE, "Nothing left to save! Please adjust your selection or cut segments.")
    ProcedureReturn
  EndIf
  
  ; Check if nothing is actually being cut
  If ListSize(kept()) = 1
    FirstElement(kept())
    If kept()\startSec <= 0.05 And kept()\endSec >= gCutDuration - 0.05
      MessageRequester(#APP_TITLE, "No cut or trim was specified." + #CRLF$ + "Drag the blue Start/End handles or mark a red segment to cut.")
      ProcedureReturn
    EndIf
  EndIf
  
  Protected isFast = Bool(GetFluentState(#CHK_CUT_FAST) = #PB_Checkbox_Checked)
  Protected origExt.s = LCase(GetExtensionPart(gCutInputPath))
  If origExt = "" : origExt = "mp4" : EndIf
  Protected outExt.s = origExt
  If Not isFast
    ; Re-encode uses H.264/AAC; keep mp4/mkv/mov or default to mp4
    If outExt <> "mp4" And outExt <> "mkv" And outExt <> "mov"
      outExt = "mp4"
    EndIf
  EndIf
  
  Protected baseFolder.s = GetPathPart(gCutInputPath)
  Protected baseName.s = GetFilePart(gCutInputPath, #PB_FileSystem_NoExtension)
  Protected savePath.s = baseFolder + baseName + "_cut." + outExt
  
  If GetFluentState(#CHK_CUSTOM_SAVE_CUT) = #PB_Checkbox_Checked
    savePath = SaveFileRequester("Save Cut Video As...", savePath, UCase(outExt) + " Video (*." + outExt + ")|*." + outExt + "|All Files (*.*)|*.*", 0)
    If savePath = "" : ProcedureReturn : EndIf
    If LCase(GetExtensionPart(savePath)) = "" : savePath + "." + outExt : EndIf
  EndIf
  
  ; Stop background preview worker so it won't interfere
  StopCutPreviewWorker()
  
  gCutCancelled = #False
  SetFluentButtonDisabled(#BTN_CUT_START, #True)
  SetFluentButtonDisabled(#BTN_BROWSE_CUT, #True)
  HideGadget(#BTN_CANCEL_CUT, #False)
  HideGadget(#BTN_OPEN_FOLDER_CUT, #True)
  HideGadget(#BTN_PLAY_CUT, #True)
  SetFluentState(#PROG_CUT, 0)
  SetGadgetColor(#TXT_STATUS_CUT, #PB_Gadget_FrontColor, gColText)
  
  Protected totalKept.d = 0.0
  ForEach kept()
    totalKept + (kept()\endSec - kept()\startSec)
  Next
  
  Protected proc, ev, line.s, timeUs.d, curTime.d, pct, segCount = ListSize(kept())
  Protected args.s, success.b = #False
  
  If isFast And segCount = 1
    ; ---------------------------------------------------------------
    ; FAST LOSSLESS SINGLE SEGMENT (Trim)
    ; ---------------------------------------------------------------
    FirstElement(kept())
    Protected segDur.d = kept()\endSec - kept()\startSec
    args = "-y -loglevel quiet -ss " + StrD(kept()\startSec, 3) + " -i " + Chr(34) + gCutInputPath + Chr(34)
    args + " -t " + StrD(segDur, 3) + " -map 0:v? -map 0:a? -c copy -avoid_negative_ts make_zero"
    If outExt = "mp4" Or outExt = "mov" Or outExt = "m4v"
      args + " -movflags +faststart"
    EndIf
    args + " -progress pipe:1 " + Chr(34) + savePath + Chr(34)
    WriteLog("CutVideo (Fast single) args: " + args)
    
    SetGadgetText(#TXT_STATUS_CUT, "Cutting video (Fast lossless)... 0%")
    proc = RunProgram(gFFmpegPath, args, "", #PB_Program_Open | #PB_Program_Read | #PB_Program_Hide)
    If proc
      While ProgramRunning(proc)
        While AvailableProgramOutput(proc)
          line = ReadProgramString(proc)
          If Left(line, 12) = "out_time_ms="
            timeUs = ValD(Mid(line, 13)) : curTime = timeUs / 1000000.0
            If totalKept > 0.0
              pct = Int((curTime / totalKept) * 100.0)
              If pct < 0 : pct = 0 : EndIf : If pct > 100 : pct = 100 : EndIf
              SetFluentState(#PROG_CUT, pct)
              SetGadgetText(#TXT_STATUS_CUT, "Cutting video (Fast)... " + Str(pct) + "%")
            EndIf
          EndIf
        Wend
        Repeat : ev = WindowEvent()
          If ev = #PB_Event_Gadget And EventGadget() = #BTN_CANCEL_CUT : gCutCancelled = #True : KillFFmpeg() : KillProgram(proc) : EndIf
          If ev = #PB_Event_CloseWindow : KillFFmpeg() : KillProgram(proc) : CloseProgram(proc) : End : EndIf
        Until ev = 0
        If gCutCancelled : Break : EndIf
        Delay(40)
      Wend
      While AvailableProgramOutput(proc) : ReadProgramString(proc) : Wend
      CloseProgram(proc)
      success = Bool(Not gCutCancelled And FileSize(savePath) > 0)
    EndIf
    
  ElseIf isFast And segCount > 1
    ; ---------------------------------------------------------------
    ; FAST LOSSLESS MULTI-SEGMENT (Cut parts + Concat demuxer)
    ; ---------------------------------------------------------------
    Protected NewList partFiles.s()
    Protected segIdx = 0
    Protected listFile.s = gTempDir + "alzara_cut_concat.txt"
    
    ForEach kept()
      If gCutCancelled : Break : EndIf
      segIdx + 1
      Protected partPath.s = gTempDir + "alzara_cut_part_" + Str(segIdx) + "." + outExt
      If FileSize(partPath) >= 0 : DeleteFile(partPath) : EndIf
      AddElement(partFiles()) : partFiles() = partPath
      
      Protected pDur.d = kept()\endSec - kept()\startSec
      args = "-y -loglevel quiet -ss " + StrD(kept()\startSec, 3) + " -i " + Chr(34) + gCutInputPath + Chr(34)
      args + " -t " + StrD(pDur, 3) + " -map 0:v? -map 0:a? -c copy -avoid_negative_ts make_zero " + Chr(34) + partPath + Chr(34)
      WriteLog("CutVideo (Fast part " + Str(segIdx) + ") args: " + args)
      
      SetGadgetText(#TXT_STATUS_CUT, "Extracting kept part " + Str(segIdx) + " of " + Str(segCount) + " (Fast)...")
      proc = RunProgram(gFFmpegPath, args, "", #PB_Program_Open | #PB_Program_Hide)
      If proc
        While ProgramRunning(proc)
          Repeat : ev = WindowEvent()
            If ev = #PB_Event_Gadget And EventGadget() = #BTN_CANCEL_CUT : gCutCancelled = #True : KillFFmpeg() : KillProgram(proc) : EndIf
            If ev = #PB_Event_CloseWindow : KillFFmpeg() : KillProgram(proc) : CloseProgram(proc) : End : EndIf
          Until ev = 0
          If gCutCancelled : Break : EndIf
          Delay(30)
        Wend
        CloseProgram(proc)
      EndIf
      pct = Int((segIdx * 80.0) / segCount)
      SetFluentState(#PROG_CUT, pct)
    Next
    
    If Not gCutCancelled
      ; Write concat list
      If FileSize(listFile) >= 0 : DeleteFile(listFile) : EndIf
      Protected lf = CreateFile(#PB_Any, listFile)
      If lf
        ForEach partFiles()
          If FileSize(partFiles()) > 0
            Protected escPath.s = ReplaceString(partFiles(), "'", "'\''")
            WriteStringN(lf, "file '" + escPath + "'", #PB_UTF8)
          EndIf
        Next
        CloseFile(lf)
        
        SetGadgetText(#TXT_STATUS_CUT, "Joining kept segments (Fast lossless)...")
        args = "-y -loglevel quiet -f concat -safe 0 -i " + Chr(34) + listFile + Chr(34) + " -c copy"
        If outExt = "mp4" Or outExt = "mov" Or outExt = "m4v"
          args + " -movflags +faststart"
        EndIf
        args + " -progress pipe:1 " + Chr(34) + savePath + Chr(34)
        WriteLog("CutVideo (Fast concat) args: " + args)
        
        proc = RunProgram(gFFmpegPath, args, "", #PB_Program_Open | #PB_Program_Read | #PB_Program_Hide)
        If proc
          While ProgramRunning(proc)
            While AvailableProgramOutput(proc)
              line = ReadProgramString(proc)
              If Left(line, 12) = "out_time_ms="
                timeUs = ValD(Mid(line, 13)) : curTime = timeUs / 1000000.0
                If totalKept > 0.0
                  pct = 80 + Int((curTime / totalKept) * 20.0)
                  If pct > 100 : pct = 100 : EndIf
                  SetFluentState(#PROG_CUT, pct)
                EndIf
              EndIf
            Wend
            Repeat : ev = WindowEvent()
              If ev = #PB_Event_Gadget And EventGadget() = #BTN_CANCEL_CUT : gCutCancelled = #True : KillFFmpeg() : KillProgram(proc) : EndIf
              If ev = #PB_Event_CloseWindow : KillFFmpeg() : KillProgram(proc) : CloseProgram(proc) : End : EndIf
            Until ev = 0
            If gCutCancelled : Break : EndIf
            Delay(40)
          Wend
          While AvailableProgramOutput(proc) : ReadProgramString(proc) : Wend
          CloseProgram(proc)
          success = Bool(Not gCutCancelled And FileSize(savePath) > 0)
        EndIf
      EndIf
    EndIf
    
    ; Clean up temporary parts
    ForEach partFiles()
      If FileSize(partFiles()) >= 0 : DeleteFile(partFiles()) : EndIf
    Next
    If FileSize(listFile) >= 0 : DeleteFile(listFile) : EndIf
    
  Else
    ; ---------------------------------------------------------------
    ; FRAME-ACCURATE RE-ENCODE (Single or Multi-segment)
    ; ---------------------------------------------------------------
    Protected filterFile.s = gTempDir + "alzara_cut_filter.txt"
    If segCount = 1
      FirstElement(kept())
      Protected accDur.d = kept()\endSec - kept()\startSec
      args = "-y -loglevel quiet -ss " + StrD(kept()\startSec, 3) + " -i " + Chr(34) + gCutInputPath + Chr(34)
      args + " -t " + StrD(accDur, 3) + " -map 0:v:0 -map 0:a:0? -c:v libx264 -preset fast -crf 18 -c:a aac -b:a 192k"
      If outExt = "mp4" Or outExt = "mov" Or outExt = "m4v"
        args + " -movflags +faststart"
      EndIf
      args + " -progress pipe:1 " + Chr(34) + savePath + Chr(34)
    Else
      ; Build filter_complex_script for multi-segment frame-accurate cut
      Protected fc.s = ""
      Protected concatIn.s = ""
      Protected idx = 0
      ForEach kept()
        fc + "[0:v]trim=start=" + StrD(kept()\startSec, 3) + ":end=" + StrD(kept()\endSec, 3) + ",setpts=PTS-STARTPTS[v" + Str(idx) + "];"
        If gCutHasAudio
          fc + "[0:a]atrim=start=" + StrD(kept()\startSec, 3) + ":end=" + StrD(kept()\endSec, 3) + ",asetpts=PTS-STARTPTS[a" + Str(idx) + "];"
          concatIn + "[v" + Str(idx) + "][a" + Str(idx) + "]"
        Else
          concatIn + "[v" + Str(idx) + "]"
        EndIf
        idx + 1
      Next
      If gCutHasAudio
        fc + concatIn + "concat=n=" + Str(segCount) + ":v=1:a=1[outv][outa]"
      Else
        fc + concatIn + "concat=n=" + Str(segCount) + ":v=1:a=0[outv]"
      EndIf
      
      If FileSize(filterFile) >= 0 : DeleteFile(filterFile) : EndIf
      Protected ff = CreateFile(#PB_Any, filterFile)
      If ff
        WriteString(ff, fc, #PB_UTF8)
        CloseFile(ff)
      EndIf
      
      args = "-y -loglevel quiet -i " + Chr(34) + gCutInputPath + Chr(34)
      args + " -filter_complex_script " + Chr(34) + filterFile + Chr(34)
      If gCutHasAudio
        args + " -map " + Chr(34) + "[outv]" + Chr(34) + " -map " + Chr(34) + "[outa]" + Chr(34)
        args + " -c:v libx264 -preset fast -crf 18 -c:a aac -b:a 192k"
      Else
        args + " -map " + Chr(34) + "[outv]" + Chr(34)
        args + " -c:v libx264 -preset fast -crf 18"
      EndIf
      If outExt = "mp4" Or outExt = "mov" Or outExt = "m4v"
        args + " -movflags +faststart"
      EndIf
      args + " -progress pipe:1 " + Chr(34) + savePath + Chr(34)
    EndIf
    
    WriteLog("CutVideo (Accurate) args: " + args)
    SetGadgetText(#TXT_STATUS_CUT, "Cutting video (Frame-accurate)... 0%")
    proc = RunProgram(gFFmpegPath, args, "", #PB_Program_Open | #PB_Program_Read | #PB_Program_Hide)
    If proc
      While ProgramRunning(proc)
        While AvailableProgramOutput(proc)
          line = ReadProgramString(proc)
          If Left(line, 12) = "out_time_ms="
            timeUs = ValD(Mid(line, 13)) : curTime = timeUs / 1000000.0
            If totalKept > 0.0
              pct = Int((curTime / totalKept) * 100.0)
              If pct < 0 : pct = 0 : EndIf : If pct > 100 : pct = 100 : EndIf
              SetFluentState(#PROG_CUT, pct)
              SetGadgetText(#TXT_STATUS_CUT, "Cutting video (Accurate)... " + Str(pct) + "%  (" + CutFormatTime(curTime, #False) + ")")
            EndIf
          EndIf
        Wend
        Repeat : ev = WindowEvent()
          If ev = #PB_Event_Gadget And EventGadget() = #BTN_CANCEL_CUT : gCutCancelled = #True : KillFFmpeg() : KillProgram(proc) : EndIf
          If ev = #PB_Event_CloseWindow : KillFFmpeg() : KillProgram(proc) : CloseProgram(proc) : End : EndIf
        Until ev = 0
        If gCutCancelled : Break : EndIf
        Delay(40)
      Wend
      While AvailableProgramOutput(proc) : ReadProgramString(proc) : Wend
      CloseProgram(proc)
      success = Bool(Not gCutCancelled And FileSize(savePath) > 0)
    EndIf
    If FileSize(filterFile) >= 0 : DeleteFile(filterFile) : EndIf
  EndIf
  
  If gCutCancelled
    SetGadgetColor(#TXT_STATUS_CUT, #PB_Gadget_FrontColor, RGB(200, 0, 0))
    SetGadgetText(#TXT_STATUS_CUT, "Operation Cancelled!")
    Delay(300)
    If FileSize(savePath) >= 0 : DeleteFile(savePath) : EndIf
  ElseIf success
    gCutLastSavePath = savePath
    SetFluentState(#PROG_CUT, 100)
    SetGadgetColor(#TXT_STATUS_CUT, #PB_Gadget_FrontColor, RGB(0, 160, 0))
    Protected newSize.q = FileSize(savePath)
    SetGadgetText(#TXT_STATUS_CUT, "By the Great Alzara!  (" + FormatFileSize(newSize) + ")")
    HideGadget(#BTN_OPEN_FOLDER_CUT, #False)
    HideGadget(#BTN_PLAY_CUT, #False)
    WriteLog("CutVideo done. Size: " + FormatFileSize(newSize))
    MessageRequester(#APP_TITLE, "Video cut complete!" + #CRLF$ + "Output Duration: " + CutFormatTime(totalKept, #False) + #CRLF$ + "Size: " + FormatFileSize(newSize) + #CRLF$ + "Saved: " + savePath)
  Else
    SetGadgetColor(#TXT_STATUS_CUT, #PB_Gadget_FrontColor, RGB(200, 0, 0))
    SetGadgetText(#TXT_STATUS_CUT, "Cut failed! Check alzara_debug.log or try Accurate mode.")
    WriteLog("CutVideo failed for: " + gCutInputPath)
  EndIf
  
  SetFluentButtonDisabled(#BTN_CUT_START, #False)
  SetFluentButtonDisabled(#BTN_BROWSE_CUT, #False)
  HideGadget(#BTN_CANCEL_CUT, #True)
EndProcedure
