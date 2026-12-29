# CPV — Controller & Phone Vibration

![CPV logo](assets/cpv-logo-1024.png)

**Feel Project Zomboid in your hands.**

CPV is a Project Zomboid **Build 42** mod plus a small Android companion app.
The mod detects in-game events — damage, bites, doors, gunshots, panic,
scare, dying, falls, car crashes and much more — and vibrates **your phone
or your connected controller** with synced pulse designs. The destination
is **automatic by default**: the phone vibrates, and only the controller
when a controller is recognised. **Both together** is an option. The CPV app is required for vibration for now: install it and keep it
open. Camera Shake does not need the app.
Every vibration works the same on phone and controller, with the same
strength, duration and pulse patterns — weak, normal, strong, long and
pulsing, with static rest between pulses.

By **Uncle Eddy Cool Stuffs (UECS)**. Open source under the MIT License —
use it, share it, build on it; just keep the attribution.

## Downloads

You need **both parts** — the app and the mod — from the GitHub Releases
page:

**https://github.com/UncleEddycoolstuffs/CPV-Controller-Phone-Vibration/releases**

| File | What it is |
|---|---|
| `CPV-v1.3.0-complete.zip` | **Complete — app + mod + Camera Shake** in a single download, just to make downloading easier. It is **not** a Steam Workshop package: CPV is not posted on the Steam Workshop |
| `CPV-v1.2.0.apk` | **App only** — the Android companion app |
| `CPV-v1.2.0-import.zip` | **Mod only** — ready to import into Zomdroid |
| `UECS-Camera-Shake-v1.13-import.zip` | **Camera Shake only** — complementary mod: the camera shakes together with the vibration |

> **Requirements:** Project Zomboid Build 42 (42 / 42.20 / 42.23 builds
> included), the **ZombieBuddy** framework enabled, and an Android phone
> (the same phone running Zomdroid works). A Bluetooth/USB controller is
> optional — the phone itself can vibrate.

## Installation

1. **Install the app** (`CPV-v1.2.0.apk`) on your phone and open it.
2. **Automatic** is the default: phone vibrates, controller only when
   recognised. Phone, controller and **both together** are buttons on
   the main screen. The **green circle** shows what is active;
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

**UECS - Camera Shake v1.13** is CPV's complementary mod: the isometric
camera shakes **up and down** together with the vibration — a smooth
vertical shake on light actions, growing with vibration strength;
a long vibration shakes long. Panic trembles, near-death trembles.
Camera Shake does not need the app.

Enable **ZombieBuddy + CPV + UECS - Camera Shake** and open the CPV app
(required for vibration): phone/controller and camera pulse together. Options live in
pause > Options > Mods > UECS - Camera Vibration Control — global
intensity 0–100 (default 50), frequency, duration and on/off per case,
applied live. Without CPV the camera still shakes on hit/hurt, panic
and near-death. It is included in the complete package and also
available separately above.

## Options — every adjustment, audited in the code

### CPV mod (in game: Options → Mods → CPV)

| Option | Default | What it does |
|---|---|---|
| Enable vibration | on | Master switch: off = no pulse is sent at all |
| Global maximum intensity | 100 (0–100, step 5) | Ceiling for **every** vibration: even the strongest event (bite, death) never exceeds it. 0 = silent. Lower for subtle, raise for full impact |
| Warn if the app does not answer | on | Startup popup with the download link if the app stays silent for 10 s; when it answers you get “CPV: vibration OK” instead |
| Test pulse on entering the world | on | One double pulse on spawn so you feel it is alive |

**43 per-event toggles** (all on by default — turn off anything you don't
want to feel; phone and controller behave identically):

- *Survival (13):* taking damage · bitten · death (final strong vibration)
  · low-health heartbeat · panic heartbeat · overloaded effort · new
  moodle · grabbed by a zombie · extreme hunger/thirst · fever/sickness
  · cold/heat · rain · thunderstorm
- *Combat (9):* hit/shove a zombie · shove/melee swing · stomp/solid hit
  · kill a zombie · gunshot · distant gunshot · gun jammed · empty-gun
  click · explosion
- *World (16):* open/close door, gate or window · forcing a door/window
  · removing a barricade · house alarm · climb fence/window · fall/
  knockdown · swimming · foraging find · fishing · digging/sawing ·
  chop/bash/hammer · action finished · skill level up · item breaks ·
  item wearing down · generator nearby
