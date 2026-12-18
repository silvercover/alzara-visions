; ======================================================================
; Module : TranscribeAudio.pb
; Purpose: Audio/Video to Text transcription using transcribe.cpp (GGUF)
;          or sherpa-onnx (Shenava FastConformer RNNT/CTC ONNX)
;          and FFmpeg (16kHz mono float32 PCM decoding)
; Usage  : XIncludeFile "TranscribeAudio.pb" in main file
; ======================================================================

; --- Engine Selection Constants ---
#TR_ENGINE_GGUF   = 0
#TR_ENGINE_SHERPA = 1

; --- sherpa-onnx v2.0.4 C Structs (x64 C ABI aligned) ---
Structure SherpaOnnxFeatureConfig Align #PB_Structure_AlignC
  sample_rate.l
  feature_dim.l
EndStructure

Structure SherpaOnnxOfflineTransducerModelConfig Align #PB_Structure_AlignC
  *encoder
  *decoder
  *joiner
EndStructure

Structure SherpaOnnxOfflineParaformerModelConfig Align #PB_Structure_AlignC
  *model
EndStructure

Structure SherpaOnnxOfflineNemoEncDecCtcModelConfig Align #PB_Structure_AlignC
  *model
EndStructure

Structure SherpaOnnxOfflineWhisperModelConfig Align #PB_Structure_AlignC
  *encoder
  *decoder
  *language
  *task
  tail_paddings.l
  enable_token_timestamps.l
  enable_segment_timestamps.l
EndStructure

Structure SherpaOnnxOfflineTdnnModelConfig Align #PB_Structure_AlignC
  *model
EndStructure

Structure SherpaOnnxOfflineSenseVoiceModelConfig Align #PB_Structure_AlignC
  *model
  *language
  use_itn.l
EndStructure

Structure SherpaOnnxOfflineMoonshineModelConfig Align #PB_Structure_AlignC
  *preprocessor
  *encoder
  *uncached_decoder
  *cached_decoder
  *merged_decoder
EndStructure

Structure SherpaOnnxOfflineFireRedAsrModelConfig Align #PB_Structure_AlignC
  *encoder
  *decoder
EndStructure

Structure SherpaOnnxOfflineDolphinModelConfig Align #PB_Structure_AlignC
  *model
EndStructure

Structure SherpaOnnxOfflineZipformerCtcModelConfig Align #PB_Structure_AlignC
  *model
EndStructure

Structure SherpaOnnxOfflineCanaryModelConfig Align #PB_Structure_AlignC
  *encoder
  *decoder
  *src_lang
  *tgt_lang
  use_pnc.l
EndStructure

Structure SherpaOnnxOfflineWenetCtcModelConfig Align #PB_Structure_AlignC
  *model
EndStructure

Structure SherpaOnnxOfflineOmnilingualAsrCtcModelConfig Align #PB_Structure_AlignC
  *model
EndStructure

Structure SherpaOnnxOfflineMedAsrCtcModelConfig Align #PB_Structure_AlignC
  *model
EndStructure

Structure SherpaOnnxOfflineFunASRNanoModelConfig Align #PB_Structure_AlignC
  *encoder_adaptor
  *llm
  *embedding
  *tokenizer
  *system_prompt
  *user_prompt
  max_new_tokens.l
  temperature.f
  top_p.f
  seed.l
  *language
  itn.l
  *hotwords
EndStructure

Structure SherpaOnnxOfflineFireRedAsrCtcModelConfig Align #PB_Structure_AlignC
  *model
EndStructure

Structure SherpaOnnxOfflineQwen3ASRModelConfig Align #PB_Structure_AlignC
  *conv_frontend
  *encoder
  *decoder
  *tokenizer
  max_total_len.l
  max_new_tokens.l
  temperature.f
  top_p.f
  seed.l
  *hotwords
EndStructure

Structure SherpaOnnxOfflineCohereTranscribeModelConfig Align #PB_Structure_AlignC
  *encoder
  *decoder
  *language
  use_punct.l
  use_itn.l
EndStructure

Structure SherpaOnnxOfflineW2vBertCtcModelConfig Align #PB_Structure_AlignC
  *model
EndStructure

Structure SherpaOnnxKaldiModelConfig Align #PB_Structure_AlignC
  *model_dir
EndStructure

Structure SherpaOnnxOfflineModelConfig Align #PB_Structure_AlignC
  transducer.SherpaOnnxOfflineTransducerModelConfig
  paraformer.SherpaOnnxOfflineParaformerModelConfig
  nemo_ctc.SherpaOnnxOfflineNemoEncDecCtcModelConfig
  whisper.SherpaOnnxOfflineWhisperModelConfig
  tdnn.SherpaOnnxOfflineTdnnModelConfig
  *tokens
  num_threads.l
  debug.l
  *provider
  *model_type
  *modeling_unit
  *bpe_vocab
  *telespeech_ctc
  sense_voice.SherpaOnnxOfflineSenseVoiceModelConfig
  moonshine.SherpaOnnxOfflineMoonshineModelConfig
  fire_red_asr.SherpaOnnxOfflineFireRedAsrModelConfig
  dolphin.SherpaOnnxOfflineDolphinModelConfig
  zipformer_ctc.SherpaOnnxOfflineZipformerCtcModelConfig
  canary.SherpaOnnxOfflineCanaryModelConfig
  wenet_ctc.SherpaOnnxOfflineWenetCtcModelConfig
  omnilingual.SherpaOnnxOfflineOmnilingualAsrCtcModelConfig
  medasr.SherpaOnnxOfflineMedAsrCtcModelConfig
  funasr_nano.SherpaOnnxOfflineFunASRNanoModelConfig
  fire_red_asr_ctc.SherpaOnnxOfflineFireRedAsrCtcModelConfig
  qwen3_asr.SherpaOnnxOfflineQwen3ASRModelConfig
  cohere_transcribe.SherpaOnnxOfflineCohereTranscribeModelConfig
  w2v_bert_ctc.SherpaOnnxOfflineW2vBertCtcModelConfig
  kaldi.SherpaOnnxKaldiModelConfig
EndStructure

Structure SherpaOnnxOfflineLMConfig Align #PB_Structure_AlignC
  *model
  scale.f
EndStructure

Structure SherpaOnnxHomophoneReplacerConfig Align #PB_Structure_AlignC
  *dict_dir
  *lexicon
  *rule_fsts
EndStructure

Structure SherpaOnnxOfflineCtcFstDecoderConfig Align #PB_Structure_AlignC
  *graph
  max_active.l
EndStructure

Structure SherpaOnnxOfflineRecognizerConfig Align #PB_Structure_AlignC
  feat_config.SherpaOnnxFeatureConfig
  model_config.SherpaOnnxOfflineModelConfig
  lm_config.SherpaOnnxOfflineLMConfig
  *decoding_method
  max_active_paths.l
  *hotwords_file
  hotwords_score.f
  *rule_fsts
  *rule_fars
  blank_penalty.f
  hr.SherpaOnnxHomophoneReplacerConfig
  ctc_fst_decoder_config.SherpaOnnxOfflineCtcFstDecoderConfig
EndStructure

Structure SherpaOnnxOfflineRecognizerResult Align #PB_Structure_AlignC
  *text
  *timestamps
  count.l
  *tokens
  *tokens_arr
  *json
  *lang
  *emotion
  *event
  *durations
  *ys_log_probs
  *segment_timestamps
  *segment_durations
  *segment_texts
  *segment_texts_arr
  segment_count.l
EndStructure

; --- sherpa-onnx C API Prototypes ---
PrototypeC.i Proto_SherpaOnnxCreateOfflineRecognizer(*config.SherpaOnnxOfflineRecognizerConfig)
PrototypeC   Proto_SherpaOnnxDestroyOfflineRecognizer(*recognizer)
PrototypeC.i Proto_SherpaOnnxCreateOfflineStream(*recognizer)
PrototypeC   Proto_SherpaOnnxDestroyOfflineStream(*stream)
PrototypeC   Proto_SherpaOnnxAcceptWaveformOffline(*stream, sample_rate.l, *samples, n.l)
PrototypeC   Proto_SherpaOnnxDecodeOfflineStream(*recognizer, *stream)
PrototypeC.i Proto_SherpaOnnxGetOfflineStreamResult(*stream)
PrototypeC   Proto_SherpaOnnxDestroyOfflineRecognizerResult(*r)

; --- transcribe.h v0.6.0 Constants ---
#TRANSCRIBE_OK                   = 0
#TRANSCRIBE_ERR_ABORTED          = 13
#TRANSCRIBE_ERR_OUTPUT_TRUNCATED = 18
#TRANSCRIBE_ERR_OUTPUT_REPETITION = 19

#TRANSCRIBE_BACKEND_AUTO      = 0
#TRANSCRIBE_BACKEND_CPU       = 1
#TRANSCRIBE_BACKEND_METAL     = 2
#TRANSCRIBE_BACKEND_VULKAN    = 3

#TRANSCRIBE_BACKEND_MASK_ALL  = $FFFFFFFF

#TRANSCRIBE_TASK_TRANSCRIBE   = 0
#TRANSCRIBE_TIMESTAMPS_NONE   = 0
#TRANSCRIBE_TIMESTAMPS_AUTO   = 1
#TRANSCRIBE_TIMESTAMPS_SEGMENT = 2

; --- transcribe.h v0.6.0 C Structs (x64 C ABI aligned) ---
Structure transcribe_backend_init_params Align #PB_Structure_AlignC
  struct_size.q
  *artifact_dir
  allowed_backends.l
EndStructure

Structure transcribe_model_load_params Align #PB_Structure_AlignC
  struct_size.q
  backend.l
  *device
  no_mmap.b
  metadata_only.b
EndStructure

Structure transcribe_session_params Align #PB_Structure_AlignC
  struct_size.q
  n_threads.l
  kv_type.l
  n_ctx.l
EndStructure

Structure transcribe_run_params Align #PB_Structure_AlignC
  struct_size.q
  task.l
  timestamps.l
  pnc.l
  itn.l
  diarize.l
  *language
  *target_language
  keep_special_tags.b
  *family
  spec_k_drafts.l
  *vocabulary
  n_vocabulary.l
  *prompt
  *prefix
  transcript_style.l
EndStructure

Structure transcribe_segment Align #PB_Structure_AlignC
  struct_size.q
  t0_ms.q
  t1_ms.q
  first_word.l
  n_words.l
  first_token.l
  n_tokens.l
  *text
  speaker_id.l
EndStructure

Structure transcribe_timings Align #PB_Structure_AlignC
  struct_size.q
  load_ms.f
  mel_ms.f
  encode_ms.f
  decode_ms.f
EndStructure

; --- Stored Subtitle Segment ---
Structure TRSegmentItem
  t0_ms.q
  t1_ms.q
  text.s
EndStructure

; --- C API Function Prototypes ---
PrototypeC.i Proto_transcribe_version()
PrototypeC   Proto_transcribe_backend_init_params_init(*p.transcribe_backend_init_params)
PrototypeC.l Proto_transcribe_init_backends_ex(*p.transcribe_backend_init_params)
PrototypeC.b Proto_transcribe_backend_available(kind.l)
PrototypeC   Proto_transcribe_model_load_params_init(*p.transcribe_model_load_params)
PrototypeC.l Proto_transcribe_model_load_file(*path, *p.transcribe_model_load_params, *outModel)
PrototypeC   Proto_transcribe_model_free(*model)
PrototypeC.i Proto_transcribe_model_backend(*model)
PrototypeC   Proto_transcribe_session_params_init(*p.transcribe_session_params)
PrototypeC.l Proto_transcribe_session_init(*model, *p.transcribe_session_params, *outSession)
PrototypeC   Proto_transcribe_session_free(*session)
PrototypeC   Proto_transcribe_set_abort_callback(*session, *cb, *userData)
PrototypeC   Proto_transcribe_run_params_init(*p.transcribe_run_params)
PrototypeC.l Proto_transcribe_run(*session, *pcm, n_samples.l, *p.transcribe_run_params)
PrototypeC.i Proto_transcribe_full_text(*session)
PrototypeC.l Proto_transcribe_n_segments(*session)
PrototypeC   Proto_transcribe_segment_init(*seg.transcribe_segment)
PrototypeC.l Proto_transcribe_get_segment(*session, idx.l, *seg.transcribe_segment)
PrototypeC.i Proto_transcribe_detected_language(*session)
PrototypeC.i Proto_transcribe_status_string(status.l)
PrototypeC   Proto_transcribe_timings_init(*t.transcribe_timings)
PrototypeC.l Proto_transcribe_get_timings(*session, *t.transcribe_timings)

