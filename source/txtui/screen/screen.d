module txtui.screen.screen;

import std.format : format;
import std.array : appender, Appender;
import std.stdio : write, writef, writeln;

import txtui.screen.pixel : Pixel;
import txtui.screen.color : Color, ColorType;
import txtui.screen.image : Image;
import txtui.screen.strings : stringWidth;

struct Dimensions
{
    int dimx;
    int dimy;
}

struct Dimension
{
    static Dimensions Fixed(int v)
    {
        return Dimensions(v, v);
    }

    static Dimensions Fixed(int width, int height)
    {
        return Dimensions(width, height);
    }

    static Dimensions Full()
    {
        // TODO: query actual terminal size via ioctl/TIOCGWINSZ.
        // Default fallback to 80×24.
        return Dimensions(80, 24);
    }
}

class Screen : Image
{
    struct Cursor
    {
        int x = 0;
        int y = 0;

        enum Shape : ubyte
        {
            Hidden = 0,
            BlockBlinking = 1,
            Block = 2,
            UnderlineBlinking = 3,
            Underline = 4,
            BarBlinking = 5,
            Bar = 6,
        }

        Shape shape = Shape.Hidden;
    }

    alias SelectionStyle = void delegate(ref Pixel);

    this(int dimx, int dimy)
    {
        super(dimx, dimy);
        hyperlinks_ ~= ""; // index 0 = no hyperlink
    }

    static Screen Create(Dimensions dimension)
    {
        return new Screen(dimension.dimx, dimension.dimy);
    }

    static Screen Create(Dimensions width, Dimensions height)
    {
        return new Screen(width.dimx, height.dimy);
    }

    // -------------------------------------------------------------------------
    // ToString – style-diff rendering
    //
    // Rather than blindly resetting every cell we track the "previous" pixel
    // and only emit SGR/color sequences for what actually changed.  This
    // produces compact output and avoids the flickering that a per-cell
    // \x1b[0m reset can cause on some terminals.
    //
    // Per-cell steps:
    //   1. Hyperlink: emit OSC 8 open/close when the hyperlink id changes.
    //   2. Style diff: call updatePixelStyle() to emit the minimal set of
    //      SGR codes needed to transition from the previous pixel's style to
    //      the current one.
    //   3. Content: emit the character (or a space if empty).
    //   4. Fullwidth skip: advance x by 2 for wide glyphs so the phantom
    //      second cell is never written.
    //
    // After all rows a final \x1b[0m is emitted to leave the terminal in a
    // clean state, followed by the OSC 8 close sequence if a hyperlink is
    // still open.
    // -------------------------------------------------------------------------
    string ToString() const
    {
        auto buf = appender!string();

        Pixel prev;
        ubyte prevHyperlink = 0;

        for (int y = 0; y < dimy(); y++)
        {
            if (y > 0)
                buf.put("\n");

            int x = 0;
            while (x < dimx())
            {
                const(Pixel)* curr = &pixelAt(x, y);

                if (curr.hyperlink != prevHyperlink)
                {
                    if (prevHyperlink != 0)
                        buf.put("\x1b]8;;\x1b\\");

                    if (curr.hyperlink != 0)
                    {
                        buf.put("\x1b]8;;");
                        buf.put(Hyperlink(curr.hyperlink));
                        buf.put("\x1b\\");
                    }
                    prevHyperlink = curr.hyperlink;
                }

                updatePixelStyle(buf, prev, *curr);
                copyPixelStyle(prev, *curr); // update tracking state

                if (curr.character.length > 0)
                    buf.put(curr.character);
                else
                    buf.put(" ");

                int w = (curr.character.length > 0)
                    ? stringWidth(curr.character) : 1;
                x += (w >= 2) ? 2 : 1;
            }
        }

        buf.put("\x1b[0m");

        if (prevHyperlink != 0)
            buf.put("\x1b]8;;\x1b\\");

        return buf.data;
    }

    void Print() const
    {
        write(ToString());
        printCursor();
    }

    void Clear()
    {
        super.clear();

        cursor_ = Cursor.init;

        hyperlinks_.length = 0;
        hyperlinks_ ~= "";

        selection_style_ = defaultSelectionStyle();
    }

    string ResetPosition(bool clear = false) const
    {
        auto buf = appender!string();

        if (clear)
        {
            buf.put("\x1b[H\x1b[2J");
        }
        else
        {
            int dy = dimy();
            if (dy > 0)
                buf.put(format("\x1b[%dA", dy));
            buf.put("\r");
        }

        return buf.data;
    }

