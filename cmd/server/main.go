package main

import (
"crypto/rand"
"crypto/sha256"
"embed"
"encoding/hex"
"encoding/json"
"flag"
"fmt"
"io/fs"
"log"
"net"
"net/http"
"os"
"os/exec"
"path/filepath"
"runtime"
"strconv"
"sync"
"time"

"github.com/kardianos/service"
)

//go:embed web/*
var webFS embed.FS

type Host struct {
ID   string `json:"id"`
Name string `json:"name"`
Org  string `json:"org"`
IP   string `json:"ip"`
Port int    `json:"port"`
}

type ServerConfig struct {
ListenPort int    `json:"listen_port"`
PublicIP   string `json:"public_ip"`
LocalIP    string `json:"local_ip"`
PassHash   string `json:"pass_hash"`
Hosts      []Host `json:"hosts"`
	Language   string `json:"language"`
}

type Telemetry struct {
Hostname string         `json:"hostname"`
CPU      float64        `json:"cpu"`
RAM      float64        `json:"ram"`
Temp     *float64       `json:"temp"`
DiskLife *float64       `json:"disk_life"`
Disks    map[string]int `json:"disks"`
}

type HostState struct {
Host
Online    bool       `json:"online"`
Telemetry *Telemetry `json:"telemetry"`
LastError string     `json:"last_error,omitempty"`
}

var (
mu       sync.RWMutex
cfg      ServerConfig
states   = make(map[string]HostState)
sessions = make(map[string]time.Time)
)

func hashPass(p string) string {
h := sha256.Sum256([]byte("nocboard_salt_" + p))
return hex.EncodeToString(h[:])
}

func cfgPath() string {
exe, _ := os.Executable()
return filepath.Join(filepath.Dir(exe), "server_config.json")
}

func loadCfg() {
cfg = ServerConfig{ListenPort: 9100, Language: "en", PassHash: hashPass("admin"), Hosts: []Host{}}
if b, err := os.ReadFile(cfgPath()); err == nil {
_ = json.Unmarshal(b, &cfg)
}
saveCfg()
}

func saveCfg() {
b, _ := json.MarshalIndent(cfg, "", "  ")
_ = os.WriteFile(cfgPath(), b, 0600)
}

func openFirewall(port int) {
if runtime.GOOS == "windows" {
rule := fmt.Sprintf("NocBoard Server %d", port)
_ = exec.Command("netsh", "advfirewall", "firewall", "delete", "rule", "name="+rule).Run()
_ = exec.Command("netsh", "advfirewall", "firewall", "add", "rule",
"name="+rule, "dir=in", "action=allow", "protocol=TCP", fmt.Sprintf("localport=%d", port)).Run()
}
}

func pollAll() {
mu.RLock()
list := append([]Host(nil), cfg.Hosts...)
mu.RUnlock()

client := &http.Client{Timeout: 8 * time.Second}
var wg sync.WaitGroup

for _, h := range list {
wg.Add(1)
go func(h Host) {
defer wg.Done()
st := HostState{Host: h}
resp, err := client.Get(fmt.Sprintf("http://%s:%d/metrics", h.IP, h.Port))
switch {
case err != nil:
st.LastError = err.Error()
case resp.StatusCode != 200:
st.LastError = fmt.Sprintf("HTTP %d", resp.StatusCode)
resp.Body.Close()
default:
var t Telemetry
if json.NewDecoder(resp.Body).Decode(&t) != nil {
st.LastError = "bad JSON"
} else {
st.Online = true
st.Telemetry = &t
}
resp.Body.Close()
}
mu.Lock()
states[h.ID] = st
mu.Unlock()
}(h)
}
wg.Wait()
}

func scanLAN(port int) []map[string]any {
var prefixes []string
ifaces, _ := net.Interfaces()
for _, iface := range ifaces {
if iface.Flags&net.FlagUp == 0 || iface.Flags&net.FlagLoopback != 0 {
continue
}
addrs, _ := iface.Addrs()
for _, a := range addrs {
if ipnet, ok := a.(*net.IPNet); ok && ipnet.IP.To4() != nil {
ip4 := ipnet.IP.To4()
prefixes = append(prefixes, fmt.Sprintf("%d.%d.%d.", ip4[0], ip4[1], ip4[2]))
}
}
}

var found []map[string]any
var fmu sync.Mutex
var wg sync.WaitGroup
client := &http.Client{Timeout: 2000 * time.Millisecond}

for _, pref := range prefixes {
for i := 1; i <= 254; i++ {
ip := pref + strconv.Itoa(i)
wg.Add(1)
go func(target string) {
defer wg.Done()
resp, err := client.Get(fmt.Sprintf("http://%s:%d/metrics", target, port))
if err == nil && resp.StatusCode == 200 {
var t Telemetry
if json.NewDecoder(resp.Body).Decode(&t) == nil {
fmu.Lock()
found = append(found, map[string]any{"ip": target, "port": port, "hostname": t.Hostname})
fmu.Unlock()
}
resp.Body.Close()
}
}(ip)
}
}
wg.Wait()
return found
}

func isAuth(r *http.Request) bool {
c, err := r.Cookie("nb_sess")
if err != nil {
return false
}
mu.RLock()
exp, ok := sessions[c.Value]
mu.RUnlock()
return ok && time.Now().Before(exp)
}

func authWrap(next http.HandlerFunc) http.HandlerFunc {
return func(w http.ResponseWriter, r *http.Request) {
if !isAuth(r) {
http.Error(w, "Unauthorized", http.StatusUnauthorized)
return
}
next(w, r)
}
}

