# Запуск: в ModelSim  cd <проект>/sim ;  do run_spi_rx.do
quit -sim
vlib work
vlog ../rtl/spi/spi_rx.v ../tb/tb_spi_rx.v
vsim -voptargs=+acc work.tb_spi_rx
add wave -r /tb_spi_rx/*
run -all
wave zoom full
