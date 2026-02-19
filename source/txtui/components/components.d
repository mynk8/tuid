module txtui.components.components;

import std.stdio;
import txtui.dom.dom;

/**
 * Represents a button component.
 */
class Button : Node
{
    private string label;
    private void delegate() onClick;

    this(string lbl, void delegate() clickHandler = null)
    {
        label = lbl;
        onClick = clickHandler;
    }

    override void render()
    {
        writef("[%s]", label);
        // In a real implementation, handle input for clicking
    }

    /**
     * Simulates clicking the button.
     */
    void click()
    {
        if (onClick !is null)
        {
            onClick();
        }
    }
}

/**
 * Represents a label component.
 */
class Label : Node
{
    private string text;

    this(string t)
    {
        text = t;
    }

    override void render()
    {
        write(text);
    }
}

/**
 * Represents a text input component.
 */
class TextInput : Node
{
    private string value;
    private int maxLength;

    this(int maxLen = 100)
    {
        maxLength = maxLen;
        value = "";
    }

    override void render()
    {
        writef("Input: %s", value);
        // In a real implementation, handle user input
    }

    /**
     * Sets the value of the input.
     */
    void setValue(string val)
    {
        if (val.length <= maxLength)
        {
            value = val;
        }
    }

    /**
     * Gets the current value.
     */
    string getValue()
    {
        return value;
    }
}
