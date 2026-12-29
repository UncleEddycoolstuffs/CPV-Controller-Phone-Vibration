package com.uecs.cpv;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.net.Uri;
import android.os.Build;
import android.os.Environment;
import android.os.IBinder;
import android.os.PowerManager;
import android.content.pm.ServiceInfo;

import java.io.File;
import java.io.InputStream;
import java.io.RandomAccessFile;
import java.net.DatagramPacket;
import java.net.DatagramSocket;
import java.net.ServerSocket;
import java.net.Socket;
import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.util.ArrayDeque;
import java.util.Deque;

/**
 * Serviço em primeiro plano que vigia o arquivo-ponte do mod
 * (CPV_bridge.txt)
 * e vibra celular/controle a cada linha nova.
 *
 * Formato da linha (CP_Rumble.lua):
 *   <timestampMs>-<seq> <strength 0..1> <durationMs> <joypadId> [left/right/ms,...] [@evento]
 */
public class RumbleService extends Service {

    public static final String PREFS = "uecs_vibracao";
    public static final String KEY_PATH = "bridge_path";
    public static final String KEY_URI = "bridge_uri";
    public static final String KEY_MODE = "vibrate_mode";
    public static final String MODE_AUTO = "auto";
    public static final String MODE_CONTROLLER = "controller";
    public static final String MODE_PHONE = "phone";
    public static final String MODE_BOTH = "both";
    public static final String MODE_OFF = "off";
    public static final String BRIDGE_NAME = "CPV_bridge.txt";

    private static final String CHANNEL = "uecs_vibracao";
    private static final long POLL_MS = 60;

    public static final int UDP_PORT = 49331;
    private volatile boolean running;
    private Thread thread;
    private Thread udpThread;
    private DatagramSocket udpSocket;
    private volatile String status = "parado";
    private volatile long pulses;
    private volatile String lastUdpId = "";
    public static final int TCP_PORT = 49332;
    private Thread tcpThread;
    private Thread fileThread;
    private ServerSocket tcpServer;
    public volatile boolean udpListening, tcpListening;
    public volatile long pulsesUdp, pulsesTcp, pulsesFile;
    public volatile long lastPulseAt;
    public volatile String lastError = "";
    // id -> quando chegou; expira em 10s pra seq repetido de uma sessao
    // nova do jogo (seq recomeca) nao ser engolido como duplicado.
    private final java.util.LinkedHashMap<String, Long> seenIds = new java.util.LinkedHashMap<>();

    public static RumbleService instance;

    @Override
    public void onCreate() {
        super.onCreate();
        instance = this;
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        if (Build.VERSION.SDK_INT >= 34) {
            startForeground(1, buildNotification(),
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE);
        } else {
            startForeground(1, buildNotification());
        }
        try {
            PowerManager pm = (PowerManager) getSystemService(Context.POWER_SERVICE);
            if (pm != null) {
                PowerManager.WakeLock wl = pm.newWakeLock(
                        PowerManager.PARTIAL_WAKE_LOCK, "uecs:vibracao");
                wl.setReferenceCounted(false);
                wl.acquire(4 * 60 * 60 * 1000L);
            }
        } catch (Exception ignored) {}
        if (!running) {
            running = true;
            thread = new Thread(this::watchLoop, "cpv-rumble-watch");
            thread.setDaemon(true);
            thread.start();
            udpThread = new Thread(this::udpLoop, "cpv-rumble-udp");
            udpThread.setDaemon(true);
            udpThread.start();
            tcpThread = new Thread(this::tcpLoop, "cpv-rumble-tcp");
            tcpThread.setDaemon(true);
            tcpThread.start();
            fileThread = new Thread(this::bridgeFileLoop, "cpv-rumble-file");
            fileThread.setDaemon(true);
            fileThread.start();
        }
        return START_STICKY;
    }

    @Override
    public void onDestroy() {
        running = false;
        udpListening = false; tcpListening = false;
        if (udpSocket != null) udpSocket.close();
        try { if (tcpServer != null) tcpServer.close(); } catch (Exception ignored) {}
        if (thread != null) thread.interrupt();
        if (udpThread != null) udpThread.interrupt();
        instance = null;
        super.onDestroy();
    }

