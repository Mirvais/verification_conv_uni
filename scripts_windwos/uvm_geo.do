onerror {resume}
quietly virtual signal -install /tb_top/dut { /tb_top/dut/PWDATA[7:0]} PW_ind_0
quietly virtual signal -install /tb_top/dut { /tb_top/dut/PWDATA[15:8]} PW_ind_1
quietly virtual signal -install /tb_top/dut { /tb_top/dut/PWDATA[23:16]} PW_ind_2
quietly virtual signal -install /tb_top/dut { /tb_top/dut/PWDATA[31:24]} PW_ind_3
quietly virtual function -install /tb_top/dut -env /tb_top/dut { &{/tb_top/dut/PRDATA[31], /tb_top/dut/PRDATA[30], /tb_top/dut/PRDATA[29], /tb_top/dut/PRDATA[28], /tb_top/dut/PRDATA[27], /tb_top/dut/PRDATA[26], /tb_top/dut/PRDATA[25], /tb_top/dut/PRDATA[24], /tb_top/dut/PRDATA[23], /tb_top/dut/PRDATA[22], /tb_top/dut/PRDATA[21], /tb_top/dut/PRDATA[20], /tb_top/dut/PRDATA[19], /tb_top/dut/PRDATA[18], /tb_top/dut/PRDATA[17], /tb_top/dut/PRDATA[16] }} top_bits
quietly virtual function -install /tb_top/dut -env /tb_top/dut { &{/tb_top/dut/PRDATA[15], /tb_top/dut/PRDATA[14], /tb_top/dut/PRDATA[13], /tb_top/dut/PRDATA[12], /tb_top/dut/PRDATA[11], /tb_top/dut/PRDATA[10], /tb_top/dut/PRDATA[9], /tb_top/dut/PRDATA[8], /tb_top/dut/PRDATA[7], /tb_top/dut/PRDATA[6], /tb_top/dut/PRDATA[5], /tb_top/dut/PRDATA[4], /tb_top/dut/PRDATA[3], /tb_top/dut/PRDATA[2], /tb_top/dut/PRDATA[1], /tb_top/dut/PRDATA[0] }} bot_bits
quietly virtual signal -install /tb_top/dut/convolver/sram/DUT_ST_SPHS_2048x32m8_mem2015 { /tb_top/dut/convolver/sram/DUT_ST_SPHS_2048x32m8_mem2015/D[31:16]} sram_top_bits
quietly virtual signal -install /tb_top/dut/convolver/sram/DUT_ST_SPHS_2048x32m8_mem2015 { /tb_top/dut/convolver/sram/DUT_ST_SPHS_2048x32m8_mem2015/D[15:0]} sram_bot_bits
quietly virtual signal -install /tb_top/dut/convolver/sram/DUT_ST_SPHS_2048x32m8_mem2015 { /tb_top/dut/convolver/sram/DUT_ST_SPHS_2048x32m8_mem2015/Q[31:16]} Q_top_bits
quietly virtual signal -install /tb_top/dut/convolver/sram/DUT_ST_SPHS_2048x32m8_mem2015 { /tb_top/dut/convolver/sram/DUT_ST_SPHS_2048x32m8_mem2015/Q[15:0]} Q_bot_bits
quietly WaveActivateNextPane {} 0
add wave -noupdate -color Red /tb_top/dut/HCLK
add wave -noupdate -color {Medium Slate Blue} /tb_top/dut/HRESETn
add wave -noupdate -color {Medium Sea Green} /tb_top/dut/convolver/fsm/curr_state
add wave -noupdate -group others /tb_top/dut/PWRITE
add wave -noupdate -group others /tb_top/dut/PSEL
add wave -noupdate -group others /tb_top/dut/PENABLE
add wave -noupdate -group others -color Gray60 -radix hexadecimal -childformat {{{/tb_top/dut/PADDR[11]} -radix hexadecimal} {{/tb_top/dut/PADDR[10]} -radix hexadecimal} {{/tb_top/dut/PADDR[9]} -radix hexadecimal} {{/tb_top/dut/PADDR[8]} -radix hexadecimal} {{/tb_top/dut/PADDR[7]} -radix hexadecimal} {{/tb_top/dut/PADDR[6]} -radix hexadecimal} {{/tb_top/dut/PADDR[5]} -radix hexadecimal} {{/tb_top/dut/PADDR[4]} -radix hexadecimal} {{/tb_top/dut/PADDR[3]} -radix hexadecimal} {{/tb_top/dut/PADDR[2]} -radix hexadecimal} {{/tb_top/dut/PADDR[1]} -radix hexadecimal} {{/tb_top/dut/PADDR[0]} -radix hexadecimal}} -subitemconfig {{/tb_top/dut/PADDR[11]} {-color Gray60 -height 26 -radix hexadecimal} {/tb_top/dut/PADDR[10]} {-color Gray60 -height 26 -radix hexadecimal} {/tb_top/dut/PADDR[9]} {-color Gray60 -height 26 -radix hexadecimal} {/tb_top/dut/PADDR[8]} {-color Gray60 -height 26 -radix hexadecimal} {/tb_top/dut/PADDR[7]} {-color Gray60 -height 26 -radix hexadecimal} {/tb_top/dut/PADDR[6]} {-color Gray60 -height 26 -radix hexadecimal} {/tb_top/dut/PADDR[5]} {-color Gray60 -height 26 -radix hexadecimal} {/tb_top/dut/PADDR[4]} {-color Gray60 -height 26 -radix hexadecimal} {/tb_top/dut/PADDR[3]} {-color Gray60 -height 26 -radix hexadecimal} {/tb_top/dut/PADDR[2]} {-color Gray60 -height 26 -radix hexadecimal} {/tb_top/dut/PADDR[1]} {-color Gray60 -height 26 -radix hexadecimal} {/tb_top/dut/PADDR[0]} {-color Gray60 -height 26 -radix hexadecimal}} /tb_top/dut/PADDR
add wave -noupdate -group others -group write_data -color {Blue Violet} -radix unsigned /tb_top/dut/PW_ind_0
add wave -noupdate -group others -group write_data -color {Blue Violet} -radix unsigned /tb_top/dut/PW_ind_1
add wave -noupdate -group others -group write_data -color {Blue Violet} -radix unsigned /tb_top/dut/PW_ind_2
add wave -noupdate -group others -group write_data -color {Blue Violet} -radix unsigned /tb_top/dut/PW_ind_3
add wave -noupdate -group others -group write_data -color Pink -radix hexadecimal /tb_top/dut/PWDATA
add wave -noupdate -group others -color {Violet Red} -label convolver_addr /tb_top/dut/convolver/address
add wave -noupdate -group others -group {Read Data} -color Gray60 -radix unsigned /tb_top/dut/top_bits
add wave -noupdate -group others -group {Read Data} -color {Orange Red} /tb_top/dut/bot_bits
add wave -noupdate -group others -group {Read Data} /tb_top/dut/PRDATA
add wave -noupdate -expand -group sram -color {Indian Red} /tb_top/dut/convolver/sram/DUT_ST_SPHS_2048x32m8_mem2015/Q_top_bits
add wave -noupdate -expand -group sram -color {Indian Red} /tb_top/dut/convolver/sram/DUT_ST_SPHS_2048x32m8_mem2015/Q_bot_bits
add wave -noupdate -expand -group sram /tb_top/dut/convolver/sram/DUT_ST_SPHS_2048x32m8_mem2015/WEN
add wave -noupdate -expand -group sram /tb_top/dut/convolver/sram/DUT_ST_SPHS_2048x32m8_mem2015/A
add wave -noupdate -expand -group sram -color {Orange Red} -label D_top_bits /tb_top/dut/convolver/sram/DUT_ST_SPHS_2048x32m8_mem2015/sram_top_bits
add wave -noupdate -expand -group sram -color {Orange Red} -label D_bot_bits /tb_top/dut/convolver/sram/DUT_ST_SPHS_2048x32m8_mem2015/sram_bot_bits
add wave -noupdate -expand -group SRAM_verification -color Red /tb_top/dut_sram/DUT_ST_SPHS_2048x32m8_mem2015/CK
add wave -noupdate -expand -group SRAM_verification -color {Medium Violet Red} /tb_top/dut_sram/DUT_ST_SPHS_2048x32m8_mem2015/CSN
add wave -noupdate -expand -group SRAM_verification -color {Medium Sea Green} /tb_top/dut_sram/DUT_ST_SPHS_2048x32m8_mem2015/WEN
add wave -noupdate -expand -group SRAM_verification -color {Cadet Blue} /tb_top/dut_sram/DUT_ST_SPHS_2048x32m8_mem2015/RY
add wave -noupdate -expand -group SRAM_verification -color {Slate Blue} /tb_top/dut_sram/DUT_ST_SPHS_2048x32m8_mem2015/D
add wave -noupdate -expand -group SRAM_verification -color Orchid /tb_top/dut_sram/DUT_ST_SPHS_2048x32m8_mem2015/A
add wave -noupdate -expand -group SRAM_verification -color {Orange Red} /tb_top/dut_sram/DUT_ST_SPHS_2048x32m8_mem2015/Q
add wave -noupdate -expand -group SRAM_verification -color {Pale Green} /tb_top/dut_sram/DUT_ST_SPHS_2048x32m8_mem2015/TBYPASS
TreeUpdate [SetDefaultTree]
WaveRestoreCursors {display {15395699 ps} 1 default {Cadet Blue}} {{Cursor 3} {41845000 ps} 1} {{Cursor 3} {14329125 ps} 0}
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
WaveRestoreZoom {14274066 ps} {14509170 ps}