- *Vehicles (5):* car door & engine start · car crash · pushing a car ·
  flat tire · engine failing

### Camera Shake mod (pause → Options → Mods → UECS - Camera Vibration Control)

25 options, all applied **live** from the pause menu — no restart, no new
save. (The Sandbox page is only a fallback if ModOptions is unavailable.)

| Option | Default | What it does |
|---|---|---|
| Enable camera shake | on | Master switch for all shaking |
| GLOBAL shake intensity | 50 (0–100, step 5) | Scales **every** shake at once. 0 = off; 50 = millimetre micro-shake on light actions, growing with CPV pulse strength (bite/death bigger); 100 = ceiling, still nothing absurd |
| Vertical shake frequency | slider 10 (4–24, step 1) | Smooth up-and-down oscillation, about 3–4 Hz. Lower = slower/softer |
| Base shake duration | 220 ms (80–600, step 20) | Base length for hit (capped 220 ms) / hurt (260–420 ms). CPV-followed shakes use the vibration's own duration: long vibration shakes long |
| Camera follows CPV vibration | on | Every CPV pulse shakes the camera with the same duration, pattern and relative strength — camera + phone/controller together |
| Shake when hitting / when hurt | on / on | Own hit/hurt shake (works even without CPV) |
| Tremble in panic | on | Pulsing micro-tremble while panic moodle ≥ 2, faster as panic rises |
| Tremble when near death | on | Health < 30 pulses; below 15, stronger and longer |
| Vibrate phone/controller via CPV | on | Hit/hurt/death also send a CPV pulse (needs CPV mod + app open) |
| CPV vibration intensity | 20 (0–100, step 5) | Strength of that hit/hurt pulse sent to CPV |
| Test shake on entering the game | on | One micro-shake 2 s after entering, to check it works |
| 13 common-case toggles | all on | Kill · doors · pushing · chop/hammer/saw · action done/level up · item wear/break · forage/fishing · moodle/overload/fever · rain/thunder/cold-heat · vehicle/engine/alarm · gunshot/empty/jam · climb/fall/swim · explosion/generator — switch a case off and only panic/hurt/near-death keep shaking, if enabled |

### Android app

Main screen stays clean: **phone OR controller** (never both), green
circle = on / gray = off, turn off, exit. The floating notification only
ever shows **On/Off**. Under **Settings**: allow file access (bridge-file
fallback), battery exemption (don't let Android kill it in background),
start/stop vibration service, test pulses (weak / normal / strong+long /
pulsing) on the active destination, choose/clear the bridge file, and a
live status readout (listening, file access, pulse counters). Language
follows the system: Português or English.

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

## What's new in v1.3.0

Two separate mods, same pulse designs in sync: **bite** (strong impact
tapering, weak pulse until treated), **panic** (strong, medium, then
pulsing), **scare** (peak fading to stillness) and **dying** (pulses
closer together and stronger as health drops; death is the last long
vibration tapering away). Static rest between pulses, no continuous
shaking. Kill, stomp and bite about 15% weaker. **Automatic destination**
by default — phone vibrates, controller only when recognised — with
**both together** as an option in the mod and in the app. The CPV app
is required for vibration for now; Camera Shake does not need the app.
Camera Shake v1.13 shakes smoothly **up and down**, approved in test. Green gamepad
indicator just left of centre (CPV) and green screen just right of
centre (Camera Shake) on start. CPV mod v1.2.0 + app v1.2.0 + Camera
Shake v1.13. Requires ZombieBuddy.

## What's new in v1.2.2

Camera Shake v1.8: fine tuning approved by Eddy — bite shake ~15%
weaker (0.58 → 0.49); everything else identical to the approved
v1.7. Complete package updated (mod CPV v1.1.2 + Camera Shake v1.8,
app unchanged v1.1.1). Requires ZombieBuddy.

## What's new in v1.2.1

New Uncle Eddy thumbs-up logo on both mods' posters/icons (CPV mod
v1.1.2 + Camera Shake v1.7.1, app unchanged v1.1.1), Camera Shake
Sandbox fallback ranges/defaults aligned with the pause-menu options
(frequency 4–24 Hz default 10, duration 80–600 ms default 220, CPV
vibration intensity default 20), and this README now documents every
option of both mods and the app.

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
| `CPV-v1.3.0-complete.zip` | **Completo — app + mod + Camera Shake** num download só, só pra facilitar o download. **Não** é pacote da Oficina Steam: o CPV não é postado na Oficina |
| `CPV-v1.2.0.apk` | **Só o app** — o aplicativo Android companheiro |
| `CPV-v1.2.0-import.zip` | **Só o mod** — pronto para importar no Zomdroid |
| `UECS-Camera-Shake-v1.13-import.zip` | **Só o Camera Shake** — mod complementar: a câmera treme junto com a vibração |

