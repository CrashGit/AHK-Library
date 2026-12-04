#Requires AutoHotkey v2.0-a


;============================================================================================
; @WindowPreview
;============================================================================================
/**
 * Live window previews using DWM thumbnails.
 *
 * DWM draws the thumbnail on top of the destination window; it is not part of that window's own graphics.
 * Anything you draw over the same area afterwards (GDI+, controls, etc.) will be covered by the preview.
 *
 * Wherever a window is expected, you can pass either an hwnd or an object with an Hwnd property (e.g. a Gui or a Gui.Control).
 *
 * The area the preview is fitted into is saved on the object (x, y, width, height, padding). Values passed to __New() or Show() are saved,
 * and any that were never set default to the destination window's client area. Set a property to '' to go back to its default.
 *
 * @example
 * myGui := Gui()
 * myGui.Show('w400 h300')
 *
 * preview := WindowPreview(myGui)                 ; fills the whole client area of myGui
 * status := preview.Show(WinExist('A'))           ; shows a preview of the active window
 * if status != 'ok' {
 *     ; 'closed', 'minimized', or 'failed' - draw your own placeholder here
 * }
 *
 * preview.Show(WinExist('ahk_exe notepad.exe'))   ; same area, different window
 * preview.Show(WinExist('A'), 10, 10, 200, 150, 8)   ; passing an area saves it for later calls
 * preview.Show(WinExist('A'))                       ; still uses the 200x150 area
 *
 * preview.Destroy()
 */
class WindowPreview {
    /**
     * @param {Integer|Object} destination the window the previews are drawn onto. It must belong to the calling process
     * @param {Integer} x          left of the area, in the destination window's client coordinates. Default: 0
     * @param {Integer} y          top of the area, in the destination window's client coordinates. Default: 0
     * @param {Integer} width      width of the area. Default: width of the destination's client area
     * @param {Integer} height     height of the area. Default: height of the destination's client area
     * @param {Integer} padding    space to leave free on every side of the area
     */
    __New(destination, x?, y?, width?, height?, padding := 0) {
        this.destinationHwnd := this.__GetHwnd(destination)

        this.x       := x ?? ''
        this.y       := y ?? ''
        this.width   := width ?? ''
        this.height  := height ?? ''
        this.padding := padding

        this._thumbnail := 0
        this._sourceHwnd := 0
        this._props := Buffer(48, 0)    ; DWM_THUMBNAIL_PROPERTIES
    }

    __Delete() {
        this.Destroy()
    }

    isActive    => this._thumbnail != 0
    sourceHwnd  => this._sourceHwnd

