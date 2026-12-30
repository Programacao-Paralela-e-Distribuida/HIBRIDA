#include <stdio.h>
#include <mpi.h>
#include <omp.h>
const long long num_passos = 10000000000LL;

int main(int argc, char *argv[]) { /* hib_calcpi3.c */
  int meu_ranque, num_procs, fornecido;
  double soma_local = 0.0, soma_global = 0.0;
  double inicio, fim, soma_cpu = 0.0, soma_gpu = 0.0;
  double passo = 1.0 / (double)num_passos; 
  
  // Inicia o MPI com suporte para threads
  MPI_Init_thread(&argc, &argv, MPI_THREAD_FUNNELED, &fornecido);
  if (fornecido < MPI_THREAD_FUNNELED) {
      printf("Nível de suporte para threads não é suficiente!\n");
      MPI_Abort(MPI_COMM_WORLD, 1);
  }
  MPI_Comm_rank(MPI_COMM_WORLD, &meu_ranque); 
  MPI_Comm_size(MPI_COMM_WORLD, &num_procs); 
  
  // Divisão da carga entre GPU e CPUs
  long long split_point = num_passos * 7 / 10; // 30% para CPU, 70% para GPU

  // Início da execução
  inicio = omp_get_wtime(); 
  // Equipe de threads da CPU (a thread master também participa do laço)
  #pragma omp parallel num_threads(9)
  {
      // Thread master submete a tarefa assíncrona para a GPU
      #pragma omp master 
      #pragma omp target teams distribute parallel for nowait map(tofrom:soma_gpu) \
          firstprivate(split_point, meu_ranque, num_procs, passo) reduction(+:soma_gpu)
      // Saltos de acordo com o número de processos (MPI)
      for (long long i = meu_ranque; i < split_point; i += num_procs) {
           double x = (i + 0.5) * passo;
           soma_gpu += 4.0 / (1.0 + x * x);
      }
      // Todas as threads da equipe participam da execução na CPU
      #pragma omp for nowait reduction(+:soma_cpu)
      for (long long i = split_point+meu_ranque; i < num_passos; i += num_procs) {
           double x = (i + 0.5) * passo;
           soma_cpu += 4.0 / (1.0 + x * x);
      }
      // A thread master aguarda a conclusão do offloading.
      #pragma omp master
      {
          #pragma omp taskwait
      }
  }
  // Calcula o valor local do processo
  soma_local = soma_gpu + soma_cpu;
  // MPI_Reduce soma os resultados parciais dos processos MPI
  MPI_Reduce(&soma_local, &soma_global, 1, MPI_DOUBLE, MPI_SUM, 0, MPI_COMM_WORLD);
  double pi = passo * soma_global; 
  // Processo raiz (0) finaliza e imprime os resultadr]os
  if (meu_ranque == 0) {     
      fim = omp_get_wtime();
      printf("Valor calculado de Pi: %3.15f em %lf segundos\n", pi, fim-inicio);
  } 
  // Finaliza o MPI
  MPI_Finalize();
  return 0;
}
