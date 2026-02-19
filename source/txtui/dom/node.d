module txtui.dom.node;

import txtui.screen.box : Box;
import txtui.dom.requirement : Requirement;
import txtui.dom.selection : Selection;
import txtui.screen.screen : Screen;

class Node
{
public:

    this()
    {
    }

    this(Node[] children)
    {
        children_ = children;
    }

    void computeRequirement()
    {
        if (children_.length == 0)
            return;

        foreach (child; children_)
            child.computeRequirement();

        requirement_ = children_[0].requirement();

        foreach (child; children_[1 .. $])
        {
            auto req = child.requirement();

            if (!requirement_.focused.enabled &&
                req.focused.enabled)
            {
                requirement_.focused = req.focused;
            }
        }
    }

    Requirement requirement() const
    {
        return requirement_;
    }

    void setBox(Box box)
    {
        box_ = box;
    }

    void select(ref Selection selection)
    {
        if (Box.intersection(selection.getBox(), box_).isEmpty())
            return;

        foreach (child; children_)
            child.select(selection);
    }

    void render(Screen screen)
    {
        foreach (child; children_)
            child.render(screen);
    }

    struct Status
    {
        int iteration = 0;
        bool needIteration = false;
    }

    void check(Status* status)
    {
        foreach (child; children_)
            child.check(status);

        status.needIteration |= (status.iteration == 0);
    }

    string getSelectedContent(ref Selection selection)
    {
        string content;

        foreach (child; children_)
            content ~= child.getSelectedContent(selection);

        return content;
    }

protected:

    Node[] children_;
    Requirement requirement_;
    Box box_;
}
