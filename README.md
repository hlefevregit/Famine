# Famine - ELF64 Virus

## 📋 Description

**Famine** is an experimental computer virus for ELF64 binaries on Linux. This is an educational project demonstrating executable file infection techniques, code injection, and self-replication.

The virus infects ELF64 files by injecting a viral payload that enables the infected binary to:
- Continue functioning normally (the host program executes)
- Infect other ELF64 binaries during its execution (self-replication)
- Detect already infected files to avoid double infection

⚠️ **WARNING**: This project is for educational purposes only. Malicious use of this code is illegal and ethically wrong.

---

## 🛠️ Technologies Used

### Language and Assembler
- **NASM** (Netwide Assembler) - x86-64 assembler
- **Architecture**: x86-64 (AMD64)
- **Format**: ELF64 (Executable and Linkable Format 64-bit)
- **OS**: Linux (tested on modern distributions)

### Implemented Techniques
- **Position-Independent Code (PIC)**: The viral payload can execute at any address
- **PT_LOAD Segment Extension**: Extension of the last loadable segment
- **Linux Syscalls**: Direct use of syscalls without libc
- **Signature Detection**: "TESTOS" verification to avoid double infection
- **Anti-debug**: Detection of "cat" and "gdb" processes via `/proc`

### Syscalls Used
```
open, openat, read, write, close, lseek
getdents64 (directory reading)
exit, exit_group
```

---

## 📦 Compilation and Execution

### Prerequisites
- **NASM** version 2.14 or higher
- **GNU Make**
- **Linux 64-bit**

### Installing NASM
```bash
# Debian/Ubuntu
sudo apt-get install nasm

# Arch Linux
sudo pacman -S nasm

# Fedora
sudo dnf install nasm
```

### Compilation

#### Normal Mode (recommended for testing)
Infects only `/tmp/test` and `/tmp/test2`:
```bash
make
# or
make re
```

#### FSOCIETY Mode (⚠️ DANGEROUS)
Recursively infects from root `/`:
```bash
make FSOCIETY=1
```

**ATTENTION**: FSOCIETY mode will infect ALL accessible ELF64 binaries on your system. Only use this mode in an isolated VM!

### Cleanup
```bash
make clean    # Remove executable
make fclean   # Remove executable and object files
```

### Execution

#### Preparing Test Directories
```bash
# Create test directories
mkdir -p /tmp/test /tmp/test2

# Copy some binaries for testing
cp /bin/ls /tmp/test/
cp /bin/cat /tmp/test/
cp /bin/echo /tmp/test2/
```

#### Running Famine
```bash
./Famine
```

#### Verifying Infection
```bash
# Infected binaries contain the "TESTOS" signature
strings /tmp/test/ls | grep TESTOS

# Execute an infected binary (it will infect other files)
/tmp/test/ls
```

---

## 🏗️ Code Architecture

### Project Structure
```
Famine/
├── famine.asm           # Main source code (1721 lines)
├── syscalls.inc         # Linux syscall definitions
├── Makefile             # Compilation script
├── EXPLICATION_CODE.md  # Detailed technical documentation
├── README.md            # This file
└── Famine               # Generated executable
```

### Code Sections

#### 1. Data (`.data`)
- Welcome messages
- Signature "TESTOS version 1.0 (c)oded by hulefevr"
- Target directory paths
- Anti-debug messages

#### 2. Viral Payload (`.text`)
Delimited by `viral_payload_start` and `viral_payload_end` (907 bytes):
- **Position-Independent Code**: Works at any address
- **Host Restoration**: Calculates and jumps to original entry point
- **Self-Replication**: Infects other binaries via `ft_process_dir`

#### 3. Main Functions

**File Infection**:
- `viral_process_file`: Injects payload into an ELF64 file
- `is_file_infected`: Detects "TESTOS" signature (avoids double infection)
- `ft_process_file`: Validates and infects an ELF file
- `ft_process_dir`: Recursively traverses directories

**Utilities**:
- `ft_strlen0`, `ft_putstr`: String manipulation
- `ft_strncmp3`: Compare 3 characters
- `build_child_path`: Path construction
- `ft_compress_rle`: RLE compression (currently unused)

**Anti-debug**:
- `ft_check_debuggers`: Scans `/proc` to detect "cat" and "gdb"

#### 4. Buffers (`.bss`)
- `dirbuf` (4096 bytes): Buffer for `getdents64`
- `pathbuf` (512 bytes): Path construction
- `elf_hdr` (64 bytes): Reading ELF headers
- `phdr_buf` (2048 bytes): Program headers

---

## 🔬 Infection Technique

### PT_LOAD Extension Algorithm

```
1. Open the target ELF file
2. Read the ELF header (64 bytes)
3. Verify: Magic (0x7F 'E' 'L' 'F'), class (64-bit), type (EXEC/DYN)
4. Check for "TESTOS" signature → if present, file already infected
5. Read all program headers
6. Find the last PT_LOAD segment
7. Calculate new_offset = PT_LOAD.p_offset + PT_LOAD.p_filesz
8. Write viral payload at new_offset
9. Modify PT_LOAD:
   - p_filesz += payload_size
   - p_memsz += payload_size
   - p_flags |= PF_X (executable)
10. Calculate jump_offset = original_entry - (new_entry + jmp_offset + 5)
11. Write JMP instruction at the beginning of payload
12. Modify e_entry to point to the payload
13. Rewrite ELF header and program headers
```

### Before/After Infection Diagram

