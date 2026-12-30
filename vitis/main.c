/* Standalone MicroBlaze. UART Lite at 115200 8N1. */
#include "xil_io.h"
#include "xparameters.h"
#include <stdint.h>

#if defined(XPAR_STOPWATCH_IP_0_BASEADDR)
#define WATCH_BASE XPAR_STOPWATCH_IP_0_BASEADDR
#elif defined(XPAR_STOPWATCH_IP_0_S_AXI_BASEADDR)
#define WATCH_BASE XPAR_STOPWATCH_IP_0_S_AXI_BASEADDR
#else
#define WATCH_BASE 0x44A00000U
#endif

#if defined(XPAR_AXI_UARTLITE_0_BASEADDR)
#define SERIAL_BASE XPAR_AXI_UARTLITE_0_BASEADDR
#elif defined(XPAR_UARTLITE_0_BASEADDR)
#define SERIAL_BASE XPAR_UARTLITE_0_BASEADDR
#else
#define SERIAL_BASE 0x40600000U
#endif

enum { CONTROL = 0, TIME_CS = 4, LAP_CS = 8, STATUS = 12, ID = 16 };
enum { START = 1, STOP = 2, LAP = 4, CLEAR = 8 };
enum { RUNNING = 1, LAP_VALID = 4, OVERFLOW = 8 };
enum { RX_FIFO = 0, TX_FIFO = 4, UART_STATUS = 8, RX_VALID = 1, TX_FULL = 8 };

static void send_char(char ch)
{
    while (Xil_In32(SERIAL_BASE + UART_STATUS) & TX_FULL) {}
    Xil_Out32(SERIAL_BASE + TX_FIFO, (uint32_t)ch);
}

static void send_text(const char *s)
{
    while (*s) send_char(*s++);
}

/* Bounded subtraction also works on a MicroBlaze without hardware divide. */
static void show_time(uint32_t cs)
{
    static const uint32_t places[] = {60000, 6000, 1000, 100, 10, 1};
    for (unsigned i = 0; i < 6; ++i) {
        char digit = '0';
        while (cs >= places[i]) {
            cs -= places[i];
            ++digit;
        }
        send_char(digit);
        if (i == 1) send_char(':');
        if (i == 3) send_char('.');
    }
}

static unsigned command_for(char key)
{
    switch (key) {
        case 's': case 'S': case '0': return START;
        case 'p': case 'P': case '1': return STOP;
        case 'l': case 'L': case '2': return LAP;
        case 'r': case 'R': case '3': return CLEAR;
        default: return 0;
    }
}

/* Vitis serial console: one complete record per line.
 * Set PRINT_INTERVAL_CS to 10 for 100 ms updates. */
#define PRINT_INTERVAL_CS 100U
#define DISPLAY_MASK (0xFFFF0000U | RUNNING | LAP_VALID | OVERFLOW)

static void display(uint32_t current, uint32_t split, uint32_t state)
{
    send_text("TIME ");
    show_time(current);
    send_text("   LAP ");
    if (state & LAP_VALID) show_time(split);
    else send_text("--:--.--");
    send_text((state & RUNNING) ? "   RUNNING" : "   STOPPED");
    if (state & OVERFLOW) send_text("   WRAP");
    send_text("\r\n");
}

int main(void)
{
    send_text("\r\nSTOPWATCH IP | Arty A7-35T | Duong Van Dat - DT070110\r\n");
    if (Xil_In32(WATCH_BASE + ID) != 0x53573031U) {
        send_text("IP ID mismatch. Check Address Editor and rebuild XSA.\r\n");
        return 1;
    }
    send_text("S/0 Start   P/1 Stop   L/2 Lap   R/3 Reset   ? Refresh\r\n");
    uint32_t prev_state = UINT32_MAX;
    uint32_t prev_time = 0;
    for (;;) {
        if (Xil_In32(SERIAL_BASE + UART_STATUS) & RX_VALID) {
            char key = (char)Xil_In32(SERIAL_BASE + RX_FIFO);
            unsigned cmd = command_for(key);
            if (cmd) Xil_Out32(WATCH_BASE + CONTROL, cmd);
            if (key == '?') prev_state = UINT32_MAX;
        }
        uint32_t state, current, split;
        do {
            state = Xil_In32(WATCH_BASE + STATUS);
            current = Xil_In32(WATCH_BASE + TIME_CS);
            split = Xil_In32(WATCH_BASE + LAP_CS);
        } while (state != Xil_In32(WATCH_BASE + STATUS));
        /* Ignore button levels (bits 7:4). Keep the lap sequence so
         * successive captures are visible even if LAP_VALID stays set. */
        state &= DISPLAY_MASK;
        if (state != prev_state || current < prev_time || current - prev_time >= PRINT_INTERVAL_CS) {
            display(current, split, state);
            prev_state = state;
            prev_time = current;
        }
    }
}
