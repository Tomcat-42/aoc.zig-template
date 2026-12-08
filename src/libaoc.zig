//! Helpers shared between solutions, e.g. `pub const Grid = @import("libaoc/Grid.zig");`.

test {
    @import("std").testing.refAllDecls(@This());
}
