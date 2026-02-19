module txtui.screen.pixel;

import txtui.screen.color : Color;

struct Pixel
{
    bool blink = false;
    bool bold = false;
    bool dim = false;
    bool italic = false;
    bool inverted = false;
    bool underlined = false;
    bool underlined_double = false;
    bool strikethrough = false;
    bool automerge = false;

    ubyte hyperlink = 0;

    string character = "";

    Color background_color;
    Color foreground_color;
}
