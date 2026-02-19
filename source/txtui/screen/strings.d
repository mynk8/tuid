module txtui.screen.strings;

import std.uni : graphemeStride;
import std.utf : decode;
import std.array : appender;

/// Returns the display width (number of terminal columns) of a UTF-8 string.
/// Fullwidth characters (CJK, etc.) count as 2; combining marks and control
/// characters count as 0; everything else counts as 1.
int stringWidth(string input) @safe pure
{
    int width = 0;
    size_t i = 0;
    while (i < input.length)
    {
        immutable size_t glen = graphemeStride(input, i);
        width += graphemeWidth(input, i, glen);
        i += glen;
    }
    return width;
}

/// Split a UTF-8 string into its glyphs (grapheme clusters).  Each glyph
/// occupies one slot in the returned array.  After every fullwidth glyph an
/// empty string is inserted so that the array length equals the number of
/// terminal cells the string would occupy.
string[] utf8ToGlyphs(string input) @safe pure
{
    auto result = appender!(string[])();
    size_t i = 0;
    while (i < input.length)
    {
        immutable size_t glen = graphemeStride(input, i);
        string glyph = input[i .. i + glen];
        int w = graphemeWidth(input, i, glen);
        result.put(glyph);
        // Fullwidth glyph → insert an empty placeholder for the second cell.
        if (w == 2)
            result.put("");
        i += glen;
    }
    return result.data;
}

/// Map every terminal cell drawn by |input| to the index of the glyph that
/// occupies that cell.  Half-width glyphs produce one entry; fullwidth glyphs
/// produce two entries (both with the same glyph index).
int[] cellToGlyphIndex(string input) @safe pure
{
    auto result = appender!(int[])();
    int glyphIdx = 0;
    size_t i = 0;
    while (i < input.length)
    {
        immutable size_t glen = graphemeStride(input, i);
        int w = graphemeWidth(input, i, glen);
        if (w >= 1)
            result.put(glyphIdx);
        if (w >= 2)
            result.put(glyphIdx);
        glyphIdx++;
        i += glen;
    }
    return result.data;
}

/// Return the display width of the grapheme cluster starting at byte offset
/// |start| with byte length |glen| in |input|.
private int graphemeWidth(string input, size_t start, size_t glen) @safe pure
{
    if (glen == 0)
        return 0;

    // Decode the first code point of the grapheme — its width determines
    // the column width of the whole cluster.
    size_t idx = start;
    dchar cp = decode(input, idx);

    if (isControlChar(cp))
        return 0;

    return isWide(cp) ? 2 : 1;
}

/// Returns true for control characters that should have zero display width.
private bool isControlChar(dchar cp) @safe pure nothrow @nogc
{
    // C0 controls except HT (we treat tab as 0-width here too, consistent
    // with most TUI frameworks that handle tabs separately).
    if (cp <= 0x001F)
        return true;
    // DEL
    if (cp == 0x007F)
        return true;
    // C1 controls
    if (cp >= 0x0080 && cp <= 0x009F)
        return true;
    // Soft hyphen
    if (cp == 0x00AD)
        return true;
    // Zero-width characters
    if (cp == 0x200B) // ZERO WIDTH SPACE
        return true;
    if (cp == 0x200C) // ZERO WIDTH NON-JOINER
        return true;
    if (cp == 0x200D) // ZERO WIDTH JOINER
        return true;
    if (cp == 0x2060) // WORD JOINER
        return true;
    if (cp == 0xFEFF) // BOM / ZERO WIDTH NO-BREAK SPACE
        return true;
    // Bi-directional formatting
    if (cp >= 0x200E && cp <= 0x200F)
        return true;
    if (cp >= 0x202A && cp <= 0x202E)
        return true;
    if (cp >= 0x2066 && cp <= 0x2069)
        return true;
    // Interlinear annotation anchors
    if (cp >= 0xFFF9 && cp <= 0xFFFB)
        return true;
    // Tags block
    if (cp >= 0xE0001 && cp <= 0xE007F)
        return true;
    // Variation selectors
    if (cp >= 0xFE00 && cp <= 0xFE0F)
        return true;
    if (cp >= 0xE0100 && cp <= 0xE01EF)
        return true;

    return false;
}

