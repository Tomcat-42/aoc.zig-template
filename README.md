# aoc.zig-template

An opinionated [Advent of Code](https://adventofcode.com/) template for Zig. The
**zig build system** scaffolds each puzzle's solution, fetches its input and runs
both parts concurrently.

Requires zig `0.18.0-dev.1452+1261d08ff` or newer.

## Usage

Create your repo from this template:

```sh
gh repo create aoc.zig --template Tomcat-42/aoc.zig-template --public --clone
```

Log in to your [Advent of Code](https://adventofcode.com/) account to get your session
token: open the browser devtools, select the network tab, reload the page, select any
request and look for the `Cookie: session=<TOKEN>` header:

![image](https://github.com/user-attachments/assets/8ee0e200-1e00-451d-8309-3a18d94ed3af)

Then make it available as an env var:

```sh
export AOC_SESSION_TOKEN="<TOKEN>"
```

Pick the puzzle with `-Dyear` and `-Dday`, which default to today's (puzzles unlock at
midnight EST):

```sh
zig build run -Dyear=2024 -Dday=1
```

Other steps:

- `test`: run the solution and libaoc tests
- `setup`: scaffold the solution and fetch its input
- `check`: check that everything compiles
- `lint`: run `zigimports` and `zlint` (from your `PATH`) and `zig fmt --check`
- `clean`: remove build artifacts

See `zig build --help` for all steps and options.

## Details

The first build of a puzzle creates its solution, `src/<year>/day<day>.zig`, from
[`tools/template.zig`](tools/template.zig) and downloads its input to
`input/<year>/day<day>.txt`. Existing files are left untouched.

You "solve" the puzzle by returning the answers from `part1` and `part2`:

```zig
pub fn part1(io: Io, allocator: Allocator, input: []const u8) !?i64
```

Return `null` while unsolved. Answers can be of any type, e.g. `[]const u8` for strings.
Both parts run concurrently, and their answers are printed in order.

Add tests for the examples at the end of the solution file, and put helpers shared
between solutions in [`src/libaoc.zig`](src/libaoc.zig), imported as `@import("libaoc")`.
