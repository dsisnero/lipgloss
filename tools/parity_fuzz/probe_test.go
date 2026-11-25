package lipgloss_test

// Go side of the differential fuzz sweep. tools/parity_fuzz/run.sh copies this
// file into vendor/lipgloss (so the pinned module's dependencies resolve), runs
// it with FUZZ_CASES/FUZZ_OUT set, then deletes it again so the submodule stays
// clean. Each case is rendered with the Go implementation and written as
// id -> output JSON for tools/parity_fuzz/diff.py to compare.

import (
	"bufio"
	"encoding/json"
	"image/color"
	"os"
	"strconv"
	"strings"
	"testing"

	"charm.land/lipgloss/v2"
	"charm.land/lipgloss/v2/compat"
)

type fuzzCase struct {
	ID    string   `json:"id"`
	Kind  string   `json:"kind"`
	Text  string   `json:"text"`
	Ops   []string `json:"ops"`
	Width int      `json:"width"`
}

func fuzzPosition(name string) lipgloss.Position {
	switch name {
	case "left":
		return lipgloss.Left
	case "center":
		return lipgloss.Center
	case "right":
		return lipgloss.Right
	case "top":
		return lipgloss.Top
	case "middle":
		return lipgloss.Center
	case "bottom":
		return lipgloss.Bottom
	}
	panic("unknown position " + name)
}

func fuzzUnderline(name string) lipgloss.Underline {
	switch name {
	case "none":
		return lipgloss.UnderlineNone
	case "single":
		return lipgloss.UnderlineSingle
	case "double":
		return lipgloss.UnderlineDouble
	case "curly":
		return lipgloss.UnderlineCurly
	case "dotted":
		return lipgloss.UnderlineDotted
	case "dashed":
		return lipgloss.UnderlineDashed
	}
	panic("unknown underline style " + name)
}

func fuzzBorder(name string) lipgloss.Border {
	switch name {
	case "normal":
		return lipgloss.NormalBorder()
	case "rounded":
		return lipgloss.RoundedBorder()
	case "double":
		return lipgloss.DoubleBorder()
	case "thick":
		return lipgloss.ThickBorder()
	case "hidden":
		return lipgloss.HiddenBorder()
	}
	panic("unknown border " + name)
}

func fuzzStyle(ops []string) lipgloss.Style {
	s := lipgloss.NewStyle()
	for _, op := range ops {
		key, value, _ := strings.Cut(op, ":")
		switch key {
		case "bold":
			s = s.Bold(true)
		case "italic":
			s = s.Italic(true)
		case "faint":
			s = s.Faint(true)
		case "blink":
			s = s.Blink(true)
		case "reverse":
			s = s.Reverse(true)
		case "strike":
			s = s.Strikethrough(true)
		case "underline":
			s = s.Underline(true)
		case "underline_spaces":
			s = s.UnderlineSpaces(true)
		case "strike_spaces":
			s = s.StrikethroughSpaces(true)
		case "inline":
			s = s.Inline(true)
		case "nocolorws":
			s = s.ColorWhitespace(false)
		case "upper":
			s = s.Transform(strings.ToUpper)
		case "lower":
			s = s.Transform(strings.ToLower)
		case "fg":
			s = s.Foreground(lipgloss.Color(value))
		case "bg":
			s = s.Background(lipgloss.Color(value))
		case "ul":
			s = s.UnderlineColor(lipgloss.Color(value))
		case "bfg":
			s = s.BorderForeground(lipgloss.Color(value))
		case "afg":
			parts := strings.Split(value, ",")
			s = s.Foreground(compat.AdaptiveColor{Light: lipgloss.Color(parts[0]), Dark: lipgloss.Color(parts[1])})
		case "cfg":
			parts := strings.Split(value, ",")
			s = s.Foreground(compat.CompleteColor{
				TrueColor: lipgloss.Color(parts[0]),
				ANSI256:   lipgloss.Color(parts[1]),
				ANSI:      lipgloss.Color(parts[2]),
			})
		case "mbg":
			s = s.MarginBackground(lipgloss.Color(value))
		case "bbg":
			s = s.BorderBackground(lipgloss.Color(value))
		case "blend":
			parts := strings.Split(value, ",")
			blend := make([]color.Color, 0, len(parts))
			for _, p := range parts {
				blend = append(blend, lipgloss.Color(p))
			}
			s = s.BorderForegroundBlend(blend...)
		case "blendoff":
			s = s.BorderForegroundBlendOffset(atoi(value))
		case "ustyle":
			s = s.UnderlineStyle(fuzzUnderline(value))
		case "pad":
			parts := strings.Split(value, ",")
			if len(parts) == 1 {
				s = s.Padding(atoi(parts[0]))
			} else {
				s = s.Padding(atoi(parts[0]), atoi(parts[1]))
			}
		case "margin":
			parts := strings.Split(value, ",")
			if len(parts) == 1 {
				s = s.Margin(atoi(parts[0]))
			} else {
				s = s.Margin(atoi(parts[0]), atoi(parts[1]))
			}
		case "w":
			s = s.Width(atoi(value))
		case "h":
			s = s.Height(atoi(value))
		case "maxw":
			s = s.MaxWidth(atoi(value))
		case "maxh":
			s = s.MaxHeight(atoi(value))
		case "alignh":
			s = s.AlignHorizontal(fuzzPosition(value))
		case "alignv":
			s = s.AlignVertical(fuzzPosition(value))
		case "tab":
			s = s.TabWidth(atoi(value))
		case "pchar":
			s = s.PaddingChar([]rune(value)[0])
		case "mchar":
			s = s.MarginChar([]rune(value)[0])
		case "link":
			s = s.Hyperlink(value)
		case "border":
			s = s.Border(fuzzBorder(value))
		case "bd":
			switch value {
			case "top":
				s = s.BorderTop(true)
			case "right":
				s = s.BorderRight(true)
			case "bottom":
				s = s.BorderBottom(true)
			default:
				s = s.BorderLeft(true)
			}
		default:
			panic("unknown op " + op)
		}
	}
	return s
}

func atoi(s string) int {
	n, err := strconv.Atoi(s)
	if err != nil {
		panic("bad integer " + s)
	}
	return n
}

func TestParityFuzzProbe(t *testing.T) {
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
		var c fuzzCase
		if err := json.Unmarshal([]byte(line), &c); err != nil {
			t.Fatal(err)
		}
		switch c.Kind {
		case "render":
			results[c.ID] = fuzzStyle(c.Ops).Render(c.Text)
		case "wrap":
			results[c.ID] = lipgloss.Wrap(c.Text, c.Width, "")
		default:
			t.Fatalf("unknown kind %q", c.Kind)
		}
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
	t.Logf("go: %d cases -> %s", len(results), out)
}