    // -------------------------------------------------------------------------
    // ApplyShader – box-drawing character auto-merge
    //
    // Pixels whose |automerge| flag is set are treated as "box-drawing nodes".
    // For each such pixel we examine its four cardinal neighbours; if a
    // neighbour is also an automerge pixel the connection in that direction is
    // enabled.  The resulting four-bit connectivity mask (left/right/up/down)
    // indexes into kTiles[] to select the appropriate Unicode box-drawing
    // character.
    //
    // The computation is split into two passes so that the character of one
    // pixel does not influence the connectivity decision of its neighbours
    // (they all start from the same snapshot).
    // -------------------------------------------------------------------------
    void ApplyShader()
    {
        applyBoxShader();
    }

    Cursor cursor() const
    {
        return cursor_;
    }

    void SetCursor(Cursor c)
    {
        cursor_ = c;
    }

    ubyte RegisterHyperlink(string link)
    {
        if (hyperlinks_.length >= 255)
            return 0;

        size_t idx = hyperlinks_.length;
        hyperlinks_ ~= link;
        return cast(ubyte) idx;
    }

    string Hyperlink(ubyte id) const
    {
        if (id < hyperlinks_.length)
            return hyperlinks_[id];
        return "";
    }

    SelectionStyle GetSelectionStyle() const
    {
        return cast(SelectionStyle) selection_style_;
    }

    void SetSelectionStyle(SelectionStyle decorator)
    {
        selection_style_ = decorator;
    }

protected:

    Cursor cursor_;
    string[] hyperlinks_;
    SelectionStyle selection_style_;

private:

    static SelectionStyle defaultSelectionStyle()
    {
        return (ref Pixel pixel) { pixel.inverted ^= true; };
    }

    void printCursor() const
    {
        if (cursor_.shape != Cursor.Shape.Hidden)
        {
            writef("\x1b[%d;%dH", cursor_.y + 1, cursor_.x + 1);
            // Set cursor shape via DECSCUSR.
            writef("\x1b[%d q", cast(int) cursor_.shape);
        }
        else
        {
            write("\x1b[?25l");
        }
    }

    // -------------------------------------------------------------------------
    // copyPixelStyle – copy all style fields from a const(Pixel) into a mutable
    // Pixel used for tracking the previous cell's state.
    //
    // The Color class references are cast to mutable; this is safe because the
    // copies are only ever read (for comparison) and never mutated.
    // -------------------------------------------------------------------------
    static void copyPixelStyle(ref Pixel dst, ref const(Pixel) src)
    {
        dst.bold = src.bold;
        dst.dim = src.dim;
        dst.italic = src.italic;
        dst.underlined = src.underlined;
        dst.underlined_double = src.underlined_double;
        dst.blink = src.blink;
        dst.inverted = src.inverted;
        dst.strikethrough = src.strikethrough;
        dst.hyperlink = src.hyperlink;
        dst.character = src.character;
        dst.foreground_color = cast(Color) src.foreground_color;
        dst.background_color = cast(Color) src.background_color;
    }

    // -------------------------------------------------------------------------
    // isDefaultColor – returns true when |c| is semantically "terminal default"
    // (either null or an explicit Palette1 / "39"/"49" color).
    // -------------------------------------------------------------------------
    static bool isDefaultColor(const(Color) c) nothrow
    {
        return c is null || c.type_ == ColorType.Palette1;
    }

    // -------------------------------------------------------------------------
    // colorsEqual – compare two Color references for semantic equality.
    //
    // Treats null and Palette1 as equivalent (both mean "terminal default")
    // so that switching between them does not trigger a needless SGR reset.
    // -------------------------------------------------------------------------
    static bool colorsEqual(const(Color) a, const(Color) b)
    {
        if (a is b)
            return true;
        if (isDefaultColor(a) && isDefaultColor(b))
            return true;
        if (a is null || b is null)
            return false;
        return a.opEquals(b);
    }

