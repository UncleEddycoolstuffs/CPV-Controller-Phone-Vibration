package com.uecs.cpv;

import android.content.Context;
import android.media.AudioAttributes;
import android.os.Build;
import android.os.VibrationAttributes;
import android.os.VibrationEffect;
import android.os.Vibrator;
import android.os.VibratorManager;
import android.view.InputDevice;

import java.util.ArrayList;
import java.util.List;

/**
 * Vibra o celular OU o controle (conforme o modo escolhido), sempre com a
 * mesma forca, duracao e pulsos que o mod manda pro controle:
 * - forca 0..1 vira amplitude 0..255 (fraca/normal/forte);
 * - duracao e os trechos silenciosos do padrao sao preservados (longa/pulsando);
 * - se o motor do celular nao tiver controle de amplitude, a forca e
 *   simulada pelo ritmo liga/desliga dentro do mesmo tempo total, pra uma
 *   vibracao fraca nao virar forte nem uma pulsando virar continua.
 */
public final class VibratorHelper {

    private VibratorHelper() {}

    public static String mode(Context ctx) {
        try {
            return ctx.getSharedPreferences(RumbleService.PREFS, Context.MODE_PRIVATE)
                    .getString(RumbleService.KEY_MODE, RumbleService.MODE_AUTO);
        } catch (Exception e) { return RumbleService.MODE_AUTO; }
    }

    public static String modeLabel(String mode) {
        if (RumbleService.MODE_AUTO.equals(mode)) return I18n.t("Automático (celular; controle se reconhecido)", "Automatic (phone; controller if recognised)");
        if (RumbleService.MODE_PHONE.equals(mode)) return I18n.t("Celular", "Phone");
        if (RumbleService.MODE_BOTH.equals(mode)) return I18n.t("Ambos", "Both");
        if (RumbleService.MODE_OFF.equals(mode)) return I18n.t("Desligado", "Off");
        return I18n.t("Controle", "Controller");
    }

    public static void cancelAll(Context ctx) {
        for (Vibrator v : collect(ctx, RumbleService.MODE_BOTH)) {
            try { v.cancel(); } catch (Exception ignored) {}
        }
    }

    /** Coleta vibradores conforme modo: controle, celular, ambos ou nenhum. */
    public static List<Vibrator> collect(Context ctx) { return collect(ctx, mode(ctx)); }

    public static List<Vibrator> collect(Context ctx, String mode) {
        List<Vibrator> out = new ArrayList<>();
        out.addAll(collectPhone(ctx, mode));
        out.addAll(collectControllers(ctx, mode));
        return out;
    }

    public static List<Vibrator> collectPhone(Context ctx, String mode) {
        List<Vibrator> out = new ArrayList<>();
        boolean phone = RumbleService.MODE_PHONE.equals(mode) || RumbleService.MODE_BOTH.equals(mode);
        if (!phone) return out;
        try {
            Vibrator v = null;
            if (Build.VERSION.SDK_INT >= 31) {
                VibratorManager vm = (VibratorManager) ctx.getSystemService(Context.VIBRATOR_MANAGER_SERVICE);
                if (vm != null) v = vm.getDefaultVibrator();
            } else {
                v = (Vibrator) ctx.getSystemService(Context.VIBRATOR_SERVICE);
            }
            if (v != null && v.hasVibrator()) out.add(v);
        } catch (Exception ignored) {}
        return out;
    }

    public static List<Vibrator> collectControllers(Context ctx, String mode) {
        List<Vibrator> out = new ArrayList<>();
        boolean controller = RumbleService.MODE_CONTROLLER.equals(mode) || RumbleService.MODE_BOTH.equals(mode);
        if (!controller) return out;
        try {
            for (int id : InputDevice.getDeviceIds()) {
                InputDevice dev = InputDevice.getDevice(id);
                if (dev == null || dev.isVirtual()) continue;
                int sources = dev.getSources();
                boolean pad = (sources & InputDevice.SOURCE_GAMEPAD) == InputDevice.SOURCE_GAMEPAD
                        || (sources & InputDevice.SOURCE_JOYSTICK) == InputDevice.SOURCE_JOYSTICK;
                if (!pad) continue;
                Vibrator v = null;
                if (Build.VERSION.SDK_INT >= 31) {
                    VibratorManager vm = dev.getVibratorManager();
                    if (vm != null) v = vm.getDefaultVibrator();
                }
                if (v == null) v = dev.getVibrator();
                if (v != null && v.hasVibrator()) out.add(v);
            }
        } catch (Exception ignored) {}
        return out;
    }

