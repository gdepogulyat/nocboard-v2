# NocBoard v2.0

[усский](#русский) | [English](#english)

---

# усский

**NocBoard v2.0** — лёгкая автономная система визуального мониторинга серверов и рабочих станций для NOC-экранов и дежурных мониторов. роект вырос из [nocboard v1](https://github.com/gdepogulyat/nocboard) (Zabbix + Grafana) в самостоятельное решение **с нуля**: тот же смысл — цветные плитки-статусы железа, — но без Zabbix, Grafana, Docker и баз данных. дин `.exe` сервера со встроенным веб-интерфейсом + лёгкий кроссплатформенный агент.

## очему без Zabbix/Grafana

| | Zabbix + Grafana (v1) | NocBoard v2 |
|---|---|---|
| Установка | сервер , веб-сервер, PHP, Docker, агенты | один `.exe` + один `.exe` агента |
| амять | сотни  | ~15–20  на узел |
| ороги/карточки | настраиваются через UI Zabbix | встроены, цветные плитки |
| Температура/SMART | требуют доп. плагинов | через LibreHardwareMonitor / lm-sensors |
| оступ | логин в Zabbix | пароль в веб-панели + allowlist IP на агенте |

## озможности

- 🟢 **OK** — норма; 🟠 **WARNING** — CPU > 90% / RAM > 90% / свободно ≤ 5% на системном разделе (`C:` или `/`); 🔴 **CRIT** — CPU > 85 °C или износ диска `Life < 10%`; ⚫ **OFFLINE** — хост недоступен.
- втопоиск агентов в локальной `/24` подсети (кнопка **«айти в сети»**).
- ащита: вход по паролю (по умолчанию `admin`, меняется в интерфейсе) + белый список IP/имени сервера на стороне агента.
- россплатформенно: Windows (x86/x64, служба + трей) и Linux (systemd).
- SMART-код диска: `101 → SMART: OK`, `102 → SMART: FAIL`, `0..100 → Life: X%`.

## рхитектура и порты

- **Сервер** (`nocboard-server`) — веб на `:9100`, опрашивает агентов каждые 10 с (таймаут 8 с), отдаёт `/api/state`.
- **гент** (`nocboard-agent`) — `GET /metrics` на `:9105`, отдаёт JSON: hostname, os, cpu, ram, temp, disk_life, disks.
- **Трей** (`nocboard-tray`) — значок управления службой сервера в Windows.
- орты настраиваются при установке (`--port`).

## Требования

- **ля работы:** Windows 7+ / Linux (glibc). ичего ставить не нужно.
- **ля сборки из исходников:** Go 1.22+, Inno Setup 6 (для `.exe`-установщиков), `github.com/akavel/rsrc` (иконки в `.exe`).

## ыстрый старт — Windows

### 1. Сервер
Скачай `NocBoard-Server-Setup.exe` из **Releases**, запусти **от имени администратора**. Укажи порт (по умолчанию `9100`), внешний/локальный IP (опционально) и пароль (по умолчанию `admin`). осле установки панель откроется на `http://localhost:9100`, в трее появится значок **NocBoard Server**.

### 2. гент
Скачай `NocBoard-Agent-Setup.exe`, запусти на контролируемом . Укажи **IP или имя хоста сервера** (в локальной сети — локальный IP сервера; через интернет — внешний IP/домен с пробросом) и порт агента (по умолчанию `9105`). нсталлер сам откроет порт в брандмауэре и зарегистрирует службу `NocBoardAgent`.

### 3. ктивация датчиков температуры CPU и SMART (важно!)
ез этого шага **температура и здоровье диска не отображаются** (в панели просто не будет строк CPU Temp / SMART). а **финальном экране установщика агента** показана готовая команда — скопируй её и выполни в **PowerShell от имени администратора**:

    powershell -ExecutionPolicy Bypass -File "C:\Program Files (x86)\NocBoard Agent\setup_lhm.ps1"

то делает скрипт:
1. `[1/4]` Скачивает LibreHardwareMonitorLib 0.9.3 (NuGet) в подпапку `...\NocBoard Agent\LHM\` (если ещё не скачано).
2. `[2/4]` Создаёт рядом с агентом `get_hw.ps1` — читатель температуры CPU и SMART-здоровья системного диска.
3. обавляет папку агента в исключения Windows Defender (драйвер LHM иначе блокируется).
4. `[3/4]` ерезапускает службу `NocBoardAgent`.
5. `[4/4]` Сразу тестирует датчики и печатает, например: CPU Temp (C): 34.9 и OS Disk Health: 101.

**ак проверить вручную** (должно вернуть число, а не `-1`):

    powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Program Files (x86)\NocBoard Agent\get_hw.ps1" temp

**сли температура = `-1`:**
- апускай `setup_lhm.ps1` **от администратора** — без прав LHM не поднимает ring0-драйвер сенсоров.
- роверь, что в `...\NocBoard Agent\LHM\` лежит `LibreHardwareMonitorLib.dll` (иначе нет интернета/заблокировал антивирус).
- а части десктопных плат LHM не видит Package/Tctl — тогда включается WMI-фоллбек MSAcpi_ThermalZoneTemperature; если и он пуст, температура недоступна аппаратно (это не баг, а особенность материнки).

## ыстрый старт — Linux

**Сервер:**

    chmod +x nocboard-server-linux
    sudo ./nocboard-server-linux install --port 9100 --pass "ваш_пароль"

**гент:**

    chmod +x nocboard-agent-linux setup_linux_hw.sh
    sudo ./nocboard-agent-linux install --server 192.168.1.10 --port 9105

**атчики (температура + SMART)** — установи пакеты и выполни скрипт:

    sudo apt install lm-sensors smartmontools
    sudo ./setup_linux_hw.sh

Скрипт настраивает sudoers для smartctl без пароля (нужно службе агента).

## абота с веб-панелью

1. ткрой `http://<сервер>:9100`, войди по паролю (`admin` по умолчанию).
2. **«+ Хост»** — добавить вручную (IP/имя + порт агента).
3. **«айти в сети»** — сканирует локальные `/24` подсети на порту `9105` и предлагает добавить найденные агенты.
4. **«Смена пароля»** — сменить пароль администратора (мин. 4 символа).
5. рестик в углу карточки — удалить хост.
6. Серая карточка = оффлайн. ричина видна в `GET /api/state` в поле `last_error` (`HTTP 403` = allowlist, `connectex/timeout` = агент не отвечает/порт закрыт, `bad JSON` = сломан `get_hw`).

## Удалённый хост через NAT (MikroTik и т.п.)
а роутере клиента пробрось внешний TCP-порт (напр. `9105`) на локальный IP машины с агентом.  панели добавь хост с **внешним IP/доменом роутера** и проброшенным портом. а агенте в `server_ip` укажи IP/домен сервера, под которым сервер реально к нему стучится.

## езопасность
- еб-панель: пароль (SHA-256 + соль в `server_config.json`), сессия в HttpOnly-cookie на 30 дней.
- гент: `/metrics` пускается только с IP/имени из `server_ip` (IPv4/IPv6 + DNS-резолв); пустое поле = пускает всех.

## Сборка из исходников

    build_all.bat

то происходит: `go mod tidy` → генерация иконок `rsrc -arch=386 -ico icon.ico -o cmd\<target>\rsrc.syso` → сборка Windows-бинарников под `GOARCH=386` (универсально x32/x64; для трея `-H=windowsgui`) и Linux под `amd64` → компиляция `installer\server.iss` и `installer\agent.iss` через `ISCC.exe`. ртефакты в `dist/`.

**Структура репозитория (что в git):** `cmd/`, `installer/`, `web/`, `go.mod`, `go.sum`, `build_all.bat`, `icon.ico`, `icon.png`, `setup_lhm.ps1`, `setup_linux_hw.sh`, `README.md`, `LICENSE`, `.gitignore`. **е в git:** `dist/`, `*.syso`, `*.bak`, `server_config.json`, `agent_config.json`, `LHM/`.

## ицензия
MIT — см. [LICENSE](LICENSE).

---

# English

**NocBoard v2.0** is a lightweight, self-contained visual monitoring dashboard for NOC/wall screens. It started as [nocboard v1](https://github.com/gdepogulyat/nocboard) (Zabbix + Grafana) and was rebuilt **from scratch** with the same idea — color-coded hardware tiles — but with **no Zabbix, Grafana, Docker or databases**: one server `.exe` with an embedded web UI plus a tiny cross-platform agent.

## Why not Zabbix/Grafana
| | Zabbix + Grafana (v1) | NocBoard v2 |
|---|---|---|
| Install | DB + web + PHP + Docker + agents | one server `.exe` + one agent `.exe` |
| RAM | hundreds of MB | ~15–20 MB per node |
| Tiles/thresholds | configured in Zabbix UI | built-in color tiles |
| Temp/SMART | extra plugins | LibreHardwareMonitor / lm-sensors |
| Access | Zabbix login | dashboard password + per-agent IP allowlist |

## Features
- 🟢 OK / 🟠 WARNING (CPU>90%, RAM>90%, free ≤5% on `C:` or `/`) / 🔴 CRIT (CPU>85 °C or disk `Life<10%`) / ⚫ OFFLINE.
- LAN auto-discovery of agents on port `9105`.
- Password login (default `admin`, changeable) + server-IP allowlist on the agent.
- Cross-platform: Windows (x86/x64, service + tray) and Linux (systemd).
- SMART codes: `101 → SMART: OK`, `102 → SMART: FAIL`, `0..100 → Life: X%`.

## Architecture & ports
- **Server** on `:9100`, polls agents every 10 s (8 s timeout), serves `/api/state`.
- **Agent** `GET /metrics` on `:9105` → JSON hostname, os, cpu, ram, temp, disk_life, disks.
- **Tray** — Windows service controller. Ports set at install (`--port`).

## Quick start — Windows
1. **Server:** run `NocBoard-Server-Setup.exe` as admin → port `9100`, password `admin`. Open `http://localhost:9100`; tray icon appears.
2. **Agent:** run `NocBoard-Agent-Setup.exe` on the target → server IP/hostname + port `9105`. Firewall rule and service are set automatically.
3. **Enable CPU temp & SMART (required for those fields).** On the installer's final page copy the command and run it in an **elevated PowerShell**:

    powershell -ExecutionPolicy Bypass -File "C:\Program Files (x86)\NocBoard Agent\setup_lhm.ps1"

   The script downloads LibreHardwareMonitorLib 0.9.3 into `...\LHM\`, creates `get_hw.ps1`, adds a Defender exclusion, restarts `NocBoardAgent`, and prints a self-test (e.g. CPU Temp (C): 34.9, OS Disk Health: 101). Verify manually:

    powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Program Files (x86)\NocBoard Agent\get_hw.ps1" temp

   If it returns `-1`: run as admin; ensure `LHM\LibreHardwareMonitorLib.dll` exists; on some boards LHM can't read Package/Tctl and the WMI thermal-zone fallback is also empty — then temp is unavailable at the hardware level.

## Quick start — Linux

    chmod +x nocboard-server-linux && sudo ./nocboard-server-linux install --port 9100 --pass "your_password"
    chmod +x nocboard-agent-linux setup_linux_hw.sh && sudo ./nocboard-agent-linux install --server YOUR_SERVER_IP --port 9105
    sudo apt install lm-sensors smartmontools && sudo ./setup_linux_hw.sh

## Using the dashboard
Login → **+ Хост** (add) / **айти в сети** (scan) / **Смена пароля** (change password); ✕ on a tile removes it. A gray tile is offline; the reason is in `GET /api/state` field `last_error` (`HTTP 403` = allowlist, `connectex/timeout` = agent unreachable, `bad JSON` = broken sensor script).

## Remote host via NAT (MikroTik)
Forward an external TCP port (e.g. `9105`) to the agent's LAN IP; add the host with the router's public IP/domain and forwarded port; set `server_ip` on the agent to the address the server actually connects from.

## Build from source

    build_all.bat

`go mod tidy` → `rsrc` icon resources → Windows binaries `GOARCH=386` (tray with `-H=windowsgui`) + Linux `amd64` → `ISCC.exe installer\server.iss` and `installer\agent.iss`. Output in `dist/`.

## License
MIT — see [LICENSE](LICENSE).
