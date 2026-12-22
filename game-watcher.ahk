#Requires AutoHotkey v2.0

; ============================================================
; GameWatcher
; Detects games via a shell hook + heuristic scoring, and fires
; activate / deactivate / close callbacks. No third-party libs.
;
; Ini overrides (section [Games]):  exeName=1  -> always a game
;                                   exeName=0  -> never a game
; Auto-detected games are saved as exeName=1 so later launches
; are recognized instantly.
; ============================================================
class GameWatcher {
    ; ---- Public properties ----
    threshold := 3              ; minimum score to count as a game
    classifyDelay := 1000       ; ms to wait before scoring a newly activated window
    autoSave := true            ; persist auto-detected games to the ini
    iniPath := ""

    ; Global callbacks, each called as fn(hwnd, exeName)
    onActivated := ""
    onDeactivated := ""
    onClosed := ""

    ; ---- State ----
    activeGame := 0
    gameWindows := Map()        ; hwnd -> exe name
    ignoredExes := Map()        ; exe name -> 1
    handlers := Map()           ; exe name -> { onActive, onInactive, onClose }
    running := false
    shellMsg := 0
    msgHandler := ""

    __New(iniPath := "", threshold := 3) {
        this.iniPath := iniPath
        this.threshold := threshold
        this.ignoredExes.CaseSense := "Off"
        this.handlers.CaseSense := "Off"
        for exeName in ["chrome.exe", "msedge.exe", "firefox.exe", "vlc.exe", "mpv.exe", "explorer.exe"]
            this.ignoredExes[exeName] := 1
        this.msgHandler := ObjBindMethod(this, "OnShellMessage")
    }

    ; ---------- Lifecycle ----------
    Start() {
        if (this.running)
            return
        Persistent()
        DllCall("RegisterShellHookWindow", "Ptr", A_ScriptHwnd)
        this.shellMsg := DllCall("RegisterWindowMessage", "Str", "SHELLHOOK")
        OnMessage(this.shellMsg, this.msgHandler)
        this.running := true
    }

    Stop() {
        if (!this.running)
            return
        OnMessage(this.shellMsg, this.msgHandler, 0)
        DllCall("DeregisterShellHookWindow", "Ptr", A_ScriptHwnd)
        this.running := false
    }

    ; ---------- Configuration ----------
    AddHandler(exeName, onActive := "", onInactive := "", onClose := "") {
        this.handlers[exeName] := { onActive: onActive, onInactive: onInactive, onClose: onClose }
    }

    IgnoreExe(exeName) {
        this.ignoredExes[exeName] := 1
    }

    MarkAsGame(exeName) {
        this.WriteOverride(exeName, 1)
    }

    MarkAsNotGame(exeName) {
        this.WriteOverride(exeName, 0)
    }

    IsGameWindow(hwnd) {
        return this.gameWindows.Has(hwnd)
    }

    ; ---------- Shell hook ----------
    OnShellMessage(wParam, lParam, *) {
        static hShellWindowDestroyed := 2, hShellWindowActivated := 4, hShellRudeAppActivate := 0x8004

        if (wParam = hShellWindowActivated || wParam = hShellRudeAppActivate)
            this.HandleActivated(lParam)
        else if (wParam = hShellWindowDestroyed)
            this.HandleDestroyed(lParam)
    }

    HandleActivated(hwnd) {
        if (this.activeGame && hwnd != this.activeGame) {
            prevGame := this.activeGame
            this.activeGame := 0
            this.FireDeactivated(prevGame)
        }
        if (!hwnd)
            return

        if (this.gameWindows.Has(hwnd)) {
            this.activeGame := hwnd
            this.FireActivated(hwnd)
            return
        }

        exeName := GameWatcher.GetExeName(hwnd)
        if (exeName = "" || this.ignoredExes.Has(exeName))
            return

        override := this.ReadOverride(exeName)
        if (override = "0")
            return
        if (override = "1") {
            this.RegisterGame(hwnd, exeName, false)
            return
        }

        ; Unknown exe: give it a moment to finish going borderless/fullscreen
        SetTimer(this.ClassifyAndActivate.Bind(this, hwnd), -this.classifyDelay)
    }

    HandleDestroyed(hwnd) {
        if (!this.gameWindows.Has(hwnd))
            return
        exeName := this.gameWindows[hwnd]
        this.gameWindows.Delete(hwnd)
        if (this.activeGame = hwnd)
            this.activeGame := 0
        this.FireClosed(hwnd, exeName)
    }

    ; ---------- Classification ----------
    ClassifyAndActivate(hwnd) {
        if (!WinExist(hwnd) || !WinActive(hwnd))
            return
        exeName := GameWatcher.GetExeName(hwnd)
        if (exeName = "")
            return
        if (this.ScoreGame(hwnd) >= this.threshold)
            this.RegisterGame(hwnd, exeName, this.autoSave)
    }

    RegisterGame(hwnd, exeName, save) {
        this.gameWindows[hwnd] := exeName
        this.activeGame := hwnd
        if (save)
            this.WriteOverride(exeName, 1)
        this.FireActivated(hwnd)
    }

