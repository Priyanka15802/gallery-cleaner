import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URI;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.MessageDigest;
import java.util.Arrays;
import java.util.Collections;
import java.util.Map;
import java.util.Set;
import java.util.TreeMap;
import java.util.TreeSet;
import java.util.function.BiConsumer;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.zip.ZipEntry;
import java.util.zip.ZipFile;

/**
 * Looks at an unsigned Play bundle before the owner's Mac signs it: its id, its version, its
 * permissions, and whether GitHub built exactly this file from main. The full check, with
 * symbols and memory pages, is check_bundle.py, which GitHub runs before it hands the file out.
 * This one is in Java because the Mac has nothing else.
 *
 * <p>Usage: java CheckUpload.java file.aab app-id owner/repository yes|no [--rehearsal]
 * Yes or no: whether a search goes on behind other apps in it. release_common.sh says so.
 */
public class CheckUpload {
  static final Set<String> FORBIDDEN = Set.of(
      "android.permission.INTERNET",
      "com.google.android.gms.permission.AD_ID",
      "android.permission.ACCESS_ADSERVICES_AD_ID");
  static final Pattern ABOUT_PHOTOS =
      Pattern.compile(".*\\.(READ_MEDIA_\\w+|\\w+_EXTERNAL_STORAGE|ACCESS_MEDIA_LOCATION|MANAGE_MEDIA)");
  static final Set<String> PHOTOS = Set.of(
      "android.permission.READ_MEDIA_IMAGES",
      "android.permission.READ_MEDIA_VISUAL_USER_SELECTED",
      "android.permission.READ_EXTERNAL_STORAGE",
      "android.permission.READ_MEDIA_VIDEO");

  static final Set<String> BEHIND = Set.of(
      "android.permission.FOREGROUND_SERVICE",
      "android.permission.FOREGROUND_SERVICE_DATA_SYNC",
      "android.permission.WAKE_LOCK");
  static final Pattern ABOUT_BEHIND = Pattern.compile("android\\.permission\\.(FOREGROUND_SERVICE.*|WAKE_LOCK)");

  static class Problem extends Exception {
    Problem(String text) {
      super(text);
    }
  }

  /** GitHub wants to know who asks. sign_upload.sh then asks the owner for a token and tries again. */
  static class NobodySignedIn extends Problem {
    NobodySignedIn(String text) {
      super(text);
    }
  }

  static final int NOBODY_SIGNED_IN = 3;

  public static void main(String[] args) throws Exception {
    try {
      boolean rehearsal = args.length == 5 && args[4].equals("--rehearsal");
      if ((args.length != 4 && !rehearsal) || !Set.of("yes", "no").contains(args[3])) {
        throw new Problem("Usage: file.aab app-id owner/repository yes|no [--rehearsal]");
      }
      Path file = Path.of(args[0]);
      look(file, args[1], args[3].equals("yes") ? BEHIND : Set.of());
      origin(sha256(file), args[2], rehearsal);
    } catch (NobodySignedIn problem) {
      System.err.println(problem.getMessage());
      System.exit(NOBODY_SIGNED_IN);
    } catch (Problem problem) {
      System.err.println("Problem: " + problem.getMessage());
      System.exit(1);
    }
  }

  // What is in the file.