    public static String describePads() {
        StringBuilder sb = new StringBuilder();
        try {
            for (int id : InputDevice.getDeviceIds()) {
                InputDevice dev = InputDevice.getDevice(id);
                if (dev == null || dev.isVirtual()) continue;
                int sources = dev.getSources();
                boolean pad = (sources & InputDevice.SOURCE_GAMEPAD) == InputDevice.SOURCE_GAMEPAD
                        || (sources & InputDevice.SOURCE_JOYSTICK) == InputDevice.SOURCE_JOYSTICK;
                if (!pad) continue;
                Vibrator v = dev.getVibrator();
                if (sb.length() > 0) sb.append(", ");
                sb.append(dev.getName())
                  .append(v != null && v.hasVibrator() ? I18n.t(" (vibra)", " (vibrates)") : I18n.t(" (sem motor)", " (no motor)"));
            }
        } catch (Exception ignored) {}
        return sb.length() == 0 ? I18n.t("nenhum controle detectado", "no controller detected") : sb.toString();
    }

    public static String describePhone(Context ctx) {
        List<Vibrator> phones = collectPhone(ctx, RumbleService.MODE_PHONE);
        if (phones.isEmpty()) return I18n.t("sem motor de vibração", "no vibration motor");
        Vibrator v = phones.get(0);
        boolean amp = Build.VERSION.SDK_INT >= 26 && v.hasAmplitudeControl();
        return amp ? I18n.t("motor com controle de força (fraca/normal/forte exatas)",
                        "motor with strength control (exact weak/normal/strong)")
                   : I18n.t("motor sem controle de força (força simulada pelo ritmo)",
                        "motor without strength control (strength simulated by rhythm)");
    }

    /**
     * Vibra com força 0..1 por durationMs, ou segue o padrão do mod:
     * "left/right/ms,left/right/ms,..." (0 = trecho silencioso).
     * Celular e controle recebem o mesmo desenho; só muda o destino.
     */
    /** Effective destination: app Off/forced choice wins; app Auto
     *  follows the mod dest token; auto dest = phone, controller only
     *  when a controller with a motor is recognised. */
    public static String effectiveMode(Context ctx, String dest) {
        String app = mode(ctx);
        if (RumbleService.MODE_OFF.equals(app)) return app;
        if (RumbleService.MODE_PHONE.equals(app)
                || RumbleService.MODE_CONTROLLER.equals(app)
                || RumbleService.MODE_BOTH.equals(app)) return app;
        if (RumbleService.MODE_BOTH.equals(dest)
                || RumbleService.MODE_PHONE.equals(dest)
                || RumbleService.MODE_CONTROLLER.equals(dest)) return dest;
        return collectControllers(ctx, RumbleService.MODE_CONTROLLER).isEmpty()
                ? RumbleService.MODE_PHONE : RumbleService.MODE_CONTROLLER;
    }

    public static void vibrate(Context ctx, double strength, long durationMs, String pattern) {
        vibrate(ctx, strength, durationMs, pattern, null);
    }

    public static void vibrate(Context ctx, double strength, long durationMs, String pattern, String dest) {
        String mode = effectiveMode(ctx, dest);
        if (RumbleService.MODE_OFF.equals(mode)) return;
        List<Long> t = new ArrayList<>();
        List<Integer> a = new ArrayList<>();
        if (pattern != null && pattern.contains("/")) {
            for (String seg : pattern.split(",")) {
                String[] p = seg.trim().split("/");
                if (p.length != 3) continue;
                try {
                    double l = Double.parseDouble(p[0]);
                    double r = Double.parseDouble(p[1]);
                    long ms = Long.parseLong(p[2]);
                    if (ms <= 0) continue;
                    t.add(ms);
                    a.add(amp(Math.max(l, r) * strength));
                } catch (NumberFormatException ignored) {}
            }
            if (t.isEmpty()) return;
        } else {
            if (durationMs <= 0) durationMs = 120;
            t.add(durationMs);
            a.add(amp(strength));
        }
        long[] timings = new long[t.size()];
        int[] amplitudes = new int[a.size()];
        for (int i = 0; i < t.size(); i++) { timings[i] = t.get(i); amplitudes[i] = a.get(i); }

        // Controle: desenho exato do mod.
        VibrationEffect controllerEffect = effect(timings, amplitudes);
        for (Vibrator v : collectControllers(ctx, mode)) {
            play(v, controllerEffect, timings[0]);
        }
        // Celular: mesmo desenho; sem controle de amplitude, força vira ritmo.
        for (Vibrator v : collectPhone(ctx, mode)) {
            boolean ampControl = Build.VERSION.SDK_INT >= 26 && v.hasAmplitudeControl();
            if (ampControl) {
                play(v, controllerEffect, timings[0]);
            } else {
                long[][] duty = dutyCycle(timings, amplitudes);
                play(v, effect(duty[0], toInts(duty[1])), timings[0]);
            }
        }
    }

