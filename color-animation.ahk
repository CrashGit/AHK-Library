ColorAnim
 · AHK
; ColorAnim: animates the colors of a row of items (letters, labels, anything).
; It never touches a Gui. It calls on_color(item, color) and you apply the color.
;
; QUICK START
;   anim := ColorAnim(ColorAnim.Sweep({colors: 'ffffff', base_color: '4f4f4f'}), {rest: 1000})
;   anim.on_color := (i, color) => letters[i].SetFont('c' color)
;   anim.start(letters.Length)
;   anim.stop('4f4f4f')              ; stops and paints every item that color
;
; ============================================================== REFERENCE
; PLAYER: ColorAnim(effect?, options?)
;   Options (also properties you can set later; changes apply on the next start)
;     effect      what to animate: an effect below, or your own function
;     on_color    (item, color) => ...   called for each item whose color changed
;     interval    ms per frame (30). An effect's own interval wins
;     rest        ms to wait after each full pass (0). Only Sweep has passes
;   Methods
;     start(count)     animate `count` items; restarts if already running
;     stop(color?)     stop; with a color, also paints every item that color
;     is_running       true while animating
;     get_interval()   the ms per frame in use
;     step()           draws one frame (the timer calls this)
;   ColorAnim.rainbow  the default palette, 7 colors
;
; EFFECTS: one options object each, every option optional, every one accepts `interval`
;   colors defaults to ColorAnim.rainbow
;   ColorAnim.Sweep({colors, width, base_color, paint, advance})
;       A band of `width` items (3) moves left to right; the rest stay base_color (ffffff).
;       colors    one color fades from it into base_color. A list reads left to right
;       paint     'band'   colors travel with the band (default)
;                 'letter' each item keeps its own color, colors[item]; the band reveals them
;                 'solid'  the whole band is one color
;       advance   when the palette moves one step
;                 'never' (default) | 'frame' (every tick) | 'pass' (once per trip across)
;   ColorAnim.Cycle({colors, speed, spread})
;       Colors flow left to right in steps. speed: frames per step (1). spread: items per color (1)
;   ColorAnim.Fade({colors, steps, spread})
;       Every item blends through the colors. steps: frames per color (40).
;       spread: frames each item lags the one before it (0 = all together)
;   ColorAnim.Breathing({colors, base_color, period})
;       Every item fades from base_color (000000) up to a color and back. period: frames per breath (170)
;   ColorAnim.Flower({colors, base_color, min_speed, max_speed})
;       Each item fades up and down at its own random speed (2 to 12) and picks a new random
;       color every time it fades out. base_color defaults to 000000
;
; COLOR HELPERS (take 'rrggbb', '#rrggbb' or 0xRRGGBB, return 'RRGGBB')
;   Color.blend(a, b, t)                mix two colors: t 0 gives a, 1 gives b
;   Color.scale(color, amount)          brightness: 0 black, 1 unchanged, above 1 brighter
;   Color.from_hue(hue, sat?, val?)     hue 0-360 (0 red, 120 green, 240 blue); sat, val 0-1 (1)
;   Color.rainbow(n?, sat?, val?)       list of n evenly spaced hues (6)
;   Color.adjust_brightness(color, offset?)   lighter if dark, darker if light (60)
;   Color.luminance(color)              perceived brightness, 0-255
;   Color.norm(color)                   any accepted form to 'RRGGBB'
;   Color.parse(color)                  {r, g, b}
;   Color.hex(r, g, b)                  'RRGGBB'
;
; WRITING YOUR OWN EFFECT
;   Any function (item, frame, count) => color works as an effect.
;     item    1-based position of the item
;     frame   0, 1, 2, ... one step per interval
;     count   how many items there are
;   An effect object can also have these methods:
;     length(count)   frames in one pass. This is what `rest` waits after
;     reset(count)    called by start, for effects that remember things
;   Give it an `interval` property if it should set its own speed.


