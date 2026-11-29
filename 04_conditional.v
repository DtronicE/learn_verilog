// Demonstrates equivalent if/else and ternary implementations of a 2:1 mux.
module conditional_example (
    input  wire       enable,
    input  wire [7:0] input_value,
    output reg  [7:0] selected_value,
    output wire [7:0] ternary_value
);
    // Assign a value on every path so this combinational block does not infer a latch.
    always @* begin
        if (enable) begin
            selected_value = input_value;
        end else begin
            selected_value = 8'h00;
        end
    end

    // This continuous assignment has the same behavior as the if/else above.
    assign ternary_value = enable ? input_value : 8'h00;
endmodule
