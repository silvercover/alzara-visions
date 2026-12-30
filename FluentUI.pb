; ======================================================================
; Module : FluentUI.pb
; Purpose: Anti-aliased Fluent Light theme (VectorDrawing),
;          Header, Sidebar, Rounded Cards, Buttons, CheckBoxes, Sliders, Tables
; ======================================================================

; --- Theme Colors (RGB for 2DDrawing, RGBA helper for VectorDrawing) ---
Global gColCanvas       = RGB($F3, $F4, $F6)
Global gColSurface      = RGB($FF, $FF, $FF)
Global gColSidebar      = RGB($F8, $FA, $FC)
Global gColSurfaceSub   = RGB($F8, $FA, $FC)
Global gColSurfaceHover = RGB($F1, $F5, $F9)
Global gColSurfaceAct   = RGB($EF, $F6, $FF)
Global gColBorder       = RGB($E2, $E8, $F0)
Global gColBorderStrong = RGB($CB, $D5, $E1)
Global gColPrimary      = RGB($25, $63, $EB)
Global gColPrimaryHover = RGB($1D, $4E, $D8)
Global gColText         = RGB($0F, $17, $2A)
Global gColTextMuted    = RGB($47, $55, $69)
Global gColSuccess      = RGB($12, $88, $3E)
Global gColDanger       = RGB($DC, $26, $26)
Global gColDisabledBg   = RGB($E2, $E8, $F0)
Global gColDisabledFg   = RGB($94, $A3, $B8)

Procedure.q VCol(rgbCol, alpha = 255)
  ProcedureReturn RGBA(Red(rgbCol), Green(rgbCol), Blue(rgbCol), alpha)
EndProcedure

Procedure GetCanvasPixelSize(gadget, *outW.Integer, *outH.Integer)
  Protected rc.RECT
  If IsGadget(gadget) And GetClientRect_(GadgetID(gadget), @rc)
    *outW\i = rc\right - rc\left
    *outH\i = rc\bottom - rc\top
  EndIf
  If *outW\i <= 0 : *outW\i = DesktopScaledX(GadgetWidth(gadget)) : EndIf
  If *outH\i <= 0 : *outH\i = DesktopScaledY(GadgetHeight(gadget)) : EndIf
EndProcedure

Procedure AddRoundRectPath(x.d, y.d, w.d, h.d, r.d)
  If r <= 0
    AddPathBox(x, y, w, h)
    ProcedureReturn
  EndIf
  If r > w / 2.0 : r = w / 2.0 : EndIf
  If r > h / 2.0 : r = h / 2.0 : EndIf
  MovePathCursor(x + r, y)
  AddPathLine(x + w - r, y)
  AddPathArc(x + w, y, x + w, y + r, r)
  AddPathLine(x + w, y + h - r)
  AddPathArc(x + w, y + h, x + w - r, y + h, r)
  AddPathLine(x + r, y + h)
  AddPathArc(x, y + h, x, y + h - r, r)
  AddPathLine(x, y + r)
  AddPathArc(x, y, x + r, y, r)
  ClosePath()
EndProcedure

; --- Fonts ---
Global gInterRegHandle  = 0
Global gInterSemiHandle = 0
Global gInterBoldHandle = 0
Global gVazirRegHandle  = 0
Global gFontTitleLg = 0
Global gFontTitleSm = 0
Global gFontSection = 0
Global gFontBody    = 0
Global gFontBodySm  = 0
Global gFontLabel   = 0
Global gFontMono    = 0
Global gFontRTL     = 0
Global gFontLTR     = 0
Global gFontWelcome = 0

; --- Navigation State ---
Global gActiveTab   = -1
Global gHoverTab    = -1
Global gHoverHdrBtn = -1 ; 0=Tools, 1=About, 2=Min, 3=Max/Restore, 4=Close
Global gWinLastW    = 960
Global gWinLastH    = 720
Global gWinIsMax    = #False
Global gHeaderIcon  = 0
Global gWelcomeContainer.i = 0

Structure SidebarItem
  label.s
  section.s
  iconId.i
  iconActId.i
  y.i
  h.i
EndStructure

Global Dim gSideItems.SidebarItem(11)
Global Dim gPageContainers.i(11)

; --- Fluent Button Registry ---
Structure FluentBtnInfo
  text.s
  variant.i ; 0=Primary, 1=Secondary, 2=DangerTextSecondary
  parentBg.i
  hovered.i
  disabled.i
EndStructure

Global NewMap gFluentBtns.FluentBtnInfo()

; --- Fluent CheckBox Registry ---
Structure FluentCheckInfo
  text.s
  checked.i
  parentBg.i
  hovered.i
  disabled.i
EndStructure

Global NewMap gFluentChecks.FluentCheckInfo()

; --- Fluent Slider Registry ---
Structure FluentSliderInfo
  minVal.i
  maxVal.i
  value.i
  parentBg.i
  hovered.i
  dragging.i
EndStructure

Global NewMap gFluentSliders.FluentSliderInfo()

; --- Fluent Table Registry ---
Structure FluentTableRow
  col0.s
  col1.s
  col2.s
EndStructure

Structure FluentTableInfo
  h0.s
  h1.s
  h2.s
  w0.i
  w2.i
  selected.i
  hoverRow.i
  scrollOffset.i
  rowHeight.i
  headerHeight.i
  List rows.FluentTableRow()
EndStructure

Global NewMap gFluentTables.FluentTableInfo()

; --- Fluent Progress Registry ---
Structure FluentProgInfo
  value.i
  parentBg.i
EndStructure

Global NewMap gFluentProgs.FluentProgInfo()

; --- Fluent InfoBar Registry ---
Structure FluentInfoBarInfo
  text.s
  parentBg.i
EndStructure

Global NewMap gFluentInfoBars.FluentInfoBarInfo()

