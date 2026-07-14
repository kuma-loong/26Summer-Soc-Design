proc fail {message} {
    puts stderr "ERROR: $message"
    exit 1
}

if {$argc < 2} {
    fail "usage: run-build.tcl <project.xpr> <synthesis|bitstream> ?jobs?"
}

set project_file [file normalize [lindex $argv 0]]
set target [lindex $argv 1]
set jobs 8
if {$argc >= 3} {
    set jobs [lindex $argv 2]
}
if {$target ni {synthesis bitstream}} {
    fail "unknown build target: $target"
}

if {[catch {open_project $project_file} error_message]} {
    fail "cannot open project: $error_message"
}

set ips [get_ips -quiet]
if {[llength $ips] > 0} {
    puts "Generating products for [llength $ips] IP core(s)..."
    if {[catch {generate_target all $ips} error_message]} {
        fail "IP generation failed: $error_message"
    }
}
update_compile_order -fileset sources_1

proc run_and_check {run_name jobs extra_args} {
    if {[catch {launch_runs $run_name -jobs $jobs {*}$extra_args} error_message]} {
        fail "cannot launch $run_name: $error_message"
    }
    wait_on_run $run_name
    set status [get_property STATUS [get_runs $run_name]]
    puts "RUN=$run_name STATUS=$status"
    if {![string match "*Complete*" $status]} {
        fail "$run_name did not complete successfully: $status"
    }
}

# A completed Vivado run can still point at a stale in-memory source snapshot
# after the project has been moved or edited outside the GUI.  Reset the run so
# every batch build is derived from the source files currently on disk.
reset_run synth_1
run_and_check synth_1 $jobs {}

if {$target eq "bitstream"} {
    reset_run impl_1
    run_and_check impl_1 $jobs {-to_step write_bitstream}
    foreach bit_file [glob -nocomplain [file join [get_property DIRECTORY [current_project]] *.runs impl_1 *.bit]] {
        puts "BITSTREAM=[file normalize $bit_file]"
    }
}

puts "BUILD_RESULT=PASS TARGET=$target"
close_project
exit 0
