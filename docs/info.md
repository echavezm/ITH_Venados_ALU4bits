<!---

This file is used to generate your project datasheet. Please fill in the information below and delete any unused
sections.

You can also include images in this folder and reference them in the markdown. Each image must be less than
512 kb in size, and the name of the image must contain ONLY letters, numbers, underscores, and dashes.

-->

## How it works

Este proyecto implementa una **Unidad Aritmetico Logica (ALU) combinacional y modular** de 4/8 bits en Verilog HDL (`tt_um_alu_top`). La arquitectura ejecuta en paralelo cuatro operaciones aritmeticas y cuatro operaciones logicas sobre dos operandos de entrada de 4 bits (`A = ui_in[3:0]` y `B = ui_in[7:4]`), seleccionando la salida mediante un arbol jerarquico de multiplexores 2 a 1 (`mux_alu_8bit`):

- **Modo Aritmetico (`M = uio_in[2] = 0`):**
  - `S = 00`: Suma de 4 bits (`A + B`) con acarreo de salida (`Cout` en `uio_out[3]`).
  - `S = 01`: Resta de 4 bits (`A - B`) con prestamo de salida (`Bout` en `uio_out[4]`).
  - `S = 10`: Multiplicacion sin signo de 4x4 bits con producto completo de 8 bits en `uo_out[7:0]`.
  - `S = 11`: Division entera de 2 bits (`A[1:0] / B[1:0]`) mediante celdas substractoras controladas (CAS), entregando cociente en `uo_out[1:0]`, residuo en `uo_out[5:4]` y bandera de division por cero (`ERR_DIV`) en `uio_out[5]`.

- **Modo Logico (`M = uio_in[2] = 1`):**
  - `S = 00`: Compuerta `AND` bit a bit (`A & B`).
  - `S = 01`: Compuerta `OR` bit a bit (`A | B`).
  - `S = 10`: Compuerta `NAND` bit a bit (`~(A & B)`).
  - `S = 11`: Compuerta `NOR` bit a bit (`~(A | B)`).

## How to test

1. Configure los operandos de entrada en los pines dedicados: `ui_in[3:0]` para el operando **A** y `ui_in[7:4]` para el operando **B**.
2. Configure los pines bidireccionales inferiores (`uio_in[2:0]`) como entradas de control: `uio_in[2]` selecciona el modo (`0` = Aritmetica, `1` = Logica) y `uio_in[1:0]` selecciona la operacion (`00` a `11`).
3. Lea el resultado de 8 bits en las salidas dedicadas `uo_out[7:0]` y las banderas de estado aritmetico en `uio_out[5:3]`.

## External hardware

No se requiere hardware externo obligatorio. Opcionalmente se pueden conectar interruptores DIP en `ui_in[7:0]` y `uio_in[2:0]`, asi como LEDs indicadores en `uo_out[7:0]` y `uio_out[5:3]`.