class ColorAnim {
    interval := 30              ; ms between frames (an effect's own interval wins)
    rest := 0                   ; ms to wait after each full pass (effects with a Length)
    effect := ''
    on_color := (*) => 0

    is_running => this._running

    static rainbow := ['ff0000', 'ff7f00', 'ffff00', '00bc3f', '0068ff', '7a00e5', 'd300c9']

    __New(effect := '', opts := {}) {
        this.effect := effect
        ColorAnim.apply(this, opts)
        this._running := false
        this._frame := 0
        this._count := 0
        this._last := []
        this._tick := ObjBindMethod(this, 'step')
        this._resume := ObjBindMethod(this, 'resume')
    }

    start(count) {
        this.stop()
        if !this.effect
            throw ValueError('Set an effect before calling start', -2)
        this._count := count
        this._frame := 0
        this._last := []
        if HasMethod(this.effect, 'reset')
            this.effect.reset(count)
        this._running := true
        SetTimer(this._tick, this.get_interval())
        this.step()
        return this
    }

    ; stop('4f4f4f') also paints every item that color
    stop(tint?) {
        SetTimer(this._tick, 0)
        SetTimer(this._resume, 0)
        this._running := false
        this._last := []
        if IsSet(tint) {
            tint := Color.norm(tint)
            loop this._count
                (this.on_color)(A_Index, tint)
        }
        return this
    }

    ; Draws one frame. The timer calls this for you.
    step() {
        if !this._running
            return
        this.render()
        this._frame++
        if (this.rest > 0 && HasMethod(this.effect, 'length')) {
            length := this.effect.length(this._count)
            if (length > 0 && Mod(this._frame, length) = 0) {
                SetTimer(this._tick, 0)
                SetTimer(this._resume, -this.rest)
            }
        }
    }

    resume() {
        if !this._running
            return
        SetTimer(this._tick, this.get_interval())
        this.step()
    }

    ; The effect's own interval if it has one, otherwise ours
    get_interval() {
        if (HasProp(this.effect, 'interval') && this.effect.interval != '')
            return this.effect.interval
        return this.interval
    }

    ; Only items whose color changed since the last frame reach on_color
    render() {
        effect := this.effect
        loop this._count {
            tint := Color.norm(effect(A_Index, this._frame, this._count))
            if (this._last.Has(A_Index) && this._last[A_Index] == tint)
                continue
            this._last.Length := Max(this._last.Length, A_Index)
            this._last[A_Index] := tint
            (this.on_color)(A_Index, tint)
        }
    }

    ; ------------------------------------------------------------ helpers

    static apply(obj, opts) {
        for key, value in opts.OwnProps() {
            if !obj.HasOwnProp(key)
                throw ValueError("Unknown option '" key "'", -2)
            obj.%key% := value
        }
    }

    ; wrap(0, 7) = 7, wrap(8, 7) = 1: a 1-based index that loops
    static wrap(i, n) => Mod(Mod(i - 1, n) + n, n) + 1

    ; 0 -> 1 -> 0 as t goes 0 -> 0.5 -> 1
    static triangle(t) => 1 - Abs(2 * t - 1)

    ; ------------------------------------------------------------ effects

    ; A band of `width` items moves left to right, the rest stay `base_color`.
    ;   colors   one color: the band fades from it into base_color (head is brightest).
    ;            several: read left to right across the band.
    ;   paint    'band'   colors travel with the band
    ;            'letter' each item keeps its own color (colors[item]); the band reveals them
    ;            'solid'  the whole band is one color
    ;   advance  'never' | 'frame' | 'pass': when the palette moves along one step
    class Sweep {
        interval := ''          ; ms per frame, overrides the player's (empty = use the player's)
        colors := ColorAnim.rainbow.Clone()
        width := 3
        base_color := 'ffffff'
        paint := 'band'
        advance := 'never'

        __New(opts := {}) {
            ColorAnim.apply(this, opts)
            if !(this.colors is Array)
                this.colors := [this.colors]
            this.paint := StrLower(this.paint)
            this.advance := StrLower(this.advance)
            if !(this.paint ~= '^(band|letter|solid)$')
                throw ValueError("paint must be 'band', 'letter' or 'solid'", -2)
            if !(this.advance ~= '^(never|frame|pass)$')
                throw ValueError("advance must be 'never', 'frame' or 'pass'", -2)
        }

        length(count) => count + this.width

        Call(item, frame, count) {
            length := count + this.width
            k := Mod(frame, length) + 1 - item          ; 0 = head ... width-1 = tail
            if (k < 0 || k >= this.width)
                return this.base_color
            shift := this.advance = 'frame' ? frame
                   : this.advance = 'pass'  ? frame // length
                   : 0
            n := this.colors.Length
            if (this.paint = 'letter')
                return this.colors[ColorAnim.wrap(item + shift, n)]
            if (this.paint = 'solid')
                return this.colors[ColorAnim.wrap(1 + shift, n)]
            if (n = 1)
                return Color.blend(this.colors[1], this.base_color, k / this.width)
            return this.colors[ColorAnim.wrap(1 + shift + (this.width - 1 - k), n)]
        }
    }