; --- Library & Function Handles ---
Global gTRLib = 0
Global gTRBackendsInited = #False
Global gTRDllDir.s = ""
Global gTRModel = 0
Global gTRLoadedModelPath.s = ""
Global gTRLoadedBackend = -1
Global gTRModelBackendName.s = ""

; --- sherpa-onnx Library & Model Handles ---
Global gSherpaLib = 0
Global gSherpaDllDir.s = ""
Global gSherpaRecognizer = 0
Global gSherpaLoadedModelDir.s = ""
Global gSherpaLoadedThreads.l = 0

Global fn_SherpaCreateOfflineRecognizer.Proto_SherpaOnnxCreateOfflineRecognizer
Global fn_SherpaDestroyOfflineRecognizer.Proto_SherpaOnnxDestroyOfflineRecognizer
Global fn_SherpaCreateOfflineStream.Proto_SherpaOnnxCreateOfflineStream
Global fn_SherpaDestroyOfflineStream.Proto_SherpaOnnxDestroyOfflineStream
Global fn_SherpaAcceptWaveformOffline.Proto_SherpaOnnxAcceptWaveformOffline
Global fn_SherpaDecodeOfflineStream.Proto_SherpaOnnxDecodeOfflineStream
Global fn_SherpaGetOfflineStreamResult.Proto_SherpaOnnxGetOfflineStreamResult
Global fn_SherpaDestroyOfflineRecognizerResult.Proto_SherpaOnnxDestroyOfflineRecognizerResult

Global fn_transcribe_version.Proto_transcribe_version
Global fn_transcribe_backend_init_params_init.Proto_transcribe_backend_init_params_init
Global fn_transcribe_init_backends_ex.Proto_transcribe_init_backends_ex
Global fn_transcribe_backend_available.Proto_transcribe_backend_available
Global fn_transcribe_model_load_params_init.Proto_transcribe_model_load_params_init
Global fn_transcribe_model_load_file.Proto_transcribe_model_load_file
Global fn_transcribe_model_free.Proto_transcribe_model_free
Global fn_transcribe_model_backend.Proto_transcribe_model_backend
Global fn_transcribe_session_params_init.Proto_transcribe_session_params_init
Global fn_transcribe_session_init.Proto_transcribe_session_init
Global fn_transcribe_session_free.Proto_transcribe_session_free
Global fn_transcribe_set_abort_callback.Proto_transcribe_set_abort_callback
Global fn_transcribe_run_params_init.Proto_transcribe_run_params_init
Global fn_transcribe_run.Proto_transcribe_run
Global fn_transcribe_full_text.Proto_transcribe_full_text
Global fn_transcribe_n_segments.Proto_transcribe_n_segments
Global fn_transcribe_segment_init.Proto_transcribe_segment_init
Global fn_transcribe_get_segment.Proto_transcribe_get_segment
Global fn_transcribe_detected_language.Proto_transcribe_detected_language
Global fn_transcribe_status_string.Proto_transcribe_status_string
Global fn_transcribe_timings_init.Proto_transcribe_timings_init
Global fn_transcribe_get_timings.Proto_transcribe_get_timings

; --- UI & Worker State ---
Global gTRInputPath.s = ""
Global gTRModelPath.s = ""
Global gTRLastSavePath.s = ""
Global gTRDuration.d = 0.0
Global gTRFileSize.q = 0
Global gTRCancelled = #False
Global gTRWorkerRunning = #False
Global gTRWorkerStage = 0 ; 0=idle, 1=loading model, 2=transcribing
Global gTRWorkerStatus = 0
Global gTRWorkerError.s = ""
Global gTRResultText.s = ""
Global gTRDetectedLang.s = ""
Global gTRLastUseRtl = #True
Global gTRTotalTimeSec.d = 0.0
Global gTRMutex = 0
Global gTRLiveRevision = 0
Global gTRProcessedSamples.q = 0
Global gTRCopyNoticeUntil = 0
Global NewList gTRSegments.TRSegmentItem()

; Worker input parameters (copied before starting thread)
Global *gTRWorkerPcm = 0
Global gTRWorkerNSamples.l = 0
Global gTRWorkerModelPath.s = ""
Global gTRWorkerBackend.l = #TRANSCRIBE_BACKEND_AUTO
Global gTRWorkerLang.s = "fa"

; --- System CPU & RAM Usage Monitoring State ---
Prototype.l Proto_GetSystemTimes(*idle, *kernel, *user)
Global gTRKernel32 = 0
Global fn_GetSystemTimes.Proto_GetSystemTimes = 0
Global gTRPrevIdle.q = 0
Global gTRPrevKernel.q = 0
Global gTRPrevUser.q = 0
Global gTRLastSysTick = 0

; --- Win32 RichEdit RTL Constants ---
#TR_PFM_ALIGNMENT = $00000008
#TR_PFM_RTLPARA   = $00010000
#TR_PFA_LEFT      = 1
#TR_PFA_RIGHT     = 2
#TR_PFE_RTLPARA   = $0001