  static void look(Path file, String appId, Set<String> behind) throws IOException, Problem {
    Map<String, String> root = new TreeMap<>();
    Set<String> permissions = new TreeSet<>();
    try (ZipFile zip = new ZipFile(file.toFile())) {
      for (ZipEntry entry : Collections.list(zip.entries())) {
        String name = entry.getName();
        if (name.matches("META-INF/[^/]+\\.(SF|RSA|DSA|EC)")) throw new Problem("The file is signed already.");
        if (!name.matches("[^/]+/manifest/AndroidManifest\\.xml")) continue;
        byte[] manifest;
        try (InputStream in = zip.getInputStream(entry)) {
          manifest = in.readAllBytes();
        }
        elements(manifest, (tag, attributes) -> {
          if (tag.startsWith("uses-permission")) permissions.add(attributes.getOrDefault("name", ""));
          if (tag.equals("manifest") && name.startsWith("base/")) root.putAll(attributes);
        });
      }
    } catch (java.util.zip.ZipException | IndexOutOfBoundsException | IllegalArgumentException broken) {
      throw new Problem("The file is damaged. Download the zip again.");
    }
    if (!appId.equals(root.get("package"))) throw new Problem("The app's id is " + root.get("package") + ", not " + appId + ".");
    String version = root.get("versionName");
    String number = root.get("versionCode");
    if (!file.getFileName().toString().endsWith("android-" + version + "-" + number + ".aab")) {
      throw new Problem("The version inside is " + version + " (" + number + "), but the file has another name.");
    }
    for (String permission : permissions) {
      if (FORBIDDEN.contains(permission)) throw new Problem("The app asks for " + permission + ".");
      if (ABOUT_PHOTOS.matcher(permission).matches() && !PHOTOS.contains(permission)) {
        throw new Problem("The app asks for " + permission + ", which does not belong here.");
      }
      if (ABOUT_BEHIND.matcher(permission).matches() && !behind.contains(permission)) {
        throw new Problem("The app asks for " + permission + ", which Google Play does not know of yet.");
      }
    }
    if (!permissions.containsAll(behind)) throw new Problem("The app cannot search behind other apps, although it should.");
    System.out.println("  App id:      " + appId);
    System.out.println("  Version:     " + version + " (" + number + ")");
    System.out.println("  Permissions: no internet, no advertising ID. It asks for:");
    for (String permission : permissions) System.out.println("    " + permission);
    if (!behind.isEmpty()) {
      System.out.println("  A search goes on behind other apps in it. Google Play wants to be told: second_upload.md.");
    }
  }

  /** A manifest in a bundle is an aapt.pb.XmlNode. check_bundle.py explains the numbers. */
  static void elements(byte[] node, BiConsumer<String, Map<String, String>> found) {
    fields(node, (number, element) -> {
      if (number != 1) return;
      String[] tag = {""};
      Map<String, String> attributes = new TreeMap<>();
      fields(element, (field, value) -> {
        if (field == 3) tag[0] = text(value);
        if (field == 4) {
          String[] pair = {"", ""};
          fields(value, (part, content) -> {
            if (part == 2) pair[0] = text(content);
            if (part == 3) pair[1] = text(content);
          });
          attributes.put(pair[0], pair[1]);
        }
      });
      found.accept(tag[0], attributes);
      fields(element, (field, value) -> {
        if (field == 5) elements(value, found);
      });
    });
  }

  /** Calls found for each field of a protobuf message that holds bytes. */
  static void fields(byte[] data, BiConsumer<Integer, byte[]> found) {
    int[] at = {0};
    while (at[0] < data.length) {
      long tag = varint(data, at);
      switch ((int) (tag & 7)) {
        case 0 -> varint(data, at);
        case 1 -> at[0] += 8;
        case 5 -> at[0] += 4;
        case 2 -> {
          long size = varint(data, at);
          if (size < 0 || size > data.length - at[0]) throw new IllegalArgumentException("ends too early");
          found.accept((int) (tag >>> 3), Arrays.copyOfRange(data, at[0], at[0] + (int) size));
          at[0] += (int) size;
        }
        default -> throw new IllegalArgumentException("unknown wire type");
      }
    }
  }

  static long varint(byte[] data, int[] at) {
    long value = 0;
    for (int shift = 0; ; shift += 7) {
      byte next = data[at[0]++];
      value |= (long) (next & 0x7F) << shift;
      if (next >= 0) return value;
    }
  }

  static String text(byte[] bytes) {
    return new String(bytes, StandardCharsets.UTF_8);
  }

  static String sha256(Path file) throws Exception {
    MessageDigest digest = MessageDigest.getInstance("SHA-256");
    try (InputStream in = Files.newInputStream(file)) {
      byte[] part = new byte[1 << 16];
      for (int size; (size = in.read(part)) > 0; ) digest.update(part, 0, size);
    }
    StringBuilder hex = new StringBuilder();
    for (byte b : digest.digest()) hex.append(String.format("%02x", b));
    return hex.toString();
  }

