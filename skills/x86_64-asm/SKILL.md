---
name: x86_64-asm
description: Expert knowledge for writing x86_64 Linux assembly (NASM syntax) with pure syscalls. Covers CHasm suite (bare shell, show file viewer, glass terminal emulator), critical pitfalls (syscall clobbering rcx, 32-bit zero-extension, callee-saved registers), terminal I/O, mmap, X11 wire protocol, PTY management, syntax highlighting engines, and tab completion. Activate when working on .asm files, debugging segfaults in assembly, or building Linux tools without libc.
---

# x86_64 Linux Assembly Expert

## Overview

Expert knowledge for writing x86_64 Linux assembly programs using NASM syntax with pure syscalls (no libc). This covers the CHasm (CHange to ASM) project suite: bare (shell), show (file viewer), glass (terminal emulator).

## When to Use This Skill

Activate when:
- Working on x86_64 assembly (.asm) files with NASM syntax
- Building Linux tools with pure syscalls (no libc)
- Debugging segfaults, register corruption, or stack issues in assembly
- Working on bare, show, or any CHasm project
- User mentions assembly, NASM, syscall, x86_64, or CHasm

## Build Pattern

All CHasm projects follow the same build:
```bash
nasm -f elf64 file.asm -o file.o && ld file.o -o file
```

Or via Makefile with the same commands.

## Critical x86_64 Pitfalls (MUST CHECK ON EVERY CHANGE)

### 1. `syscall` clobbers rcx and r11
The `syscall` instruction saves RIP into rcx and RFLAGS into r11. Any value in rcx/r11 before a syscall is destroyed. This caused a SIGSEGV in bare when `load_history` zeroed rcx BEFORE a syscall, then used rcx after the syscall failed.

```nasm
; WRONG: rcx destroyed by syscall
xor ecx, ecx
syscall              ; rcx = saved RIP (garbage for our purposes)
mov [count], rcx     ; stores garbage!

; RIGHT: initialize AFTER the syscall
syscall
xor ecx, ecx
mov [count], rcx
```

### 2. 32-bit operations zero-extend to 64-bit
Writing to a 32-bit register (eax, ebx, etc.) zeros the upper 32 bits. This breaks sign checks when using `test rax, rax` after 32-bit arithmetic. This caused the tab sort to silently fail in bare.

```nasm
; WRONG: negative 32-bit result appears positive
sub eax, ebx
test rax, rax        ; SF=0 even if result was negative!
jle .less            ; never taken

; RIGHT: check the 32-bit register
sub eax, ebx
test eax, eax        ; checks 32-bit sign correctly
jle .less
```

### 3. Callee-saved registers must be preserved
Functions MUST push/pop rbx, rbp, r12-r15 if they use them. Forgetting causes crashes in callers. This caused `:backup` to crash in bare when `save_history` clobbered r12 without saving it.

```nasm
; WRONG: clobbers caller's r12
my_func:
    mov r12, rax         ; caller's r12 is lost!
    ret

; RIGHT: save and restore
my_func:
    push r12
    mov r12, rax
    ...
    pop r12
    ret
```

### 4. Don't mask function return values
When saving a register across a call, the pop must not overwrite the return value you need. This caused 3 bugs in bare where strlen's result was lost.

```nasm
; WRONG: strlen result overwritten by pop
push rax             ; save counter
call strlen          ; rax = string length
pop rax              ; restores counter, strlen result LOST!
add rdi, rax         ; adds counter, not length!

; RIGHT: use result before restoring
push rax
call strlen
add rdi, rax         ; use strlen result first
pop rax              ; now restore counter
```

### 4a. Read/poll on a dead fd is a battery hog
A blocking `read()` on a Unix socket returns 0 (EOF) when the peer
closes. A `poll()` on a closed fd returns immediately with `POLLHUP`
or `POLLERR` set in `revents`. Either way, if the event loop just
loops back without handling the dead-fd case, the process spins at
100% CPU forever — visible to the user as battery drain (one CHasm
glass instance plus a tile burning 99% + 76% noticeably degraded
laptop battery life).

