module txtui.screen.box;

struct Box
{
    int x_min = 0;
    int x_max = 0;
    int y_min = 0;
    int y_max = 0;

    static Box Intersection(Box a, Box b)
    {
        Box result;
        result.x_min = a.x_min > b.x_min ? a.x_min : b.x_min;
        result.x_max = a.x_max < b.x_max ? a.x_max : b.x_max;
        result.y_min = a.y_min > b.y_min ? a.y_min : b.y_min;
        result.y_max = a.y_max < b.y_max ? a.y_max : b.y_max;
        return result;
    }

    static Box Union(Box a, Box b)
    {
        Box result;
        result.x_min = a.x_min < b.x_min ? a.x_min : b.x_min;
        result.x_max = a.x_max > b.x_max ? a.x_max : b.x_max;
        result.y_min = a.y_min < b.y_min ? a.y_min : b.y_min;
        result.y_max = a.y_max > b.y_max ? a.y_max : b.y_max;
        return result;
    }

    void Shift(int x, int y)
    {
        x_min += x;
        x_max += x;
        y_min += y;
        y_max += y;
    }

    bool Contain(int x, int y) const
    {
        return x >= x_min && x <= x_max &&
            y >= y_min && y <= y_max;
    }

    bool IsEmpty() const
    {
        return x_min > x_max || y_min > y_max;
    }

    bool opEquals(const Box other) const
    {
        return x_min == other.x_min &&
            x_max == other.x_max &&
            y_min == other.y_min &&
            y_max == other.y_max;
    }
}
