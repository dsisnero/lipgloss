package main

// Go side of tools/tui_parity for examples/blending/linear-2d/bubbletea. The
// harness copies it into the temp examples module as
// blending/linear-2d/bubbletea/zz_tui_probe_test.go and runs it with TUI_OUT set.

import (
	"fmt"
	"os"
	"strings"
	"testing"

	tea "charm.land/bubbletea/v2"
	"charm.land/lipgloss/v2"
	"github.com/charmbracelet/x/exp/charmtone"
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
	return fmt.Sprintf("window=%dx%d box=%dx%d angle=%.1f gradient=%d colors=%d",
		m.windowWidth, m.windowHeight, m.boxWidth, m.boxHeight, m.angle,
		m.selectedGradient, len(m.gradients))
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

	m := model{
		boxWidth:         20,
		boxHeight:        10,
		angle:            45,
		selectedGradient: 0,

		infoStyle: lipgloss.NewStyle().
			Foreground(lipgloss.Color("#888888")).
			MarginTop(1),
		controlsStyle: lipgloss.NewStyle().
			Foreground(lipgloss.Color("#666666")).
			MarginTop(1),
		gradientBoxStyle: lipgloss.NewStyle().
			Border(lipgloss.RoundedBorder()).
			BorderForegroundBlend(
				charmtone.Cherry,
				charmtone.Charple,
				charmtone.Guac,
				charmtone.Charple,
				charmtone.Sriracha,
			),
	}
	frame(&b, "initial", state(m), m, nil)

	var cmd tea.Cmd
	m, cmd = update(m, tea.WindowSizeMsg{Width: 80, Height: 24})
	frame(&b, "window 80x24", state(m), m, cmd)

	m, cmd = update(m, keyPressText("a"))
	frame(&b, "key a", state(m), m, cmd)

	m, cmd = update(m, keyPressText("d"))
	frame(&b, "key d", state(m), m, cmd)

	m, cmd = update(m, keyPressCode(tea.KeyRight))
	frame(&b, "key right", state(m), m, cmd)

	m, cmd = update(m, keyPressCode(tea.KeyLeft))
	frame(&b, "key left", state(m), m, cmd)

	m, cmd = update(m, keyPressCode(tea.KeyDown))
	frame(&b, "key down", state(m), m, cmd)

	m, cmd = update(m, keyPressCode(tea.KeyUp))
	frame(&b, "key up", state(m), m, cmd)

	m, cmd = update(m, keyPressText("3"))
	frame(&b, "key 3", state(m), m, cmd)

	m, cmd = update(m, tea.MouseClickMsg{X: 30, Y: 8, Button: tea.MouseLeft})
	frame(&b, "mouse click 30,8", state(m), m, cmd)

	m, cmd = update(m, keyPressText("q"))
	frame(&b, "key q", state(m), m, cmd)

	if err := os.WriteFile(os.Getenv("TUI_OUT"), []byte(b.String()), 0o644); err != nil {
		t.Fatal(err)
	}
}
