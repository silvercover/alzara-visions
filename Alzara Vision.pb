; ======================================================================
; Project : Alzara Vision
; Version : 2.0.0
; Author  : Hamed Takmil (aka silvercover)
; Language: PureBasic 5.x / 6.x (Windows)
; Backend : ffmpeg.exe (place next to this executable)
; ======================================================================

EnableExplicit
UsePNGImageDecoder()
UseJPEGImageDecoder()
UseZipPacker()

#WIN_MAIN = 0
#APP_VERSION = "2.0.0"
#APP_NAME    = "Alzara Vision"
#APP_TITLE   = #APP_NAME + " " + #APP_VERSION
#APP_AUTHOR  = "Hamed Takmil (aka silvercover)"


Enumeration Gadgets
  #CANVAS_HEADER
  #CANVAS_SIDEBAR
  #CANVAS_WELCOME
  #COMBO_MV_MODE
  #STR_FOLDER
  #TXT_MV_SUMMARY
  #BTN_BROWSE
  #LIST_VIDEOS
  #BTN_MOVE_UP
  #BTN_MOVE_DOWN
  #CHK_CUSTOM_SAVE
  #BTN_MERGE
  #BTN_CANCEL_MERGE
  #BTN_OPEN_FOLDER_MERGE
  #PROG_MERGE
  #TXT_STATUS_MERGE
  #STR_INPUT_FILE
  #BTN_BROWSE_FILE
  #TXT_FILE_INFO
  #FRAME_SIZE
  #CHK_REDUCE_SIZE
  #TXT_SIZE_LABEL
  #TRACK_SIZE
  #TXT_SIZE_VAL
  #FRAME_DIM
  #CHK_REDUCE_DIM
  #TXT_DIM_LABEL
  #TRACK_DIM
  #TXT_DIM_ORIG
  #TXT_DIM_NEW
  #CHK_CUSTOM_SAVE_R
  #BTN_REDUCE
  #BTN_CANCEL_REDUCE
  #BTN_OPEN_FOLDER_REDUCE
  #BTN_PLAY_VIDEO
  #PROG_REDUCE
  #TXT_STATUS_REDUCE
  #STR_AUDIO_INPUT
  #BTN_BROWSE_AUDIO
  #TXT_AUDIO_INFO
  #COMBO_FORMAT
  #TXT_FORMAT_LABEL
  #CHK_CUSTOM_SAVE_A
  #BTN_EXTRACT
  #BTN_CANCEL_EXTRACT
  #BTN_OPEN_FOLDER_AUDIO
  #BTN_PLAY_AUDIO
  #PROG_AUDIO
  #TXT_STATUS_AUDIO
  #CHK_REMOVE_AUDIO
  #CHK_NOISE_REDUCE
  ; --- Image Convert Tab ---
  #COMBO_IMG_MODE
  #STR_IMG_INPUT
  #BTN_BROWSE_IMG
  #TXT_IMG_INFO
  #LIST_IMG_FILES
  #COMBO_IMG_FORMAT
  #TXT_IMG_FORMAT_LABEL
  #TXT_IMG_QUALITY_LABEL
  #TRACK_IMG_QUALITY
  #TXT_IMG_QUALITY_VAL
  #CHK_CUSTOM_SAVE_IMG
  #BTN_IMG_CONVERT
  #BTN_CANCEL_IMG
  #BTN_OPEN_FOLDER_IMG
  #PROG_IMG
  #TXT_STATUS_IMG  
  ; --- Image Size Tab ---
  #COMBO_IMGSZ_MODE
  #STR_IMGSZ_INPUT
  #BTN_BROWSE_IMGSZ
  #TXT_IMGSZ_INFO
  #LIST_IMGSZ_FILES
  #FRAME_IMGSZ_SLIDER
  #CHK_IMGSZ_SLIDER
  #TXT_IMGSZ_SCALE_LABEL
  #TRACK_IMGSZ_SCALE
  #TXT_IMGSZ_ORIG
  #TXT_IMGSZ_NEW
  #FRAME_IMGSZ_MANUAL
  #TXT_IMGSZ_W_LABEL
  #STR_IMGSZ_W
  #TXT_IMGSZ_X
  #STR_IMGSZ_H
  #CHK_IMGSZ_ASPECT
  #TXT_IMGSZ_ALGO_LABEL
  #COMBO_IMGSZ_ALGO
  #TXT_IMGSZ_QUALITY_LABEL
  #TRACK_IMGSZ_QUALITY
  #TXT_IMGSZ_QUALITY_VAL
  #CHK_CUSTOM_SAVE_IMGSZ
  #BTN_IMGSZ_RESIZE
  #BTN_CANCEL_IMGSZ
  #BTN_OPEN_FOLDER_IMGSZ
  #PROG_IMGSZ
  #TXT_STATUS_IMGSZ  
  #BTN_REMOVE_ITEM
  #BTN_RELOAD_LIST  
  #BTN_SORT_AZ
  #CANVAS_MV_TIMELINE
  #BTN_MV_VIEW
  #CHK_MV_MUTE
  #BTN_MV_ADD_AUDIO
  #BTN_MV_CLEAR_AUDIO
  #TXT_MV_AUDIO_NAME
  #TXT_MV_FADEIN_LBL
  #STR_MV_FADEIN
  #TXT_MV_FADEOUT_LBL
  #STR_MV_FADEOUT
  #TXT_MV_FADE_UNIT
  ; --- Audio Convert Tab ---
  #STR_AC_INPUT
  #BTN_BROWSE_AC
  #TXT_AC_INFO
  #COMBO_AC_FORMAT
  #COMBO_AC_BITRATE
  #COMBO_AC_SAMPLERATE
  #COMBO_AC_CHANNELS
  #STR_AC_META_TITLE
  #STR_AC_META_ARTIST
  #STR_AC_META_ALBUM
  #STR_AC_META_YEAR
  #CHK_CUSTOM_SAVE_AC
  #BTN_AC_CONVERT
  #BTN_CANCEL_AC
  #BTN_OPEN_FOLDER_AC
  #PROG_AC
  #TXT_STATUS_AC
  #STR_AC_META_GENRE
  #STR_AC_META_DESC
  #TRACK_AC_VOLUME
  #TXT_AC_VOLUME_VAL
  #COMBO_AC_NORM
  ; --- Merge Audio Tab ---
  #COMBO_MA_MODE
  #STR_MA_FOLDER
  #TXT_MA_SUMMARY
  #BTN_MA_BROWSE
  #LIST_MA_FILES
  #CANVAS_MA_TIMELINE
  #BTN_MA_VIEW
  #BTN_MA_MOVE_UP
  #BTN_MA_MOVE_DOWN
  #BTN_MA_ADD_SILENCE
  #BTN_MA_REMOVE_ITEM
  #BTN_MA_RELOAD_LIST
  #BTN_MA_SORT_AZ
  #COMBO_MA_FORMAT
  #COMBO_MA_BITRATE
  #TXT_MA_FADEIN_LBL
  #STR_MA_FADEIN
  #TXT_MA_FADEOUT_LBL
  #STR_MA_FADEOUT
  #TXT_MA_FADE_UNIT
  #CHK_CUSTOM_SAVE_MA
  #BTN_MA_MERGE
  #BTN_CANCEL_MA
  #BTN_OPEN_FOLDER_MA
  #PROG_MA
  #TXT_STATUS_MA
  ; --- Image Metadata Remover Tab ---
  #COMBO_IMGMETA_MODE
  #STR_IMGMETA_INPUT
  #BTN_BROWSE_IMGMETA
  #TXT_IMGMETA_INFO
  #LIST_IMGMETA_FILES
  #LIST_IMGMETA_PREVIEW
  #CHK_IMGMETA_KEEP_ICC
  #CHK_IMGMETA_KEEP_ORIENT
  #CHK_IMGMETA_OVERWRITE
  #CHK_CUSTOM_SAVE_IMGMETA
  #BTN_IMGMETA_REMOVE
  #BTN_CANCEL_IMGMETA
  #BTN_OPEN_FOLDER_IMGMETA
  #PROG_IMGMETA
  #TXT_STATUS_IMGMETA
  ; --- Video Convert Tab ---
  #STR_VC_INPUT
  #BTN_BROWSE_VC
  #TXT_VC_INFO
  #COMBO_VC_FORMAT
  #COMBO_VC_QUALITY
  #COMBO_VC_RES
  #COMBO_VC_FPS
  #COMBO_VC_PRESET
  #COMBO_VC_AUDIO
  #TXT_VC_HINT
  #CHK_CUSTOM_SAVE_VC
  #BTN_VC_CONVERT
  #BTN_CANCEL_VC
  #BTN_PLAY_VC
  #BTN_OPEN_FOLDER_VC
  #PROG_VC
  #TXT_STATUS_VC
  ; --- Cut Video Tab ---
  #STR_CUT_INPUT
  #BTN_BROWSE_CUT
  #TXT_CUT_INFO
  #CANVAS_CUT_PREVIEW
  #TXT_CUT_TIME
  #BTN_CUT_STEP_M5
  #BTN_CUT_STEP_M1
  #BTN_CUT_PLAY_PAUSE
  #BTN_CUT_STEP_P1
  #BTN_CUT_STEP_P5
  #BTN_CUT_SET_START
  #BTN_CUT_SET_END
  #BTN_CUT_SPLIT
  #BTN_CUT_DELETE_CLIP
  #BTN_CUT_CLEAR_CUTS
  #TXT_CUT_SEL
  #TXT_CUT_SUMMARY
  #TXT_CUT_HINT
  #CANVAS_CUT_TIMELINE
  #TXT_CUT_SEG_INFO
  #CHK_CUT_FAST
  #TXT_CUT_MODE_HINT
  #COMBO_CUT_FPS
  #CHK_CUSTOM_SAVE_CUT
  #BTN_CUT_START
  #BTN_CANCEL_CUT
  #BTN_PLAY_CUT
  #BTN_OPEN_FOLDER_CUT
  #PROG_CUT
  #TXT_STATUS_CUT
  ; --- Audio to Text (Transcribe) Tab ---
  #STR_TR_INPUT
  #BTN_BROWSE_TR
  #TXT_TR_INFO
  #STR_TR_MODEL
  #BTN_BROWSE_TR_MODEL
  #COMBO_TR_LANG
  #COMBO_TR_DEVICE
  #EDIT_TR_OUTPUT
  #CHK_TR_SEGMENTED
  #BTN_TR_COPY
  #BTN_TR_SAVE_AS
  #BTN_TR_START
  #BTN_CANCEL_TR
  #BTN_OPEN_FOLDER_TR
  #PROG_TR
  #TXT_STATUS_TR
  #TXT_TR_SYSUSAGE
  #TXT_TR_STATS
  ; --- Download Video Tab ---
  #STR_DL_URL
  #BTN_DL_PASTE
  #BTN_DL_FETCH
  #TXT_DL_INFO
  #TXT_DL_SIZES
  #COMBO_DL_QUALITY
  #COMBO_DL_FORMAT
  #CHK_DL_SUBS
  #CHK_DL_PLAYLIST
  #CHK_DL_PROXY
  #COMBO_DL_PROXY_TYPE
  #STR_DL_PROXY_HOST
  #STR_DL_PROXY_PORT
  #EDIT_DL_LOG
  #CHK_CUSTOM_SAVE_DL
  #BTN_DL_START
  #BTN_CANCEL_DL
  #BTN_PLAY_DL
  #BTN_OPEN_FOLDER_DL
  #PROG_DL
  #TXT_STATUS_DL
  
EndEnumeration

Enumeration Menus
  #MENU_OPEN_LOG
  #MENU_ABOUT
  #MENU_CUT_CTX_SPLIT
  #MENU_CUT_CTX_DELETE
  #MENU_CUT_KEY_PLAY
  #MENU_CUT_KEY_SPLIT
  #MENU_CUT_KEY_DELETE
  #MENU_MA_KEY_DELETE
EndEnumeration

#TIMER_MV_PROBE = 1
#TIMER_CUT_PREVIEW = 2
#TIMER_CUT_PLAY = 3
#TIMER_MV_AUDIO = 4
#TIMER_MA_PROBE = 5
#TIMER_DL_UI = 6

Enumeration Images
  #IMG_TAB_VIDEO
  #IMG_TAB_AUDIO
  #IMG_TAB_IMAGE
  #IMG_NAV_0
  #IMG_NAV_0_ACT
  #IMG_NAV_1
  #IMG_NAV_1_ACT
  #IMG_NAV_2
  #IMG_NAV_2_ACT
  #IMG_NAV_3
  #IMG_NAV_3_ACT
  #IMG_NAV_4
  #IMG_NAV_4_ACT
  #IMG_NAV_5
  #IMG_NAV_5_ACT
  #IMG_NAV_6
  #IMG_NAV_6_ACT
  #IMG_NAV_7
  #IMG_NAV_7_ACT
  #IMG_NAV_8
  #IMG_NAV_8_ACT
  #IMG_NAV_9
  #IMG_NAV_9_ACT
  #IMG_WELCOME
EndEnumeration

Global gLastSavePathReduce.s = ""
Global gLastSavePathAudio.s = ""
Global gInputFile.s = ""
Global gInputWidth = 0
Global gInputHeight = 0
Global gInputDuration.d = 0.0
Global gInputFileSize.q = 0
Global gInputCodec.s = ""
Global gInputBitrate = 0
Global gInputFPS.s = ""
Global gAudioInputFile.s = ""
Global gAudioInputDuration.d = 0.0
Global gAudioInputFileSize.q = 0
Global gAudioInputAudioCodec.s = ""
Global gAudioInputAudioBR = 0
Global gCancelledReduce = #False
Global gCancelledExtract = #False
Global gFFmpegPath.s = ""
Global gExifToolPath.s = ""
Global gYtDlpPath.s = ""
Global gAppDir.s = ""
Global gLogFile.s = ""
Global gSettingsFile.s = ""
Global gTempDir.s = ""
Global NewMap gLastTabDirs.s()
Global gProxyEnabled.i = #False
Global gProxyType.i    = 0 ; 0=SOCKS5, 1=HTTP
Global gProxyHost.s    = "127.0.0.1"
Global gProxyPort.s    = "10808"

Declare GetFluentState(gadget)
Declare SetFluentState(gadget, val)
Declare DrawFluentButton(gadget)
Declare SetFluentButtonDisabled(gadget, state)
Declare FluentTableClear(gadget)
Declare FluentTableAddRow(gadget, col0.s, col1.s, col2.s)
Declare FluentTableSetCell(gadget, rowIdx, colIdx, text.s)
Declare FluentTableGetSelected(gadget)
Declare FluentTableSetSelected(gadget, rowIdx)
Declare DrawFluentTable(gadget)
Declare SetFluentInfoText(gadget, text.s)

Procedure InitPaths()
  gAppDir = GetPathPart(ProgramFilename())
  gFFmpegPath = gAppDir + "ffmpeg.exe"
  gExifToolPath = gAppDir + "exiftool.exe"
  gYtDlpPath = gAppDir + "yt-dlp.exe"
  gLogFile = gAppDir + "alzara_debug.log"
  gSettingsFile = gAppDir + "alzara_settings.ini"
  gTempDir = GetTemporaryDirectory()
EndProcedure

Procedure SaveAppSettings()
  If gSettingsFile = "" : ProcedureReturn : EndIf
  If CreatePreferences(gSettingsFile)
    PreferenceGroup("History")
    ForEach gLastTabDirs()
      WritePreferenceString(MapKey(gLastTabDirs()), gLastTabDirs())
    Next
    PreferenceGroup("Proxy")
    WritePreferenceInteger("enabled", gProxyEnabled)
    WritePreferenceInteger("type", gProxyType)
    WritePreferenceString("host", gProxyHost)
    WritePreferenceString("port", gProxyPort)
    ClosePreferences()
  EndIf
EndProcedure

