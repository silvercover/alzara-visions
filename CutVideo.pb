; ======================================================================
; Module : CutVideo.pb
; Purpose: Cut / Trim Video with real-time in-window playback (Normal
;          Video FPS or 15 FPS Light), vertical playhead, Start/End
;          trim handles, non-destructive Split-at-playhead cut lines,
;          manual clip selection & delete (Right-click or Delete key).
;          Supports Fast (lossless) & Frame-Accurate H.264 export.
; Usage  : XIncludeFile "CutVideo.pb" in main file
; ======================================================================

#CUT_THUMB_COUNT = 10
#CUT_PLAY_FPS    = 15
#CUT_PLAY_WIDTH  = 420
#CUT_MIN_CLIP    = 0.15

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

; Clip-Based Timeline + Start/End Trim State
; Each entry is a kept range [startSec..endSec] in the source video.
; Split divides a clip with a clear cut line; nothing is removed until
; the user manually selects a clip and deletes it.
Global NewList gCutClips.CutSegment()
Global gCutPlayhead.d = 0.0        ; Timeline time (0 .. total clip duration)
Global gCutTrimStart.d = 0.0       ; Trim start handle in timeline time
Global gCutTrimEnd.d = 0.0         ; Trim end handle in timeline time
Global gCutSelectedClip.i = -1     ; Manually selected clip index (-1 = none)
Global gCutHoverClip.i = -1        ; Hovered clip index
Global gCutDragMode = 0            ; 0=none, 1=scrub playhead, 2=drag TrimStart, 3=drag TrimEnd
Global gCutContextMenu.i = 0       ; Popup menu handle
Global gCutContextClip.i = -1      ; Clip index right-clicked