    // -------------------------------------------------------------------------
    // updatePixelStyle – emit the minimal SGR/color sequences to transition
    // the terminal from |prev|'s style to |curr|'s style.
    //
    // Design:
    //   • If a style *bit* turned OFF we cannot cancel it without a full SGR
    //     reset (\x1b[0m).  When a reset is needed we replay every ON bit and
    //     every non-default color in one compound sequence.
    //   • If only bits turned ON and/or colors changed, we emit the individual
    //     enable sequences / color sequences without a reset.  This avoids
    //     resetting attributes that are still needed.
    //
    // Note: the function is static so it can be unit-tested independently of a
    // Screen instance.
    // -------------------------------------------------------------------------
    static void updatePixelStyle(
        ref Appender!string buf,
        const ref Pixel prev,
        ref const(Pixel) curr)
    {
        const bool fgEq = colorsEqual(prev.foreground_color, curr.foreground_color);
        const bool bgEq = colorsEqual(prev.background_color, curr.background_color);

        // Has any decorative bit turned OFF?
        const bool styleTurnedOff =
            (prev.bold && !curr.bold)
            || (prev.dim && !curr.dim)
            || (prev.italic && !curr.italic)
            || (prev.underlined && !curr.underlined)
            || (prev.underlined_double && !curr.underlined_double)
            || (prev.blink && !curr.blink)
            || (prev.inverted && !curr.inverted)
            || (prev.strikethrough && !curr.strikethrough);

        if (styleTurnedOff)
        {
            // ----------------------------------------------------------------
            // Full reset path: combine \x1b[0m with all ON bits in one
            // sequence to minimise round-trips and avoid flash.
            // ----------------------------------------------------------------
            buf.put("\x1b[0");
            if (curr.bold)
                buf.put(";1");
            if (curr.dim)
                buf.put(";2");
            if (curr.italic)
                buf.put(";3");
            if (curr.underlined)
                buf.put(";4");
            if (curr.blink)
                buf.put(";5");
            if (curr.inverted)
                buf.put(";7");
            if (curr.strikethrough)
                buf.put(";9");
            if (curr.underlined_double)
                buf.put(";21");
            buf.put("m");

            // After the reset the terminal has no colors set, so we must
            // re-emit any non-default color.
            if (!isDefaultColor(curr.foreground_color))
            {
                buf.put("\x1b[");
                curr.foreground_color.printTo(buf, false);
                buf.put("m");
            }
            if (!isDefaultColor(curr.background_color))
            {
                buf.put("\x1b[");
                curr.background_color.printTo(buf, true);
                buf.put("m");
            }
        }
        else
        {
            // ----------------------------------------------------------------
            // Incremental path: emit only what changed.
            // ----------------------------------------------------------------

            // Style bits that turned ON
            if (!prev.bold && curr.bold)
                buf.put("\x1b[1m");
            if (!prev.dim && curr.dim)
                buf.put("\x1b[2m");
            if (!prev.italic && curr.italic)
                buf.put("\x1b[3m");
            if (!prev.underlined && curr.underlined)
                buf.put("\x1b[4m");
            if (!prev.blink && curr.blink)
                buf.put("\x1b[5m");
            if (!prev.inverted && curr.inverted)
                buf.put("\x1b[7m");
            if (!prev.strikethrough && curr.strikethrough)
                buf.put("\x1b[9m");
            if (!prev.underlined_double && curr.underlined_double)
                buf.put("\x1b[21m");

            // Foreground color change
            if (!fgEq)
            {
                if (isDefaultColor(curr.foreground_color))
                {
                    buf.put("\x1b[39m"); // reset fg to terminal default
                }
                else
                {
                    buf.put("\x1b[");
                    curr.foreground_color.printTo(buf, false);
                    buf.put("m");
                }
            }

            // Background color change
            if (!bgEq)
            {
                if (isDefaultColor(curr.background_color))
                {
                    buf.put("\x1b[49m"); // reset bg to terminal default
                }
                else
                {
                    buf.put("\x1b[");
                    curr.background_color.printTo(buf, true);
                    buf.put("m");
                }
            }
        }
    }