> **Requisitos:** Project Zomboid Build 42 (builds 42 / 42.20 / 42.23
> incluídas), o framework **ZombieBuddy** ativado e um celular Android
> (o mesmo celular do Zomdroid serve). Controle Bluetooth/USB é opcional —
> o próprio celular pode vibrar.

### Instalação

1. **Instale o app** (`CPV-v1.2.0.apk`) no celular e abra.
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

### Opções — todas as regulagens, conferidas no código

#### Mod CPV (no jogo: Opções → Mods → CPV)

| Opção | Padrão | O que faz |
|---|---|---|
| Ativar vibração | ligado | Liga/desliga geral: desligado = nenhum pulso é enviado |
| Intensidade máxima global | 100 (0–100, passo 5) | Teto de **toda** vibração: nem o evento mais forte (mordida, morte) passa dele. 0 = silêncio. Baixe pra sutil, suba pro impacto total |
| Avisar se o app não responder | ligado | Janelinha com link de download se o app ficar mudo por 10 s; se responder, aparece “CPV: vibração OK” |
| Pulso de teste ao entrar no mundo | ligado | Um pulso duplo ao nascer, pra sentir que está vivo |

**43 liga/desliga de evento** (todos ligados de fábrica — desligue o que
não quer sentir; celular e controle iguais):

- *Sobrevivência (13):* tomando dano · mordido · morte (última vibração
  forte) · coração vida baixa · coração em pânico · esforço sobrecarregado
  · moodle novo · agarrado por zumbi · fome/sede extrema · febre/doença
  · frio/calor · chuva · trovão
- *Combate (9):* acertar/empurrar zumbi · empurrão/corpo a corpo ·
  pisada/golpe firme · matar zumbi · tiro · tiro distante · arma travada
  · clique de arma vazia · explosão
- *Mundo (16):* abrir/fechar porta, portão ou janela · forçar
  porta/janela · tirar barricada · alarme de casa · escalar cerca/janela
  · queda · nadando · forrageio · pescando · cavar/serrar ·
  cortar/bater/pregar · ação concluída · subir de nível · item quebra ·
  item desgastando · gerador por perto
- *Veículos (5):* porta do carro e partida · batida · empurrar carro ·
  pneu furado · motor falhando

#### Mod Camera Shake (pause → Opções → Mods → UECS - Camera Vibration Control)

25 opções, todas valendo **na hora** pelo menu de pause — sem reiniciar,
sem save novo. (A página do Sandbox é só reserva se o ModOptions faltar.)

| Opção | Padrão | O que faz |
|---|---|---|
| Ligar câmera tremendo | ligado | Liga/desliga geral da tremida |
| Intensidade GLOBAL da tremida | 50 (0–100, passo 5) | Regula **todas** as tremidas de uma vez. 0 = desligado; 50 = micro tremidinha de milímetros nas ações leves, crescendo com a força do pulso CPV (mordida/morte maior); 100 = teto, sem exagero |
| Frequência da tremida vertical | controle 10 (4–24, passo 1) | Oscilação suave de cima pra baixo, cerca de 3–4 Hz. Menor = mais lento/suave |
| Duração base da tremida | 220 ms (80–600, passo 20) | Base pra bater (teto 220 ms) / apanhar (260–420 ms). Tremida que segue o CPV usa a duração da própria vibração: vibração comprida treme comprido |
| Câmera segue a vibração do CPV | ligado | Todo pulso do CPV treme a câmera com mesma duração, padrão e força relativa — câmera + celular/controle juntos |
| Tremer ao bater / ao apanhar | ligado / ligado | Tremida própria ao bater/apanhar (funciona mesmo sem CPV) |
| Tremer em pânico | ligado | Micro tremida pulsando com pânico ≥ 2, acelerando conforme o pânico sobe |
| Tremer quase morrendo | ligado | Saúde < 30 pulsa; abaixo de 15, mais forte e comprido |
| Vibrar celular/controle via CPV | ligado | Bater/apanhar/morte também mandam pulso pro CPV (precisa do mod CPV + app aberto) |
| Intensidade da vibração CPV | 20 (0–100, passo 5) | Força desse pulso de bater/apanhar enviado ao CPV |
| Tremida de teste ao entrar | ligado | Uma micro tremida 2 s depois de entrar, pra conferir |
| 13 liga/desliga de casos comuns | todos ligados | Matar · portas · empurrar · cortar/pregar/serrar · ação concluída/nível · item desgasta/quebra · forrageio/pesca · moodle/sobrecarga/febre · chuva/trovão/frio-calor · veículo/motor/alarme · tiro/vazia/travada · escalar/queda/nadar · explosão/gerador — desligue um caso e só pânico/apanhar/quase morte continuam tremendo, se ligados |

