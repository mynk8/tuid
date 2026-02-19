module txtui.dom.canvas;

import txtui.dom.pixel : Pixel;

immutable ubyte[2][4][2] MAP_BRAILLE =
    [
        [
            [0b00000000, 0b00000001],
            [0b00000000, 0b00000010],
            [0b00000000, 0b00000100],
            [0b00000001, 0b00000000],
        ],
        [
            [0b00000000, 0b00001000],
            [0b00000000, 0b00010000],
            [0b00000000, 0b00100000],
            [0b00000010, 0b00000000],
        ]
    ];

immutable string[] MAP_BLOCK =
    [
        " ", "▘", "▖", "▌",
        "▝", "▀", "▞", "▛",
        "▗", "▚", "▄", "▙",
        "▐", "▜", "▟", "█"
    ];

immutable ubyte[string] MAP_BLOCK_INV =
    [
        " ": 0b0000,
        "▘": 0b0001,
        "▖": 0b0010,
        "▌": 0b0011,
        "▝": 0b0100,
        "▀": 0b0101,
        "▞": 0b0110,
        "▛": 0b0111,
        "▗": 0b1000,
        "▚": 0b1001,
        "▄": 0b1010,
        "▙": 0b1011,
        "▐": 0b1100,
        "▜": 0b1101,
        "▟": 0b1110,
        "█": 0b1111,
    ];

private void noStyle(ref Pixel p)
{
}

alias Stylizer = void delegate(ref Pixel);

void drawPointLine(int x1, int y1, int x2, int y2, Stylizer style = null)
{
    import std.math : abs;

    int dx = abs(x2 - x1);
    int dy = abs(y2 - y1);

    int sx = x1 < x2 ? 1 : -1;
    int sy = y1 < y2 ? 1 : -1;

    int err = dx - dy;

    while (true)
    {
        drawPoint(x1, y1, true, style);

        if (x1 == x2 && y1 == y2)
            break;

        int e2 = err * 2;

        if (e2 > -dy)
        {
            err -= dy;
            x1 += sx;
        }
        if (e2 < dx)
        {
            err += dx;
            y1 += sy;
        }
    }
}

struct Canvas
{
public:
    this();
    this(int width, int height);

    @property int width() const
    {
        return width_;
    }

    @property int height() const
    {
        return height_;
    }

    Pixel getPixel(int x, int y) const
    {
        auto key = storage_.find(XY(x, y));
        return key in storage_ ? storage_[key].content : Pixel();
    }

    alias Stylizer = void delegate(ref Pixel);
    void drawPointOn(int x, int y)
    {
        if (!isIn(x, y))
            return;

        auto cell = storage_[XY(x, y)];
        cell.content.character[1] |= MAP_BRAILLE[x % 2][y % 4][0];
        cell.content.character[2] |= MAP_BRAILLE[x % 2][y % 4][1];
    }

    void drawPointOff(int x, int y)
    {
        if (!isIn(x, y))
            return;

        auto cell = storage_[XY(x, y)];
        cell.content.character[1] &= ~MAP_BRAILLE[x % 2][y % 4][0];
        cell.content.character[2] &= ~MAP_BRAILLE[x % 2][y % 4][1];
    }

    void drawPoint(int x, int y, bool value);
    void drawPoint(int x, int y, bool value, Stylizer s);
    void drawPointLine(int x1, int y1, int x2, int y2, Color color);
    void drawPointLine(int x1, int y1, int x2, int y2, Stylizer s)
    {
        const int dx = abs(x2 - x1);
        const int dy = abs(y2 - y1);
        const int sx = x1 < x2 ? 1 : -1;
        const int sy = y1 < y2 ? 1 : -1;
        const int length = max(dx, dy);

        int error = dx - dy;
    }

    void drawPointCircle(int x, int y, int radius);
    void drawPointCircle(int x, int y, int radius, Stylizer s);
    void drawPointCircle(int x, int y, int radius, Color color);

    void drawPointCircleFilled(int x, int y, int radius);
    void drawPointCircleFilled(int x, int y, int radius, Stylizer s);
    void drawPointCircleFilled(int x, int y, int radius, Color color);

    void drawPointEllipse(int x, int y, int r1, int r2);
    void drawPointEllipse(int x, int y, int r1, int r2, Color color);
    void drawPointEllipse(int x, int y, int r1, int r2, Stylizer s);

    void drawPointEllipseFilled(int x, int y, int r1, int r2);
    void drawPointEllipseFilled(int x, int y, int r1, int r2, Color color);
    void drawPointEllipseFilled(int x, int y, int r1, int r2, Stylizer s);

    void drawBlockOn(int x, int y);
    void drawBlockOff(int x, int y);
    void drawBlockToggle(int x, int y);

    void drawBlock(int x, int y, bool value);
    void drawBlock(int x, int y, bool value, Stylizer s);
    void drawBlock(int x, int y, bool value, Color color);

    void drawBlockLine(int x1, int y1, int x2, int y2);
    void drawBlockLine(int x1, int y1, int x2, int y2, Stylizer s);
    void drawBlockLine(int x1, int y1, int x2, int y2, Color color);

    void drawBlockCircle(int x, int y, int radius);
    void drawBlockCircle(int x, int y, int radius, Stylizer s);
    void drawBlockCircle(int x, int y, int radius, Color color);

    void drawBlockCircleFilled(int x, int y, int radius);
    void drawBlockCircleFilled(int x, int y, int radius, Stylizer s);
    void drawBlockCircleFilled(int x, int y, int radius, Color color);

    void drawBlockEllipse(int x, int y, int r1, int r2);
    void drawBlockEllipse(int x, int y, int r1, int r2, Stylizer s);
    void drawBlockEllipse(int x, int y, int r1, int r2, Color color);

    void drawBlockEllipseFilled(int x, int y, int r1, int r2);
    void drawBlockEllipseFilled(int x, int y, int r1, int r2, Stylizer s);
    void drawBlockEllipseFilled(int x, int y, int r1, int r2, Color color);

    void drawText(int x, int y, string value);
    void drawText(int x, int y, string value, Color color);
    void drawText(int x, int y, string value, Stylizer style);

    void drawPixel(int x, int y, Pixel pixel);
    void drawImage(int x, int y, Image image);

    void style(int x, int y, Stylizer stylizer);

private:
    bool isIn(int x, int y)
    {
        return x >= 0 && x < width_ && y >= 0 && y < height_;
    }

    enum CellType
    {
        cell,
        block,
        braille
    }

    struct Cell
    {
        CellType type = CellType.cell;
        Pixel content;
    }

    struct XY
    {
        int x;
        int y;
    }

    Cell[XY] storage_;

    int width_ = 0;
    int height_ = 0;
}

class CanvasNodeBase : Node
{
public:

    override void render(Screen screen)
    {
        auto c = canvas();

        int y_max = min(c.height / 4, box_.height);
        int x_max = min(c.width / 2, box_.width);

        foreach (y; 0 .. y_max)
            foreach (x; 0 .. x_max)
            {
                screen.pixelAt(box_.x_min + x,
                    box_.y_min + y) = c.getPixel(x, y);
            }
    }

    Canvas canvas(); // abstract
}