; Preview & Thumbnail Strip Async State
Global gCutPreviewImg.i = 0
Global Dim gCutStripImgs.i(#CUT_THUMB_COUNT - 1)
Global Dim gCutStripDone.b(#CUT_THUMB_COUNT - 1)
Global gCutPreviewDirty.b = #False
Global gCutPreviewReqMs.q = 0
Global gCutPreviewLoading.b = #False
Global gCutWorkerProc.i = 0
Global gCutWorkerMode.i = 0        ; 0=idle, 1=preview frame, 2=strip thumb
Global gCutWorkerThumbIdx.i = -1
Global gCutWorkerOutFile.s = ""
Global gCutWorkerSeq.i = 0
Global gCutTimerActive.b = #False

; In-Window Playback State (FFmpeg raw BGR24 pipe with real-time wall-clock pacing)
Global gCutPlaying.b = #False
Global gCutPlayProc.i = 0
Global gCutPlayW.i = 0
Global gCutPlayH.i = 0
Global gCutPlayFrameSize.i = 0
Global *gCutPlayBuf = 0
Global gCutPlayBufPos.i = 0
Global gCutPlayClipIdx.i = -1
Global gCutPlayPipeStartSrc.d = 0.0
Global gCutPlayFrameIdx.i = 0
Global gCutPlayStartMs.q = 0
Global gCutPlayActiveFPS.d = 25.0
Global gCutPlayLastUiMs.q = 0
Global gCutPlayTimerActive.b = #False
Global gCutPlayBtnHover.b = #False

Declare DrawCutPreview()
Declare DrawCutPlayButton()
Declare DrawCutTimeline()
Declare UpdateCutReadouts()
Declare RequestCutPreview(immediate.b = #False)
Declare CutStopPlayback(refreshFrame.b = #True)
Declare CutTogglePlayback()
Declare CutUpdateButtonsState()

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

Procedure.d GetTotalClipDuration()
  Protected total.d = 0.0
  ForEach gCutClips()
    If gCutClips()\endSec > gCutClips()\startSec
      total + (gCutClips()\endSec - gCutClips()\startSec)
    EndIf
  Next
  ProcedureReturn total
EndProcedure

Procedure.d ClampCutTimelineTime(t.d)
  If t < 0.0 : ProcedureReturn 0.0 : EndIf
  Protected total.d = GetTotalClipDuration()
  If total > 0.0 And t > total : ProcedureReturn total : EndIf
  ProcedureReturn t
EndProcedure

Procedure.d ClampCutSourceTime(t.d)
  If t < 0.0 : ProcedureReturn 0.0 : EndIf
  If gCutDuration > 0.0 And t > gCutDuration : ProcedureReturn gCutDuration : EndIf
  ProcedureReturn t
EndProcedure

; Maps a timeline time (0 .. total) to the corresponding source timestamp and clip index.
Procedure.d CutTimelineToSource(tlTime.d, *outClipIdx.Integer = 0)
  If ListSize(gCutClips()) = 0
    If *outClipIdx : *outClipIdx\i = -1 : EndIf
    ProcedureReturn 0.0
  EndIf
  
  If tlTime < 0.0 : tlTime = 0.0 : EndIf
  Protected cursor.d = 0.0
  Protected idx = 0
  Protected lastIdx = ListSize(gCutClips()) - 1
  
  ForEach gCutClips()
    Protected cDur.d = gCutClips()\endSec - gCutClips()\startSec
    If cDur < 0.0 : cDur = 0.0 : EndIf
    If tlTime < cursor + cDur Or idx = lastIdx
      Protected localOff.d = tlTime - cursor
      If localOff < 0.0 : localOff = 0.0 : EndIf
      If localOff > cDur : localOff = cDur : EndIf
      If *outClipIdx : *outClipIdx\i = idx : EndIf
      ProcedureReturn gCutClips()\startSec + localOff
    EndIf
    cursor + cDur
    idx + 1
  Next
  
  If *outClipIdx : *outClipIdx\i = lastIdx : EndIf
  ProcedureReturn gCutDuration
EndProcedure

Procedure.d CutClipStartOnTimeline(targetIdx.i)
  Protected cursor.d = 0.0
  Protected idx = 0
  ForEach gCutClips()
    If idx = targetIdx : ProcedureReturn cursor : EndIf
    cursor + (gCutClips()\endSec - gCutClips()\startSec)
    idx + 1
  Next
  ProcedureReturn cursor
EndProcedure

; Intersects remaining clips with [gCutTrimStart .. gCutTrimEnd] and merges contiguous ranges
Procedure ComputeKeptSegments(List outKeep.CutSegment())
  ClearList(outKeep())
  Protected totalDur.d = GetTotalClipDuration()
  If totalDur <= 0.05 Or ListSize(gCutClips()) = 0 : ProcedureReturn : EndIf
  
  Protected tStart.d = ClampCutTimelineTime(gCutTrimStart)
  Protected tEnd.d   = ClampCutTimelineTime(gCutTrimEnd)
  If tEnd <= tStart + 0.05 : ProcedureReturn : EndIf
  
  Protected cursor.d = 0.0
  ForEach gCutClips()
    Protected cDur.d = gCutClips()\endSec - gCutClips()\startSec
    If cDur > 0.0
      Protected cTLStart.d = cursor
      Protected cTLEnd.d   = cursor + cDur
      
      ; Overlap with [tStart .. tEnd]
      Protected ovStart.d = cTLStart
      If tStart > ovStart : ovStart = tStart : EndIf
      Protected ovEnd.d = cTLEnd
      If tEnd < ovEnd : ovEnd = tEnd : EndIf
      
      If ovEnd > ovStart + 0.05
        Protected srcS.d = ClampCutSourceTime(gCutClips()\startSec + (ovStart - cTLStart))
        Protected srcE.d = ClampCutSourceTime(gCutClips()\startSec + (ovEnd - cTLStart))
        If srcE > srcS + 0.05
          ; Merge seamlessly if contiguous in source video (split without deleting)
          If ListSize(outKeep()) > 0
            LastElement(outKeep())
            If Abs(srcS - outKeep()\endSec) <= 0.02
              outKeep()\endSec = srcE
            Else
              AddElement(outKeep())
              outKeep()\startSec = srcS
              outKeep()\endSec   = srcE
            EndIf
          Else
            AddElement(outKeep())
            outKeep()\startSec = srcS
            outKeep()\endSec   = srcE
          EndIf
        EndIf
      EndIf
      cursor + cDur
    EndIf
  Next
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

Procedure StartCutFrameExtract(srcTimeSec.d, scaleW, mode, thumbIdx)
  If gCutInputPath = "" Or gFFmpegPath = "" Or FileSize(gFFmpegPath) <= 0 : ProcedureReturn : EndIf
  
  gCutWorkerSeq + 1
  gCutWorkerOutFile = gTempDir + "alzara_cut_frm_" + Str(gCutWorkerSeq) + ".jpg"
  If FileSize(gCutWorkerOutFile) >= 0 : DeleteFile(gCutWorkerOutFile) : EndIf
  
  Protected safeTime.d = ClampCutSourceTime(srcTimeSec)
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
  If gCutInputPath = "" Or gCutDuration <= 0.0 Or gCutPlaying : ProcedureReturn : EndIf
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
      If img And IsImage(img) And Not gCutPlaying
        If gCutPreviewImg And IsImage(gCutPreviewImg) : FreeImage(gCutPreviewImg) : EndIf
        gCutPreviewImg = img
        DrawCutPreview()
      ElseIf img And IsImage(img)
        FreeImage(img)
      EndIf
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
  
  ; 2. Skip preview extraction while live playback pipe is active
  If gCutPlaying
    If gCutTimerActive
      RemoveWindowTimer(#WIN_MAIN, #TIMER_CUT_PREVIEW)
      gCutTimerActive = #False
    EndIf
    ProcedureReturn
  EndIf
  
  ; 3. Priority: debounced instant preview frame at current playhead (mapped to source time)
  If gCutPreviewDirty And gCutInputPath <> "" And gCutDuration > 0.0
    Protected elapsed.q = ElapsedMilliseconds() - gCutPreviewReqMs
    If gCutDragMode = 0 Or elapsed >= 90
      gCutPreviewDirty = #False
      Protected srcT.d = CutTimelineToSource(gCutPlayhead)
      StartCutFrameExtract(srcT, 480, 1, -1)
      DrawCutPreview()
      ProcedureReturn
    Else
      ProcedureReturn
    EndIf
  EndIf
  
  ; 4. Next pending thumbnail strip frame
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
  
  ; 5. All work complete -> stop timer
  If gCutTimerActive
    RemoveWindowTimer(#WIN_MAIN, #TIMER_CUT_PREVIEW)
    gCutTimerActive = #False
  EndIf
EndProcedure

; =====================================================================
; In-Window Silent Video Playback (FFmpeg raw BGR24 pipe, real-time 1x)
; =====================================================================
Procedure.d GetCutPlaybackFPS()
  If IsGadget(#COMBO_CUT_FPS) And GetGadgetState(#COMBO_CUT_FPS) = 1
    ProcedureReturn 15.0
  EndIf
  Protected fps.d = ValD(gCutFPS)
  If fps < 5.0 : fps = 25.0 : EndIf
  If fps > 60.0 : fps = 60.0 : EndIf
  ProcedureReturn fps
EndProcedure

Procedure DrawCutPlayButton()
  If Not IsGadget(#BTN_CUT_PLAY_PAUSE) : ProcedureReturn : EndIf
  Protected w = GadgetWidth(#BTN_CUT_PLAY_PAUSE)
  Protected h = GadgetHeight(#BTN_CUT_PLAY_PAUSE)
  If w <= 0 Or h <= 0 : ProcedureReturn : EndIf
  
  Protected disabled.b = Bool(gCutDuration <= 0.0 Or ListSize(gCutClips()) = 0)
  Protected cx.d = w / 2.0
  Protected cy.d = h / 2.0
  Protected r.d = (w - 4) / 2.0
  If (h - 4) / 2.0 < r : r = (h - 4) / 2.0 : EndIf
  
  Protected pw, ph
  GetCanvasPixelSize(#BTN_CUT_PLAY_PAUSE, @pw, @ph)
  Protected buf = CreateImage(#PB_Any, pw, ph, 24, gColSurface)
  If Not buf : ProcedureReturn : EndIf
  
  If StartVectorDrawing(ImageVectorOutput(buf))
    VectorSourceColor(VCol(gColSurface))
    AddPathBox(0, 0, pw, ph)
    FillPath()
    ScaleCoordinates(pw / (w * 1.0), ph / (h * 1.0))
    VectorSourceColor(VCol(gColSurface))
    AddPathBox(0, 0, w, h)
    FillPath()
    
    If gCutPlayBtnHover And Not disabled
      AddPathCircle(cx, cy, r + 1.5)
      VectorSourceColor(RGBA($25, $63, $EB, 40))
      FillPath()
    EndIf
    
    AddPathCircle(cx, cy, r)
    If disabled
      VectorSourceColor(VCol(gColDisabledBg))
    ElseIf gCutPlayBtnHover
      VectorSourceColor(VCol(gColPrimaryHover))
    Else
      VectorSourceColor(VCol(gColPrimary))
    EndIf
    FillPath()
    
    If disabled
      VectorSourceColor(VCol(gColDisabledFg))
    Else
      VectorSourceColor(RGBA(255, 255, 255, 255))
    EndIf
    
    If gCutPlaying
      Protected barW.d = 4.2
      Protected barH.d = 14.0
      Protected gap.d  = 4.4
      AddRoundRectPath(cx - gap / 2.0 - barW, cy - barH / 2.0, barW, barH, 1.5)
      FillPath()
      AddRoundRectPath(cx + gap / 2.0, cy - barH / 2.0, barW, barH, 1.5)
      FillPath()
    Else
      MovePathCursor(cx - 4.5, cy - 7.5)
      AddPathLine(cx + 8.0, cy)
      AddPathLine(cx - 4.5, cy + 7.5)
      ClosePath()
      FillPath()
    EndIf
    
    StopVectorDrawing()
  EndIf
  
  If StartDrawing(CanvasOutput(#BTN_CUT_PLAY_PAUSE))
    DrawImage(ImageID(buf), 0, 0)
    StopDrawing()
  EndIf
  FreeImage(buf)
EndProcedure

Procedure CloseCutPlayPipe()
  If gCutPlayProc
    If ProgramRunning(gCutPlayProc)
      KillProgram(gCutPlayProc)
    EndIf
    CloseProgram(gCutPlayProc)
    gCutPlayProc = 0
  EndIf
  gCutPlayBufPos = 0
EndProcedure

Procedure FreeCutPlayBuffer()
  If *gCutPlayBuf
    FreeMemory(*gCutPlayBuf)
    *gCutPlayBuf = 0
  EndIf
  gCutPlayFrameSize = 0
  gCutPlayBufPos = 0
EndProcedure

Procedure.b StartCutPlayPipeAtClip(clipIdx.i, srcStart.d)
  CloseCutPlayPipe()
  If gCutInputPath = "" Or gFFmpegPath = "" Or FileSize(gFFmpegPath) <= 0 : ProcedureReturn #False : EndIf
  If clipIdx < 0 Or clipIdx >= ListSize(gCutClips()) : ProcedureReturn #False : EndIf
  
  SelectElement(gCutClips(), clipIdx)
  Protected clipEnd.d = gCutClips()\endSec
  Protected playDur.d = clipEnd - srcStart
  If playDur <= 0.04 : ProcedureReturn #False : EndIf
  
  Protected pw = #CUT_PLAY_WIDTH
  Protected ph = 220
  If gCutWidth > 0 And gCutHeight > 0
    ph = Int((pw * gCutHeight) / gCutWidth)
    If ph < 64 : ph = 64 : EndIf
    If ph > 216
      ph = 216
      pw = Int((ph * gCutWidth) / gCutHeight)
    EndIf
  EndIf
  pw = (pw / 2) * 2
  ph = (ph / 2) * 2
  If pw < 64 : pw = 64 : EndIf
  If ph < 64 : ph = 64 : EndIf
  
  Protected needSize = pw * ph * 3
  If *gCutPlayBuf = 0 Or gCutPlayFrameSize <> needSize
    FreeCutPlayBuffer()
    *gCutPlayBuf = AllocateMemory(needSize)
    If *gCutPlayBuf = 0 : ProcedureReturn #False : EndIf
    gCutPlayFrameSize = needSize
  EndIf
  
  gCutPlayW = pw
  gCutPlayH = ph
  gCutPlayBufPos = 0
  gCutPlayClipIdx = clipIdx
  gCutPlayPipeStartSrc = srcStart
  gCutPlayFrameIdx = 0
  gCutPlayActiveFPS = GetCutPlaybackFPS()
  gCutPlayStartMs = ElapsedMilliseconds()
  gCutPlayLastUiMs = 0
  
  Protected args.s = "-hide_banner -loglevel error -threads 2 -ss " + StrD(srcStart, 3) + " -t " + StrD(playDur, 3)
  args + " -i " + Chr(34) + gCutInputPath + Chr(34)
  args + " -an -sn -dn -vf " + Chr(34) + "fps=" + StrD(gCutPlayActiveFPS, 3) + ",scale=" + Str(pw) + ":" + Str(ph) + ":flags=fast_bilinear" + Chr(34)
  args + " -f rawvideo -pix_fmt bgr24 pipe:1"
  
  gCutPlayProc = RunProgram(gFFmpegPath, args, "", #PB_Program_Open | #PB_Program_Read | #PB_Program_Hide)
  If gCutPlayProc
    ProcedureReturn #True
  EndIf
  ProcedureReturn #False
EndProcedure

Procedure CutStopPlayback(refreshFrame.b = #True)
  gCutPlaying = #False
  CloseCutPlayPipe()
  FreeCutPlayBuffer()
  If gCutPlayTimerActive
    RemoveWindowTimer(#WIN_MAIN, #TIMER_CUT_PLAY)
    gCutPlayTimerActive = #False
  EndIf
  DrawCutPlayButton()
  UpdateCutReadouts()
  DrawCutTimeline()
  If refreshFrame And gCutInputPath <> "" And gCutDuration > 0.0
    RequestCutPreview(#True)
  EndIf
EndProcedure

Procedure CutStartPlayback()
  If gCutInputPath = "" Or ListSize(gCutClips()) = 0 : ProcedureReturn : EndIf
  Protected totalDur.d = GetTotalClipDuration()
  If totalDur <= 0.05 : ProcedureReturn : EndIf
  
  StopCutPreviewWorker()
  
  If gCutPlayhead >= totalDur - 0.08
    gCutPlayhead = 0.0
  EndIf
  
  Protected clipIdx.i = 0
  Protected srcT.d = CutTimelineToSource(gCutPlayhead, @clipIdx)
  If Not StartCutPlayPipeAtClip(clipIdx, srcT)
    ProcedureReturn
  EndIf
  
  gCutPlaying = #True
  DrawCutPlayButton()
  If Not gCutPlayTimerActive
    AddWindowTimer(#WIN_MAIN, #TIMER_CUT_PLAY, 16)
    gCutPlayTimerActive = #True
  EndIf
  DrawCutTimeline()
EndProcedure

Procedure CutOnFPSModeChanged()
  If gCutPlaying
    Protected clipIdx.i = 0
    Protected srcT.d = CutTimelineToSource(gCutPlayhead, @clipIdx)
    StartCutPlayPipeAtClip(clipIdx, srcT)
  EndIf
EndProcedure

Procedure HandleCutPlayButtonEvent(evType)
  Select evType
    Case #PB_EventType_MouseEnter
      If Not gCutPlayBtnHover : gCutPlayBtnHover = #True : DrawCutPlayButton() : EndIf
    Case #PB_EventType_MouseLeave
      If gCutPlayBtnHover : gCutPlayBtnHover = #False : DrawCutPlayButton() : EndIf
    Case #PB_EventType_LeftClick
      CutTogglePlayback()
  EndSelect
EndProcedure

Procedure CutTogglePlayback()
  If gCutPlaying
    CutStopPlayback(#True)
  Else
    CutStartPlayback()
  EndIf
EndProcedure

Procedure HandleCutPlayTimer()
  If Not gCutPlaying : ProcedureReturn : EndIf
  If gCutPlayProc = 0 Or gCutPlayFrameSize <= 0 Or *gCutPlayBuf = 0
    CutStopPlayback(#True)
    ProcedureReturn
  EndIf
  
  If gCutPlayActiveFPS <= 0.0 : gCutPlayActiveFPS = 15.0 : EndIf
  Protected nowMs.q = ElapsedMilliseconds()
  Protected targetFrame.i = Int(((nowMs - gCutPlayStartMs) * gCutPlayActiveFPS) / 1000.0)
  If gCutPlayFrameIdx > targetFrame
    ProcedureReturn
  EndIf
  
  ; Catch-up loop: drain frames up to targetFrame so Normal FPS always plays at exact 1.0x speed
  Protected gotAnyFrame.b = #False
  Protected framesRead = 0
  Protected pipeEof.b = #False
  
  While gCutPlayFrameIdx <= targetFrame And framesRead < 6
    Protected reads = 0
    While gCutPlayBufPos < gCutPlayFrameSize And reads < 32
      reads + 1
      Protected avail.i = AvailableProgramOutput(gCutPlayProc)
      If avail <= 0
        If Not ProgramRunning(gCutPlayProc)
          pipeEof = #True
        EndIf
        Break
      EndIf
      Protected need.i = gCutPlayFrameSize - gCutPlayBufPos
      If avail > need : avail = need : EndIf
      Protected nRead.i = ReadProgramData(gCutPlayProc, *gCutPlayBuf + gCutPlayBufPos, avail)
      If nRead > 0
        gCutPlayBufPos + nRead
      Else
        Break
      EndIf
    Wend
    
    If gCutPlayBufPos >= gCutPlayFrameSize
      gCutPlayBufPos = 0
      gCutPlayFrameIdx + 1
      framesRead + 1
      gotAnyFrame = #True
    Else
      Break
    EndIf
  Wend
  
  If gotAnyFrame
    ; Render only the most recent frame to keep CPU usage low and speed 1.0x
    If gCutPreviewImg = 0 Or Not IsImage(gCutPreviewImg) Or ImageWidth(gCutPreviewImg) <> gCutPlayW Or ImageHeight(gCutPreviewImg) <> gCutPlayH
      If gCutPreviewImg And IsImage(gCutPreviewImg) : FreeImage(gCutPreviewImg) : EndIf
      gCutPreviewImg = CreateImage(#PB_Any, gCutPlayW, gCutPlayH, 24)
    EndIf
    
    If gCutPreviewImg And IsImage(gCutPreviewImg) And StartDrawing(ImageOutput(gCutPreviewImg))
      Protected *dstBase = DrawingBuffer()
      Protected pitch.i = DrawingBufferPitch()
      Protected rowBytes.i = gCutPlayW * 3
      Protected y
      If *dstBase
        Protected pixFmt = DrawingBufferPixelFormat()
        If pixFmt & #PB_PixelFormat_ReversedY
          For y = 0 To gCutPlayH - 1
            CopyMemory(*gCutPlayBuf + y * rowBytes, *dstBase + (gCutPlayH - 1 - y) * pitch, rowBytes)
          Next
        Else
          For y = 0 To gCutPlayH - 1
            CopyMemory(*gCutPlayBuf + y * rowBytes, *dstBase + y * pitch, rowBytes)
          Next
        EndIf
      EndIf
      StopDrawing()
    EndIf
    
    Protected clipStartTL.d = CutClipStartOnTimeline(gCutPlayClipIdx)
    If gCutPlayClipIdx >= 0 And gCutPlayClipIdx < ListSize(gCutClips())
      SelectElement(gCutClips(), gCutPlayClipIdx)
      Protected offsetInClip.d = (gCutPlayPipeStartSrc - gCutClips()\startSec) + (gCutPlayFrameIdx / gCutPlayActiveFPS)
      gCutPlayhead = ClampCutTimelineTime(clipStartTL + offsetInClip)
    EndIf
    
    DrawCutPreview()
    ; Throttle timeline & text redraws to ~12 Hz during playback so video frames stay silky smooth
    If nowMs - gCutPlayLastUiMs >= 80
      gCutPlayLastUiMs = nowMs
      DrawCutTimeline()
      SetGadgetText(#TXT_CUT_TIME, CutFormatTime(gCutPlayhead) + "  /  " + CutFormatTime(GetTotalClipDuration()))
    EndIf
    ProcedureReturn
  EndIf
  
  If pipeEof Or Not ProgramRunning(gCutPlayProc)
    CloseCutPlayPipe()
    Protected nextIdx = gCutPlayClipIdx + 1
    If nextIdx < ListSize(gCutClips())
      SelectElement(gCutClips(), nextIdx)
      gCutPlayhead = CutClipStartOnTimeline(nextIdx)
      If StartCutPlayPipeAtClip(nextIdx, gCutClips()\startSec)
        DrawCutTimeline()
        UpdateCutReadouts()
        ProcedureReturn
      EndIf
    EndIf
    gCutPlayhead = GetTotalClipDuration()
    CutStopPlayback(#False)
  EndIf
EndProcedure

; =====================================================================
; Drawing: Preview Viewport & Clip-Based Interactive Timeline
; =====================================================================
Procedure DrawCutPreview()
  If Not IsGadget(#CANVAS_CUT_PREVIEW) : ProcedureReturn : EndIf
  Protected w = GadgetWidth(#CANVAS_CUT_PREVIEW)
  Protected h = GadgetHeight(#CANVAS_CUT_PREVIEW)
  If w <= 0 Or h <= 0 : ProcedureReturn : EndIf
  
  Protected pw, ph
  GetCanvasPixelSize(#CANVAS_CUT_PREVIEW, @pw, @ph)
  Protected buf = CreateImage(#PB_Any, pw, ph, 24, gColSurface)
  If Not buf : ProcedureReturn : EndIf
  
  If StartVectorDrawing(ImageVectorOutput(buf))
    VectorSourceColor(VCol(gColSurface))
    AddPathBox(0, 0, pw, ph)
    FillPath()
    ScaleCoordinates(pw / (w * 1.0), ph / (h * 1.0))
    VectorSourceColor(VCol(gColSurface))
    AddPathBox(0, 0, w, h)
    FillPath()
    
    AddRoundRectPath(0.5, 0.5, w - 1, h - 1, 6)
    VectorSourceColor(RGBA($0F, $17, $2A, 255))
    FillPath()
    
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
    
    If gCutInputPath <> "" And gCutDuration > 0.0
      AddRoundRectPath(w - 92, h - 24, 86, 18, 4)
      VectorSourceColor(RGBA(15, 23, 42, 195))
      FillPath()
    EndIf
    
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
      DrawText((pw - TextWidth(msg)) / 2, (ph - TextHeight(msg)) / 2, msg, RGB($94, $A3, $B8))
    ElseIf gCutPreviewImg = 0
      DrawingFont(FontID(gFontBodySm))
      Protected loadMsg.s = "Loading frame preview..."
      DrawText((pw - TextWidth(loadMsg)) / 2, (ph - TextHeight(loadMsg)) / 2, loadMsg, RGB($CB, $D5, $E1))
    EndIf
    
    If gCutInputPath <> "" And gCutDuration > 0.0
      DrawingFont(FontID(gFontMono))
      Protected tStr.s = CutFormatTime(gCutPlayhead, #True)
      DrawText(DesktopScaledX(w - 88), DesktopScaledY(h - 22), tStr, RGB($FF, $FF, $FF))
    EndIf
    StopDrawing()
  EndIf
  
  If StartDrawing(CanvasOutput(#CANVAS_CUT_PREVIEW))
    DrawImage(ImageID(buf), 0, 0)
    StopDrawing()
  EndIf
  FreeImage(buf)
EndProcedure

Procedure.d CutTimeToX(tlTime.d, trackX.d, trackW.d)
  Protected total.d = GetTotalClipDuration()
  If total <= 0.0 : ProcedureReturn trackX : EndIf
  Protected ratio.d = ClampCutTimelineTime(tlTime) / total
  ProcedureReturn trackX + ratio * trackW
EndProcedure

Procedure.d CutXToTime(mx.d, trackX.d, trackW.d)
  Protected total.d = GetTotalClipDuration()
  If total <= 0.0 Or trackW <= 0.0 : ProcedureReturn 0.0 : EndIf
  Protected ratio.d = (mx - trackX) / trackW
  If ratio < 0.0 : ratio = 0.0 : EndIf
  If ratio > 1.0 : ratio = 1.0 : EndIf
  ProcedureReturn ratio * total
EndProcedure

Procedure HitTestCutClip(mx.d, trackX.d, trackW.d)
  Protected total.d = GetTotalClipDuration()
  If total <= 0.0 Or ListSize(gCutClips()) = 0 : ProcedureReturn -1 : EndIf
  Protected cursor.d = 0.0
  Protected idx = 0
  ForEach gCutClips()
    Protected cDur.d = gCutClips()\endSec - gCutClips()\startSec
    Protected cx1.d = CutTimeToX(cursor, trackX, trackW)
    Protected cx2.d = CutTimeToX(cursor + cDur, trackX, trackW)
    If mx >= cx1 And mx <= cx2
      ProcedureReturn idx
    EndIf
    cursor + cDur
    idx + 1
  Next
  ProcedureReturn -1
EndProcedure

Procedure DrawCutTimeline()
  If Not IsGadget(#CANVAS_CUT_TIMELINE) : ProcedureReturn : EndIf
  Protected w = GadgetWidth(#CANVAS_CUT_TIMELINE)
  Protected h = GadgetHeight(#CANVAS_CUT_TIMELINE)
  If w <= 0 Or h <= 0 : ProcedureReturn : EndIf
  
  Protected trackX.d = 10.0
  Protected trackW.d = w - 20.0
  Protected rulerH.d = 18.0
  Protected trackY.d = 22.0
  Protected trackH.d = h - 28.0
  Protected totalDur.d = GetTotalClipDuration()
  Protected i
  
  Protected pw, ph
  GetCanvasPixelSize(#CANVAS_CUT_TIMELINE, @pw, @ph)
  Protected buf = CreateImage(#PB_Any, pw, ph, 24, gColSurface)
  If Not buf : ProcedureReturn : EndIf
  
  If StartVectorDrawing(ImageVectorOutput(buf))
    VectorSourceColor(VCol(gColSurface))
    AddPathBox(0, 0, pw, ph)
    FillPath()
    ScaleCoordinates(pw / (w * 1.0), ph / (h * 1.0))
    VectorSourceColor(VCol(gColSurface))
    AddPathBox(0, 0, w, h)
    FillPath()
    
    AddRoundRectPath(trackX, trackY, trackW, trackH, 5)
    VectorSourceColor(VCol(gColSurfaceSub))
    FillPath()
    
    If totalDur > 0.0 And ListSize(gCutClips()) > 0
      ; Ruler ticks
      VectorSourceColor(VCol(gColBorderStrong))
      For i = 0 To 10
        Protected tx.d = trackX + (trackW * i / 10.0)
        AddPathBox(tx, rulerH - 5, 1, 5)
        FillPath()
      Next
      
      ; Draw each split clip as a distinct rounded piece
      Protected cursor.d = 0.0
      Protected clipIdx = 0
      Protected clipCount = ListSize(gCutClips())
      
      ForEach gCutClips()
        Protected cStartSrc.d = gCutClips()\startSec
        Protected cEndSrc.d = gCutClips()\endSec
        Protected cDur.d = cEndSrc - cStartSrc
        If cDur < 0.0 : cDur = 0.0 : EndIf
        
        Protected x1.d = CutTimeToX(cursor, trackX, trackW)
        Protected x2.d = CutTimeToX(cursor + cDur, trackX, trackW)
        Protected cw.d = x2 - x1
        
        ; Clear 3px visual seam between split clips
        Protected drawX.d = x1
        Protected drawW.d = cw
        If clipCount > 1
          If clipIdx > 0 : drawX + 1.5 : drawW - 1.5 : EndIf
          If clipIdx < clipCount - 1 : drawW - 1.5 : EndIf
        EndIf
        If drawW < 2.0 : drawW = 2.0 : EndIf
        
        AddRoundRectPath(drawX, trackY, drawW, trackH, 4)
        SaveVectorState()
        ClipPath(#PB_Path_Preserve)
        
        ; Source-mapped thumbnail tiles inside this clip
        Protected tileCount = Int(drawW / 54.0)
        If tileCount < 1 : tileCount = 1 : EndIf
        Protected tileW.d = drawW / tileCount
        Protected t
        For t = 0 To tileCount - 1
          Protected frac.d = (t + 0.5) / tileCount
          Protected srcT.d = cStartSrc + frac * cDur
          Protected thumbIdx = 0
          If gCutDuration > 0.0
            thumbIdx = Int((srcT / gCutDuration) * #CUT_THUMB_COUNT)
            If thumbIdx < 0 : thumbIdx = 0 : EndIf
            If thumbIdx >= #CUT_THUMB_COUNT : thumbIdx = #CUT_THUMB_COUNT - 1 : EndIf
          EndIf
          Protected tileX.d = drawX + t * tileW
          If gCutStripImgs(thumbIdx) And IsImage(gCutStripImgs(thumbIdx))
            MovePathCursor(tileX, trackY)
            DrawVectorImage(ImageID(gCutStripImgs(thumbIdx)), 255, tileW + 0.6, trackH)
          Else
            VectorSourceColor(RGBA($E2, $E8, $F0, 255))
            AddPathBox(tileX, trackY, tileW + 0.5, trackH)
            FillPath()
          EndIf
        Next
        
        ; Highlight only manually selected or hovered clip
        If clipIdx = gCutSelectedClip
          VectorSourceColor(RGBA($25, $63, $EB, 65))
          AddPathBox(drawX, trackY, drawW, trackH)
          FillPath()
        ElseIf clipIdx = gCutHoverClip
          VectorSourceColor(RGBA($FF, $FF, $FF, 38))
          AddPathBox(drawX, trackY, drawW, trackH)
          FillPath()
        EndIf
        
        ; Clip index pill background when split into multiple clips
        If clipCount > 1 And drawW >= 24
          AddRoundRectPath(drawX + 4, trackY + 4, 20, 15, 3)
          If clipIdx = gCutSelectedClip
            VectorSourceColor(VCol(gColPrimary))
          Else
            VectorSourceColor(RGBA(15, 23, 42, 185))
          EndIf
          FillPath()
        EndIf
        RestoreVectorState()
        
        ; Clip border
        If clipIdx = gCutSelectedClip
          AddRoundRectPath(drawX + 1.0, trackY + 1.0, drawW - 2.0, trackH - 2.0, 4)
          VectorSourceColor(VCol(gColPrimary))
          StrokePath(2.5)
        Else
          AddRoundRectPath(drawX + 0.5, trackY + 0.5, drawW - 1.0, trackH - 1.0, 4)
          VectorSourceColor(RGBA($33, $41, $55, 190))
          StrokePath(1.0)
        EndIf
        
        ; Crisp visible Split cut-line marker between clips
        If clipIdx > 0
          VectorSourceColor(RGBA($0F, $17, $2A, 255))
          AddPathBox(x1 - 1.5, trackY - 2, 3.0, trackH + 4)
          FillPath()
          VectorSourceColor(RGBA($FF, $FF, $FF, 230))
          AddPathBox(x1 - 0.5, trackY - 1, 1.0, trackH + 2)
          FillPath()
        EndIf
        
        cursor + cDur
        clipIdx + 1
      Next
      
      ; Dim regions outside [gCutTrimStart .. gCutTrimEnd]
      Protected selX1.d = CutTimeToX(gCutTrimStart, trackX, trackW)
      Protected selX2.d = CutTimeToX(gCutTrimEnd, trackX, trackW)
      VectorSourceColor(RGBA(15, 23, 42, 145))
      If selX1 > trackX + 0.5
        AddPathBox(trackX, trackY, selX1 - trackX, trackH)
        FillPath()
      EndIf
      If selX2 < trackX + trackW - 0.5
        AddPathBox(selX2, trackY, (trackX + trackW) - selX2, trackH)
        FillPath()
      EndIf
      
      ; Draggable blue Start [ and End ] trim handles
      AddRoundRectPath(selX1 - 4, trackY - 2, 8, trackH + 4, 3)
      VectorSourceColor(VCol(gColPrimary))
      FillPath()
      AddRoundRectPath(selX2 - 4, trackY - 2, 8, trackH + 4, 3)
      VectorSourceColor(VCol(gColPrimary))
      FillPath()
      VectorSourceColor(RGBA(255, 255, 255, 225))
      AddPathBox(selX1 - 0.75, trackY + 12, 1.5, trackH - 24)
      FillPath()
      AddPathBox(selX2 - 0.75, trackY + 12, 1.5, trackH - 24)
      FillPath()
      
      ; Vertical linear playhead indicator + top triangle
      Protected px.d = CutTimeToX(gCutPlayhead, trackX, trackW)
      VectorSourceColor(RGBA($F5, $9E, $0B, 255))
      AddPathBox(px - 1, rulerH - 4, 2, trackH + 10)
      FillPath()
      MovePathCursor(px - 6, rulerH - 8)
      AddPathLine(px + 6, rulerH - 8)
      AddPathLine(px, rulerH)
      ClosePath()
      FillPath()
    Else
      AddRoundRectPath(trackX, trackY, trackW, trackH, 5)
      VectorSourceColor(VCol(gColBorderStrong))
      StrokePath(1.0)
    EndIf
    
    StopVectorDrawing()
  EndIf
  
  If StartDrawing(ImageOutput(buf))
    DrawingMode(#PB_2DDrawing_Transparent)
    DrawingFont(FontID(gFontBodySm))
    If totalDur > 0.0
      ; Ruler time labels
      For i = 0 To 4
        Protected lTime.d = totalDur * i / 4.0
        Protected lStr.s = CutFormatShortTime(lTime)
        Protected lx = DesktopScaledX(Int(trackX + (trackW * i / 4.0)))
        Protected lw = TextWidth(lStr)
        If i = 0
          DrawText(lx, DesktopScaledY(1), lStr, gColTextMuted)
        ElseIf i = 4
          DrawText(lx - lw, DesktopScaledY(1), lStr, gColTextMuted)
        Else
          DrawText(lx - lw / 2, DesktopScaledY(1), lStr, gColTextMuted)
        EndIf
      Next
      
      ; Clip # badges when split into multiple clips
      If ListSize(gCutClips()) > 1
        Protected bCursor.d = 0.0
        Protected bIdx = 0
        ForEach gCutClips()
          Protected bDur.d = gCutClips()\endSec - gCutClips()\startSec
          Protected bx1.d = CutTimeToX(bCursor, trackX, trackW)
          Protected bx2.d = CutTimeToX(bCursor + bDur, trackX, trackW)
          If bx2 - bx1 >= 26
            Protected bLbl.s = "#" + Str(bIdx + 1)
            DrawText(DesktopScaledX(Int(bx1 + 8)), DesktopScaledY(Int(trackY + 4)), bLbl, RGB(255, 255, 255))
          EndIf
          bCursor + bDur
          bIdx + 1
        Next
      EndIf
    Else
      Protected hint.s = "Timeline preview will appear here after loading a video"
      DrawText((pw - TextWidth(hint)) / 2, DesktopScaledY(Int(trackY)) + (DesktopScaledY(Int(trackH)) - TextHeight(hint)) / 2, hint, gColTextMuted)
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
; Update Labels & Button States
; =====================================================================
Procedure CutUpdateButtonsState()
  Protected hasVideo = Bool(gCutDuration > 0.0 And ListSize(gCutClips()) > 0)
  Protected canDelete = Bool(hasVideo And gCutSelectedClip >= 0 And ListSize(gCutClips()) > 1)
  
  If IsGadget(#BTN_CUT_PLAY_PAUSE)
    DisableGadget(#BTN_CUT_PLAY_PAUSE, Bool(Not hasVideo))
    DrawCutPlayButton()
  EndIf
  If IsGadget(#BTN_CUT_STEP_M5) : SetFluentButtonDisabled(#BTN_CUT_STEP_M5, Bool(Not hasVideo)) : EndIf
  If IsGadget(#BTN_CUT_STEP_M1) : SetFluentButtonDisabled(#BTN_CUT_STEP_M1, Bool(Not hasVideo)) : EndIf
  If IsGadget(#BTN_CUT_STEP_P1) : SetFluentButtonDisabled(#BTN_CUT_STEP_P1, Bool(Not hasVideo)) : EndIf
  If IsGadget(#BTN_CUT_STEP_P5) : SetFluentButtonDisabled(#BTN_CUT_STEP_P5, Bool(Not hasVideo)) : EndIf
  If IsGadget(#BTN_CUT_SET_START) : SetFluentButtonDisabled(#BTN_CUT_SET_START, Bool(Not hasVideo)) : EndIf
  If IsGadget(#BTN_CUT_SET_END) : SetFluentButtonDisabled(#BTN_CUT_SET_END, Bool(Not hasVideo)) : EndIf
  If IsGadget(#BTN_CUT_SPLIT) : SetFluentButtonDisabled(#BTN_CUT_SPLIT, Bool(Not hasVideo)) : EndIf
  If IsGadget(#BTN_CUT_DELETE_CLIP) : SetFluentButtonDisabled(#BTN_CUT_DELETE_CLIP, Bool(Not canDelete)) : EndIf
  If IsGadget(#BTN_CUT_CLEAR_CUTS) : SetFluentButtonDisabled(#BTN_CUT_CLEAR_CUTS, Bool(Not hasVideo)) : EndIf
  If IsGadget(#BTN_CUT_START) : SetFluentButtonDisabled(#BTN_CUT_START, Bool(Not hasVideo)) : EndIf
EndProcedure

Procedure UpdateCutReadouts()
  Protected totalDur.d = GetTotalClipDuration()
  Protected nClips = ListSize(gCutClips())
  
  If totalDur > 0.0 And nClips > 0
    SetGadgetText(#TXT_CUT_TIME, CutFormatTime(gCutPlayhead) + "  /  " + CutFormatTime(totalDur))
    
    Protected keptDur.d = GetTotalKeptDuration()
    SetGadgetText(#TXT_CUT_SUMMARY, CutFormatTime(keptDur, #False) + "  (" + Str(nClips) + " clip)")
    If nClips > 1
      SetGadgetText(#TXT_CUT_SUMMARY, CutFormatTime(keptDur, #False) + "  (" + Str(nClips) + " clips)")
    EndIf
    
    If gCutSelectedClip >= 0 And gCutSelectedClip < nClips
      SelectElement(gCutClips(), gCutSelectedClip)
      Protected cLen.d = gCutClips()\endSec - gCutClips()\startSec
      SetGadgetText(#TXT_CUT_SEL, "Selected: Clip #" + Str(gCutSelectedClip + 1) + " (" + StrD(cLen, 1) + "s)  |  Press Del to remove  |  Space: Play  S: Split")
    Else
      SetGadgetText(#TXT_CUT_SEL, "Trim: " + CutFormatTime(gCutTrimStart) + " -> " + CutFormatTime(gCutTrimEnd) + "  |  Space: Play  S: Split  Del: Delete")
    EndIf
  Else
    SetGadgetText(#TXT_CUT_TIME, "00:00:00.0  /  00:00:00.0")
    SetGadgetText(#TXT_CUT_SEL, "Space: Play/Pause  |  S: Split  |  Del: Delete")
    SetGadgetText(#TXT_CUT_SUMMARY, "00:00:00  (0 clips)")
  EndIf
  
  If GetFluentState(#CHK_CUT_FAST) = #PB_Checkbox_Checked
    SetGadgetText(#TXT_CUT_MODE_HINT, "Instant, nearest keyframe")
  Else
    SetGadgetText(#TXT_CUT_MODE_HINT, "Frame-accurate (H.264)")
  EndIf
  
  CutUpdateButtonsState()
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
  
  CutStopPlayback(#False)
  StopCutPreviewWorker()
  ClearCutImages()
  ClearList(gCutClips())
  gCutSelectedClip = -1
  gCutHoverClip = -1
  gCutDragMode = 0
  gCutTrimStart = 0.0
  gCutTrimEnd = 0.0
  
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
  
  If gCutDuration > 0.0
    AddElement(gCutClips())
    gCutClips()\startSec = 0.0
    gCutClips()\endSec   = gCutDuration
    gCutTrimStart = 0.0
    gCutTrimEnd = gCutDuration
    gCutSelectedClip = -1
    SetGadgetText(#TXT_STATUS_CUT, "Ready. Press Play (Space), drag Start/End handles, or click Split (S).")
    UpdateCutReadouts()
    DrawCutTimeline()
    RequestCutPreview(#True)
  Else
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
; Timeline Interaction: Step, Trim Start/End, Split, Delete, Reset
; =====================================================================
Procedure CutStepPlayhead(deltaSec.d)
  If gCutDuration <= 0.0 Or ListSize(gCutClips()) = 0 : ProcedureReturn : EndIf
  If gCutPlaying : CutStopPlayback(#False) : EndIf
  gCutPlayhead = ClampCutTimelineTime(gCutPlayhead + deltaSec)
  UpdateCutReadouts()
  DrawCutTimeline()
  RequestCutPreview(#True)
EndProcedure

Procedure CutSetStartAtPlayhead()
  If gCutDuration <= 0.0 Or ListSize(gCutClips()) = 0 : ProcedureReturn : EndIf
  If gCutPlaying : CutStopPlayback(#False) : EndIf
  gCutTrimStart = gCutPlayhead
  If gCutTrimEnd < gCutTrimStart + 0.1
    gCutTrimEnd = GetTotalClipDuration()
  EndIf
  SetGadgetColor(#TXT_STATUS_CUT, #PB_Gadget_FrontColor, gColTextMuted)
  SetGadgetText(#TXT_STATUS_CUT, "Start trim set to " + CutFormatTime(gCutTrimStart))
  UpdateCutReadouts()
  DrawCutTimeline()
EndProcedure

Procedure CutSetEndAtPlayhead()
  If gCutDuration <= 0.0 Or ListSize(gCutClips()) = 0 : ProcedureReturn : EndIf
  If gCutPlaying : CutStopPlayback(#False) : EndIf
  gCutTrimEnd = gCutPlayhead
  If gCutTrimStart > gCutTrimEnd - 0.1
    gCutTrimStart = 0.0
  EndIf
  SetGadgetColor(#TXT_STATUS_CUT, #PB_Gadget_FrontColor, gColTextMuted)
  SetGadgetText(#TXT_STATUS_CUT, "End trim set to " + CutFormatTime(gCutTrimEnd))
  UpdateCutReadouts()
  DrawCutTimeline()
EndProcedure

Procedure CutSplitAtPlayhead()
  If gCutDuration <= 0.0 Or ListSize(gCutClips()) = 0 : ProcedureReturn : EndIf
  If gCutPlaying : CutStopPlayback(#False) : EndIf
  
  Protected clipIdx.i = -1
  Protected srcSplit.d = CutTimelineToSource(gCutPlayhead, @clipIdx)
  If clipIdx < 0 Or clipIdx >= ListSize(gCutClips()) : ProcedureReturn : EndIf
  
  SelectElement(gCutClips(), clipIdx)
  Protected cStart.d = gCutClips()\startSec
  Protected cEnd.d = gCutClips()\endSec
  
  If srcSplit <= cStart + #CUT_MIN_CLIP Or srcSplit >= cEnd - #CUT_MIN_CLIP
    SetGadgetColor(#TXT_STATUS_CUT, #PB_Gadget_FrontColor, RGB(180, 120, 0))
    SetGadgetText(#TXT_STATUS_CUT, "Move the playhead inside a clip (away from its edges) to place a split line.")
    ProcedureReturn
  EndIf
  
  ; Non-destructive split: drop a cut line dividing the clip into two visible pieces
  gCutClips()\endSec = srcSplit
  AddElement(gCutClips())
  gCutClips()\startSec = srcSplit
  gCutClips()\endSec   = cEnd
  
  ; Do not auto-delete or auto-hide anything; user manually clicks a clip to select & delete
  gCutSelectedClip = -1
  
  SetGadgetColor(#TXT_STATUS_CUT, #PB_Gadget_FrontColor, gColTextMuted)
  SetGadgetText(#TXT_STATUS_CUT, "Split line added at " + CutFormatTime(gCutPlayhead) + ". Click any clip and press Delete to remove it.")
  UpdateCutReadouts()
  DrawCutTimeline()
  RequestCutPreview(#True)
EndProcedure

Procedure CutDeleteClipByIndex(idx.i)
  If ListSize(gCutClips()) = 0 : ProcedureReturn : EndIf
  If ListSize(gCutClips()) <= 1
    SetGadgetColor(#TXT_STATUS_CUT, #PB_Gadget_FrontColor, RGB(180, 120, 0))
    SetGadgetText(#TXT_STATUS_CUT, "Cannot delete the only remaining clip. Split first or click Reset.")
    ProcedureReturn
  EndIf
  If idx < 0 Or idx >= ListSize(gCutClips()) : ProcedureReturn : EndIf
  
  If gCutPlaying : CutStopPlayback(#False) : EndIf
  
  Protected deletedStartTL.d = CutClipStartOnTimeline(idx)
  SelectElement(gCutClips(), idx)
  Protected delDur.d = gCutClips()\endSec - gCutClips()\startSec
  DeleteElement(gCutClips())
  
  Protected newTotal.d = GetTotalClipDuration()
  ; Adjust trim handles proportionally to new timeline length
  If gCutTrimEnd > newTotal : gCutTrimEnd = newTotal : EndIf
  If gCutTrimStart >= gCutTrimEnd - 0.1
    gCutTrimStart = 0.0
    gCutTrimEnd = newTotal
  EndIf
  
  gCutPlayhead = ClampCutTimelineTime(deletedStartTL)
  gCutSelectedClip = -1
  gCutHoverClip = -1
  
  SetGadgetColor(#TXT_STATUS_CUT, #PB_Gadget_FrontColor, gColTextMuted)
  SetGadgetText(#TXT_STATUS_CUT, "Deleted clip (" + StrD(delDur, 1) + "s). Remaining clips joined together.")
  UpdateCutReadouts()
  DrawCutTimeline()
  RequestCutPreview(#True)
EndProcedure

Procedure CutDeleteSelectedClip()
  If gCutSelectedClip >= 0
    CutDeleteClipByIndex(gCutSelectedClip)
  Else
    SetGadgetColor(#TXT_STATUS_CUT, #PB_Gadget_FrontColor, RGB(180, 120, 0))
    SetGadgetText(#TXT_STATUS_CUT, "Click a clip on the timeline to select it first, then press Delete.")
  EndIf
EndProcedure

Procedure CutResetClips()
  If gCutDuration <= 0.0 : ProcedureReturn : EndIf
  If gCutPlaying : CutStopPlayback(#False) : EndIf
  ClearList(gCutClips())
  AddElement(gCutClips())
  gCutClips()\startSec = 0.0
  gCutClips()\endSec   = gCutDuration
  gCutPlayhead = 0.0
  gCutTrimStart = 0.0
  gCutTrimEnd = gCutDuration
  gCutSelectedClip = -1
  gCutHoverClip = -1
  UpdateCutReadouts()
  DrawCutTimeline()
  RequestCutPreview(#True)
  SetGadgetColor(#TXT_STATUS_CUT, #PB_Gadget_FrontColor, gColTextMuted)
  SetGadgetText(#TXT_STATUS_CUT, "Timeline reset to full video.")
EndProcedure

Procedure HandleCutTimelineEvent(evType)
  If Not IsGadget(#CANVAS_CUT_TIMELINE) Or gCutDuration <= 0.0 Or ListSize(gCutClips()) = 0 : ProcedureReturn : EndIf
  Protected w = GadgetWidth(#CANVAS_CUT_TIMELINE)
  Protected mx.d = DesktopUnscaledX(GetGadgetAttribute(#CANVAS_CUT_TIMELINE, #PB_Canvas_MouseX))
  Protected my.d = DesktopUnscaledY(GetGadgetAttribute(#CANVAS_CUT_TIMELINE, #PB_Canvas_MouseY))
  Protected trackX.d = 10.0
  Protected trackW.d = w - 20.0
  Protected selX1.d = CutTimeToX(gCutTrimStart, trackX, trackW)
  Protected selX2.d = CutTimeToX(gCutTrimEnd, trackX, trackW)
  Protected totalDur.d = GetTotalClipDuration()
  
  Select evType
    Case #PB_EventType_LeftButtonDown
      If gCutPlaying : CutStopPlayback(#False) : EndIf
      ; Check draggable blue Start/End trim handles first (within 8px)
      If my >= 18 And Abs(mx - selX1) <= 8
        gCutDragMode = 2
        gCutPlayhead = gCutTrimStart
      ElseIf my >= 18 And Abs(mx - selX2) <= 8
        gCutDragMode = 3
        gCutPlayhead = gCutTrimEnd
      Else
        gCutDragMode = 1
        gCutPlayhead = CutXToTime(mx, trackX, trackW)
        If my >= 20
          Protected hit = HitTestCutClip(mx, trackX, trackW)
          If hit >= 0 : gCutSelectedClip = hit : EndIf
        EndIf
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
        If newS > gCutTrimEnd - 0.1 : newS = gCutTrimEnd - 0.1 : EndIf
        If newS < 0.0 : newS = 0.0 : EndIf
        gCutTrimStart = newS
        gCutPlayhead = newS
        UpdateCutReadouts()
        DrawCutTimeline()
        RequestCutPreview(#False)
      ElseIf gCutDragMode = 3
        Protected newE.d = CutXToTime(mx, trackX, trackW)
        If newE < gCutTrimStart + 0.1 : newE = gCutTrimStart + 0.1 : EndIf
        If newE > totalDur : newE = totalDur : EndIf
        gCutTrimEnd = newE
        gCutPlayhead = newE
        UpdateCutReadouts()
        DrawCutTimeline()
        RequestCutPreview(#False)
      Else
        Protected newHov = -1
        If my >= 22
          newHov = HitTestCutClip(mx, trackX, trackW)
        EndIf
        If newHov <> gCutHoverClip
          gCutHoverClip = newHov
          DrawCutTimeline()
        EndIf
      EndIf
      
    Case #PB_EventType_LeftButtonUp
      If gCutDragMode <> 0
        gCutDragMode = 0
        RequestCutPreview(#True)
      EndIf
      
    Case #PB_EventType_RightClick
      If my >= 20
        Protected hitClip = HitTestCutClip(mx, trackX, trackW)
        If hitClip >= 0
          If gCutPlaying : CutStopPlayback(#False) : EndIf
          gCutSelectedClip = hitClip
          gCutContextClip = hitClip
          gCutPlayhead = CutXToTime(mx, trackX, trackW)
          UpdateCutReadouts()
          DrawCutTimeline()
          RequestCutPreview(#True)
          
          If gCutContextMenu = 0 Or Not IsMenu(gCutContextMenu)
            gCutContextMenu = CreatePopupMenu(#PB_Any)
            If gCutContextMenu
              MenuItem(#MENU_CUT_CTX_SPLIT, "Split Here  (S)")
              MenuBar()
              MenuItem(#MENU_CUT_CTX_DELETE, "Delete Clip  (Del)")
            EndIf
          EndIf
          If gCutContextMenu
            DisableMenuItem(gCutContextMenu, #MENU_CUT_CTX_DELETE, Bool(ListSize(gCutClips()) <= 1))
            DisplayPopupMenu(gCutContextMenu, WindowID(#WIN_MAIN))
          EndIf
        EndIf
      EndIf
      
    Case #PB_EventType_MouseLeave
      If gCutHoverClip <> -1 And gCutDragMode = 0
        gCutHoverClip = -1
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
  
  CutStopPlayback(#False)
  
  Protected NewList kept.CutSegment()
  ComputeKeptSegments(kept())
  
  If ListSize(kept()) = 0
    MessageRequester(#APP_TITLE, "Nothing left to save! Please adjust Start/End handles or click Reset.")
    ProcedureReturn
  EndIf
  
  ; Check if nothing was actually trimmed or deleted
  If ListSize(kept()) = 1
    FirstElement(kept())
    If kept()\startSec <= 0.05 And kept()\endSec >= gCutDuration - 0.05
      MessageRequester(#APP_TITLE, "No trim or deletion was made." + #CRLF$ + "Drag Start/End handles or Split (S) and Delete unwanted clips first.")
      ProcedureReturn
    EndIf
  EndIf
  
  Protected isFast = Bool(GetFluentState(#CHK_CUT_FAST) = #PB_Checkbox_Checked)
  Protected origExt.s = LCase(GetExtensionPart(gCutInputPath))
  If origExt = "" : origExt = "mp4" : EndIf
  Protected outExt.s = origExt
  If Not isFast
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
        
        SetGadgetText(#TXT_STATUS_CUT, "Joining kept clips (Fast lossless)...")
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
    
    ForEach partFiles()
      If FileSize(partFiles()) >= 0 : DeleteFile(partFiles()) : EndIf
    Next
    If FileSize(listFile) >= 0 : DeleteFile(listFile) : EndIf
    
  Else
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
  CutUpdateButtonsState()
EndProcedure
