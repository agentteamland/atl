package gc

import (
	"bufio"
	"os"
	"path/filepath"
	"strings"
)

// KeepFileName is the per-layer keep list: ~/.atl/gc-keep for the global layer,
// <project>/.atl/gc-keep for a project.
//
// # Why a list, and not "retain whatever no manifest ever listed"
//
// gc already retains two classes by default — a gain beside an installed unit, and
// a file the project's git has committed. Neither covers a hand-made unit at the
// GLOBAL layer: ~/.claude is not a repository, and a unit no manifest ever listed is
// wholly unowned by construction. Measured on 2026-12-06: a live hand-written skill
// (skills/site-health) and a load-bearing standing rule (rules/phone-lock.md) sat in
// the dry-run list beside 65 genuinely stale entries, and --apply has no path
// filter, so reclaiming the stale ones meant soft-deleting both.
//
// The tempting alternative — retain any unit no manifest has EVER listed — is not
// decidable: removing a team deletes its manifest, so "never listed" and "listed by
// a team since removed" are byte-identical on disk. And the second is exactly what
// gc exists to reclaim (earlier trash batches on the same machine are a removed
// team's agents and packs). A heuristic that guessed would retain the leftovers gc
// is for, or sweep the hand-made units it is meant to protect.
//
// A list is the one signal gc can read without guessing: the person said "keep
// this". It is a declaration like .gitignore, read on every scan, so the automatic
// path honours it and nobody has to remember a flag.
//
// # Format
//
// One path per line, relative to the layer's .claude dir, slash-separated, naming a
// file or a unit/subtree ("skills/site-health", "rules/phone-lock.md"). A path
// keeps itself and everything beneath it. Blank lines and lines starting with '#'
// are ignored; a trailing slash is allowed.
const KeepFileName = "gc-keep"

// Keep is one layer's keep list.
type Keep struct {
	paths []string
}

// KeepPath returns the keep file under layerDir (a layer's .atl root).
func KeepPath(layerDir string) string { return filepath.Join(layerDir, KeepFileName) }

// LoadKeep reads layerDir's keep list. A missing file is an empty list — most
// layers keep nothing. Any other read error is returned, never treated as empty:
// an unreadable list must stop gc, not hand what it protects to --apply.
func LoadKeep(layerDir string) (*Keep, error) {
	f, err := os.Open(KeepPath(layerDir))
	if err != nil {
		if os.IsNotExist(err) {
			return &Keep{}, nil
		}
		return nil, err
	}
	defer f.Close()
	k := &Keep{}
	sc := bufio.NewScanner(f)
	for sc.Scan() {
		line := strings.TrimSpace(sc.Text())
		if line == "" || strings.HasPrefix(line, "#") {
			continue
		}
		line = strings.Trim(filepath.ToSlash(line), "/")
		if line != "" {
			k.paths = append(k.paths, line)
		}
	}
	if err := sc.Err(); err != nil {
		return nil, err
	}
	return k, nil
}

// Has reports whether rel (slash-separated, relative to .claude) is kept: equal to
// a listed path or nested under one. "skills/site" does not keep "skills/site-health".
func (k *Keep) Has(rel string) bool {
	for _, p := range k.paths {
		if rel == p || strings.HasPrefix(rel, p+"/") {
			return true
		}
	}
	return false
}