#### App Android

Tela principal limpa: **celular OU controle** (nunca os dois), círculo
verde = ligado / cinza = desligado, desligar, sair. A notificação
flutuante só mostra **Ligado/Desligado**. Em **Configurações**: permitir
acesso aos arquivos (reserva do arquivo-ponte), liberar bateria (pro
Android não matar em segundo plano), iniciar/parar o serviço, testes
(fraca / normal / forte e longa / pulsando) no destino ligado,
escolher/limpar o arquivo-ponte e status ao vivo (escutando, acesso,
contadores de pulsos). Idioma pelo sistema: português ou inglês.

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

### Novidades da v1.3.0

Dois mods separados, mesmos desenhos de pulso sincronizados: **mordida**
(impacto forte diminuindo, pulso fraco até tratar), **pânico** (forte,
médio, depois pulsando), **susto** (pico sumindo até o estático) e
**morrendo** (pulsos mais juntos e fortes com a vida baixando; morte é a
última vibração longa diminuindo). Descanso estático entre pulsos, sem
tremida contínua. Finalizar, pisão e mordida uns 15% mais fracos.
**Destino automático** por padrão — celular vibra, controle só quando
reconhecido — com **os dois juntos** como opção no mod e no app. O app CPV é
necessário pra vibração por enquanto; o Camera Shake não precisa do
app. O Camera Shake v1.13 treme suave **de cima pra baixo**, aprovado
em teste. Controlezinho verde à
esquerda do centro (CPV) e telinha verde à direita do centro (Camera
Shake) ao iniciar. Mod CPV v1.2.0 + app v1.2.0 + Camera Shake v1.13.
Requer ZombieBuddy.

### Novidades da v1.2.2

Camera Shake v1.8: ajuste fininho aprovado pelo Eddy — tremida da
mordida ~15% mais fraca (0.58 → 0.49); todo o resto igual à v1.7
aprovada. Pacote completo atualizado (mod CPV v1.1.2 + Camera Shake
v1.8, app continua v1.1.1). Requer ZombieBuddy.

### Novidades da v1.2.1

Logo novo do Uncle Eddy fazendo joinha nas capas/ícones dos dois mods
(mod CPV v1.1.2 + Camera Shake v1.7.1, app continua v1.1.1), reserva do
Sandbox do Camera Shake alinhada com as opções do pause (frequência
4–24 Hz padrão 10, duração 80–600 ms padrão 220, intensidade da vibração
CPV padrão 20) e este README agora documenta todas as opções dos dois
mods e do app.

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

O **UECS - Camera Shake v1.13** é o mod complementar do CPV: a câmera
isométrica treme **de cima pra baixo** junto com a vibração — tremida
vertical suave nas ações leves, crescendo com a força; vibração
comprida treme comprido. Pânico treme, quase morte treme. O Camera
Shake não precisa do aplicativo.

Ative **ZombieBuddy + CPV + UECS - Camera Shake** e abra o app CPV
(necessário pra vibração): celular/controle e câmera pulsam juntos. Opções em
pause > Opções > Mods > UECS - Camera Vibration Control — intensidade
global 0–100 (padrão 50), frequência, duração e liga/desliga por caso,
mudando na hora. Sem o CPV, a câmera ainda treme ao bater/apanhar, no
pânico e quase morte. Vai no pacote completo e também separado acima.
