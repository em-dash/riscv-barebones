const std = @import("std");
const uart = @import("uart.zig");

// Here we set up a printf-like writer from the standard library by providing
// a way to output via the UART.
pub fn drainUart(w: *std.Io.Writer, data: []const []const u8, splat: usize) !usize {
    _ = try uartPutStr(w.buffer[0..w.end]);
    w.end = 0;
    var bytes_written: usize = 0;
    for (data[0 .. data.len - 1]) |slice| {
        bytes_written += try uartPutStr(slice);
    }
    for (0..splat) |_| {
        bytes_written += try uartPutStr(data[data.len - 1]);
    }
    return bytes_written;
}

var uart_writer_buffer: [1024]u8 = undefined;
var uart_writer = std.Io.Writer{
    .buffer = &uart_writer_buffer,
    .end = 0,
    .vtable = &.{ .drain = drainUart },
};

fn uartPutStr(str: []const u8) !usize {
    for (str) |ch| {
        uart.putChar(ch);
    }
    return str.len;
}

pub fn println(comptime fmt: []const u8, args: anytype) void {
    uart_writer.print(fmt ++ "\n", args) catch {};
    uart_writer.flush() catch {};
}

// This the trap/exception entrypoint, this will be invoked any time
// we get an exception (e.g if something in the kernel goes wrong) or
// an interrupt gets delivered.
export fn trap() align(4) callconv(.c) noreturn {
    while (true) {}
}

// This is the kernel's entrypoint which will be invoked by the booting
// CPU (aka hart) after the boot code has executed.
export fn kmain() callconv(.c) void {
    // All we're doing is setting up access to the serial device (UART)
    // and printing a simple message to make sure the kernel has started!
    uart.init();
    // Who knows, maybe in the future we'll have rv128...
    println("Zig is running on barebones RISC-V (rv{})!", .{@bitSizeOf(usize)});
}
