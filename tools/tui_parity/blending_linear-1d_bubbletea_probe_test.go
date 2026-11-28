package main

// Go side of tools/tui_parity for examples/blending/linear-1d/bubbletea. The
// harness copies it into the temp examples module as
// blending/linear-1d/bubbletea/zz_tui_probe_test.go and runs it with TUI_OUT set.

import (
	"fmt"
	"image/color"
	"os"
	"strings"
	"testing"

	tea "charm.land/bubbletea/v2"
)

func cmdState(cmd tea.Cmd) string {
	if cmd == nil {
		return "nil"
	}
	return "set"
}

func cursorState(c *tea.Cursor) string {
	if c == nil {
		return "nil"
	}
	return fmt.Sprintf("%d,%d", c.X, c.Y)
}

func escapeView(s string) string {
	var b strings.Builder
	for _, r := range s {
		switch r {
		case '\\':
			b.WriteString(`\\`)
		case '\x1b':
			b.WriteString(`\e`)
		case '\n':
			b.WriteString(`\n`)
		case '\t':
			b.WriteString(`\t`)
		default:
			b.WriteRune(r)
		}
	}
	return b.String()
}

func frame(b *strings.Builder, step, state string, m model, cmd tea.Cmd) {
	v := m.View()
	fmt.Fprintf(b, "== %s\n", step)
	fmt.Fprintf(b, "%s cmd=%s\n", state, cmdState(cmd))
	fmt.Fprintf(b, "alt_screen=%t\n", v.AltScreen)
	fmt.Fprintf(b, "cursor=%s\n", cursorState(v.Cursor))
	fmt.Fprintf(b, "mouse_mode=%d\n", int(v.MouseMode))
	fmt.Fprintf(b, "content=\"%s\"\n", escapeView(v.Content))
}

func state(m model) string {
	return fmt.Sprintf("width=%d height=%d", m.width, m.height)
}

func update(m model, msg tea.Msg) (model, tea.Cmd) {
	next, cmd := m.Update(msg)
	return next.(model), cmd
}

func keyPressCode(code rune) tea.KeyPressMsg {
	return tea.KeyPressMsg{Code: code}
}

func TestTUIProbe(t *testing.T) {
	var b strings.Builder

	m := model{styles: newStyles(true)}
	frame(&b, "initial", state(m), m, nil)

	var cmd tea.Cmd
	m, cmd = update(m, tea.WindowSizeMsg{Width: 80, Height: 24})
	frame(&b, "window 80x24", state(m), m, cmd)

	m, cmd = update(m, tea.BackgroundColorMsg{Color: color.RGBA{A: 255}})
	frame(&b, "bg dark", state(m), m, cmd)

	m, cmd = update(m, tea.BackgroundColorMsg{Color: color.RGBA{R: 255, G: 255, B: 255, A: 255}})
	frame(&b, "bg light", state(m), m, cmd)

	m, cmd = update(m, keyPressCode(tea.KeyEscape))
	frame(&b, "key esc", state(m), m, cmd)

	if err := os.WriteFile(os.Getenv("TUI_OUT"), []byte(b.String()), 0o644); err != nil {
		t.Fatal(err)
	}
}
