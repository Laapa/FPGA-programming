# Запуск: в ModelSim  cd <проект>/sim ;  do run_tb_intl.do
quit -sim
vlib work
vlog ../rtl/interlock/intl.v ../tb/tb_intl.v
vsim -voptargs=+acc work.tb_intl
add wave /tb_intl/clk_i /tb_intl/rst_i
add wave -radix binary /tb_intl/gen_on /tb_intl/link_ok /tb_intl/intl_rst
add wave -radix binary /tb_intl/data_i /tb_intl/data_mask
add wave -radix unsigned /tb_intl/dut/state
add wave /tb_intl/rdy
add wave -radix binary /tb_intl/data_flt
run -all
wave zoom full
