package main

import (
	_ "embed"
	"encoding/json"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"

	"github.com/getlantern/systray"
)

//go:embed icon.ico
var iconData []byte

type ServerConfig struct {
	ListenPort int `json:"listen_port"`
}

func getPort() int {
	exe, _ := os.Executable()
	b, err := os.ReadFile(filepath.Join(filepath.Dir(exe), "server_config.json"))
	if err == nil {
		var c ServerConfig
		if json.Unmarshal(b, &c) == nil && c.ListenPort > 0 {
			return c.ListenPort
		}
	}
	return 9100
}

func svcCmd(action string) {
	_ = exec.Command("sc", action, "NocBoardServer").Run()
}

func onReady() {
	svcCmd("start")
	systray.SetIcon(iconData)
	systray.SetTitle("NocBoard Server")
	systray.SetTooltip("NocBoard Monitoring Server")
	mOpen := systray.AddMenuItem("Открыть NocBoard в браузере", "")
	systray.AddSeparator()
	mStart := systray.AddMenuItem("Запустить службу", "")
	mStop := systray.AddMenuItem("Остановить службу", "")
	mRestart := systray.AddMenuItem("Перезапустить службу", "")
	systray.AddSeparator()
	mQuit := systray.AddMenuItem("Выход (остановить сервер)", "")
	go func() {
		for {
			select {
			case <-mOpen.ClickedCh:
				url := fmt.Sprintf("http://localhost:%d", getPort())
				exec.Command("rundll32", "url.dll,FileProtocolHandler", url).Start()
			case <-mStart.ClickedCh:
				svcCmd("start")
			case <-mStop.ClickedCh:
				svcCmd("stop")
			case <-mRestart.ClickedCh:
				svcCmd("stop")
				svcCmd("start")
			case <-mQuit.ClickedCh:
				svcCmd("stop")
				systray.Quit()
			}
		}
	}()
}

func main() {
	systray.Run(onReady, func() {})
}