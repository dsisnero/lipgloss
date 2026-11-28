package main

// Go side of tools/tui_parity for examples/color/bubbletea: drives the example's
// model through a scripted message sequence and writes a report the Crystal probe
// reproduces.
//
// The harness copies this file into the temp copy of the pinned examples module
// as color/bubbletea/zz_tui_probe_test.go and runs it with TUI_OUT set, so the
// submodule stays clean (same trick as tools/parity_fuzz).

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

// escapeView renders a view as a single line: escapes are shown as \e, newlines
// as \n and tabs as \t. The line is quoted, so it never ends in a space even
// when the frame does — the repo hook rejects trailing whitespace in fixtures.
// The Crystal side (tools/tui_parity/report.cr) implements the same.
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
	return fmt.Sprintf("styles=%t yes=%t chosen=%t aborted=%t",
		m.styles != nil, m.yes, m.chosen, m.aborted)
}

// Update returns the interface type; the example's model is the only
// implementation it ever produces.
func update(m model, msg tea.Msg) (model, tea.Cmd) {
	next, cmd := m.Update(msg)
	return next.(model), cmd
}

func keyPressCode(code rune) tea.KeyPressMsg {
	return tea.KeyPressMsg{Code: code}
}

func keyPressText(text string) tea.KeyPressMsg {
	return tea.KeyPressMsg{Code: []rune(text)[0], Text: text}
}

func TestTUIProbe(t *testing.T) {
	var b strings.Builder

	m := model{}
	frame(&b, "initial", state(m), m, nil)

	var cmd tea.Cmd
	m, cmd = update(m, tea.WindowSizeMsg{Width: 80, Height: 24})
	frame(&b, "window 80x24", state(m), m, cmd)

	m, cmd = update(m, tea.BackgroundColorMsg{Color: color.RGBA{A: 255}})
	frame(&b, "bg dark", state(m), m, cmd)

	m, cmd = update(m, keyPressCode(tea.KeyLeft))
	frame(&b, "key left", state(m), m, cmd)

	m, cmd = update(m, keyPressCode(tea.KeyLeft))
	frame(&b, "key left again", state(m), m, cmd)

	m, cmd = update(m, keyPressCode(tea.KeyRight))
	frame(&b, "key right", state(m), m, cmd)

	m, cmd = update(m, keyPressText("y"))
	frame(&b, "key y", state(m), m, cmd)

	light := model{}
	light, cmd = update(light, tea.BackgroundColorMsg{Color: color.RGBA{R: 255, G: 255, B: 255, A: 255}})
	frame(&b, "bg light", state(light), light, cmd)

	light, cmd = update(light, keyPressCode(tea.KeyLeft))
	frame(&b, "light key left", state(light), light, cmd)

	light, cmd = update(light, keyPressText("n"))
	frame(&b, "light key n", state(light), light, cmd)

	quit := model{}
	quit, cmd = update(quit, tea.BackgroundColorMsg{Color: color.RGBA{A: 255}})
	quit, cmd = update(quit, keyPressCode(tea.KeyEscape))
	frame(&b, "key esc", state(quit), quit, cmd)

	if err := os.WriteFile(os.Getenv("TUI_OUT"), []byte(b.String()), 0o644); err != nil {
		t.Fatal(err)
	}
}
