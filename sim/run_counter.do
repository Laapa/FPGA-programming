# Запуск: в ModelSim  cd <проект>/sim ;  do run_counter.do
quit -sim
vlib work
vlog ../rtl/common/counter.v ../tb/tb_counter.v
vsim -voptargs=+acc work.tb_counter
add wave -r /tb_counter/*
run -all
wave zoom full
