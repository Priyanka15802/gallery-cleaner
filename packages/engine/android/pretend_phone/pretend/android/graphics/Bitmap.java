package android.graphics;

/** Only a size. */
public class Bitmap {
    public enum Config { ARGB_8888 }

    private final int width;
    private final int height;

    private Bitmap(int width, int height) {
        this.width = width;
        this.height = height;
    }

    public static Bitmap createBitmap(int width, int height, Config config) {
        return new Bitmap(width, height);
    }

    public static Bitmap createBitmap(Bitmap from, int x, int y, int width, int height) {
        return new Bitmap(width, height);
    }

    public static Bitmap createScaledBitmap(Bitmap from, int width, int height, boolean filter) {
        return width == from.width && height == from.height ? from : new Bitmap(width, height);
    }

    public int getWidth() { return width; }

    public int getHeight() { return height; }

    public Config getConfig() { return Config.ARGB_8888; }

    public boolean hasAlpha() { return false; }

    public void recycle() {}

    public void copyPixelsToBuffer(java.nio.Buffer into) {}

    public void getPixels(int[] into, int offset, int stride, int x, int y, int w, int h) {}
}
