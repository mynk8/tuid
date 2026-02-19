module txtui.dom.flexbox_helper;

import std.algorithm : swap, max, min;
import txtui.dom.flexbox_config : FlexBoxConfig;
import txtui.dom.box_helper : Element, compute as boxCompute;

struct Block
{
    int min_size_x = 0;
    int min_size_y = 0;

    int flex_grow_x = 0;
    int flex_grow_y = 0;

    int flex_shrink_x = 0;
    int flex_shrink_y = 0;

    int line = 0;
    int line_position = 0;

    int x = 0;
    int y = 0;

    int dim_x = 0;
    int dim_y = 0;

    bool overflow = false;
}

struct Line
{
    size_t[] blocks;

    int x = 0;
    int y = 0;
    int dim_x = 0;
    int dim_y = 0;
}

struct Global
{
    Block[] blocks;
    Line[] lines;
    FlexBoxConfig config;
    int size_x;
    int size_y;
}

void symmetryXY(ref FlexBoxConfig c)
{
    swap(c.gap_x, c.gap_y);

    final switch (c.direction)
    {
    case FlexBoxConfig.Direction.Row:
        c.direction = FlexBoxConfig.Direction.Column;
        break;

    case FlexBoxConfig.Direction.RowInversed:
        c.direction = FlexBoxConfig.Direction.ColumnInversed;
        break;

    case FlexBoxConfig.Direction.Column:
        c.direction = FlexBoxConfig.Direction.Row;
        break;

    case FlexBoxConfig.Direction.ColumnInversed:
        c.direction = FlexBoxConfig.Direction.RowInversed;
        break;
    }
}

void symmetryX(ref FlexBoxConfig c)
{
    final switch (c.direction)
    {
    case FlexBoxConfig.Direction.Row:
        c.direction = FlexBoxConfig.Direction.RowInversed;
        break;

    case FlexBoxConfig.Direction.RowInversed:
        c.direction = FlexBoxConfig.Direction.Row;
        break;

    default:
        break;
    }
}

void symmetryY(ref FlexBoxConfig c)
{
    final switch (c.wrap)
    {
    case FlexBoxConfig.Wrap.NoWrap:
        break;

    case FlexBoxConfig.Wrap.Wrap:
        c.wrap = FlexBoxConfig.Wrap.WrapInversed;
        break;

    case FlexBoxConfig.Wrap.WrapInversed:
        c.wrap = FlexBoxConfig.Wrap.Wrap;
        break;
    }
}

void symmetryXY(ref Global g)
{
    symmetryXY(g.config);
    swap(g.size_x, g.size_y);

    foreach (ref b; g.blocks)
    {
        swap(b.min_size_x, b.min_size_y);
        swap(b.flex_grow_x, b.flex_grow_y);
        swap(b.flex_shrink_x, b.flex_shrink_y);
        swap(b.x, b.y);
        swap(b.dim_x, b.dim_y);
    }

    foreach (ref l; g.lines)
    {
        swap(l.x, l.y);
        swap(l.dim_x, l.dim_y);
    }
}

void symmetryX(ref Global g)
{
    symmetryX(g.config);

    foreach (ref b; g.blocks)
        b.x = g.size_x - b.x - b.dim_x;

    foreach (ref l; g.lines)
        l.x = g.size_x - l.x - l.dim_x;
}

void symmetryY(ref Global g)
{
    symmetryY(g.config);

    foreach (ref b; g.blocks)
        b.y = g.size_y - b.y - b.dim_y;

    foreach (ref l; g.lines)
        l.y = g.size_y - l.y - l.dim_y;
}

private void setX(ref Global global)
{
    foreach (ref line; global.lines)
    {
        Element[] elements;
        elements.length = 0;
        elements.reserve(line.blocks.length);

        foreach (index; line.blocks)
        {
            auto block = global.blocks[index];
            Element element;
            element.min_size = block.min_size_x;
            element.flex_grow = (block.flex_grow_x != 0 ||
                    global.config.justify_content == FlexBoxConfig.JustifyContent.Stretch) ? 1 : 0;
            element.flex_shrink = block.flex_shrink_x;
            elements ~= element;
        }

        int available = global.size_x;
        if (line.blocks.length > 0)
        {
            available -= global.config.gap_x * cast(int)(line.blocks.length - 1);
        }

        // call box helper to compute sizes along main axis
        boxCompute(elements, available);

        int x = 0;
        foreach (i; 0 .. line.blocks.length)
        {
            auto idx = line.blocks[i];
            global.blocks[idx].x = x;
            global.blocks[idx].dim_x = elements[i].size;
            x += elements[i].size;
            x += global.config.gap_x;
        }
    }

    foreach (ref line; global.lines)
    {
        line.x = 0;
        line.dim_x = global.size_x;
    }
}