    // -------------------------------------------------------------------------
    // applyBoxShader – box-drawing auto-merge implementation.
    //
    // The connectivity mask uses four bits:
    //   bit 0 (1) – connects left
    //   bit 1 (2) – connects right
    //   bit 2 (4) – connects up
    //   bit 3 (8) – connects down
    //
    // The kTiles array maps every possible 4-bit mask to the appropriate
    // Unicode box-drawing character.
    // -------------------------------------------------------------------------
    void applyBoxShader()
    {
        // Box-drawing characters indexed by (down<<3 | up<<2 | right<<1 | left).
        static immutable string[16] kTiles = [
            /* 0000 =  0 */
            " ", // isolated (no connections)
            /* 0001 =  1 */
            "\u2574", // ╴ left only
            /* 0010 =  2 */
            "\u2576", // ╶ right only
            /* 0011 =  3 */
            "\u2500", // ─ left-right
            /* 0100 =  4 */
            "\u2575", // ╵ up only
            /* 0101 =  5 */
            "\u2518", // ┘ left-up
            /* 0110 =  6 */
            "\u2514", // └ right-up
            /* 0111 =  7 */
            "\u2534", // ┴ left-right-up
            /* 1000 =  8 */
            "\u2577", // ╷ down only
            /* 1001 =  9 */
            "\u2510", // ┐ left-down
            /* 1010 = 10 */
            "\u250C", // ┌ right-down
            /* 1011 = 11 */
            "\u252C", // ┬ left-right-down
            /* 1100 = 12 */
            "\u2502", // │ up-down
            /* 1101 = 13 */
            "\u2524", // ┤ left-up-down
            /* 1110 = 14 */
            "\u251C", // ├ right-up-down
            /* 1111 = 15 */
            "\u253C", // ┼ all four
        ];

        const int w = dimx();
        const int h = dimy();

        if (w == 0 || h == 0)
            return;

        // ------------------------------------------------------------------
        // Pass 1 – compute connectivity masks for every automerge pixel.
        //
        // A pixel connects in a given direction iff its neighbour in that
        // direction also has automerge set.  We store all masks before
        // modifying any characters so that the mask calculation is based
        // on a consistent snapshot.
        // ------------------------------------------------------------------
        ubyte[][] masks;
        masks.length = h;
        foreach (ref row; masks)
            row.length = w; // default-initialised to 0

        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                if (!pixelAt(x, y).automerge)
                    continue;

                ubyte mask = 0;

                if (x > 0 && pixelAt(x - 1, y).automerge)
                    mask |= 1; // left
                if (x < w - 1 && pixelAt(x + 1, y).automerge)
                    mask |= 2; // right
                if (y > 0 && pixelAt(x, y - 1).automerge)
                    mask |= 4; // up
                if (y < h - 1 && pixelAt(x, y + 1).automerge)
                    mask |= 8; // down

                masks[y][x] = mask;
            }
        }

        // ------------------------------------------------------------------
        // Pass 2 – write the selected tile character into each automerge
        // pixel.  Style attributes (colors, bold, …) are left intact so
        // that the caller can theme box drawings freely.
        // ------------------------------------------------------------------
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                if (!pixelAt(x, y).automerge)
                    continue;

                pixelAt(x, y).character = kTiles[masks[y][x]];
            }
        }
    }
}

unittest
{
    auto s = new Screen(5, 3);
    assert(s.dimx() == 5);
    assert(s.dimy() == 3);

    auto p = s.pixelAt(0, 0);
    assert(p.character == "");
    assert(p.foreground_color is null);
    assert(p.background_color is null);
}

unittest
{
    import std.string : count;

    auto s = new Screen(3, 2);
    s.pixelAt(0, 0).character = "A";
    s.pixelAt(1, 0).character = "B";
    s.pixelAt(2, 0).character = "C";

    string out_ = s.ToString();

    assert(out_.length > 0);
    import std.algorithm : canFind;

    assert(canFind(out_, "A"));
    assert(canFind(out_, "B"));
    assert(canFind(out_, "C"));

    import std.string : splitLines;

    auto lines = splitLines(out_);
    assert(lines.length == 2);

    assert(out_[$ - "\x1b[0m".length .. $] == "\x1b[0m");
}

unittest
{
    import txtui.screen.color : ColorType;

    assert(Screen.colorsEqual(null, null));

    auto c1 = new Color(); // default ctor → Palette1
    assert(Screen.isDefaultColor(null));
    assert(Screen.isDefaultColor(c1));
    assert(Screen.colorsEqual(null, c1));
    assert(Screen.colorsEqual(c1, null));

    auto r1 = new Color(255, 0, 0);
    auto r2 = new Color(255, 0, 0);
    assert(Screen.colorsEqual(r1, r2));

    auto g1 = new Color(0, 255, 0);
    assert(!Screen.colorsEqual(r1, g1));

    assert(!Screen.colorsEqual(r1, null));
    assert(!Screen.colorsEqual(null, r1));
}

unittest
{
    auto buf = appender!string();
    Pixel p;
    Screen.updatePixelStyle(buf, p, p);
    assert(buf.data == "");
}

unittest
{
    auto buf = appender!string();
    Pixel prev;
    Pixel curr;
    curr.bold = true;
    Screen.updatePixelStyle(buf, prev, curr);
    assert(buf.data == "\x1b[1m", "got: " ~ buf.data);
}

unittest
{
    auto buf = appender!string();
    Pixel prev;
    prev.bold = true;
    Pixel curr; // bold = false
    Screen.updatePixelStyle(buf, prev, curr);
    assert(buf.data == "\x1b[0m", "got: " ~ buf.data);
}

