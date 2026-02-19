module txtui.screen.image;

import txtui.screen.pixel : Pixel;
import txtui.screen.box : Box;

class Image
{
    this(int dimx, int dimy)
    {
        dimx_ = dimx > 0 ? dimx : 0;
        dimy_ = dimy > 0 ? dimy : 0;

        pixels_.length = dimy_;
        foreach (ref row; pixels_)
        {
            row.length = dimx_;
        }
        stencil = Box(0, dimx_ - 1, 0, dimy_ - 1);
    }

    int dimx() const
    {
        return dimx_;
    }

    int dimy() const
    {
        return dimy_;
    }

    ref string at(int x, int y)
    {
        return pixels_[y][x].character;
    }

    string at(int x, int y) const
    {
        return pixels_[y][x].character;
    }

    ref Pixel pixelAt(int x, int y)
    {
        return stencil.Contain(x, y)
            ? pixels_[y][x] : devNull;
    }

    ref const(Pixel) pixelAt(int x, int y) const
    {
        return pixels_[y][x];
    }

    void clear()
    {
        foreach (ref row; pixels_)
        {
            row[] = Pixel.init;
        }
    }

    Box stencil;

protected:

    int dimx_ = 0;
    int dimy_ = 0;
    Pixel[][] pixels_;

private:
    Pixel devNull;
}