    ScoreGame(hwnd) {
        exeName := GameWatcher.GetExeName(hwnd)
        if (exeName = "" || this.ignoredExes.Has(exeName))
            return 0

        score := 0
        if (GameWatcher.IsBorderlessFullscreen(hwnd))
            score += 2

        try exePath := WinGetProcessPath(hwnd)
        catch
            exePath := ""
        if (InStr(exePath, "\steamapps\common\"))
            score += 3

        modules := GameWatcher.GetLoadedModules(WinGetPID(hwnd))
        for dllName in ["d3d9.dll", "d3d11.dll", "d3d12.dll", "vulkan-1.dll"] {
            if (modules.Has(dllName)) {
                score += 1
                break
            }
        }
        for dllName in ["steam_api64.dll", "steam_api.dll", "unityplayer.dll", "xinput1_4.dll", "xinput9_1_0.dll", "gameoverlayrenderer64.dll", "eossdk-win64-shipping.dll", "openvr_api.dll"] {
            if (modules.Has(dllName)) {
                score += 2
                break
            }
        }
        return score
    }

    ; ---------- Event dispatch ----------
    FireActivated(hwnd) {
        exeName := this.gameWindows.Get(hwnd, "")
        if (this.handlers.Has(exeName) && this.handlers[exeName].onActive)
            this.handlers[exeName].onActive.Call(hwnd, exeName)
        if (this.onActivated)
            this.onActivated.Call(hwnd, exeName)
    }

    FireDeactivated(hwnd) {
        exeName := this.gameWindows.Get(hwnd, "")
        if (this.handlers.Has(exeName) && this.handlers[exeName].onInactive)
            this.handlers[exeName].onInactive.Call(hwnd, exeName)
        if (this.onDeactivated)
            this.onDeactivated.Call(hwnd, exeName)
    }

    FireClosed(hwnd, exeName) {
        if (this.handlers.Has(exeName) && this.handlers[exeName].onClose)
            this.handlers[exeName].onClose.Call(hwnd, exeName)
        if (this.onClosed)
            this.onClosed.Call(hwnd, exeName)
    }

    ; ---------- Ini persistence ----------
    ReadOverride(exeName) {
        if (this.iniPath = "")
            return ""
        return IniRead(this.iniPath, "Games", exeName, "")
    }

    WriteOverride(exeName, value) {
        if (this.iniPath != "")
            IniWrite(value, this.iniPath, "Games", exeName)
    }

    ; ---------- Static helpers ----------
    static GetExeName(hwnd) {
        try return WinGetProcessName(hwnd)
        catch
            return ""
    }

    static IsBorderlessFullscreen(hwnd) {
        if (WinGetStyle(hwnd) & 0xC00000)   ; WS_CAPTION
            return false
        hMonitor := DllCall("MonitorFromWindow", "Ptr", hwnd, "UInt", 2, "Ptr")
        monitorInfo := Buffer(40, 0)
        NumPut("UInt", 40, monitorInfo)
        DllCall("GetMonitorInfo", "Ptr", hMonitor, "Ptr", monitorInfo)
        monLeft := NumGet(monitorInfo, 4, "Int"), monTop := NumGet(monitorInfo, 8, "Int")
        monRight := NumGet(monitorInfo, 12, "Int"), monBottom := NumGet(monitorInfo, 16, "Int")
        WinGetPos(&winX, &winY, &winW, &winH, hwnd)
        return winX = monLeft && winY = monTop && winW = monRight - monLeft && winH = monBottom - monTop
    }

    static GetLoadedModules(pid) {
        moduleNames := Map()
        moduleNames.CaseSense := "Off"
        hProcess := DllCall("OpenProcess", "UInt", 0x0410, "Int", false, "UInt", pid, "Ptr") ; QUERY_INFORMATION | VM_READ
        if (!hProcess)
            return moduleNames   ; anti-cheat protected processes often deny this
        bytesNeeded := 0
        DllCall("psapi\EnumProcessModulesEx", "Ptr", hProcess, "Ptr", 0, "UInt", 0, "UInt*", &bytesNeeded, "UInt", 3)
        if (bytesNeeded) {
            moduleBuf := Buffer(bytesNeeded)
            DllCall("psapi\EnumProcessModulesEx", "Ptr", hProcess, "Ptr", moduleBuf, "UInt", bytesNeeded, "UInt*", &bytesNeeded, "UInt", 3)
            nameBuf := Buffer(520)
            Loop bytesNeeded // A_PtrSize {
                hModule := NumGet(moduleBuf, (A_Index - 1) * A_PtrSize, "Ptr")
                nameLen := DllCall("psapi\GetModuleBaseNameW", "Ptr", hProcess, "Ptr", hModule, "Ptr", nameBuf, "UInt", 260)
                if (nameLen)
                    moduleNames[StrGet(nameBuf, nameLen)] := true
            }
        }
        DllCall("CloseHandle", "Ptr", hProcess)
        return moduleNames
    }
}

; ============================================================
; Example usage
; ============================================================
gameWatcher := GameWatcher(A_ScriptDir "\games.ini")

gameWatcher.onActivated := (hwnd, exeName) => ToolTip(exeName " active")
gameWatcher.onDeactivated := (hwnd, exeName) => ToolTip(exeName " inactive (show PiP here)")
gameWatcher.onClosed := (hwnd, exeName) => ToolTip()

; Per-game handlers (replaces the third-party library registrations)
gameWatcher.AddHandler("eldenring.exe"
    , (hwnd, exeName) => ToolTip("Elden Ring active")
    , (hwnd, exeName) => ToolTip("Elden Ring inactive")
    , (hwnd, exeName) => ToolTip())

gameWatcher.IgnoreExe("obs64.exe")
gameWatcher.Start()
