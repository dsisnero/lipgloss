package main

// Go side of tools/tui_parity for examples/compat/bubbletea. The harness copies
// it into the temp examples module as compat/bubbletea/zz_tui_probe_test.go and
// runs it with TUI_OUT set.

import (
	"fmt"
	"os"
	"strings"
	"testing"

	tea "charm.land/bubbletea/v2"
	"charm.land/lipgloss/v2/compat"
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
	return fmt.Sprintf("yes=%t chosen=%t aborted=%t", m.yes, m.chosen, m.aborted)
}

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

	compat.HasDarkBackground = true
	m := model{yes: true, styles: newStyles()}
	frame(&b, "dark", state(m), m, nil)

	compat.HasDarkBackground = false
	frame(&b, "light", state(m), m, nil)

	var cmd tea.Cmd
	m, cmd = update(m, keyPressCode(tea.KeyLeft))
	frame(&b, "light key left", state(m), m, cmd)

	m, cmd = update(m, keyPressText("y"))
	frame(&b, "light key y", state(m), m, cmd)

	light := model{yes: true, styles: newStyles()}
	frame(&b, "light fresh", state(light), light, nil)

	light, cmd = update(light, keyPressText("n"))
	frame(&b, "light key n", state(light), light, cmd)

	compat.HasDarkBackground = true
	dark := model{yes: true, styles: newStyles()}
	dark, cmd = update(dark, keyPressCode(tea.KeyEscape))
	frame(&b, "dark key esc", state(dark), dark, cmd)

	if err := os.WriteFile(os.Getenv("TUI_OUT"), []byte(b.String()), 0o644); err != nil {
		t.Fatal(err)
	}
}