**BEFORE**:
```
+------------------+
| ELF Header       | ← e_entry = 0x1060
+------------------+
| Program Headers  |
+------------------+
| .text, .data...  | ← PT_LOAD (p_offset, p_filesz)
+------------------+
| EOF              |
+------------------+
```

**AFTER**:
```
+------------------+
| ELF Header       | ← e_entry = 0x3000 (new)
+------------------+
| Program Headers  | ← Modified PT_LOAD
+------------------+
| .text, .data...  |
+------------------+
| VIRAL PAYLOAD    | ← @ 0x3000 (907 bytes)
| - JMP original   |   "TESTOS" signature
| - Self-replic    |
+------------------+
| EOF              |
+------------------+
```

---

## 📚 Sources and References

### ELF Documentation
- **ELF Specification** (Tool Interface Standard - TIS)
  - ELF64 file format
  - Program headers structure (`Elf64_Phdr`)
  - Segment types (PT_LOAD, PT_DYNAMIC, etc.)
  
- **Linux man pages**:
  - `man elf` - Detailed ELF format
  - `man 5 elf` - ELF data structures

### Linux Syscalls
- **Linux Syscall Reference** (https://filippo.io/linux-syscall-table/)
  - Complete x86-64 syscall table
  - Numbers and parameters for each syscall
  
- **Linux Kernel Documentation**:
  - `man 2 syscall` - Syscall calling convention
  - `man 2 open`, `man 2 read`, `man 2 write`, etc.

### x86-64 Assembly
- **NASM Documentation** (https://www.nasm.us/doc/)
  - NASM syntax
  - Directives (section, global, resb, etc.)
  - Macros and preprocessor
  
- **Intel® 64 and IA-32 Architectures Software Developer's Manual**
  - x86-64 instructions
  - Addressing modes
  - Registers and conventions

### Viral Techniques
- **"UNIX ELF parasites and virus"** - Silvio Cesare (1998)
  - PT_NOTE → PT_LOAD infection techniques
  - PT_LOAD extension infection techniques
  - Position-independent code
  
- **Phrack Magazine** (http://phrack.org/)
  - Phrack #61 - "Runtime kernel kmem patching"
  - Articles on ELF code injection

- **"Learning Linux Binary Analysis"** - Ryan O'Neill
  - Anatomy of ELF binaries
  - Analysis and modification techniques

### Position-Independent Code (PIC)
- **Delta Offset Technique**:
  ```asm
  call .get_eip
  .get_eip:
      pop rbx              ; rbx = current address
      sub rbx, .get_eip    ; rbx = delta offset
  ```
  - Allows viral code to calculate its position in memory
  - Data access via `[rbx + offset]`

### Anti-Debug
- **`/proc` filesystem** - Linux kernel documentation
  - `/proc/<pid>/comm` - Process name
  - `/proc/<pid>/cmdline` - Command line
  - /proc filesystem structure

---

## 🧪 Testing and Security

### Recommended Test Environment
- **Virtual machine** (VirtualBox, VMware, QEMU)
- **Snapshot before execution** (for quick restoration)
- **Isolated network** (no Internet access)

### Post-Infection Verification
```bash
# Check for signature
hexdump -C /tmp/test/ls | grep -A2 TESTOS

# Compare sizes (infected binary = original + ~907 bytes)
ls -la /bin/ls /tmp/test/ls

# Test that infected binary works
/tmp/test/ls -la

# Verify self-replication
mkdir /tmp/test3
cp /bin/pwd /tmp/test/    # Copy an uninfected binary
/tmp/test/ls              # Execute an infected binary
strings /tmp/test/pwd | grep TESTOS  # Check infection
```

### Cleanup After Testing
```bash
# Remove test directories
rm -rf /tmp/test /tmp/test2 /tmp/test3

# Restore VM from snapshot
```

---

## 📖 Additional Documentation

- **EXPLICATION_CODE.md** - Detailed technical code analysis
- **CORRECTION_RECURSION.md** - Correction history
- Line-by-line commented source code in `famine.asm`

---

## ⚖️ License and Disclaimer

**This project is for educational purposes only.**

### Legal Warnings
- ❌ NEVER use this code on systems you don't own
- ❌ Creating and distributing malware is ILLEGAL in most jurisdictions
- ❌ This code can damage your system if misused
- ✅ Use ONLY in isolated environments (VMs)
- ✅ Respect local laws on computer security

### Educational Objectives
This project aims to understand:
- The ELF format and its internal workings
- Code injection techniques
- System programming in assembly
- Security mechanisms (and their limitations)

### Responsibility
The author disclaims all responsibility for:
- Damage caused by using this code
- Malicious or illegal use
- Data loss or system instability

**"With great power comes great responsibility"** - Use this knowledge ethically.

---

## 👤 Author

**hulefevr** - Famine ELF64 Virus Project

**Signature**: `TESTOS version 1.0 (c)oded by hulefevr`

---

## 🔗 Useful Links

- [NASM Official Site](https://www.nasm.us/)
- [ELF Format Specification](https://refspecs.linuxfoundation.org/elf/elf.pdf)
- [Linux Syscall Reference](https://filippo.io/linux-syscall-table/)
- [Phrack Magazine Archives](http://phrack.org/)
- [x86-64 ABI Documentation](https://refspecs.linuxbase.org/elf/x86_64-abi-0.99.pdf)

---

**Version**: 1.0  
**Date**: January 2026  
**Status**: Functional ✅
