# CPV — Controller & Phone Vibration

![CPV logo](assets/cpv-logo-1024.png)

**Feel Project Zomboid in your hands.**

CPV is a Project Zomboid **Build 42** mod plus a small Android companion app.
The mod detects in-game events — damage, bites, doors, gunshots, panic
heartbeat, falls, car crashes and much more — and the app vibrates **your
phone or your connected controller**. You choose the destination in the app;
it is never both at once, and there is no difference in events between phone
and controller: every vibration works the same on either one, with the same
strength, duration and pulse patterns — weak, normal, strong, long and
pulsing.

By **Uncle Eddy Cool Stuffs (UECS)**. Open source under the MIT License —
use it, share it, build on it; just keep the attribution.

## Downloads

You need **both parts** — the app and the mod — from the GitHub Releases
page:

**https://github.com/UncleEddycoolstuffs/CPV-Controller-Phone-Vibration/releases**

| File | What it is |
|---|---|
| `CPV-v1.2.0-complete.zip` | **Complete — app + mod + Camera Shake** in a single download, just to make downloading easier. It is **not** a Steam Workshop package: CPV is not posted on the Steam Workshop |
| `CPV-v1.1.1.apk` | **App only** — the Android companion app |
| `CPV-v1.1.1-import.zip` | **Mod only** — ready to import into Zomdroid |
| `UECS-Camera-Shake-v1.7-import.zip` | **Camera Shake only** — complementary mod: the camera shakes together with the vibration |

> **Requirements:** Project Zomboid Build 42 (42 / 42.20 / 42.23 builds
> included), the **ZombieBuddy** framework enabled, and an Android phone
> (the same phone running Zomdroid works). A Bluetooth/USB controller is
> optional — the phone itself can vibrate.

## Installation

1. **Install the app** (`CPV-v1.1.1.apk`) on your phone and open it.
2. On the main screen, tap **Turn on phone vibration** or **Turn on
   controller vibration**. The **green circle** shows what is active;
   gray means off. **Turn off vibration** stops everything, **Exit**
   closes the app. Everything else — file access, battery exemption,
   vibration tests — lives under **Settings**, so the main screen stays
   clean. The floating notification only ever shows **On** or **Off**.
3. **Import the mod** into Zomdroid and enable **ZombieBuddy + CPV**. Disable any older vibration mods —
   never run two versions of CPV at once.
4. Enter your world. CPV checks for the app: if it answers, your character
   says **“CPV: vibration OK”** and a test pulse confirms the connection.
   If the app does not answer within a few seconds, a small window tells
   you to open the app and shows the download link below, in case it is
   not installed yet.

The app and the mod follow your system/game language: **Português** when
the device/game is in Portuguese, **English** otherwise.


## Camera Shake (complementary mod)

**UECS - Camera Shake v1.7** is CPV's complementary mod: the isometric
camera shakes together with the vibration — a tiny millimetre micro-shake
pulsing back and forth on light actions, growing with vibration strength;
a long vibration shakes long. Panic trembles, near-death trembles.

Enable **ZombieBuddy + CPV + UECS - Camera Shake** and open the CPV app:
phone/controller and camera pulse together. Options live in
pause > Options > Mods > UECS - Camera Vibration Control — global
intensity 0–100 (default 50), frequency, duration and on/off per case,
applied live. Without CPV the camera still shakes on hit/hurt, panic
and near-death. It is included in the complete package and also
available separately above.

## Options

In game: **Options → Mods → CPV**

- **Enable vibration** — master on/off switch.
- **Global maximum intensity** — a ceiling for every vibration. Even the
  strongest event never vibrates harder than the level you set. Lower it
  for a subtle feel, raise it for full impact.
- **Warn if the app does not answer** — toggle the startup popup.
- **Test pulse on entering the world** — on/off.
- **A toggle for every event** — turn off anything you don't want to feel.

## Events

Every event below vibrates identically on phone and controller.

**Survival:** taking damage · bitten · grabbed by a zombie · death (one
final strong vibration) · low-health heartbeat · panic heartbeat ·
overloaded effort · new moodle (hunger, pain, bleeding…) · extreme hunger
or thirst · fever/sickness · cold/heat · rain · thunderstorm.

**Combat:** hit/shove a zombie · shove/melee swing · stomp/solid hit ·
kill a zombie · gunshot · distant gunshot · gun jammed · empty-gun click ·
explosion.

**World:** open/close door, gate or window · forcing a door or window ·
removing a barricade · house alarm · climb fence or window · fall/
knockdown · swimming · foraging find · fishing · digging/sawing ·
chop/bash/hammer · action finished · skill level up · item in hand breaks ·
item wearing down · generator nearby.

**Vehicles:** car door and engine start · car crash · pushing a car ·
flat tire · engine failing.

## How it works

Project Zomboid has no Lua vibration API, so CPV is two parts working
together on the same device:

