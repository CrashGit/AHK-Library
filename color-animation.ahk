;   ColorAnim: animates the colors of a row of items, like the letters of a title.
;
; Needs AutoHotkey v2.0, or v2.1 (tested on alpha.41) to import it as a module:
;     #Import "path\to\ColorAnim.ahk" {ColorAnim, Palette}      ; add Color if wanted
;
; QUICK START
; There are two separate ways to use ColorAnim. Pick one; see ITEMS for more on each.
;
; APPROACH 1: let a TextCanvas draw the text (no flicker, no array to build)
;   my_gui := Gui()
;   my_gui.BackColor := '1E1E1E'
;   canvas := TextCanvas(my_gui, 'Hello', 'w300 r1', '1E1E1E', 'FFFFFF')
;   my_gui.Show()
;   anim := ColorAnim(ColorAnim.Sweep, canvas.letters)
;   anim.start()
;   anim.stop()                             ; stops, and gives every letter its own color back
;
; APPROACH 2: color your own Gui controls
;   my_gui := Gui()
;   letters := [my_gui.AddText(, 'A'), my_gui.AddText('x+0', 'B'), my_gui.AddText('x+0', 'C')]
;   my_gui.Show()
;   anim := ColorAnim(ColorAnim.Sweep, letters)
;   anim.start()
;   anim.stop()                             ; stops, and gives every control its own color back
;
; To import TextCanvas as a module, add it to the names: {ColorAnim, Palette, TextCanvas}
;
; ITEMS ======================================================================
; The "items" are the things being colored, given to ColorAnim as an ARRAY. There are two kinds.
;
; 1. A TextCanvas: one control that draws a whole line, without flicker (needs v2.1):
;     canvas := TextCanvas(my_gui, 'Hello', 'w300 r1', '1E1E1E', 'FFFFFF')
;     anim := ColorAnim(ColorAnim.Sweep, canvas.letters)
;     anim.start()
;   TextCanvas(gui, text, position, background, text_color)
;       position     AddText options, such as 'x0 y0 w300 r1'
;       colors       hex, not names
;   It draws one centered line in the Gui's current font. Spaces are not items.
;   canvas.set_text(text, text_color)   new text; while animating, follow with anim.refresh()
;   canvas.ctrl                         the Text control, e.g. to hide it
;
; 2. Gui controls, one Text control per letter, word or label:
;     letters := []
;     for char in StrSplit('Hello')
;         letters.Push(my_gui.AddText(, char))
;     ColorAnim(ColorAnim.Sweep, letters).start()
; Good for separate labels. Each control repaints on its own, so fast effects can flicker,
; especially with BackgroundTrans letters on top of another control.
; Text controls are the intended target. Edit controls work too (the whole text changes color).
; Buttons, checkboxes and radio buttons usually ignore text color while Windows visual styles
; are on, so they won't change.
;
; A letter or control that isn't lit has the color you gave it.
;
; REFERENCE ==================================================================
;   In the signatures below, `name = value` shows an option's default. To set one, write it as an
;   object property: {name: value}. Every option is optional.
;
; PLAYER
;   ColorAnim(effect, controls)
;
;   effect           what to animate:
;                    ColorAnim.Sweep                   the class, for its defaults
;                    ColorAnim.Sweep({band_size: 4})   with your own options
;                    your own function                 see WRITING YOUR OWN EFFECT
;                    Nothing is drawn until start() or show(). Each player works on its own
;                    copy, so one effect can be stored as a setting and given to several
;   controls         the array of items to color (see ITEMS)
;
;   Both are also properties. Changes apply on the next start(), or the first show() after stop().
;
;   Methods
;   start()          begin, or restart, animating every control
;   show(fraction)   draw the frame that far through a loop (0 to 1), with no timer. For progress
;                    displays. Sweep, Converge and Breathing only. At 1 the loop is over, so all is unlit
;   refresh()        reread the controls array and redraw, keeping the current frame
;   stop(color?)     stop, cancelling any wait. Controls get back the color they had.
;                    With a color, paints every item that color instead
;   is_running       true while the timer is animating
;   get_interval()   the ms per frame in use
;
; PALETTES
;   Palette.rainbow is the default: an array of 7 colors. Add your own, then use it anywhere:
;       Palette.ocean := ['003f5c', '2f9599', '9de0ad']
;       ColorAnim.Sweep({colors: Palette.ocean})
;
;   Palette.random() gives vivid random colors that never run out; `order` has no effect on them.
;       ColorAnim.Sweep({colors: Palette.random()})
;       Palette.random({min_brightness: 0, max_brightness: 150})
;   min_brightness (80) and max_brightness (255) run from 0 to 255. A color outside them is
;   lightened or darkened to fit.
;
; EFFECTS: what each one looks like
;   Sweep             a band of color travels along the row
;   Converge          two bands travel between the ends and the middle
;   Cycle             colors flow along the row in hard steps
;   Fade              every item blends smoothly through the colors
;   Breathing         all items fade up to a color and back down, then on to the next color
;   Ripple            a soft wave of brightness travels across the items
;   Flower            each item fades up and down on its own, then picks a new color
;   Twinkle           items light up at random and fade back, like sparkles
;
; EFFECT OPTIONS
;   A frame is one redraw, and interval is the ms between frames. colors is an array; a single
;   color (colors: 'ff0000') is fine too.
;   The unlit color is always each control's own text color.
;
;   ColorAnim.Sweep({colors = Palette.rainbow, band_size = 'auto', direction = 'forward',
;                    color_mode = 'flow', fade_tail = 'auto', recolor_on = 'loop',
;                    half_loop_rest = 'auto', loop_rest = 'auto', loops = 0, order = 'array',
;                    interval = 'auto'})
;       A band moves along the row; the rest stay unlit.
;       colors      an array of colors, or one color
;       band_size   items in the band
;                   'auto': 3, fewer under 6 items
;       direction   'forward': left to right
;                   'reverse': right to left
;                   'alternate': left to right, then back, leaving the row each time
;       color_mode  'flow': colors travel with the band
;                   'letter': each item has its own color, left to right
;                   'solid': the whole band is one color
;       fade_tail   fades the band from its head into the control's color
;                   'auto': only with a single color in 'flow'
;                   true: with a single color, or with 'solid'
;                   false: never
;       recolor_on  when the next colors come in
;                   'loop': after each loop
;                   'frame': at every step
;                   'half_loop': each time the band leaves ('alternate' only)
;       half_loop_rest
;                   'alternate' only: ms to stay unlit halfway through a loop
;                   'auto': 250, longer for short rows (see About 'auto')
;       loop_rest   ms to wait after each loop
;                   'auto': 600, longer for short rows
;       loops       stop after this many loops (0: keep going)
;       order       'array': the first color is seen first
;                   'reverse': the last color is seen first
;                   'random': shuffled
;
;   ColorAnim.Converge({colors = Palette.rainbow, band_size = 'auto', direction = 'forward',
;                       color_mode = 'flow', fade_tail = 'auto', recolor_on = 'loop',
;                       loop_rest = 'auto', loops = 0, order = 'array', interval = 'auto'})
;       Two bands move between the ends and the middle.
;       colors      an array of colors, or one color
;       band_size   items in each band
;                   'auto': 3, fewer under 11 items
;       direction   'forward': from both ends, meeting in the middle
;                   'reverse': from the middle, splitting toward both ends
;                   'alternate': in from the ends, across each other and out again
;       color_mode  'flow': colors travel with the band
;                   'letter': colors are mirrored ('alternate': colors[item])
;                   'solid': the whole band is one color
;       fade_tail   fades the band from its head into the control's color
;                   'auto': only with a single color in 'flow'
;                   true: with a single color, or with 'solid'
;                   false: never
;       recolor_on  when the next colors come in
;                   'loop': after each loop
;                   'frame': at every step
;       loop_rest   ms to wait after each loop
;                   'auto': 600, longer for short rows
;       loops       stop after this many loops (0: keep going)
;       order       'array': the first color is seen first
;                   'reverse': the last color is seen first
;                   'random': shuffled
;
;   ColorAnim.Cycle({colors = Palette.rainbow, direction = 'forward', band_size = 1,
;                    order = 'array', interval = 'auto'})
;       Colors flow along the row in hard steps.
;       colors      an array of colors
;       direction   'forward': moves left to right
;                   'reverse': moves right to left
;       band_size   items per color
;       order       'array': the first color is seen first
;                   'reverse': the last color is seen first
;                   'random': a shuffled stream of colors
;
;   ColorAnim.Fade({colors = Palette.rainbow, direction = 'forward', band_size = 0, steps = 40,
;                   variation = 0, order = 'array', interval = 'auto'})
;       Every item blends smoothly through the colors.
;       colors      an array of colors
;       direction   'forward': colors travel left to right
;                   'reverse': colors travel right to left
;       band_size   items per color (0: all items the same color)
;       steps       frames per color
;       variation   0 to 1. Above 0, items drift on their own, starting at random places at
;                   uneven speeds, and direction and band_size no longer apply
;       order       'array': the first color is seen first
;                   'reverse': the last color is seen first
;                   'random': shuffled
;
;   ColorAnim.Breathing({colors = Palette.rainbow, period = 170, color_mode = 'solid',
;                        half_loop_rest = 0, loop_rest = 0, loops = 0, order = 'array',
;                        interval = 'auto'})
;       All items fade up to a color and back down.
;       colors      an array of colors
;       period      frames per breath
;       color_mode  'solid': all items one color, a new one each breath
;                   'letter': a color per item, moving on by a set each breath
;                   (by one if the array is no longer than the row)
;       half_loop_rest
;                   ms to hold at full color before fading back
;       loop_rest   ms to wait between breaths
;       loops       stop after this many breaths (0: keep going)
;       order       'array': the first color is seen first
;                   'reverse': the last color is seen first
;                   'random': shuffled
;
;   ColorAnim.Ripple({colors = Palette.rainbow, direction = 'forward', band_size = 'auto',
;                     color_mode = 'solid', order = 'array', interval = 'auto'})
;       A soft wave of brightness travels across the items.
;       colors      an array of colors
;       direction   'forward': moves left to right
;                   'reverse': moves right to left
;       band_size   items from one bright crest to the next
;                   'auto': the number of items, kept between 4 and 10
;       color_mode  'solid': a color per wave
;                   'gradient': the whole array shaded across each wave
;       order       'array': the first color is seen first
;                   'reverse': the last color is seen first
;                   'random': shuffled
;
;   ColorAnim.Flower({colors = Palette.rainbow, min_speed = 2, max_speed = 12, order = 'random',
;                     interval = 'auto'})
;       Each item fades up and down on its own, then picks a new color and speed.
;       colors      an array of colors
;       min_speed   slowest fade, in brightness steps per frame out of 255
;       max_speed   fastest fade, in the same steps
;       order       'random': shuffled
;                   'array': colors handed out as given
;                   'reverse': the same, last color first
;
;   ColorAnim.Twinkle({colors = Palette.rainbow, chance = 0.01, fade = 25, order = 'random',
;                      interval = 'auto'})
;       Items light up at random and fade back.
;       colors      an array of colors
;       chance      odds per item per frame of lighting up, 0 to 1
;       fade        frames to fade back
;       order       'random': shuffled
;                   'array': each new light gets the next color
;                   'reverse': the same, last color first
;
;   About 'auto': short text crosses quickly and would repeat in a hurry, so these adjust to the
;   number of items. interval takes about 750 ms to cross, kept between 30 and 100 ms a frame.
;   loop_rest and half_loop_rest are 600 and 250 ms at 20 items or more, growing to 2.5 times that
;   at 8 or fewer. band_size shrinks for short rows, so part of the row stays unlit or a whole wave
;   fits (see each effect). Give a number to fix any of them.
;
;       items          4       8      12      16     20+
;       loop_rest   1500    1500    1000     750     600
;
;   About loops: a loop is one full round of an effect, after which it starts over. That is one trip
;   across the row, except for Sweep with 'alternate', where it is there and back. For Breathing it is one breath.
;
;   About recoloring: the next colors are always the ones not yet showing: `band_size` of them for
;   'flow', one for 'solid' and one per letter for 'letter'. Nothing changes if the whole array is
;   already showing.
;
;   About color order: the first color leads. A band moving right therefore shows
;   [red, green, blue] as blue green red, because red got there first. ('letter' is different: colors
;   belong to places, so they are dealt left to right.)
;
;   About 'random': it shuffles the array like a deck: every color comes up before any repeats, and
;   none twice in a row. Each start() shuffles afresh. It needs at least 3 colors to do anything.
;
; EXAMPLES ===================================================================
;   Every chart reads the same way: option values across the top, time going down. Each cell is what
;   one row of letters shows, `.` being unlit. All the sweeps here are moving right.
;
;   color_mode  (Sweep, colors: [red, green, blue], band_size: 3)
;                         'flow'            'letter'          'solid'
;       loop 1, frame 1   B G R . . .       R G B . . .       R R R . . .
;       loop 1, frame 2   . B G R . .       . G B R . .       . R R R . .
;       loop 1, frame 3   . . B G R .       . . B R G .       . . R R R .
;       loop 2, frame 1   B G R . . .       R G B . . .       G G G . . .
;
;   color_mode  (Ripple, colors: [red, green, blue], band_size: 12)
;       Lowercase is dim; y (yellow) and c (cyan) are blends.
;                         'solid'                       'gradient'
;       wave 1            . . r r R R R R r r . .       . . b b c G G y r r . .
;       wave 2            . . g g G G G G g g . .       . . b b c G G y r r . .
;
;   recolor_on: 'loop' and 'half_loop'  (Sweep, colors: [1, 2, 3, 4, 5, 6], band_size: 3, direction: 'alternate')
;       'there' moves right, 'back' moves left.
;                         'loop'            'half_loop'
;       loop 1, there     3 2 1             3 2 1
;       loop 1, back      1 2 3             4 5 6
;       loop 2, there     6 5 4             3 2 1
;
;   recolor_on: 'frame'  (Sweep, colors: [1, 2, 3, 4, 5, 6], band_size: 3)
;       Colors change at every frame, while the band is moving.
;                         'flow'            'solid'
;       frame 1           3 2 1 . . .       3 3 3 . . .
;       frame 2           . 6 5 4 . .       . 4 4 4 . .
;       frame 3           . . 3 2 1 .       . . 5 5 5 .
;
; COLOR HELPERS
; Colors go in as 'rrggbb', '#rrggbb' or 0xRRGGBB and come out as 'RRGGBB'.
;   Color.blend(a, b, t)                          mix two colors: t 0 gives a, 1 gives b
;   Color.scale(color, amount)                    brightness: 0 black, 1 unchanged, above 1 brighter
;   Color.from_hue(hue, sat = 1, val = 1)         hue 0-360 (0 red, 120 green, 240 blue); sat and val 0-1
;   Color.rainbow(n = 6, sat = 1, val = 1)        array of n evenly spaced hues
;   Color.adjust_brightness(color, offset = 60)   lighter if dark, darker if light
;   Color.luminance(color)                        perceived brightness, 0-255
;   Color.contrast(color)                         white or black, whichever reads better on color
;   Color.norm(color)                             any accepted form to 'RRGGBB'
;   Color.of_control(ctrl)                        the text color a Gui control is drawn with
;   Color.parse(color)                            {r, g, b}
;   Color.hex(r, g, b)                            'RRGGBB'
;
; WRITING YOUR OWN EFFECT
;   Any function (item, frame, count) => color works as an effect. It runs at 30 ms a frame
;   (effects extending ColorAnim.Effect default to 'auto').
;   item    1-based position of the item
;   frame   0, 1, 2, ... one step per interval
;   count   how many items there are
;
;   An effect object can also have these:
;   interval, loop_rest, loops   properties, as above
;   length(count)            a method: frames in one loop. loop_rest, loops and show() need it
;   pause(frame, count)      a method: ms to wait before drawing `frame` (0 for none)
;   reset(count)             a method: called before the first frame, for effects that remember things
;
;   Waits are timers, so stop() cancels one that is in progress. If you extend ColorAnim.Effect, the
;   player runs a shallow copy, so create any arrays or maps it changes inside reset().