Procedure InitFluentTheme()
  Protected n1.l = 0, n2.l = 0, n3.l = 0, n4.l = 0
  gInterRegHandle  = AddFontMemResourceEx_(?FontInterReg,  ?FontInterRegEnd  - ?FontInterReg,  0, @n1)
  gInterSemiHandle = AddFontMemResourceEx_(?FontInterSemi, ?FontInterSemiEnd - ?FontInterSemi, 0, @n2)
  gInterBoldHandle = AddFontMemResourceEx_(?FontInterBold, ?FontInterBoldEnd - ?FontInterBold, 0, @n3)
  gVazirRegHandle  = AddFontMemResourceEx_(?FontVazirReg,  ?FontVazirRegEnd  - ?FontVazirReg,  0, @n4)
  
  gFontTitleLg = LoadFont(#PB_Any, "Inter", 13, #PB_Font_Bold)
  gFontTitleSm = LoadFont(#PB_Any, "Inter", 10, #PB_Font_Bold)
  gFontSection = LoadFont(#PB_Any, "Inter", 8, #PB_Font_Bold)
  gFontBody    = LoadFont(#PB_Any, "Inter", 9)
  gFontBodySm  = LoadFont(#PB_Any, "Inter", 8)
  gFontLabel   = LoadFont(#PB_Any, "Inter", 9, #PB_Font_Bold)
  gFontMono    = LoadFont(#PB_Any, "Consolas", 9)
  gFontRTL     = LoadFont(#PB_Any, "Vazirmatn", 10)
  gFontLTR     = LoadFont(#PB_Any, "Segoe UI", 10)
  gFontWelcome = LoadFont(#PB_Any, "Inter", 16, #PB_Font_Bold)
  
  gSideItems(0)\label = "Merge Video"      : gSideItems(0)\section = "VIDEO" : gSideItems(0)\iconId = #IMG_NAV_0 : gSideItems(0)\iconActId = #IMG_NAV_0_ACT : gSideItems(0)\y = 34  : gSideItems(0)\h = 34
  gSideItems(1)\label = "Video Size"       : gSideItems(1)\section = ""      : gSideItems(1)\iconId = #IMG_NAV_1 : gSideItems(1)\iconActId = #IMG_NAV_1_ACT : gSideItems(1)\y = 70  : gSideItems(1)\h = 34
  gSideItems(2)\label = "Video Convert"    : gSideItems(2)\section = ""      : gSideItems(2)\iconId = #IMG_NAV_5 : gSideItems(2)\iconActId = #IMG_NAV_5_ACT : gSideItems(2)\y = 106 : gSideItems(2)\h = 34
  gSideItems(3)\label = "Cut Video"        : gSideItems(3)\section = ""      : gSideItems(3)\iconId = #IMG_NAV_8 : gSideItems(3)\iconActId = #IMG_NAV_8_ACT : gSideItems(3)\y = 142 : gSideItems(3)\h = 34
  gSideItems(11)\label = "Download Video"  : gSideItems(11)\section = ""     : gSideItems(11)\iconId = -1        : gSideItems(11)\iconActId = -1            : gSideItems(11)\y = 178 : gSideItems(11)\h = 34
  gSideItems(4)\label = "Merge Audio"      : gSideItems(4)\section = "AUDIO" : gSideItems(4)\iconId = #IMG_NAV_2 : gSideItems(4)\iconActId = #IMG_NAV_2_ACT : gSideItems(4)\y = 248 : gSideItems(4)\h = 34
  gSideItems(5)\label = "Extract Audio"    : gSideItems(5)\section = ""      : gSideItems(5)\iconId = #IMG_NAV_3 : gSideItems(5)\iconActId = #IMG_NAV_3_ACT : gSideItems(5)\y = 284 : gSideItems(5)\h = 34
  gSideItems(6)\label = "Audio Convert"    : gSideItems(6)\section = ""      : gSideItems(6)\iconId = #IMG_NAV_4 : gSideItems(6)\iconActId = #IMG_NAV_4_ACT : gSideItems(6)\y = 320 : gSideItems(6)\h = 34
  gSideItems(7)\label = "Audio to Text"    : gSideItems(7)\section = ""      : gSideItems(7)\iconId = #IMG_NAV_9 : gSideItems(7)\iconActId = #IMG_NAV_9_ACT : gSideItems(7)\y = 356 : gSideItems(7)\h = 34
  gSideItems(8)\label = "Image Convert"    : gSideItems(8)\section = "IMAGE" : gSideItems(8)\iconId = #IMG_NAV_5 : gSideItems(8)\iconActId = #IMG_NAV_5_ACT : gSideItems(8)\y = 426 : gSideItems(8)\h = 34
  gSideItems(9)\label = "Image Size"       : gSideItems(9)\section = ""      : gSideItems(9)\iconId = #IMG_NAV_6 : gSideItems(9)\iconActId = #IMG_NAV_6_ACT : gSideItems(9)\y = 462 : gSideItems(9)\h = 34
  gSideItems(10)\label = "Metadata Remover" : gSideItems(10)\section = ""    : gSideItems(10)\iconId = #IMG_NAV_7 : gSideItems(10)\iconActId = #IMG_NAV_7_ACT : gSideItems(10)\y = 498 : gSideItems(10)\h = 34
EndProcedure

; =====================================================================
; Draw Top Header Bar (860 x 40) - VectorDrawing
; =====================================================================
Declare DrawFluentHeader()
Declare DrawFluentSidebar()
Declare DrawWelcomeScreen()
Declare LayoutAllTabs(dW, dH)

Procedure ToggleWindowMaximize()
  If Not IsWindow(#WIN_MAIN) : ProcedureReturn : EndIf
  If GetWindowState(#WIN_MAIN) = #PB_Window_Maximize
    SetWindowState(#WIN_MAIN, #PB_Window_Normal)
    gWinIsMax = #False
  Else
    SetWindowState(#WIN_MAIN, #PB_Window_Maximize)
    gWinIsMax = #True
  EndIf
  gHoverHdrBtn = -1
  DrawFluentHeader()
EndProcedure

Procedure LayoutMainWindow(forceRedraw = #False)
  If Not IsWindow(#WIN_MAIN) : ProcedureReturn : EndIf
  Protected winW = WindowWidth(#WIN_MAIN)
  Protected winH = WindowHeight(#WIN_MAIN)
  If winW < 960 : winW = 960 : EndIf
  If winH < 720 : winH = 720 : EndIf
  
  Protected isMaxNow = Bool(GetWindowState(#WIN_MAIN) = #PB_Window_Maximize)
  If Not forceRedraw And winW = gWinLastW And winH = gWinLastH And isMaxNow = gWinIsMax
    ProcedureReturn
  EndIf
  gWinLastW = winW
  gWinLastH = winH
  gWinIsMax = isMaxNow
  
  Protected availW = winW - 200
  Protected availH = winH - 40
  If availW < 760 : availW = 760 : EndIf
  If availH < 680 : availH = 680 : EndIf
  
  Protected dW = availW - 760
  Protected dH = availH - 680
  
  If IsGadget(#CANVAS_HEADER)
    ResizeGadget(#CANVAS_HEADER, 0, 0, winW, 40)
    DrawFluentHeader()
  EndIf
  If IsGadget(#CANVAS_SIDEBAR)
    ResizeGadget(#CANVAS_SIDEBAR, 0, 40, 200, availH)
    DrawFluentSidebar()
  EndIf
  If gWelcomeContainer And IsGadget(gWelcomeContainer)
    ResizeGadget(gWelcomeContainer, 200, 40, availW, availH)
    If IsGadget(#CANVAS_WELCOME)
      ResizeGadget(#CANVAS_WELCOME, 0, 0, availW, availH)
      DrawWelcomeScreen()
    EndIf
  EndIf
  
  Protected i
  For i = 0 To 11
    If gPageContainers(i) And IsGadget(gPageContainers(i))
      ResizeGadget(gPageContainers(i), 200, 40, availW, availH)
    EndIf
  Next
  
  LayoutAllTabs(dW, dH)
EndProcedure

Procedure DrawFluentHeader()
  If Not IsGadget(#CANVAS_HEADER) : ProcedureReturn : EndIf
  Protected w = GadgetWidth(#CANVAS_HEADER)
  Protected h = GadgetHeight(#CANVAS_HEADER)
  If w <= 0 Or h <= 0 : ProcedureReturn : EndIf
  Protected pw, ph
  GetCanvasPixelSize(#CANVAS_HEADER, @pw, @ph)
  Protected isMax = Bool(GetWindowState(#WIN_MAIN) = #PB_Window_Maximize)
  
  Protected buf = CreateImage(#PB_Any, pw, ph, 24, gColSurface)
  If Not buf : ProcedureReturn : EndIf
  
  If StartVectorDrawing(ImageVectorOutput(buf))
    ScaleCoordinates(pw / (w * 1.0), ph / (h * 1.0))
    VectorSourceColor(VCol(gColSurface))
    AddPathBox(0, 0, w, h)
    FillPath()
    
    VectorSourceColor(VCol(gColBorder))
    AddPathBox(0, h - 1, w, 1)
    FillPath()
    AddPathBox(0, 0, w, 1)
    FillPath()
    
    ; Right buttons hover pills (Tools, About)
    If gHoverHdrBtn = 0
      AddRoundRectPath(w - 284, 7, 82, 26, 5)
      VectorSourceColor(VCol(gColSurfaceHover))
      FillPath()
    EndIf
    If gHoverHdrBtn = 1
      AddRoundRectPath(w - 196, 7, 60, 26, 5)
      VectorSourceColor(VCol(gColSurfaceHover))
      FillPath()
    EndIf
    
    ; Divider before window controls
    VectorSourceColor(VCol(gColBorder))
    AddPathBox(w - 128, 10, 1, 20)
    FillPath()
    
    ; Minimize button
    If gHoverHdrBtn = 2
      AddRoundRectPath(w - 120, 7, 32, 26, 5)
      VectorSourceColor(VCol(gColSurfaceHover))
      FillPath()
    EndIf
    VectorSourceColor(VCol(gColTextMuted))
    AddPathBox(w - 110, 21, 12, 1.8)
    FillPath()
    
    ; Maximize / Restore button
    If gHoverHdrBtn = 3
      AddRoundRectPath(w - 82, 7, 32, 26, 5)
      VectorSourceColor(VCol(gColSurfaceHover))
      FillPath()
    EndIf
    VectorSourceColor(VCol(gColTextMuted))
    If isMax
      MovePathCursor(w - 69, 16)
      AddPathLine(w - 69, 14)
      AddPathLine(w - 61, 14)
      AddPathLine(w - 61, 22)
      AddPathLine(w - 63, 22)
      StrokePath(1.4)
      AddPathBox(w - 71, 16, 8, 8)
      StrokePath(1.4)
    Else
      AddPathBox(w - 71, 15, 10, 10)
      StrokePath(1.4)
    EndIf
    
    ; Close button
    If gHoverHdrBtn = 4
      AddRoundRectPath(w - 44, 7, 32, 26, 5)
      VectorSourceColor(RGBA($FE, $E2, $E2, 255))
      FillPath()
      VectorSourceColor(VCol(gColDanger))
    Else
      VectorSourceColor(VCol(gColTextMuted))
    EndIf
    MovePathCursor(w - 33, 15) : AddPathLine(w - 23, 25)
    MovePathCursor(w - 23, 15) : AddPathLine(w - 33, 25)
    StrokePath(1.6)
    
    StopVectorDrawing()
  EndIf
  
  Protected hdc = StartDrawing(ImageOutput(buf))
  If hdc
    Protected icW = DesktopScaledX(24)
    Protected icH = DesktopScaledY(24)
    If gHeaderIcon = 0
      gHeaderIcon = LoadImage_(0, gAppDir + "icon.ico", #IMAGE_ICON, icW, icH, #LR_LOADFROMFILE)
      If gHeaderIcon = 0
        ExtractIconEx_(ProgramFilename(), 0, 0, @gHeaderIcon, 1)
      EndIf
    EndIf
    If gHeaderIcon
      DrawIconEx_(hdc, DesktopScaledX(16), DesktopScaledY(8), gHeaderIcon, icW, icH, 0, 0, #DI_NORMAL)
    EndIf
    DrawingMode(#PB_2DDrawing_Transparent)
    DrawingFont(FontID(gFontTitleSm))
    DrawText(DesktopScaledX(48), DesktopScaledY(12), #APP_TITLE, gColText)
    
    DrawingFont(FontID(gFontBodySm))
    If gHoverHdrBtn = 0 : DrawText(DesktopScaledX(w - 272), DesktopScaledY(13), "Tools (Log)", gColText) : Else : DrawText(DesktopScaledX(w - 272), DesktopScaledY(13), "Tools (Log)", gColTextMuted) : EndIf
    If gHoverHdrBtn = 1 : DrawText(DesktopScaledX(w - 182), DesktopScaledY(13), "About", gColText) : Else : DrawText(DesktopScaledX(w - 182), DesktopScaledY(13), "About", gColTextMuted) : EndIf
    StopDrawing()
  EndIf
  
  If StartDrawing(CanvasOutput(#CANVAS_HEADER))
    DrawImage(ImageID(buf), 0, 0)
    StopDrawing()
  EndIf
  FreeImage(buf)
EndProcedure

Procedure HandleHeaderEvent(evType)
  Protected mx = DesktopUnscaledX(GetGadgetAttribute(#CANVAS_HEADER, #PB_Canvas_MouseX))
  Protected my = DesktopUnscaledY(GetGadgetAttribute(#CANVAS_HEADER, #PB_Canvas_MouseY))
  Protected w = GadgetWidth(#CANVAS_HEADER)
  Protected isMax = Bool(GetWindowState(#WIN_MAIN) = #PB_Window_Maximize)
  Protected newHover = -1
  
  If my >= 6 And my <= 34
    If mx >= w - 284 And mx <= w - 202
      newHover = 0
    ElseIf mx >= w - 196 And mx <= w - 136
      newHover = 1
    ElseIf mx >= w - 120 And mx <= w - 88
      newHover = 2
    ElseIf mx >= w - 82 And mx <= w - 50
      newHover = 3
    ElseIf mx >= w - 44 And mx <= w - 12
      newHover = 4
    EndIf
  EndIf
  
  Select evType
    Case #PB_EventType_MouseMove
      If Not isMax And my <= 5
        If mx <= 8
          SetGadgetAttribute(#CANVAS_HEADER, #PB_Canvas_Cursor, #PB_Cursor_LeftUpRightDown)
        ElseIf mx >= w - 8
          SetGadgetAttribute(#CANVAS_HEADER, #PB_Canvas_Cursor, #PB_Cursor_LeftDownRightUp)
        Else
          SetGadgetAttribute(#CANVAS_HEADER, #PB_Canvas_Cursor, #PB_Cursor_UpDown)
        EndIf
      ElseIf Not isMax And (mx <= 5 Or mx >= w - 5)
        SetGadgetAttribute(#CANVAS_HEADER, #PB_Canvas_Cursor, #PB_Cursor_LeftRight)
      Else
        SetGadgetAttribute(#CANVAS_HEADER, #PB_Canvas_Cursor, #PB_Cursor_Default)
      EndIf
      If newHover <> gHoverHdrBtn
        gHoverHdrBtn = newHover
        DrawFluentHeader()
      EndIf
    Case #PB_EventType_MouseLeave
      If gHoverHdrBtn <> -1
        gHoverHdrBtn = -1
        DrawFluentHeader()
      EndIf
      SetGadgetAttribute(#CANVAS_HEADER, #PB_Canvas_Cursor, #PB_Cursor_Default)
    Case #PB_EventType_LeftDoubleClick
      If newHover = -1
        ToggleWindowMaximize()
      EndIf
    Case #PB_EventType_LeftButtonDown
      If Not isMax And my <= 5
        ReleaseCapture_()
        If mx <= 8
          SendMessage_(WindowID(#WIN_MAIN), #WM_NCLBUTTONDOWN, #HTTOPLEFT, 0)
        ElseIf mx >= w - 8
          SendMessage_(WindowID(#WIN_MAIN), #WM_NCLBUTTONDOWN, #HTTOPRIGHT, 0)
        Else
          SendMessage_(WindowID(#WIN_MAIN), #WM_NCLBUTTONDOWN, #HTTOP, 0)
        EndIf
      ElseIf Not isMax And mx <= 5
        ReleaseCapture_()
        SendMessage_(WindowID(#WIN_MAIN), #WM_NCLBUTTONDOWN, #HTLEFT, 0)
      ElseIf Not isMax And mx >= w - 5
        ReleaseCapture_()
        SendMessage_(WindowID(#WIN_MAIN), #WM_NCLBUTTONDOWN, #HTRIGHT, 0)
      ElseIf newHover = -1
        ReleaseCapture_()
        SendMessage_(WindowID(#WIN_MAIN), #WM_NCLBUTTONDOWN, #HTCAPTION, 0)
      EndIf
    Case #PB_EventType_LeftClick
      If newHover = 0
        If FileSize(gLogFile) > 0
          RunProgram("notepad.exe", gLogFile, "")
        Else
          MessageRequester("Log", "No log file found.")
        EndIf
      ElseIf newHover = 1
        ShowAbout()
      ElseIf newHover = 2
        SetWindowState(#WIN_MAIN, #PB_Window_Minimize)
      ElseIf newHover = 3
        ToggleWindowMaximize()
      ElseIf newHover = 4
        PostEvent(#PB_Event_CloseWindow)
      EndIf
  EndSelect
EndProcedure

; =====================================================================
; Draw Left Sidebar (200 x 540) - VectorDrawing
; =====================================================================
Procedure DrawFluentSidebar()
  If Not IsGadget(#CANVAS_SIDEBAR) : ProcedureReturn : EndIf
  Protected w = GadgetWidth(#CANVAS_SIDEBAR)
  Protected h = GadgetHeight(#CANVAS_SIDEBAR)
  If w <= 0 Or h <= 0 : ProcedureReturn : EndIf
  Protected i, txtCol, ic
  
  Protected pw, ph
  GetCanvasPixelSize(#CANVAS_SIDEBAR, @pw, @ph)
  Protected buf = CreateImage(#PB_Any, pw, ph, 24, gColSidebar)
  If Not buf : ProcedureReturn : EndIf
  
  If StartVectorDrawing(ImageVectorOutput(buf))
    ScaleCoordinates(pw / (w * 1.0), ph / (h * 1.0))
    VectorSourceColor(VCol(gColSidebar))
    AddPathBox(0, 0, w, h)
    FillPath()
    
    VectorSourceColor(VCol(gColBorder))
    AddPathBox(w - 1, 0, 1, h)
    FillPath()
    
    For i = 0 To 11
      If i = gActiveTab
        AddRoundRectPath(12, gSideItems(i)\y, w - 24, gSideItems(i)\h, 6)
        VectorSourceColor(VCol(gColSurfaceAct))
        FillPath()
        AddRoundRectPath(12, gSideItems(i)\y + 7, 3, gSideItems(i)\h - 14, 1.5)
        VectorSourceColor(VCol(gColPrimary))
        FillPath()
      ElseIf i = gHoverTab
        AddRoundRectPath(12, gSideItems(i)\y, w - 24, gSideItems(i)\h, 6)
        VectorSourceColor(VCol(gColSurfaceHover))
        FillPath()
      EndIf
      
      ic = gSideItems(i)\iconId
      If i = gActiveTab : ic = gSideItems(i)\iconActId : EndIf
      If ic >= 0 And IsImage(ic)
        MovePathCursor(22, gSideItems(i)\y + 8)
        DrawVectorImage(ImageID(ic), 255, 18, 18)
      ElseIf i = 11
        ; Vector Download icon (18x18 at 22, y+8)
        Protected dy.d = gSideItems(i)\y + 8
        If i = gActiveTab
          VectorSourceColor(VCol(gColPrimary))
        Else
          VectorSourceColor(VCol(gColTextMuted))
        EndIf
        MovePathCursor(31, dy + 2.5) : AddPathLine(31, dy + 11.5)
        MovePathCursor(27, dy + 8.0) : AddPathLine(31, dy + 12.0) : AddPathLine(35, dy + 8.0)
        MovePathCursor(24.5, dy + 12.5) : AddPathLine(24.5, dy + 15.0) : AddPathLine(37.5, dy + 15.0) : AddPathLine(37.5, dy + 12.5)
        StrokePath(1.6)
      EndIf
    Next
    
    StopVectorDrawing()
  EndIf
  
  If StartDrawing(ImageOutput(buf))
    DrawingMode(#PB_2DDrawing_Transparent)
    DrawingFont(FontID(gFontSection))
    DrawText(DesktopScaledX(20), DesktopScaledY(14), "VIDEO", gColTextMuted)
    DrawText(DesktopScaledX(20), DesktopScaledY(228), "AUDIO", gColTextMuted)
    DrawText(DesktopScaledX(20), DesktopScaledY(406), "IMAGE", gColTextMuted)
    
    For i = 0 To 11
      If i = gActiveTab
        txtCol = gColPrimary
        DrawingFont(FontID(gFontLabel))
      ElseIf i = gHoverTab
        txtCol = gColText
        DrawingFont(FontID(gFontBody))
      Else
        txtCol = gColTextMuted
        DrawingFont(FontID(gFontBody))
      EndIf
      DrawText(DesktopScaledX(48), DesktopScaledY(gSideItems(i)\y + 9), gSideItems(i)\label, txtCol)
    Next
    StopDrawing()
  EndIf
  
  If StartDrawing(CanvasOutput(#CANVAS_SIDEBAR))
    DrawImage(ImageID(buf), 0, 0)
    StopDrawing()
  EndIf
  FreeImage(buf)
EndProcedure

Procedure DrawWelcomeScreen()
  If Not IsGadget(#CANVAS_WELCOME) : ProcedureReturn : EndIf
  Protected w = GadgetWidth(#CANVAS_WELCOME)
  Protected h = GadgetHeight(#CANVAS_WELCOME)
  If w <= 0 Or h <= 0 : ProcedureReturn : EndIf
  
  Protected pw, ph
  GetCanvasPixelSize(#CANVAS_WELCOME, @pw, @ph)
  Protected buf = CreateImage(#PB_Any, pw, ph, 24, gColCanvas)
  If Not buf : ProcedureReturn : EndIf
  
  Protected maxImgSize.d = 220.0
  Protected drawW.d = 0, drawH.d = 0
  Protected gap.d = 22.0
  Protected txt.s = "What do you want Alzara do?"
  Protected txtW.i = 0, txtH.i = 0
  
  If StartDrawing(ImageOutput(buf))
    DrawingFont(FontID(gFontWelcome))
    txtW = TextWidth(txt)
    txtH = TextHeight(txt)
    StopDrawing()
  EndIf
  
  Protected txtLogH.d = DesktopUnscaledY(txtH)
  If txtLogH <= 0 : txtLogH = 26 : EndIf
  
  If IsImage(#IMG_WELCOME)
    Protected origW.d = ImageWidth(#IMG_WELCOME)
    Protected origH.d = ImageHeight(#IMG_WELCOME)
    If origW > 0 And origH > 0
      Protected scale.d = maxImgSize / origW
      If maxImgSize / origH < scale : scale = maxImgSize / origH : EndIf
      drawW = origW * scale
      drawH = origH * scale
    EndIf
  EndIf
  
  Protected totalH.d = txtLogH
  If drawH > 0 : totalH = drawH + gap + txtLogH : EndIf
  Protected startY.d = (h - totalH) / 2.0
  
  If StartVectorDrawing(ImageVectorOutput(buf))
    ScaleCoordinates(pw / (w * 1.0), ph / (h * 1.0))
    VectorSourceColor(VCol(gColCanvas))
    AddPathBox(0, 0, w, h)
    FillPath()
    
    If IsImage(#IMG_WELCOME) And drawW > 0 And drawH > 0
      MovePathCursor((w - drawW) / 2.0, startY)
      DrawVectorImage(ImageID(#IMG_WELCOME), 255, drawW, drawH)
    EndIf
    StopVectorDrawing()
  EndIf
  
  If StartDrawing(ImageOutput(buf))
    DrawingMode(#PB_2DDrawing_Transparent)
    DrawingFont(FontID(gFontWelcome))
    Protected tx.i = (pw - txtW) / 2
    Protected ty.i
    If drawH > 0
      ty = DesktopScaledY(startY + drawH + gap)
    Else
      ty = (ph - txtH) / 2
    EndIf
    DrawText(tx, ty, txt, gColText)
    StopDrawing()
  EndIf
  
  If StartDrawing(CanvasOutput(#CANVAS_WELCOME))
    DrawImage(ImageID(buf), 0, 0)
    StopDrawing()
  EndIf
  FreeImage(buf)
EndProcedure

Procedure SwitchTab(newTab)
  If newTab < 0 Or newTab > 11 : ProcedureReturn : EndIf
  If newTab = gActiveTab : ProcedureReturn : EndIf
  If gActiveTab >= 0 And gActiveTab <= 11
    If IsGadget(gPageContainers(gActiveTab))
      HideGadget(gPageContainers(gActiveTab), #True)
    EndIf
  ElseIf gWelcomeContainer And IsGadget(gWelcomeContainer)
    HideGadget(gWelcomeContainer, #True)
  EndIf
  gActiveTab = newTab
  If IsGadget(gPageContainers(gActiveTab))
    HideGadget(gPageContainers(gActiveTab), #False)
  EndIf
  DrawFluentSidebar()
EndProcedure

Procedure HandleSidebarEvent(evType)
  Protected mx = DesktopUnscaledX(GetGadgetAttribute(#CANVAS_SIDEBAR, #PB_Canvas_MouseX))
  Protected my = DesktopUnscaledY(GetGadgetAttribute(#CANVAS_SIDEBAR, #PB_Canvas_MouseY))
  Protected h = GadgetHeight(#CANVAS_SIDEBAR)
  Protected isMax = Bool(GetWindowState(#WIN_MAIN) = #PB_Window_Maximize)
  Protected i, hit = -1
  
  If mx >= 12 And mx <= 188
    For i = 0 To 11
      If my >= gSideItems(i)\y And my <= gSideItems(i)\y + gSideItems(i)\h
        hit = i : Break
      EndIf
    Next
  EndIf
  
  Select evType
    Case #PB_EventType_MouseMove
      If Not isMax And mx <= 5
        If my >= h - 8
          SetGadgetAttribute(#CANVAS_SIDEBAR, #PB_Canvas_Cursor, #PB_Cursor_LeftDownRightUp)
        Else
          SetGadgetAttribute(#CANVAS_SIDEBAR, #PB_Canvas_Cursor, #PB_Cursor_LeftRight)
        EndIf
      ElseIf Not isMax And my >= h - 5
        SetGadgetAttribute(#CANVAS_SIDEBAR, #PB_Canvas_Cursor, #PB_Cursor_UpDown)
      Else
        SetGadgetAttribute(#CANVAS_SIDEBAR, #PB_Canvas_Cursor, #PB_Cursor_Default)
      EndIf
      If hit <> gHoverTab
        gHoverTab = hit
        DrawFluentSidebar()
      EndIf
    Case #PB_EventType_MouseLeave
      If gHoverTab <> -1
        gHoverTab = -1
        DrawFluentSidebar()
      EndIf
      SetGadgetAttribute(#CANVAS_SIDEBAR, #PB_Canvas_Cursor, #PB_Cursor_Default)
    Case #PB_EventType_LeftButtonDown
      If Not isMax And mx <= 5
        ReleaseCapture_()
        If my >= h - 8
          SendMessage_(WindowID(#WIN_MAIN), #WM_NCLBUTTONDOWN, #HTBOTTOMLEFT, 0)
        Else
          SendMessage_(WindowID(#WIN_MAIN), #WM_NCLBUTTONDOWN, #HTLEFT, 0)
        EndIf
      ElseIf Not isMax And my >= h - 5
        ReleaseCapture_()
        SendMessage_(WindowID(#WIN_MAIN), #WM_NCLBUTTONDOWN, #HTBOTTOM, 0)
      EndIf
    Case #PB_EventType_LeftClick
      If hit >= 0
        SwitchTab(hit)
      EndIf
  EndSelect
EndProcedure

; =====================================================================
; Card & Typography Helpers (Anti-aliased 8px rounded cards)
; =====================================================================
Procedure CreatePageHeader(x, y, title.s, subtitle.s, w = 720)
  Protected t1 = TextGadget(#PB_Any, x, y, w, 24, title)
  SetGadgetFont(t1, FontID(gFontTitleLg))
  SetGadgetColor(t1, #PB_Gadget_BackColor, gColCanvas)
  SetGadgetColor(t1, #PB_Gadget_FrontColor, gColText)
  
  Protected t2 = TextGadget(#PB_Any, x, y + 24, w, 18, subtitle)
  SetGadgetFont(t2, FontID(gFontBodySm))
  SetGadgetColor(t2, #PB_Gadget_BackColor, gColCanvas)
  SetGadgetColor(t2, #PB_Gadget_FrontColor, gColTextMuted)
EndProcedure

Global NewMap gFluentCardBg.i()

Procedure DrawFluentCardBg(bg, w, h)
  If Not IsGadget(bg) Or w <= 0 Or h <= 0 : ProcedureReturn : EndIf
  Protected pw, ph
  GetCanvasPixelSize(bg, @pw, @ph)
  If StartVectorDrawing(CanvasVectorOutput(bg))
    VectorSourceColor(VCol(gColCanvas))
    AddPathBox(0, 0, pw, ph)
    FillPath()
    ScaleCoordinates(pw / (w * 1.0), ph / (h * 1.0))
    VectorSourceColor(VCol(gColCanvas))
    AddPathBox(0, 0, w, h)
    FillPath()
    
    AddRoundRectPath(0.5, 0.5, w - 1, h - 1, 8)
    VectorSourceColor(VCol(gColSurface))
    FillPath(#PB_Path_Preserve)
    VectorSourceColor(VCol(gColBorder))
    StrokePath(1)
    StopVectorDrawing()
  EndIf
EndProcedure

Procedure CreateCard(x, y, w, h)
  Protected bg = CanvasGadget(#PB_Any, x, y, w, h)
  DisableGadget(bg, #True)
  DrawFluentCardBg(bg, w, h)
  Protected c = ContainerGadget(#PB_Any, x + 3, y + 3, w - 6, h - 6, #PB_Container_Borderless)
  SetGadgetColor(c, #PB_Gadget_BackColor, gColSurface)
  gFluentCardBg(Str(c)) = bg
  ProcedureReturn c
EndProcedure

Procedure ResizeCard(cardContainer, x, y, w, h)
  If w < 20 : w = 20 : EndIf
  If h < 20 : h = 20 : EndIf
  If FindMapElement(gFluentCardBg(), Str(cardContainer))
    Protected bg = gFluentCardBg()
    If IsGadget(bg)
      ResizeGadget(bg, x, y, w, h)
      DrawFluentCardBg(bg, w, h)
    EndIf
  EndIf
  If IsGadget(cardContainer)
    ResizeGadget(cardContainer, x + 3, y + 3, w - 6, h - 6)
  EndIf
EndProcedure

; =====================================================================
; Fluent Input (Rounded 6px #CBD5E1 border + Borderless StringGadget)
; =====================================================================
Global NewMap gFluentInputBg.i()
Global NewMap gFluentInputCol.i()

Procedure DrawFluentInputBg(bg, w, h, bgCol)
  If Not IsGadget(bg) Or w <= 0 Or h <= 0 : ProcedureReturn : EndIf
  Protected pw, ph
  GetCanvasPixelSize(bg, @pw, @ph)
  If StartVectorDrawing(CanvasVectorOutput(bg))
    VectorSourceColor(VCol(gColSurface))
    AddPathBox(0, 0, pw, ph)
    FillPath()
    ScaleCoordinates(pw / (w * 1.0), ph / (h * 1.0))
    VectorSourceColor(VCol(gColSurface))
    AddPathBox(0, 0, w, h)
    FillPath()
    AddRoundRectPath(0.5, 0.5, w - 1, h - 1, 6)
    VectorSourceColor(VCol(bgCol))
    FillPath(#PB_Path_Preserve)
    VectorSourceColor(VCol(gColBorderStrong))
    StrokePath(1)
    StopVectorDrawing()
  EndIf
EndProcedure

Procedure CreateFluentInput(gadget, x, y, w, h, text.s = "", flags = 0, bgCol = -1)
  If bgCol = -1 : bgCol = gColSurfaceSub : EndIf
  Protected bg = CanvasGadget(#PB_Any, x, y, w, h)
  gFluentInputBg(Str(gadget)) = bg
  gFluentInputCol(Str(gadget)) = bgCol
  DisableGadget(bg, #True)
  DrawFluentInputBg(bg, w, h, bgCol)
  StringGadget(gadget, x + 8, y + 4, w - 16, h - 8, text, flags | #PB_String_BorderLess)
  SetGadgetColor(gadget, #PB_Gadget_BackColor, bgCol)
  SetGadgetColor(gadget, #PB_Gadget_FrontColor, gColText)
  If flags & #PB_String_ReadOnly
    SetGadgetFont(gadget, FontID(gFontMono))
  Else
    SetGadgetFont(gadget, FontID(gFontBody))
  EndIf
EndProcedure

Procedure ResizeFluentInput(gadget, x, y, w, h)
  If w < 24 : w = 24 : EndIf
  If h < 18 : h = 18 : EndIf
  Protected key.s = Str(gadget)
  If FindMapElement(gFluentInputBg(), key)
    Protected bg = gFluentInputBg()
    Protected bgCol = gColSurfaceSub
    If FindMapElement(gFluentInputCol(), key) : bgCol = gFluentInputCol() : EndIf
    If IsGadget(bg)
      ResizeGadget(bg, x, y, w, h)
      DrawFluentInputBg(bg, w, h, bgCol)
    EndIf
  EndIf
  If IsGadget(gadget)
    ResizeGadget(gadget, x + 8, y + 4, w - 16, h - 8)
  EndIf
EndProcedure

Procedure HideFluentInput(gadget, state)
  If FindMapElement(gFluentInputBg(), Str(gadget))
    If IsGadget(gFluentInputBg())
      HideGadget(gFluentInputBg(), state)
    EndIf
  EndIf
  If IsGadget(gadget)
    HideGadget(gadget, state)
  EndIf
EndProcedure

; =====================================================================
; Fluent ComboBox (Rounded 6px #CBD5E1 border + Clip Container)
; =====================================================================
Structure FluentComboInfo
  bg.i
  clip.i
EndStructure
Global NewMap gFluentCombos.FluentComboInfo()

Procedure DrawFluentComboBg(bg, w, h)
  If Not IsGadget(bg) Or w <= 0 Or h <= 0 : ProcedureReturn : EndIf
  Protected pw, ph
  GetCanvasPixelSize(bg, @pw, @ph)
  If StartVectorDrawing(CanvasVectorOutput(bg))
    VectorSourceColor(VCol(gColSurface))
    AddPathBox(0, 0, pw, ph)
    FillPath()
    ScaleCoordinates(pw / (w * 1.0), ph / (h * 1.0))
    VectorSourceColor(VCol(gColSurface))
    AddPathBox(0, 0, w, h)
    FillPath()
    AddRoundRectPath(0.5, 0.5, w - 1, h - 1, 6)
    VectorSourceColor(VCol(gColSurface))
    FillPath(#PB_Path_Preserve)
    VectorSourceColor(VCol(gColBorderStrong))
    StrokePath(1)
    StopVectorDrawing()
  EndIf
EndProcedure

Procedure CreateFluentCombo(gadget, x, y, w, h)
  Protected bg = CanvasGadget(#PB_Any, x, y, w, h)
  DisableGadget(bg, #True)
  DrawFluentComboBg(bg, w, h)
  Protected clip = ContainerGadget(#PB_Any, x + 2, y + 2, w - 4, h - 4, #PB_Container_Borderless)
  ComboBoxGadget(gadget, -2, -2, w, h)
  SetGadgetFont(gadget, FontID(gFontBody))
  CloseGadgetList()
  gFluentCombos(Str(gadget))\bg = bg
  gFluentCombos(Str(gadget))\clip = clip
EndProcedure

Procedure ResizeFluentCombo(gadget, x, y, w, h)
  If w < 40 : w = 40 : EndIf
  If h < 20 : h = 20 : EndIf
  If FindMapElement(gFluentCombos(), Str(gadget))
    Protected bg = gFluentCombos()\bg
    Protected clip = gFluentCombos()\clip
    If IsGadget(bg)
      ResizeGadget(bg, x, y, w, h)
      DrawFluentComboBg(bg, w, h)
    EndIf
    If IsGadget(clip)
      ResizeGadget(clip, x + 2, y + 2, w - 4, h - 4)
    EndIf
  EndIf
  If IsGadget(gadget)
    ResizeGadget(gadget, -2, -2, w, h)
  EndIf
EndProcedure

; =====================================================================
; Fluent Button (CanvasGadget + VectorDrawing anti-aliased)
; =====================================================================
Procedure DrawFluentButton(gadget)
  If Not IsGadget(gadget) : ProcedureReturn : EndIf
  Protected key.s = Str(gadget)
  If Not FindMapElement(gFluentBtns(), key) : ProcedureReturn : EndIf
  
  Protected w = GadgetWidth(gadget)
  Protected h = GadgetHeight(gadget)
  If w <= 0 Or h <= 0 : ProcedureReturn : EndIf
  Protected bgCol, fgCol, borderCol = -1
  
  If gFluentBtns()\disabled
    bgCol = gColDisabledBg
    fgCol = gColDisabledFg
  Else
    Select gFluentBtns()\variant
      Case 0 ; Primary
        If gFluentBtns()\hovered : bgCol = gColPrimaryHover : Else : bgCol = gColPrimary : EndIf
        fgCol = #White
      Case 1 ; Secondary
        If gFluentBtns()\hovered : bgCol = gColSurfaceHover : Else : bgCol = gColSurface : EndIf
        fgCol = gColText
        borderCol = gColBorderStrong
      Case 2 ; Danger text on secondary
        If gFluentBtns()\hovered : bgCol = RGB($FE, $F2, $F2) : Else : bgCol = gColSurface : EndIf
        fgCol = gColDanger
        borderCol = gColBorderStrong
    EndSelect
  EndIf
  
  Protected pw, ph
  GetCanvasPixelSize(gadget, @pw, @ph)
  Protected buf = CreateImage(#PB_Any, pw, ph, 24, gFluentBtns()\parentBg)
  If Not buf : ProcedureReturn : EndIf
  
  If StartVectorDrawing(ImageVectorOutput(buf))
    VectorSourceColor(VCol(gFluentBtns()\parentBg))
    AddPathBox(0, 0, pw, ph)
    FillPath()
    ScaleCoordinates(pw / (w * 1.0), ph / (h * 1.0))
    VectorSourceColor(VCol(gFluentBtns()\parentBg))
    AddPathBox(0, 0, w, h)
    FillPath()
    
    If borderCol <> -1
      AddRoundRectPath(0.5, 0.5, w - 1, h - 1, 6)
      VectorSourceColor(VCol(bgCol))
      FillPath(#PB_Path_Preserve)
      VectorSourceColor(VCol(borderCol))
      StrokePath(1)
    Else
      AddRoundRectPath(0, 0, w, h, 6)
      VectorSourceColor(VCol(bgCol))
      FillPath()
    EndIf
    
    StopVectorDrawing()
  EndIf
  
  If StartDrawing(ImageOutput(buf))
    DrawingMode(#PB_2DDrawing_Transparent)
    DrawingFont(FontID(gFontLabel))
    Protected tw = TextWidth(gFluentBtns()\text)
    Protected th = TextHeight(gFluentBtns()\text)
    DrawText((pw - tw) / 2, (ph - th) / 2, gFluentBtns()\text, fgCol)
    StopDrawing()
  EndIf
  
  If StartDrawing(CanvasOutput(gadget))
    DrawImage(ImageID(buf), 0, 0)
    StopDrawing()
  EndIf
  FreeImage(buf)
EndProcedure

Procedure CreateFluentButton(gadget, x, y, w, h, text.s, variant = 0, parentBg = -1)
  CanvasGadget(gadget, x, y, w, h)
  Protected key.s = Str(gadget)
  gFluentBtns(key)\text = text
  gFluentBtns(key)\variant = variant
  If parentBg = -1 : gFluentBtns(key)\parentBg = gColCanvas : Else : gFluentBtns(key)\parentBg = parentBg : EndIf
  gFluentBtns(key)\hovered = #False
  gFluentBtns(key)\disabled = #False
  DrawFluentButton(gadget)
EndProcedure

Procedure SetFluentButtonDisabled(gadget, state)
  Protected key.s = Str(gadget)
  If FindMapElement(gFluentBtns(), key)
    gFluentBtns(key)\disabled = Bool(state)
    gFluentBtns(key)\hovered = #False
    DisableGadget(gadget, state)
    DrawFluentButton(gadget)
  Else
    DisableGadget(gadget, state)
  EndIf
EndProcedure

Procedure SetFluentButtonText(gadget, text.s)
  Protected key.s = Str(gadget)
  If FindMapElement(gFluentBtns(), key)
    gFluentBtns(key)\text = text
    DrawFluentButton(gadget)
  ElseIf IsGadget(gadget)
    SetGadgetText(gadget, text)
  EndIf
EndProcedure

Procedure HandleFluentButtonHover(gadget, evType)
  Protected key.s = Str(gadget)
  If Not FindMapElement(gFluentBtns(), key) : ProcedureReturn : EndIf
  If evType = #PB_EventType_MouseEnter And Not gFluentBtns(key)\hovered
    gFluentBtns(key)\hovered = #True
    DrawFluentButton(gadget)
  ElseIf evType = #PB_EventType_MouseLeave And gFluentBtns(key)\hovered
    gFluentBtns(key)\hovered = #False
    DrawFluentButton(gadget)
  EndIf
EndProcedure

; =====================================================================
; Fluent CheckBox (CanvasGadget + VectorDrawing)
; =====================================================================
Procedure DrawFluentCheckBox(gadget)
  If Not IsGadget(gadget) : ProcedureReturn : EndIf
  Protected key.s = Str(gadget)
  If Not FindMapElement(gFluentChecks(), key) : ProcedureReturn : EndIf
  
  Protected w = GadgetWidth(gadget)
  Protected h = GadgetHeight(gadget)
  If w <= 0 Or h <= 0 : ProcedureReturn : EndIf
  Protected cy.d = h / 2.0
  Protected bx.d = 1.0, by.d = cy - 8.0
  
  Protected pw, ph
  GetCanvasPixelSize(gadget, @pw, @ph)
  Protected buf = CreateImage(#PB_Any, pw, ph, 24, gFluentChecks()\parentBg)
  If Not buf : ProcedureReturn : EndIf
  
  If StartVectorDrawing(ImageVectorOutput(buf))
    VectorSourceColor(VCol(gFluentChecks()\parentBg))
    AddPathBox(0, 0, pw, ph)
    FillPath()
    ScaleCoordinates(pw / (w * 1.0), ph / (h * 1.0))
    VectorSourceColor(VCol(gFluentChecks()\parentBg))
    AddPathBox(0, 0, w, h)
    FillPath()
    
    If gFluentChecks()\disabled
      AddRoundRectPath(bx + 0.5, by + 0.5, 15, 15, 4)
      VectorSourceColor(VCol(gColDisabledBg))
      FillPath(#PB_Path_Preserve)
      VectorSourceColor(VCol(gColBorderStrong))
      StrokePath(1)
    ElseIf gFluentChecks()\checked
      AddRoundRectPath(bx, by, 16, 16, 4)
      VectorSourceColor(VCol(gColPrimary))
      FillPath()
      MovePathCursor(bx + 4, by + 8.5)
      AddPathLine(bx + 7, by + 11.5)
      AddPathLine(bx + 12.5, by + 5)
      VectorSourceColor(RGBA(255, 255, 255, 255))
      StrokePath(1.8)
    Else
      AddRoundRectPath(bx + 0.5, by + 0.5, 15, 15, 4)
      VectorSourceColor(VCol(gColSurface))
      FillPath(#PB_Path_Preserve)
      If gFluentChecks()\hovered
        VectorSourceColor(VCol(gColPrimary))
      Else
        VectorSourceColor(VCol(gColBorderStrong))
      EndIf
      StrokePath(1)
    EndIf
    
    StopVectorDrawing()
  EndIf
  
  If StartDrawing(ImageOutput(buf))
    DrawingMode(#PB_2DDrawing_Transparent)
    DrawingFont(FontID(gFontBody))
    Protected fgCol = gColText
    If gFluentChecks()\disabled : fgCol = gColDisabledFg : EndIf
    Protected th = TextHeight(gFluentChecks()\text)
    DrawText(DesktopScaledX(24), (ph - th) / 2, gFluentChecks()\text, fgCol)
    StopDrawing()
  EndIf
  
  If StartDrawing(CanvasOutput(gadget))
    DrawImage(ImageID(buf), 0, 0)
    StopDrawing()
  EndIf
  FreeImage(buf)
EndProcedure

Procedure CreateFluentCheckBox(gadget, x, y, w, h, text.s, parentBg = -1, checked = #False)
  CanvasGadget(gadget, x, y, w, h)
  Protected key.s = Str(gadget)
  gFluentChecks(key)\text = text
  gFluentChecks(key)\checked = Bool(checked)
  If parentBg = -1 : gFluentChecks(key)\parentBg = gColCanvas : Else : gFluentChecks(key)\parentBg = parentBg : EndIf
  gFluentChecks(key)\hovered = #False
  gFluentChecks(key)\disabled = #False
  DrawFluentCheckBox(gadget)
EndProcedure

Procedure SetFluentCheckDisabled(gadget, state)
  Protected key.s = Str(gadget)
  If FindMapElement(gFluentChecks(), key)
    gFluentChecks(key)\disabled = Bool(state)
    gFluentChecks(key)\hovered = #False
    DisableGadget(gadget, state)
    DrawFluentCheckBox(gadget)
  Else
    DisableGadget(gadget, state)
  EndIf
EndProcedure

Procedure HandleFluentCheckEvent(gadget, evType)
  Protected key.s = Str(gadget)
  If Not FindMapElement(gFluentChecks(), key) : ProcedureReturn #False : EndIf
  If gFluentChecks(key)\disabled : ProcedureReturn #False : EndIf
  Select evType
    Case #PB_EventType_MouseEnter
      gFluentChecks(key)\hovered = #True
      DrawFluentCheckBox(gadget)
    Case #PB_EventType_MouseLeave
      gFluentChecks(key)\hovered = #False
      DrawFluentCheckBox(gadget)
    Case #PB_EventType_LeftClick
      gFluentChecks(key)\checked = Bool(Not gFluentChecks(key)\checked)
      DrawFluentCheckBox(gadget)
      ProcedureReturn #True
  EndSelect
  ProcedureReturn #False
EndProcedure

; =====================================================================
; Fluent Slider (CanvasGadget + VectorDrawing)
; =====================================================================
Procedure DrawFluentSlider(gadget)
  If Not IsGadget(gadget) : ProcedureReturn : EndIf
  Protected key.s = Str(gadget)
  If Not FindMapElement(gFluentSliders(), key) : ProcedureReturn : EndIf
  
  Protected w = GadgetWidth(gadget)
  Protected h = GadgetHeight(gadget)
  Protected cy.d = h / 2.0
  Protected padX.d = 8.0
  Protected trackW.d = w - padX * 2.0
  Protected minV = gFluentSliders()\minVal
  Protected maxV = gFluentSliders()\maxVal
  Protected val  = gFluentSliders()\value
  Protected ratio.d = 0.0
  If maxV > minV : ratio = (val - minV) * 1.0 / (maxV - minV) : EndIf
  If ratio < 0.0 : ratio = 0.0 : EndIf
  If ratio > 1.0 : ratio = 1.0 : EndIf
  Protected tx.d = padX + ratio * trackW
  
  Protected pw, ph
  GetCanvasPixelSize(gadget, @pw, @ph)
  If StartVectorDrawing(CanvasVectorOutput(gadget))
    VectorSourceColor(VCol(gFluentSliders()\parentBg))
    AddPathBox(0, 0, pw, ph)
    FillPath()
    ScaleCoordinates(pw / (w * 1.0), ph / (h * 1.0))
    VectorSourceColor(VCol(gFluentSliders()\parentBg))
    AddPathBox(0, 0, w, h)
    FillPath()
    
    ; Inactive track
    AddRoundRectPath(padX, cy - 2, trackW, 4, 2)
    VectorSourceColor(VCol(gColBorder))
    FillPath()
    
    ; Active track
    If tx > padX
      AddRoundRectPath(padX, cy - 2, tx - padX, 4, 2)
      VectorSourceColor(VCol(gColPrimary))
      FillPath()
    EndIf
    
    ; Thumb outer white ring + subtle border
    AddPathCircle(tx, cy, 7.5)
    VectorSourceColor(VCol(gColSurface))
    FillPath(#PB_Path_Preserve)
    If gFluentSliders()\hovered Or gFluentSliders()\dragging
      VectorSourceColor(VCol(gColPrimary))
    Else
      VectorSourceColor(VCol(gColBorderStrong))
    EndIf
    StrokePath(1.0)
    
    ; Thumb inner blue dot
    AddPathCircle(tx, cy, 4.5)
    If gFluentSliders()\hovered Or gFluentSliders()\dragging
      VectorSourceColor(VCol(gColPrimaryHover))
    Else
      VectorSourceColor(VCol(gColPrimary))
    EndIf
    FillPath()
    
    StopVectorDrawing()
  EndIf
EndProcedure

Procedure CreateFluentSlider(gadget, x, y, w, h, minVal, maxVal, value, parentBg = -1)
  CanvasGadget(gadget, x, y, w, h)
  Protected key.s = Str(gadget)
  gFluentSliders(key)\minVal = minVal
  gFluentSliders(key)\maxVal = maxVal
  gFluentSliders(key)\value = value
  If parentBg = -1 : gFluentSliders(key)\parentBg = gColCanvas : Else : gFluentSliders(key)\parentBg = parentBg : EndIf
  gFluentSliders(key)\hovered = #False
  gFluentSliders(key)\dragging = #False
  DrawFluentSlider(gadget)
EndProcedure

Procedure HandleFluentSliderEvent(gadget, evType)
  Protected key.s = Str(gadget)
  If Not FindMapElement(gFluentSliders(), key) : ProcedureReturn #False : EndIf
  Protected w = GadgetWidth(gadget)
  Protected padX.d = 8.0
  Protected trackW.d = w - padX * 2.0
  Protected mx, ratio.d, newVal
  
  Select evType
    Case #PB_EventType_MouseEnter
      gFluentSliders(key)\hovered = #True
      DrawFluentSlider(gadget)
    Case #PB_EventType_MouseLeave
      gFluentSliders(key)\hovered = #False
      gFluentSliders(key)\dragging = #False
      DrawFluentSlider(gadget)
    Case #PB_EventType_LeftButtonDown
      gFluentSliders(key)\dragging = #True
      mx = DesktopUnscaledX(GetGadgetAttribute(gadget, #PB_Canvas_MouseX))
      ratio = (mx - padX) / trackW
      If ratio < 0.0 : ratio = 0.0 : EndIf
      If ratio > 1.0 : ratio = 1.0 : EndIf
      newVal = gFluentSliders(key)\minVal + Int(Round(ratio * (gFluentSliders()\maxVal - gFluentSliders()\minVal), #PB_Round_Nearest))
      If newVal <> gFluentSliders(key)\value
        gFluentSliders(key)\value = newVal
        DrawFluentSlider(gadget)
        ProcedureReturn #True
      EndIf
      DrawFluentSlider(gadget)
    Case #PB_EventType_MouseMove
      If gFluentSliders(key)\dragging
        mx = DesktopUnscaledX(GetGadgetAttribute(gadget, #PB_Canvas_MouseX))
        ratio = (mx - padX) / trackW
        If ratio < 0.0 : ratio = 0.0 : EndIf
        If ratio > 1.0 : ratio = 1.0 : EndIf
        newVal = gFluentSliders(key)\minVal + Int(Round(ratio * (gFluentSliders(key)\maxVal - gFluentSliders(key)\minVal), #PB_Round_Nearest))
        If newVal <> gFluentSliders(key)\value
          gFluentSliders(key)\value = newVal
          DrawFluentSlider(gadget)
          ProcedureReturn #True
        EndIf
      EndIf
    Case #PB_EventType_LeftButtonUp
      gFluentSliders(key)\dragging = #False
      DrawFluentSlider(gadget)
  EndSelect
  ProcedureReturn #False
EndProcedure

; =====================================================================
; Fluent Table (CanvasGadget + VectorDrawing, Stitch Pixel-Perfect)
; =====================================================================
Procedure DrawFluentTable(gadget)
  If Not IsGadget(gadget) : ProcedureReturn : EndIf
  Protected key.s = Str(gadget)
  If Not FindMapElement(gFluentTables(), key) : ProcedureReturn : EndIf
  
  Protected w = GadgetWidth(gadget)
  Protected h = GadgetHeight(gadget)
  If w <= 0 Or h <= 0 : ProcedureReturn : EndIf
  Protected hdrH = gFluentTables()\headerHeight
  Protected rowH = gFluentTables()\rowHeight
  Protected w0 = gFluentTables()\w0
  Protected w2 = gFluentTables()\w2
  Protected w1 = w - w0 - w2 - 12
  Protected totalRows = ListSize(gFluentTables()\rows())
  Protected visibleRows = (h - hdrH - 2) / rowH
  Protected idx = 0, y.d, rowBg, idxCol, idxStr.s
  
  If gFluentTables()\scrollOffset < 0 : gFluentTables()\scrollOffset = 0 : EndIf
  If totalRows > visibleRows And gFluentTables()\scrollOffset > totalRows - visibleRows
    gFluentTables()\scrollOffset = totalRows - visibleRows
  EndIf
  If totalRows <= visibleRows : gFluentTables()\scrollOffset = 0 : EndIf
  
  Protected pw, ph
  GetCanvasPixelSize(gadget, @pw, @ph)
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
    
    ; Header bar
    AddRoundRectPath(0.5, 0.5, w - 1, hdrH, 6)
    VectorSourceColor(VCol(gColSurfaceSub))
    FillPath()
    
    ; Header divider
    VectorSourceColor(VCol(gColBorder))
    AddPathBox(1, hdrH, w - 2, 1)
    FillPath()
    
    ; Rows backgrounds
    y = hdrH + 1
    ForEach gFluentTables()\rows()
      If idx >= gFluentTables()\scrollOffset And y + rowH <= h - 1
        If idx = gFluentTables()\selected
          rowBg = gColSurfaceAct
        ElseIf idx = gFluentTables()\hoverRow
          rowBg = gColSurfaceHover
        ElseIf idx % 2 = 1
          rowBg = gColSurfaceSub
        Else
          rowBg = gColSurface
        EndIf
        
        VectorSourceColor(VCol(rowBg))
        AddPathBox(1, y, w - 2, rowH)
        FillPath()
        
        VectorSourceColor(VCol(gColBorder))
        AddPathBox(1, y + rowH - 1, w - 2, 1)
        FillPath()
        
        y + rowH
      EndIf
      idx + 1
    Next
    
    ; Scrollbar indicator if needed
    If totalRows > visibleRows
      Protected sbH.d = (h - hdrH - 8) * (visibleRows * 1.0 / totalRows)
      If sbH < 20 : sbH = 20 : EndIf
      Protected sbY.d = hdrH + 4 + ((h - hdrH - 8 - sbH) * gFluentTables()\scrollOffset / (totalRows - visibleRows))
      AddRoundRectPath(w - 6, sbY, 4, sbH, 2)
      VectorSourceColor(VCol(gColBorderStrong))
      FillPath()
    EndIf
    
    ; Outer rounded border
    AddRoundRectPath(0.5, 0.5, w - 1, h - 1, 6)
    VectorSourceColor(VCol(gColBorder))
    StrokePath(1)
    
    StopVectorDrawing()
  EndIf
  
  If StartDrawing(ImageOutput(buf))
    DrawingMode(#PB_2DDrawing_Transparent)
    DrawingFont(FontID(gFontBodySm))
    Protected pHdrH = DesktopScaledY(hdrH)
    Protected pRowH = DesktopScaledY(rowH)
    Protected thHdr = TextHeight(gFluentTables()\h0)
    DrawText(DesktopScaledX(12), (pHdrH - thHdr) / 2, gFluentTables()\h0, gColTextMuted)
    DrawText(DesktopScaledX(12 + w0), (pHdrH - thHdr) / 2, gFluentTables()\h1, gColTextMuted)
    Protected h2w = TextWidth(gFluentTables()\h2)
    DrawText(pw - DesktopScaledX(14) - h2w, (pHdrH - thHdr) / 2, gFluentTables()\h2, gColTextMuted)
    
    idx = 0
    y = hdrH + 1
    ForEach gFluentTables()\rows()
      If idx >= gFluentTables()\scrollOffset And y + rowH <= h - 1
        Protected py = DesktopScaledY(Int(y))
        If idx = gFluentTables()\selected : idxCol = gColPrimary : Else : idxCol = gColTextMuted : EndIf
        idxStr = gFluentTables()\rows()\col0
        If Len(idxStr) = 1 : idxStr = "0" + idxStr : EndIf
        DrawingFont(FontID(gFontMono))
        DrawText(DesktopScaledX(12), py + (pRowH - TextHeight(idxStr)) / 2, idxStr, idxCol)
        
        DrawingFont(FontID(gFontBody))
        DrawText(DesktopScaledX(12 + w0), py + (pRowH - TextHeight(gFluentTables()\rows()\col1)) / 2, gFluentTables()\rows()\col1, gColText)
        
        DrawingFont(FontID(gFontMono))
        Protected c2w = TextWidth(gFluentTables()\rows()\col2)
        DrawText(pw - DesktopScaledX(14) - c2w, py + (pRowH - TextHeight(gFluentTables()\rows()\col2)) / 2, gFluentTables()\rows()\col2, gColTextMuted)
        
        y + rowH
      EndIf
      idx + 1
    Next
    StopDrawing()
  EndIf
  
  If StartDrawing(CanvasOutput(gadget))
    DrawImage(ImageID(buf), 0, 0)
    StopDrawing()
  EndIf
  FreeImage(buf)
EndProcedure

Procedure CreateFluentTable(gadget, x, y, w, h, h0.s, w0, h1.s, h2.s, w2)
  CanvasGadget(gadget, x, y, w, h)
  Protected key.s = Str(gadget)
  gFluentTables(key)\h0 = h0
  gFluentTables(key)\h1 = h1
  gFluentTables(key)\h2 = h2
  gFluentTables(key)\w0 = w0
  gFluentTables(key)\w2 = w2
  gFluentTables(key)\selected = -1
  gFluentTables(key)\hoverRow = -1
  gFluentTables(key)\scrollOffset = 0
  gFluentTables(key)\rowHeight = 32
  gFluentTables(key)\headerHeight = 30
  DrawFluentTable(gadget)
EndProcedure

Procedure FluentTableClear(gadget)
  Protected key.s = Str(gadget)
  If FindMapElement(gFluentTables(), key)
    ClearList(gFluentTables()\rows())
    gFluentTables()\selected = -1
    gFluentTables()\hoverRow = -1
    gFluentTables()\scrollOffset = 0
    DrawFluentTable(gadget)
  EndIf
EndProcedure

Procedure FluentTableAddRow(gadget, col0.s, col1.s, col2.s)
  Protected key.s = Str(gadget)
  If FindMapElement(gFluentTables(), key)
    LastElement(gFluentTables()\rows())
    AddElement(gFluentTables()\rows())
    gFluentTables()\rows()\col0 = col0
    gFluentTables()\rows()\col1 = col1
    gFluentTables()\rows()\col2 = col2
  EndIf
EndProcedure

Procedure FluentTableSetCell(gadget, rowIdx, colIdx, text.s)
  Protected key.s = Str(gadget)
  If FindMapElement(gFluentTables(), key)
    If rowIdx >= 0 And rowIdx < ListSize(gFluentTables()\rows())
      SelectElement(gFluentTables()\rows(), rowIdx)
      Select colIdx
        Case 0 : gFluentTables()\rows()\col0 = text
        Case 1 : gFluentTables()\rows()\col1 = text
        Case 2 : gFluentTables()\rows()\col2 = text
      EndSelect
      DrawFluentTable(gadget)
    EndIf
  EndIf
EndProcedure

Procedure FluentTableGetSelected(gadget)
  Protected key.s = Str(gadget)
  If FindMapElement(gFluentTables(), key)
    ProcedureReturn gFluentTables()\selected
  EndIf
  ProcedureReturn -1
EndProcedure

Procedure FluentTableSetSelected(gadget, rowIdx)
  Protected key.s = Str(gadget)
  If FindMapElement(gFluentTables(), key)
    Protected total = ListSize(gFluentTables()\rows())
    If rowIdx >= 0 And rowIdx < total
      gFluentTables()\selected = rowIdx
      Protected visibleRows = (GadgetHeight(gadget) - gFluentTables()\headerHeight - 2) / gFluentTables()\rowHeight
      If rowIdx < gFluentTables()\scrollOffset
        gFluentTables()\scrollOffset = rowIdx
      ElseIf rowIdx >= gFluentTables()\scrollOffset + visibleRows
        gFluentTables()\scrollOffset = rowIdx - visibleRows + 1
      EndIf
    Else
      gFluentTables()\selected = -1
    EndIf
    DrawFluentTable(gadget)
  EndIf
EndProcedure

Procedure HandleFluentTableEvent(gadget, evType)
  Protected key.s = Str(gadget)
  If Not FindMapElement(gFluentTables(), key) : ProcedureReturn : EndIf
  Protected my = DesktopUnscaledY(GetGadgetAttribute(gadget, #PB_Canvas_MouseY))
  Protected hdrH = gFluentTables()\headerHeight
  Protected rowH = gFluentTables()\rowHeight
  Protected total = ListSize(gFluentTables()\rows())
  Protected hit = -1
  
  If my > hdrH
    hit = gFluentTables()\scrollOffset + (my - hdrH - 1) / rowH
    If hit < 0 Or hit >= total : hit = -1 : EndIf
  EndIf
  
  Select evType
    Case #PB_EventType_MouseMove
      If hit <> gFluentTables()\hoverRow
        gFluentTables()\hoverRow = hit
        DrawFluentTable(gadget)
      EndIf
    Case #PB_EventType_MouseLeave
      If gFluentTables()\hoverRow <> -1
        gFluentTables()\hoverRow = -1
        DrawFluentTable(gadget)
      EndIf
    Case #PB_EventType_LeftClick
      If hit >= 0
        gFluentTables()\selected = hit
        DrawFluentTable(gadget)
      EndIf
    Case #PB_EventType_MouseWheel
      Protected delta = GetGadgetAttribute(gadget, #PB_Canvas_WheelDelta)
      gFluentTables()\scrollOffset - delta
      DrawFluentTable(gadget)
  EndSelect
EndProcedure

; =====================================================================
; Fluent Progress Bar (Slim 6px pill: #E2E8F0 track, #2563EB fill)
; =====================================================================
Procedure DrawFluentProgress(gadget)
  If Not IsGadget(gadget) : ProcedureReturn : EndIf
  Protected key.s = Str(gadget)
  If Not FindMapElement(gFluentProgs(), key) : ProcedureReturn : EndIf
  
  Protected w = GadgetWidth(gadget)
  Protected h = GadgetHeight(gadget)
  Protected val = gFluentProgs()\value
  If val < 0 : val = 0 : EndIf
  If val > 100 : val = 100 : EndIf
  Protected fillW.d = (w * val) / 100.0
  
  Protected pw, ph
  GetCanvasPixelSize(gadget, @pw, @ph)
  If StartVectorDrawing(CanvasVectorOutput(gadget))
    VectorSourceColor(VCol(gFluentProgs()\parentBg))
    AddPathBox(0, 0, pw, ph)
    FillPath()
    ScaleCoordinates(pw / (w * 1.0), ph / (h * 1.0))
    VectorSourceColor(VCol(gFluentProgs()\parentBg))
    AddPathBox(0, 0, w, h)
    FillPath()
    
    AddRoundRectPath(0, 0, w, h, h / 2.0)
    VectorSourceColor(VCol(gColBorder))
    FillPath()
    
    If fillW > 0
      If fillW < h : fillW = h : EndIf
      AddRoundRectPath(0, 0, fillW, h, h / 2.0)
      VectorSourceColor(VCol(gColPrimary))
      FillPath()
    EndIf
    StopVectorDrawing()
  EndIf
EndProcedure

Procedure CreateFluentProgress(gadget, x, y, w, h, parentBg = -1)
  CanvasGadget(gadget, x, y, w, h)
  Protected key.s = Str(gadget)
  gFluentProgs(key)\value = 0
  If parentBg = -1 : gFluentProgs(key)\parentBg = gColCanvas : Else : gFluentProgs(key)\parentBg = parentBg : EndIf
  DrawFluentProgress(gadget)
EndProcedure

; =====================================================================
; Unified State Getters/Setters for Fluent CheckBoxes, Sliders & Progress
; =====================================================================
Procedure GetFluentState(gadget)
  Protected key.s = Str(gadget)
  If FindMapElement(gFluentChecks(), key)
    If gFluentChecks()\checked : ProcedureReturn #PB_Checkbox_Checked : Else : ProcedureReturn #PB_Checkbox_Unchecked : EndIf
  ElseIf FindMapElement(gFluentSliders(), key)
    ProcedureReturn gFluentSliders()\value
  ElseIf FindMapElement(gFluentProgs(), key)
    ProcedureReturn gFluentProgs()\value
  EndIf
  ProcedureReturn GetGadgetState(gadget)
EndProcedure

Procedure SetFluentState(gadget, val)
  Protected key.s = Str(gadget)
  If FindMapElement(gFluentChecks(), key)
    gFluentChecks()\checked = Bool(val = #PB_Checkbox_Checked Or val = 1)
    DrawFluentCheckBox(gadget)
  ElseIf FindMapElement(gFluentSliders(), key)
    If val < gFluentSliders()\minVal : val = gFluentSliders()\minVal : EndIf
    If val > gFluentSliders()\maxVal : val = gFluentSliders()\maxVal : EndIf
    gFluentSliders()\value = val
    DrawFluentSlider(gadget)
  ElseIf FindMapElement(gFluentProgs(), key)
    If val < 0 : val = 0 : EndIf
    If val > 100 : val = 100 : EndIf
    gFluentProgs()\value = val
    DrawFluentProgress(gadget)
  Else
    SetGadgetState(gadget, val)
  EndIf
EndProcedure

; =====================================================================
; Fluent InfoBar (Subtle rounded bar + blue info icon + metadata text)
; =====================================================================
Procedure DrawFluentInfoBar(gadget)
  If Not IsGadget(gadget) : ProcedureReturn : EndIf
  Protected key.s = Str(gadget)
  If Not FindMapElement(gFluentInfoBars(), key) : ProcedureReturn : EndIf
  
  Protected w = GadgetWidth(gadget)
  Protected h = GadgetHeight(gadget)
  If w <= 0 Or h <= 0 : ProcedureReturn : EndIf
  Protected txt.s = gFluentInfoBars()\text
  Protected cx.d = 14.0
  Protected cy.d = h / 2.0
  
  Protected pw, ph
  GetCanvasPixelSize(gadget, @pw, @ph)
  Protected buf = CreateImage(#PB_Any, pw, ph, 24, gFluentInfoBars()\parentBg)
  If Not buf : ProcedureReturn : EndIf
  
  If StartVectorDrawing(ImageVectorOutput(buf))
    VectorSourceColor(VCol(gFluentInfoBars()\parentBg))
    AddPathBox(0, 0, pw, ph)
    FillPath()
    ScaleCoordinates(pw / (w * 1.0), ph / (h * 1.0))
    VectorSourceColor(VCol(gFluentInfoBars()\parentBg))
    AddPathBox(0, 0, w, h)
    FillPath()
    
    AddRoundRectPath(0.5, 0.5, w - 1, h - 1, 5)
    VectorSourceColor(VCol(gColSurfaceSub))
    FillPath(#PB_Path_Preserve)
    VectorSourceColor(VCol(gColBorder))
    StrokePath(1)
    
    If txt <> ""
      ; Blue info icon (circle + i)
      AddPathCircle(cx, cy, 5.5)
      VectorSourceColor(VCol(gColPrimary))
      StrokePath(1.3)
      
      AddPathCircle(cx, cy - 2.3, 0.9)
      VectorSourceColor(VCol(gColPrimary))
      FillPath()
      
      MovePathCursor(cx, cy - 0.3)
      AddPathLine(cx, cy + 3.0)
      VectorSourceColor(VCol(gColPrimary))
      StrokePath(1.3)
    EndIf
    StopVectorDrawing()
  EndIf
  
  If txt <> ""
    If StartDrawing(ImageOutput(buf))
      DrawingMode(#PB_2DDrawing_Transparent)
      DrawingFont(FontID(gFontBodySm))
      Protected ty = (ph - TextHeight(txt)) / 2
      DrawText(DesktopScaledX(26), ty, txt, gColTextMuted)
      StopDrawing()
    EndIf
  EndIf
  
  If StartDrawing(CanvasOutput(gadget))
    DrawImage(ImageID(buf), 0, 0)
    StopDrawing()
  EndIf
  FreeImage(buf)
EndProcedure

Procedure CreateFluentInfoBar(gadget, x, y, w, h, text.s = "", parentBg = -1)
  CanvasGadget(gadget, x, y, w, h)
  Protected key.s = Str(gadget)
  gFluentInfoBars(key)\text = text
  If parentBg = -1 : gFluentInfoBars(key)\parentBg = gColSurface : Else : gFluentInfoBars(key)\parentBg = parentBg : EndIf
  DrawFluentInfoBar(gadget)
EndProcedure

Procedure SetFluentInfoText(gadget, text.s)
  Protected key.s = Str(gadget)
  If FindMapElement(gFluentInfoBars(), key)
    gFluentInfoBars()\text = text
    DrawFluentInfoBar(gadget)
  ElseIf IsGadget(gadget)
    SetGadgetText(gadget, text)
  EndIf
EndProcedure

; =====================================================================
; Responsive Resize Helpers for Custom Fluent Gadgets
; =====================================================================
Procedure ResizeFluentButton(gadget, x, y, w, h)
  If IsGadget(gadget)
    ResizeGadget(gadget, x, y, w, h)
    DrawFluentButton(gadget)
  EndIf
EndProcedure

Procedure ResizeFluentCheckBox(gadget, x, y, w, h)
  If IsGadget(gadget)
    ResizeGadget(gadget, x, y, w, h)
    DrawFluentCheckBox(gadget)
  EndIf
EndProcedure

Procedure ResizeFluentSlider(gadget, x, y, w, h)
  If IsGadget(gadget)
    ResizeGadget(gadget, x, y, w, h)
    DrawFluentSlider(gadget)
  EndIf
EndProcedure

Procedure ResizeFluentTable(gadget, x, y, w, h)
  If IsGadget(gadget)
    ResizeGadget(gadget, x, y, w, h)
    DrawFluentTable(gadget)
  EndIf
EndProcedure

Procedure ResizeFluentProgress(gadget, x, y, w, h)
  If IsGadget(gadget)
    ResizeGadget(gadget, x, y, w, h)
    DrawFluentProgress(gadget)
  EndIf
EndProcedure

Procedure ResizeFluentInfoBar(gadget, x, y, w, h)
  If IsGadget(gadget)
    ResizeGadget(gadget, x, y, w, h)
    DrawFluentInfoBar(gadget)
  EndIf
EndProcedure
