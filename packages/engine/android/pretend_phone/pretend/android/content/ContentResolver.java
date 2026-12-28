package android.content;

import android.database.Cursor;
import android.net.Uri;
import android.os.Bundle;
import android.os.CancellationSignal;
import java.io.InputStream;

/** An empty gallery. The pretend ImageDecoder opens every address without it. */
public class ContentResolver {
    public static final String SCHEME_CONTENT = "content";

    public final Cursor query(Uri uri, String[] columns, Bundle query, CancellationSignal signal) {
        return null;
    }

    public final InputStream openInputStream(Uri uri) { return null; }
}
