module txtui.dom.box_helper;

import std.algorithm : max;
import core.stdc.stdint : int64_t;

struct Element
{
    int min_size;
    int flex_grow;
    int flex_shrink;
    int size;
}

int safeRatio(int value, int numerator, int denominator)
{
    return cast(int)(
        (cast(int64_t) value * numerator) /
            max(denominator, 1)
    );
}

void computeGrow(ref Element[] elements,
    int extra_space,
    int flex_grow_sum)
{
    foreach (ref e; elements)
    {
        int added_space =
            safeRatio(extra_space, e.flex_grow, flex_grow_sum);

        extra_space -= added_space;
        flex_grow_sum -= e.flex_grow;

        e.size = e.min_size + added_space;
    }
}

void computeShrinkEasy(ref Element[] elements,
    int extra_space,
    int flex_shrink_sum)
{
    foreach (ref e; elements)
    {
        int added_space =
            safeRatio(extra_space,
                e.min_size * e.flex_shrink,
                flex_shrink_sum);

        extra_space -= added_space;
        flex_shrink_sum -= e.flex_shrink * e.min_size;

        e.size = e.min_size + added_space;
    }
}

void computeShrinkHard(ref Element[] elements,
    int extra_space,
    int size)
{
    foreach (ref e; elements)
    {
        if (e.flex_shrink != 0)
        {
            e.size = 0;
            continue;
        }

        int added_space =
            safeRatio(extra_space, e.min_size, size);

        extra_space -= added_space;
        size -= e.min_size;

        e.size = e.min_size + added_space;
    }
}

void compute(ref Element[] elements, int target_size)
{
    int size = 0;
    int flex_grow_sum = 0;
    int flex_shrink_sum = 0;
    int flex_shrink_size = 0;

    foreach (e; elements)
    {
        flex_grow_sum += e.flex_grow;
        flex_shrink_sum += e.min_size * e.flex_shrink;

        if (e.flex_shrink != 0)
            flex_shrink_size += e.min_size;

        size += e.min_size;
    }

    int extra_space = target_size - size;

    if (extra_space >= 0)
    {
        computeGrow(elements, extra_space, flex_grow_sum);
    }
    else if (flex_shrink_size + extra_space >= 0)
    {
        computeShrinkEasy(elements, extra_space, flex_shrink_sum);
    }
    else
    {
        computeShrinkHard(elements,
            extra_space + flex_shrink_size,
            size - flex_shrink_size);
    }
}
