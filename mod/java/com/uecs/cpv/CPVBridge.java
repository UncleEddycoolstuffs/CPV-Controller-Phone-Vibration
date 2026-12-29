package com.uecs.cpv;

import me.zed_0xff.zombie_buddy.Exposer;

import java.io.File;
import java.io.FileWriter;
import java.lang.reflect.Method;
import java.net.DatagramPacket;
import java.net.DatagramSocket;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.net.Socket;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.LinkedBlockingQueue;

/**
 * CPV - Controller & Phone Vibration: Java bridge (ZombieBuddy).
 * Original code by Uncle Eddy Cool Stuffs (UECS). MIT License.
 *
 * Lua calls CPVJ.rumble(line):
 *   CPV1 <seq> <strength 0..1> <durationMs> <l/r/ms,...|-> <event>
 *        dest=auto|both|phone|controller mode=auto|direct|app
 *
 * Destination auto (default): phone vibrates; when a controller with a
 * motor is recognised, only the controller vibrates. dest=both vibrates
 * phone + controller together.
 *
 * Path mode auto (default): try DIRECT Android vibration from inside
 * the game process first (phone Vibrator / controller vibrator via
 * reflection, no companion app needed); if that is unavailable, fall
 * back to the CPV Android app on localhost (UDP 49331 + TCP 49332 +
 * shared bridge file). mode=direct never uses the app; mode=app is the
 * classic app-only path. status() reports android=ok/err, pad=yes/no,
 * dest and the path actually used, so a test log proves which worked.
 */
@Exposer.LuaClass(name = "CPVJ")
public final class CPVBridge {
    public static final int UDP_PORT = 49331;
    public static final int TCP_PORT = 49332;
    private static final LinkedBlockingQueue<String> QUEUE = new LinkedBlockingQueue<>();
    private static volatile boolean workerStarted = false;
    private static DatagramSocket socket;
    private static long sent = 0;
    private static volatile long acks = 0;
    private static volatile String channels = "udp=- tcp=- file=-";
    private static volatile String android = "-";
    private static volatile String pad = "-";
    private static volatile String lastDest = "auto";
    private static volatile String lastPath = "-";

    private CPVBridge() {}

    public static String version() { return "1.2.0"; }
    public static long acks() { return acks; }
    public static String ackCount() { return String.valueOf(acks); }
    public static String status() {
        return channels + " pulses=" + sent + " acksFromApp=" + acks
                + " android=" + android + " pad=" + pad
                + " dest=" + lastDest + " path=" + lastPath;
    }

    public static String hello() { return enqueue("CPV1 HELLO"); }

    public static synchronized String rumble(String line) {
        if (line == null || line.trim().isEmpty()) return "empty";
        return enqueue(line.trim());
    }

    private static synchronized String enqueue(String line) {
        sent++;
        startWorker();
        QUEUE.offer(line);
        return channels + " android=" + android + " path=" + lastPath;
    }

    private static void startWorker() {
        if (workerStarted) return;
        workerStarted = true;
        Thread t = new Thread(() -> {
            while (true) {
                try {
                    String line = QUEUE.take();
                    process(line);
                } catch (Throwable ignored) {}
            }
        }, "cpv-bridge");
        t.setDaemon(true);
        t.start();
    }

    private static void process(String line) {
        String dest = token(line, "dest=", "auto");
        String mode = token(line, "mode=", "auto");
        lastDest = dest;
        boolean hello = line.startsWith("CPV1 HELLO");
        if (!hello && !"app".equals(mode)) {
            String direct = directVibrate(line, dest);
            android = direct.startsWith("ok") ? "ok" : direct;
            if (direct.startsWith("ok")) {
                lastPath = "direct";
                if (!"auto".equals(mode)) return; // direct-only: done
                return; // auto: direct worked, app would double-vibrate
            }
            if ("direct".equals(mode)) { lastPath = "direct-failed"; return; }
        }
        // app path (classic, or auto fallback, or hello probe)
        lastPath = hello ? "hello" : "app";
        channels = "udp=" + sendUdp(line)
                + " tcp=" + sendTcp(line)
                + " file=" + writeBridgeFile(line);
    }

    private static String token(String line, String key, String fallback) {
        for (String part : line.split("\\s+")) {
            if (part.startsWith(key)) return part.substring(key.length());
        }
        return fallback;
    }