This bug bit both glass and tile when their parent Xephyr was killed
during development. Each had a different superficial pattern but the
same underlying mistake: treating "the fd is gone" as "we just got
nothing this time, loop back".

```nasm
; WRONG (tile): blocking read in a loop, retries on short read
.loop:
    mov rax, SYS_READ
    syscall
    cmp rax, 32
    jl .loop                  ; rax=0 (EOF) loops forever — 100% CPU

; RIGHT: distinguish EOF/error from short read
.loop:
    mov rax, SYS_READ
    syscall
    test rax, rax
    jle .fd_dead              ; 0 = EOF, negative = -errno → exit
    cmp rax, 32
    jl .loop
.fd_dead:
    mov rax, SYS_EXIT
    xor edi, edi
    syscall
```

```nasm
; WRONG (glass): poll only checks POLLIN; ignores POLLHUP
movzx eax, word [pollfd + 6]   ; revents
test eax, POLLIN
jz .check_other_fd
call handle_data
; if revents had POLLHUP|POLLERR but not POLLIN, we fall through and
; loop back to poll, which immediately returns POLLHUP again — spin.

; RIGHT: test for POLLERR|POLLHUP first
movzx eax, word [pollfd + 6]
test eax, 0x18                 ; POLLERR(8) | POLLHUP(16)
jnz .fd_dead
test eax, POLLIN
jz .check_other_fd
call handle_data
.fd_dead:
    mov rax, SYS_EXIT
    xor edi, edi
    syscall
```

**Diagnostic shortcut:** when a tool unexpectedly hits 100% CPU,
check `cat /proc/PID/wchan`. `0` means actively running (busy-wait
suspect); a syscall name (`do_select`, `unix_stream_read_actor`, etc.)
means it's properly sleeping. For CHasm tools at idle, wchan should
NEVER be `0`.

### 4b. Caller-saved registers DO NOT survive function calls
A function's parameter registers (rdi, rsi, rdx, rcx, r8, r9) and rax, r10, r11 are caller-saved — every `call` may clobber them. If the same value (a function parameter, a temporary) is needed both before AND after a call, copy it into a callee-saved register (rbx, rbp, r12-r15) at function entry, after `push`-ing that register to preserve the caller's copy.

This caused a SIGSEGV in tile's `switch_workspace`. The function received the target workspace in `edi` and used it directly. After it called `find_client_index` and `send_unmap_window` (which writes `lea rdi, [tmp_buf]` to build its X11 request), `edi` no longer held the workspace number — it held the address of `tmp_buf`. The next instruction `mov ecx, edi; dec ecx; mov ebx, [ws_active_xid + rcx*4]` indexed wildly past `ws_active_xid` and faulted.

```nasm
; WRONG: edi survives across the call only by accident
my_func:
    push rbx
    test edi, edi
    jz .done
    ...
    call other_func          ; rdi may now be anything
    mov ecx, edi             ; <-- garbage; bug ahoy
    ...
.done:
    pop rbx
    ret

; RIGHT: stash live values in callee-saved regs first
my_func:
    push rbx
    push r12
    test edi, edi
    jz .done
    mov r12d, edi            ; survives the call below
    ...
    call other_func
    mov ecx, r12d            ; correct value preserved
    ...
.done:
    pop r12
    pop rbx
    ret
```

**Diagnostic shortcut:** when a register holds a small valid number on entry and a wild address (often resembling `tmp_buf`, `arg_pool`, or another BSS symbol) at the crash site, suspect a clobber by an intervening function call. `gdb`'s `info registers` after the SIGSEGV plus `objdump -d` on the binary pin it down quickly. The `make xephyr-gdb` target in tile (and equivalent gdb wrappers in other CHasm projects) make this turnaround a few seconds.

### 5. Use `mov reg, [rsp]` to peek at stack
Never pop and re-push the same register just to read it.

```nasm
; WRONG: wasteful
pop rcx
push rcx

; RIGHT: single-instruction peek
mov rcx, [rsp]
```

### 6. NASM `$` means current address, not ASCII 36
The dollar sign character must be written as `0x24`, not `'$'`. Using `'$'` compares against the current assembly address.

