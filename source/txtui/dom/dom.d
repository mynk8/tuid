module txtui.dom.dom;

import std.stdio;
import std.array;

/**
 * Base class for DOM nodes in the text UI.
 */
abstract class Node
{
    protected Node[] children;
    protected Node parent;

    this()
    {
    }

    /**
     * Adds a child node.
     */
    void addChild(Node child)
    {
        children ~= child;
        child.parent = this;
    }

    /**
     * Removes a child node.
     */
    void removeChild(Node child)
    {
        import std.algorithm : remove;

        children = children.remove!(c => c is child);
        child.parent = null;
    }

    /**
     * Renders the node and its children.
     */
    abstract void render();
}

/**
 * Represents a text element in the DOM.
 */
class TextElement : Node
{
    private string text;

    this(string t)
    {
        text = t;
    }

    override void render()
    {
        write(text);
        foreach (child; children)
        {
            child.render();
        }
    }
}

/**
 * Represents a container element that can hold other elements.
 */
class Container : Node
{
    override void render()
    {
        foreach (child; children)
        {
            child.render();
        }
    }
}
