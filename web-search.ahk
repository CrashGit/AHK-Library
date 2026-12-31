;   Setup (optional)
;   WebSearch.Add(name, url, aliases*)      url has {q}, or is (query) => url

;   Use
;   WebSearch.get_matches('g, y cats')      pass your input to WebSearch.get_matches() to receive an array of engines that will be used for the search. Useful to create a list to display before confirming the search.
;   WebSearch['y'] or WebSearch['g,y']      engine(s), usable as a callback
;   WebSearch.YouTube                       equivalent to WebSearch['YouTube']
;   WebSearch('y lofi beats')               alias first, else the default engine
;   WebSearch.YouTube('lofi beats')         by name or alias


; WebSearch: opens web searches. No GUI, no hotkeys, no config files.
;
; QUICK START
;   WebSearch('y lofi beats')               alias first, else the default engine
;   WebSearch('g, y lofi beats')            several engines at once
;   WebSearch.add('Wikipedia', 'https://en.wikipedia.org/w/index.php?search={q}', 'w', 'wiki')
;
; ============================================================== REFERENCE
; SEARCHING
;   WebSearch(input)                 "alias words" or just words. A leading space skips aliases.
;                                    Returns false when there's nothing to search
;   WebSearch.YouTube('cats')        one engine by name or alias: WebSearch.y('cats').
;                                    No words opens the site's front page
;   WebSearch['y']                   an engine. WebSearch['g,y'] is a group of engines.
;                                    Call either with words, or hand it to anything that wants
;                                    a callback: Main.Prompt('Search', WebSearch['y'])
;   WebSearch.selection(key?)        searches the highlighted text with the default engine,
;                                    or the one named. Returns false if nothing is highlighted
;
; MANAGING ENGINES (these return WebSearch, so they chain)
;   WebSearch.add(name, url, aliases*)
;       url is text containing {q}, or a function (query) => address. A function gets the
;       words unencoded, so use WebSearch.encode(query) after a ?.
;       Adding an existing name replaces it. Names and aliases can't contain spaces or
;       commas, and can't already belong to another engine.
;   WebSearch.remove(name)
;   WebSearch.set_default(key)       engine or group used when there's no alias (Google at first)
;
; PREVIEW
;   WebSearch.get_matches(input)     names of the engines input would search; opens nothing.
;                                    Engines and groups have the same method.
;
; LOWER LEVEL
;   WebSearch.parse(input)           {target, query, named}
;   WebSearch.encode(text)           percent-encodes as UTF-8
;   WebSearch.open(url)              what actually opens a page; replace it to open elsewhere
;   WebSearch.engines                Map of every name and alias to its engine {name, url, keys}
;   WebSearch.default_engine
;
; BUILT-IN ENGINES (name: aliases)
;   Google: g   Brave: b   DuckDuckGo: d, ddg   YouTube: y, yt   Reddit: red
;   Subreddit: /, sub   AutoHotkey: ahk   Dictionary: dict   Thesaurus: t   IMDB: imdb   Amazon: amz

class WebSearch {
    static engines := this.new_map()
    static default_engine := ''

    static __New() {
        this.add('Google',     'https://www.google.com/search?q={q}', 'g')
            .add('Brave',      'https://search.brave.com/search?q={q}', 'b')
            .add('DuckDuckGo', 'https://duckduckgo.com/?q={q}', 'd', 'ddg')
            .add('YouTube',    'https://www.youtube.com/results?search_query={q}', 'y', 'yt')
            .add('Reddit',     'https://search.brave.com/search?q=site:reddit.com+{q}', 'red')
            .add('Subreddit',  (q) => 'https://www.reddit.com/r/' StrReplace(q, ' '), '/', 'sub')
            .add('AutoHotkey', 'https://search.brave.com/search?q=AutoHotkey+{q}', 'ahk')
            .add('Dictionary', 'https://www.dictionary.com/browse/{q}', 'dict')
            .add('Thesaurus',  'https://www.thesaurus.com/browse/{q}', 't')
            .add('IMDB',       'https://www.imdb.com/find/?q={q}', 'imdb')
            .add('Amazon',     'https://www.amazon.com/s?k={q}', 'amz')
        this.default_engine := this.engines['Google']
    }

    static __Get(name, *) {
        return this[name]
    }

    ; ------------------------------------------------------------- managing

