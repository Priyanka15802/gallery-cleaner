package com.google.mlkit.vision.text;

import android.graphics.Rect;
import java.util.List;

public class Text {
    public static class TextBlock {
        public List<Line> getLines() { return List.of(); }
    }

    public static class Line {
        public String getText() { return ""; }

        public Rect getBoundingBox() { return null; }

        public float getConfidence() { return 1; }
    }

    public List<TextBlock> getTextBlocks() { return List.of(); }
}