private void setY(ref Global g)
{
    Element[] elements;
    elements.length = 0;
    elements.reserve(g.lines.length);

    // Build elements aggregated per line (min size = max of blocks min_size_y,
    // flex_grow/shrink = min across blocks)
    foreach (li, ref line; g.lines)
    {
        Element element;
        element.min_size = 0;
        // Initialize from first block if exists
        if (line.blocks.length > 0)
        {
            auto firstBlock = g.blocks[line.blocks[0]];
            element.flex_shrink = firstBlock.flex_shrink_y;
            element.flex_grow = firstBlock.flex_grow_y;
        }
        else
        {
            element.flex_shrink = 0;
            element.flex_grow = 0;
        }

        foreach (idx; line.blocks)
        {
            auto b = g.blocks[idx];
            element.min_size = max(element.min_size, b.min_size_y);
            element.flex_shrink = min(element.flex_shrink, b.flex_shrink_y);
            element.flex_grow = min(element.flex_grow, b.flex_grow_y);
        }

        elements ~= element;
    }

    // Use a large available size as per original implementation.
    if (elements.length > 0)
        boxCompute(elements, 10000);

    // [Align-content] — compute starting y positions per line
    int[] ys;
    ys.length = elements.length;
    int y = 0;
    for (size_t i = 0; i < elements.length; ++i)
    {
        ys[i] = y;
        y += elements[i].size;
        y += g.config.gap_y;
    }

    int remaining_space = max(0, g.size_y - y);

    final switch (g.config.align_content)
    {
    case FlexBoxConfig.AlignContent.FlexStart:
        // nothing
        break;

    case FlexBoxConfig.AlignContent.FlexEnd:
        foreach (i; 0 .. ys.length)
            ys[i] += remaining_space;
        break;

    case FlexBoxConfig.AlignContent.Center:
        foreach (i; 0 .. ys.length)
            ys[i] += remaining_space / 2;
        break;

    case FlexBoxConfig.AlignContent.Stretch:
        {
            for (int i = cast(int) ys.length - 1; i >= 0; --i)
            {
                int shifted = remaining_space * (i + 0) / (i + 1);
                ys[i] += shifted;
                int consumed = remaining_space - shifted;
                elements[i].size += consumed;
                remaining_space -= consumed;
            }
            break;
        }

    case FlexBoxConfig.AlignContent.SpaceBetween:
        {
            for (int i = cast(int) ys.length - 1; i >= 1; --i)
            {
                ys[i] += remaining_space;
                remaining_space = remaining_space * (i - 1) / i;
            }
            break;
        }

    case FlexBoxConfig.AlignContent.SpaceAround:
        {
            for (int i = cast(int) ys.length - 1; i >= 0; --i)
            {
                ys[i] += remaining_space * (2 * i + 1) / (2 * i + 2);
                remaining_space = remaining_space * (2 * i) / (2 * i + 2);
            }
            break;
        }

    case FlexBoxConfig.AlignContent.SpaceEvenly:
        {
            for (int i = cast(int) ys.length - 1; i >= 0; --i)
            {
                ys[i] += remaining_space * (i + 1) / (i + 2);
                remaining_space = remaining_space * (i + 1) / (i + 2);
            }
            break;
        }
    }

    // [Align items] — set each block's y and dim_y based on per-line element
    foreach (li; 0 .. g.lines.length)
    {
        auto element = elements[li];
        foreach (idx; g.lines[li].blocks)
        {
            ref Block block = g.blocks[idx];
            bool stretch = (block.flex_grow_y != 0) ||
                (g.config.align_content == FlexBoxConfig.AlignContent.Stretch);
            int size = stretch ? element.size : min(element.size, block.min_size_y);

            final switch (g.config.align_items)
            {
            case FlexBoxConfig.AlignItems.FlexStart:
                {
                    block.y = ys[li];
                    block.dim_y = size;
                    break;
                }
            case FlexBoxConfig.AlignItems.Center:
                {
                    block.y = ys[li] + (element.size - size) / 2;
                    block.dim_y = size;
                    break;
                }
            case FlexBoxConfig.AlignItems.FlexEnd:
                {
                    block.y = ys[li] + element.size - size;
                    block.dim_y = size;
                    break;
                }
            case FlexBoxConfig.AlignItems.Stretch:
                {
                    block.y = ys[li];
                    block.dim_y = element.size;
                    break;
                }
            }
        }
    }

    // finalize line y, dim_y
    ys ~= g.size_y; // push back
    foreach (i; 0 .. g.lines.length)
    {
        g.lines[i].y = ys[i];
        g.lines[i].dim_y = ys[i + 1] - ys[i];
    }
}