  // Where the file comes from.

  /**
   * upload.yml stores each bundle under a name that holds the file's SHA-256. Only a run in the
   * repository can do that, and GitHub writes down for which branch it ran.
   */
  static void origin(String sha, String repository, boolean rehearsal) throws Problem {
    String api = "https://api.github.com/repos/" + repository + "/actions/";
    String stored = ask(api + "artifacts?name=upload-" + sha);
    Matcher runs = Pattern.compile("\"workflow_run\"\\s*:\\s*(\\{[^}]*\\})").matcher(stored);
    boolean known = false;
    while (runs.find()) {
      known = true;
      String id = value(runs.group(1), "id");
      String commit = value(runs.group(1), "head_sha");
      String run = ask(api + "runs/" + id);
      boolean own = value(runs.group(1), "head_repository_id").equals(value(runs.group(1), "repository_id"));
      boolean fromMain = value(runs.group(1), "head_branch").equals("main")
          && Set.of("schedule", "workflow_dispatch", "push").contains(value(run, "event"))
          && value(run, "path").matches("\\.github/workflows/(upload|nightly)\\.yml(@.*)?");
      if (own && (fromMain || rehearsal)) {
        System.out.println("  Built by GitHub from " + (fromMain ? "main" : "a branch, which only a rehearsal may use")
            + ", change " + commit.substring(0, Math.min(7, commit.length())) + ":");
        System.out.println("    https://github.com/" + repository + "/actions/runs/" + id);
        return;
      }
    }
    throw new Problem(known
        ? "GitHub built this file, but not from main."
        : "GitHub does not know this file. It was changed, or it is older than 90 days. Download the zip again.");
  }

  /** One value from GitHub's answer, or nothing. A quote inside a text has a backslash, so it cannot pass for a key. */
  static String value(String json, String key) {
    Matcher found = Pattern.compile("(?<!\\\\)\"" + key + "\"\\s*:\\s*\"?([^\",}\\s]*)").matcher(json);
    return found.find() ? found.group(1) : "";
  }

  static String ask(String address) throws Problem {
    try {
      HttpURLConnection connection = (HttpURLConnection) URI.create(address).toURL().openConnection();
      connection.setConnectTimeout(20_000);
      connection.setReadTimeout(20_000);
      connection.setRequestProperty("Accept", "application/vnd.github+json");
      // GitHub's own machines set this. Many of them share one address, and GitHub answers
      // each address without a name only 60 times an hour. On the owner's Mac sign_upload.sh
      // sets it once the code is private. It is never printed and never written down.
      String token = System.getenv("GH_TOKEN");
      boolean named = token != null && !token.isEmpty();
      if (named) {
        connection.setRequestProperty("Authorization", "Bearer " + token);
        // The token must not go anywhere else.
        connection.setInstanceFollowRedirects(false);
      }
      int status = connection.getResponseCode();
      boolean tooOften = status == 429
          || status == 403 && (!named || "0".equals(connection.getHeaderField("x-ratelimit-remaining"))
              || connection.getHeaderField("retry-after") != null);
      if (tooOften) throw new Problem("GitHub has been asked too often. Try again in an hour.");
      // A private repository looks as if it did not exist.
      if (status == 401) throw new NobodySignedIn("GitHub does not know this token. It is wrong, or its time is over.");
      if (status == 403 || status == 404) {
        throw new NobodySignedIn(named
            ? "This token may not see where the file was built."
            : "The code is private now, so GitHub says only to you where the file was built.");
      }
      if (status != 200) throw new Problem("GitHub could not say where the file was built (answer " + status + "). Try again later.");
      ByteArrayOutputStream answer = new ByteArrayOutputStream();
      try (InputStream in = connection.getInputStream()) {
        in.transferTo(answer);
      }
      return answer.toString(StandardCharsets.UTF_8);
    } catch (IOException offline) {
      throw new Problem("GitHub could not be reached, so nobody can say where the file was built. Is the Mac online?");
    }
  }
}
