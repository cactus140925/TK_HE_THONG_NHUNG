"""Host-side verification: Python 3, GCC and GHDL (VHDL 2008)."""
import os
from pathlib import Path
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
ghdl = os.environ.get("GHDL", "ghdl")
with tempfile.TemporaryDirectory() as temp:
    wd = Path(temp)

    def run(*args):
        subprocess.run(args, cwd=wd, check=True)

    run(ghdl, "-a", "--std=08", root / "rtl/stopwatch_ip.vhd", root / "sim/tb_stopwatch.vhd")
    run(ghdl, "-r", "--std=08", "tb_stopwatch", "--assert-level=error")
    (wd / "xparameters.h").write_text("")
    (wd / "xil_io.h").write_text("""
#include <stdint.h>
uint32_t Xil_In32(uint32_t addr);
void Xil_Out32(uint32_t addr, uint32_t val);
""")
    (wd / "host.c").write_text(r"""
#include <assert.h>
#include <stdio.h>
#include <string.h>
#define main embedded_main
#include "main.c"
#undef main
static char buffer[128];
static unsigned count;
uint32_t Xil_In32(uint32_t addr) {
    assert(addr == SERIAL_BASE + UART_STATUS);
    return 0;
}
void Xil_Out32(uint32_t addr, uint32_t val) {
    assert(addr == SERIAL_BASE + TX_FIFO && count < sizeof(buffer) - 1);
    buffer[count++] = (char)val;
    buffer[count] = 0;
}
int main(void) {
    char expected[32];
    for (unsigned n = 0; n < 600000; ++n) {
        count = 0;
        show_time(n);
        snprintf(expected, sizeof expected, "%02u:%02u.%02u", n/6000, n/100%60, n%100);
        assert(strcmp(buffer, expected) == 0);
    }
    for (unsigned i = 0; i < 4; ++i) {
        assert(command_for("SPLR"[i]) == (1u << i));
        assert(command_for("splr"[i]) == (1u << i));
        assert(command_for("0123"[i]) == (1u << i));
    }
    assert(command_for('\n') == 0);
    count = 0;
    display(8536,4521,RUNNING | LAP_VALID);
    assert(strstr(buffer, "TIME 01:25.36   LAP 00:45.21   RUNNING"));
    puts("PASS C: 600000 timestamps, commands, UART display (mock MMIO)");
}
""")
    run("gcc", "-std=c11", "-Wall", "-Wextra", "-Werror", "-O2", "-I", wd,
        "-I", root / "vitis", "host.c", "-o", "host_test")
    run(wd / ("host_test.exe" if os.name == "nt" else "host_test"))
