onerror {resume}
quietly virtual function -install :tb_top:dut -env :tb_top:dut { &{PRDATA[31], PRDATA[30], PRDATA[29], PRDATA[28], PRDATA[27], PRDATA[26], PRDATA[25], PRDATA[24], PRDATA[23], PRDATA[22], PRDATA[21], PRDATA[20], PRDATA[19], PRDATA[18], PRDATA[17], PRDATA[16]}} top_bits
quietly virtual function -install :tb_top:dut -env :tb_top:dut { &{PRDATA[15], PRDATA[14], PRDATA[13], PRDATA[12], PRDATA[11], PRDATA[10], PRDATA[9],  PRDATA[8],  PRDATA[7],  PRDATA[6],  PRDATA[5],  PRDATA[4],  PRDATA[3],  PRDATA[2],  PRDATA[1],  PRDATA[0]}} bot_bits
quietly virtual signal -install :tb_top:dut:convolver:sram:DUT_ST_SPHS_2048x32m8_mem2015 { :tb_top:dut:convolver:sram:DUT_ST_SPHS_2048x32m8_mem2015:Q[31:16]} Q_top_bits
quietly virtual signal -install :tb_top:dut:convolver:sram:DUT_ST_SPHS_2048x32m8_mem2015 { :tb_top:dut:convolver:sram:DUT_ST_SPHS_2048x32m8_mem2015:Q[15:0]} Q_bot_bits
quietly WaveActivateNextPane {} 0
add wave -noupdate -color Red :tb_top:dut:HCLK
add wave -noupdate -color {Medium Slate Blue} :tb_top:dut:HRESETn
add wave -noupdate -color {Medium Sea Green} :tb_top:dut:convolver:fsm:curr_state
add wave -noupdate -group others :tb_top:dut:PWRITE
add wave -noupdate -group others :tb_top:dut:PSEL
add wave -noupdate -group others :tb_top:dut:PENABLE
add wave -noupdate -group others -color Gray60 -radix hexadecimal -childformat {{{:tb_top:dut:PADDR[11]} -radix hexadecimal} {{:tb_top:dut:PADDR[10]} -radix hexadecimal} {{:tb_top:dut:PADDR[9]} -radix hexadecimal} {{:tb_top:dut:PADDR[8]} -radix hexadecimal} {{:tb_top:dut:PADDR[7]} -radix hexadecimal} {{:tb_top:dut:PADDR[6]} -radix hexadecimal} {{:tb_top:dut:PADDR[5]} -radix hexadecimal} {{:tb_top:dut:PADDR[4]} -radix hexadecimal} {{:tb_top:dut:PADDR[3]} -radix hexadecimal} {{:tb_top:dut:PADDR[2]} -radix hexadecimal} {{:tb_top:dut:PADDR[1]} -radix hexadecimal} {{:tb_top:dut:PADDR[0]} -radix hexadecimal}} -subitemconfig {{:tb_top:dut:PADDR[11]} {-color Gray60 -height 19 -radix hexadecimal} {:tb_top:dut:PADDR[10]} {-color Gray60 -height 19 -radix hexadecimal} {:tb_top:dut:PADDR[9]} {-color Gray60 -height 19 -radix hexadecimal} {:tb_top:dut:PADDR[8]} {-color Gray60 -height 19 -radix hexadecimal} {:tb_top:dut:PADDR[7]} {-color Gray60 -height 19 -radix hexadecimal} {:tb_top:dut:PADDR[6]} {-color Gray60 -height 19 -radix hexadecimal} {:tb_top:dut:PADDR[5]} {-color Gray60 -height 19 -radix hexadecimal} {:tb_top:dut:PADDR[4]} {-color Gray60 -height 19 -radix hexadecimal} {:tb_top:dut:PADDR[3]} {-color Gray60 -height 19 -radix hexadecimal} {:tb_top:dut:PADDR[2]} {-color Gray60 -height 19 -radix hexadecimal} {:tb_top:dut:PADDR[1]} {-color Gray60 -height 19 -radix hexadecimal} {:tb_top:dut:PADDR[0]} {-color Gray60 -height 19 -radix hexadecimal}} :tb_top:dut:PADDR
add wave -noupdate -group others -group write_data -color Pink -radix hexadecimal :tb_top:dut:PWDATA
add wave -noupdate -group others -color {Violet Red} -label convolver_addr :tb_top:dut:convolver:address
add wave -noupdate -group others -group {Read Data} -color Gray60 -radix unsigned :tb_top:dut:top_bits
add wave -noupdate -group others -group {Read Data} -color {Orange Red} :tb_top:dut:bot_bits
add wave -noupdate -group others -group {Read Data} :tb_top:dut:PRDATA
add wave -noupdate -expand -group sram :tb_top:dut:convolver:sram:DUT_ST_SPHS_2048x32m8_mem2015:WEN
add wave -noupdate -expand -group sram -radix unsigned :tb_top:dut:convolver:sram:DUT_ST_SPHS_2048x32m8_mem2015:A
add wave -noupdate -expand -group sram -radix unsigned :tb_top:dut:convolver:sram:DUT_ST_SPHS_2048x32m8_mem2015:D
add wave -noupdate -expand -group sram -color {Orange Red} -radix unsigned :tb_top:dut:convolver:sram:DUT_ST_SPHS_2048x32m8_mem2015:Q_top_bits
add wave -noupdate -expand -group sram -color {Orange Red} -radix unsigned :tb_top:dut:convolver:sram:DUT_ST_SPHS_2048x32m8_mem2015:Q_bot_bits
add wave -noupdate -expand -group sram :tb_top:dut:convolver:sram:DUT_ST_SPHS_2048x32m8_mem2015:Q
add wave -noupdate -group SRAM_verification -color Red :tb_top:dut_sram:DUT_ST_SPHS_2048x32m8_mem2015:CK
add wave -noupdate -group SRAM_verification -color {Medium Violet Red} :tb_top:dut_sram:DUT_ST_SPHS_2048x32m8_mem2015:CSN
add wave -noupdate -group SRAM_verification -color {Medium Sea Green} :tb_top:dut_sram:DUT_ST_SPHS_2048x32m8_mem2015:WEN
add wave -noupdate -group SRAM_verification -color {Cadet Blue} :tb_top:dut_sram:DUT_ST_SPHS_2048x32m8_mem2015:RY
add wave -noupdate -group SRAM_verification -color {Slate Blue} :tb_top:dut_sram:DUT_ST_SPHS_2048x32m8_mem2015:D
add wave -noupdate -group SRAM_verification -color Orchid :tb_top:dut_sram:DUT_ST_SPHS_2048x32m8_mem2015:A
add wave -noupdate -group SRAM_verification -color {Orange Red} :tb_top:dut_sram:DUT_ST_SPHS_2048x32m8_mem2015:Q
add wave -noupdate -group SRAM_verification -color {Pale Green} :tb_top:dut_sram:DUT_ST_SPHS_2048x32m8_mem2015:TBYPASS
TreeUpdate [SetDefaultTree]
WaveRestoreCursors {display {15395699 ps} 1 default {Cadet Blue}} {{Cursor 3} {41845000 ps} 1} {{Cursor 3} {14662192 ps} 0}
quietly wave cursor active 3
configure wave -namecolwidth 228
configure wave -valuecolwidth 100
configure wave -justifyvalue left
configure wave -signalnamewidth 1
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
configure wave -gridoffset 0
configure wave -gridperiod 1
configure wave -griddelta 40
configure wave -timeline 1
configure wave -timelineunits ns
update
WaveRestoreZoom {14587620 ps} {14822724 ps}
