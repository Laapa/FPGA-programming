# Запуск: в ModelSim  cd <проект>/sim ;  do run_shift_reg.do
quit -sim
vlib work
vlog ../rtl/common/shift_reg.v ../tb/tb_shift_reg.v
vsim -voptargs=+acc work.tb_shift_reg
add wave -r /tb_shift_reg/*
run -all
wave zoom full
