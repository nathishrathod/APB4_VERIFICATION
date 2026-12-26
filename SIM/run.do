cd [file dirname [info script]]
if {[file exists work]} {vdel -all}
vlib work
vlog -sv +incdir+../TB ../RTL/apb4_if.sv ../RTL/apb4_master.sv ../RTL/apb4_slave.sv ../TB/apb4_pkg.sv ../TB/apb4_assertions.sv ../TB/top.sv
vsim -voptargs=+acc work.top
add wave -divider USER
add wave /top/bus/PCLK /top/bus/PRESETn /top/bus/cmd_* /top/bus/rsp_*
add wave -divider APB
add wave /top/bus/P*
add wave -divider INSIDE
add wave /top/u_master/state /top/u_slave/regs /top/u_slave/wait_cnt
run -all
