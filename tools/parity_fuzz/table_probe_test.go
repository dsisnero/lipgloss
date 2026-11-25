package lipgloss_test

// Go side of the differential fuzz sweep, table variant.
// tools/parity_fuzz/run.sh copies this file into vendor/lipgloss-table and
// removes it afterwards, so the pinned submodule stays clean.

import (
	"bufio"
	"encoding/json"
	"os"
	"strconv"
	"strings"
	"testing"

	"charm.land/lipgloss/v2"
	"charm.land/lipgloss/v2/table"
)

type tableCase struct {
	ID      string     `json:"id"`
	Headers []string   `json:"headers"`
	Rows    [][]string `json:"rows"`
	Ops     []string   `json:"ops"`
}

// tableStyle builds a style from a compact "fg:196,bold,pad:1,alignh:center"
// expression, so both sides stay readable.
func tableStyle(expr string) lipgloss.Style {
	s := lipgloss.NewStyle()
	if expr == "" {
		return s
	}
	for _, op := range strings.Split(expr, ",") {
		key, value, _ := strings.Cut(op, ":")
		switch key {
		case "bold":
			s = s.Bold(true)
		case "italic":
			s = s.Italic(true)
		case "underline":
			s = s.Underline(true)
		case "fg":
			s = s.Foreground(lipgloss.Color(value))
		case "bg":
			s = s.Background(lipgloss.Color(value))
		case "pad":
			s = s.Padding(atoi(value))
		case "alignh":
			switch value {
			case "center":
				s = s.Align(lipgloss.Center)
			case "right":
				s = s.Align(lipgloss.Right)
			default:
				s = s.Align(lipgloss.Left)
			}
		case "alignv":
			switch value {
			case "middle":
				s = s.AlignVertical(lipgloss.Center)
			case "bottom":
				s = s.AlignVertical(lipgloss.Bottom)
			default:
				s = s.AlignVertical(lipgloss.Top)
			}
		default:
			panic("unknown style op " + op)
		}
	}
	return s
}

func tableStyleFunc(mode string) table.StyleFunc {
	switch mode {
	case "none":
		return func(_, _ int) lipgloss.Style { return lipgloss.NewStyle() }
	case "header_bold":
		return func(row, _ int) lipgloss.Style {
			if row == table.HeaderRow {
				return lipgloss.NewStyle().Bold(true)
			}
			return lipgloss.NewStyle()
		}
	case "alternate_bg":
		return func(row, _ int) lipgloss.Style {
			// Guard the header row explicitly: -1 % 2 is -1 in Go and 1 in
			// Crystal, so a bare modulo would not describe the same function.
			if row >= 0 && row%2 == 1 {
				return lipgloss.NewStyle().Background(lipgloss.Color("236"))
			}
			return lipgloss.NewStyle()
		}
	case "first_col_fg":
		return func(_, col int) lipgloss.Style {
			if col == 0 {
				return lipgloss.NewStyle().Foreground(lipgloss.Color("196"))
			}
			return lipgloss.NewStyle()
		}
	default:
		panic("unknown style func " + mode)
	}
}

func tableBorder(name string) lipgloss.Border {
	switch name {
	case "normal":
		return lipgloss.NormalBorder()
	case "rounded":
		return lipgloss.RoundedBorder()
	case "thick":
		return lipgloss.ThickBorder()
	case "double":
		return lipgloss.DoubleBorder()
	case "hidden":
		return lipgloss.HiddenBorder()
	case "ascii":
		return lipgloss.ASCIIBorder()
	case "markdown":
		return lipgloss.MarkdownBorder()
	}
	panic("unknown border " + name)
}

func TestParityFuzzTableProbe(t *testing.T) {
	in := os.Getenv("FUZZ_CASES")
	out := os.Getenv("FUZZ_OUT")
	if in == "" || out == "" {
		t.Skip("FUZZ_CASES/FUZZ_OUT not set")
	}

	f, err := os.Open(in)
	if err != nil {
		t.Fatal(err)
	}
	defer f.Close()

	results := map[string]string{}
	sc := bufio.NewScanner(f)
	sc.Buffer(make([]byte, 1<<20), 1<<20)
	for sc.Scan() {
		line := strings.TrimSpace(sc.Text())
		if line == "" {
			continue
		}
		var c tableCase
		if err := json.Unmarshal([]byte(line), &c); err != nil {
			t.Fatal(err)
		}

		tbl := table.New()
		if len(c.Headers) > 0 {
			tbl = tbl.Headers(c.Headers...)
		}
		for _, row := range c.Rows {
			tbl = tbl.Row(row...)
		}

		for _, op := range c.Ops {
			key, value, _ := strings.Cut(op, ":")
			switch key {
			case "border":
				tbl = tbl.Border(tableBorder(value))
			case "bt":
				tbl = tbl.BorderTop(value == "1")
			case "bb":
				tbl = tbl.BorderBottom(value == "1")
			case "bl":
				tbl = tbl.BorderLeft(value == "1")
			case "br":
				tbl = tbl.BorderRight(value == "1")
			case "bh":
				tbl = tbl.BorderHeader(value == "1")
			case "bc":
				tbl = tbl.BorderColumn(value == "1")
			case "brow":
				tbl = tbl.BorderRow(value == "1")
			case "bs":
				tbl = tbl.BorderStyle(tableStyle(value))
			case "base":
				tbl = tbl.BaseStyle(tableStyle(value))
			case "sf":
				tbl = tbl.StyleFunc(tableStyleFunc(value))
			case "w":
				tbl = tbl.Width(atoi(value))
			case "h":
				tbl = tbl.Height(atoi(value))
			case "y":
				tbl = tbl.YOffset(atoi(value))
			case "wrap":
				tbl = tbl.Wrap(value == "1")
			case "fitc":
				tbl = tbl.FitContent()
			default:
				panic("unknown op " + op)
			}
		}

		results[c.ID] = tbl.Render()
	}
	if err := sc.Err(); err != nil {
		t.Fatal(err)
	}

	blob, err := json.Marshal(results)
	if err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(out, blob, 0o644); err != nil {
		t.Fatal(err)
	}
	t.Logf("go table: %d cases -> %s", len(results), out)
}

func atoi(s string) int {
	n, err := strconv.Atoi(s)
	if err != nil {
		panic("bad integer " + s)
	}
	return n
}
