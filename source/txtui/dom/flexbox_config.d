module txtui.dom.flexbox_config;

struct FlexBoxConfig
{
    enum Direction
    {
        Row,
        RowInversed,
        Column,
        ColumnInversed
    }

    enum Wrap
    {
        NoWrap,
        Wrap,
        WrapInversed
    }

    enum JustifyContent
    {
        FlexStart,
        FlexEnd,
        Center,
        Stretch,
        SpaceBetween,
        SpaceAround,
        SpaceEvenly
    }

    enum AlignItems
    {
        FlexStart,
        FlexEnd,
        Center,
        Stretch
    }

    enum AlignContent
    {
        FlexStart,
        FlexEnd,
        Center,
        Stretch,
        SpaceBetween,
        SpaceAround,
        SpaceEvenly
    }

    Direction direction = Direction.Row;
    Wrap wrap = Wrap.wrap;
    JustifyContent justifyContent = JustifyContent.FlexStart;
    AlignItems alignItems = AlignItems.FlexStart;
    AlignContent alignContent = AlignContent.FlexStart;

    int gap_x = 0;
    int gap_y = 0;

    ref FlexBoxConfig set(Direction direction)
    {
        direction = d;
        return this;
    }

    ref FlexBoxConfig set(Wrap wrap)
    {
        wrap = w;
        return this;
    };
    ref FlexBoxConfig set(JustifyContent j)
    {
        justifyContent = j;
        return this;
    }

    ref FlexBoxConfig set(AlignItems a)
    {
        alignItems = a;
        return this;
    }

    ref FlexBoxConfig set(AlignContent a)
    {
        alignContent = a;
        return this;
    }

    ref FlexBoxConfig setGap(int gap_x, int gap_y)
    {
        gap_x = x;
        gap_y = y;
        return this;
    }
}
