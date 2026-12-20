package app.vignettes.cbr;

import android.os.Handler;
import android.os.Looper;

import com.github.junrar.Archive;
import com.github.junrar.exception.UnsupportedRarEncryptedException;
import com.github.junrar.rarfile.FileHeader;

import java.io.BufferedOutputStream;
import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.OutputStream;
import java.util.Locale;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/** Extraction CBR/RAR (RAR4 et RAR5) avec junrar, hors du thread principal. */
public class CbrPlugin implements FlutterPlugin, MethodChannel.MethodCallHandler {
    private MethodChannel channel;
    private ExecutorService executor;
    private final Handler main = new Handler(Looper.getMainLooper());

    @Override
    public void onAttachedToEngine(FlutterPluginBinding binding) {
        channel = new MethodChannel(binding.getBinaryMessenger(), "app.vignettes/cbr");
        channel.setMethodCallHandler(this);
        executor = Executors.newSingleThreadExecutor();
    }

    @Override
    public void onDetachedFromEngine(FlutterPluginBinding binding) {
        channel.setMethodCallHandler(null);
        executor.shutdown();
    }

    @Override
    public void onMethodCall(MethodCall call, MethodChannel.Result result) {
        if (!"extract".equals(call.method)) {
            result.notImplemented();
            return;
        }
        final String archive = call.argument("archive");
        final String dest = call.argument("dest");
        if (archive == null || dest == null) {
            result.error("args", "Arguments manquants", null);
            return;
        }
        executor.execute(() -> {
            try {
                extract(new File(archive), new File(dest));
                main.post(() -> result.success(null));
            } catch (UnsupportedRarEncryptedException e) {
                main.post(() -> result.error("encrypted", "Archive RAR chiffrée", null));
            } catch (Throwable e) {
                final String msg = e.getClass().getSimpleName() + (e.getMessage() != null ? " : " + e.getMessage() : "");
                main.post(() -> result.error("rar", msg, null));
            }
        });
    }

    /** Extrait les images en conservant les chemins relatifs (sans sortir du dossier cible). */
    static void extract(File archiveFile, File dest) throws Exception {
        if (!dest.exists() && !dest.mkdirs()) throw new IOException("Dossier impossible à créer : " + dest);
        final String root = dest.getCanonicalPath() + File.separator;
        try (Archive arc = new Archive(archiveFile)) {
            for (FileHeader h : arc.getFileHeaders()) {
                if (h.isDirectory()) continue;
                final String name = h.getFileName().replace('\\', '/');
                if (!isImage(name)) continue;
                final File out = new File(dest, name);
                if (!out.getCanonicalPath().startsWith(root)) continue;
                final File parent = out.getParentFile();
                if (parent != null && !parent.exists() && !parent.mkdirs()) {
                    throw new IOException("Dossier impossible à créer : " + parent);
                }
                try (OutputStream os = new BufferedOutputStream(new FileOutputStream(out))) {
                    arc.extractFile(h, os);
                }
            }
        }
    }

    static boolean isImage(String path) {
        final int slash = path.lastIndexOf('/');
        final String name = path.substring(slash + 1);
        if (name.startsWith(".") || path.contains("__MACOSX/")) return false;
        final int dot = name.lastIndexOf('.');
        if (dot < 0) return false;
        switch (name.substring(dot + 1).toLowerCase(Locale.ROOT)) {
            case "jpg": case "jpeg": case "png": case "webp": case "gif": case "bmp": case "jfif":
                return true;
            default:
                return false;
        }
    }
}