    ; Colors flow left to right in hard steps.
    ;   speed    frames per step    spread   items per color
    class Cycle {
        interval := ''          ; ms per frame, overrides the player's (empty = use the player's)
        colors := ColorAnim.rainbow.Clone()
        speed := 1
        spread := 1

        __New(opts := {}) {
            ColorAnim.apply(this, opts)
            if (this.speed < 1 || this.spread < 1)
                throw ValueError('speed and spread must be 1 or more', -2)
        }

        Call(item, frame, count) {
            step := (item - 1) // this.spread - frame // this.speed
            return this.colors[ColorAnim.wrap(1 + step, this.colors.Length)]
        }
    }

    ; Every item blends smoothly through the colors.
    ;   steps    frames per color    spread   frames each item lags the one before (0 = all together)
    class Fade {
        interval := ''          ; ms per frame, overrides the player's (empty = use the player's)
        colors := ColorAnim.rainbow.Clone()
        steps := 40
        spread := 0

        __New(opts := {}) {
            ColorAnim.apply(this, opts)
        }

        Call(item, frame, count) {
            t := (frame + (item - 1) * this.spread) / this.steps
            whole := Floor(t)
            n := this.colors.Length
            return Color.blend(this.colors[ColorAnim.wrap(1 + whole, n)]
                             , this.colors[ColorAnim.wrap(2 + whole, n)], t - whole)
        }
    }

    ; All items fade from base_color up to a color and back, then on to the next color.
    ;   period   frames per breath
    class Breathing {
        interval := ''          ; ms per frame, overrides the player's (empty = use the player's)
        colors := ColorAnim.rainbow.Clone()
        base_color := '000000'
        period := 170

        __New(opts := {}) {
            ColorAnim.apply(this, opts)
        }

        Call(item, frame, count) {
            breath := frame // this.period
            t := Mod(frame, this.period) / this.period
            tint := this.colors[ColorAnim.wrap(1 + breath, this.colors.Length)]
            return Color.blend(this.base_color, tint, ColorAnim.triangle(t))
        }
    }

    ; Every item fades from base_color up to a random color and back at its own random speed,
    ; then picks a new color and speed. (speed = brightness steps per frame, out of 255)
    class Flower {
        interval := ''          ; ms per frame, overrides the player's (empty = use the player's)
        colors := ColorAnim.rainbow.Clone()
        base_color := '000000'
        min_speed := 2
        max_speed := 12

        __New(opts := {}) {
            ColorAnim.apply(this, opts)
            this.reset(0)
        }

        reset(count) {
            this._bright := []
            this._speed := []
            this._color := []
            this._frame := -1
            loop count {
                this._bright.Push(0)
                this._speed.Push(Random(this.min_speed, this.max_speed))
                this._color.Push(this.colors[Random(1, this.colors.Length)])
            }
        }

        Call(item, frame, count) {
            if (this._bright.Length != count)
                this.reset(count)
            if (frame != this._frame) {
                this._frame := frame
                this.advance()
            }
            return Color.blend(this.base_color, this._color[item], this._bright[item] / 255)
        }

        advance() {
            for i, bright in this._bright {
                bright += this._speed[i]
                if (bright >= 255) {
                    bright := 255
                    this._speed[i] := -this._speed[i]
                } else if (bright <= 0) {
                    bright := 0
                    this._speed[i] := Random(this.min_speed, this.max_speed)
                    this._color[i] := this.colors[Random(1, this.colors.Length)]
                }
                this._bright[i] := bright
            }
        }
    }
}

