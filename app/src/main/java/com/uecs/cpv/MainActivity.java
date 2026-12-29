package com.uecs.cpv;

import android.app.Activity;
import android.content.Intent;
import android.graphics.Color;
import android.graphics.Typeface;
import android.view.Gravity;
import android.content.SharedPreferences;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Environment;
import android.provider.Settings;
import android.text.SpannableString;
import android.text.Spanned;
import android.text.style.ForegroundColorSpan;
import android.text.style.RelativeSizeSpan;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;

import java.io.File;

/**
 * Tela principal limpa: indicador + celular/controle/desligar/configuracoes/sair.
 * Todo o resto (permitir acesso, bateria, testar, arquivo-ponte, status
 * detalhado) mora no menu separado de Configuracoes.
 */
public class MainActivity extends Activity {

    private static final int REQ_PICK = 42;
    private ScrollView scroll;
    private LinearLayout mainView;
    private LinearLayout settingsView;
    private TextView modeView;
    private TextView listeningView;
    private TextView statusView;
    private SharedPreferences sp;
    private boolean inSettings;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        sp = getSharedPreferences(RumbleService.PREFS, MODE_PRIVATE);
        // v1.2.0: automatic destination becomes the default once
        // (phone; controller only when recognised). Later choices stick.
        if (!sp.contains("mode_auto_migrated")) {
            sp.edit().putString(RumbleService.KEY_MODE, RumbleService.MODE_AUTO)
                    .putBoolean("mode_auto_migrated", true).apply();
        }
        int pad = (int) (16 * getResources().getDisplayMetrics().density);

        // ---------------- tela principal (limpa) ----------------
        mainView = column(pad);
        TextView title = new TextView(this);
        title.setText("CPV v1.2.0");
        title.setTextSize(22);
        mainView.addView(title);
        TextView sub = new TextView(this);
        sub.setText(I18n.t("Companheiro do Zomdroid — o celular vibra igual ao controle: "
                + "fraca, normal, forte, longa e pulsando.",
                "Zomdroid companion — the phone vibrates just like the controller: "
                + "weak, normal, strong, long and pulsing."));
        mainView.addView(sub);

        modeView = new TextView(this);
        modeView.setTextSize(20);
        modeView.setTypeface(Typeface.DEFAULT_BOLD);
        modeView.setGravity(Gravity.CENTER_VERTICAL);
        modeView.setPadding(0, pad, 0, pad / 2);
        mainView.addView(modeView);
        listeningView = new TextView(this);
        mainView.addView(listeningView);

        mainView.addView(button(I18n.t("Automático: celular, controle se reconhecido", "Automatic: phone, controller if recognised"), v -> setMode(RumbleService.MODE_AUTO)));
        mainView.addView(button(I18n.t("Ligar vibração celular", "Turn on phone vibration"), v -> setMode(RumbleService.MODE_PHONE)));
        mainView.addView(button(I18n.t("Ligar vibração controle", "Turn on controller vibration"), v -> setMode(RumbleService.MODE_CONTROLLER)));
        mainView.addView(button(I18n.t("Vibrar os dois juntos", "Vibrate both together"), v -> setMode(RumbleService.MODE_BOTH)));
        mainView.addView(button(I18n.t("Desligar vibração", "Turn off vibration"), v -> setMode(RumbleService.MODE_OFF)));
        mainView.addView(button(I18n.t("Configurações", "Settings"), v -> showSettings()));
        mainView.addView(button(I18n.t("Sair", "Exit"), v -> {
            VibratorHelper.cancelAll(this);
            stopService(new Intent(this, RumbleService.class));
            finishAndRemoveTask();
        }));

        // ---------------- menu de configuracoes ----------------
        settingsView = column(pad);
        TextView sTitle = new TextView(this);
        sTitle.setText(I18n.t("Configurações", "Settings"));
        sTitle.setTextSize(22);
        settingsView.addView(sTitle);
        settingsView.addView(button(I18n.t("Voltar", "Back"), v -> showMain()));

