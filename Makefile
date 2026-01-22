NAME = Famine

SRC = famine.asm

ASM = nasm
ASMFLAGS = -f elf64

LD = ld

all: $(NAME)

$(NAME): $(SRC:.asm=.o)
	$(LD) -o $(NAME) $(SRC:.asm=.o)

%.o: %.asm
	$(ASM) $(ASMFLAGS) $< -o $@

clean:
	rm -f $(SRC:.asm=.o)

fclean: clean
	rm -f $(NAME)

re: fclean all

.PHONY: all clean fclean re
