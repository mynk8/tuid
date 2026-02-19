module txtui.dom.render;

import txtui.screen.box : Box;
import txtui.dom.node : Node;
import txtui.dom.selection : Selection;
import txtui.screen.screen : Screen;

void render(ref Screen screen, Node node)
{
    Selection selection;

    render(screen, node, selection);
}

void render(ref Screen screen, Node node, ref Selection selection)
{
    Box box;
    box.x_min = 0;
    box.y_min = 0;
    box.x_max = screen.dimx - 1;
    box.y_max = screen.dimy - 1;

    Node.Status status;

    node.check(&status);

    enum maxIterations = 20;

    while (status.needIteration && status.iteration < maxIterations)
    {
        node.computeRequirement();
        node.setBox(box);

        status.needIteration = false;
        status.iteration++;

        node.check(&status);
    }

    if (!selection.isEmpty())
        node.select(selection);

    if (node.requirement().focused.enabled)
    {
        auto focused = node.requirement().focused;

        screen.setCursor(
            focused.node.box_.x_max,
            focused.node.box_.y_max,
            focused.cursorShape
        );
    }
    else
    {
        screen.hideCursor();
    }

    screen.stencil = box;
    node.render(screen);
    screen.applyShader();
}
