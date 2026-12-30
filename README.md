# Programação paralela híbrida com MPI e GPUs

Este repositório apresenta conceitos e exemplos de programação híbrida
utilizando MPI e OpenMP, inclusive a transferência de processamento
(*offloading*) para aceleradores.

Material complementar ao livro *Programação Paralela para Arquiteturas
Híbridas: com OpenMP, OpenACC e MPI* (Casa do Código, 2026):
<https://programacao-paralela-e-distribuida.github.io/>.

Os códigos estão em [src/](src/) e os notebooks em [notebooks/](notebooks/).

## Preparação do ambiente de execução MPI

### Introdução

O MPI (*Message Passing Interface*) é um padrão de interface para a
programação paralela com troca de mensagens. Não é uma implementação
específica: diferentes bibliotecas implementam as rotinas e os tipos
definidos pelo padrão.

Entre as principais implementações estão:

- [Open MPI](https://www.open-mpi.org/): implementação de código aberto para
  sistemas de memória distribuída.
- [MPICH](https://www.mpich.org/): implementação de código aberto utilizada
  também como base para outras distribuições MPI.
- [MVAPICH](https://mvapich.cse.ohio-state.edu/): implementação voltada para
  computação de alto desempenho, com suporte a redes de baixa latência.
- [Intel MPI Library](https://www.intel.com/content/www/us/en/developer/tools/oneapi/mpi-library.html):
  implementação distribuída pela Intel.

O desempenho e a disponibilidade de recursos dependem da versão da
biblioteca, da plataforma, da rede de interconexão, do compilador e da
aplicação. Para os exemplos introdutórios, Open MPI ou MPICH são escolhas
adequadas. Em um cluster, recomenda-se utilizar a implementação e as
versões indicadas pela administração do sistema.

A especificação do padrão está disponível no [MPI Forum](https://www.mpi-forum.org/docs/).
O suporte efetivo a cada recurso deve ser verificado na documentação da
versão instalada.

### Instalação

Escolha **uma** implementação do MPI para compilar e executar os exemplos.
Não misture os comandos e as bibliotecas de implementações distintas.

#### Ubuntu, Debian e similares

Open MPI:

```bash
sudo apt update
sudo apt install build-essential openmpi-bin libopenmpi-dev
```

Ou, para MPICH:

```bash
sudo apt update
sudo apt install build-essential mpich libmpich-dev
```

A documentação pode ser instalada separadamente, quando disponível.
Para compilar programas Fortran, instale também um compilador Fortran
(por exemplo, `gfortran`).

#### Fedora e distribuições compatíveis

Open MPI:

```bash
sudo dnf install gcc openmpi openmpi-devel
```

Ou MPICH:

```bash
sudo dnf install gcc mpich mpich-devel
```

Em distribuições que disponibilizam as implementações por módulos, pode
ser necessário selecionar o módulo MPI antes de usar os comandos.
Consulte `module avail` e carregue o módulo correspondente à implementação
escolhida. Os nomes e a disponibilidade dos pacotes variam de acordo com
a versão da distribuição e os repositórios habilitados.

#### macOS

Instale o [Homebrew](https://brew.sh/) seguindo as instruções da página
oficial. Se forem solicitadas as ferramentas de linha de comando do Xcode,
siga a orientação do instalador.

Escolha uma das alternativas:

```bash
brew install open-mpi
```

ou

```bash
brew install mpich
```

As duas fórmulas podem entrar em conflito por disponibilizarem os mesmos
nomes de comandos. Não instale ambas para seguir este roteiro.
Verifique também se o Homebrew está no `PATH`, especialmente em Macs
com processadores Apple Silicon.

#### Windows

Para os exemplos em C, recomenda-se utilizar o WSL 2 (*Windows Subsystem
for Linux*) com uma distribuição Linux, como Ubuntu. Em uma instalação
compatível do Windows, abra o PowerShell como administrador e siga as
[instruções oficiais do WSL](https://learn.microsoft.com/pt-br/windows/wsl/install):

```powershell
wsl --install -d Ubuntu
```

Após concluir a instalação, abra o terminal Ubuntu e utilize os comandos
da seção Ubuntu/Debian. Alternativamente, para aplicações nativas do
Windows, pode-se utilizar o [Microsoft MPI](https://learn.microsoft.com/en-us/message-passing-interface/microsoft-mpi),
com seu ambiente de desenvolvimento apropriado.

### Compilação e execução local

Verifique se os comandos estão disponíveis:

```bash
command -v mpicc
command -v mpiexec
mpiexec --version
```

O comando `mpicc` é um *wrapper* que chama o compilador C com as opções
necessárias à utilização da biblioteca MPI. Compile e execute o exemplo
no mesmo ambiente MPI:

```bash
mpicc -O2 -o prog prog.c
mpiexec -n 4 ./prog
```

O parâmetro `-n` indica o número de processos MPI que serão iniciados.
Para Fortran, quando houver suporte instalado, utilize `mpifort`:

```bash
mpifort -O2 -o prog prog.f90
```

Não é necessária configuração de SSH para executar vários processos MPI
em uma única máquina.

### Configurando o SSH

Esta etapa é necessária apenas em ambientes de múltiplas máquinas que
utilizam SSH para iniciar os processos MPI. Em clusters com gerenciadores
de recursos, como Slurm, siga as orientações do administrador; normalmente
não é necessário configurar o SSH para cada exercício.

Para um pequeno ambiente de duas máquinas, `maquina1` e `maquina2`,
é possível configurar autenticação por chave pública, desde que haja
autorização para acesso às duas máquinas e o servidor SSH esteja ativo.

Na máquina 1, gere um par de chaves próprias para o laboratório,
sem sobrescrever chaves existentes:

```bash
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_mpi -C "mpi-laboratorio"
ssh-copy-id -i ~/.ssh/id_ed25519_mpi.pub gabriel@maquina2
```

Se `ssh-copy-id` não estiver disponível, instale a chave **pública**
no arquivo `~/.ssh/authorized_keys` da máquina remota, conforme a
documentação do OpenSSH.

O arquivo sem a extensão `.pub` é a chave privada e deve permanecer na
máquina onde foi gerado. Não a copie para outros nós. Caso a chave esteja
protegida por frase secreta, utilize o agente SSH ou o mecanismo autorizado
no ambiente.

Para que o SSH selecione essa chave, pode-se acrescentar ao arquivo
`~/.ssh/config` na máquina 1:

```sshconfig
Host maquina2
    User gabriel
    IdentityFile ~/.ssh/id_ed25519_mpi
```

Teste primeiro uma conexão normal, verificando a identidade da máquina
remota. Em seguida, verifique se a conexão pode ocorrer sem interação:

```bash
ssh -o BatchMode=yes maquina2 hostname
```

Alguns lançadores MPI precisam estabelecer conexões também entre nós.
Se necessário, repita o procedimento nos demais nós, gerando chaves
independentes e distribuindo apenas suas chaves públicas. Verifique a
conectividade nos sentidos exigidos pela implementação.

Referências:
[OpenSSH](https://man.openbsd.org/ssh) e
[Open MPI: lançamento por SSH](https://docs.open-mpi.org/en/v5.0.x/launching-apps/ssh.html).

### Executando um programa em múltiplas máquinas

Em um ambiente não gerenciado, o executável e as bibliotecas utilizadas
devem estar acessíveis em todos os nós (por exemplo, em um sistema de
arquivos compartilhado). Verifique também se os nomes das máquinas são
resolvidos corretamente.

**Open MPI:** crie um arquivo `hosts-openmpi`:

```text
maquina1 slots=2
maquina2 slots=2
```

```bash
mpiexec --hostfile hosts-openmpi -n 4 ./prog
```

O campo `slots` especifica a quantidade de posições disponíveis para
processos MPI naquele nó. A distribuição e a afinidade também dependem
das opções de mapeamento e vinculação.

**MPICH (Hydra):** crie um arquivo `hosts-mpich`:

```text
maquina1:2
maquina2:2
```

```bash
mpiexec -f hosts-mpich -n 4 ./prog
```

A sintaxe do arquivo e as opções do lançador não são padronizadas pelo
MPI. Consulte a documentação da implementação:
[Open MPI](https://docs.open-mpi.org/en/v5.0.x/launching-apps/scheduling.html)
e [MPICH](https://www.mpich.org/documentation/guides/).

### Gerenciadores de recursos

Em clusters gerenciados, solicite os recursos ao escalonador e utilize
o procedimento de execução MPI recomendado pelo centro de computação.
O gerenciador pode fornecer a lista dos nós e a quantidade de processos.

Por exemplo, em um cluster com Slurm e integração MPI/PMI ou PMIx
compatível com `srun`, um script simples para quatro processos em dois
nós é:

```bash
#!/bin/bash
#SBATCH --job-name=exemplo_mpi
#SBATCH --nodes=2
#SBATCH --ntasks=4
#SBATCH --ntasks-per-node=2
#SBATCH --time=00:05:00

srun ./prog
```

Submeta o script com `sbatch exemplo.slurm`. Podem ser necessários
parâmetros adicionais, como partição, conta, módulo MPI ou opção
`--mpi`, específicos do cluster. Em algumas instalações, a orientação
é utilizar `mpirun` dentro da alocação, em vez de `srun`.
Consulte o [guia do Slurm](https://slurm.schedmd.com/quickstart.html).

Para instalações PBS Professional/OpenPBS, um exemplo de solicitação
correspondente, sujeito à configuração do cluster, é:

```bash
#!/bin/bash
#PBS -N exemplo_mpi
#PBS -l select=2:ncpus=2:mpiprocs=2
#PBS -l walltime=00:05:00
#PBS -j oe

cd "$PBS_O_WORKDIR" || exit 1
mpiexec -n 4 ./prog
```

Submeta com `qsub exemplo.pbs`. Este exemplo pressupõe uma instalação
MPI integrada ao PBS. Dependendo do ambiente, pode ser necessário
utilizar o arquivo `PBS_NODEFILE` explicitamente. As opções de
solicitação de recursos diferem entre PBS Professional/OpenPBS e
implementações como Torque: consulte as instruções do seu cluster.

## Preparação do ambiente de execução OpenMP

### Compiladores

O suporte às diretivas e rotinas do OpenMP depende da versão do
compilador e da arquitetura de destino. Compilar código OpenMP para
CPU não implica suporte a *offloading* para GPU.

#### GCC

Em Linux, o GCC é uma alternativa para os exercícios de memória
compartilhada. No Ubuntu/Debian:

```bash
sudo apt install build-essential
```

O comando para compilar um programa em C com diretivas OpenMP é:

```bash
gcc -O2 -fopenmp omp_hello.c -o teste
OMP_NUM_THREADS=4 ./teste
```

Para macOS, pode-se instalar o GCC pelo Homebrew (`brew install gcc`)
e utilizar o executável versionado correspondente à instalação
(`gcc-N`, substituindo N pela versão principal instalada).
O comando `gcc` fornecido pelo sistema macOS normalmente aponta para
Apple Clang, e não para GNU GCC.

Consulte a [documentação do GCC sobre OpenMP](https://gcc.gnu.org/onlinedocs/libgomp/).
O suporte a GPU requer compilador construído com suporte ao destino
e as bibliotecas de execução correspondentes.

#### Clang (LLVM)

Para programação OpenMP em CPU, instale o compilador juntamente com
a biblioteca de execução e seus arquivos de desenvolvimento. Em
Ubuntu/Debian, utilizando as versões da distribuição:

```bash
sudo apt install clang libomp-dev
clang -O2 -fopenmp omp_hello.c -o teste
OMP_NUM_THREADS=4 ./teste
```

Em Fedora, os pacotes correspondentes são, em geral, `clang` e
`libomp-devel`.

GCC e Clang normalmente utilizam bibliotecas de execução diferentes
(`libgomp` e `libomp`, respectivamente). Consulte a
[documentação do LLVM OpenMP](https://openmp.llvm.org/) para os
requisitos de suporte a aceleradores.

#### NVIDIA HPC SDK (antigo PGI)

Os atuais compiladores NVIDIA `nvc`, `nvc++` e `nvfortran`
permitem utilizar OpenMP em CPUs e GPUs NVIDIA compatíveis, em
plataformas Linux suportadas pelo SDK.

Para CPU:

```bash
nvc -O2 -mp=multicore omp_hello.c -o teste
```

Para um programa contendo regiões `target` destinadas à GPU:

```bash
nvc -O2 -mp=gpu programa.c -o programa
OMP_TARGET_OFFLOAD=MANDATORY ./programa
```

O SDK, os drivers e o GPU devem ser compatíveis. Consulte o
[guia dos compiladores NVIDIA](https://docs.nvidia.com/hpc-sdk/compilers/hpc-compilers-user-guide/index.html).

#### Intel oneAPI

O compilador Intel C/C++ clássico (`icc`) foi sucedido por
`icx` e `icpx`. Para CPU:

```bash
icx -O2 -fiopenmp omp_hello.c -o teste
```

Para *offloading* a dispositivos Intel compatíveis, em uma instalação
Linux preparada para esse fim, pode-se utilizar
`-fiopenmp -fopenmp-targets=spir64`. Consulte a documentação
[de migração para ICX](https://www.intel.com/content/www/us/en/developer/articles/guide/porting-guide-for-icc-users-to-dpcpp-or-icx.html).

### Verificação de OpenMP em CPU

Salve o código como `omp_hello.c`:

```c
#include <stdio.h>
#include <omp.h>

int main(void) {
    #pragma omp parallel
    {
        printf("Thread %d de %d\n", omp_get_thread_num(),
               omp_get_num_threads());
    }
    return 0;
}
```

Utilize um dos compiladores descritos acima. A ordem das mensagens
não é determinada, e o número efetivo de threads pode depender
das configurações do ambiente.

### Compilação híbrida MPI + OpenMP

Em Linux com GCC e um MPI configurado para utilizar GCC, compile
o exemplo abaixo (salvo como `hib_hello.c`):

```c
#include <stdio.h>
#include <mpi.h>
#include <omp.h>

int main(int argc, char **argv) {
    int rank, provided;
    MPI_Init_thread(&argc, &argv, MPI_THREAD_FUNNELED, &provided);
    if (provided < MPI_THREAD_FUNNELED)
        MPI_Abort(MPI_COMM_WORLD, 1);
    MPI_Comm_rank(MPI_COMM_WORLD, &rank);

    #pragma omp parallel
    {
        printf("Rank %d: thread %d de %d\n", rank,
               omp_get_thread_num(), omp_get_num_threads());
    }

    MPI_Finalize();
    return 0;
}
```

```bash
mpicc -O2 -fopenmp hib_hello.c -o hib_hello
OMP_NUM_THREADS=2 mpiexec -n 2 ./hib_hello
```

O exemplo solicita `MPI_THREAD_FUNNELED`: apenas a thread que
inicializou o MPI efetua chamadas MPI. A aplicação deve sempre
verificar o nível de suporte efetivamente fornecido pela biblioteca,
como no exemplo [hib_nivel.c](src/hib_nivel.c).

Para os códigos do repositório que utilizam um compilador de GPU, a
implementação MPI e seu *wrapper* devem ser compatíveis com esse
compilador. A opção `-fopenmp` não é universal; por exemplo, os
compiladores NVIDIA utilizam `-mp`. Ao executar experimentos de
desempenho, reserve recursos suficientes para o número de processos
MPI multiplicado pelo número de threads por processo, configure a
afinidade em conjunto com o lançador MPI e evite a sobreposição
involuntária das equipes de threads.

### Verificação do offloading

Para verificar a execução de uma região `target`, salve como
`verifica_gpu.c`:

```c
#include <stdio.h>
#include <omp.h>

int main(void) {
    int hospedeiro = -1;
    printf("Dispositivos disponíveis: %d\n", omp_get_num_devices());

    #pragma omp target map(from:hospedeiro)
    {
        hospedeiro = omp_is_initial_device();
    }
    printf("Região executada no %s\n", hospedeiro ? "host" : "dispositivo");
    return hospedeiro ? 1 : 0;
}
```

Por exemplo, em uma máquina Linux com NVIDIA HPC SDK e GPU compatível:

```bash
nvc -O2 -mp=gpu verifica_gpu.c -o verifica_gpu
OMP_TARGET_OFFLOAD=MANDATORY ./verifica_gpu
```

O retorno de `omp_is_initial_device()` permite distinguir a execução
no hospedeiro da execução em um dispositivo. Com
`OMP_TARGET_OFFLOAD=MANDATORY`, uma região que exige um dispositivo
deve falhar caso ele não esteja disponível, em vez de executar
silenciosamente no hospedeiro. A GPU do Apple Silicon não é uma GPU
NVIDIA/CUDA; os exemplos de offloading para NVIDIA exigem outro ambiente,
como um nó de computação com GPU NVIDIA.

### Variáveis de ambiente

As variáveis mais utilizadas são:

- `OMP_NUM_THREADS`: solicita a quantidade de threads das equipes OpenMP.
- `OMP_DYNAMIC`: controla o ajuste dinâmico do tamanho das equipes.
- `OMP_THREAD_LIMIT`: limita a quantidade de threads OpenMP.
- `OMP_PROC_BIND` e `OMP_PLACES`: controlam a afinidade das threads.
- `OMP_TARGET_OFFLOAD`: controla a política de execução nas regiões target.

Por exemplo, para uma aplicação em CPU:

```bash
export OMP_NUM_THREADS=4
export OMP_DYNAMIC=FALSE
export OMP_PLACES=cores
export OMP_PROC_BIND=close
./teste
```

A biblioteca GNU também oferece variáveis específicas, entre elas
`GOMP_CPU_AFFINITY`, `GOMP_DEBUG` e `GOMP_STACKSIZE`.
Evite configurar `GOMP_CPU_AFFINITY` e `OMP_PROC_BIND` simultaneamente
sem verificar a precedência documentada.

## Integrando o Jupyter Notebook e o Google Colab

O Colab pode executar o notebook em um ambiente hospedado ou em um
ambiente local. No segundo caso, os cálculos utilizam os recursos
do computador local, e não as GPUs oferecidas pelo Colab na nuvem.
Para a execução de exemplos MPI/OpenMP, o sistema escolhido deve ter
também os compiladores e bibliotecas necessários.

Para configurar o Jupyter em um ambiente virtual Python (Linux/macOS):

```bash
python3 -m venv meu_ambiente
source meu_ambiente/bin/activate
python -m pip install notebook
jupyter notebook \
  --NotebookApp.allow_origin='https://colab.research.google.com' \
  --port=8888 \
  --NotebookApp.port_retries=0 \
  --NotebookApp.allow_credentials=True
```

No Colab, selecione a opção de conectar-se a um ambiente de execução
local e informe a URL com token mostrada no terminal pelo Jupyter.
Não compartilhe esse token, não exponha o servidor à internet e execute
localmente apenas notebooks de origem confiável: suas células têm acesso
aos arquivos e recursos da máquina.

Consulte as instruções oficiais e atualizadas do
[Colab para ambientes de execução locais](https://research.google.com/colaboratory/local-runtimes.html).
Os recursos de GPU e os limites do ambiente hospedado dependem da
disponibilidade do serviço.
