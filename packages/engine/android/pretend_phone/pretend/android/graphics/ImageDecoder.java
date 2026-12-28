package android.graphics;

import android.content.ContentResolver;
import android.net.Uri;
import android.util.Size;

/** Every address is an image of 1600 by 1200. */
public class ImageDecoder {
    public static final int ALLOCATOR_SOFTWARE = 1;

    public static class Source {}

    public static class ImageInfo {
        public Size getSize() { return new Size(1600, 1200); }
    }

    public interface OnHeaderDecodedListener {
        void onHeaderDecoded(ImageDecoder decoder, ImageInfo info, Source source);
    }

    private int width = 1600;
    private int height = 1200;

    public static Source createSource(ContentResolver resolver, Uri uri) { return new Source(); }

    public static Bitmap decodeBitmap(Source source, OnHeaderDecodedListener listener)
            throws java.io.IOException {
        ImageDecoder decoder = new ImageDecoder();
        listener.onHeaderDecoded(decoder, new ImageInfo(), source);
        return Bitmap.createBitmap(decoder.width, decoder.height, Bitmap.Config.ARGB_8888);
    }

    public void setTargetSize(int width, int height) {
        this.width = width;
        this.height = height;
    }

    public void setAllocator(int allocator) {}

    public int getAllocator() { return 0; }

    public void setTargetColorSpace(ColorSpace space) {}
}
