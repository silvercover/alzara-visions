; ======================================================================
; Module : DownloadVideo.pb
; Purpose: Download video/audio from YouTube and 1000+ sites via yt-dlp
;          with SOCKS5/HTTP proxy support, real-time progress, and cancel
; ======================================================================

Global gDLUrl.s         = ""
Global gDLOutputDir.s   = ""
Global gDLLastFile.s    = ""
Global gDLProc.i        = 0
Global gDLProcPID.i     = 0
Global gDLThread.i      = 0
Global gDLRunning.b     = #False
Global gDLFetching.b    = #False
Global gDLCancel.b      = #False

; Shared state updated by worker thread, applied to UI by #TIMER_DL_UI
Global gDLProgress.i    = 0
Global gDLStatusText.s  = ""
Global gDLInfoText.s    = ""
Global gDLSizesText.s   = ""
Global gDLLogQueue.s    = ""
Global gDLMutex.i       = CreateMutex()
Global gDLStateFlag.i   = 0 ; 0=idle, 1=fetching, 2=downloading, 3=done, 4=error, 5=cancelled, 6=info_done

Procedure DLAppendLog(line.s)
  If Trim(line) = "" : ProcedureReturn : EndIf
  LockMutex(gDLMutex)
  gDLLogQueue + line + #CRLF$
  UnlockMutex(gDLMutex)
EndProcedure

Procedure DLSetStatus(text.s, progress = -1)
  LockMutex(gDLMutex)
  gDLStatusText = text
  If progress >= 0 : gDLProgress = progress : EndIf
  UnlockMutex(gDLMutex)
EndProcedure

Procedure.s GetProxyUrl()
  If Not gProxyEnabled : ProcedureReturn "" : EndIf
  Protected host.s = Trim(gProxyHost)
  Protected port.s = Trim(gProxyPort)
  If host = "" Or port = "" : ProcedureReturn "" : EndIf
  Protected scheme.s = "socks5"
  If gProxyType = 1 : scheme = "http" : EndIf
  ProcedureReturn scheme + "://" + host + ":" + port
EndProcedure

