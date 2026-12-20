# S0 · Rigging: CI first ⛵

Before sailing, we rig the boat: a tiny Zig program, a test, and checks that run on every push.

## 1. `build.zig`: the shipwright's plan
It doesn't build anything itself; it lists the jobs.

| Command | What it does |
|---|---|
| `zig build` | build the `agsci` program |
| `zig build run -- help` | build it, then run it |
| `zig build test` | run every `test` block |

## 2. `test` blocks: checks that live next to the code
From [`src/root.zig`](https://github.com/stonynots/agsci/blob/main/src/root.zig):

```zig
test "usage names the program and its version" {
    var buf: [256]u8 = undefined;
    var w: Io.Writer = .fixed(&buf); // a small box to write into
    try printUsage(&w); // run our function
    try std.testing.expect(std.mem.startsWith(u8, w.buffered(), "agsci " ++ version));
}
```

Run the function, catch what it prints, check it. If the check is false, the test fails.

## 3. CI: the harbour inspector on GitHub
On every push, GitHub starts a fresh Linux machine, installs Zig 0.17.1 and runs three checks ([`ci.yml`](https://github.com/stonynots/agsci/blob/main/.github/workflows/ci.yml)):
1. format: `zig fmt --check`
2. tests: `zig build test`
3. size: no file over 1 MB

Green ✓ = all passed. Red ✗ = something to fix before merging.

## 4. Reading YAML
- Indentation shows what belongs to what.
- `key: value` sets a value.
- `- ` starts a list item.

So `steps:` holds a list; each step either uses a ready-made action (`uses:`) or runs a command (`run:`).

## 5. `CLAUDE.md` and `REVIEW.md`: rules pinned in the cabin
- [`CLAUDE.md`](https://github.com/stonynots/agsci/blob/main/CLAUDE.md): project rules any Claude session reads first.
- [`REVIEW.md`](https://github.com/stonynots/agsci/blob/main/REVIEW.md): what `/code-review` treats as important (blocks the merge) and what is only a nit.
- Reviews follow `REVIEW.md` only once it is on `main`.

## 6. Hooks and `zig fmt`: the automatic tidy-up
- A hook is a trigger: "after Claude edits a file, run `zig fmt`" ([`.claude/settings.json`](https://github.com/stonynots/agsci/blob/main/.claude/settings.json)).
- `zig fmt` fixes spacing and layout, so all Zig code looks the same.
- CI's format check catches anything the hook misses.

## Self-quiz

1. Which command runs all the tests?
2. You push a 2 MB photo. What happens on GitHub?
3. Who triggers the hook: you, Claude, or GitHub?

<details>
<summary>Answers</summary>

1. `zig build test`
2. The push works and the picture can be viewed in the branch, but CI's size check fails (red ✗). Shrink it, compress it, or redraw it as SVG before merging.
3. Claude: the hook runs on the Mac after Claude edits a file. GitHub only checks the format; it doesn't fix it.

</details>
