module morsecodetransmitter(SW, CLOCK_50, KEY, LEDR);

	input  [2:0] SW;
	input  [1:0] KEY;
	input        CLOCK_50;
	output [0:0] LEDR;

	wire [3:0] represents;
	wire [2:0] Length;
	wire       halfsecond;
	// wire    Clock;           
	wire [3:0] Q;
	wire       Enable;             // driven by FSM, feeds shifter & counter
	wire       Z;

	morseCode_Letter  U1(SW[2:0], represents);
	morseCode_Length  U2(SW[2:0], Length);
	halfsecond_counter U3(CLOCK_50, KEY[0], halfsecond);

	shiftregister U4(represents, KEY[1], 1'b0, CLOCK_50, Q, Enable);
	downCounter   U5(KEY[1], Enable, CLOCK_50, Z, Length);

	// NOTE: last port is FSM output 'E' — we wire it to local 'Enable'
	FSM            U6(KEY[1], KEY[0], halfsecond, Q[3], Z, CLOCK_50, LEDR[0], Enable); // Q[3] == bo

endmodule


module morseCode_Letter(SW, represents);
	input  [2:0] SW;
	output reg [3:0] represents;

	parameter A = 3'b000, B = 3'b001, C = 3'b010, D = 3'b011,
	          E = 3'b100, F = 3'b101, G = 3'b110, H = 3'b111;

	always @(*) 
		case (SW)
			A: represents = 4'b0100;  // .-
			B: represents = 4'b1000;  // -...
			C: represents = 4'b1010;  // -.-.
			D: represents = 4'b1000;  // -..
			E: represents = 4'b0000;  // .
			F: represents = 4'b0010;  // ..-.
			G: represents = 4'b1100;  // --.
			H: represents = 4'b0000;  // ....
			default: represents = 4'b0000;
		endcase
endmodule


module morseCode_Length(SW, Length);
	input  [2:0] SW;
	output reg [2:0] Length;

	parameter A = 3'b000, B = 3'b001, C = 3'b010, D = 3'b011,
	          E = 3'b100, F = 3'b101, G = 3'b110, H = 3'b111;

	always @(*) 
		case (SW)
			A: Length = 3'b010; // 2
			B: Length = 3'b100; // 4
			C: Length = 3'b100; // 4
			D: Length = 3'b011; // 3
			E: Length = 3'b001; // 1
			F: Length = 3'b100; // 4
			G: Length = 3'b011; // 3
			H: Length = 3'b100; // 4
			default: Length = 3'b000;
		endcase
endmodule


// NOTE: fixed illegal port name in header (can't use KEY[0] there). Kept positional map at instantiation.
module halfsecond_counter(CLOCK_50, Resetn, halfsecond);
	input        CLOCK_50;
	input        Resetn;     // active-low reset (KEY[0])
	output reg   halfsecond;

	reg [25:0] clock_counter;

	always @(posedge CLOCK_50) begin
		if (Resetn == 1'b0) begin
			clock_counter <= 26'b0;
			halfsecond    <= 1'b0;
		end else begin
			if (clock_counter == 26'd25_000_000 - 1) begin
				clock_counter <= 26'b0;
				halfsecond    <= 1'b1;    // one-cycle pulse every 0.5 s
			end else begin
				clock_counter <= clock_counter + 26'd1;
				halfsecond    <= 1'b0;
			end
		end
	end
endmodule


module shiftregister(Represents, L, W, Clock, Q, Enable);
	input  [3:0] Represents;  // want to go right to left
	input        L, W, Clock; // L is KEY[1]
	input        Enable;
	output reg [3:0] Q;       // shift register output

	always @ (posedge Clock) begin
		if (L == 1'b0) begin
			// load the flipflops with Represents, note 0 means key is pressed
			Q <= Represents;
		end
		else if (Enable == 1'b1) begin
			// When Enable = 1, we shift through
			Q[0] <= W;
			Q[1] <= Q[0];
			Q[2] <= Q[1];
			Q[3] <= Q[2];
		end
	end
endmodule


// L is KEY[1]   // when Enable 1 we decrement
module downCounter(L, Enable, Clock, z, length);
	input  [2:0] length;   // Length input from the morseCode_Length module
	input        L, Enable, Clock;
	output       z;

	reg [2:0] length_counter;

	// NOTE: synchronous to Clock (not posedge Enable) to avoid using Enable as a clock
	always @(posedge Clock) begin
		if (L == 1'b0) begin
			// Load the counter with the length when KEY1 pressed
			length_counter <= length;
		end
		else if (Enable == 1'b1) begin
			length_counter <= (length_counter - 3'b001);
		end
	end

	// z = 1 when the counter reaches 1 (matches your original semantics)
	assign z = (length_counter == 3'b001);

endmodule


module FSM(L, Resetn, half_sec_enable, bo, z, Clock, LEDR, E);
	input  L;
	input  Resetn;
	input  bo;
	input  z;                 // when its done finished
	input  half_sec_enable;
	input  Clock;
	output LEDR;
	output E;

	reg [2:0] y, Y_D; // y = current state, Y_D = next state

	parameter A = 3'b000,
	          B = 3'b001,
	          Dot = 3'b010,
	          Dash = 3'b011,
	          Dash2 = 3'b100,
	          Dash3 = 3'b101,
	          unknownstate = 3'b110;

	// next-state logic
	always @(*) begin
		case (y)
			A: begin
				if (L == 1'b0)        Y_D = B;   // L = KEY1 (active-low)
				else                  Y_D = A;
			end

			B: begin
				if (half_sec_enable & ~bo) Y_D = Dot;
				else if (half_sec_enable & bo) Y_D = Dash;
				else                          Y_D = B;
			end

			Dot: begin
				if (half_sec_enable)  Y_D = unknownstate;
				else                  Y_D = Dot;
			end

			Dash: begin
				if (half_sec_enable)  Y_D = Dash2;
				else                  Y_D = Dash;
			end

			Dash2: begin
				if (half_sec_enable)  Y_D = Dash3;
				else                  Y_D = Dash2;
			end

			Dash3: begin
				if (half_sec_enable)  Y_D = unknownstate;
				else                  Y_D = Dash3;
			end

			unknownstate: begin
				if (half_sec_enable & (z == 1'b1)) Y_D = A; // if finished goes A reset
				else if (half_sec_enable & (z == 1'b0)) Y_D = B; // if not finished goes to B
				else                                  Y_D = unknownstate;
			end

			default: Y_D = A;
		endcase
	end

	// state flip-flops
	always @(posedge Clock) begin
		if (!Resetn)
			y <= A;
		else
			y <= Y_D;
	end

	// outputs
	assign LEDR = (y == Dot) | (y == Dash) | (y == Dash2) | (y == Dash3);
	assign E    = (y == unknownstate); // enable shift/decrement only in the gap

endmodule