Procedure SyncProxyFromUI()
  If IsGadget(#CHK_DL_PROXY)
    gProxyEnabled = Bool(GetFluentState(#CHK_DL_PROXY) = #PB_Checkbox_Checked)
  EndIf
  If IsGadget(#COMBO_DL_PROXY_TYPE)
    gProxyType = GetGadgetState(#COMBO_DL_PROXY_TYPE)
    If gProxyType < 0 : gProxyType = 0 : EndIf
  EndIf
  If IsGadget(#STR_DL_PROXY_HOST)
    gProxyHost = Trim(GetGadgetText(#STR_DL_PROXY_HOST))
  EndIf
  If IsGadget(#STR_DL_PROXY_PORT)
    gProxyPort = Trim(GetGadgetText(#STR_DL_PROXY_PORT))
  EndIf
  SaveAppSettings()
EndProcedure

Procedure UpdateDLProxyControlsState()
  Protected en = Bool(GetFluentState(#CHK_DL_PROXY) = #PB_Checkbox_Checked)
  If IsGadget(#COMBO_DL_PROXY_TYPE) : DisableGadget(#COMBO_DL_PROXY_TYPE, Bool(Not en)) : EndIf
  If IsGadget(#STR_DL_PROXY_HOST)   : DisableGadget(#STR_DL_PROXY_HOST, Bool(Not en))   : EndIf
  If IsGadget(#STR_DL_PROXY_PORT)   : DisableGadget(#STR_DL_PROXY_PORT, Bool(Not en))   : EndIf
EndProcedure

Procedure UpdateDLFormatComboState()
  If Not IsGadget(#COMBO_DL_QUALITY) Or Not IsGadget(#COMBO_DL_FORMAT) : ProcedureReturn : EndIf
  Protected q = GetGadgetState(#COMBO_DL_QUALITY)
  If q = 7 Or q = 8 ; Audio only (MP3 / M4A)
    DisableGadget(#COMBO_DL_FORMAT, #True)
  Else
    DisableGadget(#COMBO_DL_FORMAT, #False)
  EndIf
EndProcedure

Procedure.s GetDLDefaultFolder()
  Protected dir.s = GetTabLastDir("download_video")
  If dir <> "" And FileSize(dir) = -2
    ProcedureReturn dir
  EndIf
  dir = GetUserDirectory(#PB_Directory_Downloads)
  If dir <> "" And FileSize(dir) = -2
    ProcedureReturn dir
  EndIf
  ProcedureReturn gAppDir
EndProcedure

Procedure.s GetYtDlpVersion()
  If FileSize(gYtDlpPath) <= 0 : ProcedureReturn "Not found" : EndIf
  Protected proc = RunProgram(gYtDlpPath, "--version", gAppDir, #PB_Program_Open | #PB_Program_Read | #PB_Program_Hide)
  Protected ver.s = "Unknown"
  If proc
    Protected line.s = ""
    While ProgramRunning(proc)
      While AvailableProgramOutput(proc)
        line + ReadProgramString(proc)
      Wend
      Delay(10)
    Wend
    While AvailableProgramOutput(proc)
      line + ReadProgramString(proc)
    Wend
    CloseProgram(proc)
    line = Trim(ReplaceString(ReplaceString(line, Chr(13), ""), Chr(10), ""))
    If line <> "" : ver = line : EndIf
  EndIf
  ProcedureReturn ver
EndProcedure

Procedure KillDLProcessTree()
  If gDLProcPID > 0
    RunProgram("taskkill", "/f /t /pid " + Str(gDLProcPID), "", #PB_Program_Open | #PB_Program_Hide | #PB_Program_Wait)
    gDLProcPID = 0
  ElseIf gDLProc And IsProgram(gDLProc)
    KillProgram(gDLProc)
  EndIf
EndProcedure

Procedure.s ParseDLOutputPath(line.s)
  Protected p, q, res.s = ""
  ; [Merger] Merging formats into "C:\...\video.mp4"
  p = FindString(line, "[Merger] Merging formats into ")
  If p > 0
    q = FindString(line, Chr(34), p + 30)
    If q > 0
      Protected q2 = FindString(line, Chr(34), q + 1)
      If q2 > q : res = Mid(line, q + 1, q2 - q - 1) : EndIf
    EndIf
    ProcedureReturn res
  EndIf
  ; [ExtractAudio] Destination: C:\...\audio.mp3
  p = FindString(line, "[ExtractAudio] Destination: ")
  If p > 0
    ProcedureReturn Trim(Mid(line, p + 28))
  EndIf
  ; [download] Destination: C:\...\file.mp4
  p = FindString(line, "[download] Destination: ")
  If p > 0
    ProcedureReturn Trim(Mid(line, p + 24))
  EndIf
  ; [download] C:\...\file.mp4 has already been downloaded
  p = FindString(line, " has already been downloaded")
  If p > 0 And Left(line, 11) = "[download] "
    ProcedureReturn Trim(Mid(line, 12, p - 12))
  EndIf
  ProcedureReturn ""
EndProcedure

Procedure DLParseProgressLine(line.s)
  ; Example: [download]  45.2% of ~ 120.45MiB at  3.21MiB/s ETA 00:21
  If Left(line, 10) = "[download]"
    Protected pctPos = FindString(line, "%")
    If pctPos > 11
      Protected rawPct.s = Trim(Mid(line, 11, pctPos - 11))
      Protected pctF.f = ValF(rawPct)
      If pctF >= 0.0 And pctF <= 100.0
        Protected pctI = Int(pctF)
        Protected status.s = "Downloading... " + StrF(pctF, 1) + "%"
        Protected extra.s = Trim(Mid(line, pctPos + 1))
        If extra <> "" : status + "  (" + extra + ")" : EndIf
        DLSetStatus(status, pctI)
        ProcedureReturn #True
      EndIf
    EndIf
    If FindString(line, "has already been downloaded")
      DLSetStatus("File already downloaded.", 100)
      ProcedureReturn #True
    EndIf
  ElseIf Left(line, 8) = "[Merger]"
    DLSetStatus("Merging video and audio streams...", 99)
    DLAppendLog(line)
    ProcedureReturn #True
  ElseIf Left(line, 14) = "[ExtractAudio]"
    DLSetStatus("Extracting / converting audio...", 99)
    DLAppendLog(line)
    ProcedureReturn #True
  ElseIf Left(line, 12) = "[VideoRemuxer]" Or Left(line, 12) = "[VideoConvertor]"
    DLSetStatus("Finalizing container format...", 99)
    DLAppendLog(line)
    ProcedureReturn #True
  EndIf
  ProcedureReturn #False
EndProcedure

Procedure DLUpdateButtonsUI()
  Protected busy = Bool(gDLRunning Or gDLFetching)
  SetFluentButtonDisabled(#BTN_DL_FETCH, busy)
  SetFluentButtonDisabled(#BTN_DL_START, busy)
  If busy
    HideGadget(#BTN_CANCEL_DL, #False)
    HideGadget(#BTN_PLAY_DL, #True)
    HideGadget(#BTN_OPEN_FOLDER_DL, #True)
  Else
    HideGadget(#BTN_CANCEL_DL, #True)
    If gDLLastFile <> "" And FileSize(gDLLastFile) > 0
      HideGadget(#BTN_PLAY_DL, #False)
      HideGadget(#BTN_OPEN_FOLDER_DL, #False)
    ElseIf gDLOutputDir <> "" And FileSize(gDLOutputDir) = -2
      HideGadget(#BTN_PLAY_DL, #True)
      HideGadget(#BTN_OPEN_FOLDER_DL, #False)
    EndIf
  EndIf
EndProcedure

Procedure.q DLGetFormatBytes(fmtVal.i, duration.d, isAudioOnly = #False)
  Protected bytes.q = 0, m.i
  m = GetJSONMember(fmtVal, "filesize")
  If m And JSONType(m) = #PB_JSON_Number : bytes = GetJSONQuad(m) : EndIf
  If bytes <= 0
    m = GetJSONMember(fmtVal, "filesize_approx")
    If m And JSONType(m) = #PB_JSON_Number : bytes = GetJSONQuad(m) : EndIf
  EndIf
  If bytes <= 0 And duration > 0.0
    Protected br.d = 0.0
    If isAudioOnly
      m = GetJSONMember(fmtVal, "abr")
      If m And JSONType(m) = #PB_JSON_Number : br = GetJSONDouble(m) : EndIf
    Else
      m = GetJSONMember(fmtVal, "vbr")
      If m And JSONType(m) = #PB_JSON_Number : br = GetJSONDouble(m) : EndIf
    EndIf
    If br <= 0.0
      m = GetJSONMember(fmtVal, "tbr")
      If m And JSONType(m) = #PB_JSON_Number : br = GetJSONDouble(m) : EndIf
    EndIf
    If br > 0.0
      bytes = IntQ(br * 1000.0 / 8.0 * duration)
    EndIf
  EndIf
  ProcedureReturn bytes
EndProcedure

Procedure.s DLFormatShortSize(bytes.q)
  If bytes >= 1073741824
    ProcedureReturn "~" + StrD(bytes / 1073741824.0, 2) + " GB"
  ElseIf bytes >= 1048576
    ProcedureReturn "~" + StrD(bytes / 1048576.0, 1) + " MB"
  ElseIf bytes >= 1024
    ProcedureReturn "~" + StrD(bytes / 1024.0, 0) + " KB"
  EndIf
  ProcedureReturn ""
EndProcedure

Procedure DLFetchWorker(*dummy)
  Protected url.s, args.s, proxyUrl.s, line.s, jsonText.s = "", errLine.s = ""
  LockMutex(gDLMutex)
  url = gDLUrl
  UnlockMutex(gDLMutex)
  
  proxyUrl = GetProxyUrl()
  args = "--no-playlist --no-warnings --encoding utf-8 -J"
  If proxyUrl <> ""
    args + " --proxy " + Chr(34) + proxyUrl + Chr(34)
  EndIf
  args + " " + Chr(34) + url + Chr(34)
  
  WriteLog("[DL Fetch] " + gYtDlpPath + " " + args)
  DLSetStatus("Fetching media info & estimated sizes...", 0)
  
  Protected proc = RunProgram(gYtDlpPath, args, gAppDir, #PB_Program_Open | #PB_Program_Read | #PB_Program_Error | #PB_Program_Hide | #PB_Program_UTF8)
  If proc
    gDLProc = proc
    gDLProcPID = ProgramID(proc)
    While ProgramRunning(proc)
      If gDLCancel
        KillDLProcessTree()
        Break
      EndIf
      While AvailableProgramOutput(proc)
        line = ReadProgramString(proc, #PB_UTF8)
        jsonText + line
      Wend
      errLine = ReadProgramError(proc, #PB_UTF8)
      If Trim(errLine) <> "" : DLAppendLog(errLine) : EndIf
      Delay(25)
    Wend
    While AvailableProgramOutput(proc)
      line = ReadProgramString(proc, #PB_UTF8)
      jsonText + line
    Wend
    errLine = ReadProgramError(proc, #PB_UTF8)
    If Trim(errLine) <> "" : DLAppendLog(errLine) : EndIf
    Protected exitCode = ProgramExitCode(proc)
    CloseProgram(proc)
    gDLProc = 0
    gDLProcPID = 0
    
    If gDLCancel
      LockMutex(gDLMutex)
      gDLStateFlag = 5
      gDLStatusText = "Cancelled."
      UnlockMutex(gDLMutex)
    ElseIf exitCode = 0 And Trim(jsonText) <> ""
      Protected infoLine.s = "", sizesLine.s = ""
      Protected jId = ParseJSON(#PB_Any, jsonText)
      If jId
        Protected root = JSONValue(jId)
        Protected m.i, title.s = "-", durStr.s = "-", uploader.s = "-", site.s = "-", dur.d = 0.0
        m = GetJSONMember(root, "title")           : If m And JSONType(m) = #PB_JSON_String : title = GetJSONString(m) : EndIf
        m = GetJSONMember(root, "duration_string") : If m And JSONType(m) = #PB_JSON_String : durStr = GetJSONString(m) : EndIf
        m = GetJSONMember(root, "duration")        : If m And JSONType(m) = #PB_JSON_Number : dur = GetJSONDouble(m) : EndIf
        m = GetJSONMember(root, "uploader")        : If m And JSONType(m) = #PB_JSON_String : uploader = GetJSONString(m) : EndIf
        m = GetJSONMember(root, "extractor_key")   : If m And JSONType(m) = #PB_JSON_String : site = GetJSONString(m) : EndIf
        infoLine = title + " | " + durStr + " | " + uploader + " | " + site
        
        ; Compute best audio size & best video size per standard resolution
        Protected fmts = GetJSONMember(root, "formats")
        Protected bestAudio.q = 0, bestAudioBr.d = 0.0
        Protected Dim tierH.i(5)
        Protected Dim tierBytes.q(5)
        Protected Dim tierHasAudio.i(5)
        tierH(0) = 2160 : tierH(1) = 1440 : tierH(2) = 1080 : tierH(3) = 720 : tierH(4) = 480 : tierH(5) = 360
        Protected maxSeenH = 0, maxSeenBytes.q = 0, maxSeenHasAudio = 0
        
        If fmts And JSONType(fmts) = #PB_JSON_Array
          Protected cnt = JSONArraySize(fmts), idx, t
          For idx = 0 To cnt - 1
            Protected fVal = GetJSONElement(fmts, idx)
            If JSONType(fVal) <> #PB_JSON_Object : Continue : EndIf
            Protected vc.s = "none", ac.s = "none", hVal = 0, abr.d = 0.0
            m = GetJSONMember(fVal, "vcodec") : If m And JSONType(m) = #PB_JSON_String : vc = GetJSONString(m) : EndIf
            m = GetJSONMember(fVal, "acodec") : If m And JSONType(m) = #PB_JSON_String : ac = GetJSONString(m) : EndIf
            m = GetJSONMember(fVal, "height") : If m And JSONType(m) = #PB_JSON_Number : hVal = GetJSONInteger(m) : EndIf
            m = GetJSONMember(fVal, "abr")    : If m And JSONType(m) = #PB_JSON_Number : abr = GetJSONDouble(m) : EndIf
            
            If vc = "none" And ac <> "none"
              Protected aBytes.q = DLGetFormatBytes(fVal, dur, #True)
              If aBytes > 0 And (abr >= bestAudioBr Or bestAudio = 0)
                bestAudio = aBytes
                bestAudioBr = abr
              EndIf
            ElseIf vc <> "none" And hVal > 0
              Protected vBytes.q = DLGetFormatBytes(fVal, dur, #False)
              If vBytes > 0
                Protected hasA = Bool(ac <> "none")
                If hVal > maxSeenH Or (hVal = maxSeenH And vBytes > maxSeenBytes)
                  maxSeenH = hVal
                  maxSeenBytes = vBytes
                  maxSeenHasAudio = hasA
                EndIf
                For t = 0 To 5
                  If hVal = tierH(t) And vBytes > tierBytes(t)
                    tierBytes(t) = vBytes
                    tierHasAudio(t) = hasA
                  EndIf
                Next
              EndIf
            EndIf
          Next
        EndIf
        FreeJSON(jId)
        
        Protected parts.s = ""
        If maxSeenBytes > 0
          Protected totBest.q = maxSeenBytes
          If Not maxSeenHasAudio : totBest + bestAudio : EndIf
          parts = "Best " + DLFormatShortSize(totBest)
        EndIf
        For t = 0 To 5
          If tierBytes(t) > 0
            Protected totT.q = tierBytes(t)
            If Not tierHasAudio(t) : totT + bestAudio : EndIf
            If parts <> "" : parts + "  |  " : EndIf
            parts + Str(tierH(t)) + "p " + DLFormatShortSize(totT)
          EndIf
        Next
        If bestAudio > 0
          If parts <> "" : parts + "  |  " : EndIf
          parts + "Audio " + DLFormatShortSize(bestAudio)
        EndIf
        If parts <> ""
          sizesLine = "Est. Size:  " + parts
        Else
          sizesLine = "Est. Size:  Not reported by site."
        EndIf
      Else
        infoLine = "Info fetched, but response could not be parsed."
        sizesLine = "Est. Size:  -"
      EndIf
      
      LockMutex(gDLMutex)
      gDLInfoText = infoLine
      gDLSizesText = sizesLine
      gDLStatusText = "Ready. Choose quality/format and click Download."
      gDLStateFlag = 6
      UnlockMutex(gDLMutex)
      DLAppendLog("Info: " + infoLine)
      DLAppendLog(sizesLine)
    Else
      LockMutex(gDLMutex)
      gDLInfoText = "Could not fetch info. Check URL or proxy settings."
      gDLSizesText = "Est. Size:  -"
      gDLStatusText = "Fetch failed. Check log or proxy (e.g. SOCKS5 127.0.0.1:10808)."
      gDLStateFlag = 4
      UnlockMutex(gDLMutex)
    EndIf
  Else
    LockMutex(gDLMutex)
    gDLStatusText = "Failed to launch yt-dlp.exe."
    gDLStateFlag = 4
    UnlockMutex(gDLMutex)
  EndIf
  
  gDLFetching = #False
EndProcedure

Structure DLJobParams
  url.s
  outDir.s
  qualityIdx.i
  formatIdx.i
  wantSubs.i
  allowPlaylist.i
  proxyUrl.s
EndStructure

Global gDLJob.DLJobParams

Procedure DLDownloadWorker(*dummy)
  Protected args.s, line.s, errLine.s, foundFile.s = ""
  Protected ext.s = "mp4"
  Select gDLJob\formatIdx
    Case 1 : ext = "mkv"
    Case 2 : ext = "webm"
    Default : ext = "mp4"
  EndSelect
  
  args = "--newline --progress --no-color --encoding utf-8"
  If FileSize(gFFmpegPath) > 0
    args + " --ffmpeg-location " + Chr(34) + gFFmpegPath + Chr(34)
  EndIf
  If gDLJob\proxyUrl <> ""
    args + " --proxy " + Chr(34) + gDLJob\proxyUrl + Chr(34)
  EndIf
  If gDLJob\allowPlaylist
    args + " --yes-playlist"
  Else
    args + " --no-playlist"
  EndIf
  
  Select gDLJob\qualityIdx
    Case 0 ; Best
      args + " -f " + Chr(34) + "bv*+ba/b" + Chr(34) + " --merge-output-format " + ext
    Case 1 ; 2160p
      args + " -f " + Chr(34) + "bv*[height<=2160]+ba/b[height<=2160]/b" + Chr(34) + " --merge-output-format " + ext
    Case 2 ; 1440p
      args + " -f " + Chr(34) + "bv*[height<=1440]+ba/b[height<=1440]/b" + Chr(34) + " --merge-output-format " + ext
    Case 3 ; 1080p
      args + " -f " + Chr(34) + "bv*[height<=1080]+ba/b[height<=1080]/b" + Chr(34) + " --merge-output-format " + ext
    Case 4 ; 720p
      args + " -f " + Chr(34) + "bv*[height<=720]+ba/b[height<=720]/b" + Chr(34) + " --merge-output-format " + ext
    Case 5 ; 480p
      args + " -f " + Chr(34) + "bv*[height<=480]+ba/b[height<=480]/b" + Chr(34) + " --merge-output-format " + ext
    Case 6 ; 360p
      args + " -f " + Chr(34) + "bv*[height<=360]+ba/b[height<=360]/b" + Chr(34) + " --merge-output-format " + ext
    Case 7 ; Audio MP3
      args + " -x --audio-format mp3 --audio-quality 0"
    Case 8 ; Audio M4A
      args + " -x --audio-format m4a --audio-quality 0"
  EndSelect
  
  If gDLJob\wantSubs
    args + " --write-subs --write-auto-subs --sub-langs " + Chr(34) + "fa,en" + Chr(34) + " --convert-subs srt"
  EndIf
  
  Protected outTpl.s = gDLJob\outDir
  If Right(outTpl, 1) <> "\" And Right(outTpl, 1) <> "/" : outTpl + "\" : EndIf
  outTpl + "%(title).180B.%(ext)s"
  args + " -o " + Chr(34) + outTpl + Chr(34)
  args + " " + Chr(34) + gDLJob\url + Chr(34)
  
  WriteLog("[DL Start] " + gYtDlpPath + " " + args)
  DLAppendLog("Starting download...")
  If gDLJob\proxyUrl <> "" : DLAppendLog("Using proxy: " + gDLJob\proxyUrl) : EndIf
  DLSetStatus("Starting yt-dlp...", 0)
  
  Protected proc = RunProgram(gYtDlpPath, args, gDLJob\outDir, #PB_Program_Open | #PB_Program_Read | #PB_Program_Error | #PB_Program_Hide | #PB_Program_UTF8)
  If proc
    gDLProc = proc
    gDLProcPID = ProgramID(proc)
    While ProgramRunning(proc)
      If gDLCancel
        KillDLProcessTree()
        Break
      EndIf
      While AvailableProgramOutput(proc)
        line = ReadProgramString(proc, #PB_UTF8)
        If Trim(line) <> ""
          Protected parsed.s = ParseDLOutputPath(line)
          If parsed <> "" : foundFile = parsed : EndIf
          If Not DLParseProgressLine(line)
            DLAppendLog(line)
          EndIf
        EndIf
      Wend
      errLine = ReadProgramError(proc, #PB_UTF8)
      If Trim(errLine) <> "" : DLAppendLog("ERR: " + errLine) : EndIf
      Delay(25)
    Wend
    While AvailableProgramOutput(proc)
      line = ReadProgramString(proc, #PB_UTF8)
      If Trim(line) <> ""
        Protected parsed2.s = ParseDLOutputPath(line)
        If parsed2 <> "" : foundFile = parsed2 : EndIf
        If Not DLParseProgressLine(line)
          DLAppendLog(line)
        EndIf
      EndIf
    Wend
    errLine = ReadProgramError(proc, #PB_UTF8)
    If Trim(errLine) <> "" : DLAppendLog("ERR: " + errLine) : EndIf
    
    Protected exitCode = ProgramExitCode(proc)
    CloseProgram(proc)
    gDLProc = 0
    gDLProcPID = 0
    
    If gDLCancel
      LockMutex(gDLMutex)
      gDLStatusText = "Download cancelled."
      gDLStateFlag = 5
      UnlockMutex(gDLMutex)
      DLAppendLog("Cancelled by user.")
    ElseIf exitCode = 0
      LockMutex(gDLMutex)
      If foundFile <> "" : gDLLastFile = foundFile : EndIf
      gDLProgress = 100
      gDLStatusText = "Download complete!"
      gDLStateFlag = 3
      UnlockMutex(gDLMutex)
      DLAppendLog("Done!")
      If foundFile <> "" : DLAppendLog("Saved: " + foundFile) : EndIf
    Else
      LockMutex(gDLMutex)
      gDLStatusText = "Download failed (code " + Str(exitCode) + "). Check log / proxy."
      gDLStateFlag = 4
      UnlockMutex(gDLMutex)
      WriteLog("[DL Error] exit code " + Str(exitCode))
    EndIf
  Else
    LockMutex(gDLMutex)
    gDLStatusText = "Failed to launch yt-dlp.exe."
    gDLStateFlag = 4
    UnlockMutex(gDLMutex)
  EndIf
  
  gDLRunning = #False
EndProcedure

Procedure StartDLFetchInfo()
  If gDLRunning Or gDLFetching : ProcedureReturn : EndIf
  If FileSize(gYtDlpPath) <= 0
    MessageRequester("Missing yt-dlp", "yt-dlp.exe was not found next to Alzara Vision.")
    ProcedureReturn
  EndIf
  Protected url.s = Trim(GetGadgetText(#STR_DL_URL))
  If url = ""
    SetGadgetText(#TXT_STATUS_DL, "Please paste a video or audio URL first.")
    ProcedureReturn
  EndIf
  SyncProxyFromUI()
  gDLUrl = url
  gDLCancel = #False
  gDLFetching = #True
  gDLStateFlag = 1
  SetGadgetText(#EDIT_DL_LOG, "")
  SetFluentInfoText(#TXT_DL_INFO, "Fetching info from URL...")
  SetFluentInfoText(#TXT_DL_SIZES, "Est. Size:  Calculating...")
  SetFluentState(#PROG_DL, 0)
  DLUpdateButtonsUI()
  AddWindowTimer(#WIN_MAIN, #TIMER_DL_UI, 100)
  gDLThread = CreateThread(@DLFetchWorker(), 0)
EndProcedure

Procedure StartDownloadVideo()
  If gDLRunning Or gDLFetching : ProcedureReturn : EndIf
  If FileSize(gYtDlpPath) <= 0
    MessageRequester("Missing yt-dlp", "yt-dlp.exe was not found next to Alzara Vision.")
    ProcedureReturn
  EndIf
  Protected url.s = Trim(GetGadgetText(#STR_DL_URL))
  If url = ""
    SetGadgetText(#TXT_STATUS_DL, "Please paste a video or audio URL first.")
    ProcedureReturn
  EndIf
  
  SyncProxyFromUI()
  Protected outDir.s = GetDLDefaultFolder()
  If GetFluentState(#CHK_CUSTOM_SAVE_DL) = #PB_Checkbox_Checked
    Protected chosen.s = PathRequester("Select Download Folder", outDir)
    If chosen = "" : ProcedureReturn : EndIf
    outDir = chosen
    SaveTabLastDir("download_video", outDir)
  EndIf
  
  gDLOutputDir = outDir
  gDLLastFile = ""
  gDLCancel = #False
  gDLRunning = #True
  gDLStateFlag = 2
  
  gDLJob\url = url
  gDLJob\outDir = outDir
  gDLJob\qualityIdx = GetGadgetState(#COMBO_DL_QUALITY)
  gDLJob\formatIdx = GetGadgetState(#COMBO_DL_FORMAT)
  gDLJob\wantSubs = Bool(GetFluentState(#CHK_DL_SUBS) = #PB_Checkbox_Checked)
  gDLJob\allowPlaylist = Bool(GetFluentState(#CHK_DL_PLAYLIST) = #PB_Checkbox_Checked)
  gDLJob\proxyUrl = GetProxyUrl()
  
  SetGadgetText(#EDIT_DL_LOG, "")
  SetFluentState(#PROG_DL, 0)
  SetGadgetText(#TXT_STATUS_DL, "Preparing download...")
  DLUpdateButtonsUI()
  AddWindowTimer(#WIN_MAIN, #TIMER_DL_UI, 100)
  gDLThread = CreateThread(@DLDownloadWorker(), 0)
EndProcedure

Procedure CancelDownloadVideo()
  If Not gDLRunning And Not gDLFetching : ProcedureReturn : EndIf
  gDLCancel = #True
  KillDLProcessTree()
  SetGadgetText(#TXT_STATUS_DL, "Cancelling...")
EndProcedure

Procedure HandleDLTimer()
  Protected logChunk.s = "", status.s = "", info.s = "", sizes.s = "", prog.i = 0, flag.i = 0
  LockMutex(gDLMutex)
  logChunk = gDLLogQueue : gDLLogQueue = ""
  status = gDLStatusText
  info = gDLInfoText
  sizes = gDLSizesText
  prog = gDLProgress
  flag = gDLStateFlag
  If flag >= 3 : gDLStateFlag = 0 : EndIf
  UnlockMutex(gDLMutex)
  
  If logChunk <> "" And IsGadget(#EDIT_DL_LOG)
    AddGadgetItem(#EDIT_DL_LOG, -1, Left(logChunk, Len(logChunk) - 2))
  EndIf
  If status <> "" And IsGadget(#TXT_STATUS_DL)
    SetGadgetText(#TXT_STATUS_DL, status)
  EndIf
  If IsGadget(#PROG_DL)
    SetFluentState(#PROG_DL, prog)
  EndIf
  If flag = 6
    If info <> "" And IsGadget(#TXT_DL_INFO) : SetFluentInfoText(#TXT_DL_INFO, info) : EndIf
    If sizes <> "" And IsGadget(#TXT_DL_SIZES) : SetFluentInfoText(#TXT_DL_SIZES, sizes) : EndIf
  EndIf
  If flag >= 3
    RemoveWindowTimer(#WIN_MAIN, #TIMER_DL_UI)
    DLUpdateButtonsUI()
  EndIf
EndProcedure

Procedure CleanupDownloadVideo()
  If gDLRunning Or gDLFetching
    gDLCancel = #True
    KillDLProcessTree()
  EndIf
EndProcedure
