package main

// Go side of tools/tui_parity for
// examples/blending/border-blend-rotation/bubbletea. The harness copies it into
// the temp examples module as
// blending/border-blend-rotation/bubbletea/zz_tui_probe_test.go and runs it with
// TUI_OUT set.

import (
	"fmt"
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
	return fmt.Sprintf("rotation=%d", m.borderRotation)
}

func update(m model, msg tea.Msg) (model, tea.Cmd) {
	next, cmd := m.Update(msg)
	return next.(model), cmd
}

func TestTUIProbe(t *testing.T) {
	var b strings.Builder

	m := model{}
	frame(&b, "initial", state(m), m, nil)

	var cmd tea.Cmd
	m, cmd = update(m, borderRotationTickMsg{Value: 5})
	frame(&b, "tick 5", state(m), m, cmd)

	m, cmd = update(m, borderRotationTickMsg{Value: 10})
	frame(&b, "tick 10", state(m), m, cmd)

	m, cmd = update(m, borderRotationTickMsg{Value: 355})
	frame(&b, "tick 355", state(m), m, cmd)

	m, cmd = update(m, borderRotationTickMsg{Value: 360})
	frame(&b, "tick 360", state(m), m, cmd)

	m, cmd = update(m, borderRotationTickMsg{Value: 725})
	frame(&b, "tick 725", state(m), m, cmd)

	m, cmd = update(m, tea.KeyPressMsg{Code: tea.KeyEscape})
	frame(&b, "key esc", state(m), m, cmd)

	if err := os.WriteFile(os.Getenv("TUI_OUT"), []byte(b.String()), 0o644); err != nil {
		t.Fatal(err)
	}
}