### 7. Data in .text is read-only
`resb`/`resw`/`resd`/`resq` placed after a `ret` in `.text` will segfault on write. All writable data must be in `.bss`. Even `db` data defined inline in `.text` (between functions) is read-only.

### 8. Local label scoping
Local labels (`.name`) are scoped to the enclosing global label. A global label inserted between local labels breaks their scope. Shared helpers between functions must use global labels.

```nasm
; WRONG: .helper is scoped to func_b, not func_a
func_a:
    call .helper     ; ERROR: can't find .helper
    ret

func_b:             ; <-- this global label breaks the scope
.helper:            ; scoped to func_b only
    ret
```

### 9. Three-register effective addresses are invalid
x86_64 allows at most base + index*scale + displacement. Three registers cause assembly errors.

```nasm
; WRONG: three registers
movzx ebx, byte [r12 + r14 + rcx]

; RIGHT: compute in a temp register
mov rbx, r14
add rbx, rcx
movzx ebx, byte [r12 + rbx]
```

### 10. TIOCGWINSZ for terminal size
Use ioctl on stdin (fd 0), stdout (fd 1), or stderr (fd 2). Some contexts (child processes, alt screen) may cause specific fds to fail. Try multiple fds. Never use the ANSI cursor query (`ESC[6n`) fallback as it leaks response bytes into the parent shell's stdin.

```nasm
sub rsp, 8           ; struct winsize is 8 bytes
mov rax, SYS_IOCTL
xor edi, edi         ; fd 0 (stdin)
mov esi, TIOCGWINSZ  ; 0x5427
lea rdx, [rsp]
syscall
movzx eax, word [rsp]      ; ws_row (offset 0)
movzx eax, word [rsp + 2]  ; ws_col (offset 2)
add rsp, 8
```

### 11. Loop counters cannot live in rcx across syscalls
Pitfall #1 in disguise. If a loop body contains `syscall`, you cannot keep the iteration count in `ecx`/`rcx` — it gets clobbered every iteration. The fix is a BSS variable (or a callee-saved register the function isn't already using). Hit in bare's CSI parser: `mov ecx, 1; syscall; mov [buf+rcx], al` wrote to garbage and segfaulted.

```nasm
; WRONG: rcx = saved RIP after each syscall
mov ecx, 1
.loop:
    syscall
    mov [buf + rcx], al   ; segfault
    inc ecx
    jmp .loop

; RIGHT: keep the counter in BSS
mov qword [counter], 1
.loop:
    syscall
    mov rcx, [counter]
    mov [buf + rcx], al
    inc rcx
    mov [counter], rcx
    jmp .loop
```

### 12. Register lifetime across nested helper calls
A flag stored in a caller-saved register (`r10`, `r11`, etc.) does **not** survive a `call` that may itself trigger a syscall internally — even if the helper looks like pure memory writes. Glass's `x11_create_window` set `r11 = 1` ("transparent path"), called `x11_create_colormap` (which buffers into `tmp_buf` and may call `x11_flush` → `write()`), then read `r11` again — the syscall had wiped it and the transparent path was silently skipped. Use a callee-saved register or a BSS flag.

### 13. Long-lived resources in callee-saved registers must stay untouched by inner code
When a register holds a long-lived resource (e.g. an open directory fd in `rbx` across many `getdents64` batches), every inner branch of the function must avoid clobbering it. Bare's `tab_complete_file` reused `rbx` for both the prefix-comparison byte and the `tab_buf` write cursor; after the first 4 KB batch the next `getdents64` ran with junk in `rbx` and silently dropped every entry past that. Pick `r8`/`r9` for ephemeral compute, leave `rbx`/`r12-r15` for the long-lived value.

### 14. EINTR retry on blocking syscalls when you install custom signal handlers
A signal handler installed without `SA_RESTART` causes blocked syscalls (`read`, `wait4`, `poll`, etc.) to return `-EINTR` (-4). If you don't check, you'll treat the garbage status word as the child's exit and corrupt your state. Bare's SIGWINCH handler interrupted `wait4` while a child TUI (pointer, claude code) owned the terminal; bare then restored its own raw mode and printed a prompt in the middle of the running TUI.

