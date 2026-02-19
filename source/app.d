import std.stdio : write, writeln;

import txtui.screen.screen : Screen, Dimension;
import txtui.screen.pixel : Pixel;
import txtui.screen.color : Color, Palette16;

void fillRect(Screen s, int x, int y, int w, int h, Color bg)
{
    for (int row = y; row < y + h && row < s.dimy(); row++)
        for (int col = x; col < x + w && col < s.dimx(); col++)
        {
            auto p = &s.pixelAt(col, row);
            p.background_color = bg;
            if (p.character == "")
                p.character = " ";
        }
}

void drawText(Screen s, int x, int y, string text,
    Color fg = null, Color bg = null,
    bool bold = false, bool italic = false)
{
    import txtui.screen.strings : utf8ToGlyphs;

    auto glyphs = utf8ToGlyphs(text);
    int col = x;
    foreach (g; glyphs)
    {
        if (col >= s.dimx())
            break;
        if (g == "") // fullwidth placeholder – just advance
        {
            col++;
            continue;
        }
        auto p = &s.pixelAt(col, y);
        p.character = g;
        p.automerge = false; // text wins over box-drawing
        p.foreground_color = fg;
        p.background_color = bg;
        p.bold = bold;
        p.italic = italic;
        col++;
    }
}

void drawBox(Screen s, int x, int y, int w, int h,
    Color fg = null, Color bg = null, bool bold = false)
{
    if (w < 2 || h < 2)
        return;

    int x2 = x + w - 1;
    int y2 = y + h - 1;

    void mark(int col, int row)
    {
        auto p = &s.pixelAt(col, row);
        p.automerge = true;
        if (fg)
            p.foreground_color = fg;
        if (bg)
            p.background_color = bg;
        p.bold = bold;
    }

    for (int col = x; col <= x2; col++)
    {
        mark(col, y);
        mark(col, y2);
    }
    for (int row = y; row <= y2; row++)
    {
        mark(x, row);
        mark(x2, row);
    }
}

void structColorSwatch(Screen s, int ox, int oy)
{
    // No structural drawing needed – pure text scene.
}

void structStyleShowcase(Screen s, int ox, int oy)
{
    // No structural drawing needed – pure text scene.
}

void structGradientBar(Screen s, int ox, int oy, int width)
{
    for (int i = 0; i < width && ox + i < s.dimx(); i++)
    {
        ubyte hue = cast(ubyte)(i * 255 / (width - 1));
        auto fg = Color.hsv(hue, 220, 255);
        auto p = &s.pixelAt(ox + i, oy + 1);
        p.character = "\u2588"; // █
        p.foreground_color = fg;
    }
}

void structNestedBoxes(Screen s, int ox, int oy)
{
    auto white = new Color(Palette16.White);
    auto yellow = new Color(Palette16.Yellow);
    auto cyan = new Color(Palette16.Cyan);

    drawBox(s, ox, oy, 26, 9, white, null, false);
    drawBox(s, ox + 2, oy + 2, 22, 5, yellow, null, false);
    drawBox(s, ox + 4, oy + 3, 18, 3, cyan, null, false);
}


void textColorSwatch(Screen s, int ox, int oy)
{
    drawText(s, ox, oy, "Color swatch", null, null, /*bold=*/ true);

    immutable string[8] names = [
        "Black", "Red  ", "Green", "Yellw",
        "Blue ", "Mag  ", "Cyan ", "White",
    ];
    immutable Palette16[8] pal = [
        Palette16.Black, Palette16.Red, Palette16.Green,
        Palette16.Yellow, Palette16.Blue, Palette16.Magenta,
        Palette16.Cyan, Palette16.White,
    ];

    for (int i = 0; i < 8; i++)
    {
        int row = oy + 1 + i;
        auto fg = new Color(pal[i]);
        drawText(s, ox, row, "\u2588\u2588\u2588\u2588\u2588 ", fg);
        drawText(s, ox + 6, row, names[i], fg);
    }
}

void textStyleShowcase(Screen s, int ox, int oy)
{
    drawText(s, ox, oy, "Style showcase", null, null, /*bold=*/ true);

    static struct Entry
    {
        string label;
        bool bold, italic, inverted, strike;
    }

    static immutable Entry[5] entries = [
        Entry("Normal       ", false, false, false, false),
        Entry("Bold         ", true, false, false, false),
        Entry("Italic       ", false, true, false, false),
        Entry("Inverted     ", false, false, true, false),
        Entry("Strikethrough", false, false, false, true),
    ];

    auto fg = new Color(Palette16.Cyan);
    for (int i = 0; i < entries.length; i++)
    {
        int row = oy + 1 + i;
        int col = ox;
        foreach (c; entries[i].label)
        {
            if (col >= s.dimx())
                break;
            auto p = &s.pixelAt(col++, row);
            p.character = [c].idup;
            p.automerge = false;
            p.foreground_color = fg;
            p.bold = entries[i].bold;
            p.italic = entries[i].italic;
            p.inverted = entries[i].inverted;
            p.strikethrough = entries[i].strike;
        }
    }
}

void textGradientBar(Screen s, int ox, int oy)
{
    drawText(s, ox, oy, "HSV gradient (truecolor)", null, null, /*bold=*/ true);
}

void textNestedBoxes(Screen s, int ox, int oy)
{
    auto white = new Color(Palette16.White);
    auto yellow = new Color(Palette16.Yellow);
    auto cyan = new Color(Palette16.Cyan);

    drawText(s, ox + 1, oy, " Outer ", white, null, true);
    drawText(s, ox + 3, oy + 2, " Mid ", yellow, null, true);
    drawText(s, ox + 5, oy + 3, " Inner ", cyan, null, true);
}

void textHyperlink(Screen s, int ox, int oy)
{
    drawText(s, ox, oy, "Hyperlink (OSC 8):", null, null, /*bold=*/ true);

    ubyte id = s.RegisterHyperlink("https://dlang.org");
    auto fg = new Color(Palette16.Cyan);
    int col = ox;
    foreach (c; "Visit dlang.org")
    {
        if (col >= s.dimx())
            break;
        auto p = &s.pixelAt(col++, oy + 1);
        p.character = [c].idup;
        p.automerge = false;
        p.foreground_color = fg;
        p.underlined = true;
        p.hyperlink = id;
    }
}

void main()
{
    auto screen = Screen.Create(Dimension.Fixed(80, 38));

    auto darkBg = new Color(20, 20, 30);
    fillRect(screen, 0, 0, screen.dimx(), screen.dimy(), darkBg);

    auto titleBg = new Color(40, 40, 90);
    fillRect(screen, 0, 0, screen.dimx(), 1, titleBg);

    structGradientBar(screen, 2, 14, 44);

    structNestedBoxes(screen, 2, 17);

    for (int col = 0; col < screen.dimx(); col++)
        screen.pixelAt(col, screen.dimy() - 1).automerge = true;

    screen.ApplyShader();

    drawText(screen, 2, 0,
        "txtui screen demo  \u2013  colors \u00b7 styles \u00b7 box-drawing \u00b7 hyperlinks",
        new Color(Palette16.White), titleBg, /*bold=*/ true);

    textColorSwatch(screen, 2, 2);
    textGradientBar(screen, 2, 14);

    textStyleShowcase(screen, 44, 2);
    textHyperlink(screen, 44, 10);

    textNestedBoxes(screen, 2, 17);

    write(screen.ResetPosition( /*clear=*/ true));
    screen.Print();
    writeln();
}