    ; Using an existing name replaces that engine
    static add(name, url, aliases*) {
        if !(url is String) && !HasMethod(url)
            throw TypeError('url must be a string or a function', -1)

        keys := [name, aliases*]
        for key in keys {
            if this.HasProp(key)
                throw ValueError("'" key "' is used by WebSearch itself", -1)
            if (key = '' || key ~= '[\s,]')
                throw ValueError("'" key "' can't be empty or contain spaces or commas", -1)
            if this.engines.Has(key) && this.engines[key].name != name
                throw ValueError("'" key "' is already used by " this.engines[key].name, -1)
        }

        was_default := this.default_engine && this.default_engine.name = name
        this.remove(name)

        engine := this.Engine(name, url, keys)
        for key in keys
            this.engines[key] := engine

        if was_default
            this.default_engine := engine
        return this
    }

    static remove(name) {
        if this.engines.Has(name)
            for key in this.engines[name].keys
                this.engines.Delete(key)
        return this
    }

    static set_default(key) {
        this.default_engine := this[key]
        return this
    }

    ; -------------------------------------------------------------- using

    static __Item[key] {
        get {
            if InStr(key, ',') {
                keys := StrSplit(Trim(key, ' ,'), ',', ' ')
                for k in keys
                    this[k]
                return this.Group(keys)
            }

            if !this.engines.Has(key)
                throw ValueError("No search engine called '" key "'", -1)
            return this.engines[key]
        }
    }

    static __Call(key, params) => this[key].Call(params*)

    ; 'y cats' -> YouTube. 'g, y cats' -> both. A leading space skips aliases.
    static Call(input) {
        parsed := this.parse(input)
        if (!parsed.named && Trim(input) = '')
            return false
        return parsed.target.Call(parsed.query)
    }

    static get_matches(input) => this.parse(input).target.get_matches()

    static parse(input) {
        ; a comma list (spaces and a trailing comma allowed), then the query
        static pattern := 's)^([^\s,]+(?:\s*,\s*[^\s,]+)*)(?:\s*,)?(?:\s+(.*))?$'
        if RegExMatch(input, pattern, &m) {
            keys := StrSplit(m[1], ',', ' `t')
            known := 0
            for key in keys
                known += this.engines.Has(key)
            if (known = keys.Length)
                return {target: this.Group(keys), query: m[2], named: true}
        }
        return {target: this.default_engine, query: input, named: false}
    }

    ; Searches the highlighted text. Returns false if nothing is highlighted.
    static selection(key := '') {
        saved := ClipboardAll()
        A_Clipboard := ''
        Send('^{Insert}')
        text := ClipWait(0.3) ? A_Clipboard : ''
        A_Clipboard := saved

        if (Trim(text, ' `t`r`n') = '')
            return false
        engine := key = '' ? this.default_engine : this[key]
        return engine.Call(text)
    }

    ; ------------------------------------------------------------ internals

    class Engine {
        __New(name, url, keys) {
            this.name := name
            this.url := url
            this.keys := keys
        }

        Call(query := '') {
            WebSearch.Open(this.build_url(query))
            return true
        }

        get_matches(*) => [this.name]

        build_url(query) {
            query := Trim(RegExReplace(query, '\s+', ' '))
            if !(this.url is String)
                return (this.url)(query)

            if (query = '' && RegExMatch(this.url, 'i)^https?://[^/?#]+', &home))
                return home[0]
            return StrReplace(this.url, '{q}', WebSearch.Encode(query))
        }
    }

    ; Several engines that act like one
    class Group {
        name := ''
        __New(keys) {
            this.keys := keys
        }

        Call(query := '') {
            for key in this.keys
                WebSearch[key].Call(query)
            return true
        }

        get_matches(*) {
            names := []
            for key in this.keys
                names.Push(WebSearch[key].name)
            return names
        }
    }

    static Open(url) {
        Run(url)
    }

    ; Percent-encodes as UTF-8
    static Encode(text) {
        bytes := Buffer(StrPut(text, 'UTF-8'))
        StrPut(text, bytes, 'UTF-8')
        out := ''

        loop bytes.Size - 1 {
            byte := NumGet(bytes, A_Index - 1, 'UChar')
            char := Chr(byte)
            out .= (char ~= '^[A-Za-z0-9_.~-]$') ? char : Format('%{:02X}', byte)
        }
        return out
    }

    static new_map() {
        m := Map()
        m.CaseSense := 'Off'
        return m
    }
}