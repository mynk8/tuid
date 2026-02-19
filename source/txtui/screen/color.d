module txtui.screen.color;

import std.math : pow;
import std.array : Appender;
import std.typecons : tuple;
import txtui.screen.color_info : getColorInfo;

enum ColorType
{
    Palette1,
    Palette16,
    Palette256,
    TrueColor
}

alias u8 = ubyte;

struct Terminal
{
    enum ColorSupportLevel
    {
        Palette16,
        Palette256,
        TrueColor
    }

    static ColorSupportLevel colorSupport()
    {
        return ColorSupportLevel.TrueColor; // Stub
    }
}

enum Palette1
{
    Default
}

enum Palette16 : u8
{
    Black,
    Red,
    Green,
    Yellow,
    Blue,
    Magenta,
    Cyan,
    White
}

enum Palette256 : u8
{
    Dummy = 0
}

immutable string[32] palette16code = [
    "30", "40",
    "31", "41",
    "32", "42",
    "33", "43",
    "34", "44",
    "35", "45",
    "36", "46",
    "37", "47",
    "90", "100",
    "91", "101",
    "92", "102",
    "93", "103",
    "94", "104",
    "95", "105",
    "96", "106",
    "97", "107",
];

void appendNumber(ref Appender!string app, ubyte n)
{
    if (n >= 100)
    {
        app.put(cast(char)('0' + n / 100));
        n %= 100;
        app.put(cast(char)('0' + n / 10));
        n %= 10;
        app.put(cast(char)('0' + n));
    }
    else if (n >= 10)
    {
        app.put(cast(char)('0' + n / 10));
        n %= 10;
        app.put(cast(char)('0' + n));
    }
    else
    {
        app.put(cast(char)('0' + n));
    }
}

class Color
{
public:

    ubyte red_ = 0;
    ubyte green_ = 0;
    ubyte blue_ = 0;
    ubyte alpha_ = 0;
    ColorType type_ = ColorType.Palette1;

    this()
    {
    }

    this(Palette1 index)
    {
        type_ = ColorType.Palette1;
    }

    this(Palette16 index)
    {
        red_ = cast(ubyte) index;
        type_ = ColorType.Palette16;
    }

    this(Palette256 index)
    {
        red_ = cast(ubyte) index;
        type_ = ColorType.Palette256;
    }

    this(ubyte red, ubyte green, ubyte blue, ubyte alpha = 255)
    {
        red_ = red;
        green_ = green;
        blue_ = blue;
        alpha_ = alpha;
        type_ = ColorType.TrueColor;
    }

    static Color hsv(ubyte hue, ubyte saturation, ubyte value)
    {
        return hsva(hue, saturation, value, 255);
    }

    static Color rgb(ubyte red, ubyte green, ubyte blue)
    {
        return new Color(red, green, blue);
    }

    static Color hsva(ubyte hue, ubyte saturation, ubyte value, ubyte alpha)
    {
        ubyte region = hue / 43;
        ubyte remainder = cast(ubyte)((hue - (region * 43)) * 6);
        ubyte p = cast(ubyte)((value * (255 - saturation)) >> 8);
        ubyte q = cast(ubyte)((value * (255 - ((saturation * remainder) >> 8))) >> 8);
        ubyte t = cast(ubyte)((value * (255 - ((saturation * (255 - remainder)) >> 8))) >> 8);

        switch (region)
        {
        case 0:
            return new Color(value, t, p, alpha);
        case 1:
            return new Color(q, value, p, alpha);
        case 2:
            return new Color(p, value, t, alpha);
        case 3:
            return new Color(p, q, value, alpha);
        case 4:
            return new Color(t, p, value, alpha);
        case 5:
            return new Color(value, p, q, alpha);
        default:
            return new Color(0, 0, 0, alpha);
        }
    }

    static Color interpolate(float t, const Color a, const Color b)
    {
        if (a.type_ == ColorType.Palette1 || b.type_ == ColorType.Palette1)
        {
            return t < 0.5f ? cast(Color) a : cast(Color) b;
        }

        auto toRGB(const Color color)
        {
            final switch (color.type_)
            {
            case ColorType.Palette1:
                return tuple!("r", "g", "b")(ubyte(0), ubyte(0), ubyte(0));
            case ColorType.Palette16:
                const info = getColorInfo(cast(Palette16) color.red_);
                return tuple!("r", "g", "b")(cast(ubyte) info.red, cast(ubyte) info.green, cast(
                        ubyte) info.blue);
            case ColorType.Palette256:
                const info = getColorInfo(cast(Palette256) color.red_);
                return tuple!("r", "g", "b")(cast(ubyte) info.red, cast(ubyte) info.green, cast(
                        ubyte) info.blue);
            case ColorType.TrueColor:
                return tuple!("r", "g", "b")(cast(ubyte) color.red_, cast(ubyte) color.green_, cast(
                        ubyte) color.blue_);
            }
        }

        const ac = toRGB(a);
        const bc = toRGB(b);

        auto interp(ubyte au, ubyte bu)
        {
            import std.math : pow;

            enum float gamma = 2.2f;
            const float af = pow(cast(float) au, gamma);
            const float bf = pow(cast(float) bu, gamma);
            const float cf = af * (1.0f - t) + bf * t;
            return cast(ubyte) pow(cf, 1.0f / gamma);
        }

        return Color.rgb(
            interp(ac.r, bc.r),
            interp(ac.g, bc.g),
            interp(ac.b, bc.b)
        );
    }

    static Color blend(Color lhs, Color rhs)
    {
        Color app = interpolate(cast(float) rhs.alpha_ / 255.0f, lhs, rhs);
        app.alpha_ = cast(ubyte)(lhs.alpha_ + rhs.alpha_ - lhs.alpha_ * rhs.alpha_ / 255);
        return app;
    }

    string print(bool is_background) const
    {
        Appender!string app;
        printTo(app, is_background);
        return app.data;
    }

    void printTo(ref Appender!string app, bool is_background_color) const
    {
        final switch (type_)
        {
        case ColorType.Palette1:
            app.put(is_background_color ? "49" : "39");
            return;

        case ColorType.Palette16:
            app.put(palette16code[2 * red_ + (is_background_color ? 1 : 0)]);
            return;

        case ColorType.Palette256:
            app.put(is_background_color ? "48;5;" : "38;5;");
            appendNumber(app, red_);
            return;

        case ColorType.TrueColor:
            app.put(is_background_color ? "48;2;" : "38;2;");
            appendNumber(app, red_);
            app.put(';');
            appendNumber(app, green_);
            app.put(';');
            appendNumber(app, blue_);
            return;
        }
    }

    bool isOpaque() const
    {
        return alpha_ == 255;
    }

    bool opEquals(const Color rhs) const
    {
        return red_ == rhs.red_ && green_ == rhs.green_ && blue_ == rhs.blue_ && type_ == rhs.type_;
    }

}