    private static VibrationEffect effect(long[] timings, int[] amplitudes) {
        if (Build.VERSION.SDK_INT >= 26) {
            return VibrationEffect.createWaveform(timings, amplitudes, -1);
        }
        return null;
    }

    private static void play(Vibrator v, VibrationEffect effect, long fallbackMs) {
        try {
            if (!v.hasVibrator()) return;
            if (effect == null) { v.vibrate(fallbackMs); return; }
            // Uso "media/game": nao e vibracao de toque, entao o ajuste
            // "vibrar ao tocar" desligado nao silencia o jogo.
            if (Build.VERSION.SDK_INT >= 31) {
                VibrationAttributes attrs = new VibrationAttributes.Builder()
                        .setUsage(VibrationAttributes.USAGE_MEDIA)
                        .build();
                v.vibrate(effect, attrs);
            } else if (Build.VERSION.SDK_INT >= 26) {
                AudioAttributes attrs = new AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_GAME)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build();
                v.vibrate(effect, attrs);
            } else {
                v.vibrate(effect);
            }
        } catch (Exception ignored) {
            try { if (effect != null) v.vibrate(effect); } catch (Exception ignored2) {}
        }
    }

    /**
     * Sem controle de amplitude, qualquer amplitude >0 vira forca total.
     * Pra manter fraca/normal/forte perceptiveis sem mudar a duracao total
     * nem os silencios do padrao, cada trecho vira ciclos de 50ms com o
     * motor ligado so na fracao proporcional a forca (minimo 12ms ligado
     * pra o motor conseguir girar, e trecho forte >=92% fica continuo).
     */
    private static long[][] dutyCycle(long[] timings, int[] amplitudes) {
        List<Long> t = new ArrayList<>();
        List<Long> a = new ArrayList<>();
        final long cycle = 50;
        for (int i = 0; i < timings.length; i++) {
            long ms = timings[i];
            double norm = amplitudes[i] / 255.0;
            if (norm <= 0) {
                addSeg(t, a, ms, 0);
            } else if (norm >= 0.92) {
                addSeg(t, a, ms, 255);
            } else {
                long on = Math.max(12, Math.min(cycle - 10, Math.round(cycle * norm)));
                long left = ms;
                while (left > 0) {
                    long thisOn = Math.min(on, left);
                    addSeg(t, a, thisOn, 255);
                    left -= thisOn;
                    if (left <= 0) break;
                    long thisOff = Math.min(cycle - on, left);
                    addSeg(t, a, thisOff, 0);
                    left -= thisOff;
                }
            }
        }
        long[] tt = new long[t.size()];
        long[] aa = new long[a.size()];
        for (int i = 0; i < t.size(); i++) { tt[i] = t.get(i); aa[i] = a.get(i); }
        return new long[][]{tt, aa};
    }

    private static void addSeg(List<Long> t, List<Long> a, long ms, long amp) {
        if (ms <= 0) return;
        int last = t.size() - 1;
        if (last >= 0 && a.get(last) == amp) t.set(last, t.get(last) + ms);
        else { t.add(ms); a.add(amp); }
    }

    private static int[] toInts(long[] in) {
        int[] out = new int[in.length];
        for (int i = 0; i < in.length; i++) out[i] = (int) in[i];
        return out;
    }

    private static int amp(double s) {
        if (s <= 0) return 0;
        int a = (int) Math.round(s * 255.0);
        return Math.max(1, Math.min(255, a));
    }
}
