package android.content;

import android.database.Cursor;
import android.graphics.Bitmap;
import android.net.Uri;
import android.os.Bundle;
import android.os.CancellationSignal;
import android.util.Size;
import java.io.InputStream;

/** An empty gallery. The pretend ImageDecoder opens every address without it. */
public class ContentResolver {
    public static final String SCHEME_CONTENT = "content";

    public final Cursor query(Uri uri, String[] columns, Bundle query, CancellationSignal signal) {
        return null;
    }

    public final InputStream openInputStream(Uri uri) { return null; }

    public final Bitmap loadThumbnail(Uri uri, Size size, CancellationSignal signal) { return null; }
}