    @Override
    public void onTaskRemoved(Intent rootIntent) {
        // Xiaomi/HyperOS mata o servico ao limpar recentes: reagenda em 1s.
        try {
            android.app.AlarmManager am = (android.app.AlarmManager) getSystemService(ALARM_SERVICE);
            Intent i = new Intent(this, RumbleService.class);
            PendingIntent pi = PendingIntent.getService(this, 9, i,
                    PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
            if (am != null) am.set(android.app.AlarmManager.RTC_WAKEUP,
                    System.currentTimeMillis() + 1000, pi);
        } catch (Exception ignored) {}
        super.onTaskRemoved(rootIntent);
    }

    @Override
    public IBinder onBind(Intent intent) { return null; }

    public String getStatus() { return status; }
    public long getPulses() { return pulses; }

    /** Notificacao fixa: so ligado ou desligado, sem avisos de pulso/teste. */
    private Notification buildNotification() {
        NotificationManager nm = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
        if (Build.VERSION.SDK_INT >= 26 && nm != null) {
            nm.createNotificationChannel(new NotificationChannel(
                    CHANNEL, I18n.t("CPV", "CPV"), NotificationManager.IMPORTANCE_LOW));
        }
        Intent open = new Intent(this, MainActivity.class);
        PendingIntent pi = PendingIntent.getActivity(this, 0, open,
                PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
        Notification.Builder b = Build.VERSION.SDK_INT >= 26
                ? new Notification.Builder(this, CHANNEL)
                : new Notification.Builder(this);
        boolean off = MODE_OFF.equals(getSharedPreferences(PREFS, MODE_PRIVATE)
                .getString(KEY_MODE, MODE_AUTO));
        return b.setContentTitle("CPV")
                .setContentText(off ? I18n.t("Desligado", "Off") : I18n.t("Ligado", "On"))
                .setSmallIcon(android.R.drawable.ic_dialog_info)
                .setContentIntent(pi)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .build();
    }

    public void refreshNotification() {
        NotificationManager nm = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm != null) nm.notify(1, buildNotification());
    }

    // ------------------------------------------------------------------ busca

    /** Locais prováveis do arquivo-ponte no Zomdroid. */
    static File findBridgeFile(Context ctx) {
        SharedPreferences sp = ctx.getSharedPreferences(PREFS, MODE_PRIVATE);
        String saved = sp.getString(KEY_PATH, null);
        if (saved != null) {
            File f = new File(saved);
            if (f.isFile()) return f;
        }
        File root = Environment.getExternalStorageDirectory();
        String[] guesses = {
                "Zomboid/Lua/" + BRIDGE_NAME,
                "Documents/Zomboid/Lua/" + BRIDGE_NAME,
                "Zomdroid/Zomboid/Lua/" + BRIDGE_NAME,
                "Documents/Zomdroid/Zomboid/Lua/" + BRIDGE_NAME,
                "Android/data/com.zomdroid/files/Zomboid/Lua/" + BRIDGE_NAME,
        };
        for (String g : guesses) {
            File f = new File(root, g);
            if (f.isFile()) return f;
        }
        // Varredura rasa (profundidade 5) pelo nome do arquivo.
        Deque<File> queue = new ArrayDeque<>();
        Deque<Integer> depths = new ArrayDeque<>();
        queue.add(root); depths.add(0);
        long deadline = System.currentTimeMillis() + 8000;
        while (!queue.isEmpty() && System.currentTimeMillis() < deadline) {
            File dir = queue.poll();
            int d = depths.poll();
            File[] kids = dir.listFiles();
            if (kids == null) continue;
            for (File k : kids) {
                if (k.isFile() && BRIDGE_NAME.equals(k.getName())) return k;
                if (k.isDirectory() && d < 5 && !k.getName().startsWith(".")) {
                    queue.add(k); depths.add(d + 1);
                }
            }
        }
        return null;
    }

    // ------------------------------------------------------------------ vigia

    private void watchLoop() {
        SharedPreferences sp = getSharedPreferences(PREFS, MODE_PRIVATE);
        while (running) {
            String uriStr = sp.getString(KEY_URI, null);
            if (uriStr != null) {
                watchUri(Uri.parse(uriStr));
            } else {
                File f = findBridgeFile(this);
                if (f == null) {
                    // v2.1: caminho principal e UDP; arquivo e so fallback.
                    // Nao sobrescreve o status do UDP (mascarava o diagnostico).
                    sleep(3000);
                } else {
                    sp.edit().putString(KEY_PATH, f.getAbsolutePath()).apply();
                    watchFile(f);
                }
            }
        }
        status = "parado";
    }

    private void watchFile(File f) {
        status = "vigiando " + f.getAbsolutePath();
        long offset = f.length(); // ignora linhas antigas
        StringBuilder partial = new StringBuilder();
        while (running) {
            try {
                long len = f.length();
                if (len < offset) { offset = 0; partial.setLength(0); } // arquivo truncado/recriado
                if (len > offset) {
                    try (RandomAccessFile raf = new RandomAccessFile(f, "r")) {
                        raf.seek(offset);
                        byte[] buf = new byte[(int) Math.min(len - offset, 65536)];
                        int n = raf.read(buf);
                        if (n > 0) {
                            offset += n;
                            partial.append(new String(buf, 0, n, StandardCharsets.UTF_8));
                            consumeLines(partial);
                        }
                    }
                }
            } catch (Exception e) {
                status = "erro lendo arquivo: " + e.getMessage();
                sleep(1000);
                return; // volta pra busca
            }
            sleep(POLL_MS);
        }
    }

    private void watchUri(Uri uri) {
        status = "vigiando arquivo escolhido: " + uri.getLastPathSegment();
        String lastTail = null;
        boolean first = true;
        while (running) {
            try (InputStream in = getContentResolver().openInputStream(uri)) {
                if (in == null) { sleep(1000); continue; }
                byte[] all = readAll(in);
                String text = new String(all, StandardCharsets.UTF_8);
                if (first) { lastTail = text; first = false; } // ignora o que já existia
                else if (!text.equals(lastTail)) {
                    String fresh = text.startsWith(lastTail)
                            ? text.substring(lastTail.length()) : text;
                    lastTail = text;
                    StringBuilder sb = new StringBuilder(fresh);
                    consumeLines(sb);
                }
            } catch (Exception e) {
                status = "erro lendo arquivo escolhido: " + e.getMessage();
                sleep(2000);
            }
            sleep(150);
        }
    }

    private static byte[] readAll(InputStream in) throws Exception {
        java.io.ByteArrayOutputStream out = new java.io.ByteArrayOutputStream();
        byte[] buf = new byte[8192];
        int n;
        while ((n = in.read(buf)) > 0) out.write(buf, 0, n);
        return out.toByteArray();
    }

    private void consumeLines(StringBuilder partial) {
        int idx;
        while ((idx = partial.indexOf("\n")) >= 0) {
            String line = partial.substring(0, idx).trim();
            partial.delete(0, idx + 1);
            if (!line.isEmpty()) handleLine(line);
        }
    }

    private void handleLine(String line) { handleLine(line, "arquivo"); }

    private void handleLine(String line, String channel) {
        // CPV protocol: "CPV1 <seq> <strength> <durationMs> <pattern|-> <event>"
        // or "CPV1 HELLO" (app check; ACK only, no vibration).
        String[] head = line.split("\\s+");
        if (head.length >= 2 && "CPV1".equals(head[0]) && "HELLO".equals(head[1])) {
            lastPulseAt = System.currentTimeMillis();
            return;
        }
        String id = head.length >= 2 && "CPV1".equals(head[0]) ? "CPV1-" + head[1] : head[0];
        synchronized (seenIds) {
            long now = System.currentTimeMillis();
            seenIds.entrySet().removeIf(e -> now - e.getValue() > 10000);
            if (seenIds.containsKey(id)) return; // mesmo pulso por UDP+TCP+arquivo: vibra 1x
            seenIds.put(id, now);
            while (seenIds.size() > 300) seenIds.remove(seenIds.keySet().iterator().next());
        }
        lastPulseAt = System.currentTimeMillis();
        if ("udp".equals(channel)) pulsesUdp++;
        else if ("tcp".equals(channel)) pulsesTcp++;
        else pulsesFile++;
        String[] parts = line.split("\\s+");
        if (parts.length < 4) return;
        try {
            boolean cpv = "CPV1".equals(parts[0]);
            double strength = Double.parseDouble(parts[cpv ? 2 : 1]);
            long duration = Long.parseLong(parts[cpv ? 3 : 2]);
            String pattern = null;
            String dest = null;
            for (int i = 4; i < parts.length; i++) {
                if (parts[i].contains("/")) pattern = parts[i];
                if (parts[i].startsWith("dest=")) dest = parts[i].substring(5);
            }
            VibratorHelper.vibrate(this, strength, duration, pattern, dest);
            pulses++;
        } catch (NumberFormatException e) { VibratorHelper.vibrate(this, 0.8, 250, null); pulses++; }
    }

    /** Caminho principal: pulsos do jar do mod via UDP localhost.
     *  Portas 49331/49332 sao exclusivas do CPV: o app antigo UECS
     *  (49321/49322) respondia ACK generico e engolia os pulsos sem
     *  vibrar. Se o bind falhar, tenta de novo em vez de morrer. */
    private void udpLoop() {
        while (running) {
            try {
                udpSocket = new DatagramSocket(UDP_PORT);
                udpListening = true;
                status = "escutando UDP 127.0.0.1:" + UDP_PORT + " (mod CPV)";
                byte[] buf = new byte[4096];
                while (running) {
                    DatagramPacket p = new DatagramPacket(buf, buf.length);
                    udpSocket.receive(p);
                    String line = new String(p.getData(), p.getOffset(), p.getLength(),
                            StandardCharsets.UTF_8).trim();
                    if (!line.isEmpty()) {
                        // ACK assinado: so o app CPV conta como "vibracao OK"
                        try {
                            byte[] ack = ("ACK CPV-APP " + line).getBytes(StandardCharsets.UTF_8);
                            udpSocket.send(new DatagramPacket(ack, ack.length,
                                    p.getAddress(), p.getPort()));
                        } catch (Exception ignored) {}
                        status = "pulso via UDP: " + line;
                        handleLine(line, "udp");
                    }
                }
            } catch (Exception e) {
                udpListening = false;
                if (running) { status = "erro UDP: " + e.getMessage(); lastError = status; sleep(2000); }
            }
        }
    }

    /** TCP localhost 49332: o jar conecta, manda a linha e espera ACK. */
    private void tcpLoop() {
        while (running) {
            try {
                tcpServer = new ServerSocket(TCP_PORT);
                tcpListening = true;
                while (running) {
                    Socket sock = tcpServer.accept();
                    Thread c = new Thread(() -> {
                        try (Socket sk = sock) {
                            sk.setSoTimeout(2000);
                            BufferedReader r = new BufferedReader(new InputStreamReader(
                                    sk.getInputStream(), StandardCharsets.UTF_8));
                            String line = r.readLine();
                            if (line != null && !line.trim().isEmpty()) {
                                line = line.trim();
                                sk.getOutputStream().write(("ACK CPV-APP " + line + "\n")
                                        .getBytes(StandardCharsets.UTF_8));
                                sk.getOutputStream().flush();
                                status = "pulso via TCP: " + line;
                                handleLine(line, "tcp");
                            }
                        } catch (Exception ignored) {}
                    }, "cpv-rumble-tcp-conn");
                    c.setDaemon(true);
                    c.start();
                }
            } catch (Exception e) {
                tcpListening = false;
                if (running) { lastError = "erro TCP: " + e.getMessage(); sleep(2000); }
            }
        }
    }

    /**
     * Arquivo compartilhado: o jar grava em Android/media/com.zomdroid/
     * (gravavel pelo Zomdroid sem permissao) e/ou Download/Documents.
     * Canal sem rede - cobre o caso do UDP nao atravessar entre apps.
     */
    private void bridgeFileLoop() {
        File root = Environment.getExternalStorageDirectory();
        String[] rels = {
            "Android/media/com.zomdroid/CPV_bridge.txt",
            "Download/CPV_bridge.txt",
            "Documents/CPV_bridge.txt",
        };
        java.util.Map<String, Long> offsets = new java.util.HashMap<>();
        while (running) {
            for (String rel : rels) {
                File f = new File(root, rel);
                if (!f.isFile()) continue;
                long len = f.length();
                Long off = offsets.get(rel);
                if (off == null) { offsets.put(rel, len); continue; } // ignora antigo
                if (len < off) off = 0L;
                if (len > off) {
                    try (RandomAccessFile raf = new RandomAccessFile(f, "r")) {
                        raf.seek(off);
                        byte[] buf = new byte[(int) Math.min(len - off, 65536)];
                        int n = raf.read(buf);
                        if (n > 0) {
                            offsets.put(rel, off + n);
                            String text = new String(buf, 0, n, StandardCharsets.UTF_8);
                            for (String line : text.split("\n")) {
                                line = line.trim();
                                if (!line.isEmpty()) {
                                    status = "pulso via arquivo: " + line;
                                    handleLine(line, "arquivo");
                                }
                            }
                        }
                    } catch (Exception e) {
                        lastError = "erro arquivo-ponte: " + e.getMessage();
                    }
                }
            }
            sleep(120);
        }
    }

    private void sleep(long ms) {
        try { Thread.sleep(ms); } catch (InterruptedException e) { Thread.currentThread().interrupt(); }
    }
}

