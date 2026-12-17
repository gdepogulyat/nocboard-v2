# NocBoard v2.0

![NocBoard Dashboard](screenshot.png)

[Русский](#русский) | [English](#english)

---

# Русский

**NocBoard v2.0** — лёгкая автономная система визуального мониторинга серверов и рабочих станций для NOC-экранов и дежурных мониторов. Проект вырос из [nocboard v1](https://github.com/gdepogulyat/nocboard) (Zabbix + Grafana) в самостоятельное решение **с нуля**: тот же смысл — цветные плитки-статусы железа на стене, — но без Zabbix, Grafana, Docker и баз данных. Один `.exe` сервера со встроенным веб-интерфейсом + лёгкий кроссплатформенный агент.

## Почему без Zabbix/Grafana

| | Zabbix + Grafana (v1) | NocBoard v2 |
|---|---|---|
| Установка | сервер БД, веб, PHP, Docker, агенты | один `.exe` + один `.exe` агента |
| Память | сотни МБ | ~15–20 МБ на узел |
| Пороги/карточки | настраиваются через UI Zabbix | встроены, цветные плитки |
| Температура/SMART | требуют доп. плагинов | через LibreHardwareMonitor / lm-sensors |
| Доступ | логин в Zabbix | пароль в панели + allowlist IP на агенте |

## Как это работает (пассивная модель)

Сервер **сам опрашивает** каждый агент по HTTP (`GET /metrics`) каждые 10 секунд (таймаут 8 с). Агент ничего не отправляет сам и не знает адреса сервера для исходящих — ему нужно только слушать свой порт и пускать запросы от разрешённого IP сервера. Из этого следуют два важных правила:

- **В локальной сети** всё работает сразу: сервер видит агенты по LAN.
- **Через интернет** проброс порта нужен **на стороне клиента** (роутер клиента → внутренний IP машины с агентом), потому что соединение всегда идёт «сервер → агент». На сервере пробрасывать порт для агентов не нужно.

Порты по умолчанию: веб-панель **9100**, агент **9105** (меняются при установке).

## Возможности

- Адаптивная сетка плиток: перестраивается под ширину окна/монитора (от 2 колонок на ноутбуке до 6–8 на широком NOC-экране).
- Статусы карточек всегда на английском: **OK** (зелёный), **WARNING** (оранжевый), **CRITICAL** (красный), **OFFLINE** (серый). Пороги: CPU/RAM > 90% или свободно ≤ 5% на системном разделе (`C:` или `/`) → WARNING; CPU > 85 °C или износ диска `Life < 10%` → CRITICAL.
- Двуязычный интерфейс (EN/RU) с переключателем в шапке; язык по умолчанию задаётся при установке.
- Автопоиск агентов в локальной `/24` подсети (кнопка «Найти в сети» / «Scan LAN»).
- Защита: вход по паролю (по умолчанию `admin`, меняется в панели) + белый список IP/имени сервера на агенте.
- SMART-код диска: `101 → SMART: OK`, `102 → SMART: FAIL`, `0..100 → Life: X%`.
- Кроссплатформенно: Windows (x86/x64, служба + значок в трее) и Linux (systemd).

## Требования

- **Для работы:** Windows 7+ / Linux (glibc). Ничего дополнительно ставить не нужно.
- **Для сборки из исходников:** Go 1.22+, Inno Setup 6 (для `.exe`-установщиков), `github.com/akavel/rsrc` (иконки в `.exe`).
## Установка — Windows

### 1. Сервер (`NocBoard-Server-Setup.exe`)
Запусти установщик **от имени администратора**. На первом экране выбери язык веб-интерфейса по умолчанию (**English** / **Русский**), затем укажи:
- **Порт веб-интерфейса** — по умолчанию `9100`.
- **Пароль администратора** — по умолчанию `admin` (сразу задай свой).

После установки панель откроется на `http://localhost:9100`, в трее появится значок **NocBoard Server** (запуск/остановка/перезапуск службы, открытие панели в браузере).

### 2. Агент (`NocBoard-Agent-Setup.exe`)
Запусти на контролируемом ПК. Выбери язык и укажи:
- **IP-адрес или имя хоста NocBoard Server** — адрес, по которому сервер будет стучаться к агенту:
  - в локальной сети — **локальный IP сервера** (например `192.168.1.10`);
  - через интернет — **публичный IP/домен сервера** (или IP роутера клиента, если сервер в той же сети — локальный IP).
- **Порт агента** — по умолчанию `9105`.

Инсталлер сам откроет порт в брандмауэре Windows и зарегистрирует службу `NocBoardAgent`.

### 3. Активация датчиков температуры CPU и SMART (важно!)
**Зачем:** без этого шага панель показывает CPU/RAM/диск, но **строк `CPU Temp` и `SMART` не будет** — температура и здоровье диска читаются отдельным скриптом, который скачивает библиотеку LibreHardwareMonitor.
На **финальном экране установщика агента** показана готовая команда — скопируй её и выполни в **PowerShell от имени администратора**:

    powershell -ExecutionPolicy Bypass -File "C:\Program Files (x86)\NocBoard Agent\setup_lhm.ps1"

Скрипт делает 4 шага:
1. Скачивает `LibreHardwareMonitorLib 0.9.3` (NuGet) в подпапку `...\NocBoard Agent\LHM\` (если ещё не скачано).
2. Создаёт рядом с агентом `get_hw.ps1` — читатель температуры CPU и SMART-здоровья системного диска.
3. Добавляет папку агента в исключения Windows Defender (иначе драйвер сенсоров блокируется).
4. Перезапускает службу `NocBoardAgent` и сразу тестирует датчики, печатая например `CPU Temp (C): 34.9` и `OS Disk Health: 101`.

**Проверка вручную** (должно вернуть число, а не `-1`):

    powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Program Files (x86)\NocBoard Agent\get_hw.ps1" temp

**Если температура = `-1`:**
- Запускай `setup_lhm.ps1` **от администратора** — без прав LHM не поднимает ring0-драйвер сенсоров.
- Проверь, что в `...\NocBoard Agent\LHM\` лежит `LibreHardwareMonitorLib.dll` (иначе нет интернета или заблокировал антивирус).
- На части десктопных плат LHM не видит `Package/Tctl` — включается WMI-фоллбек `MSAcpi_ThermalZoneTemperature`; если и он пуст, температура недоступна аппаратно (особенность материнки, не баг).

### 4. Удалённый клиент через интернет (NAT / MikroTik)
Поскольку сервер сам стучится к агенту:
1. На **роутере клиента** пробрось внешний TCP-порт (например `9105`) на локальный IP машины с агентом.
2. В панели добавь хост с **внешним IP/доменом роутера клиента** и проброшенным портом.
3. На агенте в поле «IP сервера» укажи адрес, под которым сервер реально к нему приходит (для интернета — публичный IP сервера).

## Установка — Linux

**Сервер:**

    chmod +x nocboard-server-linux
    sudo ./nocboard-server-linux install --port 9100 --pass "ваш_пароль"

**Агент:**

    chmod +x nocboard-agent-linux setup_linux_hw.sh
    sudo ./nocboard-agent-linux install --server 192.168.1.10 --port 9105

**Датчики (температура + SMART):**

    sudo apt install lm-sensors smartmontools   # или dnf/pacman-аналог
    sudo ./setup_linux_hw.sh                     # кладёт /usr/local/bin/get_hw.sh

Скрипт настраивает `sudoers` для `smartctl` без пароля (нужно службе агента).
## Работа с веб-панелью

1. Открой `http://<сервер>:9100`, войди по паролю (`admin` по умолчанию).
2. **EN / RU** в шапке — переключение языка интерфейса (сохраняется в браузере).
3. **+ Хост / + Host** — добавить вручную (IP/имя + порт агента).
4. **Найти в сети / Scan LAN** — сканирует локальные `/24` подсети на порту `9105` и добавляет найденные агенты.
5. **Смена пароля / Change Password** — сменить пароль администратора (мин. 4 символа).
6. Крестик в углу карточки — удалить хост.
7. Серая карточка = оффлайн. Причина видна в `GET /api/state` в поле `last_error`: `HTTP 403` = не совпал allowlist (укажи на агенте тот IP, с которого реально приходит сервер), `connectex/timeout` = агент не запущен/порт закрыт/нет проброса, `bad JSON` = сломан `get_hw.ps1`.

## Безопасность
- Веб-панель: пароль (SHA-256 + соль в `server_config.json`), сессия в HttpOnly-cookie на 30 дней.
- Агент: `/metrics` пускается только с IP/имени из поля `server_ip` (IPv4/IPv6 + DNS-резолв); пустое поле = пускает всех.

## Сборка из исходников

    build_all.bat

Что происходит: `go mod tidy` → сборка Windows-бинарников под `GOARCH=386` (универсально x32/x64; для трея `-H=windowsgui`) и Linux под `amd64` → компиляция `installer\server.iss` и `installer\agent.iss` через `ISCC.exe` (Inno Setup ищется в `Program Files` и `Program Files (x86)`). Артефакты в `dist/`.

**Структура репозитория (что в git):** `cmd/`, `installer/`, `go.mod`, `go.sum`, `build_all.bat`, `icon.ico`, `icon.png`, `setup_lhm.ps1`, `setup_linux_hw.sh`, `README.md`, `LICENSE`, `.gitignore`. **Не в git:** `dist/`, `*.syso`, `*.bak`, `server_config.json`, `agent_config.json`, `LHM/`.

## Лицензия
MIT — см. [LICENSE](LICENSE).

---

# English

**NocBoard v2.0** is a lightweight, self-contained visual monitoring dashboard for NOC/wall screens. It grew out of [nocboard v1](https://github.com/gdepogulyat/nocboard) (Zabbix + Grafana) and was rebuilt **from scratch** with the same idea — color-coded hardware tiles — but with **no Zabbix, Grafana, Docker or databases**: one server `.exe` with an embedded web UI plus a tiny cross-platform agent.

## Why not Zabbix/Grafana
| | Zabbix + Grafana (v1) | NocBoard v2 |
|---|---|---|
| Install | DB + web + PHP + Docker + agents | one server `.exe` + one agent `.exe` |
| RAM | hundreds of MB | ~15–20 MB per node |
| Tiles/thresholds | configured in Zabbix UI | built-in color tiles |
| Temp/SMART | extra plugins | LibreHardwareMonitor / lm-sensors |
| Access | Zabbix login | dashboard password + per-agent IP allowlist |
## How it works (passive / pull model)
The **server polls** each agent over HTTP (`GET /metrics`) every 10 s (8 s timeout). Agents never push data and don't need outbound access — they only listen on their port and accept requests from the allowed server IP. Therefore:
- **LAN:** works out of the box.
- **Internet:** port forwarding must be set up **on the client side** (client router → agent's LAN IP), because the connection always goes server → agent. No forwarding is needed on the server for agents.

Default ports: web UI **9100**, agent **9105** (changeable at install).

## Features
- Responsive tile grid that reflows to window/monitor width (2 columns on a laptop up to 6–8 on a wide NOC screen).
- Tile statuses always in English: **OK** (green), **WARNING** (orange), **CRITICAL** (red), **OFFLINE** (gray). Thresholds: CPU/RAM > 90% or free ≤ 5% on the OS drive (`C:` or `/`) → WARNING; CPU > 85 °C or disk `Life < 10%` → CRITICAL.
- Bilingual UI (EN/RU) with a header switch; default language chosen at install.
- LAN auto-discovery of agents on port `9105` ("Scan LAN").
- Security: password login (default `admin`, changeable) + server-IP allowlist on the agent.
- SMART codes: `101 → SMART: OK`, `102 → SMART: FAIL`, `0..100 → Life: X%`.
- Cross-platform: Windows (x86/x64, service + tray) and Linux (systemd).

## Requirements
- **To run:** Windows 7+ / Linux (glibc). Nothing else needed.
- **To build:** Go 1.22+, Inno Setup 6, `github.com/akavel/rsrc`.

## Install — Windows
1. **Server:** run `NocBoard-Server-Setup.exe` as admin → pick UI language, port (`9100`), password (`admin`). Open `http://localhost:9100`; a tray icon appears.
2. **Agent:** run `NocBoard-Agent-Setup.exe` on the target → pick language, enter the **server IP/hostname** the server will use to reach this agent (LAN IP in a local network, public IP/domain over the internet) and agent port (`9105`). Firewall rule and service are set automatically.
3. **Enable CPU temp & SMART (required for those fields).** Copy the command shown on the installer's final page and run it in an **elevated PowerShell**:

    powershell -ExecutionPolicy Bypass -File "C:\Program Files (x86)\NocBoard Agent\setup_lhm.ps1"

   It downloads LibreHardwareMonitorLib 0.9.3 into `...\LHM\`, creates `get_hw.ps1`, adds a Defender exclusion, restarts `NocBoardAgent`, and prints a self-test (e.g. `CPU Temp (C): 34.9`, `OS Disk Health: 101`). Verify manually:

    powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Program Files (x86)\NocBoard Agent\get_hw.ps1" temp

   If it returns `-1`: run as admin; ensure `LHM\LibreHardwareMonitorLib.dll` exists; on some boards LHM can't read `Package/Tctl` and the WMI thermal-zone fallback is also empty — then temp is unavailable at the hardware level.
4. **Remote client via NAT:** forward an external TCP port (e.g. `9105`) **on the client router** to the agent's LAN IP; add the host with the client router's public IP/domain and forwarded port; set the agent's `server_ip` to the address the server actually connects from.

## Install — Linux

    chmod +x nocboard-server-linux && sudo ./nocboard-server-linux install --port 9100 --pass "your_password"
    chmod +x nocboard-agent-linux setup_linux_hw.sh && sudo ./nocboard-agent-linux install --server YOUR_SERVER_IP --port 9105
    sudo apt install lm-sensors smartmontools && sudo ./setup_linux_hw.sh

## Using the dashboard
Login → **EN/RU** switch → **+ Host** / **Scan LAN** / **Change Password**; ✕ on a tile removes it. A gray tile is offline; the reason is in `GET /api/state` field `last_error` (`HTTP 403` = allowlist mismatch, `connectex/timeout` = agent unreachable / no port forward, `bad JSON` = broken sensor script).

## Build from source

    build_all.bat

`go mod tidy` → Windows binaries `GOARCH=386` (tray with `-H=windowsgui`) + Linux `amd64` → `ISCC.exe installer\server.iss` and `installer\agent.iss` (Inno Setup auto-detected in `Program Files` and `Program Files (x86)`). Output in `dist/`.

## License
MIT — see [LICENSE](LICENSE).
