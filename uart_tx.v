module uart_tx(
    input clk,
    input reset_n,
    input [7:0] data_byte,
    input send_en,
    input [2:0] baud_set,
    
    output reg uart_tx,
    output reg tx_done,
    output reg uart_state,
    output wire led         // Cổng LED mới
);

    wire reset = ~reset_n;
    localparam START_BIT = 1'b0;
    localparam STOP_BIT = 1'b1;
    
    reg bps_clk;
    reg [15:0] div_cnt;
    reg [15:0] bps_DR;
    reg [3:0] bps_cnt;
    reg [7:0] data_byte_reg;

    // Gán trạng thái truyền ra LED (khi đang truyền thì LED sáng)
    assign led = uart_state;

    // Trạng thái hệ thống
    always@(posedge clk or posedge reset)
    if(reset)
        uart_state <= 1'b0;
    else if(send_en)
        uart_state <= 1'b1;
    else if(bps_cnt == 4'd11)
        uart_state <= 1'b0;
    else
        uart_state <= uart_state;
    
    // Lưu dữ liệu vào thanh ghi
    always@(posedge clk or posedge reset)
    if(reset)
        data_byte_reg <= 8'd0;
    else if(send_en)
        data_byte_reg <= data_byte;
    else
        data_byte_reg <= data_byte_reg;
    
    // Thiết lập bộ chia baud rate
    always@(posedge clk or posedge reset)
    if(reset)
        bps_DR <= 16'd5207;
    else begin
        case(baud_set)
            0:bps_DR <= 16'd5207;
            1:bps_DR <= 16'd2603;
            2:bps_DR <= 16'd1301;
            3:bps_DR <= 16'd867;
            4:bps_DR <= 16'd433;
            default:bps_DR <= 16'd5207;
        endcase
    end
    
    // Bộ đếm chia tần số
    always@(posedge clk or posedge reset)
    if(reset)
        div_cnt <= 16'd0;
    else if(uart_state) begin
        if(div_cnt == bps_DR)
            div_cnt <= 16'd0;
        else
            div_cnt <= div_cnt + 1'b1;
    end
    else
        div_cnt <= 16'd0;
    
    // Tạo xung clock baud rate
    always@(posedge clk or posedge reset)
    if(reset)
        bps_clk <= 1'b0;
    else if(div_cnt == 16'd1)
        bps_clk <= 1'b1;
    else
        bps_clk <= 1'b0;
    
    // Bộ đếm bit (11 bits cho 1 khung UART)
    always@(posedge clk or posedge reset)
    if(reset)
        bps_cnt <= 4'd0;
    else if(bps_cnt == 4'd11)
        bps_cnt <= 4'd0;
    else if(bps_clk)
        bps_cnt <= bps_cnt + 1'b1;
    else
        bps_cnt <= bps_cnt;
        
    // Báo hiệu đã gửi xong 1 byte
    always@(posedge clk or posedge reset)
    if(reset)
        tx_done <= 1'b0;
    else if(bps_cnt == 4'd11)
        tx_done <= 1'b1;
    else
        tx_done <= 1'b0;
        
    // Logic dịch bit ra chân TX
    always@(posedge clk or posedge reset)
    if(reset)
        uart_tx <= 1'b1;
    else begin
        case(bps_cnt)
            0:uart_tx <= 1'b1;
            1:uart_tx <= START_BIT;
            2:uart_tx <= data_byte_reg[0];
            3:uart_tx <= data_byte_reg[1];
            4:uart_tx <= data_byte_reg[2];
            5:uart_tx <= data_byte_reg[3];
            6:uart_tx <= data_byte_reg[4];
            7:uart_tx <= data_byte_reg[5];
            8:uart_tx <= data_byte_reg[6];
            9:uart_tx <= data_byte_reg[7];
            10:uart_tx <= STOP_BIT;
            default:uart_tx <= 1'b1;
        endcase
    end

endmodule
