package lipgloss_test

// Go side of the list/tree fuzz sweep.
// tools/parity_fuzz/list_run.sh copies this into vendor/lipgloss and removes it.

import (
	"bufio"
	"encoding/json"
	"os"
	"strconv"
	"strings"
	"testing"

	"charm.land/lipgloss/v2"
	"charm.land/lipgloss/v2/list"
	"charm.land/lipgloss/v2/tree"
)

type listCase struct {
	ID    string            `json:"id"`
	Items []json.RawMessage `json:"items"`
	Ops   []string          `json:"ops"`
}

// buildList turns the JSON items into a (possibly nested) list.
func buildList(items []json.RawMessage) *list.List {
	l := list.New()
	for _, raw := range items {
		var nested []json.RawMessage
		if err := json.Unmarshal(raw, &nested); err == nil {
			l.Item(buildList(nested))
			continue
		}
		var value string
		if err := json.Unmarshal(raw, &value); err != nil {
			panic(err)
		}
		l.Item(value)
	}
	return l
}

// buildTree turns the JSON items into a tree: a nested array becomes a child
// node whose value is its first element.
func buildTree(items []json.RawMessage) *tree.Tree {
	t := tree.New()
	for _, raw := range items {
		var nested []json.RawMessage
		if err := json.Unmarshal(raw, &nested); err == nil {
			t.Child(buildTree(nested))
			continue
		}
		var value string
		if err := json.Unmarshal(raw, &value); err != nil {
			panic(err)
		}
		t.Child(value)
	}
	return t
}

func styleExpr(expr string) lipgloss.Style {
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
		default:
			panic("unknown style op " + op)
		}
	}
	return s
}

func listEnumerator(name string) list.Enumerator {
	switch name {
	case "dash":
		return list.Dash
	case "bullet":
		return list.Bullet
	case "asterisk":
		return list.Asterisk
	case "arabic":
		return list.Arabic
	case "roman":
		return list.Roman
	case "alphabet":
		return list.Alphabet
	}
	panic("unknown list enumerator " + name)
}

func treeEnumerator(name string) tree.Enumerator {
	switch name {
	case "default":
		return tree.DefaultEnumerator
	case "rounded":
		return tree.RoundedEnumerator
	}
	panic("unknown tree enumerator " + name)
}

func TestParityFuzzListProbe(t *testing.T) {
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
		var c listCase
		if err := json.Unmarshal([]byte(line), &c); err != nil {
			t.Fatal(err)
		}

		isTree := strings.HasPrefix(c.ID, "tree")
		var out string
		if isTree {
			tr := buildTree(c.Items)
			for _, op := range c.Ops {
				key, value, _ := strings.Cut(op, ":")
				switch key {
				case "enum":
					tr = tr.Enumerator(treeEnumerator(value))
				case "indent":
					n := atoi(value)
					tr = tr.Indenter(func(tree.Children, int) string { return strings.Repeat(" ", n) })
				case "is":
					tr = tr.ItemStyle(styleExpr(value))
				case "es":
					tr = tr.EnumeratorStyle(styleExpr(value))
				case "ind":
					tr = tr.IndenterStyle(styleExpr(value))
				case "rs":
					tr = tr.RootStyle(styleExpr(value))
				case "w":
					tr = tr.Width(atoi(value))
				case "hide":
					tr = tr.Hide(value == "1")
				case "o":
					parts := strings.Split(value, ",")
					tr = tr.Offset(atoi(parts[0]), atoi(parts[1]))
				default:
					panic("unknown tree op " + op)
				}
			}
			out = tr.String()
		} else {
			l := buildList(c.Items)
			for _, op := range c.Ops {
				key, value, _ := strings.Cut(op, ":")
				switch key {
				case "enum":
					l = l.Enumerator(listEnumerator(value))
				case "indent":
					n := atoi(value)
					l = l.Indenter(func(list.Items, int) string { return strings.Repeat(" ", n) })
				case "is":
					l = l.ItemStyle(styleExpr(value))
				case "es":
					l = l.EnumeratorStyle(styleExpr(value))
				case "ind":
					l = l.IndenterStyle(styleExpr(value))
				case "hide":
					l = l.Hide(value == "1")
				case "o":
					parts := strings.Split(value, ",")
					l = l.Offset(atoi(parts[0]), atoi(parts[1]))
				default:
					panic("unknown list op " + op)
				}
			}
			out = l.String()
		}

		results[c.ID] = out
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
	t.Logf("go list/tree: %d cases -> %s", len(results), out)
}

func atoi(s string) int {
	n, err := strconv.Atoi(s)
	if err != nil {
		panic("bad integer " + s)
	}
	return n
}