unittest
{
    import std.string : startsWith, endsWith;

    auto buf = appender!string();
    Pixel prev;
    Pixel curr;
    curr.foreground_color = new Color(255, 128, 0); // orange
    Screen.updatePixelStyle(buf, prev, curr);
    // Should be \x1b[38;2;255;128;0m (no reset prefix).
    assert(buf.data == "\x1b[38;2;255;128;0m", "got: " ~ buf.data);
}

unittest
{
    Pixel prev;
    prev.bold = true;
    prev.foreground_color = new Color(255, 0, 0);

    Pixel curr; // bold = false, no fg
    curr.bold = false;

    auto buf = appender!string();
    Screen.updatePixelStyle(buf, prev, curr);
    assert(buf.data == "\x1b[0m", "got: " ~ buf.data);
}

unittest
{
    auto s = new Screen(3, 1);
    s.pixelAt(0, 0).automerge = true;
    s.pixelAt(1, 0).automerge = true;
    s.pixelAt(2, 0).automerge = true;
    s.ApplyShader();

    // left-end: right only → ╶ (mask 0b0010 = 2)
    assert(s.pixelAt(0, 0).character == "\u2576", s.pixelAt(0, 0).character);
    // middle: left+right → ─ (mask 0b0011 = 3)
    assert(s.pixelAt(1, 0).character == "\u2500", s.pixelAt(1, 0).character);
    // right-end: left only → ╴ (mask 0b0001 = 1)
    assert(s.pixelAt(2, 0).character == "\u2574", s.pixelAt(2, 0).character);
}

unittest
{
    auto s = new Screen(1, 3);
    s.pixelAt(0, 0).automerge = true;
    s.pixelAt(0, 1).automerge = true;
    s.pixelAt(0, 2).automerge = true;
    s.ApplyShader();

    // top-end: down only → ╷ (mask 0b1000 = 8)
    assert(s.pixelAt(0, 0).character == "\u2577", s.pixelAt(0, 0).character);
    // middle: up+down → │ (mask 0b1100 = 12)
    assert(s.pixelAt(0, 1).character == "\u2502", s.pixelAt(0, 1).character);
    // bottom-end: up only → ╵ (mask 0b0100 = 4)
    assert(s.pixelAt(0, 2).character == "\u2575", s.pixelAt(0, 2).character);
}

unittest
{
    auto s = new Screen(3, 3);
    // Draw a cross shape
    s.pixelAt(1, 0).automerge = true; // top of vertical
    s.pixelAt(0, 1).automerge = true; // left of horizontal
    s.pixelAt(1, 1).automerge = true; // centre
    s.pixelAt(2, 1).automerge = true; // right of horizontal
    s.pixelAt(1, 2).automerge = true; // bottom of vertical
    s.ApplyShader();

    // centre pixel connects in all four directions → ┼
    assert(s.pixelAt(1, 1).character == "\u253C", s.pixelAt(1, 1).character);
    // top of vertical: down only → ╷
    assert(s.pixelAt(1, 0).character == "\u2577", s.pixelAt(1, 0).character);
    // bottom of vertical: up only → ╵
    assert(s.pixelAt(1, 2).character == "\u2575", s.pixelAt(1, 2).character);
}

unittest
{
    auto s = new Screen(1, 1);
    assert(s.Hyperlink(0) == ""); // slot 0 always empty

    ubyte id = s.RegisterHyperlink("https://example.com");
    assert(id == 1);
    assert(s.Hyperlink(id) == "https://example.com");

    ubyte id2 = s.RegisterHyperlink("https://other.org");
    assert(id2 == 2);
    assert(s.Hyperlink(id2) == "https://other.org");
}

unittest
{
    auto s = new Screen(2, 2);
    s.pixelAt(0, 0).bold = true;
    s.pixelAt(0, 0).character = "X";
    s.RegisterHyperlink("https://example.com");

    s.Clear();

    assert(s.pixelAt(0, 0).bold == false);
    assert(s.pixelAt(0, 0).character == "");
    assert(s.Hyperlink(0) == "");
    assert(s.Hyperlink(1) == "");
}

unittest
{
    import std.string : startsWith;

    auto s = new Screen(4, 3);
    string hard = s.ResetPosition(true);
    assert(hard == "\x1b[H\x1b[2J");

    string soft = s.ResetPosition(false);
    assert(soft == "\x1b[3A\r", "got: " ~ soft);
}
