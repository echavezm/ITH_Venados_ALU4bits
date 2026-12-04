`default_nettype none

// ============================================================================
// 1. CELDA MULTIPLEXORA 2 A 1
// ============================================================================
module mux_2to1 (
    input  wire e0,
    input  wire e1,
    input  wire sel,
    output wire q
);
    assign q = (~sel & e0) | (sel & e1);
endmodule

// ============================================================================
// 2. SUMADOR COMPLETO DE 1 BIT Y 4 BITS
// ============================================================================
module full_adder_1bit (
    input  wire a,
    input  wire b,
    input  wire cin,
    output wire s,
    output wire cout
);
    assign s    = a ^ b ^ cin;
    assign cout = (a & b) | ((a ^ b) & cin);
endmodule

module full_adder_4bit (
    input  wire [3:0] a,
    input  wire [3:0] b,
    input  wire       cin,
    output wire [3:0] s,
    output wire       cout
);
    wire c1, c2, c3;

    full_adder_1bit fa0 (.a(a[0]), .b(b[0]), .cin(cin), .s(s[0]), .cout(c1));
    full_adder_1bit fa1 (.a(a[1]), .b(b[1]), .cin(c1),  .s(s[1]), .cout(c2));
    full_adder_1bit fa2 (.a(a[2]), .b(b[2]), .cin(c2),  .s(s[2]), .cout(c3));
    full_adder_1bit fa3 (.a(a[3]), .b(b[3]), .cin(c3),  .s(s[3]), .cout(cout));
endmodule

// ============================================================================
// 3. RESTADOR COMPLETO DE 1 BIT Y 4 BITS
// ============================================================================
module full_subtractor_1bit (
    input  wire a,
    input  wire b,
    input  wire bin,
    output wire d,
    output wire bout
);
    assign d    = a ^ b ^ bin;
    assign bout = (~a & b) | (bin & (a ~^ b));
endmodule

module full_subtractor_4bit (
    input  wire [3:0] a,
    input  wire [3:0] b,
    input  wire       bin,
    output wire [3:0] d,
    output wire       bout
);
    wire b1, b2, b3;

    full_subtractor_1bit fs0 (.a(a[0]), .b(b[0]), .bin(bin), .d(d[0]), .bout(b1));
    full_subtractor_1bit fs1 (.a(a[1]), .b(b[1]), .bin(b1),  .d(d[1]), .bout(b2));
    full_subtractor_1bit fs2 (.a(a[2]), .b(b[2]), .bin(b2),  .d(d[2]), .bout(b3));
    full_subtractor_1bit fs3 (.a(a[3]), .b(b[3]), .bin(b3),  .d(d[3]), .bout(bout));
endmodule

// ============================================================================
// 4. MULTIPLICADOR DE 4x4 BITS (Salida de 8 bits)
// ============================================================================
module multiplier_4bit (
    input  wire [3:0] a,
    input  wire [3:0] b,
    output wire [7:0] p
);
    wire [3:0] pp0, pp1, pp2, pp3;
    wire [3:0] s1, s2, s3;
    wire       c1, c2, c3;

    assign pp0 = a & {4{b[0]}};
    assign pp1 = a & {4{b[1]}};
    assign pp2 = a & {4{b[2]}};
    assign pp3 = a & {4{b[3]}};

    full_adder_4bit fa_stage1 (
        .a({1'b0, pp0[3:1]}), .b(pp1), .cin(1'b0), .s(s1), .cout(c1)
    );
    full_adder_4bit fa_stage2 (
        .a({c1, s1[3:1]}),    .b(pp2), .cin(1'b0), .s(s2), .cout(c2)
    );
    full_adder_4bit fa_stage3 (
        .a({c2, s2[3:1]}),    .b(pp3), .cin(1'b0), .s(s3), .cout(c3)
    );

    assign p = {c3, s3, s2[0], s1[0], pp0[0]};
endmodule

// ============================================================================
// 5. DIVISOR ARITMÉTICO DE 2 BITS (Celda CAS + Arreglo)
// ============================================================================
module cas_cell (
    input  wire x,
    input  wire y,
    input  wire bin,
    input  wire ctrl,
    output wire d,
    output wire bout
);
    wire diff;
    assign diff = x ^ y ^ bin;
    assign bout = (~x & y) | (~x & bin) | (y & bin);
    assign d    = ctrl ? diff : x;
endmodule

module divider_2bit (
    input  wire [1:0] a,
    input  wire [1:0] b,
    output wire [1:0] q,
    output wire [1:0] r,
    output wire       err
);
    wire bout1, bout2, bout3, bout4;
    wire p0, dummy_msb;

    assign err  = ~(b[1] | b[0]);
    assign q[1] = ~bout2;

    cas_cell etapa1_lsb (.x(a[1]), .y(b[0]), .bin(1'b0),  .ctrl(q[1]), .d(p0),        .bout(bout1));
    cas_cell etapa1_msb (.x(1'b0), .y(b[1]), .bin(bout1), .ctrl(q[1]), .d(dummy_msb), .bout(bout2));

    assign q[0] = ~bout4;

    cas_cell etapa2_lsb (.x(a[0]), .y(b[0]), .bin(1'b0),  .ctrl(q[0]), .d(r[0]),      .bout(bout3));
    cas_cell etapa2_msb (.x(p0),   .y(b[1]), .bin(bout3), .ctrl(q[0]), .d(r[1]),      .bout(bout4));
endmodule

// ============================================================================
// 6. UNIDAD LÓGICA DE 4 BITS (AND, OR, NAND, NOR)
// ============================================================================
module logic_unit_4bit (
    input  wire [3:0] a,
    input  wire [3:0] b,
    output wire [3:0] op_and,
    output wire [3:0] op_or,
    output wire [3:0] op_nand,
    output wire [3:0] op_nor
);
    assign op_and  = a & b;
    assign op_or   = a | b;
    assign op_nand = ~(a & b);
    assign op_nor  = ~(a | b);
endmodule

// ============================================================================
// 7. MULTIPLEXOR ESTRUCTURAL DE 8 CANALES x 8 BITS
// ============================================================================
module mux_alu_8bit (
    input  wire [7:0] in_sum,
    input  wire [7:0] in_sub,
    input  wire [7:0] in_mul,
    input  wire [7:0] in_div,
    input  wire [7:0] in_and,
    input  wire [7:0] in_or,
    input  wire [7:0] in_nand,
    input  wire [7:0] in_nor,
    input  wire       m,
    input  wire [1:0] s,
    output wire [7:0] y
);
    genvar i;
    generate
        for (i = 0; i < 8; i = i + 1) begin : mux_bit_slice
            wire e1_0, e1_1, e1_2, e1_3;
            wire e2_0, e2_1;

            mux_2to1 m_s0_0 (.e0(in_sum[i]),  .e1(in_sub[i]),  .sel(s[0]), .q(e1_0));
            mux_2to1 m_s0_1 (.e0(in_mul[i]),  .e1(in_div[i]),  .sel(s[0]), .q(e1_1));
            mux_2to1 m_s0_2 (.e0(in_and[i]),  .e1(in_or[i]),   .sel(s[0]), .q(e1_2));
            mux_2to1 m_s0_3 (.e0(in_nand[i]), .e1(in_nor[i]),  .sel(s[0]), .q(e1_3));

            mux_2to1 m_s1_0 (.e0(e1_0), .e1(e1_1), .sel(s[1]), .q(e2_0));
            mux_2to1 m_s1_1 (.e0(e1_2), .e1(e1_3), .sel(s[1]), .q(e2_1));

            mux_2to1 m_mode (.e0(e2_0), .e1(e2_1), .sel(m),    .q(y[i]));
        end
    endgenerate
endmodule

// ============================================================================
// 8. MÓDULO PRINCIPAL TINY TAPEOUT: tt_um_alu_top
// ============================================================================
module tt_um_alu_top (
    input  wire [7:0] ui_in,    // Entradas dedicadas (A = ui_in[3:0], B = ui_in[7:4])
    output wire [7:0] uo_out,   // Salidas dedicadas (Resultado Y[7:0])
    input  wire [7:0] uio_in,   // Entradas bidireccionales (Selectores: M, S[1:0])
    output wire [7:0] uio_out,  // Salidas bidireccionales (Banderas de estado)
    output wire [7:0] uio_oe,   // Habilitación de salida bidireccional
    input  wire       ena,      // Habilitación del diseño
    input  wire       clk,      // Reloj del sistema
    input  wire       rst_n     // Reset activo en bajo
);

    wire [3:0] A = ui_in[3:0];
    wire [3:0] B = ui_in[7:4];
    wire [1:0] S = uio_in[1:0];
    wire       M = uio_in[2];

    wire [3:0] res_sum;
    wire       cout_sum;

    wire [3:0] res_sub;
    wire       bout_sub;

    wire [7:0] res_mul;

    wire [1:0] res_div_q;
    wire [1:0] res_div_r;
    wire       err_div;

    wire [3:0] res_and;
    wire [3:0] res_or;
    wire [3:0] res_nand;
    wire [3:0] res_nor;

    wire [7:0] bus_sum  = {3'b000, cout_sum, res_sum};
    wire [7:0] bus_sub  = {3'b000, bout_sub, res_sub};
    wire [7:0] bus_mul  = res_mul;
    wire [7:0] bus_div  = {2'b00, res_div_r, 2'b00, res_div_q};

    wire [7:0] bus_and  = {4'b0000, res_and};
    wire [7:0] bus_or   = {4'b0000, res_or};
    wire [7:0] bus_nand = {4'b0000, res_nand};
    wire [7:0] bus_nor  = {4'b0000, res_nor};

    full_adder_4bit u_sum (
        .a(A), .b(B), .cin(1'b0), .s(res_sum), .cout(cout_sum)
    );

    full_subtractor_4bit u_sub (
        .a(A), .b(B), .bin(1'b0), .d(res_sub), .bout(bout_sub)
    );

    multiplier_4bit u_mul (
        .a(A), .b(B), .p(res_mul)
    );

    divider_2bit u_div (
        .a(A[1:0]), .b(B[1:0]), .q(res_div_q), .r(res_div_r), .err(err_div)
    );

    logic_unit_4bit u_logic (
        .a(A), .b(B),
        .op_and(res_and), .op_or(res_or), .op_nand(res_nand), .op_nor(res_nor)
    );

    mux_alu_8bit u_mux (
        .in_sum(bus_sum),   .in_sub(bus_sub), .in_mul(bus_mul),   .in_div(bus_div),
        .in_and(bus_and),   .in_or(bus_or),   .in_nand(bus_nand), .in_nor(bus_nor),
        .m(M), .s(S), .y(uo_out)
    );

    assign uio_oe  = 8'b1111_1000;
    assign uio_out = {2'b00, err_div, bout_sub, cout_sum, 3'b000};

    wire _unused = &{ena, clk, rst_n, uio_in[7:3], res_div_r, 1'b0};

endmodule