; =====================================================================
; Helper: Set RTL (Vazirmatn) or LTR (Segoe UI) on Transcript Editor
; =====================================================================
Procedure ApplyTranscribeEditorStyle(isPersian.i)
  If Not IsGadget(#EDIT_TR_OUTPUT) : ProcedureReturn : EndIf
  Protected hwnd = GadgetID(#EDIT_TR_OUTPUT)
  
  If isPersian
    If gFontRTL : SetGadgetFont(#EDIT_TR_OUTPUT, FontID(gFontRTL)) : EndIf
  Else
    If gFontLTR : SetGadgetFont(#EDIT_TR_OUTPUT, FontID(gFontLTR)) : EndIf
  EndIf
  
  Protected exStyle = GetWindowLongPtr_(hwnd, #GWL_EXSTYLE)
  If isPersian
    exStyle | #WS_EX_RTLREADING | #WS_EX_RIGHT
  Else
    exStyle & (~(#WS_EX_RTLREADING | #WS_EX_RIGHT))
  EndIf
  SetWindowLongPtr_(hwnd, #GWL_EXSTYLE, exStyle)
  SetWindowPos_(hwnd, 0, 0, 0, 0, 0, #SWP_NOMOVE | #SWP_NOSIZE | #SWP_NOZORDER | #SWP_FRAMECHANGED)
  
  Protected pf.PARAFORMAT2
  pf\cbSize = SizeOf(PARAFORMAT2)
  pf\dwMask = #TR_PFM_ALIGNMENT | #TR_PFM_RTLPARA
  If isPersian
    pf\wAlignment = #TR_PFA_RIGHT
    pf\wEffects = #TR_PFE_RTLPARA
  Else
    pf\wAlignment = #TR_PFA_LEFT
    pf\wEffects = 0
  EndIf
  SendMessage_(hwnd, #EM_SETSEL, 0, -1)
  SendMessage_(hwnd, #EM_SETPARAFORMAT, 0, @pf)
  SendMessage_(hwnd, #EM_SETSEL, 0, 0)
  InvalidateRect_(hwnd, 0, #True)
EndProcedure

Declare.i ContainsPersianChars(text.s)

Procedure.i ShouldUseRtlForTranscript(txt.s = "")
  If IsGadget(#COMBO_TR_LANG)
    Protected langIdx = GetGadgetState(#COMBO_TR_LANG)
    If langIdx = 0 : ProcedureReturn #True : EndIf  ; Persian (fa) -> always RTL
    If langIdx = 2 : ProcedureReturn #False : EndIf ; English (en) -> always LTR
  EndIf
  ; Auto Detect -> check detected language or Persian characters
  If LCase(gTRDetectedLang) = "fa" Or LCase(gTRDetectedLang) = "persian"
    ProcedureReturn #True
  EndIf
  If txt <> "" And ContainsPersianChars(txt)
    ProcedureReturn #True
  EndIf
  ProcedureReturn #False
EndProcedure

Procedure OnTranscribeLangChange()
  If Not IsGadget(#COMBO_TR_LANG) : ProcedureReturn : EndIf
  gTRLastUseRtl = ShouldUseRtlForTranscript(GetGadgetText(#EDIT_TR_OUTPUT))
  ApplyTranscribeEditorStyle(gTRLastUseRtl)
EndProcedure

Declare UpdateTranscribeTextStats()
Declare CopyTranscribeText()

; =====================================================================
; Helper: Flash Taskbar Icon When Window Is Not Focused
; =====================================================================
Structure TR_FLASHWINFO Align #PB_Structure_AlignC
  cbSize.l
  hwnd.i
  dwFlags.l
  uCount.l
  dwTimeout.l
EndStructure

Procedure FlashAppTaskbar(count.l = 3)
  Protected hwnd = WindowID(#WIN_MAIN)
  If hwnd = 0 : ProcedureReturn : EndIf
  If GetForegroundWindow_() = hwnd : ProcedureReturn : EndIf
  Protected fwi.TR_FLASHWINFO
  fwi\cbSize = SizeOf(TR_FLASHWINFO)
  fwi\hwnd = hwnd
  fwi\dwFlags = #FLASHW_ALL
  fwi\uCount = count
  fwi\dwTimeout = 0
  FlashWindowEx_(@fwi)
EndProcedure

; =====================================================================
; Helper: Detect Persian/Arabic RTL Characters in Text
; =====================================================================
Procedure.i ContainsPersianChars(text.s)
  Protected i, ch.u, n = Len(text)
  For i = 1 To n
    ch = Asc(Mid(text, i, 1))
    If (ch >= $0600 And ch <= $06FF) Or (ch >= $0750 And ch <= $077F) Or (ch >= $FB50 And ch <= $FDFF) Or (ch >= $FE70 And ch <= $FEFF)
      ProcedureReturn #True
    EndIf
  Next
  ProcedureReturn #False
EndProcedure

; =====================================================================
; Helper: Segmented vs Continuous Transcript Formatting
; =====================================================================
Procedure.s BuildTranscribeDisplayText()
  Protected useSeg = #True
  If IsGadget(#CHK_TR_SEGMENTED)
    useSeg = Bool(GetFluentState(#CHK_TR_SEGMENTED) = #PB_Checkbox_Checked)
  EndIf
  
  Protected out.s = ""
  If gTRMutex : LockMutex(gTRMutex) : EndIf
  If useSeg And ListSize(gTRSegments()) > 0
    ForEach gTRSegments()
      If gTRSegments()\text <> ""
        If out <> "" : out + #CRLF$ : EndIf
        out + gTRSegments()\text
      EndIf
    Next
  EndIf
  If out = ""
    out = gTRResultText
  EndIf
  If gTRMutex : UnlockMutex(gTRMutex) : EndIf
  ProcedureReturn out
EndProcedure

Procedure RefreshTranscribeOutputDisplay(scrollToEnd.i = #False)
  If Not IsGadget(#EDIT_TR_OUTPUT) : ProcedureReturn : EndIf
  Protected txt.s = BuildTranscribeDisplayText()
  If txt = "" : ProcedureReturn : EndIf
  SetGadgetText(#EDIT_TR_OUTPUT, txt)
  ApplyTranscribeEditorStyle(gTRLastUseRtl)
  UpdateTranscribeTextStats()
  If scrollToEnd
    SendMessage_(GadgetID(#EDIT_TR_OUTPUT), #WM_VSCROLL, #SB_BOTTOM, 0)
  EndIf
EndProcedure

; =====================================================================
; Helper: Live CPU % and RAM % Usage Indicator
; =====================================================================
Procedure InitTranscribeSysUsage()
  If gTRKernel32 = 0
    gTRKernel32 = OpenLibrary(#PB_Any, "kernel32.dll")
    If gTRKernel32
      fn_GetSystemTimes = GetFunction(gTRKernel32, "GetSystemTimes")
    EndIf
  EndIf
  gTRPrevIdle = 0 : gTRPrevKernel = 0 : gTRPrevUser = 0
  If fn_GetSystemTimes : fn_GetSystemTimes(@gTRPrevIdle, @gTRPrevKernel, @gTRPrevUser) : EndIf
  gTRLastSysTick = 0
  If IsGadget(#TXT_TR_SYSUSAGE)
    Protected mem.MEMORYSTATUSEX
    mem\dwLength = SizeOf(MEMORYSTATUSEX)
    GlobalMemoryStatusEx_(@mem)
    SetGadgetText(#TXT_TR_SYSUSAGE, "CPU: --%  |  RAM: " + Str(mem\dwMemoryLoad) + "%")
    HideGadget(#TXT_TR_SYSUSAGE, #False)
  EndIf
EndProcedure

Procedure UpdateTranscribeSysUsage()
  If Not IsGadget(#TXT_TR_SYSUSAGE) : ProcedureReturn : EndIf
  Protected now = ElapsedMilliseconds()
  If gTRLastSysTick <> 0 And (now - gTRLastSysTick) < 500 : ProcedureReturn : EndIf
  gTRLastSysTick = now
  
  Protected idle.q = 0, kernel.q = 0, user.q = 0
  Protected cpuPct = 0
  If fn_GetSystemTimes And fn_GetSystemTimes(@idle, @kernel, @user)
    Protected dIdle.q = idle - gTRPrevIdle
    Protected dKernel.q = kernel - gTRPrevKernel
    Protected dUser.q = user - gTRPrevUser
    Protected dTotal.q = dKernel + dUser
    If dTotal > 0
      cpuPct = Int(((dTotal - dIdle) * 100.0) / dTotal)
      If cpuPct < 0 : cpuPct = 0 : EndIf
      If cpuPct > 100 : cpuPct = 100 : EndIf
    EndIf
    gTRPrevIdle = idle
    gTRPrevKernel = kernel
    gTRPrevUser = user
  EndIf
  
  Protected mem.MEMORYSTATUSEX
  mem\dwLength = SizeOf(MEMORYSTATUSEX)
  GlobalMemoryStatusEx_(@mem)
  
  SetGadgetText(#TXT_TR_SYSUSAGE, "CPU: " + Str(cpuPct) + "%  |  RAM: " + Str(mem\dwMemoryLoad) + "%")
EndProcedure

Procedure HideTranscribeSysUsage()
  If IsGadget(#TXT_TR_SYSUSAGE)
    HideGadget(#TXT_TR_SYSUSAGE, #True)
    SetGadgetText(#TXT_TR_SYSUSAGE, "")
  EndIf
EndProcedure

; =====================================================================
; Helper: Word Count & UTF-8 Size (KB) below Transcript Box
; =====================================================================
Procedure.i CountWordsUTF8(text.s)
  Protected len = Len(text)
  Protected i, ch.u, inWord = #False, count = 0
  For i = 1 To len
    ch = Asc(Mid(text, i, 1))
    If ch = 32 Or ch = 9 Or ch = 10 Or ch = 13 Or ch = $00A0
      inWord = #False
    Else
      If Not inWord
        count + 1
        inWord = #True
      EndIf
    EndIf
  Next
  ProcedureReturn count
EndProcedure

Procedure UpdateTranscribeTextStats()
  If Not IsGadget(#TXT_TR_STATS) Or Not IsGadget(#EDIT_TR_OUTPUT) : ProcedureReturn : EndIf
  Protected txt.s = Trim(GetGadgetText(#EDIT_TR_OUTPUT))
  If txt = ""
    SetGadgetText(#TXT_TR_STATS, "")
    ProcedureReturn
  EndIf
  Protected words = CountWordsUTF8(txt)
  Protected bytes = StringByteLength(txt, #PB_UTF8)
  Protected kb.d = bytes / 1024.0
  Protected kbStr.s
  If kb < 10.0
    kbStr = StrD(kb, 2) + " KB"
  Else
    kbStr = StrD(kb, 1) + " KB"
  EndIf
  SetGadgetText(#TXT_TR_STATS, Str(words) + " words  |  " + kbStr)
EndProcedure

; =====================================================================
; Helper: Detect & Resolve sherpa-onnx Model Files (RNNT or NeMo CTC)
; =====================================================================
Procedure.i IsSherpaModelPath(path.s)
  If path = "" : ProcedureReturn #False : EndIf
  If FileSize(path) = -2 ; Directory
    Protected d.s = path
    If Right(d, 1) <> "\" : d + "\" : EndIf
    If FileSize(d + "tokens.txt") > 0 : ProcedureReturn #True : EndIf
    ProcedureReturn #False
  EndIf
  Protected ext.s = LCase(GetExtensionPart(path))
  Protected fname.s = LCase(GetFilePart(path))
  If ext = "onnx" Or fname = "tokens.txt"
    ProcedureReturn #True
  EndIf
  ProcedureReturn #False
EndProcedure

Procedure.s GetSherpaModelDir(path.s)
  If path = "" : ProcedureReturn "" : EndIf
  Protected d.s
  If FileSize(path) = -2
    d = path
  Else
    d = GetPathPart(path)
  EndIf
  If d <> "" And Right(d, 1) <> "\" : d + "\" : EndIf
  ProcedureReturn d
EndProcedure

Procedure.i ResolveSherpaModelFiles(pathOrDir.s, *enc.String, *dec.String, *joi.String, *ctc.String, *tok.String)
  *enc\s = "" : *dec\s = "" : *joi\s = "" : *ctc\s = "" : *tok\s = ""
  Protected d.s = GetSherpaModelDir(pathOrDir)
  If d = "" : ProcedureReturn #False : EndIf
  If FileSize(d + "tokens.txt") <= 0 : ProcedureReturn #False : EndIf
  *tok\s = d + "tokens.txt"
  
  Protected selName.s = LCase(GetFilePart(pathOrDir))
  Protected preferFp32 = Bool(selName = "encoder.onnx" Or selName = "decoder.onnx" Or selName = "joiner.onnx")
  
  ; Check RNNT transducer triplet (prefer int8 unless user explicitly picked fp32)
  If Not preferFp32 And FileSize(d + "encoder.int8.onnx") > 0 And FileSize(d + "decoder.int8.onnx") > 0 And FileSize(d + "joiner.int8.onnx") > 0
    *enc\s = d + "encoder.int8.onnx"
    *dec\s = d + "decoder.int8.onnx"
    *joi\s = d + "joiner.int8.onnx"
    ProcedureReturn #True
  EndIf
  If FileSize(d + "encoder.onnx") > 0 And FileSize(d + "decoder.onnx") > 0 And FileSize(d + "joiner.onnx") > 0
    *enc\s = d + "encoder.onnx"
    *dec\s = d + "decoder.onnx"
    *joi\s = d + "joiner.onnx"
    ProcedureReturn #True
  EndIf
  If FileSize(d + "encoder.int8.onnx") > 0 And FileSize(d + "decoder.int8.onnx") > 0 And FileSize(d + "joiner.int8.onnx") > 0
    *enc\s = d + "encoder.int8.onnx"
    *dec\s = d + "decoder.int8.onnx"
    *joi\s = d + "joiner.int8.onnx"
    ProcedureReturn #True
  EndIf
  
  ; Check NeMo CTC single-file model
  If FileSize(d + "model.int8.onnx") > 0
    *ctc\s = d + "model.int8.onnx"
    ProcedureReturn #True
  EndIf
  If FileSize(d + "model.onnx") > 0
    *ctc\s = d + "model.onnx"
    ProcedureReturn #True
  EndIf
  
  ProcedureReturn #False
EndProcedure

Procedure.s GetTranscribeModelDisplayName(path.s)
  If path = "" : ProcedureReturn "" : EndIf
  If IsSherpaModelPath(path)
    Protected d.s = GetSherpaModelDir(path)
    If Right(d, 1) = "\" : d = Left(d, Len(d) - 1) : EndIf
    Protected folderName.s = GetFilePart(d)
    If folderName = "" : folderName = GetFilePart(path) : EndIf
    ProcedureReturn folderName + "  [sherpa-onnx]"
  EndIf
  ProcedureReturn GetFilePart(path)
EndProcedure

; =====================================================================
; Helper: Enable/Disable Controls Based on Model Availability
; =====================================================================
Procedure.i HasValidTranscribeModel()
  If gTRModelPath = "" : ProcedureReturn #False : EndIf
  If IsSherpaModelPath(gTRModelPath)
    Protected e.String, d.String, j.String, c.String, t.String
    ProcedureReturn ResolveSherpaModelFiles(gTRModelPath, @e, @d, @j, @c, @t)
  EndIf
  If FileSize(gTRModelPath) > 0
    ProcedureReturn #True
  EndIf
  ProcedureReturn #False
EndProcedure

Procedure UpdateTranscribeModelState()
  Protected hasModel = HasValidTranscribeModel()
  If hasModel
    If IsGadget(#STR_TR_MODEL) : SetGadgetText(#STR_TR_MODEL, GetTranscribeModelDisplayName(gTRModelPath)) : EndIf
    SetFluentButtonDisabled(#BTN_BROWSE_TR, #False)
    If IsGadget(#COMBO_TR_LANG) : DisableGadget(#COMBO_TR_LANG, #False) : EndIf
    If IsGadget(#COMBO_TR_DEVICE) : DisableGadget(#COMBO_TR_DEVICE, #False) : EndIf
    If IsGadget(#EDIT_TR_OUTPUT) : DisableGadget(#EDIT_TR_OUTPUT, #False) : EndIf
    If IsGadget(#CHK_TR_SEGMENTED) : SetFluentCheckDisabled(#CHK_TR_SEGMENTED, #False) : EndIf
    If gTRInputPath <> "" And FileSize(gTRInputPath) >= 0
      SetFluentButtonDisabled(#BTN_TR_START, #False)
      SetGadgetColor(#TXT_STATUS_TR, #PB_Gadget_FrontColor, gColTextMuted)
      SetGadgetText(#TXT_STATUS_TR, "Ready. Choose language/device and click Transcribe.")
    Else
      SetFluentButtonDisabled(#BTN_TR_START, #True)
      SetFluentInfoText(#TXT_TR_INFO, "Drop an audio or video file here, or click Browse...")
      SetGadgetColor(#TXT_STATUS_TR, #PB_Gadget_FrontColor, gColTextMuted)
      SetGadgetText(#TXT_STATUS_TR, "Ready. Select an audio or video file.")
    EndIf
  Else
    If IsGadget(#STR_TR_MODEL) : SetGadgetText(#STR_TR_MODEL, "No model selected — click Browse...") : EndIf
    SetFluentButtonDisabled(#BTN_BROWSE_TR, #True)
    SetFluentButtonDisabled(#BTN_TR_START, #True)
    SetFluentButtonDisabled(#BTN_TR_COPY, #True)
    SetFluentButtonDisabled(#BTN_TR_SAVE_AS, #True)
    If IsGadget(#COMBO_TR_LANG) : DisableGadget(#COMBO_TR_LANG, #True) : EndIf
    If IsGadget(#COMBO_TR_DEVICE) : DisableGadget(#COMBO_TR_DEVICE, #True) : EndIf
    If IsGadget(#EDIT_TR_OUTPUT) : DisableGadget(#EDIT_TR_OUTPUT, #True) : EndIf
    If IsGadget(#CHK_TR_SEGMENTED) : SetFluentCheckDisabled(#CHK_TR_SEGMENTED, #True) : EndIf
    SetFluentInfoText(#TXT_TR_INFO, "Model required: Please select a .gguf or Shenava .onnx model to enable transcription.")
    SetGadgetColor(#TXT_STATUS_TR, #PB_Gadget_FrontColor, gColDanger)
    SetGadgetText(#TXT_STATUS_TR, "Model file not found. Please browse and select a .gguf or .onnx model first.")
  EndIf
EndProcedure

; =====================================================================
; Helper: Allocate UTF-8 C String Buffer
; =====================================================================
Procedure.i AllocUTF8(text.s)
  Protected bytes = StringByteLength(text, #PB_UTF8) + 1
  Protected *buf = AllocateMemory(bytes)
  If *buf
    PokeS(*buf, text, -1, #PB_UTF8)
  EndIf
  ProcedureReturn *buf
EndProcedure

; =====================================================================
; Helper: Format Milliseconds as SRT Timestamp (HH:MM:SS,mmm)
; =====================================================================
Procedure.s FormatSRTTime(ms.q)
  If ms < 0 : ms = 0 : EndIf
  Protected totalSec.q = ms / 1000
  Protected remMs.q = ms % 1000
  Protected hh.q = totalSec / 3600
  Protected mm.q = (totalSec % 3600) / 60
  Protected ss.q = totalSec % 60
  ProcedureReturn RSet(Str(hh), 2, "0") + ":" + RSet(Str(mm), 2, "0") + ":" + RSet(Str(ss), 2, "0") + "," + RSet(Str(remMs), 3, "0")
EndProcedure

; =====================================================================
; Locate transcribe.dll and Default Persian GGUF Model
; =====================================================================
Procedure.s FindTranscribeDllDir()
  Protected cand1.s = gAppDir + "transcribe\transcribe-native-windows-x86_64-cpu-vulkan\"
  If FileSize(cand1 + "transcribe.dll") > 0 : ProcedureReturn cand1 : EndIf
  
  Protected cand2.s = gAppDir + "transcribe\"
  If FileSize(cand2 + "transcribe.dll") > 0 : ProcedureReturn cand2 : EndIf
  
  If FileSize(gAppDir + "transcribe.dll") > 0 : ProcedureReturn gAppDir : EndIf
  
  ; Search subdirectories under gAppDir\transcribe\
  Protected dir = ExamineDirectory(#PB_Any, gAppDir + "transcribe\", "*")
  If dir
    While NextDirectoryEntry(dir)
      If DirectoryEntryType(dir) = #PB_DirectoryEntry_Directory
        Protected sub.s = DirectoryEntryName(dir)
        If sub <> "." And sub <> ".."
          If FileSize(gAppDir + "transcribe\" + sub + "\transcribe.dll") > 0
            FinishDirectory(dir)
            ProcedureReturn gAppDir + "transcribe\" + sub + "\"
          EndIf
        EndIf
      EndIf
    Wend
    FinishDirectory(dir)
  EndIf
  ProcedureReturn ""
EndProcedure

Procedure.s FindDefaultTranscribeModel()
  ; Prefer Shenava-Koochik v1.5 RNNT (sherpa-onnx) if installed
  Protected shenavaPref.s = gAppDir + "transcribe\shenava-koochik-v1.5-rnnt\encoder.int8.onnx"
  If FileSize(shenavaPref) > 0 : ProcedureReturn shenavaPref : EndIf
  
  Protected preferred.s = gAppDir + "transcribe\whisper-large-v3-turbo-persian-Q4_K_M.gguf"
  If FileSize(preferred) > 0 : ProcedureReturn preferred : EndIf
  
  ; Fallback: any valid sherpa-onnx model subdirectory in transcribe\
  Protected dir = ExamineDirectory(#PB_Any, gAppDir + "transcribe\", "*")
  If dir
    While NextDirectoryEntry(dir)
      If DirectoryEntryType(dir) = #PB_DirectoryEntry_Directory
        Protected sub.s = DirectoryEntryName(dir)
        If sub <> "." And sub <> ".."
          Protected subPath.s = gAppDir + "transcribe\" + sub + "\"
          Protected e.String, d.String, j.String, c.String, t.String
          If ResolveSherpaModelFiles(subPath, @e, @d, @j, @c, @t)
            FinishDirectory(dir)
            If e\s <> "" : ProcedureReturn e\s : Else : ProcedureReturn c\s : EndIf
          EndIf
        EndIf
      EndIf
    Wend
    FinishDirectory(dir)
  EndIf
  
  ; Fallback: first .gguf in transcribe folder
  dir = ExamineDirectory(#PB_Any, gAppDir + "transcribe\", "*.gguf")
  If dir
    If NextDirectoryEntry(dir)
      Protected found.s = gAppDir + "transcribe\" + DirectoryEntryName(dir)
      FinishDirectory(dir)
      ProcedureReturn found
    EndIf
    FinishDirectory(dir)
  EndIf
  ProcedureReturn ""
EndProcedure

; =====================================================================
; Locate & Load sherpa-onnx-c-api.dll
; =====================================================================
Procedure.s FindSherpaDllDir()
  Protected cand1.s = gAppDir + "transcribe\sherpa-onnx\"
  If FileSize(cand1 + "sherpa-onnx-c-api.dll") > 0 : ProcedureReturn cand1 : EndIf
  
  Protected cand2.s = gAppDir + "transcribe\"
  If FileSize(cand2 + "sherpa-onnx-c-api.dll") > 0 : ProcedureReturn cand2 : EndIf
  
  If FileSize(gAppDir + "sherpa-onnx-c-api.dll") > 0 : ProcedureReturn gAppDir : EndIf
  
  Protected dir = ExamineDirectory(#PB_Any, gAppDir + "transcribe\", "*")
  If dir
    While NextDirectoryEntry(dir)
      If DirectoryEntryType(dir) = #PB_DirectoryEntry_Directory
        Protected sub.s = DirectoryEntryName(dir)
        If sub <> "." And sub <> ".."
          If FileSize(gAppDir + "transcribe\" + sub + "\sherpa-onnx-c-api.dll") > 0
            FinishDirectory(dir)
            ProcedureReturn gAppDir + "transcribe\" + sub + "\"
          EndIf
        EndIf
      EndIf
    Wend
    FinishDirectory(dir)
  EndIf
  ProcedureReturn ""
EndProcedure

Procedure EnsureSherpaLibrary()
  If gSherpaLib : ProcedureReturn #True : EndIf
  
  gSherpaDllDir = FindSherpaDllDir()
  If gSherpaDllDir = ""
    WriteLog("Sherpa-ONNX error: sherpa-onnx-c-api.dll not found under " + gAppDir + "transcribe\sherpa-onnx\")
    ProcedureReturn #False
  EndIf
  
  Protected k32 = OpenLibrary(#PB_Any, "kernel32.dll")
  If k32
    CallFunction(k32, "SetDllDirectoryW", @gSherpaDllDir)
    CloseLibrary(k32)
  EndIf
  gSherpaLib = OpenLibrary(#PB_Any, gSherpaDllDir + "sherpa-onnx-c-api.dll")
  If gSherpaLib = 0
    WriteLog("Sherpa-ONNX error: Failed to load " + gSherpaDllDir + "sherpa-onnx-c-api.dll")
    ProcedureReturn #False
  EndIf
  
  fn_SherpaCreateOfflineRecognizer        = GetFunction(gSherpaLib, "SherpaOnnxCreateOfflineRecognizer")
  fn_SherpaDestroyOfflineRecognizer       = GetFunction(gSherpaLib, "SherpaOnnxDestroyOfflineRecognizer")
  fn_SherpaCreateOfflineStream            = GetFunction(gSherpaLib, "SherpaOnnxCreateOfflineStream")
  fn_SherpaDestroyOfflineStream           = GetFunction(gSherpaLib, "SherpaOnnxDestroyOfflineStream")
  fn_SherpaAcceptWaveformOffline          = GetFunction(gSherpaLib, "SherpaOnnxAcceptWaveformOffline")
  fn_SherpaDecodeOfflineStream            = GetFunction(gSherpaLib, "SherpaOnnxDecodeOfflineStream")
  fn_SherpaGetOfflineStreamResult         = GetFunction(gSherpaLib, "SherpaOnnxGetOfflineStreamResult")
  fn_SherpaDestroyOfflineRecognizerResult = GetFunction(gSherpaLib, "SherpaOnnxDestroyOfflineRecognizerResult")
  
  If fn_SherpaCreateOfflineRecognizer = 0 Or fn_SherpaDecodeOfflineStream = 0 Or fn_SherpaGetOfflineStreamResult = 0
    WriteLog("Sherpa-ONNX error: Missing required exports in sherpa-onnx-c-api.dll")
    CloseLibrary(gSherpaLib) : gSherpaLib = 0
    ProcedureReturn #False
  EndIf
  
  WriteLog("sherpa-onnx-c-api.dll loaded from " + gSherpaDllDir)
  ProcedureReturn #True
EndProcedure

; =====================================================================
; Load transcribe.dll and Initialize Backends
; =====================================================================
Procedure EnsureTranscribeLibrary()
  If gTRLib And gTRBackendsInited : ProcedureReturn #True : EndIf
  
  gTRDllDir = FindTranscribeDllDir()
  If gTRDllDir = ""
    WriteLog("Transcribe error: transcribe.dll not found under " + gAppDir + "transcribe\")
    ProcedureReturn #False
  EndIf
  
  ; Add DLL directory so ggml.dll, ggml-base.dll, ggml-vulkan.dll, ggml-cpu-*.dll resolve
  Protected k32 = OpenLibrary(#PB_Any, "kernel32.dll")
  If k32
    CallFunction(k32, "SetDllDirectoryW", @gTRDllDir)
    CloseLibrary(k32)
  EndIf
  gTRLib = OpenLibrary(#PB_Any, gTRDllDir + "transcribe.dll")
  If gTRLib = 0
    WriteLog("Transcribe error: Failed to load " + gTRDllDir + "transcribe.dll")
    ProcedureReturn #False
  EndIf
  
  fn_transcribe_version                   = GetFunction(gTRLib, "transcribe_version")
  fn_transcribe_backend_init_params_init  = GetFunction(gTRLib, "transcribe_backend_init_params_init")
  fn_transcribe_init_backends_ex          = GetFunction(gTRLib, "transcribe_init_backends_ex")
  fn_transcribe_backend_available         = GetFunction(gTRLib, "transcribe_backend_available")
  fn_transcribe_model_load_params_init    = GetFunction(gTRLib, "transcribe_model_load_params_init")
  fn_transcribe_model_load_file           = GetFunction(gTRLib, "transcribe_model_load_file")
  fn_transcribe_model_free                = GetFunction(gTRLib, "transcribe_model_free")
  fn_transcribe_model_backend             = GetFunction(gTRLib, "transcribe_model_backend")
  fn_transcribe_session_params_init       = GetFunction(gTRLib, "transcribe_session_params_init")
  fn_transcribe_session_init              = GetFunction(gTRLib, "transcribe_session_init")
  fn_transcribe_session_free              = GetFunction(gTRLib, "transcribe_session_free")
  fn_transcribe_set_abort_callback        = GetFunction(gTRLib, "transcribe_set_abort_callback")
  fn_transcribe_run_params_init           = GetFunction(gTRLib, "transcribe_run_params_init")
  fn_transcribe_run                       = GetFunction(gTRLib, "transcribe_run")
  fn_transcribe_full_text                 = GetFunction(gTRLib, "transcribe_full_text")
  fn_transcribe_n_segments                = GetFunction(gTRLib, "transcribe_n_segments")
  fn_transcribe_segment_init              = GetFunction(gTRLib, "transcribe_segment_init")
  fn_transcribe_get_segment               = GetFunction(gTRLib, "transcribe_get_segment")
  fn_transcribe_detected_language         = GetFunction(gTRLib, "transcribe_detected_language")
  fn_transcribe_status_string             = GetFunction(gTRLib, "transcribe_status_string")
  fn_transcribe_timings_init              = GetFunction(gTRLib, "transcribe_timings_init")
  fn_transcribe_get_timings               = GetFunction(gTRLib, "transcribe_get_timings")
  
  If fn_transcribe_model_load_file = 0 Or fn_transcribe_run = 0 Or fn_transcribe_init_backends_ex = 0
    WriteLog("Transcribe error: Missing required exports in transcribe.dll")
    CloseLibrary(gTRLib) : gTRLib = 0
    ProcedureReturn #False
  EndIf
  
  ; Initialize backends (Vulkan + CPU plugins in gTRDllDir)
  Protected bParams.transcribe_backend_init_params
  fn_transcribe_backend_init_params_init(@bParams)
  Protected *dirUtf8 = AllocUTF8(gTRDllDir)
  bParams\artifact_dir = *dirUtf8
  bParams\allowed_backends = #TRANSCRIBE_BACKEND_MASK_ALL
  Protected bStatus.l = fn_transcribe_init_backends_ex(@bParams)
  If *dirUtf8 : FreeMemory(*dirUtf8) : EndIf
  
  If bStatus <> #TRANSCRIBE_OK
    WriteLog("Transcribe warning: init_backends_ex returned status " + Str(bStatus))
  EndIf
  
  gTRBackendsInited = #True
  Protected hasVk = 0
  If fn_transcribe_backend_available : hasVk = fn_transcribe_backend_available(#TRANSCRIBE_BACKEND_VULKAN) : EndIf
  WriteLog("Transcribe.dll loaded from " + gTRDllDir + " (Vulkan available: " + Str(hasVk) + ")")
  ProcedureReturn #True
EndProcedure

Procedure.s GetTranscribeVersion()
  If Not EnsureTranscribeLibrary() : ProcedureReturn "Not found" : EndIf
  If fn_transcribe_version
    Protected *p = fn_transcribe_version()
    If *p : ProcedureReturn PeekS(*p, -1, #PB_UTF8) : EndIf
  EndIf
  ProcedureReturn "Unknown"
EndProcedure

Procedure CleanupTranscribe()
  gTRCancelled = #True
  Protected waitMs = 0
  While gTRWorkerRunning And waitMs < 3000
    Delay(25)
    waitMs + 25
  Wend
  If gTRModel And fn_transcribe_model_free
    fn_transcribe_model_free(gTRModel)
    gTRModel = 0
  EndIf
  If gTRLib
    CloseLibrary(gTRLib)
    gTRLib = 0
  EndIf
  If gSherpaRecognizer And fn_SherpaDestroyOfflineRecognizer
    fn_SherpaDestroyOfflineRecognizer(gSherpaRecognizer)
    gSherpaRecognizer = 0
    gSherpaLoadedModelDir = ""
  EndIf
  If gSherpaLib
    CloseLibrary(gSherpaLib)
    gSherpaLib = 0
  EndIf
  If gTRKernel32
    CloseLibrary(gTRKernel32)
    gTRKernel32 = 0
    fn_GetSystemTimes = 0
  EndIf
  If gTRMutex
    FreeMutex(gTRMutex)
    gTRMutex = 0
  EndIf
  gTRBackendsInited = #False
EndProcedure

; =====================================================================
; Abort Callback (called by transcribe.cpp during inference)
; =====================================================================
ProcedureC.b TranscribeAbortCallback(*userData)
  If gTRCancelled : ProcedureReturn 1 : EndIf
  ProcedureReturn 0
EndProcedure

; =====================================================================
; Probe Media Duration using FFmpeg
; =====================================================================
Procedure ProbeTranscribeInfo(filePath.s)
  Protected batFile.s = gTempDir + "alzara_trprobe.bat"
  Protected outFile.s = gTempDir + "alzara_trprobe_out.txt"
  Protected allOutput.s, pos
  
  gTRDuration = 0.0
  gTRFileSize = FileSize(filePath)
  
  If FileSize(outFile) >= 0 : DeleteFile(outFile) : EndIf
  Protected cmd.s = Chr(34) + gFFmpegPath + Chr(34) + " -i " + Chr(34) + filePath + Chr(34) + " 2>" + Chr(34) + outFile + Chr(34)
  If WriteBatFile(batFile, cmd) = "" : ProcedureReturn : EndIf
  RunBatAndWait(batFile) : Delay(80)
  allOutput = ReadEntireFile(outFile)
  
  pos = FindString(allOutput, "Duration:")
  If pos > 0
    Protected durStr.s = Mid(allOutput, pos + 10, 11)
    gTRDuration = ValD(Mid(durStr, 1, 2)) * 3600.0 + ValD(Mid(durStr, 4, 2)) * 60.0 + ValD(Mid(durStr, 7, 5))
  EndIf
EndProcedure

; =====================================================================
; Load Input Audio/Video File
; =====================================================================
Procedure LoadTranscribeFile(filePath.s)
  If Not HasValidTranscribeModel()
    UpdateTranscribeModelState()
    ProcedureReturn
  EndIf
  If filePath = "" Or FileSize(filePath) < 0 : ProcedureReturn : EndIf
  gTRInputPath = filePath
  SetGadgetText(#STR_TR_INPUT, filePath)
  SetGadgetColor(#TXT_STATUS_TR, #PB_Gadget_FrontColor, gColTextMuted)
  SetFluentState(#PROG_TR, 0)
  SetFluentInfoText(#TXT_TR_INFO, "Analyzing...")
  SetGadgetText(#TXT_STATUS_TR, "Analyzing media file...")
  
  ProbeTranscribeInfo(filePath)
  Protected info.s = FormatFileSize(gTRFileSize) + "  |  " + UCase(GetExtensionPart(filePath))
  If gTRDuration > 0.0
    info + "  |  " + Str(Int(gTRDuration / 60)) + "m " + Str(Int(gTRDuration) % 60) + "s"
  EndIf
  SetFluentInfoText(#TXT_TR_INFO, info)
  SetFluentButtonDisabled(#BTN_TR_START, #False)
  SetGadgetText(#TXT_STATUS_TR, "Ready. Choose language/device and click Transcribe.")
EndProcedure

Procedure BrowseTranscribeInput()
  Protected filter.s = "Audio & Video|*.mp3;*.wav;*.m4a;*.ogg;*.flac;*.aac;*.wma;*.opus;*.mp4;*.mkv;*.avi;*.mov;*.webm|Audio Files|*.mp3;*.wav;*.m4a;*.ogg;*.flac;*.aac;*.wma;*.opus|Video Files|*.mp4;*.mkv;*.avi;*.mov;*.webm|All Files (*.*)|*.*"
  Protected path.s = OpenFileRequester("Select Audio or Video File", GetTabLastDir("transcribe"), filter, 0)
  If path <> ""
    SaveTabLastDir("transcribe", path)
    LoadTranscribeFile(path)
  EndIf
EndProcedure

Procedure BrowseTranscribeModel()
  Protected startDir.s = gAppDir + "transcribe\"
  If gTRModelPath <> "" : startDir = GetPathPart(gTRModelPath) : EndIf
  Protected filter.s = "ASR Models (*.gguf, *.onnx, tokens.txt)|*.gguf;*.onnx;tokens.txt|GGUF Models (*.gguf)|*.gguf|Sherpa-ONNX Models (*.onnx, tokens.txt)|*.onnx;tokens.txt|All Files (*.*)|*.*"
  Protected path.s = OpenFileRequester("Select GGUF or Shenava ONNX Model", startDir, filter, 0)
  If path <> ""
    gTRModelPath = path
    WriteLog("Transcribe model selected: " + path)
    UpdateTranscribeModelState()
  EndIf
EndProcedure

Procedure InitTranscribeDefaults()
  gTRModelPath = FindDefaultTranscribeModel()
  OnTranscribeLangChange()
  UpdateTranscribeModelState()
EndProcedure

; =====================================================================
; Helper: Find Quietest Silence Split Point in [24s..30s] Window
; =====================================================================
Procedure.l FindSilenceSplitSample(*pcm, startSample.l, totalSamples.l)
  Protected maxWin.l = 30 * 16000 ; 30s (Whisper native encoder window)
  Protected minWin.l = 24 * 16000 ; 24s minimum chunk length
  If totalSamples - startSample <= maxWin
    ProcedureReturn totalSamples
  EndIf
  
  Protected searchStart.l = startSample + minWin
  Protected searchEnd.l   = startSample + maxWin - 1600 ; leave 100ms window
  Protected bestPos.l     = startSample + maxWin
  Protected bestEnergy.d  = 1e30
  Protected pos.l, k.l
  Protected energy.d, sampleVal.f
  
  ; Slide 100ms window (1600 samples) in 50ms (800-sample) steps
  pos = searchStart
  While pos <= searchEnd
    energy = 0.0
    k = 0
    While k < 1600
      sampleVal = PeekF(*pcm + (pos + k) * 4)
      If sampleVal < 0.0 : sampleVal = -sampleVal : EndIf
      energy + sampleVal
      k + 4
    Wend
    If energy < bestEnergy
      bestEnergy = energy
      bestPos = pos + 800 ; center of the quietest 100ms window
    EndIf
    pos + 800
  Wend
  
  ProcedureReturn bestPos
EndProcedure

; =====================================================================
; Worker Branch: sherpa-onnx (Shenava-Koochik RNNT / NeMo CTC)
; =====================================================================
Procedure RunSherpaWorker()
  Protected enc.String, dec.String, joi.String, ctc.String, tok.String
  If Not ResolveSherpaModelFiles(gTRWorkerModelPath, @enc, @dec, @joi, @ctc, @tok)
    gTRWorkerStatus = -1
    gTRWorkerError = "Invalid Shenava ONNX model folder (missing .onnx or tokens.txt)."
    ProcedureReturn
  EndIf
  
  Protected modelKey.s = enc\s + "|" + dec\s + "|" + joi\s + "|" + ctc\s + "|" + tok\s
  Protected nCpu = CountCPUs(#PB_System_CPUs)
  If nCpu > 6 : nCpu = 6 : EndIf
  If nCpu < 1 : nCpu = 1 : EndIf
  
  ; 1. Load recognizer if not cached or model changed
  If gSherpaRecognizer = 0 Or gSherpaLoadedModelDir <> modelKey
    gTRWorkerStage = 1
    If gSherpaRecognizer And fn_SherpaDestroyOfflineRecognizer
      fn_SherpaDestroyOfflineRecognizer(gSherpaRecognizer)
      gSherpaRecognizer = 0
      gSherpaLoadedModelDir = ""
    EndIf
    
    Protected cfg.SherpaOnnxOfflineRecognizerConfig
    Protected *encUtf8 = 0, *decUtf8 = 0, *joiUtf8 = 0, *ctcUtf8 = 0
    Protected *tokUtf8 = AllocUTF8(tok\s)
    Protected *provUtf8 = AllocUTF8("cpu")
    Protected *decMethodUtf8 = AllocUTF8("greedy_search")
    Protected *modelTypeUtf8 = 0
    
    cfg\feat_config\sample_rate = 16000
    cfg\feat_config\feature_dim = 80
    cfg\model_config\tokens = *tokUtf8
    cfg\model_config\num_threads = nCpu
    cfg\model_config\debug = 0
    cfg\model_config\provider = *provUtf8
    cfg\decoding_method = *decMethodUtf8
    
    If enc\s <> ""
      *encUtf8 = AllocUTF8(enc\s)
      *decUtf8 = AllocUTF8(dec\s)
      *joiUtf8 = AllocUTF8(joi\s)
      *modelTypeUtf8 = AllocUTF8("nemo_transducer")
      cfg\model_config\transducer\encoder = *encUtf8
      cfg\model_config\transducer\decoder = *decUtf8
      cfg\model_config\transducer\joiner  = *joiUtf8
      cfg\model_config\model_type = *modelTypeUtf8
    Else
      *ctcUtf8 = AllocUTF8(ctc\s)
      cfg\model_config\nemo_ctc\model = *ctcUtf8
    EndIf
    
    gSherpaRecognizer = fn_SherpaCreateOfflineRecognizer(@cfg)
    
    If *encUtf8 : FreeMemory(*encUtf8) : EndIf
    If *decUtf8 : FreeMemory(*decUtf8) : EndIf
    If *joiUtf8 : FreeMemory(*joiUtf8) : EndIf
    If *ctcUtf8 : FreeMemory(*ctcUtf8) : EndIf
    If *tokUtf8 : FreeMemory(*tokUtf8) : EndIf
    If *provUtf8 : FreeMemory(*provUtf8) : EndIf
    If *decMethodUtf8 : FreeMemory(*decMethodUtf8) : EndIf
    If *modelTypeUtf8 : FreeMemory(*modelTypeUtf8) : EndIf
    
    If gSherpaRecognizer = 0
      gTRWorkerStatus = -1
      gTRWorkerError = "Failed to initialize sherpa-onnx recognizer (check model files)."
      ProcedureReturn
    EndIf
    
    gSherpaLoadedModelDir = modelKey
    gSherpaLoadedThreads = nCpu
    gTRModelBackendName = "SHERPA-ONNX CPU"
  Else
    gTRModelBackendName = "SHERPA-ONNX CPU"
  EndIf
  
  If gTRCancelled
    gTRWorkerStatus = #TRANSCRIBE_ERR_ABORTED
    ProcedureReturn
  EndIf
  
  ; 2. Decode audio in silence-split chunks (<= 30s) for live streaming, SRT segments & low RAM
  gTRWorkerStage = 2
  Protected chunkStart.l = 0
  Protected chunkEnd.l = 0
  Protected chunkSamples.l = 0
  Protected chunkOffsetMs.q = 0
  Protected chunkText.s = ""
  Protected *stream = 0
  Protected *res.SherpaOnnxOfflineRecognizerResult = 0
  
  While chunkStart < gTRWorkerNSamples And Not gTRCancelled
    chunkEnd = FindSilenceSplitSample(*gTRWorkerPcm, chunkStart, gTRWorkerNSamples)
    chunkSamples = chunkEnd - chunkStart
    If chunkSamples <= 0 : Break : EndIf
    chunkOffsetMs = (chunkStart * 1000) / 16000
    
    *stream = fn_SherpaCreateOfflineStream(gSherpaRecognizer)
    If *stream = 0
      gTRWorkerStatus = -1
      gTRWorkerError = "Failed to create sherpa-onnx offline stream."
      Break
    EndIf
    
    fn_SherpaAcceptWaveformOffline(*stream, 16000, *gTRWorkerPcm + (chunkStart * 4), chunkSamples)
    fn_SherpaDecodeOfflineStream(gSherpaRecognizer, *stream)
    *res = fn_SherpaGetOfflineStreamResult(*stream)
    
    chunkText = ""
    If *res
      If *res\text
        chunkText = Trim(PeekS(*res\text, -1, #PB_UTF8))
      EndIf
      If fn_SherpaDestroyOfflineRecognizerResult
        fn_SherpaDestroyOfflineRecognizerResult(*res)
      EndIf
    EndIf
    
    If fn_SherpaDestroyOfflineStream
      fn_SherpaDestroyOfflineStream(*stream)
    EndIf
    
    If gTRMutex : LockMutex(gTRMutex) : EndIf
    If gTRDetectedLang = "" : gTRDetectedLang = "fa" : EndIf
    If chunkText <> ""
      If gTRResultText <> "" : gTRResultText + " " : EndIf
      gTRResultText + chunkText
      AddElement(gTRSegments())
      gTRSegments()\t0_ms = chunkOffsetMs
      gTRSegments()\t1_ms = (chunkEnd * 1000) / 16000
      gTRSegments()\text = chunkText
    EndIf
    gTRProcessedSamples = chunkEnd
    gTRLiveRevision + 1
    If gTRMutex : UnlockMutex(gTRMutex) : EndIf
    
    chunkStart = chunkEnd
  Wend
  
  If gTRCancelled
    gTRWorkerStatus = #TRANSCRIBE_ERR_ABORTED
  EndIf
EndProcedure

; =====================================================================
; Background Worker Thread for Model Load + Live Chunked Transcription
; =====================================================================
Procedure TranscribeWorkerThread(*dummy)
  Protected status.l = #TRANSCRIBE_OK
  Protected *session = 0
  Protected *pathUtf8 = 0
  Protected *langUtf8 = 0
  Protected *promptUtf8 = 0
  Protected *strPtr = 0
  Protected i, nSeg
  
  gTRWorkerStatus = #TRANSCRIBE_OK
  gTRWorkerError = ""
  If gTRMutex : LockMutex(gTRMutex) : EndIf
  gTRResultText = ""
  gTRDetectedLang = ""
  gTRProcessedSamples = 0
  gTRLiveRevision = 0
  ClearList(gTRSegments())
  If gTRMutex : UnlockMutex(gTRMutex) : EndIf
  
  ; Dispatch to sherpa-onnx if a Shenava / ONNX model is selected
  If IsSherpaModelPath(gTRWorkerModelPath)
    RunSherpaWorker()
    gTRWorkerRunning = #False
    ProcedureReturn
  EndIf
  
  ; 1. Load model if not already loaded or if model/backend changed
  If gTRModel = 0 Or gTRLoadedModelPath <> gTRWorkerModelPath Or gTRLoadedBackend <> gTRWorkerBackend
    gTRWorkerStage = 1
    If gTRModel
      fn_transcribe_model_free(gTRModel)
      gTRModel = 0
      gTRLoadedModelPath = ""
      gTRLoadedBackend = -1
    EndIf
    
    Protected loadParams.transcribe_model_load_params
    fn_transcribe_model_load_params_init(@loadParams)
    loadParams\backend = gTRWorkerBackend
    
    *pathUtf8 = AllocUTF8(gTRWorkerModelPath)
    status = fn_transcribe_model_load_file(*pathUtf8, @loadParams, @gTRModel)
    If *pathUtf8 : FreeMemory(*pathUtf8) : *pathUtf8 = 0 : EndIf
    
    If status <> #TRANSCRIBE_OK Or gTRModel = 0
      gTRWorkerStatus = status
      *strPtr = fn_transcribe_status_string(status)
      If *strPtr : gTRWorkerError = "Model load failed: " + PeekS(*strPtr, -1, #PB_UTF8) : Else : gTRWorkerError = "Model load failed (code " + Str(status) + ")" : EndIf
      gTRWorkerRunning = #False
      ProcedureReturn
    EndIf
    
    gTRLoadedModelPath = gTRWorkerModelPath
    gTRLoadedBackend = gTRWorkerBackend
    gTRModelBackendName = ""
    If fn_transcribe_model_backend
      *strPtr = fn_transcribe_model_backend(gTRModel)
      If *strPtr : gTRModelBackendName = PeekS(*strPtr, -1, #PB_UTF8) : EndIf
    EndIf
  EndIf
  
  If gTRCancelled
    gTRWorkerStatus = #TRANSCRIBE_ERR_ABORTED
    gTRWorkerRunning = #False
    ProcedureReturn
  EndIf
  
  ; 2. Initialize session (reused across all chunks — zero extra RAM!)
  gTRWorkerStage = 2
  Protected sessParams.transcribe_session_params
  fn_transcribe_session_params_init(@sessParams)
  Protected nCpu = CountCPUs(#PB_System_CPUs)
  If nCpu > 8 : nCpu = 8 : EndIf
  If nCpu < 1 : nCpu = 1 : EndIf
  sessParams\n_threads = nCpu
  
  status = fn_transcribe_session_init(gTRModel, @sessParams, @*session)
  If status <> #TRANSCRIBE_OK Or *session = 0
    gTRWorkerStatus = status
    *strPtr = fn_transcribe_status_string(status)
    If *strPtr : gTRWorkerError = "Session init failed: " + PeekS(*strPtr, -1, #PB_UTF8) : Else : gTRWorkerError = "Session init failed (code " + Str(status) + ")" : EndIf
    gTRWorkerRunning = #False
    ProcedureReturn
  EndIf
  
  ; Register abort callback
  If fn_transcribe_set_abort_callback
    fn_transcribe_set_abort_callback(*session, @TranscribeAbortCallback(), 0)
  EndIf
  
  ; Prepare language C string once
  If gTRWorkerLang <> ""
    *langUtf8 = AllocUTF8(gTRWorkerLang)
  EndIf
  
  ; 3. Process audio in silence-split chunks (<= 30s runs in a single pass)
  Protected chunkStart.l = 0
  Protected chunkEnd.l = 0
  Protected chunkSamples.l = 0
  Protected chunkOffsetMs.q = 0
  Protected chunkText.s = ""
  Protected prevTailPrompt.s = ""
  Protected runParams.transcribe_run_params
  Protected seg.transcribe_segment
  Protected segTxt.s
  Protected addedAnySeg.i
  
  While chunkStart < gTRWorkerNSamples And Not gTRCancelled
    chunkEnd = FindSilenceSplitSample(*gTRWorkerPcm, chunkStart, gTRWorkerNSamples)
    chunkSamples = chunkEnd - chunkStart
    If chunkSamples <= 0 : Break : EndIf
    chunkOffsetMs = (chunkStart * 1000) / 16000
    
    fn_transcribe_run_params_init(@runParams)
    runParams\task = #TRANSCRIBE_TASK_TRANSCRIBE
    runParams\timestamps = #TRANSCRIBE_TIMESTAMPS_SEGMENT
    runParams\language = *langUtf8
    
    If prevTailPrompt <> ""
      *promptUtf8 = AllocUTF8(prevTailPrompt)
      runParams\prompt = *promptUtf8
    Else
      *promptUtf8 = 0
      runParams\prompt = 0
    EndIf
    
    status = fn_transcribe_run(*session, *gTRWorkerPcm + (chunkStart * 4), chunkSamples, @runParams)
    If *promptUtf8 : FreeMemory(*promptUtf8) : *promptUtf8 = 0 : EndIf
    
    gTRWorkerStatus = status
    
    If status = #TRANSCRIBE_OK Or status = #TRANSCRIBE_ERR_OUTPUT_TRUNCATED Or status = #TRANSCRIBE_ERR_OUTPUT_REPETITION Or status = #TRANSCRIBE_ERR_ABORTED
      chunkText = ""
      *strPtr = fn_transcribe_full_text(*session)
      If *strPtr : chunkText = Trim(PeekS(*strPtr, -1, #PB_UTF8)) : EndIf
      
      If gTRMutex : LockMutex(gTRMutex) : EndIf
      
      If gTRDetectedLang = "" And fn_transcribe_detected_language
        *strPtr = fn_transcribe_detected_language(*session)
        If *strPtr : gTRDetectedLang = PeekS(*strPtr, -1, #PB_UTF8) : EndIf
      EndIf
      
      If chunkText <> ""
        If gTRResultText <> "" : gTRResultText + " " : EndIf
        gTRResultText + chunkText
      EndIf
      
      addedAnySeg = #False
      nSeg = fn_transcribe_n_segments(*session)
      If nSeg > 0
        For i = 0 To nSeg - 1
          fn_transcribe_segment_init(@seg)
          If fn_transcribe_get_segment(*session, i, @seg) = #TRANSCRIBE_OK
            segTxt = ""
            If seg\text : segTxt = Trim(PeekS(seg\text, -1, #PB_UTF8)) : EndIf
            If segTxt <> ""
              AddElement(gTRSegments())
              gTRSegments()\t0_ms = seg\t0_ms + chunkOffsetMs
              gTRSegments()\t1_ms = seg\t1_ms + chunkOffsetMs
              gTRSegments()\text = segTxt
              addedAnySeg = #True
            EndIf
          EndIf
        Next
      EndIf
      
      If Not addedAnySeg And chunkText <> ""
        AddElement(gTRSegments())
        gTRSegments()\t0_ms = chunkOffsetMs
        gTRSegments()\t1_ms = (chunkEnd * 1000) / 16000
        gTRSegments()\text = chunkText
      EndIf
      
      gTRProcessedSamples = chunkEnd
      gTRLiveRevision + 1
      If gTRMutex : UnlockMutex(gTRMutex) : EndIf
      
      ; Keep last ~140 chars as context prompt for next chunk
      If chunkText <> ""
        If Len(chunkText) > 140
          Protected cutPos = FindString(chunkText, " ", Len(chunkText) - 140)
          If cutPos > 0
            prevTailPrompt = Trim(Mid(chunkText, cutPos + 1))
          Else
            prevTailPrompt = Right(chunkText, 140)
          EndIf
        Else
          prevTailPrompt = chunkText
        EndIf
      EndIf
      
      If status = #TRANSCRIBE_ERR_ABORTED Or gTRCancelled : Break : EndIf
    Else
      *strPtr = fn_transcribe_status_string(status)
      If *strPtr : gTRWorkerError = "Transcription failed: " + PeekS(*strPtr, -1, #PB_UTF8) : Else : gTRWorkerError = "Transcription failed (code " + Str(status) + ")" : EndIf
      Break
    EndIf
    
    chunkStart = chunkEnd
  Wend
  
  If *langUtf8 : FreeMemory(*langUtf8) : *langUtf8 = 0 : EndIf
  fn_transcribe_session_free(*session)
  gTRWorkerRunning = #False
EndProcedure

; =====================================================================
; Main Entry: Start Transcription
; =====================================================================
Procedure DoTranscribeAudio()
  If gTRInputPath = "" Or FileSize(gTRInputPath) < 0
    MessageRequester(#APP_TITLE, "Please select an audio or video file first.")
    ProcedureReturn
  EndIf
  
  If Not HasValidTranscribeModel()
    MessageRequester(#APP_TITLE, "Please select a valid .gguf or Shenava .onnx model file.")
    ProcedureReturn
  EndIf
  
  If IsSherpaModelPath(gTRModelPath)
    If Not EnsureSherpaLibrary()
      MessageRequester(#APP_TITLE, "Could not load sherpa-onnx-c-api.dll." + #CRLF$ + "Make sure the sherpa-onnx DLLs are placed inside:" + #CRLF$ + gAppDir + "transcribe\sherpa-onnx\")
      ProcedureReturn
    EndIf
  Else
    If Not EnsureTranscribeLibrary()
      MessageRequester(#APP_TITLE, "Could not load transcribe.dll." + #CRLF$ + "Make sure the transcribe runtime folder is placed inside:" + #CRLF$ + gAppDir + "transcribe\")
      ProcedureReturn
    EndIf
  EndIf
  
  ; UI prep & reset previous run state BEFORE starting worker thread
  If gTRMutex = 0 : gTRMutex = CreateMutex() : EndIf
  gTRCancelled = #False
  gTRCopyNoticeUntil = 0
  LockMutex(gTRMutex)
  gTRResultText = ""
  gTRDetectedLang = ""
  gTRLiveRevision = 0
  gTRProcessedSamples = 0
  ClearList(gTRSegments())
  UnlockMutex(gTRMutex)
  
  SetGadgetText(#EDIT_TR_OUTPUT, "")
  gTRLastUseRtl = ShouldUseRtlForTranscript("")
  ApplyTranscribeEditorStyle(gTRLastUseRtl)
  If IsGadget(#TXT_TR_STATS) : SetGadgetText(#TXT_TR_STATS, "") : EndIf
  SetGadgetColor(#TXT_STATUS_TR, #PB_Gadget_FrontColor, gColTextMuted)
  SetFluentState(#PROG_TR, 2)
  SetFluentButtonDisabled(#BTN_TR_START, #True)
  SetFluentButtonDisabled(#BTN_BROWSE_TR, #True)
  SetFluentButtonDisabled(#BTN_BROWSE_TR_MODEL, #True)
  SetFluentButtonDisabled(#BTN_TR_COPY, #True)
  SetFluentButtonDisabled(#BTN_TR_SAVE_AS, #True)
  HideGadget(#BTN_OPEN_FOLDER_TR, #True)
  HideGadget(#BTN_CANCEL_TR, #False)
  InitTranscribeSysUsage()
  
  ; Step 1: Decode input audio/video to 16kHz mono float32 PCM via FFmpeg
  SetGadgetText(#TXT_STATUS_TR, "Preparing audio (16kHz mono PCM) with FFmpeg...")
  Protected tempPcm.s = gTempDir + "alzara_tr_" + Str(ElapsedMilliseconds()) + ".pcm"
  Protected ffArgs.s = "-y -loglevel error -i " + Chr(34) + gTRInputPath + Chr(34) + " -vn -ac 1 -ar 16000 -f f32le -acodec pcm_f32le " + Chr(34) + tempPcm + Chr(34)
  WriteLog("Transcribe FFmpeg decode: " + ffArgs)
  
  Protected proc = RunProgram(gFFmpegPath, ffArgs, "", #PB_Program_Open | #PB_Program_Read | #PB_Program_Error | #PB_Program_Hide)
  Protected ev, evG, evT
  If proc
    While ProgramRunning(proc)
      ev = WindowEvent()
      While ev
        If ev = #PB_Event_Gadget
          evG = EventGadget() : evT = EventType()
          HandleFluentButtonHover(evG, evT)
          If evG = #BTN_CANCEL_TR And evT = #PB_EventType_LeftClick
            gTRCancelled = #True
            KillProgram(proc)
          ElseIf evG = #CANVAS_HEADER
            HandleHeaderEvent(evT)
          EndIf
        ElseIf ev = #PB_Event_CloseWindow
          gTRCancelled = #True
          KillProgram(proc)
        EndIf
        ev = WindowEvent()
      Wend
      UpdateTranscribeSysUsage()
      Delay(15)
    Wend
    CloseProgram(proc)
  Else
    HideTranscribeSysUsage()
    SetGadgetColor(#TXT_STATUS_TR, #PB_Gadget_FrontColor, gColDanger)
    SetGadgetText(#TXT_STATUS_TR, "Failed to launch ffmpeg.exe.")
    SetFluentButtonDisabled(#BTN_TR_START, #False)
    SetFluentButtonDisabled(#BTN_BROWSE_TR, #False)
    SetFluentButtonDisabled(#BTN_BROWSE_TR_MODEL, #False)
    HideGadget(#BTN_CANCEL_TR, #True)
    ProcedureReturn
  EndIf
  
  If gTRCancelled
    HideTranscribeSysUsage()
    If FileSize(tempPcm) >= 0 : DeleteFile(tempPcm) : EndIf
    SetGadgetColor(#TXT_STATUS_TR, #PB_Gadget_FrontColor, gColDanger)
    SetGadgetText(#TXT_STATUS_TR, "Cancelled by user.")
    SetFluentState(#PROG_TR, 0)
    SetFluentButtonDisabled(#BTN_TR_START, #False)
    SetFluentButtonDisabled(#BTN_BROWSE_TR, #False)
    SetFluentButtonDisabled(#BTN_BROWSE_TR_MODEL, #False)
    HideGadget(#BTN_CANCEL_TR, #True)
    ProcedureReturn
  EndIf
  
  Protected pcmBytes.q = FileSize(tempPcm)
  If pcmBytes < 4
    HideTranscribeSysUsage()
    If FileSize(tempPcm) >= 0 : DeleteFile(tempPcm) : EndIf
    SetGadgetColor(#TXT_STATUS_TR, #PB_Gadget_FrontColor, gColDanger)
    SetGadgetText(#TXT_STATUS_TR, "Failed to extract audio stream from file.")
    SetFluentState(#PROG_TR, 0)
    SetFluentButtonDisabled(#BTN_TR_START, #False)
    SetFluentButtonDisabled(#BTN_BROWSE_TR, #False)
    SetFluentButtonDisabled(#BTN_BROWSE_TR_MODEL, #False)
    HideGadget(#BTN_CANCEL_TR, #True)
    ProcedureReturn
  EndIf
  
  ; Load PCM into memory
  *gTRWorkerPcm = AllocateMemory(pcmBytes)
  If *gTRWorkerPcm = 0
    HideTranscribeSysUsage()
    DeleteFile(tempPcm)
    SetGadgetColor(#TXT_STATUS_TR, #PB_Gadget_FrontColor, gColDanger)
    SetGadgetText(#TXT_STATUS_TR, "Out of memory loading audio buffer.")
    SetFluentButtonDisabled(#BTN_TR_START, #False)
    SetFluentButtonDisabled(#BTN_BROWSE_TR, #False)
    SetFluentButtonDisabled(#BTN_BROWSE_TR_MODEL, #False)
    HideGadget(#BTN_CANCEL_TR, #True)
    ProcedureReturn
  EndIf
  
  Protected fid = ReadFile(#PB_Any, tempPcm)
  If fid
    ReadData(fid, *gTRWorkerPcm, pcmBytes)
    CloseFile(fid)
  EndIf
  DeleteFile(tempPcm)
  
  gTRWorkerNSamples = pcmBytes / 4
  gTRWorkerModelPath = gTRModelPath
  
  Select GetGadgetState(#COMBO_TR_DEVICE)
    Case 0 : gTRWorkerBackend = #TRANSCRIBE_BACKEND_AUTO
    Case 1 : gTRWorkerBackend = #TRANSCRIBE_BACKEND_VULKAN
    Case 2 : gTRWorkerBackend = #TRANSCRIBE_BACKEND_CPU
    Default : gTRWorkerBackend = #TRANSCRIBE_BACKEND_AUTO
  EndSelect
  
  Select GetGadgetState(#COMBO_TR_LANG)
    Case 0 : gTRWorkerLang = "fa"
    Case 1 : gTRWorkerLang = ""
    Case 2 : gTRWorkerLang = "en"
    Default : gTRWorkerLang = "fa"
  EndSelect
  
  SetFluentState(#PROG_TR, 12)
  
  ; Step 2: Launch transcription worker thread
  If gTRMutex = 0 : gTRMutex = CreateMutex() : EndIf
  gTRWorkerStage = 1
  gTRWorkerRunning = #True
  Protected startTick = ElapsedMilliseconds()
  Protected thread = CreateThread(@TranscribeWorkerThread(), 0)
  
  If thread = 0
    HideTranscribeSysUsage()
    gTRWorkerRunning = #False
    FreeMemory(*gTRWorkerPcm) : *gTRWorkerPcm = 0
    SetGadgetColor(#TXT_STATUS_TR, #PB_Gadget_FrontColor, gColDanger)
    SetGadgetText(#TXT_STATUS_TR, "Failed to start transcription worker thread.")
    SetFluentButtonDisabled(#BTN_TR_START, #False)
    SetFluentButtonDisabled(#BTN_BROWSE_TR, #False)
    SetFluentButtonDisabled(#BTN_BROWSE_TR_MODEL, #False)
    HideGadget(#BTN_CANCEL_TR, #True)
    ProcedureReturn
  EndIf
  
  Protected lastUiTick = 0, lastShownRev = 0, curRev = 0
  Protected curProcSamples.q = 0, realPct = 0
  Protected elapsedSec.d, estProg.i, stageText.s
  While gTRWorkerRunning
    ev = WindowEvent()
    While ev
      If ev = #PB_Event_Gadget
        evG = EventGadget() : evT = EventType()
        HandleFluentButtonHover(evG, evT)
        HandleFluentCheckEvent(evG, evT)
        If evG = #BTN_CANCEL_TR And evT = #PB_EventType_LeftClick
          gTRCancelled = #True
          SetGadgetText(#TXT_STATUS_TR, "Cancelling transcription...")
        ElseIf evG = #BTN_TR_COPY And evT = #PB_EventType_LeftClick
          CopyTranscribeText()
        ElseIf evG = #CHK_TR_SEGMENTED And evT = #PB_EventType_LeftClick
          RefreshTranscribeOutputDisplay(#True)
        ElseIf evG = #CANVAS_HEADER
          HandleHeaderEvent(evT)
        EndIf
      ElseIf ev = #PB_Event_CloseWindow
        gTRCancelled = #True
      EndIf
      ev = WindowEvent()
    Wend
    
    ; Check if a new chunk finished and stream it live into Transcript Output
    If gTRMutex : LockMutex(gTRMutex) : EndIf
    curRev = gTRLiveRevision
    curProcSamples = gTRProcessedSamples
    If gTRMutex : UnlockMutex(gTRMutex) : EndIf
    
    If curRev <> lastShownRev
      lastShownRev = curRev
      gTRLastUseRtl = ShouldUseRtlForTranscript(gTRResultText)
      RefreshTranscribeOutputDisplay(#True)
      If GetGadgetText(#EDIT_TR_OUTPUT) <> ""
        SetFluentButtonDisabled(#BTN_TR_COPY, #False)
      EndIf
    EndIf
    
    If ElapsedMilliseconds() - lastUiTick >= 150 And Not gTRCancelled
      lastUiTick = ElapsedMilliseconds()
      elapsedSec = (lastUiTick - startTick) / 1000.0
      If gTRWorkerStage = 1
        stageText = "Loading ASR model... (" + StrD(elapsedSec, 1) + "s)"
        estProg = 12 + Int(elapsedSec * 3)
        If estProg > 24 : estProg = 24 : EndIf
      Else
        If curProcSamples > 0 And gTRWorkerNSamples > 0
          realPct = Int((curProcSamples * 100.0) / gTRWorkerNSamples)
          If realPct > 99 : realPct = 99 : EndIf
          estProg = 15 + Int((curProcSamples * 83.0) / gTRWorkerNSamples)
          If estProg > 98 : estProg = 98 : EndIf
          If gTRModelBackendName <> ""
            stageText = "Transcribing [" + UCase(gTRModelBackendName) + "]... " + Str(realPct) + "% (" + StrD(elapsedSec, 1) + "s)"
          Else
            stageText = "Transcribing audio... " + Str(realPct) + "% (" + StrD(elapsedSec, 1) + "s)"
          EndIf
        Else
          If gTRModelBackendName <> ""
            stageText = "Transcribing [" + UCase(gTRModelBackendName) + "]... (" + StrD(elapsedSec, 1) + "s)"
          Else
            stageText = "Transcribing audio... (" + StrD(elapsedSec, 1) + "s)"
          EndIf
          Protected estTotal.d = gTRDuration * 0.25
          If estTotal < 4.0 : estTotal = 4.0 : EndIf
          estProg = 20 + Int((elapsedSec / estTotal) * 65.0)
          If estProg > 90 : estProg = 90 : EndIf
        EndIf
      EndIf
      SetFluentState(#PROG_TR, estProg)
      If lastUiTick > gTRCopyNoticeUntil
        SetGadgetColor(#TXT_STATUS_TR, #PB_Gadget_FrontColor, gColTextMuted)
        SetGadgetText(#TXT_STATUS_TR, stageText)
      EndIf
    EndIf
    UpdateTranscribeSysUsage()
    Delay(20)
  Wend
  
  WaitThread(thread)
  HideTranscribeSysUsage()
  If *gTRWorkerPcm : FreeMemory(*gTRWorkerPcm) : *gTRWorkerPcm = 0 : EndIf
  gTRTotalTimeSec = (ElapsedMilliseconds() - startTick) / 1000.0
  
  gTRLastUseRtl = ShouldUseRtlForTranscript(gTRResultText)
  
  ; Step 3: Present results
  If gTRCancelled Or gTRWorkerStatus = #TRANSCRIBE_ERR_ABORTED
    If gTRResultText <> "" Or ListSize(gTRSegments()) > 0
      RefreshTranscribeOutputDisplay()
      SetFluentButtonDisabled(#BTN_TR_COPY, #False)
      SetFluentButtonDisabled(#BTN_TR_SAVE_AS, #False)
    EndIf
    SetGadgetColor(#TXT_STATUS_TR, #PB_Gadget_FrontColor, gColDanger)
    SetGadgetText(#TXT_STATUS_TR, "Cancelled by user.")
    SetFluentState(#PROG_TR, 0)
  ElseIf gTRWorkerStatus <> #TRANSCRIBE_OK And gTRWorkerStatus <> #TRANSCRIBE_ERR_OUTPUT_TRUNCATED And gTRWorkerStatus <> #TRANSCRIBE_ERR_OUTPUT_REPETITION
    SetGadgetColor(#TXT_STATUS_TR, #PB_Gadget_FrontColor, gColDanger)
    SetGadgetText(#TXT_STATUS_TR, gTRWorkerError)
    SetFluentState(#PROG_TR, 0)
    WriteLog("Transcribe error: " + gTRWorkerError)
  Else
    RefreshTranscribeOutputDisplay()
    SetFluentState(#PROG_TR, 100)
    SetGadgetColor(#TXT_STATUS_TR, #PB_Gadget_FrontColor, gColSuccess)
    
    Protected doneMsg.s = "By the Great Alzara!  Done in " + StrD(gTRTotalTimeSec, 1) + "s"
    If gTRModelBackendName <> "" : doneMsg + "  [" + UCase(gTRModelBackendName) + "]" : EndIf
    If ListSize(gTRSegments()) > 0 : doneMsg + "  |  " + Str(ListSize(gTRSegments())) + " segments" : EndIf
    If gTRDetectedLang <> "" : doneMsg + "  |  Lang: " + gTRDetectedLang : EndIf
    SetGadgetText(#TXT_STATUS_TR, doneMsg)
    WriteLog("Transcribe complete: " + doneMsg)
    
    SetFluentButtonDisabled(#BTN_TR_COPY, #False)
    SetFluentButtonDisabled(#BTN_TR_SAVE_AS, #False)
    FlashAppTaskbar(3)
  EndIf
  
  SetFluentButtonDisabled(#BTN_TR_START, #False)
  SetFluentButtonDisabled(#BTN_BROWSE_TR, #False)
  SetFluentButtonDisabled(#BTN_BROWSE_TR_MODEL, #False)
  HideGadget(#BTN_CANCEL_TR, #True)
EndProcedure

; =====================================================================
; Copy & Save As (TXT / DOCX / SRT) Actions
; =====================================================================
Procedure.s EscapeXMLText(s.s)
  s = ReplaceString(s, "&", "&amp;")
  s = ReplaceString(s, "<", "&lt;")
  s = ReplaceString(s, ">", "&gt;")
  s = ReplaceString(s, Chr(34), "&quot;")
  s = ReplaceString(s, "'", "&apos;")
  ProcedureReturn s
EndProcedure

Procedure AddPackUTF8String(pack, entryName.s, content.s)
  Protected bytes = StringByteLength(content, #PB_UTF8)
  Protected *buf = AllocateMemory(bytes + 1)
  If *buf
    PokeS(*buf, content, -1, #PB_UTF8)
    AddPackMemory(pack, *buf, bytes, entryName)
    FreeMemory(*buf)
  EndIf
EndProcedure

Procedure.i WriteTranscribeDOCX(savePath.s, txt.s, isRtl.i)
  Protected pack = CreatePack(#PB_Any, savePath, #PB_PackerPlugin_Zip)
  If pack = 0 : ProcedureReturn #False : EndIf
  
  Protected q.s = Chr(34)
  Protected contentTypes.s = "<?xml version=" + q + "1.0" + q + " encoding=" + q + "UTF-8" + q + " standalone=" + q + "yes" + q + "?>" +
    "<Types xmlns=" + q + "http://schemas.openxmlformats.org/package/2006/content-types" + q + ">" +
    "<Default Extension=" + q + "rels" + q + " ContentType=" + q + "application/vnd.openxmlformats-package.relationships+xml" + q + "/>" +
    "<Default Extension=" + q + "xml" + q + " ContentType=" + q + "application/xml" + q + "/>" +
    "<Override PartName=" + q + "/word/document.xml" + q + " ContentType=" + q + "application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml" + q + "/>" +
    "<Override PartName=" + q + "/word/styles.xml" + q + " ContentType=" + q + "application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml" + q + "/>" +
    "</Types>"
  
  Protected rels.s = "<?xml version=" + q + "1.0" + q + " encoding=" + q + "UTF-8" + q + " standalone=" + q + "yes" + q + "?>" +
    "<Relationships xmlns=" + q + "http://schemas.openxmlformats.org/package/2006/relationships" + q + ">" +
    "<Relationship Id=" + q + "rId1" + q + " Type=" + q + "http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" + q + " Target=" + q + "word/document.xml" + q + "/>" +
    "</Relationships>"
  
  Protected docRels.s = "<?xml version=" + q + "1.0" + q + " encoding=" + q + "UTF-8" + q + " standalone=" + q + "yes" + q + "?>" +
    "<Relationships xmlns=" + q + "http://schemas.openxmlformats.org/package/2006/relationships" + q + ">" +
    "<Relationship Id=" + q + "rId1" + q + " Type=" + q + "http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" + q + " Target=" + q + "styles.xml" + q + "/>" +
    "</Relationships>"
  
  Protected stylesXml.s
  If isRtl
    stylesXml = "<?xml version=" + q + "1.0" + q + " encoding=" + q + "UTF-8" + q + " standalone=" + q + "yes" + q + "?>" +
      "<w:styles xmlns:w=" + q + "http://schemas.openxmlformats.org/wordprocessingml/2006/main" + q + ">" +
      "<w:docDefaults>" +
      "<w:rPrDefault><w:rPr><w:rtl/><w:lang w:val=" + q + "en-US" + q + " w:bidi=" + q + "fa-IR" + q + "/></w:rPr></w:rPrDefault>" +
      "<w:pPrDefault><w:pPr><w:bidi/></w:pPr></w:pPrDefault>" +
      "</w:docDefaults>" +
      "<w:style w:type=" + q + "paragraph" + q + " w:default=" + q + "1" + q + " w:styleId=" + q + "Normal" + q + ">" +
      "<w:name w:val=" + q + "Normal" + q + "/>" +
      "<w:pPr><w:bidi/></w:pPr>" +
      "<w:rPr><w:rtl/><w:lang w:val=" + q + "en-US" + q + " w:bidi=" + q + "fa-IR" + q + "/></w:rPr>" +
      "</w:style></w:styles>"
  Else
    stylesXml = "<?xml version=" + q + "1.0" + q + " encoding=" + q + "UTF-8" + q + " standalone=" + q + "yes" + q + "?>" +
      "<w:styles xmlns:w=" + q + "http://schemas.openxmlformats.org/wordprocessingml/2006/main" + q + ">" +
      "<w:style w:type=" + q + "paragraph" + q + " w:default=" + q + "1" + q + " w:styleId=" + q + "Normal" + q + ">" +
      "<w:name w:val=" + q + "Normal" + q + "/>" +
      "</w:style></w:styles>"
  EndIf
  
  Protected normTxt.s = ReplaceString(txt, #CRLF$, #LF$)
  normTxt = ReplaceString(normTxt, #CR$, #LF$)
  Protected nLines = CountString(normTxt, #LF$) + 1
  Protected i, line.s, bodyXml.s = ""
  
  For i = 1 To nLines
    line = EscapeXMLText(StringField(normTxt, i, #LF$))
    If isRtl
      bodyXml + "<w:p><w:pPr><w:bidi/></w:pPr><w:r><w:rPr><w:rtl/><w:lang w:val=" + q + "en-US" + q + " w:bidi=" + q + "fa-IR" + q + "/></w:rPr><w:t xml:space=" + q + "preserve" + q + ">" + line + "</w:t></w:r></w:p>"
    Else
      bodyXml + "<w:p><w:r><w:t xml:space=" + q + "preserve" + q + ">" + line + "</w:t></w:r></w:p>"
    EndIf
  Next
  
  Protected sectPr.s = "<w:sectPr/>"
  If isRtl : sectPr = "<w:sectPr><w:bidi/></w:sectPr>" : EndIf
  
  Protected docXml.s = "<?xml version=" + q + "1.0" + q + " encoding=" + q + "UTF-8" + q + " standalone=" + q + "yes" + q + "?>" +
    "<w:document xmlns:w=" + q + "http://schemas.openxmlformats.org/wordprocessingml/2006/main" + q + ">" +
    "<w:body>" + bodyXml + sectPr + "</w:body></w:document>"
  
  AddPackUTF8String(pack, "[Content_Types].xml", contentTypes)
  AddPackUTF8String(pack, "_rels/.rels", rels)
  AddPackUTF8String(pack, "word/_rels/document.xml.rels", docRels)
  AddPackUTF8String(pack, "word/styles.xml", stylesXml)
  AddPackUTF8String(pack, "word/document.xml", docXml)
  ClosePack(pack)
  ProcedureReturn #True
EndProcedure

Procedure CopyTranscribeText()
  Protected txt.s = GetGadgetText(#EDIT_TR_OUTPUT)
  If txt = "" : ProcedureReturn : EndIf
  SetClipboardText(txt)
  gTRCopyNoticeUntil = ElapsedMilliseconds() + 1500
  SetGadgetColor(#TXT_STATUS_TR, #PB_Gadget_FrontColor, gColSuccess)
  SetGadgetText(#TXT_STATUS_TR, "Transcript copied to clipboard.")
EndProcedure

Procedure SaveTranscribeAs()
  Protected txt.s = GetGadgetText(#EDIT_TR_OUTPUT)
  If txt = "" And ListSize(gTRSegments()) = 0 : ProcedureReturn : EndIf
  
  Protected defBase.s = "transcript"
  If gTRInputPath <> ""
    defBase = GetPathPart(gTRInputPath) + GetFilePart(gTRInputPath, #PB_FileSystem_NoExtension)
  EndIf
  
  Protected filter.s = "Text File (*.txt)|*.txt|Word Document (*.docx)|*.docx|SubRip Subtitle (*.srt)|*.srt"
  Protected savePath.s = SaveFileRequester("Save Transcript As...", defBase, filter, 0)
  If savePath = "" : ProcedureReturn : EndIf
  
  Protected pat = SelectedFilePattern()
  Protected ext.s = LCase(GetExtensionPart(savePath))
  If ext <> "txt" And ext <> "docx" And ext <> "srt"
    Select pat
      Case 1 : ext = "docx" : savePath + ".docx"
      Case 2 : ext = "srt"  : savePath + ".srt"
      Default : ext = "txt" : savePath + ".txt"
    EndSelect
  EndIf
  
  Protected ok = #False
  If ext = "docx"
    Protected docxRtl = ShouldUseRtlForTranscript(txt)
    ok = WriteTranscribeDOCX(savePath, txt, docxRtl)
  ElseIf ext = "srt"
    Protected srt.s = ""
    Protected idx = 0
    If ListSize(gTRSegments()) > 0
      ForEach gTRSegments()
        If gTRSegments()\text <> ""
          idx + 1
          srt + Str(idx) + #CRLF$
          srt + FormatSRTTime(gTRSegments()\t0_ms) + " --> " + FormatSRTTime(gTRSegments()\t1_ms) + #CRLF$
          srt + gTRSegments()\text + #CRLF$ + #CRLF$
        EndIf
      Next
    EndIf
    If srt = "" And txt <> ""
      Protected endMs.q = Int(gTRDuration * 1000.0)
      If endMs <= 0 : endMs = 5000 : EndIf
      srt = "1" + #CRLF$ + "00:00:00,000 --> " + FormatSRTTime(endMs) + #CRLF$ + txt + #CRLF$ + #CRLF$
    EndIf
    Protected fidSrt = CreateFile(#PB_Any, savePath, #PB_UTF8)
    If fidSrt
      WriteStringFormat(fidSrt, #PB_UTF8)
      WriteString(fidSrt, srt, #PB_UTF8)
      CloseFile(fidSrt)
      ok = #True
    EndIf
  Else
    Protected fidTxt = CreateFile(#PB_Any, savePath, #PB_UTF8)
    If fidTxt
      WriteStringFormat(fidTxt, #PB_UTF8)
      WriteString(fidTxt, txt, #PB_UTF8)
      CloseFile(fidTxt)
      ok = #True
    EndIf
  EndIf
  
  If ok
    gTRLastSavePath = savePath
    HideGadget(#BTN_OPEN_FOLDER_TR, #False)
    SetGadgetColor(#TXT_STATUS_TR, #PB_Gadget_FrontColor, gColSuccess)
    SetGadgetText(#TXT_STATUS_TR, "Saved " + UCase(ext) + ": " + GetFilePart(savePath))
  Else
    MessageRequester(#APP_TITLE, "Could not write file: " + savePath)
  EndIf
EndProcedure
