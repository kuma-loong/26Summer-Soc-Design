proc fail {message} {
    puts stderr "ERROR: $message"
    exit 1
}

if {$argc < 1} {
    fail "usage: run-simulation.tcl <project.xpr> ?run-time? ?simulation-top?"
}

set project_file [file normalize [lindex $argv 0]]
set run_time "10 us"
if {$argc >= 2} {
    set run_time [lindex $argv 1]
}
set simulation_top ""
if {$argc >= 3} {
    set simulation_top [lindex $argv 2]
}

if {[catch {open_project $project_file} error_message]} {
    fail "cannot open project: $error_message"
}

set ips [get_ips -quiet]
if {[llength $ips] > 0} {
    puts "Generating simulation products for [llength $ips] IP core(s)..."
    if {[catch {generate_target all $ips} error_message]} {
        fail "IP generation failed: $error_message"
    }
}

if {$simulation_top ne ""} {
    set_property TOP $simulation_top [get_filesets sim_1]
}

if {[catch {update_compile_order -fileset sim_1} error_message]} {
    fail "simulation compile-order check failed: $error_message"
}

puts "SIM_TOP=[get_property TOP [get_filesets sim_1]]"
puts "SIM_RUNTIME=$run_time"
set_property xsim.simulate.runtime $run_time [get_filesets sim_1]

if {[catch {launch_simulation -simset sim_1 -mode behavioral} error_message]} {
    fail "simulation launch failed: $error_message"
}

puts "SIM_RESULT=PASS"
close_sim
close_project
exit 0
