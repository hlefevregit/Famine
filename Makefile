# **************************************************************************** #
#                                                                              #
#                                Famine Makefile                               #
#                                                                              #
# **************************************************************************** #

# =========================
#       BINARY NAME
# =========================
NAME            = Famine

# =========================
#      SOURCE & OBJECTS
# =========================
SRC             = famine.asm
OBJ             = $(SRC:.asm=.o)

# =========================
#  ASSEMBLER & LINKER CMDS
# =========================
ASM             = nasm
ASMFLAGS        = -f elf64

LD              = ld
LDFLAGS         = 

# =========================
#      DEFAULT TARGET
# =========================
all: $(NAME)

# =========================
#       LINKING RULE
# =========================
$(NAME): $(OBJ)
	@echo "[LD] Linking -> $@"
	$(LD) $(LDFLAGS) -o $(NAME) $(OBJ)

# =========================
#       ASSEMBLY RULE
# =========================
%.o: %.asm
	@echo "[ASM] Assembling -> $@"
	$(ASM) $(ASMFLAGS) $< -o $@

# =========================
#      CLEAN RULES
# =========================
clean:
	@echo "[CLEAN] Removing objects..."
	rm -f $(OBJ) famine_fsociety.o

fclean: clean
	@echo "[FCLEAN] Removing binary..."
	rm -f $(NAME) fsociety

re: fclean all

# =========================
#      MODE FSOCIETY
# =========================
#   Recompile famine.asm with -D FSOCIETY
#   to enable recursive infection from '/'
# =========================

fsociety: famine_fsociety.o
	@echo "[LD] Linking fsociety mode..."
	$(LD) $(LDFLAGS) -o fsociety famine_fsociety.o

famine_fsociety.o: famine.asm syscalls.inc
	@echo "[ASM] Assembling fsociety mode..."
	$(ASM) $(ASMFLAGS) -D FSOCIETY famine.asm -o famine_fsociety.o

# =========================
#     SPECIAL TAGS
# =========================
.PHONY: all clean fclean re fsociety