    /**
     * Fits a live preview of a window inside the area. The aspect ratio is kept and the preview is centered.
     * Calling this again with the same window only updates the position and size of the existing preview.
     * Any area values passed here are saved, so they're reused by later calls.
     *
     * @param {Integer|Object} source the window to preview
     * @param {Integer} x          see __New()
     * @param {Integer} y          see __New()
     * @param {Integer} width      see __New()
     * @param {Integer} height     see __New()
     * @param {Integer} padding    see __New()
     * @returns {String} one of:
     *   'ok'        - preview is showing
     *   'closed'    - the window no longer exists
     *   'minimized' - the window is minimized, so there is nothing useful to preview
     *   'failed'    - the preview couldn't be created or updated
     */
    Show(source, x?, y?, width?, height?, padding?) {
        static DWM_TNP_RECTDESTINATION := 0x1,
               DWM_TNP_RECTSOURCE      := 0x2,
               DWM_TNP_OPACITY         := 0x4,
               DWM_TNP_VISIBLE         := 0x8

        if IsSet(x) {
            this.x := x
        }
        if IsSet(y) {
            this.y := y
        }
        if IsSet(width) {
            this.width := width
        }
        if IsSet(height) {
            this.height := height
        }
        if IsSet(padding) {
            this.padding := padding
        }

        sourceHwnd := this.__GetHwnd(source)

        if !WinExist(sourceHwnd) {
            this.Destroy()
            return 'closed'
        }

        ; if window is minimized, the live preview is a shortened but enlarged version of the toolbar which is not what we want
        if WinGetMinMax(sourceHwnd) = -1 {
            this.Destroy()
            return 'minimized'
        }

        ; check if different window is trying to be shown than previous window
        if this._sourceHwnd != sourceHwnd {
            this.Destroy()

            if !this.__Register(sourceHwnd) {
                return 'failed'
            }
        }

        try WinGetPos(,, &winW, &winH, 'ahk_id ' sourceHwnd)   ; get window dimensions for preview
        catch {
            return 'failed'
        }

        ; anything that wasn't set defaults to the destination's client area
        clientRect := Buffer(16)
        DllCall('GetClientRect', 'Ptr', this.destinationHwnd, 'Ptr', clientRect)

        areaX      := this.x      == '' ? 0                                 : this.x
        areaY      := this.y      == '' ? 0                                 : this.y
        areaWidth  := this.width  == '' ? NumGet(clientRect, 8, 'Int')      : this.width
        areaHeight := this.height == '' ? NumGet(clientRect, 12, 'Int')     : this.height

        maxWidth  := areaWidth  - (this.padding * 2)
        maxHeight := areaHeight - (this.padding * 2)

        ; a window can report a zero size (happened when alt-tabbing out of a game) which would be a divide by zero below
        if winW <= 0 || winH <= 0 || maxWidth <= 0 || maxHeight <= 0 {
            return 'failed'
        }

        sourceAspect := winW / winH
        destWidth    := Min(maxWidth,  Round(maxHeight * sourceAspect))
        destHeight   := Min(maxHeight, Round(destWidth / sourceAspect))

        destX := areaX + this.padding + (maxWidth  - destWidth)  / 2
        destY := areaY + this.padding + (maxHeight - destHeight) / 2

        ; DWM_THUMBNAIL_PROPERTIES. every field is written at its own offset because the struct is padded after the BYTE opacity
        NumPut('UInt',  DWM_TNP_RECTDESTINATION | DWM_TNP_RECTSOURCE | DWM_TNP_OPACITY | DWM_TNP_VISIBLE,  this._props, 0)     ; dwFlags
        NumPut('Int',   Floor(destX),                   this._props, 4)     ; rcDestination.left
        NumPut('Int',   Floor(destY),                   this._props, 8)     ; rcDestination.top
        NumPut('Int',   Floor(destX + destWidth),       this._props, 12)    ; rcDestination.right
        NumPut('Int',   Floor(destY + destHeight),      this._props, 16)    ; rcDestination.bottom
        NumPut('Int',   0,                              this._props, 20)    ; rcSource.left
        NumPut('Int',   0,                              this._props, 24)    ; rcSource.top
        NumPut('Int',   winW,                           this._props, 28)    ; rcSource.right
        NumPut('Int',   winH,                           this._props, 32)    ; rcSource.bottom
        NumPut('UChar', 255,                            this._props, 36)    ; opacity
        NumPut('Int',   1,                              this._props, 40)    ; fVisible
        NumPut('Int',   0,                              this._props, 44)    ; fSourceClientAreaOnly (whole window, frame included)

        try {
            result := DllCall('dwmapi\DwmUpdateThumbnailProperties', 'Ptr', this._thumbnail, 'Ptr', this._props)
        } catch {
            return 'failed'
        }

        if result != 0 {
            this.Destroy()  ; the thumbnail is no longer valid, so the next call registers a new one
            return 'failed'
        }

        return 'ok'
    }

    /**
     * Removes the preview (if there is one) from the destination window.
     * The object stays usable; the next call to Show() creates a new preview.
     */
    Destroy() {
        if this._thumbnail {
            DllCall('dwmapi\DwmUnregisterThumbnail', 'Ptr', this._thumbnail)
            this._thumbnail := 0
        }
        this._sourceHwnd := 0
    }

    ; accepts an hwnd or any object with an Hwnd property, like the built-in Win functions do
    __GetHwnd(window) {
        return IsObject(window) ? window.Hwnd : window
    }

    ; returns true if successful
    __Register(sourceHwnd) {
        thumbnail := 0

        try {
            result := DllCall('dwmapi\DwmRegisterThumbnail',
                'Ptr', this.destinationHwnd,
                'Ptr', sourceHwnd,
                'Ptr*', &thumbnail)
        } catch {
            return false
        }

        if result != 0 {
            return false
        }

        this._thumbnail := thumbnail
        this._sourceHwnd := sourceHwnd
        return true
    }
}