```nasm
.wait_retry:
    mov rax, SYS_WAIT4
    ...
    syscall
    cmp rax, -4              ; EINTR
    je .wait_retry
```

### 15. Writes to `.text` segfault — including buffers you forgot to move to `.bss`
Already covered for `resb`, but also true for inline constructs and the implicit "I'll just put the buffer next to its function" trap. A debug helper added in glass put `dt_buf: times 64 db 0` right after the function; the first `mov [dt_buf], al` segfaulted. If a label is meant to be written to, it MUST be in the `.bss` section.

## File Layout Convention

All CHasm projects use a single `.asm` file with this layout:
1. `%define` constants (syscall numbers, limits, mode flags)
2. `section .data` (strings, dispatch tables, keyword tables, theme data)
3. `section .bss` (all buffers and state variables)
4. `section .text` (all code)

## Syscall Convention (x86_64 Linux)

```
rax = syscall number
rdi = arg1
rsi = arg2
rdx = arg3
r10 = arg4 (NOT rcx!)
r8  = arg5
r9  = arg6
Return: rax (negative = -errno)
Clobbered: rcx, r11
```

Common syscall numbers:
```
READ=0, WRITE=1, OPEN=2, CLOSE=3, STAT=4, FSTAT=5,
MMAP=9, MUNMAP=11, IOCTL=16, PIPE=22, DUP2=33,
FORK=57, EXECVE=59, EXIT=60, WAIT4=61, GETCWD=79,
CHDIR=80, GETDENTS64=217, GETPID=39, GETUID=102,
RT_SIGACTION=13, CLOCK_GETTIME=228
```

## Register Convention

- **Caller-saved** (may be clobbered by any call): rax, rcx, rdx, rsi, rdi, r8-r11
- **Callee-saved** (must be preserved across calls): rbx, rbp, r12-r15, rsp

## Terminal I/O Pattern

```nasm
; Save original termios
save_termios:
    mov rax, SYS_IOCTL
    xor edi, edi           ; stdin
    mov esi, TCGETS        ; 0x5401
    lea rdx, [orig_termios]
    syscall
    ret

; Enable raw mode (no ICANON, no ECHO, no ISIG)
enable_raw_mode:
    ; Copy orig to raw, clear flags, set VMIN=1 VTIME=0
    ; Apply with TCSETSW (0x5403)

; Enable cooked mode for child processes
enable_cooked_mode:
    ; Copy orig, ensure ICANON|ECHO|ISIG set
    ; Apply with TCSETSW
```

## File I/O with mmap (show pattern)

```nasm
; Open file
mov rax, SYS_OPEN
lea rdi, [file_path]
xor esi, esi          ; O_RDONLY
syscall
; Fstat for size
mov rax, SYS_FSTAT
mov rdi, fd
lea rsi, [stat_buf]   ; 144 bytes
syscall
mov r12, [stat_buf + 48]  ; st_size
; Mmap read-only
mov rax, SYS_MMAP
xor edi, edi          ; addr = NULL
mov rsi, r12          ; length
mov rdx, PROT_READ    ; 1
mov r10, MAP_PRIVATE  ; 2
mov r8, fd
xor r9d, r9d          ; offset = 0
syscall
```

## String Utilities (standard helpers)

Every CHasm project implements these:
- `strlen`: rdi = string, returns length in rax (preserves rdi)
- `strcmp`: rdi, rsi = strings, returns 0 if equal
- `strcpy_rsi_rdi`: copies [rsi] to [rdi], returns length in rax
- `itoa`: rax = number, rdi = buffer, returns digit count in rax

## Syntax Highlighting Architecture (show)

- Language detected from file extension or shebang (`#!/usr/bin/env ruby`)
- Keyword/type tables: null-separated strings, double-null terminated
- Dispatch tables: arrays of qword pointers indexed by language ID
- State machine per line: ST_NORMAL, ST_STRING_DQ, ST_STRING_SQ, ST_COMMENT_LINE, ST_COMMENT_BLOCK
- Block comment state persists across lines via `hl_state` variable
- Themes: 8-byte arrays (keyword, string, comment, number, type, func, preproc, punct)
- Colors stored in BSS variables (th_keyword, th_string, etc.), set at startup

