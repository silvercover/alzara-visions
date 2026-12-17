; ======================================================================
; Module : VideoConvert.pb
; Purpose: Convert Video files between formats (MP4, MKV, WebM, MOV, AVI, GIF)
;          with quality/CRF, resolution, FPS, preset, and audio controls
; Usage  : XIncludeFile "VideoConvert.pb" in main file
; ======================================================================

Global gVCInputPath.s = ""
Global gVCLastSavePath.s = ""
Global gVCCancelled = #False
Global gVCDuration.d = 0.0
Global gVCFileSize.q = 0
Global gVCWidth = 0
Global gVCHeight = 0
Global gVCCodec.s = ""
Global gVCBitrate = 0
Global gVCFPS.s = ""
Global gVCAudioCodec.s = ""

; =====================================================================
; Update UI state when Format or Quality changes
; =====================================================================
Procedure UpdateVCOptionsState()
  Protected fmtIdx  = GetGadgetState(#COMBO_VC_FORMAT)
  Protected qualIdx = GetGadgetState(#COMBO_VC_QUALITY)
  Protected isGif   = Bool(fmtIdx = 7)
  Protected isCopy  = Bool(qualIdx = 0 And Not isGif)
  Protected isAvi   = Bool(fmtIdx = 6)

  ; GIF ignores Quality, Preset, Audio
  DisableGadget(#COMBO_VC_QUALITY, isGif)
  DisableGadget(#COMBO_VC_AUDIO, isGif)

  ; Copy Video (Remux) ignores Resolution, FPS, Preset
  DisableGadget(#COMBO_VC_RES, isCopy)
  DisableGadget(#COMBO_VC_FPS, isCopy)
  DisableGadget(#COMBO_VC_PRESET, Bool(isGif Or isCopy Or isAvi))

  ; Dynamic helper hint
  If isGif
    SetGadgetText(#TXT_VC_HINT, "GIF: No audio. Default 15 fps if FPS is Original.")
  ElseIf isCopy
    SetGadgetText(#TXT_VC_HINT, "Remux mode: copies video stream without re-encoding.")
  ElseIf fmtIdx = 4
    SetGadgetText(#TXT_VC_HINT, "WebM uses VP9 video + Opus audio (ideal for web).")
  ElseIf fmtIdx = 1 Or fmtIdx = 3
    SetGadgetText(#TXT_VC_HINT, "H.265 (HEVC): smaller files, slower encoding.")
  ElseIf isAvi
    SetGadgetText(#TXT_VC_HINT, "AVI uses MPEG-4 + MP3 for legacy compatibility.")
  Else
    SetGadgetText(#TXT_VC_HINT, "H.264 + AAC: best compatibility across all devices.")
  EndIf
EndProcedure

; =====================================================================
; Probe Video Info (duration, video codec, resolution, fps, audio codec)
; =====================================================================
Procedure ProbeVideoConvertInfo(filePath.s)
  Protected batFile.s = gTempDir + "alzara_vcprobe.bat"
  Protected outFile.s = gTempDir + "alzara_vcprobe_out.txt"
  Protected allOutput.s, pos, k

  gVCWidth = 0 : gVCHeight = 0 : gVCDuration = 0.0
  gVCCodec = "" : gVCBitrate = 0 : gVCFPS = "" : gVCAudioCodec = ""

  If FileSize(outFile) >= 0 : DeleteFile(outFile) : EndIf
  Protected cmd.s = Chr(34) + gFFmpegPath + Chr(34) + " -i " + Chr(34) + filePath + Chr(34) + " 2>" + Chr(34) + outFile + Chr(34)
  If WriteBatFile(batFile, cmd) = "" : ProcedureReturn : EndIf
  RunBatAndWait(batFile) : Delay(100)
  allOutput = ReadEntireFile(outFile)

  ; Duration
  pos = FindString(allOutput, "Duration:")
  If pos > 0
    Protected durStr.s = Mid(allOutput, pos + 10, 11)
    gVCDuration = ValD(Mid(durStr, 1, 2)) * 3600.0 + ValD(Mid(durStr, 4, 2)) * 60.0 + ValD(Mid(durStr, 7, 5))
  EndIf

  ; Video stream
  pos = FindString(allOutput, "Video:")
  If pos > 0
    Protected videoLine.s = Mid(allOutput, pos, 400)
    Protected codecStart = 7, codecEnd = FindString(videoLine, " ", codecStart)
    If codecEnd > codecStart
      gVCCodec = ReplaceString(Trim(Left(Mid(videoLine, codecStart, codecEnd - codecStart), 20)), ",", "")
    EndIf

    Protected brPos = FindString(videoLine, "kb/s")
    If brPos > 0
      Protected numEnd = brPos - 2, numStart = numEnd
      While numStart > 0 And Mid(videoLine, numStart, 1) >= "0" And Mid(videoLine, numStart, 1) <= "9" : numStart - 1 : Wend
      numStart + 1
      If numEnd >= numStart : gVCBitrate = Val(Mid(videoLine, numStart, numEnd - numStart + 1)) : EndIf
    EndIf

    Protected fpsPos = FindString(videoLine, " fps")
    If fpsPos > 0
      Protected fpsEnd = fpsPos - 1, fpsStart = fpsEnd
      While fpsStart > 0 And ((Mid(videoLine, fpsStart, 1) >= "0" And Mid(videoLine, fpsStart, 1) <= "9") Or Mid(videoLine, fpsStart, 1) = ".")
        fpsStart - 1
      Wend
      fpsStart + 1
      If fpsEnd >= fpsStart : gVCFPS = Mid(videoLine, fpsStart, fpsEnd - fpsStart + 1) : EndIf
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
            If nc < "0" Or nc > "9" : gVCWidth = w : gVCHeight = h : Break : EndIf
          EndIf
        EndIf
      Else
        k + 1
      EndIf
    Wend
  EndIf

  ; Audio stream
  pos = FindString(allOutput, "Audio:")
  If pos > 0
    Protected audioLine.s = Mid(allOutput, pos, 200)
    Protected aStart = 7, aEnd = FindString(audioLine, " ", aStart)
    If aEnd > aStart
      gVCAudioCodec = ReplaceString(Trim(Left(Mid(audioLine, aStart, aEnd - aStart), 20)), ",", "")
    EndIf
  EndIf

  DeleteFile(batFile) : DeleteFile(outFile)
EndProcedure

; =====================================================================
; Load Video Input (from Browse or Drag & Drop)
; =====================================================================
Procedure LoadVideoConvertFile(filePath.s)
  If filePath = "" Or FileSize(filePath) < 0 : ProcedureReturn : EndIf
  SaveTabLastDir("video_convert", filePath)

  gVCInputPath = filePath
  SetGadgetText(#STR_VC_INPUT, filePath)
  SetGadgetColor(#TXT_STATUS_VC, #PB_Gadget_FrontColor, RGB(0, 0, 0))
  SetFluentState(#PROG_VC, 0)
  HideGadget(#BTN_OPEN_FOLDER_VC, #True)
  HideGadget(#BTN_PLAY_VC, #True)

  SetGadgetText(#TXT_STATUS_VC, "Analyzing video...")
  SetFluentInfoText(#TXT_VC_INFO, "Analyzing...")
  Repeat : Until WindowEvent() = 0

  gVCFileSize = FileSize(filePath)
  ProbeVideoConvertInfo(filePath)

  Protected info.s = FormatFileSize(gVCFileSize) + "  |  " + UCase(GetExtensionPart(filePath))
  If gVCCodec <> "" : info + " (" + UCase(gVCCodec) + ")" : EndIf
  If gVCWidth > 0 And gVCHeight > 0 : info + "  |  " + Str(gVCWidth) + "x" + Str(gVCHeight) : EndIf
  If gVCFPS <> "" : info + " @ " + gVCFPS + " fps" : EndIf
  If gVCDuration > 0.0 : info + "  |  " + Str(Int(gVCDuration / 60)) + "m " + Str(Int(gVCDuration) % 60) + "s" : EndIf
  If gVCAudioCodec <> "" : info + "  |  Audio: " + UCase(gVCAudioCodec) : EndIf

  SetFluentInfoText(#TXT_VC_INFO, info)
  SetFluentButtonDisabled(#BTN_VC_CONVERT, #False)
  SetGadgetText(#TXT_STATUS_VC, "Ready. Adjust settings and click Convert Video.")
EndProcedure

Procedure BrowseVideoConvertInput()
  Protected filter.s = "Video Files (*.mp4;*.mkv;*.avi;*.mov;*.webm;*.wmv;*.flv;*.m4v;*.ts;*.mpg;*.mpeg;*.3gp)|*.mp4;*.mkv;*.avi;*.mov;*.webm;*.wmv;*.flv;*.m4v;*.ts;*.mpg;*.mpeg;*.3gp|All (*.*)|*.*"
  Protected path.s = OpenFileRequester("Select Video File", GetTabLastDir("video_convert"), filter, 0)
  If path <> ""
    LoadVideoConvertFile(path)
  EndIf
EndProcedure

; =====================================================================
; Build FFmpeg Command and Run Conversion
; =====================================================================
Procedure DoVideoConvert()
  Protected savePath.s, args.s, proc, ev, line.s
  Protected timeUs.d, currentTime.d, progressPct, timeDisp.s
  Protected exitCode = 0

  If gVCInputPath = ""
    MessageRequester(#APP_NAME, "Please select an input video file.")
    ProcedureReturn
  EndIf

  Protected fmtIdx    = GetGadgetState(#COMBO_VC_FORMAT)
  Protected qualIdx   = GetGadgetState(#COMBO_VC_QUALITY)
  Protected resIdx    = GetGadgetState(#COMBO_VC_RES)
  Protected fpsIdx    = GetGadgetState(#COMBO_VC_FPS)
  Protected presetIdx = GetGadgetState(#COMBO_VC_PRESET)
  Protected audioIdx  = GetGadgetState(#COMBO_VC_AUDIO)

  Protected ext.s
  Select fmtIdx
    Case 0, 1 : ext = "mp4"
    Case 2, 3 : ext = "mkv"
    Case 4    : ext = "webm"
    Case 5    : ext = "mov"
    Case 6    : ext = "avi"
    Case 7    : ext = "gif"
    Default   : ext = "mp4"
  EndSelect

  Protected baseName.s   = GetFilePart(gVCInputPath, #PB_FileSystem_NoExtension)
  Protected baseFolder.s = GetPathPart(gVCInputPath)

  If Bool(GetFluentState(#CHK_CUSTOM_SAVE_VC) = #PB_Checkbox_Checked)
    savePath = SaveFileRequester("Save Video As...", baseFolder + baseName + "_converted." + ext, UCase(ext) + " (*." + ext + ")|*." + ext, 0)
    If savePath = "" : ProcedureReturn : EndIf
    If LCase(GetExtensionPart(savePath)) <> ext
      savePath + "." + ext
    EndIf
  Else
    savePath = baseFolder + baseName + "_converted." + ext
  EndIf

  SetGadgetColor(#TXT_STATUS_VC, #PB_Gadget_FrontColor, RGB(0, 0, 0))
  SetFluentState(#PROG_VC, 0)
  HideGadget(#BTN_OPEN_FOLDER_VC, #True)
  HideGadget(#BTN_PLAY_VC, #True)
  gVCCancelled = #False : gVCLastSavePath = ""

  ; Target height from Resolution combo
  Protected targetH = 0
  Select resIdx
    Case 1 : targetH = 2160
    Case 2 : targetH = 1080
    Case 3 : targetH = 720
    Case 4 : targetH = 480
    Case 5 : targetH = 360
  EndSelect

  ; Target FPS from FPS combo
  Protected targetFPS = 0
  Select fpsIdx
    Case 1 : targetFPS = 60
    Case 2 : targetFPS = 30
    Case 3 : targetFPS = 24
    Case 4 : targetFPS = 15
    Case 5 : targetFPS = 10
  EndSelect

  ; Preset string (for x264 / x265)
  Protected presetStr.s = "medium"
  Protected vp9CpuUsed = 2
  Select presetIdx
    Case 0 : presetStr = "fast"   : vp9CpuUsed = 4
    Case 1 : presetStr = "medium" : vp9CpuUsed = 2
    Case 2 : presetStr = "slow"   : vp9CpuUsed = 1
  EndSelect

  ; Start building FFmpeg args
  args = "-y -loglevel error -i " + Chr(34) + gVCInputPath + Chr(34)

  If fmtIdx = 7
    ; --- GIF (Animated with palettegen/paletteuse) ---
    Protected gifFps = targetFPS
    If gifFps = 0 : gifFps = 15 : EndIf
    Protected gifFilter.s = "fps=" + Str(gifFps)
    If targetH > 0
      gifFilter + ",scale=-2:" + Str(targetH) + ":flags=lanczos"
    EndIf
    gifFilter + ",split[s0][s1];[s0]palettegen[p];[s1][p]paletteuse"
    args + " -vf " + Chr(34) + gifFilter + Chr(34) + " -an -loop 0"
  Else
    ; --- Video stream ---
    If qualIdx = 0
      ; Copy / Remux
      args + " -c:v copy"
    Else
      ; Video filters (scale)
      If targetH > 0
        args + " -vf scale=-2:" + Str(targetH)
      EndIf
      ; FPS
      If targetFPS > 0
        args + " -r " + Str(targetFPS)
      EndIf

      ; Video codec & quality
      Protected crf = 23
      Select fmtIdx
        Case 0, 2, 5 ; MP4 / MKV / MOV (H.264)
          Select qualIdx
            Case 1 : crf = 18
            Case 2 : crf = 23
            Case 3 : crf = 28
            Case 4 : crf = 32
          EndSelect
          args + " -c:v libx264 -crf " + Str(crf) + " -preset " + presetStr + " -pix_fmt yuv420p"

        Case 1, 3 ; MP4 / MKV (H.265 / HEVC)
          Select qualIdx
            Case 1 : crf = 20
            Case 2 : crf = 26
            Case 3 : crf = 30
            Case 4 : crf = 34
          EndSelect
          args + " -c:v libx265 -crf " + Str(crf) + " -preset " + presetStr + " -pix_fmt yuv420p"
          If fmtIdx = 1 : args + " -tag:v hvc1" : EndIf

        Case 4 ; WebM (VP9)
          Select qualIdx
            Case 1 : crf = 24
            Case 2 : crf = 31
            Case 3 : crf = 36
            Case 4 : crf = 42
          EndSelect
          args + " -c:v libvpx-vp9 -crf " + Str(crf) + " -b:v 0 -deadline good -cpu-used " + Str(vp9CpuUsed)

        Case 6 ; AVI (MPEG-4)
          Protected qv = 5
          Select qualIdx
            Case 1 : qv = 3
            Case 2 : qv = 5
            Case 3 : qv = 8
            Case 4 : qv = 12
          EndSelect
          args + " -c:v mpeg4 -q:v " + Str(qv)
      EndSelect
    EndIf

    ; Faststart for MP4 / MOV
    If ext = "mp4" Or ext = "mov"
      args + " -movflags +faststart"
    EndIf

    ; --- Audio stream ---
    Select audioIdx
      Case 0 ; Auto (Recommended)
        If ext = "webm"
          args + " -c:a libopus -b:a 128k"
        ElseIf ext = "avi"
          args + " -c:a libmp3lame -b:a 192k"
        Else
          args + " -c:a aac -b:a 192k"
        EndIf
      Case 1 ; Copy Original
        args + " -c:a copy"
      Case 2 ; AAC 192k (or Opus 192k for WebM)
        If ext = "webm"
          args + " -c:a libopus -b:a 192k"
        Else
          args + " -c:a aac -b:a 192k"
        EndIf
      Case 3 ; AAC 128k (or Opus 128k for WebM)
        If ext = "webm"
          args + " -c:a libopus -b:a 128k"
        Else
          args + " -c:a aac -b:a 128k"
        EndIf
      Case 4 ; Mute / Remove Audio
        args + " -an"
    EndSelect
  EndIf

  args + " -progress pipe:1 " + Chr(34) + savePath + Chr(34)
  WriteLog("VideoConvert Args: " + args)

  ; Lock UI
  SetFluentButtonDisabled(#BTN_VC_CONVERT, #True)
  SetFluentButtonDisabled(#BTN_BROWSE_VC, #True)
  HideGadget(#BTN_CANCEL_VC, #False)
  SetGadgetText(#TXT_STATUS_VC, "Converting video... 0%")

  proc = RunProgram(gFFmpegPath, args, "", #PB_Program_Open | #PB_Program_Read | #PB_Program_Hide)
  If proc = 0
    MessageRequester("Error", "Cannot run ffmpeg!")
    SetFluentButtonDisabled(#BTN_VC_CONVERT, #False)
    SetFluentButtonDisabled(#BTN_BROWSE_VC, #False)
    HideGadget(#BTN_CANCEL_VC, #True)
    ProcedureReturn
  EndIf

  While ProgramRunning(proc)
    While AvailableProgramOutput(proc)
      line = ReadProgramString(proc)
      If Left(line, 12) = "out_time_ms="
        timeUs = ValD(Mid(line, 13)) : currentTime = timeUs / 1000000.0
        If gVCDuration > 0.0
          progressPct = Int((currentTime / gVCDuration) * 100.0)
          If progressPct > 100 : progressPct = 100 : EndIf
          If progressPct < 0 : progressPct = 0 : EndIf
          SetFluentState(#PROG_VC, progressPct)
          timeDisp = Str(Int(currentTime / 60)) + "m " + Str(Int(currentTime) % 60) + "s"
          SetGadgetText(#TXT_STATUS_VC, "Converting... " + Str(progressPct) + "%  (" + timeDisp + ")")
        Else
          SetGadgetText(#TXT_STATUS_VC, "Converting... " + Str(Int(currentTime)) + "s")
        EndIf
      EndIf
    Wend
    Repeat
      ev = WindowEvent()
      If ev = #PB_Event_Gadget And EventGadget() = #BTN_CANCEL_VC
        gVCCancelled = #True : KillFFmpeg() : KillProgram(proc)
      EndIf
      If ev = #PB_Event_CloseWindow
        KillFFmpeg() : KillProgram(proc) : CloseProgram(proc) : End
      EndIf
    Until ev = 0
    If gVCCancelled : Break : EndIf
    Delay(50)
  Wend

  While AvailableProgramOutput(proc) : ReadProgramString(proc) : Wend
  exitCode = ProgramExitCode(proc)
  CloseProgram(proc)

  If gVCCancelled
    SetGadgetColor(#TXT_STATUS_VC, #PB_Gadget_FrontColor, RGB(200, 0, 0))
    SetGadgetText(#TXT_STATUS_VC, "Operation Cancelled!") : Delay(500)
    If FileSize(savePath) >= 0 : DeleteFile(savePath) : EndIf
  ElseIf exitCode <> 0 Or FileSize(savePath) <= 0
    WriteLog("VideoConvert FAILED (exitCode=" + Str(exitCode) + ")")
    If FileSize(savePath) >= 0 : DeleteFile(savePath) : EndIf
    SetGadgetColor(#TXT_STATUS_VC, #PB_Gadget_FrontColor, RGB(200, 0, 0))
    SetGadgetText(#TXT_STATUS_VC, "Conversion failed! Try changing Quality or Audio mode (e.g. avoid Copy for incompatible formats).")
    MessageRequester(#APP_TITLE, "Video conversion failed." + #CRLF$ + "Tip: If using Copy Video or Copy Original Audio, the source codec may not be compatible with the target container. Try re-encoding instead.")
  Else
    gVCLastSavePath = savePath
    SetFluentState(#PROG_VC, 100)
    SetGadgetColor(#TXT_STATUS_VC, #PB_Gadget_FrontColor, RGB(0, 160, 0))
    Protected newSize.q = FileSize(savePath)
    SetGadgetText(#TXT_STATUS_VC, "By the Great Alzara!  (" + FormatFileSize(newSize) + ")")
    HideGadget(#BTN_OPEN_FOLDER_VC, #False)
    HideGadget(#BTN_PLAY_VC, #False)
    WriteLog("VideoConvert done. Orig: " + FormatFileSize(gVCFileSize) + " New: " + FormatFileSize(newSize))
    MessageRequester(#APP_TITLE, "Video converted!" + #CRLF$ + "Original: " + FormatFileSize(gVCFileSize) + #CRLF$ + "New size: " + FormatFileSize(newSize) + #CRLF$ + "Saved: " + savePath)
  EndIf

  SetFluentButtonDisabled(#BTN_VC_CONVERT, #False)
  SetFluentButtonDisabled(#BTN_BROWSE_VC, #False)
  HideGadget(#BTN_CANCEL_VC, #True)
EndProcedure