Procedure LoadTabHistory()
  If gSettingsFile = "" Or FileSize(gSettingsFile) <= 0 : ProcedureReturn : EndIf
  If OpenPreferences(gSettingsFile)
    PreferenceGroup("History")
    If ExaminePreferenceKeys()
      While NextPreferenceKey()
        gLastTabDirs(PreferenceKeyName()) = PreferenceKeyValue()
      Wend
    EndIf
    PreferenceGroup("Proxy")
    gProxyEnabled = ReadPreferenceInteger("enabled", #False)
    gProxyType    = ReadPreferenceInteger("type", 0)
    gProxyHost    = ReadPreferenceString("host", "127.0.0.1")
    gProxyPort    = ReadPreferenceString("port", "10808")
    ClosePreferences()
  EndIf
EndProcedure

Procedure.s GetTabLastDir(tabKey.s)
  If FindMapElement(gLastTabDirs(), tabKey)
    Protected dir.s = gLastTabDirs(tabKey)
    If dir <> "" And FileSize(dir) = -2
      ProcedureReturn dir
    EndIf
  EndIf
  ProcedureReturn ""
EndProcedure

Procedure SaveTabLastDir(tabKey.s, path.s)
  If path = "" : ProcedureReturn : EndIf
  Protected dir.s = path
  If FileSize(path) <> -2
    dir = GetPathPart(path)
  EndIf
  If dir = "" : ProcedureReturn : EndIf
  gLastTabDirs(tabKey) = dir
  SaveAppSettings()
EndProcedure

Procedure WriteLog(msg.s)
  Protected fid = OpenFile(#PB_Any, gLogFile, #PB_File_Append)
  If fid = 0 : fid = CreateFile(#PB_Any, gLogFile) : EndIf
  If fid : WriteStringN(fid, FormatDate("%yyyy-%mm-%dd %hh:%ii:%ss", Date()) + "  " + msg) : CloseFile(fid) : EndIf
EndProcedure

Procedure.s WriteBatFile(batPath.s, command.s)
  Protected fid
  If FileSize(batPath) >= 0 : DeleteFile(batPath) : EndIf
  fid = CreateFile(#PB_Any, batPath)
  If fid
    WriteByte(fid, $EF) : WriteByte(fid, $BB) : WriteByte(fid, $BF)
    WriteStringN(fid, "@echo off", #PB_UTF8)
    WriteStringN(fid, "chcp 65001 >nul", #PB_UTF8)
    WriteStringN(fid, command, #PB_UTF8)
    WriteStringN(fid, "exit /b", #PB_UTF8)
    CloseFile(fid) : ProcedureReturn batPath
  EndIf
  ProcedureReturn ""
EndProcedure

Procedure RunBatAndWait(batFile.s)
  Protected proc = RunProgram("cmd.exe", "/c " + Chr(34) + batFile + Chr(34), gTempDir, #PB_Program_Open | #PB_Program_Hide)
  If proc
    While ProgramRunning(proc)
      Protected ev = WindowEvent()
      If ev = #PB_Event_CloseWindow : KillProgram(proc) : CloseProgram(proc) : End : EndIf
      Delay(20)
    Wend
    CloseProgram(proc)
  EndIf
EndProcedure

Procedure.s ReadEntireFile(path.s)
  Protected result.s = "", fid
  fid = ReadFile(#PB_Any, path)
  If fid
    While Not Eof(fid) : result + ReadString(fid) + Chr(10) : Wend
    CloseFile(fid)
  EndIf
  ProcedureReturn result
EndProcedure

Procedure KillFFmpeg()
  RunProgram("taskkill", "/f /im ffmpeg.exe", "", #PB_Program_Open | #PB_Program_Hide | #PB_Program_Wait)
  Delay(100)
EndProcedure

Procedure OpenFolder(path.s)
  If path <> "" : RunProgram("explorer.exe", GetPathPart(path), "") : EndIf
EndProcedure

Procedure.s FormatFileSize(bytes.q)
  If bytes >= 1073741824 : ProcedureReturn StrD(bytes / 1073741824.0, 2) + " GB"
  ElseIf bytes >= 1048576 : ProcedureReturn StrD(bytes / 1048576.0, 2) + " MB"
  ElseIf bytes >= 1024 : ProcedureReturn StrD(bytes / 1024.0, 2) + " KB"
  Else : ProcedureReturn Str(bytes) + " Bytes" : EndIf
EndProcedure

Procedure MakeEven(val)
  If val % 2 <> 0 : val + 1 : EndIf
  If val < 2 : val = 2 : EndIf
  ProcedureReturn val
EndProcedure

Procedure CRFFromPercent(percent)
  Protected crf.d = 45.0 - (percent - 20.0) * 25.0 / 80.0
  ProcedureReturn Round(crf, #PB_Round_Nearest)
EndProcedure

Procedure.s GetFFmpegVersion()
  Protected batFile.s = gTempDir + "alzara_ver.bat"
  Protected outFile.s = gTempDir + "alzara_ver_out.txt"
  Protected result.s = "Unknown", allOutput.s, pos, endPos
  If FileSize(outFile) >= 0 : DeleteFile(outFile) : EndIf
  Protected cmd.s = Chr(34) + gFFmpegPath + Chr(34) + " -version >" + Chr(34) + outFile + Chr(34) + " 2>&1"
  If WriteBatFile(batFile, cmd) <> "" : RunBatAndWait(batFile) : Delay(100) : EndIf
  allOutput = ReadEntireFile(outFile)
  pos = FindString(allOutput, "ffmpeg version ")
  If pos > 0
    Protected verStart = pos + 15
    endPos = FindString(allOutput, " ", verStart)
    If endPos > verStart : result = Mid(allOutput, verStart, endPos - verStart) : EndIf
  EndIf
  DeleteFile(batFile) : DeleteFile(outFile)
  ProcedureReturn result
EndProcedure

Procedure.s GetExifToolVersion()
  If FileSize(gExifToolPath) <= 0 : ProcedureReturn "Not found" : EndIf
  Protected batFile.s = gTempDir + "alzara_exifver.bat"
  Protected outFile.s = gTempDir + "alzara_exifver_out.txt"
  Protected result.s = "Unknown", allOutput.s
  If FileSize(outFile) >= 0 : DeleteFile(outFile) : EndIf
  Protected cmd.s = Chr(34) + gExifToolPath + Chr(34) + " -ver >" + Chr(34) + outFile + Chr(34) + " 2>&1"
  If WriteBatFile(batFile, cmd) <> "" : RunBatAndWait(batFile) : Delay(50) : EndIf
  allOutput = Trim(ReplaceString(ReplaceString(ReadEntireFile(outFile), Chr(13), ""), Chr(10), ""))
  If allOutput <> "" : result = allOutput : EndIf
  DeleteFile(batFile) : DeleteFile(outFile)
  ProcedureReturn result
EndProcedure

Declare.s GetYtDlpVersion()

Procedure ShowAbout()
  Protected ver.s = GetFFmpegVersion()
  Protected exifVer.s = GetExifToolVersion()
  Protected ytVer.s = GetYtDlpVersion()
  Protected msg.s = #APP_TITLE + #CRLF$
  msg + "Created by " + #APP_AUTHOR + #CRLF$ + #CRLF$
  msg + "This software is provided 'AS IS', without warranty of any kind," + #CRLF$
  msg + "express or implied. No guarantee of fitness for any purpose is" + #CRLF$
  msg + "provided. Use at your own risk." + #CRLF$
  msg + "This software is FREE for personal and commercial use." + #CRLF$ + #CRLF$
  msg + "--- Third-Party Credits ---" + #CRLF$ + #CRLF$
  msg + "[FFmpeg]" + #CRLF$
  msg + "Used for video, audio, and image processing." + #CRLF$
  msg + "Version: " + ver + #CRLF$
  msg + "Trademark of Fabrice Bellard. Licensed under the GNU GPL." + #CRLF$
  msg + "https://ffmpeg.org" + #CRLF$ + #CRLF$
  msg + "[yt-dlp]" + #CRLF$
  msg + "Used for downloading video and audio from YouTube and 1000+ sites." + #CRLF$
  msg + "Version: " + ytVer + #CRLF$
  msg + "Licensed under the Unlicense." + #CRLF$
  msg + "https://github.com/yt-dlp/yt-dlp" + #CRLF$ + #CRLF$
  msg + "[ExifTool]" + #CRLF$
  msg + "Used for image metadata inspection and removal." + #CRLF$
  msg + "Version: " + exifVer + #CRLF$
  msg + "Created by Phil Harvey. Licensed under Perl Artistic / GPL." + #CRLF$
  msg + "https://exiftool.org" + #CRLF$ + #CRLF$
  msg + "[transcribe.cpp & Whisper Persian GGUF]" + #CRLF$
  msg + "Used for offline audio/video to text transcription (Vulkan / CPU)." + #CRLF$
  msg + "https://github.com/handy-computer/transcribe.cpp" + #CRLF$
  msg + "https://huggingface.co/givia/whisper-large-v3-turbo-persian-gguf" + #CRLF$ + #CRLF$
  msg + "Special thanks to the FFmpeg team, yt-dlp contributors, Phil Harvey," + #CRLF$
  msg + "and all open-source contributors for making these tools freely available."
  MessageRequester("About " + #APP_NAME, msg)
EndProcedure

; =====================================================================
; ProbeVideoInfo
; =====================================================================
Procedure ProbeVideoInfo(filePath.s)
  Protected batFile.s = gTempDir + "alzara_probe.bat"
  Protected outFile.s = gTempDir + "alzara_probe_out.txt"
  Protected allOutput.s, pos, k
  gInputWidth = 0 : gInputHeight = 0 : gInputDuration = 0.0
  gInputCodec = "" : gInputBitrate = 0 : gInputFPS = ""
  If FileSize(outFile) >= 0 : DeleteFile(outFile) : EndIf
  Protected cmd.s = Chr(34) + gFFmpegPath + Chr(34) + " -i " + Chr(34) + filePath + Chr(34) + " 2>" + Chr(34) + outFile + Chr(34)
  If WriteBatFile(batFile, cmd) = "" : ProcedureReturn : EndIf
  RunBatAndWait(batFile) : Delay(100)
  allOutput = ReadEntireFile(outFile)
  pos = FindString(allOutput, "Duration:")
  If pos > 0
    Protected durStr.s = Mid(allOutput, pos + 10, 11)
    gInputDuration = ValD(Mid(durStr, 1, 2)) * 3600.0 + ValD(Mid(durStr, 4, 2)) * 60.0 + ValD(Mid(durStr, 7, 5))
  EndIf
  pos = FindString(allOutput, "Video:")
  If pos > 0
    Protected videoLine.s = Mid(allOutput, pos, 400)
    Protected codecStart = 7, codecEnd = FindString(videoLine, " ", codecStart)
    If codecEnd > codecStart : gInputCodec = ReplaceString(Trim(Left(Mid(videoLine, codecStart, codecEnd - codecStart), 20)), ",", "") : EndIf
    Protected brVidPos = FindString(videoLine, "kb/s")
    If brVidPos > 0
      Protected numEnd = brVidPos - 2, numStart = numEnd
      While numStart > 0 And Mid(videoLine, numStart, 1) >= "0" And Mid(videoLine, numStart, 1) <= "9" : numStart - 1 : Wend
      numStart + 1
      If numEnd >= numStart : gInputBitrate = Val(Mid(videoLine, numStart, numEnd - numStart + 1)) : EndIf
    EndIf
    Protected fpsPos = FindString(videoLine, " fps")
    If fpsPos > 0
      Protected fpsEnd2 = fpsPos - 1, fpsStart = fpsEnd2
      While fpsStart > 0 And (Mid(videoLine, fpsStart, 1) >= "0" And Mid(videoLine, fpsStart, 1) <= "9" Or Mid(videoLine, fpsStart, 1) = ".")
        fpsStart - 1
      Wend
      fpsStart + 1
      If fpsEnd2 >= fpsStart : gInputFPS = Mid(videoLine, fpsStart, fpsEnd2 - fpsStart + 1) : EndIf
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
            If nc < "0" Or nc > "9" : gInputWidth = w : gInputHeight = h : Break : EndIf
          EndIf
        EndIf
      Else : k + 1 : EndIf
    Wend
  EndIf
  DeleteFile(batFile) : DeleteFile(outFile)
EndProcedure

; =====================================================================
; ProbeAudioInfo
; =====================================================================
Procedure ProbeAudioInfo(filePath.s)
  Protected batFile.s = gTempDir + "alzara_aprobe.bat"
  Protected outFile.s = gTempDir + "alzara_aprobe_out.txt"
  Protected allOutput.s, pos
  gAudioInputDuration = 0.0 : gAudioInputAudioCodec = "" : gAudioInputAudioBR = 0
  If FileSize(outFile) >= 0 : DeleteFile(outFile) : EndIf
  Protected cmd.s = Chr(34) + gFFmpegPath + Chr(34) + " -i " + Chr(34) + filePath + Chr(34) + " 2>" + Chr(34) + outFile + Chr(34)
  If WriteBatFile(batFile, cmd) = "" : ProcedureReturn : EndIf
  RunBatAndWait(batFile) : Delay(100)
  allOutput = ReadEntireFile(outFile)
  pos = FindString(allOutput, "Duration:")
  If pos > 0
    Protected durStr.s = Mid(allOutput, pos + 10, 11)
    gAudioInputDuration = ValD(Mid(durStr, 1, 2)) * 3600.0 + ValD(Mid(durStr, 4, 2)) * 60.0 + ValD(Mid(durStr, 7, 5))
  EndIf
  pos = FindString(allOutput, "Audio:")
  If pos > 0
    Protected audioLine.s = Mid(allOutput, pos, 300)
    Protected aStart = 7, aEnd = FindString(audioLine, " ", aStart)
    If aEnd > aStart : gAudioInputAudioCodec = ReplaceString(Trim(Left(Mid(audioLine, aStart, aEnd - aStart), 20)), ",", "") : EndIf
    Protected abPos = FindString(audioLine, "kb/s")
    If abPos > 0
      Protected anEnd = abPos - 2, anStart = anEnd
      While anStart > 0 And Mid(audioLine, anStart, 1) >= "0" And Mid(audioLine, anStart, 1) <= "9" : anStart - 1 : Wend
      anStart + 1
      If anEnd >= anStart : gAudioInputAudioBR = Val(Mid(audioLine, anStart, anEnd - anStart + 1)) : EndIf
    EndIf
  EndIf
  DeleteFile(batFile) : DeleteFile(outFile)
EndProcedure

Procedure UpdateDimPreview()
  If gInputWidth > 0 And gInputHeight > 0
    Protected pct = GetFluentState(#TRACK_DIM)
    Protected newW = MakeEven(Round(gInputWidth * pct / 100.0, #PB_Round_Nearest))
    Protected newH = MakeEven(Round(gInputHeight * pct / 100.0, #PB_Round_Nearest))
    SetGadgetText(#TXT_DIM_NEW, "New: " + Str(newW) + " x " + Str(newH) + " (" + Str(pct) + "%)")
  EndIf
EndProcedure

Procedure UpdateSizePreview()
  SetGadgetText(#TXT_SIZE_VAL, Str(GetFluentState(#TRACK_SIZE)) + "% (Approximate)")
EndProcedure

Procedure LoadInputFile(filePath.s)
  gInputFile = filePath
  SetGadgetText(#STR_INPUT_FILE, filePath)
  SetGadgetColor(#TXT_STATUS_REDUCE, #PB_Gadget_FrontColor, RGB(0, 0, 0))
  SetFluentState(#PROG_REDUCE, 0)
  HideGadget(#BTN_OPEN_FOLDER_REDUCE, #True) : HideGadget(#BTN_PLAY_VIDEO, #True)
  SetGadgetText(#TXT_STATUS_REDUCE, "Analyzing...") : SetFluentInfoText(#TXT_FILE_INFO, "Analyzing...")
  Repeat : Until WindowEvent() = 0
  gInputFileSize = FileSize(filePath) : ProbeVideoInfo(filePath)
  Protected info.s = FormatFileSize(gInputFileSize)
  If gInputCodec <> "" : info + "  |  " + UCase(gInputCodec) : EndIf
  If gInputBitrate > 0 : info + " @ " + Str(gInputBitrate) + " kb/s" : EndIf
  If gInputWidth > 0 And gInputHeight > 0 : info + "  |  " + Str(gInputWidth) + "x" + Str(gInputHeight) : EndIf
  If gInputFPS <> "" : info + " @ " + gInputFPS + " fps" : EndIf
  If gInputDuration > 0.0 : info + "  |  " + Str(Int(gInputDuration / 60)) + "m " + Str(Int(gInputDuration) % 60) + "s" : EndIf
  SetFluentInfoText(#TXT_FILE_INFO, info)
  SetGadgetText(#TXT_DIM_ORIG, "Original: " + Str(gInputWidth) + " x " + Str(gInputHeight))
  UpdateDimPreview() : UpdateSizePreview()
  SetFluentButtonDisabled(#BTN_REDUCE, #False)
  SetGadgetText(#TXT_STATUS_REDUCE, "Ready. Enable options and click Reduce.")
EndProcedure

Procedure LoadAudioInputFile(filePath.s)
  gAudioInputFile = filePath
  SetGadgetText(#STR_AUDIO_INPUT, filePath)
  SetGadgetColor(#TXT_STATUS_AUDIO, #PB_Gadget_FrontColor, RGB(0, 0, 0))
  SetFluentState(#PROG_AUDIO, 0)
  HideGadget(#BTN_OPEN_FOLDER_AUDIO, #True) : HideGadget(#BTN_PLAY_AUDIO, #True)
  SetGadgetText(#TXT_STATUS_AUDIO, "Analyzing...") : SetFluentInfoText(#TXT_AUDIO_INFO, "Analyzing...")
  Repeat : Until WindowEvent() = 0
  gAudioInputFileSize = FileSize(filePath) : ProbeAudioInfo(filePath)
  Protected info.s = FormatFileSize(gAudioInputFileSize)
  If gAudioInputAudioCodec <> "" : info + "  |  Audio: " + UCase(gAudioInputAudioCodec) : EndIf
  If gAudioInputAudioBR > 0 : info + " @ " + Str(gAudioInputAudioBR) + " kb/s" : EndIf
  If gAudioInputDuration > 0.0 : info + "  |  " + Str(Int(gAudioInputDuration / 60)) + "m " + Str(Int(gAudioInputDuration) % 60) + "s" : EndIf
  SetFluentInfoText(#TXT_AUDIO_INFO, info)
  SetFluentButtonDisabled(#BTN_EXTRACT, #False)
  SetGadgetText(#TXT_STATUS_AUDIO, "Ready. Choose format and click Extract.")
EndProcedure

; =====================================================================
; DoReduce - with Remove Audio and Noise Reduction support
; =====================================================================
Procedure DoReduce()
  Protected savePath.s, useSize, useDim
  Protected baseName.s, baseFolder.s
  Protected args.s, pctDim, newW, newH, crf
  Protected proc, ev, line.s
  Protected currentTime.d, progressPct
  Protected timeUs.d, timeDisp.s
  Protected newSize.q, origSize.q, savedInfo.s
  Protected savedPct.d, biggerPct.d
  Protected targetVideoBR, targetAudioBR, sizePct
  Protected dimScale.d, origAudioBR, overallBR
  Protected removeAudio, denoiseAudio
  
  useSize = Bool(GetFluentState(#CHK_REDUCE_SIZE) = #PB_Checkbox_Checked)
  useDim  = Bool(GetFluentState(#CHK_REDUCE_DIM)  = #PB_Checkbox_Checked)
  removeAudio = Bool(GetFluentState(#CHK_REMOVE_AUDIO) = #PB_Checkbox_Checked)
  denoiseAudio = Bool(GetFluentState(#CHK_NOISE_REDUCE) = #PB_Checkbox_Checked)
  
  If useSize = #False And useDim = #False And removeAudio = #False And denoiseAudio = #False
    MessageRequester("Alzara Vision", "Please enable at least one option.")
    ProcedureReturn
  EndIf
  
  SetGadgetColor(#TXT_STATUS_REDUCE, #PB_Gadget_FrontColor, RGB(0, 0, 0))
  SetFluentState(#PROG_REDUCE, 0)
  HideGadget(#BTN_OPEN_FOLDER_REDUCE, #True) : HideGadget(#BTN_PLAY_VIDEO, #True)
  gCancelledReduce = #False : gLastSavePathReduce = ""
  
  baseName = GetFilePart(gInputFile, #PB_FileSystem_NoExtension)
  baseFolder = GetPathPart(gInputFile)
  
  If Bool(GetFluentState(#CHK_CUSTOM_SAVE_R) = #PB_Checkbox_Checked)
    savePath = SaveFileRequester("Save Reduced Video As...", baseFolder + baseName + "_reduced.mp4", "MP4 (*.mp4)|*.mp4", 0)
    If savePath = "" : ProcedureReturn : EndIf
  Else
    savePath = baseFolder + baseName + "_reduced.mp4"
  EndIf
  
  ; --- Smart bitrates ---
  dimScale = 1.0
  If useDim And gInputWidth > 0 And gInputHeight > 0
    pctDim = GetFluentState(#TRACK_DIM)
    dimScale = pctDim / 100.0
    newW = MakeEven(Round(gInputWidth * dimScale, #PB_Round_Nearest))
    newH = MakeEven(Round(gInputHeight * dimScale, #PB_Round_Nearest))
  EndIf
  
  If gInputBitrate > 0
    targetVideoBR = gInputBitrate
    If useDim And dimScale < 1.0 : targetVideoBR = Int(gInputBitrate * dimScale * dimScale) : EndIf
    If useSize : sizePct = GetFluentState(#TRACK_SIZE) : targetVideoBR = Int(targetVideoBR * sizePct / 100.0) : EndIf
    If targetVideoBR < 10 : targetVideoBR = 10 : EndIf
  Else
    targetVideoBR = 0
  EndIf
  
  origAudioBR = 0
  If gInputBitrate > 0 And gInputDuration > 0.0 And gInputFileSize > 0
    overallBR = Int((gInputFileSize * 8.0) / (gInputDuration * 1000.0))
    origAudioBR = overallBR - gInputBitrate
    If origAudioBR < 32 : origAudioBR = 64 : EndIf
    If origAudioBR > 320 : origAudioBR = 128 : EndIf
  EndIf
  targetAudioBR = origAudioBR
  If targetAudioBR <= 0 : targetAudioBR = 64 : EndIf
  If targetAudioBR > 128 : targetAudioBR = 128 : EndIf
  
  ; --- Build args ---
  args = "-y -loglevel quiet -i " + Chr(34) + gInputFile + Chr(34)
  
  ; Video filter (scale)
  If useDim And gInputWidth > 0 And gInputHeight > 0
    args + " -vf scale=" + Str(newW) + ":" + Str(newH)
  EndIf
  
  ; Video codec
  If useSize Or useDim
    If targetVideoBR > 0
      args + " -c:v libx265 -b:v " + Str(targetVideoBR) + "k -preset medium -tag:v hvc1"
    Else
      If useSize : crf = CRFFromPercent(GetFluentState(#TRACK_SIZE)) : Else : crf = 28 : EndIf
      args + " -c:v libx265 -crf " + Str(crf) + " -preset medium -tag:v hvc1"
    EndIf
  Else
    ; No video changes, just copy video stream
    args + " -c:v copy"
  EndIf
  
  ; Audio options: remove, denoise, or normal encode
  If removeAudio
    args + " -an"
    WriteLog("Audio: REMOVED")
  Else
    If denoiseAudio
      ; afftdn = FFT-based denoiser
      ; nr=20: noise reduction amount (0-97)
      ; nf=-30: noise floor in dB
      args + " -af afftdn=nr=20:nf=-30 -c:a aac -b:a " + Str(targetAudioBR) + "k"
      WriteLog("Audio: DENOISE + encode at " + Str(targetAudioBR) + "k")
    Else
      args + " -c:a aac -b:a " + Str(targetAudioBR) + "k"
      WriteLog("Audio: encode at " + Str(targetAudioBR) + "k")
    EndIf
  EndIf
  
  args + " -progress pipe:1 " + Chr(34) + savePath + Chr(34)
  
  WriteLog("Reduce args: " + args)
  
  ; Lock UI
  SetFluentButtonDisabled(#BTN_REDUCE, #True) : SetFluentButtonDisabled(#BTN_BROWSE_FILE, #True)
  HideGadget(#BTN_CANCEL_REDUCE, #False)
  SetGadgetText(#TXT_STATUS_REDUCE, "Reducing... 0%")
  
  proc = RunProgram(gFFmpegPath, args, "", #PB_Program_Open | #PB_Program_Read | #PB_Program_Hide)
  If proc = 0
    MessageRequester("Error", "Cannot run ffmpeg!")
    SetFluentButtonDisabled(#BTN_REDUCE, #False) : SetFluentButtonDisabled(#BTN_BROWSE_FILE, #False)
    HideGadget(#BTN_CANCEL_REDUCE, #True) : ProcedureReturn
  EndIf
  
  While ProgramRunning(proc)
    While AvailableProgramOutput(proc)
      line = ReadProgramString(proc)
      If Left(line, 12) = "out_time_ms="
        timeUs = ValD(Mid(line, 13)) : currentTime = timeUs / 1000000.0
        If gInputDuration > 0.0
          progressPct = Int((currentTime / gInputDuration) * 100.0)
          If progressPct > 100 : progressPct = 100 : EndIf
          If progressPct < 0 : progressPct = 0 : EndIf
          SetFluentState(#PROG_REDUCE, progressPct)
          timeDisp = Str(Int(currentTime / 60)) + "m " + Str(Int(currentTime) % 60) + "s"
          SetGadgetText(#TXT_STATUS_REDUCE, "Reducing... " + Str(progressPct) + "%  (" + timeDisp + ")")
        Else
          SetGadgetText(#TXT_STATUS_REDUCE, "Reducing... " + Str(Int(currentTime)) + "s")
        EndIf
      EndIf
    Wend
    Repeat
      ev = WindowEvent()
      If ev = #PB_Event_Gadget And EventGadget() = #BTN_CANCEL_REDUCE : gCancelledReduce = #True : KillFFmpeg() : KillProgram(proc) : EndIf
      If ev = #PB_Event_CloseWindow : KillFFmpeg() : KillProgram(proc) : CloseProgram(proc) : End : EndIf
    Until ev = 0
    If gCancelledReduce : Break : EndIf
    Delay(50)
  Wend
  While AvailableProgramOutput(proc) : ReadProgramString(proc) : Wend
  CloseProgram(proc)
  
  If gCancelledReduce
    SetGadgetColor(#TXT_STATUS_REDUCE, #PB_Gadget_FrontColor, RGB(200, 0, 0))
    SetGadgetText(#TXT_STATUS_REDUCE, "Operation Cancelled!") : Delay(500)
    If FileSize(savePath) >= 0 : DeleteFile(savePath) : EndIf
  Else
    gLastSavePathReduce = savePath : SetFluentState(#PROG_REDUCE, 100)
    SetGadgetColor(#TXT_STATUS_REDUCE, #PB_Gadget_FrontColor, RGB(0, 160, 0))
    newSize = FileSize(savePath) : origSize = gInputFileSize
    savedInfo = FormatFileSize(newSize)
    If origSize > 0 And newSize > 0
      If newSize < origSize
        savedPct = (1.0 - (newSize * 1.0 / origSize)) * 100.0
        savedInfo + "  |  Saved " + StrD(savedPct, 1) + "%"
      Else
        biggerPct = ((newSize * 1.0 / origSize) - 1.0) * 100.0
        savedInfo + "  |  Warning: " + StrD(biggerPct, 1) + "% bigger!"
      EndIf
    EndIf
    SetGadgetText(#TXT_STATUS_REDUCE, "By the Great Alzara!  (" + savedInfo + ")")
    HideGadget(#BTN_OPEN_FOLDER_REDUCE, #False) : HideGadget(#BTN_PLAY_VIDEO, #False)
    WriteLog("Reduce done. Orig: " + FormatFileSize(origSize) + " New: " + FormatFileSize(newSize))
    MessageRequester(#APP_TITLE, "Reduce completed!" + #CRLF$ + "Original: " + FormatFileSize(origSize) + #CRLF$ + "New size: " + savedInfo + #CRLF$ + "Saved: " + savePath)
  EndIf
  
  SetFluentButtonDisabled(#BTN_REDUCE, #False) : SetFluentButtonDisabled(#BTN_BROWSE_FILE, #False)
  HideGadget(#BTN_CANCEL_REDUCE, #True)
EndProcedure

; =====================================================================
; DoExtractAudio
; =====================================================================
Procedure DoExtractAudio()
  Protected savePath.s, proc, ev, line.s
  Protected timeUs.d, currentTime.d, progressPct, timeDisp.s, newSize.q
  
  Protected formatIdx = GetGadgetState(#COMBO_FORMAT)
  Protected ext.s, codecArgs.s
  
  Select formatIdx
    Case 0 : ext = ".mp3" : codecArgs = "-c:a libmp3lame -q:a 2"
    Case 1 : ext = ".m4a" : codecArgs = "-c:a aac -b:a 192k"
    Case 2 : ext = ".wav" : codecArgs = "-c:a pcm_s16le"
    Case 3 : ext = ".flac" : codecArgs = "-c:a flac"
    Case 4 : ext = ".ogg" : codecArgs = "-c:a libvorbis -q:a 5"
    Case 5 : ext = ".opus" : codecArgs = "-c:a libopus -b:a 128k"
    Case 6 : ext = ".m4a" : codecArgs = "-c:a copy"
    Default : ext = ".mp3" : codecArgs = "-c:a libmp3lame -q:a 2"
  EndSelect
  
  SetGadgetColor(#TXT_STATUS_AUDIO, #PB_Gadget_FrontColor, RGB(0, 0, 0))
  SetFluentState(#PROG_AUDIO, 0)
  HideGadget(#BTN_OPEN_FOLDER_AUDIO, #True) : HideGadget(#BTN_PLAY_AUDIO, #True)
  gCancelledExtract = #False : gLastSavePathAudio = ""
  
  Protected baseName.s = GetFilePart(gAudioInputFile, #PB_FileSystem_NoExtension)
  Protected baseFolder.s = GetPathPart(gAudioInputFile)
  
  If Bool(GetFluentState(#CHK_CUSTOM_SAVE_A) = #PB_Checkbox_Checked)
    savePath = SaveFileRequester("Save Audio As...", baseFolder + baseName + ext, "Audio (*" + ext + ")|*" + ext, 0)
    If savePath = "" : ProcedureReturn : EndIf
  Else : savePath = baseFolder + baseName + ext : EndIf
  
  Protected args.s = "-y -loglevel quiet -i " + Chr(34) + gAudioInputFile + Chr(34) + " -vn " + codecArgs + " -progress pipe:1 " + Chr(34) + savePath + Chr(34)
  WriteLog("Extract args: " + args)
  
  SetFluentButtonDisabled(#BTN_EXTRACT, #True) : SetFluentButtonDisabled(#BTN_BROWSE_AUDIO, #True)
  HideGadget(#BTN_CANCEL_EXTRACT, #False)
  SetGadgetText(#TXT_STATUS_AUDIO, "Extracting audio... 0%")
  
  proc = RunProgram(gFFmpegPath, args, "", #PB_Program_Open | #PB_Program_Read | #PB_Program_Hide)
  If proc = 0
    MessageRequester("Error", "Cannot run ffmpeg!")
    SetFluentButtonDisabled(#BTN_EXTRACT, #False) : SetFluentButtonDisabled(#BTN_BROWSE_AUDIO, #False)
    HideGadget(#BTN_CANCEL_EXTRACT, #True) : ProcedureReturn
  EndIf
  
  While ProgramRunning(proc)
    While AvailableProgramOutput(proc)
      line = ReadProgramString(proc)
      If Left(line, 12) = "out_time_ms="
        timeUs = ValD(Mid(line, 13)) : currentTime = timeUs / 1000000.0
        If gAudioInputDuration > 0.0
          progressPct = Int((currentTime / gAudioInputDuration) * 100.0)
          If progressPct > 100 : progressPct = 100 : EndIf
          If progressPct < 0 : progressPct = 0 : EndIf
          SetFluentState(#PROG_AUDIO, progressPct)
          timeDisp = Str(Int(currentTime / 60)) + "m " + Str(Int(currentTime) % 60) + "s"
          SetGadgetText(#TXT_STATUS_AUDIO, "Extracting... " + Str(progressPct) + "%  (" + timeDisp + ")")
        Else
          SetGadgetText(#TXT_STATUS_AUDIO, "Extracting... " + Str(Int(currentTime)) + "s")
        EndIf
      EndIf
    Wend
    Repeat : ev = WindowEvent()
      If ev = #PB_Event_Gadget And EventGadget() = #BTN_CANCEL_EXTRACT : gCancelledExtract = #True : KillFFmpeg() : KillProgram(proc) : EndIf
      If ev = #PB_Event_CloseWindow : KillFFmpeg() : KillProgram(proc) : CloseProgram(proc) : End : EndIf
    Until ev = 0
    If gCancelledExtract : Break : EndIf : Delay(50)
  Wend
  While AvailableProgramOutput(proc) : ReadProgramString(proc) : Wend : CloseProgram(proc)
  
  If gCancelledExtract
    SetGadgetColor(#TXT_STATUS_AUDIO, #PB_Gadget_FrontColor, RGB(200, 0, 0))
    SetGadgetText(#TXT_STATUS_AUDIO, "Operation Cancelled!") : Delay(500)
    If FileSize(savePath) >= 0 : DeleteFile(savePath) : EndIf
  Else
    gLastSavePathAudio = savePath : SetFluentState(#PROG_AUDIO, 100)
    SetGadgetColor(#TXT_STATUS_AUDIO, #PB_Gadget_FrontColor, RGB(0, 160, 0))
    newSize = FileSize(savePath)
    SetGadgetText(#TXT_STATUS_AUDIO, "By the Great Alzara!  (" + FormatFileSize(newSize) + ")")
    HideGadget(#BTN_OPEN_FOLDER_AUDIO, #False) : HideGadget(#BTN_PLAY_AUDIO, #False)
    WriteLog("Extract done. Size: " + FormatFileSize(newSize))
    MessageRequester(#APP_TITLE, "Audio extracted!" + #CRLF$ + "Size: " + FormatFileSize(newSize) + #CRLF$ + "Saved: " + savePath)
  EndIf
  
  SetFluentButtonDisabled(#BTN_EXTRACT, #False) : SetFluentButtonDisabled(#BTN_BROWSE_AUDIO, #False)
  HideGadget(#BTN_CANCEL_EXTRACT, #True)
EndProcedure

; --- Layout Card & Dynamic Label Handles for Responsive Resize ---
Global gCardMVTop.i, gCardMVMain.i, gCardMVAudio.i
Global gCardVSTop.i, gCardVSQual.i, gCardVSDim.i
Global gCardVCTop.i, gCardVCMain.i, gCardVCAudio.i
Global gCardCutTop.i, gCardCutMain.i, gCardCutOpts.i
Global gCardMATop.i, gCardMAMain.i, gCardMAFmt.i
Global gCardEATop.i, gCardEAFmt.i
Global gCardACTop.i, gCardACOpts.i, gCardACVol.i, gCardACMeta.i
Global gCardTRTop.i, gCardTRModel.i, gCardTROut.i
Global gCardICTop.i, gCardICOpts.i
Global gCardISTop.i, gCardISScale.i, gCardISDim.i, gCardISAlgo.i
Global gCardIMTop.i, gCardIMOpts.i
Global gCardDLTop.i, gCardDLOpts.i, gCardDLProxy.i, gCardDLLog.i

Global gLblVCFmt.i, gLblVCQual.i, gLblVCRes.i, gLblVCFPS.i, gLblVCPreset.i, gLblVCAudio.i
Global gLblCutFPS.i
Global gLblMAHint.i
Global gLblACFmt.i, gLblACBit.i, gLblACSR.i, gLblACCh.i, gLblACNorm.i
Global gLblACArtist.i, gLblACYear.i, gLblACDesc.i
Global gLblTRHw.i
Global gLblDLQual.i, gLblDLFmt.i, gLblDLHost.i, gLblDLPort.i

XIncludeFile "FluentUI.pb"
XIncludeFile "MergeVideo.pb"
XIncludeFile "VideoConvert.pb"
XIncludeFile "CutVideo.pb"
XIncludeFile "ImageConvert.pb"
XIncludeFile "ImageSize.pb"
XIncludeFile "ImageMetadata.pb"
XIncludeFile "AudioConvert.pb"
XIncludeFile "MergeAudio.pb"
XIncludeFile "TranscribeAudio.pb"
XIncludeFile "DownloadVideo.pb"

Procedure SyncFluentButtons()
  Protected i, g, en
  Protected Dim btns(49)
  btns(0) = #BTN_MERGE
  btns(1) = #BTN_REDUCE
  btns(2) = #BTN_MA_MERGE
  btns(3) = #BTN_EXTRACT
  btns(4) = #BTN_AC_CONVERT
  btns(5) = #BTN_IMG_CONVERT
  btns(6) = #BTN_IMGSZ_RESIZE
  btns(7) = #BTN_BROWSE
  btns(8) = #BTN_BROWSE_FILE
  btns(9) = #BTN_MA_BROWSE
  btns(10) = #BTN_BROWSE_AUDIO
  btns(11) = #BTN_BROWSE_AC
  btns(12) = #BTN_BROWSE_IMG
  btns(13) = #BTN_BROWSE_IMGSZ
  btns(14) = #BTN_MOVE_UP
  btns(15) = #BTN_MOVE_DOWN
  btns(16) = #BTN_SORT_AZ
  btns(17) = #BTN_RELOAD_LIST
  btns(18) = #BTN_REMOVE_ITEM
  btns(19) = #BTN_MA_MOVE_UP
  btns(20) = #BTN_MA_MOVE_DOWN
  btns(21) = #BTN_MA_SORT_AZ
  btns(22) = #BTN_MA_RELOAD_LIST
  btns(23) = #BTN_MA_REMOVE_ITEM
  btns(24) = #BTN_OPEN_FOLDER_MERGE
  btns(25) = #BTN_OPEN_FOLDER_MA
  btns(26) = #BTN_PLAY_VIDEO
  btns(27) = #BTN_PLAY_AUDIO
  btns(28) = #BTN_VC_CONVERT
  btns(29) = #BTN_BROWSE_VC
  btns(30) = #BTN_CUT_START
  btns(31) = #BTN_BROWSE_CUT
  btns(32) = #BTN_CUT_STEP_M5
  btns(33) = #BTN_CUT_STEP_M1
  btns(34) = #BTN_CUT_PLAY_PAUSE
  btns(35) = #BTN_CUT_STEP_P1
  btns(36) = #BTN_CUT_STEP_P5
  btns(37) = #BTN_CUT_SPLIT
  btns(38) = #BTN_CUT_DELETE_CLIP
  btns(39) = #BTN_CUT_CLEAR_CUTS
  btns(40) = #BTN_BROWSE_TR
  btns(41) = #BTN_BROWSE_TR_MODEL
  btns(42) = #BTN_TR_START
  btns(43) = #BTN_TR_COPY
  btns(44) = #BTN_TR_SAVE_AS
  btns(45) = #BTN_CUT_SET_START
  btns(46) = #BTN_CUT_SET_END
  btns(47) = #BTN_MV_ADD_AUDIO
  btns(48) = #BTN_MV_CLEAR_AUDIO
  btns(49) = #BTN_MA_ADD_SILENCE
  For i = 0 To 49
    g = btns(i)
    If IsGadget(g) And FindMapElement(gFluentBtns(), Str(g))
      en = Bool(IsWindowEnabled_(GadgetID(g)) = 0)
      If gFluentBtns()\disabled <> en
        gFluentBtns()\disabled = en
        DrawFluentButton(g)
      EndIf
    EndIf
  Next
EndProcedure

; =====================================================================
; MAIN UI (Fluent Light - Stitch Design)
; =====================================================================

InitPaths()
LoadTabHistory()
gShlwapi = OpenLibrary(#PB_Any, "shlwapi.dll")
WriteLog("=== " + #APP_TITLE + " Started ===")

; Layout constants (inside 760 x 680 page container)
#PAD       = 20
#CONTENT_W = 720
#STAT_Y    = 650
#PROG_Y    = 636
#BTN_Y     = 594
#CHK_Y     = 566
#BH        = 34

; Right-aligned footer buttons
#OF_W      = 106
#PL_W      = 100
#BG        = 8
#OF_X      = #PAD + #CONTENT_W - #OF_W
#PL_X      = #OF_X - #PL_W - #BG

Procedure LayoutAllTabs(dW, dH)
  Protected cw     = #CONTENT_W + dW
  Protected chkY   = #CHK_Y + dH
  Protected btnY   = #BTN_Y + dH
  Protected progY  = #PROG_Y + dH
  Protected statY  = #STAT_Y + dH
  Protected ofX    = #PAD + cw - #OF_W
  Protected plX    = ofX - #PL_W - #BG
  Protected cardIn = cw - 6
  Protected col2W, col3W, col4W, colGap
  
  ; ---------------- PAGE 0: MERGE VIDEO ----------------
  If IsGadget(#BTN_MV_VIEW) : ResizeGadget(#BTN_MV_VIEW, #PAD + cw - 198, 20, 198, 28) : DrawMVViewSwitcher() : EndIf
  If gCardMVTop : ResizeCard(gCardMVTop, #PAD, 64, cw, 44) : EndIf
  ResizeFluentInput(#STR_FOLDER, 150, 10, 468 + dW, 24)
  ResizeFluentButton(#BTN_BROWSE, 626 + dW, 10, 82, 24)
  
  If gCardMVMain : ResizeCard(gCardMVMain, #PAD, 116, cw, 392 + dH) : EndIf
  If IsGadget(#TXT_MV_SUMMARY) : ResizeGadget(#TXT_MV_SUMMARY, 338, 13, 370 + dW, 18) : EndIf
  SetMVViewMode(gMVViewMode)
  
  If gCardMVAudio : ResizeCard(gCardMVAudio, #PAD, 516 + dH, cw, 68) : EndIf
  If IsGadget(#TXT_MV_AUDIO_NAME) : ResizeGadget(#TXT_MV_AUDIO_NAME, 188, 14, 206 + dW, 18) : EndIf
  If IsGadget(#TXT_MV_FADEIN_LBL) : ResizeGadget(#TXT_MV_FADEIN_LBL, 400 + dW, 14, 46, 18) : EndIf
  ResizeFluentInput(#STR_MV_FADEIN, 448 + dW, 10, 46, 24)
  If IsGadget(#TXT_MV_FADEOUT_LBL) : ResizeGadget(#TXT_MV_FADEOUT_LBL, 502 + dW, 14, 54, 18) : EndIf
  ResizeFluentInput(#STR_MV_FADEOUT, 558 + dW, 10, 46, 24)
  If IsGadget(#TXT_MV_FADE_UNIT) : ResizeGadget(#TXT_MV_FADE_UNIT, 610 + dW, 14, 98, 18) : EndIf
  
  ResizeFluentCheckBox(#CHK_CUSTOM_SAVE, #PAD, btnY + 6, 340, 22)
  If IsGadget(#BTN_CANCEL_MERGE) : ResizeGadget(#BTN_CANCEL_MERGE, #PAD + cw - 252, btnY, 86, #BH) : EndIf
  ResizeFluentButton(#BTN_OPEN_FOLDER_MERGE, #PAD + cw - 270, btnY, #OF_W, #BH)
  ResizeFluentButton(#BTN_MERGE, #PAD + cw - 156, btnY, 156, #BH)
  ResizeFluentProgress(#PROG_MERGE, #PAD, progY + 1, cw, 6)
  If IsGadget(#TXT_STATUS_MERGE) : ResizeGadget(#TXT_STATUS_MERGE, #PAD, statY, cw, 18) : EndIf
  
  ; ---------------- PAGE 1: VIDEO SIZE ----------------
  If gCardVSTop : ResizeCard(gCardVSTop, #PAD, 64, cw, 66) : EndIf
  ResizeFluentInput(#STR_INPUT_FILE, 100, 8, 518 + dW, 24)
  ResizeFluentButton(#BTN_BROWSE_FILE, 626 + dW, 8, 82, 24)
  ResizeFluentInfoBar(#TXT_FILE_INFO, 12, 35, 696 + dW, 22)
  
  If gCardVSQual : ResizeCard(gCardVSQual, #PAD, 140, cw, 92) : EndIf
  ResizeFluentCheckBox(#CHK_REDUCE_SIZE, 634 + dW, 10, 72, 22)
  ResizeFluentSlider(#TRACK_SIZE, 68, 47, 482 + dW, 24)
  If IsGadget(#TXT_SIZE_VAL) : ResizeGadget(#TXT_SIZE_VAL, 560 + dW, 50, 146, 18) : EndIf
  
  If gCardVSDim : ResizeCard(gCardVSDim, #PAD, 242, cw, 104) : EndIf
  ResizeFluentCheckBox(#CHK_REDUCE_DIM, 634 + dW, 10, 72, 22)
  ResizeFluentSlider(#TRACK_DIM, 68, 41, 482 + dW, 24)
  If IsGadget(#TXT_DIM_NEW) : ResizeGadget(#TXT_DIM_NEW, 350 + dW / 2, 74, 340 + dW / 2, 18) : EndIf
  
  ResizeFluentCheckBox(#CHK_CUSTOM_SAVE_R, #PAD, chkY, 320, 22)
  ResizeFluentButton(#BTN_REDUCE, #PAD, btnY, 140, #BH)
  If IsGadget(#BTN_CANCEL_REDUCE) : ResizeGadget(#BTN_CANCEL_REDUCE, #PAD + 148, btnY, 90, #BH) : EndIf
  If IsGadget(#BTN_PLAY_VIDEO) : ResizeGadget(#BTN_PLAY_VIDEO, plX, btnY, #PL_W, #BH) : EndIf
  If IsGadget(#BTN_OPEN_FOLDER_REDUCE) : ResizeGadget(#BTN_OPEN_FOLDER_REDUCE, ofX, btnY, #OF_W, #BH) : EndIf
  ResizeFluentProgress(#PROG_REDUCE, #PAD, progY + 1, cw, 6)
  If IsGadget(#TXT_STATUS_REDUCE) : ResizeGadget(#TXT_STATUS_REDUCE, #PAD, statY, cw, 18) : EndIf
  
  ; ---------------- PAGE 2: VIDEO CONVERT ----------------
  If gCardVCTop : ResizeCard(gCardVCTop, #PAD, 64, cw, 66) : EndIf
  ResizeFluentInput(#STR_VC_INPUT, 100, 8, 518 + dW, 24)
  ResizeFluentButton(#BTN_BROWSE_VC, 626 + dW, 8, 82, 24)
  ResizeFluentInfoBar(#TXT_VC_INFO, 12, 35, 696 + dW, 22)
  
  colGap = 18
  col2W = (cardIn - 28 - colGap) / 2
  col3W = (cardIn - 28 - colGap * 2) / 3
  If gCardVCMain : ResizeCard(gCardVCMain, #PAD, 140, cw, 142) : EndIf
  If gLblVCFmt : ResizeGadget(gLblVCFmt, 14, 12, col2W, 16) : EndIf
  ResizeFluentCombo(#COMBO_VC_FORMAT, 14, 32, col2W, 25)
  If gLblVCQual : ResizeGadget(gLblVCQual, 14 + col2W + colGap, 12, col2W, 16) : EndIf
  ResizeFluentCombo(#COMBO_VC_QUALITY, 14 + col2W + colGap, 32, col2W, 25)
  
  If gLblVCRes : ResizeGadget(gLblVCRes, 14, 74, col3W, 16) : EndIf
  ResizeFluentCombo(#COMBO_VC_RES, 14, 94, col3W, 25)
  If gLblVCFPS : ResizeGadget(gLblVCFPS, 14 + col3W + colGap, 74, col3W, 16) : EndIf
  ResizeFluentCombo(#COMBO_VC_FPS, 14 + col3W + colGap, 94, col3W, 25)
  If gLblVCPreset : ResizeGadget(gLblVCPreset, 14 + (col3W + colGap) * 2, 74, col3W, 16) : EndIf
  ResizeFluentCombo(#COMBO_VC_PRESET, 14 + (col3W + colGap) * 2, 94, col3W, 25)
  
  If gCardVCAudio : ResizeCard(gCardVCAudio, #PAD, 292, cw, 74) : EndIf
  If gLblVCAudio : ResizeGadget(gLblVCAudio, 14, 12, col2W, 16) : EndIf
  ResizeFluentCombo(#COMBO_VC_AUDIO, 14, 32, col2W, 25)
  If IsGadget(#TXT_VC_HINT) : ResizeGadget(#TXT_VC_HINT, 14 + col2W + colGap, 36, col2W, 24) : EndIf
  
  ResizeFluentCheckBox(#CHK_CUSTOM_SAVE_VC, #PAD, chkY, 320, 22)
  ResizeFluentButton(#BTN_VC_CONVERT, #PAD, btnY, 140, #BH)
  If IsGadget(#BTN_CANCEL_VC) : ResizeGadget(#BTN_CANCEL_VC, #PAD + 148, btnY, 90, #BH) : EndIf
  If IsGadget(#BTN_PLAY_VC) : ResizeGadget(#BTN_PLAY_VC, plX, btnY, #PL_W, #BH) : EndIf
  If IsGadget(#BTN_OPEN_FOLDER_VC) : ResizeGadget(#BTN_OPEN_FOLDER_VC, ofX, btnY, #OF_W, #BH) : EndIf
  ResizeFluentProgress(#PROG_VC, #PAD, progY + 1, cw, 6)
  If IsGadget(#TXT_STATUS_VC) : ResizeGadget(#TXT_STATUS_VC, #PAD, statY, cw, 18) : EndIf
  
  ; ---------------- PAGE 3: CUT VIDEO ----------------
  If gCardCutTop : ResizeCard(gCardCutTop, #PAD, 64, cw, 58) : EndIf
  ResizeFluentInput(#STR_CUT_INPUT, 100, 6, 518 + dW, 24)
  ResizeFluentButton(#BTN_BROWSE_CUT, 626 + dW, 6, 82, 24)
  ResizeFluentInfoBar(#TXT_CUT_INFO, 12, 32, 696 + dW, 20)
  
  If gCardCutMain : ResizeCard(gCardCutMain, #PAD, 128, cw, 376 + dH) : EndIf
  If IsGadget(#CANVAS_CUT_PREVIEW) : ResizeGadget(#CANVAS_CUT_PREVIEW, 12, 10, 696 + dW, 212 + dH) : EndIf
  If IsGadget(#TXT_CUT_TIME) : ResizeGadget(#TXT_CUT_TIME, 12, 230 + dH, 222, 18) : EndIf
  ResizeFluentButton(#BTN_CUT_SET_START, 12, 252 + dH, 64, 24)
  ResizeFluentButton(#BTN_CUT_SET_END, 80, 252 + dH, 64, 24)
  If IsGadget(#TXT_CUT_SUMMARY) : ResizeGadget(#TXT_CUT_SUMMARY, 148, 256 + dH, 88, 16) : EndIf
  
  Protected cutCenter = cardIn / 2
  ResizeFluentButton(#BTN_CUT_STEP_M5, cutCenter - 120, 240 + dH, 42, 28)
  ResizeFluentButton(#BTN_CUT_STEP_M1, cutCenter - 74, 240 + dH, 42, 28)
  If IsGadget(#BTN_CUT_PLAY_PAUSE) : ResizeGadget(#BTN_CUT_PLAY_PAUSE, cutCenter - 22, 232 + dH, 44, 44) : EndIf
  ResizeFluentButton(#BTN_CUT_STEP_P1, cutCenter + 32, 240 + dH, 42, 28)
  ResizeFluentButton(#BTN_CUT_STEP_P5, cutCenter + 78, 240 + dH, 42, 28)
  
  ResizeFluentButton(#BTN_CUT_SPLIT, 500 + dW, 240 + dH, 72, 28)
  ResizeFluentButton(#BTN_CUT_DELETE_CLIP, 576 + dW, 240 + dH, 64, 28)
  ResizeFluentButton(#BTN_CUT_CLEAR_CUTS, 644 + dW, 240 + dH, 64, 28)
  If IsGadget(#CANVAS_CUT_TIMELINE) : ResizeGadget(#CANVAS_CUT_TIMELINE, 12, 284 + dH, 696 + dW, 82) : EndIf
  DrawCutPreview()
  DrawCutPlayButton()
  DrawCutTimeline()
  
  If gCardCutOpts : ResizeCard(gCardCutOpts, #PAD, 510 + dH, cw, 48) : EndIf
  If gLblCutFPS : ResizeGadget(gLblCutFPS, 478 + dW, 15, 80, 18) : EndIf
  ResizeFluentCombo(#COMBO_CUT_FPS, 560 + dW, 12, 146, 24)
  
  ResizeFluentCheckBox(#CHK_CUSTOM_SAVE_CUT, #PAD, chkY, 260, 22)
  If IsGadget(#TXT_CUT_SEL) : ResizeGadget(#TXT_CUT_SEL, #PAD + 266, chkY + 3, cw - 266, 18) : EndIf
  ResizeFluentButton(#BTN_CUT_START, #PAD, btnY, 140, #BH)
  If IsGadget(#BTN_CANCEL_CUT) : ResizeGadget(#BTN_CANCEL_CUT, #PAD + 148, btnY, 90, #BH) : EndIf
  If IsGadget(#BTN_PLAY_CUT) : ResizeGadget(#BTN_PLAY_CUT, plX, btnY, #PL_W, #BH) : EndIf
  If IsGadget(#BTN_OPEN_FOLDER_CUT) : ResizeGadget(#BTN_OPEN_FOLDER_CUT, ofX, btnY, #OF_W, #BH) : EndIf
  ResizeFluentProgress(#PROG_CUT, #PAD, progY + 1, cw, 6)
  If IsGadget(#TXT_STATUS_CUT) : ResizeGadget(#TXT_STATUS_CUT, #PAD, statY, cw, 18) : EndIf
  
  ; ---------------- PAGE 4: MERGE AUDIO ----------------
  If IsGadget(#BTN_MA_VIEW) : ResizeGadget(#BTN_MA_VIEW, #PAD + cw - 198, 20, 198, 28) : DrawMAViewSwitcher() : EndIf
  If gCardMATop : ResizeCard(gCardMATop, #PAD, 64, cw, 44) : EndIf
  ResizeFluentInput(#STR_MA_FOLDER, 150, 10, 468 + dW, 24)
  ResizeFluentButton(#BTN_MA_BROWSE, 626 + dW, 10, 82, 24)
  
  If gCardMAMain : ResizeCard(gCardMAMain, #PAD, 116, cw, 392 + dH) : EndIf
  If IsGadget(#TXT_MA_SUMMARY) : ResizeGadget(#TXT_MA_SUMMARY, 400, 13, 308 + dW, 18) : EndIf
  SetMAViewMode(gMAViewMode)
  
  If gCardMAFmt : ResizeCard(gCardMAFmt, #PAD, 516 + dH, cw, 68) : EndIf
  If gLblMAHint : ResizeGadget(gLblMAHint, 448 + dW, 13, 260, 18) : EndIf
  If IsGadget(#TXT_MA_FADE_UNIT) : ResizeGadget(#TXT_MA_FADE_UNIT, 238, 44, 380 + dW, 18) : EndIf
  
  ResizeFluentCheckBox(#CHK_CUSTOM_SAVE_MA, #PAD, btnY + 6, 340, 22)
  If IsGadget(#BTN_CANCEL_MA) : ResizeGadget(#BTN_CANCEL_MA, #PAD + cw - 252, btnY, 86, #BH) : EndIf
  ResizeFluentButton(#BTN_OPEN_FOLDER_MA, #PAD + cw - 270, btnY, #OF_W, #BH)
  ResizeFluentButton(#BTN_MA_MERGE, #PAD + cw - 156, btnY, 156, #BH)
  ResizeFluentProgress(#PROG_MA, #PAD, progY + 1, cw, 6)
  If IsGadget(#TXT_STATUS_MA) : ResizeGadget(#TXT_STATUS_MA, #PAD, statY, cw, 18) : EndIf
  
  ; ---------------- PAGE 5: EXTRACT AUDIO ----------------
  If gCardEATop : ResizeCard(gCardEATop, #PAD, 64, cw, 66) : EndIf
  ResizeFluentInput(#STR_AUDIO_INPUT, 100, 8, 518 + dW, 24)
  ResizeFluentButton(#BTN_BROWSE_AUDIO, 626 + dW, 8, 82, 24)
  ResizeFluentInfoBar(#TXT_AUDIO_INFO, 12, 35, 696 + dW, 22)
  
  If gCardEAFmt : ResizeCard(gCardEAFmt, #PAD, 140, cw, 60) : EndIf
  ResizeFluentCombo(#COMBO_FORMAT, 120, 17, 290 + dW, 25)
  
  ResizeFluentCheckBox(#CHK_CUSTOM_SAVE_A, #PAD, chkY, 320, 22)
  ResizeFluentButton(#BTN_EXTRACT, #PAD, btnY, 140, #BH)
  If IsGadget(#BTN_CANCEL_EXTRACT) : ResizeGadget(#BTN_CANCEL_EXTRACT, #PAD + 148, btnY, 90, #BH) : EndIf
  If IsGadget(#BTN_PLAY_AUDIO) : ResizeGadget(#BTN_PLAY_AUDIO, plX, btnY, #PL_W, #BH) : EndIf
  If IsGadget(#BTN_OPEN_FOLDER_AUDIO) : ResizeGadget(#BTN_OPEN_FOLDER_AUDIO, ofX, btnY, #OF_W, #BH) : EndIf
  ResizeFluentProgress(#PROG_AUDIO, #PAD, progY + 1, cw, 6)
  If IsGadget(#TXT_STATUS_AUDIO) : ResizeGadget(#TXT_STATUS_AUDIO, #PAD, statY, cw, 18) : EndIf
  
  ; ---------------- PAGE 6: AUDIO CONVERT ----------------
  If gCardACTop : ResizeCard(gCardACTop, #PAD, 64, cw, 66) : EndIf
  ResizeFluentInput(#STR_AC_INPUT, 100, 8, 518 + dW, 24)
  ResizeFluentButton(#BTN_BROWSE_AC, 626 + dW, 8, 82, 24)
  ResizeFluentInfoBar(#TXT_AC_INFO, 12, 35, 696 + dW, 22)
  
  colGap = 16
  col4W = (cardIn - 28 - colGap * 3) / 4
  If gCardACOpts : ResizeCard(gCardACOpts, #PAD, 140, cw, 70) : EndIf
  If gLblACFmt : ResizeGadget(gLblACFmt, 14, 10, col4W, 16) : EndIf
  ResizeFluentCombo(#COMBO_AC_FORMAT, 14, 30, col4W, 25)
  If gLblACBit : ResizeGadget(gLblACBit, 14 + (col4W + colGap), 10, col4W, 16) : EndIf
  ResizeFluentCombo(#COMBO_AC_BITRATE, 14 + (col4W + colGap), 30, col4W, 25)
  If gLblACSR : ResizeGadget(gLblACSR, 14 + (col4W + colGap) * 2, 10, col4W, 16) : EndIf
  ResizeFluentCombo(#COMBO_AC_SAMPLERATE, 14 + (col4W + colGap) * 2, 30, col4W, 25)
  If gLblACCh : ResizeGadget(gLblACCh, 14 + (col4W + colGap) * 3, 10, col4W, 16) : EndIf
  ResizeFluentCombo(#COMBO_AC_CHANNELS, 14 + (col4W + colGap) * 3, 30, col4W, 25)
  
  If gCardACVol : ResizeCard(gCardACVol, #PAD, 220, cw, 68) : EndIf
  ResizeFluentSlider(#TRACK_AC_VOLUME, 14, 32, 320 + dW, 24)
  If IsGadget(#TXT_AC_VOLUME_VAL) : ResizeGadget(#TXT_AC_VOLUME_VAL, 342 + dW, 35, 118, 18) : EndIf
  If gLblACNorm : ResizeGadget(gLblACNorm, 474 + dW, 10, 232, 16) : EndIf
  ResizeFluentCombo(#COMBO_AC_NORM, 474 + dW, 30, 232, 25)
  
  colGap = 20
  Protected halfAC = (cardIn - 28 - colGap) / 2
  Protected rightAC = 14 + halfAC + colGap
  If gCardACMeta : ResizeCard(gCardACMeta, #PAD, 298, cw, 146) : EndIf
  ResizeFluentInput(#STR_AC_META_TITLE, 60, 38, halfAC - 46, 25)
  If gLblACArtist : ResizeGadget(gLblACArtist, rightAC, 42, 42, 18) : EndIf
  ResizeFluentInput(#STR_AC_META_ARTIST, rightAC + 46, 38, halfAC - 46, 25)
  ResizeFluentInput(#STR_AC_META_ALBUM, 60, 70, halfAC - 46, 25)
  If gLblACYear : ResizeGadget(gLblACYear, rightAC, 74, 42, 18) : EndIf
  ResizeFluentInput(#STR_AC_META_YEAR, rightAC + 46, 70, halfAC - 46, 25)
  ResizeFluentInput(#STR_AC_META_GENRE, 60, 102, 150 + dW / 3, 25)
  If gLblACDesc : ResizeGadget(gLblACDesc, 230 + dW / 3, 106, 70, 18) : EndIf
  ResizeFluentInput(#STR_AC_META_DESC, 304 + dW / 3, 102, cardIn - 14 - (304 + dW / 3), 25)
  
  ResizeFluentCheckBox(#CHK_CUSTOM_SAVE_AC, #PAD, chkY, 320, 22)
  ResizeFluentButton(#BTN_AC_CONVERT, #PAD, btnY, 140, #BH)
  If IsGadget(#BTN_CANCEL_AC) : ResizeGadget(#BTN_CANCEL_AC, #PAD + 148, btnY, 90, #BH) : EndIf
  If IsGadget(#BTN_OPEN_FOLDER_AC) : ResizeGadget(#BTN_OPEN_FOLDER_AC, ofX, btnY, #OF_W, #BH) : EndIf
  ResizeFluentProgress(#PROG_AC, #PAD, progY + 1, cw, 6)
  If IsGadget(#TXT_STATUS_AC) : ResizeGadget(#TXT_STATUS_AC, #PAD, statY, cw, 18) : EndIf
  
  ; ---------------- PAGE 7: AUDIO TO TEXT ----------------
  If gCardTRTop : ResizeCard(gCardTRTop, #PAD, 64, cw, 66) : EndIf
  ResizeFluentInput(#STR_TR_INPUT, 12, 8, 606 + dW, 24)
  ResizeFluentButton(#BTN_BROWSE_TR, 626 + dW, 8, 82, 24)
  ResizeFluentInfoBar(#TXT_TR_INFO, 12, 35, 696 + dW, 22)
  
  If gCardTRModel : ResizeCard(gCardTRModel, #PAD, 138, cw, 80) : EndIf
  ResizeFluentInput(#STR_TR_MODEL, 68, 10, 550 + dW, 24)
  ResizeFluentButton(#BTN_BROWSE_TR_MODEL, 626 + dW, 10, 82, 24)
  ResizeFluentCombo(#COMBO_TR_LANG, 86, 44, 210 + dW / 2, 24)
  If gLblTRHw : ResizeGadget(gLblTRHw, 326 + dW / 2, 47, 68, 18) : EndIf
  ResizeFluentCombo(#COMBO_TR_DEVICE, 398 + dW / 2, 44, cardIn - 14 - (398 + dW / 2), 24)
  
  If gCardTROut : ResizeCard(gCardTROut, #PAD, 226, cw, 356 + dH) : EndIf
  ResizeFluentCheckBox(#CHK_TR_SEGMENTED, 386 + dW, 8, 112, 22)
  ResizeFluentButton(#BTN_TR_COPY, 506 + dW, 6, 96, 26)
  ResizeFluentButton(#BTN_TR_SAVE_AS, 610 + dW, 6, 98, 26)
  If IsGadget(#EDIT_TR_OUTPUT) : ResizeGadget(#EDIT_TR_OUTPUT, 12, 38, 696 + dW, 286 + dH) : EndIf
  If IsGadget(#TXT_TR_STATS) : ResizeGadget(#TXT_TR_STATS, 340 + dW, 330 + dH, 368, 18) : EndIf
  
  ResizeFluentButton(#BTN_TR_START, #PAD, btnY, 150, #BH)
  If IsGadget(#BTN_CANCEL_TR) : ResizeGadget(#BTN_CANCEL_TR, #PAD + 158, btnY, 90, #BH) : EndIf
  If IsGadget(#BTN_OPEN_FOLDER_TR) : ResizeGadget(#BTN_OPEN_FOLDER_TR, ofX, btnY, #OF_W, #BH) : EndIf
  ResizeFluentProgress(#PROG_TR, #PAD, progY + 1, cw, 6)
  If IsGadget(#TXT_STATUS_TR) : ResizeGadget(#TXT_STATUS_TR, #PAD, statY, 500 + dW, 18) : EndIf
  If IsGadget(#TXT_TR_SYSUSAGE) : ResizeGadget(#TXT_TR_SYSUSAGE, #PAD + 505 + dW, statY, 215, 18) : EndIf
  
  ; ---------------- PAGE 8: IMAGE CONVERT ----------------
  If gCardICTop : ResizeCard(gCardICTop, #PAD, 64, cw, 66) : EndIf
  ResizeFluentInput(#STR_IMG_INPUT, 150, 8, 468 + dW, 24)
  ResizeFluentButton(#BTN_BROWSE_IMG, 626 + dW, 8, 82, 24)
  ResizeFluentInfoBar(#TXT_IMG_INFO, 12, 35, 696 + dW, 22)
  
  If gCardICOpts : ResizeCard(gCardICOpts, #PAD, 136, cw, 54) : EndIf
  ResizeFluentSlider(#TRACK_IMG_QUALITY, 380, 14, 270 + dW, 24)
  If IsGadget(#TXT_IMG_QUALITY_VAL) : ResizeGadget(#TXT_IMG_QUALITY_VAL, 658 + dW, 17, 48, 18) : EndIf
  
  ResizeFluentTable(#LIST_IMG_FILES, #PAD, 198, cw, chkY - 206)
  
  ResizeFluentCheckBox(#CHK_CUSTOM_SAVE_IMG, #PAD, chkY, 320, 22)
  ResizeFluentButton(#BTN_IMG_CONVERT, #PAD, btnY, 140, #BH)
  If IsGadget(#BTN_CANCEL_IMG) : ResizeGadget(#BTN_CANCEL_IMG, #PAD + 148, btnY, 90, #BH) : EndIf
  If IsGadget(#BTN_OPEN_FOLDER_IMG) : ResizeGadget(#BTN_OPEN_FOLDER_IMG, ofX, btnY, #OF_W, #BH) : EndIf
  ResizeFluentProgress(#PROG_IMG, #PAD, progY + 1, cw, 6)
  If IsGadget(#TXT_STATUS_IMG) : ResizeGadget(#TXT_STATUS_IMG, #PAD, statY, cw, 18) : EndIf
  
  ; ---------------- PAGE 9: IMAGE SIZE ----------------
  If gCardISTop : ResizeCard(gCardISTop, #PAD, 64, cw, 66) : EndIf
  ResizeFluentInput(#STR_IMGSZ_INPUT, 150, 8, 468 + dW, 24)
  ResizeFluentButton(#BTN_BROWSE_IMGSZ, 626 + dW, 8, 82, 24)
  ResizeFluentInfoBar(#TXT_IMGSZ_INFO, 12, 35, 696 + dW, 22)
  
  If gCardISScale : ResizeCard(gCardISScale, #PAD, 136, cw, 80) : EndIf
  ResizeFluentCheckBox(#CHK_IMGSZ_SLIDER, 634 + dW, 6, 72, 22)
  ResizeFluentSlider(#TRACK_IMGSZ_SCALE, 64, 29, 558 + dW, 24)
  If IsGadget(#TXT_IMGSZ_NEW) : ResizeGadget(#TXT_IMGSZ_NEW, 350 + dW / 2, 56, 340 + dW / 2, 16) : EndIf
  
  If gCardISDim : ResizeCard(gCardISDim, #PAD, 222, cw, 46) : EndIf
  If gCardISAlgo : ResizeCard(gCardISAlgo, #PAD, 274, cw, 46) : EndIf
  ResizeFluentSlider(#TRACK_IMGSZ_QUALITY, 452, 11, 204 + dW, 24)
  If IsGadget(#TXT_IMGSZ_QUALITY_VAL) : ResizeGadget(#TXT_IMGSZ_QUALITY_VAL, 662 + dW, 14, 44, 18) : EndIf
  
  ResizeFluentTable(#LIST_IMGSZ_FILES, #PAD, 326, cw, chkY - 332)
  
  ResizeFluentCheckBox(#CHK_CUSTOM_SAVE_IMGSZ, #PAD, chkY, 320, 22)
  ResizeFluentButton(#BTN_IMGSZ_RESIZE, #PAD, btnY, 140, #BH)
  If IsGadget(#BTN_CANCEL_IMGSZ) : ResizeGadget(#BTN_CANCEL_IMGSZ, #PAD + 148, btnY, 90, #BH) : EndIf
  If IsGadget(#BTN_OPEN_FOLDER_IMGSZ) : ResizeGadget(#BTN_OPEN_FOLDER_IMGSZ, ofX, btnY, #OF_W, #BH) : EndIf
  ResizeFluentProgress(#PROG_IMGSZ, #PAD, progY + 1, cw, 6)
  If IsGadget(#TXT_STATUS_IMGSZ) : ResizeGadget(#TXT_STATUS_IMGSZ, #PAD, statY, cw, 18) : EndIf
  
  ; ---------------- PAGE 10: METADATA REMOVER ----------------
  If gCardIMTop : ResizeCard(gCardIMTop, #PAD, 64, cw, 66) : EndIf
  ResizeFluentInput(#STR_IMGMETA_INPUT, 150, 8, 468 + dW, 24)
  ResizeFluentButton(#BTN_BROWSE_IMGMETA, 626 + dW, 8, 82, 24)
  ResizeFluentInfoBar(#TXT_IMGMETA_INFO, 12, 35, 696 + dW, 22)
  
  If gCardIMOpts : ResizeCard(gCardIMOpts, #PAD, 136, cw, 54) : EndIf
  ResizeFluentCheckBox(#CHK_IMGMETA_KEEP_ORIENT, 248 + dW / 3, 16, 175, 22)
  ResizeFluentCheckBox(#CHK_IMGMETA_OVERWRITE, 456 + (dW * 2) / 3, 16, 230, 22)
  
  ResizeFluentTable(#LIST_IMGMETA_FILES, #PAD, 198, cw, chkY - 206)
  ResizeFluentTable(#LIST_IMGMETA_PREVIEW, #PAD, 198, cw, chkY - 206)
  
  ResizeFluentCheckBox(#CHK_CUSTOM_SAVE_IMGMETA, #PAD, chkY, 320, 22)
  ResizeFluentButton(#BTN_IMGMETA_REMOVE, #PAD, btnY, 155, #BH)
  If IsGadget(#BTN_CANCEL_IMGMETA) : ResizeGadget(#BTN_CANCEL_IMGMETA, #PAD + 163, btnY, 90, #BH) : EndIf
  ResizeFluentButton(#BTN_OPEN_FOLDER_IMGMETA, ofX, btnY, #OF_W, #BH)
  ResizeFluentProgress(#PROG_IMGMETA, #PAD, progY + 1, cw, 6)
  If IsGadget(#TXT_STATUS_IMGMETA) : ResizeGadget(#TXT_STATUS_IMGMETA, #PAD, statY, cw, 18) : EndIf
  
  ; ---------------- PAGE 11: DOWNLOAD VIDEO ----------------
  If gCardDLTop : ResizeCard(gCardDLTop, #PAD, 64, cw, 90) : EndIf
  ResizeFluentInput(#STR_DL_URL, 56, 8, 474 + dW, 24)
  ResizeFluentButton(#BTN_DL_PASTE, 538 + dW, 8, 76, 24)
  ResizeFluentButton(#BTN_DL_FETCH, 622 + dW, 8, 86, 24)
  ResizeFluentInfoBar(#TXT_DL_INFO, 12, 35, 696 + dW, 22)
  ResizeFluentInfoBar(#TXT_DL_SIZES, 12, 60, 696 + dW, 22)
  
  colGap = 18
  col2W = (cardIn - 28 - colGap) / 2
  If gCardDLOpts : ResizeCard(gCardDLOpts, #PAD, 164, cw, 94) : EndIf
  If gLblDLQual : ResizeGadget(gLblDLQual, 14, 10, col2W, 16) : EndIf
  ResizeFluentCombo(#COMBO_DL_QUALITY, 14, 30, col2W, 25)
  If gLblDLFmt : ResizeGadget(gLblDLFmt, 14 + col2W + colGap, 10, col2W, 16) : EndIf
  ResizeFluentCombo(#COMBO_DL_FORMAT, 14 + col2W + colGap, 30, col2W, 25)
  ResizeFluentCheckBox(#CHK_DL_SUBS, 14, 62, 260, 22)
  ResizeFluentCheckBox(#CHK_DL_PLAYLIST, 290 + dW / 2, 62, 240, 22)
  
  If gCardDLProxy : ResizeCard(gCardDLProxy, #PAD, 268, cw, 56) : EndIf
  If gLblDLHost : ResizeGadget(gLblDLHost, 316, 19, 34, 18) : EndIf
  ResizeFluentInput(#STR_DL_PROXY_HOST, 352, 15, 200 + dW, 24)
  If gLblDLPort : ResizeGadget(gLblDLPort, 562 + dW, 19, 36, 18) : EndIf
  ResizeFluentInput(#STR_DL_PROXY_PORT, 600 + dW, 15, 104, 24)
  
  If gCardDLLog : ResizeCard(gCardDLLog, #PAD, 334, cw, 222 + dH) : EndIf
  If IsGadget(#EDIT_DL_LOG) : ResizeGadget(#EDIT_DL_LOG, 12, 32, 696 + dW, 178 + dH) : EndIf
  
  ResizeFluentCheckBox(#CHK_CUSTOM_SAVE_DL, #PAD, chkY, 320, 22)
  ResizeFluentButton(#BTN_DL_START, #PAD, btnY, 150, #BH)
  If IsGadget(#BTN_CANCEL_DL) : ResizeGadget(#BTN_CANCEL_DL, #PAD + 158, btnY, 90, #BH) : EndIf
  If IsGadget(#BTN_PLAY_DL) : ResizeGadget(#BTN_PLAY_DL, plX, btnY, #PL_W, #BH) : EndIf
  If IsGadget(#BTN_OPEN_FOLDER_DL) : ResizeGadget(#BTN_OPEN_FOLDER_DL, ofX, btnY, #OF_W, #BH) : EndIf
  ResizeFluentProgress(#PROG_DL, #PAD, progY + 1, cw, 6)
  If IsGadget(#TXT_STATUS_DL) : ResizeGadget(#TXT_STATUS_DL, #PAD, statY, cw, 18) : EndIf
EndProcedure

Procedure.i MainWindowCallback(hWnd, uMsg, wParam, lParam)
  Select uMsg
    Case #WM_NCCALCSIZE
      If wParam
        ProcedureReturn 0
      EndIf
      
    Case #WM_NCACTIVATE
      ; Prevent Windows from drawing a classic non-client border when focus changes
      ProcedureReturn 1
      
    Case #WM_NCPAINT
      ; Suppress default non-client frame painting on borderless window
      ProcedureReturn 0
      
    Case #WM_GETMINMAXINFO
      Protected *mmi.MINMAXINFO = lParam
      If *mmi
        *mmi\ptMinTrackSize\x = DesktopScaledX(960)
        *mmi\ptMinTrackSize\y = DesktopScaledY(720)
        Protected hMon = MonitorFromWindow_(hWnd, #MONITOR_DEFAULTTONEAREST)
        If hMon
          Protected mi.MONITORINFO
          mi\cbSize = SizeOf(MONITORINFO)
          If GetMonitorInfo_(hMon, @mi)
            *mmi\ptMaxPosition\x = mi\rcWork\left - mi\rcMonitor\left
            *mmi\ptMaxPosition\y = mi\rcWork\top - mi\rcMonitor\top
            *mmi\ptMaxSize\x = mi\rcWork\right - mi\rcWork\left
            *mmi\ptMaxSize\y = mi\rcWork\bottom - mi\rcWork\top
          EndIf
        EndIf
        ProcedureReturn 0
      EndIf
      
    Case #WM_NCHITTEST
      If IsZoomed_(hWnd) = 0
        Protected rc.RECT
        GetWindowRect_(hWnd, @rc)
        Protected mx = lParam & $FFFF
        If mx >= 32768 : mx - 65536 : EndIf
        Protected my = (lParam >> 16) & $FFFF
        If my >= 32768 : my - 65536 : EndIf
        Protected border = DesktopScaledX(6)
        Protected onL = Bool(mx >= rc\left And mx < rc\left + border)
        Protected onR = Bool(mx <= rc\right And mx > rc\right - border)
        Protected onT = Bool(my >= rc\top And my < rc\top + border)
        Protected onB = Bool(my <= rc\bottom And my > rc\bottom - border)
        
        If onT And onL : ProcedureReturn #HTTOPLEFT : EndIf
        If onT And onR : ProcedureReturn #HTTOPRIGHT : EndIf
        If onB And onL : ProcedureReturn #HTBOTTOMLEFT : EndIf
        If onB And onR : ProcedureReturn #HTBOTTOMRIGHT : EndIf
        If onL : ProcedureReturn #HTLEFT : EndIf
        If onR : ProcedureReturn #HTRIGHT : EndIf
        If onT : ProcedureReturn #HTTOP : EndIf
        If onB : ProcedureReturn #HTBOTTOM : EndIf
      EndIf
  EndSelect
  ProcedureReturn #PB_ProcessPureBasicEvents
EndProcedure

If OpenWindow(#WIN_MAIN, 0, 0, 960, 720, #APP_TITLE, #PB_Window_BorderLess | #PB_Window_ScreenCentered)
  SetWindowLongPtr_(WindowID(#WIN_MAIN), #GWL_STYLE, GetWindowLongPtr_(WindowID(#WIN_MAIN), #GWL_STYLE) | #WS_MINIMIZEBOX | #WS_MAXIMIZEBOX | #WS_THICKFRAME)
  SetWindowCallback(@MainWindowCallback(), #WIN_MAIN)
  SmartWindowRefresh(#WIN_MAIN, #True)
  Define dwmLib = OpenLibrary(#PB_Any, "dwmapi.dll")
  If dwmLib
    Define cornerPref.l = 2 ; DWMWCP_ROUND (Windows 11)
    CallFunction(dwmLib, "DwmSetWindowAttribute", WindowID(#WIN_MAIN), 33, @cornerPref, 4)
    Define borderNone.l = $FFFFFFFE ; DWMWA_COLOR_NONE (hide Win11 1px frame border)
    CallFunction(dwmLib, "DwmSetWindowAttribute", WindowID(#WIN_MAIN), 34, @borderNone, 4)
    CloseLibrary(dwmLib)
  EndIf
  EnableWindowDrop(#WIN_MAIN, #PB_Drop_Files, #PB_Drag_Copy)
  
  CatchImage(#IMG_TAB_VIDEO, ?IconVideo)
  CatchImage(#IMG_TAB_AUDIO, ?IconAudio)
  CatchImage(#IMG_TAB_IMAGE, ?IconImage)
  CatchImage(#IMG_NAV_0, ?Nav0) : CatchImage(#IMG_NAV_0_ACT, ?Nav0Act)
  CatchImage(#IMG_NAV_1, ?Nav1) : CatchImage(#IMG_NAV_1_ACT, ?Nav1Act)
  CatchImage(#IMG_NAV_2, ?Nav2) : CatchImage(#IMG_NAV_2_ACT, ?Nav2Act)
  CatchImage(#IMG_NAV_3, ?Nav3) : CatchImage(#IMG_NAV_3_ACT, ?Nav3Act)
  CatchImage(#IMG_NAV_4, ?Nav4) : CatchImage(#IMG_NAV_4_ACT, ?Nav4Act)
  CatchImage(#IMG_NAV_5, ?Nav5) : CatchImage(#IMG_NAV_5_ACT, ?Nav5Act)
  CatchImage(#IMG_NAV_6, ?Nav6) : CatchImage(#IMG_NAV_6_ACT, ?Nav6Act)
  CatchImage(#IMG_NAV_7, ?Nav7) : CatchImage(#IMG_NAV_7_ACT, ?Nav7Act)
  CatchImage(#IMG_NAV_8, ?Nav8) : CatchImage(#IMG_NAV_8_ACT, ?Nav8Act)
  CatchImage(#IMG_NAV_9, ?Nav9) : CatchImage(#IMG_NAV_9_ACT, ?Nav9Act)
  If FileSize(gAppDir + "icons\d3001.png") > 0
    LoadImage(#IMG_WELCOME, gAppDir + "icons\d3001.png")
  EndIf
  InitFluentTheme()
  SetWindowColor(#WIN_MAIN, gColCanvas)
  
  CanvasGadget(#CANVAS_HEADER, 0, 0, 960, 40)
  DrawFluentHeader()
  
  CanvasGadget(#CANVAS_SIDEBAR, 0, 40, 200, 680)
  DrawFluentSidebar()
  
  ; ============================================
  ; WELCOME SCREEN (No active tab on startup)
  ; ============================================
  gWelcomeContainer = ContainerGadget(#PB_Any, 200, 40, 760, 680, #PB_Container_Borderless)
  SetGadgetColor(gWelcomeContainer, #PB_Gadget_BackColor, gColCanvas)
  CanvasGadget(#CANVAS_WELCOME, 0, 0, 760, 680)
  DrawWelcomeScreen()
  CloseGadgetList()
  
  Define tmpLbl.i, tmpCard.i
  
  ; ============================================
  ; PAGE 0: MERGE VIDEO
  ; ============================================
  gPageContainers(0) = ContainerGadget(#PB_Any, 200, 40, 760, 680, #PB_Container_Borderless)
  SetGadgetColor(gPageContainers(0), #PB_Gadget_BackColor, gColCanvas)
  CreatePageHeader(#PAD, 14, "Merge Video", "Combine multiple MP4 video parts sequentially without re-encoding.", 510)
  CanvasGadget(#BTN_MV_VIEW, #PAD + #CONTENT_W - 198, 20, 198, 28)
  DrawMVViewSwitcher()
  
  gCardMVTop = CreateCard(#PAD, 64, #CONTENT_W, 44)
    CreateFluentCombo(#COMBO_MV_MODE, 12, 10, 130, 24)
    AddGadgetItem(#COMBO_MV_MODE, -1, "Single File")
    AddGadgetItem(#COMBO_MV_MODE, -1, "Folder (Batch)")
    AddGadgetItem(#COMBO_MV_MODE, -1, "Multiple Files")
    SetGadgetState(#COMBO_MV_MODE, 1)
    CreateFluentInput(#STR_FOLDER, 150, 10, 468, 24, "", #PB_String_ReadOnly, gColSurfaceSub)
    CreateFluentButton(#BTN_BROWSE, 626, 10, 82, 24, "Browse...", 1, gColSurface)
  CloseGadgetList()
  
  gCardMVMain = CreateCard(#PAD, 116, #CONTENT_W, 392)
    ; Unified toolbar for List & Timeline
    CreateFluentButton(#BTN_SORT_AZ, 12, 8, 76, 26, "Sort A-Z", 1, gColSurface)
    CreateFluentButton(#BTN_RELOAD_LIST, 94, 8, 64, 26, "Reload", 1, gColSurface)
    CreateFluentButton(#BTN_MOVE_UP, 166, 8, 28, 26, Chr($25B2), 1, gColSurface)
    CreateFluentButton(#BTN_MOVE_DOWN, 198, 8, 28, 26, Chr($25BC), 1, gColSurface)
    CreateFluentButton(#BTN_REMOVE_ITEM, 234, 8, 96, 26, "Remove Clip", 2, gColSurface)
    TextGadget(#TXT_MV_SUMMARY, 338, 13, 370, 18, "0 files", #PB_Text_Right)
    SetGadgetColor(#TXT_MV_SUMMARY, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(#TXT_MV_SUMMARY, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(#TXT_MV_SUMMARY, FontID(gFontBodySm))
    CreateFluentTable(#LIST_VIDEOS, 12, 42, 696, 136, "#", 40, "File Name", "Duration / Size", 170)
    CanvasGadget(#CANVAS_MV_TIMELINE, 12, 186, 696, 198)
    DrawMVTimeline()
  CloseGadgetList()
  
  ; Dedicated Audio Track Card (all audio controls grouped together)
  gCardMVAudio = CreateCard(#PAD, 516, #CONTENT_W, 68)
    CreateFluentButton(#BTN_MV_ADD_AUDIO, 12, 9, 98, 26, "+ Add Music", 1, gColSurface)
    CreateFluentButton(#BTN_MV_CLEAR_AUDIO, 116, 9, 64, 26, "Remove", 2, gColSurface)
    SetFluentButtonDisabled(#BTN_MV_CLEAR_AUDIO, #True)
    TextGadget(#TXT_MV_AUDIO_NAME, 188, 14, 206, 18, "No audio track")
    SetGadgetColor(#TXT_MV_AUDIO_NAME, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(#TXT_MV_AUDIO_NAME, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(#TXT_MV_AUDIO_NAME, FontID(gFontBodySm))
    TextGadget(#TXT_MV_FADEIN_LBL, 400, 14, 46, 18, "Fade In:")
    SetGadgetColor(#TXT_MV_FADEIN_LBL, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(#TXT_MV_FADEIN_LBL, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(#TXT_MV_FADEIN_LBL, FontID(gFontBodySm))
    CreateFluentInput(#STR_MV_FADEIN, 448, 10, 46, 24, "0.0", 0, gColSurface)
    DisableGadget(#STR_MV_FADEIN, #True)
    TextGadget(#TXT_MV_FADEOUT_LBL, 502, 14, 54, 18, "Fade Out:")
    SetGadgetColor(#TXT_MV_FADEOUT_LBL, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(#TXT_MV_FADEOUT_LBL, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(#TXT_MV_FADEOUT_LBL, FontID(gFontBodySm))
    CreateFluentInput(#STR_MV_FADEOUT, 558, 10, 46, 24, "0.0", 0, gColSurface)
    DisableGadget(#STR_MV_FADEOUT, #True)
    TextGadget(#TXT_MV_FADE_UNIT, 610, 14, 98, 18, "s (drag handles)")
    SetGadgetColor(#TXT_MV_FADE_UNIT, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(#TXT_MV_FADE_UNIT, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(#TXT_MV_FADE_UNIT, FontID(gFontBodySm))
    CreateFluentCheckBox(#CHK_MV_MUTE, 12, 41, 290, 22, "Mute original video audio (silent output)", gColSurface)
  CloseGadgetList()
  UpdateMVAudioControls()
  
  ; Sticky Footer Action Bar
  CreateFluentCheckBox(#CHK_CUSTOM_SAVE, #PAD, 602, 340, 22, "Save to custom folder (default: source folder)", gColCanvas)
  ButtonGadget(#BTN_CANCEL_MERGE, #PAD + #CONTENT_W - 252, 596, 86, #BH, "Cancel")
  HideGadget(#BTN_CANCEL_MERGE, #True)
  CreateFluentButton(#BTN_OPEN_FOLDER_MERGE, #PAD + #CONTENT_W - 270, 596, #OF_W, #BH, "Open Folder", 1)
  HideGadget(#BTN_OPEN_FOLDER_MERGE, #True)
  CreateFluentButton(#BTN_MERGE, #PAD + #CONTENT_W - 156, 596, 156, #BH, "Start Merge", 0)
  SetFluentButtonDisabled(#BTN_MERGE, #True)
  CreateFluentProgress(#PROG_MERGE, #PAD, #PROG_Y + 1, #CONTENT_W, 6)
  TextGadget(#TXT_STATUS_MERGE, #PAD, #STAT_Y, #CONTENT_W, 18, "Ready. Select a folder containing MP4 video parts.")
  SetGadgetColor(#TXT_STATUS_MERGE, #PB_Gadget_BackColor, gColCanvas) : SetGadgetFont(#TXT_STATUS_MERGE, FontID(gFontBodySm))
  CloseGadgetList()
  HideGadget(gPageContainers(0), #True)
  
  ; ============================================
  ; PAGE 1: VIDEO SIZE
  ; ============================================
  gPageContainers(1) = ContainerGadget(#PB_Any, 200, 40, 760, 680, #PB_Container_Borderless)
  SetGadgetColor(gPageContainers(1), #PB_Gadget_BackColor, gColCanvas)
  CreatePageHeader(#PAD, 14, "Video Size", "Compress MP4 video file size and scale resolution.")
  
  gCardVSTop = CreateCard(#PAD, 64, #CONTENT_W, 66)
    tmpLbl = TextGadget(#PB_Any, 12, 11, 85, 18, "Input Video:")
    SetGadgetFont(tmpLbl, FontID(gFontLabel)) : SetGadgetColor(tmpLbl, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(tmpLbl, #PB_Gadget_FrontColor, gColText)
    CreateFluentInput(#STR_INPUT_FILE, 100, 8, 518, 24, "", #PB_String_ReadOnly, gColSurfaceSub)
    CreateFluentButton(#BTN_BROWSE_FILE, 626, 8, 82, 24, "Browse...", 1, gColSurface)
    CreateFluentInfoBar(#TXT_FILE_INFO, 12, 35, 696, 22, "", gColSurface)
  CloseGadgetList()
  
  gCardVSQual = CreateCard(#PAD, 140, #CONTENT_W, 92)
    tmpLbl = TextGadget(#PB_Any, 14, 12, 260, 18, "Target File Size / Quality")
    SetGadgetColor(tmpLbl, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(tmpLbl, #PB_Gadget_FrontColor, gColText) : SetGadgetFont(tmpLbl, FontID(gFontLabel))
    CreateFluentCheckBox(#CHK_REDUCE_SIZE, 634, 10, 72, 22, "Enable", gColSurface)
    TextGadget(#TXT_SIZE_LABEL, 14, 50, 50, 18, "Quality:")
    SetGadgetColor(#TXT_SIZE_LABEL, #PB_Gadget_BackColor, gColSurface) : SetGadgetFont(#TXT_SIZE_LABEL, FontID(gFontBody))
    CreateFluentSlider(#TRACK_SIZE, 68, 47, 482, 24, 20, 100, 50, gColSurface)
    TextGadget(#TXT_SIZE_VAL, 560, 50, 146, 18, "50% (Approximate)")
    SetGadgetColor(#TXT_SIZE_VAL, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(#TXT_SIZE_VAL, #PB_Gadget_FrontColor, gColPrimary) : SetGadgetFont(#TXT_SIZE_VAL, FontID(gFontBodySm))
  CloseGadgetList()
  
  gCardVSDim = CreateCard(#PAD, 242, #CONTENT_W, 104)
    tmpLbl = TextGadget(#PB_Any, 14, 12, 260, 18, "Resolution Scaling")
    SetGadgetColor(tmpLbl, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(tmpLbl, #PB_Gadget_FrontColor, gColText) : SetGadgetFont(tmpLbl, FontID(gFontLabel))
    CreateFluentCheckBox(#CHK_REDUCE_DIM, 634, 10, 72, 22, "Enable", gColSurface)
    TextGadget(#TXT_DIM_LABEL, 14, 44, 46, 18, "Scale:")
    SetGadgetColor(#TXT_DIM_LABEL, #PB_Gadget_BackColor, gColSurface) : SetGadgetFont(#TXT_DIM_LABEL, FontID(gFontBody))
    CreateFluentSlider(#TRACK_DIM, 68, 41, 482, 24, 10, 100, 50, gColSurface)
    TextGadget(#TXT_DIM_ORIG, 14, 74, 300, 18, "Original: - x -")
    SetGadgetColor(#TXT_DIM_ORIG, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(#TXT_DIM_ORIG, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(#TXT_DIM_ORIG, FontID(gFontBodySm))
    TextGadget(#TXT_DIM_NEW, 350, 74, 340, 18, "New: - x -")
    SetGadgetColor(#TXT_DIM_NEW, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(#TXT_DIM_NEW, #PB_Gadget_FrontColor, gColText) : SetGadgetFont(#TXT_DIM_NEW, FontID(gFontBodySm))
  CloseGadgetList()
  
  CreateFluentCheckBox(#CHK_REMOVE_AUDIO, #PAD, 360, 230, 22, "Remove audio (mute video)", gColCanvas)
  CreateFluentCheckBox(#CHK_NOISE_REDUCE, 276, 360, 260, 22, "Reduce audio noise (denoise)", gColCanvas)
  
  CreateFluentCheckBox(#CHK_CUSTOM_SAVE_R, #PAD, #CHK_Y, 320, 22, "Choose a different save location", gColCanvas)
  CreateFluentButton(#BTN_REDUCE, #PAD, #BTN_Y, 140, #BH, "Reduce", 0)
  SetFluentButtonDisabled(#BTN_REDUCE, #True)
  ButtonGadget(#BTN_CANCEL_REDUCE, #PAD + 148, #BTN_Y, 90, #BH, "Cancel")
  HideGadget(#BTN_CANCEL_REDUCE, #True)
  ButtonGadget(#BTN_PLAY_VIDEO, #PL_X, #BTN_Y, #PL_W, #BH, "Play Video")
  HideGadget(#BTN_PLAY_VIDEO, #True)
  ButtonGadget(#BTN_OPEN_FOLDER_REDUCE, #OF_X, #BTN_Y, #OF_W, #BH, "Open Folder")
  HideGadget(#BTN_OPEN_FOLDER_REDUCE, #True)
  CreateFluentProgress(#PROG_REDUCE, #PAD, #PROG_Y + 1, #CONTENT_W, 6)
  TextGadget(#TXT_STATUS_REDUCE, #PAD, #STAT_Y, #CONTENT_W, 18, "Ready. Select an MP4 video file.")
  SetGadgetColor(#TXT_STATUS_REDUCE, #PB_Gadget_BackColor, gColCanvas) : SetGadgetFont(#TXT_STATUS_REDUCE, FontID(gFontBodySm))
  CloseGadgetList()
  HideGadget(gPageContainers(1), #True)
  
  ; ============================================
  ; PAGE 2: VIDEO CONVERT
  ; ============================================
  gPageContainers(2) = ContainerGadget(#PB_Any, 200, 40, 760, 680, #PB_Container_Borderless)
  SetGadgetColor(gPageContainers(2), #PB_Gadget_BackColor, gColCanvas)
  CreatePageHeader(#PAD, 14, "Video Convert", "Convert video formats, adjust quality, resolution, frame rate, and audio.")
  
  gCardVCTop = CreateCard(#PAD, 64, #CONTENT_W, 66)
    tmpLbl = TextGadget(#PB_Any, 12, 11, 85, 18, "Input Video:")
    SetGadgetFont(tmpLbl, FontID(gFontLabel)) : SetGadgetColor(tmpLbl, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(tmpLbl, #PB_Gadget_FrontColor, gColText)
    CreateFluentInput(#STR_VC_INPUT, 100, 8, 518, 24, "", #PB_String_ReadOnly, gColSurfaceSub)
    CreateFluentButton(#BTN_BROWSE_VC, 626, 8, 82, 24, "Browse...", 1, gColSurface)
    CreateFluentInfoBar(#TXT_VC_INFO, 12, 35, 696, 22, "", gColSurface)
  CloseGadgetList()
  
  gCardVCMain = CreateCard(#PAD, 140, #CONTENT_W, 142)
    gLblVCFmt = TextGadget(#PB_Any, 14, 12, 300, 16, "Output Format") : SetGadgetColor(gLblVCFmt, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(gLblVCFmt, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(gLblVCFmt, FontID(gFontBodySm))
    CreateFluentCombo(#COMBO_VC_FORMAT, 14, 32, 336, 25)
    AddGadgetItem(#COMBO_VC_FORMAT, -1, "MP4 (H.264 - Universal)")
    AddGadgetItem(#COMBO_VC_FORMAT, -1, "MP4 (H.265 / HEVC - Smaller)")
    AddGadgetItem(#COMBO_VC_FORMAT, -1, "MKV (H.264 - Flexible)")
    AddGadgetItem(#COMBO_VC_FORMAT, -1, "MKV (H.265 / HEVC)")
    AddGadgetItem(#COMBO_VC_FORMAT, -1, "WebM (VP9 - Web)")
    AddGadgetItem(#COMBO_VC_FORMAT, -1, "MOV (H.264 - Apple / Edit)")
    AddGadgetItem(#COMBO_VC_FORMAT, -1, "AVI (MPEG-4 - Legacy)")
    AddGadgetItem(#COMBO_VC_FORMAT, -1, "GIF (Animated)")
    SetGadgetState(#COMBO_VC_FORMAT, 0)
    
    gLblVCQual = TextGadget(#PB_Any, 368, 12, 300, 16, "Quality / Compression") : SetGadgetColor(gLblVCQual, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(gLblVCQual, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(gLblVCQual, FontID(gFontBodySm))
    CreateFluentCombo(#COMBO_VC_QUALITY, 368, 32, 338, 25)
    AddGadgetItem(#COMBO_VC_QUALITY, -1, "Copy Video (Remux - Fastest)")
    AddGadgetItem(#COMBO_VC_QUALITY, -1, "High Quality (CRF 18)")
    AddGadgetItem(#COMBO_VC_QUALITY, -1, "Balanced / Medium (CRF 23)")
    AddGadgetItem(#COMBO_VC_QUALITY, -1, "Small Size (CRF 28)")
    AddGadgetItem(#COMBO_VC_QUALITY, -1, "Very Small (CRF 32)")
    SetGadgetState(#COMBO_VC_QUALITY, 2)
    
    gLblVCRes = TextGadget(#PB_Any, 14, 74, 210, 16, "Resolution") : SetGadgetColor(gLblVCRes, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(gLblVCRes, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(gLblVCRes, FontID(gFontBodySm))
    CreateFluentCombo(#COMBO_VC_RES, 14, 94, 220, 25)
    AddGadgetItem(#COMBO_VC_RES, -1, "Original (Keep)")
    AddGadgetItem(#COMBO_VC_RES, -1, "4K (2160p)")
    AddGadgetItem(#COMBO_VC_RES, -1, "1080p (Full HD)")
    AddGadgetItem(#COMBO_VC_RES, -1, "720p (HD)")
    AddGadgetItem(#COMBO_VC_RES, -1, "480p (SD)")
    AddGadgetItem(#COMBO_VC_RES, -1, "360p")
    SetGadgetState(#COMBO_VC_RES, 0)
    
    gLblVCFPS = TextGadget(#PB_Any, 250, 74, 210, 16, "Frame Rate (FPS)") : SetGadgetColor(gLblVCFPS, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(gLblVCFPS, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(gLblVCFPS, FontID(gFontBodySm))
    CreateFluentCombo(#COMBO_VC_FPS, 250, 94, 220, 25)
    AddGadgetItem(#COMBO_VC_FPS, -1, "Original (Keep)")
    AddGadgetItem(#COMBO_VC_FPS, -1, "60 fps")
    AddGadgetItem(#COMBO_VC_FPS, -1, "30 fps")
    AddGadgetItem(#COMBO_VC_FPS, -1, "24 fps")
    AddGadgetItem(#COMBO_VC_FPS, -1, "15 fps")
    AddGadgetItem(#COMBO_VC_FPS, -1, "10 fps")
    SetGadgetState(#COMBO_VC_FPS, 0)
    
    gLblVCPreset = TextGadget(#PB_Any, 486, 74, 210, 16, "Encoding Speed") : SetGadgetColor(gLblVCPreset, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(gLblVCPreset, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(gLblVCPreset, FontID(gFontBodySm))
    CreateFluentCombo(#COMBO_VC_PRESET, 486, 94, 220, 25)
    AddGadgetItem(#COMBO_VC_PRESET, -1, "Fast")
    AddGadgetItem(#COMBO_VC_PRESET, -1, "Medium (Balanced)")
    AddGadgetItem(#COMBO_VC_PRESET, -1, "Slow (Smaller file)")
    SetGadgetState(#COMBO_VC_PRESET, 1)
  CloseGadgetList()
  
  gCardVCAudio = CreateCard(#PAD, 292, #CONTENT_W, 74)
    gLblVCAudio = TextGadget(#PB_Any, 14, 12, 300, 16, "Audio Track") : SetGadgetColor(gLblVCAudio, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(gLblVCAudio, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(gLblVCAudio, FontID(gFontBodySm))
    CreateFluentCombo(#COMBO_VC_AUDIO, 14, 32, 336, 25)
    AddGadgetItem(#COMBO_VC_AUDIO, -1, "Auto (Recommended)")
    AddGadgetItem(#COMBO_VC_AUDIO, -1, "Copy Original (No re-encode)")
    AddGadgetItem(#COMBO_VC_AUDIO, -1, "AAC 192k (High)")
    AddGadgetItem(#COMBO_VC_AUDIO, -1, "AAC 128k (Standard)")
    AddGadgetItem(#COMBO_VC_AUDIO, -1, "Mute / Remove Audio")
    SetGadgetState(#COMBO_VC_AUDIO, 0)
    
    TextGadget(#TXT_VC_HINT, 368, 36, 338, 24, "H.264 + AAC: best compatibility across all devices.")
    SetGadgetColor(#TXT_VC_HINT, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(#TXT_VC_HINT, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(#TXT_VC_HINT, FontID(gFontBodySm))
  CloseGadgetList()
  
  CreateFluentCheckBox(#CHK_CUSTOM_SAVE_VC, #PAD, #CHK_Y, 320, 22, "Choose a different save location", gColCanvas)
  CreateFluentButton(#BTN_VC_CONVERT, #PAD, #BTN_Y, 140, #BH, "Convert Video", 0)
  SetFluentButtonDisabled(#BTN_VC_CONVERT, #True)
  ButtonGadget(#BTN_CANCEL_VC, #PAD + 148, #BTN_Y, 90, #BH, "Cancel")
  HideGadget(#BTN_CANCEL_VC, #True)
  ButtonGadget(#BTN_PLAY_VC, #PL_X, #BTN_Y, #PL_W, #BH, "Play Video")
  HideGadget(#BTN_PLAY_VC, #True)
  ButtonGadget(#BTN_OPEN_FOLDER_VC, #OF_X, #BTN_Y, #OF_W, #BH, "Open Folder")
  HideGadget(#BTN_OPEN_FOLDER_VC, #True)
  CreateFluentProgress(#PROG_VC, #PAD, #PROG_Y + 1, #CONTENT_W, 6)
  TextGadget(#TXT_STATUS_VC, #PAD, #STAT_Y, #CONTENT_W, 18, "Ready. Select a video file or drop one here.")
  SetGadgetColor(#TXT_STATUS_VC, #PB_Gadget_BackColor, gColCanvas) : SetGadgetFont(#TXT_STATUS_VC, FontID(gFontBodySm))
  CloseGadgetList()
  HideGadget(gPageContainers(2), #True)
  
  ; ============================================
  ; PAGE 3: CUT VIDEO
  ; ============================================
  gPageContainers(3) = ContainerGadget(#PB_Any, 200, 40, 760, 680, #PB_Container_Borderless)
  SetGadgetColor(gPageContainers(3), #PB_Gadget_BackColor, gColCanvas)
  CreatePageHeader(#PAD, 14, "Cut Video", "Play, trim Start/End, place Split lines, and manually delete unwanted clips.")
  
  gCardCutTop = CreateCard(#PAD, 64, #CONTENT_W, 58)
    tmpLbl = TextGadget(#PB_Any, 12, 9, 85, 18, "Input Video:")
    SetGadgetFont(tmpLbl, FontID(gFontLabel)) : SetGadgetColor(tmpLbl, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(tmpLbl, #PB_Gadget_FrontColor, gColText)
    CreateFluentInput(#STR_CUT_INPUT, 100, 6, 518, 24, "", #PB_String_ReadOnly, gColSurfaceSub)
    CreateFluentButton(#BTN_BROWSE_CUT, 626, 6, 82, 24, "Browse...", 1, gColSurface)
    CreateFluentInfoBar(#TXT_CUT_INFO, 12, 32, 696, 20, "", gColSurface)
  CloseGadgetList()
  
  gCardCutMain = CreateCard(#PAD, 128, #CONTENT_W, 376)
    ; Wide video preview viewport
    CanvasGadget(#CANVAS_CUT_PREVIEW, 12, 10, 696, 212)
    
    ; Left info: Timecode + [ Start / End ] trim buttons + output summary
    TextGadget(#TXT_CUT_TIME, 12, 230, 222, 18, "00:00:00.0  /  00:00:00.0")
    SetGadgetColor(#TXT_CUT_TIME, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(#TXT_CUT_TIME, #PB_Gadget_FrontColor, gColText) : SetGadgetFont(#TXT_CUT_TIME, FontID(gFontMono))
    CreateFluentButton(#BTN_CUT_SET_START, 12, 252, 64, 24, "[ Start", 1, gColSurface)
    CreateFluentButton(#BTN_CUT_SET_END, 80, 252, 64, 24, "End ]", 1, gColSurface)
    TextGadget(#TXT_CUT_SUMMARY, 148, 256, 88, 16, "00:00:00 (0)")
    SetGadgetColor(#TXT_CUT_SUMMARY, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(#TXT_CUT_SUMMARY, #PB_Gadget_FrontColor, gColPrimary) : SetGadgetFont(#TXT_CUT_SUMMARY, FontID(gFontBodySm))
    
    ; Center transport controls: [-5s] [-1s] ( Big Circular Play/Pause ) [+1s] [+5s]
    CreateFluentButton(#BTN_CUT_STEP_M5, 240, 240, 42, 28, "-5s", 1, gColSurface)
    CreateFluentButton(#BTN_CUT_STEP_M1, 286, 240, 42, 28, "-1s", 1, gColSurface)
    CanvasGadget(#BTN_CUT_PLAY_PAUSE, 338, 232, 44, 44)
    CreateFluentButton(#BTN_CUT_STEP_P1, 392, 240, 42, 28, "+1s", 1, gColSurface)
    CreateFluentButton(#BTN_CUT_STEP_P5, 438, 240, 42, 28, "+5s", 1, gColSurface)
    
    ; Right clip editing actions: Split / Delete / Reset
    CreateFluentButton(#BTN_CUT_SPLIT, 500, 240, 72, 28, "Split (S)", 1, gColSurface)
    CreateFluentButton(#BTN_CUT_DELETE_CLIP, 576, 240, 64, 28, "Delete", 2, gColSurface)
    CreateFluentButton(#BTN_CUT_CLEAR_CUTS, 644, 240, 64, 28, "Reset", 1, gColSurface)
    
    ; Full-width interactive clip timeline
    CanvasGadget(#CANVAS_CUT_TIMELINE, 12, 284, 696, 82)
    DrawCutPreview()
    DrawCutPlayButton()
    DrawCutTimeline()
    CutUpdateButtonsState()
  CloseGadgetList()
  
  gCardCutOpts = CreateCard(#PAD, 510, #CONTENT_W, 48)
    CreateFluentCheckBox(#CHK_CUT_FAST, 14, 13, 275, 22, "Fast cut without quality loss (Copy)", gColSurface, #True)
    TextGadget(#TXT_CUT_MODE_HINT, 294, 15, 178, 18, "Instant, nearest keyframe")
    SetGadgetColor(#TXT_CUT_MODE_HINT, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(#TXT_CUT_MODE_HINT, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(#TXT_CUT_MODE_HINT, FontID(gFontBodySm))
    
    gLblCutFPS = TextGadget(#PB_Any, 478, 15, 80, 18, "Preview FPS:")
    SetGadgetColor(gLblCutFPS, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(gLblCutFPS, #PB_Gadget_FrontColor, gColText) : SetGadgetFont(gLblCutFPS, FontID(gFontLabel))
    CreateFluentCombo(#COMBO_CUT_FPS, 560, 12, 146, 24)
    AddGadgetItem(#COMBO_CUT_FPS, -1, "Normal (Video FPS)")
    AddGadgetItem(#COMBO_CUT_FPS, -1, "15 FPS (Light)")
    SetGadgetState(#COMBO_CUT_FPS, 0)
  CloseGadgetList()
  
  CreateFluentCheckBox(#CHK_CUSTOM_SAVE_CUT, #PAD, #CHK_Y, 260, 22, "Choose a different save location", gColCanvas)
  TextGadget(#TXT_CUT_SEL, #PAD + 266, #CHK_Y + 3, #CONTENT_W - 266, 18, "Space: Play/Pause  |  S: Split  |  Del: Delete", #PB_Text_Right)
  SetGadgetColor(#TXT_CUT_SEL, #PB_Gadget_BackColor, gColCanvas) : SetGadgetColor(#TXT_CUT_SEL, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(#TXT_CUT_SEL, FontID(gFontBodySm))
  CreateFluentButton(#BTN_CUT_START, #PAD, #BTN_Y, 140, #BH, "Cut Video", 0)
  SetFluentButtonDisabled(#BTN_CUT_START, #True)
  ButtonGadget(#BTN_CANCEL_CUT, #PAD + 148, #BTN_Y, 90, #BH, "Cancel")
  HideGadget(#BTN_CANCEL_CUT, #True)
  ButtonGadget(#BTN_PLAY_CUT, #PL_X, #BTN_Y, #PL_W, #BH, "Play Video")
  HideGadget(#BTN_PLAY_CUT, #True)
  ButtonGadget(#BTN_OPEN_FOLDER_CUT, #OF_X, #BTN_Y, #OF_W, #BH, "Open Folder")
  HideGadget(#BTN_OPEN_FOLDER_CUT, #True)
  CreateFluentProgress(#PROG_CUT, #PAD, #PROG_Y + 1, #CONTENT_W, 6)
  TextGadget(#TXT_STATUS_CUT, #PAD, #STAT_Y, #CONTENT_W, 18, "Ready. Select a video file or drop one here.")
  SetGadgetColor(#TXT_STATUS_CUT, #PB_Gadget_BackColor, gColCanvas) : SetGadgetFont(#TXT_STATUS_CUT, FontID(gFontBodySm))
  CloseGadgetList()
  HideGadget(gPageContainers(3), #True)
  
  ; ============================================
  ; PAGE 4: MERGE AUDIO
  ; ============================================
  gPageContainers(4) = ContainerGadget(#PB_Any, 200, 40, 760, 680, #PB_Container_Borderless)
  SetGadgetColor(gPageContainers(4), #PB_Gadget_BackColor, gColCanvas)
  CreatePageHeader(#PAD, 14, "Merge Audio", "Combine multiple audio tracks into MP3, OGG, WAV, FLAC, and more.", 510)
  CanvasGadget(#BTN_MA_VIEW, #PAD + #CONTENT_W - 198, 20, 198, 28)
  DrawMAViewSwitcher()
  
  gCardMATop = CreateCard(#PAD, 64, #CONTENT_W, 44)
    CreateFluentCombo(#COMBO_MA_MODE, 12, 10, 130, 24)
    AddGadgetItem(#COMBO_MA_MODE, -1, "Single File")
    AddGadgetItem(#COMBO_MA_MODE, -1, "Folder (Batch)")
    AddGadgetItem(#COMBO_MA_MODE, -1, "Multiple Files")
    SetGadgetState(#COMBO_MA_MODE, 1)
    CreateFluentInput(#STR_MA_FOLDER, 150, 10, 468, 24, "", #PB_String_ReadOnly, gColSurfaceSub)
    CreateFluentButton(#BTN_MA_BROWSE, 626, 10, 82, 24, "Browse...", 1, gColSurface)
  CloseGadgetList()
  
  gCardMAMain = CreateCard(#PAD, 116, #CONTENT_W, 392)
    ; Unified toolbar for List & Timeline
    CreateFluentButton(#BTN_MA_SORT_AZ, 12, 8, 74, 26, "Sort A-Z", 1, gColSurface)
    CreateFluentButton(#BTN_MA_RELOAD_LIST, 90, 8, 58, 26, "Reload", 1, gColSurface)
    CreateFluentButton(#BTN_MA_MOVE_UP, 152, 8, 26, 26, Chr($25B2), 1, gColSurface)
    CreateFluentButton(#BTN_MA_MOVE_DOWN, 180, 8, 26, 26, Chr($25BC), 1, gColSurface)
    CreateFluentButton(#BTN_MA_ADD_SILENCE, 212, 8, 86, 26, "+ Silence", 1, gColSurface)
    CreateFluentButton(#BTN_MA_REMOVE_ITEM, 302, 8, 92, 26, "Remove Clip", 2, gColSurface)
    TextGadget(#TXT_MA_SUMMARY, 400, 13, 308, 18, "0 files", #PB_Text_Right)
    SetGadgetColor(#TXT_MA_SUMMARY, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(#TXT_MA_SUMMARY, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(#TXT_MA_SUMMARY, FontID(gFontBodySm))
    CreateFluentTable(#LIST_MA_FILES, 12, 42, 696, 176, "#", 40, "File Name", "Duration / Size", 170)
    CanvasGadget(#CANVAS_MA_TIMELINE, 12, 226, 696, 158)
    DrawMATimeline()
  CloseGadgetList()
  
  ; Output Format, Bitrate & Per-Clip Fade Card
  gCardMAFmt = CreateCard(#PAD, 516, #CONTENT_W, 68)
    tmpLbl = TextGadget(#PB_Any, 12, 13, 90, 18, "Output Format:")
    SetGadgetColor(tmpLbl, #PB_Gadget_BackColor, gColSurface) : SetGadgetFont(tmpLbl, FontID(gFontBody))
    CreateFluentCombo(#COMBO_MA_FORMAT, 104, 9, 160, 25)
    AddGadgetItem(#COMBO_MA_FORMAT, -1, "MP3 (.mp3)")
    AddGadgetItem(#COMBO_MA_FORMAT, -1, "OGG (.ogg)")
    AddGadgetItem(#COMBO_MA_FORMAT, -1, "M4A (.m4a)")
    AddGadgetItem(#COMBO_MA_FORMAT, -1, "WAV (.wav)")
    AddGadgetItem(#COMBO_MA_FORMAT, -1, "FLAC (.flac)")
    AddGadgetItem(#COMBO_MA_FORMAT, -1, "OPUS (.opus)")
    AddGadgetItem(#COMBO_MA_FORMAT, -1, "AAC (.aac)")
    AddGadgetItem(#COMBO_MA_FORMAT, -1, "WMA (.wma)")
    SetGadgetState(#COMBO_MA_FORMAT, 0)
    
    tmpLbl = TextGadget(#PB_Any, 284, 13, 48, 18, "Bitrate:")
    SetGadgetColor(tmpLbl, #PB_Gadget_BackColor, gColSurface) : SetGadgetFont(tmpLbl, FontID(gFontBody))
    CreateFluentCombo(#COMBO_MA_BITRATE, 334, 9, 100, 25)
    AddGadgetItem(#COMBO_MA_BITRATE, -1, "Auto")
    AddGadgetItem(#COMBO_MA_BITRATE, -1, "128k")
    AddGadgetItem(#COMBO_MA_BITRATE, -1, "192k")
    AddGadgetItem(#COMBO_MA_BITRATE, -1, "256k")
    AddGadgetItem(#COMBO_MA_BITRATE, -1, "320k")
    SetGadgetState(#COMBO_MA_BITRATE, 2)
    
    gLblMAHint = TextGadget(#PB_Any, 448, 13, 260, 18, "Shift+Click range  •  Drag to reorder", #PB_Text_Right)
    SetGadgetColor(gLblMAHint, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(gLblMAHint, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(gLblMAHint, FontID(gFontBodySm))
    
    TextGadget(#TXT_MA_FADEIN_LBL, 12, 44, 48, 18, "Fade In:")
    SetGadgetColor(#TXT_MA_FADEIN_LBL, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(#TXT_MA_FADEIN_LBL, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(#TXT_MA_FADEIN_LBL, FontID(gFontBodySm))
    CreateFluentInput(#STR_MA_FADEIN, 62, 40, 48, 22, "0.0", 0, gColSurface)
    DisableGadget(#STR_MA_FADEIN, #True)
    TextGadget(#TXT_MA_FADEOUT_LBL, 124, 44, 56, 18, "Fade Out:")
    SetGadgetColor(#TXT_MA_FADEOUT_LBL, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(#TXT_MA_FADEOUT_LBL, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(#TXT_MA_FADEOUT_LBL, FontID(gFontBodySm))
    CreateFluentInput(#STR_MA_FADEOUT, 182, 40, 48, 22, "0.0", 0, gColSurface)
    DisableGadget(#STR_MA_FADEOUT, #True)
    TextGadget(#TXT_MA_FADE_UNIT, 238, 44, 380, 18, "s  (drag handles on timeline for selected clip)")
    SetGadgetColor(#TXT_MA_FADE_UNIT, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(#TXT_MA_FADE_UNIT, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(#TXT_MA_FADE_UNIT, FontID(gFontBodySm))
  CloseGadgetList()
  UpdateMAFadeControls()
  
  ; Sticky Footer Action Bar
  CreateFluentCheckBox(#CHK_CUSTOM_SAVE_MA, #PAD, 602, 340, 22, "Save to custom folder (default: source folder)", gColCanvas)
  ButtonGadget(#BTN_CANCEL_MA, #PAD + #CONTENT_W - 252, 596, 86, #BH, "Cancel")
  HideGadget(#BTN_CANCEL_MA, #True)
  CreateFluentButton(#BTN_OPEN_FOLDER_MA, #PAD + #CONTENT_W - 270, 596, #OF_W, #BH, "Open Folder", 1)
  HideGadget(#BTN_OPEN_FOLDER_MA, #True)
  CreateFluentButton(#BTN_MA_MERGE, #PAD + #CONTENT_W - 156, 596, 156, #BH, "Start Merge", 0)
  SetFluentButtonDisabled(#BTN_MA_MERGE, #True)
  CreateFluentProgress(#PROG_MA, #PAD, #PROG_Y + 1, #CONTENT_W, 6)
  TextGadget(#TXT_STATUS_MA, #PAD, #STAT_Y, #CONTENT_W, 18, "Ready. Select a folder or drop audio files.")
  SetGadgetColor(#TXT_STATUS_MA, #PB_Gadget_BackColor, gColCanvas) : SetGadgetFont(#TXT_STATUS_MA, FontID(gFontBodySm))
  CloseGadgetList()
  HideGadget(gPageContainers(4), #True)
  
  ; ============================================
  ; PAGE 5: EXTRACT AUDIO
  ; ============================================
  gPageContainers(5) = ContainerGadget(#PB_Any, 200, 40, 760, 680, #PB_Container_Borderless)
  SetGadgetColor(gPageContainers(5), #PB_Gadget_BackColor, gColCanvas)
  CreatePageHeader(#PAD, 14, "Extract Audio", "Extract the audio track from any video file.")
  
  gCardEATop = CreateCard(#PAD, 64, #CONTENT_W, 66)
    tmpLbl = TextGadget(#PB_Any, 12, 11, 85, 18, "Input Video:")
    SetGadgetFont(tmpLbl, FontID(gFontLabel)) : SetGadgetColor(tmpLbl, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(tmpLbl, #PB_Gadget_FrontColor, gColText)
    CreateFluentInput(#STR_AUDIO_INPUT, 100, 8, 518, 24, "", #PB_String_ReadOnly, gColSurfaceSub)
    CreateFluentButton(#BTN_BROWSE_AUDIO, 626, 8, 82, 24, "Browse...", 1, gColSurface)
    CreateFluentInfoBar(#TXT_AUDIO_INFO, 12, 35, 696, 22, "", gColSurface)
  CloseGadgetList()
  
  gCardEAFmt = CreateCard(#PAD, 140, #CONTENT_W, 60)
    TextGadget(#TXT_FORMAT_LABEL, 14, 20, 100, 18, "Output Format:")
    SetGadgetColor(#TXT_FORMAT_LABEL, #PB_Gadget_BackColor, gColSurface) : SetGadgetFont(#TXT_FORMAT_LABEL, FontID(gFontLabel))
    CreateFluentCombo(#COMBO_FORMAT, 120, 17, 290, 25)
    AddGadgetItem(#COMBO_FORMAT, -1, "MP3 (lossy, universal)")
    AddGadgetItem(#COMBO_FORMAT, -1, "AAC / M4A (lossy, high quality)")
    AddGadgetItem(#COMBO_FORMAT, -1, "WAV (lossless, large)")
    AddGadgetItem(#COMBO_FORMAT, -1, "FLAC (lossless, compressed)")
    AddGadgetItem(#COMBO_FORMAT, -1, "OGG Vorbis (lossy, open)")
    AddGadgetItem(#COMBO_FORMAT, -1, "OPUS (lossy, best quality/size)")
    AddGadgetItem(#COMBO_FORMAT, -1, "Copy Original (fastest)")
    SetGadgetState(#COMBO_FORMAT, 0)
  CloseGadgetList()
  
  CreateFluentCheckBox(#CHK_CUSTOM_SAVE_A, #PAD, #CHK_Y, 320, 22, "Choose a different save location", gColCanvas)
  CreateFluentButton(#BTN_EXTRACT, #PAD, #BTN_Y, 140, #BH, "Extract Audio", 0)
  SetFluentButtonDisabled(#BTN_EXTRACT, #True)
  ButtonGadget(#BTN_CANCEL_EXTRACT, #PAD + 148, #BTN_Y, 90, #BH, "Cancel")
  HideGadget(#BTN_CANCEL_EXTRACT, #True)
  ButtonGadget(#BTN_PLAY_AUDIO, #PL_X, #BTN_Y, #PL_W, #BH, "Play Audio")
  HideGadget(#BTN_PLAY_AUDIO, #True)
  ButtonGadget(#BTN_OPEN_FOLDER_AUDIO, #OF_X, #BTN_Y, #OF_W, #BH, "Open Folder")
  HideGadget(#BTN_OPEN_FOLDER_AUDIO, #True)
  CreateFluentProgress(#PROG_AUDIO, #PAD, #PROG_Y + 1, #CONTENT_W, 6)
  TextGadget(#TXT_STATUS_AUDIO, #PAD, #STAT_Y, #CONTENT_W, 18, "Ready. Select a video file to extract audio.")
  SetGadgetColor(#TXT_STATUS_AUDIO, #PB_Gadget_BackColor, gColCanvas) : SetGadgetFont(#TXT_STATUS_AUDIO, FontID(gFontBodySm))
  CloseGadgetList()
  HideGadget(gPageContainers(5), #True)
  
  ; ============================================
  ; PAGE 6: AUDIO CONVERT
  ; ============================================
  gPageContainers(6) = ContainerGadget(#PB_Any, 200, 40, 760, 680, #PB_Container_Borderless)
  SetGadgetColor(gPageContainers(6), #PB_Gadget_BackColor, gColCanvas)
  CreatePageHeader(#PAD, 14, "Audio Convert", "Convert audio formats, adjust bitrate/sample rate, and edit ID3 tags.")
  
  gCardACTop = CreateCard(#PAD, 64, #CONTENT_W, 66)
    tmpLbl = TextGadget(#PB_Any, 12, 11, 85, 18, "Input Audio:")
    SetGadgetFont(tmpLbl, FontID(gFontLabel)) : SetGadgetColor(tmpLbl, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(tmpLbl, #PB_Gadget_FrontColor, gColText)
    CreateFluentInput(#STR_AC_INPUT, 100, 8, 518, 24, "", #PB_String_ReadOnly, gColSurfaceSub)
    CreateFluentButton(#BTN_BROWSE_AC, 626, 8, 82, 24, "Browse...", 1, gColSurface)
    CreateFluentInfoBar(#TXT_AC_INFO, 12, 35, 696, 22, "", gColSurface)
  CloseGadgetList()
  
  gCardACOpts = CreateCard(#PAD, 140, #CONTENT_W, 70)
    gLblACFmt = TextGadget(#PB_Any, 14, 10, 150, 16, "Format") : SetGadgetColor(gLblACFmt, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(gLblACFmt, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(gLblACFmt, FontID(gFontBodySm))
    CreateFluentCombo(#COMBO_AC_FORMAT, 14, 30, 160, 25)
    AddGadgetItem(#COMBO_AC_FORMAT, -1, "MP3")
    AddGadgetItem(#COMBO_AC_FORMAT, -1, "M4A")
    AddGadgetItem(#COMBO_AC_FORMAT, -1, "WAV")
    AddGadgetItem(#COMBO_AC_FORMAT, -1, "FLAC")
    AddGadgetItem(#COMBO_AC_FORMAT, -1, "OGG")
    SetGadgetState(#COMBO_AC_FORMAT, 0)
    
    gLblACBit = TextGadget(#PB_Any, 190, 10, 150, 16, "Bitrate") : SetGadgetColor(gLblACBit, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(gLblACBit, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(gLblACBit, FontID(gFontBodySm))
    CreateFluentCombo(#COMBO_AC_BITRATE, 190, 30, 160, 25)
    AddGadgetItem(#COMBO_AC_BITRATE, -1, "Auto")
    AddGadgetItem(#COMBO_AC_BITRATE, -1, "64k")
    AddGadgetItem(#COMBO_AC_BITRATE, -1, "128k")
    AddGadgetItem(#COMBO_AC_BITRATE, -1, "192k")
    AddGadgetItem(#COMBO_AC_BITRATE, -1, "256k")
    AddGadgetItem(#COMBO_AC_BITRATE, -1, "320k")
    SetGadgetState(#COMBO_AC_BITRATE, 0)
    
    gLblACSR = TextGadget(#PB_Any, 366, 10, 150, 16, "Sample Rate") : SetGadgetColor(gLblACSR, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(gLblACSR, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(gLblACSR, FontID(gFontBodySm))
    CreateFluentCombo(#COMBO_AC_SAMPLERATE, 366, 30, 160, 25)
    AddGadgetItem(#COMBO_AC_SAMPLERATE, -1, "Auto")
    AddGadgetItem(#COMBO_AC_SAMPLERATE, -1, "22050")
    AddGadgetItem(#COMBO_AC_SAMPLERATE, -1, "44100")
    AddGadgetItem(#COMBO_AC_SAMPLERATE, -1, "48000")
    SetGadgetState(#COMBO_AC_SAMPLERATE, 0)
    
    gLblACCh = TextGadget(#PB_Any, 542, 10, 150, 16, "Channels") : SetGadgetColor(gLblACCh, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(gLblACCh, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(gLblACCh, FontID(gFontBodySm))
    CreateFluentCombo(#COMBO_AC_CHANNELS, 542, 30, 164, 25)
    AddGadgetItem(#COMBO_AC_CHANNELS, -1, "Auto")
    AddGadgetItem(#COMBO_AC_CHANNELS, -1, "Mono")
    AddGadgetItem(#COMBO_AC_CHANNELS, -1, "Stereo")
    SetGadgetState(#COMBO_AC_CHANNELS, 0)
  CloseGadgetList()
  
  gCardACVol = CreateCard(#PAD, 220, #CONTENT_W, 68)
    tmpLbl = TextGadget(#PB_Any, 14, 10, 180, 16, "Volume / Amplify") : SetGadgetColor(tmpLbl, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(tmpLbl, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(tmpLbl, FontID(gFontBodySm))
    CreateFluentSlider(#TRACK_AC_VOLUME, 14, 32, 320, 24, 10, 400, 100, gColSurface)
    TextGadget(#TXT_AC_VOLUME_VAL, 342, 35, 118, 18, "100% (Original)")
    SetGadgetColor(#TXT_AC_VOLUME_VAL, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(#TXT_AC_VOLUME_VAL, #PB_Gadget_FrontColor, gColPrimary) : SetGadgetFont(#TXT_AC_VOLUME_VAL, FontID(gFontBodySm))
    
    gLblACNorm = TextGadget(#PB_Any, 474, 10, 232, 16, "Normalize / Limiter") : SetGadgetColor(gLblACNorm, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(gLblACNorm, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(gLblACNorm, FontID(gFontBodySm))
    CreateFluentCombo(#COMBO_AC_NORM, 474, 30, 232, 25)
    AddGadgetItem(#COMBO_AC_NORM, -1, "None")
    AddGadgetItem(#COMBO_AC_NORM, -1, "Limiter (Prevent Clipping)")
    AddGadgetItem(#COMBO_AC_NORM, -1, "Normalize (Loudnorm)")
    AddGadgetItem(#COMBO_AC_NORM, -1, "Dynamic Normalize")
    SetGadgetState(#COMBO_AC_NORM, 0)
  CloseGadgetList()
  
  gCardACMeta = CreateCard(#PAD, 298, #CONTENT_W, 146)
    tmpLbl = TextGadget(#PB_Any, 14, 12, 220, 18, "Metadata (ID3 Tags)")
    SetGadgetColor(tmpLbl, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(tmpLbl, #PB_Gadget_FrontColor, gColText) : SetGadgetFont(tmpLbl, FontID(gFontLabel))
    tmpLbl = TextGadget(#PB_Any, 14, 42, 42, 18, "Title:") : SetGadgetColor(tmpLbl, #PB_Gadget_BackColor, gColSurface) : SetGadgetFont(tmpLbl, FontID(gFontBody))
    CreateFluentInput(#STR_AC_META_TITLE, 60, 38, 286, 25, "", 0, gColSurface)
    gLblACArtist = TextGadget(#PB_Any, 366, 42, 42, 18, "Artist:") : SetGadgetColor(gLblACArtist, #PB_Gadget_BackColor, gColSurface) : SetGadgetFont(gLblACArtist, FontID(gFontBody))
    CreateFluentInput(#STR_AC_META_ARTIST, 412, 38, 294, 25, "", 0, gColSurface)
    tmpLbl = TextGadget(#PB_Any, 14, 74, 42, 18, "Album:") : SetGadgetColor(tmpLbl, #PB_Gadget_BackColor, gColSurface) : SetGadgetFont(tmpLbl, FontID(gFontBody))
    CreateFluentInput(#STR_AC_META_ALBUM, 60, 70, 286, 25, "", 0, gColSurface)
    gLblACYear = TextGadget(#PB_Any, 366, 74, 42, 18, "Year:") : SetGadgetColor(gLblACYear, #PB_Gadget_BackColor, gColSurface) : SetGadgetFont(gLblACYear, FontID(gFontBody))
    CreateFluentInput(#STR_AC_META_YEAR, 412, 70, 120, 25, "", 0, gColSurface)
    tmpLbl = TextGadget(#PB_Any, 14, 106, 42, 18, "Genre:") : SetGadgetColor(tmpLbl, #PB_Gadget_BackColor, gColSurface) : SetGadgetFont(tmpLbl, FontID(gFontBody))
    CreateFluentInput(#STR_AC_META_GENRE, 60, 102, 150, 25, "", 0, gColSurface)
    gLblACDesc = TextGadget(#PB_Any, 230, 106, 70, 18, "Description:") : SetGadgetColor(gLblACDesc, #PB_Gadget_BackColor, gColSurface) : SetGadgetFont(gLblACDesc, FontID(gFontBody))
    CreateFluentInput(#STR_AC_META_DESC, 304, 102, 402, 25, "", 0, gColSurface)
  CloseGadgetList()
  
  CreateFluentCheckBox(#CHK_CUSTOM_SAVE_AC, #PAD, #CHK_Y, 320, 22, "Choose a different save location", gColCanvas)
  CreateFluentButton(#BTN_AC_CONVERT, #PAD, #BTN_Y, 140, #BH, "Convert Audio", 0)
  SetFluentButtonDisabled(#BTN_AC_CONVERT, #True)
  ButtonGadget(#BTN_CANCEL_AC, #PAD + 148, #BTN_Y, 90, #BH, "Cancel")
  HideGadget(#BTN_CANCEL_AC, #True)
  ButtonGadget(#BTN_OPEN_FOLDER_AC, #OF_X, #BTN_Y, #OF_W, #BH, "Open Folder")
  HideGadget(#BTN_OPEN_FOLDER_AC, #True)
  CreateFluentProgress(#PROG_AC, #PAD, #PROG_Y + 1, #CONTENT_W, 6)
  TextGadget(#TXT_STATUS_AC, #PAD, #STAT_Y, #CONTENT_W, 18, "Ready. Select an audio file.")
  SetGadgetColor(#TXT_STATUS_AC, #PB_Gadget_BackColor, gColCanvas) : SetGadgetFont(#TXT_STATUS_AC, FontID(gFontBodySm))
  CloseGadgetList()
  HideGadget(gPageContainers(6), #True)
  
  ; ============================================
  ; PAGE 7: AUDIO TO TEXT (TRANSCRIBE)
  ; ============================================
  gPageContainers(7) = ContainerGadget(#PB_Any, 200, 40, 760, 680, #PB_Container_Borderless)
  SetGadgetColor(gPageContainers(7), #PB_Gadget_BackColor, gColCanvas)
  CreatePageHeader(#PAD, 14, "Audio to Text", "Transcribe Persian or multilingual audio/video offline (Whisper GGUF / Shenava ONNX).")
  
  gCardTRTop = CreateCard(#PAD, 64, #CONTENT_W, 66)
    CreateFluentInput(#STR_TR_INPUT, 12, 8, 606, 24, "", #PB_String_ReadOnly, gColSurfaceSub)
    CreateFluentButton(#BTN_BROWSE_TR, 626, 8, 82, 24, "Browse...", 1, gColSurface)
    CreateFluentInfoBar(#TXT_TR_INFO, 12, 35, 696, 22, "Drop an audio or video file here, or click Browse...", gColSurface)
  CloseGadgetList()
  
  gCardTRModel = CreateCard(#PAD, 138, #CONTENT_W, 80)
    tmpLbl = TextGadget(#PB_Any, 12, 13, 52, 18, "Model:") : SetGadgetColor(tmpLbl, #PB_Gadget_BackColor, gColSurface) : SetGadgetFont(tmpLbl, FontID(gFontLabel))
    CreateFluentInput(#STR_TR_MODEL, 68, 10, 550, 24, "", #PB_String_ReadOnly, gColSurfaceSub)
    CreateFluentButton(#BTN_BROWSE_TR_MODEL, 626, 10, 82, 24, "Browse...", 1, gColSurface)
    
    tmpLbl = TextGadget(#PB_Any, 12, 47, 70, 18, "Language:") : SetGadgetColor(tmpLbl, #PB_Gadget_BackColor, gColSurface) : SetGadgetFont(tmpLbl, FontID(gFontLabel))
    CreateFluentCombo(#COMBO_TR_LANG, 86, 44, 210, 24)
    AddGadgetItem(#COMBO_TR_LANG, -1, "Persian (fa)")
    AddGadgetItem(#COMBO_TR_LANG, -1, "Auto Detect")
    AddGadgetItem(#COMBO_TR_LANG, -1, "English (en)")
    SetGadgetState(#COMBO_TR_LANG, 0)
    
    gLblTRHw = TextGadget(#PB_Any, 326, 47, 68, 18, "Hardware:") : SetGadgetColor(gLblTRHw, #PB_Gadget_BackColor, gColSurface) : SetGadgetFont(gLblTRHw, FontID(gFontLabel))
    CreateFluentCombo(#COMBO_TR_DEVICE, 398, 44, 310, 24)
    AddGadgetItem(#COMBO_TR_DEVICE, -1, "Auto (Vulkan GPU / CPU)")
    AddGadgetItem(#COMBO_TR_DEVICE, -1, "GPU (Vulkan)")
    AddGadgetItem(#COMBO_TR_DEVICE, -1, "CPU")
    SetGadgetState(#COMBO_TR_DEVICE, 0)
  CloseGadgetList()
  
  gCardTROut = CreateCard(#PAD, 226, #CONTENT_W, 356)
    tmpLbl = TextGadget(#PB_Any, 12, 11, 140, 18, "Transcript Output:") : SetGadgetColor(tmpLbl, #PB_Gadget_BackColor, gColSurface) : SetGadgetFont(tmpLbl, FontID(gFontLabel))
    CreateFluentCheckBox(#CHK_TR_SEGMENTED, 386, 8, 112, 22, "Segmented", gColSurface, #True)
    CreateFluentButton(#BTN_TR_COPY, 506, 6, 96, 26, "Copy Text", 1, gColSurface)
    SetFluentButtonDisabled(#BTN_TR_COPY, #True)
    CreateFluentButton(#BTN_TR_SAVE_AS, 610, 6, 98, 26, "Save As...", 1, gColSurface)
    SetFluentButtonDisabled(#BTN_TR_SAVE_AS, #True)
    
    EditorGadget(#EDIT_TR_OUTPUT, 12, 38, 696, 286, #PB_Editor_WordWrap)
    SetGadgetFont(#EDIT_TR_OUTPUT, FontID(gFontRTL))
    SetGadgetColor(#EDIT_TR_OUTPUT, #PB_Gadget_BackColor, gColSurfaceSub)
    SetGadgetColor(#EDIT_TR_OUTPUT, #PB_Gadget_FrontColor, gColText)
    TextGadget(#TXT_TR_STATS, 340, 330, 368, 18, "", #PB_Text_Right)
    SetGadgetColor(#TXT_TR_STATS, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(#TXT_TR_STATS, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(#TXT_TR_STATS, FontID(gFontBodySm))
  CloseGadgetList()
  
  CreateFluentButton(#BTN_TR_START, #PAD, #BTN_Y, 150, #BH, "Transcribe", 0)
  SetFluentButtonDisabled(#BTN_TR_START, #True)
  ButtonGadget(#BTN_CANCEL_TR, #PAD + 158, #BTN_Y, 90, #BH, "Cancel")
  HideGadget(#BTN_CANCEL_TR, #True)
  ButtonGadget(#BTN_OPEN_FOLDER_TR, #OF_X, #BTN_Y, #OF_W, #BH, "Open Folder")
  HideGadget(#BTN_OPEN_FOLDER_TR, #True)
  CreateFluentProgress(#PROG_TR, #PAD, #PROG_Y + 1, #CONTENT_W, 6)
  TextGadget(#TXT_STATUS_TR, #PAD, #STAT_Y, 500, 18, "Ready. Select an audio or video file.")
  SetGadgetColor(#TXT_STATUS_TR, #PB_Gadget_BackColor, gColCanvas) : SetGadgetFont(#TXT_STATUS_TR, FontID(gFontBodySm))
  TextGadget(#TXT_TR_SYSUSAGE, #PAD + 505, #STAT_Y, 215, 18, "", #PB_Text_Right)
  SetGadgetColor(#TXT_TR_SYSUSAGE, #PB_Gadget_BackColor, gColCanvas) : SetGadgetColor(#TXT_TR_SYSUSAGE, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(#TXT_TR_SYSUSAGE, FontID(gFontBodySm))
  HideGadget(#TXT_TR_SYSUSAGE, #True)
  InitTranscribeDefaults()
  CloseGadgetList()
  HideGadget(gPageContainers(7), #True)
  
  ; ============================================
  ; PAGE 8: IMAGE CONVERT
  ; ============================================
  gPageContainers(8) = ContainerGadget(#PB_Any, 200, 40, 760, 680, #PB_Container_Borderless)
  SetGadgetColor(gPageContainers(8), #PB_Gadget_BackColor, gColCanvas)
  CreatePageHeader(#PAD, 14, "Image Convert", "Convert JPG, HEIC, PNG, WEBP, BMP, and TIFF images in single or batch mode.")
  
  gCardICTop = CreateCard(#PAD, 64, #CONTENT_W, 66)
    CreateFluentCombo(#COMBO_IMG_MODE, 12, 8, 130, 24)
    AddGadgetItem(#COMBO_IMG_MODE, -1, "Single File")
    AddGadgetItem(#COMBO_IMG_MODE, -1, "Folder (Batch)")
    AddGadgetItem(#COMBO_IMG_MODE, -1, "Multiple Files")
    SetGadgetState(#COMBO_IMG_MODE, 0)
    CreateFluentInput(#STR_IMG_INPUT, 150, 8, 468, 24, "", #PB_String_ReadOnly, gColSurfaceSub)
    CreateFluentButton(#BTN_BROWSE_IMG, 626, 8, 82, 24, "Browse...", 1, gColSurface)
    CreateFluentInfoBar(#TXT_IMG_INFO, 12, 35, 696, 22, "", gColSurface)
  CloseGadgetList()
  
  gCardICOpts = CreateCard(#PAD, 136, #CONTENT_W, 54)
    TextGadget(#TXT_IMG_FORMAT_LABEL, 12, 17, 92, 18, "Output Format:")
    SetGadgetColor(#TXT_IMG_FORMAT_LABEL, #PB_Gadget_BackColor, gColSurface) : SetGadgetFont(#TXT_IMG_FORMAT_LABEL, FontID(gFontLabel))
    CreateFluentCombo(#COMBO_IMG_FORMAT, 108, 14, 185, 25)
    AddGadgetItem(#COMBO_IMG_FORMAT, -1, "JPG (lossy, small)")
    AddGadgetItem(#COMBO_IMG_FORMAT, -1, "PNG (lossless)")
    AddGadgetItem(#COMBO_IMG_FORMAT, -1, "WEBP (modern, small)")
    SetGadgetState(#COMBO_IMG_FORMAT, 0)
    
    TextGadget(#TXT_IMG_QUALITY_LABEL, 324, 17, 52, 18, "Quality:")
    SetGadgetColor(#TXT_IMG_QUALITY_LABEL, #PB_Gadget_BackColor, gColSurface) : SetGadgetFont(#TXT_IMG_QUALITY_LABEL, FontID(gFontLabel))
    CreateFluentSlider(#TRACK_IMG_QUALITY, 380, 14, 270, 24, 1, 100, 92, gColSurface)
    TextGadget(#TXT_IMG_QUALITY_VAL, 658, 17, 48, 18, "92%")
    SetGadgetColor(#TXT_IMG_QUALITY_VAL, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(#TXT_IMG_QUALITY_VAL, #PB_Gadget_FrontColor, gColPrimary) : SetGadgetFont(#TXT_IMG_QUALITY_VAL, FontID(gFontLabel))
  CloseGadgetList()
  
  CreateFluentTable(#LIST_IMG_FILES, #PAD, 198, #CONTENT_W, #CHK_Y - 206, "#", 40, "File Name", "Size (Before -> After)", 220)
  HideGadget(#LIST_IMG_FILES, #True)
  
  CreateFluentCheckBox(#CHK_CUSTOM_SAVE_IMG, #PAD, #CHK_Y, 320, 22, "Choose a different save location", gColCanvas)
  CreateFluentButton(#BTN_IMG_CONVERT, #PAD, #BTN_Y, 140, #BH, "Convert", 0)
  SetFluentButtonDisabled(#BTN_IMG_CONVERT, #True)
  ButtonGadget(#BTN_CANCEL_IMG, #PAD + 148, #BTN_Y, 90, #BH, "Cancel")
  HideGadget(#BTN_CANCEL_IMG, #True)
  ButtonGadget(#BTN_OPEN_FOLDER_IMG, #OF_X, #BTN_Y, #OF_W, #BH, "Open Folder")
  HideGadget(#BTN_OPEN_FOLDER_IMG, #True)
  CreateFluentProgress(#PROG_IMG, #PAD, #PROG_Y + 1, #CONTENT_W, 6)
  TextGadget(#TXT_STATUS_IMG, #PAD, #STAT_Y, #CONTENT_W, 18, "Ready. Select input and click Convert.")
  SetGadgetColor(#TXT_STATUS_IMG, #PB_Gadget_BackColor, gColCanvas) : SetGadgetFont(#TXT_STATUS_IMG, FontID(gFontBodySm))
  CloseGadgetList()
  HideGadget(gPageContainers(8), #True)
  
  ; ============================================
  ; PAGE 9: IMAGE SIZE
  ; ============================================
  gPageContainers(9) = ContainerGadget(#PB_Any, 200, 40, 760, 680, #PB_Container_Borderless)
  SetGadgetColor(gPageContainers(9), #PB_Gadget_BackColor, gColCanvas)
  CreatePageHeader(#PAD, 14, "Image Size", "Resize single or multiple images by percentage or exact dimensions.")
  
  gCardISTop = CreateCard(#PAD, 64, #CONTENT_W, 66)
    CreateFluentCombo(#COMBO_IMGSZ_MODE, 12, 8, 130, 24)
    AddGadgetItem(#COMBO_IMGSZ_MODE, -1, "Single File")
    AddGadgetItem(#COMBO_IMGSZ_MODE, -1, "Folder (Batch)")
    AddGadgetItem(#COMBO_IMGSZ_MODE, -1, "Multiple Files")
    SetGadgetState(#COMBO_IMGSZ_MODE, 0)
    CreateFluentInput(#STR_IMGSZ_INPUT, 150, 8, 468, 24, "", #PB_String_ReadOnly, gColSurfaceSub)
    CreateFluentButton(#BTN_BROWSE_IMGSZ, 626, 8, 82, 24, "Browse...", 1, gColSurface)
    CreateFluentInfoBar(#TXT_IMGSZ_INFO, 12, 35, 696, 22, "", gColSurface)
  CloseGadgetList()
  
  gCardISScale = CreateCard(#PAD, 136, #CONTENT_W, 80)
    tmpLbl = TextGadget(#PB_Any, 14, 8, 240, 18, "Resize by Percentage")
    SetGadgetColor(tmpLbl, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(tmpLbl, #PB_Gadget_FrontColor, gColText) : SetGadgetFont(tmpLbl, FontID(gFontLabel))
    CreateFluentCheckBox(#CHK_IMGSZ_SLIDER, 634, 6, 72, 22, "Enable", gColSurface, #True)
    TextGadget(#TXT_IMGSZ_SCALE_LABEL, 14, 32, 45, 18, "Scale:")
    SetGadgetColor(#TXT_IMGSZ_SCALE_LABEL, #PB_Gadget_BackColor, gColSurface) : SetGadgetFont(#TXT_IMGSZ_SCALE_LABEL, FontID(gFontBody))
    CreateFluentSlider(#TRACK_IMGSZ_SCALE, 64, 29, 558, 24, 5, 100, 50, gColSurface)
    TextGadget(#TXT_IMGSZ_ORIG, 14, 56, 300, 16, "Original: - x -")
    SetGadgetColor(#TXT_IMGSZ_ORIG, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(#TXT_IMGSZ_ORIG, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(#TXT_IMGSZ_ORIG, FontID(gFontBodySm))
    TextGadget(#TXT_IMGSZ_NEW, 350, 56, 340, 16, "New: - x -")
    SetGadgetColor(#TXT_IMGSZ_NEW, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(#TXT_IMGSZ_NEW, #PB_Gadget_FrontColor, gColText) : SetGadgetFont(#TXT_IMGSZ_NEW, FontID(gFontBodySm))
  CloseGadgetList()
  
  gCardISDim = CreateCard(#PAD, 222, #CONTENT_W, 46)
    TextGadget(#TXT_IMGSZ_W_LABEL, 14, 14, 42, 18, "Width:")
    SetGadgetColor(#TXT_IMGSZ_W_LABEL, #PB_Gadget_BackColor, gColSurface) : SetGadgetFont(#TXT_IMGSZ_W_LABEL, FontID(gFontBody))
    CreateFluentInput(#STR_IMGSZ_W, 60, 10, 86, 24, "0", #PB_String_Numeric, gColSurface)
    TextGadget(#TXT_IMGSZ_X, 154, 14, 14, 18, "x")
    SetGadgetColor(#TXT_IMGSZ_X, #PB_Gadget_BackColor, gColSurface)
    tmpLbl = TextGadget(#PB_Any, 174, 14, 46, 18, "Height:")
    SetGadgetColor(tmpLbl, #PB_Gadget_BackColor, gColSurface) : SetGadgetFont(tmpLbl, FontID(gFontBody))
    CreateFluentInput(#STR_IMGSZ_H, 224, 10, 86, 24, "0", #PB_String_Numeric, gColSurface)
    CreateFluentCheckBox(#CHK_IMGSZ_ASPECT, 340, 12, 200, 22, "Keep aspect ratio", gColSurface, #True)
  CloseGadgetList()
  
  gCardISAlgo = CreateCard(#PAD, 274, #CONTENT_W, 46)
    TextGadget(#TXT_IMGSZ_ALGO_LABEL, 14, 14, 64, 18, "Algorithm:")
    SetGadgetColor(#TXT_IMGSZ_ALGO_LABEL, #PB_Gadget_BackColor, gColSurface) : SetGadgetFont(#TXT_IMGSZ_ALGO_LABEL, FontID(gFontBody))
    CreateFluentCombo(#COMBO_IMGSZ_ALGO, 80, 11, 300, 24)
    AddGadgetItem(#COMBO_IMGSZ_ALGO, -1, "Fast Bilinear  -  Fastest, lower quality")
    AddGadgetItem(#COMBO_IMGSZ_ALGO, -1, "Bilinear  -  Fast, smooth results")
    AddGadgetItem(#COMBO_IMGSZ_ALGO, -1, "Bicubic  -  Balanced speed and quality")
    AddGadgetItem(#COMBO_IMGSZ_ALGO, -1, "Lanczos  -  Best quality, sharpest (slower)")
    SetGadgetState(#COMBO_IMGSZ_ALGO, 3)
    
    TextGadget(#TXT_IMGSZ_QUALITY_LABEL, 400, 14, 48, 18, "Quality:")
    SetGadgetColor(#TXT_IMGSZ_QUALITY_LABEL, #PB_Gadget_BackColor, gColSurface) : SetGadgetFont(#TXT_IMGSZ_QUALITY_LABEL, FontID(gFontBody))
    CreateFluentSlider(#TRACK_IMGSZ_QUALITY, 452, 11, 204, 24, 1, 100, 92, gColSurface)
    TextGadget(#TXT_IMGSZ_QUALITY_VAL, 662, 14, 44, 18, "92%")
    SetGadgetColor(#TXT_IMGSZ_QUALITY_VAL, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(#TXT_IMGSZ_QUALITY_VAL, #PB_Gadget_FrontColor, gColPrimary) : SetGadgetFont(#TXT_IMGSZ_QUALITY_VAL, FontID(gFontLabel))
  CloseGadgetList()
  
  CreateFluentTable(#LIST_IMGSZ_FILES, #PAD, 326, #CONTENT_W, #CHK_Y - 332, "#", 40, "File Name", "Size (Before -> After)", 220)
  HideGadget(#LIST_IMGSZ_FILES, #True)
  
  CreateFluentCheckBox(#CHK_CUSTOM_SAVE_IMGSZ, #PAD, #CHK_Y, 320, 22, "Choose a different save location", gColCanvas)
  CreateFluentButton(#BTN_IMGSZ_RESIZE, #PAD, #BTN_Y, 140, #BH, "Resize", 0)
  SetFluentButtonDisabled(#BTN_IMGSZ_RESIZE, #True)
  ButtonGadget(#BTN_CANCEL_IMGSZ, #PAD + 148, #BTN_Y, 90, #BH, "Cancel")
  HideGadget(#BTN_CANCEL_IMGSZ, #True)
  ButtonGadget(#BTN_OPEN_FOLDER_IMGSZ, #OF_X, #BTN_Y, #OF_W, #BH, "Open Folder")
  HideGadget(#BTN_OPEN_FOLDER_IMGSZ, #True)
  CreateFluentProgress(#PROG_IMGSZ, #PAD, #PROG_Y + 1, #CONTENT_W, 6)
  TextGadget(#TXT_STATUS_IMGSZ, #PAD, #STAT_Y, #CONTENT_W, 18, "Ready. Select an image file.")
  SetGadgetColor(#TXT_STATUS_IMGSZ, #PB_Gadget_BackColor, gColCanvas) : SetGadgetFont(#TXT_STATUS_IMGSZ, FontID(gFontBodySm))
  CloseGadgetList()
  HideGadget(gPageContainers(9), #True)
  
  ; ============================================
  ; PAGE 10: METADATA REMOVER
  ; ============================================
  gPageContainers(10) = ContainerGadget(#PB_Any, 200, 40, 760, 680, #PB_Container_Borderless)
  SetGadgetColor(gPageContainers(10), #PB_Gadget_BackColor, gColCanvas)
  CreatePageHeader(#PAD, 14, "Metadata Remover", "Remove EXIF, GPS, XMP, and IPTC metadata from images using ExifTool.")
  
  gCardIMTop = CreateCard(#PAD, 64, #CONTENT_W, 66)
    CreateFluentCombo(#COMBO_IMGMETA_MODE, 12, 8, 130, 24)
    AddGadgetItem(#COMBO_IMGMETA_MODE, -1, "Single File")
    AddGadgetItem(#COMBO_IMGMETA_MODE, -1, "Folder (Batch)")
    AddGadgetItem(#COMBO_IMGMETA_MODE, -1, "Multiple Files")
    SetGadgetState(#COMBO_IMGMETA_MODE, 0)
    CreateFluentInput(#STR_IMGMETA_INPUT, 150, 8, 468, 24, "", #PB_String_ReadOnly, gColSurfaceSub)
    CreateFluentButton(#BTN_BROWSE_IMGMETA, 626, 8, 82, 24, "Browse...", 1, gColSurface)
    CreateFluentInfoBar(#TXT_IMGMETA_INFO, 12, 35, 696, 22, "", gColSurface)
  CloseGadgetList()
  
  gCardIMOpts = CreateCard(#PAD, 136, #CONTENT_W, 54)
    CreateFluentCheckBox(#CHK_IMGMETA_KEEP_ICC, 14, 16, 205, 22, "Keep color profile (ICC)", gColSurface, #True)
    CreateFluentCheckBox(#CHK_IMGMETA_KEEP_ORIENT, 248, 16, 175, 22, "Keep orientation", gColSurface, #True)
    CreateFluentCheckBox(#CHK_IMGMETA_OVERWRITE, 456, 16, 230, 22, "Overwrite original files", gColSurface, #False)
  CloseGadgetList()
  
  CreateFluentTable(#LIST_IMGMETA_FILES, #PAD, 198, #CONTENT_W, #CHK_Y - 206, "#", 40, "File Name", "Status", 220)
  HideGadget(#LIST_IMGMETA_FILES, #True)
  CreateFluentTable(#LIST_IMGMETA_PREVIEW, #PAD, 198, #CONTENT_W, #CHK_Y - 206, "#", 40, "Metadata Tag", "Value", 440)
  
  CreateFluentCheckBox(#CHK_CUSTOM_SAVE_IMGMETA, #PAD, #CHK_Y, 320, 22, "Choose a different save location", gColCanvas)
  CreateFluentButton(#BTN_IMGMETA_REMOVE, #PAD, #BTN_Y, 155, #BH, "Remove Metadata", 0)
  SetFluentButtonDisabled(#BTN_IMGMETA_REMOVE, #True)
  ButtonGadget(#BTN_CANCEL_IMGMETA, #PAD + 163, #BTN_Y, 90, #BH, "Cancel")
  HideGadget(#BTN_CANCEL_IMGMETA, #True)
  CreateFluentButton(#BTN_OPEN_FOLDER_IMGMETA, #OF_X, #BTN_Y, #OF_W, #BH, "Open Folder", 1)
  HideGadget(#BTN_OPEN_FOLDER_IMGMETA, #True)
  CreateFluentProgress(#PROG_IMGMETA, #PAD, #PROG_Y + 1, #CONTENT_W, 6)
  TextGadget(#TXT_STATUS_IMGMETA, #PAD, #STAT_Y, #CONTENT_W, 18, "Ready. Select an image and click Remove Metadata.")
  SetGadgetColor(#TXT_STATUS_IMGMETA, #PB_Gadget_BackColor, gColCanvas) : SetGadgetFont(#TXT_STATUS_IMGMETA, FontID(gFontBodySm))
  CloseGadgetList()
  HideGadget(gPageContainers(10), #True)
  
  ; ============================================
  ; PAGE 11: DOWNLOAD VIDEO (yt-dlp + Proxy)
  ; ============================================
  gPageContainers(11) = ContainerGadget(#PB_Any, 200, 40, 760, 680, #PB_Container_Borderless)
  SetGadgetColor(gPageContainers(11), #PB_Gadget_BackColor, gColCanvas)
  CreatePageHeader(#PAD, 14, "Download Video", "Download video or audio from YouTube and 1000+ websites.")
  
  gCardDLTop = CreateCard(#PAD, 64, #CONTENT_W, 90)
    tmpLbl = TextGadget(#PB_Any, 12, 11, 40, 18, "URL:")
    SetGadgetFont(tmpLbl, FontID(gFontLabel)) : SetGadgetColor(tmpLbl, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(tmpLbl, #PB_Gadget_FrontColor, gColText)
    CreateFluentInput(#STR_DL_URL, 56, 8, 474, 24, "", 0, gColSurface)
    CreateFluentButton(#BTN_DL_PASTE, 538, 8, 76, 24, "Paste", 1, gColSurface)
    CreateFluentButton(#BTN_DL_FETCH, 622, 8, 86, 24, "Fetch Info", 1, gColSurface)
    CreateFluentInfoBar(#TXT_DL_INFO, 12, 35, 696, 22, "Paste a video/audio URL (YouTube, X, Instagram, TikTok, etc.).", gColSurface)
    CreateFluentInfoBar(#TXT_DL_SIZES, 12, 60, 696, 22, "Est. Size:  Click 'Fetch Info' to check sizes per quality.", gColSurface)
  CloseGadgetList()
  
  gCardDLOpts = CreateCard(#PAD, 164, #CONTENT_W, 94)
    gLblDLQual = TextGadget(#PB_Any, 14, 10, 336, 16, "Quality / Audio Mode") : SetGadgetColor(gLblDLQual, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(gLblDLQual, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(gLblDLQual, FontID(gFontBodySm))
    CreateFluentCombo(#COMBO_DL_QUALITY, 14, 30, 336, 25)
    AddGadgetItem(#COMBO_DL_QUALITY, -1, "Best Available (Video + Audio)")
    AddGadgetItem(#COMBO_DL_QUALITY, -1, "4K (2160p)")
    AddGadgetItem(#COMBO_DL_QUALITY, -1, "2K (1440p)")
    AddGadgetItem(#COMBO_DL_QUALITY, -1, "Full HD (1080p)")
    AddGadgetItem(#COMBO_DL_QUALITY, -1, "HD (720p)")
    AddGadgetItem(#COMBO_DL_QUALITY, -1, "SD (480p)")
    AddGadgetItem(#COMBO_DL_QUALITY, -1, "Low (360p)")
    AddGadgetItem(#COMBO_DL_QUALITY, -1, "Audio Only (MP3)")
    AddGadgetItem(#COMBO_DL_QUALITY, -1, "Audio Only (M4A)")
    SetGadgetState(#COMBO_DL_QUALITY, 0)
    
    gLblDLFmt = TextGadget(#PB_Any, 368, 10, 336, 16, "Output Container") : SetGadgetColor(gLblDLFmt, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(gLblDLFmt, #PB_Gadget_FrontColor, gColTextMuted) : SetGadgetFont(gLblDLFmt, FontID(gFontBodySm))
    CreateFluentCombo(#COMBO_DL_FORMAT, 368, 30, 336, 25)
    AddGadgetItem(#COMBO_DL_FORMAT, -1, "MP4 (Best compatibility)")
    AddGadgetItem(#COMBO_DL_FORMAT, -1, "MKV (Flexible)")
    AddGadgetItem(#COMBO_DL_FORMAT, -1, "WebM")
    SetGadgetState(#COMBO_DL_FORMAT, 0)
    
    CreateFluentCheckBox(#CHK_DL_SUBS, 14, 62, 260, 22, "Download subtitles (fa / en -> SRT)", gColSurface, #False)
    CreateFluentCheckBox(#CHK_DL_PLAYLIST, 290, 62, 240, 22, "Download full playlist", gColSurface, #False)
  CloseGadgetList()
  
  gCardDLProxy = CreateCard(#PAD, 268, #CONTENT_W, 56)
    CreateFluentCheckBox(#CHK_DL_PROXY, 14, 16, 110, 22, "Use Proxy", gColSurface, gProxyEnabled)
    CreateFluentCombo(#COMBO_DL_PROXY_TYPE, 174, 15, 126, 24)
    AddGadgetItem(#COMBO_DL_PROXY_TYPE, -1, "SOCKS5")
    AddGadgetItem(#COMBO_DL_PROXY_TYPE, -1, "HTTP")
    SetGadgetState(#COMBO_DL_PROXY_TYPE, gProxyType)
    gLblDLHost = TextGadget(#PB_Any, 316, 19, 34, 18, "Host:") : SetGadgetColor(gLblDLHost, #PB_Gadget_BackColor, gColSurface) : SetGadgetFont(gLblDLHost, FontID(gFontBodySm))
    CreateFluentInput(#STR_DL_PROXY_HOST, 352, 15, 200, 24, gProxyHost, 0, gColSurface)
    gLblDLPort = TextGadget(#PB_Any, 562, 19, 36, 18, "Port:") : SetGadgetColor(gLblDLPort, #PB_Gadget_BackColor, gColSurface) : SetGadgetFont(gLblDLPort, FontID(gFontBodySm))
    CreateFluentInput(#STR_DL_PROXY_PORT, 600, 15, 104, 24, gProxyPort, #PB_String_Numeric, gColSurface)
    UpdateDLProxyControlsState()
  CloseGadgetList()
  
  gCardDLLog = CreateCard(#PAD, 334, #CONTENT_W, 222)
    tmpLbl = TextGadget(#PB_Any, 12, 9, 200, 18, "Download Output / Log")
    SetGadgetColor(tmpLbl, #PB_Gadget_BackColor, gColSurface) : SetGadgetColor(tmpLbl, #PB_Gadget_FrontColor, gColText) : SetGadgetFont(tmpLbl, FontID(gFontLabel))
    EditorGadget(#EDIT_DL_LOG, 12, 32, 696, 178, #PB_Editor_ReadOnly | #PB_Editor_WordWrap)
    SetGadgetFont(#EDIT_DL_LOG, FontID(gFontMono))
    SetGadgetColor(#EDIT_DL_LOG, #PB_Gadget_BackColor, gColSurfaceSub)
    SetGadgetColor(#EDIT_DL_LOG, #PB_Gadget_FrontColor, gColText)
  CloseGadgetList()
  
  CreateFluentCheckBox(#CHK_CUSTOM_SAVE_DL, #PAD, #CHK_Y, 320, 22, "Choose a different save location", gColCanvas)
  CreateFluentButton(#BTN_DL_START, #PAD, #BTN_Y, 150, #BH, "Download", 0)
  ButtonGadget(#BTN_CANCEL_DL, #PAD + 158, #BTN_Y, 90, #BH, "Cancel")
  HideGadget(#BTN_CANCEL_DL, #True)
  ButtonGadget(#BTN_PLAY_DL, #PL_X, #BTN_Y, #PL_W, #BH, "Play Video")
  HideGadget(#BTN_PLAY_DL, #True)
  ButtonGadget(#BTN_OPEN_FOLDER_DL, #OF_X, #BTN_Y, #OF_W, #BH, "Open Folder")
  HideGadget(#BTN_OPEN_FOLDER_DL, #True)
  CreateFluentProgress(#PROG_DL, #PAD, #PROG_Y + 1, #CONTENT_W, 6)
  TextGadget(#TXT_STATUS_DL, #PAD, #STAT_Y, #CONTENT_W, 18, "Ready. Paste a URL and click Download (default folder: Downloads).")
  SetGadgetColor(#TXT_STATUS_DL, #PB_Gadget_BackColor, gColCanvas) : SetGadgetFont(#TXT_STATUS_DL, FontID(gFontBodySm))
  CloseGadgetList()
  HideGadget(gPageContainers(11), #True)
  
  ; =====================================================================
  ; EVENT LOOP
  ; =====================================================================
  Define ev, folder.s, filePath.s, evG, evT
  Define cutShortcutsActive.b = #False
  Define maShortcutsActive.b = #False
  
  Repeat
    ; Remove inactive tab keyboard shortcuts first to avoid clobbering shared keys (e.g. Delete)
    If gActiveTab <> 3 And cutShortcutsActive
      RemoveKeyboardShortcut(#WIN_MAIN, #PB_Shortcut_Space)
      RemoveKeyboardShortcut(#WIN_MAIN, #PB_Shortcut_S)
      RemoveKeyboardShortcut(#WIN_MAIN, #PB_Shortcut_Delete)
      CutStopPlayback(#False)
      cutShortcutsActive = #False
    EndIf
    If gActiveTab <> 4 And maShortcutsActive
      RemoveKeyboardShortcut(#WIN_MAIN, #PB_Shortcut_Delete)
      maShortcutsActive = #False
    EndIf
    ; Add active tab keyboard shortcuts
    If gActiveTab = 3 And Not cutShortcutsActive
      AddKeyboardShortcut(#WIN_MAIN, #PB_Shortcut_Space, #MENU_CUT_KEY_PLAY)
      AddKeyboardShortcut(#WIN_MAIN, #PB_Shortcut_S, #MENU_CUT_KEY_SPLIT)
      AddKeyboardShortcut(#WIN_MAIN, #PB_Shortcut_Delete, #MENU_CUT_KEY_DELETE)
      cutShortcutsActive = #True
    EndIf
    If gActiveTab = 4 And Not maShortcutsActive
      AddKeyboardShortcut(#WIN_MAIN, #PB_Shortcut_Delete, #MENU_MA_KEY_DELETE)
      maShortcutsActive = #True
    EndIf
    SyncFluentButtons()
    ev = WaitWindowEvent()
    Select ev
      Case #PB_Event_SizeWindow
        LayoutMainWindow()
      Case #PB_Event_MaximizeWindow, #PB_Event_RestoreWindow
        LayoutMainWindow(#True)
      Case #PB_Event_CloseWindow
        StopMVProbe()
        StopMVAudioProbe()
        StopMAProbe()
        CleanupMVGrabCursor()
        CutStopPlayback(#False)
        StopCutPreviewWorker()
        CleanupTranscribe()
        CleanupDownloadVideo()
        WriteLog("=== " + #APP_NAME + " Closed ===")
        If gShlwapi : CloseLibrary(gShlwapi) : EndIf
        End
        
  Case #PB_Event_WindowDrop
            Define dropFiles.s = EventDropFiles()
            Define droppedItem.s = StringField(dropFiles, 1, #LF$) 
            
            If droppedItem <> ""
                Select gActiveTab
                   Case 0 ; Merge Video
                        HandleMergeVideoDrop(dropFiles)
                        
                    Case 1 ; Video Size
                        If FileSize(droppedItem) >= 0
                            SaveTabLastDir("video_size", droppedItem)
                            LoadInputFile(droppedItem)
                        EndIf
                        
                    Case 2 ; Video Convert
                        If FileSize(droppedItem) >= 0
                            LoadVideoConvertFile(droppedItem)
                        EndIf
                        
                    Case 3 ; Cut Video
                        If FileSize(droppedItem) >= 0
                            LoadCutVideoFile(droppedItem)
                        EndIf
                        
                    Case 4 ; Merge Audio
                        HandleMergeAudioDrop(dropFiles)
                        
                    Case 5 ; Extract Audio
                        If FileSize(droppedItem) >= 0
                            SaveTabLastDir("extract_audio", droppedItem)
                            LoadAudioInputFile(droppedItem)
                        EndIf
                        
                   Case 6 ; Audio Convert
                      If FileSize(droppedItem) >= 0
                          gACInputPath = droppedItem
                          SetGadgetText(#STR_AC_INPUT, droppedItem)
                          
                          SetGadgetText(#TXT_STATUS_AC, "Analyzing metadata...")
                          SetFluentInfoText(#TXT_AC_INFO, "Analyzing...")
                          gACFileSize = FileSize(droppedItem)
                          ProbeAudioConvertInfo(droppedItem)
                          
                          ; ساخت متن اطلاعات فایل به صورت پویا برای درگ و دراپ
                          Define acInfo.s = FormatFileSize(gACFileSize) + "  |  " + UCase(GetExtensionPart(droppedItem))
                          If gACDuration > 0.0 : acInfo + "  |  " + Str(Int(gACDuration / 60)) + "m " + Str(Int(gACDuration) % 60) + "s" : EndIf
                          If gACBitrate > 0 : acInfo + "  |  " + Str(gACBitrate) + " kb/s" : EndIf
                          If gACSampleRate > 0 : acInfo + "  |  " + Str(gACSampleRate) + " Hz" : EndIf
                          If gACChannels <> "" : acInfo + "  |  " + UCase(Left(gACChannels, 1)) + LCase(Mid(gACChannels, 2)) : EndIf
                          
                          SetFluentInfoText(#TXT_AC_INFO, acInfo)
                          SetFluentButtonDisabled(#BTN_AC_CONVERT, #False)
                          SetGadgetText(#TXT_STATUS_AC, "Ready. Adjust settings and click Convert.")
                      EndIf
                        
                    Case 7 ; Audio to Text
                        If FileSize(droppedItem) >= 0
                            SaveTabLastDir("transcribe", droppedItem)
                            LoadTranscribeFile(droppedItem)
                        EndIf
                        
                    Case 8 ; Image Convert
                        HandleImageDrop(dropFiles)
                        
                    Case 9 ; Image Size
                        HandleImgSzDrop(dropFiles)
                        
                    Case 10 ; Metadata Remover
                        HandleImgMetaDrop(dropFiles)
                EndSelect
            EndIf
      ; ---------------------------------------        
      Case #PB_Event_Timer
        If EventTimer() = #TIMER_DL_UI
          HandleDLTimer()
        EndIf
        If EventTimer() = #TIMER_MV_PROBE
          HandleMVProbeTimer()
        ElseIf EventTimer() = #TIMER_MV_AUDIO
          HandleMVAudioProbeTimer()
        ElseIf EventTimer() = #TIMER_MA_PROBE
          HandleMAProbeTimer()
        ElseIf EventTimer() = #TIMER_CUT_PREVIEW
          HandleCutPreviewTimer()
        ElseIf EventTimer() = #TIMER_CUT_PLAY
          HandleCutPlayTimer()
        EndIf
        
      Case #PB_Event_Menu
        Select EventMenu()
          Case #MENU_OPEN_LOG
            If FileSize(gLogFile) > 0 : RunProgram("notepad.exe", gLogFile, "")
            Else : MessageRequester("Log", "No log file found.") : EndIf
          Case #MENU_ABOUT
            ShowAbout()
          Case #MENU_CUT_CTX_SPLIT
            CutSplitAtPlayhead()
          Case #MENU_CUT_CTX_DELETE
            CutDeleteClipByIndex(gCutContextClip)
          Case #MENU_CUT_KEY_PLAY
            If gActiveTab = 3 : CutTogglePlayback() : EndIf
          Case #MENU_CUT_KEY_SPLIT
            If gActiveTab = 3 : CutSplitAtPlayhead() : EndIf
          Case #MENU_CUT_KEY_DELETE
            If gActiveTab = 3 : CutDeleteSelectedClip() : EndIf
          Case #MENU_MA_KEY_DELETE
            If gActiveTab = 4
              Define activeG = GetActiveGadget()
              If activeG <> #STR_MA_FADEIN And activeG <> #STR_MA_FADEOUT
                RemoveSelectedAudioItem()
              EndIf
            EndIf
        EndSelect
        
      Case #PB_Event_Gadget
        evG = EventGadget()
        evT = EventType()
        HandleFluentButtonHover(evG, evT)
        HandleFluentCheckEvent(evG, evT)
        HandleFluentTableEvent(evG, evT)
        If HandleFluentSliderEvent(evG, evT)
          Select evG
            Case #TRACK_SIZE : UpdateSizePreview()
            Case #TRACK_DIM  : UpdateDimPreview()
            Case #TRACK_IMG_QUALITY : UpdateImgQualityLabel()
            Case #TRACK_IMGSZ_SCALE : UpdateImgSzPreview()
            Case #TRACK_AC_VOLUME : UpdateACVolumeLabel()
            Case #TRACK_IMGSZ_QUALITY
              SetGadgetText(#TXT_IMGSZ_QUALITY_VAL, Str(GetFluentState(#TRACK_IMGSZ_QUALITY)) + "%")
          EndSelect
        EndIf
        Select evG
          Case #CANVAS_HEADER  : HandleHeaderEvent(evT)
          Case #CANVAS_SIDEBAR : HandleSidebarEvent(evT)
          
          ; --- Merge Video ---
          Case #COMBO_MV_MODE : OnMVModeChange()
          Case #BTN_BROWSE : If evT = #PB_EventType_LeftClick : LoadMVInput() : EndIf
          Case #BTN_MERGE : If evT = #PB_EventType_LeftClick : DoMerge() : EndIf
          Case #BTN_OPEN_FOLDER_MERGE : If evT = #PB_EventType_LeftClick : OpenFolder(gLastSavePathMerge) : EndIf
          Case #BTN_MOVE_UP : If evT = #PB_EventType_LeftClick : MoveItemUp() : EndIf
          Case #BTN_MOVE_DOWN : If evT = #PB_EventType_LeftClick : MoveItemDown() : EndIf
          Case #BTN_REMOVE_ITEM : If evT = #PB_EventType_LeftClick : RemoveSelectedItem() : EndIf
          Case #BTN_RELOAD_LIST : If evT = #PB_EventType_LeftClick : ReloadFolder() : EndIf
          Case #BTN_SORT_AZ : If evT = #PB_EventType_LeftClick : DoSortToggle() : EndIf
          Case #BTN_MV_VIEW : HandleMVViewSwitcherEvent(evT)
          Case #BTN_MV_ADD_AUDIO : If evT = #PB_EventType_LeftClick : SelectMVAudioTrack() : EndIf
          Case #BTN_MV_CLEAR_AUDIO : If evT = #PB_EventType_LeftClick : ClearMVAudioTrack() : EndIf
          Case #STR_MV_FADEIN
            If evT = #PB_EventType_Change Or evT = #PB_EventType_LostFocus : OnMVFadeInputChange(#True, Bool(evT = #PB_EventType_LostFocus)) : EndIf
          Case #STR_MV_FADEOUT
            If evT = #PB_EventType_Change Or evT = #PB_EventType_LostFocus : OnMVFadeInputChange(#False, Bool(evT = #PB_EventType_LostFocus)) : EndIf
          Case #CANVAS_MV_TIMELINE : HandleMVTimelineEvent(evT)
          Case #LIST_VIDEOS
            If evT = #PB_EventType_LeftClick
              Define lSel = FluentTableGetSelected(#LIST_VIDEOS)
              gMVSelAnchor = lSel
              gMVSelStart = lSel
              gMVSelEnd = lSel
              ScrollMVTimelineToClip(lSel)
              DrawMVTimeline()
            ElseIf evT = #PB_EventType_LeftDoubleClick
              PlaySelectedVideo()
            EndIf
          
          ; --- Video Size (Reduce) ---
          Case #BTN_BROWSE_FILE
            If evT = #PB_EventType_LeftClick
              filePath = OpenFileRequester("Select MP4 Video", GetTabLastDir("video_size"), "MP4 Video (*.mp4)|*.mp4", 0)
              If filePath <> ""
                SaveTabLastDir("video_size", filePath)
                LoadInputFile(filePath)
              EndIf
            EndIf
          Case #TRACK_SIZE : UpdateSizePreview()
          Case #TRACK_DIM : UpdateDimPreview()
          Case #CHK_REMOVE_AUDIO
            If evT = #PB_EventType_LeftClick
              If GetFluentState(#CHK_REMOVE_AUDIO) = #PB_Checkbox_Checked
                SetFluentState(#CHK_NOISE_REDUCE, #PB_Checkbox_Unchecked)
                SetFluentCheckDisabled(#CHK_NOISE_REDUCE, #True)
              Else
                SetFluentCheckDisabled(#CHK_NOISE_REDUCE, #False)
              EndIf
            EndIf
          Case #BTN_REDUCE : If evT = #PB_EventType_LeftClick : DoReduce() : EndIf
          Case #BTN_OPEN_FOLDER_REDUCE : OpenFolder(gLastSavePathReduce)
          Case #BTN_PLAY_VIDEO
            If gLastSavePathReduce <> "" : RunProgram(gLastSavePathReduce, "", "") : EndIf
          
          ; --- Video Convert ---
          Case #BTN_BROWSE_VC : If evT = #PB_EventType_LeftClick : BrowseVideoConvertInput() : EndIf
          Case #COMBO_VC_FORMAT : UpdateVCOptionsState()
          Case #COMBO_VC_QUALITY : UpdateVCOptionsState()
          Case #BTN_VC_CONVERT : If evT = #PB_EventType_LeftClick : DoVideoConvert() : EndIf
          Case #BTN_OPEN_FOLDER_VC : OpenFolder(gVCLastSavePath)
          Case #BTN_PLAY_VC
            If gVCLastSavePath <> "" : RunProgram(gVCLastSavePath, "", "") : EndIf
          
          ; --- Cut Video ---
          Case #BTN_BROWSE_CUT : If evT = #PB_EventType_LeftClick : BrowseCutVideoInput() : EndIf
          Case #CANVAS_CUT_PREVIEW : If evT = #PB_EventType_LeftClick : CutTogglePlayback() : EndIf
          Case #CANVAS_CUT_TIMELINE : HandleCutTimelineEvent(evT)
          Case #BTN_CUT_STEP_M5 : If evT = #PB_EventType_LeftClick : CutStepPlayhead(-5.0) : EndIf
          Case #BTN_CUT_STEP_M1 : If evT = #PB_EventType_LeftClick : CutStepPlayhead(-1.0) : EndIf
          Case #BTN_CUT_PLAY_PAUSE : HandleCutPlayButtonEvent(evT)
          Case #BTN_CUT_STEP_P1 : If evT = #PB_EventType_LeftClick : CutStepPlayhead(1.0) : EndIf
          Case #BTN_CUT_STEP_P5 : If evT = #PB_EventType_LeftClick : CutStepPlayhead(5.0) : EndIf
          Case #BTN_CUT_SET_START : If evT = #PB_EventType_LeftClick : CutSetStartAtPlayhead() : EndIf
          Case #BTN_CUT_SET_END : If evT = #PB_EventType_LeftClick : CutSetEndAtPlayhead() : EndIf
          Case #BTN_CUT_SPLIT : If evT = #PB_EventType_LeftClick : CutSplitAtPlayhead() : EndIf
          Case #BTN_CUT_DELETE_CLIP : If evT = #PB_EventType_LeftClick : CutDeleteSelectedClip() : EndIf
          Case #BTN_CUT_CLEAR_CUTS : If evT = #PB_EventType_LeftClick : CutResetClips() : EndIf
          Case #CHK_CUT_FAST : If evT = #PB_EventType_LeftClick : UpdateCutReadouts() : EndIf
          Case #COMBO_CUT_FPS : CutOnFPSModeChanged()
          Case #BTN_CUT_START : If evT = #PB_EventType_LeftClick : DoCutVideo() : EndIf
          Case #BTN_OPEN_FOLDER_CUT : OpenFolder(gCutLastSavePath)
          Case #BTN_PLAY_CUT
            If gCutLastSavePath <> "" : RunProgram(gCutLastSavePath, "", "") : EndIf
          
          ; --- Extract Audio ---
          Case #BTN_BROWSE_AUDIO
            If evT = #PB_EventType_LeftClick
              filePath = OpenFileRequester("Select Video File", GetTabLastDir("extract_audio"), "Video (*.mp4;*.mkv;*.avi;*.mov)|*.mp4;*.mkv;*.avi;*.mov|All (*.*)|*.*", 0)
              If filePath <> ""
                SaveTabLastDir("extract_audio", filePath)
                LoadAudioInputFile(filePath)
              EndIf
            EndIf
          Case #BTN_EXTRACT : If evT = #PB_EventType_LeftClick : DoExtractAudio() : EndIf
          Case #BTN_OPEN_FOLDER_AUDIO : OpenFolder(gLastSavePathAudio)
          Case #BTN_PLAY_AUDIO
            If gLastSavePathAudio <> "" : RunProgram(gLastSavePathAudio, "", "") : EndIf
          
          ; --- Audio Convert ---
          Case #BTN_BROWSE_AC : If evT = #PB_EventType_LeftClick : LoadAudioConvertInput() : EndIf
          Case #TRACK_AC_VOLUME : UpdateACVolumeLabel()
          Case #BTN_AC_CONVERT : If evT = #PB_EventType_LeftClick : DoAudioConvert() : EndIf
          Case #BTN_OPEN_FOLDER_AC : OpenFolder(gACLastSavePath)
          
          ; --- Audio to Text (Transcribe) ---
          Case #BTN_BROWSE_TR : If evT = #PB_EventType_LeftClick : BrowseTranscribeInput() : EndIf
          Case #BTN_BROWSE_TR_MODEL : If evT = #PB_EventType_LeftClick : BrowseTranscribeModel() : EndIf
          Case #COMBO_TR_LANG : OnTranscribeLangChange()
          Case #CHK_TR_SEGMENTED : If evT = #PB_EventType_LeftClick : RefreshTranscribeOutputDisplay() : EndIf
          Case #EDIT_TR_OUTPUT : If evT = #PB_EventType_Change : UpdateTranscribeTextStats() : EndIf
          Case #BTN_TR_START : If evT = #PB_EventType_LeftClick : DoTranscribeAudio() : EndIf
          ; --- Download Video Tab ---
          Case #BTN_DL_PASTE
            If evT = #PB_EventType_LeftClick
              Define clipUrl.s = Trim(GetClipboardText())
              If clipUrl <> ""
                SetGadgetText(#STR_DL_URL, clipUrl)
                SetGadgetText(#TXT_STATUS_DL, "URL pasted. Click Fetch Info or Download.")
              EndIf
            EndIf
          Case #BTN_DL_FETCH
            If evT = #PB_EventType_LeftClick : StartDLFetchInfo() : EndIf
          Case #BTN_DL_START
            If evT = #PB_EventType_LeftClick : StartDownloadVideo() : EndIf
          Case #BTN_CANCEL_DL
            If evT = #PB_EventType_LeftClick : CancelDownloadVideo() : EndIf
          Case #BTN_PLAY_DL
            If evT = #PB_EventType_LeftClick And gDLLastFile <> "" And FileSize(gDLLastFile) > 0
              RunProgram(gDLLastFile)
            EndIf
          Case #BTN_OPEN_FOLDER_DL
            If evT = #PB_EventType_LeftClick
              If gDLLastFile <> "" And FileSize(gDLLastFile) > 0
                OpenFolder(gDLLastFile)
              ElseIf gDLOutputDir <> "" And FileSize(gDLOutputDir) = -2
                RunProgram("explorer.exe", gDLOutputDir, "")
              EndIf
            EndIf
          Case #COMBO_DL_QUALITY
            UpdateDLFormatComboState()
          Case #CHK_DL_PROXY
            If evT = #PB_EventType_LeftClick
              UpdateDLProxyControlsState()
              SyncProxyFromUI()
            EndIf
          Case #COMBO_DL_PROXY_TYPE, #STR_DL_PROXY_HOST, #STR_DL_PROXY_PORT
            If evT = #PB_EventType_Change Or evT = #PB_EventType_LostFocus
              SyncProxyFromUI()
            EndIf
          Case #BTN_TR_COPY : If evT = #PB_EventType_LeftClick : CopyTranscribeText() : EndIf
          Case #BTN_TR_SAVE_AS : If evT = #PB_EventType_LeftClick : SaveTranscribeAs() : EndIf
          Case #BTN_OPEN_FOLDER_TR : OpenFolder(gTRLastSavePath)
            
          ; --- Image Convert ---
          Case #COMBO_IMG_MODE : OnImgModeChange()
          Case #BTN_BROWSE_IMG : If evT = #PB_EventType_LeftClick : LoadImageInput() : EndIf
          Case #TRACK_IMG_QUALITY : UpdateImgQualityLabel()
          Case #BTN_IMG_CONVERT : If evT = #PB_EventType_LeftClick : DoImageConvert() : EndIf
          Case #BTN_OPEN_FOLDER_IMG : OpenFolder(gImgLastSavePath)
          
          ; --- Image Size ---
          Case #COMBO_IMGSZ_MODE : OnImgSzModeChange()
          Case #BTN_BROWSE_IMGSZ : If evT = #PB_EventType_LeftClick : LoadImgSzInput() : EndIf
          Case #TRACK_IMGSZ_SCALE : UpdateImgSzPreview()
          Case #TRACK_IMGSZ_QUALITY
            SetGadgetText(#TXT_IMGSZ_QUALITY_VAL, Str(GetFluentState(#TRACK_IMGSZ_QUALITY)) + "%")
          Case #STR_IMGSZ_W : UpdateImgSzFromWidth()
          Case #STR_IMGSZ_H : UpdateImgSzFromHeight()
          Case #BTN_IMGSZ_RESIZE : If evT = #PB_EventType_LeftClick : DoImageResize() : EndIf
          Case #BTN_OPEN_FOLDER_IMGSZ : OpenFolder(gImgSzLastSavePath)
          
          ; --- Metadata Remover ---
          Case #COMBO_IMGMETA_MODE : OnImgMetaModeChange()
          Case #BTN_BROWSE_IMGMETA : If evT = #PB_EventType_LeftClick : LoadImgMetaInput() : EndIf
          Case #CHK_IMGMETA_OVERWRITE : If evT = #PB_EventType_LeftClick : OnImgMetaOverwriteChange() : EndIf
          Case #BTN_IMGMETA_REMOVE : If evT = #PB_EventType_LeftClick : DoRemoveMetadata() : EndIf
          Case #BTN_OPEN_FOLDER_IMGMETA : If evT = #PB_EventType_LeftClick : OpenFolder(gImgMetaLastSavePath) : EndIf
          Case #LIST_IMGMETA_FILES
            If evT = #PB_EventType_LeftClick
              InspectSelectedMetaFile(#False)
            ElseIf evT = #PB_EventType_LeftDoubleClick
              InspectSelectedMetaFile(#True)
            EndIf
          
          ; --- Merge Audio ---
          Case #COMBO_MA_MODE : OnMAModeChange()
          Case #BTN_MA_BROWSE : If evT = #PB_EventType_LeftClick : LoadMAInput() : EndIf
          Case #BTN_MA_MERGE : If evT = #PB_EventType_LeftClick : DoMergeAudio() : EndIf
          Case #BTN_OPEN_FOLDER_MA : If evT = #PB_EventType_LeftClick : OpenFolder(gMALastSavePath) : EndIf
          Case #BTN_MA_MOVE_UP : If evT = #PB_EventType_LeftClick : MoveAudioItemUp() : EndIf
          Case #BTN_MA_MOVE_DOWN : If evT = #PB_EventType_LeftClick : MoveAudioItemDown() : EndIf
          Case #BTN_MA_ADD_SILENCE : If evT = #PB_EventType_LeftClick : AddMASilenceClip() : EndIf
          Case #BTN_MA_REMOVE_ITEM : If evT = #PB_EventType_LeftClick : RemoveSelectedAudioItem() : EndIf
          Case #BTN_MA_RELOAD_LIST : If evT = #PB_EventType_LeftClick : ReloadAudioFolder() : EndIf
          Case #BTN_MA_SORT_AZ : If evT = #PB_EventType_LeftClick : DoAudioSortToggle() : EndIf
          Case #BTN_MA_VIEW : HandleMAViewSwitcherEvent(evT)
          Case #STR_MA_FADEIN
            If evT = #PB_EventType_Change Or evT = #PB_EventType_LostFocus : OnMAFadeInputChange(#True, Bool(evT = #PB_EventType_LostFocus)) : EndIf
          Case #STR_MA_FADEOUT
            If evT = #PB_EventType_Change Or evT = #PB_EventType_LostFocus : OnMAFadeInputChange(#False, Bool(evT = #PB_EventType_LostFocus)) : EndIf
          Case #CANVAS_MA_TIMELINE : HandleMATimelineEvent(evT)
          Case #LIST_MA_FILES
            If evT = #PB_EventType_LeftClick
              Define maSel = FluentTableGetSelected(#LIST_MA_FILES)
              gMASelAnchor = maSel
              gMASelStart = maSel
              gMASelEnd = maSel
              UpdateMAFadeControls()
              ScrollMATimelineToClip(maSel)
              DrawMATimeline()
            ElseIf evT = #PB_EventType_LeftDoubleClick
              PlaySelectedAudio()
            EndIf
          
        EndSelect
    EndSelect
  ForEver
EndIf

DataSection
  IconVideo:
  IncludeBinary "icons\video.png"
  IconAudio:
  IncludeBinary "icons\audio.png"
  IconImage:
  IncludeBinary "icons\image.png"
  Nav0:    : IncludeBinary "icons\nav_video_library.png"
  Nav0Act: : IncludeBinary "icons\nav_video_library_act.png"
  Nav1:    : IncludeBinary "icons\nav_compress.png"
  Nav1Act: : IncludeBinary "icons\nav_compress_act.png"
  Nav2:    : IncludeBinary "icons\nav_queue_music.png"
  Nav2Act: : IncludeBinary "icons\nav_queue_music_act.png"
  Nav3:    : IncludeBinary "icons\nav_audio_file.png"
  Nav3Act: : IncludeBinary "icons\nav_audio_file_act.png"
  Nav4:    : IncludeBinary "icons\nav_graphic_eq.png"
  Nav4Act: : IncludeBinary "icons\nav_graphic_eq_act.png"
  Nav5:    : IncludeBinary "icons\nav_transform.png"
  Nav5Act: : IncludeBinary "icons\nav_transform_act.png"
  Nav6:    : IncludeBinary "icons\nav_photo_size_select_large.png"
  Nav6Act: : IncludeBinary "icons\nav_photo_size_select_large_act.png"
  Nav7:    : IncludeBinary "icons\nav_metadata.png"
  Nav7Act: : IncludeBinary "icons\nav_metadata_act.png"
  Nav8:    : IncludeBinary "icons\nav_cut.png"
  Nav8Act: : IncludeBinary "icons\nav_cut_act.png"
  Nav9:    : IncludeBinary "icons\nav_transcribe.png"
  Nav9Act: : IncludeBinary "icons\nav_transcribe_act.png"
  FontInterReg:  : IncludeBinary "fonts\Inter-Regular.ttf"  : FontInterRegEnd:
  FontInterSemi: : IncludeBinary "fonts\Inter-SemiBold.ttf" : FontInterSemiEnd:
  FontInterBold: : IncludeBinary "fonts\Inter-Bold.ttf"     : FontInterBoldEnd:
  FontVazirReg:  : IncludeBinary "fonts\Vazirmatn-Regular.ttf" : FontVazirRegEnd:
EndDataSection





    

; IDE Options = PureBasic 6.41 (Windows - x64)
; CursorPosition = 1087
; FirstLine = 1084
; Folding = ----
; EnableThread
; EnableXP
; DPIAware
; UseIcon = icon.ico
; Executable = Alzara Visions.exe
; IncludeVersionInfo
; VersionField0 = 2.0