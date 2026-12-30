# Compila todos os exemplos C de src/ com um wrapper MPI.
# make                               # GCC, apenas CPU (bin/)
# make bin/hib_calcpi1               # um único exemplo
# make PROFILE=gnu-gpu               # GCC + offload NVIDIA (bin/gnu-gpu/)
# make PROFILE=nvhpc-gpu             # NVIDIA HPC SDK (bin/nvhpc-gpu/)
# make PROFILE=nvhpc-cpu             # NVIDIA HPC SDK, CPU (bin/nvhpc-cpu/)
#
# O mpicc deve pertencer a uma instalação MPI compatível com o compilador.
# Verifique o wrapper (Open MPI: mpicc --showme; MPICH: mpicc -show).
# Para mudar flags/compilador sem trocar de perfil, use make clean antes
# ou escolha outro BINDIR. Os exemplos Fortran exigem revisão separada.

.DEFAULT_GOAL := all

CC = mpicc
PROFILE ?= gnu-cpu
CFLAGS ?= -O3 -Wall
LDLIBS ?= -lm
SRCDIR ?= src

ifeq ($(PROFILE),gnu-cpu)
    OMPFLAGS ?= -fopenmp
    ACCFLAGS ?= -fopenacc
    OFFLOADFLAGS ?= -foffload=disable
    BINDIR ?= bin
else ifeq ($(PROFILE),gnu-gpu)
    OMPFLAGS ?= -fopenmp
    ACCFLAGS ?= -fopenacc
    OFFLOADFLAGS ?= -foffload=nvptx-none
    BINDIR ?= bin/gnu-gpu
else ifeq ($(PROFILE),nvhpc-gpu)
    OMPFLAGS ?= -mp=gpu
    ACCFLAGS ?= -acc=gpu
    OFFLOADFLAGS ?=
    BINDIR ?= bin/nvhpc-gpu
else ifeq ($(PROFILE),nvhpc-cpu)
    OMPFLAGS ?= -mp=multicore
    ACCFLAGS ?= -acc=multicore
    OFFLOADFLAGS ?=
    BINDIR ?= bin/nvhpc-cpu
else
    $(error PROFILE desconhecido: $(PROFILE))
endif

SRCDIR := $(patsubst %/,%,$(SRCDIR))
BINDIR := $(patsubst %/,%,$(BINDIR))

SRCFILES := $(wildcard $(SRCDIR)/*.c)
PROGFILES := $(patsubst $(SRCDIR)/%.c,$(BINDIR)/%,$(SRCFILES))
ACC_PROGS := $(addprefix $(BINDIR)/,hib_calcpi4 mpi_acc_calcpi)

.PHONY: all clean
all: $(PROGFILES)

# Os dois exemplos OpenACC também utilizam rotinas da biblioteca OpenMP.
$(ACC_PROGS): EXTRAFLAGS = $(ACCFLAGS)

$(BINDIR)/%: $(SRCDIR)/%.c Makefile | $(BINDIR)
	$(CC) $(CPPFLAGS) $(CFLAGS) $(OMPFLAGS) $(EXTRAFLAGS) $(OFFLOADFLAGS) $(LDFLAGS) $< -o $@ $(LDLIBS)

$(BINDIR):
	mkdir -p "$@"

clean:
	$(RM) $(PROGFILES)
