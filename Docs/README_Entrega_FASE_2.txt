TinuC - Entrega de las fases I y II

Restaurar el QAR, abrir TinuC.qpf en Quartus y lanzar la simulación
RTL con tb_singlecycle desde Tools > Run Simulation Tool > RTL Simulation.

Fibonacci (N = 10)
El testbench carga por defecto Fibonacci_Maq.txt. Ejecutar la
simulación hasta que termine el programa. En ram_dut, las posiciones
0 a 9 de memoria deben contener, en decimal:
0, 1, 1, 2, 3, 5, 8, 13, 21, 34.

Ordenamiento por selección
En tb_singlecycle.sv, cambiar Fibonacci_Maq.txt por
SelectionSort_Maq.txt en el parámetro txt de rom_dut. Guardar y
volver a lanzar la simulación RTL desde Quartus. Ejecutar la
simulación hasta que termine el programa. Las posiciones 0 a 4 de memoria deben
contener: 1, 2, 3, 4, 5.

Los dos programas están en Ensamblador, con su código ensamblador
y su código máquina. El testbench no se para solo: usar un tiempo
de simulación limitado en lugar de Run All o detener la simulación manualmente.