/// Returns true if the code point is East Asian Fullwidth or Wide,
/// meaning it occupies two terminal columns.
///
/// Based on Unicode East Asian Width property and the wcwidth algorithm.
private bool isWide(dchar cp) @safe pure nothrow @nogc
{
    // Hangul Jamo (initial consonants)
    if (cp >= 0x1100 && cp <= 0x115F)
        return true;

    // Hangul Jamo Extended-A
    if (cp >= 0xA960 && cp <= 0xA97C)
        return true;

    // Hangul Syllables
    if (cp >= 0xAC00 && cp <= 0xD7A3)
        return true;

    // Hangul Jamo Extended-B (trailing)
    if (cp >= 0xD7B0 && cp <= 0xD7FB)
        return true;

    // CJK Radicals Supplement .. Ideographic Description Characters
    if (cp >= 0x2E80 && cp <= 0x303E)
        return true;

    // Hiragana .. Katakana
    if (cp >= 0x3041 && cp <= 0x30FF)
        return true;

    // Bopomofo
    if (cp >= 0x3100 && cp <= 0x312F)
        return true;

    // Hangul Compatibility Jamo
    if (cp >= 0x3130 && cp <= 0x318F)
        return true;

    // Kanbun .. CJK Strokes
    if (cp >= 0x3190 && cp <= 0x31BF)
        return true;

    // Katakana Phonetic Extensions
    if (cp >= 0x31F0 && cp <= 0x31FF)
        return true;

    // Enclosed CJK Letters and Months
    if (cp >= 0x3200 && cp <= 0x32FF)
        return true;

    // CJK Compatibility
    if (cp >= 0x3300 && cp <= 0x33FF)
        return true;

    // CJK Unified Ideographs Extension A
    if (cp >= 0x3400 && cp <= 0x4DBF)
        return true;

    // CJK Unified Ideographs
    if (cp >= 0x4E00 && cp <= 0x9FFF)
        return true;

    // Yi Syllables and Radicals
    if (cp >= 0xA000 && cp <= 0xA4CF)
        return true;

    // CJK Compatibility Ideographs
    if (cp >= 0xF900 && cp <= 0xFAFF)
        return true;

    // Vertical Forms
    if (cp >= 0xFE10 && cp <= 0xFE19)
        return true;

    // CJK Compatibility Forms
    if (cp >= 0xFE30 && cp <= 0xFE4F)
        return true;

    // Small Form Variants
    if (cp >= 0xFE50 && cp <= 0xFE6F)
        return true;

    // Fullwidth Forms (fullwidth ASCII variants, fullwidth brackets, etc.)
    if (cp >= 0xFF01 && cp <= 0xFF60)
        return true;

    // Fullwidth Signs (¢, £, ¥, ₩, etc.)
    if (cp >= 0xFFE0 && cp <= 0xFFE6)
        return true;

    // Left/Right angle brackets (sometimes classified as wide)
    if (cp == 0x2329 || cp == 0x232A)
        return true;

    // Miscellaneous Symbols and Pictographs, Emoticons, etc.
    // Most emoji are rendered as fullwidth in modern terminals.
    if (cp >= 0x1F000 && cp <= 0x1F02F) // Mahjong Tiles, Domino Tiles
        return true;
    if (cp >= 0x1F0A0 && cp <= 0x1F0FF) // Playing Cards
        return true;
    if (cp >= 0x1F100 && cp <= 0x1F1FF) // Enclosed Alphanumeric Supplement
        return true;
    if (cp >= 0x1F200 && cp <= 0x1F2FF) // Enclosed Ideographic Supplement
        return true;
    if (cp >= 0x1F300 && cp <= 0x1F5FF) // Misc Symbols & Pictographs
        return true;
    if (cp >= 0x1F600 && cp <= 0x1F64F) // Emoticons
        return true;
    if (cp >= 0x1F680 && cp <= 0x1F6FF) // Transport & Map Symbols
        return true;
    if (cp >= 0x1F700 && cp <= 0x1F77F) // Alchemical Symbols
        return true;
    if (cp >= 0x1F780 && cp <= 0x1F7FF) // Geometric Shapes Extended
        return true;
    if (cp >= 0x1F800 && cp <= 0x1F8FF) // Supplemental Arrows-C
        return true;
    if (cp >= 0x1F900 && cp <= 0x1F9FF) // Supplemental Symbols & Pictographs
        return true;
    if (cp >= 0x1FA00 && cp <= 0x1FA6F) // Chess Symbols
        return true;
    if (cp >= 0x1FA70 && cp <= 0x1FAFF) // Symbols and Pictographs Extended-A
        return true;

    // Regional Indicator Symbols (flag pairs)
    if (cp >= 0x1F1E0 && cp <= 0x1F1FF)
        return true;

    // CJK Unified Ideographs Extension B
    if (cp >= 0x20000 && cp <= 0x2A6DF)
        return true;

    // CJK Unified Ideographs Extension C
    if (cp >= 0x2A700 && cp <= 0x2B73F)
        return true;

    // CJK Unified Ideographs Extension D
    if (cp >= 0x2B740 && cp <= 0x2B81F)
        return true;

    // CJK Unified Ideographs Extension E
    if (cp >= 0x2B820 && cp <= 0x2CEAF)
        return true;

    // CJK Unified Ideographs Extension F
    if (cp >= 0x2CEB0 && cp <= 0x2EBEF)
        return true;

    // CJK Compatibility Ideographs Supplement
    if (cp >= 0x2F800 && cp <= 0x2FA1F)
        return true;

    // CJK Unified Ideographs Extension G
    if (cp >= 0x30000 && cp <= 0x3134F)
        return true;

    // CJK Unified Ideographs Extension H
    if (cp >= 0x31350 && cp <= 0x323AF)
        return true;

    return false;
}