class ColorAnim {
    effect := ''
    controls := []              ; the items to color (see ITEMS)

    is_running => this._running

    __New(effect := '', controls := []) {
        this.effect := effect
        this.controls := controls
        this._running := false
        this._ready := false          ; true once the controls' colors have been read
        this._active := ''            ; the effect being run: our own copy of `effect`
        this._frame := 0
        this._count := 0
        this._last := []
        this._controls := []          ; controls being animated, and the colors they had
        this._originals := []
        this._tick := ObjBindMethod(this, 'step')
        this._resume := ObjBindMethod(this, 'resume')
    }

    start() {
        this.stop()
        this.prepare()
        this._running := true
        SetTimer(this._tick, this.get_interval())
        this.step()
        return this
    }

    ; Picks up changed controls without restarting the animation
    refresh() {
        if !this._running
            return this
        frame := this._frame
        this.prepare()
        this._frame := frame
        this.render()
        return this
    }

    ; Draws the frame `fraction` (0 to 1) of the way through a loop, with no timer
    show(fraction) {
        if this._running
            this.stop()
        if !this._ready
            this.prepare()
        if !HasMethod(this._active, 'length')
            throw ValueError('show() needs an effect that has loops, such as Sweep or Converge', -2)
        this._frame := Round(Min(1, Max(0, fraction)) * (this._active.length(this._count) - 1))
        this.render()
        return this
    }

