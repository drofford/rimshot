package main

import (
	"fmt"
	"os"
	"path/filepath"
	"runtime/debug"

	"github.com/alecthomas/kong"
)

const (
	FMT = "%-19s: %s\n"
)

var (
	Version   string
	BuildDate string
)

func init() {
	if Version == "" {
		Version = "(unknown/devel)"
	}
}

type CLI struct {
	Version int `short:"V" optional:"" help:"Show version info (repeat for more)." type:"counter"`
}

func Parse() *CLI {
	progName := filepath.Base(os.Args[0])

	var cli CLI
	_ = kong.Parse(&cli,
		kong.Name(progName),
		kong.Description("Ba dum, tss!"),
	)

	if cli.Version > 3 {
		fmt.Println("Error: too many -V flags (max 3)")
		os.Exit(2)
	}
	if cli.Version > 0 {
		fmt.Printf("%s, version %s\n", progName, Version)
		if cli.Version > 1 {
			var useFmt = FMT
			if bi, ok := debug.ReadBuildInfo(); ok {
				for _, setting := range bi.Settings {
					switch setting.Key {
					case "vcs.revision":
						fmt.Printf(useFmt, "Commit Id", setting.Value[0:8])
					case "vcs.time":
						fmt.Printf(useFmt, "Commit Time", setting.Value)
					case "vcs.modified":
						fmt.Printf(useFmt, "Uncommitted Changes", setting.Value)
					}
				}
				if cli.Version > 2 {
					fmt.Printf(useFmt, "Go Version", bi.GoVersion)
					fmt.Printf(useFmt, "Module Path", bi.Path)
					fmt.Printf(useFmt, "Main Module Version", bi.Main.Version)
				}
			}
		}
		os.Exit(1)
	}

	return &cli
}
