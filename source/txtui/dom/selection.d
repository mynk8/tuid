module txtui.dom.selection;

import txtui.screen.box : Box;
import std.array : Appender;
import std.algorithm : min, max;

class Selection
{
public:

    this()
    {
        empty_ = true;
        parts_ = Appender!string();
        parent_ = this;
    }

    this(int start_x, int start_y, int end_x, int end_y)
    {
        start_x_ = start_x;
        start_y_ = start_y;
        end_x_ = end_x;
        end_y_ = end_y;

        box_ = Box(
            min(start_x, end_x),
            max(start_x, end_x),
            min(start_y, end_y),
            max(start_y, end_y)
        );

        empty_ = false;
        parts_ = Appender!string();
        parent_ = this;
    }

    Box getBox() const
    {
        return box_;
    }

    Selection saturateHorizontal(Box box)
    {
        int start_x = start_x_;
        int start_y = start_y_;
        int end_x = end_x_;
        int end_y = end_y_;

        bool start_outside = !box.Contain(start_x, start_y);
        bool end_outside = !box.Contain(end_x, end_y);

        bool properly_ordered =
            start_y < end_y ||
            (start_y == end_y && start_x <= end_x);

        if (properly_ordered)
        {
            if (start_outside)
            {
                start_x = box.x_min;
                start_y = box.y_min;
            }
            if (end_outside)
            {
                end_x = box.x_max;
                end_y = box.y_max;
            }
        }
        else
        {
            if (start_outside)
            {
                start_x = box.x_max;
                start_y = box.y_max;
            }
            if (end_outside)
            {
                end_x = box.x_min;
                end_y = box.y_min;
            }
        }

        return new Selection(start_x, start_y, end_x, end_y);
    }

    Selection saturateVertical(Box box)
    {
        int start_x = start_x_;
        int start_y = start_y_;
        int end_x = end_x_;
        int end_y = end_y_;

        bool start_outside = !box.Contain(start_x, start_y);
        bool end_outside = !box.Contain(end_x, end_y);

        bool properly_ordered =
            start_y < end_y ||
            (start_y == end_y && start_x <= end_x);

        if (properly_ordered)
        {
            if (start_outside)
            {
                start_x = box.x_min;
                start_y = box.y_min;
            }
            if (end_outside)
            {
                end_x = box.x_max;
                end_y = box.y_max;
            }
        }
        else
        {
            if (start_outside)
            {
                start_x = box.x_max;
                start_y = box.y_max;
            }
            if (end_outside)
            {
                end_x = box.x_min;
                end_y = box.y_min;
            }
        }

        return new Selection(start_x, start_y, end_x, end_y);
    }

    bool isEmpty()
    {
        return empty_;
    }

    void addPart(string part, int y, int left, int right)
    {
        if (parent_ !is this)
        {
            parent_.addPart(part, y, left, right);
            return;
        }

        if (parts_.data.length == 0)
        {
            parts_.put(part);
        }
        else if (y_ != y)
        {
            parts_.put("\n");
            parts_.put(part);
        }
        else
        {
            parts_.put(part);
        }

        y_ = y;
        x_ = right;
    }

    string getParts()
    {
        return parts_.data;
    }

private:

    bool empty_ = true;

    int start_x_ = 0;
    int start_y_ = 0;
    int end_x_ = 0;
    int end_y_ = 0;

    int x_ = 0;
    int y_ = 0;

    Selection parent_;
    Box box_;

    Appender!string parts_ = Appender!string();
}
