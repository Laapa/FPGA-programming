# Запуск: в ModelSim  cd <проект>/sim ;  do run_watchdog.do
quit -sim
vlib work
vlog ../rtl/common/watchdog.v ../tb/tb_watchdog.v
vsim -voptargs=+acc work.tb_watchdog
add wave -r /tb_watchdog/*
run -all
wave zoom full
