package main

import (
	"os"
	"strings"

	log "github.com/sirupsen/logrus"
)

func init() {
	level := log.InfoLevel
	debug := os.Getenv("DEBUG")
	if debug != "" && strings.HasPrefix(strings.ToUpper(debug), "Y") {
		level = log.DebugLevel
	}

	log.SetFormatter(&log.TextFormatter{
		FullTimestamp: true,
	})
	log.SetLevel(level)
}

func main() {
	os.Exit(Logic(Parse()))
}