1. **The mod** (Lua + a small ZombieBuddy Java bridge) detects events and
   sends pulses over localhost — UDP `49331` / TCP `49332`, with a shared
   bridge file as fallback.
2. **The companion app** receives the pulses and drives the phone motor or
   the gamepad motors, preserving strength, duration and silent gaps
   between pulses. If the phone motor cannot do fine amplitude control,
   strength is simulated with rapid on/off rhythm inside the same total
   duration.

The startup check uses a signed acknowledgment, so only the real CPV app
can answer it — the “vibration OK” message means the app is truly
listening. Full protocol details: [docs/PROTOCOL.md](docs/PROTOCOL.md).

## Troubleshooting

- **“Vibration OK” but nothing vibrates:** make sure the app is set to the
  destination you expect (phone *or* controller) with the green circle on,
  and that no older vibration app/mod is also running. CPV uses its own
  ports, but old versions of CPV itself must be removed.
- **Popup says the app did not answer:** open the CPV app, turn vibration
  on, allow it to run in the background / exempt it from battery
  optimization (Settings in the app), then re-enter the world.
- **Too strong / too weak:** adjust **Global maximum intensity** in
  Options → Mods → CPV.
- **One event annoys you:** every event has its own toggle in the same
  options screen.

## Building from source

```
python3 build.py
```

Produces the mod ZIPs and the APK in `releases/`. The APK is signed with a
local debug keystore if present (set the `CPV_KEYSTORE` environment
variable to use your own); never commit a keystore.

## License & attribution

MIT License — see [LICENSE](LICENSE). Copyright © 2026 Uncle Eddy Cool
Stuffs (UECS). CPV is original code written for this project; all source
code is open for anyone to use and share, with attribution to Uncle Eddy
Cool Stuffs (UECS).

CPV requires the third-party **ZombieBuddy** framework at runtime (not
included, not affiliated). Project Zomboid is a trademark of The Indie
Stone; this is an unofficial fan project, not affiliated with or endorsed
by The Indie Stone.

---

## Português — CPV: Vibração no Controle e Celular

**Sinta o Project Zomboid nas suas mãos.**

O CPV é um mod do Project Zomboid **Build 42** + um aplicativo Android
companheiro. O mod detecta os eventos do jogo — dano, mordida, porta
abrindo, tiro, coração em pânico, queda, batida de carro e muito mais — e
o app vibra **o seu celular ou o controle conectado**. Você escolhe o
destino no app; nunca os dois juntos, e **não há diferença de eventos
entre celular e controle**: toda vibração funciona igual nos dois, com a
mesma força, duração e pulsos — fraca, normal, forte, longa e pulsando.

Do **Uncle Eddy Cool Stuffs (UECS)**. Código aberto sob a licença MIT —
use, compartilhe, construa em cima; só mantenha o crédito.

### Downloads

Você precisa das **duas partes** — o app e o mod — na página de Releases
do GitHub:

**https://github.com/UncleEddycoolstuffs/CPV-Controller-Phone-Vibration/releases**

| Arquivo | O que é |
|---|---|
| `CPV-v1.2.0-complete.zip` | **Completo — app + mod + Camera Shake** num download só, só pra facilitar o download. **Não** é pacote da Oficina Steam: o CPV não é postado na Oficina |
| `CPV-v1.1.1.apk` | **Só o app** — o aplicativo Android companheiro |
| `CPV-v1.1.1-import.zip` | **Só o mod** — pronto para importar no Zomdroid |
| `UECS-Camera-Shake-v1.7-import.zip` | **Só o Camera Shake** — mod complementar: a câmera treme junto com a vibração |

> **Requisitos:** Project Zomboid Build 42 (builds 42 / 42.20 / 42.23
> incluídas), o framework **ZombieBuddy** ativado e um celular Android
> (o mesmo celular do Zomdroid serve). Controle Bluetooth/USB é opcional —
> o próprio celular pode vibrar.

### Instalação

1. **Instale o app** (`CPV-v1.1.1.apk`) no celular e abra.
2. Na tela principal, toque em **Ligar vibração no celular** ou **Ligar
   vibração no controle**. O **círculo verde** mostra o que está ativo;
   cinza é desligado. **Desligar vibração** para tudo, **Sair** fecha o
   app. O resto — acesso a arquivos, bateria, testes de vibração — fica
   em **Configurações**, pra tela principal ficar limpa. A notificação
   flutuante só mostra **Ligado** ou **Desligado**.
3. **Importe o mod** no Zomdroid e ative **ZombieBuddy + CPV**. Desative mods de vibração antigos — nunca
   rode duas versões do CPV juntas.
4. Entre no mundo. O CPV procura o app: se ele responder, seu personagem
   fala **“CPV: vibração OK”** e um pulso de teste confirma a conexão. Se
   o app não responder em alguns segundos, uma janelinha avisa pra abrir
   o app e mostra o link de download abaixo, caso ele ainda não esteja
   instalado.

O app e o mod seguem o idioma do aparelho/jogo: **português** quando o
aparelho/jogo está em português, **inglês** nos demais casos.

