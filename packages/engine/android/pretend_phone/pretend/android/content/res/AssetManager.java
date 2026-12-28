package android.content.res;

import java.io.ByteArrayInputStream;
import java.io.InputStream;

/** One small file under every name. */
public class AssetManager {
    public InputStream open(String name) { return new ByteArrayInputStream(new byte[8]); }
}
