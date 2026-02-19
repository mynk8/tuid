module txtui.dom.requirement;

import txtui.screen.box : Box;
import txtui.screen.screen : Screen;

struct Requirement
{
    int min_y = 0;
    int min_x = 0;

    int flex_grow_x = 0;
    int flex_grow_y = 0;
    int flex_shrink_x = 0;
    int flex_shrink_y = 0;

    struct Focused
    {
        bool enabled = false;
        Box box;

        Node* node = nullptr;
        Screen.Cursor.Shape cursor_shape = Screen.Cursor.Shape.Hidden;

        bool component_active = false;

        bool prefer(Focused other) const
        {
            if (!enabled)
                return true;
            if (!other.enabled)
                return false;

            return other.component_active && !component_active;
        }
    }
}