### Opções

No jogo: **Opções → Mods → CPV**

- **Ativar vibração** — liga/desliga geral.
- **Intensidade máxima global** — um teto para toda vibração. Nem o
  evento mais forte vibra acima do nível que você definir. Baixe pra um
  toque sutil, suba pro impacto total.
- **Avisar se o app não responder** — liga/desliga o aviso inicial.
- **Pulso de teste ao entrar no mundo** — liga/desliga.
- **Liga/desliga de cada evento** — desligue o que você não quer sentir.

### Eventos

Todos os eventos abaixo vibram igual no celular e no controle.

**Sobrevivência:** tomando dano · mordido · agarrado por zumbi · morte
(uma última vibração forte) · coração com vida baixa · coração em pânico ·
esforço sobrecarregado · moodle novo (fome, dor, sangramento…) · fome ou
sede extrema · febre/doença · frio/calor · chuva · trovão.

**Combate:** acertar/empurrar zumbi · empurrão/golpe corpo a corpo ·
pisada/golpe firme · matar zumbi · tiro · tiro distante · arma travada ·
clique de arma vazia · explosão.

**Mundo:** abrir/fechar porta, portão ou janela · forçar porta ou janela ·
tirar barricada · alarme de casa · escalar cerca ou janela · queda ·
nadando · achado de forrageio · pescando · cavar/serrar ·
cortar/bater/pregar · ação concluída · subir de nível · item na mão
quebra · item desgastando · gerador por perto.

**Veículos:** porta do carro e partida do motor · batida de carro ·
empurrar carro · pneu furado · motor falhando.

### Como funciona

O Project Zomboid não tem API de vibração em Lua, então o CPV são duas
partes trabalhando juntas no mesmo aparelho:

1. **O mod** (Lua + uma pequena ponte Java via ZombieBuddy) detecta os
   eventos e envia pulsos pela rede local — UDP `49331` / TCP `49332`,
   com um arquivo-ponte compartilhado de reserva.
2. **O app companheiro** recebe os pulsos e aciona o motor do celular ou
   os motores do controle, preservando força, duração e os intervalos de
   silêncio entre pulsos. Se o motor do celular não tiver controle fino
   de amplitude, a força é simulada com ritmo rápido de liga/desliga
   dentro da mesma duração total.

A checagem inicial usa uma confirmação assinada, então só o app CPV de
verdade consegue responder — a mensagem “vibração OK” significa que o app
está realmente escutando. Detalhes do protocolo:
[docs/PROTOCOL.md](docs/PROTOCOL.md).

### Problemas comuns

- **“Vibração OK” mas nada vibra:** confira se o app está no destino que
  você espera (celular *ou* controle) com o círculo verde ligado, e se
  nenhum app/mod de vibração antigo está rodando junto. O CPV usa portas
  próprias, mas versões antigas do próprio CPV precisam ser removidas.
- **O aviso diz que o app não respondeu:** abra o app CPV, ligue a
  vibração, permita rodar em segundo plano / libere da otimização de
  bateria (em Configurações, no app) e entre no mundo de novo.
- **Forte demais / fraco demais:** ajuste a **Intensidade máxima global**
  em Opções → Mods → CPV.
- **Um evento incomoda:** cada evento tem seu liga/desliga na mesma tela
  de opções.

### Compilar do código-fonte

```
python3 build.py
```

Gera os ZIPs do mod e o APK em `releases/`. O APK é assinado com uma
keystore de debug local, se houver (use a variável de ambiente
`CPV_KEYSTORE` pra usar a sua); nunca commite uma keystore.

### Licença e crédito

Licença MIT — veja [LICENSE](LICENSE). Copyright © 2026 Uncle Eddy Cool
Stuffs (UECS). O CPV é código original feito para este projeto; todo o
código-fonte é aberto pra qualquer um usar e compartilhar, com crédito ao
Uncle Eddy Cool Stuffs (UECS).

O CPV exige o framework de terceiros **ZombieBuddy** em tempo de execução
(não incluído, sem afiliação). Project Zomboid é marca da The Indie Stone;
este é um projeto de fã não oficial, sem afiliação nem endosso da The
Indie Stone.

### Camera Shake (mod complementar)

O **UECS - Camera Shake v1.7** é o mod complementar do CPV: a câmera
isométrica treme junto com a vibração — micro tremidinha de milímetros
pulsando vai e volta nas ações leves, crescendo com a força; vibração
comprida treme comprido. Pânico treme, quase morte treme.

Ative **ZombieBuddy + CPV + UECS - Camera Shake** e abra o app CPV:
celular/controle e câmera pulsam juntos. Opções em
pause > Opções > Mods > UECS - Camera Vibration Control — intensidade
global 0–100 (padrão 50), frequência, duração e liga/desliga por caso,
mudando na hora. Sem o CPV, a câmera ainda treme ao bater/apanhar, no
pânico e quase morte. Vai no pacote completo e também separado acima.