; Color helpers. Everything takes 'rrggbb' or 0xRRGGBB and returns 'RRGGBB'.
class Color {
    static parse(color) {
        if (color is Integer)
            return {r: (color >> 16) & 0xFF, g: (color >> 8) & 0xFF, b: color & 0xFF}
        text := RegExReplace(Trim(color), 'i)^(#|0x)')
        if !RegExMatch(text, '^[0-9A-Fa-f]{6}$')
            throw ValueError("Not a color: '" color "'", -2)
        return {r: Integer('0x' SubStr(text, 1, 2))
              , g: Integer('0x' SubStr(text, 3, 2))
              , b: Integer('0x' SubStr(text, 5, 2))}
    }

    static hex(r, g, b) {
        return Format('{:02X}{:02X}{:02X}'
            , Min(255, Max(0, Round(r))), Min(255, Max(0, Round(g))), Min(255, Max(0, Round(b))))
    }

    ; Any accepted color -> 'RRGGBB'
    static norm(color) {
        if (color is String && RegExMatch(color, '^[0-9A-Fa-f]{6}$'))
            return StrUpper(color)
        rgb := this.parse(color)
        return this.hex(rgb.r, rgb.g, rgb.b)
    }

    ; amount 0 = black, 1 = unchanged, above 1 = brighter
    static scale(color, amount) {
        rgb := this.parse(color)
        return this.hex(rgb.r * amount, rgb.g * amount, rgb.b * amount)
    }

    ; t 0 = a, t 1 = b
    static blend(a, b, t) {
        t := Min(1, Max(0, t))
        x := this.parse(a), y := this.parse(b)
        return this.hex(x.r + (y.r - x.r) * t, x.g + (y.g - x.g) * t, x.b + (y.b - x.b) * t)
    }

    ; hue 0-360 (0 red, 120 green, 240 blue), saturation and value 0-1
    static from_hue(hue, saturation := 1, value := 1) {
        h := Mod(Mod(hue, 360) + 360, 360) / 60
        i := Floor(h)
        f := h - i
        p := value * (1 - saturation)
        q := value * (1 - saturation * f)
        t := value * (1 - saturation * (1 - f))
        switch i {
            case 0: r := value, g := t,     b := p
            case 1: r := q,     g := value, b := p
            case 2: r := p,     g := value, b := t
            case 3: r := p,     g := q,     b := value
            case 4: r := t,     g := p,     b := value
            default: r := value, g := p,    b := q
        }
        return this.hex(r * 255, g * 255, b * 255)
    }

    ; n evenly spaced hues
    static rainbow(n := 6, saturation := 1, value := 1) {
        colors := []
        loop n
            colors.Push(this.from_hue(360 * (A_Index - 1) / n, saturation, value))
        return colors
    }

    static luminance(color) {
        rgb := this.parse(color)
        return rgb.r * 0.299 + rgb.g * 0.587 + rgb.b * 0.114
    }

    ; Lighter if the color is dark, darker if it's light
    static adjust_brightness(color, offset := 60) {
        rgb := this.parse(color)
        sign := this.luminance(color) > 150 ? -1 : 1
        return this.hex(rgb.r + sign * offset, rgb.g + sign * offset, rgb.b + sign * offset)
    }
}