## Escape Sequence Parsing (bare line editor)

Per-byte branching on CSI parameters does not work — multi-digit
parameters and Device Attributes / cursor-position responses fall out
mid-sequence and leak the tail into the line buffer. Always
collect-then-dispatch:

```
ESC [ → read bytes into csi_params buffer until a byte in [0x40..0x7E]
        arrives (the "final byte"). Then dispatch on
        (params, final_byte). Track the length in BSS, not ecx.
ESC ] / P / X / ^ / _ → OSC/DCS/SOS/PM/APC. Drain until ST (ESC \\)
        or BEL (0x07). The terminator is NOT a final byte.
```

Without this, a backgrounded vim emitting `ESC[?1;4000;46c` will spill
`?1;4000;46c` into the prompt.

## Background Job Control (bare)

Bash-compatible `cmd &` requires four moving parts:

1. **`setpgid(0, 0)` in the bg child** — gives the payload its own
   process group so any tty I/O it attempts raises SIGTTIN/SIGTTOU
   instead of racing the shell for keystrokes.
2. **Restore SIGTTIN and SIGTTOU to `SIG_DFL`** in the bg child. The
   shell ignores them (so its own tty I/O can't be suspended), but if
   the payload inherits `SIG_IGN`, the kernel returns `EIO` from
   blocked tty reads instead of stopping the process — vim then dies
   with "Error reading input" rather than suspending.
3. **Bg wrapper must outlive any stopped child**. After the inner
   `execute_line` returns, loop on `wait4(-1, NULL, 0)` (no
   `WUNTRACED`) so the wrapper does not exit while the payload is
   merely stopped. Otherwise the kernel orphans the stopped pgrp and
   delivers SIGHUP+SIGCONT, which most editors treat as fatal.
4. **`:fg` must signal the pgrp, not the wrapper pid**, and must
   transfer terminal foreground:
   ```
   kill(-pgid, SIGCONT);             ; wake the entire pgrp
   ioctl(0, TIOCSPGRP, &pgid);        ; hand over the tty
   wait4(wrapper_pid, ...);
   ioctl(0, TIOCSPGRP, &my_pgid);     ; take the tty back
   ```
   Sending SIGCONT only to the wrapper does nothing (it isn't stopped)
   and `:fg` blocks forever in `wait4`.

Bg children must also `is_tty = 0` so `enable_cooked_mode` /
`enable_raw_mode` become no-ops — otherwise the wrapper resets the
shell's termios behind its back while the shell is reading the next
line.

## Cooked Mode Echo

`ECHOCTL` (0x200) is set by default and causes the kernel to echo
control characters as `^X` in cooked mode. Clear it in
`enable_cooked_mode` if you don't want `^C` / `^\\` to appear in front
of the next prompt.

## X11 ARGB Transparency (glass)

The connection-setup reply contains a list of DEPTH structures after
the SCREEN header (40 bytes). Each DEPTH is `8 + N*24` bytes:

```
DEPTH:    byte 0 = depth, bytes 2-3 = num_visuals, bytes 8+ = VISUALTYPEs
VISUALTYPE: bytes 0-3 = visual-id, byte 4 = class (4 = TrueColor)
```

To get a transparent window:
1. Walk DEPTHs looking for `depth == 32` AND `class == TrueColor`.
   Save its visual-id.
2. `CreateColormap(opcode 78)` against that visual.
3. `CreateWindow` with `depth = 32`, the ARGB visual, and value mask
   `CW_BACK_PIXEL | CW_BORDER_PIXEL | CW_EVENT_MASK | CW_COLORMAP`
   (in that ascending bit order). `CW_BORDER_PIXEL` is mandatory or
   the X server returns BadMatch (parent root visual is depth 24).
4. `palette[0]` (default bg) gets `(opacity << 24) | rgb`. Every
   other palette entry is forced to alpha `0xFF` so glyphs and
   non-default cell backgrounds stay solid.
5. Cursor and visual-bell pixels are constants — also OR `0xFF000000`
   in ARGB mode or they're invisible.

A compositor (picom, compton, KWin, Mutter) must be running for the
alpha to actually blend. Without one the X server stores the alpha
bits and ignores them.

## Tab Completion Architecture (bare)

- PATH executables cached at startup in `exe_cache` (null-separated names, 64KB)
- File completion: getdents64 scan with d_type tracking for LS_COLORS
- Switch completion: fork `command --help`, capture via pipe, parse `-` words
- Backslash-space escaping: `\ ` in filenames, handled in parse_argv and nick expansion
- Directory detection: check d_type=4 (DT_DIR) or d_type=10 (DT_LNK) with stat fallback
- Sort: case-insensitive insertion sort keeping tab_types in sync

## Testing Patterns

```bash
# Non-TTY smoke test
echo -e 'echo hello\nexit' | ./bare 2>&1

# Test specific feature
echo 'echo $(date)' | ./bare 2>&1

# Cat mode test for show
./show file.rb 2>&1 | head -20

# Pane mode test for show
./show --lines 10-20 file.rb 2>&1
```

## Debugging Assembly

```bash
# Strace for syscall-level debugging
strace -f ./program 2>trace.log

# GDB for register/instruction-level
gdb -batch -ex run -ex 'info registers' -ex 'x/i $rip' -ex bt ./program

# Check binary type
readelf -h binary | grep Type    # should be EXEC, not DYN
readelf -S binary                # section layout
```

## X11 Wire Protocol (glass)

```nasm
; Connect to X11 via Unix socket
mov rax, SYS_SOCKET
mov rdi, AF_UNIX      ; 1
mov rsi, SOCK_STREAM  ; 1
xor edx, edx
syscall
; connect() to /tmp/.X11-unix/X0

; Connection setup packet:
; byte 0: 0x6C (little-endian)
; bytes 2-3: protocol major (11)
; bytes 4-5: protocol minor (0)
; bytes 6-7: auth name length
; bytes 8-9: auth data length
; then: auth name (padded to 4), auth data (padded to 4)

; Reply parsing offsets:
; 12: resource-id-base, 16: resource-id-mask
; 24: vendor-length, 29: num-formats
; 34: min-keycode, 35: max-keycode
; SCREEN starts at: 40 + pad4(vendor_len) + num_formats*8
; SCREEN: 0=root, 8=white-pixel, 12=black-pixel, 32=root-visual, 38=root-depth

; Xauthority: big-endian CARD16 lengths, cookie is 16 bytes
; Check $XAUTHORITY first, then $HOME/.Xauthority
```

## PTY Management (glass)

```nasm
; Open PTY master
mov rax, SYS_OPEN
lea rdi, [ptmx_path]  ; "/dev/ptmx"
mov rsi, O_RDWR
syscall
; ioctl(fd, TIOCSPTLCK, &0)  ; unlock slave (0x40045431)
; ioctl(fd, TIOCGPTN, &num)  ; get slave number (0x80045430)
; Build "/dev/pts/N"

; Child: setsid(), open slave, ioctl(TIOCSCTTY), dup2 to 0/1/2, execve shell
; Parent: poll on X11 fd + PTY master fd
```

## Batched Redraw Pattern (bare)

```nasm
; All screen output goes through render_buf (16KB BSS)
; CR + ESC[2K + prompt + syntax_highlight + cursor_repos
; Single write() syscall flushes entire buffer
; render_to_buf flag diverts print_prompt output into render_buf
; syntax_highlight_line output copied from suggestion_buf to render_buf
```

## Performance Notes

- bare startup: ~9 microseconds (including PATH cache scan + timezone fork)
- show binary: ~40KB static
- bare binary: ~150KB static
- glass binary: ~30KB static
- All BSS zeroed by kernel on load (no explicit initialization needed)
- Output buffering: batch writes into 64KB buffer, single flush per screen
- X11: batch requests into write buffer, single write() per frame
