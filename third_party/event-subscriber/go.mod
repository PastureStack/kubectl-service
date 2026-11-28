module github.com/rancher/event-subscriber

go 1.26.0

toolchain go1.27.3

require (
	github.com/gorilla/websocket v1.5.4-0.20240701034025-d67f41855da4
	github.com/rancher/go-rancher v0.1.1-0.20160626053643-37c17e456a2d
	github.com/sirupsen/logrus v1.10.2
)

require (
	golang.org/x/net v0.63.0 // indirect
	golang.org/x/sys v0.50.0 // indirect
)

replace github.com/rancher/go-rancher => ../go-rancher