private void justifyContent(ref Global g)
{
    foreach (ref line; g.lines)
    {
        if (line.blocks.length == 0)
            continue;

        auto lastIdx = line.blocks[$ - 1];
        auto last = g.blocks[lastIdx];
        int remaining_space = g.size_x - last.x - last.dim_x;

        final switch (g.config.justify_content)
        {
        case FlexBoxConfig.JustifyContent.FlexStart:
        case FlexBoxConfig.JustifyContent.Stretch:
            break;

        case FlexBoxConfig.JustifyContent.FlexEnd:
            {
                foreach (idx; line.blocks)
                    g.blocks[idx].x += remaining_space;
                break;
            }

        case FlexBoxConfig.JustifyContent.Center:
            {
                foreach (idx; line.blocks)
                    g.blocks[idx].x += remaining_space / 2;
                break;
            }

        case FlexBoxConfig.JustifyContent.SpaceBetween:
            {
                for (int i = cast(int) line.blocks.length - 1; i >= 1; --i)
                {
                    g.blocks[line.blocks[i]].x += remaining_space;
                    remaining_space = remaining_space * (i - 1) / i;
                }
                break;
            }

        case FlexBoxConfig.JustifyContent.SpaceAround:
            {
                for (int i = cast(int) line.blocks.length - 1; i >= 0; --i)
                {
                    g.blocks[line.blocks[i]].x += remaining_space * (2 * i + 1) / (2 * i + 2);
                    remaining_space = remaining_space * (2 * i) / (2 * i + 2);
                }
                break;
            }

        case FlexBoxConfig.JustifyContent.SpaceEvenly:
            {
                for (int i = cast(int) line.blocks.length - 1; i >= 0; --i)
                {
                    g.blocks[line.blocks[i]].x += remaining_space * (i + 1) / (i + 2);
                    remaining_space = remaining_space * (i + 1) / (i + 2);
                }
                break;
            }
        }
    }
}

void compute3(ref Global g)
{
    g.lines.length = 0;

    Line line;
    int x = 0;

    foreach (i, ref block; g.blocks)
    {
        if (x + block.min_size_x > g.size_x)
        {
            if (line.blocks.length > 0)
                g.lines ~= line;

            line = Line();
            x = 0;
        }

        block.line = cast(int) g.lines.length;
        block.line_position = cast(int) line.blocks.length;

        line.blocks ~= i;

        x += block.min_size_x + g.config.gap_x;
    }

    if (line.blocks.length > 0)
        g.lines ~= line;

    setX(g);
    justifyContent(g);
    setY(g);
}

void compute2(ref Global g)
{
    if (g.config.wrap == FlexBoxConfig.Wrap.WrapInversed)
    {
        symmetryY(g);
        compute3(g);
        symmetryY(g);
        return;
    }

    compute3(g);
}

void compute1(ref Global g)
{
    if (g.config.direction == FlexBoxConfig.Direction.RowInversed)
    {
        symmetryX(g);
        compute2(g);
        symmetryX(g);
        return;
    }

    compute2(g);
}

void compute(ref Global g)
{
    if (g.config.direction == FlexBoxConfig.Direction.Column ||
        g.config.direction == FlexBoxConfig.Direction.ColumnInversed)
    {
        symmetryXY(g);
        compute1(g);
        symmetryXY(g);
        return;
    }

    compute1(g);
}