type srvProg struct{}

func (p *srvProg) Start(s service.Service) error { go p.run(); return nil }
func (p *srvProg) Stop(s service.Service) error  { return nil }

func (p *srvProg) run() {
go func() {
for {
pollAll()
time.Sleep(10 * time.Second)
}
}()

sub, _ := fs.Sub(webFS, "web")
http.Handle("/", http.FileServer(http.FS(sub)))

http.HandleFunc("/api/config", func(w http.ResponseWriter, r *http.Request) { w.Header().Set("Content-Type", "application/json"); mu.RLock(); _ = json.NewEncoder(w).Encode(map[string]string{"language": cfg.Language}); mu.RUnlock() })
http.HandleFunc("/api/login", func(w http.ResponseWriter, r *http.Request) {
var in struct{ Password string }
_ = json.NewDecoder(r.Body).Decode(&in)
mu.RLock()
ok := hashPass(in.Password) == cfg.PassHash
mu.RUnlock()
if !ok {
http.Error(w, "Wrong password", http.StatusUnauthorized)
return
}
b := make([]byte, 16)
_, _ = rand.Read(b)
tok := hex.EncodeToString(b)
mu.Lock()
sessions[tok] = time.Now().Add(30 * 24 * time.Hour)
mu.Unlock()
http.SetCookie(w, &http.Cookie{Name: "nb_sess", Value: tok, Path: "/", HttpOnly: true, MaxAge: 2592000})
})

http.HandleFunc("/api/scan", authWrap(func(w http.ResponseWriter, r *http.Request) {
p, _ := strconv.Atoi(r.URL.Query().Get("port"))
if p == 0 {
p = 9105
}
res := scanLAN(p)
w.Header().Set("Content-Type", "application/json")
_ = json.NewEncoder(w).Encode(res)
}))

http.HandleFunc("/api/state", authWrap(func(w http.ResponseWriter, r *http.Request) {
mu.RLock()
var out []HostState
for _, h := range cfg.Hosts {
if st, ok := states[h.ID]; ok {
out = append(out, st)
} else {
out = append(out, HostState{Host: h})
}
}
mu.RUnlock()
w.Header().Set("Content-Type", "application/json")
_ = json.NewEncoder(w).Encode(out)
}))

http.HandleFunc("/api/hosts", authWrap(func(w http.ResponseWriter, r *http.Request) {
if r.Method == "POST" {
var h Host
_ = json.NewDecoder(r.Body).Decode(&h)
if h.Port == 0 {
h.Port = 9105
}
h.ID = fmt.Sprintf("%d", time.Now().UnixNano())
mu.Lock()
cfg.Hosts = append(cfg.Hosts, h)
saveCfg()
mu.Unlock()
go pollAll()
} else if r.Method == "PUT" {
var h Host
if err := json.NewDecoder(r.Body).Decode(&h); err != nil {
http.Error(w, "Bad request", http.StatusBadRequest)
return
}
mu.Lock()
for i, existing := range cfg.Hosts {
if existing.ID == h.ID {
h.ID = existing.ID
cfg.Hosts[i] = h
break
}
}
mu.Unlock()
saveCfg()
pollAll()
w.WriteHeader(http.StatusOK)
} else if r.Method == "DELETE" {
id := r.URL.Query().Get("id")
mu.Lock()
var next []Host
for _, h := range cfg.Hosts {
if h.ID != id {
next = append(next, h)
}
}
cfg.Hosts = next
delete(states, id)
saveCfg()
mu.Unlock()
}
}))

http.HandleFunc("/api/password", authWrap(func(w http.ResponseWriter, r *http.Request) {
var in struct{ Old, New string }
_ = json.NewDecoder(r.Body).Decode(&in)
mu.Lock()
defer mu.Unlock()
if hashPass(in.Old) != cfg.PassHash || len(in.New) < 4 {
http.Error(w, "Invalid password", http.StatusBadRequest)
return
}
cfg.PassHash = hashPass(in.New)
saveCfg()
}))

log.Fatal(http.ListenAndServe(fmt.Sprintf(":%d", cfg.ListenPort), nil))
}

func main() {
loadCfg()
s, _ := service.New(&srvProg{}, &service.Config{
Name:         "NocBoardServer",
DisplayName:  "NocBoard Monitoring Server",
Description:  "Lightweight visual monitoring server for NocBoard.",
})

if len(os.Args) > 1 {
switch os.Args[1] {
case "install":
fs := flag.NewFlagSet("install", flag.ExitOnError)
port := fs.Int("port", 9100, "Web UI port")
pass := fs.String("pass", "", "Admin password")
pub := fs.String("pub-ip", "", "Public server IP")
loc := fs.String("loc-ip", "", "Local server IP")
			lang := fs.String("lang", "en", "Default UI language (en/ru)")
_ = fs.Parse(os.Args[2:])
cfg.ListenPort = *port
			if *lang != "" {
				cfg.Language = *lang
			}
if *pub != "" {
cfg.PublicIP = *pub
}
if *loc != "" {
cfg.LocalIP = *loc
}
if *pass != "" {
cfg.PassHash = hashPass(*pass)
}
saveCfg()
openFirewall(*port)
_ = service.Control(s, "stop")
_ = service.Control(s, "uninstall")
_ = service.Control(s, "install")
_ = service.Control(s, "start")
return
case "uninstall":
_ = service.Control(s, "stop")
_ = service.Control(s, "uninstall")
return
}
}
_ = s.Run()
}