    // ------------------------------------------------ direct Android path
    // Reflection only: this jar compiles without android.jar and runs
    // inside Zomdroid. Every step is guarded; any failure returns an
    // err string and the app fallback takes over in auto mode.

    private static Object androidContext() throws Exception {
        try {
            Class<?> at = Class.forName("android.app.ActivityThread");
            Object app = at.getMethod("currentApplication").invoke(null);
            if (app != null) return app;
        } catch (Throwable ignored) {}
        Class<?> ag = Class.forName("android.app.AppGlobals");
        return ag.getMethod("getInitialApplication").invoke(null);
    }

    private static Object call(Object target, String name) throws Exception {
        Method m = target.getClass().getMethod(name);
        return m.invoke(target);
    }

    private static boolean hasVibrator(Object vibrator) {
        if (vibrator == null) return false;
        try {
            Object v = call(vibrator, "hasVibrator");
            return v instanceof Boolean && (Boolean) v;
        } catch (Throwable t) { return false; }
    }

    private static Object phoneVibrator(Object ctx) {
        try {
            try {
                Object vm = ctx.getClass()
                        .getMethod("getSystemService", String.class)
                        .invoke(ctx, "vibrator_manager");
                if (vm != null) {
                    Object v = call(vm, "getDefaultVibrator");
                    if (hasVibrator(v)) return v;
                }
            } catch (Throwable ignored) {}
            Object v = ctx.getClass()
                    .getMethod("getSystemService", String.class)
                    .invoke(ctx, "vibrator");
            return hasVibrator(v) ? v : null;
        } catch (Throwable t) { return null; }
    }

    private static List<Object> controllerVibrators() {
        List<Object> out = new ArrayList<>();
        try {
            Class<?> idClass = Class.forName("android.view.InputDevice");
            int gamepad = idClass.getField("SOURCE_GAMEPAD").getInt(null);
            int joystick = idClass.getField("SOURCE_JOYSTICK").getInt(null);
            int[] ids = (int[]) idClass.getMethod("getDeviceIds").invoke(null);
            Method getDevice = idClass.getMethod("getDevice", int.class);
            for (int id : ids) {
                Object dev = getDevice.invoke(null, id);
                if (dev == null) continue;
                Object virt = call(dev, "isVirtual");
                if (virt instanceof Boolean && (Boolean) virt) continue;
                int sources = (Integer) call(dev, "getSources");
                boolean isPad = (sources & gamepad) == gamepad
                        || (sources & joystick) == joystick;
                if (!isPad) continue;
                Object v = null;
                try {
                    Object vm = call(dev, "getVibratorManager");
                    if (vm != null) v = call(vm, "getDefaultVibrator");
                } catch (Throwable ignored) {}
                if (!hasVibrator(v)) {
                    try { v = call(dev, "getVibrator"); } catch (Throwable ignored) {}
                }
                if (hasVibrator(v)) out.add(v);
            }
        } catch (Throwable ignored) {}
        return out;
    }

    private static void play(Object vibrator, long[] timings, int[] amplitudes)
            throws Exception {
        try {
            Class<?> effectClass = Class.forName("android.os.VibrationEffect");
            Object effect = effectClass
                    .getMethod("createWaveform", long[].class, int[].class, int.class)
                    .invoke(null, timings, amplitudes, -1);
            vibrator.getClass().getMethod("vibrate", effectClass)
                    .invoke(vibrator, effect);
        } catch (Throwable t) {
            long total = 0;
            for (long ms : timings) total += ms;
            vibrator.getClass().getMethod("vibrate", long.class)
                    .invoke(vibrator, Math.max(1, total));
        }
    }

