module txtui.dom.flexbox;

import std.algorithm : min, max, swap;
import txtui.dom.node : Node;
import txtui.dom.element : Element;
import txtui.dom.flexbox_config : FlexBoxConfig;
import txtui.dom.requirement : Requirement;
import txtui.dom.flexbox_helper : Global, Block, Line, compute;
import txtui.dom.selection : Selection;
import txtui.screen.box : Box;

alias Elements = Node[];

private void normalizeDirection(ref FlexBoxConfig.Direction d)
{
    final switch (d)
    {
    case FlexBoxConfig.Direction.Row:
    case FlexBoxConfig.Direction.RowInversed:
        d = FlexBoxConfig.Direction.Row;
        break;
    case FlexBoxConfig.Direction.Column:
    case FlexBoxConfig.Direction.ColumnInversed:
        d = FlexBoxConfig.Direction.Column;
        break;
    }
}

private void normalizeAlignContent(ref FlexBoxConfig.AlignContent alignContent)
{
    alignContent = FlexBoxConfig.AlignContent.FlexStart;
}

private void normalizeJustifyContent(ref FlexBoxConfig.JustifyContent justifyContent)
{
    justifyContent = FlexBoxConfig.JustifyContent.FlexStart;
}

private void normalizeWrap(ref FlexBoxConfig.Wrap w)
{
    w = FlexBoxConfig.Wrap.Wrap;
}

private FlexBoxConfig normalizeConfig(FlexBoxConfig c)
{
    normalizeDirection(c.direction);
    normalizeWrap(c.wrap);
    normalizeJustifyContent(c.justifyContent);
    normalizeAlignContent(c.alignContent);
    return c;
}

class FlexBox : Node
{
    int asked_ = 6000;
    bool need_iteration_ = true;
    FlexBoxConfig config_;
    FlexBoxConfig config_normalized_;
    Global global_;

    this(Node[] children, FlexBoxConfig c)
    {
        super(children);
        config_ = c;
        config_normalized_ = normalizeConfig(c);

        requirement_.flex_grow_x = 1;
        requirement_.flex_grow_y = 0;

        if (config_.direction == FlexBoxConfig.Direction.Column ||
            config_.direction == FlexBoxConfig.Direction.ColumnInversed)
        {
            swap(requirement_.flex_grow_x, requirement_.flex_grow_y);
        }
    }

    bool isColumnOriented() const
    {
        return config_.direction == FlexBoxConfig.Direction.Column ||
            config_.direction == FlexBoxConfig.Direction.ColumnInversed;
    }

    void layout(ref Global global, bool computeRequirement = false)
    {
        global.blocks.length = 0;
        global.blocks.reserve(children_.length);

        foreach (child; children_)
        {
            Block block;
            auto req = child.requirement();

            block.min_size_x = req.min_x;
            block.min_size_y = req.min_y;

            if (!computeRequirement)
            {
                block.flex_grow_x = req.flex_grow_x;
                block.flex_grow_y = req.flex_grow_y;
                block.flex_shrink_x = req.flex_shrink_x;
                block.flex_shrink_y = req.flex_shrink_y;
            }

            global.blocks ~= block;
        }

        compute(global);
    }

    override void computeRequirement()
    {
        requirement_ = Requirement();
        foreach (child; children_)
        {
            child.computeRequirement();
        }

        global_ = Global();
        global_.config = config_normalized_;
        if (isColumnOriented())
        {
            global_.size_x = 100000;
            global_.size_y = asked_;
        }
        else
        {
            global_.size_x = asked_;
            global_.size_y = 100000;
        }

        layout(global_, true);

        if (global_.blocks.length == 0)
        {
            return;
        }

        // Compute the union of all the blocks:
        Box box;
        box.x_min = global_.blocks[0].x;
        box.y_min = global_.blocks[0].y;
        box.x_max = global_.blocks[0].x + global_.blocks[0].dim_x;
        box.y_max = global_.blocks[0].y + global_.blocks[0].dim_y;
        foreach (ref b; global_.blocks)
        {
            box.x_min = min(box.x_min, b.x);
            box.y_min = min(box.y_min, b.y);
            box.x_max = max(box.x_max, b.x + b.dim_x);
            box.y_max = max(box.y_max, b.y + b.dim_y);
        }

        requirement_.min_x = box.x_max - box.x_min;
        requirement_.min_y = box.y_max - box.y_min;
    }

    override void setBox(Box box)
    {
        super.setBox(box);

        const int asked_previous = asked_;
        asked_ = min(asked_, isColumnOriented()
                ? box.y_max - box.y_min + 1 : box.x_max - box.x_min + 1);
        need_iteration_ = (asked_ != asked_previous);

        Global global;
        global.config = config_;
        global.size_x = box.x_max - box.x_min + 1;
        global.size_y = box.y_max - box.y_min + 1;
        layout(global);

        for (size_t i = 0; i < children_.length; ++i)
        {
            auto child = children_[i];
            auto b = global.blocks[i];

            Box children_box;
            children_box.x_min = box.x_min + b.x;
            children_box.y_min = box.y_min + b.y;
            children_box.x_max = box.x_min + b.x + b.dim_x - 1;
            children_box.y_max = box.y_min + b.y + b.dim_y - 1;

            const Box intersection = Box.Intersection(children_box, box);
            child.setBox(intersection);

            need_iteration_ |= (intersection != children_box);
        }
    }

    override void select(ref Selection selection)
    {
        if (Box.Intersection(selection.getBox(), box_).IsEmpty())
        {
            return;
        }

        Selection selection_lines = isColumnOriented()
            ? selection.saturateVertical(box_) : selection.saturateHorizontal(box_);

        size_t i = 0;
        foreach (ref line; global_.lines)
        {
            Box lineBox;
            lineBox.x_min = box_.x_min + line.x;
            lineBox.x_max = box_.x_min + line.x + line.dim_x - 1;
            lineBox.y_min = box_.y_min + line.y;
            lineBox.y_max = box_.y_min + line.y + line.dim_y - 1;

            // If the line box doesn't intersect with the selection, skip it
            if (Box.Intersection(selection.getBox(), lineBox).IsEmpty())
            {
                i += line.blocks.length;
                continue;
            }

            Selection selection_line = isColumnOriented()
                ? selection_lines.saturateHorizontal(
                    lineBox) : selection_lines.saturateVertical(lineBox);

            foreach (blockIdx; line.blocks)
            {
                children_[i].select(selection_line);
                i++;
            }
        }
    }

    override void check(Status* status)
    {
        foreach (child; children_)
        {
            child.check(status);
        }

        if (status.iteration == 0)
        {
            asked_ = 6000;
            need_iteration_ = true;
        }

        status.needIteration |= need_iteration_;
    }
}

Element flexbox(Elements children, FlexBoxConfig config = FlexBoxConfig())
{
    return new FlexBox(children, config);
}

Element hflow(Elements children)
{
    return flexbox(children, FlexBoxConfig());
}

Element vflow(Elements children)
{
    FlexBoxConfig config;
    config.direction = FlexBoxConfig.Direction.Column;
    return flexbox(children, config);
}