    ; Copies the effect and reads the controls' colors, ready to draw
    prepare() {
        if !this.effect
            throw ValueError('Set an effect first', -3)
        if !(this.controls is Array && this.controls.Length)
            throw ValueError('controls must be an array of Gui controls or canvas letters', -3)
        count := this.controls.Length
        ; a copy, so players given the same effect don't share its memory. (The parentheses
        ; stop `this` being passed along.)
        this._active := this.effect is Class ? (this.effect)()
                      : this.effect is ColorAnim.Effect ? this.effect.Clone()
                      : this.effect
        this._count := count
        this._frame := 0
        this._last := []
        this._controls := [], this._originals := []
        for ctrl in this.controls {                     ; read before the first frame paints
            this._controls.Push(ctrl)
            this._originals.Push(Color.of_control(ctrl))
        }
        if (this._active is ColorAnim.Effect)
            this._active.item_colors := this._originals.Clone()
        if HasMethod(this._active, 'reset')
            this._active.reset(count)
        this._ready := true
    }

    ; stop() restores the controls' own colors; stop('4f4f4f') paints every item that color
    stop(tint?) {
        SetTimer(this._tick, 0)
        SetTimer(this._resume, 0)
        this._running := false
        this._ready := false
        this._last := []
        if IsSet(tint) {
            tint := Color.norm(tint)
            for ctrl in this.controls
                ctrl.SetFont('c' tint)
        } else {
            for i, ctrl in this._controls
                try ctrl.SetFont('c' this._originals[i])    ; try: the Gui may be gone
        }
        this._controls := []
        this._originals := []
        return this
    }

    ; Draws the next frame (the timer calls this)
    step() {
        if !this._running
            return
        this.render()
        this._frame++

        effect := this._active
        wait := 0                                       ; ms to wait before the next frame
        length := HasMethod(effect, 'length') ? effect.length(this._count) : 0
        if (length > 0 && Mod(this._frame, length) = 0) {
            if (HasProp(effect, 'loops') && effect.loops > 0
                && this._frame // length >= effect.loops) {
                this.stop()
                return
            }
            wait := HasProp(effect, 'loop_rest') ? effect.loop_rest : 0
            if (wait = 'auto')
                wait := ColorAnim.auto_rest(600, this._count)
        }
        if HasMethod(effect, 'pause')
            wait := Max(wait, effect.pause(this._frame, this._count))
        if (wait > 0) {
            SetTimer(this._tick, 0)
            SetTimer(this._resume, -wait)
        }
    }

    resume() {
        if !this._running
            return
        SetTimer(this._tick, this.get_interval())
        this.step()
    }

    ; ms per frame: the effect's, or 30 for a plain function. 'auto' slows down short text
    get_interval() {
        effect := this._ready ? this._active : this.effect
        interval := HasProp(effect, 'interval') ? effect.interval : 30
        if (interval = 'auto') {
            ; about 750 ms across with the default band, kept between 30 and 100 ms a frame
            return Max(30, Min(100, Round(750 / (this._count + 3))))
        }
        return interval
    }

    ; Only items whose color changed since the last frame are repainted
    render() {
        effect := this._active
        loop this._count {
            tint := Color.norm(effect(A_Index, this._frame, this._count))
            if (this._last.Has(A_Index) && this._last[A_Index] == tint)
                continue
            this._last.Length := Max(this._last.Length, A_Index)
            this._last[A_Index] := tint
            this._controls[A_Index].SetFont('c' tint)
        }
    }

    ; helpers ------------------------------------------------------------

    static apply(obj, opts) {
        for key, value in opts.OwnProps() {
            if !obj.HasOwnProp(key)
                throw ValueError("Unknown option '" key "'", -2)
            if (key = 'colors' && !(value is Array || value is Palette.Generated))
                value := [value]                        ; colors: 'ff0000' means an array of one
            if (key = 'order' && !(value ~= 'i)^(array|reverse|random)$'))
                throw ValueError("order must be 'array', 'reverse' or 'random'", -2)
            obj.%key% := value
        }
    }

    ; A rest that grows as the row gets shorter, so short text doesn't repeat in a hurry:
    ; `base` ms at 20 items or more, up to 2.5 times that at 8 or fewer
    static auto_rest(base, count) => Round(base * Min(2.5, Max(1, 20 / count)))

    ; wrap(0, 7) = 7, wrap(8, 7) = 1: a 1-based index that loops
    static wrap(i, n) => Mod(Mod(i - 1, n) + n, n) + 1

    ; 0 -> 1 -> 0 as t goes 0 -> 0.5 -> 1
    static triangle(t) => 1 - Abs(2 * t - 1)

    ; effects ------------------------------------------------------------

    ; What every built-in effect extends
    class Effect {
        interval := 'auto'          ; ms per frame (read by the player)
        item_colors := []           ; each control's own color, filled in by the player

        order := 'array'            ; 'array', 'reverse' or 'random'
        _seed := Random(0, 0x7FFFFFFF)
        _decks := Map()

        ; called by the player on start: a new random order each time
        reset(count) {
            this._seed := Random(0, 0x7FFFFFFF)
            this._decks := Map()
        }

        ; The color at position `index` (0, 1, 2, ...; negative is fine) of the color sequence.
        ; 'array' goes through colors as given, 'reverse' from the last one back. 'random' deals them like shuffled decks: every color comes
        ; up once per deck, never twice in a row. The same index always gives the same color until
        ; the next reset, which the frame-based effects rely on. (Under 3 colors there is nothing
        ; to shuffle.)
        color_at(index) {
            if (this.colors is Palette.Generated)           ; `order` means nothing here
                return this.colors.at(index, this._seed)
            n := this.colors.Length
            if (this.order = 'reverse')                     ; last color first
                return this.colors[ColorAnim.wrap(-index, n)]
            if (this.order != 'random' || n < 3)
                return this.colors[ColorAnim.wrap(index + 1, n)]
            number := Floor(index / n)
            return this.colors[this.deck(number)[index - number * n + 1]]
        }

        ; The shuffled color positions of one deck
        deck(number) {
            if this._decks.Has(number)
                return this._decks[number]
            cards := this.shuffle(number)
            previous := this.shuffle(number - 1)
            if (cards[1] = previous[previous.Length])       ; no repeat where two decks meet
                first := cards[1], cards[1] := cards[2], cards[2] := first
            if (this._decks.Count > 64)                     ; only a cache: decks can be remade
                this._decks.Clear()
            return this._decks[number] := cards
        }

        shuffle(number) {
            cards := []
            loop this.colors.Length
                cards.Push(A_Index)
            state := this._seed ^ ((number + 1000003) * 2654435761)
            i := cards.Length
            while (i > 1) {
                state := (state * 1103515245 + 12345) & 0x7FFFFFFF
                j := Mod(state >> 16, i) + 1
                card := cards[i], cards[i] := cards[j], cards[j] := card
                i--
            }
            return cards
        }

        ; The unlit color of one item: the color its control had at start()
        base_for(item) => this.item_colors[item]
    }

    ; A band of `band_size` items moves left to right, the rest keep their own color.
    ;   colors      one color: fades from the head into the item's own color (see fade_tail).
    ;               several: the first one leads, at the head of the band.
    ;   color_mode  'flow'   colors travel with the band
    ;               'letter' each item keeps its own color (colors[item]); the band reveals them
    ;               'solid'  the whole band is one color
    ;   recolor_on  when the next colors come in: 'loop' | 'frame' | 'half_loop' ('alternate' only)
    class Sweep extends ColorAnim.Effect {
        colors := Palette.rainbow.Clone()
        band_size := 'auto'         ; items lit; 'auto' goes by length
        color_mode := 'flow'
        recolor_on := 'loop'
        direction := 'forward'
        fade_tail := 'auto'         ; 'auto' = only one color in 'flow'; true / false
        half_loop_rest := 'auto'    ; ms unlit halfway through an 'alternate' loop
        loop_rest := 'auto'         ; ms to wait after each loop; 'auto' goes by length
        loops := 0                  ; stop after this many loops; 0 = keep going

        __New(opts := {}) {
            ColorAnim.apply(this, opts)
            this.color_mode := StrLower(this.color_mode)
            if !(this.color_mode ~= '^(flow|letter|solid)$')
                throw ValueError("color_mode must be 'flow', 'letter' or 'solid'", -2)
            if ((this.band_size != 'auto' && this.band_size < 1) || (this.loop_rest != 'auto' && this.loop_rest < 0) || this.loops < 0)
                throw ValueError('band_size must be 1 or more; loop_rest and loops 0 or more', -2)
            if !(this.recolor_on ~= 'i)^(loop|frame|half_loop)$')
                throw ValueError("recolor_on must be 'loop', 'frame' or 'half_loop'", -2)
            if !(this.fade_tail = 'auto' || this.fade_tail = 0 || this.fade_tail = 1)
                throw ValueError("fade_tail must be 'auto', true or false", -2)
            if !(this.direction ~= 'i)^(forward|reverse|alternate)$')
                throw ValueError("direction must be 'forward', 'reverse' or 'alternate'", -2)
            if (this.recolor_on = 'half_loop' && this.direction != 'alternate')
                throw ValueError("recolor_on: 'half_loop' needs direction: 'alternate'", -2)
        }

        ; The player calls this on its own copy, so the effect you made stays 'auto'
        reset(count) {
            super.reset(count)
            if (this.band_size = 'auto')
                this.band_size := this.auto_band(count)
        }

        ; at most half of a short row
        auto_band(count) => Min(3, Max(1, count // 2))

        ; frames in one loop; for 'alternate', there and back
        length(count) => (this.direction = 'alternate' ? 2 : 1) * (count + this.band_size)

        Call(item, frame, count) {
            trip := count + this.band_size                  ; one way across; its last frame is all unlit
            backward := this.direction = 'reverse'
                || (this.direction = 'alternate' && Mod(frame // trip, 2))
            position := backward ? count + 1 - item : item
            k := Mod(frame, trip) + 1 - position        ; 0 = head ... band_size-1 = tail
            return this.band_color(k, item, this.recolors(frame, count), count)
        }

        pause(frame, count) => (this.direction = 'alternate' && frame > 0
            && Mod(frame, count + this.band_size) = 0)
            ? (this.half_loop_rest = 'auto' ? ColorAnim.auto_rest(250, count) : this.half_loop_rest)
            : 0

        ; how many times the colors have moved on by this frame
        recolors(frame, count) {
            switch this.recolor_on, 'Off' {
                case 'frame':     return frame
                case 'half_loop': return frame // (count + this.band_size)
                default:          return frame // this.length(count)
            }
        }

        ; The color of one item, given where it sits in the band: k 0 is the head, band_size-1 the tail,
        ; anything else is outside the band. The sweep-like effects only differ in how they find k
        ; `slot` is the palette position for 'letter', when it isn't the item's own
        band_color(k, item, recolors, count, slot := item) {
            if (k < 0 || k >= this.band_size)
                return this.base_for(item)
            n := this.colors.Length
            shown := this.color_mode = 'letter' ? count : this.color_mode = 'solid' ? 1 : this.band_size
            ; on by as many colors as are showing, unless the whole array already shows
            shift := (n > shown || this.order = 'random') ? recolors * shown : 0
            fade := this.fade_tail = 'auto' ? (n = 1 && this.color_mode = 'flow') : this.fade_tail
            if (fade && (n = 1 || this.color_mode = 'solid'))      ; only one color to fade
                return Color.blend(this.color_at(shift), this.base_for(item), k / this.band_size)
            if (this.color_mode = 'letter')
                return this.color_at(slot - 1 + shift)
            if (this.color_mode = 'solid')
                return this.color_at(shift)
            return this.color_at(shift + k)         ; the head gets the first color
        }
    }

    ; Two bands. 'forward' starts them at both ends and meets in the middle, 'reverse' starts in
    ; the middle and splits toward the ends, and 'alternate' brings them in from the ends, across
    ; each other and out again. The other options are Sweep's.
    class Converge extends ColorAnim.Sweep {
        __New(opts := {}) {
            if opts.HasOwnProp('half_loop_rest')
                throw ValueError('Converge has no half_loop_rest; use loop_rest', -2)
            super.__New(opts)
            if (this.recolor_on = 'half_loop')
                throw ValueError("recolor_on: 'half_loop' is only for Sweep", -2)
        }

        ; two bands share the row, so each gets half the room
        auto_band(count) => Min(3, Max(1, Ceil(count / 2) // 2))

        length(count) => (this.direction = 'alternate' ? count : Ceil(count / 2)) + this.band_size

        Call(item, frame, count) {
            length := this.length(count)
            if (this.direction = 'alternate') {
                head := Mod(frame, length) + 1
                k := head - item                        ; the band from the left
                other := head - (count + 1 - item)      ; the band from the right
                if (k < 0 || k >= this.band_size || (other >= 0 && other < k))
                    k := other                          ; where they overlap, nearest head wins
                return this.band_color(k, item, this.recolors(frame, count), count)
            }
            half := Ceil(count / 2)
            distance := Min(item, count + 1 - item)     ; 1 at the ends, `half` in the middle
            if (this.direction = 'reverse')
                distance := half + 1 - distance
            k := Mod(frame, length) + 1 - distance
            return this.band_color(k, item, this.recolors(frame, count), half, distance)
        }

        pause(frame, count) => 0          ; no halfway wait: its loop ends where loop_rest is
    }

    ; Colors flow along the row in hard steps.
    ;   band_size   items per color
    class Cycle extends ColorAnim.Effect {
        colors := Palette.rainbow.Clone()
        band_size := 1
        direction := 'forward'

        __New(opts := {}) {
            ColorAnim.apply(this, opts)
            if !(this.direction ~= 'i)^(forward|reverse)$')
                throw ValueError("direction must be 'forward' or 'reverse'", -2)
            if (this.band_size < 1)
                throw ValueError('band_size must be 1 or more', -2)
        }

        Call(item, frame, count) {
            place := (item - 1) // this.band_size
            if (this.direction != 'reverse')            ; count places from the front of the flow
                place := (count - 1) // this.band_size - place
            step := frame + place
            return this.color_at(step)
        }
    }

    ; Every item blends smoothly through the colors.
    ;   band_size   items per color; 0 = all items the same color
    ;   direction   which way the colors travel when band_size is above 0
    ;   steps       frames per color
    ;   variation   above 0, items drift on their own: a random starting place in the colors and
    ;               speeds that differ by up to this much (1 = from standing still to double speed)
    class Fade extends ColorAnim.Effect {
        colors := Palette.rainbow.Clone()
        direction := 'forward'
        band_size := 0
        steps := 40
        variation := 0

        __New(opts := {}) {
            ColorAnim.apply(this, opts)
            if !(this.direction ~= 'i)^(forward|reverse)$')
                throw ValueError("direction must be 'forward' or 'reverse'", -2)
            if (this.band_size < 0 || this.steps <= 0 || this.variation < 0 || this.variation > 1)
                throw ValueError('band_size must be 0 or more, steps above 0, variation 0 to 1', -2)
            this.reset(0)
        }

        reset(count) {
            super.reset(count)
            this._phase := []
            this._speed := []
            loop count {
                ; random order: spread the items over many decks so they don't share a sequence
                this._phase.Push(Random(0.0, this.colors.Length * (this.order = 'random' ? 1000 : 1)))
                this._speed.Push(1 + (Random(0.0, 2.0) - 1) * this.variation)
            }
        }

        Call(item, frame, count) {
            if (this.variation > 0) {
                if (this._phase.Length != count)
                    this.reset(count)
                t := this._phase[item] + frame * this._speed[item] / this.steps
            } else {
                t := frame / this.steps
                if (this.band_size > 0)     ; the item at the front of the flow has the first color
                    t += (this.direction = 'reverse' ? item - 1 : count - item) / this.band_size
            }
            whole := Floor(t)
            return Color.blend(this.color_at(whole), this.color_at(whole + 1), t - whole)
        }
    }

    ; All items fade from their own color up to a color and back, then on to the next color.
    ;   period   frames per breath
    class Breathing extends ColorAnim.Effect {
        colors := Palette.rainbow.Clone()
        period := 170
        color_mode := 'solid'       ; 'solid' = all one color, 'letter' = a color per item
        half_loop_rest := 0         ; ms to hold at full color
        loop_rest := 0              ; ms to wait between breaths
        loops := 0                  ; stop after this many breaths; 0 = keep going

        __New(opts := {}) {
            ColorAnim.apply(this, opts)
            if !(this.color_mode ~= 'i)^(solid|letter)$')
                throw ValueError("color_mode must be 'solid' or 'letter'", -2)
            if (this.half_loop_rest < 0 || this.loop_rest < 0 || this.loops < 0)
                throw ValueError('half_loop_rest, loop_rest and loops must be 0 or more', -2)
        }

        length(count) => this.period                    ; one breath is one loop

        ; asked before drawing `frame`, so the frame on screen is the one before it: the peak
        pause(frame, count) => Mod(frame, this.period) = this.period // 2 + 1 ? this.half_loop_rest : 0

        Call(item, frame, count) {
            breath := frame // this.period
            t := Mod(frame, this.period) / this.period
            index := breath
            if (this.color_mode = 'letter') ; on by a whole set, or by one if every color already shows
                index := item - 1 + breath * (this.colors.Length > count ? count : 1)
            tint := this.color_at(index)
            return Color.blend(this.base_for(item), tint, ColorAnim.triangle(t))
        }
    }

    ; Every item fades from its own color up to a random color and back at its own random speed,
    ; then picks a new color and speed. (speed = brightness steps per frame, out of 255)
    class Flower extends ColorAnim.Effect {
        colors := Palette.rainbow.Clone()
        order := 'random'
        min_speed := 2
        max_speed := 12

        __New(opts := {}) {
            ColorAnim.apply(this, opts)
            this.reset(0)
        }

        reset(count) {
            super.reset(count)
            this._dealt := 0            ; colors handed out so far
            this._bright := []
            this._speed := []
            this._color := []
            this._frame := -1
            loop count {
                this._bright.Push(0)
                this._speed.Push(Random(this.min_speed, this.max_speed))
                this._color.Push(this.next_color())
            }
        }

        next_color() => this.color_at(this._dealt++)

        Call(item, frame, count) {
            if (this._bright.Length != count)
                this.reset(count)
            if (frame != this._frame) {
                this._frame := frame
                this.advance()
            }
            return Color.blend(this.base_for(item), this._color[item], this._bright[item] / 255)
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
                    this._color[i] := this.next_color()
                }
                this._bright[i] := bright
            }
        }
    }
    ; A soft wave of brightness travels left to right; each wave is the next color.
    class Ripple extends ColorAnim.Effect {
        colors := Palette.rainbow.Clone()
        band_size := 'auto'         ; items from one bright crest to the next
        color_mode := 'solid'       ; 'solid' = a color per wave, 'gradient' = the whole array in each
        direction := 'forward'

        __New(opts := {}) {
            ColorAnim.apply(this, opts)
            if !(this.color_mode ~= 'i)^(solid|gradient)$')
                throw ValueError("color_mode must be 'solid' or 'gradient'", -2)
            if (this.band_size != 'auto' && this.band_size <= 0)
                throw ValueError('band_size must be more than 0', -2)
            if !(this.direction ~= 'i)^(forward|reverse)$')
                throw ValueError("direction must be 'forward' or 'reverse'", -2)
        }

        reset(count) {
            super.reset(count)
            if (this.band_size = 'auto')        ; one whole wave on a short row
                this.band_size := Min(10, Max(4, count))
        }

        Call(item, frame, count) {
            position := this.direction = 'reverse' ? count + 1 - item : item
            ; the wave moves 0.15 radians a frame; `interval` sets how fast that looks
            phase := frame * 0.15 - (position - 1) * 6.283185307179586 / this.band_size
            wave := Floor(phase / 6.283185307179586)        ; which wave this is: picks the color
            first := Ceil((count - 1) / this.band_size)     ; waves already on the row at frame 0
            if (this.color_mode = 'gradient') {
                n := this.colors is Palette.Generated ? 3 : this.colors.Length
                ; 0 at the wave's front, 1 at its back. The array is fitted into the middle 60%,
                ; because the edges of a wave are too dim to show a color
                u := phase / 6.283185307179586 - wave
                x := Min(1, Max(0, (u - 0.2) / 0.6)) * (n - 1)
                i := Floor(x)
                tint := Color.blend(this.color_at((wave + first) * n + i)
                                  , this.color_at((wave + first) * n + Min(i + 1, n - 1)), x - i)
            } else
                tint := this.color_at(wave + first)
            return Color.blend(this.base_for(item), tint, (Sin(phase - 1.5707963267948966) + 1) / 2)
        }
    }

    ; Items light up at random and fade back, like sparkles.
    class Twinkle extends ColorAnim.Effect {
        colors := Palette.rainbow.Clone()
        order := 'random'
        chance := 0.01              ; odds per item per frame of lighting up (0 to 1)
        fade := 25                  ; frames to fade back

        __New(opts := {}) {
            ColorAnim.apply(this, opts)
            this.reset(0)
        }

        reset(count) {
            super.reset(count)
            this._dealt := 0            ; colors handed out so far
            this._bright := []
            this._color := []
            this._frame := -1
            loop count {
                this._bright.Push(0)
                this._color.Push(this.colors[1])      ; unseen until lit
            }
        }

        next_color() => this.color_at(this._dealt++)

        Call(item, frame, count) {
            if (this._bright.Length != count)
                this.reset(count)
            if (frame != this._frame) {
                this._frame := frame
                this.advance()
            }
            return Color.blend(this.base_for(item), this._color[item], this._bright[item])
        }

        advance() {
            for i, bright in this._bright {
                bright := Max(0, bright - 1 / this.fade)
                if (Random(0.0, 1.0) < this.chance) {
                    bright := 1
                    this._color[i] := this.next_color()
                }
                this._bright[i] := bright
            }
        }
    }

}

; Named color arrays. Add your own with:  Palette.ocean := ['003f5c', '2f9599', '9de0ad']
class Palette {
    static rainbow := ['ff0000', 'ff7f00', 'ffff00', '00bc3f', '0068ff', '7a00e5', 'd300c9']

    ; An endless supply of vivid random colors, to pass as `colors`.
    ;   min_brightness, max_brightness   0 to 255 (80 and 255). Use 0 and 255 for no limits
    static random(opts := {}) => Palette.Generated(opts)

    class Generated {
        min_brightness := 80
        max_brightness := 255

        __New(opts := {}) {
            ColorAnim.apply(this, opts)
            if (this.min_brightness > this.max_brightness)
                throw ValueError('min_brightness must not be above max_brightness', -2)
        }

        Length => 1000000                       ; so effects always move on to new colors
        __Item[index] => this.at(index, 0)

        ; The color in place `index`. Worked out from the seed, not stored, so an effect gets the
        ; same answer every frame and a new set of colors each start()
        at(index, seed) {
            state := seed ^ ((index + 1000003) * 2654435761)
            values := []
            loop 5 {
                state := (state * 1103515245 + 12345) & 0x7FFFFFFF
                values.Push(((state >> 16) & 0x7FFF) / 32767)
            }
            tint := Color.from_hue(values[3] * 360, 0.7 + 0.3 * values[4], 0.8 + 0.2 * values[5])
            light := Color.luminance(tint)
            if (light < this.min_brightness)    ; toward white
                return Color.blend(tint, 'FFFFFF', (this.min_brightness - light) / (255 - light))
            if (light > this.max_brightness)    ; toward black
                return Color.scale(tint, this.max_brightness / light)
            return tint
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

    ; The text color a control is drawn with. Gui controls have no property for this, so ask the
    ; way Windows does when painting: send the parent WM_CTLCOLOR* and see what color it sets
    static of_control(ctrl) {
        if ctrl.HasProp('color')                        ; drawn items keep their own
            return this.norm(ctrl.color)
        message := ctrl.Type = 'Edit' ? 0x133 : 0x138   ; WM_CTLCOLOREDIT, WM_CTLCOLORSTATIC
        hdc := DllCall('GetDC', 'ptr', ctrl.Hwnd, 'ptr')
        parent := DllCall('GetParent', 'ptr', ctrl.Hwnd, 'ptr')
        DllCall('SendMessageW', 'ptr', parent, 'uint', message, 'ptr', hdc, 'ptr', ctrl.Hwnd, 'ptr')
        bgr := DllCall('GetTextColor', 'ptr', hdc, 'uint')
        DllCall('ReleaseDC', 'ptr', ctrl.Hwnd, 'ptr', hdc)
        return this.hex(bgr & 0xFF, (bgr >> 8) & 0xFF, (bgr >> 16) & 0xFF)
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

    ; White text for a dark background, black for a light one
    static contrast(color) => this.luminance(color) < 128 ? 'FFFFFF' : '000000'

    ; Lighter if the color is dark, darker if it's light
    static adjust_brightness(color, offset := 60) {
        rgb := this.parse(color)
        sign := this.luminance(color) > 150 ? -1 : 1
        return this.hex(rgb.r + sign * offset, rgb.g + sign * offset, rgb.b + sign * offset)
    }
}


; Draws a line of text into a memory bitmap, then copies it to the screen
class TextCanvas {
    __New(goo, text, position, bg, text_color) {
        this.bg      := Color.norm(bg)
        this.letters := []
        this.ctrl    := goo.AddText(position)
        this.set_text(text, text_color)

        this.ctrl.OnMessage(0x0014, (*) => 1)               ; WM_ERASEBKGND: never blank it first
        this.ctrl.OnMessage(0x000F, (*) => this.paint())    ; WM_PAINT
        DllCall('SetWindowPos', 'ptr', this.ctrl.Hwnd, 'ptr', 0,                ; above the edit box
                'int', 0, 'int', 0, 'int', 0, 'int', 0, 'uint', 0x13)
    }

    ; Replaces the text, refilling the same `letters` array so ColorAnim keeps seeing it
    set_text(text, text_color) {
        this.text := text
        this.letters.Length := 0
        loop parse text {
            if A_LoopField != ' '
                this.letters.Push(CanvasLetter(this.ctrl, A_LoopField, A_Index - 1, Color.norm(text_color)))
        }
        DllCall('InvalidateRect', 'ptr', this.ctrl.Hwnd, 'ptr', 0, 'int', 0)
    }

    paint() {
        ps := Buffer(A_PtrSize = 8 ? 72 : 64, 0)
        hdc := DllCall('BeginPaint', 'ptr', this.ctrl.Hwnd, 'ptr', ps, 'ptr')
        rc := Buffer(16, 0)
        DllCall('GetClientRect', 'ptr', this.ctrl.Hwnd, 'ptr', rc)
        w := NumGet(rc, 8, 'int'), h := NumGet(rc, 12, 'int')

        mem    := DllCall('CreateCompatibleDC', 'ptr', hdc, 'ptr')
        bmp    := DllCall('CreateCompatibleBitmap', 'ptr', hdc, 'int', w, 'int', h, 'ptr')
        oldBmp := DllCall('SelectObject', 'ptr', mem, 'ptr', bmp, 'ptr')
        brush  := DllCall('CreateSolidBrush', 'uint', bgr(this.bg), 'ptr')
        DllCall('FillRect', 'ptr', mem, 'ptr', rc, 'ptr', brush)
        oldFont := DllCall('SelectObject', 'ptr', mem, 'ptr', SendMessage(0x0031,,, this.ctrl), 'ptr')
        DllCall('SetBkMode', 'ptr', mem, 'int', 1)          ; transparent behind each letter

        left := (w - width_of(StrLen(this.text))) // 2
        for letter in this.letters {
            DllCall('SetTextColor', 'ptr', mem, 'uint', bgr(letter.color))
            DllCall('TextOutW', 'ptr', mem, 'int', left + width_of(letter.index), 'int', 0, 'str', letter.char, 'int', 1)
        }
        DllCall('BitBlt', 'ptr', hdc, 'int', 0, 'int', 0, 'int', w, 'int', h
              , 'ptr', mem, 'int', 0, 'int', 0, 'uint', 0x00CC0020)

        DllCall('SelectObject', 'ptr', mem, 'ptr', oldFont, 'ptr')
        DllCall('SelectObject', 'ptr', mem, 'ptr', oldBmp, 'ptr')
        DllCall('DeleteObject', 'ptr', brush)
        DllCall('DeleteObject', 'ptr', bmp)
        DllCall('DeleteDC', 'ptr', mem)
        DllCall('EndPaint', 'ptr', this.ctrl.Hwnd, 'ptr', ps)
        return 0

        width_of(chars) {                                   ; pixels taken by the first `chars` characters
            size := Buffer(8, 0)
            DllCall('GetTextExtentPoint32W', 'ptr', mem, 'str', this.text, 'int', chars, 'ptr', size)
            return NumGet(size, 0, 'int')
        }

        bgr(rgb) {
            n := Integer('0x' rgb)
            return ((n & 0xFF) << 16) | (n & 0xFF00) | (n >> 16)
        }
    }
}

; What ColorAnim colors: it only remembers its color and asks the canvas to repaint
class CanvasLetter {
    __New(canvas_ctrl, char, index, text_color) {
        this.canvas_ctrl := canvas_ctrl
        this.char  := char
        this.index := index
        this.color := text_color
    }

    SetFont(options) {
        this.color := SubStr(options, 2)                    ; ColorAnim passes 'cRRGGBB'
        DllCall('InvalidateRect', 'ptr', this.canvas_ctrl.Hwnd, 'ptr', 0, 'int', 0)
    }
}