unittest
{
    // ASCII
    assert(stringWidth("hello") == 5);
    assert(stringWidth("") == 0);
    assert(stringWidth(" ") == 1);

    // Empty glyphs
    assert(utf8ToGlyphs("").length == 0);
    assert(cellToGlyphIndex("").length == 0);

    // Simple ASCII
    {
        auto glyphs = utf8ToGlyphs("abc");
        assert(glyphs.length == 3);
        assert(glyphs[0] == "a");
        assert(glyphs[1] == "b");
        assert(glyphs[2] == "c");

        auto cells = cellToGlyphIndex("abc");
        assert(cells.length == 3);
        assert(cells[0] == 0);
        assert(cells[1] == 1);
        assert(cells[2] == 2);
    }

    // CJK fullwidth character (U+4E16 = '世')
    {
        assert(stringWidth("世") == 2);
        auto glyphs = utf8ToGlyphs("世");
        assert(glyphs.length == 2); // glyph + empty placeholder
        assert(glyphs[0] == "世");
        assert(glyphs[1] == "");

        auto cells = cellToGlyphIndex("世");
        assert(cells.length == 2);
        assert(cells[0] == 0);
        assert(cells[1] == 0);
    }

    // Mixed ASCII and CJK: "a世b"
    {
        assert(stringWidth("a世b") == 4); // 1 + 2 + 1
        auto glyphs = utf8ToGlyphs("a世b");
        assert(glyphs.length == 4); // "a", "世", "", "b"
        assert(glyphs[0] == "a");
        assert(glyphs[1] == "世");
        assert(glyphs[2] == "");
        assert(glyphs[3] == "b");

        auto cells = cellToGlyphIndex("a世b");
        assert(cells.length == 4);
        assert(cells[0] == 0); // 'a'
        assert(cells[1] == 1); // '世' cell 1
        assert(cells[2] == 1); // '世' cell 2
        assert(cells[3] == 2); // 'b'
    }

    // Combining character: 'e' + combining acute accent (U+0301)
    {
        string combined = "e\u0301"; // é as two code points
        assert(stringWidth(combined) == 1);
        auto glyphs = utf8ToGlyphs(combined);
        assert(glyphs.length == 1);

        auto cells = cellToGlyphIndex(combined);
        assert(cells.length == 1);
        assert(cells[0] == 0);
    }
}