    private static String directVibrate(String line, String dest) {
        try {
            String[] parts = line.split("\\s+");
            if (parts.length < 5) return "err:short";
            double strength = Double.parseDouble(parts[2]);
            long duration = Long.parseLong(parts[3]);
            String pattern = parts[4];
            List<Long> t = new ArrayList<>();
            List<Integer> a = new ArrayList<>();
            if (pattern.contains("/")) {
                for (String seg : pattern.split(",")) {
                    String[] p = seg.split("/");
                    if (p.length != 3) continue;
                    double l = Double.parseDouble(p[0]);
                    double r = Double.parseDouble(p[1]);
                    long ms = Long.parseLong(p[2]);
                    if (ms <= 0) continue;
                    t.add(ms);
                    a.add(amp(Math.max(l, r) * strength));
                }
            }
            if (t.isEmpty()) {
                t.add(Math.max(1, duration));
                a.add(amp(strength));
            }
            long[] timings = new long[t.size()];
            int[] amplitudes = new int[a.size()];
            for (int i = 0; i < t.size(); i++) {
                timings[i] = t.get(i);
                amplitudes[i] = a.get(i);
            }
            Object ctx = androidContext();
            if (ctx == null) return "err:no-context";
            Object phone = phoneVibrator(ctx);
            List<Object> pads = controllerVibrators();
            pad = pads.isEmpty() ? "no" : "yes";
            boolean usePhone, usePad;
            if ("both".equals(dest)) { usePhone = true; usePad = true; }
            else if ("phone".equals(dest)) { usePhone = true; usePad = false; }
            else if ("controller".equals(dest)) { usePhone = false; usePad = true; }
            else { // auto: controller recognised -> only it; else phone
                usePad = !pads.isEmpty();
                usePhone = !usePad;
            }
            boolean playedPhone = false, playedPad = false;
            if (usePad) {
                for (Object v : pads) { play(v, timings, amplitudes); playedPad = true; }
            }
            if (usePhone && phone != null) {
                play(phone, timings, amplitudes);
                playedPhone = true;
            }
            if (playedPad && playedPhone) return "ok:both";
            if (playedPad) return "ok:controller";
            if (playedPhone) return "ok:phone";
            return "err:no-vibrator";
        } catch (Throwable t) {
            Throwable cause = t.getCause() != null ? t.getCause() : t;
            return "err:" + cause.getClass().getSimpleName();
        }
    }

    private static int amp(double s) {
        if (s <= 0) return 0;
        return Math.max(1, Math.min(255, (int) Math.round(s * 255.0)));
    }

    // ------------------------------------------------------- app channels
    private static String sendUdp(String line) {
        try {
            ensureSocket();
            byte[] data = line.getBytes(StandardCharsets.UTF_8);
            DatagramPacket p = new DatagramPacket(data, data.length,
                    InetAddress.getByName("127.0.0.1"), UDP_PORT);
            for (int i = 0; i < 3; i++) socket.send(p); // app deduplicates by seq
            return "ok";
        } catch (Throwable t) {
            return "err:" + t.getClass().getSimpleName();
        }
    }

    private static synchronized void ensureSocket() throws Exception {
        if (socket != null && !socket.isClosed()) return;
        socket = new DatagramSocket();
        final DatagramSocket s = socket;
        Thread t = new Thread(() -> {
            byte[] buf = new byte[512];
            while (!s.isClosed()) {
                try {
                    DatagramPacket p = new DatagramPacket(buf, buf.length);
                    s.receive(p);
                    String msg = new String(p.getData(), p.getOffset(), p.getLength(),
                            StandardCharsets.UTF_8).trim();
                    if (msg.startsWith("ACK CPV-APP")) acks++;
                } catch (Throwable ignored) { if (s.isClosed()) return; }
            }
        }, "cpv-ack");
        t.setDaemon(true);
        t.start();
    }

    private static String sendTcp(String line) {
        try (Socket sock = new Socket()) {
            sock.connect(new InetSocketAddress("127.0.0.1", TCP_PORT), 400);
            sock.setSoTimeout(400);
            sock.getOutputStream().write((line + "\n").getBytes(StandardCharsets.UTF_8));
            sock.getOutputStream().flush();
            byte[] buf = new byte[256];
            int n = sock.getInputStream().read(buf);
            if (n > 0) {
                String msg = new String(buf, 0, n, StandardCharsets.UTF_8).trim();
                if (msg.startsWith("ACK CPV-APP")) { acks++; return "ok+ack"; }
                return "ok";
            }
            return "ok-no-ack";
        } catch (Throwable t) {
            return "err:" + t.getClass().getSimpleName();
        }
    }

    private static String writeBridgeFile(String line) {
        String[] dirs = {
            "/storage/emulated/0/Android/media/com.zomdroid",
            "/storage/emulated/0/Download",
            "/storage/emulated/0/Documents",
        };
        boolean any = false;
        for (String d : dirs) {
            try {
                File dir = new File(d);
                if (!dir.exists()) dir.mkdirs();
                try (FileWriter w = new FileWriter(new File(dir, "CPV_bridge.txt"), true)) {
                    w.write(line + "\n");
                }
                any = true;
            } catch (Throwable ignored) {}
        }
        return any ? "ok" : "err";
    }
}