        TextView help = new TextView(this);
        help.setText(I18n.t("\nComo usar:\n"
                + "1. No Zomdroid ative ZombieBuddy + CPV "
                + "(desative mods de vibração antigos).\n"
                + "2. Automático é o padrão: vibra o celular, e só o controle quando reconhecido. Os dois juntos é opção na tela principal e no mod.\n"
                + "3. Ao entrar no mundo vem um pulso de teste. Os pulsos chegam "
                + "por UDP localhost (porta 49331) - não precisa do arquivo-ponte.\n"
                + "4. Celular e controle recebem a mesma força, duração e pulsos do mod.\n",
                "\nHow to use:\n"
                + "1. In Zomdroid enable ZombieBuddy + CPV "
                + "(disable old vibration mods).\n"
                + "2. Automatic is the default: phone vibrates, controller only when recognised. Both together is an option on the main screen and in the mod.\n"
                + "3. Entering the world sends a test pulse. Pulses arrive "
                + "via UDP localhost (port 49331) - no bridge file needed.\n"
                + "4. Phone and controller get the same strength, duration and pulses from the mod.\n"));
        settingsView.addView(help);

        settingsView.addView(button(I18n.t("Permitir acesso aos arquivos", "Allow file access"), v -> requestAllFiles()));
        settingsView.addView(button(I18n.t("Liberar bateria (não matar em segundo plano)", "Allow battery (don't kill in background)"), v -> {
            try {
                Intent i = new Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                        Uri.parse("package:" + getPackageName()));
                startActivity(i);
            } catch (Exception ignored) {}
        }));
        settingsView.addView(button(I18n.t("Iniciar vibração", "Start vibration"), v -> startService()));
        settingsView.addView(button(I18n.t("Parar vibração", "Stop vibration"), v -> {
            stopService(new Intent(this, RumbleService.class));
            refresh();
        }));

        TextView testTitle = new TextView(this);
        testTitle.setText(I18n.t("\nTestar no destino ligado (celular ou controle):", "\nTest on the active target (phone or controller):"));
        settingsView.addView(testTitle);
        settingsView.addView(button(I18n.t("Testar fraca", "Test weak"), v -> test(0.2, 300, null, I18n.t("fraca", "weak"))));
        settingsView.addView(button(I18n.t("Testar normal", "Test normal"), v -> test(0.55, 350, null, "normal")));
        settingsView.addView(button(I18n.t("Testar forte e longa", "Test strong and long"), v -> test(1.0, 1200, null, I18n.t("forte e longa", "strong and long"))));
        settingsView.addView(button(I18n.t("Testar pulsando", "Test pulsing"), v ->
                test(1.0, 0, "0.9/0.9/150,0/0/120,0.9/0.9/150,0/0/120,0.9/0.9/300", I18n.t("pulsando", "pulsing"))));

        settingsView.addView(button(I18n.t("Escolher arquivo-ponte", "Choose bridge file"), v -> {
            Intent i = new Intent(Intent.ACTION_OPEN_DOCUMENT);
            i.addCategory(Intent.CATEGORY_OPENABLE);
            i.setType("*/*");
            startActivityForResult(i, REQ_PICK);
        }));
        settingsView.addView(button(I18n.t("Limpar arquivo escolhido (voltar a procurar sozinho)", "Clear chosen file (search automatically again)"), v -> {
            sp.edit().remove(RumbleService.KEY_URI).remove(RumbleService.KEY_PATH).apply();
            refresh();
        }));

        statusView = new TextView(this);
        statusView.setPadding(0, pad, 0, 0);
        settingsView.addView(statusView);

        scroll = new ScrollView(this);
        setContentView(scroll);
        showMain();
        if (Build.VERSION.SDK_INT >= 33) {
            requestPermissions(new String[]{"android.permission.POST_NOTIFICATIONS"}, 7);
        }
        startService(); // auto-inicia: nao depende de tocar no botao
        refresh();
        scroll.postDelayed(new Runnable() {
            @Override public void run() { refresh(); scroll.postDelayed(this, 1000); }
        }, 1000);
    }

    private LinearLayout column(int pad) {
        LinearLayout l = new LinearLayout(this);
        l.setOrientation(LinearLayout.VERTICAL);
        l.setPadding(pad, pad, pad, pad);
        l.setLayoutParams(new ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        return l;
    }

    private void showMain() {
        inSettings = false;
        scroll.removeAllViews();
        scroll.addView(mainView);
        scroll.scrollTo(0, 0);
        refresh();
    }

    private void showSettings() {
        inSettings = true;
        scroll.removeAllViews();
        scroll.addView(settingsView);
        scroll.scrollTo(0, 0);
        refresh();
    }

    @Override
    public void onBackPressed() {
        if (inSettings) showMain();
        else super.onBackPressed();
    }

    @Override
    protected void onResume() {
        super.onResume();
        refresh();
    }

    private void setMode(String mode) {
        sp.edit().putString(RumbleService.KEY_MODE, mode).apply();
        if (RumbleService.MODE_OFF.equals(mode)) VibratorHelper.cancelAll(this);
        else startService();
        // Unicos avisos flutuantes do app: ligado ou desligado.
        Toast.makeText(this, RumbleService.MODE_OFF.equals(mode)
                ? I18n.t("Desligado", "Off") : I18n.t("Ligado", "On"),
                Toast.LENGTH_SHORT).show();
        if (RumbleService.instance != null) RumbleService.instance.refreshNotification();
        refresh();
    }

    private void test(double strength, long durationMs, String pattern, String label) {
        String mode = VibratorHelper.mode(this);
        if (RumbleService.MODE_OFF.equals(mode)) return; // sem aviso: so ligado/desligado
        VibratorHelper.vibrate(this, strength, durationMs, pattern);
    }

    private Button button(String label, android.view.View.OnClickListener l) {
        Button b = new Button(this);
        b.setText(label);
        b.setOnClickListener(l);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lp.topMargin = (int) (8 * getResources().getDisplayMetrics().density);
        b.setLayoutParams(lp);
        return b;
    }

    private void requestAllFiles() {
        if (Build.VERSION.SDK_INT >= 33) {
            requestPermissions(new String[]{"android.permission.POST_NOTIFICATIONS"}, 7);
        }
        if (Build.VERSION.SDK_INT >= 30 && !Environment.isExternalStorageManager()) {
            Intent i = new Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION,
                    Uri.parse("package:" + getPackageName()));
            try { startActivity(i); }
            catch (Exception e) {
                startActivity(new Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION));
            }
        }
    }

    private void startService() {
        Intent i = new Intent(this, RumbleService.class);
        if (Build.VERSION.SDK_INT >= 26) startForegroundService(i);
        else startService(i);
        if (scroll != null) scroll.postDelayed(this::refresh, 800);
    }

    @Override
    protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        super.onActivityResult(requestCode, resultCode, data);
        if (requestCode == REQ_PICK && resultCode == RESULT_OK && data != null && data.getData() != null) {
            Uri uri = data.getData();
            try {
                getContentResolver().takePersistableUriPermission(uri,
                        Intent.FLAG_GRANT_READ_URI_PERMISSION);
            } catch (Exception ignored) {}
            sp.edit().putString(RumbleService.KEY_URI, uri.toString()).apply();
            refresh();
        }
    }

    private void refresh() {
        String mode = VibratorHelper.mode(this);
        if (modeView != null) {
            boolean off = RumbleService.MODE_OFF.equals(mode);
            String label = off ? I18n.t("●  DESLIGADO", "●  OFF")
                    : I18n.t("●  ATIVO: ", "●  ACTIVE: ") + VibratorHelper.modeLabel(mode);
            SpannableString span = new SpannableString(label);
            int circleColor = off ? Color.rgb(150, 150, 150) : Color.rgb(0, 200, 60);
            // circulo verde grande quando ligado (cinza quando desligado)
            span.setSpan(new ForegroundColorSpan(circleColor), 0, 1,
                    Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
            span.setSpan(new RelativeSizeSpan(1.6f), 0, 1,
                    Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
            if (!off) {
                span.setSpan(new ForegroundColorSpan(Color.rgb(0, 160, 50)), 1,
                        label.length(), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
            }
            modeView.setText(span);
        }
        RumbleService svc = RumbleService.instance;
        if (listeningView != null) {
            listeningView.setText(svc != null && (svc.udpListening || svc.tcpListening)
                    ? I18n.t(">>> ESCUTANDO O MOD <<<", ">>> LISTENING TO THE MOD <<<")
                    : I18n.t(">>> NÃO ESTÁ ESCUTANDO — Configurações > Iniciar <<<",
                             ">>> NOT LISTENING — Settings > Start <<<"));
        }
        if (statusView == null) return;
        StringBuilder sb = new StringBuilder();
        boolean allFiles = Build.VERSION.SDK_INT < 30 || Environment.isExternalStorageManager();
        sb.append(I18n.t("Acesso aos arquivos: ", "File access: ")).append(allFiles ? I18n.t("permitido", "allowed") : I18n.t("NÃO permitido", "NOT allowed")).append('\n');
        sb.append(I18n.t("Vibrar onde: ", "Vibrate on: ")).append(VibratorHelper.modeLabel(mode)).append('\n');
        sb.append(I18n.t("Celular: ", "Phone: ")).append(VibratorHelper.describePhone(this)).append('\n');
        sb.append(I18n.t("Controles: ", "Controllers: ")).append(VibratorHelper.describePads()).append('\n');
        String uri = sp.getString(RumbleService.KEY_URI, null);
        String path = sp.getString(RumbleService.KEY_PATH, null);
        if (uri != null) sb.append(I18n.t("Arquivo escolhido: ", "Chosen file: ")).append(Uri.parse(uri).getLastPathSegment()).append('\n');
        else if (path != null && new File(path).isFile()) sb.append(I18n.t("Arquivo-ponte: ", "Bridge file: ")).append(path).append('\n');
        else sb.append(I18n.t("Arquivo-ponte: ainda não localizado\n", "Bridge file: not found yet\n"));
        if (svc != null) {
            boolean listening = svc.udpListening || svc.tcpListening;
            sb.append(listening ? I18n.t(">>> ESCUTANDO O MOD <<<\n", ">>> LISTENING TO THE MOD <<<\n") : I18n.t(">>> NAO ESTA ESCUTANDO - toque Iniciar <<<\n", ">>> NOT LISTENING - tap Start <<<\n"));
            sb.append("UDP 49331: ").append(svc.udpListening ? I18n.t("escutando", "listening") : I18n.t("fechado", "closed"))
              .append(" | TCP 49332: ").append(svc.tcpListening ? I18n.t("escutando", "listening") : I18n.t("fechado", "closed")).append('\n');
            sb.append(I18n.t("Pulsos recebidos: UDP=", "Pulses received: UDP=")).append(svc.pulsesUdp)
              .append(" TCP=").append(svc.pulsesTcp)
              .append(I18n.t(" arquivo=", " file=")).append(svc.pulsesFile).append('\n');
            if (svc.lastPulseAt > 0) {
                sb.append(I18n.t("Ultimo pulso: ", "Last pulse: ")).append(new java.text.SimpleDateFormat("HH:mm:ss")
                        .format(new java.util.Date(svc.lastPulseAt))).append('\n');
            } else {
                sb.append(I18n.t("Ultimo pulso: nenhum ainda\n", "Last pulse: none yet\n"));
            }
            sb.append(I18n.t("Serviço: ", "Service: ")).append(svc.getStatus()).append('\n');
            if (!svc.lastError.isEmpty()) sb.append(I18n.t("Ultimo erro: ", "Last error: ")).append(svc.lastError).append('\n');
            sb.append(I18n.t("Vibrações disparadas: ", "Vibrations fired: ")).append(svc.getPulses()).append('\n');
        } else {
            sb.append(I18n.t(">>> SERVICO PARADO - toque Iniciar vibração <<<\n", ">>> SERVICE STOPPED - tap Start vibration <<<\n"));
        }
        statusView.setText(sb.toString());
    }
}
