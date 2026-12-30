`default_nettype none
// M7b: finite FP16 x FP16 + FP32 -> FP32 MAC.
// Supports finite normal FP16 operands and finite normal/zero FP32 accumulator.
// FP16 subnormals, infinities and NaNs, and FP32 subnormals/NaN/Inf are flagged invalid.
// Round-to-nearest-even; underflow flushes to signed zero.
module atlas_m7b_fp16_mac (
 input logic clk, rst_n,
 input logic valid_in,
 input logic [15:0] a_fp16, b_fp16,
 input logic [31:0] acc_fp32,
 output logic valid_out,
 output logic [31:0] result_fp32,
 output logic invalid
);
 logic [31:0] result_comb;
 logic invalid_comb;
 logic signed [63:0] sum_scaled, term_a, term_p;
 logic [63:0] abs_sum, sig_ext, rounded;
 integer ea, eb, ec, ep, common_exp, shift_a, shift_p, msb, shift_r, exp_out;
 logic sign_a, sign_b, sign_c, sign_p, sign_out;
 logic [4:0] exp_a, exp_b;
 logic [7:0] exp_c, exp_result;
 logic [10:0] mant_a, mant_b;
 logic [23:0] mant_c;
 logic [21:0] mant_p;
 logic guard_bit, sticky_bit, round_bit;
 integer i;

 always_comb begin
  result_comb=0; invalid_comb=0; sum_scaled=0; term_a=0; term_p=0;
  abs_sum=0; sig_ext=0; rounded=0;
  ea=0; eb=0; ec=0; ep=0; common_exp=0;
  shift_a=0; shift_p=0; msb=0; shift_r=0; exp_out=0;
  sign_a=a_fp16[15]; sign_b=b_fp16[15]; sign_c=acc_fp32[31];
  sign_p=sign_a ^ sign_b; sign_out=0; exp_result=0;
  exp_a=a_fp16[14:10]; exp_b=b_fp16[14:10]; exp_c=acc_fp32[30:23];
  mant_a={1'b1,a_fp16[9:0]}; mant_b={1'b1,b_fp16[9:0]};
  mant_c={1'b1,acc_fp32[22:0]}; mant_p=mant_a*mant_b;
  ea=$signed({1'b0,exp_a})-15;
  eb=$signed({1'b0,exp_b})-15;
  ec=$signed({1'b0,exp_c})-127;
  ep=ea+eb-20;
  if ((exp_a==0 && a_fp16[9:0]!=0) || (exp_b==0 && b_fp16[9:0]!=0) ||
      exp_a==31 || exp_b==31 || exp_c==255 ||
      (exp_c==0 && acc_fp32[22:0]!=0)) begin
   invalid_comb=1;
  end else if ((exp_a==0 && a_fp16[9:0]==0) || (exp_b==0 && b_fp16[9:0]==0)) begin
   result_comb=acc_fp32;
  end else begin
   common_exp=(exp_c==0 ? ep : (ep<ec-23 ? ep : ec-23));
   shift_p=ep-common_exp;
   shift_a=(exp_c==0 ? 0 : (ec-23)-common_exp);
   if (shift_p>40 || shift_a>40) begin
    if (shift_p>40) begin
     term_p=0;
     term_a=(exp_c==0 || shift_a>40) ? 64'sd0 : ($signed({40'd0,mant_c}) <<< shift_a);
    end else begin
     term_a=0;
     term_p=$signed({42'd0,mant_p}) <<< shift_p;
    end
   end else begin
    term_p=$signed({42'd0,mant_p}) <<< shift_p;
    term_a=(exp_c==0) ? 64'sd0 : ($signed({40'd0,mant_c}) <<< shift_a);
   end
   if (sign_p) term_p=-term_p;
   if (sign_c) term_a=-term_a;
   sum_scaled=term_p+term_a;
   if (sum_scaled==0) result_comb=0;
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
    end else rounded=abs_sum << (-shift_r);
    if (rounded[24]) begin rounded=rounded>>1; exp_out=exp_out+1; end
    if (exp_out>127) result_comb={sign_out,8'hff,23'h0};
    else if (exp_out < -126) result_comb={sign_out,31'h0};
    else begin exp_result=exp_out+127; result_comb={sign_out,exp_result,rounded[22:0]}; end
   end
  end
 end

 always_ff @(posedge clk) begin
  if (!rst_n) begin valid_out<=0; result_fp32<=0; invalid<=0; end
  else begin
   valid_out<=valid_in;
   if (valid_in) begin result_fp32<=result_comb; invalid<=invalid_comb; end
   else invalid<=0;
  end
 end
endmodule
`default_nettype wire
