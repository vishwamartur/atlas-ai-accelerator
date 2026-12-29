`default_nettype none
// M7a: BF16 x BF16 + FP32 -> FP32, round-to-nearest-even.
// Supports finite normal BF16 operands and finite normal/zero FP32 accumulator.
// NaN, infinity and subnormal inputs are flagged invalid.
module atlas_m7a_bf16_mac (
 input logic clk, rst_n,
 input logic valid_in,
 input logic [15:0] a_bf16, b_bf16,
 input logic [31:0] acc_fp32,
 output logic valid_out,
 output logic [31:0] result_fp32,
 output logic invalid
);
 logic [31:0] result_comb;
 logic invalid_comb;
 logic signed [63:0] sum_scaled;
 logic signed [63:0] term_a, term_p;
 logic [63:0] abs_sum, sig_ext, rounded;
 integer ea, eb, ec, ep, common_exp, shift_a, shift_p, msb, shift_r, exp_out;
 logic sign_a, sign_b, sign_c, sign_p, sign_out;
 logic [7:0] exp_a, exp_b, exp_c;
 logic [7:0] mant_a, mant_b;
 logic [23:0] mant_c;
 logic [15:0] mant_p;
 logic guard_bit, sticky_bit, round_bit;
 logic [7:0] exp_result;
 integer i;

 always_comb begin
  result_comb=32'h00000000;
  invalid_comb=0;
  sum_scaled=0; term_a=0; term_p=0; abs_sum=0; sig_ext=0; rounded=0;
  ea=0; eb=0; ec=0; ep=0; common_exp=0;
  shift_a=0; shift_p=0; msb=0; shift_r=0; exp_out=0;
  sign_a=a_bf16[15]; sign_b=b_bf16[15]; sign_c=acc_fp32[31];
  sign_p=sign_a ^ sign_b; sign_out=0; exp_result=0;
  exp_a=a_bf16[14:7]; exp_b=b_bf16[14:7]; exp_c=acc_fp32[30:23];
  mant_a={1'b1,a_bf16[6:0]}; mant_b={1'b1,b_bf16[6:0]};
  mant_c={1'b1,acc_fp32[22:0]}; mant_p=mant_a*mant_b;
  ea=$signed({1'b0,exp_a})-127;
  eb=$signed({1'b0,exp_b})-127;
  ec=$signed({1'b0,exp_c})-127;
  ep=ea+eb-14;
  if ((exp_a==0 && a_bf16[6:0]!=0) || (exp_b==0 && b_bf16[6:0]!=0) ||
      exp_a==255 || exp_b==255 ||
      (exp_c==255) || (exp_c==0 && acc_fp32[22:0]!=0)) begin
   invalid_comb=1;
  end else if ((exp_a==0 && a_bf16[6:0]==0) || (exp_b==0 && b_bf16[6:0]==0)) begin
   result_comb=acc_fp32;
  end else begin
   // Express both signed significands at the smaller binary scale.
   common_exp=(exp_c==0 ? ep : (ep<ec-23 ? ep : ec-23));
   shift_p=ep-common_exp;
   shift_a=(exp_c==0 ? 0 : (ec-23)-common_exp);
   if (shift_p>40 || shift_a>40) begin
    // The smaller term is below the 64-bit alignment window.
    if (shift_p>40) begin
     term_p=0;
     term_a=(exp_c==0) ? 64'sd0 : ($signed({1'b0,mant_c}) <<< ((shift_a>38)?38:shift_a));
    end else begin
     term_a=0;
     term_p=$signed({1'b0,mant_p}) <<< ((shift_p>40)?40:shift_p);
    end
   end else begin
    term_p=$signed({1'b0,mant_p}) <<< shift_p;
    term_a=(exp_c==0) ? 64'sd0 : ($signed({1'b0,mant_c}) <<< shift_a);
   end
   if (sign_p) term_p=-term_p;
   if (sign_c) term_a=-term_a;
   sum_scaled=term_p+term_a;
   if (sum_scaled==0) result_comb=32'h00000000;
   else begin
    sign_out=sum_scaled<0;
    abs_sum=sign_out ? -sum_scaled : sum_scaled;
    for (i=0;i<64;i=i+1) if (abs_sum[i]) msb=i;
    exp_out=common_exp+msb;
    shift_r=msb-23;
    if (shift_r>0) begin
     sig_ext=abs_sum >> shift_r;
     guard_bit=abs_sum[shift_r-1];
     sticky_bit=0;
     for (i=0;i<64;i=i+1)
      if (i<shift_r-1 && abs_sum[i]) sticky_bit=1;
     round_bit=sig_ext[0];
     rounded=sig_ext + ((guard_bit && (sticky_bit || round_bit)) ? 1 : 0);
    end else begin
     rounded=abs_sum << (-shift_r);
    end
    if (rounded[24]) begin rounded=rounded>>1; exp_out=exp_out+1; end
    if (exp_out>127) result_comb={sign_out,8'hff,23'h0};
    else if (exp_out < -126) result_comb={sign_out,31'h0};
    else begin exp_result=exp_out+127; result_comb={sign_out,exp_result,rounded[22:0]}; end
   end
  end
 end

 always_ff @(posedge clk) begin
  if (!rst_n) begin
   valid_out<=0; result_fp32<=0; invalid<=0;
  end else begin
   valid_out<=valid_in;
   if (valid_in) begin result_fp32<=result_comb; invalid<=invalid_comb; end
   else invalid<=0;
  end
 end
endmodule
`default_nettype wire
